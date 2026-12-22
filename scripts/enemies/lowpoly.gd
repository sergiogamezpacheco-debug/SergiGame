class_name LowPoly
## Piezas low-poly facetadas construidas vértice a vértice (sombreado plano), para que los
## enemigos tengan las formas de sus referencias en vez de cajas: placas biseladas que se
## estrechan, púas y garras curvas, cuernos. Pocas caras, aptas para Android.
##
## loft(): une una serie de anillos (rectángulos con las esquinas cortadas) a lo largo del eje
## Y. Cada anillo es [y, medio_ancho_x, medio_fondo_z] y opcionalmente [.., desplaz_x, desplaz_z].
## Con jitter, mueve un poco cada vértice (aspecto de piedra o metal martillado).
## spike(): púa o garra de n lados a lo largo de +Y, que se curva hacia -Z con `bend`.

static var _cache: Dictionary = {}


static func _ring_points(sx: float, sz: float, bevel: float) -> Array[Vector2]:
	var bx := minf(bevel, sx * 0.9)
	var bz := minf(bevel, sz * 0.9)
	return [Vector2(-sx + bx, -sz), Vector2(sx - bx, -sz), Vector2(sx, -sz + bz), Vector2(sx, sz - bz),
		Vector2(sx - bx, sz), Vector2(-sx + bx, sz), Vector2(-sx, sz - bz), Vector2(-sx, -sz + bz)]


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Orden de los vértices: Godot toma como cara delantera la que se ve en sentido horario.
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


## Pieza hecha de anillos. bevel: tamaño del corte de las esquinas (en metros).
static func loft(rings: Array, bevel := 0.06, jitter := 0.0, seed := 1) -> ArrayMesh:
	var key := "loft" + str(rings) + str(bevel) + str(jitter) + str(seed)
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pts: Array = []
	for r in rings:
		var ring: Array = r
		var y: float = ring[0]
		var ox: float = ring[3] if ring.size() > 3 else 0.0
		var oz: float = ring[4] if ring.size() > 4 else 0.0
		var row: Array[Vector3] = []
		for p in _ring_points(ring[1], ring[2], bevel):
			var v := Vector3(p.x + ox, y, p.y + oz)
			if jitter > 0.0:
				v += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)) * jitter
			row.append(v)
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # caras planas
	var n := 8
	for i in pts.size() - 1:
		var lo: Array[Vector3] = pts[i]
		var hi: Array[Vector3] = pts[i + 1]
		for k in n:
			var k2 := (k + 1) % n
			_tri(st, lo[k], hi[k2], hi[k])
			_tri(st, lo[k], lo[k2], hi[k2])
	# Tapas.
	var bot: Array[Vector3] = pts[0]
	var top: Array[Vector3] = pts[pts.size() - 1]
	for k in range(1, n - 1):
		_tri(st, bot[0], bot[k + 1], bot[k])
		_tri(st, top[0], top[k], top[k + 1])
	var m := _finish(st)
	_cache[key] = m
	return m


## Bloque biselado sencillo (como una caja, pero con las aristas cortadas y forma de cuña
## si top < 1: la cara de arriba es más pequeña).
static func block(size: Vector3, bevel := 0.06, top := 1.0, jitter := 0.0, seed := 1) -> ArrayMesh:
	var h := size.y * 0.5
	return loft([[-h, size.x * 0.5, size.z * 0.5], [h, size.x * 0.5 * top, size.z * 0.5 * top]], bevel, jitter, seed)


## Tubo de ocho lados tumbado: empieza en el origen y avanza `length` hacia +Y.
static func tube(r: float, length: float) -> ArrayMesh:
	return loft([[0.0, r, r], [length, r, r]], r * 0.58)


## Púa, cuerno o garra: n lados, base de radio r, larga `length` hacia +Y, curvada hacia -Z.
static func spike(r: float, length: float, sides := 4, bend := 0.0, segs := 3) -> ArrayMesh:
	var key := "spike%s_%s_%d_%s_%d" % [r, length, sides, bend, segs]
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings: Array = []
	for s in segs:
		var t := float(s) / segs
		var rr := r * (1.0 - t)
		var c := Vector3(0, length * t, -bend * t * t)
		var row: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides + PI / sides
			row.append(c + Vector3(cos(a) * rr, 0, sin(a) * rr))
		rings.append(row)
	var tip := Vector3(0, length, -bend)
	for i in rings.size() - 1:
		var lo: Array[Vector3] = rings[i]
		var hi: Array[Vector3] = rings[i + 1]
		for k in sides:
			var k2 := (k + 1) % sides
			_tri(st, lo[k], hi[k2], hi[k])
			_tri(st, lo[k], lo[k2], hi[k2])
	var last: Array[Vector3] = rings[rings.size() - 1]
	for k in sides:
		_tri(st, last[k], last[(k + 1) % sides], tip)
	var base: Array[Vector3] = rings[0]
	for k in range(1, sides - 1):
		_tri(st, base[0], base[k + 1], base[k])
	var m := _finish(st)
	_cache[key] = m
	return m
