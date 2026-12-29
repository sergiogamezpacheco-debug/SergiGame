class_name GoreBodies
extends Node3D
## Gore ampliado de los zombis: lo que hace que un cuerpo herido se note y que cada arma mate a su manera. Lo crea Fx.
## Solo actúa sobre los tipos de GoreConfig.BODIES; los enemigos de la campaña siguen como estaban. No cambia daños.
##
##   - Rastro: el herido va dejando gotas; el que se arrastra sin piernas, una franja.
##   - Blindaje: donde protege saltan chispas y, al empeorar, trozos de armadura que se quedan en el suelo.
##   - Muerte: según el arma, el cuerpo sale despedido, vuela, cae de rodillas o se desploma; la cabeza puede reventar;
##     la sangre llega a la pared de detrás y debajo del cuerpo se extiende un charco.
##   - Trozos de carne, hueso y metal: dos MultiMesh con reserva fija y dos rayos por trozo, sin cuerpos físicos.

const POOLS := 10
const MATTER := ["flesh", "metal"]

static var instance: GoreBodies

var _bodies: Dictionary = {}      # id -> {z, last (última mancha), plates (veces que ha soltado blindaje), kind, dir}
var _mm: Array[MultiMesh] = []
var _chunks: Array = [[], []]     # por materia: {pos, vel, rot, spin, floor, age, size, rest}
var _next := [0, 0]
var _pools: Array[Dictionary] = []
var _pool_next := 0
var _splashes: Array = []

# Estadísticas para pruebas.
var stats := {"chunks": 0, "bursts": 0, "pools": 0, "trail": 0, "plates": 0, "walls": 0, "thrown": 0}


func _ready() -> void:
	instance = self
	_mm = [_make_layer(_lump(), 0.35, 0.0), _make_layer(_shard(), 0.5, 0.55)]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(Gore.ATLAS)
	mat.albedo_color = Color(0.34, 0.006, 0.009)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = Gore.STAGES[0]
	mat.roughness = 0.18              # recién derramada: brilla
	mat.metallic_specular = 0.6
	mat.emission_enabled = true
	mat.emission = Color(0.05, 0.0, 0.0)
	for i in POOLS:
		var mi := MeshInstance3D.new()
		mi.material_override = mat
		mi.top_level = true
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_pools.append({"mi": mi, "age": INF, "size": 1.0, "body": null, "xf": Transform3D.IDENTITY})


# ------------------------------------------------------------------ construcción

func _make_layer(mesh: ArrayMesh, rough: float, metal: float) -> MultiMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = GoreConfig.MAX_CHUNKS[2]
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


## Jirón de carne: bola deformada, con picos y hundidos (80 triángulos como mucho).
func _lump() -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 7
	s.rings = 4
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var k := 0.72 + 0.34 * sin(p.x * 9.0 + 1.3) * cos(p.z * 7.0) + 0.24 * sin(p.y * 11.0 + p.x * 4.0)
		v[i] = p * k * Vector3(1.0, 0.62, 1.35)
	return _smooth(v, a[Mesh.ARRAY_INDEX])


## Esquirla de blindaje: placa curva con el borde roto.
func _shard() -> ArrayMesh:
	var rim := [Vector2(-0.5, -0.2), Vector2(-0.18, -0.46), Vector2(0.12, -0.3), Vector2(0.5, -0.38), Vector2(0.36, 0.08), Vector2(0.48, 0.4), Vector2(0.0, 0.32), Vector2(-0.34, 0.5)]
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for side: float in [0.035, -0.035]:
		v.append(Vector3(0, 0.12 + side, 0))
		for p: Vector2 in rim:
			v.append(Vector3(p.x, 0.12 - p.length_squared() * 0.4 + side, p.y))
	var n := rim.size()
	for i in n:
		var j := (i + 1) % n
		idx.append_array([0, 1 + i, 1 + j, n + 1, n + 2 + j, n + 2 + i])
		idx.append_array([1 + i, n + 2 + i, 1 + j, 1 + j, n + 2 + i, n + 2 + j])
	return _smooth(v, idx)


func _smooth(v: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_color(Color.WHITE)
		st.add_vertex(v[i])
	st.generate_normals()
	return st.commit()


func _level() -> int:
	return clampi(int(Settings.get_value("effects_level")), 0, 2)


# ------------------------------------------------------------------ impactos

## El último golpe le ha dado en una zona que protege su blindaje.
static func on_armor(e: Enemy) -> bool:
	return e is Zombie and (e as Zombie).def.has("armor") and e.armor_multiplier < 1.0


func _record(z: Zombie) -> Dictionary:
	var id := z.get_instance_id()
	if not _bodies.has(id):
		_bodies[id] = {"z": z, "last": z.global_position, "plates": 0, "kind": "bala", "dir": Vector3.DOWN}
	return _bodies[id]


## Impacto con daño, justo después de la sangre y antes de los desmembramientos.
func hit(e: Enemy, at: Vector3, into: Vector3, fx: String, res: Dictionary) -> void:
	if not e is Zombie or not GoreConfig.BODIES.has((e as Zombie).type):
		return
	var z := e as Zombie
	var r := _record(z)
	var kind := GoreConfig.kind_of(fx)
	r["kind"] = kind
	r["dir"] = into
	var body: Dictionary = GoreConfig.BODIES[z.type]
	if body.has("armor"):
		_shed(z, r, body, at, into)
	var d: Dictionary = GoreConfig.DEATHS[kind]
	if res.get("killed", false):
		_death(z, d, kind, into, at)
	elif kind != "bala" and not on_armor(e) and randf() < 0.3:
		_wall(at, into, float(d["wall"]) * 0.6)


## Cada cuarto de vida perdido, el blindaje se rompe un poco más.
func _shed(z: Zombie, r: Dictionary, body: Dictionary, at: Vector3, into: Vector3) -> void:
	var due := clampi(floori((1.0 - z.health / z.max_health) * 4.0), 0, 3)
	if int(r["plates"]) >= due:
		return
	r["plates"] = due
	stats["plates"] += 1
	Sfx.play("sever_metal", randf_range(0.8, 1.0), -6.0)
	if Gore.instance:
		Gore.instance.flash("spark", Gore.BOLTS, at, -into, 1.0, 0.12)
		Gore.instance._sparks(at, -into, roundi(12 * Settings.effects_factor()), 8.0)
	for i in _count(int(body["armor"])):
		chunk("metal", at, Gore.instance._cone(-into + Vector3.UP * 0.6, 0.7) * randf_range(2.0, 5.0), randf_range(0.12, 0.26), (body["tint"] as Color).lightened(randf_range(-0.05, 0.12)))


func _count(n: int) -> int:
	return maxi(1, roundi(n * Settings.effects_factor()))


func _death(z: Zombie, d: Dictionary, kind: String, into: Vector3, at: Vector3) -> void:
	var push := into.slide(Vector3.UP).normalized() * float(d["throw"]) + Vector3.UP * float(d["lift"])
	if z.heavy:
		push *= GoreConfig.HEAVY_THROW
	if push.length() > 1.0:
		stats["thrown"] += 1
	z.react(kind, push)
	if float(d["wall"]) <= 0.0:
		return                        # quemado o envenenado: ni charco ni pared
	_wall(at, into, float(d["wall"]))
	var p := _pools[_pool_next]
	_pool_next = (_pool_next + 1) % POOLS
	(p["mi"] as MeshInstance3D).visible = false
	p["age"] = -GoreConfig.POOL_DELAY
	p["body"] = z
	p["size"] = GoreConfig.POOL_SIZE * float(GoreConfig.BODIES[z.type]["blood"]) * randf_range(0.85, 1.15) * clampf(GoreConfig.blood(), 0.5, 1.25)


## La sangre que sale por detrás llega a la pared, si hay una cerca. Se pone en el fotograma siguiente: en el del impacto
## las salpicaduras ya han gastado el cupo de manchas.
func _wall(at: Vector3, into: Vector3, size: float) -> void:
	if _splashes.size() < 6:
		_splashes.append([at, into, size])


func _splash(at: Vector3, into: Vector3, size: float) -> void:
	var g := Gore.instance
	var hit := g._ray(at, at + (into.slide(Vector3.UP) + Vector3.UP * randf_range(-0.15, 0.1)).normalized() * 4.5)
	if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.35:
		return
	stats["walls"] += 1
	g.stain("blood", hit, size * clampf(GoreConfig.blood(), 0.5, 1.25), into, minf(at.distance_to(hit["position"]) / 14.0, 0.3))


# ------------------------------------------------------------------ desmembramientos

## Lo llama Dismember al separar una parte. Devuelve true si no debe quedar pieza: la cabeza ha reventado.
func severed(e: Enemy, limb: String, at: Vector3, out: Vector3) -> bool:
	if not e is Zombie or not GoreConfig.BODIES.has((e as Zombie).type):
		return false
	var kind: String = _record(e)["kind"]
	var d: Dictionary = GoreConfig.DEATHS[kind]
	var bursts := limb == "head" and randf() < float(d["burst"])
	var n := _count(int(d["chunks"])) if bursts else _count(ceili(int(d["chunks"]) * 0.4))
	if bursts:
		stats["bursts"] += 1
		Sfx.play("sever_flesh", randf_range(0.65, 0.8), -1.0)
		if Gore.instance:
			Gore.instance.flash("blood", Gore.SPLATS, at, Vector3.UP, 1.9, 0.24)
	for i in n:
		var bone := i % 3 == 2
		var v := Gore.instance._cone(out + Vector3.UP * 0.5, 0.75) * randf_range(2.0, 6.0)
		chunk("flesh", at, v, randf_range(0.06, 0.1) if bone else randf_range(0.08, 0.17), GoreConfig.BONE if bone else GoreConfig.FLESH.lightened(randf_range(0.0, 0.12)))
	return bursts


## Suelta un trozo. Con dos rayos se sabe hasta dónde puede llegar y en qué suelo caerá: luego ya no usa física.
func chunk(matter: String, at: Vector3, vel: Vector3, size: float, col: Color) -> void:
	var g := Gore.instance
	var l := MATTER.find(matter)
	var flat := vel.slide(Vector3.UP)
	var ahead := g._ray(at, at + flat * 0.9)
	if not ahead.is_empty():
		var room := maxf(at.distance_to(ahead["position"]) - 0.15, 0.0)
		vel = flat.limit_length(room / 0.9) + Vector3.UP * vel.y
		flat = vel.slide(Vector3.UP)
	var down := g._ray(at + flat * 0.6, at + flat * 0.6 + Vector3.DOWN * 12.0)
	if down.is_empty():
		return
	stats["chunks"] += 1
	var c := {"pos": at, "vel": vel, "rot": Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), "axis": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(),
		"spin": randf_range(6.0, 16.0), "floor": float(down["position"].y) + size * 0.22 + 0.02, "age": 0.0, "size": size, "col": col, "rest": false, "t": 0.0}
	var list: Array = _chunks[l]
	if list.size() >= int(GoreConfig.MAX_CHUNKS[_level()]):
		list.pop_front()
	list.append(c)
	_dirty[l] = true


var _dirty := [false, false]


# ------------------------------------------------------------------ bucle

func _physics_process(_delta: float) -> void:
	var g := Gore.instance
	var cam := get_viewport().get_camera_3d()
	if g == null or cam == null:
		return
	if not _splashes.is_empty():
		_splash.callv(_splashes.pop_front())
	for id: int in _bodies.keys():
		var r: Dictionary = _bodies[id]
		if not is_instance_valid(r["z"]):
			_bodies.erase(id)
			continue
		var z: Zombie = r["z"]
		if not z.alive or z.health > z.max_health * GoreConfig.STATE_2 and z.lost_limbs.is_empty():
			continue
		var gone := (r["last"] as Vector3).distance_to(z.global_position)
		if gone < (GoreConfig.DRAG_STEP if z.crawling else GoreConfig.TRAIL_STEP):
			continue
		var way := z.global_position - (r["last"] as Vector3)
		r["last"] = z.global_position
		if z.global_position.distance_to(cam.global_position) > Wounds.FAR:
			continue
		var low := z.health <= z.max_health * GoreConfig.STATE_3
		var size: float = GoreConfig.DRAG_SIZE if z.crawling else float(GoreConfig.TRAIL_SIZE[1 if low else 0])
		stats["trail"] += 1
		g.fling("blood", z.global_position + Vector3(randf_range(-0.15, 0.15), 0.5, randf_range(-0.15, 0.15)), Vector3.DOWN + way.limit_length(0.1),
			size * float(GoreConfig.BODIES[z.type]["blood"]) * randf_range(0.8, 1.2) * GoreConfig.blood(), 2.0)


func _process(delta: float) -> void:
	for l in 2:
		_step_chunks(l, delta)
	var keep := Gore.stain_life * 1.4 * GoreConfig.remains()
	for p in _pools:
		if p["age"] == INF:
			continue
		var was: float = p["age"]
		p["age"] = was + delta
		if was < 0.0 and p["age"] >= 0.0:
			_lay(p)
		if p["age"] < 0.0 or p["age"] == INF:
			continue
		var k := clampf(float(p["age"]) / GoreConfig.POOL_TIME, 0.0, 1.0)
		var s := float(p["size"]) * lerpf(0.25, 1.0, 1.0 - (1.0 - k) * (1.0 - k)) * clampf((keep + 2.0 - float(p["age"])) / 2.0, 0.0, 1.0)
		var mi: MeshInstance3D = p["mi"]
		if s <= 0.01:
			mi.visible = false
			p["age"] = INF
			continue
		if k < 1.0 or p["age"] > keep:
			var xf: Transform3D = p["xf"]
			mi.global_transform = Transform3D(xf.basis.scaled_local(Vector3(s, s, s)), xf.origin)
		mi.visible = true


## Pone el charco donde ha quedado el torso. En el aire o al borde de algo no hay charco grande.
func _lay(p: Dictionary) -> void:
	var z: Variant = p["body"]
	p["body"] = null
	if not is_instance_valid(z):
		p["age"] = INF
		return
	var g := Gore.instance
	var body: Dictionary = (z as Zombie).body_zone
	var at: Vector3 = (body["node"] as Node3D).global_position if not body.is_empty() else (z as Zombie).global_position
	at.y = (z as Zombie).global_position.y + 0.5
	var hit := g._ray(at, at + Vector3.DOWN * 3.0)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.8 or not hit["collider"] is StaticBody3D or hit["collider"] is AnimatableBody3D:
		p["age"] = INF
		return
	var pos: Vector3 = hit["position"]
	for a in 4:
		var c := pos + Vector3.RIGHT.rotated(Vector3.UP, a * PI * 0.5 + 0.4) * float(p["size"]) * 0.4
		var under := g._ray(c + Vector3.UP * 0.2, c + Vector3.DOWN * 0.15)
		if under.is_empty():
			p["size"] = float(p["size"]) * 0.7
	stats["pools"] += 1
	var n: Vector3 = hit["normal"]
	var x := n.cross(Vector3.RIGHT).normalized().rotated(n, randf() * TAU)
	p["xf"] = Transform3D(Basis(x, n.cross(x), n), pos + n * (Gore.LIFT + 0.035 + 0.0006 * _pool_next))
	(p["mi"] as MeshInstance3D).mesh = g._quads[Gore.SPLATS.pick_random()]


func _step_chunks(l: int, delta: float) -> void:
	var list: Array = _chunks[l]
	var mm := _mm[l]
	var keep := GoreConfig.CHUNK_LIFE * GoreConfig.remains()
	var i := 0
	while i < list.size():
		var c: Dictionary = list[i]
		c["age"] += delta
		if c["age"] > keep + 1.0:
			list.remove_at(i)
			_dirty[l] = true
			continue
		if not c["rest"]:
			_dirty[l] = true
			c["vel"] += Vector3.DOWN * Gore.GRAVITY * delta
			# Pasado el recorrido que se comprobó con los rayos, ya solo cae.
			c["t"] += delta
			if c["t"] > 0.85:
				c["vel"].x = 0.0
				c["vel"].z = 0.0
			c["pos"] += c["vel"] * delta
			c["rot"] = Basis(c["axis"], float(c["spin"]) * delta) * (c["rot"] as Basis)
			if c["pos"].y <= c["floor"] and c["vel"].y < 0.0:
				c["pos"].y = c["floor"]
				if c["vel"].y < -4.0 and l == 1:
					c["vel"] = c["vel"] * Vector3(0.4, -0.3, 0.4)      # el metal rebota una vez
				else:
					c["rest"] = true
					c["rot"] = Basis(Vector3.UP, randf() * TAU)
					if l == 0 and Gore.instance and randf() < 0.4:
						Gore.instance.fling("blood", c["pos"] + Vector3.UP * 0.1, Vector3.DOWN, float(c["size"]) * 3.0, 0.6)
		elif c["age"] > keep:
			_dirty[l] = true
		i += 1
	if not _dirty[l]:
		return
	_dirty[l] = false
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for j in list.size():
		var c: Dictionary = list[j]
		var s := float(c["size"]) * clampf(keep + 1.0 - float(c["age"]), 0.01, 1.0)
		mm.set_instance_transform(j, Transform3D((c["rot"] as Basis).orthonormalized().scaled_local(Vector3.ONE * s), c["pos"]))
		mm.set_instance_color(j, c["col"])
		lo = lo.min(c["pos"])
		hi = hi.max(c["pos"])
	mm.visible_instance_count = list.size()
	if not list.is_empty():
		mm.custom_aabb = AABB(lo - Vector3.ONE * 0.5, hi - lo + Vector3.ONE)


func active_chunks() -> int:
	return _chunks[0].size() + _chunks[1].size()


func active_pools() -> int:
	return _pools.filter(func(p: Dictionary) -> bool: return p["age"] != INF).size()


func clear() -> void:
	for l in 2:
		_chunks[l].clear()
		_mm[l].visible_instance_count = 0
	for p in _pools:
		p["age"] = INF
		(p["mi"] as MeshInstance3D).visible = false
	_bodies.clear()
	_splashes.clear()
