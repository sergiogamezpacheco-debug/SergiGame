class_name ReactorMesh
## Skin Reactor Nuclear, según la imagen de Sergio: blindaje negro y gris con líneas de verde ácido, visera en V,
## reactor de cristal en la espalda con sus dos mangueras, tela rota encendida por los bordes, bombona en el
## cinturón, símbolos de radiación, franjas de peligro y PMC en el peto.
##
## Mismas partes y articulaciones que ProtagonistMesh, así que valen todas sus animaciones. No lleva antena: en su
## articulación va la tela, que sigue a la pierna izquierda (ProtagonistModel).

const PLATE := Color(0.125, 0.126, 0.131)    # placas negras
const STEEL := Color(0.225, 0.228, 0.236)    # placas gris oscuro
const SUIT := Color(0.06, 0.06, 0.066)
const BLACK := Color(0.035, 0.036, 0.038)
const VISOR := Color(0.008, 0.01, 0.006)
const GREEN := Color(0.64, 1.0, 0.0)
const DEEP := Color(0.36, 0.66, 0.0)        # verde en sombra: da volumen a las mangueras
const PALE := Color(0.86, 1.0, 0.5)

const TEXTURE := "res://assets/textures/skins/reactor_marcas.png"
## Casillas de la textura (tools/gen_reactor.py), en píxeles de 1024.
const MARKS := {
	"radiacion": Rect2(8, 8, 240, 240), "chorreo": Rect2(264, 8, 240, 288), "negro": Rect2(520, 8, 240, 240), "pmc": Rect2(776, 8, 240, 92),
	"peligro": Rect2(10, 314, 492, 108), "cristal": Rect2(8, 442, 496, 196), "tela": Rect2(520, 312, 420, 690),
}

static var _solid: StandardMaterial3D
static var _mark: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.vertex_color_is_srgb = true
		_solid.metallic = 0.25
		_solid.roughness = 0.5
	return _solid


## Las marcas brillan un poco por sí solas y la tela se ve por las dos caras.
static func mark_material() -> StandardMaterial3D:
	if _mark == null:
		_mark = StandardMaterial3D.new()
		_mark.albedo_texture = load(TEXTURE)
		_mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mark.alpha_scissor_threshold = 0.45
		_mark.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mark.roughness = 0.6
		_mark.emission_enabled = true
		_mark.emission_texture = _mark.albedo_texture
		_mark.emission_energy_multiplier = 0.55
	return _mark


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


static func _cell(name: String) -> Rect2:
	var r: Rect2 = MARKS[name]
	return Rect2(r.position / 1024.0, r.size / 1024.0)


## Marca de ese ancho sobre una cara que mira a -Z. keep: no se refleja en las piezas del lado izquierdo.
static func _paint(b: FacetBuilder, name: String, width: float, xf: Transform3D, keep := false) -> void:
	var r: Rect2 = MARKS[name]
	b.decal(_cell(name), Vector2(width, width * r.size.y / r.size.x), xf, keep)


## Franja de peligro: solo el trozo que cabe, sin deformar las rayas.
static func _hazard(b: FacetBuilder, size: Vector2, xf: Transform3D) -> void:
	var c := _cell("peligro")
	c.size.x = minf(c.size.x, c.size.y * size.x / size.y)
	b.decal(c, size, xf)


## Línea de luz quebrada sobre una cara que mira a -Z.
static func _neon(b: FacetBuilder, points: Array, width: float, xf: Transform3D, depth := 0.004) -> void:
	for i in points.size() - 1:
		var p: Vector2 = points[i]
		var q: Vector2 = points[i + 1]
		var d := (q - p).normalized()
		var side := d.orthogonal() * width * 0.62
		var a := p - d * (width * 0.3 if i > 0 else 0.0)
		var c := q + d * (width * 0.3 if i < points.size() - 2 else 0.0)
		var t := b.base * xf
		var front: Array[Vector3] = []
		var back: Array[Vector3] = []
		for e: Vector2 in [a - side, c - side, c + side, a + side]:
			front.append(t * Vector3(e.x, e.y, -depth))
			back.append(t * Vector3(e.x, e.y, 0.0))
		b._quad(front[0], front[1], front[2], front[3], t.basis * Vector3.FORWARD, GREEN, true)
		var mid := (front[0] + front[2]) * 0.5
		for k in 4:
			var k2 := (k + 1) % 4
			b._quad(back[k], back[k2], front[k2], front[k], (front[k] + front[k2]) * 0.5 - mid, GREEN, true)


## Manguera de líquido: tubo encendido con anillas negras.
static func _hose(b: FacetBuilder, ctrl: Array[Vector3], r: float, steps: int) -> void:
	var path: Array[Vector3] = []
	var curve := Curve3D.new()
	for i in ctrl.size():
		var tangent := (ctrl[mini(i + 1, ctrl.size() - 1)] - ctrl[maxi(i - 1, 0)]) / 6.0
		curve.add_point(ctrl[i], -tangent, tangent)
	for i in steps + 1:
		path.append(curve.sample_baked(curve.get_baked_length() * i / steps))
	b.cable(path, r, DEEP, Transform3D.IDENTITY, 6, false, true)
	var shine: Array[Vector3] = []
	for p in path:
		shine.append(p + Vector3(signf(p.x) * r * 0.2, r * 0.3, -r * 0.3))
	b.cable(shine, r * 0.74, GREEN, Transform3D.IDENTITY, 5, false, true)
	for i in range(1, steps, 2):
		var d := (path[i + 1] - path[i - 1]).normalized() * r * 0.2
		b.cable([path[i] - d, path[i] + d], r * 1.16, BLACK, Transform3D.IDENTITY, 7)
	for e: Array in [[path[0], path[1]], [path[-1], path[-2]]]:
		var d: Vector3 = (e[1] - e[0]).normalized() * r
		b.cable([e[0] - d, e[0] + d], r * 1.35, STEEL, Transform3D.IDENTITY, 7)


## Tubo vertical de n lados: [y, radio].
static func _tube(b: FacetBuilder, rings: Array, col: Color, xf: Transform3D, n := 14, glow := false) -> void:
	var out: Array = []
	for r: Array in rings:
		var row := PackedVector3Array()
		for i in n:
			row.append(Vector3(sin(TAU * i / n) * r[1], r[0], -cos(TAU * i / n) * r[1]))
		out.append(row)
	b.skin(out, col, xf, [], true, glow)


## Textura enrollada en un tubo vertical, con u = 0.25 mirando hacia -Z.
static func _wrap(b: FacetBuilder, cell: Rect2, r: float, y0: float, y1: float, xf: Transform3D, n := 14) -> void:
	b.patch(cell, n, 1, func(u: float, v: float) -> Vector3:
		var a := (0.25 - u) * TAU
		return xf * Vector3(sin(a) * r, lerpf(y1, y0, v), -cos(a) * r), xf * Vector3(0, (y0 + y1) * 0.5, 0), false, true)


## Construye una parte. Falso si no tiene versión propia y hay que usar la de siempre.
static func build(b: FacetBuilder, name: String) -> bool:
	b.edge_tone = 1.7
	b.swap = {ProtagonistMesh.VIOLET: SUIT, ProtagonistMesh.GREY: STEEL, ProtagonistMesh.BLACK: PLATE, ProtagonistMesh.RED: BLACK}
	b.swap[ProtagonistMesh.GREEN] = GREEN
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	match name.trim_suffix("_l").trim_suffix("_r"):
		"head": _head(b)
		"torso": _torso(b)
		"antenna": _cloth(b)
		"hips": _hips(b)
		"arm": _arm(b)
		"fore": _fore(b, s)
		"hand": _hand(b, s)
		"leg": _leg(b, s)
		"shin": _shin(b, s)
		"foot": _foot(b)
		"fp_arm": _fp_arm(b, s)
		"fp_grip":
			ProtagonistMesh._fp_grip(b, s)
			_fp_back(b)
		"fp_open":
			ProtagonistMesh._fp_open(b, s)
			_fp_back(b)
		_: return false
	return true


# ------------------------------------------------------------------ cabeza

static func _on_visor(u: float, y: float, out := 0.0) -> Vector3:
	var chin := clampf((0.15 - y) / 0.11, 0.0, 1.0)
	return ProtagonistMesh._round(u * 1.25, y, 0.106 + out - chin * 0.026, 0.121 + 0.02 * (1.0 - absf(u)) + out - chin * 0.012, 0.1)


## Borde de arriba en V: alto en las sienes y bajo en el centro.
static func _visor_top(u: float) -> float:
	return 0.186 + 0.04 * minf(absf(u) * 1.15, 1.0)


## Borde de abajo: sigue la mandíbula hasta la barbilla.
static func _visor_low(u: float) -> float:
	return 0.06 + 0.115 * smoothstep(0.14, 0.95, absf(u))


static func _head(b: FacetBuilder) -> void:
	b.loft([[-0.07, 0.058, 0.058], [0.07, 0.054, 0.056]], 0.02, BLACK)
	for y in [-0.04, -0.01, 0.02]:
		b.loft([[y, 0.063, 0.063], [y + 0.014, 0.062, 0.062]], 0.022, SUIT)
	b.skin([ProtagonistMesh._head_ring(0.03, 0.05, 0.08, 0.07), ProtagonistMesh._head_ring(0.09, 0.084, 0.098, 0.094), ProtagonistMesh._head_ring(0.18, 0.098, 0.098, 0.108), ProtagonistMesh._head_ring(0.22, 0.1, 0.1, 0.106)], BLACK)
	# Casco facetado: pocas caras, para que se lean los planos.
	var rings: Array = []
	for row: Array in [[0.95, 0.0], [1.04, 0.03], [1.04, 0.36], [0.95, 0.66], [0.72, 0.92], [0.36, 1.03]]:
		var r := PackedVector3Array()
		for i in 12:
			var a := TAU * (i + 0.5) / 12
			var f := smoothstep(0.75, 1.4, absf(wrapf(a, -PI, PI)))
			r.append(ProtagonistMesh._round(a, lerpf(lerpf(0.224, 0.07, f), 0.32, row[1]), 0.12 * row[0], 0.131 * row[0], 0.138 * row[0]))
		rings.append(r)
	b.skin(rings, PLATE, Transform3D.IDENTITY, [2, 9])
	# Placas de arriba: cresta y dos laterales.
	b.plate([Vector2(-0.03, -0.075), Vector2(0.03, -0.075), Vector2(0.042, 0.0), Vector2(0.03, 0.085), Vector2(-0.03, 0.085), Vector2(-0.042, 0.0)], 0.014, STEEL, _x(Vector3(0, 0.315, 0.012), Vector3(PI * 0.5, 0, 0)), 0.006)
	for s: float in [-1.0, 1.0]:
		b.plate([Vector2(-0.055, -0.02), Vector2(0.04, -0.026), Vector2(0.062, 0.004), Vector2(0.03, 0.034), Vector2(-0.04, 0.03)], 0.012, STEEL, _x(Vector3(s * 0.088, 0.268, 0.004), Vector3(0, -s * PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.75, 0, 0)), 0.005)
	b.plate([Vector2(-0.05, -0.06), Vector2(0.05, -0.06), Vector2(0.06, 0.03), Vector2(0.035, 0.07), Vector2(-0.035, 0.07), Vector2(-0.06, 0.03)], 0.014, STEEL, _x(Vector3(0, 0.185, 0.128), Vector3(-0.1, PI, 0)), 0.006)
	# Visera negra.
	var cols := 12
	for j in 3:
		for i in cols:
			var q: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u := float(c.x) / cols * 2.0 - 1.0
				q.append(_on_visor(u, lerpf(_visor_top(u), _visor_low(u), c.y / 3.0)))
			b._quad(q[0], q[1], q[2], q[3], Vector3(q[0].x, 0, q[0].z), VISOR, false)
	# Ceja saliente en V, con la placa del símbolo encima.
	for s: float in [-1.0, 1.0]:
		var brow: Array = []
		for k in 6:
			var u := s * k / 5.0
			var y := _visor_top(u)
			var r := PackedVector3Array()
			for c: Vector2 in [Vector2(-0.004, 0.0), Vector2(-0.002, 0.014), Vector2(0.018, 0.013), Vector2(0.032, 0.0)]:
				r.append(_on_visor(u, y + c.x, c.y))
			brow.append(r)
		b.skin(brow, PLATE, Transform3D.IDENTITY, [1])
	var brow_plate := _x(Vector3(0, 0.258, -0.118), Vector3(0.5, 0, 0))
	b.plate([Vector2(-0.03, -0.036), Vector2(0.03, -0.036), Vector2(0.046, 0.004), Vector2(0.032, 0.04), Vector2(-0.032, 0.04), Vector2(-0.046, 0.004)], 0.018, STEEL, brow_plate, 0.006)
	_paint(b, "radiacion", 0.052, brow_plate * _x(Vector3(0, 0.004, -0.0186)))
	# Línea de los ojos: V ancha que gotea en el centro.
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, 1), Vector2(i + 1, 1), Vector2(i + 1, 0), Vector2(i, 0)]:
				var t := c.x / 5.0
				var u := s * t * 0.8
				var y := lerpf(0.148, 0.202, pow(t, 0.9)) + (c.y - 0.5) * lerpf(0.024, 0.015, t)
				q.append(_on_visor(u, y, 0.003))
			b._quad(q[0], q[1], q[2], q[3], Vector3(q[0].x, 0, q[0].z - 0.05), GREEN, true)
	b.plate([Vector2(-0.0085, 0.01), Vector2(0.0085, 0.01), Vector2(0.0, -0.034)], 0.002, GREEN, _x(_on_visor(0.0, 0.136, 0.0025)), 0.0004, true)
	for s: float in [-1.0, 1.0]:
		# Mandíbula angulosa con marca verde.
		var jaw: Array = []
		for k in 5:
			var u := s * lerpf(0.13, 1.02, k / 4.0)
			var y0 := _visor_low(u)
			var deep := lerpf(0.045, 0.085, k / 4.0)
			var r := PackedVector3Array()
			for c: Vector2 in [Vector2(0, 0.002), Vector2(-0.01, 0.014), Vector2(-deep * 0.72, 0.01), Vector2(-deep, -0.012), Vector2(0, -0.02)]:
				r.append(_on_visor(u, y0 + c.x, c.y))
			jaw.append(r)
		b.skin(jaw, STEEL, Transform3D.IDENTITY, [1, 2])
		var a := _on_visor(s * 0.5, 0.106, 0.017)
		_neon(b, [Vector2(s * -0.02, 0.013), Vector2(s * 0.013, -0.01)], 0.007, _x(a, Vector3(0, -s * 0.62, 0)))
		# Auriculares redondos con luz, y aletas.
		var ear := _x(Vector3(s * 0.112, 0.155, 0.02), Vector3(0, -s * PI * 0.5, 0))
		b.disc(0.054, 0.024, PLATE, ear, 8)
		b.disc(0.04, 0.034, STEEL, ear, 8)
		b.disc(0.024, 0.039, BLACK, ear, 8)
		b.disc(0.011, 0.043, STEEL, ear, 6)
		b.slab(Vector3(0.03, 0.12, 0.034), PLATE, _x(Vector3(s * 0.122, 0.17, -0.036), Vector3(-0.12, 0, 0)), 0.007)
		b.slab(Vector3(0.011, 0.06, 0.006), GREEN, _x(Vector3(s * 0.124, 0.172, -0.056), Vector3(-0.12, 0, 0)), 0.002)
		_neon(b, [Vector2(0, -0.032), Vector2(0, 0.032)], 0.011, _x(Vector3(s * 0.124, 0.172, -0.054), Vector3(-0.12, 0, 0)))
		_neon(b, [Vector2(0, -0.03), Vector2(0, 0.034)], 0.01, _x(Vector3(s * 0.1375, 0.172, -0.036), Vector3(0, -s * PI * 0.5, 0)))
		var fin := _x(Vector3(s * 0.126, 0.225, -0.008), Vector3(0.16, 0, s * -0.12))
		b.plate([Vector2(-0.022, 0.0), Vector2(0.016, 0.0), Vector2(0.01, 0.05), Vector2(0.0, 0.1), Vector2(-0.012, 0.06)], 0.014, PLATE, fin * _x(Vector3(s * -0.007, 0, 0), Vector3(0, -s * PI * 0.5, 0)), 0.004)
		b.plate([Vector2(-0.0055, 0.014), Vector2(0.0055, 0.014), Vector2(0.004, 0.06), Vector2(0.0, 0.088)], 0.018, GREEN, fin * _x(Vector3(0, 0, -0.004)), 0.001, true)
		_neon(b, [Vector2(-0.004, 0.012), Vector2(-0.001, 0.07)], 0.009, fin * _x(Vector3(s * 0.0065, 0, 0), Vector3(0, -s * PI * 0.5, 0)))
	b.plate([Vector2(-0.018, -0.02), Vector2(0.018, -0.02), Vector2(0.026, 0.012), Vector2(0.014, 0.026), Vector2(-0.014, 0.026), Vector2(-0.026, 0.012)], 0.018, STEEL, _x(Vector3(0, 0.04, -0.105), Vector3(-0.12, 0, 0)), 0.006)


# ------------------------------------------------------------------ torso

static func _torso(b: FacetBuilder) -> void:
	b.loft([[-0.05, 0.108, 0.085], [0.03, 0.106, 0.084], [0.1, 0.12, 0.092], [0.15, 0.14, 0.1]], 0.034, SUIT)
	for i in 3:
		b.loft([[-0.03 + i * 0.042, 0.112, 0.089], [-0.01 + i * 0.042, 0.112, 0.089]], 0.034, PLATE)
	b.loft([[0.12, 0.135, 0.098], [0.2, 0.162, 0.112], [0.34, 0.178, 0.116], [0.43, 0.158, 0.104], [0.49, 0.1, 0.08]], 0.038, SUIT)
	b.plate([Vector2(-0.12, 0.1), Vector2(0.12, 0.1), Vector2(0.16, 0.16), Vector2(0.165, 0.3), Vector2(0.14, 0.43), Vector2(-0.14, 0.43), Vector2(-0.165, 0.3), Vector2(-0.16, 0.16)], 0.03, BLACK, _x(Vector3(0, 0, -0.104)), 0.01)
	# Peto: placa del PMC y, debajo, la del símbolo.
	var up := _x(Vector3(0, 0.392, -0.13), Vector3(-0.1, 0, 0))
	b.plate([Vector2(-0.07, -0.032), Vector2(0.07, -0.032), Vector2(0.076, -0.02), Vector2(0.066, 0.04), Vector2(-0.066, 0.04), Vector2(-0.076, -0.02)], 0.024, STEEL, up, 0.007)
	b.plate([Vector2(-0.058, -0.024), Vector2(0.058, -0.024), Vector2(0.052, 0.03), Vector2(-0.052, 0.03)], 0.026, PLATE, up, 0.003)
	_paint(b, "pmc", 0.084, up * _x(Vector3(0, 0.003, -0.0268)))
	var chest := _x(Vector3(0, 0.3, -0.134), Vector3(0.03, 0, 0))
	b.plate([Vector2(-0.05, -0.054), Vector2(0.05, -0.054), Vector2(0.08, -0.034), Vector2(0.094, 0.03), Vector2(0.078, 0.056), Vector2(-0.078, 0.056), Vector2(-0.094, 0.03), Vector2(-0.08, -0.034)], 0.03, PLATE, chest, 0.008)
	_paint(b, "chorreo", 0.07, chest * _x(Vector3(0, -0.004, -0.0306)))
	# Cuatro portacargadores negros con tapa.
	for i in 4:
		var k := i - 1.5
		var p := _x(Vector3(k * 0.062, 0.176, -0.144 + absf(k) * 0.006), Vector3(0, k * -0.13, 0))
		b.slab(Vector3(0.056, 0.112, 0.04), PLATE, p, 0.008)
		b.slab(Vector3(0.06, 0.044, 0.046), STEEL * 0.8, p * _x(Vector3(0, 0.036, 0)), 0.007)
		b.slab(Vector3(0.016, 0.034, 0.008), STEEL, p * _x(Vector3(0, 0.012, -0.025)), 0.003)
		b.slab(Vector3(0.05, 0.008, 0.044), BLACK, p * _x(Vector3(0, -0.03, 0)), 0.002)
	for s: float in [-1.0, 1.0]:
		# Tirantes y hombro.
		var strap := _x(Vector3(s * 0.116, 0.418, -0.126), Vector3(-0.2, s * 0.12, s * 0.16))
		b.plate([Vector2(-0.03, -0.07), Vector2(0.03, -0.07), Vector2(0.036, -0.04), Vector2(0.034, 0.064), Vector2(-0.034, 0.064), Vector2(-0.036, -0.04)], 0.022, PLATE, strap, 0.006)
		b.slab(Vector3(0.03, 0.026, 0.014), STEEL, strap * _x(Vector3(0, -0.03, -0.024)), 0.004)
		b.slab(Vector3(0.076, 0.028, 0.17), PLATE, _x(Vector3(s * 0.12, 0.495, -0.005), Vector3(0, 0, s * -0.22)), 0.009)
		b.slab(Vector3(0.066, 0.13, 0.024), PLATE, _x(Vector3(s * 0.12, 0.44, 0.11), Vector3(0.36, 0, s * 0.14)), 0.008)
		# Costado: placa gris en diagonal, con su línea verde y dos ventanitas.
		var rib := _x(Vector3(s * 0.142, 0.27, -0.116), Vector3(0, s * -0.42, 0))
		b.plate([Vector2(s * -0.03, -0.075), Vector2(s * 0.024, -0.075), Vector2(s * 0.044, -0.02), Vector2(s * 0.036, 0.066), Vector2(s * -0.004, 0.078), Vector2(s * -0.034, 0.03)], 0.03, STEEL, rib, 0.007)
		_neon(b, [Vector2(s * 0.012, 0.055), Vector2(s * -0.012, 0.0)], 0.014, rib * _x(Vector3(0, 0, -0.03)))
		for i in 2:
			_neon(b, [Vector2(s * (-0.012 + i * 0.022), -0.042), Vector2(s * (0.002 + i * 0.022), -0.048)], 0.017, rib * _x(Vector3(0, 0, -0.03)))
		b.slab(Vector3(0.034, 0.17, 0.14), PLATE, _x(Vector3(s * 0.168, 0.22, 0.026), Vector3(0, 0, s * -0.12)), 0.01)
		for i in 3:
			b.slab(Vector3(0.038, 0.014, 0.146), BLACK, _x(Vector3(s * (0.163 + i * 0.006), 0.17 + i * 0.05, 0.026), Vector3(0, 0, s * -0.12)), 0.004)
		# Omóplato con su línea verde.
		var blade := _x(Vector3(s * 0.128, 0.33, 0.112), Vector3(0, PI + s * 0.12, 0))
		b.plate([Vector2(-0.046, -0.13), Vector2(0.046, -0.13), Vector2(0.056, 0.04), Vector2(0.04, 0.12), Vector2(-0.04, 0.12), Vector2(-0.056, 0.04)], 0.032, STEEL, blade, 0.009)
		_neon(b, [Vector2(s * 0.012, 0.09), Vector2(s * -0.024, 0.02), Vector2(s * -0.012, -0.05), Vector2(s * 0.016, -0.09)], 0.013, blade * _x(Vector3(0, 0, -0.032)))
		# Manguera: del pecho, por encima del hombro, al reactor.
		_hose(b, [Vector3(s * 0.098, 0.4, -0.156), Vector3(s * 0.112, 0.47, -0.142), Vector3(s * 0.12, 0.535, -0.06), Vector3(s * 0.112, 0.555, 0.05), Vector3(s * 0.085, 0.535, 0.15), Vector3(s * 0.055, 0.5, 0.2)], 0.0185, 14)
	var c1: Array = []
	for i in 10:
		var a := TAU * i / 10
		c1.append(Vector3(sin(a) * 0.092, 0.485 - 0.012 * cos(a), -cos(a) * 0.088))
	b.cable(c1, 0.03, BLACK, Transform3D.IDENTITY, 6, true)
	_reactor(b)


## Reactor de la espalda: base cónica, franja de peligro, cristal con el líquido encendido, anillas y tapa verde.
static func _reactor(b: FacetBuilder) -> void:
	b.slab(Vector3(0.15, 0.3, 0.05), BLACK, _x(Vector3(0, 0.29, 0.125)), 0.012)
	var t := _x(Vector3(0, 0, 0.222), Vector3(0, PI, 0))
	_tube(b, [[0.048, 0.03], [0.062, 0.042], [0.105, 0.077], [0.122, 0.08]], STEEL, t)
	_tube(b, [[0.12, 0.076], [0.168, 0.076]], BLACK, t)
	for k in 2:
		var c := _cell("peligro")
		b.patch(c, 7, 1, func(u: float, v: float) -> Vector3:
			var a := (k + 0.5 - u) * PI
			return t * Vector3(sin(a) * 0.0775, lerpf(0.166, 0.124, v), -cos(a) * 0.0775), t * Vector3(0, 0.145, 0), false, true)
	_tube(b, [[0.166, 0.08], [0.172, 0.087], [0.19, 0.087], [0.196, 0.08]], PLATE, t)
	_tube(b, [[0.19, 0.066], [0.39, 0.066]], DEEP, t, 14, true)
	_wrap(b, _cell("cristal"), 0.0735, 0.194, 0.388, t)
	_tube(b, [[0.384, 0.08], [0.39, 0.088], [0.412, 0.088], [0.418, 0.08]], PLATE, t)
	_tube(b, [[0.416, 0.078], [0.436, 0.078]], BLACK, t)
	_tube(b, [[0.434, 0.082], [0.44, 0.087], [0.458, 0.087], [0.466, 0.076]], STEEL, t)
	_tube(b, [[0.464, 0.066], [0.5, 0.066], [0.524, 0.05], [0.532, 0.026]], GREEN, t, 12, true)
	_tube(b, [[0.482, 0.069], [0.492, 0.069]], BLACK, t, 12)
	_tube(b, [[0.528, 0.03], [0.548, 0.03], [0.554, 0.022]], PLATE, t, 8)
	# Tirantes del cristal, válvula y manguera corta.
	for s: float in [-1.0, 1.0]:
		b.slab(Vector3(0.018, 0.25, 0.03), PLATE, _x(Vector3(s * 0.086, 0.29, 0.2)), 0.005)
		b.slab(Vector3(0.012, 0.05, 0.034), STEEL, _x(Vector3(s * 0.092, 0.29, 0.2)), 0.003)
	_hose(b, [Vector3(0.0, 0.545, 0.225), Vector3(0.035, 0.575, 0.225), Vector3(0.082, 0.55, 0.22), Vector3(0.094, 0.45, 0.215)], 0.011, 8)


## Tela rota: cuelga del cinturón por delante de su pierna izquierda.
static func _cloth(b: FacetBuilder) -> void:
	b.slab(Vector3(0.2, 0.02, 0.02), BLACK, _x(Vector3(0, 0.0, 0)), 0.005)
	b.patch(_cell("tela"), 7, 8, func(u: float, v: float) -> Vector3:
		var w := lerpf(0.1, 0.17, v)
		var x := (0.5 - u) * 2.0 * w - 0.05 * v
		var fold := sin(u * 13.0 + v * 1.5) * 0.013 * (0.25 + v)
		return Vector3(x, 0.006 - v * 0.52, -0.012 - 0.03 * sin(v * 2.6) + fold + absf(u - 0.5) * 0.1 * v), Vector3.FORWARD)
	# Otra capa más corta y ladeada por detrás.
	b.patch(_cell("tela"), 4, 4, func(u: float, v: float) -> Vector3:
		return Vector3((0.5 - u) * lerpf(0.17, 0.24, v) - 0.03 - 0.05 * v, -v * 0.44, 0.022 + 0.05 * v + sin(u * 9.0) * 0.012 * v), Vector3.FORWARD)


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder) -> void:
	b.loft([[-0.055, 0.044, 0.048], [-0.02, 0.058, 0.058], [0.03, 0.054, 0.054], [0.055, 0.03, 0.035]], 0.022, SUIT)
	b.loft([[-0.04, 0.046, 0.05], [-0.1, 0.055, 0.058], [-0.18, 0.05, 0.054], [-0.24, 0.038, 0.042]], 0.018, SUIT)
	b.loft([[-0.226, 0.02, 0.05, 0.03], [-0.2, 0.026, 0.06, 0.032], [-0.13, 0.026, 0.062, 0.036], [-0.1, 0.02, 0.054, 0.034]], 0.014, PLATE)
	# Hombrera grande, que se abre hacia abajo.
	b.loft([[0.112, 0.014, 0.042, 0.004], [0.088, 0.034, 0.074, 0.022], [0.0, 0.042, 0.1, 0.066], [-0.09, 0.044, 0.106, 0.098], [-0.118, 0.043, 0.105, 0.104]], 0.026, STEEL)
	b.loft([[-0.158, 0.036, 0.096, 0.112], [-0.146, 0.044, 0.106, 0.112], [-0.118, 0.045, 0.107, 0.104], [-0.112, 0.04, 0.1, 0.102]], 0.026, PLATE)
	var front := _x(Vector3(0.076, -0.02, -0.0965), Vector3(0.05, -0.2, 0.17))
	var side := _x(Vector3(0.108, -0.02, 0.002), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.39, 0, 0))
	b.plate([Vector2(-0.044, -0.092), Vector2(0.034, -0.092), Vector2(0.044, -0.06), Vector2(0.034, 0.05), Vector2(0.01, 0.086), Vector2(-0.03, 0.07), Vector2(-0.046, 0.0)], 0.014, STEEL, front, 0.006)
	b.plate([Vector2(-0.074, -0.094), Vector2(0.074, -0.094), Vector2(0.086, -0.05), Vector2(0.066, 0.07), Vector2(0.036, 0.1), Vector2(-0.036, 0.1), Vector2(-0.066, 0.07), Vector2(-0.086, -0.05)], 0.016, STEEL, side, 0.007)
	_paint(b, "radiacion", 0.06, front * _x(Vector3(0.006, 0.004, -0.0146)))
	_paint(b, "radiacion", 0.106, side * _x(Vector3(0, 0.008, -0.0166)))
	_neon(b, [Vector2(-0.022, 0.066), Vector2(-0.037, 0.0), Vector2(-0.034, -0.05)], 0.011, front * _x(Vector3(0, 0, -0.013)))
	_neon(b, [Vector2(-0.034, -0.062), Vector2(-0.014, -0.082)], 0.011, front * _x(Vector3(0, 0, -0.013)))
	# Franja de peligro en el borde de abajo, por delante y por fuera.
	_hazard(b, Vector2(0.072, 0.03), _x(Vector3(0.107, -0.1325, -0.1085), Vector3(0, 0, 0.12)))
	_hazard(b, Vector2(0.156, 0.034), _x(Vector3(0.158, -0.134, 0.0), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.1, 0, 0)))
	for z in [-0.07, 0.07]:
		b.disc(0.006, 0.019, PLATE, side * _x(Vector3(z * 0.86, -0.078, 0)), 6)


static func _fore(b: FacetBuilder, s: float) -> void:
	b.disc(0.036, 0.086, BLACK, _x(Vector3(0.043, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.loft([[0.0, 0.034, 0.038], [-0.035, 0.046, 0.05], [-0.12, 0.046, 0.05], [-0.2, 0.038, 0.042], [-0.26, 0.03, 0.032]], 0.016, SUIT)
	b.loft([[-0.236, 0.036, 0.04, 0.004], [-0.21, 0.041, 0.046, 0.006], [-0.1, 0.05, 0.056, 0.01], [-0.05, 0.06, 0.064, 0.012], [-0.022, 0.05, 0.054, 0.012]], 0.02, PLATE)
	# Placa de delante con el símbolo y sus dos líneas verdes.
	var face := _x(Vector3(0.008, -0.12, -0.056), Vector3(-0.06, 0, 0))
	b.plate([Vector2(-0.026, -0.095), Vector2(0.026, -0.095), Vector2(0.04, 0.02), Vector2(0.036, 0.09), Vector2(0.012, 0.108), Vector2(-0.036, 0.09), Vector2(-0.04, 0.02)], 0.014, STEEL, face, 0.005)
	_paint(b, "radiacion", 0.042, face * _x(Vector3(0.0, 0.05, -0.0146)))
	_neon(b, [Vector2(0.026, 0.088), Vector2(0.03, 0.03), Vector2(0.018, -0.02), Vector2(0.018, -0.05)], 0.009, face * _x(Vector3(0, 0, -0.013)))
	_neon(b, [Vector2(-0.03, 0.02), Vector2(-0.019, -0.045)], 0.008, face * _x(Vector3(0, 0, -0.013)))
	if s < 0.0:
		_hazard(b, Vector2(0.05, 0.026), face * _x(Vector3(0, -0.077, -0.0146)))
	else:
		_neon(b, [Vector2(-0.018, -0.082), Vector2(0.018, -0.082)], 0.011, face * _x(Vector3(0, 0, -0.013)))
	# Aleta del codo.
	var fin := _x(Vector3(0.06, -0.03, 0.01), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.034, -0.12), Vector2(0.026, -0.12), Vector2(0.04, 0.0), Vector2(0.02, 0.075), Vector2(-0.016, 0.055), Vector2(-0.042, -0.01)], 0.022, STEEL, fin, 0.008)
	_neon(b, [Vector2(0.012, 0.056), Vector2(0.022, 0.0), Vector2(-0.008, -0.04), Vector2(-0.008, -0.1)], 0.011, fin * _x(Vector3(0, 0, -0.021)))
	b.loft([[-0.236, 0.034, 0.038], [-0.258, 0.034, 0.038]], 0.014, BLACK)


static func _hand(b: FacetBuilder, s: float) -> void:
	ProtagonistMesh._hand(b, s)
	var back := _x(Vector3(0.02, -0.006, 0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.03, -0.074), Vector2(0.03, -0.074), Vector2(0.034, -0.03), Vector2(0.022, 0.006), Vector2(-0.022, 0.006), Vector2(-0.034, -0.03)], 0.014, PLATE, back, 0.005)
	_paint(b, "radiacion", 0.044, back * _x(Vector3(0, -0.036, -0.0146)))


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.12, 0.045, 0.055], [-0.06, 0.095, 0.086], [0.0, 0.13, 0.098], [0.05, 0.128, 0.096]], 0.03, SUIT)
	b.loft([[0.05, 0.142, 0.11], [0.058, 0.147, 0.115], [0.088, 0.147, 0.115], [0.095, 0.142, 0.11]], 0.034, BLACK)
	# Placa central en punta, con las líneas verdes en V a los lados.
	var mid := _x(Vector3(0, 0.02, -0.116), Vector3(-0.1, 0, 0))
	b.plate([Vector2(-0.024, -0.15), Vector2(0.024, -0.15), Vector2(0.044, -0.085), Vector2(0.056, 0.03), Vector2(0.044, 0.075), Vector2(-0.044, 0.075), Vector2(-0.056, 0.03), Vector2(-0.044, -0.085)], 0.026, STEEL, mid, 0.009)
	b.slab(Vector3(0.05, 0.012, 0.01), BLACK, mid * _x(Vector3(0, -0.07, -0.024)), 0.002)
	for s: float in [-1.0, 1.0]:
		var v := _x(Vector3(s * 0.084, 0.03, -0.106), Vector3(0, s * -0.3, 0))
		b.plate([Vector2(s * -0.034, -0.09), Vector2(s * -0.008, -0.08), Vector2(s * 0.016, 0.0), Vector2(s * 0.036, 0.055), Vector2(s * 0.012, 0.07), Vector2(s * -0.024, 0.02)], 0.018, PLATE, v, 0.005)
		_neon(b, [Vector2(s * 0.022, 0.056), Vector2(s * -0.008, 0.015), Vector2(s * -0.014, -0.035)], 0.012, v * _x(Vector3(0, 0, -0.017)))
		_neon(b, [Vector2(s * -0.016, -0.05), Vector2(s * -0.02, -0.075)], 0.011, v * _x(Vector3(0, 0, -0.017)))
		# Bolsas con su rayita verde.
		for k in 2:
			var p := _x(Vector3(s * (0.138 + k * 0.034), 0.03, -0.078 + k * 0.068), Vector3(0, s * (-0.5 - k * 0.75), s * -0.04))
			b.slab(Vector3(0.062, 0.115, 0.06), PLATE, p, 0.01)
			b.slab(Vector3(0.068, 0.046, 0.066), STEEL * 0.8, p * _x(Vector3(0, 0.036, 0)), 0.009)
			_neon(b, [Vector2(0, 0.004), Vector2(0, -0.034)], 0.007, p * _x(Vector3(0, 0, -0.031)))
		b.slab(Vector3(0.072, 0.08, 0.03), PLATE, _x(Vector3(s * 0.064, -0.012, 0.106), Vector3(0.12, 0, 0)), 0.009)
	# Bombona de líquido colgada a su izquierda.
	var can := _x(Vector3(-0.118, -0.095, -0.19), Vector3(0.05, 0.25, 0.04))
	b.cable([Vector3(-0.118, 0.05, -0.12), Vector3(-0.118, 0.0, -0.18), Vector3(-0.118, -0.03, -0.19)], 0.006, STEEL, Transform3D.IDENTITY, 5)
	_tube(b, [[-0.056, 0.024], [-0.05, 0.029], [-0.038, 0.029]], STEEL, can, 10)
	_tube(b, [[-0.038, 0.022], [0.03, 0.022]], DEEP, can, 10, true)
	_wrap(b, _cell("cristal"), 0.0255, -0.038, 0.03, can, 10)
	_tube(b, [[0.03, 0.029], [0.044, 0.029], [0.054, 0.018], [0.07, 0.013]], STEEL, can, 10)


static func _leg(b: FacetBuilder, s: float) -> void:
	b.loft([[0.045, 0.05, 0.06], [0.0, 0.074, 0.084, 0.004], [-0.09, 0.086, 0.094, 0.012], [-0.19, 0.08, 0.086, 0.012], [-0.27, 0.064, 0.07, 0.004], [-0.325, 0.05, 0.054]], 0.026, SUIT)
	b.loft([[-0.268, 0.076, 0.084, 0.01], [-0.25, 0.085, 0.093, 0.012], [-0.15, 0.09, 0.099, 0.014], [-0.12, 0.084, 0.092, 0.014]], 0.03, PLATE)
	var thigh := _x(Vector3(0.012, -0.175, -0.088), Vector3(0.02, -0.1, 0))
	b.plate([Vector2(-0.052, -0.075), Vector2(0.052, -0.075), Vector2(0.06, 0.0), Vector2(0.05, 0.075), Vector2(-0.03, 0.085), Vector2(-0.058, 0.02)], 0.018, STEEL, thigh, 0.007)
	_neon(b, [Vector2(-0.024, 0.052), Vector2(-0.044, 0.004)] if s > 0.0 else [Vector2(0.03, 0.05), Vector2(0.044, 0.0)], 0.018, thigh * _x(Vector3(0, 0, -0.017)))
	b.loft([[-0.075, 0.092, 0.1], [-0.052, 0.092, 0.1]], 0.028, BLACK, _x(Vector3(0.008, 0, 0), Vector3(0, 0, -0.1)))
	if s > 0.0:
		# Funda del muslo: placa larga con dos líneas verdes.
		var h := _x(Vector3(0.112, -0.115, -0.03), Vector3(0.04, -0.75, 0.04))
		b.loft([[-0.125, 0.034, 0.018], [-0.105, 0.046, 0.028], [0.07, 0.05, 0.03], [0.095, 0.036, 0.022]], 0.012, PLATE, h)
		b.plate([Vector2(-0.024, -0.09), Vector2(0.024, -0.09), Vector2(0.03, 0.05), Vector2(0.02, 0.076), Vector2(-0.02, 0.076), Vector2(-0.03, 0.05)], 0.012, STEEL, h * _x(Vector3(0, 0, -0.026)), 0.005)
		_neon(b, [Vector2(-0.03, 0.07), Vector2(-0.039, 0.03), Vector2(-0.034, -0.085)], 0.009, h * _x(Vector3(0, 0, -0.028)))
		_neon(b, [Vector2(0.03, 0.07), Vector2(0.039, 0.03), Vector2(0.034, -0.085)], 0.009, h * _x(Vector3(0, 0, -0.028)))
		b.slab(Vector3(0.026, 0.07, 0.036), BLACK, h * _x(Vector3(0.0, 0.115, 0.006), Vector3(0.2, 0, 0)), 0.006)
	else:
		b.slab(Vector3(0.036, 0.12, 0.08), PLATE, _x(Vector3(0.112, -0.13, 0.02), Vector3(0, 0, 0.06)), 0.01)
		b.slab(Vector3(0.042, 0.04, 0.086), STEEL * 0.8, _x(Vector3(0.11, -0.092, 0.02), Vector3(0, 0, 0.06)), 0.008)


static func _shin(b: FacetBuilder, s: float) -> void:
	b.disc(0.042, 0.116, BLACK, _x(Vector3(0.058, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	var knee := _x(Vector3(0, 0.0, -0.046), Vector3(-0.08, 0, 0))
	b.plate([Vector2(-0.034, -0.076), Vector2(0.034, -0.076), Vector2(0.05, -0.02), Vector2(0.05, 0.056), Vector2(0.036, 0.074), Vector2(-0.036, 0.074), Vector2(-0.05, 0.056), Vector2(-0.05, -0.02)], 0.03, PLATE if s > 0.0 else STEEL, knee, 0.01)
	if s > 0.0:
		# Rodillera derecha: raya verde y símbolo.
		_neon(b, [Vector2(-0.024, 0.05), Vector2(0.024, 0.05)], 0.008, knee * _x(Vector3(0, 0, -0.029)))
		_paint(b, "radiacion", 0.058, knee * _x(Vector3(0, -0.006, -0.0306)))
	else:
		b.slab(Vector3(0.042, 0.014, 0.01), BLACK, knee * _x(Vector3(0, 0.046, -0.028)), 0.003)
		b.plate([Vector2(-0.018, -0.06), Vector2(0.018, -0.06), Vector2(0.026, 0.024), Vector2(-0.026, 0.024)], 0.034, PLATE, knee, 0.004)
	b.loft([[-0.03, 0.04, 0.04], [-0.075, 0.056, 0.06, 0, 0.012], [-0.17, 0.06, 0.068, 0, 0.018], [-0.27, 0.05, 0.056, 0, 0.01], [-0.35, 0.042, 0.044], [-0.4, 0.036, 0.038]], 0.022, SUIT)
	b.loft([[-0.38, 0.036, 0.042, 0, -0.006], [-0.34, 0.047, 0.052, 0, -0.004], [-0.19, 0.063, 0.067, 0, 0.004], [-0.115, 0.067, 0.069, 0, 0.004], [-0.085, 0.058, 0.06, 0, 0.006]], 0.024, PLATE)
	# Espinillera: placa central con surcos y líneas verdes quebradas a los dos lados.
	var shin := _x(Vector3(0, -0.23, -0.05), Vector3(0.07, 0, 0))
	b.plate([Vector2(-0.03, -0.15), Vector2(0.03, -0.15), Vector2(0.054, 0.0), Vector2(0.056, 0.08), Vector2(0.03, 0.125), Vector2(-0.03, 0.125), Vector2(-0.056, 0.08), Vector2(-0.054, 0.0)], 0.018, STEEL, shin, 0.007)
	b.plate([Vector2(-0.012, -0.12), Vector2(0.012, -0.12), Vector2(0.02, 0.0), Vector2(0.014, 0.11), Vector2(-0.014, 0.11), Vector2(-0.02, 0.0)], 0.026, PLATE, shin, 0.005)
	for i in 4:
		b.slab(Vector3(0.026, 0.006, 0.006), BLACK, shin * _x(Vector3(0, 0.07 - i * 0.024, -0.0255)), 0.001)
	var on := shin * _x(Vector3(0, 0, -0.017))
	_neon(b, [Vector2(0.036, 0.1), Vector2(0.041, 0.07), Vector2(0.028, 0.03)], 0.013, on)
	_neon(b, [Vector2(-0.036, 0.1), Vector2(-0.041, 0.055), Vector2(-0.034, 0.03)], 0.013, on)
	_neon(b, [Vector2(0.034, -0.02), Vector2(0.018, -0.075), Vector2(0.024, -0.125)], 0.011, on)
	_neon(b, [Vector2(-0.032, -0.05), Vector2(-0.021, -0.12)], 0.011, on)
	var out := _x(Vector3(0.062, -0.13, 0.004), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.03, -0.14), Vector2(0.016, -0.12), Vector2(0.036, 0.0), Vector2(0.03, 0.06), Vector2(-0.014, 0.075), Vector2(-0.036, 0.02)], 0.018, STEEL, out, 0.006)
	_neon(b, [Vector2(0.006, 0.05), Vector2(0.014, -0.01), Vector2(-0.008, -0.05), Vector2(-0.008, -0.1)], 0.011, out * _x(Vector3(0, 0, -0.017)))
	var calf := _x(Vector3(0, -0.185, 0.072), Vector3(0.06, PI, 0))
	b.plate([Vector2(-0.022, -0.13), Vector2(0.022, -0.13), Vector2(0.038, 0.0), Vector2(0.026, 0.08), Vector2(-0.026, 0.08), Vector2(-0.038, 0.0)], 0.018, STEEL, calf, 0.007)
	_neon(b, [Vector2(0, 0.05), Vector2(0, -0.08)], 0.01, calf * _x(Vector3(0, 0, -0.017)))
	b.loft([[-0.4, 0.036, 0.04], [-0.45, 0.034, 0.038]], 0.014, BLACK)


static func _foot(b: FacetBuilder) -> void:
	b.loft([[0.03, 0.038, 0.042], [-0.03, 0.042, 0.048]], 0.016, BLACK)
	for x: float in [-1.0, 1.0]:
		var side := _x(Vector3(x * 0.044, -0.01, 0.004), Vector3(0, -x * PI * 0.5, 0))
		b.plate([Vector2(-0.034, -0.036), Vector2(0.034, -0.036), Vector2(0.04, 0.0), Vector2(0.024, 0.04), Vector2(-0.024, 0.04), Vector2(-0.04, 0.0)], 0.014, STEEL, side, 0.005)
		_neon(b, [Vector2(x * -0.016, 0.022), Vector2(x * 0.016, -0.012)], 0.011, side * _x(Vector3(0, 0, -0.013)))
	b.plate([Vector2(-0.04, -0.022), Vector2(0.04, -0.022), Vector2(0.044, 0.014), Vector2(0.03, 0.026), Vector2(-0.03, 0.026), Vector2(-0.044, 0.014)], 0.016, STEEL, _x(Vector3(0, -0.002, -0.044), Vector3(0.45, 0, 0)), 0.006)
	var lay := _x(Vector3(0, -0.052, 0), Vector3(-PI * 0.5, 0, 0))
	b.loft([[-0.085, 0.034, 0.028, 0, -0.012], [-0.06, 0.045, 0.04, 0, -0.004], [0.0, 0.05, 0.042, 0, 0.0], [0.07, 0.054, 0.032, 0, -0.01], [0.13, 0.05, 0.024, 0, -0.018], [0.155, 0.036, 0.016, 0, -0.024]], 0.014, SUIT, lay)
	# Empeine con su línea verde y puntera facetada.
	var instep := _x(Vector3(0, -0.032, -0.085), Vector3(1.12, 0, 0))
	b.plate([Vector2(-0.038, -0.05), Vector2(0.038, -0.05), Vector2(0.042, 0.012), Vector2(0.028, 0.044), Vector2(-0.028, 0.044), Vector2(-0.042, 0.012)], 0.018, STEEL, instep, 0.007)
	_neon(b, [Vector2(-0.024, 0.016), Vector2(-0.018, -0.026), Vector2(0.018, -0.026), Vector2(0.024, 0.016)], 0.011, instep * _x(Vector3(0, 0, -0.017)))
	b.loft([[0.1, 0.057, 0.027, 0, -0.012], [0.138, 0.054, 0.025, 0, -0.016], [0.17, 0.038, 0.016, 0, -0.023]], 0.013, PLATE, lay)
	_neon(b, [Vector2(-0.024, 0), Vector2(0.024, 0)], 0.01, _x(Vector3(0, -0.047, -0.15), Vector3(1.2, 0, 0)))
	for x: float in [-1.0, 1.0]:
		b.slab(Vector3(0.014, 0.036, 0.09), PLATE, _x(Vector3(x * 0.05, -0.056, 0.03)), 0.005)
		_neon(b, [Vector2(-0.026, 0.004), Vector2(0.02, 0.004)], 0.011, _x(Vector3(x * 0.0565, -0.058, 0.03), Vector3(0, -x * PI * 0.5, 0)))
		_neon(b, [Vector2(-0.02, 0), Vector2(0.018, 0)], 0.009, _x(Vector3(x * 0.055, -0.064, -0.105), Vector3(0, -x * PI * 0.5, 0)))
	b.slab(Vector3(0.09, 0.045, 0.03), STEEL, _x(Vector3(0, -0.05, 0.076)), 0.009)
	b.slab(Vector3(0.106, 0.018, 0.25), BLACK, _x(Vector3(0, -0.091, -0.04)), 0.005)
	for i in 5:
		b.slab(Vector3(0.112, 0.008, 0.016), BLACK, _x(Vector3(0, -0.096, -0.14 + i * 0.05)), 0.002)


# ------------------------------------------------------------------ brazos en primera persona

static func _fp_arm(b: FacetBuilder, s: float) -> void:
	var t := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0))
	var lay := t * _x(Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	b.loft([[0.0, 0.028, 0.026], [0.03, 0.034, 0.032], [0.09, 0.044, 0.038], [0.2, 0.05, 0.044], [0.34, 0.05, 0.046], [0.52, 0.044, 0.042]], 0.015, SUIT, lay)
	b.loft([[-0.012, 0.032, 0.03], [0.008, 0.036, 0.034], [0.024, 0.036, 0.034], [0.034, 0.032, 0.03]], 0.012, BLACK, lay)
	var top := lay * _x(Vector3(0, 0, -0.034))
	b.plate([Vector2(-0.028, 0.045), Vector2(0.028, 0.045), Vector2(0.046, 0.1), Vector2(0.058, 0.27), Vector2(0.044, 0.36), Vector2(-0.044, 0.36), Vector2(-0.058, 0.27), Vector2(-0.046, 0.1)], 0.024, STEEL, top, 0.009)
	var on := top * _x(Vector3(0, 0, -0.0225))
	_paint(b, "radiacion", 0.058, top * _x(Vector3(0, 0.215, -0.0246), Vector3(0, 0, PI)))
	_neon(b, [Vector2(0.03, 0.09), Vector2(0.042, 0.15), Vector2(0.046, 0.26), Vector2(0.034, 0.33)], 0.009, on)
	_neon(b, [Vector2(-0.03, 0.11), Vector2(-0.044, 0.18)], 0.009, on)
	if s < 0.0:
		_hazard(b, Vector2(0.05, 0.026), top * _x(Vector3(0, 0.082, -0.0246), Vector3(0, 0, PI)))
	else:
		_neon(b, [Vector2(-0.018, 0.075), Vector2(0.018, 0.075)], 0.01, on)
	var out := t * _x(Vector3(0.046, 0.0, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(0.055, -0.014), Vector2(0.1, -0.034), Vector2(0.28, -0.038), Vector2(0.37, -0.012), Vector2(0.35, 0.034), Vector2(0.14, 0.038), Vector2(0.07, 0.018)], 0.018, PLATE, out, 0.007)
	_neon(b, [Vector2(0.09, 0.0), Vector2(0.2, 0.0), Vector2(0.24, 0.016), Vector2(0.33, 0.016)], 0.01, out * _x(Vector3(0, 0, -0.017)))
	b.slab(Vector3(0.012, 0.2, 0.05), PLATE, lay * _x(Vector3(-0.052, 0.2, 0)), 0.005)
	b.loft([[0.4, 0.056, 0.05], [0.42, 0.056, 0.05]], 0.016, BLACK, lay)


## Placa negra con el símbolo en el dorso de la mano.
static func _fp_back(b: FacetBuilder) -> void:
	var up := _x(Vector3(0, 0.034, 0), Vector3(PI * 0.5, 0, 0))
	b.plate([Vector2(-0.032, -0.044), Vector2(0.032, -0.044), Vector2(0.036, -0.005), Vector2(0.02, 0.036), Vector2(-0.02, 0.036), Vector2(-0.036, -0.005)], 0.014, PLATE, up, 0.005)
	_paint(b, "radiacion", 0.042, up * _x(Vector3(0, -0.006, -0.0146), Vector3(0, 0, PI)))
