class_name Player
extends CharacterBody3D
## Jugador PROVISIONAL de la Fase 2: solo el movimiento mínimo necesario para probar
## los controles (andar, salto, doble salto, deslizamiento). El movimiento definitivo,
## la física y la estamina se diseñan en la Fase 3.

signal jumped(jump_number: int)
signal slide_started
signal slide_ended

const MOVE_SPEED := 10.0
const JUMP_VELOCITY := 10.5
const GRAVITY := 30.0
const SLIDE_SPEED := 15.0
const MAX_JUMPS := 2
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.15
const STAND_HEIGHT := 1.8
const SLIDE_HEIGHT := 0.9
const EYE_STAND := 1.6
const EYE_SLIDE := 0.7
const PITCH_LIMIT := deg_to_rad(88.0)

## Entrada del joystick: x = lateral, y = adelante (+) / atrás (-). Longitud 0..1.
var move_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0

var jumps_used := 0
var is_sliding := false
var slide_dir := Vector3.FORWARD
var time_since_floor := 0.0
var jump_buffer := 0.0

# Estadísticas para el tutorial y las pruebas.
var distance_moved := 0.0
var total_look := 0.0
var jump_count := 0
var double_jump_count := 0
var slide_time := 0.0

var camera: Camera3D
var weapons: WeaponController
var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _want_stand := false


func _ready() -> void:
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.4
	_capsule.height = STAND_HEIGHT
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	_shape.position.y = STAND_HEIGHT * 0.5
	add_child(_shape)

	camera = Camera3D.new()
	camera.position.y = EYE_STAND
	camera.fov = 90.0
	camera.near = 0.05
	add_child(camera)
	camera.current = true

	weapons = WeaponController.new()
	add_child(weapons)
	weapons.setup(camera)
	floor_snap_length = 0.3


## Rotación de cámara en radianes. Se aplica al instante, sin suavizado.
func add_look(d_yaw: float, d_pitch: float) -> void:
	yaw = wrapf(yaw - d_yaw, -PI, PI)
	pitch = clampf(pitch - d_pitch, -PITCH_LIMIT, PITCH_LIMIT)
	total_look += absf(d_yaw) + absf(d_pitch)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation.y = yaw
	if camera:
		camera.rotation.x = pitch


func can_ground_jump() -> bool:
	return (is_on_floor() and velocity.y <= 0.0) or time_since_floor <= COYOTE_TIME


func can_air_jump() -> bool:
	return jumps_used < MAX_JUMPS and not can_ground_jump()


## Salto desde el suelo. Si se pide justo antes de aterrizar, se guarda un instante.
func request_jump() -> bool:
	if is_sliding:
		stop_slide()
	if can_ground_jump() and jumps_used == 0:
		_do_jump()
		return true
	jump_buffer = JUMP_BUFFER
	return false


## Doble salto (segunda pulsación rápida, en el aire).
func request_double_jump() -> bool:
	if jumps_used < MAX_JUMPS and not can_ground_jump():
		_do_jump()
		return true
	return false


func _do_jump() -> void:
	if jumps_used == 0 and not can_ground_jump():
		jumps_used = 1  # caer de un borde consume el primer salto
	velocity.y = JUMP_VELOCITY
	jumps_used += 1
	time_since_floor = COYOTE_TIME + 1.0
	jump_buffer = 0.0
	if jumps_used >= 2:
		double_jump_count += 1
	else:
		jump_count += 1
	jumped.emit(jumps_used)


func start_slide() -> bool:
	if is_sliding or not is_on_floor():
		return false
	var horiz := Vector3(velocity.x, 0, velocity.z)
	if horiz.length() > 1.0:
		slide_dir = horiz.normalized()
	else:
		slide_dir = -global_transform.basis.z
		slide_dir.y = 0
		slide_dir = slide_dir.normalized()
	is_sliding = true
	_want_stand = false
	_set_height(SLIDE_HEIGHT, EYE_SLIDE)
	slide_started.emit()
	return true


func stop_slide() -> void:
	if not is_sliding:
		return
	is_sliding = false
	_want_stand = true
	slide_ended.emit()


func _set_height(h: float, eye: float) -> void:
	_capsule.height = h
	_shape.position.y = h * 0.5
	camera.position.y = eye


func _try_stand() -> void:
	# Solo se levanta si hay espacio sobre la cabeza.
	var params := PhysicsShapeQueryParameters3D.new()
	var probe := CapsuleShape3D.new()
	probe.radius = _capsule.radius * 0.95
	probe.height = STAND_HEIGHT
	params.shape = probe
	params.transform = Transform3D(Basis(), global_position + Vector3(0, STAND_HEIGHT * 0.5 + 0.05, 0))
	params.exclude = [get_rid()]
	if get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty():
		_set_height(STAND_HEIGHT, EYE_STAND)
		_want_stand = false


func _physics_process(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		time_since_floor = 0.0
		jumps_used = 0
	else:
		time_since_floor += delta
		velocity.y -= GRAVITY * delta

	if jump_buffer > 0.0:
		jump_buffer -= delta
		if can_ground_jump() and jumps_used == 0:
			_do_jump()

	var basis_yaw := Basis(Vector3.UP, yaw)
	if is_sliding:
		velocity.x = slide_dir.x * SLIDE_SPEED
		velocity.z = slide_dir.z * SLIDE_SPEED
		if is_on_floor():
			slide_time += delta
	else:
		# Sin aceleración artificial: la velocidad sigue al joystick al instante.
		# La entrada ya llega limitada a un círculo, así que en diagonal no se pierde velocidad.
		var wish := basis_yaw * Vector3(move_input.x, 0, -move_input.y)
		velocity.x = wish.x * MOVE_SPEED
		velocity.z = wish.z * MOVE_SPEED

	if _want_stand:
		_try_stand()

	var before := global_position
	move_and_slide()
	var moved := global_position - before
	moved.y = 0
	distance_moved += moved.length()

	if global_position.y < -30.0:
		respawn()


func respawn() -> void:
	global_position = Vector3(0, 1, 6)
	velocity = Vector3.ZERO
	yaw = 0
	pitch = 0
	_apply_rotation()
