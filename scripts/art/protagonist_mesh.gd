class_name ProtagonistMesh
## Mallas del protagonista (soldado robot de la referencia de Sergio): casco con visera negra y
## línea verde, chaleco con portacargadores, hombreras grandes, funda en el muslo, antena, porra larga
## en el antebrazo izquierdo y piernas robóticas largas. Sin letras ni firmas.
## Cada parte es una malla (se calcula una vez y se comparte). Mira a -Z; +X es su derecha.

const BLACK := Color(0.13, 0.13, 0.145)     # blindaje
const GREY := Color(0.27, 0.275, 0.29)      # estructura y casco
const VIOLET := Color(0.275, 0.27, 0.335)    # cuerpo robótico
const DARK := Color(0.045, 0.045, 0.055)    # huecos, pistones y visera
const STRAP := Color(0.085, 0.085, 0.1)
const WHITE := Color(0.78, 0.8, 0.82)       # marcas pintadas
const RED := Color(0.75, 0.16, 0.17)        # cables
const GREEN := Color(0.12, 0.88, 0.5)       # luces
const LIME := Color(0.8, 1.0, 0.45)         # centro de la visera

static var _meshes := {}
static var _solid: StandardMaterial3D


static func solid_material() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.vertex_color_is_srgb = true
		_solid.metallic = 0.3
		_solid.roughness = 0.55
	return _solid


## Material de las luces: uno por personaje, para poder subirlas con los impulsos.
static func light_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	return m


## skin: aspecto del personaje (ShopConfig, look.model); "" = el de serie. Las mallas de cada uno se guardan aparte.
static func part(name: String, skin := "") -> ArrayMesh:
	var key := name + "|" + skin
	if not _meshes.has(key):
		var b := FacetBuilder.new()
		match "" if _own(b, name, skin) else name:
			"head": _head(b)
			"torso": _torso(b)
			"antenna": _antenna(b)
			"hips": _hips(b)
			"arm_l", "arm_r": _arm(b, _side(b, name))
			"fore_l", "fore_r": _fore(b, _side(b, name))
			"hand_l", "hand_r": _hand(b, _side(b, name))
			"leg_l", "leg_r": _leg(b, _side(b, name))
			"shin_l", "shin_r": _shin(b, _side(b, name))
			"foot_l", "foot_r": _foot(b, _side(b, name))
			"fp_arm_l", "fp_arm_r": _fp_arm(b, _side(b, name))
			"fp_grip_l", "fp_grip_r": _fp_grip(b, _side(b, name))
			"fp_open_l": _fp_open(b, _side(b, name))
			"fp_oil_1", "fp_oil_2", "fp_oil_3": _fp_oil(b, int(name.right(1)))
		_meshes[key] = b.commit()
	return _meshes[key]


## Verdadero si el aspecto tiene su propia versión de la pieza (y la deja construida).
static func _own(b: FacetBuilder, name: String, skin: String) -> bool:
	match skin:
		"angry_shark": return AngrySharkMesh.build(b, name)
		"unicornio": return UnicornMesh.build(b, name)
		"reactor": return ReactorMesh.build(b, name)
		"payaso": return ClownMesh.build(b, name)
		"peaky": return PeakyMesh.build(b, name)
		"alien": return AlienMesh.build(b, name)
	return false


## Crea la pieza en la escena con sus dos materiales.
static func instance(parent: Node3D, name: String, light: Material, skin := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	dress(mi, name, light, skin)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Pone (o cambia) la malla y los materiales de una pieza ya creada.
static func dress(mi: MeshInstance3D, name: String, light: Material, skin := "") -> void:
	mi.mesh = part(name, skin)
	for s in mi.mesh.get_surface_count():
		var m := light
		match mi.mesh.surface_get_name(s):
			"solido":
				match skin:
					"angry_shark": m = AngrySharkMesh.solid_material()
					"unicornio": m = UnicornMesh.solid_material()
					"reactor": m = ReactorMesh.solid_material()
					"payaso": m = ClownMesh.solid_material()
					"peaky": m = PeakyMesh.solid_material()
					"alien": m = AlienMesh.solid_material()
					_: m = solid_material()
			"marca":
				match skin:
					"unicornio": m = UnicornMesh.mark_material()
					"reactor": m = ReactorMesh.mark_material()
					"payaso": m = ClownMesh.mark_material()
					"peaky": m = PeakyMesh.mark_material()
					"alien": m = AlienMesh.mark_material()
					_: m = AngrySharkMesh.mark_material()
		mi.set_surface_override_material(s, m)


## Aspecto que lleva puesto el personaje, según la tienda.
static func worn_skin() -> String:
	return look_of(Progression.cosmetic_on("personaje"))


static func look_of(cosmetic: String) -> String:
	return ShopConfig.cosmetic(cosmetic).get("look", {}).get("model", "")


## Las piezas se modelan para la derecha; la izquierda es su reflejo.
static func _side(b: FacetBuilder, name: String) -> float:
	var s := -1.0 if name.ends_with("_l") else 1.0
	b.base = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	return s


static func _x(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return FacetBuilder.at(pos, rot)


## Triángulo pintado (solo el contorno).
static func _triangle(b: FacetBuilder, r: float, xf: Transform3D) -> void:
	var p := [Vector2(-r, r * 0.6), Vector2(r, r * 0.6), Vector2(0, -r)]
	b.strokes([[p[0], p[1]], [p[1], p[2]], [p[2], p[0]]], r * 0.28, WHITE, xf)


## Tres rayas de unidad.
static func _hashes(b: FacetBuilder, w: float, xf: Transform3D) -> void:
	b.strokes([[Vector2(-w, 0.012), Vector2(w, 0.012)], [Vector2(-w * 0.8, 0), Vector2(w * 0.9, 0)], [Vector2(-w * 0.55, -0.012), Vector2(w * 0.8, -0.012)]], 0.004, WHITE, xf)


# ------------------------------------------------------------------ cabeza

## Punto de una sección de cabeza: a = 0 delante, crece hacia su derecha.
static func _round(a: float, y: float, hx: float, zf: float, zb: float) -> Vector3:
	return Vector3(sin(a) * hx, y, -cos(a) * (zf if cos(a) > 0.0 else zb))


static func _head_ring(y: float, hx: float, zf: float, zb: float, n := 14) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in n:
		r.append(_round(TAU * i / n, y, hx, zf, zb))
	return r


## Punto sobre la visera: u = -1..1 de lado a lado, y = altura.
static func _on_visor(u: float, y: float, out := 0.0) -> Vector3:
	var a := u * 1.32
	var keel := 0.016 * (1.0 - absf(u))
	var chin := clampf((0.13 - y) / 0.09, 0.0, 1.0)
	return _round(a, y, 0.104 + out - chin * 0.02, 0.121 + keel + out - chin * 0.012, 0.1)


static func _head(b: FacetBuilder) -> void:
	# Cuello con anillos y pistones.
	b.loft([[-0.06, 0.05, 0.05], [0.07, 0.045, 0.045]], 0.018, DARK)
	for y in [-0.03, -0.005, 0.02]:
		b.loft([[y, 0.054, 0.054], [y + 0.012, 0.054, 0.054]], 0.02, GREY)
	for s in [-1.0, 1.0]:
		b.cable([Vector3(s * 0.05, -0.05, 0.03), Vector3(s * 0.062, 0.0, 0.035), Vector3(s * 0.055, 0.06, 0.03)], 0.008, STRAP)
	# Mandíbula y cráneo.
	b.skin([_head_ring(0.03, 0.045, 0.085, 0.04), _head_ring(0.05, 0.066, 0.108, 0.06), _head_ring(0.1, 0.086, 0.11, 0.085), _head_ring(0.16, 0.096, 0.106, 0.1), _head_ring(0.2, 0.098, 0.1, 0.104)], VIOLET, Transform3D.IDENTITY, [2, 12])
	for s in [-1.0, 1.0]:
		b.slab(Vector3(0.012, 0.05, 0.05), GREY, _x(Vector3(s * 0.082, 0.085, -0.03), Vector3(0.3, s * 0.35, 0)), 0.004)
	# Casco: por delante acaba en la ceja; a los lados y atrás baja hasta la nuca.
	var rings: Array = []
	for row: Array in [[0.9, 0.0], [1.0, 0.0], [1.0, 0.3], [0.93, 0.62], [0.74, 0.86], [0.42, 0.98], [0.12, 1.0]]:
		var r := PackedVector3Array()
		for i in 16:
			var a := TAU * i / 16
			var f := smoothstep(0.75, 1.55, absf(wrapf(a, -PI, PI)))
			var low := lerpf(0.208, 0.085, f)
			var k: float = row[0]
			r.append(_round(a, lerpf(low, 0.312, row[1]), 0.117 * k, 0.128 * k, 0.132 * k))
		rings.append(r)
	b.skin(rings, GREY, Transform3D.IDENTITY, [3, 12])
	# Placas del casco: cresta, montura frontal, raíles laterales y contrapeso.
	b.slab(Vector3(0.05, 0.012, 0.15), BLACK, _x(Vector3(0, 0.313, 0.0)), 0.005)
	b.slab(Vector3(0.026, 0.012, 0.1), GREY, _x(Vector3(0, 0.322, 0.01)), 0.004)
	b.plate([Vector2(-0.042, -0.02), Vector2(0.042, -0.02), Vector2(0.034, 0.03), Vector2(-0.034, 0.03)], 0.014, BLACK, _x(Vector3(0, 0.252, -0.115), Vector3(0.42, 0, 0)))
	b.slab(Vector3(0.03, 0.02, 0.014), GREY, _x(Vector3(0, 0.256, -0.134), Vector3(0.42, 0, 0)), 0.004)
	b.strokes([[Vector2(-0.012, 0), Vector2(-0.004, 0.012)], [Vector2(-0.002, 0), Vector2(0.006, 0.012)]], 0.003, WHITE, _x(Vector3(-0.055, 0.255, -0.108), Vector3(0.45, 0.45, 0)))
	for s in [-1.0, 1.0]:
		b.slab(Vector3(0.012, 0.022, 0.12), BLACK, _x(Vector3(s * 0.113, 0.215, 0.0), Vector3(0, 0, s * 0.18)), 0.004)
		for i in 4:
			b.slab(Vector3(0.008, 0.026, 0.008), DARK, _x(Vector3(s * 0.119, 0.215, -0.045 + i * 0.03), Vector3(0, 0, s * 0.18)), 0.002)
		b.plate([Vector2(-0.05, -0.02), Vector2(0.02, -0.025), Vector2(0.045, 0.01), Vector2(0.03, 0.03), Vector2(-0.04, 0.028)], 0.008, BLACK, _x(Vector3(s * 0.088, 0.262, 0.0), Vector3(0, -s * PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(0.72, 0, 0)), 0.004)
		# Auriculares: el izquierdo es el grande, con micro y luz.
		var big := 1.2 if s < 0.0 else 1.0
		var ear := _x(Vector3(s * 0.108, 0.14, 0.012), Vector3(0, -s * PI * 0.5, 0))
		b.disc(0.044 * big, 0.022, BLACK, ear, 8)
		b.disc(0.03 * big, 0.03, GREY, ear, 8)
		b.disc(0.014 * big, 0.034, DARK, ear, 6)
		b.slab(Vector3(0.014, 0.06, 0.022), BLACK, _x(Vector3(s * 0.12, 0.18, 0.012), Vector3(0, 0, s * 0.14)), 0.004)
	b.slab(Vector3(0.018, 0.075, 0.03), GREY, _x(Vector3(-0.14, 0.15, 0.03), Vector3(-0.12, 0, 0)), 0.005)
	b.disc(0.006, 0.003, GREEN, _x(Vector3(-0.149, 0.17, 0.03), Vector3(0, PI * 0.5, 0)), 6, true)
	b.slab(Vector3(0.085, 0.05, 0.028), BLACK, _x(Vector3(0, 0.17, 0.142), Vector3(-0.12, 0, 0)), 0.007)
	b.slab(Vector3(0.05, 0.022, 0.012), GREY, _x(Vector3(0, 0.172, 0.16), Vector3(-0.12, 0, 0)), 0.003)
	# Visera negra en V, con quilla en el centro.
	var cols := 12
	var top: Array[Vector3] = []
	var low: Array[Vector3] = []
	for j in 4:
		for i in cols:
			var q: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u := float(c.x) / cols * 2.0 - 1.0
				q.append(_on_visor(u, lerpf(_visor_top(u), _visor_low(u), c.y / 4.0)))
			b._quad(q[0], q[1], q[2], q[3], q[0] - Vector3(0, q[0].y, 0), b._tone(DARK, false, false), false)
	for i in cols + 1:
		var u := float(i) / cols * 2.0 - 1.0
		top.append(_on_visor(u, _visor_top(u)))
		low.append(_on_visor(u, _visor_low(u)))
	b.cable(top, 0.0065, BLACK)
	b.cable(low, 0.0055, BLACK)
	# Línea verde y sensor central.
	var line: Array[Vector3] = []
	for p: Array in [[-0.93, 0.196], [-0.82, 0.162], [-0.5, 0.15], [-0.12, 0.136], [0.12, 0.136], [0.4, 0.158], [0.55, 0.16], [0.9, 0.186]]:
		line.append(_on_visor(p[0], p[1], 0.0015))
	b.cable(line, 0.0026, GREEN, Transform3D.IDENTITY, 4, false, true)
	var eye := _x(_on_visor(0.0, 0.136, -0.002))
	b.disc(0.0125, 0.006, GREEN, eye, 8, true)
	b.disc(0.0075, 0.009, LIME, eye, 8, true)
	# Cable rojo del cuello.
	b.cable([Vector3(-0.078, 0.095, -0.055), Vector3(-0.088, 0.06, -0.05), Vector3(-0.07, 0.02, -0.045), Vector3(-0.055, -0.03, -0.035)], 0.0045, RED)


static func _visor_top(u: float) -> float:
	return 0.198 + 0.02 * smoothstep(0.0, 0.35, absf(u)) - 0.03 * smoothstep(0.75, 1.0, absf(u))


static func _visor_low(u: float) -> float:
	return lerpf(0.042, 0.125, smoothstep(0.05, 0.8, absf(u))) + 0.02 * smoothstep(0.8, 1.0, absf(u))


# ------------------------------------------------------------------ torso

static func _torso(b: FacetBuilder) -> void:
	# Abdomen robótico: vértebras, placa central y cables rojos.
	b.loft([[-0.05, 0.095, 0.075], [0.03, 0.09, 0.072], [0.1, 0.105, 0.082], [0.15, 0.13, 0.095]], 0.03, GREY)
	for i in 4:
		b.loft([[-0.03 + i * 0.036, 0.099 - i * 0.001, 0.079], [-0.014 + i * 0.036, 0.099 - i * 0.001, 0.079]], 0.03, DARK)
	b.plate([Vector2(-0.032, -0.05), Vector2(0.032, -0.05), Vector2(0.044, 0.04), Vector2(0.036, 0.12), Vector2(-0.036, 0.12), Vector2(-0.044, 0.04)], 0.018, GREY, _x(Vector3(0, 0, -0.078)))
	b.strokes([[Vector2(-0.024, 0.03), Vector2(0.024, 0.03)], [Vector2(-0.02, 0.022), Vector2(-0.016, -0.03)], [Vector2(0.02, 0.022), Vector2(0.016, -0.03)]], 0.003, DARK, _x(Vector3(0, 0, -0.096)))
	for s in [-1.0, 1.0]:
		for k in 2:
			b.cable([Vector3(s * (0.108 - k * 0.014), 0.12, -0.082), Vector3(s * (0.092 - k * 0.014), 0.075, -0.094), Vector3(s * (0.074 - k * 0.012), 0.02, -0.096), Vector3(s * (0.066 - k * 0.012), -0.05, -0.088)], 0.0045, RED)
		b.plate([Vector2(-0.01, -0.028), Vector2(0.006, -0.028), Vector2(0.013, 0.028), Vector2(-0.004, 0.028)], 0.006, GREEN, _x(Vector3(s * 0.105, 0.105, -0.092), Vector3(0, s * -0.35, s * -0.35)), 0.001, true)
	# Caja torácica.
	b.loft([[0.12, 0.125, 0.092], [0.2, 0.155, 0.108], [0.34, 0.17, 0.112], [0.43, 0.15, 0.1], [0.48, 0.09, 0.075]], 0.035, VIOLET)
	# Chaleco: placa delantera, faja lateral y placa trasera.
	b.plate([Vector2(-0.105, 0.13), Vector2(0.105, 0.13), Vector2(0.152, 0.175), Vector2(0.158, 0.275), Vector2(0.128, 0.325), Vector2(0.115, 0.42), Vector2(-0.115, 0.42), Vector2(-0.128, 0.325), Vector2(-0.158, 0.275), Vector2(-0.152, 0.175)], 0.045, BLACK, _x(Vector3(0, 0, -0.098)), 0.013)
	b.plate([Vector2(-0.1, 0.335), Vector2(0.1, 0.335), Vector2(0.088, 0.41), Vector2(-0.088, 0.41)], 0.016, GREY, _x(Vector3(0, 0, -0.14)), 0.006)
	b.slab(Vector3(0.1, 0.05, 0.022), BLACK, _x(Vector3(0, 0.372, -0.163)), 0.006)
	b.strokes([[Vector2(-0.03, 0.02), Vector2(-0.03, -0.02)], [Vector2(0.03, 0.02), Vector2(0.03, -0.02)], [Vector2(-0.03, 0.006), Vector2(0.03, 0.006)]], 0.003, GREY, _x(Vector3(0, 0.372, -0.174)))
	# Parche sin letras: solo dos galones.
	b.slab(Vector3(0.092, 0.036, 0.012), DARK, _x(Vector3(0.036, 0.303, -0.147)), 0.004)
	b.strokes([[Vector2(-0.02, 0.008), Vector2(0, -0.006)], [Vector2(0, -0.006), Vector2(0.02, 0.008)], [Vector2(-0.02, -0.001), Vector2(0, -0.0125)], [Vector2(0, -0.0125), Vector2(0.02, -0.001)]], 0.0035, WHITE, _x(Vector3(0.036, 0.302, -0.153)))
	b.slab(Vector3(0.075, 0.026, 0.024), STRAP, _x(Vector3(-0.066, 0.302, -0.15)), 0.006)
	b.cable([Vector3(-0.1, 0.302, -0.162), Vector3(-0.03, 0.302, -0.164)], 0.008, GREY, Transform3D.IDENTITY, 6)
	# Tres portacargadores.
	for i in 3:
		var x := -0.072 + i * 0.072
		b.slab(Vector3(0.062, 0.105, 0.04), BLACK, _x(Vector3(x, 0.215, -0.16)), 0.008)
		b.slab(Vector3(0.066, 0.034, 0.046), STRAP, _x(Vector3(x, 0.257, -0.16)), 0.007)
		b.slab(Vector3(0.044, 0.016, 0.03), GREY, _x(Vector3(x, 0.279, -0.158)), 0.004)
		b.strokes([[Vector2(-0.022, 0.022), Vector2(-0.022, -0.04)], [Vector2(0.022, 0.022), Vector2(0.022, -0.04)], [Vector2(-0.022, -0.04), Vector2(0.022, -0.04)]], 0.0028, GREY, _x(Vector3(x, 0.215, -0.18)))
		b.strokes([[Vector2(0, -0.004), Vector2(0, -0.02)]], 0.005, WHITE, _x(Vector3(x, 0.215, -0.18)))
	for s in [-1.0, 1.0]:
		b.slab(Vector3(0.03, 0.15, 0.17), BLACK, _x(Vector3(s * 0.163, 0.215, 0.0), Vector3(0, 0, s * -0.12)), 0.01)
		for i in 3:
			b.slab(Vector3(0.036, 0.018, 0.15), STRAP, _x(Vector3(s * (0.157 + i * 0.006), 0.165 + i * 0.045, 0.0), Vector3(0, 0, s * -0.12)), 0.004)
		b.cable([Vector3(s * 0.172, 0.335, -0.06), Vector3(s * 0.166, 0.3, -0.085)], 0.005, GREEN, Transform3D.IDENTITY, 4, false, true)
		# Tirantes por encima del hombro, con hebilla.
		b.slab(Vector3(0.062, 0.13, 0.02), BLACK, _x(Vector3(s * 0.108, 0.425, -0.112), Vector3(-0.4, 0, s * 0.12)), 0.006)
		b.slab(Vector3(0.066, 0.022, 0.15), BLACK, _x(Vector3(s * 0.1, 0.487, -0.005), Vector3(0, 0, s * -0.2)), 0.007)
		b.slab(Vector3(0.04, 0.012, 0.11), GREY, _x(Vector3(s * 0.102, 0.499, -0.005), Vector3(0, 0, s * -0.2)), 0.004)
		b.slab(Vector3(0.062, 0.13, 0.02), BLACK, _x(Vector3(s * 0.108, 0.425, 0.108), Vector3(0.35, 0, s * 0.12)), 0.006)
		b.slab(Vector3(0.05, 0.022, 0.014), GREY, _x(Vector3(s * 0.108, 0.42, -0.126), Vector3(-0.4, 0, s * 0.12)), 0.004)
	# Cuello alto.
	var c1: Array = []
	var c2: Array = []
	for i in 12:
		var a := TAU * i / 12
		c1.append(Vector3(sin(a) * 0.088, 0.47 + 0.01 * cos(a) * -1.0, -cos(a) * 0.085))
		c2.append(Vector3(sin(a) * 0.076, 0.505 + 0.012 * cos(a) * -1.0, -cos(a) * 0.074))
	b.cable(c1, 0.028, BLACK, Transform3D.IDENTITY, 6, true)
	b.cable(c2, 0.02, STRAP, Transform3D.IDENTITY, 6, true)
	# Espalda: mochila de energía con rejillas, núcleo y bombonas.
	b.slab(Vector3(0.25, 0.27, 0.05), BLACK, _x(Vector3(0, 0.28, 0.125)), 0.014)
	b.slab(Vector3(0.18, 0.22, 0.07), GREY, _x(Vector3(0, 0.3, 0.17)), 0.016)
	for i in 4:
		b.slab(Vector3(0.13, 0.012, 0.012), DARK, _x(Vector3(0, 0.215 + i * 0.022, 0.206), Vector3(0.5, 0, 0)), 0.003)
	var core := _x(Vector3(0, 0.352, 0.204), Vector3(0, PI, 0))
	b.disc(0.045, 0.01, BLACK, core, 10)
	b.ring(0.03, 0.005, GREEN, core * _x(Vector3(0, 0, -0.011)))
	b.disc(0.016, 0.014, GREEN, core, 8, true)
	for s in [-1.0, 1.0]:
		b.cable([Vector3(s * 0.112, 0.19, 0.165), Vector3(s * 0.112, 0.37, 0.165)], 0.024, VIOLET, Transform3D.IDENTITY, 8)
		b.loft([[0.37, 0.022, 0.022, s * 0.112, 0.165], [0.395, 0.01, 0.01, s * 0.112, 0.165]], 0.008, GREY)
		b.loft([[0.19, 0.022, 0.022, s * 0.112, 0.165], [0.17, 0.012, 0.012, s * 0.112, 0.165]], 0.008, GREY)
		b.slab(Vector3(0.056, 0.016, 0.056), STRAP, _x(Vector3(s * 0.112, 0.28, 0.165)), 0.005)
		b.cable([Vector3(s * 0.07, 0.4, 0.19), Vector3(s * 0.09, 0.44, 0.17), Vector3(s * 0.08, 0.47, 0.11)], 0.007, DARK)
	b.slab(Vector3(0.14, 0.07, 0.04), BLACK, _x(Vector3(0, 0.1, 0.1)), 0.01)


static func _antenna(b: FacetBuilder) -> void:
	b.slab(Vector3(0.026, 0.05, 0.026), BLACK, _x(Vector3(0, 0.01, 0)), 0.006)
	b.loft([[0.03, 0.01, 0.007], [0.08, 0.013, 0.007], [0.36, 0.011, 0.006], [0.41, 0.004, 0.004]], 0.004, VIOLET)
	b.loft([[0.09, 0.015, 0.009], [0.1, 0.015, 0.009]], 0.004, DARK)
	b.disc(0.004, 0.003, GREEN, _x(Vector3(0, 0.34, -0.006)), 6, true)


# ------------------------------------------------------------------ brazos

static func _arm(b: FacetBuilder, s: float) -> void:
	# Articulación con aro verde de frente.
	b.loft([[-0.055, 0.04, 0.045], [-0.02, 0.056, 0.056], [0.025, 0.054, 0.054], [0.052, 0.03, 0.035]], 0.02, GREY)
	b.disc(0.046, 0.016, GREY, _x(Vector3(-0.012, 0.0, -0.05)), 10)
	b.disc(0.022, 0.02, DARK, _x(Vector3(-0.012, 0.0, -0.05)), 8)
	b.ring(0.029, 0.0042, GREEN, _x(Vector3(-0.012, 0.0, -0.067)))
	# Brazo con pistón interior.
	b.loft([[-0.04, 0.036, 0.04], [-0.1, 0.046, 0.05], [-0.18, 0.042, 0.046], [-0.235, 0.032, 0.035]], 0.014, VIOLET)
	b.cable([Vector3(-0.03, -0.06, 0.035), Vector3(-0.034, -0.22, 0.03)], 0.01, DARK, Transform3D.IDENTITY, 6)
	b.cable([Vector3(-0.044, -0.05, -0.03), Vector3(-0.05, -0.12, -0.036), Vector3(-0.036, -0.2, -0.032)], 0.004, GREEN, Transform3D.IDENTITY, 4, false, true)
	# Hombrera grande y angulosa que baja casi hasta el codo.
	b.loft([[0.105, 0.012, 0.045, 0.02], [0.075, 0.03, 0.07, 0.034], [0.0, 0.034, 0.094, 0.068], [-0.1, 0.036, 0.1, 0.09], [-0.17, 0.034, 0.092, 0.094], [-0.2, 0.022, 0.075, 0.088]], 0.022, BLACK)
	var side := _x(Vector3(0.118, -0.05, 0), Vector3(0, -PI * 0.5, 0)) * _x(Vector3.ZERO, Vector3(-0.13, 0, 0))
	b.plate([Vector2(-0.07, -0.09), Vector2(0.07, -0.09), Vector2(0.078, 0.0), Vector2(0.045, 0.075), Vector2(-0.045, 0.075), Vector2(-0.078, 0.0)], 0.014, GREY, side)
	b.plate([Vector2(-0.045, -0.07), Vector2(0.045, -0.07), Vector2(0.05, 0.0), Vector2(0.028, 0.045), Vector2(-0.028, 0.045), Vector2(-0.05, 0.0)], 0.022, BLACK, side)
	_hashes(b, 0.022, side * _x(Vector3(0, -0.03, -0.022)))
	# Bolsillo y marca pintada delante.
	b.slab(Vector3(0.062, 0.07, 0.022), BLACK, _x(Vector3(0.092, -0.12, -0.104), Vector3(0, 0, 0.12)), 0.006)
	b.slab(Vector3(0.066, 0.02, 0.026), STRAP, _x(Vector3(0.088, -0.09, -0.104), Vector3(0, 0, 0.12)), 0.005)
	if s > 0.0:
		_triangle(b, 0.014, _x(Vector3(0.064, 0.005, -0.0945), Vector3(0, 0, 0.3)))
	else:
		b.strokes([[Vector2(-0.008, 0.016), Vector2(0.004, -0.014)], [Vector2(0.004, -0.014), Vector2(0.014, 0.004)]], 0.004, WHITE, _x(Vector3(0.064, 0.005, -0.0945)))
	# Remaches.
	for z in [-0.06, 0.06]:
		b.disc(0.007, 0.004, GREY, _x(Vector3(0.127, -0.165, z), Vector3(0, -PI * 0.5, 0)), 6)


static func _fore(b: FacetBuilder, s: float) -> void:
	# Codo.
	b.disc(0.034, 0.08, DARK, _x(Vector3(0.04, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.disc(0.026, 0.092, GREY, _x(Vector3(0.046, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	# Antebrazo.
	b.loft([[0.0, 0.026, 0.03], [-0.035, 0.042, 0.046], [-0.12, 0.043, 0.048], [-0.2, 0.034, 0.038], [-0.26, 0.026, 0.028]], 0.013, VIOLET)
	b.plate([Vector2(-0.02, -0.15), Vector2(0.02, -0.15), Vector2(0.028, -0.07), Vector2(0.02, 0.0), Vector2(-0.02, 0.0), Vector2(-0.028, -0.07)], 0.008, GREY, _x(Vector3(0, -0.04, -0.044), Vector3(-0.06, 0, 0)), 0.004)
	b.loft([[-0.225, 0.034, 0.036], [-0.248, 0.034, 0.036]], 0.012, DARK)
	_triangle(b, 0.012, _x(Vector3(0, -0.205, -0.0415)))
	b.cable([Vector3(-0.036, -0.03, 0.03), Vector3(-0.046, -0.12, 0.028), Vector3(-0.03, -0.22, 0.02)], 0.006, DARK)
	# Escudo-hoja exterior del codo.
	var side := _x(Vector3(0.045, -0.06, 0.006), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(-0.01, -0.16), Vector2(0.024, -0.13), Vector2(0.044, 0.02), Vector2(0.034, 0.1), Vector2(-0.012, 0.13), Vector2(-0.04, 0.09), Vector2(-0.036, -0.02)], 0.022, BLACK, side, 0.009)
	b.plate([Vector2(-0.004, -0.09), Vector2(0.012, -0.08), Vector2(0.024, 0.02), Vector2(0.016, 0.07), Vector2(-0.01, 0.085), Vector2(-0.022, 0.05)], 0.028, GREY, side, 0.005)
	if s > 0.0:
		b.disc(0.006, 0.031, GREEN, side * _x(Vector3(0.002, 0.03, 0)), 6, true)
		return
	# Izquierdo: porra larga sujeta al antebrazo, con aro verde y empuñadura rayada.
	var rod := _x(Vector3(0.018, -0.06, -0.082), Vector3(0.05, 0, 0))
	b.cable([Vector3(0, 0.02, 0), Vector3(0, 0.26, 0)], 0.026, BLACK, rod, 8)
	b.loft([[0.26, 0.022, 0.022], [0.285, 0.012, 0.012]], 0.009, GREY, rod)
	b.loft([[0.03, 0.031, 0.031], [0.0, 0.033, 0.033], [-0.1, 0.03, 0.03], [-0.13, 0.022, 0.022]], 0.012, GREY, rod)
	b.disc(0.02, 0.006, BLACK, rod * _x(Vector3(0, -0.06, -0.029)), 8)
	b.ring(0.013, 0.0035, GREEN, rod * _x(Vector3(0, -0.06, -0.036)), true, 8)
	b.cable([Vector3(0, -0.12, 0), Vector3(0, -0.42, 0)], 0.017, STRAP, rod, 8)
	for i in 6:
		b.loft([[-0.15 - i * 0.026, 0.0195, 0.0195], [-0.161 - i * 0.026, 0.0195, 0.0195]], 0.008, GREY, rod)
	b.loft([[-0.41, 0.021, 0.021], [-0.435, 0.021, 0.021]], 0.008, BLACK, rod)
	for y in [-0.02, -0.11]:
		b.slab(Vector3(0.05, 0.018, 0.07), STRAP, rod * _x(Vector3(0, y, 0.025)), 0.005)


## Dedo de tres falanges hacia -Y, que se cierra `curl` radianes por articulación hacia -X.
static func _finger(b: FacetBuilder, from: Transform3D, w: float, lengths: Array, curl: float, col := BLACK) -> void:
	var t := from
	for i in lengths.size():
		var l: float = lengths[i]
		var k := 1.0 - i * 0.12
		b.loft([[0.0, w * 0.42 * k, w * 0.42 * k], [-l * 0.18, w * 0.5 * k, w * 0.5 * k], [-l * 0.8, w * 0.48 * k, w * 0.48 * k], [-l, w * 0.36 * k, w * 0.36 * k]], w * 0.16, col, t)
		t = t * _x(Vector3(0, -l, 0), Vector3(0, 0, -curl))


static func _hand(b: FacetBuilder, _s: float) -> void:
	b.loft([[0.005, 0.02, 0.022], [-0.015, 0.02, 0.034], [-0.07, 0.018, 0.038], [-0.085, 0.014, 0.036]], 0.007, VIOLET)
	b.plate([Vector2(-0.028, -0.07), Vector2(0.028, -0.07), Vector2(0.03, -0.03), Vector2(0.018, 0.0), Vector2(-0.018, 0.0), Vector2(-0.03, -0.03)], 0.008, BLACK, _x(Vector3(0.017, -0.004, 0), Vector3(0, -PI * 0.5, 0)), 0.004)
	for i in 4:
		var z := -0.0285 + i * 0.019
		_finger(b, _x(Vector3(0.002, -0.08, z), Vector3(0, 0, -0.12)), 0.0165, [0.034 - absf(i - 1.4) * 0.003, 0.026, 0.02], 0.26)
	_finger(b, _x(Vector3(-0.006, -0.025, -0.034), Vector3(0.75, 0, -0.1)), 0.018, [0.036, 0.028], 0.2)


# ------------------------------------------------------------------ cadera y piernas

static func _hips(b: FacetBuilder) -> void:
	b.loft([[-0.11, 0.04, 0.05], [-0.06, 0.085, 0.078], [0.0, 0.12, 0.09], [0.05, 0.118, 0.088]], 0.028, GREY)
	b.plate([Vector2(-0.03, -0.12), Vector2(0.03, -0.12), Vector2(0.052, -0.02), Vector2(0.046, 0.05), Vector2(-0.046, 0.05), Vector2(-0.052, -0.02)], 0.022, GREY, _x(Vector3(0, 0, -0.082), Vector3(-0.12, 0, 0)), 0.008)
	b.plate([Vector2(-0.018, -0.095), Vector2(0.018, -0.095), Vector2(0.03, -0.01), Vector2(-0.03, -0.01)], 0.028, BLACK, _x(Vector3(0, 0, -0.082), Vector3(-0.12, 0, 0)), 0.005)
	# Cinturón con hebilla y bolsas.
	b.loft([[0.035, 0.132, 0.1], [0.045, 0.138, 0.106], [0.08, 0.138, 0.106], [0.088, 0.132, 0.1]], 0.032, STRAP)
	b.slab(Vector3(0.05, 0.034, 0.016), GREY, _x(Vector3(0, 0.062, -0.11)), 0.005)
	b.slab(Vector3(0.022, 0.014, 0.02), DARK, _x(Vector3(0, 0.062, -0.112)), 0.003)
	for s in [-1.0, 1.0]:
		var p := _x(Vector3(s * 0.158, 0.03, -0.035), Vector3(0, s * -0.35, s * -0.06))
		b.slab(Vector3(0.078, 0.115, 0.085), BLACK, p, 0.012)
		b.slab(Vector3(0.084, 0.042, 0.092), STRAP, p * _x(Vector3(0, 0.04, 0)), 0.01)
		b.slab(Vector3(0.02, 0.03, 0.01), GREY, p * _x(Vector3(0, 0.014, -0.047)), 0.003)
		b.strokes([[Vector2(-0.026, -0.015), Vector2(-0.026, -0.045)], [Vector2(-0.026, -0.045), Vector2(0.026, -0.045)], [Vector2(0.026, -0.045), Vector2(0.026, -0.015)]], 0.003, GREY, p * _x(Vector3(0, 0, -0.0425)))
		b.slab(Vector3(0.075, 0.075, 0.045), BLACK, _x(Vector3(s * 0.06, 0.03, 0.115)), 0.01)
		b.slab(Vector3(0.078, 0.026, 0.05), STRAP, _x(Vector3(s * 0.06, 0.058, 0.115)), 0.007)
		b.disc(0.04, 0.02, DARK, _x(Vector3(s * 0.108, -0.04, 0), Vector3(0, -s * PI * 0.5, 0)), 8)


static func _leg(b: FacetBuilder, s: float) -> void:
	b.loft([[0.045, 0.045, 0.055], [0.0, 0.066, 0.078, 0.004], [-0.09, 0.08, 0.09, 0.012], [-0.19, 0.077, 0.084, 0.012], [-0.27, 0.06, 0.066, 0.004], [-0.32, 0.045, 0.05]], 0.024, VIOLET)
	b.plate([Vector2(-0.036, -0.11), Vector2(0.036, -0.11), Vector2(0.048, 0.0), Vector2(0.03, 0.075), Vector2(-0.03, 0.075), Vector2(-0.048, 0.0)], 0.012, VIOLET, _x(Vector3(0.012, -0.1, -0.084), Vector3(0.03, 0, 0)), 0.006)
	b.strokes([[Vector2(-0.028, 0.0), Vector2(-0.004, -0.02)], [Vector2(-0.004, -0.02), Vector2(0.028, -0.02)], [Vector2(0.0, -0.05), Vector2(0.008, -0.06)]], 0.003, DARK, _x(Vector3(0.012, -0.1, -0.0965), Vector3(0.03, 0, 0)))
	b.slab(Vector3(0.07, 0.11, 0.02), GREY, _x(Vector3(0.008, -0.13, 0.088)), 0.007)
	# Correas: una recta y otra cruzada que sube a la cadera.
	b.loft([[-0.012, 0.086, 0.094], [0.012, 0.086, 0.094]], 0.026, STRAP, _x(Vector3(0.012, -0.2, 0), Vector3(0, 0, 0.1)))
	b.loft([[-0.011, 0.09, 0.1], [0.011, 0.09, 0.1]], 0.026, STRAP, _x(Vector3(0.01, -0.09, 0), Vector3(0.12, 0, -0.42)))
	b.slab(Vector3(0.026, 0.032, 0.012), GREY, _x(Vector3(0.02, -0.199, -0.096)), 0.004)
	# Rodilla.
	b.loft([[-0.3, 0.04, 0.045], [-0.335, 0.046, 0.04]], 0.012, GREY)
	if s > 0.0:
		# Derecha: funda con pistola.
		var h := _x(Vector3(0.108, -0.15, -0.012), Vector3(0.12, 0, 0.06))
		b.loft([[-0.105, 0.018, 0.035], [-0.09, 0.026, 0.048], [0.03, 0.03, 0.062], [0.075, 0.028, 0.055], [0.085, 0.02, 0.045]], 0.012, BLACK, h)
		b.slab(Vector3(0.016, 0.1, 0.05), STRAP, h * _x(Vector3(0.028, -0.01, 0.0)), 0.005)
		b.slab(Vector3(0.012, 0.03, 0.12), STRAP, h * _x(Vector3(0.03, 0.03, 0.0)), 0.004)
		b.slab(Vector3(0.026, 0.085, 0.036), GREY, h * _x(Vector3(0.002, 0.095, 0.036), Vector3(0.35, 0, 0)), 0.007)
		for i in 4:
			b.slab(Vector3(0.029, 0.005, 0.038), DARK, h * _x(Vector3(0.002, 0.078 + i * 0.014, 0.03 + i * 0.005), Vector3(0.35, 0, 0)), 0.002)
		b.slab(Vector3(0.024, 0.026, 0.075), DARK, h * _x(Vector3(0, 0.082, -0.015)), 0.005)
		b.disc(0.007, 0.004, GREEN, h * _x(Vector3(0.036, -0.045, 0.0), Vector3(0, -PI * 0.5, 0)), 6, true)
	else:
		# Izquierda: dos bolsillos.
		for i in 2:
			var p := _x(Vector3(0.104, -0.12 - i * 0.002, -0.038 + i * 0.076), Vector3(0, 0, 0.06))
			b.slab(Vector3(0.036, 0.12, 0.066), BLACK, p, 0.009)
			b.slab(Vector3(0.042, 0.04, 0.071), STRAP, p * _x(Vector3(0, 0.042, 0)), 0.008)
			b.slab(Vector3(0.01, 0.026, 0.016), GREY, p * _x(Vector3(0.02, 0.018, 0)), 0.003)


static func _shin(b: FacetBuilder, s: float) -> void:
	# Bisagra.
	b.disc(0.04, 0.11, DARK, _x(Vector3(0.055, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.disc(0.03, 0.124, GREY, _x(Vector3(0.062, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	if s > 0.0:
		# Derecha: rodillera con el triángulo.
		b.plate([Vector2(-0.032, -0.105), Vector2(0.032, -0.105), Vector2(0.046, -0.02), Vector2(0.042, 0.05), Vector2(-0.042, 0.05), Vector2(-0.046, -0.02)], 0.028, BLACK, _x(Vector3(0, 0, -0.045), Vector3(-0.08, 0, 0)), 0.01)
		_triangle(b, 0.016, _x(Vector3(0, 0.012, -0.0745), Vector3(-0.08, 0, 0)))
		b.strokes([[Vector2(0, -0.02), Vector2(0, -0.045)]], 0.005, WHITE, _x(Vector3(0, 0.0, -0.0735), Vector3(-0.08, 0, 0)))
	else:
		# Izquierda: articulación a la vista con aro verde y placa al lado.
		b.disc(0.047, 0.03, GREY, _x(Vector3(-0.004, 0.0, -0.036)), 10)
		b.disc(0.024, 0.034, DARK, _x(Vector3(-0.004, 0.0, -0.036)), 8)
		b.ring(0.031, 0.0045, GREEN, _x(Vector3(-0.004, 0.0, -0.068)))
		b.loft([[-0.13, 0.012, 0.03], [-0.1, 0.018, 0.045], [0.02, 0.02, 0.05], [0.05, 0.014, 0.04]], 0.009, BLACK, _x(Vector3(0.066, 0, -0.014), Vector3(0, 0, -0.06)))
		b.strokes([[Vector2(-0.008, 0.012), Vector2(0.006, 0.012)], [Vector2(-0.008, 0.012), Vector2(-0.008, -0.006)]], 0.0035, WHITE, _x(Vector3(0.066, 0.01, -0.0645)))
	# Espinilla larga.
	b.loft([[-0.03, 0.036, 0.034], [-0.075, 0.058, 0.06, 0, 0.012], [-0.17, 0.062, 0.07, 0, 0.018], [-0.27, 0.05, 0.055, 0, 0.01], [-0.35, 0.036, 0.038], [-0.375, 0.028, 0.03]], 0.02, VIOLET)
	b.plate([Vector2(-0.02, -0.14), Vector2(0.02, -0.14), Vector2(0.04, 0.0), Vector2(0.034, 0.08), Vector2(-0.034, 0.08), Vector2(-0.04, 0.0)], 0.016, VIOLET, _x(Vector3(0, -0.19, -0.044), Vector3(0.05, 0, 0)), 0.008)
	b.strokes([[Vector2(-0.034, 0.02), Vector2(-0.01, 0.02)], [Vector2(-0.01, 0.02), Vector2(0.004, 0.034)], [Vector2(0.004, 0.034), Vector2(0.034, 0.034)]], 0.003, DARK, _x(Vector3(0, -0.2, -0.0605), Vector3(0.05, 0, 0)))
	_hashes(b, 0.015, _x(Vector3(0.012, -0.225, -0.0598), Vector3(0.05, 0, 0)))
	b.slab(Vector3(0.05, 0.13, 0.016), GREY, _x(Vector3(0, -0.17, 0.088)), 0.006)
	for i in 3:
		b.slab(Vector3(0.036, 0.01, 0.01), DARK, _x(Vector3(0, -0.13 - i * 0.03, 0.097)), 0.003)
	# Tobillo: vástago y pistones.
	b.loft([[-0.36, 0.022, 0.024], [-0.445, 0.02, 0.022]], 0.008, GREY)
	for x in [-0.026, 0.026]:
		b.cable([Vector3(x, -0.3, 0.05), Vector3(x, -0.38, 0.045)], 0.012, DARK, Transform3D.IDENTITY, 6)
		b.cable([Vector3(x, -0.37, 0.045), Vector3(x, -0.45, 0.038)], 0.007, GREY, Transform3D.IDENTITY, 6)
	b.plate([Vector2(-0.018, -0.06), Vector2(0.018, -0.06), Vector2(0.026, 0.03), Vector2(-0.026, 0.03)], 0.012, BLACK, _x(Vector3(0, -0.375, -0.026), Vector3(0.1, 0, 0)), 0.005)


static func _foot(b: FacetBuilder, _s: float) -> void:
	b.disc(0.03, 0.09, DARK, _x(Vector3(0.045, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	b.disc(0.02, 0.1, GREY, _x(Vector3(0.05, 0, 0), Vector3(0, PI * 0.5, 0)), 8)
	# Bota a lo largo de -Z (el eje Y de la pieza queda tumbado hacia delante).
	var lay := _x(Vector3(0, -0.055, 0), Vector3(-PI * 0.5, 0, 0))
	b.loft([[-0.075, 0.022, 0.02, 0, -0.018], [-0.055, 0.036, 0.034, 0, -0.01], [0.0, 0.044, 0.045, 0, 0.0], [0.05, 0.05, 0.036, 0, -0.009], [0.09, 0.05, 0.026, 0, -0.019]], 0.012, BLACK, lay)
	b.plate([Vector2(-0.03, -0.03), Vector2(0.03, -0.03), Vector2(0.034, 0.03), Vector2(0.022, 0.055), Vector2(-0.022, 0.055), Vector2(-0.034, 0.03)], 0.014, GREY, _x(Vector3(0, -0.03, -0.055), Vector3(0.95, 0, 0)), 0.006)
	b.strokes([[Vector2(-0.014, 0.008), Vector2(0.014, 0.008)], [Vector2(-0.008, -0.002), Vector2(0.014, -0.002)]], 0.0035, WHITE, _x(Vector3(0, -0.03, -0.055), Vector3(0.95, 0, 0)) * _x(Vector3(0, 0, -0.014)))
	# Suela, tres dedos con garra y espolón.
	b.slab(Vector3(0.092, 0.014, 0.15), DARK, _x(Vector3(0, -0.093, -0.01)), 0.005)
	for i in 3:
		var x := -0.034 + i * 0.034
		var big := 1.15 if i == 1 else 1.0
		var toe := _x(Vector3(x, -0.074, -0.085), Vector3(-PI * 0.5, 0, 0)) * _x(Vector3.ZERO, Vector3(0, 0, -(i - 1) * 0.14))
		b.loft([[0.0, 0.016, 0.022], [0.035 * big, 0.0165, 0.023, 0, 0.0], [0.065 * big, 0.013, 0.015, 0, -0.008]], 0.006, BLACK, toe)
		b.loft([[0.06 * big, 0.007, 0.008, 0, -0.012], [0.09 * big, 0.002, 0.003, 0, -0.019]], 0.002, GREY, toe)
	b.loft([[0.0, 0.012, 0.014], [0.045, 0.004, 0.005, 0, -0.01]], 0.004, GREY, _x(Vector3(0, -0.076, 0.062), Vector3(PI * 0.5, 0, 0)))


# ------------------------------------------------------------------ brazos en primera persona

## Antebrazo: la muñeca está en el origen y el codo hacia +Z, hasta salir de la pantalla.
static func _fp_arm(b: FacetBuilder, _s: float) -> void:
	var t := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0))
	var lay := t * _x(Vector3.ZERO, Vector3(PI * 0.5, 0, 0))    # +Y de la pieza = hacia el codo; su -Z = arriba
	b.loft([[0.0, 0.026, 0.024], [0.03, 0.032, 0.03], [0.09, 0.044, 0.038], [0.2, 0.05, 0.044], [0.34, 0.048, 0.044], [0.52, 0.042, 0.04]], 0.013, VIOLET, lay)
	b.loft([[-0.012, 0.03, 0.028], [0.008, 0.033, 0.031], [0.02, 0.033, 0.031], [0.03, 0.03, 0.028]], 0.011, DARK, lay)
	b.loft([[0.034, 0.037, 0.034], [0.05, 0.04, 0.037]], 0.012, GREY, lay)
	# Placa superior en dos capas, con franja de luz.
	var top := lay * _x(Vector3(0, 0, -0.036))
	b.plate([Vector2(-0.024, 0.055), Vector2(0.024, 0.055), Vector2(0.044, 0.1), Vector2(0.05, 0.26), Vector2(0.036, 0.34), Vector2(-0.036, 0.34), Vector2(-0.05, 0.26), Vector2(-0.044, 0.1)], 0.02, BLACK, top, 0.007)
	b.plate([Vector2(-0.012, 0.12), Vector2(0.026, 0.12), Vector2(0.034, 0.15), Vector2(0.034, 0.245), Vector2(0.022, 0.27), Vector2(-0.012, 0.27)], 0.027, GREY, top, 0.004)
	b.plate([Vector2(0.0, 0.14), Vector2(0.02, 0.14), Vector2(0.024, 0.155), Vector2(0.024, 0.2), Vector2(0.0, 0.2)], 0.031, BLACK, top, 0.003)
	b.strokes([[Vector2(0.004, 0.215), Vector2(0.024, 0.215)], [Vector2(0.004, 0.225), Vector2(0.024, 0.225)], [Vector2(0.004, 0.235), Vector2(0.018, 0.235)]], 0.0028, WHITE, top * _x(Vector3(0, 0, -0.027)))
	b.cable([Vector3(-0.024, 0.08, -0.021), Vector3(-0.03, 0.11, -0.021), Vector3(-0.03, 0.25, -0.021), Vector3(-0.022, 0.3, -0.021)], 0.0032, GREEN, top, 4, false, true)
	_triangle(b, 0.0095, top * _x(Vector3(0.004, 0.09, -0.0205)))
	for p: Vector2 in [Vector2(0.034, 0.108), Vector2(-0.038, 0.108), Vector2(0.032, 0.318), Vector2(-0.032, 0.318)]:
		b.disc(0.0045, 0.0225, GREY, top * _x(Vector3(p.x, p.y, 0)), 6)
	# Escudo-hoja exterior, cable rojo y pistón interior.
	var out := t * _x(Vector3(0.046, 0.0, 0.0), Vector3(0, -PI * 0.5, 0))
	b.plate([Vector2(0.06, -0.012), Vector2(0.1, -0.03), Vector2(0.27, -0.034), Vector2(0.36, -0.01), Vector2(0.34, 0.03), Vector2(0.14, 0.034), Vector2(0.075, 0.016)], 0.016, BLACK, out, 0.007)
	b.plate([Vector2(0.12, -0.014), Vector2(0.25, -0.016), Vector2(0.29, 0.0), Vector2(0.26, 0.016), Vector2(0.14, 0.018)], 0.021, GREY, out, 0.004)
	b.cable([Vector3(-0.026, 0.02, -0.02), Vector3(-0.042, 0.06, -0.026), Vector3(-0.054, 0.14, -0.022), Vector3(-0.054, 0.3, -0.018), Vector3(-0.046, 0.42, -0.016)], 0.005, RED, lay)
	b.cable([Vector3(-0.044, 0.06, 0.004), Vector3(-0.056, 0.2, 0.006)], 0.011, DARK, lay, 6)
	b.cable([Vector3(-0.056, 0.2, 0.006), Vector3(-0.054, 0.34, 0.006)], 0.0065, GREY, lay, 6)


static func _fp_palm(b: FacetBuilder) -> void:
	b.loft([[-0.05, 0.036, 0.022], [-0.03, 0.042, 0.028], [0.025, 0.038, 0.028], [0.05, 0.026, 0.022]], 0.01, VIOLET, _x(Vector3(0, 0.006, 0), Vector3(PI * 0.5, 0, 0)))
	var up := _x(Vector3(0, 0.032, 0), Vector3(PI * 0.5, 0, 0))
	b.plate([Vector2(-0.034, -0.045), Vector2(0.034, -0.045), Vector2(0.038, -0.005), Vector2(0.02, 0.04), Vector2(-0.02, 0.04), Vector2(-0.038, -0.005)], 0.01, BLACK, up, 0.005)
	b.plate([Vector2(-0.016, -0.026), Vector2(0.016, -0.026), Vector2(0.012, 0.022), Vector2(-0.012, 0.022)], 0.0135, GREY, up, 0.003)
	b.strokes([[Vector2(-0.008, -0.012), Vector2(0, 0.0)], [Vector2(0, 0.0), Vector2(0.008, -0.012)]], 0.0028, GREEN, up * _x(Vector3(0, 0, -0.0135)), true)
	for i in 4:
		var x := -0.03 + i * 0.02
		b.slab(Vector3(0.0165, 0.016, 0.02), GREY, _x(Vector3(x, 0.03, -0.047), Vector3(-0.35, 0, 0)), 0.004)


## Mano cerrada en la empuñadura.
static func _fp_grip(b: FacetBuilder, _s: float) -> void:
	_fp_palm(b)
	for i in 4:
		var x := -0.03 + i * 0.02
		b.slab(Vector3(0.0175, 0.019, 0.034), BLACK, _x(Vector3(x, 0.018, -0.066), Vector3(-0.55, 0, 0)), 0.005)
		b.slab(Vector3(0.0165, 0.032, 0.018), BLACK, _x(Vector3(x, -0.008, -0.08), Vector3(0.1, 0, 0)), 0.005)
		b.slab(Vector3(0.0155, 0.017, 0.028), VIOLET, _x(Vector3(x, -0.029, -0.066), Vector3(0.25, 0, 0)), 0.004)
		b.slab(Vector3(0.018, 0.006, 0.008), DARK, _x(Vector3(x, 0.012, -0.083)), 0.002)
	b.slab(Vector3(0.02, 0.022, 0.044), BLACK, _x(Vector3(-0.044, 0.004, -0.022), Vector3(0, -0.35, 0.2)), 0.006)
	b.slab(Vector3(0.018, 0.019, 0.032), VIOLET, _x(Vector3(-0.046, 0.0, -0.056), Vector3(0, 0.35, 0.2)), 0.005)


## Mano izquierda abierta: se apoya en el suelo al deslizar y en la pared al correr por ella.
static func _fp_open(b: FacetBuilder, _s: float) -> void:
	_fp_palm(b)
	for i in 4:
		var x := -0.03 + i * 0.02
		var f := _x(Vector3(x, 0.012, -0.05), Vector3(PI * 0.5, 0, 0)) * _x(Vector3.ZERO, Vector3(0.12, 0, (i - 1.5) * 0.13))
		var k := 1.0 - absf(i - 1.4) * 0.09
		for seg: Array in [[0.0, 0.034, BLACK], [0.034, 0.028, BLACK], [0.062, 0.022, VIOLET]]:
			var y: float = seg[0] * k
			b.slab(Vector3(0.017 - y * 0.05, (seg[1] - 0.002) * k, 0.017 - y * 0.05), seg[2], f * _x(Vector3(0, -y - seg[1] * k * 0.5, 0)), 0.004)
	b.slab(Vector3(0.02, 0.021, 0.042), BLACK, _x(Vector3(-0.052, 0.002, -0.022), Vector3(0, 0.6, 0.1)), 0.006)
	b.slab(Vector3(0.017, 0.018, 0.032), VIOLET, _x(Vector3(-0.071, 0.0, -0.053), Vector3(0, 0.45, 0.1)), 0.005)


## Aceite que chorrea por el antebrazo, en tres etapas de daño.
static func _fp_oil(b: FacetBuilder, stage: int) -> void:
	var oil := Color(0.02, 0.016, 0.02)
	var rng := RandomNumberGenerator.new()
	rng.seed = stage * 31
	var top := _x(Vector3(0.004, -0.018, 0.05), Vector3(0.12, 0.2, 0)) * _x(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)) * _x(Vector3(0, 0, -0.0375))
	var spots: Array = [[Vector3(-0.03, 0.17, -0.02), 0.013], [Vector3(0.022, 0.29, -0.02), 0.015], [Vector3(0.012, 0.17, -0.031), 0.012]]
	if stage == 2:
		spots = [[Vector3(-0.012, 0.075, -0.02), 0.013], [Vector3(-0.034, 0.23, -0.02), 0.016], [Vector3(0.018, 0.225, -0.027), 0.013]]
	elif stage == 3:
		spots = [[Vector3(0.002, 0.125, -0.027), 0.017], [Vector3(-0.022, 0.31, -0.02), 0.019], [Vector3(0.028, 0.1, -0.02), 0.012]]
	for sp: Array in spots:
		# Mancha irregular con un chorretón.
		var o := []
		for i in 9:
			var a := TAU * i / 9
			var r: float = sp[1] * rng.randf_range(0.6, 1.15) * (2.1 if i == 7 else 1.0)
			o.append(Vector2(cos(a), sin(a)) * r)
		b.plate(o, 0.002, oil, top * _x(sp[0]), 0.0008)
	# Gotas en el dorso de la mano.
	for i in stage:
		b.disc(rng.randf_range(0.005, 0.009), 0.002, oil, _x(Vector3(rng.randf_range(-0.026, 0.026), 0.0425, rng.randf_range(-0.03, 0.02)), Vector3(PI * 0.5, 0, 0)), 7)
