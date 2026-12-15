class_name Centinela
extends Enemy
## A DISTANCIA. Dron flotante que se desplaza de lado buscando línea de visión.
## Brilla 0,5 s antes de disparar una ráfaga de 3 proyectiles lentos.
## Es vulnerable (doble daño) mientras carga la ráfaga. Punto débil: el ojo.

enum State { MOVE, CHARGE, BURST }

const SPEED := 6.0
const PREFERRED_DIST := 14.0
const HOVER := 4.5
const CHARGE_TIME := 0.5
const SHOT_GAP := 0.15
const COOLDOWN := 2.2
const PROJ_SPEED := 18.0
const PROJ_DAMAGE := 8.0

var state := State.MOVE
var timer := 0.0
var cooldown := 1.5
var shots_left := 0
var strafe := 1.0
var strafe_timer := 0.0
var _eye_mat: StandardMaterial3D


func _build() -> void:
	enemy_name = "Centinela"
	max_health = 60.0
	color = Color(0.55, 0.45, 1.0)
	radius = 0.6
	uses_gravity = false
	add_shape(SphereShape3D.new(), Vector3.ZERO).shape.radius = 0.6
	var eye := SphereShape3D.new()
	eye.radius = 0.28
	weak_shape = add_shape(eye, Vector3(0, 0, -0.55))
	add_mesh(sphere(0.6), Vector3.ZERO, make_mat(color))
	_eye_mat = make_mat(Color(1, 0.9, 0.3), 0.6)
	add_mesh(sphere(0.28), Vector3(0, 0, -0.55), _eye_mat)
	add_mesh(box(Vector3(1.8, 0.12, 0.4)), Vector3(0, 0, 0.1), make_mat(color.darkened(0.3)))


func eye_position() -> Vector3:
	return global_position


func vulnerable_multiplier() -> float:
	return 2.0 if state == State.CHARGE else 1.0


var _blind := 0.0


func _ai(delta: float) -> void:
	var to_player := player_target() - global_position
	face(Vector3(to_player.x, 0, to_player.z), delta * 6.0)
	cooldown -= delta
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe = -strafe
		strafe_timer = randf_range(1.5, 2.5)
	# Mantiene distancia, se desplaza de lado y flota por encima del jugador.
	var flat := Vector3(to_player.x, 0, to_player.z)
	var dist := flat.length()
	var fwd := flat.normalized() if dist > 0.1 else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP)
	var want := side * strafe
	if _blind > 1.5 and dist > 4.0:
		want = fwd  # sin ángulo de tiro: se acerca (y sube) hasta ver al jugador
	elif dist > PREFERRED_DIST + 3.0:
		want += fwd
	elif dist < PREFERRED_DIST - 3.0:
		want -= fwd
	var vel := want.normalized() * SPEED
	# Si una pared le tapa la vista, sube por encima de las paredes (7 m) para buscar ángulo.
	_blind = 0.0 if can_see_player() else _blind + delta
	var hover := HOVER + (5.0 if _blind > 1.0 or stuck_time > 0.5 else 0.0)
	vel.y = clampf((player.global_position.y + hover - global_position.y) * 2.0, -4.0, 4.0)
	# Dentro de la arena.
	if absf(global_position.x) > 37.0:
		vel.x = -signf(global_position.x) * SPEED
	if absf(global_position.z) > 37.0:
		vel.z = -signf(global_position.z) * SPEED
	var slow := 0.3 if state != State.MOVE else 1.0
	velocity = Vector3(vel.x * slow, vel.y, vel.z * slow)

	match state:
		State.MOVE:
			_eye_mat.emission = Color(1, 0.9, 0.3) * 0.6
			if cooldown <= 0.0 and dist < 35.0 and can_see_player():
				state = State.CHARGE
				timer = CHARGE_TIME
				attacks_started += 1
				Sfx.play("warn", 1.3, -6.0)
		State.CHARGE:
			timer -= delta
			_eye_mat.emission = Color(1, 0.2, 0.1) * (2.0 + sin(timer * 60.0))
			if timer <= 0.0:
				state = State.BURST
				shots_left = 3
				timer = 0.0
		State.BURST:
			timer -= delta
			if timer <= 0.0:
				_shoot()
				shots_left -= 1
				timer = SHOT_GAP
				if shots_left <= 0:
					state = State.MOVE
					cooldown = COOLDOWN


func _shoot() -> void:
	if EnemyProjectiles.instance == null:
		return
	var from := global_position + (player_target() - global_position).normalized() * 0.8
	var dir := (player_target() - from).normalized()
	EnemyProjectiles.instance.spawn(from, dir * PROJ_SPEED, PROJ_DAMAGE)
	Sfx.play("enemy_shot", 1.0, -6.0)
