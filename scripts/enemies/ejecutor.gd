class_name Ejecutor
extends Enemy
## FRANCOTIRADOR INFERNAL. Presión a larga distancia.
## Figura alta con abrigo largo rojo oscuro, cuello y gorro de piel, máscara de gas de ojos
## rojos y un rifle de precisión de madera rojiza.
##  1. Si no te ve, camina despacio hacia un sitio cercano con buena vista.
##  2. Apunta con una LÍNEA ROJA (0,85 s). Te sigue, pero más despacio de lo que corres.
##  3. FIJA el tiro: la línea deja de seguirte y parpadea 0,35 s (último aviso).
##  4. Dispara un proyectil muy rápido y potente hacia donde apuntaba. Si te has apartado, falla.
##  5. Recarga 2,5 s mientras cambia de posición. Si te acercas a menos de 12 m, retrocede.
## Punto débil: la cabeza (la máscara).

enum State { MOVE, AIM, LOCK }

const SPEED := 1.5
const NEAR := 12.0              # más cerca que esto, retrocede
const AIM_TIME := 0.85          # con LOCK_TIME suman 1,2 s de preparación
const LOCK_TIME := 0.35
const RELOAD_TIME := 2.5
const TRACK_SPEED := 9.0        # m/s a los que el láser persigue al jugador
const SHOT_SPEED := 90.0
const SHOT_DAMAGE := 35.0
const SPOT_MIN := 2.5           # cambia a sitios cercanos: anda despacio
const SPOT_MAX := 9.0

var state := State.MOVE
var timer := 0.0
var reload := 0.8
var aim_point := Vector3.ZERO
var spot := Vector3.INF
var shots := 0
var _spot_timer := 0.0

var _laser: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _barrel_tip: Node3D
var _coat: Array[Node3D] = []
var _leg_l: Node3D
var _leg_r: Node3D
var _rifle: Node3D


func _build() -> void:
	accel = 35.0
	biological = false
	enemy_name = "Francotirador infernal"
	max_health = 100.0
	boost_priority = 3
	color = Color(1, 0.05, 0.1)
	radius = 0.45
	crit_multiplier = 2.5
	death_sound = "mech_death"
	death_time = 0.9
	sight_range = 70.0
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	add_shape(cap, Vector3(0, 0.88, 0))
	var head := SphereShape3D.new()
	head.radius = 0.2
	weak_shape = add_shape(head, Vector3(0, 1.95, 0))

	var coat := make_mat(Color(0.3, 0.05, 0.055), 0.08, 0.0, 0.95)
	var lining := make_mat(Color(0.15, 0.03, 0.04), 0.05, 0.0, 0.95)
	var fur := make_mat(Color(0.8, 0.66, 0.58), 0.06, 0.0, 1.0)
	var plate := make_mat(Color(0.33, 0.31, 0.35), 0.04, 0.4, 0.6)
	var dark := make_mat(Color(0.07, 0.065, 0.08), 0.03, 0.4, 0.6)
	var wood := make_mat(Color(0.5, 0.13, 0.05), 0.08, 0.1, 0.6)
	_eye_mat = glow_mat(Color(1, 0.03, 0.05), 3.0)
	var LP := LowPoly
	var along := Vector3(-PI / 2.0, 0, 0)  # tubos hacia delante

	# Piernas finas con placas grises y botas.
	for sx: float in [-1.0, 1.0]:
		var id := "l" if sx < 0.0 else "r"
		var leg := add_part("leg_" + id, Vector3(sx * 0.12, 0.95, 0))
		piece(leg, LP.loft([[-0.46, 0.075, 0.085], [0.05, 0.105, 0.115]], 0.03), Vector3.ZERO, dark)
		piece(leg, LP.loft([[-0.4, 0.07, 0.03], [-0.05, 0.085, 0.035]], 0.02), Vector3(0, 0, -0.1), plate)
		var shin := add_part("shin_" + id, Vector3(0, -0.46, 0), leg)
		piece(shin, LP.loft([[-0.4, 0.065, 0.075], [0.03, 0.08, 0.09]], 0.025), Vector3.ZERO, dark)
		piece(shin, LP.loft([[-0.32, 0.065, 0.03], [-0.06, 0.08, 0.035], [0.06, 0.05, 0.03]], 0.02), Vector3(0, 0, -0.09), plate)
		piece(shin, LP.loft([[-0.49, 0.075, 0.16, 0.0, -0.05], [-0.42, 0.075, 0.14, 0.0, -0.04], [-0.3, 0.075, 0.085]], 0.025), Vector3.ZERO, dark)
	_leg_l = parts["leg_l"]
	_leg_r = parts["leg_r"]
	# Torso: peto gris segmentado bajo el abrigo abierto, cinturón y cartucheras.
	var torso := add_part("torso", Vector3(0, 0.95, 0))
	piece(torso, LP.loft([[0.0, 0.16, 0.11], [0.32, 0.18, 0.12]], 0.05), Vector3.ZERO, plate)
	piece(torso, LP.loft([[0.34, 0.18, 0.13], [0.55, 0.21, 0.15], [0.72, 0.17, 0.12]], 0.05), Vector3.ZERO, plate)
	piece(torso, LP.block(Vector3(0.17, 0.13, 0.08), 0.03, 0.9), Vector3(0, 0.78, -0.12), dark)
	piece(torso, LP.block(Vector3(0.06, 0.06, 0.02), 0.004), Vector3(0, 0.785, -0.17), _eye_mat, Vector3(0, 0, PI / 4.0))
	for sx: float in [-1.0, 1.0]:
		piece(torso, LP.loft([[-0.02, 0.09, 0.17], [0.45, 0.1, 0.19], [0.68, 0.12, 0.17], [0.76, 0.07, 0.12]], 0.045, 0.008, 3), Vector3(sx * 0.2, 0, 0.01), coat)
		piece(torso, LP.block(Vector3(0.09, 0.4, 0.035), 0.015, 0.7), Vector3(sx * 0.12, 0.52, -0.18), lining, Vector3(0, 0, sx * -0.22))
		piece(torso, LP.block(Vector3(0.13, 0.15, 0.1), 0.03, 0.9), Vector3(sx * 0.2, -0.04, -0.17), dark)
	piece(torso, LP.block(Vector3(0.12, 0.2, 0.15), 0.03, 0.9), Vector3(-0.31, -0.06, 0), dark)
	piece(torso, LP.block(Vector3(0.36, 0.74, 0.08), 0.03), Vector3(0, 0.36, 0.16), coat)
	piece(torso, LP.block(Vector3(0.66, 0.08, 0.46), 0.07), Vector3(0, 0.06, 0.01), dark)
	piece(torso, LP.block(Vector3(0.1, 0.07, 0.03), 0.01), Vector3(0, 0.06, -0.23), plate)
	var n := 11
	for p: Vector3 in [Vector3(-0.22, 0.76, -0.08), Vector3(0.22, 0.76, -0.08), Vector3(-0.2, 0.82, 0.08), Vector3(0.2, 0.82, 0.08),
			Vector3(-0.08, 0.84, 0.17), Vector3(0.08, 0.84, 0.17), Vector3(-0.17, 0.66, -0.18), Vector3(0.17, 0.66, -0.18)]:
		piece(torso, LP.block(Vector3(0.16, 0.16, 0.13), 0.04, 0.8, 0.02, n), p, fur)
		n += 1
	# Faldón del abrigo, abierto por delante. Se mece con los pasos.
	for sx: float in [-1.0, 1.0]:
		var tail := add_part("coat_l" if sx < 0.0 else "coat_r", Vector3(sx * 0.16, 0.05, 0), torso)
		piece(tail, LP.loft([[-0.78, 0.022, 0.27], [0.0, 0.03, 0.19]], 0.015, 0.012, 21), Vector3(sx * 0.1, 0, 0), coat, Vector3(0, 0, sx * 0.14))
		piece(tail, LP.loft([[-0.78, 0.12, 0.018], [0.0, 0.07, 0.025]], 0.012, 0.012, 22), Vector3(sx * 0.06, 0, -0.18), coat, Vector3(0.1, 0, sx * 0.1))
		piece(tail, LP.loft([[-0.78, 0.16, 0.018], [0.0, 0.12, 0.025]], 0.012, 0.012, 23), Vector3(sx * -0.03, 0, 0.19), coat, Vector3(-0.1, 0, sx * 0.07))
		_coat.append(tail)
	# Cabeza: máscara de gas y gorro de piel con orejeras.
	var skull := add_part("head", Vector3(0, 1.0, 0), torso)
	piece(skull, LP.loft([[-0.16, 0.085, 0.09], [-0.02, 0.115, 0.125], [0.1, 0.115, 0.125]], 0.035), Vector3.ZERO, dark)
	piece(skull, LP.block(Vector3(0.12, 0.11, 0.12), 0.03, 0.8), Vector3(0, -0.07, -0.15), plate, Vector3(0.15, 0, 0))
	piece(skull, LP.tube(0.035, 0.05), Vector3(0, -0.075, -0.2), dark, along)
	for sx: float in [-1.0, 1.0]:
		piece(skull, LP.tube(0.045, 0.08), Vector3(sx * 0.085, -0.085, -0.1), dark, Vector3(-PI / 2.0, 0, 0) + Vector3(0, sx * -0.5, 0))
		piece(skull, LP.block(Vector3(0.07, 0.05, 0.03), 0.015), Vector3(sx * 0.055, 0.02, -0.13), _eye_mat)
		piece(skull, LP.block(Vector3(0.06, 0.2, 0.15), 0.03, 1.1, 0.012, 31), Vector3(sx * 0.14, -0.02, 0.02), fur, Vector3(0, 0, sx * 0.12))
	piece(skull, LP.loft([[0.06, 0.135, 0.145], [0.18, 0.14, 0.15], [0.25, 0.09, 0.1]], 0.05), Vector3.ZERO, coat)
	piece(skull, LP.block(Vector3(0.25, 0.13, 0.07), 0.03, 0.9, 0.012, 32), Vector3(0, 0.14, -0.15), fur)
	piece(skull, LP.block(Vector3(0.05, 0.05, 0.02), 0.004), Vector3(0, 0.145, -0.195), _eye_mat, Vector3(0, 0, PI / 4.0))
	# Rifle y brazos: giran juntos por el hombro al apuntar.
	_rifle = add_pivot(Vector3(0.24, 0.6, 0), torso)
	var gun := add_part("weapon", Vector3.ZERO, _rifle)
	piece(gun, LP.block(Vector3(0.045, 0.05, 0.3), 0.012), Vector3(0, -0.02, -0.06), wood)
	piece(gun, LP.block(Vector3(0.045, 0.045, 0.24), 0.012), Vector3(0, -0.12, -0.06), wood, Vector3(-0.25, 0, 0))
	piece(gun, LP.block(Vector3(0.05, 0.19, 0.04), 0.012), Vector3(0, -0.08, 0.09), wood)
	piece(gun, LP.block(Vector3(0.065, 0.11, 0.34), 0.02), Vector3(0, -0.04, -0.37), dark)
	piece(gun, LP.block(Vector3(0.045, 0.15, 0.1), 0.012), Vector3(0, -0.16, -0.42), dark, Vector3(0.2, 0, 0))
	piece(gun, LP.block(Vector3(0.04, 0.12, 0.05), 0.012), Vector3(0, -0.15, -0.26), dark, Vector3(-0.3, 0, 0))
	piece(gun, LP.tube(0.035, 0.28), Vector3(0, 0.07, -0.24), plate, along)
	piece(gun, LP.tube(0.03, 0.02), Vector3(0, 0.07, -0.515), _eye_mat, along)
	piece(gun, LP.block(Vector3(0.075, 0.09, 0.38), 0.02), Vector3(0, -0.04, -0.72), wood)
	for z: float in [-0.62, -0.72, -0.82]:
		piece(gun, LP.block(Vector3(0.08, 0.025, 0.05), 0.005), Vector3(0, -0.03, z), dark)
	piece(gun, LP.tube(0.02, 0.5), Vector3(0, -0.04, -0.9), dark, along)
	piece(gun, LP.tube(0.032, 0.09), Vector3(0, -0.04, -1.31), dark, along)
	piece(gun, LP.block(Vector3(0.015, 0.07, 0.03), 0.004), Vector3(0, 0.0, -1.26), dark)
	_barrel_tip = add_pivot(Vector3(0, -0.04, -1.42), _rifle)
	for a: Array in [["r", Vector3(0.06, 0.0, 0.03), Vector3(0.11, -0.28, -0.04), Vector3(0.01, -0.15, -0.25)],
			["l", Vector3(-0.52, 0.0, 0.0), Vector3(-0.42, -0.26, -0.27), Vector3(-0.03, -0.11, -0.6)]]:
		var up := add_limb("arm_" + a[0], a[1], a[2], _rifle)
		var l1 := (a[2] as Vector3).distance_to(a[1])
		piece(up, LP.loft([[-l1 - 0.03, 0.08, 0.085], [-l1 * 0.4, 0.105, 0.11], [0.06, 0.09, 0.1]], 0.035, 0.008, 41), Vector3.ZERO, coat)
		var fo := add_forelimb("forearm_" + a[0], a[2], a[3], up)
		var l2 := (a[3] as Vector3).distance_to(a[2])
		piece(fo, LP.loft([[-l2 + 0.07, 0.08, 0.085], [-l2 * 0.4, 0.09, 0.095], [0.03, 0.075, 0.08]], 0.03, 0.008, 42), Vector3.ZERO, coat)
		piece(fo, LP.block(Vector3(0.085, 0.13, 0.09), 0.025), Vector3(0, -l2 + 0.02, 0), dark)
	bake_pieces("francotirador")
	_laser = make_laser()
	_declare_cuts()


func _declare_cuts() -> void:
	body_zone = {"node": parts["torso"], "a": Vector3(0, 0.1, 0), "b": Vector3(0, 0.68, 0), "r": 0.2}
	add_cut("head", parts["head"], Vector3(0, -0.08, 0), Vector3(0, 0.15, 0), 0.17, 0.3,
		{"stump": Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0)), "stump_r": 0.075})
	# El rifle se va con el brazo derecho (el del gatillo).
	add_cut_pair(["arm_r", "forearm_r"], parts["arm_r"], parts["forearm_r"], 0.29, 0.27, 0.12, [0.11, 0.06], [0.35, 0.28], [parts["weapon"]])
	add_cut_pair(["arm_l", "forearm_l"], parts["arm_l"], parts["forearm_l"], 0.39, 0.53, 0.12, [0.12, 0.08], [0.35, 0.28])
	for s: String in ["l", "r"]:
		add_cut_pair(["leg_" + s, "shin_" + s], parts["leg_" + s], parts["shin_" + s], 0.46, 0.47, 0.13, [0.14, 0.09], [0.45, 0.36])


func armed() -> bool:
	return has_arm("r")


## Sin el brazo derecho se queda sin rifle y solo se aleja. Sin el izquierdo dispara a una mano:
## tarda más en apuntar y el láser le tiembla.
func _on_limb_lost(_id: String) -> void:
	_update_legs(0.84)
	if not armed():
		_back_to_move(RELOAD_TIME)
		if has_limb("arm_l"):
			parts["arm_l"].basis = limb_basis(Vector3(-0.12, -1.0, 0.05))  # ya no sujeta el rifle


func aim_time() -> float:
	return AIM_TIME if has_arm("l") else AIM_TIME * 1.6


func _ai(delta: float) -> void:
	var sees := can_see_player()
	var target := player_target()
	_rifle.position.z = move_toward(_rifle.position.z, 0.0, delta * 0.6)
	match state:
		State.MOVE:
			reload -= delta * boost
			set_glow(_eye_mat, Color(1, 0.03, 0.05) * 3.0)
			_walk(sees, delta)
			if armed() and sees and reload <= 0.0:
				state = State.AIM
				timer = aim_time()
				attacks_started += 1
				# El láser aparece a un lado del jugador y se desliza hacia él.
				var side := (target - global_position).cross(Vector3.UP).normalized() * 2.5 / boost
				aim_point = target + (side if randf() < 0.5 else -side)
				Sfx.play("sniper_charge", 1.0, -6.0)
		State.AIM:
			_stand()
			_face_point(target, delta)
			# El láser sigue al jugador, pero más despacio de lo que corre.
			aim_point = aim_point.move_toward(target, TRACK_SPEED * boost * delta)
			if not has_arm("l"):
				aim_point += Vector3(sin(anim_time * 9.0), cos(anim_time * 7.0), sin(anim_time * 8.0)) * 2.0 * delta
			_draw_laser(0.03)
			set_glow(_eye_mat, Color(1, 0.03, 0.05) * (3.0 + 2.0 * (1.0 - timer / aim_time())))
			timer -= delta
			if not sees and timer < aim_time() - 0.3:
				_back_to_move(0.4)
			elif timer <= 0.0:
				state = State.LOCK
				timer = LOCK_TIME
				Sfx.play("sniper_charge", 1.6, -2.0)
		State.LOCK:
			# Último aviso: el láser se queda fijo y parpadea.
			_stand()
			_draw_laser(0.06 if fmod(anim_time, 0.1) < 0.05 else 0.02)
			set_glow(_eye_mat, Color(1, 0.2, 0.2) * 8.0)
			timer -= delta
			if timer <= 0.0:
				_fire()
				_back_to_move(RELOAD_TIME)
	_animate(delta)


## Mira desde la cabeza: así ve por encima de barandillas y coberturas bajas, igual que
## comprueba _find_spot al elegir sitio.
func eye_position() -> Vector3:
	return global_position + Vector3(0, 1.9 - _drop_goal, 0)


## Se planta en seco para apuntar.
func _stand() -> void:
	burst_move = true
	velocity.x = 0
	velocity.z = 0


## Movimiento lento: retrocede si estás cerca; si no, va a un sitio con buena vista.
func _walk(sees: bool, delta: float) -> void:
	if mobility <= 0.0:
		# Sin piernas: gira en el sitio hacia el jugador.
		face(player.global_position - global_position if sees else Vector3.ZERO, delta * 2.5)
		return
	_spot_timer -= delta
	var away := global_position - player.global_position
	away.y = 0.0
	var go := Vector3.ZERO
	if sees and away.length() < NEAR:
		spot = Vector3.INF
		go = open_dir(away.normalized(), delta)
	elif aware:
		if spot == Vector3.INF and _spot_timer <= 0.0:
			_spot_timer = 2.0
			spot = _find_spot()
		if spot != Vector3.INF:
			go = go_to_dir(spot, delta)
			var left := Vector2(global_position.x - spot.x, global_position.z - spot.z).length()
			if left < 0.6 or _spot_timer < -6.0:
				spot = Vector3.INF
				_spot_timer = 2.0
		elif not sees:
			go = hunt_dir(delta)
	go = spread_out(go, delta)
	face(-away if sees else go, delta * 5.0)
	velocity.x = go.x * SPEED
	velocity.z = go.z * SPEED


func _face_point(p: Vector3, delta: float) -> void:
	var d := p - global_position
	face(Vector3(d.x, 0, d.z), delta * 6.0)
	var from := _rifle.global_position
	var a := aim_point - from
	_rifle.rotation.x = atan2(a.y, Vector2(a.x, a.z).length())


func _draw_laser(width: float) -> void:
	var from := _barrel_tip.global_position
	var dir := (aim_point - from).normalized()
	var to := from + dir * 80.0
	var q := PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD | WeaponController.LAYER_PLAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		to = hit["position"]
	set_laser(_laser, from, to, width)


func _fire() -> void:
	shots += 1
	_laser.visible = false
	Sfx.play("sniper_shot", 1.0, 0.0)
	_rifle.position.z = 0.15
	if Fx.instance:
		Fx.instance.spark(_barrel_tip.global_position, Color(1, 0.2, 0.2), 1.5)
	if EnemyProjectiles.instance == null:
		return
	var from := _barrel_tip.global_position
	EnemyProjectiles.instance.spawn(from, (aim_point - from).normalized() * SHOT_SPEED, SHOT_DAMAGE, "sniper")


func _back_to_move(wait: float) -> void:
	_laser.visible = false
	state = State.MOVE
	reload = wait
	spot = Vector3.INF
	_spot_timer = 0.0


## Busca un sitio cercano con suelo, a su altura, con vista hacia el jugador y lejos de él.
## Solo se calcula al cambiar de posición (unos pocos rayos), no en cada fotograma.
func _find_spot() -> Vector3:
	var space := get_world_3d().direct_space_state
	# Si no ve al jugador, solo sitios que le acerquen a él por el camino: si no, iría y vendría.
	var ahead := Vector3.ZERO if can_see_player() else flat_dir_to_player()
	var best := Vector3.INF
	var best_score := -INF
	for i in 16:
		var ang := randf() * TAU
		var r := randf_range(SPOT_MIN, SPOT_MAX)
		var way := Vector3(cos(ang), 0, sin(ang))
		if ahead != Vector3.ZERO and way.dot(ahead) < 0.3:
			continue
		var p := global_position + way * r
		var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2, 0), p + Vector3(0, -2, 0), WeaponController.LAYER_WORLD))
		if g.is_empty() or (g["normal"] as Vector3).y < 0.7:
			continue
		var ground: Vector3 = g["position"]
		if absf(ground.y - global_position.y) > 0.8:
			continue  # no sabe trepar: solo sitios a su altura (no plataformas)
		# Solo sitios a los que llega andando recto y sin rozar nada; si no, se quedaría empujando.
		if not _clear_walk(ground):
			continue
		var far := ground.distance_to(player.global_position)
		if far < NEAR + 2.0:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(ground + Vector3(0, 1.9, 0), player_target(), WeaponController.LAYER_WORLD)).is_empty():
			continue
		var score := minf(far, 35.0) - r * 0.5
		if score > best_score:
			best_score = score
			best = ground
	return best


## Camino recto libre hasta un punto cercano, comprobado a los dos lados del cuerpo.
func _clear_walk(to: Vector3) -> bool:
	var side := (to - global_position).cross(Vector3.UP).normalized() * 0.4
	for o: Vector3 in [side, -side]:
		var h := o + Vector3(0, 0.4, 0)
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + h, to + h, WeaponController.LAYER_WORLD)).is_empty():
			return false
	return true


func _animate(_delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 4.5
	_leg_l.rotation.x = sin(ph) * 0.4 * k
	_leg_r.rotation.x = -sin(ph) * 0.4 * k
	parts["shin_l"].rotation.x = minf(sin(ph), 0.0) * 0.4 * k
	parts["shin_r"].rotation.x = minf(-sin(ph), 0.0) * 0.4 * k
	_coat[0].rotation.x = sin(ph) * 0.12 * k
	_coat[1].rotation.x = -sin(ph) * 0.12 * k
	if state == State.MOVE:
		_rifle.rotation.x = lerpf(_rifle.rotation.x, -0.5 if armed() else 0.0, 0.06)  # rifle bajado mientras recarga
	bob.y = absf(sin(ph)) * 0.03 * k
	_pose_legs(5.0)


func _on_death() -> void:
	_laser.visible = false


## Golpe cuerpo a cuerpo: corta el apuntado con láser y el disparo.
func _on_interrupt() -> bool:
	var was := state != State.MOVE
	if was:
		_back_to_move(RELOAD_TIME * 0.5)
	return was
