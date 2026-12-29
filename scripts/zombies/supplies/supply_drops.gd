class_name SupplyDrops
extends Node3D
## Las cajas del ejército durante una partida: cuándo llega el helicóptero, dónde cae cada una, qué lleva y a qué zombis atrae
## el golpe. Caen siempre en la calle: para reponer munición y botiquines hay que salir de la casa.

signal incoming(crate: SupplyCrate)
signal landed(crate: SupplyCrate, heard: int)
signal opened(crate: SupplyCrate)
signal collected(crate: SupplyCrate, who: Node, got: Array)
## Un helicóptero viene de camino; `spots` es dónde va a soltar las cajas.
signal flight(spots: Array)
signal lost(crate: SupplyCrate)

var level: LevelBase
var night: Node                        # para encender el foco del helicóptero
var player: Player
var crates: Array[SupplyCrate] = []
var _pending: Array[Vector2] = []       # viajes de esta oleada: segundos que faltan y cajas que trae
var _spots: Array[Vector3] = []
var _recent: Array[Vector3] = []
var kits: Array[FieldKit] = []         # el equipo de cada jugador: decide qué munición sirve y cuánta hace falta
var helis: Array[SupplyHelicopter] = []
var _next_id := 1
var _no_medkit := 0                    # cajas seguidas sin botiquín


func setup(p_level: LevelBase, p_player: Player) -> void:
	level = p_level
	player = p_player


## Con las oleadas: cada una trae las suyas.
func follow(waves: ZombieWaves) -> void:
	waves.wave_started.connect(schedule)


func schedule(wave: int) -> void:
	if not ZombieRules.ARMY_DROPS:
		return
	# Las cajas de una oleada vienen en el mismo viaje.
	_pending.append(Vector2(randf_range(SupplyConfig.DELAY[0], SupplyConfig.DELAY[1]), int(SupplyConfig.PER_WAVE[clampi(wave, 1, SupplyConfig.PER_WAVE.size()) - 1])))


func clear() -> void:
	_pending.clear()
	_recent.clear()
	for c in crates:
		if is_instance_valid(c):
			c.queue_free()
	crates.clear()
	for h in helis:
		if is_instance_valid(h):
			h.queue_free()
	helis.clear()
	_no_medkit = 0


func _physics_process(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i].x -= delta
		if _pending[i].x <= 0.0 and waiting().size() < SupplyConfig.MAX_AT_ONCE:
			var n := mini(int(_pending[i].y), SupplyConfig.MAX_AT_ONCE - waiting().size())
			_pending.remove_at(i)
			fly(n)


## Llega un helicóptero con `n` cajas. false si el mapa aún no está listo.
func fly(n := 1) -> bool:
	var at: Array[Vector3] = []
	for i in n:
		var p := pick()
		if p == Vector3.INF:
			return false
		at.append(p)
		_remember(p)
	var h := SupplyHelicopter.new()
	level.add_child(h)
	h.setup(at, level.get("M"), night)
	h.release.connect(func(p: Vector3) -> void: drop(p))
	helis = helis.filter(func(o: SupplyHelicopter) -> bool: return is_instance_valid(o))
	helis.append(h)
	flight.emit(at)
	return true


## Cajas en el aire o en el suelo, sin abrir.
func waiting() -> Array[SupplyCrate]:
	crates = crates.filter(func(c: SupplyCrate) -> bool: return is_instance_valid(c) and not c.taken)
	return crates


func drop(at := Vector3.INF) -> SupplyCrate:
	if at == Vector3.INF:
		at = pick()
	if at == Vector3.INF:
		return null
	var c := SupplyCrate.new()
	c.id = _next_id
	_next_id += 1
	level.add_child(c)
	var kind := pick_kind()
	c.setup(at, level.get("M"), contents(kind), kind["name"])
	c.landed.connect(_on_landed)
	c.opened.connect(func(x: SupplyCrate) -> void: opened.emit(x))
	c.collected.connect(func(x: SupplyCrate, who: Node, got: Array) -> void: collected.emit(x, who, got))
	c.lost.connect(func(x: SupplyCrate) -> void: lost.emit(x))
	crates.append(c)
	_remember(at)
	incoming.emit(c)
	return c


func _remember(at: Vector3) -> void:
	if at in _recent:
		return
	_recent.append(at)
	if _recent.size() > 4:
		_recent.pop_front()


# ------------------------------------------------------------------ qué llevan

## Una clase de caja al azar, sin dejar pasar más de dos seguidas sin botiquín.
func pick_kind() -> Dictionary:
	var all := SupplyConfig.KINDS.filter(func(k: Dictionary) -> bool: return _no_medkit < 2 or int(k["medkit"]) > 0)
	var total := 0
	for k: Dictionary in all:
		total += int(k["weight"])
	var at := randi() % total
	for k: Dictionary in all:
		at -= int(k["weight"])
		if at < 0:
			_no_medkit = 0 if int(k["medkit"]) > 0 else _no_medkit + 1
			return k
	return all[0]


## Los lotes de una caja: la munición, de los tipos que usa el equipo (más de los que escasean), y más de todo si son varios.
func contents(kind: Dictionary) -> Array:
	var more := 1.0 + SupplyConfig.PER_EXTRA_PLAYER * maxi(kits.size() - 1, 0)
	var packs := roundi(int(kind["ammo"]) * more)
	var medkits := roundi(int(kind["medkit"]) * more)
	var useful: Array[String] = []
	for kit in kits:
		var own := kit.types()
		for k in own.size():
			for n in own.size() - k:       # el más escaso entra más veces en el sorteo
				useful.append(own[k])
	var out: Array = []
	if useful.is_empty():                  # nadie lleva armas de fuego
		medkits += 1
	else:
		var by := {}
		for k in packs:
			var t: String = useful.pick_random()
			by[t] = int(by.get(t, 0)) + 1
		for t: String in by:
			out.append({"id": "ammo", "type": t, "amount": by[t]})
	out.append({"id": "medkit", "amount": medkits})
	out.append({"id": "plates", "amount": roundi(int(kind["plates"]) * more)})
	return out


# ------------------------------------------------------------------ dónde

## Todos los sitios que valen: al raso, llanos, con un camino corto a pie hasta una puerta de la casa.
func spots() -> Array[Vector3]:
	if not _spots.is_empty() or not Enemy.nav_map.is_valid() or NavigationServer3D.map_get_iteration_id(Enemy.nav_map) == 0:
		return _spots
	var house := ZombiePortal.house
	var doors: Array[Vector3] = []
	for p in ZombiePortal.all:
		if not p.is_window and house.has_point(p.center()) and p.is_outer():
			doors.append(p.a if absf(p.a.x) > house.end.x or absf(p.a.z) > house.end.z else p.b)
	var reach := SupplyConfig.MAX_FROM_HOUSE + house.end.x
	var x := -reach
	while x <= reach:
		var z := -reach
		while z <= reach:
			var g := NavigationServer3D.map_get_closest_point(Enemy.nav_map, Vector3(x, 0.2, z))
			if Vector2(g.x - x, g.z - z).length() < 0.3 and g.y < 0.8 and _good(g, house, doors):
				_spots.append(_floor(g))
			z += 6.0
		x += 6.0
	return _spots


func from_house(p: Vector3) -> float:
	var h := ZombiePortal.house
	return Vector2(maxf(absf(p.x) - h.end.x, 0.0), maxf(absf(p.z) - h.end.z, 0.0)).length()


func _good(g: Vector3, _house: AABB, doors: Array[Vector3]) -> bool:
	var d := from_house(g)
	if d < SupplyConfig.MIN_FROM_HOUSE or d > SupplyConfig.MAX_FROM_HOUSE or not _open_sky(g):
		return false
	for o in doors:
		if walk(o, g) <= SupplyConfig.MAX_WALK:
			return true
	return false


## Metros andando de un punto a otro (INF si no se llega).
static func walk(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(Enemy.nav_map, from, to, true, ZombiePortal.BASE_LAYER)
	if path.is_empty() or path[-1].distance_to(to) > 0.6:
		return INF
	var l := 0.0
	for i in path.size() - 1:
		l += path[i].distance_to(path[i + 1])
	return l


## Baja sin tocar nada y cabe con sitio alrededor.
func _open_sky(g: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CylinderShape3D.new()
	body.radius = 1.5
	body.height = SupplyConfig.HEIGHT
	q.shape = body
	q.transform = Transform3D(Basis(), g + Vector3(0, SupplyConfig.HEIGHT * 0.5 + 0.35, 0))
	q.collision_mask = WeaponController.LAYER_WORLD
	return level.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _floor(g: Vector3) -> Vector3:
	var hit := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 1.0, 0), g - Vector3(0, 1.0, 0), WeaponController.LAYER_WORLD))
	return hit["position"] if not hit.is_empty() else g


## Uno al azar, lejos de los últimos. INF si el mapa aún no está listo.
func pick() -> Vector3:
	var all := spots()
	if all.is_empty():
		return Vector3.INF
	var fresh := all.filter(func(p: Vector3) -> bool: return _recent.all(func(o: Vector3) -> bool: return o.distance_to(p) > SupplyConfig.APART))
	return (fresh if not fresh.is_empty() else all).pick_random()


## Nombre del lado de la granja, para el aviso.
static func side_name(p: Vector3) -> String:
	return ["AL NORTE", "AL ESTE", "AL SUR", "AL OESTE"][ZombieWaves.side_of(p)]


# ------------------------------------------------------------------ ruido

## El golpe solo lo oyen los que están cerca. Van los que no hacen nada mejor y parte de los que ya persiguen a alguien, si no
## lo tienen encima. No crea zombis nuevos.
func _on_landed(c: SupplyCrate) -> void:
	var heard := 0
	if ZombieRules.CRATE_NOISE_ATTRACTS:
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			if z.global_position.distance_to(c.global_position) <= ZombieRules.CRATE_NOISE_RADIUS:
				heard += int(z.lure(c.global_position, SupplyConfig.LURE_TIME, randf() < SupplyConfig.LURE_CHASING))
	landed.emit(c, heard)


## El estado de todas, para los demás jugadores cuando haya red.
func state() -> Array:
	return waiting().map(func(c: SupplyCrate) -> Dictionary: return c.state())
