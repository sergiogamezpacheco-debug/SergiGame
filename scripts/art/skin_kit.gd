class_name SkinKit
## Piezas comunes de las skins Payaso, Peaky y Alien: marcas pintadas, chapas curvas con textura, telas, luces y perfiles
## de cabeza. Todo mira a -Z; los ángulos se miden desde el frente (0) hacia +X, su derecha.


static func at(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


static func solid(metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.metallic = metallic
	m.roughness = roughness
	return m


## Marcas con transparencia y visibles por las dos caras. glow: cuánto brillan por sí solas.
static func marks(texture: String, glow: float, roughness := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(texture)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = roughness
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = glow
	return m


## Casilla en píxeles de una textura de 1024, pasada a 0..1. Un píxel de margen para que no asome la de al lado.
static func cell(r: Rect2) -> Rect2:
	return Rect2((r.position + Vector2.ONE) / 1024.0, (r.size - Vector2.ONE * 2.0) / 1024.0)


## Marca de ese ancho, sin deformar. keep: no se refleja en el lado izquierdo.
static func paint(b: FacetBuilder, r: Rect2, width: float, xf: Transform3D, keep := false) -> void:
	b.decal(cell(r), Vector2(width, width * r.size.y / r.size.x), xf, keep)


static func ring_point(r: Array, a: float) -> Vector3:
	return Vector3(sin(a) * r[1] + (r[3] if r.size() > 3 else 0.0), r[0], -cos(a) * r[2] + (r[4] if r.size() > 4 else 0.0))


## Chapa curva con textura entre los ángulos a0 y a1. rings: [y, radio x, radio z, (desplaz. x, desplaz. z)], de arriba abajo.
static func shell(b: FacetBuilder, r: Rect2, rings: Array, a0: float, a1: float, cols: int, xf := Transform3D.IDENTITY) -> void:
	var rows := rings.size() - 1
	var mid: Array = rings[rows / 2]
	b.patch(cell(r), cols, rows, func(u: float, v: float) -> Vector3:
		return xf * ring_point(rings[roundi(v * rows)], lerpf(a1, a0, u)), xf * Vector3(mid[3] if mid.size() > 3 else 0.0, mid[0], mid[4] if mid.size() > 4 else 0.0), false, true)


## Tela de un color, con las dos caras. fn(u, v) da el punto; center: punto del que se aleja la cara de fuera.
static func sheet(b: FacetBuilder, col: Color, cols: int, rows: int, fn: Callable, center: Vector3, lining := Color(0, 0, 0, 0)) -> void:
	for j in rows:
		for i in cols:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				q.append(b.base * (fn.call(c.x / cols, c.y / rows) as Vector3))
			var out := (q[0] + q[2]) * 0.5 - b.base * center
			out.y *= 0.2
			b._quad(q[0], q[1], q[2], q[3], out, b._tone(col, false, false), false)
			b._quad(q[0], q[1], q[2], q[3], -out, b._tone(lining if lining.a > 0.0 else col * 0.7, false, false), false)


## Línea de luz quebrada sobre una cara que mira a -Z.
static func neon(b: FacetBuilder, points: Array, width: float, col: Color, xf: Transform3D, depth := 0.004) -> void:
	for i in points.size() - 1:
		var p: Vector2 = points[i]
		var q: Vector2 = points[i + 1]
		var d := (q - p).normalized()
		var side := d.orthogonal() * width * 0.5
		p -= d * (width * 0.25 if i > 0 else 0.0)
		q += d * (width * 0.25 if i < points.size() - 2 else 0.0)
		b.plate([p - side, q - side, q + side, p + side], depth, col, xf, 0.0006, true)


## Tubo que se estrecha y sigue un camino: [punto, radio]. Para rizos y dobleces.
static func taper(b: FacetBuilder, path: Array, col: Color, sides := 5) -> void:
	var rings: Array = []
	var x := Vector3.ZERO
	for i in path.size():
		var d: Vector3 = ((path[mini(i + 1, path.size() - 1)][0] as Vector3) - (path[maxi(i - 1, 0)][0] as Vector3)).normalized()
		# El mismo lado en todos los anillos: así el tubo no se retuerce.
		x = (d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT) if i == 0 else x.slide(d)).normalized()
		var y := d.cross(x)
		var row := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			row.append((path[i][0] as Vector3) + (x * cos(a) + y * sin(a)) * float(path[i][1]))
		rings.append(row)
	b.skin(rings, col)


static func ball(b: FacetBuilder, r: float, col: Color, xf: Transform3D, sides := 8) -> void:
	var rings: Array = []
	for j in 6:
		var t := PI * (j + 0.35) / 5.7
		var row := PackedVector3Array()
		for i in sides:
			row.append(Vector3(sin(TAU * i / sides) * sin(t), cos(t), -cos(TAU * i / sides) * sin(t)) * r)
		rings.append(row)
	b.skin(rings, col, xf)


## Punto de una cabeza hecha por perfiles [y, medio ancho, frente, nuca], de abajo arriba.
static func head(profile: Array, a: float, y: float, out := 0.0) -> Vector3:
	var k := 0
	while k < profile.size() - 2 and y > profile[k + 1][0]:
		k += 1
	var p: Array = profile[k]
	var q: Array = profile[k + 1]
	var t := clampf((y - p[0]) / (q[0] - p[0]), 0.0, 1.0)
	var z: float = lerpf(p[2], q[2], t) if cos(a) > 0.0 else lerpf(p[3], q[3], t)
	return Vector3(sin(a) * (lerpf(p[1], q[1], t) + out), y, -cos(a) * (z + out))


## Cabeza entera de un color, con esos perfiles.
static func skull(b: FacetBuilder, profile: Array, col: Color, n := 14, out := 0.0, edges := []) -> void:
	var rings: Array = []
	for p: Array in profile:
		var row := PackedVector3Array()
		for i in n:
			row.append(head(profile, TAU * i / n, p[0], out))
		rings.append(row)
	b.skin(rings, col, Transform3D.IDENTITY, edges)


## Mancha de color pegada a la cabeza entre dos curvas: cada punto es [ángulo, y de arriba, y de abajo].
static func on_head(b: FacetBuilder, profile: Array, pts: Array, col: Color, out: float, glow := false) -> void:
	for i in pts.size() - 1:
		var q: Array[Vector3] = []
		for c: Array in [[pts[i], 1], [pts[i + 1], 1], [pts[i + 1], 2], [pts[i], 2]]:
			q.append(b.base * head(profile, c[0][0], c[0][c[1]], out))
		b._quad(q[0], q[1], q[2], q[3], b.base.basis * Vector3(sin(pts[i][0]), 0, -cos(pts[i][0])), b._tone(col, false, glow), glow)


## Bota: caña, cuerpo, puntera, talón y suela. Devuelve el empeine, para pintar encima.
static func boot(b: FacetBuilder, body: Color, toe: Color, heel: Color, sole: Color) -> Transform3D:
	b.loft([[0.03, 0.038, 0.042], [-0.03, 0.042, 0.048]], 0.016, sole)
	var lay := at(Vector3(0, -0.052, 0), Vector3(-PI * 0.5, 0, 0))
	b.loft([[-0.085, 0.034, 0.028, 0, -0.012], [-0.06, 0.045, 0.04, 0, -0.004], [0.0, 0.05, 0.042, 0, 0.0], [0.07, 0.054, 0.032, 0, -0.01], [0.13, 0.05, 0.024, 0, -0.018], [0.155, 0.036, 0.016, 0, -0.024]], 0.014, body, lay)
	b.loft([[0.1, 0.057, 0.027, 0, -0.012], [0.138, 0.054, 0.025, 0, -0.016], [0.17, 0.038, 0.016, 0, -0.023]], 0.013, toe, lay)
	b.slab(Vector3(0.09, 0.045, 0.03), heel, at(Vector3(0, -0.05, 0.076)), 0.009)
	b.slab(Vector3(0.106, 0.018, 0.25), sole, at(Vector3(0, -0.091, -0.04)), 0.005)
	return at(Vector3(0, -0.032, -0.085), Vector3(1.12, 0, 0))


## Brazo en primera persona: la manga o traje. Devuelve la cara de arriba, con +Y hacia el codo.
static func fp_sleeve(b: FacetBuilder, col: Color, wrist: Color) -> Transform3D:
	var lay := fp_lay()
	b.loft([[0.0, 0.028, 0.026], [0.03, 0.034, 0.032], [0.09, 0.044, 0.038], [0.2, 0.05, 0.044], [0.34, 0.05, 0.046], [0.52, 0.044, 0.042]], 0.015, col, lay)
	b.loft([[-0.012, 0.032, 0.03], [0.008, 0.036, 0.034], [0.024, 0.036, 0.034], [0.034, 0.032, 0.03]], 0.012, wrist, lay)
	return lay * at(Vector3(0, 0, -0.034))


static func fp_lay() -> Transform3D:
	return at(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0)) * at(Vector3.ZERO, Vector3(PI * 0.5, 0, 0))


## Dorso de la mano en primera persona.
static func fp_back() -> Transform3D:
	return at(Vector3(0, 0.034, 0), Vector3(PI * 0.5, 0, 0))
