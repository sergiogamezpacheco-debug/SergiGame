class_name Calavera
extends Enemy
## CALAVERA VOLADORA. Combate aéreo.
## Cráneo demoníaco con cuernos de metal, ojos rojos y propulsores infernales. Dentro de la
## mandíbula brilla un núcleo de energía: es su punto débil (daño x2,5).
## Vuela en círculos a tu alrededor (10-15 m), cambia de altura cada pocos segundos y, si una
## pared le tapa la vista, sube y se acerca. Para disparar abre la mandíbula y el núcleo se
## enciende 0,6 s (aviso); luego lanza una bola de fuego lenta que explota al chocar.
## Se esquiva apartándose: la bola va hacia donde estabas.

enum State { FLY, CHARGE, RECOVER }

const SPEED := 6.5
const ORBIT_MIN := 10.0
const ORBIT_MAX := 15.0
const HEIGHT_MIN := 3.0
const HEIGHT_MAX := 7.0
const CHARGE_TIME := 0.6
const RECOVER_TIME := 0.4
const COOLDOWN_MIN := 2.0
const COOLDOWN_MAX := 3.0
const FIREBALL_SPEED := 15.0
const FIREBALL_DAMAGE := 14.0

var state := State.FLY
var timer := 0.0
var cooldown := 1.2
var orbit_dir := 1.0
var height := 5.0
var _height_timer := 0.0
var _blind := 0.0
var fireballs := 0

var _jaw: Node3D
var _core_mat: StandardMaterial3D
var _flame_mat: StandardMaterial3D
var _flames: Array[Node3D] = []


func _build() -> void:
	accel = 10.0  # vuelo fluido: gira en curva, sin quiebros
	biological = false
	enemy_name = "Calavera voladora"
	max_health = 90.0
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
	add_mesh(box(Vector3(0.5, 0.14, 0.4)), Vector3(0, 0.5, 0.05), metal)
	add_mesh(sphere(0.1), Vector3(-0.17, 0.12, -0.42), eye)
	add_mesh(sphere(0.1), Vector3(0.17, 0.12, -0.42), eye)
	add_mesh(prism(Vector3(0.12, 0.12, 0.05)), Vector3(0, -0.02, -0.46), metal).rotation.x = PI
	# Núcleo de energía dentro de la boca (punto débil).
	add_mesh(sphere(0.18), Vector3(0, -0.22, -0.36), _core_mat)
	# Mandíbula (se abre para disparar).
	_jaw = add_pivot(Vector3(0, -0.2, 0.15))
	add_mesh(box(Vector3(0.48, 0.12, 0.56)), Vector3(0, -0.1, -0.3), bone, _jaw)
	for x in [-0.15, -0.05, 0.05, 0.15]:
		add_mesh(box(Vector3(0.05, 0.07, 0.05)), Vector3(x, -0.01, -0.55), bone, _jaw)
	# Cuernos de metal.
	for sx in [-1.0, 1.0]:
		var h := add_mesh(cylinder(0.02, 0.08, 0.55), Vector3(sx * 0.38, 0.45, 0.05), metal)
		h.rotation = Vector3(0.3, 0, -sx * 0.7)
		var tip := add_mesh(cylinder(0.0, 0.03, 0.25), Vector3(sx * 0.58, 0.72, 0.15), metal)
		tip.rotation = Vector3(0.6, 0, -sx * 0.2)
	# Propulsores con llamas.
	for p in [Vector3(-0.32, -0.15, 0.32), Vector3(0.32, -0.15, 0.32), Vector3(0, -0.35, 0.25)]:
		add_mesh(cylinder(0.09, 0.12, 0.22), p, metal)
		var f := add_pivot(p + Vector3(0, -0.2, 0))
		add_mesh(cylinder(0.08, 0.0, 0.3), Vector3.ZERO, _flame_mat, f).rotation.x = PI
		_flames.append(f)


func vulnerable_multiplier() -> float:
	return 1.0


func _ai(delta: float) -> void:
	cooldown -= delta
	_height_timer -= delta
	if _height_timer <= 0.0:
		# Cambio de altura claro: al menos 2 m respecto a la anterior.
		var h := randf_range(HEIGHT_MIN, HEIGHT_MAX)
		if absf(h - height) < 2.0:
			h = HEIGHT_MIN + randf() * 0.8 if height > (HEIGHT_MIN + HEIGHT_MAX) * 0.5 else HEIGHT_MAX - randf() * 0.8
		height = h
		_height_timer = randf_range(2.0, 3.5)
		if randf() < 0.15:
			orbit_dir = -orbit_dir
	var sees := can_see_player()
	_blind = 0.0 if sees else _blind + delta
	var to_p := player_target() - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var fwd := flat.normalized() if dist > 0.1 else Vector3.FORWARD
	face(fwd, delta * 6.0)
	rotation.x = lerpf(rotation.x, -atan2(to_p.y, maxf(dist, 0.1)) * 0.6, delta * 5.0)

	# Vuelo: rodea al jugador manteniendo la distancia y cambia de altura.
	var want := fwd.cross(Vector3.UP) * orbit_dir
	if not aware:
		want = Vector3.ZERO
	elif _blind > 1.2:
		want = go_to_dir(last_seen_pos if time_since_seen < 6.0 else player.global_position, delta)
	elif dist > ORBIT_MAX:
		want += fwd * 1.2
	elif dist < ORBIT_MIN:
		want -= fwd * 1.2
	if is_on_wall():
		want += get_wall_normal()
		orbit_dir = -orbit_dir if randf() < 0.02 else orbit_dir
	var vel := want.normalized() * SPEED if want.length() > 0.01 else Vector3.ZERO
	var climb := height + (4.0 if _blind > 1.0 or stuck_time > 0.5 else 0.0)
	vel.y = clampf((player.global_position.y + climb - global_position.y) * 1.2, -3.5, 3.5)
	vel = _keep_inside(vel)
	var slow := 0.35 if state == State.CHARGE else 1.0
	velocity = Vector3(vel.x * slow, vel.y, vel.z * slow)

	match state:
		State.FLY:
			_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.0, delta * 8.0)
			set_glow(_core_mat, Color(1, 0.3, 0.05) * 1.5)
			if cooldown <= 0.0 and sees and dist < 30.0:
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
				_fire()
				state = State.RECOVER
				timer = RECOVER_TIME
		State.RECOVER:
			timer -= delta
			if timer <= 0.0:
				state = State.FLY
				cooldown = randf_range(COOLDOWN_MIN, COOLDOWN_MAX)
	# Llamas de los propulsores (parpadean).
	var fl := 0.8 + 0.4 * sin(anim_time * 40.0)
	for f in _flames:
		f.scale = Vector3(1, fl, 1)
	bob.y = sin(anim_time * 3.0) * 0.12


func _fire() -> void:
	fireballs += 1
	Sfx.play("fireball", randf_range(0.9, 1.1), -2.0)
	if EnemyProjectiles.instance == null:
		return
	var from := global_transform * Vector3(0, -0.22, -0.7)
	var dir := (player_target() - from).normalized()
	EnemyProjectiles.instance.spawn(from, dir * FIREBALL_SPEED, FIREBALL_DAMAGE, "fireball")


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


## Puño: cancela la bola de fuego que estaba cargando.
func _on_interrupt() -> bool:
	var was := state == State.CHARGE
	state = State.FLY
	timer = 0.0
	return was
