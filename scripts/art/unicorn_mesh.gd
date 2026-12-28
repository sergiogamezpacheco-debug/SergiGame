class_name UnicornMesh
## Skin del unicornio, según la imagen de Sergio: blindaje blanco lila con remates rosas sobre traje negro, casco con
## orejas y cuerno arcoíris, visera negra con dos líneas magenta y un corazón, crines y cola de arcoíris, PMC en el
## peto y pegatinas de corazones, estrellas, arcoíris y unicornio.
##
## Mismas partes y articulaciones que ProtagonistMesh, así que valen todas sus animaciones. No lleva antena: en su
## articulación, que ya se balancea con los movimientos, va la cola (ProtagonistModel).

const PLATE := Color(0.8, 0.765, 0.84)      # blanco lila
const SHADE := Color(0.62, 0.56, 0.69)      # lila de las caras en sombra
const PINK := Color(0.93, 0.36, 0.66)
const SUIT := Color(0.075, 0.073, 0.085)
const BLACK := Color(0.045, 0.043, 0.052)
const METAL := Color(0.5, 0.48, 0.55)
const VISOR := Color(0.012, 0.008, 0.014)
const NEON := Color(1.0, 0.12, 0.72)
const RAINBOW: Array[Color] = [Color(0.96, 0.24, 0.6), Color(0.97, 0.34, 0.42), Color(0.98, 0.58, 0.24), Color(0.97, 0.85, 0.3), Color(0.42, 0.8, 0.42), Color(0.17, 0.66, 0.92), Color(0.42, 0.34, 0.88), Color(0.86, 0.33, 0.85)]

const TEXTURE := "res://assets/textures/skins/unicornio_marcas.png"
## Casillas de la textura (tools/gen_unicornio.py), en píxeles de 1024.
const MARKS := {
	"unicornio": Rect2(24, 16, 300, 466), "arcoiris": Rect2(386, 50, 388, 236), "pmc": Rect2(376, 308, 328, 136),
	"corazon": Rect2(720, 304, 128, 120), "estrella": Rect2(860, 300, 128, 128), "llavero": Rect2(0, 510, 160, 376),
	"banda": Rect2(204, 522, 292, 176),
}

static var _solid: StandardMaterial3D
static var _mark: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.vertex_color_is_srgb = true
		_solid.metallic = 0.05
		_solid.roughness = 0.5
	return _solid


static func mark_material() -> StandardMaterial3D:
	if _mark == null:
		_mark = StandardMaterial3D.new()
		_mark.albedo_texture = load(TEXTURE)
		_mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mark.alpha_scissor_threshold = 0.45
		_mark.roughness = 0.5
	return _mark


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


## Pegatina de ese ancho sobre una cara que mira a -Z. keep: no se refleja en las piezas del lado izquierdo.
static func _paint(b: FacetBuilder, name: String, width: float, xf: Transform3D, keep := false) -> void:
	var r: Rect2 = MARKS[name]
	b.decal(Rect2(r.position / 1024.0, r.size / 1024.0), Vector2(width, width * r.size.y / r.size.x), xf, keep)


## Mechón: hoja curva que nace gruesa y acaba en punta. path = 4 puntos de una curva; side = hacia dónde es ancha.
static func _lock(b: FacetBuilder, path: Array[Vector3], width: float, side: Vector3, col: Color) -> void:
	var rings: Array = []
	var profile := [0.55, 0.95, 1.0, 0.86, 0.6, 0.3, 0.02]
	for i in profile.size():
		var t := float(i) / (profile.size() - 1)
		var p := path[0].bezier_interpolate(path[1], path[2], path[3], t)
		var d := path[0].bezier_derivative(path[1], path[2], path[3], minf(t, 0.98)).normalized()
		var thin := d.cross(side).normalized()
		var wide := thin.cross(d).normalized()
		var w: float = width * float(profile[i])
		var r := PackedVector3Array()
		for k in 6:
			var a := TAU * k / 6
			r.append(p + wide * cos(a) * w + thin * sin(a) * w * 0.42)
		rings.append(r)
	b.skin(rings, col, Transform3D.IDENTITY, [1, 4])


## Construye una parte. Falso si no tiene versión propia y hay que usar la de siempre.
static func build(b: FacetBuilder, name: String) -> bool:
	b.edge_tone = 1.17
	b.swap = {ProtagonistMesh.VIOLET: SUIT, ProtagonistMesh.GREY: SUIT * 1.5, ProtagonistMesh.BLACK: BLACK * 1.5, ProtagonistMesh.GREEN: NEON, ProtagonistMesh.RED: PINK}
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	match name.trim_suffix("_l").trim_suffix("_r"):
		"head": _head(b)
		"torso": _torso(b)
		"antenna": _tail(b)
		"hips": _hips(b)
		"arm": _arm(b, s)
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
	var chin := clampf((0.13 - y) / 0.09, 0.0, 1.0)
	return ProtagonistMesh._round(u * 1.3, y, 0.107 + out - chin * 0.02, 0.122 + 0.018 * (1.0 - absf(u)) + out - chin * 0.012, 0.1)


## Borde de arriba en M: baja en el centro, bajo el corazón de la frente.
static func _visor_top(u: float) -> float:
	return 0.207 + 0.02 * smoothstep(0.0, 0.42, absf(u)) - 0.016 * smoothstep(0.6, 1.0, absf(u))


## Borde de abajo en V, hacia la barbilla.
static func _visor_low(u: float) -> float:
	return 0.068 + 0.062 * smoothstep(0.1, 0.62, absf(u)) + 0.03 * smoothstep(0.62, 1.0, absf(u))


static func _head(b: FacetBuilder) -> void:
	b.loft([[-0.07, 0.056, 0.056], [0.07, 0.052, 0.054]], 0.02, BLACK)
	for y in [-0.04, -0.012, 0.016]:
		b.loft([[y, 0.061, 0.061], [y + 0.014, 0.06, 0.06]], 0.022, SUIT)
	for s: float in [-1.0, 1.0]:
		b.cable([Vector3(s * 0.05, 0.02, -0.052), Vector3(s * 0.058, -0.012, -0.044), Vector3(s * 0.052, -0.045, -0.05)], 0.0026, NEON, Transform3D.IDENTITY, 4, false, true)
	b.skin([ProtagonistMesh._head_ring(0.03, 0.052, 0.085, 0.07), ProtagonistMesh._head_ring(0.09, 0.086, 0.1, 0.094), ProtagonistMesh._head_ring(0.18, 0.1, 0.1, 0.108), ProtagonistMesh._head_ring(0.22, 0.1, 0.1, 0.106)], BLACK)
	# Casco redondeado.
	var rings: Array = []
	for row: Array in [[0.94, 0.0], [1.03, 0.02], [1.03, 0.34], [0.96, 0.64], [0.78, 0.88], [0.48, 1.0], [0.14, 1.03]]:
		var r := PackedVector3Array()
		for i in 16:
			var a := TAU * i / 16
			var f := smoothstep(0.75, 1.4, absf(wrapf(a, -PI, PI)))
			r.append(ProtagonistMesh._round(a, lerpf(lerpf(0.226, 0.075, f), 0.32, row[1]), 0.12 * row[0], 0.131 * row[0], 0.137 * row[0]))
		rings.append(r)
	b.skin(rings, PLATE, Transform3D.IDENTITY, [3, 13])
	# Visera negra con su marco blanco.
	var top: Array[Vector3] = []
	var low: Array[Vector3] = []
	var cols := 14
	for j in 3:
		for i in cols:
			var q: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u := float(c.x) / cols * 2.0 - 1.0
				q.append(_on_visor(u, lerpf(_visor_top(u), _visor_low(u), c.y / 3.0)))
			b._quad(q[0], q[1], q[2], q[3], Vector3(q[0].x, 0, q[0].z), VISOR, false)
	for i in cols + 1:
		var u := float(i) / cols * 2.0 - 1.0
		top.append(_on_visor(u, _visor_top(u) + 0.004, 0.003))
		low.append(_on_visor(u, _visor_low(u), 0.002))
	b.cable(top, 0.009, PLATE, Transform3D.IDENTITY, 5)
	b.cable(low, 0.006, SHADE, Transform3D.IDENTITY, 5)
	# Ceja, mandíbula en dos placas y barbilla.
	b.plate([Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.064, 0.0), Vector2(0.03, -0.012), Vector2(0.0, -0.034), Vector2(-0.03, -0.012), Vector2(-0.064, 0.0)], 0.014, PLATE, _x(Vector3(0, 0.243, -0.126), Vector3(0.36, 0, 0)), 0.005)
	b.plate([Vector2(-0.017, 0.008), Vector2(0.017, 0.008), Vector2(0.0, -0.012)], 0.003, PINK, _x(Vector3(0, 0.234, -0.1435), Vector3(0.36, 0, 0)), 0.001)
	for s: float in [-1.0, 1.0]:
		var jaw: Array = []
		for k in 5:
			var u := s * lerpf(0.16, 1.02, k / 4.0)
			var y0 := _visor_low(u) - 0.002
			var deep := lerpf(0.05, 0.062, k / 4.0)
			var r := PackedVector3Array()
			for c: Vector2 in [Vector2(0, 0.004), Vector2(-0.012, 0.012), Vector2(-deep * 0.7, 0.008), Vector2(-deep, -0.012), Vector2(-deep * 0.7, -0.024), Vector2(0, -0.02)]:
				r.append(_on_visor(u, y0 + c.x, c.y))
			jaw.append(r)
		b.skin(jaw, PLATE, Transform3D.IDENTITY, [1, 2])
		# Orejeras: placa lila con pieza rosa.
		var ear := _x(Vector3(s * 0.112, 0.155, 0.02), Vector3(0, -s * PI * 0.5, 0))
		b.plate([Vector2(-0.03, -0.056), Vector2(0.026, -0.056), Vector2(0.044, -0.026), Vector2(0.044, 0.03), Vector2(0.024, 0.056), Vector2(-0.028, 0.056), Vector2(-0.044, 0.026), Vector2(-0.044, -0.026)], 0.03, PLATE, ear, 0.009)
		b.plate([Vector2(-0.018, -0.032), Vector2(0.016, -0.032), Vector2(0.024, 0.0), Vector2(0.014, 0.032), Vector2(-0.018, 0.032), Vector2(-0.024, 0.0)], 0.035, SHADE, ear, 0.004)
		b.plate([Vector2(-0.01, -0.02), Vector2(0.01, -0.02), Vector2(0.014, 0.004), Vector2(0.0, 0.022), Vector2(-0.014, 0.004)], 0.038, PINK, ear, 0.003)
		# Orejas de punta, con el interior rosa.
		var cat := _x(Vector3(s * 0.07, 0.293, -0.022), Vector3(-0.12, -s * 0.3, -s * 0.24))
		b.skin([PackedVector3Array([Vector3(-0.044, 0, -0.012), Vector3(0.044, 0, -0.012), Vector3(0.036, 0, 0.024), Vector3(-0.036, 0, 0.024)]),
			PackedVector3Array([Vector3(-0.034, 0.05, -0.008), Vector3(0.034, 0.05, -0.008), Vector3(0.024, 0.05, 0.016), Vector3(-0.024, 0.05, 0.016)]),
			PackedVector3Array([Vector3(-0.003, 0.108, 0.004), Vector3(0.003, 0.108, 0.004), Vector3(0.003, 0.108, 0.008), Vector3(-0.003, 0.108, 0.008)])], PLATE, cat, [0, 1, 3])
		b.plate([Vector2(-0.026, 0.0), Vector2(0.026, 0.0), Vector2(0.02, 0.042), Vector2(0.0, 0.082), Vector2(-0.02, 0.042)], 0.004, PINK, cat * _x(Vector3(0, 0.008, -0.0095), Vector3(-0.09, 0, 0)), 0.002)
		# Líneas de los ojos: bajan hacia el centro.
		var line: Array[Vector3] = []
		for p: Vector2 in [Vector2(0.84, 0.196), Vector2(0.62, 0.183), Vector2(0.44, 0.162), Vector2(0.3, 0.15), Vector2(0.17, 0.148)]:
			line.append(_on_visor(s * p.x, p.y, 0.0035))
		b.cable(line, 0.003, NEON, Transform3D.IDENTITY, 4, false, true)
	# Corazón en el ojo izquierdo y pegatinas del casco.
	var eye := _on_visor(-0.52, 0.174, 0.002)
	b.plate(_heart(0.0125), 0.005, NEON, _x(eye, Vector3(0, atan2(-eye.x, -eye.z), 0)) * _x(Vector3(0, 0, -0.002)), 0.001, true)
	b.plate(_heart(0.009), 0.0014, PINK, _x(Vector3(0.062, 0.268, -0.103), Vector3(0.7, -0.55, 0)), 0.0004)
	_paint(b, "estrella", 0.026, _x(Vector3(-0.064, 0.271, -0.104), Vector3(0.7, 0.55, 0)))
	# Cuerno: seis franjas, de la punta rosa a la base morada.
	var horn := _x(Vector3(0, 0.29, -0.07), Vector3(-0.3, 0, 0))
	b.loft([[-0.012, 0.036, 0.036], [0.01, 0.032, 0.032]], 0.014, SHADE, horn)
	var tones: Array[Color] = [RAINBOW[6], RAINBOW[5], RAINBOW[4], RAINBOW[3], RAINBOW[2], RAINBOW[0]]
	for i in 6:
		var y0 := i * 0.03
		var r0 := lerpf(0.029, 0.004, i / 6.0)
		var r1 := lerpf(0.029, 0.004, (i + 1) / 6.0)
		b.loft([[y0, r0, r0], [y0 + 0.024, r1 + 0.0035, r1 + 0.0035], [y0 + 0.03, r1, r1]], r1 * 0.55, tones[i], horn)
	# Crines: nacen en la cresta y bajan por la nuca.
	for i in 8:
		var a := lerpf(0.0, 2.0, i / 7.0)
		var out := Vector3(0, cos(a), sin(a))
		var root := Vector3(0, 0.19 + cos(a) * 0.112, 0.0 + sin(a) * 0.118)
		for k in 3:
			var x := (k - 1) * 1.0
			var far := 0.285 - 0.018 * absf(x) - 0.006 * i + (0.02 if (i + k) % 2 == 0 else 0.0)
			var tip := root + out * far * 0.42 + Vector3(x * 0.06 - 0.085, -0.075 - 0.014 * i, far * 0.92)
			_lock(b, [root + Vector3(x * 0.026, 0, 0), root + out * 0.075 + Vector3(x * 0.04, 0, 0.02), root + out * 0.12 + Vector3(x * 0.055, -0.005, far * 0.5), tip + Vector3(0, 0.03, 0)], 0.03, Vector3(0.35 * x, 1, -0.2).normalized(), RAINBOW[i])


static func _heart(r: float) -> Array:
	var o := []
	for i in 14:
		var t := TAU * (i + 0.5) / 14
		o.append(Vector2(pow(sin(t), 3) * 16.0, 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) / 16.0 * r)
	return o


# ------------------------------------------------------------------ torso

static func _torso(b: FacetBuilder) -> void:
	b.loft([[-0.05, 0.108, 0.085], [0.03, 0.106, 0.084], [0.1, 0.12, 0.092], [0.15, 0.14, 0.1]], 0.034, SUIT)
	for i in 3:
		b.loft([[-0.03 + i * 0.042, 0.112, 0.089], [-0.01 + i * 0.042, 0.112, 0.089]], 0.034, BLACK)
	b.loft([[0.12, 0.135, 0.098], [0.2, 0.162, 0.112], [0.34, 0.178, 0.116], [0.43, 0.158, 0.104], [0.49, 0.1, 0.08]], 0.038, SUIT)
	b.plate([Vector2(-0.12, 0.1), Vector2(0.12, 0.1), Vector2(0.16, 0.16), Vector2(0.165, 0.3), Vector2(0.14, 0.43), Vector2(-0.14, 0.43), Vector2(-0.165, 0.3), Vector2(-0.16, 0.16)], 0.03, BLACK, _x(Vector3(0, 0, -0.104)), 0.01)
	# Placa de arriba con corazón y placa hexagonal con PMC.
	var up := _x(Vector3(0, 0.398, -0.13), Vector3(-0.12, 0, 0))
	b.plate([Vector2(-0.056, -0.04), Vector2(0.056, -0.04), Vector2(0.066, -0.026), Vector2(0.064, 0.034), Vector2(0.054, 0.044), Vector2(-0.054, 0.044), Vector2(-0.064, 0.034), Vector2(-0.066, -0.026)], 0.024, PLATE, up, 0.008)
	_paint(b, "corazon", 0.036, up * _x(Vector3(0.022, 0.002, -0.0246)))
	b.plate([Vector2(-0.008, -0.018), Vector2(0.008, -0.022), Vector2(0.01, 0.016), Vector2(-0.006, 0.02)], 0.003, PINK, up * _x(Vector3(-0.044, 0.006, -0.0235)), 0.001)
	var chest := _x(Vector3(0, 0.3, -0.136), Vector3(0.03, 0, 0))
	b.plate([Vector2(-0.052, -0.056), Vector2(0.052, -0.056), Vector2(0.08, -0.034), Vector2(0.118, -0.022), Vector2(0.136, 0.022), Vector2(0.1, 0.034), Vector2(0.078, 0.054), Vector2(-0.078, 0.054), Vector2(-0.1, 0.034), Vector2(-0.136, 0.022), Vector2(-0.118, -0.022), Vector2(-0.08, -0.034)], 0.03, PLATE, chest, 0.008)
	_paint(b, "pmc", 0.088, chest * _x(Vector3(0, 0.017, -0.0306)))
	_paint(b, "corazon", 0.026, chest * _x(Vector3(0, -0.026, -0.0306)))
	# Tres portacargadores blancos.
	for i in 3:
		var p := _x(Vector3((i - 1) * 0.068, 0.185, -0.146), Vector3(0, (i - 1) * -0.16, 0))
		b.slab(Vector3(0.066, 0.11, 0.03), BLACK, p, 0.007)
		b.plate([Vector2(-0.024, -0.046), Vector2(0.024, -0.046), Vector2(0.026, 0.04), Vector2(0.018, 0.048), Vector2(-0.018, 0.048), Vector2(-0.026, 0.04)], 0.024, PLATE, p * _x(Vector3(0, 0, -0.006)), 0.006)
		if i == 1:
			_paint(b, "corazon", 0.027, p * _x(Vector3(0, -0.012, -0.0306)))
		else:
			b.slab(Vector3(0.011, 0.034, 0.005), NEON * 0.85, p * _x(Vector3(0, 0.0, -0.0315)), 0.002)
			b.slab(Vector3(0.004, 0.022, 0.007), PLATE, p * _x(Vector3(0, 0.0, -0.0315)), 0.001)
	for s: float in [-1.0, 1.0]:
		# Tirantes con pegatina, cierre negro del hombro y placa de detrás.
		var strap := _x(Vector3(s * 0.112, 0.422, -0.13), Vector3(-0.2, s * 0.12, s * 0.16))
		b.plate([Vector2(-0.032, -0.07), Vector2(0.032, -0.07), Vector2(0.038, -0.04), Vector2(0.036, 0.064), Vector2(-0.036, 0.064), Vector2(-0.038, -0.04)], 0.024, PLATE, strap, 0.007)
		if s > 0.0:
			_paint(b, "estrella", 0.04, strap * _x(Vector3(0, -0.028, -0.0246)))
		else:
			_paint(b, "arcoiris", 0.068, strap * _x(Vector3(0, -0.036, -0.0246)))
			_paint(b, "corazon", 0.026, strap * _x(Vector3(0.004, 0.028, -0.0246)))
		b.slab(Vector3(0.076, 0.028, 0.17), PLATE, _x(Vector3(s * 0.116, 0.497, -0.005), Vector3(0, 0, s * -0.22)), 0.009)
		b.slab(Vector3(0.05, 0.016, 0.034), PINK, _x(Vector3(s * 0.118, 0.511, -0.045), Vector3(0, 0, s * -0.22)), 0.004)
		b.slab(Vector3(0.066, 0.13, 0.024), PLATE, _x(Vector3(s * 0.12, 0.44, 0.11), Vector3(0.36, 0, s * 0.14)), 0.008)
		# Costado en diagonal: franja rosa sobre placa blanca con estrella.
		var rib := _x(Vector3(s * 0.148, 0.238, -0.114), Vector3(0, s * -0.5, 0))
		b.plate([Vector2(s * -0.03, -0.075), Vector2(s * 0.02, -0.055), Vector2(s * 0.05, 0.05), Vector2(s * 0.034, 0.066), Vector2(s * -0.052, -0.04)], 0.026, PLATE, rib, 0.006)
		b.plate([Vector2(s * -0.066, -0.026), Vector2(s * -0.05, -0.044), Vector2(s * 0.036, 0.062), Vector2(s * 0.024, 0.08)], 0.03, PINK, rib, 0.004)
		_paint(b, "estrella", 0.028, rib * _x(Vector3(s * 0.012, -0.022, -0.0266)))
		b.slab(Vector3(0.034, 0.16, 0.14), SHADE, _x(Vector3(s * 0.168, 0.22, 0.026), Vector3(0, 0, s * -0.12)), 0.01)
		b.slab(Vector3(0.038, 0.02, 0.146), PINK, _x(Vector3(s * 0.17, 0.27, 0.026), Vector3(0, 0, s * -0.12)), 0.004)
	# Cuello del traje.
	var c1: Array = []
	for i in 10:
		var a := TAU * i / 10
		c1.append(Vector3(sin(a) * 0.092, 0.485 - 0.012 * cos(a), -cos(a) * 0.088))
	b.cable(c1, 0.03, BLACK, Transform3D.IDENTITY, 6, true)
	# Espalda (la imagen no la enseña): placa blanca con un arcoíris y los mismos remates.
	var back := _x(Vector3(0, 0.33, 0.112), Vector3(0, PI, 0))
	b.plate([Vector2(-0.1, -0.125), Vector2(0.1, -0.125), Vector2(0.152, -0.06), Vector2(0.158, 0.06), Vector2(0.118, 0.125), Vector2(-0.118, 0.125), Vector2(-0.158, 0.06), Vector2(-0.152, -0.06)], 0.046, PINK, back, 0.012)
	b.plate([Vector2(-0.09, -0.108), Vector2(0.09, -0.108), Vector2(0.134, -0.052), Vector2(0.138, 0.054), Vector2(0.104, 0.108), Vector2(-0.104, 0.108), Vector2(-0.138, 0.054), Vector2(-0.134, -0.052)], 0.054, PLATE, back, 0.006)
	_paint(b, "arcoiris", 0.17, back * _x(Vector3(0, -0.018, -0.0546)))
	b.slab(Vector3(0.2, 0.06, 0.04), BLACK, _x(Vector3(0, 0.165, 0.118)), 0.01)
	b.slab(Vector3(0.09, 0.006, 0.004), NEON, _x(Vector3(0, 0.165, 0.14)), 0.001)


## Cola de arcoíris. Nace detrás del cinturón, sube un poco y cae: la rosa por fuera y la morada por dentro.
static func _tail(b: FacetBuilder) -> void:
	b.loft([[-0.02, 0.03, 0.026], [0.02, 0.026, 0.022]], 0.01, SUIT, _x(Vector3(0, 0, 0.0), Vector3(PI * 0.5, 0, 0)))
	for i in 8:
		var f := i / 7.0
		for k in 2:
			var x := (k * 2 - 1) * (0.018 + 0.006 * sin(f * PI))
			var root := Vector3(x * 0.4, 0.012 - f * 0.024, 0.01)
			var bow := lerpf(0.36, 0.13, f)
			var drop := lerpf(-0.5, -0.66, sin(f * PI * 0.8)) + 0.035 * k
			_lock(b, [root, Vector3(x - 0.05, lerpf(0.13, 0.03, f), bow * 0.55), Vector3(x * 1.7 - 0.24 * (1.15 - 0.4 * f), drop * 0.5, bow * 1.15), Vector3(x * 1.2 - 0.19 - 0.05 * (1.0 - f), drop, bow * 0.72 + 0.03 * k)], 0.044, Vector3(0.0, 0.5, 1).normalized(), RAINBOW[i])


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder, s: float) -> void:
	b.loft([[-0.055, 0.044, 0.048], [-0.02, 0.058, 0.058], [0.03, 0.054, 0.054], [0.055, 0.03, 0.035]], 0.022, SUIT)
	b.loft([[-0.04, 0.046, 0.05], [-0.1, 0.055, 0.058], [-0.18, 0.05, 0.054], [-0.24, 0.038, 0.042]], 0.018, SUIT)
	# Pieza blanca y rosa entre el pecho y la hombrera, y placa del bíceps.
	b.plate([Vector2(-0.03, -0.06), Vector2(-0.008, -0.08), Vector2(0.026, -0.01), Vector2(0.028, 0.04), Vector2(0.004, 0.058), Vector2(-0.024, 0.036)], 0.014, PLATE, _x(Vector3(-0.012, 0.0, -0.056), Vector3(0, 0.12, 0)), 0.005)
	b.plate([Vector2(-0.024, -0.056), Vector2(-0.008, -0.068), Vector2(0.016, -0.012), Vector2(0.0, -0.002)], 0.017, PINK, _x(Vector3(-0.012, 0.0, -0.056), Vector3(0, 0.12, 0)), 0.003)
	b.loft([[-0.225, 0.02, 0.05, 0.034], [-0.2, 0.026, 0.06, 0.036], [-0.13, 0.026, 0.062, 0.04], [-0.1, 0.02, 0.054, 0.036]], 0.014, PLATE if s > 0.0 else PINK)
	# Hombrera grande, que se abre hacia abajo, con el borde rosa.
	b.loft([[0.112, 0.014, 0.042, 0.004], [0.088, 0.034, 0.074, 0.022], [0.0, 0.042, 0.1, 0.066], [-0.09, 0.044, 0.106, 0.098], [-0.118, 0.043, 0.105, 0.104]], 0.026, PLATE)
	b.loft([[-0.152, 0.036, 0.096, 0.11], [-0.142, 0.046, 0.108, 0.11], [-0.118, 0.047, 0.109, 0.104], [-0.112, 0.04, 0.1, 0.102]], 0.026, PINK)
	b.loft([[0.1, 0.02, 0.05, 0.008], [0.118, 0.018, 0.044, 0.004]], 0.014, PINK)
	# Cara de delante y cara de fuera: arcoíris y corazón a su derecha, unicornio a su izquierda.
	var front := _x(Vector3(0.076, -0.02, -0.0965), Vector3(0.05, -0.2, 0.17))
	var side := _x(Vector3(0.108, -0.02, 0.002), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.39, 0, 0))
	b.plate([Vector2(-0.044, -0.092), Vector2(0.034, -0.092), Vector2(0.044, -0.06), Vector2(0.034, 0.05), Vector2(0.01, 0.086), Vector2(-0.03, 0.07), Vector2(-0.046, 0.0)], 0.014, PLATE, front, 0.006)
	b.plate([Vector2(-0.074, -0.094), Vector2(0.074, -0.094), Vector2(0.086, -0.05), Vector2(0.066, 0.07), Vector2(0.036, 0.1), Vector2(-0.036, 0.1), Vector2(-0.066, 0.07), Vector2(-0.086, -0.05)], 0.016, PLATE, side, 0.007)
	if s > 0.0:
		_paint(b, "arcoiris", 0.086, front * _x(Vector3(-0.002, 0.012, -0.0146)))
		_paint(b, "corazon", 0.032, front * _x(Vector3(-0.004, -0.058, -0.0146)))
		_paint(b, "arcoiris", 0.136, side * _x(Vector3(0, 0.012, -0.0166)))
		_paint(b, "corazon", 0.042, side * _x(Vector3(0, -0.062, -0.0166)))
	else:
		_paint(b, "unicornio", 0.076, front * _x(Vector3(-0.004, -0.016, -0.0146)), true)
		_paint(b, "unicornio", 0.108, side * _x(Vector3(0, -0.002, -0.0166)), true)


static func _fore(b: FacetBuilder, s: float) -> void:
	b.disc(0.036, 0.086, BLACK, _x(Vector3(0.043, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.loft([[0.0, 0.034, 0.038], [-0.035, 0.046, 0.05], [-0.12, 0.046, 0.05], [-0.2, 0.038, 0.042], [-0.26, 0.03, 0.032]], 0.016, SUIT)
	# Brazal blanco, ancho en el codo, y aleta rosa por fuera.
	b.loft([[-0.232, 0.036, 0.04, 0.004], [-0.21, 0.041, 0.046, 0.006], [-0.1, 0.05, 0.056, 0.01], [-0.05, 0.06, 0.064, 0.012], [-0.022, 0.05, 0.054, 0.012]], 0.02, PLATE)
	b.loft([[-0.236, 0.039, 0.043, 0.004], [-0.224, 0.04, 0.045, 0.005]], 0.018, PINK)
	b.plate([Vector2(-0.018, -0.11), Vector2(0.02, -0.075), Vector2(0.034, 0.03), Vector2(0.012, 0.012), Vector2(-0.008, 0.045), Vector2(-0.036, 0.0), Vector2(-0.034, -0.07)], 0.022, PINK, _x(Vector3(0.064, -0.015, 0.018), Vector3(0, -PI * 0.5, 0)), 0.007)
	var face := _x(Vector3(0.008, -0.12, -0.056), Vector3(-0.06, 0, 0))
	b.plate([Vector2(-0.026, -0.095), Vector2(0.026, -0.095), Vector2(0.038, 0.02), Vector2(0.034, 0.075), Vector2(-0.034, 0.075), Vector2(-0.038, 0.02)], 0.012, PLATE, face, 0.005)
	var out := _x(Vector3(0.056, -0.15, 0.004), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(-0.1, 0, 0))
	if s > 0.0:
		_paint(b, "estrella", 0.03, face * _x(Vector3(0, 0.034, -0.0126)))
		_paint(b, "corazon", 0.034, face * _x(Vector3(0, -0.05, -0.0126)))
		_paint(b, "corazon", 0.036, out * _x(Vector3(0, -0.02, -0.002)))
	else:
		_paint(b, "banda", 0.056, face * _x(Vector3(0, 0.008, -0.0126), Vector3(0, 0, 0.35)))
		_paint(b, "corazon", 0.026, face * _x(Vector3(0, -0.058, -0.0126)))
		_paint(b, "banda", 0.066, out * _x(Vector3(0, 0.0, -0.002), Vector3(0, 0, 0.3)))
	b.loft([[-0.236, 0.034, 0.038], [-0.258, 0.034, 0.038]], 0.014, BLACK)


static func _hand(b: FacetBuilder, s: float) -> void:
	ProtagonistMesh._hand(b, s)
	var back := _x(Vector3(0.02, -0.006, 0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.03, -0.074), Vector2(0.03, -0.074), Vector2(0.034, -0.03), Vector2(0.022, 0.006), Vector2(-0.022, 0.006), Vector2(-0.034, -0.03)], 0.014, PLATE, back, 0.005)
	_paint(b, "corazon", 0.036, back * _x(Vector3(0, -0.034, -0.0146)))


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.12, 0.045, 0.055], [-0.06, 0.095, 0.086], [0.0, 0.13, 0.098], [0.05, 0.128, 0.096]], 0.03, SUIT)
	# Placa central larga con corazón, y remates rosas en V.
	var mid := _x(Vector3(0, 0, -0.1), Vector3(-0.1, 0, 0))
	b.plate([Vector2(-0.024, -0.15), Vector2(0.024, -0.15), Vector2(0.034, -0.11), Vector2(0.05, 0.03), Vector2(0.044, 0.05), Vector2(-0.044, 0.05), Vector2(-0.05, 0.03), Vector2(-0.034, -0.11)], 0.026, PLATE, mid, 0.009)
	_paint(b, "corazon", 0.044, mid * _x(Vector3(0, -0.004, -0.0266)))
	b.loft([[0.05, 0.142, 0.11], [0.058, 0.147, 0.115], [0.088, 0.147, 0.115], [0.095, 0.142, 0.11]], 0.034, BLACK)
	for s: float in [-1.0, 1.0]:
		b.plate([Vector2(s * -0.03, -0.06), Vector2(s * -0.018, -0.07), Vector2(s * 0.03, 0.02), Vector2(s * 0.034, 0.05), Vector2(s * 0.002, 0.036), Vector2(s * -0.022, -0.01)], 0.016, PINK, _x(Vector3(s * 0.082, 0.012, -0.092), Vector3(0, s * -0.25, 0)), 0.004)
		# Bolsas negras con la línea de luz.
		var p := _x(Vector3(s * 0.148, 0.018, -0.066), Vector3(0, s * -0.42, s * -0.05))
		b.slab(Vector3(0.082, 0.115, 0.07), BLACK * 1.4, p, 0.011)
		b.slab(Vector3(0.088, 0.05, 0.076), SUIT * 1.3, p * _x(Vector3(0, 0.034, 0)), 0.01)
		b.cable([Vector3(-0.026, 0.012, -0.04), Vector3(-0.024, -0.004, -0.04), Vector3(0.024, -0.004, -0.04), Vector3(0.026, 0.012, -0.04)], 0.0026, NEON, p, 4, false, true)
		b.slab(Vector3(0.05, 0.09, 0.07), BLACK * 1.4, _x(Vector3(s * 0.172, 0.022, 0.03), Vector3(0, 0, s * -0.05)), 0.01)
		b.slab(Vector3(0.072, 0.08, 0.03), PLATE, _x(Vector3(s * 0.064, -0.012, 0.106), Vector3(0.12, 0, 0)), 0.009)


static func _leg(b: FacetBuilder, s: float) -> void:
	b.loft([[0.045, 0.05, 0.06], [0.0, 0.074, 0.084, 0.004], [-0.09, 0.086, 0.094, 0.012], [-0.19, 0.08, 0.086, 0.012], [-0.27, 0.064, 0.07, 0.004], [-0.325, 0.05, 0.054]], 0.026, SUIT)
	# Placa de la cadera, por fuera, y muslera que envuelve el muslo con su franja rosa en diagonal.
	b.plate([Vector2(-0.044, -0.04), Vector2(0.036, -0.046), Vector2(0.05, 0.0), Vector2(0.03, 0.05), Vector2(-0.03, 0.05), Vector2(-0.05, 0.01)], 0.02, PLATE, _x(Vector3(0.076, -0.025, -0.036), Vector3(0, -1.0, 0)), 0.008)
	b.loft([[-0.268, 0.078, 0.086, 0.01], [-0.25, 0.088, 0.096, 0.012], [-0.226, 0.092, 0.1, 0.013], [-0.13, 0.094, 0.103, 0.015], [-0.108, 0.086, 0.094, 0.015]], 0.03, PLATE)
	b.loft([[-0.236, 0.0935, 0.1015, 0.013], [-0.23, 0.0935, 0.1015, 0.013]], 0.03, SHADE)
	var thigh := _x(Vector3(0.016, -0.14, -0.09), Vector3(0.02, -0.12, 0))
	b.plate([Vector2(-0.056, -0.085), Vector2(0.06, -0.085), Vector2(0.066, -0.01), Vector2(0.062, 0.085), Vector2(0.04, 0.094), Vector2(-0.062, -0.006)], 0.02, PLATE, thigh, 0.006)
	b.plate([Vector2(-0.066, -0.02), Vector2(-0.06, 0.004), Vector2(0.044, 0.106), Vector2(0.064, 0.09), Vector2(0.058, 0.076)], 0.024, PINK, thigh, 0.004)
	if s > 0.0:
		_paint(b, "corazon", 0.042, thigh * _x(Vector3(-0.004, -0.044, -0.0206)))
		_paint(b, "estrella", 0.032, thigh * _x(Vector3(0.038, 0.016, -0.0206)))
		# Llavero del unicornio, colgado del cinturón; se ve por los dos lados.
		var key := _x(Vector3(-0.036, 0.0, -0.122), Vector3(0.06, 0.1, 0))
		_paint(b, "llavero", 0.05, key)
		_paint(b, "llavero", 0.05, key * _x(Vector3(0, 0, 0.001), Vector3(0, PI, 0)))
		# Funda negra con pieza rosa y línea de luz.
		var h := _x(Vector3(0.122, -0.15, -0.004), Vector3(0.08, 0, 0.05))
		b.loft([[-0.12, 0.02, 0.04], [-0.1, 0.028, 0.054], [0.03, 0.033, 0.066], [0.08, 0.03, 0.06], [0.092, 0.022, 0.048]], 0.013, BLACK * 1.4, h)
		b.slab(Vector3(0.02, 0.056, 0.06), PINK, h * _x(Vector3(0.03, 0.03, -0.012)), 0.006)
		b.slab(Vector3(0.05, 0.05, 0.016), PINK, h * _x(Vector3(0.002, 0.03, -0.062)), 0.005)
		b.slab(Vector3(0.004, 0.07, 0.006), NEON, h * _x(Vector3(0.0, -0.045, -0.062)), 0.001)
		b.slab(Vector3(0.026, 0.085, 0.038), METAL * 0.5, h * _x(Vector3(0.002, 0.105, 0.036), Vector3(0.35, 0, 0)), 0.007)
	else:
		_paint(b, "arcoiris", 0.112, thigh * _x(Vector3(0.004, -0.038, -0.0206)))
		_paint(b, "corazon", 0.04, _x(Vector3(0.076, -0.025, -0.036), Vector3(0, -1.0, 0)) * _x(Vector3(-0.004, 0.0, -0.0206)))
		b.plate([Vector2(-0.03, -0.08), Vector2(0.024, -0.08), Vector2(0.036, 0.0), Vector2(0.02, 0.06), Vector2(-0.03, 0.03)], 0.018, PINK, _x(Vector3(0.104, -0.17, -0.02), Vector3(0, -PI * 0.5, 0)), 0.006)
		b.slab(Vector3(0.034, 0.12, 0.07), BLACK * 1.4, _x(Vector3(0.118, -0.13, 0.04), Vector3(0, 0, 0.06)), 0.01)


static func _shin(b: FacetBuilder, s: float) -> void:
	b.disc(0.042, 0.116, BLACK, _x(Vector3(0.058, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	# Rodillera con corazón.
	var knee := _x(Vector3(0, 0.0, -0.046), Vector3(-0.08, 0, 0))
	b.plate([Vector2(-0.032, -0.066), Vector2(0.032, -0.066), Vector2(0.048, -0.02), Vector2(0.046, 0.05), Vector2(0.034, 0.058), Vector2(-0.034, 0.058), Vector2(-0.046, 0.05), Vector2(-0.048, -0.02)], 0.03, PLATE, knee, 0.01)
	_paint(b, "corazon", 0.042, knee * _x(Vector3(0, 0.0, -0.0306)))
	b.plate([Vector2(-0.024, -0.03), Vector2(0.024, -0.03), Vector2(0.03, 0.024), Vector2(-0.03, 0.024)], 0.024, BLACK, _x(Vector3(0, -0.088, -0.048)), 0.006)
	b.slab(Vector3(0.024, 0.004, 0.004), NEON, _x(Vector3(0, -0.09, -0.0725)), 0.001)
	b.loft([[-0.03, 0.04, 0.04], [-0.075, 0.056, 0.06, 0, 0.012], [-0.17, 0.06, 0.068, 0, 0.018], [-0.27, 0.05, 0.056, 0, 0.01], [-0.35, 0.042, 0.044], [-0.4, 0.036, 0.038]], 0.022, SUIT)
	# Espinillera blanca que envuelve la pierna y acaba en punta, con aletas rosas.
	b.loft([[-0.365, 0.034, 0.04, 0, -0.006], [-0.33, 0.046, 0.05, 0, -0.004], [-0.19, 0.062, 0.066, 0, 0.004], [-0.115, 0.066, 0.068, 0, 0.004], [-0.085, 0.058, 0.06, 0, 0.006]], 0.024, PLATE)
	var shin := _x(Vector3(0, -0.23, -0.048), Vector3(0.07, 0, 0))
	b.plate([Vector2(-0.012, -0.17), Vector2(0.012, -0.17), Vector2(0.032, -0.1), Vector2(0.05, 0.03), Vector2(0.044, 0.095), Vector2(0.026, 0.115), Vector2(-0.026, 0.115), Vector2(-0.044, 0.095), Vector2(-0.05, 0.03), Vector2(-0.032, -0.1)], 0.024, PLATE, shin, 0.009)
	if s > 0.0:
		_paint(b, "banda", 0.062, shin * _x(Vector3(0.006, 0.026, -0.0246), Vector3(0, 0, 0.18)))
		_paint(b, "corazon", 0.032, shin * _x(Vector3(0.012, 0.085, -0.0246)))
		_paint(b, "corazon", 0.034, shin * _x(Vector3(-0.002, -0.048, -0.0246)))
	else:
		_paint(b, "banda", 0.092, shin * _x(Vector3(0.0, -0.006, -0.0246), Vector3(0, 0, 0.62)))
		_paint(b, "corazon", 0.036, shin * _x(Vector3(-0.01, 0.078, -0.0246)))
		_paint(b, "corazon", 0.027, shin * _x(Vector3(0.006, -0.082, -0.0246)))
	b.plate([Vector2(-0.02, -0.15), Vector2(0.008, -0.12), Vector2(0.03, 0.0), Vector2(0.024, 0.06), Vector2(-0.006, 0.075), Vector2(-0.028, 0.02)], 0.014, PINK, _x(Vector3(0.062, -0.13, 0.0), Vector3(0, -PI * 0.5, 0)), 0.005)
	b.plate([Vector2(-0.02, -0.13), Vector2(0.02, -0.13), Vector2(0.036, 0.0), Vector2(0.024, 0.08), Vector2(-0.024, 0.08), Vector2(-0.036, 0.0)], 0.018, PINK, _x(Vector3(0, -0.185, 0.072), Vector3(0.06, PI, 0)), 0.007)
	b.loft([[-0.4, 0.036, 0.04], [-0.45, 0.034, 0.038]], 0.014, BLACK)
	b.slab(Vector3(0.004, 0.06, 0.004), NEON, _x(Vector3(0, -0.405, -0.0405)), 0.001)


static func _foot(b: FacetBuilder) -> void:
	b.loft([[0.03, 0.038, 0.042], [-0.03, 0.042, 0.048]], 0.016, BLACK)
	# Tobillera rosa en punta por los lados.
	for x: float in [-1.0, 1.0]:
		b.plate([Vector2(-0.03, -0.03), Vector2(0.03, -0.03), Vector2(0.036, 0.0), Vector2(x * -0.026, 0.055), Vector2(-0.036, 0.0)], 0.012, PINK, _x(Vector3(x * 0.042, -0.006, 0.0), Vector3(0, -x * PI * 0.5, 0)), 0.004)
	b.plate([Vector2(-0.04, -0.022), Vector2(0.04, -0.022), Vector2(0.044, 0.014), Vector2(0.03, 0.024), Vector2(-0.03, 0.024), Vector2(-0.044, 0.014)], 0.016, PINK, _x(Vector3(0, -0.004, -0.044), Vector3(0.45, 0, 0)), 0.006)
	var lay := _x(Vector3(0, -0.052, 0), Vector3(-PI * 0.5, 0, 0))
	b.loft([[-0.085, 0.034, 0.028, 0, -0.012], [-0.06, 0.045, 0.04, 0, -0.004], [0.0, 0.05, 0.042, 0, 0.0], [0.07, 0.054, 0.032, 0, -0.01], [0.13, 0.05, 0.024, 0, -0.018], [0.155, 0.036, 0.016, 0, -0.024]], 0.014, SUIT, lay)
	# Empeine blanco con corazón, puntera y talón rosas.
	var instep := _x(Vector3(0, -0.032, -0.085), Vector3(1.12, 0, 0))
	b.plate([Vector2(-0.036, -0.045), Vector2(0.036, -0.045), Vector2(0.04, 0.012), Vector2(0.028, 0.044), Vector2(-0.028, 0.044), Vector2(-0.04, 0.012)], 0.016, PLATE, instep, 0.007)
	_paint(b, "corazon", 0.036, instep * _x(Vector3(0, -0.002, -0.0166)))
	b.loft([[0.1, 0.057, 0.027, 0, -0.012], [0.138, 0.054, 0.025, 0, -0.016], [0.17, 0.038, 0.016, 0, -0.023]], 0.013, PINK, lay)
	for x: float in [-1.0, 1.0]:
		b.slab(Vector3(0.014, 0.036, 0.09), PLATE, _x(Vector3(x * 0.05, -0.056, 0.03)), 0.005)
	b.slab(Vector3(0.09, 0.045, 0.03), PINK, _x(Vector3(0, -0.05, 0.076)), 0.009)
	b.slab(Vector3(0.106, 0.018, 0.25), BLACK, _x(Vector3(0, -0.091, -0.04)), 0.005)
	for i in 5:
		b.slab(Vector3(0.112, 0.008, 0.016), BLACK, _x(Vector3(0, -0.096, -0.14 + i * 0.05)), 0.002)


# ------------------------------------------------------------------ brazos en primera persona

static func _fp_arm(b: FacetBuilder, s: float) -> void:
	var t := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0))
	var lay := t * _x(Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	b.loft([[0.0, 0.028, 0.026], [0.03, 0.034, 0.032], [0.09, 0.044, 0.038], [0.2, 0.05, 0.044], [0.34, 0.05, 0.046], [0.52, 0.044, 0.042]], 0.015, SUIT, lay)
	b.loft([[-0.012, 0.032, 0.03], [0.008, 0.036, 0.034], [0.024, 0.036, 0.034], [0.034, 0.032, 0.03]], 0.012, PINK, lay)
	var top := lay * _x(Vector3(0, 0, -0.034))
	b.plate([Vector2(-0.028, 0.045), Vector2(0.028, 0.045), Vector2(0.046, 0.1), Vector2(0.058, 0.27), Vector2(0.044, 0.36), Vector2(-0.044, 0.36), Vector2(-0.058, 0.27), Vector2(-0.046, 0.1)], 0.024, PLATE, top, 0.009)
	var turn := Vector3(0, 0, PI)
	if s > 0.0:
		_paint(b, "corazon", 0.04, top * _x(Vector3(0, 0.1, -0.0246), turn))
		_paint(b, "estrella", 0.044, top * _x(Vector3(0, 0.235, -0.0246), turn))
	else:
		_paint(b, "banda", 0.078, top * _x(Vector3(0, 0.2, -0.0246), Vector3(0, 0, PI + 0.35)))
		_paint(b, "corazon", 0.036, top * _x(Vector3(0, 0.095, -0.0246), turn))
	var out := t * _x(Vector3(0.046, 0.0, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(0.055, -0.014), Vector2(0.1, -0.034), Vector2(0.28, -0.038), Vector2(0.37, -0.012), Vector2(0.35, 0.034), Vector2(0.14, 0.038), Vector2(0.07, 0.018)], 0.016, PLATE, out, 0.007)
	b.plate([Vector2(0.17, -0.02), Vector2(0.3, -0.034), Vector2(0.4, 0.03), Vector2(0.32, 0.03), Vector2(0.27, 0.05), Vector2(0.2, 0.026)], 0.026, PINK, out, 0.007)
	b.slab(Vector3(0.012, 0.2, 0.05), SHADE, lay * _x(Vector3(-0.052, 0.2, 0)), 0.005)
	b.loft([[0.4, 0.056, 0.05], [0.42, 0.056, 0.05]], 0.016, BLACK, lay)


## Placa blanca con corazón en el dorso de la mano.
static func _fp_back(b: FacetBuilder) -> void:
	var up := _x(Vector3(0, 0.034, 0), Vector3(PI * 0.5, 0, 0))
	b.plate([Vector2(-0.032, -0.044), Vector2(0.032, -0.044), Vector2(0.036, -0.005), Vector2(0.02, 0.036), Vector2(-0.02, 0.036), Vector2(-0.036, -0.005)], 0.014, PLATE, up, 0.005)
	_paint(b, "corazon", 0.034, up * _x(Vector3(0, -0.006, -0.0146), Vector3(0, 0, PI)))
