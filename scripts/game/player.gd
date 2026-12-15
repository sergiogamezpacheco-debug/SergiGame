class_name Player
extends CharacterBody3D
## Jugador: movimiento base, salto, doble salto, deslizamiento, carrera por paredes y estamina.
## Los valores de estamina son PROVISIONALES y se pueden ajustar en el menú (Ajustes de prueba).

signal jumped(jump_number: int)
signal slide_started
signal slide_ended
signal wallrun_started
signal wallrun_ended(reason: String)
signal damaged(amount: float, from_position: Vector3)
signal died

const JUMP_VELOCITY := 10.5
const GRAVITY := 30.0
const MAX_JUMPS := 2
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.15
const STAND_HEIGHT := 1.8
const SLIDE_HEIGHT := 0.9
const EYE_STAND := 1.6
const EYE_SLIDE := 0.7
const PITCH_LIMIT := deg_to_rad(88.0)

# Carrera por paredes.
const WALLRUN_OVER_RUN := 4.0        # en la pared vas al menos esto por encima de correr, antes del impulso
const WALLRUN_MIN_ALONG := 2.0       # velocidad mínima a lo largo de la pared para engancharse
const WALLRUN_STICK := 2.0           # empuje hacia la pared para mantener el contacto
const WALLRUN_VERTICAL_DAMP := 10.0  # la velocidad vertical se anula rápido al engancharse
const WALLRUN_RESIDUAL_TIME := 0.3   # impulso residual al agotarse la estamina
const WALLRUN_DETACH_PUSH := 2.0     # separación de la pared al caer
const WALLRUN_REATTACH_DELAY := 0.35 # tiempo antes de poder volver a la misma pared
const WALLRUN_TILT := deg_to_rad(8.0)
const WALL_JUMP_PUSH := 7.0

const SLIDE_OVER_RUN := 4.0

const STAMINA_MAX := 100.0
const HEALTH_MAX := 100.0
const SPAWN_POINT := Vector3(0, 1, 6)  # sala de pruebas; cada nivel puede cambiarlo
const STAMINA_MIN_START := 10.0   # PROVISIONAL: mínimo para empezar a deslizar o correr por la pared

## Entrada del joystick: x = lateral, y = adelante (+) / atrás (-). Longitud 0..1.
var move_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0

var jumps_used := 0
var is_sliding := false
var slide_dir := Vector3.FORWARD
var time_since_floor := 0.0
var jump_buffer := 0.0

var stamina := STAMINA_MAX
var health := HEALTH_MAX
var _since_damage := 100.0
var deaths := 0
var _shake := 0.0
var is_wall_running := false
var wall_normal := Vector3.ZERO
var wall_dir := Vector3.ZERO
var wall_residual := 0.0          # > 0: agotado, conservando el impulso residual
var _last_wall: Object
var _reattach_timer := 0.0
var _exhausted_lock := false      # tras agotarse en una pared, no se vuelve a enganchar hasta tocar suelo
var bonus_speed := 0.0
var slide_speed := 0.0
var slide_peak := 0.0             # velocidad del golpe inicial
var slide_floor := 0.0            # velocidad sostenida tras el golpe
var _slide_elapsed := 0.0
var wall_speed := 0.0
var _bonus_timer := 0.0
var _bonus_start := 0.0
var _bonus_hold := 0.0
var _bonus_fade := 0.0
var _tilt := 0.0

# Estadísticas para el tutorial y las pruebas.
var distance_moved := 0.0
var total_look := 0.0
var jump_count := 0
var double_jump_count := 0
var slide_time := 0.0
var wallrun_time := 0.0
var wallrun_count := 0

var camera: Camera3D
var weapons: WeaponController
var arms: FirstPersonArms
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

	collision_layer = WeaponController.LAYER_PLAYER
	collision_mask = WeaponController.LAYER_WORLD | WeaponController.LAYER_PLAYER_ONLY
	weapons = WeaponController.new()
	add_child(weapons)
	weapons.setup(camera, self)
	arms = FirstPersonArms.new()
	camera.add_child(arms)
	arms.setup(self)
	floor_snap_length = 0.3


# ------------------------------------------------------------------ cámara

## Rotación de cámara en radianes. Se aplica al instante, sin suavizado.
func add_look(d_yaw: float, d_pitch: float) -> void:
	yaw = wrapf(yaw - d_yaw, -PI, PI)
	pitch = clampf(pitch - d_pitch, -PITCH_LIMIT, PITCH_LIMIT)
	total_look += absf(d_yaw) + absf(d_pitch)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation.y = yaw
	if camera:
		camera.rotation = Vector3(pitch, 0, _tilt)
		# Sacudida solo visual: desplaza la cámara un poco, no cambia hacia dónde se apunta.
		camera.h_offset = randf_range(-1, 1) * _shake * 0.15 if _shake > 0.0 else 0.0
		camera.v_offset = randf_range(-1, 1) * _shake * 0.15 if _shake > 0.0 else 0.0


# ------------------------------------------------------------------ estamina

func _cost(key: String) -> float:
	return float(Settings.get_value(key))


func stamina_ratio() -> float:
	return stamina / STAMINA_MAX


func _update_stamina(delta: float) -> void:
	if is_sliding:
		stamina -= _cost("stamina_slide_cost") * delta
	elif is_wall_running and wall_residual <= 0.0:
		stamina -= _cost("stamina_wallrun_cost") * delta
	else:
		# Sin espera previa: la recuperación empieza en cuanto se deja de usar la habilidad.
		stamina += STAMINA_MAX / maxf(_cost("stamina_regen_time"), 0.1) * delta
	stamina = clampf(stamina, 0.0, STAMINA_MAX)


# ------------------------------------------------------------------ salto

func can_ground_jump() -> bool:
	return (is_on_floor() and velocity.y <= 0.0) or time_since_floor <= COYOTE_TIME


func can_air_jump() -> bool:
	return jumps_used < MAX_JUMPS and not can_ground_jump()


## Salto desde el suelo. Si se pide justo antes de aterrizar, se guarda un instante.
func request_jump() -> bool:
	if is_wall_running:
		_wall_jump()
		return true
	if is_sliding:
		stop_slide()
	if can_ground_jump() and jumps_used == 0:
		_do_jump()
		return true
	jump_buffer = JUMP_BUFFER
	return false


## Doble salto (segunda pulsación rápida, en el aire).
func request_double_jump() -> bool:
	if is_wall_running:
		_wall_jump()
		return true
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


## PROVISIONAL: saltar durante la carrera por paredes separa de la pared (pendiente de decidir).
func _wall_jump() -> void:
	var n := wall_normal
	_end_wallrun("salto", false)
	velocity += n * WALL_JUMP_PUSH
	velocity.y = JUMP_VELOCITY
	jumps_used = 1
	jump_count += 1
	jumped.emit(1)


# ------------------------------------------------------------------ deslizamiento

func start_slide() -> bool:
	if is_sliding or not is_on_floor() or stamina < STAMINA_MIN_START:
		return false
	var horiz := Vector3(velocity.x, 0, velocity.z)
	if horiz.length() > 1.0:
		slide_dir = horiz.normalized()
	else:
		slide_dir = -global_transform.basis.z
		slide_dir.y = 0
		slide_dir = slide_dir.normalized()
	# Golpe corto de velocidad: se suma a la que ya se traía (así se encadena), con un tope,
	# y baja rápido hasta una velocidad sostenida mientras se sigue deslizando.
	var entry := maxf(horiz.length(), move_speed())
	var cap := _cost("max_speed")
	slide_peak = minf(entry + _cost("slide_boost"), cap)
	slide_floor = minf(maxf(entry + _cost("slide_boost") * _cost("slide_sustain"), move_speed() + SLIDE_OVER_RUN), slide_peak)
	slide_speed = slide_peak
	_slide_elapsed = 0.0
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
	# Decidido por Sergio: al terminar el deslizamiento la velocidad se reduce (rápido, sin conservarse).
	_set_bonus(slide_speed - move_speed(), 0.0, _cost("slide_end_fade"))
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


# ------------------------------------------------------------------ carrera por paredes

static func is_wallrun_surface(collider: Object, normal: Vector3) -> bool:
	return collider is Node and (collider as Node).is_in_group("wallrun") and absf(normal.y) < 0.3


func _try_start_wallrun() -> void:
	if is_wall_running or is_on_floor() or stamina < STAMINA_MIN_START or is_sliding or _exhausted_lock:
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		var collider := col.get_collider()
		if not is_wallrun_surface(collider, n):
			continue
		if collider == _last_wall and _reattach_timer > 0.0:
			continue
		n.y = 0
		n = n.normalized()
		var along := Vector3.UP.cross(n).normalized()
		# Dirección: la de la velocidad que traía (o la del joystick) proyectada sobre la pared.
		var ref := Vector3(velocity.x, 0, velocity.z)
		var wish := _wish_dir()
		if ref.length() < WALLRUN_MIN_ALONG and wish != Vector3.ZERO:
			ref = wish * WALLRUN_MIN_ALONG
		var a := ref.dot(along)
		if absf(a) < WALLRUN_MIN_ALONG * 0.5:
			# Viene casi de frente: usa hacia dónde mira la cámara.
			a = (-global_transform.basis.z).dot(along)
			if absf(a) < 0.2:
				continue
		wall_dir = along * signf(a)
		wall_normal = n
		var entry := Vector3(velocity.x, 0, velocity.z).length()
		wall_speed = minf(maxf(entry, move_speed() + WALLRUN_OVER_RUN) + _cost("wallrun_boost"), _cost("max_speed"))
		_last_wall = collider
		is_wall_running = true
		wall_residual = 0.0
		jumps_used = 1  # tras la pared queda disponible el doble salto
		wallrun_count += 1
		wallrun_started.emit()
		return


func _wall_still_there() -> bool:
	var from := global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from - wall_normal * (_capsule.radius + 0.5))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and is_wallrun_surface(hit["collider"], hit["normal"])


func _update_wallrun(delta: float) -> void:
	if wall_residual > 0.0:
		wall_residual -= delta
		if wall_residual <= 0.0:
			_exhausted_lock = true
			_end_wallrun("estamina", true)
			return
	elif stamina <= 0.0:
		# Sin estamina: un pequeño impulso residual antes de soltarse y caer.
		wall_residual = WALLRUN_RESIDUAL_TIME
	if is_on_floor():
		_end_wallrun("suelo", false)
		return
	if not _wall_still_there():
		_end_wallrun("fin de pared", false)
		return
	# El jugador puede soltarse empujando el joystick hacia fuera de la pared.
	var wish := _wish_dir()
	if wish.dot(wall_normal) > 0.7:
		_end_wallrun("joystick", false)
		return
	velocity.x = wall_dir.x * wall_speed - wall_normal.x * WALLRUN_STICK
	velocity.z = wall_dir.z * wall_speed - wall_normal.z * WALLRUN_STICK
	if wall_residual > 0.0:
		velocity.y -= GRAVITY * 0.35 * delta
	else:
		velocity.y = move_toward(velocity.y, 0.0, WALLRUN_VERTICAL_DAMP * delta * 3.0)
	wallrun_time += delta


func _end_wallrun(reason: String, detach: bool) -> void:
	if not is_wall_running:
		return
	is_wall_running = false
	wall_residual = 0.0
	_reattach_timer = WALLRUN_REATTACH_DELAY
	if detach:
		velocity.x += wall_normal.x * WALLRUN_DETACH_PUSH
		velocity.z += wall_normal.z * WALLRUN_DETACH_PUSH
	# Igual que al deslizar (pedido por Sergio): al terminar el wall-run la velocidad extra
	# baja hasta la de correr en "wallrun_end_fade" segundos, en vez de conservarse.
	_set_bonus(wall_speed - move_speed(), 0.0, _cost("wallrun_end_fade"))
	wallrun_ended.emit(reason)


## Velocidad de correr (ajustable en el menú).
func move_speed() -> float:
	return _cost("move_speed")


## Impulsos externos (onda del Mortero): la velocidad extra se conserva un rato y luego baja poco a poco.
func _grant_bonus(total_speed: float) -> void:
	var extra := total_speed - move_speed()
	if extra > bonus_speed:
		_set_bonus(extra, _cost("bonus_hold"), _cost("bonus_fade"))


func _set_bonus(extra: float, hold: float, fade: float) -> void:
	_bonus_start = maxf(extra, 0.0)
	bonus_speed = _bonus_start if fade > 0.0 else 0.0
	_bonus_timer = 0.0
	_bonus_hold = hold
	_bonus_fade = fade


func _update_bonus(delta: float) -> void:
	if bonus_speed <= 0.0:
		return
	_bonus_timer += delta
	if _bonus_timer <= _bonus_hold:
		bonus_speed = _bonus_start
	else:
		bonus_speed = _bonus_start * maxf(0.0, 1.0 - (_bonus_timer - _bonus_hold) / maxf(_bonus_fade, 0.05))


func current_max_speed() -> float:
	return move_speed() + bonus_speed


# ------------------------------------------------------------------ vida

## Daño recibido. Nunca bloquea el control: solo resta vida, sacude la cámara y avisa al HUD.
var invulnerable := false  # solo para pruebas


func take_damage(amount: float, from_position: Vector3) -> void:
	if health <= 0.0 or invulnerable:
		return
	health = maxf(health - amount, 0.0)
	_since_damage = 0.0
	add_shake(0.25)
	Sfx.play("hurt")
	damaged.emit(amount, from_position)
	if health <= 0.0:
		deaths += 1
		died.emit()
		respawn()


func _update_health(delta: float) -> void:
	_since_damage += delta
	if health < HEALTH_MAX and _since_damage >= _cost("health_regen_delay"):
		health = minf(health + _cost("health_regen_rate") * delta, HEALTH_MAX)


## Empujón externo (explosiones). Conserva la velocidad horizontal como velocidad extra
## para que el control aéreo no la borre.
func apply_impulse(v: Vector3) -> void:
	if is_sliding:
		stop_slide()
	velocity += v
	if v.y > 0.0:
		time_since_floor = COYOTE_TIME + 1.0
	_grant_bonus(Vector2(velocity.x, velocity.z).length())


func add_shake(amount: float) -> void:
	if Settings.get_value("camera_shake"):
		_shake = minf(_shake + amount, 0.5)


# ------------------------------------------------------------------ bucle

func _wish_dir() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3(move_input.x, 0, -move_input.y)


const FOV_BASE := 90.0
const FOV_BOOST := 8.0


## Campo de visión algo más abierto a gran velocidad (efecto de velocidad, desactivable).
func _process(delta: float) -> void:
	if camera == null:
		return
	var target := FOV_BASE
	if bool(Settings.get_value("speed_effects")):
		var hs := Vector2(velocity.x, velocity.z).length()
		target += FOV_BOOST * clampf((hs - 16.0) / 20.0, 0.0, 1.0)
	camera.fov = lerpf(camera.fov, target, minf(delta * 6.0, 1.0))


func _physics_process(delta: float) -> void:
	_reattach_timer = maxf(_reattach_timer - delta, 0.0)
	if is_on_floor() and velocity.y <= 0.0:
		time_since_floor = 0.0
		jumps_used = 0
		_exhausted_lock = false
	elif not is_wall_running:
		time_since_floor += delta
		velocity.y -= GRAVITY * delta

	if jump_buffer > 0.0:
		jump_buffer -= delta
		if can_ground_jump() and jumps_used == 0:
			_do_jump()

	_update_bonus(delta)

	if is_wall_running:
		_update_wallrun(delta)

	if not is_wall_running:
		if is_sliding:
			if stamina <= 0.0:
				stop_slide()
			else:
				_slide_elapsed += delta
				var t := clampf(_slide_elapsed / maxf(_cost("slide_burst_time"), 0.05), 0.0, 1.0)
				# Curva de salida rápida: la mayor parte del golpe se pierde al principio.
				slide_speed = lerpf(slide_peak, slide_floor, 1.0 - pow(1.0 - t, 2.0))
				velocity.x = slide_dir.x * slide_speed
				velocity.z = slide_dir.z * slide_speed
				if is_on_floor():
					slide_time += delta
		if not is_sliding:
			var wish := _wish_dir()
			if is_on_floor() or wish != Vector3.ZERO:
				# Sin aceleración artificial: la velocidad sigue al joystick al instante.
				# La entrada llega limitada a un círculo: en diagonal no se pierde velocidad.
				var spd := current_max_speed()
				velocity.x = wish.x * spd
				velocity.z = wish.z * spd
			# En el aire y sin tocar el joystick se conserva la inercia que se traía.

	if _want_stand:
		_try_stand()

	_update_stamina(delta)
	_update_health(delta)

	var before := global_position
	move_and_slide()
	var moved := global_position - before
	moved.y = 0
	distance_moved += moved.length()

	_try_start_wallrun()

	# Inclinación de cámara durante la carrera por paredes (solo visual, no bloquea nada).
	var target_tilt := 0.0
	if is_wall_running:
		var right := global_transform.basis.x
		target_tilt = -WALLRUN_TILT * signf(right.dot(wall_normal))
	_tilt = move_toward(_tilt, target_tilt, delta * 0.8)
	_shake = maxf(_shake - delta * 2.0, 0.0)
	_apply_rotation()

	if global_position.y < -30.0:
		respawn()


var spawn_point := SPAWN_POINT
var spawn_yaw := 0.0


func respawn() -> void:
	global_position = spawn_point
	health = HEALTH_MAX
	_since_damage = 100.0
	_shake = 0.0
	velocity = Vector3.ZERO
	yaw = spawn_yaw
	pitch = 0
	is_wall_running = false
	wall_residual = 0.0
	bonus_speed = 0.0
	_exhausted_lock = false
	stamina = STAMINA_MAX
	_tilt = 0.0
	_apply_rotation()
