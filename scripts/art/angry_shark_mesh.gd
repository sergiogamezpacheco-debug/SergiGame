class_name AngrySharkMesh
## Skin "Angry Shark" del protagonista, según la imagen de Sergio: blindaje verde oliva gastado, casco con visera
## negra y línea verde, mascarilla con dientes de tiburón, fauces en hombreras y muslo, y las marcas ANGRY SHARK y PMC.
##
## Son las mismas partes y articulaciones que ProtagonistMesh, así que valen todas sus animaciones. Lo que no se
## rehace aquí (manos y aceite) usa la pieza de siempre con otros colores.

const PLATE := Color(0.2, 0.215, 0.178)     # blindaje verde oliva
const PLATE_DARK := Color(0.135, 0.146, 0.122)
const CLOTH := Color(0.075, 0.077, 0.085)     # traje y correas
const BLACK := Color(0.045, 0.045, 0.052)
const METAL := Color(0.2, 0.205, 0.21)
const VISOR := Color(0.012, 0.014, 0.014)
const RED := Color(0.52, 0.07, 0.08)
const GREEN := Color(0.1, 0.95, 0.25)
const LIME := Color(0.72, 1.0, 0.72)
const WHITE := Color(0.76, 0.76, 0.74)

const TEXTURES := "res://assets/textures/skins/angry_shark_%s.png"
## Casillas de angry_shark_marcas.png (tools/gen_angry_shark.py), en píxeles de 1024.
const MARKS := {
	"fauces": Rect2(0, 0, 640, 360), "letras": Rect2(660, 26, 336, 226), "pmc": Rect2(656, 294, 230, 108),
	"tiburon": Rect2(0, 384, 380, 336), "dientes": Rect2(386, 414, 508, 220), "triangulo": Rect2(900, 290, 120, 120),
	"galones": Rect2(0, 742, 180, 256), "rayas": Rect2(192, 742, 200, 196),
}

static var _solid: StandardMaterial3D
static var _mark: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.vertex_color_is_srgb = true
		_solid.albedo_texture = load(TEXTURES % "blindaje")
		_solid.albedo_color = Color(1.95, 1.95, 1.95)      # la textura de desgaste es gris medio
		_solid.uv1_triplanar = true
		_solid.uv1_scale = Vector3.ONE * 3.2
		_solid.metallic = 0.2
		_solid.roughness = 0.74
	return _solid


static func mark_material() -> StandardMaterial3D:
	if _mark == null:
		_mark = StandardMaterial3D.new()
		_mark.albedo_texture = load(TEXTURES % "marcas")
		_mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mark.alpha_scissor_threshold = 0.45
		_mark.roughness = 0.7
	return _mark


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


static func _cell(name: String) -> Rect2:
	var r: Rect2 = MARKS[name]
	return Rect2(r.position / 1024.0, r.size / 1024.0)


## Marca de ese ancho sobre una cara que mira a -Z, con su proporción.
static func _paint(b: FacetBuilder, name: String, width: float, xf: Transform3D, keep := false) -> void:
	var r: Rect2 = MARKS[name]
	b.decal(_cell(name), Vector2(width, width * r.size.y / r.size.x), xf, keep)


## Construye una parte. Falso si no tiene versión propia y hay que usar la de siempre.
static func build(b: FacetBuilder, name: String) -> bool:
	b.edge_tone = 1.65
	b.swap = {ProtagonistMesh.VIOLET: CLOTH, ProtagonistMesh.GREY: METAL * 0.62, ProtagonistMesh.BLACK: BLACK * 1.5, ProtagonistMesh.GREEN: GREEN, ProtagonistMesh.RED: BLACK}
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	match name.trim_suffix("_l").trim_suffix("_r"):
		"head": _head(b)
		"torso": _torso(b)
		"antenna": _antenna(b)
		"hips": _hips(b)
		"arm": _arm(b)
		"fore": _fore(b)
		"leg": _leg(b, s)
		"shin": _shin(b, s)
		"foot": _foot(b)
		"fp_arm": _fp_arm(b)
		_: return false
	return true


# ------------------------------------------------------------------ cabeza

static func _on_mask(u: float, y: float, out := 0.0) -> Vector3:
	# Mascarilla en cuña: ancha en los pómulos, estrecha en la barbilla y con quilla en el centro.
	var k := clampf((0.14 - y) / 0.115, 0.0, 1.0)
	var keel := 0.022 * (1.0 - absf(u))
	return ProtagonistMesh._round(u * 1.45, y, 0.104 - k * 0.032 + out, 0.112 + keel - k * 0.014 + out, 0.1)


static func _mask_top(u: float) -> float:
	return 0.128 + 0.026 * smoothstep(0.0, 0.7, absf(u))


static func _mask_low(u: float) -> float:
	return 0.018 + 0.05 * smoothstep(0.25, 1.0, absf(u))


static func _head(b: FacetBuilder) -> void:
	# Cuello y pasamontañas.
	b.loft([[-0.07, 0.058, 0.058], [0.07, 0.054, 0.056]], 0.02, BLACK)
	for y in [-0.04, -0.012, 0.016]:
		b.loft([[y, 0.063, 0.063], [y + 0.014, 0.062, 0.062]], 0.022, CLOTH)
	b.skin([ProtagonistMesh._head_ring(0.03, 0.055, 0.082, 0.07), ProtagonistMesh._head_ring(0.09, 0.086, 0.1, 0.094), ProtagonistMesh._head_ring(0.18, 0.1, 0.1, 0.108), ProtagonistMesh._head_ring(0.22, 0.1, 0.1, 0.106)], BLACK)
	# Casco: facetas grandes; baja por los lados y la nuca.
	var rings: Array = []
	for row: Array in [[0.93, 0.0], [1.03, 0.02], [1.03, 0.34], [0.97, 0.64], [0.8, 0.88], [0.5, 1.0], [0.16, 1.02]]:
		var r := PackedVector3Array()
		for i in 14:
			var a := TAU * i / 14
			var f := smoothstep(0.7, 1.35, absf(wrapf(a, -PI, PI)))
			r.append(ProtagonistMesh._round(a, lerpf(lerpf(0.222, 0.082, f), 0.32, row[1]), 0.12 * row[0], 0.13 * row[0], 0.137 * row[0]))
		rings.append(r)
	b.skin(rings, PLATE, Transform3D.IDENTITY, [2, 5, 9, 12])
	# Ceja, cresta con su placa y contrapeso de la nuca.
	b.plate([Vector2(-0.075, -0.016), Vector2(0.075, -0.016), Vector2(0.056, 0.03), Vector2(-0.056, 0.03)], 0.012, PLATE, _x(Vector3(0, 0.246, -0.12), Vector3(0.36, 0, 0)), 0.005)
	b.slab(Vector3(0.056, 0.014, 0.17), PLATE_DARK, _x(Vector3(0, 0.324, 0.004)), 0.005)
	b.slab(Vector3(0.034, 0.012, 0.06), BLACK, _x(Vector3(0, 0.331, -0.03)), 0.004)
	b.slab(Vector3(0.03, 0.026, 0.02), BLACK, _x(Vector3(0, 0.287, -0.121), Vector3(0.6, 0, 0)), 0.004)
	b.slab(Vector3(0.1, 0.075, 0.026), PLATE, _x(Vector3(0, 0.2, 0.142), Vector3(-0.1, 0, 0)), 0.008)
	_paint(b, "triangulo", 0.034, _x(Vector3(0, 0.2, 0.1575), Vector3(-0.1, PI, 0)))
	b.slab(Vector3(0.07, 0.03, 0.018), BLACK, _x(Vector3(0, 0.138, 0.14), Vector3(0.1, 0, 0)), 0.004)
	for s in [-1.0, 1.0]:
		# Orejeras rectangulares grandes, raíl y triángulo en el lateral.
		var ear := _x(Vector3(s * 0.112, 0.15, 0.018), Vector3(0, -s * PI * 0.5, 0))
		b.plate([Vector2(-0.04, -0.056), Vector2(0.034, -0.056), Vector2(0.044, -0.03), Vector2(0.044, 0.042), Vector2(0.03, 0.056), Vector2(-0.04, 0.056)], 0.03, PLATE, ear, 0.008)
		b.plate([Vector2(-0.022, -0.036), Vector2(0.024, -0.036), Vector2(0.024, 0.034), Vector2(-0.022, 0.034)], 0.036, BLACK, ear, 0.005)
		b.slab(Vector3(0.018, 0.05, 0.012), METAL, ear * _x(Vector3(0.0, 0, -0.036)), 0.003)
		b.slab(Vector3(0.012, 0.02, 0.12), BLACK, _x(Vector3(s * 0.119, 0.228, 0.0), Vector3(0, 0, s * 0.2)), 0.004)
		_paint(b, "triangulo", 0.03, _x(Vector3(s * 0.066, 0.291, -0.076), Vector3(0.82, -s * 0.72, 0)))
	# Visera: banda negra que envuelve la cara, con su marco.
	var top: Array[Vector3] = []
	var low: Array[Vector3] = []
	var cols := 10
	for i in cols + 1:
		var u := float(i) / cols * 2.0 - 1.0
		top.append(_on_visor(u, _visor_top(u)))
		low.append(_on_visor(u, _mask_top(u)))
	for i in cols:
		b._quad(top[i], top[i + 1], low[i + 1], low[i], Vector3(top[i].x, 0, top[i].z), VISOR, false)
	b.cable(top, 0.0065, PLATE_DARK, Transform3D.IDENTITY, 4)
	# Mascarilla de dientes.
	b.patch(_cell("dientes"), 12, 4, func(p: float, v: float) -> Vector3:
		var u := 1.0 - p * 2.0
		return _on_mask(u, lerpf(_mask_top(u), _mask_low(u), v)), Vector3(0, 0.08, 0.02), false, true)
	b.cable(low, 0.0036, WHITE, Transform3D.IDENTITY, 4)
	var chin: Array[Vector3] = []
	for i in cols + 1:
		var u := float(i) / cols * 2.0 - 1.0
		chin.append(_on_mask(u, _mask_low(u)))
	b.cable(chin, 0.006, BLACK, Transform3D.IDENTITY, 4)
	# Línea verde quebrada y sensor.
	var line: Array[Vector3] = []
	var bends: Array[Vector2] = [Vector2(-0.9, 0.2), Vector2(-0.5, 0.182), Vector2(-0.36, 0.168), Vector2(-0.08, 0.158), Vector2(0.08, 0.156), Vector2(0.62, 0.176), Vector2(0.88, 0.198)]
	for i in bends.size() - 1:
		for k in 3:
			var p := bends[i].lerp(bends[i + 1], k / 3.0)
			line.append(_on_visor(p.x, p.y, 0.0035))
	b.cable(line, 0.0027, GREEN, Transform3D.IDENTITY, 4, false, true)
	var eye := _x(_on_visor(0.0, 0.156, -0.002))
	b.disc(0.0105, 0.006, GREEN, eye, 8, true)
	b.disc(0.006, 0.009, LIME, eye, 8, true)


static func _on_visor(u: float, y: float, out := 0.0) -> Vector3:
	return ProtagonistMesh._round(u * 1.4, y, 0.109 + out, 0.118 + 0.018 * (1.0 - absf(u)) + out, 0.1)


static func _visor_top(u: float) -> float:
	return 0.222 - 0.012 * smoothstep(0.6, 1.0, absf(u))


# ------------------------------------------------------------------ torso

static func _torso(b: FacetBuilder) -> void:
	# Cintura de tela con anillos.
	b.loft([[-0.05, 0.108, 0.085], [0.03, 0.106, 0.084], [0.1, 0.12, 0.092], [0.15, 0.14, 0.1]], 0.034, CLOTH)
	for i in 3:
		b.loft([[-0.03 + i * 0.042, 0.112, 0.089], [-0.01 + i * 0.042, 0.112, 0.089]], 0.034, BLACK)
	b.loft([[0.12, 0.135, 0.098], [0.2, 0.162, 0.112], [0.34, 0.178, 0.116], [0.43, 0.158, 0.104], [0.49, 0.1, 0.08]], 0.038, CLOTH)
	# Peto: base, placa hexagonal con las letras y banda con PMC.
	b.plate([Vector2(-0.12, 0.12), Vector2(0.12, 0.12), Vector2(0.16, 0.17), Vector2(0.165, 0.3), Vector2(0.14, 0.43), Vector2(-0.14, 0.43), Vector2(-0.165, 0.3), Vector2(-0.16, 0.17)], 0.03, BLACK, _x(Vector3(0, 0, -0.104)), 0.01)
	var chest := _x(Vector3(0, 0.355, -0.132), Vector3(-0.05, 0, 0))
	b.plate([Vector2(-0.098, -0.056), Vector2(0.098, -0.056), Vector2(0.13, -0.018), Vector2(0.116, 0.062), Vector2(0.084, 0.076), Vector2(-0.084, 0.076), Vector2(-0.116, 0.062), Vector2(-0.13, -0.018)], 0.026, PLATE, chest, 0.009)
	_paint(b, "letras", 0.142, chest * _x(Vector3(0, 0.01, -0.0268)))
	for p: Vector2 in [Vector2(-0.1, -0.034), Vector2(0.1, -0.034), Vector2(-0.092, 0.056), Vector2(0.092, 0.056)]:
		b.disc(0.0055, 0.028, METAL, chest * _x(Vector3(p.x, p.y, 0)), 6)
	b.slab(Vector3(0.235, 0.044, 0.026), BLACK, _x(Vector3(0, 0.27, -0.138)), 0.006)
	b.slab(Vector3(0.115, 0.036, 0.016), PLATE_DARK, _x(Vector3(-0.05, 0.27, -0.15)), 0.004)
	_paint(b, "pmc", 0.066, _x(Vector3(-0.05, 0.27, -0.1586)))
	for i in 2:
		b.slab(Vector3(0.036, 0.034, 0.02), CLOTH, _x(Vector3(0.04 + i * 0.044, 0.27, -0.15)), 0.005)
	# Cuatro portacargadores.
	for i in 4:
		var x := -0.0975 + i * 0.065
		b.slab(Vector3(0.056, 0.1, 0.044), PLATE, _x(Vector3(x, 0.182, -0.15)), 0.008)
		b.slab(Vector3(0.06, 0.036, 0.05), PLATE_DARK, _x(Vector3(x, 0.217, -0.15)), 0.007)
		b.slab(Vector3(0.016, 0.03, 0.01), BLACK, _x(Vector3(x, 0.196, -0.176)), 0.003)
		b.slab(Vector3(0.04, 0.008, 0.006), BLACK, _x(Vector3(x, 0.158, -0.172)), 0.002)
	for s in [-1.0, 1.0]:
		# Costados, tirantes con hebilla y placas del hombro.
		b.slab(Vector3(0.034, 0.17, 0.17), PLATE_DARK, _x(Vector3(s * 0.168, 0.215, 0.0), Vector3(0, 0, s * -0.12)), 0.01)
		for i in 2:
			b.slab(Vector3(0.04, 0.02, 0.18), BLACK, _x(Vector3(s * (0.163 + i * 0.009), 0.175 + i * 0.07, 0.0), Vector3(0, 0, s * -0.12)), 0.004)
		b.slab(Vector3(0.066, 0.13, 0.026), PLATE, _x(Vector3(s * 0.12, 0.44, -0.112), Vector3(-0.42, 0, s * 0.14)), 0.008)
		b.slab(Vector3(0.074, 0.028, 0.17), PLATE, _x(Vector3(s * 0.116, 0.497, -0.005), Vector3(0, 0, s * -0.22)), 0.009)
		b.slab(Vector3(0.05, 0.014, 0.1), BLACK, _x(Vector3(s * 0.118, 0.512, -0.005), Vector3(0, 0, s * -0.22)), 0.004)
		b.slab(Vector3(0.04, 0.026, 0.014), METAL, _x(Vector3(s * 0.12, 0.425, -0.133), Vector3(-0.42, 0, s * 0.14)), 0.004)
		b.slab(Vector3(0.066, 0.13, 0.024), PLATE, _x(Vector3(s * 0.12, 0.44, 0.11), Vector3(0.36, 0, s * 0.14)), 0.008)
	# Cuello alto y grueso.
	var c1: Array = []
	var c2: Array = []
	for i in 10:
		var a := TAU * i / 10
		c1.append(Vector3(sin(a) * 0.1, 0.478 - 0.012 * cos(a), -cos(a) * 0.094))
		c2.append(Vector3(sin(a) * 0.086, 0.52 - 0.012 * cos(a), -cos(a) * 0.082))
	b.cable(c1, 0.032, CLOTH, Transform3D.IDENTITY, 6, true)
	b.cable(c2, 0.026, BLACK, Transform3D.IDENTITY, 6, true)
	# Espalda: placa grande con el tiburón y, debajo, caja con PMC y bolsa.
	var back := _x(Vector3(0, 0.33, 0.112), Vector3(0, PI, 0))
	b.plate([Vector2(-0.1, -0.125), Vector2(0.1, -0.125), Vector2(0.152, -0.06), Vector2(0.158, 0.06), Vector2(0.118, 0.125), Vector2(-0.118, 0.125), Vector2(-0.158, 0.06), Vector2(-0.152, -0.06)], 0.05, PLATE, back, 0.012)
	b.plate([Vector2(-0.082, -0.104), Vector2(0.082, -0.104), Vector2(0.128, -0.05), Vector2(0.132, 0.052), Vector2(0.1, 0.104), Vector2(-0.1, 0.104), Vector2(-0.132, 0.052), Vector2(-0.128, -0.05)], 0.058, PLATE, back, 0.005)
	_paint(b, "tiburon", 0.232, back * _x(Vector3(0, 0.002, -0.0588)))
	b.slab(Vector3(0.09, 0.03, 0.04), BLACK, _x(Vector3(0, 0.468, 0.12), Vector3(0.1, 0, 0)), 0.008)
	b.slab(Vector3(0.115, 0.07, 0.05), BLACK, _x(Vector3(0.052, 0.155, 0.13)), 0.009)
	_paint(b, "pmc", 0.08, _x(Vector3(0.052, 0.155, 0.1558), Vector3(0, PI, 0)))
	b.slab(Vector3(0.076, 0.082, 0.056), PLATE, _x(Vector3(-0.06, 0.152, 0.128)), 0.01)
	b.slab(Vector3(0.08, 0.03, 0.062), PLATE_DARK, _x(Vector3(-0.06, 0.182, 0.128)), 0.008)
	b.slab(Vector3(0.24, 0.05, 0.03), CLOTH, _x(Vector3(0, 0.085, 0.092)), 0.008)


static func _antenna(b: FacetBuilder) -> void:
	b.slab(Vector3(0.04, 0.07, 0.034), BLACK, _x(Vector3(0, 0.015, 0)), 0.007)
	b.loft([[0.04, 0.011, 0.009], [0.08, 0.013, 0.01], [0.22, 0.012, 0.009], [0.25, 0.006, 0.006]], 0.004, CLOTH)
	b.loft([[0.1, 0.0145, 0.0115], [0.112, 0.0145, 0.0115]], 0.004, METAL)


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder) -> void:
	b.loft([[-0.055, 0.044, 0.048], [-0.02, 0.058, 0.058], [0.03, 0.054, 0.054], [0.055, 0.03, 0.035]], 0.022, CLOTH)
	b.loft([[-0.04, 0.046, 0.05], [-0.1, 0.055, 0.058], [-0.18, 0.05, 0.054], [-0.24, 0.038, 0.042]], 0.018, CLOTH)
	# Placa del bíceps, bajo la hombrera.
	b.loft([[-0.225, 0.02, 0.05, 0.034], [-0.2, 0.026, 0.06, 0.036], [-0.13, 0.026, 0.062, 0.04], [-0.1, 0.02, 0.054, 0.036]], 0.014, PLATE)
	b.slab(Vector3(0.09, 0.018, 0.116), BLACK, _x(Vector3(0.012, -0.19, 0)), 0.006)
	# Hombrera grande en gota: cresta arriba y punta hacia abajo, en dos capas.
	b.loft([[0.118, 0.014, 0.04, 0.012], [0.09, 0.036, 0.075, 0.03], [0.01, 0.04, 0.1, 0.066], [-0.075, 0.038, 0.104, 0.088], [-0.13, 0.03, 0.088, 0.092], [-0.152, 0.018, 0.066, 0.086]], 0.026, PLATE)
	# Placa delantera del hombro, con las fauces, y la de fuera, con las fauces y el triángulo.
	var front := _x(Vector3(0.07, -0.028, -0.094), Vector3(0, -0.42, 0.1))
	b.plate([Vector2(-0.05, -0.078), Vector2(0.034, -0.1), Vector2(0.062, -0.05), Vector2(0.05, 0.07), Vector2(0.01, 0.11), Vector2(-0.046, 0.09), Vector2(-0.06, 0.0)], 0.016, PLATE, front, 0.007)
	_paint(b, "fauces", 0.118, front * _x(Vector3(0.0, -0.028, -0.0168), Vector3(0, 0, -0.35)))
	_paint(b, "triangulo", 0.03, front * _x(Vector3(-0.004, 0.058, -0.0168)))
	var side := _x(Vector3(0.103, -0.02, 0.004), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.34, 0, 0))
	b.plate([Vector2(-0.056, -0.115), Vector2(0.05, -0.115), Vector2(0.088, -0.04), Vector2(0.07, 0.07), Vector2(0.022, 0.112), Vector2(-0.04, 0.108), Vector2(-0.082, 0.06), Vector2(-0.09, -0.04)], 0.02, PLATE, side, 0.008)
	_paint(b, "fauces", 0.166, side * _x(Vector3(0.0, -0.036, -0.0208), Vector3(0, 0, -0.1)))
	_paint(b, "triangulo", 0.038, side * _x(Vector3(0.012, 0.062, -0.0208)))
	for p: Vector2 in [Vector2(-0.064, -0.03), Vector2(0.066, 0.036), Vector2(0.03, -0.1)]:
		b.disc(0.0065, 0.024, METAL, side * _x(Vector3(p.x, p.y, 0)), 6)


static func _fore(b: FacetBuilder) -> void:
	b.disc(0.036, 0.086, BLACK, _x(Vector3(0.043, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.loft([[0.0, 0.034, 0.038], [-0.035, 0.046, 0.05], [-0.12, 0.046, 0.05], [-0.2, 0.038, 0.042], [-0.26, 0.03, 0.032]], 0.016, CLOTH)
	# Codera y brazal de placas.
	b.plate([Vector2(-0.034, -0.04), Vector2(0.034, -0.04), Vector2(0.04, 0.016), Vector2(0.0, 0.046), Vector2(-0.04, 0.016)], 0.02, PLATE, _x(Vector3(0.012, 0.0, 0.036), Vector3(0, PI, 0)), 0.007)
	b.loft([[-0.225, 0.034, 0.038, 0.006], [-0.2, 0.045, 0.05, 0.008], [-0.08, 0.055, 0.06, 0.01], [-0.05, 0.05, 0.054, 0.01]], 0.02, PLATE)
	var side := _x(Vector3(0.05, -0.05, 0.004), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.026, -0.17), Vector2(0.026, -0.17), Vector2(0.044, -0.06), Vector2(0.038, 0.05), Vector2(0.0, 0.08), Vector2(-0.038, 0.05), Vector2(-0.044, -0.06)], 0.024, PLATE, side, 0.008)
	b.plate([Vector2(-0.012, -0.12), Vector2(0.014, -0.12), Vector2(0.022, -0.03), Vector2(-0.02, -0.03)], 0.028, PLATE_DARK, side, 0.004)
	_paint(b, "triangulo", 0.032, side * _x(Vector3(0.0, 0.012, -0.0248)))
	_paint(b, "galones", 0.04, _x(Vector3(0.008, -0.13, -0.0608), Vector3(-0.03, 0, 0)))
	b.loft([[-0.235, 0.036, 0.04], [-0.256, 0.036, 0.04]], 0.014, BLACK)


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.12, 0.045, 0.055], [-0.06, 0.095, 0.086], [0.0, 0.13, 0.098], [0.05, 0.128, 0.096]], 0.03, CLOTH)
	# Placa central larga, con dos rayas rojas a los lados.
	b.plate([Vector2(-0.03, -0.15), Vector2(0.03, -0.15), Vector2(0.046, -0.1), Vector2(0.05, 0.03), Vector2(-0.05, 0.03), Vector2(-0.046, -0.1)], 0.026, PLATE, _x(Vector3(0, 0, -0.094), Vector3(-0.1, 0, 0)), 0.009)
	b.slab(Vector3(0.05, 0.012, 0.01), PLATE_DARK, _x(Vector3(0, -0.02, -0.122), Vector3(-0.1, 0, 0)), 0.003)
	b.loft([[0.034, 0.142, 0.11], [0.044, 0.148, 0.116], [0.084, 0.148, 0.116], [0.092, 0.142, 0.11]], 0.034, BLACK)
	b.slab(Vector3(0.056, 0.038, 0.018), METAL, _x(Vector3(0, 0.064, -0.12)), 0.005)
	for s in [-1.0, 1.0]:
		b.plate([Vector2(-0.008, -0.05), Vector2(0.006, -0.05), Vector2(0.012, 0.03), Vector2(-0.004, 0.03)], 0.004, RED, _x(Vector3(s * 0.066, -0.012, -0.098), Vector3(0, s * -0.3, s * -0.25)), 0.001)
		for d: Array in [[Vector3(s * 0.112, 0.022, -0.108), s * -0.35, 0.066], [Vector3(s * 0.172, 0.018, -0.01), s * -PI * 0.5, 0.074], [Vector3(s * 0.066, 0.02, 0.124), PI, 0.076]]:
			var p := _x(d[0], Vector3(0, d[1], 0))
			b.slab(Vector3(d[2], 0.1, 0.056), PLATE, p, 0.01)
			b.slab(Vector3(d[2] + 0.005, 0.038, 0.062), PLATE_DARK, p * _x(Vector3(0, 0.034, 0)), 0.008)
			b.slab(Vector3(0.018, 0.03, 0.01), BLACK, p * _x(Vector3(0, 0.012, -0.031)), 0.003)
	b.slab(Vector3(0.075, 0.13, 0.026), PLATE, _x(Vector3(0, -0.02, 0.118), Vector3(0.1, 0, 0)), 0.009)


static func _leg(b: FacetBuilder, s: float) -> void:
	b.loft([[0.045, 0.05, 0.06], [0.0, 0.074, 0.084, 0.004], [-0.09, 0.086, 0.094, 0.012], [-0.19, 0.08, 0.086, 0.012], [-0.27, 0.064, 0.07, 0.004], [-0.325, 0.05, 0.054]], 0.026, CLOTH)
	# Placa del muslo en rombo: triángulo en la derecha, fauces y rojo en la izquierda.
	var thigh := _x(Vector3(0.018, -0.12, -0.088), Vector3(0.03, -0.16, 0))
	b.plate([Vector2(-0.03, -0.115), Vector2(0.022, -0.13), Vector2(0.062, -0.05), Vector2(0.066, 0.03), Vector2(0.02, 0.1), Vector2(-0.03, 0.085), Vector2(-0.06, 0.0)], 0.022, PLATE, thigh, 0.009)
	if s > 0.0:
		_paint(b, "triangulo", 0.052, thigh * _x(Vector3(0.004, 0.02, -0.0228)))
	else:
		_paint(b, "fauces", 0.138, thigh * _x(Vector3(0.002, -0.036, -0.0228), Vector3(0, 0, -0.75)))
		_paint(b, "rayas", 0.034, thigh * _x(Vector3(-0.002, 0.052, -0.0226)))
	# Correas y placa de detrás.
	b.loft([[-0.013, 0.09, 0.098], [0.013, 0.09, 0.098]], 0.028, BLACK, _x(Vector3(0.012, -0.225, 0), Vector3(0, 0, 0.06)))
	b.loft([[-0.013, 0.094, 0.102], [0.013, 0.094, 0.102]], 0.028, BLACK, _x(Vector3(0.01, -0.05, 0), Vector3(0.05, 0, -0.16)))
	b.slab(Vector3(0.09, 0.13, 0.022), PLATE, _x(Vector3(0.01, -0.13, 0.094)), 0.009)
	if s > 0.0:
		# Funda grande con pistola.
		var h := _x(Vector3(0.118, -0.14, -0.006), Vector3(0.08, 0, 0.05))
		b.loft([[-0.12, 0.02, 0.04], [-0.1, 0.028, 0.054], [0.03, 0.033, 0.066], [0.08, 0.03, 0.06], [0.092, 0.022, 0.048]], 0.013, BLACK, h)
		b.slab(Vector3(0.014, 0.12, 0.074), PLATE_DARK, h * _x(Vector3(0.031, -0.01, 0.0)), 0.005)
		b.slab(Vector3(0.012, 0.026, 0.13), CLOTH, h * _x(Vector3(0.036, 0.034, 0.0)), 0.004)
		b.slab(Vector3(0.026, 0.085, 0.038), METAL, h * _x(Vector3(0.002, 0.105, 0.036), Vector3(0.35, 0, 0)), 0.007)
	else:
		for i in 2:
			var p := _x(Vector3(0.112, -0.12, -0.04 + i * 0.08), Vector3(0, 0, 0.06))
			b.slab(Vector3(0.04, 0.13, 0.07), PLATE_DARK if i == 0 else BLACK, p, 0.01)
			b.slab(Vector3(0.046, 0.042, 0.075), BLACK, p * _x(Vector3(0, 0.046, 0)), 0.008)


static func _shin(b: FacetBuilder, s: float) -> void:
	b.disc(0.042, 0.116, BLACK, _x(Vector3(0.058, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	# Rodillera con remate blanco.
	b.plate([Vector2(-0.034, -0.09), Vector2(0.034, -0.09), Vector2(0.054, -0.02), Vector2(0.048, 0.054), Vector2(-0.048, 0.054), Vector2(-0.054, -0.02)], 0.034, PLATE, _x(Vector3(0, 0, -0.046), Vector3(-0.08, 0, 0)), 0.012)
	b.plate([Vector2(0, -0.016), Vector2(0.012, -0.004), Vector2(0.01, 0.012), Vector2(-0.01, 0.012), Vector2(-0.012, -0.004)], 0.0015, WHITE, _x(Vector3(0, 0.006, -0.0802), Vector3(-0.08, 0, 0)), 0.0004)
	for x in [-1.0, 1.0]:
		b.slab(Vector3(0.018, 0.05, 0.05), PLATE_DARK, _x(Vector3(x * 0.06, 0, -0.012)), 0.006)
	b.loft([[-0.03, 0.04, 0.04], [-0.075, 0.06, 0.064, 0, 0.012], [-0.17, 0.064, 0.072, 0, 0.018], [-0.27, 0.052, 0.058, 0, 0.01], [-0.35, 0.042, 0.044], [-0.4, 0.036, 0.038]], 0.022, CLOTH)
	# Espinillera larga: PMC en vertical en la derecha, triángulo en la izquierda.
	var shin := _x(Vector3(0, -0.22, -0.046), Vector3(0.05, 0, 0))
	b.plate([Vector2(-0.024, -0.17), Vector2(0.024, -0.17), Vector2(0.036, -0.08), Vector2(0.054, 0.04), Vector2(0.044, 0.105), Vector2(-0.044, 0.105), Vector2(-0.054, 0.04), Vector2(-0.036, -0.08)], 0.026, PLATE, shin, 0.01)
	if s > 0.0:
		_paint(b, "pmc", 0.115, shin * _x(Vector3(0, 0.0, -0.0268), Vector3(0, 0, -PI * 0.5)))
	else:
		_paint(b, "triangulo", 0.034, shin * _x(Vector3(0, -0.07, -0.0268)))
	for x in [-1.0, 1.0]:
		b.loft([[-0.36, 0.008, 0.024], [-0.32, 0.014, 0.036], [-0.16, 0.016, 0.052, 0, 0.012], [-0.09, 0.012, 0.04, 0, 0.01]], 0.007, PLATE_DARK, _x(Vector3(x * 0.056, 0, 0), Vector3(0, 0, x * 0.06)))
	# Gemelo con galones.
	var calf := _x(Vector3(0, -0.185, 0.084), Vector3(0.06, PI, 0))
	b.plate([Vector2(-0.026, -0.13), Vector2(0.026, -0.13), Vector2(0.048, 0.0), Vector2(0.036, 0.09), Vector2(-0.036, 0.09), Vector2(-0.048, 0.0)], 0.02, PLATE, calf, 0.008)
	_paint(b, "galones", 0.066, calf * _x(Vector3(0, -0.02, -0.0208)))
	b.loft([[-0.4, 0.036, 0.04], [-0.45, 0.034, 0.038]], 0.014, BLACK)


static func _foot(b: FacetBuilder) -> void:
	b.loft([[0.03, 0.038, 0.042], [-0.03, 0.042, 0.048]], 0.016, BLACK)
	for x in [-1.0, 1.0]:
		b.disc(0.024, 0.014, METAL, _x(Vector3(x * 0.04, -0.012, 0.004), Vector3(0, -x * PI * 0.5, 0)), 8)
	# Bota blindada a lo largo de -Z, con puntera, empeine y talón.
	var lay := _x(Vector3(0, -0.052, 0), Vector3(-PI * 0.5, 0, 0))
	b.loft([[-0.085, 0.034, 0.028, 0, -0.012], [-0.06, 0.045, 0.04, 0, -0.004], [0.0, 0.05, 0.042, 0, 0.0], [0.07, 0.054, 0.032, 0, -0.01], [0.13, 0.05, 0.024, 0, -0.018], [0.155, 0.036, 0.016, 0, -0.024]], 0.014, CLOTH, lay)
	b.plate([Vector2(-0.034, -0.045), Vector2(0.034, -0.045), Vector2(0.04, 0.02), Vector2(0.026, 0.06), Vector2(-0.026, 0.06), Vector2(-0.04, 0.02)], 0.018, PLATE, _x(Vector3(0, -0.026, -0.058), Vector3(0.95, 0, 0)), 0.008)
	b.loft([[0.085, 0.056, 0.03, 0, -0.01], [0.135, 0.053, 0.026, 0, -0.016], [0.165, 0.038, 0.016, 0, -0.023]], 0.013, PLATE, lay)
	b.slab(Vector3(0.088, 0.045, 0.03), PLATE, _x(Vector3(0, -0.05, 0.076)), 0.009)
	b.slab(Vector3(0.106, 0.018, 0.25), BLACK, _x(Vector3(0, -0.091, -0.04)), 0.005)
	for i in 5:
		b.slab(Vector3(0.112, 0.008, 0.016), BLACK, _x(Vector3(0, -0.096, -0.14 + i * 0.05)), 0.002)


# ------------------------------------------------------------------ brazos en primera persona

static func _fp_arm(b: FacetBuilder) -> void:
	var t := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0))
	var lay := t * _x(Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	b.loft([[0.0, 0.028, 0.026], [0.03, 0.034, 0.032], [0.09, 0.046, 0.04], [0.2, 0.052, 0.046], [0.34, 0.05, 0.046], [0.52, 0.044, 0.042]], 0.015, CLOTH, lay)
	b.loft([[-0.012, 0.032, 0.03], [0.008, 0.036, 0.034], [0.024, 0.036, 0.034], [0.034, 0.032, 0.03]], 0.012, BLACK, lay)
	# Brazal: placa de arriba con triángulo y galones, y placa de fuera.
	var top := lay * _x(Vector3(0, 0, -0.036))
	b.plate([Vector2(-0.028, 0.05), Vector2(0.028, 0.05), Vector2(0.05, 0.1), Vector2(0.056, 0.26), Vector2(0.04, 0.35), Vector2(-0.04, 0.35), Vector2(-0.056, 0.26), Vector2(-0.05, 0.1)], 0.022, PLATE, top, 0.008)
	b.plate([Vector2(-0.034, 0.15), Vector2(0.034, 0.15), Vector2(0.04, 0.25), Vector2(0.03, 0.32), Vector2(-0.03, 0.32), Vector2(-0.04, 0.25)], 0.028, PLATE, top, 0.005)
	_paint(b, "triangulo", 0.034, top * _x(Vector3(0, 0.108, -0.0228), Vector3(0, 0, PI)))
	_paint(b, "galones", 0.056, top * _x(Vector3(0, 0.225, -0.0288), Vector3(0, 0, PI)))
	for p: Vector2 in [Vector2(0.036, 0.1), Vector2(-0.036, 0.1), Vector2(0.036, 0.336), Vector2(-0.036, 0.336)]:
		b.disc(0.005, 0.025, METAL, top * _x(Vector3(p.x, p.y, 0)), 6)
	var out := t * _x(Vector3(0.048, 0.0, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(0.055, -0.014), Vector2(0.1, -0.034), Vector2(0.28, -0.038), Vector2(0.37, -0.012), Vector2(0.35, 0.034), Vector2(0.14, 0.038), Vector2(0.07, 0.018)], 0.018, PLATE, out, 0.008)
	b.plate([Vector2(0.12, -0.016), Vector2(0.26, -0.018), Vector2(0.3, 0.0), Vector2(0.27, 0.018), Vector2(0.14, 0.02)], 0.022, PLATE_DARK, out, 0.004)
	b.slab(Vector3(0.014, 0.2, 0.05), PLATE_DARK, lay * _x(Vector3(-0.054, 0.2, 0)), 0.005)
	b.loft([[0.4, 0.056, 0.05], [0.42, 0.056, 0.05]], 0.016, BLACK, lay)
