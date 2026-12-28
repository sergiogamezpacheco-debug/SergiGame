class_name FacetBuilder
extends RefCounted
## Junta muchas piezas facetadas en una sola malla con color por vértice (una llamada de dibujo),
## con las aristas cortadas en un tono más claro para que se lea cada placa.
## Hasta tres superficies: 0 = sólida (con luz), 1 = luces (sin sombreado) y 2 = marcas pintadas (con textura).

const EDGE := 1.45          # cuánto se aclaran los cantos
const SURFACES := ["solido", "luz", "marca"]
const VARIATION := 0.05     # diferencia de tono entre caras

## Se aplica a todo lo que se añade: sirve para colocar y reflejar grupos de piezas.
var base := Transform3D.IDENTITY
var edge_tone := EDGE       # cuánto se aclaran los cantos de esta malla
var swap := {}              # cambia un color por otro: la misma pieza con la pintura de otra skin

var _v: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _n: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _c: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray()]
var _uv := PackedVector2Array()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 7


## Transformación a partir de posición y giro (radianes).
static func at(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot), pos)


func triangles() -> int:
	return (_v[0].size() + _v[1].size() + _v[2].size()) / 3


func commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in 3:
		if _v[s].is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v[s]
		a[Mesh.ARRAY_NORMAL] = _n[s]
		a[Mesh.ARRAY_COLOR] = _c[s]
		if s == 2:
			a[Mesh.ARRAY_TEX_UV] = _uv
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_name(m.get_surface_count() - 1, SURFACES[s])
	return m


## Triángulo con la cara hacia `out` (ya en el espacio final).
func _tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color, glow: bool) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	if n.dot(out) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	var s := 1 if glow else 0
	for p: Vector3 in [a, b, c]:
		_v[s].append(p)
		_n[s].append(n)
		_c[s].append(col)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, glow: bool) -> void:
	_tri(a, b, c, out, col, glow)
	_tri(a, c, d, out, col, glow)


func _tone(col: Color, edge: bool, glow: bool) -> Color:
	col = swap.get(col, col)
	if glow:
		return col
	var k := (edge_tone if edge else 1.0) * (1.0 + _rng.randf_range(-VARIATION, VARIATION))
	return Color(col.r * k, col.g * k, col.b * k)


## Une anillos de puntos (todos con la misma cantidad). `edges` = columnas que son cantos.
func skin(rings: Array, col: Color, xf := Transform3D.IDENTITY, edges := [], caps := true, glow := false) -> void:
	var t := base * xf
	var pts: Array = []
	var mids: Array[Vector3] = []
	for r: PackedVector3Array in rings:
		var row: PackedVector3Array = t * r
		var mid := Vector3.ZERO
		for p in row:
			mid += p
		pts.append(row)
		mids.append(mid / row.size())
	var n: int = pts[0].size()
	for i in pts.size() - 1:
		var axis := (mids[i] + mids[i + 1]) * 0.5
		for k in n:
			var k2 := (k + 1) % n
			var a: Vector3 = pts[i][k]
			var b: Vector3 = pts[i][k2]
			var c: Vector3 = pts[i + 1][k2]
			var d: Vector3 = pts[i + 1][k]
			_quad(a, b, c, d, (a + b + c + d) * 0.25 - axis, _tone(col, k in edges, glow), glow)
	if caps:
		for e: Array in [[0, mids[0] - mids[1]], [pts.size() - 1, mids[-1] - mids[-2]]]:
			var row: PackedVector3Array = pts[e[0]]
			var tone := _tone(col, false, glow)
			for k in range(1, n - 1):
				_tri(row[0], row[k], row[k + 1], e[1], tone, glow)


## Pieza de anillos rectangulares con esquinas cortadas a lo largo de Y:
## [y, medio ancho x, medio fondo z, (desplaz. x, desplaz. z)].
func loft(rings: Array, bevel: float, col: Color, xf := Transform3D.IDENTITY) -> void:
	var out: Array = []
	for r: Array in rings:
		var ox: float = r[3] if r.size() > 3 else 0.0
		var oz: float = r[4] if r.size() > 4 else 0.0
		var row := PackedVector3Array()
		for p in LowPoly._ring_points(r[1], r[2], bevel):
			row.append(Vector3(p.x + ox, r[0], p.y + oz))
		out.append(row)
	skin(out, col, xf, [1, 3, 5, 7])


## Bloque con todas las aristas cortadas. taper: tamaño de la cara de arriba respecto a la de abajo.
func slab(size: Vector3, col: Color, xf := Transform3D.IDENTITY, bevel := 0.008, taper := 1.0) -> void:
	var h := size * 0.5
	var c := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.8)
	var top := Vector2(h.x, h.z) * taper
	loft([[-h.y, h.x - c, h.z - c], [-h.y + c, h.x, h.z], [h.y - c, top.x, top.y], [h.y, top.x - c, top.y - c]], c, col, xf)


## Placa con el contorno que se quiera (plano XY, mirando a -Z), con el canto delantero cortado.
func plate(outline: Array, depth: float, col: Color, xf := Transform3D.IDENTITY, inset := 0.006, glow := false) -> void:
	var t := base * xf
	var poly := PackedVector2Array(outline)
	var n := poly.size()
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var front := PackedVector3Array()
	var rim := PackedVector3Array()
	var back := PackedVector3Array()
	var c := minf(inset, depth * 0.9)
	for i in n:
		var p := poly[i]
		var e0 := (p - poly[(i + n - 1) % n]).normalized()
		var e1 := (poly[(i + 1) % n] - p).normalized()
		var inward := (Vector2(-e0.y, e0.x) + Vector2(-e1.y, e1.x)).normalized()
		var q := p + inward * inset / maxf(inward.dot(Vector2(-e1.y, e1.x)), 0.35)
		front.append(t * Vector3(q.x, q.y, -depth))
		rim.append(t * Vector3(p.x, p.y, -depth + c))
		back.append(t * Vector3(p.x, p.y, 0.0))
	var fwd := t.basis * Vector3.FORWARD
	var idx := Geometry2D.triangulate_polygon(poly)
	var tone := _tone(col, false, glow)
	for i in range(0, idx.size(), 3):
		_tri(front[idx[i]], front[idx[i + 1]], front[idx[i + 2]], fwd, tone, glow)
	for i in n:
		var j := (i + 1) % n
		var e := (poly[j] - poly[i]).normalized()
		var out := t.basis * Vector3(e.y, -e.x, 0.0)
		_quad(back[i], back[j], rim[j], rim[i], out, _tone(col, false, glow), glow)
		_quad(rim[i], rim[j], front[j], front[i], out + fwd.normalized() * 0.5, _tone(col, true, glow), glow)


## Disco de n lados mirando a -Z.
func disc(r: float, depth: float, col: Color, xf := Transform3D.IDENTITY, sides := 10, glow := false) -> void:
	var o := []
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		o.append(Vector2(cos(a), sin(a)) * r)
	plate(o, depth, col, xf, r * 0.14, glow)


## Cable o tubo que sigue unos puntos.
func cable(path: Array, r: float, col: Color, xf := Transform3D.IDENTITY, sides := 5, closed := false, glow := false) -> void:
	var t := base * xf
	var n := path.size()
	var rows: Array = []
	for i in n:
		var a: Vector3 = path[(i + n - 1) % n] if closed or i > 0 else path[i]
		var b: Vector3 = path[(i + 1) % n] if closed or i < n - 1 else path[i]
		var d := (b - a).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := d.cross(x)
		var row := PackedVector3Array()
		for k in sides:
			var ang := TAU * k / sides
			row.append(t * ((path[i] as Vector3) + (x * cos(ang) + y * sin(ang)) * r))
		rows.append(row)
	for i in (n if closed else n - 1):
		var j := (i + 1) % n
		var mid := t * (((path[i] as Vector3) + (path[j] as Vector3)) * 0.5)
		for k in sides:
			var k2 := (k + 1) % sides
			var q := [rows[i][k], rows[i][k2], rows[j][k2], rows[j][k]]
			_quad(q[0], q[1], q[2], q[3], (q[0] + q[1] + q[2] + q[3]) * 0.25 - mid, _tone(col, false, glow), glow)


## Aro (mirando a -Z), para las luces de las articulaciones.
func ring(r: float, thick: float, col: Color, xf := Transform3D.IDENTITY, glow := true, sides := 10) -> void:
	var p := []
	for i in sides:
		var a := TAU * i / sides
		p.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	cable(p, thick, col, xf, 4, true, glow)


## Trazo pintado: rayas finas pegadas a una cara que mira a -Z. Cada línea es [desde, hasta].
func strokes(lines: Array, width: float, col: Color, xf := Transform3D.IDENTITY, glow := false) -> void:
	for l: Array in lines:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var side := (b - a).normalized().orthogonal() * width * 0.5
		plate([a - side, b - side, b + side, a + side], 0.0015, col, xf, 0.0002, glow)


## Marca pintada con textura sobre una cara plana que mira a -Z. cell: trozo de la textura (0..1). En las piezas
## reflejadas (lado izquierdo) también se refleja, salvo con keep (letras).
func decal(cell: Rect2, size: Vector2, xf := Transform3D.IDENTITY, keep := false) -> void:
	patch(cell, 1, 1, func(u: float, v: float) -> Vector3: return xf * Vector3((0.5 - u) * size.x, (0.5 - v) * size.y, 0.0), xf.basis * Vector3.FORWARD, keep)


## Marca que sigue una superficie: at(u, v) da el punto, con u de izquierda a derecha según se mira y v hacia
## abajo. out: hacia dónde mira, o el centro del que se aleja si la superficie da la vuelta (around).
func patch(cell: Rect2, cols: int, rows: int, at: Callable, out: Vector3, keep := false, around := false) -> void:
	var flip := keep and base.basis.determinant() < 0.0
	for j in rows:
		for i in cols:
			var p: Array[Vector3] = []
			var t: Array[Vector2] = []
			for c: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var uv := c / Vector2(cols, rows)
				p.append(base * (at.call(uv.x, uv.y) as Vector3))
				t.append(cell.position + Vector2(1.0 - uv.x if flip else uv.x, uv.y) * cell.size)
			var n := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
			var dir := (p[0] + p[2]) * 0.5 - base * out if around else base.basis * out
			var order := [0, 1, 2, 0, 2, 3]
			if n.dot(dir) < 0.0:
				n = -n
				order = [0, 2, 1, 0, 3, 2]
			for k: int in order:
				_v[2].append(p[k])
				_n[2].append(n)
				_c[2].append(Color.WHITE)
				_uv.append(t[k])
