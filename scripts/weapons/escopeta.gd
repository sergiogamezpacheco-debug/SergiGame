class_name Escopeta
extends Rifle
## Escopeta de corredera: arma principal. Cada disparo suelta ocho perdigones de una vez; el daño depende de
## cuántos den. Después hay que mover la corredera, que expulsa el cartucho: hasta entonces no dispara.
## Se recarga cartucho a cartucho y disparar corta la recarga. Números en RifleConfig.

const GOLDEN := 2.399963         # ángulo que reparte los perdigones por todo el círculo

var pumped := true               # lista para disparar
var spent := false               # hay un cartucho gastado que expulsar
var pump_t := 0.0                # segundos desde que empezó la espera de la corredera
var pellet_hits := 0             # perdigones que dieron a un enemigo en el último disparo
var pumps := 0

var _want_reload := false        # recargar en cuanto acabe la corredera
var _want_shot := false          # se pulsó disparar para cortar la recarga


func _init() -> void:
	super("escopeta")
	display_name = "Escopeta de corredera"
	description = "Escopeta negra de ocho perdigones. Demoledora de cerca y floja de lejos. Se recarga cartucho a cartucho: dispara para cortar la recarga."
	color = Color(0.86, 0.3, 0.24)
	shape = [Vector2(-1.0, -0.13), Vector2(-0.98, -0.17), Vector2(-0.96, -0.13), Vector2(-0.2, -0.14), Vector2(0.02, -0.14), Vector2(0.14, -0.1), Vector2(0.3, -0.03), Vector2(0.96, 0.02),
		Vector2(0.99, 0.05), Vector2(0.96, 0.28), Vector2(0.92, 0.29), Vector2(0.44, 0.1), Vector2(0.32, 0.13), Vector2(0.2, 0.02), Vector2(0.13, 0.0), Vector2(0.09, 0.07),
		Vector2(0.02, 0.08), Vector2(-0.05, 0.02), Vector2(-0.24, 0.02), Vector2(-0.3, -0.01), Vector2(-0.33, 0.05), Vector2(-0.66, 0.05), Vector2(-0.7, -0.01), Vector2(-0.99, -0.01), Vector2(-0.99, -0.06), Vector2(-0.7, -0.07), Vector2(-0.7, -0.09), Vector2(-1.0, -0.09)]


func mode_text() -> String:
	return "%d perdigones" % int(stat("pellets"))


# ------------------------------------------------------------------ disparo y corredera

func can_fire() -> bool:
	return super.can_fire() and pumped


## Ocho rayos en un mismo disparo, repartidos por un cono fijo: al alejarse se abren y dan menos.
func _shots(ctrl: WeaponController) -> void:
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


## El cartucho no sale al disparar, sino al echar atrás la corredera.
func _after_shot(_ctrl: WeaponController) -> void:
	pumped = false
	spent = true
	pump_t = 0.0


## Avance de la corredera: 0 = en su sitio, 1 = atrás del todo.
func pump_position() -> float:
	if pumped:
		return 0.0
	var t := (pump_t - _pump_delay()) / stat("pump_time")
	return smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.52, 1.0, t))


func _pump_delay() -> float:
	return stat("pump_delay") if spent else 0.05


func _pump(ctrl: WeaponController, delta: float) -> void:
	if pumped or reload_left > 0.0:
		return
	var from := pump_t - _pump_delay()
	pump_t += delta
	var to := pump_t - _pump_delay()
	if from < 0.0 and to >= 0.0:
		pumps += 1
		Sfx.play("escopeta_pump", 1.0, -2.0)
	var open := stat("pump_time") * 0.42
	if spent and to >= open:
		spent = false
		pump_t = _pump_delay() + to      # la espera cambia al quedar sin cartucho: el avance no
		_eject(ctrl)
		to = pump_t - _pump_delay()
	if to >= stat("pump_time"):
		pumped = true


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	super(ctrl, delta, held, cur)
	if not cur:
		return
	_pump(ctrl, delta)
	if not pumped or reload_left > 0.0:
		return
	if _want_reload or mag <= 0:
		_want_reload = false
		if start_reload():
			ctrl.reload_started.emit(ctrl.current)
	elif _want_shot and ctrl.cooldown <= 0.0:
		_want_shot = false
		if can_fire():
			ctrl._fire()


func on_unequip(ctrl: WeaponController) -> void:
	super(ctrl)
	_want_shot = false
	_want_reload = false
	if not pumped:           # al volver a sacarla hay que terminar el movimiento
		pump_t = 0.0
	if reload_left > 0.0:
		_stop_reload()


# ------------------------------------------------------------------ recarga cartucho a cartucho

func refill() -> void:
	super()
	pumped = true
	spent = false
	_want_reload = false
	_want_shot = false


func start_reload() -> bool:
	if not can_reload():
		return false
	if not pumped:           # primero termina la corredera
		_want_reload = true
		return false
	empty_reload = mag <= 0
	reload_time = (mag_size - mag) * stat("shell_time")
	reload_left = reload_time
	return true


## Pulsar disparo con algún cartucho dentro corta la recarga. Si estaba vacía, antes hay que montarla.
func trigger_pressed(_ctrl: WeaponController) -> void:
	if reload_left > 0.0 and mag > 0:
		_stop_reload()
		_want_shot = not pumped


func _stop_reload() -> void:
	reload_left = 0.0
	if empty_reload and mag > 0:
		pumped = false
		spent = false
		pump_t = 0.0
	empty_reload = false


## Cada cartucho cuenta en cuanto entra.
func ammo_tick(delta: float, is_current: bool) -> void:
	if reload_left <= 0.0:
		return
	if not is_current:
		_stop_reload()
		return
	reload_left = maxf(reload_left - delta, 0.0)
	if reload_left < 0.00001:
		reload_left = 0.0
	var left := ceili(reload_left / stat("shell_time") - 0.0001)
	if mag_size - left > mag:
		mag = mag_size - left
	if reload_left <= 0.0:
		_stop_reload()


## 0..1 dentro del cartucho que se está metiendo (-1 si no recarga).
func shell_progress() -> float:
	return 1.0 - fposmod(reload_left / stat("shell_time") - 0.0001, 1.0) if reload_left > 0.0 else -1.0


func _reload_sounds() -> void:
	var p := shell_progress()
	if p < ShotgunModel.INSERT:
		_step = 0
	elif _step == 0:
		_step = 1
		Sfx.play("escopeta_shell", 1.0, -2.0)


# ------------------------------------------------------------------ aspecto

func prepare(ctrl: WeaponController) -> void:
	super(ctrl)
	casings = ShellCasings.of(ctrl, true)


func _make_model(root: Node3D) -> RifleModel:
	return ShotgunModel.new(rifle, root)


func view_model_tick(delta: float, firing: bool) -> void:
	if model:
		(model as ShotgunModel).pump = pump_position()
		(model as ShotgunModel).shell = shell_progress()
	super(delta, firing)


func stats() -> Array:
	var d := stat("damage")
	var n := int(stat("pellets"))
	return [["Daño", d * n / 100.0, "%s por disparo (%d perdigones de %s)" % [num(d * n), n, num(d)]],
		["Cadencia", fire_rate / 20.0, "%s disparo/s" % num(fire_rate)],
		["Precisión", clampf(1.0 - stat("spread") / 5.5, 0.05, 1.0), "abre los perdigones %s°" % num(stat("spread"))],
		["Control", clampf(1.0 - stat("recoil_up") / 5.2, 0.05, 1.0), "sube %.1f° por disparo" % stat("recoil_up")],
		["Alcance", stat("falloff_from") / 80.0, "corto: a partir de %d m dan pocos perdigones" % int(stat("falloff_from"))],
		["Cartuchos", mag_size / 60.0, "%d, %.2f s por cartucho" % [mag_size, stat("shell_time")]],
		["Modos de tiro", 1.0 / 3.0, "corredera"]]
