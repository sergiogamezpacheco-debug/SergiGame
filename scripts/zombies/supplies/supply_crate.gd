class_name SupplyCrate
extends Node3D
## Una caja del ejército: baja en paracaídas, golpea el suelo, echa humo para que se vea y espera a que la abran.
## Habla el idioma de RefugeInteraction. Lo que lleva y a quién atrae lo decide SupplyDrops.

signal landed(crate: SupplyCrate)
signal opened(crate: SupplyCrate)
signal lost(crate: SupplyCrate)

const SIZE := Vector3(1.3, 0.85, 0.85)

var ground := Vector3.ZERO
var contents: Array = []
var on_ground := false
var taken := false
var left := SupplyConfig.STAYS
var _chute: Node3D
var _lid: Node3D
var _body: StaticBody3D
var _shape: CollisionShape3D
var _smoke: CPUParticles3D
var _flare: OmniLight3D
var _t := 0.0

static var _canopy: ArrayMesh
static var _lines: ArrayMesh
static var _cloth: StandardMaterial3D
static var _rope: StandardMaterial3D
static var _puff: Mesh


func setup(at: Vector3, mats: Dictionary, what: Array) -> void:
	ground = at
	contents = what.duplicate(true)
	position = at + Vector3(0, SupplyConfig.HEIGHT, 0)
	rotation.y = randf() * TAU
	_make_box(mats)
	_make_chute()
	_body = StaticBody3D.new()
	_body.collision_layer = WeaponController.LAYER_WORLD
	_body.collision_mask = 0
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = SIZE
	_shape.shape = bs
	_shape.position.y = SIZE.y * 0.5
	_shape.disabled = true
	_body.add_child(_shape)
	add_child(_body)


## Tablas verdes con listones, cantoneras, correas y asas.
func _make_box(m: Dictionary) -> void:
	var green: Material = m["paint_green"]
	var wood: Material = m["wood_dark"]
	var iron: Material = m["metal_dark"]
	var strap: Material = m["wood_grey"]
	var parts: Array = []
	var h := SIZE.y - 0.14
	for i in 4:
		var y := 0.06 + h / 4.0 * (i + 0.5)
		for s: float in [-1.0, 1.0]:
			parts.append([Kit.bbox(Vector3(SIZE.x - 0.06, h / 4.0 - 0.015, 0.05), 0.01), Vector3(0, y, s * (SIZE.z * 0.5 - 0.05)), green])
			parts.append([Kit.bbox(Vector3(0.05, h / 4.0 - 0.015, SIZE.z - 0.1), 0.01), Vector3(s * (SIZE.x * 0.5 - 0.05), y, 0), green])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.append([Kit.bbox(Vector3(0.1, SIZE.y - 0.1, 0.1), 0.015), Vector3(x * (SIZE.x * 0.5 - 0.05), SIZE.y * 0.5 - 0.02, z * (SIZE.z * 0.5 - 0.05)), wood])
			parts.append([Kit.bbox(Vector3(0.14, 0.12, 0.14), 0.02), Vector3(x * (SIZE.x * 0.5 - 0.06), 0.06, z * (SIZE.z * 0.5 - 0.06)), iron])
		parts.append([Kit.torus(0.1, 0.014, PI, 8, 5), Vector3(x * (SIZE.x * 0.5 + 0.0), SIZE.y * 0.55, 0), iron])
		parts.append([Kit.bbox(Vector3(0.07, SIZE.y - 0.08, SIZE.z + 0.02), 0.01), Vector3(x * 0.36, SIZE.y * 0.5 - 0.02, 0), strap])
	parts.append([Kit.bbox(Vector3(SIZE.x - 0.1, 0.05, SIZE.z - 0.1), 0.01), Vector3(0, 0.05, 0), wood])
	_merge(parts, self)
	_lid = Node3D.new()
	_lid.position = Vector3(0, SIZE.y - 0.1, -SIZE.z * 0.5)
	add_child(_lid)
	var top: Array = []
	for i in 4:
		top.append([Kit.bbox(Vector3(SIZE.x, 0.05, SIZE.z / 4.0 - 0.012), 0.01), Vector3(0, 0.03, SIZE.z / 4.0 * (i + 0.5)), green])
	for x: float in [-1.0, 1.0]:
		top.append([Kit.bbox(Vector3(0.1, 0.04, SIZE.z), 0.01), Vector3(x * 0.5, 0.07, SIZE.z * 0.5), wood])
		top.append([Kit.bbox(Vector3(0.07, 0.012, SIZE.z + 0.02), 0.0), Vector3(x * 0.36, 0.062, SIZE.z * 0.5), strap])
	# aspa blanca pintada, para reconocerla desde arriba
	top.append([Kit.bbox(Vector3(0.4, 0.008, 0.11), 0.0), Vector3(0, 0.059, SIZE.z * 0.5), m["paint_white"]])
	top.append([Kit.bbox(Vector3(0.11, 0.009, 0.4), 0.0), Vector3(0, 0.059, SIZE.z * 0.5), m["paint_white"]])
	_merge(top, _lid)


## Una malla por material.
static func _merge(parts: Array, to: Node3D) -> void:
	var by := {}
	for p: Array in parts:
		if not by.has(p[2]):
			by[p[2]] = SurfaceTool.new()
			(by[p[2]] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		(by[p[2]] as SurfaceTool).append_from(p[0], 0, Transform3D(Basis(), p[1]))
	for mat: Material in by:
		var mi := MeshInstance3D.new()
		mi.mesh = (by[mat] as SurfaceTool).commit()
		mi.material_override = mat
		mi.visibility_range_end = 120.0
		to.add_child(mi)


func _make_chute() -> void:
	if _canopy == null:
		_build_chute()
	_chute = Node3D.new()
	_chute.position.y = SIZE.y
	add_child(_chute)
	var c := MeshInstance3D.new()
	c.mesh = _canopy
	c.material_override = _cloth
	_chute.add_child(c)
	var l := MeshInstance3D.new()
	l.mesh = _lines
	l.material_override = _rope
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chute.add_child(l)


## Campana de 12 gajos que se abomban entre costura y costura, con un agujero arriba, y sus cuerdas.
static func _build_chute() -> void:
	_cloth = StandardMaterial3D.new()
	_cloth.vertex_color_use_as_albedo = true
	_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cloth.roughness = 0.95
	_rope = StandardMaterial3D.new()
	_rope.albedo_color = Color(0.2, 0.2, 0.17)
	_rope.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gores := 12
	var across := 4
	var rings := 6
	var point := func(a: int, r: int) -> Vector3:
		var u := float(a) / (gores * across) * TAU
		var v := lerpf(0.1, 1.0, float(r) / rings)
		var puff := absf(sin(u * gores * 0.5))
		var rad := 2.3 * sin(v * PI * 0.52) * (1.0 + 0.07 * puff * v)
		return Vector3(cos(u) * rad, 3.1 + 1.5 * cos(v * PI * 0.52) + 0.12 * puff * v * (1.0 if r < rings else 0.0), sin(u) * rad)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in gores * across:
		st.set_color(Color(0.30, 0.34, 0.20) if (a / across) % 2 == 0 else Color(0.62, 0.60, 0.48))
		for r in rings:
			var q := [point.call(a, r), point.call(a + 1, r), point.call(a + 1, r + 1), point.call(a, r + 1)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[i])
	st.generate_normals()
	_canopy = st.commit()
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_LINES)
	for g in gores:
		ls.add_vertex(point.call(g * across, rings))
		ls.add_vertex(Vector3(cos(TAU * g / gores) * 0.35, 0.0, sin(TAU * g / gores) * 0.25))
	_lines = ls.commit()


func _physics_process(delta: float) -> void:
	_t += delta
	if not on_ground:
		position.y = maxf(position.y - SupplyConfig.FALL * delta, ground.y)
		_chute.rotation = Vector3(sin(_t * 1.1) * 0.07, 0, cos(_t * 0.9) * 0.07)
		if position.y <= ground.y:
			_land()
		return
	if taken:
		return
	if _shape.disabled and not _someone_on_top():
		_shape.disabled = false
	left -= delta
	if _flare:
		_flare.light_energy = 1.3 + 0.5 * sin(_t * 13.0) * sin(_t * 7.3)
	if left <= 0.0:
		remove_from_group("refuge_interact")
		taken = true
		lost.emit(self)
		_leave(0.0)


## Si te cae al lado no te encierra ni te empuja: se vuelve sólida cuando te apartas.
func _someone_on_top() -> bool:
	for g: String in ["player", "zombies"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			if n.global_position.distance_to(global_position) < 1.35:
				return true
	return false


func _land() -> void:
	on_ground = true
	position = ground
	add_to_group("refuge_interact")
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	Sfx.play("puerta_rota", 0.7, 5.0 - far * 0.28)
	Sfx.play("big_boom", 0.8, 1.0 - far * 0.28)
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.3, 0), Color(0.42, 0.36, 0.27), 22, 6.0)
	var tw := _chute.create_tween().set_parallel()
	tw.tween_property(_chute, "position", Vector3(1.6, 0.1, 0.6), 1.5).set_ease(Tween.EASE_IN)
	tw.tween_property(_chute, "rotation", Vector3(0.2, 0.0, -1.2), 1.5)
	tw.tween_property(_chute, "scale", Vector3(0.9, 0.22, 0.9), 1.5).set_ease(Tween.EASE_IN)
	tw.chain().tween_interval(1.5)
	tw.chain().tween_property(_chute, "scale", Vector3(0.01, 0.01, 0.01), 0.7)
	tw.chain().tween_callback(_chute.queue_free)
	_make_smoke()
	landed.emit(self)


func _make_smoke() -> void:
	if _puff == null:
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.5)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 48
		tex.height = 48
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		m.albedo_texture = tex
		q.material = m
		_puff = q
	_smoke = CPUParticles3D.new()
	_smoke.mesh = _puff
	_smoke.amount = maxi(6, int(16 * Settings.effects_factor()))
	_smoke.lifetime = 4.5
	_smoke.direction = Vector3(0.15, 1, 0)
	_smoke.spread = 9.0
	_smoke.gravity = Vector3(0.25, 0.3, 0)
	_smoke.initial_velocity_min = 1.4
	_smoke.initial_velocity_max = 2.1
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.7))
	grow.max_value = 2.0
	_smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.95, 0.30, 0.12, 0.55), Color(0.80, 0.22, 0.12, 0.30), Color(0.5, 0.2, 0.15, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_smoke.color_ramp = fade
	_smoke.position = Vector3(0.45, SIZE.y, 0.2)
	add_child(_smoke)
	_flare = OmniLight3D.new()
	_flare.light_color = Color(1.0, 0.35, 0.18)
	_flare.omni_range = 8.0
	_flare.shadow_enabled = false
	_flare.distance_fade_enabled = true
	_flare.distance_fade_begin = 45.0
	_flare.distance_fade_length = 12.0
	_flare.position = Vector3(0.45, SIZE.y + 0.5, 0.2)
	add_child(_flare)


# ------------------------------------------------------------------ abrirla

func interact_point() -> Vector3:
	return global_position + Vector3(0, SIZE.y, 0)


func interact_range() -> float:
	return SupplyConfig.OPEN_RANGE


func interact_options(_player: Node3D) -> Array:
	return [] if taken or not on_ground else [{"id": "open", "text": "INTERACTUAR", "sub": "ABRIR CAJA", "direct": true}]


func interact(what: String, _player: Node3D) -> void:
	if what != "open" or taken or not on_ground:
		return
	taken = true
	remove_from_group("refuge_interact")
	Sfx.play("tablon_quita", 0.85, 0.0)
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	opened.emit(self)
	_leave(5.0)


func _leave(wait: float) -> void:
	if _smoke:
		_smoke.emitting = false
	if _flare:
		_flare.queue_free()
		_flare = null
	var tw := create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(func() -> void: _body.queue_free())
	tw.tween_property(self, "position:y", ground.y - 1.1, 1.2)
	tw.tween_callback(queue_free)


## Segundos hasta tocar el suelo (0 si ya está).
func eta() -> float:
	return maxf(position.y - ground.y, 0.0) / SupplyConfig.FALL
