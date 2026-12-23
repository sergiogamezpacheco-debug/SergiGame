class_name Verdugo
extends Enemy
## BLINDADO PESADO. Tanque.
## Gigante de 2,9 m con traje antiexplosivos caqui, exoesqueleto, casco verde de visera
## estrecha, placas y escudos grises, una minigun de dos bocas al hombro derecho y un núcleo de
## energía infernal en el pecho.
##  - BLINDAJE: los disparos al cuerpo hacen solo un 35 % del daño (chispa gris y sonido metálico).
##  - NÚCLEO DEL PECHO: punto débil, daño x2,5. Hay que darle de frente, desde arriba o en la pared.
## Avanza despacio hasta 9-18 m. Ataque, la MINIGUN del hombro: los cañones se ponen al rojo
## 0,9 s (aviso) y disparan 8 balas por segundo durante 3 s, casi sin moverse. La puntería te
## sigue más despacio de lo que corres: moviéndote de lado se queda atrás. Luego se enfría 2 s.

enum State { WALK, WINDUP, BURST, RECOVER }

const SPEED := 2.0
const TURN := 1.6
const NEAR := 9.0
const FAR := 18.0
const RANGE := 38.0
const WINDUP := 0.9
const BURST_TIME := 3.0
const FIRE_RATE := 8.0
const BURST_MOVE := 0.2           # parte de su velocidad que conserva disparando
const RECOVER_TIME := 2.0
const TRACK_SPEED := 6.0          # m/s a los que la puntería persigue al jugador
const BULLET_SPEED := 34.0
const BULLET_DAMAGE := 5.0
const SPREAD := 0.03

var state := State.WALK
var timer := 0.0
var cooldown := 1.0
var aim_point := Vector3.ZERO
var bullets := 0
var _shot_timer := 0.0

var _cannon_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _torso: Node3D
var _muzzles: Array[Node3D] = []
var _barrels: Array[Node3D] = []
var _next_muzzle := 0


func _build() -> void:
	heavy = true  # demasiado pesado para empujarlo o interrumpirlo
	accel = 12.0  # arranca y frena despacio
	biological = false
	enemy_name = "Blindado pesado"
	max_health = 500.0
	boost_priority = 4
	color = Color(1, 0.2, 0.05)
	radius = 1.1
	armor_multiplier = 0.35
	crit_multiplier = 2.5
	death_sound = "mech_death"
	death_time = 1.2
	var body := BoxShape3D.new()
	body.size = Vector3(1.7, 2.6, 1.1)
	add_shape(body, Vector3(0, 1.3, 0.05))
	var core := SphereShape3D.new()
	core.radius = 0.3
	weak_shape = add_shape(core, Vector3(0, 1.85, -0.55))

	var suit := make_mat(Color(0.42, 0.37, 0.27), 0.04, 0.0, 0.95)
	var armor := make_mat(Color(0.24, 0.24, 0.25), 0.03, 0.25, 0.75)
	var dark := make_mat(Color(0.075, 0.08, 0.1), 0.03, 0.4, 0.6)
	var olive := make_mat(Color(0.27, 0.36, 0.24), 0.05, 0.3, 0.6)
	var red := make_mat(Color(0.75, 0.1, 0.08), 0.3, 0.1, 0.6)
	_core_mat = glow_mat(Color(1, 0.18, 0.03), 2.5)
	_cannon_mat = glow_mat(Color(1, 0.3, 0.05), 0.3)
	var eye := glow_mat(Color(1, 0.05, 0.02), 3.0)
	var LP := LowPoly
	var along := Vector3(-PI / 2.0, 0, 0)  # tubos hacia delante

	# Piernas: pantalón, espinillera con correas, bota y barra del exoesqueleto.
	for sx: float in [-1.0, 1.0]:
		var id := "l" if sx < 0.0 else "r"
		var leg := add_part("leg_" + id, Vector3(sx * 0.4, 1.1, 0.05))
		piece(leg, LP.loft([[-0.52, 0.19, 0.21], [-0.2, 0.25, 0.27], [0.08, 0.27, 0.29]], 0.08, 0.015, 2), Vector3.ZERO, suit)
		piece(leg, LP.block(Vector3(0.56, 0.08, 0.6), 0.1), Vector3(0, -0.28, 0), dark)
		piece(leg, LP.block(Vector3(0.08, 0.5, 0.12), 0.03), Vector3(sx * 0.29, -0.24, 0.04), dark)
		var shin := add_part("shin_" + id, Vector3(0, -0.5, 0), leg)
		piece(shin, LP.loft([[-0.42, 0.16, 0.18], [0.04, 0.2, 0.22]], 0.07, 0.012, 3), Vector3.ZERO, suit)
		piece(shin, LP.loft([[-0.4, 0.17, 0.05], [-0.32, 0.21, 0.06], [0.08, 0.23, 0.07], [0.17, 0.17, 0.05]], 0.04), Vector3(0, 0, -0.23), armor)
		for y: float in [-0.26, -0.14, -0.02]:
			piece(shin, LP.block(Vector3(0.36, 0.05, 0.04), 0.012), Vector3(0, y, -0.305), dark)
		piece(shin, LP.block(Vector3(0.07, 0.46, 0.1), 0.025), Vector3(sx * 0.24, -0.2, 0.06), dark)
		piece(shin, LP.loft([[-0.6, 0.21, 0.35, 0.0, -0.08], [-0.5, 0.21, 0.32, 0.0, -0.07], [-0.36, 0.18, 0.21]], 0.07), Vector3.ZERO, dark)
	_leg_l = parts["leg_l"]
	_leg_r = parts["leg_r"]
	# Torso: traje, chaleco grueso y placa frontal con correas.
	_torso = add_part("torso", Vector3(0, 1.15, 0))
	piece(_torso, LP.loft([[-0.08, 0.47, 0.33], [0.32, 0.52, 0.37]], 0.12, 0.015, 4), Vector3.ZERO, suit)
	piece(_torso, LP.loft([[0.24, 0.55, 0.4], [0.72, 0.68, 0.46], [1.1, 0.64, 0.42], [1.28, 0.42, 0.33]], 0.14), Vector3.ZERO, armor)
	piece(_torso, LP.loft([[-0.62, 0.28, 0.04], [-0.5, 0.35, 0.05], [0.2, 0.37, 0.06]], 0.035), Vector3(0, 0, -0.42), armor, Vector3(0.1, 0, 0))
	for y: float in [-0.44, -0.29, -0.14, 0.01]:
		piece(_torso, LP.block(Vector3(0.62, 0.06, 0.04), 0.012), Vector3(0, y, -0.485 + y * 0.1), dark, Vector3(0.1, 0, 0))
	for x: float in [-0.2, 0.0, 0.2]:
		piece(_torso, LP.block(Vector3(0.05, 0.6, 0.05), 0.012), Vector3(x, -0.21, -0.505), dark, Vector3(0.1, 0, 0))
	# Núcleo infernal en el pecho (punto débil) con su marco.
	piece(_torso, LP.tube(0.25, 0.12), Vector3(0, 0.7, -0.44), _core_mat, along)
	for a in 4:
		var ang := PI / 4.0 + a * PI / 2.0
		piece(_torso, LP.block(Vector3(0.4, 0.1, 0.14), 0.03, 0.85), Vector3(cos(ang) * 0.29, 0.7 + sin(ang) * 0.29, -0.5), dark, Vector3(0, 0, ang + PI / 2.0))
	for sx: float in [-1.0, 1.0]:
		piece(_torso, LP.block(Vector3(0.2, 0.34, 0.1), 0.03, 0.9), Vector3(sx * 0.5, 0.62, -0.44), dark, Vector3(0, sx * -0.35, 0))
	# Gola alta que protege el cuello.
	piece(_torso, LP.loft([[1.08, 0.4, 0.36], [1.24, 0.42, 0.4], [1.4, 0.37, 0.35]], 0.12), Vector3(0, 0, -0.04), armor)
	for x: float in [-0.18, 0.0, 0.18]:
		piece(_torso, LP.block(Vector3(0.13, 0.1, 0.04), 0.015), Vector3(x, 1.24, -0.45), dark)
	# Mochila del exoesqueleto y brazos mecánicos hasta los hombros.
	piece(_torso, LP.block(Vector3(0.8, 0.85, 0.26), 0.07, 0.85), Vector3(0, 0.8, 0.52), armor)
	for sx: float in [-1.0, 1.0]:
		piece(_torso, LP.block(Vector3(0.12, 0.6, 0.12), 0.035), Vector3(sx * 0.6, 1.0, 0.42), dark, Vector3(0, 0, sx * -0.7))
		piece(_torso, LP.block(Vector3(0.1, 0.75, 0.1), 0.03), Vector3(sx * 0.52, 0.2, 0.34), dark, Vector3(0, 0, sx * 0.15))
	# Cadera: botes a la derecha; placa con cartuchos rojos a la izquierda.
	for z: float in [-0.12, 0.12]:
		piece(_torso, LP.tube(0.1, 0.3), Vector3(0.66, -0.2, z), armor)
		piece(_torso, LP.tube(0.06, 0.06), Vector3(0.66, 0.1, z), dark)
	var hip := add_part("hip_plate", Vector3(-0.64, 0.1, 0), _torso)
	hip.rotation.z = -0.22
	piece(hip, LP.loft([[-0.55, 0.04, 0.18], [-0.42, 0.05, 0.28], [0.0, 0.05, 0.25], [0.1, 0.04, 0.16]], 0.03), Vector3.ZERO, armor)
	for z: float in [-0.15, 0.0, 0.15]:
		piece(hip, LP.tube(0.055, 0.3), Vector3(-0.09, -0.4, z), olive)
		piece(hip, LP.tube(0.05, 0.07), Vector3(-0.09, -0.1, z), red)
	piece(hip, LP.block(Vector3(0.14, 0.05, 0.46), 0.02), Vector3(-0.09, -0.26, 0), dark)
	# Cabeza: casco verde con visera estrecha encendida.
	var head := add_part("head", Vector3(0, 1.34, -0.04), _torso)
	piece(head, LP.loft([[-0.12, 0.24, 0.26], [0.1, 0.29, 0.32], [0.29, 0.26, 0.29], [0.41, 0.13, 0.15]], 0.11), Vector3.ZERO, olive)
	piece(head, LP.block(Vector3(0.48, 0.3, 0.09), 0.05, 0.9), Vector3(0, 0.08, -0.31), olive)
	piece(head, LP.block(Vector3(0.4, 0.085, 0.03), 0.02), Vector3(0, 0.13, -0.35), dark)
	piece(head, LP.block(Vector3(0.32, 0.035, 0.03), 0.01), Vector3(0, 0.13, -0.36), eye)
	piece(head, LP.block(Vector3(0.54, 0.04, 0.6), 0.1), Vector3(0, 0.25, -0.01), dark)
	piece(head, LP.block(Vector3(0.09, 0.07, 0.09), 0.02, 0.6), Vector3(0, 0.44, 0), olive)
	# Brazos con escudos. El derecho sujeta el arma; el izquierdo se cubre el costado.
	for a: Array in [["l", -1.0, Vector3(-0.78, 1.02, 0.0), Vector3(-0.98, 0.52, -0.08), Vector3(-0.74, 0.28, -0.5)],
			["r", 1.0, Vector3(0.78, 1.02, 0.0), Vector3(0.96, 0.6, -0.2), Vector3(0.68, 1.02, -0.52)]]:
		var sx: float = a[1]
		var arm := add_part("arm_" + a[0], a[2], _torso)
		var up := add_limb("upperarm_" + a[0], Vector3.ZERO, a[3] - a[2], arm)
		var l1 := (a[3] as Vector3).distance_to(a[2])
		piece(up, LP.loft([[-l1 - 0.05, 0.16, 0.17], [-l1 * 0.4, 0.2, 0.22], [0.12, 0.19, 0.21]], 0.07, 0.015, 5), Vector3.ZERO, suit)
		var fo := add_forelimb("forearm_" + a[0], a[3] - a[2], a[4] - a[2], up)
		var l2 := (a[4] as Vector3).distance_to(a[3])
		piece(fo, LP.loft([[-l2 + 0.08, 0.14, 0.15], [-l2 * 0.4, 0.18, 0.19], [0.05, 0.16, 0.17]], 0.06, 0.015, 6), Vector3.ZERO, suit)
		piece(fo, LP.block(Vector3(0.2, 0.22, 0.2), 0.05), Vector3(0, -l2, 0), dark)
		piece(fo, LP.block(Vector3(0.34, 0.09, 0.36), 0.08), Vector3(0, -l2 * 0.55, 0), dark)
		var shield := add_part("shield_" + a[0], Vector3(sx * 0.27, -0.12, 0.02), arm)
		shield.rotation.z = sx * 0.2
		piece(shield, LP.loft([[-0.52, 0.045, 0.2], [-0.32, 0.06, 0.32], [0.18, 0.06, 0.34], [0.36, 0.045, 0.22]], 0.045), Vector3.ZERO, armor)
		for y: float in [-0.25, -0.05, 0.15]:
			piece(shield, LP.block(Vector3(0.05, 0.06, 0.52), 0.015), Vector3(sx * 0.065, y, 0), dark)
		for z: float in [-0.14, 0.14]:
			piece(shield, LP.block(Vector3(0.05, 0.56, 0.05), 0.015), Vector3(sx * 0.075, -0.05, z), dark)
	_arm_l = parts["arm_l"]
	_arm_r = parts["arm_r"]
	# Minigun al hombro: carcasa, visor con dos luces rojas y dos cañones que retroceden.
	var gun := add_part("weapon", Vector3(0.62, 1.55, 0), _torso)
	piece(gun, LP.block(Vector3(0.44, 0.36, 0.95), 0.07), Vector3(0, 0, 0.05), olive)
	piece(gun, LP.block(Vector3(0.5, 0.43, 0.2), 0.07), Vector3(0, 0, -0.42), dark)
	piece(gun, LP.block(Vector3(0.3, 0.06, 0.6), 0.02), Vector3(0, 0.2, 0.05), dark)
	piece(gun, LP.block(Vector3(0.12, 0.42, 0.14), 0.03), Vector3(0.04, -0.38, -0.46), olive)
	piece(gun, LP.block(Vector3(0.08, 0.2, 0.3), 0.02), Vector3(0.25, 0.02, 0.1), armor)
	for y: float in [-0.15, 0.15]:
		piece(gun, LP.block(Vector3(0.05, 0.05, 0.03), 0.012), Vector3(0, y, -0.53), eye)
	for sx: float in [-1.0, 1.0]:
		var b := add_pivot(Vector3(sx * 0.12, 0, -0.45), gun)
		piece(b, LP.tube(0.095, 0.42), Vector3.ZERO, armor, along)
		piece(b, LP.tube(0.11, 0.07), Vector3(0, 0, -0.35), dark, along)
		piece(b, LP.tube(0.075, 0.02), Vector3(0, 0, -0.41), _cannon_mat, along)
		_barrels.append(b)
		_muzzles.append(add_pivot(Vector3(sx * 0.12, 0, -0.95), gun))
	bake_pieces("blindado")
	_declare_cuts()


func _declare_cuts() -> void:
	body_zone = {"node": parts["torso"], "a": Vector3(0, 0.2, 0), "b": Vector3(0, 0.95, 0), "r": 0.52}
	add_cut("head", parts["head"], Vector3(0, 0.05, 0), Vector3(0, 0.25, 0), 0.32, 0.12,
		{"stump": Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.0)), "stump_r": 0.2, "piece_gap": -0.17, "mass": 12.0})
	for s: String in ["l", "r"]:
		var sx := -1.0 if s == "l" else 1.0
		add_cut_pair(["arm_" + s, "forearm_" + s], parts["upperarm_" + s], parts["forearm_" + s], 0.45, 0.5, 0.21, [0.2, 0.13], [0.17, 0.13], [], parts["arm_" + s])
		add_cut_pair(["leg_" + s, "shin_" + s], parts["leg_" + s], parts["shin_" + s], 0.5, 0.55, 0.27, [0.2, 0.12], [0.26, 0.22])
		# Placas sueltas del blindaje: caen antes que los brazos.
		add_cut("shield_" + s, parts["shield_" + s], Vector3(sx * 0.04, -0.35, 0), Vector3(sx * 0.04, 0.2, 0), 0.2, 0.07, {"parent": "arm_" + s, "mass": 15.0})
		for id: String in ["arm_", "forearm_", "leg_", "shin_"]:
			limbs[id + s]["mass"] = 20.0
	add_cut("hip_plate", parts["hip_plate"], Vector3(-0.05, -0.4, 0), Vector3(-0.05, 0, 0), 0.2, 0.07, {"mass": 12.0})
	# Minigun del hombro: entera, o un cañón.
	add_cut("weapon", parts["weapon"], Vector3(0, -0.05, -0.35), Vector3(0, -0.05, 0.4), 0.3, 0.2,
		{"stump": Transform3D(Basis.IDENTITY, Vector3(-0.05, -0.2, 0.05)), "stump_r": 0.13, "piece_gap": 0.03, "mass": 25.0})
	for i in 2:
		add_cut("barrel_%d" % i, _barrels[i], Vector3(0, 0, -0.1), Vector3(0, 0, -0.4), 0.1, 0.11,
			{"stump": Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.08)), "stump_r": 0.07, "parent": "weapon", "mass": 8.0})


func armed() -> bool:
	return has_limb("barrel_0") or has_limb("barrel_1")


## Sin la minigun (o sin sus dos cañones) no dispara. Sin el brazo que la sujeta dispara abriéndose
## mucho más. Con un solo cañón, a la mitad de cadencia.
func _on_limb_lost(_id: String) -> void:
	_update_legs(0.8)
	if not armed() and state != State.WALK:
		state = State.WALK
		_torso.rotation.y = 0.0


func _ai(delta: float) -> void:
	cooldown -= delta
	var sees := can_see_player()
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	# Avanza hasta su distancia de combate, la mantiene y, si te pegas a él, retrocede.
	var go := Vector3.ZERO
	if not sees or dist > FAR:
		go = hunt_dir(delta)
	elif dist < NEAR:
		go = open_dir(-dir, delta)
	go = spread_out(go, delta)
	var pace := 1.0
	match state:
		State.WALK:
			face(dir if sees else go, TURN * delta)
			set_glow(_cannon_mat, Color(1, 0.3, 0.05) * 0.3)
			if armed() and sees and cooldown <= 0.0 and dist < RANGE:
				state = State.WINDUP
				timer = WINDUP
				attacks_started += 1
				aim_point = player_target()
				Sfx.play("warn", 0.6, -3.0)
				Sfx.play("minigun_spin", 0.9, -3.0)
		State.WINDUP:
			pace = BURST_MOVE
			face(dir, TURN * 1.5 * delta)
			_track(delta)
			timer -= delta
			var k := 1.0 - timer / WINDUP
			set_glow(_cannon_mat, Color(1, 0.3, 0.05) * (0.5 + 5.0 * k))  # aviso: cañones al rojo
			_torso.rotation.y = sin(anim_time * 60.0) * 0.015 * k  # vibra al coger vueltas
			if timer <= 0.0:
				state = State.BURST
				timer = BURST_TIME
				_shot_timer = 0.0
		State.BURST:
			pace = BURST_MOVE
			var to_aim := aim_point - global_position
			face(Vector3(to_aim.x, 0, to_aim.z), TURN * 1.5 * delta)
			_track(delta)
			timer -= delta
			_shot_timer -= delta * boost
			if _shot_timer <= 0.0 and timer > 0.001:
				_shoot()
				_shot_timer += 1.0 / FIRE_RATE * (1.0 if has_limb("barrel_0") and has_limb("barrel_1") else 2.0)
			if timer <= 0.0 or time_since_seen > 1.2:
				state = State.RECOVER
				timer = RECOVER_TIME
		State.RECOVER:
			# Los cañones se enfrían y se encorva: el momento de atacarle.
			pace = 0.5
			face(dir if sees else go, TURN * 0.5 * delta)
			timer -= delta * boost
			set_glow(_cannon_mat, Color(1, 0.3, 0.05) * (0.3 + 2.0 * maxf(timer, 0.0) / RECOVER_TIME))
			if timer <= 0.0:
				state = State.WALK
				cooldown = 0.0
	velocity.x = go.x * SPEED * pace
	velocity.z = go.z * SPEED * pace
	_animate(delta)


## La puntería persigue al jugador con retraso (algo menos si un Dron lo potencia).
func _track(delta: float) -> void:
	aim_point = aim_point.move_toward(aim_target(), TRACK_SPEED * boost * delta)


func _shoot() -> void:
	bullets += 1
	Sfx.play("minigun", randf_range(0.8, 0.95), -7.0)
	var i := _next_muzzle
	if not has_limb("barrel_%d" % i):
		i = 1 - i
	_next_muzzle = 1 - i
	_barrels[i].position.z = -0.33  # retroceso del cañón que dispara
	if EnemyProjectiles.instance == null:
		return
	var from := _muzzles[i].global_position
	var s := SPREAD / boost * (1.0 if has_arm("r") else 2.8)
	var dir := (aim_point - from).normalized() + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))
	EnemyProjectiles.instance.spawn(from, dir.normalized() * BULLET_SPEED, BULLET_DAMAGE, "minigun")


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 3.6
	_leg_l.rotation.x = sin(ph) * 0.35 * k
	_leg_r.rotation.x = -sin(ph) * 0.35 * k
	parts["shin_l"].rotation.x = minf(sin(ph), 0.0) * 0.35 * k  # dobla la rodilla que va atrás
	parts["shin_r"].rotation.x = minf(-sin(ph), 0.0) * 0.35 * k
	_arm_l.rotation.x = -sin(ph) * 0.12 * k
	_arm_r.rotation.x = sin(ph) * 0.02 * k  # sujeta el arma: casi no se mueve
	_torso.rotation.z = sin(ph) * 0.05 * k
	_torso.rotation.x = lerpf(_torso.rotation.x, -0.14 if state == State.RECOVER else 0.0, delta * 4.0)
	bob.y = absf(sin(ph)) * 0.08 * k
	# El arma del hombro sube o baja hacia donde va a disparar; al enfriarse vuelve a la horizontal.
	var gun: Node3D = parts["weapon"]
	var pitch := 0.0
	if state == State.WINDUP or state == State.BURST:
		var a := aim_point - gun.global_position
		pitch = clampf(atan2(a.y, Vector2(a.x, a.z).length()), -0.9, 0.9)
	gun.rotation.x = lerpf(gun.rotation.x, pitch, minf(delta * 8.0, 1.0))
	for b in _barrels:
		b.position.z = move_toward(b.position.z, -0.45, delta * 1.5)
	_pose_legs(3.2)


func _death_anim(k: float) -> void:
	# Cae de rodillas y luego de frente.
	visual.position.y = -minf(k * 0.9 + _drop, 1.0)
	visual.rotation.x = -maxf(k - 0.4, 0.0) * 1.6
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.4, 0.1) * sin(k * PI) * 0.6
