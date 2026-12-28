class_name LaserDot
extends MeshInstance3D
## Punto rojo del accesorio láser: un cuadrado pequeño pegado a lo que haya delante de la mira. Uno por jugador, un
## rayo por paso de física y sin luces.

const RANGE := 60.0


static func of(ctrl: WeaponController) -> LaserDot:
	var d := ctrl.get_node_or_null("laser") as LaserDot
	if d == null:
		d = LaserDot.new()
		d.name = "laser"
		ctrl.add_child(d)
	return d


static func dot_material() -> StandardMaterial3D:
	if not Art._cache.has("rifle|laser"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 0.85, 0.8), Color(1, 0.1, 0.05), Color(0.5, 0.0, 0.0), Color.BLACK])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 32
		t.height = 32
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = t
		Art._cache["rifle|laser"] = m
	return Art._cache["rifle|laser"]


func _init() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mesh = q
	material_override = dot_material()


func point(ctrl: WeaponController, on: bool) -> void:
	visible = false
	if not on:
		return
	var eye := ctrl.camera.global_position
	var hit := ctrl.hitscan(-ctrl.camera.global_transform.basis.z, RANGE)
	if not hit.has("position"):
		return
	var at: Vector3 = hit["position"]
	var far := eye.distance_to(at)
	# De lejos crece lo justo para seguir viéndose.
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (0.03 + far * 0.006)), at + (eye - at).normalized() * 0.03)
	visible = true
