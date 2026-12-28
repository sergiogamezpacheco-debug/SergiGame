class_name ZombiePortal
extends RefCounted
## Una puerta o una ventana vista por los zombis: por dónde se llega, por dónde se sale y si está libre. Los caminos
## la cruzan por un enlace de navegación que se apaga si se bloquea, y entonces todos buscan otra entrada.

const BASE_LAYER := 1              # el suelo; cada puerta o ventana usa además su propia capa

static var all: Array[ZombiePortal] = []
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


## Prepara todas las puertas y ventanas del mapa. Hace falta que la navegación ya esté calculada.
static func setup(level: Node3D, movables: Array[Node3D]) -> void:
	clear()
	for n in movables:
		if n is FarmDoor:
			_make_door(level, n)
	for n in movables:
		if n is FarmWindow:
			_make_window(level, n)


static func clear() -> void:
	all.clear()
	_by_owner.clear()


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
	if ends[0] == Vector3.INF or ends[1] == Vector3.INF:
		return     # las de arriba, o las que tienen un mueble pegado
	var p := ZombiePortal.new()
	p.node = w
	p.is_window = true
	p.a = ends[0]
	p.b = ends[1]
	p.sill = w.global_position.y
	p._connect(level, 7.0)


static func _ground(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(Enemy.nav_map, p)


func _connect(level: Node3D, cost: float) -> void:
	layer = 1 << (all.size() + 1)
	link = NavigationLink3D.new()
	link.navigation_layers = layer
	link.enter_cost = cost
	link.start_position = a
	link.end_position = b
	level.add_child(link)
	all.append(self)
	_by_owner[link.get_instance_id()] = self


## Capas que puede usar un zombi: el suelo, todas las puertas y las ventanas que le tocan.
static func mask(windows: float, seed_value: int, banned := 0) -> int:
	var m := BASE_LAYER
	for i in all.size():
		var p := all[i]
		if (not p.is_window or fposmod(sin(float(seed_value % 997) * 12.9898 + i * 78.233) * 43758.5453, 1.0) < windows) and not (banned & p.layer):
			m |= p.layer
	return m


func is_blocked() -> bool:
	return not is_window and (node as FarmDoor).blocked


func is_clear() -> bool:
	return (node as FarmWindow).broken and not is_barred() if is_window else (node as FarmDoor).is_open


## Tapiada: hay que romper los tablones para pasar.
func is_barred() -> bool:
	return barricade != null and barricade.count() > 0


## Un acceso tapiado sigue en el mapa de caminos, pero cuesta más: si hay otra entrada razonable, van por ella.
func refresh() -> void:
	link.enabled = not is_blocked()
# enter_cost no cuenta al entrar en un enlace desde el suelo: se encarece cada metro del enlace.
	var extra := RefugeConfig.PATH_COST + RefugeConfig.PATH_COST_PLANK * barricade.count() if is_barred() else 0.0
	link.travel_cost = 1.0 + extra / maxf(a.distance_to(b), 0.5)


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
	return node.global_position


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
