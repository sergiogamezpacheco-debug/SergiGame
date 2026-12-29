class_name SupplyDrops
extends Node3D
## Las cajas del ejército durante una partida: cuándo cae cada una, dónde, a qué zombis atrae el golpe y qué da al abrirla.
## Caen siempre en la calle: para curarse hay que salir de la casa.

signal incoming(crate: SupplyCrate)
signal landed(crate: SupplyCrate, heard: int)
signal opened(crate: SupplyCrate, got: Dictionary)
signal lost(crate: SupplyCrate)

var level: LevelBase
var player: Player
var crates: Array[SupplyCrate] = []
var _pending: Array[float] = []         # segundos que faltan para cada caja de esta oleada
var _spots: Array[Vector3] = []
var _recent: Array[Vector3] = []


func setup(p_level: LevelBase, p_player: Player) -> void:
	level = p_level
	player = p_player


## Con las oleadas: cada una trae las suyas.
func follow(waves: ZombieWaves) -> void:
	waves.wave_started.connect(schedule)


func schedule(wave: int) -> void:
	if not ZombieRules.ARMY_DROPS:
		return
	for i in int(SupplyConfig.PER_WAVE[clampi(wave, 1, SupplyConfig.PER_WAVE.size()) - 1]):
		_pending.append(randf_range(SupplyConfig.DELAY[0], SupplyConfig.DELAY[1]) + i * 9.0)


func clear() -> void:
	_pending.clear()
	_recent.clear()
	for c in crates:
		if is_instance_valid(c):
			c.queue_free()
	crates.clear()


func _physics_process(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i] -= delta
		if _pending[i] <= 0.0 and waiting().size() < SupplyConfig.MAX_AT_ONCE:
			_pending.remove_at(i)
			drop()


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
	level.add_child(c)
	c.setup(at, level.get("M"), SupplyConfig.CONTENTS)
	c.landed.connect(_on_landed)
	c.opened.connect(_on_opened)
	c.lost.connect(func(x: SupplyCrate) -> void: lost.emit(x))
	crates.append(c)
	_recent.append(at)
	if _recent.size() > 4:
		_recent.pop_front()
	incoming.emit(c)
	return c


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


# ------------------------------------------------------------------ ruido y contenido

## El golpe solo lo oyen los que están cerca, y solo van los que no persiguen ya a alguien. No crea zombis nuevos.
func _on_landed(c: SupplyCrate) -> void:
	var heard := 0
	if ZombieRules.CRATE_NOISE_ATTRACTS:
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			if z.global_position.distance_to(c.global_position) <= ZombieRules.CRATE_NOISE_RADIUS:
				heard += int(z.lure(c.global_position, SupplyConfig.LURE_TIME))
	landed.emit(c, heard)


func _on_opened(c: SupplyCrate) -> void:
	var got := {}
	for lot: Dictionary in c.contents:
		got[lot["id"]] = give(player, lot)
	opened.emit(c, got)


## Lo que hace cada lote. Devuelve cuánto ha dado de verdad.
static func give(to: Player, lot: Dictionary) -> float:
	match lot["id"]:
		"health":
			var was := to.health
			to.health = minf(to.health + float(lot["amount"]), to.health_max)
			return to.health - was
		"ammo":
			# Llena los cargadores y, si el arma tiene reserva limitada, también la reserva.
			var got := 0.0
			for w: Weapon in to.weapons.weapons:
				if w.mag_size > 0:
					var full := mini(w.mag_size, w.mag + ceili(w.mag_size * float(lot["amount"])))
					got += maxi(full - w.mag, 0)
					w.mag = maxi(full, w.mag)
				if w.reserve_max > 0:
					var more := mini(w.reserve_max, w.reserve + ceili(w.reserve_max * float(lot["amount"])))
					got += more - w.reserve
					w.reserve = more
			return got
	return 0.0
