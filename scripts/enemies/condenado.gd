class_name Condenado
extends Enemy
## SOLDADO HUMANOIDE. Enemigo de asalto.
## Encapuchado con máscara de calavera y un ojo ámbar, capa raída, chaleco con cargadores y un
## fusil corto con silenciador en la mano derecha.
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

	var cloak := make_mat(Color(0.17, 0.17, 0.2), 0.05, 0.0, 0.95)
	var cloth := make_mat(Color(0.25, 0.25, 0.3), 0.05, 0.0, 0.95)
	var black := make_mat(Color(0.045, 0.045, 0.055), 0.03, 0.2, 0.7)
	var strap := make_mat(Color(0.38, 0.38, 0.44), 0.05, 0.1, 0.8)
	var bone := make_mat(Color(0.86, 0.84, 0.78), 0.12, 0.0, 0.8)
	_eye_mat = glow_mat(Color(1, 0.6, 0.05), 2.8)
	_muzzle_mat = glow_mat(Color(1, 0.35, 0.05), 0.4)
	var LP := LowPoly
	var along := Vector3(-PI / 2.0, 0, 0)  # tubos hacia delante

	# Piernas: pantalón, rodillera y bota.
	for sx: float in [-1.0, 1.0]:
		var id := "l" if sx < 0.0 else "r"
		var leg := add_part("leg_" + id, Vector3(sx * 0.17, 0.85, 0))
		piece(leg, LP.loft([[-0.44, 0.1, 0.11], [-0.2, 0.125, 0.135], [0.06, 0.135, 0.145]], 0.04, 0.008, 2), Vector3.ZERO, cloth)
		piece(leg, LP.block(Vector3(0.31, 0.06, 0.33), 0.05), Vector3(0, -0.17, 0), black)
		piece(leg, LP.block(Vector3(0.07, 0.2, 0.14), 0.02), Vector3(sx * 0.15, -0.2, 0), black)
		var shin := add_part("shin_" + id, Vector3(0, -0.42, 0), leg)
		piece(shin, LP.loft([[-0.34, 0.08, 0.09], [-0.12, 0.105, 0.115], [0.03, 0.095, 0.105]], 0.035, 0.008, 3), Vector3.ZERO, cloth)
		piece(shin, LP.block(Vector3(0.17, 0.17, 0.06), 0.03, 0.75), Vector3(0, 0.0, -0.115), black)
		piece(shin, LP.loft([[-0.43, 0.09, 0.17, 0.0, -0.05], [-0.36, 0.09, 0.15, 0.0, -0.04], [-0.24, 0.09, 0.1]], 0.03), Vector3.ZERO, black)
	_leg_l = parts["leg_l"]
	_leg_r = parts["leg_r"]
	# Torso: ropa, chaleco con cargadores, faldón y capa raída a la espalda.
	var torso := add_part("torso", Vector3(0, 0.85, 0))
	piece(torso, LP.loft([[-0.04, 0.21, 0.14], [0.22, 0.2, 0.14], [0.46, 0.28, 0.17], [0.64, 0.25, 0.15]], 0.06), Vector3.ZERO, cloth)
	piece(torso, LP.block(Vector3(0.45, 0.42, 0.12), 0.05, 0.86), Vector3(0, 0.41, -0.15), black)
	piece(torso, LP.block(Vector3(0.45, 0.4, 0.1), 0.04, 0.86), Vector3(0, 0.41, 0.14), black)
	for x: float in [-0.13, 0.0, 0.13]:
		for y: float in [0.38, 0.47]:
			piece(torso, LP.block(Vector3(0.105, 0.075, 0.06), 0.02, 0.9), Vector3(x, y, -0.235), strap)
	for x: float in [-0.1, 0.1]:
		piece(torso, LP.block(Vector3(0.17, 0.13, 0.09), 0.03, 0.85), Vector3(x, 0.26, -0.235), strap)
	piece(torso, LP.block(Vector3(0.11, 0.04, 0.02), 0.005), Vector3(0.12, 0.565, -0.22), bone)
	piece(torso, LP.block(Vector3(0.48, 0.08, 0.34), 0.06), Vector3(0, 0.04, 0), black)
	piece(torso, LP.loft([[-0.34, 0.13, 0.015], [0.04, 0.17, 0.02]], 0.01), Vector3(0, 0, -0.17), cloak, Vector3(0.12, 0, 0))
	piece(torso, LP.loft([[0.44, 0.4, 0.22], [0.58, 0.36, 0.21], [0.74, 0.15, 0.15]], 0.09, 0.015, 5), Vector3.ZERO, cloak)
	piece(torso, LP.loft([[-0.4, 0.31, 0.02], [0.0, 0.27, 0.025], [0.55, 0.3, 0.03]], 0.015, 0.012, 6), Vector3(0, 0, 0.22), cloak, Vector3(-0.08, 0, 0))
	for x: float in [-0.23, -0.08, 0.08, 0.23]:
		piece(torso, LP.spike(0.075, 0.13 + absf(x) * 0.4, 3), Vector3(x, -0.38, 0.25), cloak, Vector3(PI, 0, 0))
	# Cabeza: capucha con la cara en sombra, máscara de calavera y un ojo encendido.
	var skull := add_part("head", Vector3(0, 0.87, 0), torso)
	piece(skull, LP.loft([[-0.2, 0.17, 0.16], [0.0, 0.2, 0.19], [0.15, 0.18, 0.19], [0.27, 0.07, 0.1, 0.0, 0.05]], 0.07, 0.008, 7), Vector3.ZERO, cloak)
	piece(skull, LP.block(Vector3(0.25, 0.32, 0.06), 0.04, 0.8), Vector3(0, -0.02, -0.18), black)
	piece(skull, LP.block(Vector3(0.32, 0.09, 0.14), 0.04, 0.6), Vector3(0, 0.15, -0.2), cloak, Vector3(0.35, 0, 0))
	for sx: float in [-1.0, 1.0]:
		piece(skull, LP.block(Vector3(0.06, 0.32, 0.13), 0.025, 0.7), Vector3(sx * 0.145, -0.02, -0.19), cloak, Vector3(0, 0, sx * 0.12))
		piece(skull, LP.block(Vector3(0.055, 0.055, 0.02), 0.015), Vector3(sx * 0.048, 0.03, -0.262), black)
		piece(skull, LP.block(Vector3(0.045, 0.1, 0.03), 0.01), Vector3(sx * 0.07, -0.1, -0.225), bone, Vector3(0, 0, sx * -0.25))
	piece(skull, LP.loft([[-0.075, 0.055, 0.03], [-0.02, 0.09, 0.035], [0.08, 0.1, 0.035]], 0.02), Vector3(0, 0.02, -0.225), bone)
	piece(skull, LP.block(Vector3(0.025, 0.04, 0.02), 0.005, 0.3), Vector3(0, -0.02, -0.258), black)
	piece(skull, LP.block(Vector3(0.12, 0.05, 0.05), 0.015), Vector3(0, -0.145, -0.22), bone)
	for x: float in [-0.03, 0.0, 0.03]:
		piece(skull, LP.block(Vector3(0.02, 0.035, 0.02), 0.004), Vector3(x, -0.075, -0.25), bone)
	piece(skull, LP.block(Vector3(0.034, 0.034, 0.02), 0.012), Vector3(0.048, 0.03, -0.272), _eye_mat)
	# Brazo izquierdo libre.
	_arm_l = add_part("arm_l", Vector3(-0.36, 0.6, 0), torso)
	piece(_arm_l, LP.loft([[-0.31, 0.09, 0.1], [-0.12, 0.125, 0.135], [0.05, 0.1, 0.11]], 0.04, 0.01, 8), Vector3.ZERO, cloth)
	var fore := add_part("forearm_l", Vector3(0, -0.29, 0), _arm_l)
	fore.rotation.x = 0.4
	piece(fore, LP.loft([[-0.24, 0.085, 0.09], [-0.1, 0.11, 0.12], [0.02, 0.085, 0.095]], 0.035, 0.01, 9), Vector3.ZERO, cloth)
	piece(fore, LP.block(Vector3(0.11, 0.16, 0.13), 0.035, 0.9), Vector3(0, -0.3, 0), black)
	# Brazo derecho y fusil: giran juntos al apuntar.
	_arm_gun = add_part("arm_r", Vector3(0.38, 0.55, 0), torso)
	var up := add_limb("upperarm_r", Vector3.ZERO, Vector3(0.03, -0.24, -0.14), _arm_gun)
	piece(up, LP.loft([[-0.3, 0.09, 0.1], [-0.12, 0.125, 0.135], [0.06, 0.1, 0.11]], 0.04, 0.01, 8), Vector3.ZERO, cloth)
	var fr := add_forelimb("forearm_r", Vector3(0.03, -0.24, -0.14), Vector3(0, -0.13, -0.4), up)
	piece(fr, LP.loft([[-0.2, 0.08, 0.085], [-0.08, 0.1, 0.11], [0.03, 0.085, 0.095]], 0.035, 0.01, 9), Vector3.ZERO, cloth)
	piece(fr, LP.block(Vector3(0.1, 0.13, 0.11), 0.03), Vector3(0, -0.26, 0), black)
	var gun := add_part("weapon", Vector3.ZERO, _arm_gun)
	piece(gun, LP.block(Vector3(0.07, 0.11, 0.36), 0.02), Vector3(0, -0.04, -0.42), black)
	piece(gun, LP.block(Vector3(0.045, 0.09, 0.2), 0.015), Vector3(0, -0.06, -0.16), strap)
	piece(gun, LP.block(Vector3(0.045, 0.18, 0.07), 0.015), Vector3(0, -0.17, -0.5), strap, Vector3(0.2, 0, 0))
	piece(gun, LP.block(Vector3(0.03, 0.05, 0.12), 0.01), Vector3(0, 0.04, -0.4), strap)
	piece(gun, LP.tube(0.04, 0.2), Vector3(0, -0.04, -0.58), strap, along)
	piece(gun, LP.tube(0.047, 0.02), Vector3(0, -0.04, -0.77), _muzzle_mat, along)
	for sx: float in [-1.0, 1.0]:
		piece(gun, LP.block(Vector3(0.01, 0.025, 0.24), 0.003), Vector3(sx * 0.038, -0.02, -0.44), _muzzle_mat)
	_muzzle = add_pivot(Vector3(0, -0.04, -0.8), _arm_gun)
	bake_pieces("soldado")
	_declare_cuts()


func _declare_cuts() -> void:
	body_zone = {"node": parts["torso"], "a": Vector3(0, 0.1, 0), "b": Vector3(0, 0.55, 0), "r": 0.25}
	add_cut("head", parts["head"], Vector3(0, -0.08, 0), Vector3(0, 0.12, 0), 0.21, 0.3,
		{"stump": Transform3D(Basis.IDENTITY, Vector3(0, -0.13, 0)), "stump_r": 0.09, "piece_gap": -0.07})
	add_cut_pair(["arm_l", "forearm_l"], parts["arm_l"], parts["forearm_l"], 0.29, 0.34, 0.13, [0.13, 0.08], [0.35, 0.28])
	# El fusil va en la mano derecha: si pierde ese brazo, se va con él.
	add_cut_pair(["arm_r", "forearm_r"], parts["upperarm_r"], parts["forearm_r"], 0.28, 0.3, 0.13, [0.12, 0.07], [0.35, 0.28], [parts["weapon"]], _arm_gun)
	for s: String in ["l", "r"]:
		add_cut_pair(["leg_" + s, "shin_" + s], parts["leg_" + s], parts["shin_" + s], 0.42, 0.42, 0.15, [0.12, 0.09], [0.45, 0.36])


func armed() -> bool:
	return has_arm("r")


## Sin el brazo del fusil no dispara; sin una pierna va a saltos; sin las dos, dispara sentado.
func _on_limb_lost(_id: String) -> void:
	_update_legs(0.7)
	if not armed():
		state = State.MOVE
		shots_left = 0
		set_glow(_muzzle_mat, Color.BLACK)


## Mira desde la cabeza: con la altura de antes (0,5 m) una caja baja lo dejaba ciego aunque
## su fusil pasara por encima.
func eye_position() -> Vector3:
	return global_position + Vector3(0, 1.6 - _drop_goal, 0)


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
		elif dist < (NEAR if armed() else FAR - 2.0):  # desarmado, se mantiene lejos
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
			if armed():
				set_glow(_muzzle_mat, Color(1, 0.35, 0.05) * 0.4)
			_arm_gun.rotation.x = lerpf(_arm_gun.rotation.x, 0.0, delta * 8.0)
			if armed() and cooldown <= 0.0 and sees and dist < 32.0:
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
	parts["shin_l"].rotation.x = minf(swing, 0.0) * 0.9  # dobla la rodilla que va atrás
	parts["shin_r"].rotation.x = minf(-swing, 0.0) * 0.9
	_arm_l.rotation.x = -swing * 0.6
	bob.y = absf(sin(anim_time * 10.0)) * 0.04 * clampf(spd / SPEED, 0.0, 1.0)
	_arm_gun.position.z = move_toward(_arm_gun.position.z, 0.0, delta * 0.8)
	_pose_legs(7.0)


## Puño: corta la ráfaga o el apuntado y vuelve a moverse.
func _on_interrupt() -> bool:
	var was := state == State.AIM or state == State.BURST
	state = State.MOVE
	timer = 0.0
	return was
