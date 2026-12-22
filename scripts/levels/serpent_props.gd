class_name LevelSerpent
extends LevelRegion
## Piezas del complejo de la serpiente (México 3): gran pirámide hueca con pozo, cámaras y
## túneles con puertas, serpientes colosales de cuerpo enroscado, columnas y altares tallados,
## juego de pelota y canales de veneno. Todos los materiales usan la textura compartida
## "mexico" (RegionMats).

const VENOM := Color(0.12, 1.0, 0.18)
const BLOOD := Color(1.0, 0.16, 0.06)
const TIER_H := 3.2
const INSET := 5.0


func serpent_palette() -> void:
	aztec_palette()
	region = "mexico"
	range_medium = 150.0
	range_small = 70.0
	var X := "mexico"
	var green := Color(0.06, 1.0, 0.2)
	M["aztec"] = RegionMats.make(X, 0, 3.2, {})
	M["aztec_dark"] = RegionMats.make(X, 0, 3.2, {"tint": Color(0.62, 0.62, 0.68)})
	M["aztec_hot"] = RegionMats.make(X, 0, 3.2, {"tint": Color(0.7, 0.6, 0.6), "glow": 1.8})
	M["greca"] = RegionMats.make(X, 1, 1.6, {})
	M["greca_jade"] = RegionMats.make(X, 1, 1.6, {"tint": Color(0.8, 0.85, 0.85), "glow": 1.9, "glow_color": green})
	M["greca_hot"] = RegionMats.make(X, 1, 1.6, {"tint": Color(0.85, 0.75, 0.75), "glow": 2.0})
	M["greca_big"] = RegionMats.make(X, 1, 4.8, {"glow": 1.2, "glow_color": green})
	M["plaza"] = RegionMats.make(X, 2, 4.6, {"blend": 1.0})
	M["plaza_deep"] = RegionMats.make(X, 2, 4.6, {"blend": 1.0, "tint": Color(0.72, 0.78, 0.82)})
	M["plaza_jade"] = RegionMats.make(X, 2, 4.6, {"tint": Color(0.6, 0.66, 0.66), "glow": 2.2, "glow_color": green})
	M["basalt"] = RegionMats.make(X, 3, 3.6, {"blend": 1.0, "tint": Color(1.5, 1.45, 1.45), "rough": 0.7})
	M["basalt_jade"] = RegionMats.make(X, 3, 3.6, {"tint": Color(1.3, 1.35, 1.35), "glow": 2.4, "glow_color": green})
	M["basalt_hot"] = RegionMats.make(X, 3, 3.6, {"tint": Color(1.4, 1.2, 1.2), "glow": 2.4})
	M["street_hot"] = M["basalt_hot"]
	M["glyph"] = RegionMats.make(X, 4, 3.2, {})
	M["glyph_big"] = RegionMats.make(X, 4, 6.4, {"glow": 0.9, "glow_color": green})
	M["scales"] = RegionMats.make(X, 5, 3.0, {"rough": 0.55})
	M["scales_big"] = RegionMats.make(X, 5, 5.5, {"rough": 0.55, "glow": 1.0, "glow_color": green})
	M["jade"] = RegionMats.make(X, 5, 1.6, {"rough": 0.4, "tint": Color(0.7, 1.5, 1.2)})
	M["turquoise"] = RegionMats.make(X, 1, 1.6, {"tint": Color(0.3, 1.0, 1.35)})
	M["rock"] = RegionMats.make(X, 6, 7.0, {"blend": 1.0, "tint": Color(1.25, 1.15, 1.05)})
	M["rock_jade"] = RegionMats.make(X, 6, 7.0, {"tint": Color(1.1, 1.15, 1.1), "glow": 2.0, "glow_color": green})
	M["stucco"] = RegionMats.make(X, 7, 3.2, {})
	M["aztec_carved"] = M["stucco"]
	M["stone"] = M["aztec"]
	M["stone_dark"] = M["basalt"]
	M["ishigaki"] = M["basalt"]
	M["lacquer_black"] = M["basalt"]
	M["obsidian"] = RegionMats.make(X, 3, 2.4, {"tint": Color(0.8, 0.8, 0.9), "rough": 0.25, "glow": 1.6})
	M["dark"] = RegionMats.make(X, 3, 3.0, {"tint": Color(0.25, 0.25, 0.28)})
	M["rubber"] = M["dark"]
	M["plaster"] = RegionMats.make(X, 6, 3.0, {"tint": Color(4.2, 3.9, 3.2)})
	M["gold"] = RegionMats.make(X, 1, 1.6, {"tint": Color(1.7, 1.15, 0.35), "rough": 0.35, "metal": 0.5})
	M["earth"] = RegionMats.make(X, 6, 3.0, {"blend": 1.0, "tint": Color(2.2, 1.4, 0.8)})
	M["moss"] = RegionMats.make(X, 6, 2.6, {"blend": 1.0, "tint": Color(1.2, 1.55, 0.6)})
	M["green"] = RegionMats.make(X, 6, 1.4, {"tint": Color(1.1, 1.9, 0.6)})
	M["green_dark"] = RegionMats.make(X, 6, 1.8, {"tint": Color(0.6, 1.15, 0.45)})
	M["jungle"] = RegionMats.make(X, 6, 2.6, {"tint": Color(0.85, 1.6, 0.5)})
	M["jungle_dark"] = RegionMats.make(X, 6, 2.6, {"tint": Color(0.5, 0.95, 0.42)})
	M["bark"] = RegionMats.make(X, 6, 1.6, {"tint": Color(1.7, 1.15, 0.7)})
	M["dead_wood"] = M["bark"]
	M["venom"] = Mats.lava(Color(0.1, 0.75, 0.16), Color(0.65, 1.0, 0.35), 0.55, Vector2(0.4, 0.2))


# ============================================================ pirámide hueca

static func _quad_mesh(pts: Array, n: Vector3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Kit._poly(st, pts, n)
	return st.commit()


## Cara de la pirámide partida en tramos (cada tramo cae en su zona del mapa). `cut`: hueco en
## la coordenada tangente [desde, hasta].
func _face(c: Vector3, n: Vector3, w0: float, w1: float, y0: float, y1: float, mat: Material, cut: Array = []) -> void:
	var t := Vector3(-n.z, 0, n.x)
	var spans: Array = [[-1.0, 1.0]] if cut.is_empty() else []
	var parts := 3
	if cut.is_empty():
		spans = []
		for i in parts:
			spans.append([-1.0 + 2.0 * i / parts, -1.0 + 2.0 * (i + 1) / parts])
	else:
		spans = [[-1.0, float(cut[0]) / w0], [float(cut[1]) / w0, 1.0]]
	for s: Array in spans:
		# en los huecos el borde es vertical: misma coordenada arriba y abajo
		var a0 := float(s[0]) * w0
		var b0 := float(s[1]) * w0
		var a1 := float(s[0]) * w1 if cut.is_empty() or s[0] == -1.0 else a0
		var b1 := float(s[1]) * w1 if cut.is_empty() or s[1] == 1.0 else b0
		var pts := [c + n * w0 + t * a0 + Vector3(0, y0, 0), c + n * w0 + t * b0 + Vector3(0, y0, 0),
			c + n * w1 + t * b1 + Vector3(0, y1, 0), c + n * w1 + t * a1 + Vector3(0, y1, 0)]
		var o: Vector3 = (pts[0] + pts[2]) * 0.5
		for i in 4:
			pts[i] -= o
		var nn := n if absf(y1 - y0) > 0.01 else Vector3.UP
		add(_quad_mesh(pts, nn), Transform3D(Basis(), o), mat, 0)


## Gran pirámide con un pozo cuadrado de medio lado `hole` en el centro (0 = maciza). La
## escalinata sube por el oeste. `door_x`: [desde, hasta] del túnel de la cara norte (respecto
## al centro), que atraviesa los dos primeros cuerpos. Devuelve la altura de la cima.
func great_pyramid(c: Vector3, base: float, tiers: int, hole: float, stair_w: float, door_x: Array = []) -> float:
	var sides := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
	for i in tiers:
		var w := base * 0.5 - INSET * i
		var y := TIER_H * i
		var last := i == tiers - 1
		for n: Vector3 in sides:
			# (la tangente de la cara norte es +x)
			var cut: Array = door_x if (n.z < -0.5 and i < 2) else []
			_face(c, n, w, w - 0.5, y, y + 2.4, M["aztec"] if i % 2 == 0 else M["stucco"], cut)
			_face(c, n, w - 0.35, w - 0.35, y + 2.4, y + TIER_H, M["greca_jade"] if i % 2 == 0 else M["greca_hot"], cut)
			var inner := hole if last else w - INSET - 0.1
			var tcut: Array = door_x if (n.z < -0.5 and i == 0) else []
			_face(c, n, w - 0.35, inner, y + TIER_H, y + TIER_H, M["plaza"], tcut)
		# colisión: cuatro bloques alrededor del pozo
		var cw := w - 0.35
		var cy := c.y + y + TIER_H * 0.5
		var d := cw - hole
		for s: float in [-1.0, 1.0]:
			col_box(Vector3(c.x + s * (hole + d * 0.5), cy, c.z), Vector3(d, TIER_H, cw * 2.0))
		col_box(Vector3(c.x, cy, c.z + hole + d * 0.5), Vector3(hole * 2.0, TIER_H, d))
		if door_x.is_empty() or i >= 2:
			col_box(Vector3(c.x, cy, c.z - hole - d * 0.5), Vector3(hole * 2.0, TIER_H, d))
		else:
			var l0 := float(door_x[0]) + hole
			var l1 := hole - float(door_x[1])
			col_box(Vector3(c.x - hole + l0 * 0.5, cy, c.z - hole - d * 0.5), Vector3(l0, TIER_H, d))
			col_box(Vector3(c.x + hole - l1 * 0.5, cy, c.z - hole - d * 0.5), Vector3(l1, TIER_H, d))
	var H := TIER_H * tiers
	stone_steps(Vector3(c.x - base * 0.5 - INSET, c.y, c.z), H, stair_w, -90.0, "aztec")
	return c.y + H


# ============================================================ cámaras y túneles

## Muro recto (alineado con los ejes) con huecos. openings: [[centro, ancho, alto, elevación], ...]
## con el centro en coordenada del mundo a lo largo del muro.
func wall_run(along_x: bool, fixed: float, p0: float, p1: float, y0: float, h: float, openings: Array, mat_key: String, t := 1.0, band := "greca_jade") -> void:
	var ops := openings.duplicate()
	ops.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var pieces: Array = []   # [desde, hasta, ybase, alto]
	var cur := p0
	for o: Array in ops:
		var a: float = float(o[0]) - float(o[1]) * 0.5
		var b: float = float(o[0]) + float(o[1]) * 0.5
		var oh: float = o[2]
		var oy: float = o[3] if o.size() > 3 else 0.0
		pieces.append([cur, a, 0.0, h])
		pieces.append([a, b, oy + oh, h - oy - oh])
		pieces.append([a, b, 0.0, oy])
		cur = b
		# jambas y dintel tallados
		for e: float in [a, b]:
			var jc := Vector3(e, y0 + oy + oh * 0.5, fixed) if along_x else Vector3(fixed, y0 + oy + oh * 0.5, e)
			add(Kit.bbox(Vector3(0.7, oh, t + 0.5) if along_x else Vector3(t + 0.5, oh, 0.7), 0.06), Kit.at(jc), M["basalt"], 0)
		var lc := Vector3((a + b) * 0.5, y0 + oy + oh + 0.35, fixed) if along_x else Vector3(fixed, y0 + oy + oh + 0.35, (a + b) * 0.5)
		var lw: float = float(o[1]) + 1.6
		add(Kit.bbox(Vector3(lw, 0.8, t + 0.6) if along_x else Vector3(t + 0.6, 0.8, lw), 0.06), Kit.at(lc), M["greca_hot"], 0)
	pieces.append([cur, p1, 0.0, h])
	for q: Array in pieces:
		var l: float = q[1] - q[0]
		var ph: float = q[3]
		if l < 0.05 or ph < 0.05:
			continue
		var m: float = (q[0] + q[1]) * 0.5
		var cy: float = y0 + float(q[2]) + ph * 0.5
		var c := Vector3(m, cy, fixed) if along_x else Vector3(fixed, cy, m)
		var size := Vector3(l, ph, t) if along_x else Vector3(t, ph, l)
		_tiled_box(c, size, M[mat_key], 0, 26.0)
		col_box(c, size)
		if q[2] == 0.0 and ph > 3.0 and band != "":
			# zócalo de basalto y friso de grecas a la altura de los ojos
			var zc := Vector3(c.x, y0 + 0.4, c.z)
			add(Kit.bbox(Vector3(l, 0.8, t + 0.25) if along_x else Vector3(t + 0.25, 0.8, l), 0.0), Kit.at(zc), M["basalt"], 1)
			var by := snappedf(y0 + 3.6, 0.8) + 0.4
			add(Kit.bbox(Vector3(l, 0.8, t + 0.16) if along_x else Vector3(t + 0.16, 0.8, l), 0.0), Kit.at(Vector3(c.x, by, c.z)), M[band], 1)


## Cámara subterránea o interior: suelo, techo y muros con puertas. doors: {"n": [[x, ancho, alto,
## elevación]], "e": [[z, ...]], ...}. opts: skip (lados sin muro), floor, wall, roof, band, light.
func chamber(x0: float, x1: float, z0: float, z1: float, y0: float, h: float, doors := {}, opts := {}) -> void:
	var skip: Array = opts.get("skip", [])
	var wm: String = opts.get("wall", "aztec")
	var band: String = opts.get("band", "greca_jade")
	if opts.get("floor", "plaza_deep") != "":
		floor_slab(x0, x1, z0, z1, y0, 1.0, opts.get("floor", "plaza_deep"))
	if opts.get("roof", "aztec_dark") != "":
		floor_slab(x0, x1, z0, z1, y0 + h + 1.0, 1.0, opts.get("roof", "aztec_dark"))
	if not "n" in skip:
		wall_run(true, z0, x0 - 0.5, x1 + 0.5, y0, h, doors.get("n", []), wm, 1.0, band)
	if not "s" in skip:
		wall_run(true, z1, x0 - 0.5, x1 + 0.5, y0, h, doors.get("s", []), wm, 1.0, band)
	if not "w" in skip:
		wall_run(false, x0, z0 - 0.49, z1 + 0.49, y0, h, doors.get("w", []), wm, 1.0, band)
	if not "e" in skip:
		wall_run(false, x1, z0 - 0.49, z1 + 0.49, y0, h, doors.get("e", []), wm, 1.0, band)
	var light: Color = opts.get("light", VENOM)
	var lx := x1 - x0
	var lz := z1 - z0
	var n := maxi(1, int(maxf(lx, lz) / 14.0))
	for i in n:
		var t := (i + 0.5) / n
		glow_light(Vector3(lerpf(x0, x1, t) if lx >= lz else (x0 + x1) * 0.5, y0 + minf(h * 0.6, 5.0), lerpf(z0, z1, t) if lz > lx else (z0 + z1) * 0.5),
			light if i % 2 == 0 else light.lerp(BLOOD, 0.75), clampf(minf(lx, lz) * 1.3, 11.0, 24.0), 1.5)


## Costillas de piedra en un túnel (arcos de medio hexágono) y antorchas luminosas.
func ribs(along_x: bool, a: float, b: float, center: float, y0: float, w: float, h: float, color := VENOM) -> void:
	var n := maxi(1, int((b - a) / 5.0))
	var g := Art.glow(color, 1.6)
	for i in n:
		var p := a + (b - a) * (i + 0.5) / n
		for s: float in [-1.0, 1.0]:
			var o := s * (w * 0.5 - 0.3)
			var c := Vector3(p, y0 + h * 0.5, center + o) if along_x else Vector3(center + o, y0 + h * 0.5, p)
			add(Kit.bbox(Vector3(0.7, h, 0.6) if along_x else Vector3(0.6, h, 0.7), 0.08), Kit.at(c), M["basalt"], 0)
			var k := Vector3(p, y0 + h - 0.7, center + s * (w * 0.5 - 0.9)) if along_x else Vector3(center + s * (w * 0.5 - 0.9), y0 + h - 0.7, p)
			add(Kit.bbox(Vector3(0.6, 0.6, 1.7) if along_x else Vector3(1.7, 0.6, 0.6), 0.05), Kit.at(k, 0.0, Vector3(s * 45.0, 0, 0) if along_x else Vector3(0, 0, -s * 45.0)), M["basalt"], 1)
			var q := Vector3(p, y0 + 2.6, center + s * (w * 0.5 - 0.66)) if along_x else Vector3(center + s * (w * 0.5 - 0.66), y0 + 2.6, p)
			add(Kit.bbox(Vector3(0.3, 0.55, 0.3), 0.06), Kit.at(q), g, 1)
		add(Kit.bbox(Vector3(0.7, 0.6, w) if along_x else Vector3(w, 0.6, 0.7), 0.08), Kit.at(Vector3(p, y0 + h - 0.2, center) if along_x else Vector3(center, y0 + h - 0.2, p)), M["basalt"], 1)


# ============================================================ serpientes

## Cuerpo de serpiente: tubo facetado de 8 caras que sigue una lista de puntos. `rad` = radio en
## cada punto. La parte de abajo (vientre) queda lisa y la de arriba lleva una cresta de púas.
func serpent_body(pts: Array, rad: Array, crest := true, mat_key := "scales") -> void:
	var sides := 8
	var rings: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var right := d.cross(Vector3.UP).normalized()
		var up := right.cross(d).normalized()
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			ring.append(p + (right * cos(a) + up * sin(a)) * float(rad[i]))
		rings.append(ring)
		if crest and i % 2 == 0 and i > 0 and i < pts.size() - 1:
			var b := Basis(right, up, right.cross(up))
			add(LowPoly.spike(float(rad[i]) * 0.3, float(rad[i]) * 0.9, 4, 0.2, 2), Transform3D(b, p + up * float(rad[i]) * 0.85), M["turquoise"] if i % 4 == 0 else M["stucco"], 1)
	for i in pts.size() - 1:
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in sides:
			var k2 := (k + 1) % sides
			var q := [rings[i][k] - mid, rings[i + 1][k] - mid, rings[i + 1][k2] - mid, rings[i][k2] - mid]
			var out: Vector3 = q[0] + q[1] + q[2] + q[3]
			Kit._poly(st, [q[0], q[1], q[2]], out)
			Kit._poly(st, [q[0], q[2], q[3]], out)
		add(st.commit(), Transform3D(Basis(), mid), M[mat_key], 0)


## Cabeza colosal de serpiente emplumada. Mira hacia +z local (girada `yaw`, inclinada `pitch`).
## s = escala (1 = 4 m de largo). Mandíbula abierta, colmillos, ojos y penacho.
func colossal_head(p: Vector3, yaw := 0.0, s := 1.0, pitch := 0.0, eye := VENOM) -> void:
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0))
	var sb := b.scaled(Vector3.ONE * s)
	var fwd := Basis(Vector3.RIGHT, PI * 0.5)   # eje Y de la pieza → +z
	var at := func(v: Vector3, r := Basis()) -> Transform3D: return Transform3D(sb * r, p + b * (v * s))
	# cráneo y hocico (anillos: avance, medio ancho, medio alto, _, caída)
	add(LowPoly.loft([[-1.0, 0.95, 0.75], [0.0, 1.25, 0.95], [1.2, 1.2, 0.8, 0.0, 0.1], [2.4, 0.85, 0.5, 0.0, 0.25], [3.1, 0.5, 0.28, 0.0, 0.32]], 0.32), at.call(Vector3(0, 0.75, 0), fwd), M["scales"], 0)
	add(LowPoly.loft([[-0.6, 0.85, 0.35], [0.8, 1.0, 0.36], [2.0, 0.75, 0.26], [2.7, 0.42, 0.16]], 0.2), at.call(Vector3(0, -0.45, 0), Basis(Vector3.RIGHT, PI * 0.5 + 0.34)), M["stucco"], 0)
	add(LowPoly.block(Vector3(1.5, 0.12, 2.2), 0.04), at.call(Vector3(0, -0.08, 1.0), Basis(Vector3.RIGHT, 0.2)), M["dark"], 1)
	add(LowPoly.spike(0.2, 2.6, 4, 0.5), at.call(Vector3(0, -0.1, 1.2), Basis(Vector3.RIGHT, PI * 0.5 + 0.1)), Art.glow(eye * 0.7, 1.2), 1)
	for sx: float in [-1.0, 1.0]:
		add(LowPoly.spike(0.17, 1.15, 4, -0.2), at.call(Vector3(sx * 0.55, 0.2, 2.45), Basis(Vector3.RIGHT, PI)), M["plaster"], 0)
		add(LowPoly.spike(0.1, 0.6, 4), at.call(Vector3(sx * 0.8, 0.15, 1.5), Basis(Vector3.RIGHT, PI)), M["plaster"], 1)
		add(LowPoly.spike(0.12, 0.7, 4), at.call(Vector3(sx * 0.42, -0.95, 2.1)), M["plaster"], 1)
		add(LowPoly.block(Vector3(0.24, 0.42, 0.7), 0.1), at.call(Vector3(sx * 1.13, 1.1, 1.0)), Art.glow(eye, 2.4), 0)
		add(LowPoly.block(Vector3(0.45, 0.35, 1.3), 0.1), at.call(Vector3(sx * 1.05, 1.5, 0.9), Basis(Vector3.RIGHT, 0.15)), M["gold"], 0)
	# penacho de plumas
	for k in 9:
		var a := -1.5 + k * 0.375
		var key: String = ["turquoise", "stucco", "jade"][k % 3]
		add(LowPoly.spike(0.42, 2.6 - absf(a) * 0.5, 4, 0.7), at.call(Vector3(sin(a) * 0.9, 0.8 + cos(a) * 0.7, -0.6), Basis(Vector3.FORWARD, a) * Basis(Vector3.RIGHT, -0.5)), M[key], 0)
	col(Transform3D(b, p + b * (Vector3(0, 0.5, 0.9) * s)), Vector3(2.4, 2.2, 4.0) * s)
	glow_light(p + b * (Vector3(0, 0.6, 3.2) * s), eye, 9.0 * s, 1.4)


# ============================================================ atrezo ceremonial

## Columna monumental de piedra tallada: fuste cuadrado con glifos, bandas y capitel.
func glyph_column(p: Vector3, h := 7.0, w := 1.8, hot := false) -> void:
	add(LowPoly.loft([[0.0, w * 0.75, w * 0.75], [0.8, w * 0.72, w * 0.72], [1.0, w * 0.5, w * 0.5]], 0.1), Kit.at(p), M["basalt"], 0)
	add(LowPoly.loft([[0.8, w * 0.5, w * 0.5], [h - 0.9, w * 0.44, w * 0.44]], w * 0.12), Kit.at(p), M["glyph"], 0)
	add(LowPoly.loft([[h - 1.0, w * 0.46, w * 0.46], [h - 0.4, w * 0.78, w * 0.78], [h, w * 0.78, w * 0.78]], 0.1), Kit.at(p), M["greca_hot"] if hot else M["greca"], 0)
	col_box(p + Vector3(0, h * 0.5, 0), Vector3(w, h, w))


## Altar ceremonial escalonado de planta octogonal con cuenco de fuego verde o rojo.
func altar(c: Vector3, r := 4.0, color := VENOM) -> void:
	for i in 3:
		var rr := r - i * 1.0
		add(LowPoly.loft([[i * 0.4, rr, rr], [(i + 1) * 0.4, rr - 0.08, rr - 0.08]], rr * 0.55), Kit.at(c), M["basalt"] if i == 1 else M["plaza"], 0)
		col_cyl(c + Vector3(0, (i + 0.5) * 0.4, 0), rr * 0.98, 0.4)
	add(LowPoly.loft([[1.2, 1.1, 1.1], [1.6, 0.8, 0.8], [2.2, 0.8, 0.8], [2.6, 1.25, 1.25]], 0.4), Kit.at(c), M["greca_jade"] if color == VENOM else M["greca_hot"], 0)
	add(Kit.cyl(1.0, 1.0, 0.1, 8), Kit.at(c + Vector3(0, 2.62, 0)), Art.glow(color, 2.2), 0)
	col_cyl(c + Vector3(0, 1.9, 0), 1.1, 1.5)
	for k in 4:
		add(LowPoly.spike(0.3, 1.5 - k * 0.2, 4, 0.3), Kit.at(c + Vector3(cos(k * 1.9) * 0.4, 2.6, sin(k * 1.9) * 0.4), k * 80.0), Art.glow(color, 2.8), 1)
	embers(c + Vector3(0, 3.0, 0), Vector3(0.8, 0.2, 0.8), 10, Color(color.r * 0.8 + 0.1, color.g * 0.8, color.b * 0.6))
	glow_light(c + Vector3(0, 3.4, 0), color, 15.0, 2.0)


## Pebetero pequeño sin partículas (para poner muchos).
func ember_bowl(p: Vector3, color := VENOM, s := 1.0) -> void:
	add(LowPoly.loft([[0.0, 0.5 * s, 0.5 * s], [0.8 * s, 0.32 * s, 0.32 * s], [1.3 * s, 0.72 * s, 0.72 * s]], 0.2 * s), Kit.at(p), M["basalt"], 1)
	var g := Art.glow(color, 2.2)
	for k in 3:
		var a := k * TAU / 3.0 + p.x
		add(LowPoly.spike((0.36 - k * 0.05) * s, (1.3 - k * 0.3) * s, 4, 0.35 * s, 2), Kit.at(p + Vector3(cos(a) * 0.2, 1.2, sin(a) * 0.2) * s, k * 110.0), g, 1)
	col_cyl(p + Vector3(0, 0.7 * s, 0), 0.6 * s, 1.4 * s)
	glow_light(p + Vector3(0, 2.0 * s, 0), color, 9.0 * s, 1.5)


## Canal o poza de veneno (hace daño y te lanza fuera, igual que la lava).
func venom_pool(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, y + 0.06, (z0 + z1) * 0.5)
	var size := Vector3(x1 - x0, 0.05, z1 - z0)
	_tiled_box(c, size, M["venom"], 0, 24.0)
	hazards.append({"area": aabb(x0, x1, y - 2.0, y + 1.0, z0, z1), "dps": 60.0, "lift": 9.0})
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(size.x + 1.4, 0.4, 0.7), 0.06), Kit.at(Vector3(c.x, y + 0.2, c.z + s * (size.z * 0.5 + 0.35))), M["basalt_jade"], 0)
		add(Kit.bbox(Vector3(0.7, 0.4, size.z), 0.06), Kit.at(Vector3(c.x + s * (size.x * 0.5 + 0.35), y + 0.2, c.z)), M["basalt_jade"], 0)
		col_box(Vector3(c.x, y + 0.15, c.z + s * (size.z * 0.5 + 0.35)), Vector3(size.x + 1.4, 0.3, 0.7))
		col_box(Vector3(c.x + s * (size.x * 0.5 + 0.35), y + 0.15, c.z), Vector3(0.7, 0.3, size.z))
	var n := clampi(int(maxf(size.x, size.z) / 14.0), 1, 4)
	for i in n:
		var t := (i + 0.5) / n
		glow_light(Vector3(lerpf(x0, x1, t) if size.x > size.z else c.x, y + 1.5, lerpf(z0, z1, t) if size.z >= size.x else c.z), VENOM, 14.0, 1.8)


## Juego de pelota: dos muros paralelos a x con banqueta en talud, paso arriba y aros de piedra.
## Las caras interiores sirven para correr.
func ball_court(c: Vector3, l := 24.0, gap := 17.0, h := 6.0) -> void:
	for s: float in [-1.0, 1.0]:
		var z := c.z + s * (gap * 0.5 + 2.0)
		box(Vector3(l, h, 4.0), Kit.at(Vector3(c.x, c.y + h * 0.5, z)), M["aztec"], 0)
		col_box(Vector3(c.x, c.y + h * 0.5, z), Vector3(l, h, 4.0))
		var face := c.z + s * gap * 0.5
		add(Kit.bbox(Vector3(l, 0.8, 0.3), 0.03), Kit.at(Vector3(c.x, c.y + h - 0.4, face)), M["greca_hot"], 0)
		add(Kit.bbox(Vector3(l, 1.6, 0.16), 0.0), Kit.at(Vector3(c.x, c.y + 2.4, face)), M["glyph"], 0)
		run_face(Vector3(c.x, c.y, face - s * 0.1), Vector3(0, 0, -s), l, h)
		# aro de piedra
		add(Kit.torus(0.95, 0.3, TAU, 12, 6), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(c.x, c.y + 4.9, face - s * 1.1)), M["basalt_jade"], 0)
		# escalera trasera para subir al muro
		var sz := c.z + s * (gap * 0.5 + 5.7)
		stone_steps(Vector3(c.x - l * 0.5 + 1.0, c.y, sz), h, 3.0, -90.0, "aztec")
		platform(Vector3(c.x - l * 0.5 + 1.0 + ceilf(h / 0.32) * 0.5 + 1.5, c.y + h * 0.5, sz), Vector3(3.0, h, 3.4), "aztec", "basalt")
		for x: float in [-1.0, 1.0]:
			ember_bowl(Vector3(c.x + x * (l * 0.5 - 1.2), c.y + h, z), BLOOD if s > 0.0 else VENOM, 0.9)


## Estalactitas que cuelgan de un techo.
func stalactites(x0: float, x1: float, z0: float, z1: float, y: float, count: int, seed := 0, avoid := AABB()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8100 + seed
	for i in count:
		var p := Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))
		if avoid.has_point(p):
			continue
		var l := rng.randf_range(1.6, 5.0)
		add(LowPoly.spike(l * 0.22, l, 5, 0.3, 2), Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.2, 0)), M["rock_jade"] if i % 4 == 0 else M["rock"], 1)
