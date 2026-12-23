class_name Calavera
extends Enemy
## DRON DE APOYO INFERNAL. Apoyo aéreo.
## Cráneo demoníaco con cuernos de metal, ojos rojos y propulsores infernales. Dentro de la
## mandíbula brilla un núcleo de energía: es su punto débil (daño x2,5).
##  - APOYO: potencia a UN aliado a menos de 12 m (rayo y anillo dorados): ataca un 20 % más
##    rápido y con un 20 % más de precisión. Prefiere al Blindado, luego al Francotirador, al
##    Soldado y al Cazador. Se corta al matar al Dron, al golpearlo o al separarlos.
##  - RÁFAGA: abre la mandíbula, el núcleo se enciende 0,6 s (aviso) y dispara 3 proyectiles.
## Flota rodeándote a 9-15 m, sin alejarse mucho de sus aliados.

enum State { FLY, CHARGE, BURST }

const SPEED := 4.0
const ORBIT_MIN := 9.0
const ORBIT_MAX := 15.0
const HEIGHT_MIN := 2.8
const HEIGHT_MAX := 5.5
const CHARGE_TIME := 0.6
const SHOTS := 3
const SHOT_GAP := 0.14
const COOLDOWN_MIN := 1.8
const COOLDOWN_MAX := 2.4
const PROJ_SPEED := 24.0
const PROJ_DAMAGE := 5.0
const SPREAD := 0.02
const BOOST := 1.2
const BOOST_RANGE := 12.0

var state := State.FLY
var timer := 0.0
var cooldown := 1.2
var orbit_dir := 1.0
var height := 4.0
var ally: Enemy = null          # a quien está potenciando
var shots_left := 0
var shots := 0
var _height_timer := 0.0
var _blind := 0.0
var _support_timer := 0.0
var _friend: Enemy = null       # aliado más cercano, para acompañarlo

var _jaw: Node3D
var _core_mat: StandardMaterial3D
var _flame_mat: StandardMaterial3D
var _flames: Array[Node3D] = []
var _beam: MeshInstance3D
var _ring: MeshInstance3D


func _build() -> void:
	accel = 8.0  # vuelo fluido: gira en curva, sin quiebros
	biological = false
	enemy_name = "Dron de apoyo infernal"
	max_health = 40.0
	color = Color(1, 0.35, 0.05)
	radius = 0.55
	uses_gravity = false
	crit_multiplier = 2.5
	death_sound = "creature_death"
	death_time = 0.9
	var skull := SphereShape3D.new()
	skull.radius = 0.5
	add_shape(skull, Vector3(0, 0.1, 0))
	var core := SphereShape3D.new()
	core.radius = 0.2
	weak_shape = add_shape(core, Vector3(0, -0.22, -0.38))

	var bone := make_mat(Color(0.62, 0.56, 0.48), 0.04, 0.0, 0.8)
	var metal := make_mat(Color(0.14, 0.13, 0.13), 0.05, 0.8, 0.4)
	_core_mat = glow_mat(Color(1, 0.3, 0.05), 1.5)
	_flame_mat = glow_mat(Color(1, 0.4, 0.05), 3.0)
	var eye := glow_mat(Color(1, 0.05, 0.02), 3.0)
	# Cráneo, cuencas con ojos rojos y placas de metal atornilladas.
	add_mesh(sphere(0.48), Vector3(0, 0.12, 0), bone)
	var plate := add_part("plate", Vector3(0, 0.5, 0.05))
	add_mesh(box(Vector3(0.5, 0.14, 0.4)), Vector3.ZERO, metal, plate)
	add_mesh(sphere(0.1), Vector3(-0.17, 0.12, -0.42), eye)
	add_mesh(sphere(0.1), Vector3(0.17, 0.12, -0.42), eye)
	add_mesh(prism(Vector3(0.12, 0.12, 0.05)), Vector3(0, -0.02, -0.46), metal).rotation.x = PI
	# Núcleo de energía dentro de la boca (punto débil).
	add_mesh(sphere(0.18), Vector3(0, -0.22, -0.36), _core_mat)
	# Mandíbula (se abre para disparar).
	_jaw = add_part("jaw", Vector3(0, -0.2, 0.15))
	add_mesh(box(Vector3(0.48, 0.12, 0.56)), Vector3(0, -0.1, -0.3), bone, _jaw)
	for x in [-0.15, -0.05, 0.05, 0.15]:
		add_mesh(box(Vector3(0.05, 0.07, 0.05)), Vector3(x, -0.01, -0.55), bone, _jaw)
	# Cuernos de metal.
	for sx in [-1.0, 1.0]:
		var horn := add_part("horn_l" if sx < 0.0 else "horn_r", Vector3(sx * 0.3, 0.32, 0.0))
		var h := add_mesh(cylinder(0.02, 0.08, 0.55), Vector3(sx * 0.38, 0.45, 0.05) - horn.position, metal, horn)
		h.rotation = Vector3(0.3, 0, -sx * 0.7)
		var tip := add_mesh(cylinder(0.0, 0.03, 0.25), Vector3(sx * 0.58, 0.72, 0.15) - horn.position, metal, horn)
		tip.rotation = Vector3(0.6, 0, -sx * 0.2)
	# Propulsores con llamas.
	for p in [Vector3(-0.32, -0.15, 0.32), Vector3(0.32, -0.15, 0.32), Vector3(0, -0.35, 0.25)]:
		var thr := add_part("thruster_%d" % _flames.size(), p)
		add_mesh(cylinder(0.09, 0.12, 0.22), Vector3.ZERO, metal, thr)
		var f := add_pivot(p + Vector3(0, -0.2, 0))
		add_mesh(cylinder(0.08, 0.0, 0.3), Vector3.ZERO, _flame_mat, f).rotation.x = PI
		_flames.append(f)
	# Enlace de apoyo: rayo dorado hasta el aliado y anillo a sus pies.
	_beam = make_laser(Color(1, 0.75, 0.15))
	_ring = make_laser(Color(1, 0.75, 0.15))
	var tm := TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 4
	_ring.mesh = tm
	_declare_cuts()


const GROUND_TILT := 0.55
var grounded := false            # sin propulsores suficientes: está en el suelo


func _declare_cuts() -> void:
	body_zone = {"node": visual, "a": Vector3(0, 0.12, 0), "b": Vector3(0, 0.1, 0), "r": 0.42}
	add_cut("plate", parts["plate"], Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), 0.16, 0.4)
	# La mandíbula es su sistema de ataque; el núcleo se queda a la vista.
	add_cut("jaw", parts["jaw"], Vector3(0, -0.1, -0.1), Vector3(0, -0.1, -0.5), 0.17, 0.5,
		{"stump": Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.06, 0)), "stump_r": 0.09})
	for s: String in ["l", "r"]:
		var sx := -1.0 if s == "l" else 1.0
		add_cut("horn_" + s, parts["horn_" + s], Vector3(sx * 0.03, 0.05, 0.02), Vector3(sx * 0.28, 0.4, 0.15), 0.12, 0.35,
			{"stump": Transform3D(Basis(Vector3.BACK, -sx * 0.7), Vector3(sx * -0.02, -0.02, 0.0)), "stump_r": 0.065, "mass": 2.0})
	for i in 3:
		add_cut("thruster_%d" % i, parts["thruster_%d" % i], Vector3(0, 0.05, 0), Vector3(0, -0.15, 0), 0.15, 0.42,
			{"stump": Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.03, 0)), "stump_r": 0.08, "mass": 2.0})


func thrusters() -> int:
	return int(has_limb("thruster_0")) + int(has_limb("thruster_1")) + int(has_limb("thruster_2"))


func can_shoot() -> bool:
	return has_limb("jaw")


## Los cuernos son las antenas del enlace: con uno le basta.
func can_boost() -> bool:
	return has_limb("horn_l") or has_limb("horn_r")


## Con dos propulsores vuela escorado y más lento; con uno o ninguno cae al suelo.
func _on_limb_lost(_id: String) -> void:
	for i in 3:
		_flames[i].visible = has_limb("thruster_%d" % i) and thrusters() > 1
	if not can_shoot():
		state = State.FLY
		set_glow(_core_mat, Color(1, 0.3, 0.05) * 0.6)
	if not can_boost():
		_release()
	if thrusters() < 2 and not grounded:
		grounded = true
		uses_gravity = true
		mobility = 0.0
		Sfx.play("mech_death", 1.5, -6.0)


## Hacia dónde se escora al perder un propulsor.
func _lean() -> float:
	if grounded:
		return GROUND_TILT if has_limb("thruster_1") else -GROUND_TILT
	if thrusters() == 3:
		return 0.0
	return 0.3 if not has_limb("thruster_0") else (-0.3 if not has_limb("thruster_1") else 0.12)


func _ai(delta: float) -> void:
	cooldown -= delta
	_height_timer -= delta
	if _height_timer <= 0.0:
		# Cambio de altura claro, arriba o abajo.
		var mid := (HEIGHT_MIN + HEIGHT_MAX) * 0.5
		height = randf_range(HEIGHT_MIN, HEIGHT_MIN + 0.6) if height > mid else randf_range(HEIGHT_MAX - 0.6, HEIGHT_MAX)
		_height_timer = randf_range(3.0, 4.5)
	_update_support(delta)
	var sees := can_see_player()
	_blind = 0.0 if sees else _blind + delta
	var to_p := player_target() - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var fwd := flat.normalized() if dist > 0.1 else Vector3.FORWARD
	face(fwd, delta * 6.0)
	rotation.x = lerpf(rotation.x, -atan2(to_p.y, maxf(dist, 0.1)) * 0.6, delta * 5.0)
	if grounded:
		# Sin empuje: cae y se queda donde esté.
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_fly(delta, fwd, dist)
	visual.rotation.z = lerpf(visual.rotation.z, _lean() + (sin(anim_time * 11.0) * 0.05 if thrusters() < 3 else 0.0), minf(delta * 6.0, 1.0))

	match state:
		State.FLY:
			_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.0, delta * 8.0)
			set_glow(_core_mat, Color(1, 0.3, 0.05) * (1.5 if can_shoot() else 0.6))
			if can_shoot() and cooldown <= 0.0 and sees and dist < 30.0:
				state = State.CHARGE
				timer = CHARGE_TIME
				attacks_started += 1
				Sfx.play("skull_cackle", randf_range(0.9, 1.1), -4.0)
		State.CHARGE:
			# Aviso: abre la mandíbula y el núcleo se enciende cada vez más.
			timer -= delta
			var k := 1.0 - timer / CHARGE_TIME
			_jaw.rotation.x = lerpf(0.0, 0.6, k)
			set_glow(_core_mat, Color(1, 0.4, 0.05) * (1.5 + k * 5.0))
			if timer <= 0.0:
				state = State.BURST
				shots_left = SHOTS
				timer = 0.0
		State.BURST:
			timer -= delta
			if timer <= 0.0:
				_fire()
				shots_left -= 1
				timer += SHOT_GAP
				if shots_left <= 0:
					state = State.FLY
					cooldown = randf_range(COOLDOWN_MIN, COOLDOWN_MAX)
	# Llamas de los propulsores (parpadean).
	var fl := 0.8 + 0.4 * sin(anim_time * 40.0)
	for f in _flames:
		f.scale = Vector3(1, fl, 1)
	bob.y = sin(anim_time * 3.0) * 0.12 if not grounded else 0.0


## Vuelo: rodea al jugador manteniendo la distancia y acompaña a sus aliados.
func _fly(delta: float, fwd: Vector3, dist: float) -> void:
	var want := fwd.cross(Vector3.UP) * orbit_dir
	if not aware:
		want = Vector3.ZERO
	elif _blind > 1.2:
		want = go_to_dir(last_seen_pos if time_since_seen < 6.0 else player.global_position, delta)
	elif dist > ORBIT_MAX:
		want += fwd * 1.2
	elif dist < ORBIT_MIN:
		want -= fwd * 1.2
	elif is_instance_valid(_friend) and _friend.alive:
		var to_f := _friend.global_position - global_position
		to_f.y = 0.0
		if to_f.length() > BOOST_RANGE * 0.6:
			want = want * 0.4 + to_f.normalized()
	if is_on_wall():
		want += get_wall_normal()
		if _turn_timer <= 0.0:
			orbit_dir = -orbit_dir
			_turn_timer = 2.0
	_turn_timer -= delta
	want = spread_out(want.normalized() if want.length() > 0.01 else Vector3.ZERO, delta)
	var vel := want * SPEED
	var climb := height + (4.0 if _blind > 1.0 or stuck_time > 0.5 else 0.0)
	vel.y = clampf((player.global_position.y + climb - global_position.y) * 1.2, -2.5, 2.5)
	vel = _keep_inside(vel)
	var slow := (1.0 if state == State.FLY else 0.4) * (1.0 if thrusters() == 3 else 0.6)
	# La subida también es gradual y entre las dos no pasa de su velocidad.
	_climb = move_toward(_climb, vel.y, 4.0 * delta)
	var h := Vector2(vel.x, vel.z).limit_length(sqrt(SPEED * SPEED - _climb * _climb)) * slow
	velocity = Vector3(h.x, _climb, h.y)


var _turn_timer := 0.0
var _climb := 0.0


## Mantiene un único enlace. Busca aliado cada 0,4 s; el enlace se dibuja en cada paso.
func _update_support(delta: float) -> void:
	if not is_instance_valid(ally):
		ally = null
	_support_timer -= delta
	if not can_boost():
		_friend = null
		return
	if _support_timer <= 0.0:
		_support_timer = 0.4
		if ally and not _can_support(ally):
			_release()
		_friend = ally
		if ally == null:
			var best := -INF
			var near := INF
			for n in get_tree().get_nodes_in_group("enemies"):
				var e := n as Enemy
				if e == null or e == self or e.boost_priority <= 0:
					continue
				var d := global_position.distance_to(e.global_position)
				if d < near:
					near = d
					_friend = e
				if e.booster == null and float(e.boost_priority) - d * 0.05 > best and _can_support(e):
					best = float(e.boost_priority) - d * 0.05
					ally = e
			if ally:
				ally.set_boost(self, BOOST)
				_friend = ally
				Sfx.play("mech_alert", 1.6, -8.0)
	if ally and ally.alive:
		set_laser(_beam, global_position + Vector3(0, -0.2, 0), ally.eye_position(), 0.045 + 0.02 * sin(anim_time * 12.0))
		_ring.visible = true
		_ring.global_position = ally.global_position + Vector3(0, 0.08, 0)
		var r := ally.radius + 0.45
		_ring.scale = Vector3(r, 0.3, r)
	else:
		_release()


func _can_support(e: Enemy) -> bool:
	if not is_instance_valid(e) or not e.alive or global_position.distance_to(e.global_position) > BOOST_RANGE:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position, e.eye_position(), WeaponController.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _release() -> void:
	if is_instance_valid(ally) and ally.booster == self:
		ally.set_boost(null, 1.0)
	ally = null
	_beam.visible = false
	_ring.visible = false


func _fire() -> void:
	shots += 1
	Sfx.play("mech_shot", randf_range(1.2, 1.35), -4.0)
	if EnemyProjectiles.instance == null:
		return
	var from := global_transform * Vector3(0, -0.22, -0.7)
	var dir := (aim_target() - from).normalized() + Vector3(randf_range(-SPREAD, SPREAD), randf_range(-SPREAD, SPREAD), randf_range(-SPREAD, SPREAD))
	EnemyProjectiles.instance.spawn(from, dir.normalized() * PROJ_SPEED, PROJ_DAMAGE, "bullet")


## Se mantiene dentro del mapa (caja de los puntos de aparición, con margen) y por encima del suelo.
func _keep_inside(vel: Vector3) -> Vector3:
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for p: Vector3 in Arena.spawn_list:
		lo = Vector3(minf(lo.x, p.x), 0, minf(lo.z, p.z))
		hi = Vector3(maxf(hi.x, p.x), 0, maxf(hi.z, p.z))
	var m := 6.0
	if global_position.x < lo.x - m:
		vel.x = SPEED
	elif global_position.x > hi.x + m:
		vel.x = -SPEED
	if global_position.z < lo.z - m:
		vel.z = SPEED
	elif global_position.z > hi.z + m:
		vel.z = -SPEED
	return vel


## Al morir los propulsores se apagan y cae dando vueltas.
func _death_anim(k: float) -> void:
	visual.rotation.z = k * 4.0
	visual.rotation.x = k * 1.5
	for f in _flames:
		f.visible = false
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k)


func _on_death() -> void:
	_release()


func _exit_tree() -> void:
	if _beam:
		_release()


## Golpe cuerpo a cuerpo: cancela la ráfaga y corta el enlace un par de segundos.
func _on_interrupt() -> bool:
	var was := state != State.FLY
	state = State.FLY
	timer = 0.0
	_release()
	_support_timer = 2.0
	return was
