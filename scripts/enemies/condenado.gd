class_name Condenado
extends Enemy
## SOLDADO HUMANOIDE. Enemigo de asalto.
## Soldado mecánico poseído: armadura negra oxidada, ojos rojos, costillas demoníacas al
## aire y un cañón en el brazo derecho.
## Se acerca hasta 7-14 m y se mueve de lado sin parar, también mientras dispara. El cañón se
## pone al rojo 0,55 s (aviso) y suelta una ráfaga de 5 proyectiles; entre ráfagas pasan 1,5 s.
## Punto débil: la cabeza.

enum State { MOVE, AIM, BURST, RELOAD }

const SPEED := 4.0
const NEAR := 7.0
const FAR := 14.0
const AIM_TIME := 0.55
const SHOTS := 5
const SHOT_GAP := 0.11
const BURST_PAUSE := 1.5          # del último disparo al primero de la ráfaga siguiente (aviso incluido)
const FIRE_MOVE := 0.7            # parte de su velocidad que conserva mientras dispara
const PROJ_SPEED := 30.0
const PROJ_DAMAGE := 5.0
const SPREAD := 0.025

var state := State.MOVE
var timer := 0.0
var cooldown := 0.8
var shots_left := 0
var strafe := 1.0
var strafe_timer := 0.0
var _alerted := false

var _leg_l: Node3D
var _leg_r: Node3D
var _arm_gun: Node3D
var _arm_l: Node3D
var _muzzle_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _muzzle: Node3D


func _build() -> void:
	accel = 30.0
	biological = false
	enemy_name = "Soldado humanoide"
	max_health = 100.0
	boost_priority = 2
	color = Color(0.9, 0.2, 0.1)
	radius = 0.5
	death_sound = "mech_death"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.55
	add_shape(cap, Vector3(0, 0.78, 0))
	var head := BoxShape3D.new()
	head.size = Vector3(0.36, 0.36, 0.36)
	weak_shape = add_shape(head, Vector3(0, 1.72, 0))

	var armor := make_mat(Color(0.13, 0.11, 0.1), 0.05, 0.6, 0.65)
	var rust := make_mat(Color(0.32, 0.14, 0.07), 0.05, 0.3, 0.9)
	var flesh := make_mat(Color(0.45, 0.04, 0.04), 0.35)
	_eye_mat = glow_mat(Color(1, 0.08, 0.02), 2.5)
	_muzzle_mat = glow_mat(Color(1, 0.35, 0.05), 0.4)

	# Piernas (pivote en la cadera, para la animación al andar).
	_leg_l = add_pivot(Vector3(-0.17, 0.85, 0))
	_leg_r = add_pivot(Vector3(0.17, 0.85, 0))
	for leg in [_leg_l, _leg_r]:
		add_mesh(box(Vector3(0.2, 0.45, 0.22)), Vector3(0, -0.22, 0), armor, leg)
		add_mesh(box(Vector3(0.17, 0.42, 0.18)), Vector3(0, -0.62, 0.02), rust, leg)
		add_mesh(box(Vector3(0.22, 0.08, 0.3)), Vector3(0, -0.84, -0.04), armor, leg)
	# Torso con costillas demoníacas al descubierto.
	add_mesh(box(Vector3(0.56, 0.62, 0.34)), Vector3(0, 1.2, 0), armor)
	add_mesh(box(Vector3(0.3, 0.36, 0.06)), Vector3(0, 1.22, -0.18), flesh)
	for y in [1.1, 1.22, 1.34]:
		add_mesh(box(Vector3(0.34, 0.035, 0.05)), Vector3(0, y, -0.21), rust)
	add_mesh(box(Vector3(0.62, 0.14, 0.38)), Vector3(0, 1.5, 0), rust)  # hombreras
	# Cabeza: casco con ranura de ojos rojos y dos cuernos cortos.
	add_mesh(box(Vector3(0.34, 0.34, 0.34)), Vector3(0, 1.72, 0), armor)
	add_mesh(box(Vector3(0.07, 0.05, 0.03)), Vector3(-0.08, 1.75, -0.18), _eye_mat)
	add_mesh(box(Vector3(0.07, 0.05, 0.03)), Vector3(0.08, 1.75, -0.18), _eye_mat)
	add_mesh(prism(Vector3(0.07, 0.18, 0.07)), Vector3(-0.15, 1.94, 0.02), rust)
	add_mesh(prism(Vector3(0.07, 0.18, 0.07)), Vector3(0.15, 1.94, 0.02), rust)
	# Brazo izquierdo.
	_arm_l = add_pivot(Vector3(-0.36, 1.45, 0))
	add_mesh(box(Vector3(0.15, 0.55, 0.16)), Vector3(0, -0.28, 0), armor, _arm_l)
	add_mesh(box(Vector3(0.13, 0.12, 0.13)), Vector3(0, -0.6, 0), flesh, _arm_l)
	# Brazo derecho = cañón (apunta hacia delante).
	_arm_gun = add_pivot(Vector3(0.38, 1.4, 0))
	add_mesh(box(Vector3(0.18, 0.2, 0.3)), Vector3(0, -0.06, -0.08), armor, _arm_gun)
	var barrel := add_mesh(cylinder(0.07, 0.09, 0.55), Vector3(0, -0.06, -0.45), rust, _arm_gun)
	barrel.rotation.x = PI / 2.0
	add_mesh(cylinder(0.05, 0.05, 0.04), Vector3(0, -0.06, -0.74), _muzzle_mat, _arm_gun).rotation.x = PI / 2.0
	_muzzle = add_pivot(Vector3(0, -0.06, -0.8), _arm_gun)


func _ai(delta: float) -> void:
	cooldown -= delta
	strafe_timer -= delta
	if strafe_timer <= 0.0 or (is_on_wall() and strafe_timer < 2.0):
		strafe = -strafe
		strafe_timer = randf_range(3.0, 4.5)  # cambia de lado pocas veces: se le puede leer
	var sees := can_see_player()
	if sees and not _alerted:
		_alerted = true
		Sfx.play("mech_alert", randf_range(0.9, 1.1), -6.0)
	var to_p := player.global_position - global_position
	to_p.y = 0
	var dist := to_p.length()
	var fwd := to_p.normalized() if dist > 0.1 else Vector3.FORWARD

	var move := Vector3.ZERO
	if sees:
		face(fwd, delta * 8.0)
		var side := fwd.cross(Vector3.UP) * strafe
		if dist > FAR:
			move = chase_dir(delta)
		elif dist < NEAR:
			move = open_dir((-fwd + side * 0.6).normalized(), delta)
		else:
			move = open_dir(side, delta)
	else:
		move = hunt_dir(delta)
		face(move, delta * 6.0)
	move = spread_out(move, delta)
	var slow := FIRE_MOVE if state == State.AIM or state == State.BURST else 1.0
	velocity.x = move.x * SPEED * slow
	velocity.z = move.z * SPEED * slow

	match state:
		State.MOVE:
			set_glow(_muzzle_mat, Color(1, 0.35, 0.05) * 0.4)
			_arm_gun.rotation.x = lerpf(_arm_gun.rotation.x, 0.0, delta * 8.0)
			if cooldown <= 0.0 and sees and dist < 32.0:
				state = State.AIM
				timer = AIM_TIME
				attacks_started += 1
				Sfx.play("warn", 1.2, -8.0)
		State.AIM:
			timer -= delta
			var k := 1.0 - timer / AIM_TIME
			set_glow(_muzzle_mat, Color(1, 0.3, 0.05) * (0.5 + k * 4.0))  # aviso: el cañón se pone al rojo
			_arm_gun.rotation.x = _aim_pitch()
			if timer <= 0.0:
				state = State.BURST
				shots_left = SHOTS
				timer = 0.0
		State.BURST:
			_arm_gun.rotation.x = _aim_pitch()
			timer -= delta * boost
			if timer <= 0.0:
				_shoot()
				shots_left -= 1
				timer += SHOT_GAP
				if shots_left <= 0:
					state = State.RELOAD
					timer = BURST_PAUSE - AIM_TIME
		State.RELOAD:
			# Baja el cañón y recarga (ventana para atacarle).
			set_glow(_muzzle_mat, Color(1, 0.35, 0.05) * 0.2)
			_arm_gun.rotation.x = lerpf(_arm_gun.rotation.x, -0.7, delta * 6.0)
			timer -= delta * boost
			if timer <= 0.0:
				state = State.MOVE
				cooldown = 0.0
	_animate(delta)


func _aim_pitch() -> float:
	var d := aim_target() - _arm_gun.global_position
	return atan2(d.y, Vector2(d.x, d.z).length())


func _shoot() -> void:
	if EnemyProjectiles.instance == null:
		return
	var from := _muzzle.global_position
	var dir := (aim_target() - from).normalized()
	var s := SPREAD / boost
	dir = (dir + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))).normalized()
	EnemyProjectiles.instance.spawn(from, dir * PROJ_SPEED, PROJ_DAMAGE, "bullet")
	Sfx.play("mech_shot", randf_range(0.9, 1.1), -5.0)
	_arm_gun.position.z = 0.08  # retroceso del brazo


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var swing := sin(anim_time * 10.0) * clampf(spd / SPEED, 0.0, 1.0) * 0.6
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.6
	bob.y = absf(sin(anim_time * 10.0)) * 0.04 * clampf(spd / SPEED, 0.0, 1.0)
	_arm_gun.position.z = move_toward(_arm_gun.position.z, 0.0, delta * 0.8)


## Puño: corta la ráfaga o el apuntado y vuelve a moverse.
func _on_interrupt() -> bool:
	var was := state == State.AIM or state == State.BURST
	state = State.MOVE
	timer = 0.0
	return was
