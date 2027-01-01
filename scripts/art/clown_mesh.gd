class_name ClownMesh
## Skin Payaso PMC, según la imagen de Sergio: máscara blanca con nariz roja, peluca de rizos de tres colores, pajarita,
## botones, blindaje blanco con rayas, rombos y estrellas, mochila con espiral y faldón roto de lunares.
## Mismas partes y articulaciones que ProtagonistMesh. En la articulación de la antena va el faldón (ProtagonistModel).

const WHITE := Color(0.83, 0.815, 0.78)
const RED := Color(0.74, 0.07, 0.08)
const BLUE := Color(0.08, 0.27, 0.7)
const YELLOW := Color(0.9, 0.62, 0.07)
const SUIT := Color(0.065, 0.065, 0.075)
const BLACK := Color(0.035, 0.035, 0.042)
const GEAR := Color(0.1, 0.1, 0.112)
const ACID := Color(0.4, 0.85, 0.05)

const TEXTURE := "res://assets/textures/skins/payaso_marcas.png"
## Casillas de la textura (tools/gen_skins_pmc.py), en píxeles de 1024.
const MARKS := {
	"cara": Rect2(8, 8, 360, 400), "payaso": Rect2(376, 8, 256, 256), "estrella_roja": Rect2(640, 8, 160, 160), "estrella_azul": Rect2(808, 8, 160, 160),
	"pmc": Rect2(640, 176, 200, 84), "rombo": Rect2(848, 176, 120, 120), "espiral": Rect2(376, 272, 256, 256), "circo": Rect2(640, 312, 240, 200),
	"rayas_rojas": Rect2(8, 416, 240, 280), "rayas_azules": Rect2(256, 536, 240, 280), "rombos": Rect2(8, 704, 240, 300), "lunares": Rect2(504, 536, 400, 480),
}
## Máscara: [y, medio ancho, frente, nuca].
const HEAD := [[0.03, 0.036, 0.094, 0.05], [0.055, 0.052, 0.112, 0.072], [0.1, 0.078, 0.122, 0.092], [0.16, 0.094, 0.126, 0.102], [0.22, 0.099, 0.124, 0.106], [0.275, 0.088, 0.108, 0.1], [0.315, 0.05, 0.066, 0.064]]

static var _solid: StandardMaterial3D
static var _mark: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = SkinKit.solid(0.05, 0.6)
	return _solid


static func mark_material() -> StandardMaterial3D:
	if _mark == null:
		_mark = SkinKit.marks(TEXTURE, 0.0)
	return _mark


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


static func _paint(b: FacetBuilder, name: String, width: float, xf: Transform3D, keep := false) -> void:
	SkinKit.paint(b, MARKS[name], width, xf, keep)


## Construye una parte. Falso si no tiene versión propia.
static func build(b: FacetBuilder, name: String) -> bool:
	b.edge_tone = 1.25
	b.swap = {ProtagonistMesh.VIOLET: SUIT, ProtagonistMesh.GREY: GEAR, ProtagonistMesh.BLACK: GEAR, ProtagonistMesh.RED: BLACK}
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	match name.trim_suffix("_l").trim_suffix("_r"):
		"head": _head(b)
		"torso": _torso(b)
		"antenna": _cape(b)
		"hips": _hips(b)
		"arm": _arm(b, s)
		"fore": _fore(b, s)
		"hand":
			ProtagonistMesh._hand(b, s)
			b.plate([Vector2(-0.03, -0.07), Vector2(0.03, -0.07), Vector2(0.032, -0.03), Vector2(0.02, 0.004), Vector2(-0.02, 0.004), Vector2(-0.032, -0.03)], 0.012, WHITE, _x(Vector3(0.02, -0.006, 0), Vector3(0, -PI * 0.5, 0)), 0.005)
		"leg": _leg(b, s)
		"shin": _shin(b, s)
		"foot": _foot(b, s)
		"fp_arm": _fp_arm(b, s)
		"fp_grip":
			ProtagonistMesh._fp_grip(b, s)
			_fp_back(b, s)
		"fp_open":
			ProtagonistMesh._fp_open(b, s)
			_fp_back(b, s)
		_: return false
	return true


# ------------------------------------------------------------------ cabeza

static func _head(b: FacetBuilder) -> void:
	b.loft([[-0.07, 0.06, 0.06], [0.07, 0.054, 0.056]], 0.02, BLACK)
	for y: float in [-0.04, -0.01, 0.02]:
		b.loft([[y, 0.064, 0.064], [y + 0.014, 0.063, 0.063]], 0.022, GEAR)
	SkinKit.skull(b, HEAD, BLACK)
	# Máscara: la cara pintada, con el borde blanco y el ceño en relieve.
	b.patch(SkinKit.cell(MARKS["cara"]), 12, 10, func(u: float, v: float) -> Vector3:
		var y := lerpf(0.285, 0.03, v)
		var a := lerpf(1.2, -1.2, u)
		var brow := 0.007 * maxf(0.0, 1.0 - absf(y - 0.205) / 0.022) * maxf(0.0, 1.0 - absf(a) / 0.9)
		var cheek := 0.007 * maxf(0.0, 1.0 - absf(y - 0.125) / 0.035) * maxf(0.0, 1.0 - absf(absf(a) - 0.55) / 0.4)
		return SkinKit.head(HEAD, a, y, 0.007 + brow + cheek), Vector3(0, 0.15, 0.03), false, true)
	for s: float in [-1.0, 1.0]:
		var rim: Array = []
		for k in 7:
			rim.append(SkinKit.head(HEAD, s * 1.2, lerpf(0.285, 0.035, k / 6.0), 0.005))
		b.cable(rim, 0.006, WHITE, Transform3D.IDENTITY, 5)
		b.slab(Vector3(0.016, 0.07, 0.05), GEAR, _x(Vector3(s * 0.1, 0.11, 0.02)), 0.005)
	SkinKit.ball(b, 0.021, RED, _x(Vector3(0, 0.14, -0.149)), 9)
	_wig(b)


## Peluca: rojo por el centro, amarillo a los lados y azul abajo. Cada rizo es un tubo que se cierra en la punta.
static func _wig(b: FacetBuilder) -> void:
	SkinKit.skull(b, [[0.2, 0.105, 0.0, 0.125], [0.262, 0.108, 0.09, 0.128], [0.312, 0.085, 0.09, 0.105], [0.34, 0.04, 0.04, 0.05]], RED, 12)
	SkinKit.skull(b, [[0.06, 0.07, -0.03, 0.1], [0.13, 0.105, -0.02, 0.13], [0.21, 0.11, -0.01, 0.135]], BLUE, 10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# [altura, giro, cuántos entre los dos lados, color, largo]
	for row: Array in [[1.35, 0.0, 5, 0], [0.9, 0.0, 11, 0], [0.5, 0.0, 15, 1], [0.1, 1.0, 11, 1], [-0.28, 1.2, 11, 2], [-0.62, 1.4, 9, 2]]:
		var n: int = row[2]
		for i in n:
			var a := lerpf(row[1], TAU - row[1], (i + 0.5) / n) + rng.randf_range(-0.08, 0.08)
			var e: float = row[0] + rng.randf_range(-0.08, 0.08)
			var side := absf(sin(a))
			var col: Color = [RED, YELLOW, BLUE][row[3]]
			if row[3] == 1 and side < 0.5:
				col = RED
			elif row[3] == 2 and side < 0.35:
				col = RED if row[0] > -0.4 else YELLOW
			elif rng.randf() < 0.14:
				col = [BLUE, RED, YELLOW][row[3]]
			var dir := Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
			var from := Vector3(0, 0.215, 0.02) + dir * Vector3(0.1, 0.105, 0.11)
			var over := (Vector3.UP * 0.8 + Vector3(sin(a), 0, -cos(a)) * 0.2).slide(dir).normalized()
			if row[3] == 2:
				over = -over
			over = over.rotated(dir, rng.randf_range(-0.9, 0.9))
			var k := rng.randf_range(0.85, 1.15) * (1.0 if cos(a) < 0.55 or row[0] > 0.7 else 0.66)
			SkinKit.taper(b, [
				[from - dir * 0.02, 0.026 * k], [from + dir * 0.025 * k - over * 0.006 * k, 0.03 * k], [from + dir * 0.062 * k + over * 0.01 * k, 0.025 * k],
				[from + dir * 0.082 * k + over * 0.042 * k, 0.016 * k], [from + dir * 0.07 * k + over * 0.07 * k, 0.003]], col, 6)


# ------------------------------------------------------------------ tronco

static func _torso(b: FacetBuilder) -> void:
	b.loft([[-0.05, 0.11, 0.088], [0.03, 0.108, 0.086], [0.1, 0.122, 0.094], [0.15, 0.14, 0.1]], 0.034, SUIT)
	b.loft([[0.12, 0.135, 0.098], [0.2, 0.162, 0.112], [0.34, 0.18, 0.116], [0.43, 0.16, 0.104], [0.49, 0.1, 0.08]], 0.038, SUIT)
	b.plate([Vector2(-0.07, -0.04), Vector2(0.07, -0.04), Vector2(0.1, 0.05), Vector2(0.105, 0.24), Vector2(-0.105, 0.24), Vector2(-0.1, 0.05)], 0.03, GEAR, _x(Vector3(0, 0, -0.092)), 0.01)
	# Placa del PMC.
	var chest := _x(Vector3(0, 0.335, -0.112), Vector3(-0.05, 0, 0))
	b.plate([Vector2(-0.07, -0.062), Vector2(0.07, -0.062), Vector2(0.1, 0.01), Vector2(0.09, 0.06), Vector2(-0.09, 0.06), Vector2(-0.1, 0.01)], 0.046, WHITE, chest, 0.009)
	_paint(b, "pmc", 0.1, chest * _x(Vector3(0, -0.006, -0.0468)))
	# Botones.
	for i in 3:
		var y := 0.218 - i * 0.065
		b.disc(0.024, 0.012, BLACK, _x(Vector3(0, y, -0.118)), 10)
		b.disc(0.021, 0.024, [RED, YELLOW, BLUE][i], _x(Vector3(0, y, -0.118)), 10)
	for s: float in [-1.0, 1.0]:
		# Arnés de colores en diagonal, del centro del peto al costado.
		for i in 4:
			var t := i / 3.0
			var band := _x(Vector3(s * lerpf(0.1, 0.172, t), lerpf(0.345, 0.2, t), lerpf(-0.13, -0.082, t)), Vector3(0, s * lerpf(-0.25, -0.95, t), s * -0.35))
			b.slab(Vector3(0.056, 0.05, 0.03), ([YELLOW, RED, YELLOW, RED] if s < 0.0 else [BLUE, RED, WHITE, RED])[i], band, 0.008)
		# Placas blancas a los lados de los botones y correas de arriba.
		b.plate([Vector2(s * 0.042, 0.06), Vector2(s * 0.066, 0.05), Vector2(s * 0.088, 0.16), Vector2(s * 0.076, 0.215), Vector2(s * 0.05, 0.2)], 0.034, WHITE, _x(Vector3(0, 0, -0.096)), 0.006)
		b.slab(Vector3(0.05, 0.1, 0.024), BLUE, _x(Vector3(s * 0.1, 0.425, -0.118), Vector3(-0.3, s * 0.1, s * 0.12)), 0.006)
		b.slab(Vector3(0.054, 0.02, 0.03), GEAR, _x(Vector3(s * 0.1, 0.405, -0.124), Vector3(-0.3, s * 0.1, s * 0.12)), 0.004)
		b.slab(Vector3(0.09, 0.03, 0.17), WHITE, _x(Vector3(s * 0.125, 0.494, -0.005), Vector3(0, 0, s * -0.25)), 0.01)
		b.slab(Vector3(0.05, 0.034, 0.05), BLUE if s > 0.0 else RED, _x(Vector3(s * 0.13, 0.494, -0.06), Vector3(0, 0, s * -0.25)), 0.007)
		b.slab(Vector3(0.034, 0.16, 0.13), GEAR, _x(Vector3(s * 0.165, 0.22, 0.03), Vector3(0, 0, s * -0.12)), 0.01)
		for i in 3:
			b.slab(Vector3(0.038, 0.014, 0.136), BLACK, _x(Vector3(s * (0.16 + i * 0.006), 0.17 + i * 0.05, 0.03), Vector3(0, 0, s * -0.12)), 0.004)
		# Pajarita: dos lazos y sus pliegues.
		b.plate([Vector2(s * 0.008, -0.012), Vector2(s * 0.03, -0.022), Vector2(s * 0.072, -0.036), Vector2(s * 0.078, 0.0), Vector2(s * 0.072, 0.036), Vector2(s * 0.03, 0.022), Vector2(s * 0.008, 0.012)], 0.03, RED, _x(Vector3(0, 0.432, -0.126)), 0.01)
		b.plate([Vector2(s * 0.014, -0.003), Vector2(s * 0.056, -0.006), Vector2(s * 0.056, 0.006), Vector2(s * 0.014, 0.003)], 0.032, RED * 0.5, _x(Vector3(0, 0.432, -0.126)), 0.001)
	b.slab(Vector3(0.028, 0.036, 0.03), RED, _x(Vector3(0, 0.432, -0.148)), 0.008)
	var collar: Array = []
	for i in 10:
		var a := TAU * i / 10
		collar.append(Vector3(sin(a) * 0.088, 0.487 - 0.01 * cos(a), -cos(a) * 0.084))
	b.cable(collar, 0.028, BLACK, Transform3D.IDENTITY, 6, true)
	# Mochila con la espiral.
	b.slab(Vector3(0.27, 0.3, 0.06), GEAR, _x(Vector3(0, 0.27, 0.13)), 0.014)
	b.slab(Vector3(0.1, 0.05, 0.06), WHITE, _x(Vector3(0, 0.43, 0.14)), 0.01)
	var back := _x(Vector3(0, 0.27, 0.155), Vector3(0, PI, 0))
	b.plate([Vector2(-0.07, -0.12), Vector2(0.07, -0.12), Vector2(0.11, -0.08), Vector2(0.11, 0.08), Vector2(0.07, 0.12), Vector2(-0.07, 0.12), Vector2(-0.11, 0.08), Vector2(-0.11, -0.08)], 0.045, RED, back, 0.012)
	_paint(b, "espiral", 0.19, back * _x(Vector3(0, 0, -0.0458)))
	for s: float in [-1.0, 1.0]:
		b.slab(Vector3(0.05, 0.28, 0.05), BLACK, _x(Vector3(s * 0.142, 0.29, 0.14)), 0.01)
		for i in 3:
			b.slab(Vector3(0.056, 0.05, 0.056), GEAR, _x(Vector3(s * 0.142, 0.2 + i * 0.08, 0.142)), 0.008)
		b.slab(Vector3(0.07, 0.04, 0.06), YELLOW if s > 0.0 else RED, _x(Vector3(s * 0.13, 0.44, 0.13)), 0.009)
	# Bote de gas ácido que asoma tras su hombro izquierdo.
	b.cable([Vector3(-0.1, 0.42, 0.18), Vector3(-0.15, 0.52, 0.17)], 0.03, ACID, Transform3D.IDENTITY, 8)
	b.cable([Vector3(-0.15, 0.52, 0.17), Vector3(-0.16, 0.54, 0.168)], 0.034, BLACK, Transform3D.IDENTITY, 8)


## Faldón de lunares: cuelga del cinturón por detrás y se abre hacia abajo.
static func _cape(b: FacetBuilder) -> void:
	b.slab(Vector3(0.26, 0.024, 0.024), BLACK, _x(Vector3(0, 0, 0)), 0.006)
	b.patch(SkinKit.cell(MARKS["lunares"]), 10, 7, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * lerpf(0.27, 0.56, v)
		return Vector3(x, -v * (0.68 - 0.1 * absf(u - 0.35)), 0.012 + 0.1 * v + sin(u * 17.0) * 0.016 * (0.3 + v) - absf(u - 0.5) * 0.1), Vector3.BACK)


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder, s: float) -> void:
	b.loft([[-0.055, 0.044, 0.048], [-0.02, 0.058, 0.058], [0.03, 0.054, 0.054], [0.055, 0.03, 0.035]], 0.022, SUIT)
	b.loft([[-0.04, 0.046, 0.05], [-0.1, 0.055, 0.058], [-0.18, 0.05, 0.054], [-0.25, 0.04, 0.044]], 0.018, SUIT)
	# Hombrera blanca facetada.
	b.loft([[0.102, 0.016, 0.045, 0.008], [0.08, 0.036, 0.074, 0.024], [0.0, 0.043, 0.096, 0.062], [-0.07, 0.042, 0.098, 0.08], [-0.108, 0.034, 0.08, 0.082]], 0.026, WHITE)
	var side := _x(Vector3(0.104, -0.012, 0.0), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.22, 0, 0))
	b.plate([Vector2(-0.056, -0.094), Vector2(0.056, -0.094), Vector2(0.084, -0.04), Vector2(0.07, 0.06), Vector2(0.03, 0.092), Vector2(-0.03, 0.092), Vector2(-0.07, 0.06), Vector2(-0.084, -0.04)], 0.018, WHITE, side, 0.008)
	var front := _x(Vector3(0.066, -0.014, -0.094), Vector3(0.03, -0.12, 0.1))
	b.plate([Vector2(-0.04, -0.084), Vector2(0.03, -0.084), Vector2(0.046, -0.04), Vector2(0.036, 0.05), Vector2(0.0, 0.082), Vector2(-0.036, 0.056), Vector2(-0.046, -0.02)], 0.014, WHITE, front, 0.006)
	if s > 0.0:
		_paint(b, "estrella_roja", 0.108, side * _x(Vector3(0, -0.004, -0.0186)))
		_paint(b, "estrella_roja", 0.062, front * _x(Vector3(-0.002, -0.008, -0.0146)))
	else:
		_paint(b, "payaso", 0.14, side * _x(Vector3(0, -0.002, -0.0186)))
		_paint(b, "payaso", 0.078, front * _x(Vector3(-0.002, -0.008, -0.0146)))
	# Aro de circo bajo la hombrera y placa blanca del brazo.
	var ring := [[-0.118, 0.07, 0.076, 0.012], [-0.162, 0.066, 0.072, 0.01]]
	b.loft([[-0.166, 0.058, 0.064, 0.008], [-0.114, 0.061, 0.067, 0.01]], 0.038, BLACK)
	SkinKit.shell(b, MARKS["circo"], ring, -0.9, PI + 0.3, 9)
	b.plate([Vector2(-0.024, -0.03), Vector2(0.024, -0.03), Vector2(0.028, 0.026), Vector2(-0.028, 0.026)], 0.012, WHITE if s < 0.0 else RED, _x(Vector3(0.004, -0.2, -0.048)), 0.005)
	b.slab(Vector3(0.02, 0.05, 0.05), BLUE if s > 0.0 else WHITE, _x(Vector3(0.048, -0.2, 0)), 0.006)


static func _fore(b: FacetBuilder, s: float) -> void:
	b.disc(0.036, 0.086, BLACK, _x(Vector3(0.043, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.loft([[0.0, 0.034, 0.038], [-0.035, 0.048, 0.052], [-0.12, 0.047, 0.051], [-0.2, 0.036, 0.04], [-0.26, 0.03, 0.032]], 0.026, SUIT)
	var rings := [[-0.034, 0.06, 0.064], [-0.085, 0.061, 0.065], [-0.14, 0.055, 0.059], [-0.2, 0.046, 0.05]]
	SkinKit.shell(b, MARKS["rayas_rojas" if s > 0.0 else "rombos"], rings, -1.5, 2.4, 9)
	# Aleta del codo y muñequera.
	var fin := _x(Vector3(0.056, -0.055, 0.01), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.03, -0.1), Vector2(0.022, -0.11), Vector2(0.038, 0.0), Vector2(0.018, 0.085), Vector2(-0.018, 0.07), Vector2(-0.04, 0.0)], 0.02, YELLOW if s > 0.0 else BLUE, fin, 0.008)
	if s < 0.0:
		b.plate([Vector2(-0.026, -0.05), Vector2(0.026, -0.05), Vector2(0.03, 0.04), Vector2(-0.03, 0.04)], 0.012, YELLOW, _x(Vector3(-0.045, -0.12, -0.012), Vector3(0, PI * 0.5, 0)), 0.005)
	b.loft([[-0.21, 0.042, 0.046], [-0.216, 0.046, 0.05], [-0.244, 0.045, 0.049], [-0.25, 0.04, 0.044]], 0.018, RED if s > 0.0 else YELLOW)


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.12, 0.045, 0.055], [-0.06, 0.095, 0.086], [0.0, 0.13, 0.098], [0.05, 0.128, 0.096]], 0.03, SUIT)
	b.loft([[0.044, 0.142, 0.11], [0.052, 0.147, 0.115], [0.09, 0.147, 0.115], [0.097, 0.142, 0.11]], 0.034, BLACK)
	b.slab(Vector3(0.082, 0.06, 0.03), BLUE, _x(Vector3(0, 0.07, -0.12)), 0.009)
	b.slab(Vector3(0.05, 0.02, 0.036), BLUE * 0.6, _x(Vector3(0, 0.076, -0.12)), 0.004)
	for s: float in [-1.0, 1.0]:
		b.plate([Vector2(s * -0.02, -0.03), Vector2(s * 0.02, -0.046), Vector2(s * 0.034, 0.02), Vector2(s * 0.024, 0.046), Vector2(s * -0.02, 0.03)], 0.03, YELLOW if s > 0.0 else RED, _x(Vector3(s * 0.066, 0.068, -0.104), Vector3(0, s * -0.25, 0)), 0.007)
		for k in 2:
			var p := _x(Vector3(s * (0.13 + k * 0.034), 0.03, -0.078 + k * 0.07), Vector3(0, s * (-0.5 - k * 0.75), s * -0.04))
			b.slab(Vector3(0.06, 0.11, 0.056), GEAR, p, 0.01)
			b.slab(Vector3(0.066, 0.044, 0.062), BLACK, p * _x(Vector3(0, 0.036, 0)), 0.009)
			b.slab(Vector3(0.012, 0.026, 0.008), YELLOW if k == 0 else RED, p * _x(Vector3(0, 0.0, -0.031)), 0.002)
		b.slab(Vector3(0.072, 0.07, 0.03), GEAR, _x(Vector3(s * 0.064, 0.0, 0.104), Vector3(0.12, 0, 0)), 0.009)
	# Placa central con el rombo.
	var mid := _x(Vector3(0, -0.02, -0.108), Vector3(-0.12, 0, 0))
	b.plate([Vector2(-0.018, -0.105), Vector2(0.018, -0.105), Vector2(0.036, -0.05), Vector2(0.056, 0.05), Vector2(-0.056, 0.05), Vector2(-0.036, -0.05)], 0.02, WHITE, mid, 0.008)
	_paint(b, "rombo", 0.08, mid * _x(Vector3(0, -0.016, -0.0206)))
	# Llavero: la cabeza del payaso, colgada a su izquierda.
	b.ring(0.012, 0.0025, YELLOW, _x(Vector3(-0.085, 0.022, -0.15)), false, 8)
	b.slab(Vector3(0.05, 0.056, 0.02), BLACK, _x(Vector3(-0.085, -0.03, -0.152)), 0.008)
	_paint(b, "payaso", 0.092, _x(Vector3(-0.085, -0.03, -0.1635)))


static func _leg(b: FacetBuilder, s: float) -> void:
	b.loft([[0.045, 0.05, 0.06], [0.0, 0.074, 0.084, 0.004], [-0.09, 0.083, 0.091, 0.012], [-0.19, 0.077, 0.084, 0.012], [-0.27, 0.062, 0.068, 0.004], [-0.325, 0.05, 0.054]], 0.04, SUIT)
	# Quijote: chapa curva con rayas rojas a la derecha y rombos a la izquierda.
	var rings := [[-0.03, 0.09, 0.098, 0.008], [-0.1, 0.096, 0.105, 0.012], [-0.18, 0.093, 0.1, 0.012], [-0.262, 0.078, 0.086, 0.006]]
	SkinKit.shell(b, MARKS["rayas_rojas" if s > 0.0 else "rombos"], rings, -0.75, 2.1, 9)
	b.loft([[-0.276, 0.074, 0.08, 0.004], [-0.256, 0.078, 0.086, 0.006]], 0.026, BLACK)
	b.loft([[-0.075, 0.094, 0.103, 0.01], [-0.058, 0.093, 0.102, 0.01]], 0.03, BLACK, _x(Vector3(0, 0, 0), Vector3(0, 0, 0.12)))
	if s > 0.0:
		b.plate([Vector2(-0.03, -0.07), Vector2(0.022, -0.07), Vector2(0.034, 0.02), Vector2(0.012, 0.07), Vector2(-0.034, 0.03)], 0.018, YELLOW, _x(Vector3(-0.036, -0.17, -0.09), Vector3(0.02, 0.35, 0)), 0.007)
		b.slab(Vector3(0.03, 0.13, 0.05), RED, _x(Vector3(0.112, -0.13, -0.02), Vector3(0, 0, 0.05)), 0.009)
		b.slab(Vector3(0.034, 0.03, 0.056), BLACK, _x(Vector3(0.113, -0.1, -0.02), Vector3(0, 0, 0.05)), 0.006)
	else:
		b.slab(Vector3(0.04, 0.13, 0.085), GEAR, _x(Vector3(0.118, -0.12, 0.01), Vector3(0, 0, 0.06)), 0.01)
		b.slab(Vector3(0.046, 0.044, 0.09), BLACK, _x(Vector3(0.117, -0.08, 0.01), Vector3(0, 0, 0.06)), 0.008)


static func _shin(b: FacetBuilder, s: float) -> void:
	b.disc(0.042, 0.116, BLACK, _x(Vector3(0.058, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.plate([Vector2(-0.044, -0.082), Vector2(0.044, -0.082), Vector2(0.06, -0.02), Vector2(0.056, 0.06), Vector2(0.04, 0.078), Vector2(-0.04, 0.078), Vector2(-0.056, 0.06), Vector2(-0.06, -0.02)], 0.022, BLACK, _x(Vector3(0, 0, -0.042), Vector3(-0.08, 0, 0)), 0.008)
	var knee := _x(Vector3(0, 0.0, -0.05), Vector3(-0.08, 0, 0))
	b.plate([Vector2(-0.032, -0.064), Vector2(0.032, -0.064), Vector2(0.048, -0.02), Vector2(0.046, 0.05), Vector2(0.034, 0.06), Vector2(-0.034, 0.06), Vector2(-0.046, 0.05), Vector2(-0.048, -0.02)], 0.03, WHITE, knee, 0.009)
	_paint(b, "estrella_roja" if s > 0.0 else "estrella_azul", 0.07, knee * _x(Vector3(0, -0.002, -0.0306)))
	b.loft([[-0.03, 0.04, 0.04], [-0.075, 0.054, 0.058, 0, 0.01], [-0.17, 0.056, 0.062, 0, 0.012], [-0.27, 0.046, 0.051, 0, 0.006], [-0.35, 0.037, 0.041], [-0.45, 0.034, 0.038]], 0.027, SUIT)
	var rings := [[-0.1, 0.068, 0.07, 0, 0.004], [-0.17, 0.068, 0.07, 0, 0.004], [-0.26, 0.059, 0.062, 0, 0.0], [-0.375, 0.046, 0.05, 0, -0.004]]
	SkinKit.shell(b, MARKS["rayas_rojas" if s > 0.0 else "rayas_azules"], rings, -2.1, 2.1, 10)
	# Remate de arriba en V: azul a la derecha y amarillo a la izquierda.
	var top := BLUE if s > 0.0 else YELLOW
	for x: float in [-1.0, 1.0]:
		b.plate([Vector2(x * 0.0, -0.1), Vector2(x * 0.018, -0.1), Vector2(x * 0.05, 0.0), Vector2(x * 0.056, 0.06), Vector2(x * 0.03, 0.05), Vector2(x * 0.0, 0.006)], 0.016, top if x > 0.0 or s < 0.0 else RED, _x(Vector3(0, -0.13, -0.062), Vector3(0.03, 0, 0)), 0.006)
	b.plate([Vector2(-0.026, -0.12), Vector2(0.016, -0.1), Vector2(0.034, 0.0), Vector2(0.026, 0.06), Vector2(-0.014, 0.07), Vector2(-0.034, 0.02)], 0.016, top, _x(Vector3(0.062, -0.14, 0.006), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(-0.1, 0, 0)), 0.006)
	b.plate([Vector2(-0.02, -0.13), Vector2(0.02, -0.13), Vector2(0.036, 0.0), Vector2(0.024, 0.08), Vector2(-0.024, 0.08), Vector2(-0.036, 0.0)], 0.018, RED if s > 0.0 else BLUE, _x(Vector3(0, -0.185, 0.07), Vector3(-0.13, PI, 0)), 0.007)


static func _foot(b: FacetBuilder, s: float) -> void:
	var instep := SkinKit.boot(b, GEAR, WHITE, BLUE if s > 0.0 else RED, BLACK)
	for i in 3:
		b.slab(Vector3(0.062 - i * 0.002, 0.022, 0.02), ([YELLOW, WHITE, YELLOW] if s > 0.0 else [BLUE, WHITE, BLUE])[i], instep * _x(Vector3(0, 0.034 - i * 0.03, -0.006)), 0.005)
	for x: float in [-1.0, 1.0]:
		b.slab(Vector3(0.016, 0.04, 0.09), BLUE if x > 0.0 else YELLOW, _x(Vector3(x * 0.051, -0.056, 0.03)), 0.006)
		b.slab(Vector3(0.012, 0.03, 0.07), RED, _x(Vector3(x * 0.053, -0.068, -0.08)), 0.004)
		b.plate([Vector2(-0.024, -0.02), Vector2(0.024, -0.02), Vector2(0.028, 0.03), Vector2(-0.02, 0.05)], 0.014, YELLOW if x > 0.0 else RED, _x(Vector3(x * 0.042, 0.0, 0.016), Vector3(0, -x * PI * 0.5, 0)), 0.004)
		# Pompones del tobillo.
		SkinKit.ball(b, 0.024, RED, _x(Vector3(x * 0.028, 0.012, -0.056)), 7)


# ------------------------------------------------------------------ primera persona

static func _fp_arm(b: FacetBuilder, s: float) -> void:
	var top := SkinKit.fp_sleeve(b, SUIT, RED if s > 0.0 else YELLOW)
	var lay := SkinKit.fp_lay()
	b.plate([Vector2(-0.03, 0.045), Vector2(0.03, 0.045), Vector2(0.05, 0.1), Vector2(0.056, 0.36), Vector2(-0.056, 0.36), Vector2(-0.05, 0.1)], 0.02, WHITE, top, 0.009)
	b.decal(SkinKit.cell(MARKS["rayas_rojas" if s > 0.0 else "rombos"]), Vector2(0.084, 0.24), top * _x(Vector3(0, 0.225, -0.0206), Vector3(0, 0, PI)))
	_paint(b, "estrella_roja" if s > 0.0 else "estrella_azul", 0.04, top * _x(Vector3(0, 0.078, -0.0206), Vector3(0, 0, PI)))
	var out := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0)) * _x(Vector3(0.046, 0.0, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(0.055, -0.014), Vector2(0.1, -0.034), Vector2(0.28, -0.038), Vector2(0.37, -0.012), Vector2(0.35, 0.034), Vector2(0.14, 0.038), Vector2(0.07, 0.018)], 0.018, YELLOW if s > 0.0 else BLUE, out, 0.007)
	b.slab(Vector3(0.012, 0.2, 0.05), RED, lay * _x(Vector3(-0.052, 0.2, 0)), 0.005)
	b.loft([[0.4, 0.056, 0.05], [0.42, 0.056, 0.05]], 0.016, BLACK, lay)


static func _fp_back(b: FacetBuilder, s: float) -> void:
	var up := SkinKit.fp_back()
	b.plate([Vector2(-0.032, -0.044), Vector2(0.032, -0.044), Vector2(0.036, -0.005), Vector2(0.02, 0.036), Vector2(-0.02, 0.036), Vector2(-0.036, -0.005)], 0.014, WHITE, up, 0.005)
	_paint(b, "estrella_roja" if s > 0.0 else "estrella_azul", 0.042, up * _x(Vector3(0, -0.006, -0.0146), Vector3(0, 0, PI)))
