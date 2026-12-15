class_name Enemy
extends CharacterBody3D
## Base de los enemigos: vida, punto débil, escudo opcional, reacción al impacto,
## estallido al morir y utilidades de percepción. Cada enemigo concreto programa _ai().

signal killed(enemy: Enemy)

const GRAVITY := 30.0

var enemy_name := "Enemigo"
var max_health := 50.0
var health := 50.0
var color := Color(1, 0.3, 0.3)
var radius := 0.6                 # radio aproximado (para explosiones y contacto)
var crit_multiplier := 2.0
var uses_gravity := true
var player: Player
var alive := true

var weak_shape: CollisionShape3D
var shield_shape: CollisionShape3D
var visual: Node3D
var _mats: Array[StandardMaterial3D] = []
var _flash := 0.0
var _jolt := Vector3.ZERO

# Rodeo de obstáculos (ver chase_dir).
var _detour := Vector3.ZERO
var _detour_time := 0.0
var _side := 0.0

## Puertas del nivel: muros largos que solo se cruzan por un hueco. Cada una es
## {"z": centro del muro, "half": medio grosor, "x_min", "x_max": hueco}. Si el jugador
## está al otro lado del muro, el enemigo va primero hacia el hueco en vez de empujar
## contra el muro. La define cada nivel (vacía en la sala de pruebas).
static var doorways: Array = []
var stuck_time := 0.0        # segundos seguidos intentando moverse sin conseguirlo
var relocations := 0

# Estadísticas para pruebas.
var attacks_started := 0
var damage_taken := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = WeaponController.LAYER_ENEMY
	collision_mask = WeaponController.LAYER_WORLD
	visual = Node3D.new()
	add_child(visual)
	_build()
	health = max_health


## Construye malla y colisiones. Lo implementa cada enemigo.
func _build() -> void:
	pass


## Comportamiento. Lo implementa cada enemigo.
func _ai(_delta: float) -> void:
	pass


## Multiplicador extra de daño (p. ej. vulnerable mientras carga un ataque).
func vulnerable_multiplier() -> float:
	return 1.0


# ------------------------------------------------------------------ construcción

func make_mat(c: Color, emissive := 0.15) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c * emissive
	_mats.append(m)
	return m


func add_mesh(mesh: Mesh, pos: Vector3, mat: StandardMaterial3D, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	(parent if parent else visual).add_child(mi)
	return mi


func add_shape(shape: Shape3D, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	add_child(cs)
	return cs


static func sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 5
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


# ------------------------------------------------------------------ daño

func _shape_node(shape_idx: int) -> Node:
	var owner_id := shape_find_owner(shape_idx)
	return shape_owner_get_owner(owner_id) if owner_id >= 0 else null


## Daño de un impacto directo. Devuelve {dealt, crit, killed, blocked}.
func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if not alive:
		return {}
	var node := _shape_node(shape_idx)
	if shield_shape and node == shield_shape:
		if Fx.instance:
			Fx.instance.spark(point, Color(0.5, 0.8, 1.0), 1.3)
		Sfx.play("hit", 0.6, -4.0)
		return {"blocked": true}
	var crit := weak_shape != null and node == weak_shape
	var dmg := amount * (crit_multiplier if crit else 1.0) * vulnerable_multiplier()
	if Fx.instance:
		Fx.instance.spark(point, Color(1, 1, 1) if crit else Color(1, 0.9, 0.4), 1.8 if crit else 1.0)
	Sfx.play("crit" if crit else "hit")
	return _take(dmg, point, crit)


## Daño en área (explosiones): ignora escudos y puntos débiles.
func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if not alive:
		return {}
	return _take(amount * vulnerable_multiplier(), point, false)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	health -= dmg
	damage_taken += dmg
	_flash = 0.12
	_jolt = (global_position - point).normalized() * 0.12
	_on_damaged(dmg)
	var dead := health <= 0.0
	if dead:
		die()
	return {"dealt": dmg, "crit": crit, "killed": dead}


func _on_damaged(_dmg: float) -> void:
	pass


func die() -> void:
	if not alive:
		return
	alive = false
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, radius, 0), color, 12, 8.0)
	Sfx.play("kill")
	killed.emit(self)
	queue_free()


# ------------------------------------------------------------------ percepción

func eye_position() -> Vector3:
	return global_position + Vector3(0, radius, 0)


func player_target() -> Vector3:
	return player.global_position + Vector3(0, 1.0, 0)


func distance_to_player() -> float:
	return global_position.distance_to(player.global_position)


## Línea de visión hacia el jugador (solo la geometría del mundo la bloquea).
func can_see_player() -> bool:
	if player == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye_position(), player_target(), WeaponController.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func flat_dir_to_player() -> Vector3:
	var d := player.global_position - global_position
	var via := _doorway_target()
	if via != Vector3.INF:
		d = via - global_position
	d.y = 0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


func _doorway_target() -> Vector3:
	for door: Dictionary in doorways:
		var zc: float = door["z"]
		var margin: float = float(door["half"]) + 1.5
		var me := global_position.z - zc
		var him := player.global_position.z - zc
		if signf(me) == signf(him) or absf(me) < 0.01:
			continue
		var x_min: float = door["x_min"] + 1.0
		var x_max: float = door["x_max"] - 1.0
		var x := global_position.x
		if x >= x_min and x <= x_max:
			# Ya está frente al hueco: lo cruza recto.
			return Vector3((x_min + x_max) * 0.5 if absf(me) > margin else x, 0, player.global_position.z)
		return Vector3((x_min + x_max) * 0.5, 0, zc + signf(me) * margin)
	return Vector3.INF


## Dirección para perseguir al jugador rodeando paredes: si choca de frente contra una pared,
## la bordea por un lado hasta pasarla; si se atasca en una esquina, cambia de lado.
func chase_dir(delta: float) -> Vector3:
	var want := flat_dir_to_player()
	if is_on_wall():
		var n := get_wall_normal()
		n.y = 0.0
		if n.length() > 0.1:
			n = n.normalized()
			if want.dot(n) < -0.25:
				var tangent := n.cross(Vector3.UP).normalized()
				if _side == 0.0:
					_side = 1.0 if randf() < 0.5 else -1.0
				if _detour_time <= 0.0 or _detour.dot(n) < -0.1:
					_detour = tangent * _side
				_detour_time = 0.7
	if stuck_time > 0.5 and _detour_time <= 0.0:
		# Atascado sin pared delante (p. ej. bajo una rampa): se aparta hacia un lado.
		if _side == 0.0:
			_side = 1.0 if randf() < 0.5 else -1.0
		_detour = (want.cross(Vector3.UP) * _side - want * 0.5).normalized()
		_detour_time = 0.8
		stuck_time = 0.0
	elif stuck_time > 1.2:
		_side = -_side
		_detour = -_detour
		stuck_time = 0.0
	if _detour_time > 0.0:
		_detour_time -= delta
		return _detour
	return want


func face(dir: Vector3, max_turn: float) -> void:
	if dir.length() < 0.01:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = rotate_toward(rotation.y, target_yaw, max_turn)


# ------------------------------------------------------------------ bucle

func _physics_process(delta: float) -> void:
	if not alive or player == null:
		return
	if uses_gravity and not is_on_floor():
		velocity.y -= GRAVITY * delta
	_ai(delta)
	var wanted := Vector2(velocity.x, velocity.z).length()
	var before := global_position
	move_and_slide()
	_track_stuck(delta, wanted, before)
	# Reacción visual al impacto: destello y pequeña sacudida (sin aturdir).
	if _flash > 0.0:
		_flash -= delta
	var k := clampf(_flash / 0.12, 0.0, 1.0)
	for m in _mats:
		m.emission = m.albedo_color * 0.15 + Color(1, 1, 1) * k * 1.5
	_jolt = _jolt.move_toward(Vector3.ZERO, delta * 1.5)
	visual.position = _jolt
	if global_position.y < -30.0:
		die()


## Detecta si lleva rato sin avanzar. Último recurso: si sigue atascado 5 s y el jugador
## no lo ve (o 10 s aunque lo vea), reaparece en un punto de aparición (sin que se note).
var _no_progress := 0.0


func _track_stuck(delta: float, wanted: float, before: Vector3) -> void:
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	if wanted > 2.0 and moved < wanted * 0.25:
		stuck_time += delta
		_no_progress += delta
	else:
		stuck_time = maxf(stuck_time - delta * 2.0, 0.0)
		_no_progress = maxf(_no_progress - delta, 0.0)
	if (_no_progress > 5.0 and not can_see_player()) or _no_progress > 10.0:
		_no_progress = 0.0
		relocations += 1
		global_position = Arena.spawn_list[randi() % Arena.spawn_list.size()]
		velocity = Vector3.ZERO
