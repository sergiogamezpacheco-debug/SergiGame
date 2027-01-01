class_name Rifle
extends Weapon
## Base de las armas convencionales. Los fusiles solo ponen su nombre, silueta y mano: los números están en
## RifleConfig y las piezas, animaciones y fogonazo en RifleModel. La pistola y la escopeta cambian además su
## modelo (_make_model) y lo que haga falta de disparo (_shots) y recarga.
##
## Son de disparo instantáneo (un rayo por bala): no crean proyectiles. Gatillo, cadencia, munición,
## contador y recarga son los del sistema de armas de siempre.

const BULLET := Color(1.0, 0.85, 0.5)
## Con una mira puesta, el arma sigue en el ojo este tiempo después del último disparo (s).
const AIM_HOLD := 0.7

const GOLDEN := 2.399963         # ángulo que reparte los perdigones por todo el círculo

## Último modo de tiro elegido en cada arma con varios: se conserva al cambiar de nivel o reaparecer.
static var last_modes := {}

var rifle := ""
var mode := "auto"
var modes: Array = ["auto"]
## Accesorios puestos: {hueco de RifleConfig.SLOTS: accesorio}. Se cambian con attach() y detach().
var attachments := {}
var skin := ""                # cosmético puesto (ShopConfig): solo cambia el aspecto
var _values := {}             # stat() ya calculados con el modo y los accesorios de ahora
var _tracers := true
var _laser := false
var _dot: LaserDot
var _raised := 0.0            # tiempo que el arma seguirá en el ojo sin disparar

var pellet_hits := 0          # perdigones que dieron a un enemigo en el último disparo
var bloom := 0.0              # dispersión acumulada por los disparos seguidos (grados)
var burst_left := 0           # balas que le quedan a la ráfaga en curso
var climb := 0.0              # grados que ha subido la mira y aún no ha vuelto
var empty_reload := false     # la recarga en curso empezó sin balas: hay que montar el arma
var model: RifleModel
var casings: ShellCasings

var reload_sounds := ["rifle_mag_out", "rifle_mag_in", "rifle_bolt"]   # fuera, dentro y montar
var reload_pitch := 1.12

var _pending := Vector2.ZERO  # retroceso por aplicar (lado, arriba), en grados
var _drift := 0.0
var _last_pitch := 0.0
var _since_shot := 9.0
var _step := 0                # sonidos de la recarga que ya han sonado


func _init(p_rifle := "ak47") -> void:
	rifle = p_rifle
	modes = (RifleConfig.RIFLES[rifle]["modes"] as Dictionary).keys()
	slot = RifleConfig.RIFLES[rifle]["slot"]
	two_handed = true
	holds_left = true
	show_scale = 0.8
	show_offset = Vector3(0, 0.2, 0)
	set_mode(modes[-1])
	_refit()


## ¿Hay algún accesorio que le valga? Si no, no tiene menú de personalización.
func customizable() -> bool:
	return RifleConfig.SLOTS.keys().any(func(s: String) -> bool: return not AccessoryConfig.options(rifle, s).is_empty())


func stat(key: String) -> float:
	if not _values.has(key):
		_values[key] = RifleConfig.value(rifle, key, mode, attachments)
	return _values[key]


# ------------------------------------------------------------------ accesorios

## Pone un accesorio en su hueco (y quita el que hubiera). Falso si no existe o no le vale a esta arma.
func attach(accessory: String) -> bool:
	if not AccessoryConfig.fits(accessory, rifle):
		return false
	attachments[AccessoryConfig.slot_of(accessory)] = accessory
	_refit()
	return true


## Vacía un hueco: vuelve la pieza de fábrica. Falso si ya estaba vacío.
func detach(slot: String) -> bool:
	if not attachments.erase(slot):
		return false
	_refit()
	return true


func detach_all() -> void:
	set_attachments({})


## Cambia todos los accesorios de una vez. Lo que no exista o no le valga a esta arma se ignora.
func set_attachments(attached: Variant) -> void:
	attachments = AccessoryConfig.clean(rifle, attached)
	_refit()


## Pone un cosmético ("" = el aspecto de fábrica).
func set_skin(id: String) -> void:
	skin = id
	if model and model.in_view():
		model.paint(skin)


## Recalcula lo que depende de los accesorios y rehace el modelo si está a la vista. Parte siempre de los
## valores de fábrica, así que al quitarlos todo queda como estaba.
func _refit() -> void:
	_values.clear()
	var full := mag >= mag_size
	mag_size = roundi(stat("mag_size"))
	mag = mag_size if full and mag > 0 else mini(mag, mag_size)
	reload_left = 0.0
	burst_left = 0
	kick = stat("kick")
	fire_rate = stat("fire_rate")
	move_mult = stat("move")
	sound_volume = stat("volume")
	var own: Variant = AccessoryConfig.effect("sound", attachments)
	sound = rifle + "_shot" + ("_" + str(own) if own else "")
	_tracers = AccessoryConfig.effect("no_tracer", attachments) == null
	_laser = AccessoryConfig.effect("laser", attachments) != null
	if _dot and not _laser:
		_dot.visible = false
	aim = 0.0
	zoom = 1.0
	sighted = attachments.has("mira")
	if model and model.in_view():
		_dress()


func _dress() -> void:
	model.fit(attachments)
	left_grip = model.left_hand
	aim_eye = model.eye
	aim_basis = model.eye_basis if sighted else model._rest.basis.inverse()
	aim_distance = model.eye_distance


## Con una mira, el arma sube al ojo mientras se apunta o se dispara y baja sola un momento después.
func aim_tick(delta: float, wants: bool, cur: bool) -> void:
	if not sighted:
		super(delta, wants, cur)
		return
	_raised = maxf(_raised - delta, 0.0)
	var up := cur and reload_left <= 0.0 and (wants or _raised > 0.0)
	aim = move_toward(aim, 1.0 if up else 0.0, delta / stat("aim_time")) if cur else 0.0
	# Nunca acerca menos que apuntar sin mira: la Smile, que no toca ningún valor, se queda justo en eso.
	zoom = lerpf(1.0, maxf(stat("zoom"), AIM_ZOOM), smoothstep(0.0, 1.0, aim))
	move_mult = stat("move") * lerpf(1.0, stat("aim_move"), aim)


# ------------------------------------------------------------------ modos de tiro

func set_mode(m: String) -> void:
	mode = m
	automatic = mode == "auto"
	if has_special:
		last_modes[rifle] = m
	_values.clear()
	fire_rate = stat("fire_rate")


func special_pressed(ctrl: WeaponController) -> void:
	set_mode(modes[(modes.find(mode) + 1) % modes.size()])
	Sfx.play("rifle_selector", 1.0, -4.0)
	ctrl.mode_changed.emit(ctrl.current)


func special_label() -> String:
	return RifleConfig.MODE_NAMES[mode]


func mode_text() -> String:
	return (RifleConfig.MODE_NAMES[mode] as String).to_lower()


# ------------------------------------------------------------------ disparo

## Espera hasta el siguiente disparo. Lo que sobra de un paso de física lo descuenta el controlador, así
## que la cadencia media es la de RifleConfig aunque no sea divisor de 60.
func fire_interval() -> float:
	var count := int(stat("burst"))
	var left := burst_left - 1 if burst_left > 0 else count - 1
	return stat("burst_pause") if left == 0 and count > 1 else 1.0 / fire_rate


func can_fire() -> bool:
	return super.can_fire() and burst_left == 0


func spread_now() -> float:
	return stat("spread") + bloom + maxf(stat("hip_spread"), 0.0) * (1.0 - aim)


## Parte del daño que conserva la bala a esa distancia.
func falloff(distance: float) -> float:
	return lerpf(1.0, stat("falloff_min"), clampf(inverse_lerp(stat("falloff_from"), stat("falloff_to"), distance), 0.0, 1.0))


func fire(ctrl: WeaponController) -> void:
	if burst_left > 0:
		burst_left -= 1
	else:
		burst_left = maxi(int(stat("burst")) - 1, 0)
	_shots(ctrl)
	bloom = minf(bloom + stat("spread_shot"), maxf(stat("spread_max") - stat("spread"), 0.0))
	_since_shot = 0.0
	_raised = AIM_HOLD
	# Sube menos cuanto más ha subido: aprieta pero nunca se descontrola.
	var room := 1.0 - climb / stat("recoil_max")
	var side := randf_range(-1.0, 1.0) * stat("recoil_side") - _drift * 0.3
	_drift += side
	_pending += Vector2(side, stat("recoil_up") * maxf(room, 0.0))
	if model:
		model.shoot(stat("flash"), stat("push"))
	_after_shot(ctrl)


## Lo que sale por el cañón en un disparo.
func _shots(ctrl: WeaponController) -> void:
	var hit := ctrl.hitscan(ctrl.aim_dir(spread_now()), stat("range"))
	if hit.has("position"):
		ctrl.damage_hit(hit, stat("damage") * falloff(ctrl.camera.global_position.distance_to(hit["position"])), rifle)
	if mag % 2 == 0 and _tracers:
		ctrl.tracer(hit, BULLET)


## Disparo de perdigones: varios rayos a la vez, repartidos por un cono fijo. Al alejarse se abren y dan menos.
func _pellets(ctrl: WeaponController) -> void:
	var b := ctrl.camera.global_transform.basis
	var count := int(stat("pellets"))
	var turn := randf() * TAU
	pellet_hits = 0
	for i in count:
		var r := tan(deg_to_rad(spread_now())) * sqrt((i + randf_range(0.2, 0.8)) / count)
		var a := turn + i * GOLDEN
		var hit := ctrl.hitscan((-b.z + b.x * cos(a) * r + b.y * sin(a) * r).normalized(), stat("range"))
		if hit.has("position"):
			if hit["collider"] is Enemy:
				pellet_hits += 1
			ctrl.damage_hit(hit, stat("damage") * falloff(ctrl.camera.global_position.distance_to(hit["position"])), rifle)
		if i % 2 == 0:
			ctrl.tracer(hit, BULLET)


func _after_shot(ctrl: WeaponController) -> void:
	_eject(ctrl)


func _eject(ctrl: WeaponController) -> void:
	if casings:
		casings.eject(ctrl, model.eject_point() if model and model.in_view() else Transform3D(Basis(), ctrl.camera.global_transform * Vector3(0.2, -0.15, -0.5)))


func consume() -> void:
	super.consume()
	if mag <= 0:
		burst_left = 0


func tick(ctrl: WeaponController, delta: float, _held: bool, cur: bool) -> void:
	bloom = maxf(bloom - stat("spread_recover") * delta, 0.0) if _since_shot > 1.5 / fire_rate else bloom
	_since_shot += delta
	if _laser:
		_dot = LaserDot.of(ctrl)
		_dot.point(ctrl, cur and reload_left <= 0.0)
	if not cur:
		return
	_recoil(ctrl.player, delta)
	_reload_sounds()
	# La ráfaga sigue sola hasta el final aunque se haya soltado el dedo.
	if burst_left > 0 and ctrl.cooldown <= 0.0:
		if has_ammo() and reload_left <= 0.0:
			ctrl._fire()
		else:
			burst_left = 0


## Retroceso de verdad: mueve la mira. Sube en unos pocos pasos y, al parar, vuelve sola. Lo que el
## jugador ya ha bajado con el dedo no se descuenta otra vez.
func _recoil(p: Player, delta: float) -> void:
	if p == null:
		return
	climb = clampf(climb - maxf(rad_to_deg(_last_pitch - p.pitch), 0.0), 0.0, stat("recoil_max"))
	if _pending != Vector2.ZERO:
		var now := _pending * 0.5 if _pending.length() > 0.02 else _pending
		_pending -= now
		var before := p.pitch
		p.add_recoil(deg_to_rad(now.x), deg_to_rad(now.y))
		climb += rad_to_deg(p.pitch - before)
	elif climb > 0.0 and _since_shot > clampf(1.2 / fire_rate, 0.12, 0.2):
		var back := minf(climb, stat("recoil_return") * delta)
		climb -= back
		p.add_recoil(0.0, -deg_to_rad(back))
	if climb <= 0.0:
		_drift = move_toward(_drift, 0.0, delta * 4.0)
	_last_pitch = p.pitch


func on_unequip(ctrl: WeaponController) -> void:
	if _laser:
		LaserDot.of(ctrl).visible = false
	_raised = 0.0
	burst_left = 0
	climb = 0.0
	_pending = Vector2.ZERO


# ------------------------------------------------------------------ munición y recarga

func refill() -> void:
	super.refill()
	burst_left = 0
	climb = 0.0
	_pending = Vector2.ZERO


func start_reload() -> bool:
	if not can_reload():
		return false
	empty_reload = mag <= 0
	reload_time = stat("reload_empty") if empty_reload else stat("reload")
	reload_left = reload_time
	burst_left = 0
	_step = 0
	return true


## Cada golpe de la recarga suena cuando se ve: fuera el cargador, dentro el nuevo y montar.
func _reload_sounds() -> void:
	if reload_left <= 0.0:
		return
	var steps := [[RifleModel.MAG_OUT, reload_sounds[0]], [RifleModel.MAG_IN, reload_sounds[1]]]
	if empty_reload:
		steps.append([RifleModel.RACK, reload_sounds[2]])
	var t := RifleModel.phase(reload_progress(), empty_reload)
	if _step < steps.size() and t >= steps[_step][0]:
		Sfx.play(steps[_step][1], reload_pitch, -3.0)
		_step += 1


# ------------------------------------------------------------------ aspecto

func prepare(ctrl: WeaponController) -> void:
	RifleModel.material(rifle, skin)
	RifleModel.flash_material()
	if not attachments.is_empty():
		RifleModel.prepare_accessories(rifle, attachments)
	casings = ShellCasings.of(ctrl)
	if _laser:
		LaserDot.of(ctrl)


func build_view_model(root: Node3D) -> void:
	vm = root
	model = _make_model(root)
	model.paint(skin)
	grip_shift = model.hand_shift
	_dress()


func _make_model(root: Node3D) -> RifleModel:
	return RifleModel.new(rifle, root)


func view_model_tick(delta: float, _firing: bool) -> void:
	if model == null or not model.in_view():
		return
	model.tick(delta, reload_progress(), empty_reload, mag <= 0)
	model.look(aim)
	left_grip = model.left_hand
	grip_shift = model.hand_shift
	grip_turn = model.hand_turn


func stats() -> Array:
	var d := stat("damage")
	var top: String = modes[-1]     # el modo más rápido
	var names := modes.map(func(m: String) -> String: return (RifleConfig.MODE_NAMES[m] as String).to_lower())
	return [["Daño", d / 30.0, "%s por bala" % num(d)],
		["Cadencia", RifleConfig.value(rifle, "fire_rate", top, attachments) / 20.0, ("%s disparos/s en automático" if top == "auto" else "%s disparos/s") % num(RifleConfig.value(rifle, "fire_rate", top, attachments))],
		["Precisión", clampf(1.0 - RifleConfig.value(rifle, "spread_max", top, attachments) / 4.0, 0.05, 1.0), "de %.2f° a %.1f° en fuego seguido" % [RifleConfig.value(rifle, "spread", top, attachments), RifleConfig.value(rifle, "spread_max", top, attachments)]],
		["Control", clampf(1.0 - RifleConfig.value(rifle, "recoil_up", top, attachments) / 1.2, 0.05, 1.0), "sube %.2f° por disparo" % RifleConfig.value(rifle, "recoil_up", top, attachments)],
		["Alcance", stat("falloff_from") / 80.0, "daño completo hasta %d m" % int(stat("falloff_from"))],
		["Cargador", mag_size / 60.0, "%d balas, %s s de recarga" % [mag_size, num(stat("reload"))]],
		["Modos de tiro", modes.size() / 3.0, ", ".join(PackedStringArray(names))]]
