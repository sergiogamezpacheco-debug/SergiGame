class_name LevelRegion
extends LevelAztec
## Base de los mapas con textura de región (Japón 2, México 3).
##   - Funde TODOS los materiales de cada zona de 32 m en una sola malla (ver RegionMats): una
##     llamada de dibujo por zona y nivel de detalle en lugar de una por material.
##   - Piezas comunes: colisiones con forma, paredes de carrera, límites del escenario, manchas
##     de suelo, grietas infernales, hierbas y hiedra.

var region := "japon"
## Altura bajo la que empieza lo subterráneo: sus mallas y luces van aparte de las de fuera (así
## la oclusión puede descartarlas) y no reciben la luz del cielo.
var deep_y := -1000.0


func add(mesh: Mesh, xf: Transform3D, mat: Material, tier := 0) -> void:
	var o := xf.origin
	if o.y >= deep_y:
		super(mesh, xf, mat, tier)
		return
	var cx := floori(o.x / CHUNK)
	var cz := floori(o.z / CHUNK)
	var key := "deep%d,%d|%d|%d" % [cx, cz, mat.get_instance_id(), tier]
	if not _buckets.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_buckets[key] = {"st": st, "mat": mat, "tier": tier, "c": Vector2(cx + 0.5, cz + 0.5) * CHUNK, "n": 0}
	(_buckets[key]["st"] as SurfaceTool).append_from(mesh, 0, xf)
	_buckets[key]["n"] += 1


## Malla en construcción de una zona (miembros con tipo: los arrays crecen sin copiarse).
class Batch:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var rows := PackedVector2Array()
	var center := Vector2.ZERO
	var tier := 0
	var deep := false


func _flush() -> void:
	var rows: Array = []
	var index := {}
	var groups := {}
	for key: String in _buckets.keys():
		var b: Dictionary = _buckets[key]
		var mat: Material = b["mat"]
		var row := RegionMats.row_of(mat)
		if row.is_empty():
			continue
		var id := str(row)
		if not index.has(id):
			if rows.size() >= RegionMats.MAX_ROWS:
				continue   # tabla llena: ese material se queda en su propia malla
			index[id] = rows.size()
			rows.append(row)
		var st: SurfaceTool = b["st"]
		st.deindex()
		var arr := st.commit_to_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var gk := "%s|%s|%d" % [key.begins_with("deep"), b["c"], b["tier"]]
		if not groups.has(gk):
			var nb := Batch.new()
			nb.center = b["c"]
			nb.tier = b["tier"]
			nb.deep = key.begins_with("deep")
			groups[gk] = nb
		var g: Batch = groups[gk]
		var uv2 := PackedVector2Array()
		uv2.resize(verts.size())
		uv2.fill(Vector2(index[id], 0))
		g.verts.append_array(verts)
		g.normals.append_array(arr[Mesh.ARRAY_NORMAL])
		g.rows.append_array(uv2)
		_buckets.erase(key)
	var common := RegionMats.table(region, rows, deep_y)
	var all_lights := fake_lights
	var lights := {false: [], true: []}
	for l: Array in all_lights:
		lights[(l[0] as Vector3).y < deep_y + 1.0].append(l)
	var tris := 0
	for gk: String in groups:
		var g: Batch = groups[gk]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.verts
		arr[Mesh.ARRAY_NORMAL] = g.normals
		arr[Mesh.ARRAY_TEX_UV2] = g.rows
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		fake_lights = lights[g.deep]
		mi.material_override = _lit_material(common, g.center)
		var tier: int = g.tier
		if tier >= 1:
			mi.visibility_range_end = range_medium if tier == 1 else range_small
			mi.visibility_range_end_margin = 5.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		tris += g.verts.size() / 3
	fake_lights = all_lights
	super()
	stats["mallas"] += groups.size()
	stats["triangulos"] += tris
	stats["materiales"] = rows.size()


# ============================================================ piezas comunes

func col_hull(xf: Transform3D, pts: PackedVector3Array) -> void:
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	cs.shape = sh
	cs.transform = xf
	_world.add_child(cs)


## Franja ámbar + colisión de pared de carrera en una cara plana. `c` = centro de la base de
## la cara, `n` = normal hacia fuera (horizontal, alineada con los ejes).
func run_face(c: Vector3, n: Vector3, length: float, h: float, base := 0.0) -> void:
	var yaw := rad_to_deg(atan2(n.x, n.z))
	for y in [1.7, 4.0]:
		if y < h - 0.6:
			add(Kit.bbox(Vector3(length * 0.96, 0.12, 0.06), 0.0), Kit.at(c + n * 0.05 + Vector3(0, base + y, 0), yaw), M["glow_amber"], 1)
	col_box(c + n * -0.1 + Vector3(0, h * 0.5, 0), Vector3(length, h, 0.26), yaw, true)


## Límite invisible del escenario (por encima de murallas y tejados).
func boundary(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	col_box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(maxf(x1 - x0, 1.0), y1 - y0, maxf(z1 - z0, 1.0)))


## Mancha irregular plana sobre el suelo (musgo, tierra, ceniza). No tiene colisión.
func patch(c: Vector3, r: float, mat_key: String, seed := 0, lift := 0.05) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6100 + seed
	var pts := []
	var n := 11
	for i in n:
		var a := TAU * i / n
		var rr := r * rng.randf_range(0.62, 1.1)
		pts.append(Vector3(cos(a) * rr, 0, sin(a) * rr))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		Kit._poly(st, [Vector3.ZERO, pts[i], pts[(i + 1) % n]], Vector3.UP)
	add(st.commit(), Kit.at(c + Vector3(0, lift, 0)), M[mat_key], 0)


## Grieta infernal en zigzag: fuego en el suelo, losas levantadas a los lados y resplandor.
func fissure(a: Vector3, b: Vector3, width := 0.9, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6300 + seed
	var d := (b - a)
	var side := Vector3(-d.z, 0, d.x).normalized()
	var n := maxi(3, int(d.length() / 2.0))
	var mid := (a + b) * 0.5
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) - mid + side * rng.randf_range(-0.8, 0.8) * sin(t * PI)
		var w := width * (0.12 + sin(t * PI)) * rng.randf_range(0.6, 1.0) * 0.5
		left.append(p - side * w)
		right.append(p + side * w)
	for k in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var grow := 0.55 if k == 0 else 0.0
		for i in n:
			Kit._poly(st, [left[i] - side * grow, left[i + 1] - side * grow, right[i + 1] + side * grow, right[i] + side * grow], Vector3.UP)
		add(st.commit(), Kit.at(mid + Vector3(0, 0.08 if k == 0 else 0.13, 0)), M["street_hot"] if k == 0 else M["lava"], 0)
	for i in range(1, n):
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var p: Vector3 = mid + (left[i] if s < 0.0 else right[i]) + side * s * 0.5
				add(LowPoly.block(Vector3(rng.randf_range(0.7, 1.3), 0.22, rng.randf_range(0.6, 1.1)), 0.08), Kit.at(p + Vector3(0, 0.14, 0), rng.randf_range(0, 360), Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14))), M["stone_dark"], 2)
	glow_light(mid + Vector3(0, 0.8, 0), Color(1.0, 0.25, 0.05), clampf(d.length() * 0.8, 6.0, 14.0), 1.8)


## Hierbas altas y matas que invaden un rectángulo (sin colisión).
func weeds(x0: float, x1: float, z0: float, z1: float, y: float, count := 14, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6500 + seed
	for i in count:
		var p := Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))
		if i % 4 == 0:
			var s := rng.randf_range(0.6, 1.2)
			add(Kit.rock(s, i % 8), Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(1.2, 0.75, 1.2)), p + Vector3(0, s * 0.25, 0)), M["green_dark"], 1)
			continue
		for k in 4:
			var a := TAU * k / 4.0 + rng.randf_range(-0.5, 0.5)
			add(LowPoly.spike(0.13, 1.1, 3, 0.35, 2), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -rng.randf_range(0.2, 0.6)), p), M["green"], 2)


## Hiedra sobre una pared: matas aplastadas que cuelgan. `n` = normal de la pared.
func ivy(p: Vector3, n: Vector3, w: float, h: float, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6700 + seed
	var yaw := atan2(n.x, n.z)
	var right := Vector3(n.z, 0, -n.x)
	for i in maxi(3, int(w * 1.1)):
		var hh := h * rng.randf_range(0.35, 1.0)
		var o := p + right * rng.randf_range(-w * 0.5, w * 0.5) + Vector3(0, h - hh * 0.5, 0)
		add(Kit.rock(1.0, i % 8), Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(rng.randf_range(0.6, 1.1), hh * 0.8, 0.22)), o + n * 0.05), M["green_dark"] if i % 2 else M["green"], 1)
