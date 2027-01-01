class_name AlienMesh
## Skin Alien PMC, según la imagen de Sergio: casco de cristal negro lleno de estrellas con dos ojos verdes enormes,
## armadura negra con remates plateados, líneas bioluminiscentes y cabezas de marciano en hombros, rodillas y espalda.
## Mismas partes y articulaciones que ProtagonistMesh. Sin antena, cola ni orejas.

const PLATE := Color(0.1, 0.103, 0.11)
const SILVER := Color(0.47, 0.48, 0.5)
const SUIT := Color(0.045, 0.046, 0.052)
const BLACK := Color(0.026, 0.027, 0.032)
const GREEN := Color(0.34, 1.0, 0.04)
const PALE := Color(0.78, 1.0, 0.5)

const TEXTURE := "res://assets/textures/skins/alien_marcas.png"
## Casillas de la textura (tools/gen_skins_pmc.py), en píxeles de 1024.
const MARKS := {"alien": Rect2(8, 8, 240, 250), "chorreo": Rect2(256, 8, 240, 310), "silueta": Rect2(504, 8, 240, 250), "pmc": Rect2(752, 8, 240, 84), "cielo": Rect2(8, 336, 1000, 420)}
## Casco: [y, medio ancho, frente, nuca].
const HEAD := [[0.028, 0.032, 0.088, 0.06], [0.06, 0.06, 0.114, 0.082], [0.11, 0.091, 0.134, 0.108], [0.17, 0.113, 0.146, 0.13], [0.23, 0.119, 0.146, 0.138], [0.285, 0.107, 0.128, 0.126], [0.325, 0.076, 0.09, 0.092], [0.345, 0.03, 0.036, 0.038]]

static var _solid: StandardMaterial3D
static var _mark: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = SkinKit.solid(0.3, 0.42)
	return _solid


static func mark_material() -> StandardMaterial3D:
	if _mark == null:
		_mark = SkinKit.marks(TEXTURE, 0.7, 0.16)
	return _mark


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


static func _paint(b: FacetBuilder, name: String, width: float, xf: Transform3D, keep := false) -> void:
	SkinKit.paint(b, MARKS[name], width, xf, keep)


static func _neon(b: FacetBuilder, points: Array, width: float, xf: Transform3D) -> void:
	SkinKit.neon(b, points, width, GREEN, xf)


## Construye una parte. Falso si no tiene versión propia.
static func build(b: FacetBuilder, name: String) -> bool:
	b.edge_tone = 1.7
	b.swap = {ProtagonistMesh.VIOLET: SUIT, ProtagonistMesh.GREY: PLATE, ProtagonistMesh.BLACK: PLATE, ProtagonistMesh.RED: BLACK}
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	match name.trim_suffix("_l").trim_suffix("_r"):
		"head": _head(b)
		"torso": _torso(b)
		"antenna": pass
		"hips": _hips(b)
		"arm": _arm(b)
		"fore": _fore(b)
		"hand":
			ProtagonistMesh._hand(b, s)
			b.plate([Vector2(-0.03, -0.074), Vector2(0.03, -0.074), Vector2(0.034, -0.03), Vector2(0.022, 0.006), Vector2(-0.022, 0.006), Vector2(-0.034, -0.03)], 0.014, PLATE, _x(Vector3(0.02, -0.006, 0), Vector3(0, -PI * 0.5, 0)), 0.005)
			for i in 4:
				b.slab(Vector3(0.014, 0.014, 0.013), SILVER, _x(Vector3(0.016, -0.088, -0.0285 + i * 0.019)), 0.003)
		"leg": _leg(b)
		"shin": _shin(b)
		"foot": _foot(b)
		"fp_arm": _fp_arm(b)
		"fp_grip":
			ProtagonistMesh._fp_grip(b, s)
			_fp_back(b)
		"fp_open":
			ProtagonistMesh._fp_open(b, s)
			_fp_back(b)
		_: return false
	return true


# ------------------------------------------------------------------ cabeza

static func _head(b: FacetBuilder) -> void:
	b.loft([[-0.07, 0.058, 0.058], [0.07, 0.054, 0.056]], 0.02, BLACK)
	for y: float in [-0.04, -0.01, 0.02]:
		b.loft([[y, 0.063, 0.063], [y + 0.014, 0.062, 0.062]], 0.022, PLATE)
	SkinKit.skull(b, HEAD, PLATE, 14, 0.0, [5, 9])
	# Cristal con las estrellas, de sien a sien.
	b.patch(SkinKit.cell(MARKS["cielo"]), 16, 11, func(u: float, v: float) -> Vector3:
		return SkinKit.head(HEAD, lerpf(1.62, -1.62, u), lerpf(0.344, 0.034, v), 0.005), Vector3(0, 0.17, 0.0), false, true)
	for s: float in [-1.0, 1.0]:
		# Ojo almendrado: punta abajo en el centro y punta arriba en la sien.
		SkinKit.on_head(b, HEAD, [[s * 0.1, 0.096, 0.088], [s * 0.2, 0.134, 0.096], [s * 0.36, 0.166, 0.115], [s * 0.56, 0.188, 0.14], [s * 0.78, 0.207, 0.17], [s * 1.0, 0.222, 0.214]], GREEN, 0.0085, true)
		SkinKit.on_head(b, HEAD, [[s * 0.2, 0.118, 0.106], [s * 0.38, 0.148, 0.128], [s * 0.58, 0.17, 0.152], [s * 0.78, 0.19, 0.181]], PALE, 0.0105, true)
		# Marco: sube de la barbilla a la sien y rodea el cristal por detrás.
		var rim: Array = []
		for k in 9:
			rim.append(SkinKit.head(HEAD, s * lerpf(0.5, 1.62, minf(k / 3.0, 1.0)), lerpf(0.032, 0.335, k / 8.0), 0.006))
		b.cable(rim, 0.011, PLATE, Transform3D.IDENTITY, 6)
		b.cable(rim.slice(0, 4), 0.0135, SILVER, Transform3D.IDENTITY, 6)
		# Placa lateral plateada con su luz, sin nada que sobresalga como una oreja.
		var side := _x(Vector3(s * 0.108, 0.165, 0.03), Vector3(0, -s * PI * 0.5, 0))
		b.plate([Vector2(-0.03, -0.075), Vector2(0.03, -0.055), Vector2(0.036, 0.03), Vector2(0.014, 0.085), Vector2(-0.024, 0.07), Vector2(-0.036, 0.0)], 0.014, PLATE, side, 0.005)
		b.plate([Vector2(-0.014, -0.045), Vector2(0.016, -0.035), Vector2(0.02, 0.02), Vector2(0.006, 0.055), Vector2(-0.014, 0.045)], 0.02, SILVER, side, 0.005)
		_neon(b, [Vector2(s * 0.02, -0.055), Vector2(s * -0.006, -0.066)], 0.008, side * _x(Vector3(0, 0, -0.013)))
	b.plate([Vector2(-0.013, -0.018), Vector2(0.013, -0.018), Vector2(0.021, 0.006), Vector2(0.011, 0.02), Vector2(-0.011, 0.02), Vector2(-0.021, 0.006)], 0.016, SILVER, _x(Vector3(0, 0.042, -0.1), Vector3(-0.25, 0, 0)), 0.005)
	# Nuca: tres placas.
	for i in 3:
		b.plate([Vector2(-0.05 + i * 0.006, -0.026), Vector2(0.05 - i * 0.006, -0.026), Vector2(0.056 - i * 0.008, 0.024), Vector2(-0.056 + i * 0.008, 0.024)], 0.012, PLATE, _x(Vector3(0, 0.115 + i * 0.062, 0.112 + [0.006, 0.024, 0.016][i]), Vector3([0.2, 0.0, -0.25][i], PI, 0)), 0.005)


# ------------------------------------------------------------------ tronco

static func _torso(b: FacetBuilder) -> void:
	b.loft([[-0.05, 0.108, 0.085], [0.03, 0.106, 0.084], [0.1, 0.12, 0.092], [0.15, 0.14, 0.1]], 0.034, SUIT)
	# Abdomen de láminas.
	for i in 3:
		var w := 0.05 + i * 0.008
		b.plate([Vector2(-w * 0.7, -0.022), Vector2(w * 0.7, -0.022), Vector2(w, 0.006), Vector2(w * 0.8, 0.022), Vector2(-w * 0.8, 0.022), Vector2(-w, 0.006)], 0.022, PLATE, _x(Vector3(0, -0.015 + i * 0.05, -0.086 - i * 0.004)), 0.006)
	b.loft([[0.12, 0.135, 0.098], [0.2, 0.162, 0.112], [0.34, 0.18, 0.116], [0.43, 0.16, 0.104], [0.49, 0.1, 0.08]], 0.038, SUIT)
	# Peto hexagonal con el PMC.
	var chest := _x(Vector3(0, 0.325, -0.11), Vector3(-0.04, 0, 0))
	b.plate([Vector2(-0.058, -0.082), Vector2(0.058, -0.082), Vector2(0.096, -0.02), Vector2(0.096, 0.05), Vector2(0.06, 0.092), Vector2(-0.06, 0.092), Vector2(-0.096, 0.05), Vector2(-0.096, -0.02)], 0.044, PLATE, chest, 0.01)
	_paint(b, "pmc", 0.118, chest * _x(Vector3(0, 0.022, -0.0448)))
	b.plate([Vector2(-0.04, -0.07), Vector2(0.04, -0.07), Vector2(0.05, -0.05), Vector2(0.034, -0.03), Vector2(-0.034, -0.03), Vector2(-0.05, -0.05)], 0.05, BLACK, chest, 0.005)
	b.plate([Vector2(-0.05, 0.0), Vector2(0.05, 0.0), Vector2(0.066, 0.05), Vector2(-0.066, 0.05)], 0.03, PLATE, _x(Vector3(0, 0.175, -0.1)), 0.008)
	for s: float in [-1.0, 1.0]:
		# Costado del peto con su línea verde grande.
		var rib := _x(Vector3(s * 0.136, 0.29, -0.108), Vector3(0, s * -0.48, 0))
		b.plate([Vector2(s * -0.03, -0.1), Vector2(s * 0.014, -0.11), Vector2(s * 0.044, -0.03), Vector2(s * 0.046, 0.07), Vector2(s * 0.01, 0.1), Vector2(s * -0.034, 0.06)], 0.032, PLATE, rib, 0.008)
		_neon(b, [Vector2(s * 0.014, 0.07), Vector2(s * 0.012, 0.016), Vector2(s * -0.012, -0.05)], 0.016, rib * _x(Vector3(0, 0, -0.031)))
		_neon(b, [Vector2(s * 0.006, -0.08), Vector2(s * -0.004, -0.096)], 0.01, rib * _x(Vector3(0, 0, -0.031)))
		b.slab(Vector3(0.02, 0.05, 0.02), SILVER, _x(Vector3(s * 0.086, 0.415, -0.135), Vector3(-0.2, 0, s * 0.45)), 0.006)
		b.slab(Vector3(0.056, 0.12, 0.024), PLATE, _x(Vector3(s * 0.116, 0.42, -0.115), Vector3(-0.3, s * 0.1, s * 0.16)), 0.008)
		b.slab(Vector3(0.09, 0.03, 0.17), PLATE, _x(Vector3(s * 0.125, 0.494, -0.005), Vector3(0, 0, s * -0.25)), 0.01)
		b.slab(Vector3(0.034, 0.17, 0.13), PLATE, _x(Vector3(s * 0.165, 0.22, 0.02), Vector3(0, 0, s * -0.12)), 0.01)
		_neon(b, [Vector2(0, 0.03), Vector2(0, -0.03)], 0.01, _x(Vector3(s * 0.1845, 0.24, 0.02), Vector3(0, -s * PI * 0.5, 0)))
		# Espalda: omóplatos, plata arriba y líneas en V.
		var blade := _x(Vector3(s * 0.115, 0.29, 0.1), Vector3(0, PI + s * 0.2, 0))
		b.plate([Vector2(s * 0.03, -0.14), Vector2(s * -0.03, -0.11), Vector2(s * -0.06, 0.04), Vector2(s * -0.04, 0.13), Vector2(s * 0.034, 0.13), Vector2(s * 0.044, 0.0)], 0.034, PLATE, blade, 0.01)
		_neon(b, [Vector2(s * -0.03, -0.01), Vector2(s * 0.012, -0.085)], 0.017, blade * _x(Vector3(0, 0, -0.033)))
		b.slab(Vector3(0.026, 0.06, 0.02), SILVER, _x(Vector3(s * 0.12, 0.405, 0.145), Vector3(0.2, 0, s * -0.5)), 0.006)
	var collar: Array = []
	for i in 10:
		var a := TAU * i / 10
		collar.append(Vector3(sin(a) * 0.09, 0.487 - 0.012 * cos(a), -cos(a) * 0.086))
	b.cable(collar, 0.029, PLATE, Transform3D.IDENTITY, 6, true)
	b.plate([Vector2(-0.05, -0.02), Vector2(0.05, -0.02), Vector2(0.064, 0.026), Vector2(-0.064, 0.026)], 0.02, SILVER, _x(Vector3(0, 0.485, 0.104), Vector3(0.1, PI, 0)), 0.007)
	var back := _x(Vector3(0, 0.335, 0.108), Vector3(0, PI, 0))
	b.plate([Vector2(-0.05, -0.1), Vector2(0.05, -0.1), Vector2(0.092, -0.03), Vector2(0.092, 0.07), Vector2(0.056, 0.11), Vector2(-0.056, 0.11), Vector2(-0.092, 0.07), Vector2(-0.092, -0.03)], 0.046, BLACK, back, 0.01)
	_paint(b, "silueta", 0.13, back * _x(Vector3(0, 0.006, -0.0468)))
	for i in 3:
		b.plate([Vector2(-0.026, -0.022), Vector2(0.026, -0.022), Vector2(0.034, 0.02), Vector2(-0.034, 0.02)], 0.03, SILVER if i == 1 else PLATE, _x(Vector3(0, 0.055 + i * 0.06, 0.092), Vector3(0, PI, 0)), 0.006)


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder) -> void:
	b.loft([[-0.055, 0.044, 0.048], [-0.02, 0.058, 0.058], [0.03, 0.054, 0.054], [0.055, 0.03, 0.035]], 0.022, SUIT)
	b.loft([[-0.04, 0.046, 0.05], [-0.1, 0.055, 0.058], [-0.18, 0.05, 0.054], [-0.25, 0.038, 0.042]], 0.018, SUIT)
	# Hombrera: placa negra con un cerco plateado arriba y abajo.
	b.loft([[0.112, 0.014, 0.044, 0.006], [0.09, 0.034, 0.074, 0.022], [0.0, 0.042, 0.098, 0.064], [-0.09, 0.043, 0.102, 0.09], [-0.112, 0.036, 0.09, 0.092]], 0.026, PLATE)
	var side := _x(Vector3(0.106, -0.012, 0.0), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.3, 0, 0))
	b.plate([Vector2(-0.05, -0.106), Vector2(0.05, -0.106), Vector2(0.09, -0.05), Vector2(0.076, 0.064), Vector2(0.034, 0.11), Vector2(-0.034, 0.11), Vector2(-0.076, 0.064), Vector2(-0.09, -0.05)], 0.014, SILVER, side, 0.006)
	b.plate([Vector2(-0.038, -0.082), Vector2(0.038, -0.082), Vector2(0.07, -0.04), Vector2(0.062, 0.05), Vector2(0.03, 0.082), Vector2(-0.03, 0.082), Vector2(-0.062, 0.05), Vector2(-0.07, -0.04)], 0.022, PLATE, side, 0.006)
	_paint(b, "chorreo", 0.084, side * _x(Vector3(0, -0.006, -0.0228)))
	var front := _x(Vector3(0.072, -0.012, -0.095), Vector3(0.04, -0.16, 0.14))
	b.plate([Vector2(-0.044, -0.098), Vector2(0.03, -0.11), Vector2(0.046, -0.06), Vector2(0.036, 0.05), Vector2(0.006, 0.09), Vector2(-0.032, 0.07), Vector2(-0.046, 0.0)], 0.012, SILVER, front, 0.005)
	b.plate([Vector2(-0.032, -0.07), Vector2(0.024, -0.08), Vector2(0.034, -0.045), Vector2(0.026, 0.04), Vector2(0.004, 0.066), Vector2(-0.024, 0.05), Vector2(-0.034, 0.0)], 0.018, PLATE, front, 0.005)
	_paint(b, "alien", 0.048, front * _x(Vector3(0.0, -0.006, -0.0188)))
	# Bíceps con su línea.
	b.loft([[-0.232, 0.044, 0.048, 0.006], [-0.21, 0.052, 0.058, 0.008], [-0.13, 0.058, 0.064, 0.012], [-0.11, 0.052, 0.058, 0.012]], 0.02, PLATE)
	_neon(b, [Vector2(0.024, 0.034), Vector2(0.006, -0.012), Vector2(0.01, -0.04)], 0.014, _x(Vector3(0.012, -0.17, -0.061)))
	_neon(b, [Vector2(0.0, 0.03), Vector2(0.008, -0.034)], 0.012, _x(Vector3(0.068, -0.17, 0), Vector3(0, -PI * 0.5, 0)))


static func _fore(b: FacetBuilder) -> void:
	b.disc(0.036, 0.086, BLACK, _x(Vector3(0.043, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.loft([[0.0, 0.034, 0.038], [-0.035, 0.046, 0.05], [-0.12, 0.046, 0.05], [-0.2, 0.038, 0.042], [-0.26, 0.03, 0.032]], 0.016, SUIT)
	b.loft([[-0.236, 0.036, 0.04], [-0.21, 0.042, 0.047], [-0.1, 0.05, 0.056, 0.004], [-0.05, 0.058, 0.063, 0.006], [-0.022, 0.05, 0.054, 0.006]], 0.02, PLATE)
	# Hueso plateado del antebrazo: ancho en el codo, fino en la muñeca.
	var face := _x(Vector3(0.004, -0.12, -0.054), Vector3(-0.06, 0, 0))
	b.plate([Vector2(-0.012, -0.1), Vector2(0.014, -0.1), Vector2(0.018, 0.0), Vector2(0.036, 0.06), Vector2(0.028, 0.1), Vector2(0.004, 0.072), Vector2(-0.024, 0.1), Vector2(-0.034, 0.06), Vector2(-0.016, 0.0)], 0.016, SILVER, face, 0.006)
	var out := _x(Vector3(0.056, -0.05, 0.004), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.026, -0.14), Vector2(0.02, -0.14), Vector2(0.036, 0.0), Vector2(0.018, 0.08), Vector2(-0.016, 0.06), Vector2(-0.04, -0.01)], 0.018, PLATE, out, 0.007)
	b.plate([Vector2(-0.008, -0.01), Vector2(0.022, 0.0), Vector2(0.014, 0.064), Vector2(-0.01, 0.046)], 0.024, SILVER, out, 0.005)
	_neon(b, [Vector2(0.01, -0.03), Vector2(-0.006, -0.075), Vector2(-0.004, -0.12)], 0.012, out * _x(Vector3(0, 0, -0.017)))
	_neon(b, [Vector2(0, 0.04), Vector2(0, -0.06)], 0.01, _x(Vector3(-0.045, -0.13, -0.01), Vector3(0, PI * 0.5, 0)))
	b.loft([[-0.236, 0.036, 0.04], [-0.258, 0.036, 0.04]], 0.014, SILVER)


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.12, 0.045, 0.055], [-0.06, 0.095, 0.086], [0.0, 0.13, 0.098], [0.05, 0.128, 0.096]], 0.03, SUIT)
	b.loft([[0.044, 0.142, 0.11], [0.052, 0.147, 0.115], [0.09, 0.147, 0.115], [0.097, 0.142, 0.11]], 0.034, PLATE)
	b.slab(Vector3(0.08, 0.05, 0.03), BLACK, _x(Vector3(0, 0.07, -0.118)), 0.008)
	b.slab(Vector3(0.044, 0.022, 0.036), PLATE, _x(Vector3(0, 0.07, -0.118)), 0.005)
	b.plate([Vector2(-0.02, -0.13), Vector2(0.02, -0.13), Vector2(0.042, -0.06), Vector2(0.056, 0.03), Vector2(-0.056, 0.03), Vector2(-0.042, -0.06)], 0.022, PLATE, _x(Vector3(0, 0.006, -0.104), Vector3(-0.1, 0, 0)), 0.008)
	# Cinturón de atrás, con su luz.
	b.slab(Vector3(0.1, 0.05, 0.03), BLACK, _x(Vector3(0, 0.07, 0.122)), 0.008)
	_neon(b, [Vector2(-0.034, 0.01), Vector2(-0.022, -0.008), Vector2(0.022, -0.008), Vector2(0.034, 0.01)], 0.011, _x(Vector3(0, 0.07, 0.1365), Vector3(0, PI, 0)))
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var p := _x(Vector3(s * (0.13 + k * 0.034), 0.034, -0.078 + k * 0.07), Vector3(0, s * (-0.5 - k * 0.75), s * -0.04))
			b.slab(Vector3(0.06, 0.1, 0.056), PLATE, p, 0.01)
			b.slab(Vector3(0.066, 0.042, 0.062), BLACK, p * _x(Vector3(0, 0.032, 0)), 0.009)
		b.slab(Vector3(0.07, 0.07, 0.03), PLATE, _x(Vector3(s * 0.09, 0.02, 0.108), Vector3(0.1, s * 0.3, 0)), 0.009)
		_neon(b, [Vector2(0, 0.014), Vector2(0, -0.018)], 0.009, _x(Vector3(s * 0.092, 0.018, 0.1245), Vector3(0.1, PI + s * 0.3, 0)))


static func _leg(b: FacetBuilder) -> void:
	b.loft([[0.045, 0.05, 0.06], [0.0, 0.074, 0.084, 0.004], [-0.09, 0.084, 0.092, 0.012], [-0.19, 0.078, 0.084, 0.012], [-0.27, 0.064, 0.07, 0.004], [-0.325, 0.05, 0.054]], 0.026, SUIT)
	b.loft([[-0.272, 0.072, 0.08, 0.008], [-0.25, 0.082, 0.09, 0.012], [-0.14, 0.09, 0.098, 0.014], [-0.11, 0.082, 0.09, 0.014]], 0.03, PLATE)
	var thigh := _x(Vector3(0.012, -0.17, -0.09), Vector3(0.02, -0.1, 0))
	b.plate([Vector2(-0.04, -0.085), Vector2(0.04, -0.085), Vector2(0.058, -0.01), Vector2(0.044, 0.08), Vector2(-0.02, 0.09), Vector2(-0.054, 0.02)], 0.016, PLATE, thigh, 0.007)
	_neon(b, [Vector2(0.03, 0.062), Vector2(0.042, 0.0), Vector2(0.03, -0.055)], 0.012, thigh * _x(Vector3(0, 0, -0.015)))
	var out := _x(Vector3(0.098, -0.15, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.04, -0.09), Vector2(0.03, -0.1), Vector2(0.05, 0.0), Vector2(0.03, 0.07), Vector2(-0.03, 0.08), Vector2(-0.052, 0.0)], 0.016, PLATE, out, 0.007)
	_neon(b, [Vector2(-0.018, 0.05), Vector2(-0.028, 0.0), Vector2(-0.01, -0.06)], 0.013, out * _x(Vector3(0, 0, -0.015)))
	b.plate([Vector2(0.0, 0.0), Vector2(0.032, -0.01), Vector2(0.022, 0.05), Vector2(0.002, 0.054)], 0.022, SILVER, out, 0.005)
	b.loft([[-0.075, 0.09, 0.098], [-0.056, 0.09, 0.098]], 0.028, BLACK, _x(Vector3(0.008, 0, 0), Vector3(0, 0, -0.1)))


static func _shin(b: FacetBuilder) -> void:
	b.disc(0.042, 0.116, BLACK, _x(Vector3(0.058, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	# Rodillera con el marciano.
	var knee := _x(Vector3(0, 0.004, -0.046), Vector3(-0.08, 0, 0))
	b.plate([Vector2(-0.036, -0.082), Vector2(0.036, -0.082), Vector2(0.056, -0.02), Vector2(0.052, 0.056), Vector2(0.032, 0.08), Vector2(-0.032, 0.08), Vector2(-0.052, 0.056), Vector2(-0.056, -0.02)], 0.03, PLATE, knee, 0.01)
	_paint(b, "chorreo", 0.062, knee * _x(Vector3(0, 0.0, -0.0308)))
	b.loft([[-0.03, 0.04, 0.04], [-0.075, 0.056, 0.06, 0, 0.012], [-0.17, 0.06, 0.068, 0, 0.018], [-0.27, 0.05, 0.056, 0, 0.01], [-0.35, 0.042, 0.044], [-0.45, 0.034, 0.038]], 0.022, SUIT)
	b.loft([[-0.39, 0.038, 0.044, 0, -0.006], [-0.34, 0.047, 0.052, 0, -0.004], [-0.19, 0.063, 0.067, 0, 0.004], [-0.115, 0.067, 0.069, 0, 0.004], [-0.085, 0.058, 0.06, 0, 0.006]], 0.024, PLATE)
	# Espinillera plateada en Y, con la ventanita verde.
	var shin := _x(Vector3(0, -0.2, -0.058), Vector3(0.06, 0, 0))
	b.plate([Vector2(-0.01, -0.125), Vector2(0.01, -0.125), Vector2(0.02, -0.02), Vector2(0.034, 0.04), Vector2(0.06, 0.085), Vector2(0.05, 0.112), Vector2(0.024, 0.088), Vector2(-0.024, 0.088), Vector2(-0.05, 0.112), Vector2(-0.06, 0.085), Vector2(-0.034, 0.04), Vector2(-0.02, -0.02)], 0.02, SILVER, shin, 0.006)
	b.plate([Vector2(-0.01, 0.0), Vector2(0.01, 0.0), Vector2(0.018, 0.05), Vector2(0.01, 0.068), Vector2(-0.01, 0.068), Vector2(-0.018, 0.05)], 0.024, BLACK, shin, 0.003)
	b.plate([Vector2(-0.003, 0.014), Vector2(0.003, 0.014), Vector2(0.007, 0.052), Vector2(-0.007, 0.052)], 0.026, GREEN, shin, 0.001, true)
	b.plate([Vector2(-0.03, -0.022), Vector2(0.03, -0.022), Vector2(0.022, 0.026), Vector2(-0.022, 0.026)], 0.018, SILVER, _x(Vector3(0, -0.375, -0.044), Vector3(0.06, 0, 0)), 0.006)
	for x: float in [-1.0, 1.0]:
		var side := _x(Vector3(x * 0.054, -0.16, -0.012), Vector3(0, -x * 1.25, 0))
		_neon(b, [Vector2(x * 0.0, 0.05), Vector2(x * -0.008, 0.0), Vector2(x * 0.006, -0.05)], 0.014, side * _x(Vector3(0, 0, -0.011)))
		_neon(b, [Vector2(0, 0.03), Vector2(x * -0.005, -0.03)], 0.011, _x(Vector3(x * 0.04, -0.325, -0.008), Vector3(0, -x * 1.25, 0)) * _x(Vector3(0, 0, -0.008)))
	var calf := _x(Vector3(0, -0.185, 0.072), Vector3(-0.13, PI, 0))
	b.plate([Vector2(-0.022, -0.13), Vector2(0.022, -0.13), Vector2(0.038, 0.0), Vector2(0.026, 0.08), Vector2(-0.026, 0.08), Vector2(-0.038, 0.0)], 0.018, PLATE, calf, 0.007)
	_neon(b, [Vector2(0, 0.05), Vector2(0, -0.08)], 0.01, calf * _x(Vector3(0, 0, -0.017)))


static func _foot(b: FacetBuilder) -> void:
	var instep := SkinKit.boot(b, SUIT, PLATE, PLATE, BLACK)
	for i in 3:
		b.slab(Vector3(0.074, 0.026, 0.02), PLATE, instep * _x(Vector3(0, 0.036 - i * 0.032, -0.004)), 0.006)
	_neon(b, [Vector2(-0.03, 0.014), Vector2(-0.02, -0.002), Vector2(0.02, -0.002), Vector2(0.03, 0.014)], 0.01, instep * _x(Vector3(0, 0, -0.013)))
	for x: float in [-1.0, 1.0]:
		b.slab(Vector3(0.016, 0.042, 0.09), PLATE, _x(Vector3(x * 0.051, -0.056, 0.03)), 0.006)
		_neon(b, [Vector2(-0.02, 0.006), Vector2(0.02, -0.006)], 0.018, _x(Vector3(x * 0.0585, -0.054, 0.03), Vector3(0, -x * PI * 0.5, 0)))
		b.slab(Vector3(0.012, 0.024, 0.05), SILVER, _x(Vector3(x * 0.054, -0.064, -0.1)), 0.004)
		_neon(b, [Vector2(0, 0.022), Vector2(0, -0.018)], 0.009, _x(Vector3(x * 0.016, -0.045, -0.155), Vector3(1.15, 0, 0)))


# ------------------------------------------------------------------ primera persona

static func _fp_arm(b: FacetBuilder) -> void:
	var top := SkinKit.fp_sleeve(b, SUIT, SILVER)
	b.plate([Vector2(-0.028, 0.045), Vector2(0.028, 0.045), Vector2(0.046, 0.1), Vector2(0.058, 0.27), Vector2(0.044, 0.36), Vector2(-0.044, 0.36), Vector2(-0.058, 0.27), Vector2(-0.046, 0.1)], 0.02, PLATE, top, 0.009)
	b.plate([Vector2(-0.01, 0.055), Vector2(0.01, 0.055), Vector2(0.014, 0.13), Vector2(0.036, 0.19), Vector2(0.03, 0.225), Vector2(0.0, 0.195), Vector2(-0.03, 0.225), Vector2(-0.036, 0.19), Vector2(-0.014, 0.13)], 0.027, SILVER, top, 0.005)
	_paint(b, "alien", 0.05, top * _x(Vector3(0, 0.275, -0.0208), Vector3(0, 0, PI)))
	var on := top * _x(Vector3(0, 0, -0.019))
	_neon(b, [Vector2(0.027, 0.08), Vector2(0.032, 0.13), Vector2(0.046, 0.2), Vector2(0.044, 0.3)], 0.008, on)
	_neon(b, [Vector2(-0.027, 0.08), Vector2(-0.032, 0.13), Vector2(-0.046, 0.2), Vector2(-0.044, 0.3)], 0.008, on)
	var out := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0)) * _x(Vector3(0.046, 0.0, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(0.055, -0.014), Vector2(0.1, -0.034), Vector2(0.28, -0.038), Vector2(0.37, -0.012), Vector2(0.35, 0.034), Vector2(0.14, 0.038), Vector2(0.07, 0.018)], 0.018, PLATE, out, 0.007)
	_neon(b, [Vector2(0.09, 0.0), Vector2(0.2, 0.0), Vector2(0.24, 0.016), Vector2(0.33, 0.016)], 0.01, out * _x(Vector3(0, 0, -0.017)))
	b.loft([[0.4, 0.056, 0.05], [0.42, 0.056, 0.05]], 0.016, BLACK, SkinKit.fp_lay())


static func _fp_back(b: FacetBuilder) -> void:
	var up := SkinKit.fp_back()
	b.plate([Vector2(-0.032, -0.044), Vector2(0.032, -0.044), Vector2(0.036, -0.005), Vector2(0.02, 0.036), Vector2(-0.02, 0.036), Vector2(-0.036, -0.005)], 0.014, PLATE, up, 0.005)
	_paint(b, "alien", 0.04, up * _x(Vector3(0, -0.006, -0.0146), Vector3(0, 0, PI)))
