class_name WeaponPickup
extends MapPickup
## Un arma en el suelo. Al cogerla ocupa la ranura de su clase (principal o secundaria) y la que se llevaba queda aquí mismo, con
## su munición y sus accesorios. Es siempre el mismo objeto con otra arma dentro: por eso ni se duplica ni se pierde ninguna.

var weapon := {}                   # WeaponRegistry.pack()
var limited := true


static func place(level: Node3D, w: Dictionary, at: Vector3, p_id: int, version := 0, p_limited := true) -> WeaponPickup:
	var p := WeaponPickup.new()
	p.id = p_id
	p.limited = p_limited
	level.add_child(p)
	p.loot = SharedLoot.new()
	p.loot.version = version
	p.weapon = w
	p.add_to_group("refuge_interact")
	p.global_position = at
	p.rotation.y = randf() * TAU
	p._dress()
	return p


## El modelo de verdad del arma, tumbado y sin animar.
func _dress() -> void:
	for c in get_children():
		c.queue_free()
	var w := WeaponRegistry.unpack(weapon, limited)
	var root := Node3D.new()
	add_child(root)
	root.set_meta("left", root)
	root.rotation = Vector3(0, 0, PI * 0.5)
	root.position = Vector3(0, 0.07, 0)
	w.build_view_model(root)
	root.scale = Vector3.ONE * 1.15
	for m: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = 40.0
	_mesh = null


func title() -> String:
	return (WeaponRegistry.unpack(weapon, limited) as Weapon).display_name


func interact_options(who: Node3D) -> Array:
	if not who is Player or (who as Player).health <= 0.0:
		return []
	var ctrl := (who as Player).weapons
	var i := ctrl.slot_index(WeaponRegistry.slot_of(weapon["id"]))
	if i < 0 or ctrl.get_weapon(i).id == weapon["id"]:
		return []
	return [{"id": "take", "text": "COGER " + title().to_upper(), "sub": "SUELTAS " + ctrl.get_weapon(i).display_name.to_upper(), "direct": true}]


func interact(what: String, who: Node3D) -> void:
	if what != "take" or interact_options(who).is_empty():
		return
	var ctrl := (who as Player).weapons
	var i := ctrl.slot_index(WeaponRegistry.slot_of(weapon["id"]))
	var got := weapon
	weapon = ctrl.pack_of(i)            # lo que lleva, con su munición de ahora
	ctrl.swap(i, WeaponRegistry.unpack(got, limited))
	loot.version += 1
	_dress()
	collected.emit(who, [{"id": "weapon", "type": got["id"], "amount": 1, "slot": i, "state": got}])


func state() -> Dictionary:
	return super().merged({"weapon": weapon})


func apply_state(s: Dictionary) -> void:
	if int(s["loot"]["version"]) <= loot.version or not s.get("weapon") is Dictionary:
		return
	loot.version = int(s["loot"]["version"])
	weapon = s["weapon"]
	_dress()


# ------------------------------------------------------------------ las del principio

## Dos armas a los lados de la salida: una de cada clase, de las que el jugador ya tiene y no lleva puestas. Así no se adelanta
## nada de la tienda ni de los jefes.
static func lay_out(level: Node3D, start: Vector3, yaw: float, carried: Array, all: Array, p_limited: bool) -> Array[MapPickup]:
	var out: Array[MapPickup] = []
	var b := Basis(Vector3.UP, yaw)
	for i in WeaponRegistry.SLOTS.size():
		var pool := WeaponRegistry.ids().filter(func(id: String) -> bool:
			return WeaponRegistry.slot_of(id) == WeaponRegistry.SLOTS[i] and not id in carried and Progression.weapon_unlocked(id))
		if pool.is_empty():
			continue
		var at: Variant = _spot(level, start, b, -1.0 if i == 0 else 1.0)
		if at == null:
			continue
		var w := WeaponRegistry.create(pool.pick_random())
		if p_limited:
			AmmoConfig.limit(w)
		w.refill()
		if p_limited:
			w.reserve = mini(w.reserve, int(AmmoConfig.of(w.id).get("start", 0)))
			w.stock = mini(w.stock, int(AmmoConfig.of(w.id).get("start", 0)))
		out.append(place(level, WeaponRegistry.pack(w), at, next_id(all + out), 0, p_limited))
	return out


## Un sitio llano y a la vista cerca de la salida (null si no hay).
static func _spot(level: Node3D, start: Vector3, b: Basis, side: float) -> Variant:
	var space := level.get_world_3d().direct_space_state
	for way: Vector3 in [Vector3(1.7, 0, -2.6), Vector3(1.2, 0, -1.6), Vector3(1.6, 0, 0.0), Vector3(1.0, 0, 1.6)]:
		var p := start + b * Vector3(way.x * side, 0, way.z)
		var eye := start + Vector3(0, 1.0, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p + Vector3(0, 1.0, 0), WeaponController.LAYER_WORLD)).is_empty():
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 1.6, 0), WeaponController.LAYER_WORLD))
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.9:
			return hit["position"]
	return null
