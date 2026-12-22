class_name Verdugo
extends Enemy
## BLINDADO PESADO. Tanque.
## Máquina de guerra gigante (2,8 m) con blindaje negro muy grueso, cuernos y carne demoníaca
## en las juntas, dos cañones en los hombros y un núcleo de energía infernal en el pecho.
##  - BLINDAJE: los disparos al cuerpo hacen solo un 35 % del daño (chispa gris y sonido metálico).
##  - NÚCLEO DEL PECHO: punto débil, daño x2,5. Hay que darle de frente, desde arriba o en la pared.
## Avanza despacio hasta 9-18 m. Ataque, la MINIGUN de los hombros: los cañones se ponen al rojo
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

	var armor := make_mat(Color(0.08, 0.075, 0.075), 0.03, 0.8, 0.45)
	var plate := make_mat(Color(0.17, 0.15, 0.14), 0.03, 0.7, 0.55)
	var flesh := make_mat(Color(0.4, 0.04, 0.03), 0.4)
	var horn := make_mat(Color(0.3, 0.27, 0.22), 0.03, 0.2, 0.7)
	_core_mat = glow_mat(Color(1, 0.18, 0.03), 2.5)
	_cannon_mat = glow_mat(Color(1, 0.3, 0.05), 0.3)
	var eye := glow_mat(Color(1, 0.05, 0.02), 3.0)

	_leg_l = add_pivot(Vector3(-0.45, 1.1, 0.1))
	_leg_r = add_pivot(Vector3(0.45, 1.1, 0.1))
	for leg in [_leg_l, _leg_r]:
		add_mesh(box(Vector3(0.5, 0.6, 0.55)), Vector3(0, -0.28, 0), armor, leg)
		add_mesh(box(Vector3(0.22, 0.2, 0.22)), Vector3(0, -0.62, 0), flesh, leg)
		add_mesh(box(Vector3(0.46, 0.45, 0.5)), Vector3(0, -0.85, -0.02), plate, leg)
		add_mesh(box(Vector3(0.55, 0.12, 0.75)), Vector3(0, -1.06, -0.1), armor, leg)
	_torso = add_pivot(Vector3(0, 1.15, 0))
	add_mesh(box(Vector3(1.0, 0.4, 0.7)), Vector3(0, 0.2, 0.05), flesh, _torso)   # cintura de carne
	add_mesh(box(Vector3(1.7, 1.1, 1.05)), Vector3(0, 0.9, 0.05), armor, _torso)
	add_mesh(box(Vector3(1.2, 0.5, 0.12)), Vector3(0, 1.0, -0.5), plate, _torso)
	# Núcleo infernal en el pecho, enmarcado por placas.
	add_mesh(sphere(0.28), Vector3(0, 0.7, -0.52), _core_mat, _torso)
	add_mesh(box(Vector3(0.1, 0.6, 0.12)), Vector3(-0.36, 0.7, -0.52), plate, _torso)
	add_mesh(box(Vector3(0.1, 0.6, 0.12)), Vector3(0.36, 0.7, -0.52), plate, _torso)
	# Cabeza pequeña hundida entre los hombros, con ojos y cuernos.
	add_mesh(box(Vector3(0.45, 0.35, 0.45)), Vector3(0, 1.6, -0.15), plate, _torso)
	add_mesh(box(Vector3(0.3, 0.05, 0.03)), Vector3(0, 1.62, -0.38), eye, _torso)
	for sx in [-1.0, 1.0]:
		var h := add_mesh(cylinder(0.02, 0.1, 0.6), Vector3(sx * 0.32, 1.9, -0.1), horn, _torso)
		h.rotation = Vector3(-0.3, 0, -sx * 0.5)
	# Cañones pesados en los hombros.
	for sx in [-1.0, 1.0]:
		add_mesh(box(Vector3(0.45, 0.35, 0.6)), Vector3(sx * 0.65, 1.55, 0.1), armor, _torso)
		var b := add_mesh(cylinder(0.12, 0.14, 0.8), Vector3(sx * 0.65, 1.6, -0.45), plate, _torso)
		b.rotation.x = PI / 2.0
		_barrels.append(b)
		add_mesh(cylinder(0.1, 0.1, 0.05), Vector3(sx * 0.65, 1.6, -0.86), _cannon_mat, _torso).rotation.x = PI / 2.0
		_muzzles.append(add_pivot(Vector3(sx * 0.65, 1.6, -0.95), _torso))
	# Brazos enormes.
	_arm_l = add_pivot(Vector3(-1.0, 1.25, 0.05), _torso)
	_arm_r = add_pivot(Vector3(1.0, 1.25, 0.05), _torso)
	for arm in [_arm_l, _arm_r]:
		add_mesh(box(Vector3(0.4, 0.8, 0.45)), Vector3(0, -0.4, 0), armor, arm)
		add_mesh(box(Vector3(0.5, 0.55, 0.55)), Vector3(0, -1.0, -0.05), plate, arm)
		add_mesh(prism(Vector3(0.4, 0.25, 0.4)), Vector3(0, -1.38, -0.05), horn, arm).rotation.x = PI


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
			if sees and cooldown <= 0.0 and dist < RANGE:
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
				_shot_timer += 1.0 / FIRE_RATE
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
	_next_muzzle = (_next_muzzle + 1) % _muzzles.size()
	_barrels[i].position.z = -0.33  # retroceso del cañón que dispara
	if EnemyProjectiles.instance == null:
		return
	var from := _muzzles[i].global_position
	var s := SPREAD / boost
	var dir := (aim_point - from).normalized() + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))
	EnemyProjectiles.instance.spawn(from, dir.normalized() * BULLET_SPEED, BULLET_DAMAGE, "minigun")


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 3.6
	_leg_l.rotation.x = sin(ph) * 0.35 * k
	_leg_r.rotation.x = -sin(ph) * 0.35 * k
	_arm_l.rotation.x = -sin(ph) * 0.15 * k
	_arm_r.rotation.x = sin(ph) * 0.15 * k
	_torso.rotation.z = sin(ph) * 0.05 * k
	_torso.rotation.x = lerpf(_torso.rotation.x, -0.14 if state == State.RECOVER else 0.0, delta * 4.0)
	bob.y = absf(sin(ph)) * 0.08 * k
	for b in _barrels:
		b.position.z = move_toward(b.position.z, -0.45, delta * 1.5)


func _death_anim(k: float) -> void:
	# Cae de rodillas y luego de frente.
	visual.position.y = -k * 0.9
	visual.rotation.x = -maxf(k - 0.4, 0.0) * 1.6
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.4, 0.1) * sin(k * PI) * 0.6
