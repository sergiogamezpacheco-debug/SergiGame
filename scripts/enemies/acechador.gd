class_name Acechador
extends Enemy
## PERSIGUE. Corredor que te sigue sin parar. Se agacha 0,4 s y embiste en línea recta.
## Se esquiva saltando o deslizándose; si falla, queda aturdido 1 s (vulnerable).
## Punto débil: la cabeza.

enum State { CHASE, WINDUP, LUNGE, STUNNED }

const SPEED := 8.5
const LUNGE_RANGE := 7.0
const WINDUP_TIME := 0.4
const LUNGE_SPEED := 22.0
const LUNGE_TIME := 0.45
const STUN_TIME := 1.0
const DAMAGE := 20.0
const COOLDOWN := 1.2

var state := State.CHASE
var timer := 0.0
var cooldown := 0.5
var lunge_dir := Vector3.FORWARD
var lunge_hit := false
var _body: MeshInstance3D


func _build() -> void:
	enemy_name = "Acechador"
	max_health = 80.0
	color = Color(1.0, 0.35, 0.2)
	radius = 0.5
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.5
	add_shape(cap, Vector3(0, 0.75, 0))
	var head := SphereShape3D.new()
	head.radius = 0.3
	weak_shape = add_shape(head, Vector3(0, 1.75, -0.1))
	_body = add_mesh(box(Vector3(0.8, 1.4, 0.6)), Vector3(0, 0.75, 0), make_mat(color))
	add_mesh(sphere(0.3), Vector3(0, 1.75, -0.1), make_mat(Color(1, 0.85, 0.6), 0.4))
	add_mesh(box(Vector3(0.2, 0.2, 0.7)), Vector3(0.45, 1.0, -0.4), make_mat(color.darkened(0.4)))
	add_mesh(box(Vector3(0.2, 0.2, 0.7)), Vector3(-0.45, 1.0, -0.4), make_mat(color.darkened(0.4)))


func vulnerable_multiplier() -> float:
	return 1.5 if state == State.STUNNED else 1.0


func _ai(delta: float) -> void:
	cooldown -= delta
	var dir := flat_dir_to_player()
	match state:
		State.CHASE:
			var go := chase_dir(delta)
			face(go, delta * 8.0)
			velocity.x = go.x * SPEED
			velocity.z = go.z * SPEED
			_body.scale = Vector3.ONE
			if cooldown <= 0.0 and distance_to_player() < LUNGE_RANGE and can_see_player():
				state = State.WINDUP
				timer = WINDUP_TIME
				attacks_started += 1
				Sfx.play("warn", 0.8, -4.0)
		State.WINDUP:
			face(dir, delta * 10.0)
			velocity.x = 0
			velocity.z = 0
			_body.scale = Vector3(1.15, 0.75, 1.15)  # se agacha: aviso
			timer -= delta
			if timer <= 0.0:
				state = State.LUNGE
				timer = LUNGE_TIME
				lunge_dir = dir
				lunge_hit = false
				_body.scale = Vector3(0.9, 1.1, 1.2)
		State.LUNGE:
			velocity.x = lunge_dir.x * LUNGE_SPEED
			velocity.z = lunge_dir.z * LUNGE_SPEED
			timer -= delta
			var to_p := player.global_position - global_position
			if not lunge_hit and Vector2(to_p.x, to_p.z).length() < 1.3 and absf(to_p.y) < 1.4:
				lunge_hit = true
				player.take_damage(DAMAGE, global_position)
			if timer <= 0.0:
				if lunge_hit:
					state = State.CHASE
					cooldown = COOLDOWN
				else:
					state = State.STUNNED
					timer = STUN_TIME
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0, delta * 40.0)
			velocity.z = move_toward(velocity.z, 0, delta * 40.0)
			_body.scale = Vector3(1, 1, 1)
			visual.rotation.z = sin(timer * 30.0) * 0.15
			timer -= delta
			if timer <= 0.0:
				visual.rotation.z = 0
				state = State.CHASE
				cooldown = COOLDOWN
