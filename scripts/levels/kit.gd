class_name Kit
## Geometría procedural de los niveles: piezas con biseles, cilindros con tapas, toros,
## cuñas, extrusiones de perfiles y cascotes irregulares. Cada pieza se genera una vez
## (caché por medidas) y los niveles la colocan muchas veces; LevelBase las funde por zonas
## y material en pocas mallas grandes (pocas llamadas de dibujo en el móvil).
##
## Convención: mallas centradas en el origen; en las piezas "a lo largo" el eje es -z.

static var _cache := {}


static func _key(parts: Array) -> String:
	var out := ""
	for p in parts:
		out += (str(snappedf(p, 0.01)) if p is float else str(p)) + "|"
	return out


## Añade un polígono convexo plano con la normal hacia `outward` (orden horario para Godot).
static func _poly(st: SurfaceTool, pts: Array, outward: Vector3, uv_scale := 1.0) -> void:
	if pts.size() < 3:
		return
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0])
	if n.length() < 1e-8:
		n = outward
	if n.dot(outward) > 0.0:
		pts = pts.duplicate()
		pts.reverse()
	var nn := outward.normalized()
	# UV planar según la normal (solo las usan los carteles; el resto usa coordenadas de mundo).
	var ax := Vector3.RIGHT if absf(nn.x) < 0.9 else Vector3.UP
	var u := nn.cross(ax).normalized()
	var v := nn.cross(u)
	for i in range(1, pts.size() - 1):
		for p in [pts[0], pts[i], pts[i + 1]]:
			st.set_normal(nn)
			st.set_uv(Vector2(p.dot(u), p.dot(v)) * uv_scale)
			st.add_vertex(p)


## Caja con aristas achaflanadas (las aristas recogen luz: deja de parecer un cubo plano).
static func bbox(size: Vector3, bevel := 0.04) -> Mesh:
	var key := _key(["bb", size.x, size.y, size.z, bevel])
	if _cache.has(key):
		return _cache[key]
	var e := size * 0.5
	var c := minf(bevel, minf(e.x, minf(e.y, e.z)) * 0.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if c <= 0.001:
		for ax in 3:
			for s: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[ax] = s
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				var pts := []
				for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					var p := Vector3.ZERO
					p[ax] = s * e[ax]
					p[u] = k[0] * e[u]
					p[w] = k[1] * e[w]
					pts.append(p)
				_poly(st, pts, n)
	else:
		# p(ax, s) = punto de la esquina s en la cara del eje ax.
		var P := func(ax: int, s: Vector3) -> Vector3:
			var p := Vector3(s.x * (e.x - c), s.y * (e.y - c), s.z * (e.z - c))
			p[ax] = s[ax] * e[ax]
			return p
		for ax in 3:
			for sg: float in [-1.0, 1.0]:
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				var pts := []
				for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					var s := Vector3.ZERO
					s[ax] = sg
					s[u] = k[0]
					s[w] = k[1]
					pts.append(P.call(ax, s))
				var n := Vector3.ZERO
				n[ax] = sg
				_poly(st, pts, n)
		# Chaflanes de las 12 aristas.
		for ax in 3:   # eje a lo largo de la arista
			var u := (ax + 1) % 3
			var w := (ax + 2) % 3
			for su: float in [-1.0, 1.0]:
				for sw: float in [-1.0, 1.0]:
					var pts := []
					for sa: float in [-1.0, 1.0]:
						var s := Vector3.ZERO
						s[ax] = sa
						s[u] = su
						s[w] = sw
						pts.append(P.call(u, s))
					for sa: float in [1.0, -1.0]:
						var s := Vector3.ZERO
						s[ax] = sa
						s[u] = su
						s[w] = sw
						pts.append(P.call(w, s))
					var n := Vector3.ZERO
					n[u] = su
					n[w] = sw
					_poly(st, pts, n)
		# Esquinas.
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var s := Vector3(sx, sy, sz)
					_poly(st, [P.call(0, s), P.call(1, s), P.call(2, s)], s)
	var m := st.commit()
	_cache[key] = m
	return m


## Cilindro (o tronco de cono) vertical centrado. Lados suaves, tapas planas.
static func cyl(r0: float, r1: float, h: float, segs := 12, caps := true) -> Mesh:
	var key := _key(["cy", r0, r1, h, segs, caps])
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := -h * 0.5
	var y1 := h * 0.5
	var slope := (r0 - r1) / h
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var n0 := (d0 + Vector3(0, slope, 0)).normalized()
		var n1 := (d1 + Vector3(0, slope, 0)).normalized()
		# orden horario visto desde fuera
		var quad := [[d0 * r0 + Vector3(0, y0, 0), n0, Vector2(float(i) / segs, 0)],
			[d0 * r1 + Vector3(0, y1, 0), n0, Vector2(float(i) / segs, 1)],
			[d1 * r1 + Vector3(0, y1, 0), n1, Vector2(float(i + 1) / segs, 1)],
			[d1 * r0 + Vector3(0, y0, 0), n1, Vector2(float(i + 1) / segs, 0)]]
		for idx: float in [0.0, 2.0, 1.0, 0.0, 3.0, 2.0]:
			st.set_normal(quad[idx][1])
			st.set_uv(quad[idx][2])
			st.add_vertex(quad[idx][0])
		if caps:
			if r1 > 0.001:
				_poly(st, [Vector3(0, y1, 0), d0 * r1 + Vector3(0, y1, 0), d1 * r1 + Vector3(0, y1, 0)], Vector3.UP)
			if r0 > 0.001:
				_poly(st, [Vector3(0, y0, 0), d0 * r0 + Vector3(0, y0, 0), d1 * r0 + Vector3(0, y0, 0)], Vector3.DOWN)
	var m := st.commit()
	_cache[key] = m
	return m


## Toro (anillo) en el plano XZ alrededor del eje Y; `arc` < TAU para codos de tubería.
static func torus(R: float, r: float, arc := TAU, seg := 16, sides := 8) -> Mesh:
	var key := _key(["to", R, r, arc, seg, sides])
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(i: int, j: int) -> Array:
		var a := arc * i / seg
		var b := TAU * j / sides
		var ctr := Vector3(cos(a), 0, sin(a)) * R
		var n := (Vector3(cos(a), 0, sin(a)) * cos(b) + Vector3.UP * sin(b)).normalized()
		return [ctr + n * r, n]
	for i in seg:
		for j in sides:
			var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			for idx: float in [0.0, 1.0, 2.0, 0.0, 2.0, 3.0]:
				st.set_normal(q[idx][1])
				st.set_uv(Vector2(float(i) / seg, float(j) / sides))
				st.add_vertex(q[idx][0])
	var m := st.commit()
	_cache[key] = m
	return m


## Cuña (rampa): base en y=0, sube de 0 (en +z) a h (en -z). Ancho x, largo z.
static func wedge(w: float, h: float, l: float) -> Mesh:
	var key := _key(["we", w, h, l])
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := w * 0.5
	var z := l * 0.5
	var a := Vector3(-x, 0, z); var b := Vector3(x, 0, z)
	var c := Vector3(x, 0, -z); var d := Vector3(-x, 0, -z)
	var e := Vector3(x, h, -z); var f := Vector3(-x, h, -z)
	_poly(st, [a, b, e, f], Vector3(0, l, h).normalized())   # rampa
	_poly(st, [a, d, c, b], Vector3.DOWN)
	_poly(st, [d, f, e, c], Vector3.FORWARD)
	_poly(st, [b, c, e], Vector3.RIGHT)
	_poly(st, [a, f, d], Vector3.LEFT)
	var m := st.commit()
	_cache[key] = m
	return m


## Extrusión de un perfil (polígono en XY, sin cruces) a lo largo de z, de -d/2 a d/2.
static func extrude(profile: PackedVector2Array, depth: float, key_name := "") -> Mesh:
	var key := "ex|" + key_name + "|" + str(depth)
	if key_name != "" and _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := depth * 0.5
	var idx := Geometry2D.triangulate_polygon(profile)
	for t in range(0, idx.size(), 3):
		var p0 := profile[idx[t]]; var p1 := profile[idx[t + 1]]; var p2 := profile[idx[t + 2]]
		_poly(st, [Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p2.x, p2.y, z)], Vector3.BACK)
		_poly(st, [Vector3(p0.x, p0.y, -z), Vector3(p1.x, p1.y, -z), Vector3(p2.x, p2.y, -z)], Vector3.FORWARD)
	var cw := Geometry2D.is_polygon_clockwise(profile)
	for i in profile.size():
		var p0 := profile[i]
		var p1 := profile[(i + 1) % profile.size()]
		var edge := p1 - p0
		var out2 := Vector2(edge.y, -edge.x) if not cw else Vector2(-edge.y, edge.x)
		_poly(st, [Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, p1.y, -z), Vector3(p0.x, p0.y, -z)],
			Vector3(out2.x, out2.y, 0).normalized())
	var m := st.commit()
	if key_name != "":
		_cache[key] = m
	return m


## Cascote irregular (esfera de pocas caras deformada), para escombros y rocas. `variant` 0..7.
static func rock(size: float, variant: int) -> Mesh:
	var key := _key(["ro", size, variant])
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + variant
	var rings := 5
	var segs := 7
	var squash := Vector3(1.0, rng.randf_range(0.45, 0.75), rng.randf_range(0.7, 1.1))
	var grid := []
	for i in rings + 1:
		var row := []
		var th := PI * i / rings
		for j in segs:
			var ph := TAU * j / segs
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			row.append(d * squash * size * rng.randf_range(0.75, 1.05))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings:
		for j in segs:
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i][(j + 1) % segs]
			var c: Vector3 = grid[i + 1][(j + 1) % segs]
			var d: Vector3 = grid[i + 1][j]
			if i > 0:
				_poly(st, [a, b, c], (a + b + c) / 3.0)
			if i < rings - 1:
				_poly(st, [a, c, d], (a + c + d) / 3.0)
	var m := st.commit()
	_cache[key] = m
	return m


## Rectángulo plano mirando a +z con UV de 0 a 1 (pantallas y carteles).
static func quad(w: float, h: float) -> Mesh:
	var key := _key(["qu", w, h])
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := w * 0.5
	var y := h * 0.5
	var pts := [[Vector3(-x, -y, 0), Vector2(0, 1)], [Vector3(-x, y, 0), Vector2(0, 0)], [Vector3(x, y, 0), Vector2(1, 0)],
		[Vector3(x, -y, 0), Vector2(1, 1)]]
	for idx: float in [0.0, 1.0, 2.0, 0.0, 2.0, 3.0]:
		st.set_normal(Vector3.BACK)
		st.set_uv(pts[idx][1])
		st.add_vertex(pts[idx][0])
	var m := st.commit()
	_cache[key] = m
	return m


## Base con el eje Y apuntando en la dirección d (para cilindros entre dos puntos).
static func basis_y(d: Vector3) -> Basis:
	var y := d.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Transformación para un cilindro (eje Y) entre a y b.
static func span(a: Vector3, b: Vector3) -> Transform3D:
	return Transform3D(basis_y(b - a), (a + b) * 0.5)


# ------------------------------------------------------------------ transformaciones

## Transformación que coloca una pieza "a lo largo" (eje -z) entre a y b.
static func along(a: Vector3, b: Vector3, roll := 0.0) -> Transform3D:
	var d := b - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var basis := Basis.looking_at(d, up)
	if roll != 0.0:
		basis = basis * Basis(Vector3.FORWARD, roll)
	return Transform3D(basis, (a + b) * 0.5)


## Transformación con giro en Y (grados) y posición.
static func at(pos: Vector3, yaw_deg := 0.0, tilt := Vector3.ZERO) -> Transform3D:
	var basis := Basis.from_euler(Vector3(deg_to_rad(tilt.x), deg_to_rad(yaw_deg), deg_to_rad(tilt.z)))
	return Transform3D(basis, pos)
