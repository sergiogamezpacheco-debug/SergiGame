class_name Verdugo
extends Enemy
## VERDUGO BLINDADO. Enemigo resistente.
## Máquina de guerra gigante (2,8 m) con blindaje negro muy grueso, cuernos y carne demoníaca
## en las juntas, dos cañones pesados en los hombros y un núcleo de energía infernal en el pecho.
##  - BLINDAJE: los disparos al cuerpo hacen solo un 35 % del daño (chispa gris y sonido metálico).
##  - NÚCLEO DEL PECHO: punto débil, daño x2,5. Hay que darle de frente, desde arriba o en la pared.
## Se mueve despacio. Ataques:
##  - RÁFAGA PESADA: los cañones de los hombros se ponen al rojo 0,8 s (aviso) y dispara 5
##    proyectiles pesados que explotan al chocar. Se esquivan moviéndose.
##  - GOLPE DE ÁREA: si estás cerca, levanta los brazos 1 s mientras un anillo rojo marca el
##    alcance en el suelo; al golpear, una onda recorre el suelo. Se esquiva SALTANDO o saliendo del anillo.

enum State { WALK, BURST_WINDUP, BURST, SLAM_WINDUP, SLAM_RECOVER }

const SPEED := 2.8
const TURN := 1.4
const BURST_WINDUP := 0.8
const SHOTS := 5
const SHOT_GAP := 0.28
const SHELL_SPEED := 20.0
const SHELL_DAMAGE := 8.0
const SLAM_RANGE := 8.0
const SLAM_WINDUP := 1.0
const SLAM_RECOVER := 0.9
const WAVE_SPEED := 13.0
const WAVE_DAMAGE := 28.0
const BURST_COOLDOWN := 3.0
const SLAM_COOLDOWN := 4.5

var state := State.WALK
var timer := 0.0
var burst_cooldown := 1.5
var slam_cooldown := 2.0
var shots_left := 0
var wave_radius := -1.0
var wave_hit := false
var shells := 0
var slams := 0
var _wave_origin := Vector3.ZERO

var _wave_mesh: MeshInstance3D
var _warn_ring: MeshInstance3D
var _cannon_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _torso: Node3D
var _muzzles: Array[Node3D] = []
var _next_muzzle := 0


func _build() -> void:
	heavy = true  # demasiado pesado para empujarlo o interrumpirlo
	accel = 12.0  # arranca y frena despacio
	biological = false
	enemy_name = "Verdugo blindado"
	max_health = 450.0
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
		add_mesh(cylinder(0.1, 0.1, 0.05), Vector3(sx * 0.65, 1.6, -0.86), _cannon_mat, _torso).rotation.x = PI / 2.0
		_muzzles.append(add_pivot(Vector3(sx * 0.65, 1.6, -0.95), _torso))
	# Brazos enormes (los levanta para el golpe de área).
	_arm_l = add_pivot(Vector3(-1.0, 1.25, 0.05), _torso)
	_arm_r = add_pivot(Vector3(1.0, 1.25, 0.05), _torso)
	for arm in [_arm_l, _arm_r]:
		add_mesh(box(Vector3(0.4, 0.8, 0.45)), Vector3(0, -0.4, 0), armor, arm)
		add_mesh(box(Vector3(0.5, 0.55, 0.55)), Vector3(0, -1.0, -0.05), plate, arm)
		add_mesh(prism(Vector3(0.4, 0.25, 0.4)), Vector3(0, -1.38, -0.05), horn, arm).rotation.x = PI

	# Onda del golpe y anillo de aviso.
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(1, 0.3, 0.05)
	tm.material = wmat
	_wave_mesh = MeshInstance3D.new()
	_wave_mesh.mesh = tm
	_wave_mesh.top_level = true
	_wave_mesh.visible = false
	add_child(_wave_mesh)
	_warn_ring = make_ground_warning(SLAM_RANGE + 1.0)


func _ai(delta: float) -> void:
	burst_cooldown -= delta
	slam_cooldown -= delta
	_update_wave(delta)
	var sees := can_see_player()
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	match state:
		State.WALK:
			var go := hunt_dir(delta)
			face(dir if sees else go, TURN * delta)
			velocity.x = go.x * SPEED
			velocity.z = go.z * SPEED
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, delta * 4.0)
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, delta * 4.0)
			set_glow(_cannon_mat, Color(1, 0.3, 0.05) * 0.3)
			if sees and slam_cooldown <= 0.0 and dist < SLAM_RANGE and absf(to_p.y) < 2.0:
				state = State.SLAM_WINDUP
				timer = SLAM_WINDUP
				attacks_started += 1
				Sfx.play("slam_warn", 1.0, -1.0)
				_warn_ring.visible = true
			elif sees and burst_cooldown <= 0.0 and dist < 35.0:
				state = State.BURST_WINDUP
				timer = BURST_WINDUP
				attacks_started += 1
				Sfx.play("warn", 0.6, -3.0)
		State.BURST_WINDUP:
			face(dir, TURN * 1.5 * delta)
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			var k := 1.0 - timer / BURST_WINDUP
			set_glow(_cannon_mat, Color(1, 0.3, 0.05) * (0.5 + 5.0 * k))  # aviso: cañones al rojo
			if timer <= 0.0:
				state = State.BURST
				shots_left = SHOTS
				timer = 0.0
		State.BURST:
			face(dir, TURN * delta)
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				_shoot()
				shots_left -= 1
				timer = SHOT_GAP
				if shots_left <= 0:
					state = State.WALK
					burst_cooldown = BURST_COOLDOWN
		State.SLAM_WINDUP:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			var k := 1.0 - timer / SLAM_WINDUP
			_arm_l.rotation.x = lerpf(0.0, 2.6, k)
			_arm_r.rotation.x = lerpf(0.0, 2.6, k)
			_warn_ring.global_position = global_position + Vector3(0, 0.06, 0)
			_warn_ring.scale = Vector3(1, 0.05, 1) * (0.6 + 0.4 * k)
			_warn_ring.scale.y = 0.05
			if timer <= 0.0:
				_slam()
				state = State.SLAM_RECOVER
				timer = SLAM_RECOVER
		State.SLAM_RECOVER:
			velocity.x = 0
			velocity.z = 0
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.3, delta * 10.0)
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.3, delta * 10.0)
			timer -= delta
			if timer <= 0.0:
				state = State.WALK
				slam_cooldown = SLAM_COOLDOWN
				burst_cooldown = maxf(burst_cooldown, 1.0)
	_animate(delta)


func _shoot() -> void:
	shells += 1
	Sfx.play("heavy_shot", randf_range(0.9, 1.05), -2.0)
	player.add_shake(0.05)
	if EnemyProjectiles.instance == null:
		return
	var m := _muzzles[_next_muzzle]
	_next_muzzle = (_next_muzzle + 1) % _muzzles.size()
	var from := m.global_position
	var dir := (player_target() - from).normalized()
	EnemyProjectiles.instance.spawn(from, dir * SHELL_SPEED, SHELL_DAMAGE, "shell")


func _slam() -> void:
	slams += 1
	_warn_ring.visible = false
	Sfx.play("explosion", 0.5)
	player.add_shake(0.3)
	wave_radius = 0.8
	wave_hit = false
	_wave_origin = global_position + Vector3(0, 0.15, 0)
	_wave_mesh.visible = true
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.3, -1.0), Color(1, 0.4, 0.1), 10, 6.0)


func _update_wave(delta: float) -> void:
	if wave_radius < 0.0:
		return
	wave_radius += WAVE_SPEED * delta
	_wave_mesh.global_position = _wave_origin
	_wave_mesh.scale = Vector3(wave_radius, 1.5, wave_radius)
	var to_p := player.global_position - _wave_origin
	var flat := Vector2(to_p.x, to_p.z).length()
	var on_ground := player.is_on_floor() and absf(player.global_position.y - global_position.y) < 0.8
	if not wave_hit and on_ground and absf(flat - wave_radius) < 1.0:
		wave_hit = true
		player.take_damage(WAVE_DAMAGE, _wave_origin)
	if wave_radius >= SLAM_RANGE + 1.0:
		wave_radius = -1.0
		_wave_mesh.visible = false


func _animate(_delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 4.5
	_leg_l.rotation.x = sin(ph) * 0.35 * k
	_leg_r.rotation.x = -sin(ph) * 0.35 * k
	_torso.rotation.z = sin(ph) * 0.05 * k
	bob.y = absf(sin(ph)) * 0.08 * k


func _on_death() -> void:
	_warn_ring.visible = false
	_wave_mesh.visible = false
	wave_radius = -1.0


func _death_anim(k: float) -> void:
	# Cae de rodillas y luego de frente.
	visual.position.y = -k * 0.9
	visual.rotation.x = -maxf(k - 0.4, 0.0) * 1.6
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.4, 0.1) * sin(k * PI) * 0.6
