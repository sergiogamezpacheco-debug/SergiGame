class_name ZombieDirector
extends Node
## Hace aparecer zombis: elige el sitio, respeta el máximo a la vez y reparte las apariciones en el tiempo. No decide
## cuántos ni cuándo: eso será cosa de las oleadas. Hoy lo usa la herramienta de pruebas (ZombiePanel).

signal spawned(z: Zombie)
signal zombie_killed(z: Zombie)

var level: LevelBase
var map_id := ""
var max_alive := ZombieTypes.MAX_ALIVE
var points: Array[int] = []       # puntos que se pueden usar ([] = todos)
var hunt := true                  # al aparecer ya van hacia los jugadores
var limits := {}                  # tipo -> máximo de ese tipo a la vez (sin poner = solo el máximo general)
var queue: Array[String] = []
var puppet := false               # en el móvil de un invitado: los zombis llegan del anfitrión
var kills := 0
var _timer := 0.0
var _last := -1


func setup(p_level: LevelBase, p_map: String) -> void:
	level = p_level
	map_id = p_map


func all_points() -> Array:
	return level.get("zombie_spawns") if "zombie_spawns" in level else []


func alive() -> int:
	return get_tree().get_nodes_in_group("zombies").size()


## Pide n zombis de un tipo. Salen poco a poco, cuando hay sitio. Devuelve cuántos ha aceptado.
func request(id: String, n := 1) -> int:
	if not ZombieTypes.allowed(id, map_id):
		return 0
	for i in n:
		queue.append(id)
	return n


func _physics_process(delta: float) -> void:
	_timer -= delta
	if puppet:
		return
	if queue.is_empty() or _timer > 0.0 or alive() >= max_alive or not Enemy.nav_map.is_valid():
		return
	_timer = ZombieTypes.SPAWN_EVERY
	var k := _next_in_queue()
	var i := pick_point() if k >= 0 else -1
	if i >= 0:
		spawn(queue.pop_at(k), all_points()[i])


## El primero de la cola que no pase del tope de su tipo. -1 si todos tienen que esperar.
func _next_in_queue() -> int:
	for k in queue.size():
		if not limits.has(queue[k]) or count_of(queue[k]) < int(limits[queue[k]]):
			return k
	return -1


func count_of(id: String) -> int:
	return get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.type == id).size()


## Un punto al azar entre los que valen, sin repetir el último si hay otro. -1 si ahora no vale ninguno.
func pick_point() -> int:
	var good: Array[int] = []
	for i in all_points().size():
		if (points.is_empty() or i in points) and problem(all_points()[i]) == "":
			good.append(i)
	if good.size() > 1:
		good.erase(_last)
	_last = good.pick_random() if not good.is_empty() else _last
	return _last if not good.is_empty() else -1


## Por qué no se puede aparecer aquí ahora mismo ("" = se puede).
func problem(p: Vector3) -> String:
	for t in Zombie.targets_in(get_tree()):
		if t.global_position.distance_to(p) < ZombieTypes.SPAWN_MIN_DISTANCE:
			return "cerca"
	var space := level.get_world_3d().direct_space_state
	# Bajo techo: el sitio es una habitación, o el interior de algo.
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p + Vector3(0, 14, 0), WeaponController.LAYER_WORLD)).is_empty():
		return "techo"
	var body := CapsuleShape3D.new()
	body.radius = 0.5
	body.height = 1.9
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.2, 0))
	q.collision_mask = WeaponController.LAYER_WORLD | WeaponController.LAYER_PLAYER | WeaponController.LAYER_ENEMY
	if not space.intersect_shape(q, 1).is_empty():
		return "ocupado"
	if in_view(p):
		return "a la vista"
	return ""


## El jugador lo vería aparecer: dentro de la imagen y sin nada delante.
func in_view(p: Vector3) -> bool:
	var cam := level.get_viewport().get_camera_3d()
	if cam == null:
		return false
	for r: RemotePlayer in get_tree().get_nodes_in_group("remote_players"):
		if not r.away and _in_view_of(r.camera, p):
			return true
	return _in_view_of(cam, p)


func _in_view_of(cam: Camera3D, p: Vector3) -> bool:
	var space := level.get_world_3d().direct_space_state
	for h: float in [0.3, 1.0, 1.8]:
		var at := p + Vector3(0, h, 0)
		if cam.is_position_in_frustum(at) and space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, at, WeaponController.LAYER_WORLD)).is_empty():
			return true
	return false


## Crea uno en un sitio concreto, sin comprobar nada más. null si el tipo no está permitido en este mapa.
func spawn(id: String, at: Vector3) -> Zombie:
	if not ZombieTypes.allowed(id, map_id):
		return null
	var z := ZombieTypes.create(id)
	z.player = get_tree().get_first_node_in_group("player")
	z.position = at + Vector3(0, 0.05, 0)
	level.add_child(z)
	z.rotation.y = randf() * TAU
	z.killed.connect(_on_killed)
	if hunt:
		var prey := Zombie.targets_in(get_tree())
		if not prey.is_empty():
			var to: Vector3 = (prey.pick_random() as Node3D).global_position
			z.face(to - at, TAU)
			z.hear(to)
	spawned.emit(z)
	return z


## Uno que ya existe en el móvil del anfitrión.
func spawn_puppet(id: String, at: Vector3, net_id: int) -> Zombie:
	var z := ZombieTypes.create(id)
	z.puppet = true
	z.net_id = net_id
	z.player = get_tree().get_first_node_in_group("player")
	z.position = at
	level.add_child(z)
	z.killed.connect(_on_killed)
	spawned.emit(z)
	return z


func _on_killed(e: Enemy) -> void:
	kills += 1
	zombie_killed.emit(e)


## Crea uno de cada durante la carga, quietos, para que el primero de la partida no dé un tirón. Se quitan con clear_all().
func rehearse(at: Vector3) -> void:
	var was := hunt
	hunt = false          # la navegación aún no está lista
	for id in ZombieTypes.ids(map_id):
		var z := spawn(id, at)
		z.process_mode = Node.PROCESS_MODE_DISABLED
	hunt = was
	ToxicGas.get_for(level.get_child(0))


## Quita todos los zombis, los que esperaban turno y el gas.
func clear_all() -> void:
	queue.clear()
	for g: String in ["zombies", "dying_enemies"]:
		for z in get_tree().get_nodes_in_group(g):
			if z is Zombie:
				z.set_physics_process(false)      # que no suelte más gas antes de irse
				z.queue_free()
	if ToxicGas.current():
		ToxicGas.current().clear()
