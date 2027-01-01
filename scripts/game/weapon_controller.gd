class_name WeaponController
extends Node3D
## Gestiona las armas del jugador: gatillo, cadencia, cambio instantáneo y ayudantes
## comunes (hitscan, daño, trazadoras) que usan los archivos de cada arma.
## - Automáticas: mientras el gatillo esté apoyado, dispara a su cadencia.
## - Semiautomáticas: un disparo por pulsación. Si la pulsación llega durante la
##   cadencia, se guarda un instante para no perder la entrada.

signal fired(weapon_index: int)
signal weapon_changed(weapon_index: int)
signal target_hit(target: Node)
signal enemy_hit(enemy: Node, damage: float, crit: bool)
signal enemy_killed(enemy: Node)
signal reload_started(weapon_index: int)
## El arma en la mano ha cambiado de modo de tiro.
signal mode_changed(weapon_index: int)
signal empty_click(weapon_index: int)

const PRESS_BUFFER := 0.15
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
## Obstáculos solo para la jugadora (persianas, barreras de la cinta): los enemigos y las balas los atraviesan.
const LAYER_PLAYER_ONLY := 8
const HIT_MASK := LAYER_WORLD | LAYER_ENEMY
const TRACERS := 16

var weapons: Array[Weapon] = []
var current := 0
var trigger_held := false
var shots_fired := 0
## Espera hasta el próximo disparo. En el paso en que se cumple puede quedar algo por debajo de 0: es el
## tiempo que sobra, y se descuenta de la espera siguiente para no perder cadencia. Si no se dispara en
## ese paso, se olvida.
var cooldown := 0.0
var buffered_press := 0.0
var damage_dealt := 0.0

var camera: Camera3D
var player: Player
var _tracers: Array[MeshInstance3D] = []
var _tracer_life: Array[float] = []
var _tracer_next := 0
var _tracer_mats: Dictionary = {}


func setup(cam: Camera3D, p: Player) -> void:
	camera = cam
	player = p
	weapons = WeaponRegistry.create_equipped()
	# Se empieza con la primera favorita en la mano; si no hay, con la principal.
	var fav: Array = Settings.get_value("favorite_weapons")
	current = maxi(weapons.find_custom(func(w: Weapon) -> bool: return not fav.is_empty() and w.id == fav[0]), 0)
	refill_all()
	enemy_killed.connect(func(_e): for w in weapons: w.on_kill())
	var box := BoxMesh.new()
	box.size = Vector3(0.015, 0.015, 1.0)
	for i in TRACERS:
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		_tracers.append(mi)
		_tracer_life.append(0.0)
	for w in weapons:
		w.prepare(self)
	_home = weapons.duplicate()


func count() -> int:
	return weapons.size()


func weapon() -> Weapon:
	return weapons[current]


func get_weapon(i: int) -> Weapon:
	return weapons[clampi(i, 0, weapons.size() - 1)]


## Apuntando (el botón lo pone y lo quita con un toque). Con una mira, el arma también sube sola al disparar.
var aiming := false
## Lo que se lleva en la mano en vez del arma (MedkitHands con un objeto médico). Mientras tanto el gatillo lo usa a él.
var item: Node:
	set(v):
		item = v
		if v:
			aiming = false
## Las que se acaban de soltar: siguen un momento, para que terminen los proyectiles que ya habían salido.
var _retired: Array = []


## Cambia el arma de una ranura por otra y devuelve la que había. Es lo que pasa al recoger una del suelo.
func swap(index: int, w: Weapon) -> Weapon:
	var old := weapons[index]
	var held := trigger_held
	if index == current:
		aiming = false
		if held:
			trigger_up()
		old.on_unequip(self)
		cooldown = 0.0
		buffered_press = 0.0
	weapons[index] = w
	w.prepare(self)
	_retired = _retired.filter(func(r: Array) -> bool: return r[0] != w)      # vuelve una que se había soltado
	_retired.append([old, 12.0])
	if index == current:
		weapon_changed.emit(current)
	else:
		select(index)
	return old


## El arma de una ranura, lista para dejarla en el suelo.
func pack_of(index: int) -> Dictionary:
	return WeaponRegistry.pack(weapons[index])


## Vuelve a las armas con las que se empezó (partida o nivel desde el principio).
func restore() -> void:
	var was := current
	for i in _home.size():
		if weapons[i] != _home[i]:
			swap(i, _home[i])
	if current != was:
		select(was)


var _home: Array = []


func slot_index(slot: String) -> int:
	return weapons.find_custom(func(w: Weapon) -> bool: return w.slot_name() == slot)


## Sin armas mientras dure (jugador abatido en el modo Zombis).
var locked := false:
	set(v):
		if v and trigger_held:
			trigger_up()
		locked = v
		if v:
			aiming = false
		buffered_press = 0.0


## Munición llena en todas las armas (al empezar, reaparecer o reiniciar).
func refill_all() -> void:
	aiming = false
	for w in weapons:
		w.refill()


## Recarga manual del arma actual (botón de recarga).
func reload() -> bool:
	if not locked and item == null and weapon().start_reload():
		reload_started.emit(current)
		return true
	return false


## Mirar el arma por los dos lados. Solo es una animación: disparar, recargar, apuntar o cambiar de arma la cortan.
func inspect() -> bool:
	return not locked and item == null and not trigger_held and not aiming and weapon().inspect()


## Cambio instantáneo: se puede disparar enseguida y nunca frena el movimiento.
## Los brazos hacen una animación corta de cambio (first_person_arms.gd).
func select(index: int) -> void:
	index = clampi(index, 0, weapons.size() - 1)
	if locked:
		return
	if item:
		item.call("stow")
	if index == current:
		return
	var old := weapon()
	if trigger_held:
		old.trigger_released(self)
	old.on_unequip(self)
	aiming = false
	current = index
	cooldown = 0.0
	buffered_press = 0.0
	weapon_changed.emit(current)
	if trigger_held:
		weapon().trigger_pressed(self)


## Llamado desde el gesto táctil: el disparo sale en ese mismo instante.
func trigger_down() -> void:
	if locked:
		return
	if item:
		item.call("use")
		return
	trigger_held = true
	var w := weapon()
	w.trigger_pressed(self)
	if w.needs_reload() or w.is_dry():
		_empty()
		return
	if cooldown <= 0.0 and _ready_to_fire():
		_fire()
	elif not w.automatic:
		buffered_press = PRESS_BUFFER


## Botón especial (Matadora, Hojas gemelas).
func special() -> void:
	var w := weapon()
	if w.has_special and not locked and item == null:
		w.special_pressed(self)


func trigger_up() -> void:
	trigger_held = false
	weapon().trigger_released(self)


## Gatillo sin munición: clic y, si se puede, recarga.
func _empty() -> void:
	Sfx.play("empty", 1.0, -4.0)
	empty_click.emit(current)
	reload()


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	cooldown = cooldown - delta if cooldown > 0.0 else 0.0
	if absf(cooldown) < 0.00001:
		cooldown = 0.0
	for i in weapons.size():
		weapons[i].ammo_tick(delta, i == current)
		weapons[i].aim_tick(delta, (aiming or trigger_held and weapons[i].sighted) and item == null and not locked, i == current)
		weapons[i].tick(self, delta, trigger_held, i == current)
	for r: Array in _retired:
		r[1] -= delta
		(r[0] as Weapon).tick(self, delta, false, false)
	if not _retired.is_empty():
		_retired = _retired.filter(func(r: Array) -> bool: return r[1] > 0.0)
	if buffered_press > 0.0:
		buffered_press -= delta
		if cooldown <= 0.0 and buffered_press > 0.0 and _ready_to_fire():
			buffered_press = 0.0
			_fire()
	if trigger_held and weapon().automatic and cooldown <= 0.0 and _ready_to_fire():
		_fire()
	for i in TRACERS:
		if _tracer_life[i] > 0.0:
			_tracer_life[i] -= delta
			if _tracer_life[i] <= 0.0:
				_tracers[i].visible = false


func _ready_to_fire() -> bool:
	return weapon().can_fire() and not weapon().is_dry()


func _fire() -> void:
	var w := weapon()
	cooldown += w.fire_interval()
	shots_fired += 1
	if camera and is_inside_tree():
		w.fire(self)
	w.consume()
	if w.sound != "":
		Sfx.play(w.sound, 1.0, w.sound_volume)
	if player:
		player.add_shake(w.kick)
	fired.emit(current)
	if w.reload_left > 0.0:
		reload_started.emit(current)


# ------------------------------------------------------------------ ayudantes para las armas

## Dirección de la mira, con dispersión opcional en grados.
func aim_dir(spread_deg := 0.0) -> Vector3:
	var b := camera.global_transform.basis
	var dir := -b.z
	if spread_deg > 0.0:
		var s := deg_to_rad(spread_deg)
		dir = (dir + b.x * randf_range(-s, s) + b.y * randf_range(-s, s)).normalized()
	return dir


## Rayo instantáneo desde la cámara. Devuelve el resultado de intersect_ray (vacío si nada).
func hitscan(dir: Vector3, length: float) -> Dictionary:
	var origin := camera.global_position
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * length, HIT_MASK)
	q.exclude = [player.get_rid()] if player else []
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		hit = {"miss_end": origin + dir * minf(length, 60.0)}
	return hit


## Aplica daño a lo que haya golpeado el rayo (enemigo, diana o pared). fx = perfil de impacto
## (Gore.PROFILES); vacío = el del arma actual.
func damage_hit(hit: Dictionary, amount: float, fx := "") -> void:
	if not hit.has("collider"):
		return
	var col: Object = hit["collider"]
	var pos: Vector3 = hit["position"]
	if col is Enemy:
		var res: Dictionary = (col as Enemy).apply_damage(amount, pos, int(hit.get("shape", 0)))
		_report(col, res, pos, fx if fx != "" else weapon().id)
		return
	if col and col.has_method("on_hit"):
		if col.on_hit():
			target_hit.emit(col)
	if Gore.instance:
		Gore.instance.world_hit(pos, hit.get("normal", Vector3.UP), fx if fx != "" else weapon().id)


## Daño en área (explosiones). Ignora escudos.
func area_damage(center: Vector3, radius: float, amount: float, fx := "") -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		var d := en.global_position.distance_to(center)
		if d <= radius + en.radius:
			var res := en.apply_area_damage(amount * (1.0 - 0.5 * clampf(d / radius, 0.0, 1.0)), center)
			var c := en.global_position + Vector3(0, 0.9, 0)
			_report(en, res, c + (center - c).limit_length(en.radius), fx if fx != "" else weapon().id, center)
	for t in get_tree().get_nodes_in_group("targets"):
		if (t as Node3D).global_position.distance_to(center) <= radius and t.on_hit():
			target_hit.emit(t)


## Avisa de cada golpe que ha hecho daño (partidas en grupo): recibe lo mismo que _report.
var relay := Callable()


## at/fx: dónde y con qué perfil se dibuja el impacto (sin `at`, no se dibuja). from = de dónde
## viene el golpe (por defecto, de la cámara).
func _report(col: Object, res: Dictionary, at := Vector3.INF, fx := "", from := Vector3.INF) -> void:
	if res.get("dealt", 0.0) > 0.0:
		if relay.is_valid():
			relay.call(col, res, at, fx, from)
		if at != Vector3.INF and Gore.instance and col is Enemy:
			var source := camera.global_position if from == Vector3.INF else from
			Gore.instance.hit(col, at, source, fx, res)
			var toward := aim_dir() if from == Vector3.INF else (at - from).normalized()
			if Wounds.instance:
				Wounds.instance.hit(col, at, source, toward, fx, res)
			if Dismember.instance:
				Dismember.instance.hit(col, at, source, toward, fx, res)
		damage_dealt += res["dealt"]
		enemy_hit.emit(col, res["dealt"], res.get("crit", false))
		target_hit.emit(col)
	if res.get("killed", false):
		enemy_killed.emit(col)


## Ataque cuerpo a cuerpo: golpea a los enemigos delante, dentro de `reach` metros y de un
## arco de `arc_deg` grados alrededor de la mira (sin atravesar paredes). push empuja al
## enemigo hacia atrás (m/s) y stagger lo aturde ese tiempo (interrumpe ataques si puede).
## Devuelve los enemigos golpeados.
func melee_sweep(reach: float, arc_deg: float, damage: float, push := 0.0, stagger := 0.0, fx := "") -> Array:
	var out := []
	if player:
		damage *= player.melee_upgrade
	var eye := camera.global_position
	var fwd := aim_dir()
	var cos_arc := cos(deg_to_rad(arc_deg * 0.5))
	var space := get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		var c := en.global_position + Vector3(0, 0.9, 0)
		var to := c - eye
		var d := to.length() - en.radius
		if d > reach:
			continue
		# Muy cerca siempre cuenta; si no, tiene que estar dentro del arco.
		if d > 0.6 and to.normalized().dot(fwd) < cos_arc:
			continue
		var q := PhysicsRayQueryParameters3D.create(eye, c, LAYER_WORLD)
		if not space.intersect_ray(q).is_empty():
			continue
		var hit_at := eye + to.normalized() * maxf(to.length() - en.radius, 0.3)
		_report(en, en.apply_area_damage(damage, hit_at), hit_at, fx if fx != "" else weapon().id)
		if push > 0.0 or stagger > 0.0:
			var flat := Vector3(to.x, 0, to.z).normalized()
			en.knockback(flat * push + Vector3.UP * push * 0.25, stagger)
		out.append(en)
	for t in get_tree().get_nodes_in_group("targets"):
		var tp := (t as Node3D).global_position
		if tp.distance_to(eye) <= reach + 0.5 and (tp - eye).normalized().dot(fwd) > cos_arc and t.on_hit():
			target_hit.emit(t)
	return out


## Trazadora corta desde el arma hasta el impacto.
func tracer(hit: Dictionary, color: Color) -> void:
	if _tracers.is_empty():
		return
	var to: Vector3 = hit.get("position", hit.get("miss_end", camera.global_position))
	var from := camera.global_position + camera.global_transform.basis * Vector3(0.14, -0.12, -1.3)  # empieza lejos de la cámara para no tapar el punto de mira
	var len := from.distance_to(to)
	if len < 0.5:
		return
	var mi := _tracers[_tracer_next]
	_tracer_life[_tracer_next] = 0.05
	_tracer_next = (_tracer_next + 1) % TRACERS
	var key := color.to_html()
	if not _tracer_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(color, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tracer_mats[key] = m
	mi.material_override = _tracer_mats[key]
	mi.global_transform = Transform3D(Basis.looking_at(to - from, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT), (from + to) * 0.5)
	mi.scale = Vector3(1, 1, len)
	mi.visible = true
