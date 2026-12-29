class_name ZombiePortal
extends RefCounted
## Una puerta o una ventana vista por los zombis: por dónde se llega, por dónde se sale y si está libre. Los caminos
## la cruzan por un enlace de navegación que se apaga si se bloquea, y entonces todos buscan otra entrada.
##
## ESCALADA: las ventanas altas y los tejados tienen una ruta por la pared (route) que solo ven los que trepan. Se
## comprueba al cargar que no choca con nada; si no cabe un cuerpo, esa ruta no existe.
##
## CAPAS: la navegación solo tiene 32. La 0 es el suelo, la 1 la comparten las puertas de los edificios sueltos (sus ventanas van con las altas del porche),
## las siete últimas son de los que trepan (se reparten por fachadas) y el resto es una por hueco de la casa.

const BASE_LAYER := 1              # el suelo; cada puerta o ventana usa además su propia capa

const OUTBUILDINGS := 1 << 1
const PORCH_WINDOWS := [1 << 25, 1 << 26]                  # ventanas altas a las que se llega desde el tejado del porche (y las de los edificios sueltos)
const CLIMB_WALLS := [1 << 27, 1 << 28, 1 << 29]           # por la pared hasta una ventana alta: norte, oeste y este
const CLIMB_ROOFS := 1 << 30        # hasta el porche, y para bajar de él
const CLIMB_TOP := 1 << 31          # hasta el tejado de la casa
const CLIMBS := (1 << 27) | (1 << 28) | (1 << 29) | (1 << 30) | (1 << 31)
const CLIMB_GAP := 0.46             # del cuerpo a la pared mientras trepa

static var all: Array[ZombiePortal] = []
static var climbs: Array[ZombiePortal] = []      # rutas a los tejados: ni puertas ni ventanas
static var house := AABB()
static var ground_entries := 0      # capas de las puertas y ventanas de la calle a la planta baja
static var _next := 2
static var _by_owner: Dictionary = {}

var node: Node3D                   # FarmDoor o FarmWindow
var is_window := false
var a := Vector3.ZERO              # un lado y el otro, sobre el suelo
var b := Vector3.ZERO
var sill := 0.0                    # altura del alféizar en el mundo
var layer := 0
var link: NavigationLink3D
var user: Zombie = null            # quien está pasando por la ventana
var barricade: Barricade           # los tablones de este acceso (null = no se puede tapiar)
var route := PackedVector3Array()  # por dónde se trepa, de abajo arriba (vacía = se cruza andando)
var base_cost := 1.0


## Prepara todas las puertas y ventanas del mapa. Hace falta que la navegación ya esté calculada.
static func setup(level: Node3D, movables: Array[Node3D]) -> void:
	clear()
	house = level.get("house_box") if "house_box" in level else AABB()
	for n in movables:
		if n is FarmDoor:
			_make_door(level, n)
	for n in movables:
		if n is FarmWindow:
			_make_window(level, n)
	if "climb_routes" in level:
		for r: PackedVector3Array in level.get("climb_routes"):
			_make_roof_climb(level, r)


static func clear() -> void:
	all.clear()
	climbs.clear()
	_by_owner.clear()
	ground_entries = 0
	_next = 2


static func of(owner_id: int) -> ZombiePortal:
	return _by_owner.get(owner_id)


static func _make_door(level: Node3D, d: FarmDoor) -> void:
	var p := ZombiePortal.new()
	p.node = d
	var z := d.global_basis.z.normalized()
	p.a = _ground(d.global_position + z * 0.85)
	p.b = _ground(d.global_position - z * 0.85)
	p._connect(level, 0.0)
	d.blocked_changed.connect(p.refresh)


static func _make_window(level: Node3D, w: FarmWindow) -> void:
	var z := w.global_basis.z.normalized()
	var x := w.global_basis.x.normalized()
	var ends: Array[Vector3] = []
	for s: float in [1.0, -1.0]:
		var found := Vector3.INF
		for depth: float in [0.8, 1.0, 1.25, 1.5, 1.8]:
			for side: float in [0.0, 0.35, -0.35, 0.65, -0.65]:
				var want := w.global_position + z * s * depth + x * side
				var g := _ground(want)
				if found == Vector3.INF and Vector2(g.x - want.x, g.z - want.z).length() < 0.12 and w.global_position.y - g.y > 0.3 and w.global_position.y - g.y < 1.5:
					found = g
		ends.append(found)
	if ends[0] != Vector3.INF and ends[1] == Vector3.INF and house.has_point(w.global_position) and w.global_position.y > 3.0:
		_make_wall_window(level, w, ends[0])
		return
	if ends[0] == Vector3.INF or ends[1] == Vector3.INF:
		return     # las que tienen un mueble pegado
	var p := ZombiePortal.new()
	p.node = w
	p.is_window = true
	p.a = ends[0]
	p.b = ends[1]
	p.sill = w.global_position.y
	p._connect(level, 7.0)


## Ventana alta sin tejado debajo: se llega trepando desde la calle. Solo de fuera adentro.
static func _make_wall_window(level: Node3D, w: FarmWindow, inside: Vector3) -> void:
	var out := -w.global_basis.z.normalized()
	var c := w.global_position
	var p := ZombiePortal.new()
	p.node = w
	p.is_window = true
	p.a = inside
	p.b = Vector3(c.x, inside.y, c.z)
	p.sill = c.y
	p.layer = CLIMB_WALLS[0 if absf(out.z) > 0.5 else (1 if out.x < 0.0 else 2)]
	var foot := _ground(Vector3(c.x, 0.4, c.z) + out * 1.1)
	var hit := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(c.x, c.y - 0.6, c.z) + out * 2.0, Vector3(c.x, c.y - 0.6, c.z) - out, WeaponController.LAYER_WORLD))
	if not hit.is_empty() and Vector2(foot.x - c.x, foot.z - c.z).length() < 1.8 and foot.y < c.y - 3.0:
		var face: Vector3 = hit["position"] + out * CLIMB_GAP
		var up := PackedVector3Array([foot, Vector3(face.x, foot.y, face.z), Vector3(face.x, c.y - 1.35, face.z)])
		if route_clear(level, up):
			p.route = up
			p.b = foot
			p.base_cost = 3.0
	all.append(p)
	if p.route.is_empty():
		return       # nadie llega por fuera, pero se puede tapiar
	p._link(level, 7.0, false)


## De la calle a un tejado, y vuelta.
static func _make_roof_climb(level: Node3D, points: PackedVector3Array) -> void:
	var p := ZombiePortal.new()
	p.route = points.duplicate()
	p.route[0] = _ground(points[0])
	p.route[-1] = _ground(points[-1])
	if p.route[0].distance_to(points[0]) > 1.0 or p.route[-1].distance_to(points[-1]) > 1.2 or not route_clear(level, p.route):
		push_warning("Escalada sin sitio: %s" % points[0])
		return
	p.b = p.route[0]
	p.a = p.route[-1]
	p.layer = CLIMB_TOP if p.a.y > 7.0 else CLIMB_ROOFS
	p.base_cost = 3.0
	climbs.append(p)
	p._link(level, 7.0, true)


## Cabe un cuerpo por toda la ruta.
static func route_clear(level: Node3D, points: PackedVector3Array) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = WeaponController.LAYER_WORLD
	for i in points.size() - 1:
		var n := maxi(1, ceili(points[i].distance_to(points[i + 1]) / 0.35))
		for k in n + 1:
			q.transform = Transform3D(Basis(), points[i].lerp(points[i + 1], float(k) / n) + Vector3(0, 1.05, 0))
			if not level.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return false
	return true


static func _ground(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(Enemy.nav_map, p)


func _connect(level: Node3D, cost: float) -> void:
	if house.has_volume() and not house.has_point(center()):
		# Sus ventanas no pueden ir con las puertas: quien solo usa puertas (civiles, los que se arrastran) intentaría pasar por ellas.
		layer = PORCH_WINDOWS[0] if is_window else OUTBUILDINGS
	elif is_window and center().y > 3.0:
		layer = PORCH_WINDOWS[all.size() % 2]
	else:
		layer = 1 << _next
		_next += 1
		assert(layer < 1 << 25, "No quedan capas de navegación para más huecos")
		if is_outer() and center().y < 3.0:
			ground_entries |= layer
	all.append(self)
	_link(level, cost, true)


func _link(level: Node3D, cost: float, both_ways: bool) -> void:
	link = NavigationLink3D.new()
	link.navigation_layers = layer
	link.enter_cost = cost
	link.travel_cost = base_cost
	link.bidirectional = both_ways
	link.start_position = a
	link.end_position = b
	if not both_ways:
		link.start_position = b
		link.end_position = a
	level.add_child(link)
	_by_owner[link.get_instance_id()] = self


## Capas que puede usar un zombi: el suelo, todas las puertas y las ventanas que le tocan.
static func mask(windows: float, seed_value: int, banned := 0, climber := false) -> int:
	var m := BASE_LAYER
	if climber:
		m |= (CLIMB_ROOFS | CLIMB_TOP) & ~banned
		for i in 3:
			# Cada uno tiene en cuenta unas fachadas: así no hacen cola todos en la misma pared.
			if windows >= 1.0 or fposmod(sin(float(seed_value % 991) * 7.31 + i * 41.7) * 24634.63, 1.0) < 0.6:
				m |= int(CLIMB_WALLS[i]) & ~banned
	for i in all.size():
		var p := all[i]
		if p.route.size() > 0 or p.link == null:
			continue
		if (not p.is_window or fposmod(sin(float(seed_value % 997) * 12.9898 + i * 78.233) * 43758.5453, 1.0) < windows) and not (banned & p.layer):
			m |= p.layer
	return m


func is_blocked() -> bool:
	return not is_window and node != null and (node as FarmDoor).blocked


## Da a la calle.
func is_outer() -> bool:
	var c := node.global_position
	return absf(c.x) > house.end.x - 1.2 or absf(c.z) > house.end.z - 1.2


## Hay que pararse a hacer algo para pasar: trepar, saltar por la ventana o abrir.
func needs_crossing() -> bool:
	return node == null or is_window or not is_clear()


func is_clear() -> bool:
	if node == null:
		return true
	return (node as FarmWindow).broken and not is_barred() if is_window else (node as FarmDoor).is_open and not is_barred()


## Tapiada: hay que romper los tablones para pasar.
func is_barred() -> bool:
	return barricade != null and barricade.count() > 0


## Un acceso tapiado sigue en el mapa de caminos, pero cuesta más: si hay otra entrada razonable, van por ella.
func refresh() -> void:
	if link == null:
		return
	link.enabled = not is_blocked()
	# enter_cost no cuenta al entrar en un enlace desde el suelo: se encarece cada metro del enlace.
	var extra := RefugeConfig.PATH_COST + RefugeConfig.PATH_COST_PLANK * barricade.count() if is_barred() else 0.0
	link.travel_cost = base_cost + extra / maxf(a.distance_to(b), 0.5)


## Deja pasar el gas: puerta abierta o ventana sin cristal (entre los tablones quedan rendijas).
func lets_gas() -> bool:
	return (node as FarmWindow).broken if is_window else (node as FarmDoor).is_open


## Capas para los civiles: el suelo y las puertas que se pueden abrir. Nunca saltan por las ventanas.
static func civilian_mask() -> int:
	var m := BASE_LAYER
	for p in all:
		if not p.is_window and not p.is_blocked() and not p.is_barred():
			m |= p.layer
	return m


## Hay tablones entre estos dos puntos.
static func barred_between(from: Vector3, to: Vector3) -> bool:
	for p in all:
		if p.is_barred() and p.center().distance_squared_to(from) < 16.0 and p.crosses(from, to):
			return true
	return false


func center() -> Vector3:
	return node.global_position if node else route[-1]


func is_free(z: Zombie) -> bool:
	return user == null or user == z or not is_instance_valid(user) or not user.alive


## El extremo más cercano a un punto, y el contrario.
func near_end(p: Vector3) -> Vector3:
	return a if p.distance_squared_to(a) < p.distance_squared_to(b) else b


func far_end(p: Vector3) -> Vector3:
	return b if near_end(p) == a else a


## La línea de un punto a otro pasa por este hueco.
func crosses(from: Vector3, to: Vector3) -> bool:
	var p := node.to_local(from)
	var q := node.to_local(to)
	if signf(p.z) == signf(q.z):
		return false
	var at := p.lerp(q, absf(p.z) / maxf(absf(p.z) + absf(q.z), 0.001))
	return absf(at.x) < 1.2 and at.y > -1.0 and at.y < 3.0
