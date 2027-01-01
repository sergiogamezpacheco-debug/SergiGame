class_name PeakyMesh
## Skin Peaky PMC, según la imagen de Sergio: boina de ocho gajos, máscara negra con ojos encendidos, abrigo largo abierto,
## chaleco con botones y cadena de oro, corbata, rosa dorada, guantes y zapatos con hebilla. Corona y PMC en la espalda.
## Mismas partes y articulaciones que ProtagonistMesh. En la articulación de la antena van los faldones del abrigo, que
## cuelgan a plomo y se apartan de las piernas (ProtagonistModel).

const COAT := Color(0.075, 0.073, 0.08)
const LINING := Color(0.045, 0.04, 0.045)
const VEST := Color(0.1, 0.096, 0.1)
const PANTS := Color(0.115, 0.108, 0.108)
const TWEED := Color(0.135, 0.13, 0.135)
const LEATHER := Color(0.04, 0.038, 0.042)
const MASK := Color(0.08, 0.08, 0.09)
const SHIRT := Color(0.8, 0.79, 0.77)
const GOLD := Color(0.78, 0.54, 0.18)
const EYES := Color(1.0, 0.86, 0.55)
const HOT := Color(1.0, 0.98, 0.9)

const TEXTURE := "res://assets/textures/skins/peaky_marcas.png"
## La textura mide 512: la casilla va al doble, como si fuera de 1024 (tools/gen_skins_pmc.py).
const MARKS := {"corona": Rect2(16, 16, 800, 752)}
## Máscara: [y, medio ancho, frente, nuca].
const HEAD := [[0.026, 0.026, 0.1, 0.05], [0.05, 0.046, 0.118, 0.07], [0.1, 0.078, 0.122, 0.09], [0.155, 0.095, 0.122, 0.102], [0.215, 0.099, 0.12, 0.106], [0.28, 0.09, 0.106, 0.1]]

static var _solid: StandardMaterial3D
static var _mark: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = SkinKit.solid(0.08, 0.66)
	return _solid


static func mark_material() -> StandardMaterial3D:
	if _mark == null:
		_mark = SkinKit.marks(TEXTURE, 0.15)
	return _mark


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


## Construye una parte. Falso si no tiene versión propia.
static func build(b: FacetBuilder, name: String) -> bool:
	b.edge_tone = 1.9
	b.swap = {ProtagonistMesh.VIOLET: LEATHER, ProtagonistMesh.GREY: MASK, ProtagonistMesh.BLACK: MASK, ProtagonistMesh.RED: LEATHER}
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	match name.trim_suffix("_l").trim_suffix("_r"):
		"head": _head(b)
		"torso": _torso(b)
		"antenna": _tails(b)
		"hips": _hips(b)
		"arm": _arm(b)
		"fore": _fore(b)
		"hand": ProtagonistMesh._hand(b, s)
		"leg": _leg(b, s)
		"shin": _shin(b)
		"foot": _foot(b)
		"fp_arm": _fp_arm(b)
		"fp_grip": ProtagonistMesh._fp_grip(b, s)
		"fp_open": ProtagonistMesh._fp_open(b, s)
		_: return false
	return true


# ------------------------------------------------------------------ cabeza

static func _head(b: FacetBuilder) -> void:
	b.loft([[-0.07, 0.054, 0.054], [0.07, 0.05, 0.052]], 0.02, LEATHER)
	for y: float in [0.0, 0.025]:
		b.loft([[y, 0.058, 0.058], [y + 0.012, 0.057, 0.057]], 0.02, MASK)
	SkinKit.skull(b, HEAD, MASK, 12, 0.0, [1, 10])
	# Placas de la máscara: quilla central, mejillas y barbilla.
	b.plate([Vector2(-0.012, -0.07), Vector2(0.012, -0.07), Vector2(0.02, 0.03), Vector2(0.01, 0.075), Vector2(-0.01, 0.075), Vector2(-0.02, 0.03)], 0.014, MASK, _x(Vector3(0, 0.115, -0.117)), 0.007)
	for s: float in [-1.0, 1.0]:
		SkinKit.on_head(b, HEAD, [[s * 0.2, 0.122, 0.042], [s * 0.55, 0.138, 0.062], [s * 0.95, 0.16, 0.095], [s * 1.25, 0.17, 0.12]], LEATHER, 0.008)
		b.cable([SkinKit.head(HEAD, s * 0.2, 0.122, 0.007), SkinKit.head(HEAD, s * 0.55, 0.138, 0.007), SkinKit.head(HEAD, s * 0.95, 0.16, 0.007), SkinKit.head(HEAD, s * 1.25, 0.17, 0.007)], 0.005, TWEED, Transform3D.IDENTITY, 5)
		b.cable([SkinKit.head(HEAD, s * 0.22, 0.045, 0.006), SkinKit.head(HEAD, s * 0.55, 0.064, 0.006), SkinKit.head(HEAD, s * 0.95, 0.097, 0.006), SkinKit.head(HEAD, s * 1.3, 0.125, 0.004)], 0.007, MASK * 1.3, Transform3D.IDENTITY, 5)
		# Ojos: rendijas inclinadas.
		SkinKit.on_head(b, HEAD, [[s * 0.17, 0.162, 0.14], [s * 0.45, 0.18, 0.148], [s * 0.86, 0.204, 0.18]], EYES, 0.009, true)
		SkinKit.on_head(b, HEAD, [[s * 0.24, 0.16, 0.148], [s * 0.46, 0.174, 0.155], [s * 0.76, 0.194, 0.18]], HOT, 0.011, true)
		# Auricular redondo.
		var ear := _x(Vector3(s * 0.096, 0.15, 0.015), Vector3(0, -s * PI * 0.5, 0))
		b.disc(0.042, 0.02, LEATHER, ear, 10)
		b.disc(0.03, 0.027, MASK * 1.3, ear, 10)
		b.disc(0.014, 0.03, LEATHER, ear, 8)
	_cap(b)


## Boina: banda, copa ancha de ocho gajos caída hacia delante, botón y visera.
static func _cap(b: FacetBuilder) -> void:
	var tilt := _x(Vector3(0, 0.243, 0.006), Vector3(-0.13, 0, 0))
	var n := 16
	var rings: Array = []
	for r: Array in [[-0.03, 0.104, 0.126, 0.114], [-0.016, 0.11, 0.134, 0.122], [-0.009, 0.138, 0.164, 0.142], [0.034, 0.155, 0.184, 0.158], [0.062, 0.136, 0.15, 0.142], [0.084, 0.082, 0.086, 0.09], [0.092, 0.02, 0.02, 0.022]]:
		var row := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			var puff := 1.0 if i % 2 == 1 else 0.965      # cada gajo se hincha entre costuras
			row.append(Vector3(sin(a) * r[1] * puff, r[0] + 0.006 * cos(a), -cos(a) * (r[2] if cos(a) > 0.0 else r[3]) * puff))
		rings.append(row)
	b.skin(rings, TWEED, tilt)
	for i in 8:
		var a := TAU * i / 8
		var seam: Array = []
		for r: Array in [[-0.009, 0.138, 0.164, 0.142], [0.034, 0.156, 0.185, 0.159], [0.063, 0.137, 0.151, 0.143], [0.086, 0.082, 0.086, 0.09], [0.094, 0.018, 0.018, 0.02]]:
			seam.append(Vector3(sin(a) * r[1] * 0.97, r[0] + 0.006 * cos(a), -cos(a) * (r[2] if cos(a) > 0.0 else r[3]) * 0.97))
		b.cable(seam, 0.0026, LEATHER, tilt, 4)
	SkinKit.ball(b, 0.013, TWEED, tilt * _x(Vector3(0, 0.097, 0)), 8)
	# Visera curva.
	var brim: Array = []
	for i in 9:
		var a := lerpf(-1.05, 1.05, i / 8.0)
		var d := 0.056 * cos(a * 1.35)
		var p := Vector3(sin(a) * 0.112, -0.012, -cos(a) * 0.134)
		var q := Vector3(sin(a) * (0.116 + d * 0.5), -0.014 - 0.01 * cos(a), -cos(a) * 0.136 - d)
		brim.append(PackedVector3Array([p + Vector3(0, 0.012, 0), q + Vector3(0, 0.006, 0), q + Vector3(0, -0.003, 0), p + Vector3(0, -0.006, 0)]))
	b.skin(brim, TWEED * 0.85, tilt, [1])


# ------------------------------------------------------------------ tronco

## Borde de la abertura del abrigo a esa altura (ángulo desde el frente).
static func _opening(y: float) -> float:
	return lerpf(0.86, 0.3, clampf((y + 0.04) / 0.46, 0.0, 1.0))


static func _torso(b: FacetBuilder) -> void:
	# Camisa, chaleco y corbata.
	b.loft([[-0.06, 0.122, 0.092], [0.05, 0.118, 0.092], [0.16, 0.138, 0.102], [0.3, 0.155, 0.11], [0.42, 0.14, 0.1], [0.485, 0.08, 0.075]], 0.036, VEST)
	b.plate([Vector2(0.0, 0.25), Vector2(0.058, 0.44), Vector2(0.05, 0.475), Vector2(-0.05, 0.475), Vector2(-0.058, 0.44)], 0.02, SHIRT, _x(Vector3(0, 0, -0.1)), 0.003)
	b.plate([Vector2(0.0, 0.26), Vector2(0.02, 0.29), Vector2(0.011, 0.425), Vector2(-0.011, 0.425), Vector2(-0.02, 0.29)], 0.028, LEATHER, _x(Vector3(0, 0, -0.1)), 0.005)
	b.plate([Vector2(-0.01, -0.016), Vector2(0.01, -0.016), Vector2(0.018, 0.014), Vector2(-0.018, 0.014)], 0.018, LEATHER, _x(Vector3(0, 0.438, -0.113)), 0.005)
	for s: float in [-1.0, 1.0]:
		# Cuello de la camisa.
		b.plate([Vector2(s * 0.004, 0.022), Vector2(s * 0.03, -0.034), Vector2(s * 0.062, 0.006), Vector2(s * 0.056, 0.05), Vector2(s * 0.02, 0.04)], 0.012, SHIRT, _x(Vector3(0, 0.455, -0.108), Vector3(-0.12, s * -0.2, 0)), 0.004)
		# Chaleco: solapa en V, delantero y pico de abajo.
		b.plate([Vector2(s * 0.004, 0.24), Vector2(s * 0.022, 0.235), Vector2(s * 0.084, 0.42), Vector2(s * 0.058, 0.44)], 0.03, VEST * 1.25, _x(Vector3(0, 0, -0.1)), 0.005)
		b.plate([Vector2(s * 0.002, -0.03), Vector2(s * 0.05, -0.085), Vector2(s * 0.118, -0.04), Vector2(s * 0.12, 0.12), Vector2(s * 0.1, 0.3), Vector2(s * 0.03, 0.26), Vector2(s * 0.002, 0.22)], 0.02, VEST, _x(Vector3(0, 0, -0.094)), 0.005)
		b.slab(Vector3(0.05, 0.01, 0.008), VEST * 1.35, _x(Vector3(s * 0.07, 0.05, -0.116), Vector3(0, 0, s * 0.08)), 0.003)
	# Botones y cadena del reloj.
	for i in 4:
		b.disc(0.0095, 0.007, GOLD, _x(Vector3(0.012, 0.2 - i * 0.062, -0.1135)), 8)
	var chain: Array = []
	for i in 15:
		var t := i / 14.0
		chain.append(Vector3(lerpf(0.012, -0.088, t), lerpf(0.13, 0.085, t) - 0.085 * sin(PI * t), -0.1205 + 0.004 * t))
	for i in 14:
		var d: Vector3 = chain[i + 1] - chain[i]
		b.slab(Vector3(0.0085 if i % 2 == 0 else 0.005, d.length() * 1.15, 0.005 if i % 2 == 0 else 0.0085), GOLD, _x((chain[i] + chain[i + 1]) * 0.5, Vector3(0, 0, atan2(-d.x, d.y))), 0.0015)
	# Abrigo: cuerpo abierto por delante.
	var body := [[-0.04, 0.168, 0.128], [0.06, 0.16, 0.124], [0.17, 0.172, 0.13], [0.3, 0.192, 0.136], [0.4, 0.192, 0.13], [0.45, 0.16, 0.112], [0.492, 0.1, 0.09]]
	SkinKit.sheet(b, COAT, 14, 6, func(u: float, v: float) -> Vector3:
		var r: Array = body[6 - roundi(v * 6.0)]
		var a0 := _opening(r[0])
		return SkinKit.ring_point(r, lerpf(a0, TAU - a0, u)), Vector3(0, 0.25, 0), LINING)
	for s: float in [-1.0, 1.0]:
		# Hombro recto y canto de la abertura.
		b.slab(Vector3(0.17, 0.034, 0.17), COAT, _x(Vector3(s * 0.168, 0.464, 0.0), Vector3(0, 0, s * -0.2)), 0.013)
		var edge: Array = []
		for k in 4:
			var r: Array = body[k]
			edge.append(SkinKit.ring_point(r, s * _opening(r[0])))
		b.cable(edge, 0.007, COAT * 1.25, Transform3D.IDENTITY, 5)
		# Solapa ancha con muesca: la de abajo y la del cuello.
		var lapel := _x(Vector3(s * 0.088, 0.35, -0.136), Vector3(-0.04, s * -0.3, 0))
		b.plate([Vector2(s * -0.026, -0.14), Vector2(s * 0.0, -0.1), Vector2(s * 0.052, 0.034), Vector2(s * 0.03, 0.056), Vector2(s * -0.012, 0.05), Vector2(s * -0.03, -0.02)], 0.014, COAT * 1.3, lapel, 0.005)
		b.plate([Vector2(s * -0.014, 0.052), Vector2(s * 0.03, 0.062), Vector2(s * 0.044, 0.088), Vector2(s * 0.014, 0.128), Vector2(s * -0.016, 0.13)], 0.016, COAT * 1.3, lapel, 0.005)
	# Cuello del abrigo, levantado por detrás.
	var collar := [[0.512, 0.092, 0.086], [0.49, 0.108, 0.1], [0.462, 0.138, 0.118], [0.44, 0.15, 0.13]]
	SkinKit.sheet(b, COAT * 1.6, 10, 3, func(u: float, v: float) -> Vector3:
		var r: Array = collar[roundi(v * 3.0)]
		return SkinKit.ring_point([r[0], r[1], r[2], 0.0, 0.004], lerpf(0.75, TAU - 0.75, u)), Vector3(0, 0.45, 0), LINING)
	# Rosa dorada en la solapa izquierda y pañuelo debajo.
	var rose := _x(Vector3(-0.108, 0.392, -0.148), Vector3(-0.08, 0.35, 0))
	for k in 3:
		for i in 5:
			var a := TAU * (i + k * 0.5) / 5
			var r := 0.0155 - k * 0.0055
			b.plate([Vector2(-0.006, -0.004), Vector2(0.006, -0.004), Vector2(0.0085 - k * 0.002, 0.005), Vector2(0, 0.0095 - k * 0.002), Vector2(-0.0085 + k * 0.002, 0.005)], 0.006 + k * 0.0045, GOLD * (1.05 - k * 0.12), rose * _x(Vector3(sin(a) * r, cos(a) * r, 0), Vector3(0, 0, -a)), 0.002)
	b.disc(0.005, 0.02, GOLD, rose, 6)
	b.plate([Vector2(0.006, -0.032), Vector2(0.016, -0.026), Vector2(0.008, -0.014)], 0.005, GOLD * 0.8, rose, 0.001)
	var pocket := _x(Vector3(-0.148, 0.302, -0.104), Vector3(0, 0.72, 0))
	b.slab(Vector3(0.05, 0.014, 0.012), COAT * 1.3, pocket, 0.003)
	b.plate([Vector2(-0.018, 0.0), Vector2(0.018, 0.0), Vector2(0.014, 0.026), Vector2(0.005, 0.016), Vector2(-0.003, 0.034), Vector2(-0.014, 0.02)], 0.004, SHIRT, pocket, 0.001)
	# Espalda: costura, y corona con las letras.
	b.slab(Vector3(0.004, 0.24, 0.004), LINING, _x(Vector3(0, 0.09, 0.128)), 0.001)
	SkinKit.shell(b, MARKS["corona"], [[0.4, 0.194, 0.133], [0.3, 0.196, 0.14], [0.255, 0.189, 0.139]], PI - 0.42, PI + 0.42, 4)


## Faldones del abrigo: rodean la cadera por los lados y por detrás, con corte central, y se abren hacia abajo.
static func _tails(b: FacetBuilder) -> void:
	for s: float in [-1.0, 1.0]:
		SkinKit.sheet(b, COAT, 9, 6, func(u: float, v: float) -> Vector3:
			var a := lerpf(lerpf(0.86, 1.02, v), PI - 0.015 - 0.05 * v, u)
			var fold := 1.0 + 0.05 * sin(u * 15.0) * v
			var p := SkinKit.ring_point([0.045 - v * (0.56 + 0.03 * cos(a)), lerpf(0.17, 0.262, v) * fold, lerpf(0.13, 0.225, v) * fold], a)
			return Vector3(p.x * s, p.y, p.z), Vector3(0, -0.25, 0), LINING)
		# Canto de delante y cartera del bolsillo.
		var edge: Array = []
		for k in 4:
			var v := k / 3.0
			var p := SkinKit.ring_point([0.045 - v * (0.56 + 0.016), lerpf(0.17, 0.262, v), lerpf(0.13, 0.225, v)], lerpf(0.86, 1.02, v))
			edge.append(Vector3(p.x * s, p.y, p.z))
		b.cable(edge, 0.007, COAT * 1.25, Transform3D.IDENTITY, 5)
		b.slab(Vector3(0.014, 0.034, 0.1), COAT * 1.3, _x(Vector3(s * 0.19, -0.05, -0.006), Vector3(0, 0, s * 0.17)), 0.005)


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder) -> void:
	b.loft([[0.044, 0.03, 0.05, 0.004], [0.026, 0.053, 0.068, 0.008], [-0.02, 0.064, 0.075, 0.01], [-0.1, 0.06, 0.068, 0.006], [-0.17, 0.056, 0.062, 0.002], [-0.26, 0.052, 0.056]], 0.026, COAT)
	# Arrugas de la manga.
	for i in 3:
		b.loft([[-0.009, 0.061 - i * 0.003, 0.068 - i * 0.004], [0.0, 0.065 - i * 0.003, 0.072 - i * 0.004], [0.009, 0.061 - i * 0.003, 0.068 - i * 0.004]], 0.026, COAT, _x(Vector3(0.003, -0.13 - i * 0.045, 0), Vector3(0.16 if i % 2 else -0.14, 0, 0.14 if i % 2 else -0.1)))


static func _fore(b: FacetBuilder) -> void:
	b.loft([[0.03, 0.044, 0.048], [0.0, 0.054, 0.058], [-0.06, 0.055, 0.06], [-0.14, 0.051, 0.055], [-0.18, 0.049, 0.053]], 0.024, COAT)
	b.loft([[-0.008, 0.055, 0.059], [0.0, 0.06, 0.064], [0.008, 0.055, 0.059]], 0.025, COAT, _x(Vector3(0, -0.03, 0), Vector3(0.2, 0, 0.1)))
	# Vuelta de la manga con trabilla, puño blanco y guante.
	b.loft([[-0.15, 0.054, 0.058], [-0.155, 0.058, 0.062], [-0.208, 0.057, 0.061], [-0.212, 0.052, 0.056]], 0.024, COAT * 1.3)
	b.slab(Vector3(0.012, 0.018, 0.07), COAT, _x(Vector3(0.058, -0.182, -0.01)), 0.004)
	b.disc(0.006, 0.006, GOLD, _x(Vector3(0.063, -0.182, -0.03), Vector3(0, -PI * 0.5, 0)), 6)
	b.loft([[-0.2, 0.044, 0.048], [-0.232, 0.044, 0.048]], 0.02, SHIRT)
	b.loft([[-0.215, 0.034, 0.038], [-0.262, 0.032, 0.036]], 0.016, LEATHER)
	b.disc(0.005, 0.004, GOLD, _x(Vector3(0.044, -0.22, 0.01), Vector3(0, -PI * 0.5, 0)), 6)


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.12, 0.05, 0.058], [-0.06, 0.1, 0.086], [0.0, 0.126, 0.094], [0.08, 0.122, 0.092]], 0.032, PANTS)
	b.plate([Vector2(-0.008, -0.1), Vector2(0.008, -0.1), Vector2(0.014, 0.04), Vector2(-0.014, 0.04)], 0.008, PANTS * 1.15, _x(Vector3(0, -0.01, -0.09), Vector3(-0.12, 0, 0)), 0.003)


static func _leg(b: FacetBuilder, s: float) -> void:
	b.loft([[0.05, 0.05, 0.062], [0.0, 0.074, 0.086, 0.002], [-0.09, 0.077, 0.088, 0.004], [-0.19, 0.07, 0.08, 0.004], [-0.28, 0.062, 0.07], [-0.345, 0.056, 0.062]], 0.026, PANTS)
	# Raya del pantalón y pliegues.
	b.cable([Vector3(0.004, 0.0, -0.086), Vector3(0.006, -0.09, -0.089), Vector3(0.004, -0.19, -0.081), Vector3(0, -0.31, -0.067)], 0.005, PANTS * 1.25, Transform3D.IDENTITY, 4)
	b.loft([[-0.01, 0.073, 0.083], [0.0, 0.077, 0.087], [0.01, 0.073, 0.083]], 0.026, PANTS, _x(Vector3(0.004, -0.04, 0), Vector3(0.25, 0, -0.2)))
	b.loft([[-0.008, 0.058, 0.065], [0.0, 0.063, 0.071], [0.008, 0.058, 0.065]], 0.026, PANTS, _x(Vector3(0, -0.295, 0), Vector3(-0.2, 0, 0.12)))
	if s > 0.0:
		# Cartuchera en el muslo, con dos correas.
		for y: float in [-0.1, -0.165]:
			b.loft([[y - 0.01, 0.079, 0.089, 0.004], [y + 0.01, 0.08, 0.09, 0.004]], 0.028, LEATHER)
			b.slab(Vector3(0.022, 0.028, 0.012), MASK * 1.5, _x(Vector3(-0.012, y, -0.09)), 0.004)
		var h := _x(Vector3(0.068, -0.13, -0.076), Vector3(0.04, -0.7, 0.03))
		b.loft([[-0.085, 0.028, 0.014], [-0.07, 0.036, 0.022], [0.06, 0.038, 0.024], [0.075, 0.03, 0.018]], 0.01, LEATHER * 1.5, h)
		b.plate([Vector2(-0.034, -0.004), Vector2(0.0, -0.026), Vector2(0.034, -0.004), Vector2(0.036, 0.062), Vector2(-0.036, 0.062)], 0.008, LEATHER * 1.9, h * _x(Vector3(0, 0, -0.022)), 0.003)
		b.disc(0.005, 0.011, GOLD, h * _x(Vector3(0, -0.008, -0.022)), 6)


static func _shin(b: FacetBuilder) -> void:
	b.loft([[0.035, 0.05, 0.054], [0.0, 0.058, 0.066], [-0.1, 0.057, 0.064, 0, 0.006], [-0.2, 0.053, 0.059, 0, 0.006], [-0.34, 0.048, 0.054], [-0.385, 0.05, 0.057]], 0.024, PANTS)
	b.cable([Vector3(0, 0.0, -0.067), Vector3(0, -0.1, -0.059), Vector3(0, -0.2, -0.054), Vector3(0, -0.37, -0.055)], 0.005, PANTS * 1.25, Transform3D.IDENTITY, 4)
	# Arrugas tras la rodilla y sobre el zapato, y dobladillo.
	for f: Array in [[-0.03, 0.2, 0.1], [-0.07, -0.16, -0.12], [-0.32, 0.16, -0.14]]:
		b.loft([[-0.008, 0.052, 0.059], [0.0, 0.057, 0.065], [0.008, 0.052, 0.059]], 0.024, PANTS, _x(Vector3(0, f[0], 0.003), Vector3(f[1], 0, f[2])))
	b.loft([[-0.368, 0.053, 0.06], [-0.4, 0.054, 0.061], [-0.404, 0.05, 0.057]], 0.024, PANTS * 1.2)
	b.loft([[-0.395, 0.034, 0.038], [-0.45, 0.034, 0.038]], 0.016, LEATHER)


static func _foot(b: FacetBuilder) -> void:
	# Zapato liso de piel, con correa y hebilla.
	b.loft([[0.03, 0.036, 0.04], [-0.03, 0.04, 0.046]], 0.016, LEATHER)
	var lay := _x(Vector3(0, -0.052, 0), Vector3(-PI * 0.5, 0, 0))
	b.loft([[-0.088, 0.03, 0.026, 0, -0.012], [-0.065, 0.041, 0.038, 0, -0.004], [0.0, 0.045, 0.042, 0, 0.0], [0.07, 0.049, 0.03, 0, -0.011], [0.13, 0.046, 0.022, 0, -0.019], [0.17, 0.032, 0.014, 0, -0.026], [0.182, 0.018, 0.008, 0, -0.03]], 0.014, LEATHER * 1.35, lay)
	b.loft([[0.1, 0.0495, 0.027, 0, -0.014], [0.108, 0.0495, 0.027, 0, -0.015]], 0.014, MASK * 1.6, lay)
	b.loft([[0.028, 0.05, 0.041, 0, -0.003], [0.052, 0.052, 0.037, 0, -0.006]], 0.014, MASK * 1.5, lay)
	var buckle := _x(Vector3(0.012, -0.014, -0.045), Vector3(1.3, 0, 0))
	b.plate([Vector2(-0.019, -0.016), Vector2(0.019, -0.016), Vector2(0.019, 0.016), Vector2(-0.019, 0.016)], 0.009, GOLD, buckle, 0.003)
	b.plate([Vector2(-0.01, -0.008), Vector2(0.01, -0.008), Vector2(0.01, 0.008), Vector2(-0.01, 0.008)], 0.0105, LEATHER, buckle, 0.001)
	b.slab(Vector3(0.09, 0.012, 0.2), MASK, _x(Vector3(0, -0.089, -0.07)), 0.004)
	b.slab(Vector3(0.082, 0.026, 0.07), MASK, _x(Vector3(0, -0.087, 0.05)), 0.005)


# ------------------------------------------------------------------ primera persona

static func _fp_arm(b: FacetBuilder) -> void:
	var lay := SkinKit.fp_lay()
	b.loft([[-0.005, 0.029, 0.027], [0.05, 0.034, 0.031]], 0.014, LEATHER, lay)
	b.loft([[0.03, 0.039, 0.035], [0.075, 0.041, 0.037]], 0.016, SHIRT, lay)
	b.loft([[0.062, 0.046, 0.041], [0.066, 0.05, 0.045], [0.13, 0.053, 0.048], [0.134, 0.049, 0.044]], 0.018, COAT * 1.35, lay)
	b.loft([[0.12, 0.048, 0.043], [0.25, 0.055, 0.05], [0.38, 0.058, 0.053], [0.54, 0.058, 0.053]], 0.02, COAT, lay)
	for i in 3:
		b.loft([[-0.01, 0.052 + i * 0.002, 0.047 + i * 0.002], [0.0, 0.057 + i * 0.002, 0.052 + i * 0.002], [0.01, 0.052 + i * 0.002, 0.047 + i * 0.002]], 0.02, COAT, lay * _x(Vector3(0, 0.19 + i * 0.07, 0), Vector3(0, 0, 0.18 if i % 2 else -0.2)))
	b.slab(Vector3(0.07, 0.022, 0.01), COAT, lay * _x(Vector3(0.0, 0.098, -0.048)), 0.003)
	b.disc(0.0075, 0.007, GOLD, lay * _x(Vector3(0.024, 0.098, -0.052)), 8)
	b.disc(0.005, 0.004, GOLD, lay * _x(Vector3(0.018, 0.048, -0.036)), 6)
