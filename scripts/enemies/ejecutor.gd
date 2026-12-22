class_name Ejecutor
extends Enemy
## EJECUTOR INFERNAL. Amenaza a distancia.
## Humanoide demoníaco mecánico, delgado y oscuro, con un único ojo rojo y un rifle de
## precisión integrado en el brazo.
##  1. Busca una posición desde la que te vea (a 16-28 m) y va hacia ella.
##  2. Apunta con un LÁSER ROJO visible (1,3 s). El láser te sigue, pero más despacio de lo que
##     corres: moviéndote rápido se queda atrás.
##  3. FIJA el tiro: el láser deja de seguirte y parpadea 0,35 s (último aviso).
##  4. Dispara un proyectil muy rápido y potente hacia donde apuntaba. Si te has apartado, falla.
##  5. Cambia de posición y vuelve a empezar.
## Vida media-baja. Punto débil: la cabeza (el ojo).

enum State { REPOSITION, AIM, LOCK, RECOVER }

const SPEED := 7.0
const DIST_MIN := 16.0
const DIST_MAX := 28.0
const AIM_TIME := 1.3
const LOCK_TIME := 0.35
const RECOVER_TIME := 0.5
const TRACK_SPEED := 9.0        # m/s a los que el láser persigue al jugador
const SHOT_SPEED := 90.0
const SHOT_DAMAGE := 35.0
const REPOSITION_MAX := 4.0

var state := State.REPOSITION
var timer := 0.0
var aim_point := Vector3.ZERO
var spot := Vector3.INF
var shots := 0
var relocations_done := 0
var _repo_time := 0.0
var _hunt_left := 0.0          # sin sitio alcanzable: va hacia el jugador hasta verlo
var _last_spot := Vector3.INF

var _laser: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _barrel_tip: Node3D
var _eye: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _rifle: Node3D


func _build() -> void:
	accel = 35.0
	biological = false
	enemy_name = "Ejecutor infernal"
	max_health = 50.0
	color = Color(1, 0.05, 0.1)
	radius = 0.45
	crit_multiplier = 2.5
	death_sound = "mech_death"
	death_time = 0.9
	sight_range = 60.0
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	add_shape(cap, Vector3(0, 0.88, 0))
	var head := SphereShape3D.new()
	head.radius = 0.2
	weak_shape = add_shape(head, Vector3(0, 1.95, 0))

	var dark := make_mat(Color(0.06, 0.055, 0.065), 0.03, 0.6, 0.4)
	var bone := make_mat(Color(0.22, 0.2, 0.2), 0.03, 0.4, 0.6)
	var flesh := make_mat(Color(0.3, 0.02, 0.04), 0.35)
	_eye_mat = glow_mat(Color(1, 0.03, 0.05), 3.0)

	_leg_l = add_pivot(Vector3(-0.12, 0.95, 0))
	_leg_r = add_pivot(Vector3(0.12, 0.95, 0))
	for leg in [_leg_l, _leg_r]:
		add_mesh(box(Vector3(0.11, 0.5, 0.13)), Vector3(0, -0.25, 0), dark, leg)
		add_mesh(box(Vector3(0.08, 0.48, 0.09)), Vector3(0, -0.72, 0.05), bone, leg)
		add_mesh(prism(Vector3(0.1, 0.12, 0.25)), Vector3(0, -0.95, -0.05), dark, leg)
	# Torso estrecho, columna al descubierto.
	add_mesh(box(Vector3(0.36, 0.7, 0.22)), Vector3(0, 1.32, 0), dark)
	add_mesh(box(Vector3(0.12, 0.6, 0.06)), Vector3(0, 1.3, 0.13), flesh)
	add_mesh(box(Vector3(0.5, 0.08, 0.2)), Vector3(0, 1.66, 0), bone)
	# Cabeza alargada con un único ojo rojo y dos púas.
	_eye = add_pivot(Vector3(0, 1.95, 0))
	add_mesh(box(Vector3(0.22, 0.32, 0.26)), Vector3.ZERO, dark, _eye)
	add_mesh(sphere(0.07), Vector3(0, 0.02, -0.13), _eye_mat, _eye)
	add_mesh(prism(Vector3(0.05, 0.22, 0.05)), Vector3(-0.08, 0.25, 0.05), bone, _eye)
	add_mesh(prism(Vector3(0.05, 0.22, 0.05)), Vector3(0.08, 0.25, 0.05), bone, _eye)
	# Brazo izquierdo fino.
	add_mesh(box(Vector3(0.08, 0.7, 0.08)), Vector3(-0.27, 1.3, 0), dark).rotation.z = 0.1
	# Rifle de precisión integrado en el brazo derecho.
	_rifle = add_pivot(Vector3(0.24, 1.55, 0))
	add_mesh(box(Vector3(0.1, 0.12, 0.45)), Vector3(0, -0.05, -0.2), dark, _rifle)
	var barrel := add_mesh(cylinder(0.025, 0.035, 1.0), Vector3(0, -0.04, -0.9), bone, _rifle)
	barrel.rotation.x = PI / 2.0
	add_mesh(box(Vector3(0.05, 0.06, 0.2)), Vector3(0, 0.05, -0.3), _eye_mat, _rifle)  # mira roja
	_barrel_tip = add_pivot(Vector3(0, -0.04, -1.42), _rifle)
	_laser = make_laser()


func _ai(delta: float) -> void:
	var sees := can_see_player()
	var target := player_target()
	match state:
		State.REPOSITION:
			_laser.visible = false
			set_glow(_eye_mat, Color(1, 0.03, 0.05) * 3.0)
			_repo_time += delta
			_hunt_left = maxf(_hunt_left - delta, 0.0)
			if spot == Vector3.INF and aware and _hunt_left <= 0.0:
				spot = _find_spot()
			var go := Vector3.ZERO
			if spot != Vector3.INF:
				go = go_to_dir(spot, delta)
			else:
				go = hunt_dir(delta)
			face(go, delta * 8.0)
			velocity.x = go.x * SPEED
			velocity.z = go.z * SPEED
			var arrived := spot != Vector3.INF and Vector2(global_position.x - spot.x, global_position.z - spot.z).length() < 1.2
			# Si no llega al sitio elegido (pilar, esquina) y no te ve, busca otro.
			# Si ya falló una vez, deja de elegir sitios y va a buscarte hasta tenerte a la vista.
			if aware and spot != Vector3.INF and not sees and _repo_time > REPOSITION_MAX:
				spot = Vector3.INF
				_hunt_left = REPOSITION_MAX
				_repo_time = 0.0
			if sees and (arrived or _repo_time > REPOSITION_MAX or spot == Vector3.INF):
				state = State.AIM
				timer = AIM_TIME
				attacks_started += 1
				# El láser aparece a un lado del jugador y se desliza hacia él.
				var side := (target - global_position).cross(Vector3.UP).normalized()
				aim_point = target + side * (2.5 if randf() < 0.5 else -2.5)
				Sfx.play("sniper_charge", 1.0, -6.0)
		State.AIM:
			burst_move = true  # se planta en seco para apuntar
			velocity.x = 0
			velocity.z = 0
			_face_point(target, delta)
			# El láser sigue al jugador, pero más despacio de lo que corre.
			aim_point = aim_point.move_toward(target, TRACK_SPEED * delta)
			_draw_laser(0.03)
			set_glow(_eye_mat, Color(1, 0.03, 0.05) * (3.0 + 2.0 * (1.0 - timer / AIM_TIME)))
			timer -= delta
			if not sees and timer < AIM_TIME - 0.3:
				_relocate()
			elif timer <= 0.0:
				state = State.LOCK
				timer = LOCK_TIME
				Sfx.play("sniper_charge", 1.6, -2.0)
		State.LOCK:
			# Último aviso: el láser se queda fijo y parpadea.
			burst_move = true  # se planta en seco para apuntar
			velocity.x = 0
			velocity.z = 0
			_draw_laser(0.06 if fmod(anim_time, 0.1) < 0.05 else 0.02)
			set_glow(_eye_mat, Color(1, 0.2, 0.2) * 8.0)
			timer -= delta
			if timer <= 0.0:
				_fire()
				state = State.RECOVER
				timer = RECOVER_TIME
		State.RECOVER:
			_laser.visible = false
			burst_move = true  # se planta en seco para apuntar
			velocity.x = 0
			velocity.z = 0
			_rifle.position.z = move_toward(_rifle.position.z, 0.0, delta * 0.6)
			timer -= delta
			if timer <= 0.0:
				_relocate()
	_animate(delta)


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


func _relocate() -> void:
	_laser.visible = false
	state = State.REPOSITION
	_last_spot = global_position
	spot = Vector3.INF
	_repo_time = 0.0
	relocations_done += 1


## Busca un sitio a 16-28 m del jugador, con suelo y con vista hacia él, distinto del actual.
## Solo se calcula al cambiar de posición (unos pocos rayos), no en cada fotograma.
func _find_spot() -> Vector3:
	var space := get_world_3d().direct_space_state
	var centre := last_seen_pos if aware else player.global_position
	var best := Vector3.INF
	var best_cost := INF
	for i in 12:
		var ang := randf() * TAU
		var r := randf_range(DIST_MIN, DIST_MAX)
		var p := centre + Vector3(cos(ang) * r, 0, sin(ang) * r)
		var down := PhysicsRayQueryParameters3D.create(p + Vector3(0, 8, 0), p + Vector3(0, -8, 0), WeaponController.LAYER_WORLD)
		var g := space.intersect_ray(down)
		if g.is_empty() or (g["normal"] as Vector3).y < 0.7:
			continue
		var ground: Vector3 = g["position"]
		if absf(ground.y - global_position.y) > 0.8:
			continue  # no sabe trepar: solo sitios a su altura (no plataformas)
		var eye := ground + Vector3(0, 1.9, 0)
		var los := PhysicsRayQueryParameters3D.create(eye, player_target(), WeaponController.LAYER_WORLD)
		if not space.intersect_ray(los).is_empty():
			continue
		var cost := global_position.distance_to(ground)
		if _last_spot != Vector3.INF and ground.distance_to(_last_spot) < 6.0:
			cost += 30.0  # cambia de sitio de verdad
		if cost < best_cost:
			best_cost = cost
			best = ground
	return best


func _animate(_delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 9.0
	_leg_l.rotation.x = sin(ph) * 0.6 * k
	_leg_r.rotation.x = -sin(ph) * 0.6 * k
	if state == State.REPOSITION:
		_rifle.rotation.x = lerpf(_rifle.rotation.x, -0.5 * k, 0.1)  # rifle bajado al correr
	bob.y = absf(sin(ph)) * 0.04 * k


func _on_death() -> void:
	_laser.visible = false


## Puño: corta el apuntado con láser y el disparo.
func _on_interrupt() -> bool:
	var was := state == State.AIM or state == State.LOCK
	_laser.visible = false
	if was:
		state = State.RECOVER
		timer = RECOVER_TIME
	return was
