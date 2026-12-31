class_name MapPickup
extends Node3D
## Algo en el suelo: un objeto médico o una lata de munición, del mapa o soltado por un jugador. Se coge con INTERACTUAR, una
## vez y uno para todos. Las armas son WeaponPickup.

signal collected(who: Node, got: Array)

const RANGE := 2.3

var loot: SharedLoot
var id := 0
var _mesh: MeshInstance3D
var _t := randf() * TAU


static var _last_id := 0


## Número nuevo, distinto de los que ya hay (también después de heredar la partida de otro anfitrión).
static func next_id(all: Array) -> int:
	for p: Variant in all:
		if is_instance_valid(p):
			_last_id = maxi(_last_id, (p as MapPickup).id)
	_last_id += 1
	return _last_id


## Cae desde la mano hasta su sitio.
func fall(from: Vector3) -> void:
	_mesh.global_position = from
	var tw := create_tween()
	tw.tween_property(_mesh, "position", Vector3.ZERO, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func setup(what: Dictionary) -> void:
	loot = SharedLoot.of([what])
	_mesh = LootMesh.make(what["id"], what.get("type", ""))
	_mesh.scale = Vector3.ONE * 1.25
	_mesh.rotation.y = randf() * TAU
	add_child(_mesh)
	add_to_group("refuge_interact")


func interact_point() -> Vector3:
	return global_position + Vector3(0, 0.2, 0)


func interact_range() -> float:
	return RANGE


func interact_options(who: Node3D) -> Array:
	var kit := FieldKit.of(who)
	if kit == null or loot.fits(kit).is_empty():
		return []
	return [{"id": "take", "text": "COGER", "sub": SharedLoot.text(loot.fits(kit)).to_upper(), "direct": true}]


func interact(what: String, who: Node3D) -> void:
	if what != "take" or FieldKit.of(who) == null:
		return
	var got := loot.take(FieldKit.of(who))
	if got.is_empty():
		return
	Sfx.play("rifle_mag_in", 0.9, 0.0)
	collected.emit(who, got)
	_check()


func _check() -> void:
	if loot.is_empty():
		remove_from_group("refuge_interact")
		queue_free()


func state() -> Dictionary:
	return {"id": id, "at": global_position, "loot": loot.state()}


func apply_state(s: Dictionary) -> void:
	loot.apply_state(s["loot"])
	_check()


## Uno igual que el del anfitrión, en el móvil de un invitado.
## ¿Queda algo? (de un state())
static func worth(s: Dictionary) -> bool:
	return s.has("weapon") or not (s["loot"]["lots"] as Array).is_empty() and int(s["loot"]["lots"][0]["amount"]) > 0


static func copy_of(level: Node3D, s: Dictionary) -> MapPickup:
	if s.has("weapon"):
		return WeaponPickup.place(level, s["weapon"], s["at"], int(s["id"]), int(s["loot"]["version"]))
	var p := MapPickup.new()
	p.id = int(s["id"])
	level.add_child(p)
	p.setup(s["loot"]["lots"][0])
	p.loot.version = int(s["loot"]["version"])
	p.global_position = s["at"]
	return p


# ------------------------------------------------------------------ repartirlos

## Pone los de una partida nueva. Dentro de la casa, como mucho uno de cada clase.
static func scatter(level: Node3D, map: String) -> Array[MapPickup]:
	var out: Array[MapPickup] = []
	var spots: Dictionary = SupplyConfig.MAP_SPOTS.get(map, {"inside": [], "outside": []})
	var inside: Array = (spots["inside"] as Array).duplicate()
	var outside: Array = (spots["outside"] as Array).duplicate()
	inside.shuffle()
	outside.shuffle()
	for def: Array in [
			[{"id": "medkit", "amount": 1}, SupplyConfig.MAP_MEDKITS if ZombieRules.MAP_MEDKITS else 0],
			[{"id": "ammo", "type": "", "amount": SupplyConfig.MAP_AMMO_PACKS}, SupplyConfig.MAP_AMMO if ZombieRules.MAP_AMMO else 0],
			[{"id": "pills", "amount": 1}, SupplyConfig.MAP_PILLS if ZombieRules.MAP_MEDKITS else 0],
			[{"id": "adrenaline", "amount": 1}, SupplyConfig.MAP_ADRENALINE if ZombieRules.MAP_MEDKITS else 0]]:
		for i in int(def[1]):
			var from := inside if i == 0 and def[0]["id"] in ["medkit", "ammo"] and not inside.is_empty() else outside
			if from.is_empty():
				break
			var p := MapPickup.new()
			p.id = next_id(out)
			level.add_child(p)
			p.setup(def[0])
			p.global_position = _on_floor(level, from.pop_back())
			out.append(p)
	return out


static func _on_floor(level: Node3D, p: Vector3) -> Vector3:
	var hit := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 1.5, 0), WeaponController.LAYER_WORLD))
	return hit["position"] if not hit.is_empty() else p
