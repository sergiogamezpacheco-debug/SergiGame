class_name FarmWindow
extends StaticBody3D
## Ventana con cristal. Se rompe de un disparo o al saltar a través de ella, y entonces deja paso.

static var _glass: StandardMaterial3D
static var _shards: StandardMaterial3D
static var _bars: ShaderMaterial

signal smashed

var broken := false
var _w := 1.0
var _h := 1.0
var _pane: MeshInstance3D
var _shape: CollisionShape3D


func setup(w: float, h: float) -> void:
	_w = w
	_h = h
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.62, 0.72, 0.70, 0.24)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.15
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shards = StandardMaterial3D.new()
		_shards.albedo_color = Color(0.75, 0.88, 0.88, 0.8)
		_shards.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shards.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shards.cull_mode = BaseMaterial3D.CULL_DISABLED
		_bars = RegionMats.make("granja", 1, 3.0, {"tint": Color(1.9, 2.7, 4.2), "rough": 0.7})
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 0.08)
	_shape.shape = bs
	_shape.position.y = h * 0.5
	add_child(_shape)
	# cristal y junquillos: se van juntos al romperse
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(Kit.bbox(Vector3(w, 0.06, 0.05), 0.0), 0, Kit.at(Vector3(0, h * 0.5, 0)))
	st.append_from(Kit.bbox(Vector3(0.05, h, 0.04), 0.0), 0, Kit.at(Vector3(0, h * 0.5, 0)))
	_pane = MeshInstance3D.new()
	_pane.mesh = st.commit()
	_pane.material_override = _bars
	_pane.visibility_range_end = 70.0
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pane)
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	g.mesh = q
	g.position.y = h * 0.5
	g.material_override = _glass
	g.visibility_range_end = 45.0
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pane.add_child(g)


func _physics_process(_delta: float) -> void:
	if broken:
		return
	for p: Node3D in get_tree().get_nodes_in_group("player"):
		var l := to_local(p.global_position)
		# Con los pies cerca del alféizar o por encima, pegado al cristal: está saltando por la ventana.
		if absf(l.z) < 0.95 and absf(l.x) < _w * 0.5 + 0.2 and l.y > -0.55 and l.y < _h:
			smash()


## Lo llaman las armas al acertar. No cuenta como diana.
func on_hit() -> bool:
	smash()
	return false


func smash() -> void:
	if broken:
		return
	broken = true
	smashed.emit()
	_pane.visible = false
	_shape.set_deferred("disabled", true)
	Sfx.play("glass", randf_range(0.9, 1.1), -4.0)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(6, int(22 * Settings.effects_factor()))
	p.lifetime = 0.8
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(_w * 0.5, _h * 0.5, 0.02)
	p.position.y = _h * 0.5
	p.direction = Vector3.BACK
	p.spread = 180.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -12, 0)
	p.angle_max = 360.0
	var t := PrismMesh.new()
	t.size = Vector3(0.12, 0.16, 0.005)
	t.material = _shards
	p.mesh = t
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func reset() -> void:
	broken = false
	_pane.visible = true
	_shape.set_deferred("disabled", false)
