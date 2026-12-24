class_name SecretSpots
extends Node3D
## Coloca los secretos de RewardConfig que aún no se han descubierto en este nivel. Los de zona se
## descubren al entrar (aviso de Area3D, sin comprobar nada por fotograma) y los destructibles al
## romper su contenedor. Los ya descubiertos no se crean: su recompensa no puede volver a salir.

const REACH := 1.8        # radio de la zona de descubrimiento
const COLOR := Color(1.0, 0.62, 0.2)

static var _relic_mat: StandardMaterial3D


func setup(level_id: String) -> void:
	for def: Dictionary in RewardConfig.secrets.get(level_id, []):
		if Progression.has("secrets", def["id"]):
			continue
		if def["kind"] == "destructible":
			_add_container(def)
		else:
			_add_zone(def)


func _add_container(def: Dictionary) -> void:
	var box := ManaContainer.new()
	box.name = def["id"]
	box.kind = "contenedor_grande"
	box.position = def["pos"]
	box.broken.connect(func(_b: ManaContainer) -> void: Progression.discover_secret(def["id"]))
	add_child(box)


func _add_zone(def: Dictionary) -> void:
	var zone := Area3D.new()
	zone.name = def["id"]
	zone.position = (def["pos"] as Vector3) + Vector3(0, 1.0, 0)
	zone.collision_layer = 0
	zone.collision_mask = WeaponController.LAYER_PLAYER
	zone.monitorable = false
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = REACH
	col.shape = shape
	zone.add_child(col)
	if not (def["reward"] as Dictionary).get("collectibles", []).is_empty():
		zone.add_child(_relic())
	zone.body_entered.connect(_on_entered.bind(zone, def["id"]))
	add_child(zone)


func _on_entered(body: Node3D, zone: Area3D, id: String) -> void:
	if not body is Player or (body as Player).health <= 0.0 or not Progression.discover_secret(id):
		return
	if Fx.instance:
		Fx.instance.burst(zone.global_position, COLOR, 12, 5.0)
	Sfx.play("mana_break")
	zone.queue_free()


## Cristal doble que gira despacio.
func _relic() -> Node3D:
	if _relic_mat == null:
		_relic_mat = StandardMaterial3D.new()
		_relic_mat.albedo_color = COLOR * 0.6
		_relic_mat.emission_enabled = true
		_relic_mat.emission = COLOR
	var root := Node3D.new()
	var mesh := LowPoly.spike(0.2, 0.42, 5)
	for turn in [0.0, PI]:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _relic_mat
		mi.rotation.x = turn
		root.add_child(mi)
	root.ready.connect(func() -> void:
		root.create_tween().set_loops().tween_property(root, "rotation:y", TAU, 4.0).from(0.0))
	return root
