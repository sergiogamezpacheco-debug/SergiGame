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
signal dodged(side: int)   # -1 izquierda, 1 derecha

const JUMP_VELOCITY := 10.5
const GRAVITY := 30.0
const MAX_JUMPS := 2
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.15
const STAND_HEIGHT := 1.8
const SLIDE_HEIGHT := 0.9
const EYE_STAND := 1.6
const EYE_SLIDE := 0.7
const CROUCH_HEIGHT := 1.2
const EYE_CROUCH := 1.0
const CROUCH_SPEED := 0.5     # PROVISIONAL: parte de la velocidad normal que se conserva agachado
const EYE_RATE := 4.5         # m/s a los que baja y sube la cámara al agacharse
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
const RUN_THRESHOLD := 0.85   # joystick por debajo = velocidad proporcional; por encima, la máxima
const RUN_FULL := 0.95        # entre ambos se suma suavemente la velocidad extra de los impulsos
const STEP_REACH := 0.34       # avance mínimo con que se comprueba si un canto es un escalón
const STEP_HEIGHT := 0.45     # escalones y bordillos que se suben sin frenar

const STAMINA_MAX := 100.0
const HEALTH_MAX := 100.0
const BONUS_HEALTH_MAX := 50.0   # tope de la vida adicional (Brazales Serpiente)
const SPAWN_POINT := Vector3(0, 1, 6)  # sala de pruebas; cada nivel puede cambiarlo
const STAMINA_MIN_START := 10.0   # PROVISIONAL: mínimo para empezar a deslizar o correr por la pared

## Entrada del joystick: x = lateral, y = adelante (+) / atrás (-). Longitud 0..1.
var move_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0

var jumps_used := 0
var is_sliding := false
var sprint_held := false          # el botón de sprint está pulsado
var is_sprinting := false
var _sprint_spent := false        # se agotó: hay que soltar el botón y volver a pulsarlo
var is_crouching := false
var _eye_goal := -1.0             # altura a la que va la cámara poco a poco (< 0: ya está en su sitio)
var adrenaline := 0.0             # segundos que le quedan a la adrenalina: la estamina no baja
var slide_dir := Vector3.FORWARD
var time_since_floor := 0.0
var jump_buffer := 0.0

var stamina := STAMINA_MAX
var health := HEALTH_MAX
# Con las mejoras aplicadas (_apply_upgrades). Sin mejoras no cambian nada.
var health_max := HEALTH_MAX
var armor := 0.0                  # puntos que se restan a cada golpe
var damage_reduction := 0.0       # parte del daño que se quita (0..1)
var move_upgrade := 1.0           # multiplica caminar y correr
var slide_upgrade := 0.0          # m/s de más al deslizar
var wallrun_upgrade := 0.0        # m/s de más en la pared
var melee_upgrade := 1.0          # multiplica el daño cuerpo a cuerpo
## Vida adicional robada con los Brazales Serpiente: se gasta antes que la normal y no se regenera.
var bonus_health := 0.0
## Parte de `health` que es temporal (pastillas): los golpes la gastan primero y se va sola poco a poco.
var temp_health := 0.0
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
var jump_momentum := false        # saltando: la velocidad sobrante se conserva hasta aterrizar
var steps_climbed := 0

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
var body: FirstPersonBody
var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _want_stand := false


func _ready() -> void:
	add_to_group("player")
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
	# 0,08 (antes 0,05) y lejano 900: más precisión de profundidad en el móvil, para que
	# las piezas muy juntas (rejillas sobre papel) no parpadeen a distancia.
	camera.near = 0.08
	camera.far = 900.0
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
	body = FirstPersonBody.new()
	add_child(body)
	body.setup(self)
	floor_snap_length = 0.3
	Progression.upgrades_changed.connect(_apply_upgrades)
	Progression.game_reset.connect(_apply_upgrades)
	_apply_upgrades()
	health = health_max


## Lee las mejoras al empezar y cuando cambian, nunca por fotograma.
func _apply_upgrades() -> void:
	var before := health_max
	health_max = Progression.stat("health_max", HEALTH_MAX)
	health = clampf(health + maxf(health_max - before, 0.0), 0.0, health_max)
	armor = Progression.stat("armor", 0.0)
	damage_reduction = Progression.stat("damage_reduction", 0.0)
	move_upgrade = Progression.stat("move_speed", 1.0)
	slide_upgrade = Progression.stat("slide_speed", 0.0)
	wallrun_upgrade = Progression.stat("wallrun_speed", 0.0)
	melee_upgrade = Progression.stat("melee_damage", 1.0)


# ------------------------------------------------------------------ cámara

## Rotación de cámara en radianes. Se aplica al instante, sin suavizado.
func add_look(d_yaw: float, d_pitch: float) -> void:
	# Con una mira de aumento, el mismo gesto mueve la imagen lo mismo que sin ella.
	var k := 1.0 / weapon_zoom()
	d_yaw *= k
	d_pitch *= k
	yaw = wrapf(yaw - d_yaw, -PI, PI)
	pitch = clampf(pitch - d_pitch, -PITCH_LIMIT, PITCH_LIMIT)
	total_look += absf(d_yaw) + absf(d_pitch)
	_apply_rotation()


## Retroceso de un arma: mueve la mira (radianes; positivo = derecha y arriba). No cuenta como giro del jugador.
func add_recoil(d_yaw: float, d_pitch: float) -> void:
	yaw = wrapf(yaw - d_yaw, -PI, PI)
	pitch = clampf(pitch + d_pitch, -PITCH_LIMIT, PITCH_LIMIT)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation.y = yaw
	if camera:
		var roll := dodge_lean * DODGE_TILT if bool(Settings.get_value("speed_effects")) else 0.0
		camera.rotation = Vector3(pitch, 0, _tilt - roll)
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
	elif is_sprinting:
		stamina -= STAMINA_MAX / maxf(_cost("stamina_sprint_time"), 0.1) * delta
	else:
		# Sin espera previa: la recuperación empieza en cuanto se deja de usar la habilidad.
		stamina += STAMINA_MAX / maxf(_cost("stamina_regen_time"), 0.1) * delta
	if adrenaline > 0.0:
		adrenaline = maxf(adrenaline - delta, 0.0)
		stamina = STAMINA_MAX
	stamina = clampf(stamina, 0.0, STAMINA_MAX)


# ------------------------------------------------------------------ sprint

## Botón de sprint: se corre mientras se mantiene pulsado, se mueve el joystick y queda estamina.
func set_sprint(on: bool) -> void:
	sprint_held = on
	if not on:
		is_sprinting = false
		_sprint_spent = false


func _update_sprint() -> void:
	if not sprint_held or _sprint_spent or is_sliding or is_wall_running or move_input.length() < 0.01:
		is_sprinting = false
	elif is_sprinting:
		if stamina <= 0.0:
			is_sprinting = false
			_sprint_spent = true
	else:
		is_sprinting = stamina >= STAMINA_MIN_START and stand_up()


# ------------------------------------------------------------------ agacharse

## Botón de agacharse: un toque baja y otro sube. Saltar, correr y deslizarse levantan solos.
func toggle_crouch() -> void:
	if is_crouching:
		stand_up()
	elif not is_sliding and not is_wall_running:
		is_crouching = true
		is_sprinting = false
		_want_stand = false
		_set_height(CROUCH_HEIGHT, EYE_CROUCH, true)


## Falso si hay algo encima: se queda agachado y se levanta solo al salir de ahí.
func stand_up() -> bool:
	if is_crouching:
		_want_stand = true
		_try_stand()
	return not is_crouching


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
	if not stand_up():
		return false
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


## Fase 7: al saltar se conserva la velocidad que se traía (una parte de la sobrante,
## "jump_keep"), y no se pierde en el aire hasta volver a tocar el suelo.
func _keep_momentum_on_jump() -> void:
	var h := Vector2(velocity.x, velocity.z)
	var base := current_max_speed()
	var spd := h.length()
	if spd > base:
		spd = base + (spd - base) * _cost("jump_keep")
		h = h.normalized() * spd
		velocity.x = h.x
		velocity.z = h.y
	jump_momentum = true


func _do_jump() -> void:
	_keep_momentum_on_jump()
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
	_keep_momentum_on_jump()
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
	var smult: float = weapons.weapon().slide_mult if weapons and weapons.count() > 0 else 1.0
	slide_peak = minf(entry + (_cost("slide_boost") + slide_upgrade) * smult, cap)
	slide_floor = minf(maxf(entry + _cost("slide_boost") * _cost("slide_sustain") * smult, move_speed() + SLIDE_OVER_RUN * smult) + slide_upgrade * smult, slide_peak)
	slide_speed = slide_peak
	_slide_elapsed = 0.0
	is_sliding = true
	is_crouching = false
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


func _set_height(h: float, eye: float, softly := false) -> void:
	_capsule.height = h
	_shape.position.y = h * 0.5
	_eye_goal = eye if softly else -1.0
	if not softly:
		camera.position.y = eye


func _move_eye(delta: float) -> void:
	if _eye_goal < 0.0:
		return
	camera.position.y = move_toward(camera.position.y, _eye_goal, EYE_RATE * delta)
	if camera.position.y == _eye_goal:
		_eye_goal = -1.0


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
		_set_height(STAND_HEIGHT, EYE_STAND, is_crouching)
		_want_stand = false
		is_crouching = false


# ------------------------------------------------------------------ esquiva lateral

const DODGE_COST := STAMINA_MAX * 0.25   # decidido por Sergio: cuatro esquivas con la barra llena
var dodge_count := 0
## Inclinación de la esquiva (-1 izquierda .. 1 derecha): entra de golpe y vuelve suave. Solo visual;
## la usan la cámara, los brazos, las piernas y las líneas de velocidad.
var dodge_lean := 0.0
const DODGE_TILT := deg_to_rad(5.0)
var _dodges: Array[Dictionary] = []      # esquivas en marcha: {"dir": Vector3, "t": segundos}


func can_dodge() -> bool:
	return stamina >= DODGE_COST


## Esquiva hacia un lado (-1 izquierda, 1 derecha) según hacia dónde se mira. Sin tiempo de
## reutilización ni invulnerabilidad: el único límite es la estamina. Es un desplazamiento
## aparte que se suma al movimiento: no toca la velocidad, así que salto, deslizamiento,
## carrera por paredes e inercia siguen exactamente igual.
func dodge(side: int) -> bool:
	if side == 0 or not can_dodge():
		return false
	stamina -= DODGE_COST
	_dodges.append({"dir": Basis(Vector3.UP, yaw).x * signi(side), "t": 0.0})
	dodge_count += 1
	Sfx.play("dodge")
	dodged.emit(signi(side))
	return true


func is_dodging() -> bool:
	return not _dodges.is_empty()


func cancel_dodge() -> void:
	_dodges.clear()
	dodge_lean = 0.0


func _update_dodge_lean(delta: float) -> void:
	var side := 0.0
	for d in _dodges:
		side += (d["dir"] as Vector3).dot(global_transform.basis.x)
	side = clampf(side, -1.0, 1.0)
	dodge_lean = move_toward(dodge_lean, side, delta * (14.0 if absf(side) > 0.1 else 5.0))


## Avanza las esquivas en marcha. Si se pulsan varias seguidas, sus recorridos se suman.
func _update_dodge(delta: float) -> void:
	if _dodges.is_empty():
		return
	var length := _cost("dodge_distance")
	var time := maxf(_cost("dodge_duration"), 0.02)
	var motion := Vector3.ZERO
	for d in _dodges:
		# Salida rápida: la mayor parte del recorrido se hace al principio.
		var from := pow(1.0 - minf(d["t"] / time, 1.0), 2.0)
		d["t"] += delta
		var to := pow(1.0 - minf(d["t"] / time, 1.0), 2.0)
		motion += (d["dir"] as Vector3) * length * (from - to)
	_dodges = _dodges.filter(func(d: Dictionary) -> bool: return d["t"] < time - 0.0001)
	_dodge_move(motion, delta)


## Mueve al jugador barriendo todo el recorrido: por rápido que sea no atraviesa paredes ni
## enemigos sólidos. Contra una pared en ángulo resbala por ella, y sube bordillos bajos.
func _dodge_move(motion: Vector3, delta: float) -> void:
	for i in 4:
		motion *= _free_of_enemies(motion)
		if motion.length() < 0.001:
			return
		var start := global_position
		var col := move_and_collide(motion)
		if col == null:
			return
		if is_on_floor():
			var v := velocity
			var steps := steps_climbed
			_try_step_up(motion / delta, start, delta)
			velocity = v
			if steps_climbed > steps:
				return
		var n := col.get_normal()
		if n.y < 0.7:
			# Pared: solo se resbala en horizontal, sin trepar ni hundirse.
			n.y = 0.0
			if n.length() < 0.01:
				return
			n = n.normalized()
		motion = col.get_remainder().slide(n)


## Parte del recorrido (0..1) libre de enemigos sólidos. Los que ya se tocan no cuentan (no te
## dejan atascado) ni los que en ese momento se dejan atravesar (blocks_player = false).
func _free_of_enemies(motion: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule
	q.transform = _shape.global_transform
	q.collision_mask = WeaponController.LAYER_ENEMY
	var skip: Array[RID] = [get_rid()]
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not (e as Enemy).blocks_player:
			skip.append((e as Enemy).get_rid())
	q.exclude = skip
	var space := get_world_3d().direct_space_state
	for hit in space.intersect_shape(q, 8):
		skip.append(hit["rid"])
	q.exclude = skip
	q.motion = motion
	return space.cast_motion(q)[0]


# ------------------------------------------------------------------ carrera por paredes

static func is_wallrun_surface(collider: Object, normal: Vector3) -> bool:
	return collider is Node and (collider as Node).is_in_group("wallrun") and absf(normal.y) < 0.3


func _try_start_wallrun() -> void:
	if is_wall_running or is_on_floor() or stamina < STAMINA_MIN_START or is_sliding or _exhausted_lock:
		return
	if not weapon_allows_wallrun():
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
		if not stand_up():
			return
		wall_dir = along * signf(a)
		wall_normal = n
		var entry := Vector3(velocity.x, 0, velocity.z).length()
		wall_speed = minf(maxf(entry, move_speed() + WALLRUN_OVER_RUN) + _cost("wallrun_boost") + wallrun_upgrade, _cost("max_speed"))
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


## Velocidad de sprint (ajustable en el menú). Deslizar y la carrera por paredes también parten de ella.
func move_speed() -> float:
	return _cost("move_speed") * move_upgrade * weapon_move_mult()


## Velocidad normal, sin sprint.
func walk_speed() -> float:
	return _cost("walk_speed") * move_upgrade * weapon_move_mult()


## Las armas pesadas (Minigun) frenan un poco, impiden la pared y acortan el deslizamiento.
func weapon_zoom() -> float:
	return weapons.weapon().zoom if weapons and weapons.count() > 0 else 1.0


func weapon_move_mult() -> float:
	return weapons.weapon().move_mult if weapons and weapons.count() > 0 else 1.0


func weapon_allows_wallrun() -> bool:
	return weapons.weapon().allow_wallrun if weapons and weapons.count() > 0 else true


## Velocidad objetivo según cuánto se empuja el joystick: proporcional y, al llevarlo al borde, la
## normal o la de sprint (con la velocidad extra de los impulsos, si la hay).
func target_speed(stick: float) -> float:
	var base := move_speed() if is_sprinting else walk_speed() * (CROUCH_SPEED if is_crouching else 1.0)
	if stick <= RUN_THRESHOLD:
		return base * stick / RUN_THRESHOLD
	var t := clampf((stick - RUN_THRESHOLD) / (RUN_FULL - RUN_THRESHOLD), 0.0, 1.0)
	return base + bonus_speed * t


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


## Filtro opcional del daño recibido (el Guantelete lo usa para bloquear y parar):
## recibe (cantidad, origen) y devuelve la cantidad final.
var damage_filter := Callable()

## El modo Zombis las cambia en su propio jugador: allí la vida no vuelve sola y, al perderla toda, queda abatido.
var health_regen := true
var down_handler := Callable()   # si existe, se llama en vez de reaparecer


func take_damage(amount: float, from_position: Vector3) -> void:
	if health <= 0.0 or invulnerable:
		return
	if damage_filter.is_valid():
		amount = damage_filter.call(amount, from_position)
		if amount <= 0.0:
			return
	# Armadura (resta fija, con un máximo por golpe) y después reducción porcentual.
	amount = maxf(amount - armor, amount * (1.0 - UpgradeConfig.ARMOR_MAX_SHARE)) * (1.0 - damage_reduction)
	var absorbed := minf(bonus_health, amount)
	bonus_health -= absorbed
	health = maxf(health - (amount - absorbed), 0.0)
	temp_health = clampf(temp_health - (amount - absorbed), 0.0, health)
	_since_damage = 0.0
	add_shake(0.25)
	Sfx.play("hurt")
	damaged.emit(amount, from_position)
	_bleed_oil(amount, from_position)
	if health <= 0.0 and down_handler.is_valid():
		down_handler.call()
	elif health <= 0.0:
		deaths += 1
		died.emit()
		respawn()


# Aceite: el protagonista es un robot y sangra como los enemigos mecánicos. Solo visual.
const OIL_STAGES := [0.7, 0.45, 0.22]     # parte de vida por debajo de la cual gotea más
const OIL_DRIP := [0.0, 0.9, 0.42, 0.18]  # segundos entre goteos en cada etapa
const OIL_SPRAY_GAP := 0.12               # el daño continuo se junta en un chorro cada poco
var _oil_pending := 0.0
var _oil_wait := 0.0
var _drip_t := 0.0


## 0 = entero, 1-3 = cada vez más tocado.
func oil_stage() -> int:
	var r := health / health_max
	var stage := 0
	for limit: float in OIL_STAGES:
		if r < limit:
			stage += 1
	return stage


func _bleed_oil(amount: float, from: Vector3) -> void:
	if Gore.instance == null:
		return
	if health <= 0.0:
		_oil_pending = 0.0
		Gore.instance.player_wrecked(self)
		return
	_oil_pending += amount
	if _oil_wait > 0.0:
		return
	Gore.instance.player_hit(self, _oil_pending, from)
	_oil_pending = 0.0
	_oil_wait = OIL_SPRAY_GAP


## Malherido, deja un rastro de goteo hasta que se recupera.
func _update_oil(delta: float) -> void:
	_oil_wait = maxf(_oil_wait - delta, 0.0)
	var stage := oil_stage()
	if stage == 0 or Gore.instance == null:
		_drip_t = 0.0
		return
	_drip_t += delta
	if _drip_t >= OIL_DRIP[stage]:
		_drip_t = 0.0
		Gore.instance.player_drip(self, stage)


## Suma vida adicional hasta el tope. Devuelve cuánta ha entrado.
func add_bonus_health(amount: float) -> float:
	if health <= 0.0:
		return 0.0
	var got := clampf(BONUS_HEALTH_MAX - bonus_health, 0.0, amount)
	bonus_health += got
	return got


## Cura de verdad. La vida temporal solo se queda en lo que sobra hasta el máximo. Devuelve lo que ha subido.
func heal(amount: float) -> float:
	var before := health
	var real := minf(health - temp_health + amount, health_max)
	temp_health = minf(temp_health, health_max - real)
	health = real + temp_health
	return health - before


func add_temp_health(amount: float) -> float:
	var got := clampf(health_max - health, 0.0, amount)
	temp_health += got
	health += got
	return got


func _update_health(delta: float) -> void:
	if temp_health > 0.0 and health > 0.0:
		var gone := minf(SupplyConfig.PILL_FADE * delta, minf(temp_health, maxf(health - 1.0, 0.0)))
		temp_health = temp_health - gone if gone > 0.0 else 0.0
		health -= gone
	_since_damage += delta
	if health_regen and health < health_max and _since_damage >= _cost("health_regen_delay"):
		health = minf(health + _cost("health_regen_rate") * delta, health_max)


## Empujón externo (explosiones). Conserva la velocidad horizontal como velocidad extra
## para que el control aéreo no la borre.
func apply_impulse(v: Vector3) -> void:
	if is_sliding:
		stop_slide()
	velocity += v
	if v.y > 0.0:
		time_since_floor = COYOTE_TIME + 1.0
	_grant_bonus(Vector2(velocity.x, velocity.z).length())


## Embestida corta de un ataque cuerpo a cuerpo (Katana): avanza en esa dirección durante
## `time` segundos aunque no se toque el joystick, sin quitar el control.
var _lunge_t := 0.0
var _lunge_dir := Vector2.ZERO
var _lunge_speed := 0.0


func lunge(dir: Vector3, speed: float, time := 0.18) -> void:
	var d := Vector2(dir.x, dir.z)
	if d.length() < 0.01:
		return
	_lunge_dir = d.normalized()
	_lunge_speed = speed
	_lunge_t = time


func add_shake(amount: float) -> void:
	if Settings.get_value("camera_shake"):
		_shake = minf(_shake + amount, 0.5)


# ------------------------------------------------------------------ bucle

func _wish_dir() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3(move_input.x, 0, -move_input.y)


const FOV_BASE := 90.0
var _fov := FOV_BASE              # sin contar la mira del arma
const FOV_BOOST := 12.0
const FOV_START_OVER_RUN := 1.0  # empieza a abrirse 1 m/s por encima de correr
const FOV_SPAN := 15.0           # y llega al máximo 15 m/s más arriba


## Campo de visión algo más abierto a gran velocidad (efecto de velocidad, desactivable).
func _process(delta: float) -> void:
	if camera == null:
		return
	var target := FOV_BASE
	if bool(Settings.get_value("speed_effects")):
		var hs := Vector2(velocity.x, velocity.z).length()
		# Progresivo: empieza por encima de la velocidad de correr y llega al máximo cerca del
		# tope. Se suaviza despacio para que no dé tirones ni maree.
		var t := clampf((hs - move_speed() - FOV_START_OVER_RUN) / FOV_SPAN, 0.0, 1.0)
		target += FOV_BOOST * t * t * (3.0 - 2.0 * t)
	_fov = lerpf(_fov, target, minf(delta * 4.0, 1.0))
	var zoom := weapon_zoom()
	camera.fov = _fov if zoom == 1.0 else rad_to_deg(2.0 * atan(tan(deg_to_rad(_fov) * 0.5) / zoom))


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
	_update_sprint()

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
			_move_free(delta)

	if _want_stand:
		_try_stand()
	_move_eye(delta)

	_update_stamina(delta)
	_update_health(delta)
	_update_oil(delta)
	_update_dodge_lean(delta)
	_update_dodge(delta)

	var before := global_position
	var intended := velocity
	var was_on_floor := is_on_floor()
	move_and_slide()
	_free_false_contact(intended, before, delta)
	if was_on_floor and not is_wall_running:
		_try_step_up(intended, before, delta)
	if is_on_floor() and velocity.y <= 0.0:
		jump_momentum = false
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


## Movimiento libre (sin deslizar ni pared). Fase 7:
## - Suelo: la dirección sigue al joystick al instante (giros sin perder velocidad) y la
##   velocidad llega a la objetivo casi al momento ("ground_accel"). Lo que sobre de un
##   impulso se pierde poco a poco ("over_speed_decel"), no de golpe.
## - Aire: se conserva la velocidad. El joystick gira la trayectoria rápido ("air_turn") y
##   puede acelerar hasta la de correr, pero nunca frena. Si no se saltó (caer de un borde o
##   de una pared), la velocidad sobrante se pierde igual que en el suelo.
func _move_free(delta: float) -> void:
	var wish := _wish_dir()
	var stick := minf(move_input.length(), 1.0)
	var h := Vector2(velocity.x, velocity.z)
	var spd := h.length()
	var target := target_speed(stick)
	var wish2 := Vector2(wish.x, wish.z)
	if wish2.length() > 0.001:
		wish2 = wish2.normalized()
	if is_on_floor():
		if stick < 0.01:
			spd = move_toward(spd, 0.0, _cost("ground_accel") * delta)
			h = h.normalized() * spd if spd > 0.0 else Vector2.ZERO
		else:
			if spd < target:
				spd = move_toward(spd, target, _cost("ground_accel") * delta)
			else:
				spd = move_toward(spd, target, maxf(_cost("over_speed_decel"), _bonus_drop_rate()) * delta)
			h = wish2 * spd
	else:
		if stick < 0.01:
			pass  # sin tocar el joystick se conserva la inercia
		else:
			var dir := h.normalized() if spd > 0.5 else wish2
			var ang := dir.angle_to(wish2)
			if absf(ang) > deg_to_rad(110.0) and spd > 0.5:
				# Joystick hacia atrás: frena en el aire (para aterrizar donde quieras).
				spd = move_toward(spd, 0.0, _cost("air_accel") * 1.5 * delta)
			else:
				var max_turn := deg_to_rad(_cost("air_turn")) * delta
				dir = dir.rotated(clampf(ang, -max_turn, max_turn))
				if spd < target:
					spd = move_toward(spd, target, _cost("air_accel") * delta)
				elif not jump_momentum:
					spd = move_toward(spd, target, maxf(_cost("over_speed_decel"), _bonus_drop_rate()) * delta)
			h = dir * spd
	if _lunge_t > 0.0:
		_lunge_t -= delta
		var along := h.dot(_lunge_dir)
		if along < _lunge_speed:
			h += _lunge_dir * (_lunge_speed - along)
	if h.length() > _cost("max_speed"):
		h = h.normalized() * _cost("max_speed")
	velocity.x = h.x
	velocity.z = h.y


## Ritmo al que baja ahora la velocidad extra (para que la frenada al terminar de deslizar o
## el wall-run dure lo decidido por Sergio, 0,5 s, aunque "over_speed_decel" sea menor).
func _bonus_drop_rate() -> float:
	if bonus_speed <= 0.0 or _bonus_timer < _bonus_hold:
		return 0.0
	return _bonus_start / maxf(_bonus_fade, 0.05)


## Fallo del motor: con el centro del jugador alineado a unos 0,1 mm con la arista de una caja, el avance se corta a cero
## en cualquier dirección y el único choque que da es el suelo, así que no hay pared por la que resbalar y se queda clavado.
## Solo en ese caso (nada de avance y ningún choque que no sea suelo) se aparta 3 mm a un lado y repite el paso.
const FALSE_CONTACT_SHIFT := 0.003
var false_contacts := 0            # veces que ha pasado (pruebas)
var free_false_contacts := true    # las pruebas lo apagan para ver el fallo


func _free_false_contact(intended: Vector3, start: Vector3, delta: float) -> void:
	var want := Vector2(intended.x, intended.z)
	if not free_false_contacts or want.length() * delta < 0.01 or get_slide_collision_count() == 0:
		return
	if Vector2(global_position.x - start.x, global_position.z - start.z).length() > 0.001:
		return
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().y < 0.7:
			return
	false_contacts += 1
	var side := Vector3(-want.y, 0, want.x).normalized() * FALSE_CONTACT_SHIFT
	for s: float in [1.0, -1.0]:
		global_position = start
		# Por delante de una pared no se pasa: es el mismo barrido con choques de siempre.
		move_and_collide(side * s)
		var from := global_position
		velocity = intended
		move_and_slide()
		if Vector2(global_position.x - from.x, global_position.z - from.z).length() > 0.001 or is_on_wall():
			return


## Sube escalones y bordillos bajos sin frenar: si un obstáculo de menos de STEP_HEIGHT
## cortó el avance, prueba el mismo movimiento un poco más arriba y vuelve a bajar al suelo.
func _try_step_up(intended: Vector3, start: Vector3, delta: float) -> void:
	var want := Vector3(intended.x, 0, intended.z) * delta
	if want.length() < 0.001:
		return
	var got := global_position - start
	got.y = 0
	# Tocarlo justo al final del paso avanza casi todo pero deja la velocidad a cero: se recupera y se sube en el siguiente.
	var touched := got.length() >= want.length() * 0.9
	if touched and Vector2(velocity.x, velocity.z).length() * delta >= want.length() * 0.9:
		return
	var rest := want - got
	var t := global_transform
	var up := Vector3(0, STEP_HEIGHT, 0)
	if test_move(t, up):
		return
	t.origin += up
	var col := KinematicCollision3D.new()
	if not _step_lands(t, rest, col):
		return
	if col.get_normal().y < 0.7:
		# Despacio se avanza tan poco que la cápsula solo roza el canto del escalón y parece una pared:
		# se prueba con un paso más largo (el que se daba por fotograma corriendo a 20 m/s).
		rest = rest.normalized() * STEP_REACH
		if want.length() >= STEP_REACH or not _step_lands(t, rest, col) or col.get_normal().y < 0.7:
			return
	velocity.x = intended.x
	velocity.z = intended.z
	if touched:
		return
	t.origin += rest
	global_position = t.origin + col.get_travel()
	steps_climbed += 1


## Desde lo alto del escalón (t): ¿se puede avanzar "rest" y hay suelo debajo? El choque con ese suelo queda en col.
func _step_lands(t: Transform3D, rest: Vector3, col: KinematicCollision3D) -> bool:
	if test_move(t, rest):
		return false
	return test_move(t.translated(rest), Vector3(0, -STEP_HEIGHT * 1.2, 0), col)


var spawn_point := SPAWN_POINT
var spawn_yaw := 0.0


func respawn() -> void:
	global_position = spawn_point
	health = health_max
	bonus_health = 0.0
	temp_health = 0.0
	adrenaline = 0.0
	if is_crouching:
		is_crouching = false
		_want_stand = false
		_set_height(STAND_HEIGHT, EYE_STAND)
	if weapons:
		weapons.refill_all()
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
	cancel_dodge()
	_tilt = 0.0
	_apply_rotation()
