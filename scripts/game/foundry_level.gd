class_name FoundryLevel
extends Node3D
## Mapa de prueba de la Fase 6: "Fundición Ceniza-4".
## Sur: muelle de carga con 6 estaciones de aprendizaje (correr, saltos, deslizar, wall-run,
## encadenar, disparar). Norte: nave de colada abierta para combatir en movimiento.
## Ejes: +x este, -z norte. Suelo principal a y = 0.
##
## Regla de lectura: SOLO las paredes con franjas ámbar admiten wall-run (grupo "wallrun").

## Muro entre el muelle y la nave (z 0..2), con la puerta en x 44..52. Lo usan los enemigos
## para pasar por la puerta cuando el jugador está al otro lado.
## La rampa de la nave ocupa z -3..0 junto al muro: se encara la puerta desde z -5.
const DOORWAYS := [{"z": 1.0, "half": 1.0, "x_min": 44.0, "x_max": 52.0, "approach": 6.0}]
const PLAYER_START := Vector3(-52, 0.1, 9)
const PLAYER_YAW := -PI / 2.0  # mirando al este, hacia las estaciones

const SPAWN_POINTS := [
	Vector3(7.4, 0.5, -42), Vector3(40.4, 0.5, -34), Vector3(-15.6, 0.5, -25), Vector3(-32.6, 0.5, -5),
	Vector3(42.4, 0.5, -17), Vector3(-46, 0.5, -8), Vector3(-4, 0.5, -37), Vector3(20, 0.5, -36),
]

## Estaciones del muelle: [x inicial, x final, título, subtítulo].
const STATIONS := [
	[-56.0, -37.0, "1 · CORRER", "Joystick izquierdo"],
	[-37.0, -18.5, "2 · SALTO Y DOBLE SALTO", "Salta el foso · doble salto a la repisa"],
	[-18.5, 0.0, "3 · DESLIZAR", "Mantén el botón de salto para pasar bajo las persianas"],
	[0.0, 18.5, "4 · WALL-RUN", "Salta contra la pared ámbar"],
	[18.5, 37.0, "5 · ENCADENAR", "Desliza → pared → pared"],
	[37.0, 56.0, "6 · DISPARAR", "Mantén 0,3 s y arrastra para apuntar"],
]

var targets: Array[PracticeTarget] = []
var wallrun_walls: Array[StaticBody3D] = []
var esquirla: EsquirlaModel

var _m_floor: Material
var _m_wall: Material
var _m_dark: Material
var _m_struct: Material
var _m_hazard: Material


func _ready() -> void:
	print("[juego] construyendo la Fundición")
	_m_floor = Art.metal(Color(0.3, 0.32, 0.36), 2.0, 0.3, 1.0)
	_m_wall = Art.metal(Color(0.27, 0.29, 0.33), 3.0, 0.6)
	_m_dark = Art.metal(Color(0.15, 0.16, 0.18), 2.0, 0.6)
	_m_struct = Art.metal(Art.STEEL, 1.5, 0.4)
	_m_hazard = Art.metal(Color(0.3, 0.31, 0.35), 2.0, 0.4)
	_build_environment()
	_build_shell()
	_build_dock()
	_build_hall()
	_build_lights()


# ------------------------------------------------------------------ utilidades

## Caja sólida con colisión. `rng` = [x0, x1, y0, y1, z0, z1].
func _solid(r: Array, mat: Material, wallrun := false, player_only := false) -> StaticBody3D:
	var size := Vector3(r[1] - r[0], r[3] - r[2], r[5] - r[4])
	var pos := Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, (r[4] + r[5]) * 0.5)
	var body := StaticBody3D.new()
	body.position = pos
	if player_only:
		body.collision_layer = WeaponController.LAYER_PLAYER_ONLY
	Art.box(body, size, Vector3.ZERO, mat)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	if wallrun:
		body.add_to_group("wallrun")
		wallrun_walls.append(body)
		_amber_strips(body, size)
	return body


## Franjas ámbar en las dos caras largas de una pared de wall-run.
func _amber_strips(body: StaticBody3D, size: Vector3) -> void:
	var along_x := size.x >= size.z
	var length := maxf(size.x, size.z)
	var half_t := minf(size.x, size.z) * 0.5 + 0.015
	for side in [-1.0, 1.0]:
		for y in [-size.y * 0.5 + 1.1, -size.y * 0.5 + 3.4]:
			var s := Vector3(length - 0.4, 0.08, 0.03) if along_x else Vector3(0.03, 0.08, length - 0.4)
			var p := Vector3(0, y, side * half_t) if along_x else Vector3(side * half_t, y, 0)
			Art.box(body, s, p, Art.glow(Art.FURNACE, 1.15))


## Rampa maciza (prisma): alta en `high_side` ("-x", "+x", "-z", "+z").
func _ramp(center: Vector3, size: Vector3, high_side: String, mat: Material) -> void:
	var pm := PrismMesh.new()
	var body := StaticBody3D.new()
	body.position = center
	match high_side:
		"-x":
			pm.size = size
			pm.left_to_right = 0.0
		"+x":
			pm.size = size
			pm.left_to_right = 1.0
		"-z":
			pm.size = Vector3(size.z, size.y, size.x)
			pm.left_to_right = 0.0
			body.rotation.y = -PI / 2.0
		"+z":
			pm.size = Vector3(size.z, size.y, size.x)
			pm.left_to_right = 1.0
			body.rotation.y = -PI / 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	body.add_child(mi)
	var col := CollisionShape3D.new()
	col.shape = pm.create_convex_shape()
	body.add_child(col)
	add_child(body)


func _cylinder(center_xz: Vector2, radius: float, height: float, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = Vector3(center_xz.x, height * 0.5, center_xz.y)
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 16
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)
	add_child(body)
	# Anillo cian en el borde superior: se ve dónde aterrizar.
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.08
	tm.outer_radius = radius + 0.02
	tm.rings = 24
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = Art.glow(Art.EMERGENCY, 0.8)
	ring.position.y = height * 0.5 + 0.02
	body.add_child(ring)
	return body


func _sign(pos: Vector3, title: String, subtitle: String) -> void:
	var l := Label3D.new()
	l.text = title
	l.font_size = 96
	l.pixel_size = 0.006
	l.outline_size = 12
	l.modulate = Color(1.0, 0.72, 0.4)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = pos
	add_child(l)
	var s := Label3D.new()
	s.text = subtitle
	s.font_size = 56
	s.pixel_size = 0.006
	s.outline_size = 10
	s.modulate = Color(0.85, 0.88, 0.92)
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.position = pos + Vector3(0, -0.6, 0)
	add_child(s)


func _light(pos: Vector3, c: Color, rng: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.omni_range = rng
	l.light_energy = energy
	l.shadow_enabled = false
	add_child(l)
	# La lámpara se ve: un pequeño bloque brillante.
	Art.box(self, Vector3(0.6, 0.15, 0.6), pos + Vector3(0, 0.3, 0), Art.glow(c, 1.2))


# ------------------------------------------------------------------ estructura

func _build_shell() -> void:
	# Losas de suelo (4 m de grosor: los bordes de fosos son las propias losas).
	# Nave: hueco del foso de escoria x[-17.6, 20.4] z[-13, -5].
	_solid([-56, 56, -4, 0, -48, -13], _m_floor)
	_solid([-56, 56, -4, 0, -5, 0], _m_floor)
	_solid([-56, -17.6, -4, 0, -13, -5], _m_floor)
	_solid([20.4, 56, -4, 0, -13, -5], _m_floor)
	# Muelle: zanja de la estación 2 x[-33, -29] y foso del wall-run x[0, 18.5].
	_solid([-56, -33, -4, 0, 0, 16], _m_floor)
	_solid([-29, 0, -4, 0, 0, 16], _m_floor)
	_solid([18.5, 56, -4, 0, 0, 16], _m_floor)
	_solid([-33, -29, -4, -1.5, 0, 16], _m_dark)
	_solid([0, 18.5, -5, -3, 0, 16], _m_dark)
	# Muros exteriores.
	_solid([-58, 58, -4, 12, -50, -48], _m_wall)   # norte
	_solid([-58, -56, -4, 12, -48, 18], _m_wall)   # oeste
	_solid([56, 58, -4, 12, -48, 18], _m_wall)     # este
	_solid([-58, 58, -4, 6, 16, 18], Art.metal(Color(0.27, 0.29, 0.33), 3.0, 0.6, 0.0, 1.0, 5.5))    # sur (muelle)
	# Muro entre muelle y nave (z 0..2) con la puerta del muelle en x[44, 52].
	# 7 m de alto: las Calaveras pueden pasar volando por encima.
	_solid([-56, 0, 0, 7, 0, 2], _m_wall)
	_solid([0, 18.5, 0, 7, 0, 2], _m_wall, true)  # pared del wall-run de la estación 4
	_solid([18.5, 44, 0, 7, 0, 2], _m_wall)
	_solid([52, 56, 0, 7, 0, 2], _m_wall)
	_solid([44, 52, 5, 7, 0, 2], _m_wall)         # dintel de la puerta
	# Cerchas del techo (solo visuales).
	for x in range(-48, 57, 12):
		Art.box(self, Vector3(0.5, 0.8, 48), Vector3(x, 13, -24), _m_struct)
	for z in [-40.0, -24.0, -8.0]:
		Art.box(self, Vector3(112, 0.4, 0.4), Vector3(0, 12.6, z), _m_struct)


func _build_dock() -> void:
	for st in STATIONS:
		var x0: float = st[0]
		_sign(Vector3((x0 + float(st[1])) * 0.5 + 3.0, 5.6, 5.0), st[2], st[3])
		# Pilares de separación entre estaciones, con una franja cian.
		if x0 > -56.0:
			for z in [2.6, 15.4]:
				_solid([x0 - 0.3, x0 + 0.3, 0, 6, z - 0.3, z + 0.3], _m_struct)
				Art.box(self, Vector3(0.62, 0.1, 0.62), Vector3(x0, 5.2, z), Art.glow(Art.EMERGENCY, 0.7))
	# 1 · Correr: Esquirla en un pedestal, para verla entera.
	_solid([-44, -40, 0, 0.6, 12.5, 15], _m_struct)
	esquirla = EsquirlaModel.new()
	esquirla.position = Vector3(-42, 0.6, 13.7)
	esquirla.rotation.y = PI * 0.15
	esquirla.showcase = true
	add_child(esquirla)
	_sign(Vector3(-42, 3.4, 13.7), "ESQUIRLA", "Corredora de demolición")
	# 2 · Saltos: zanja (hecha en el suelo) y repisa que pide doble salto.
	_solid([-26, -20.5, 0, 2.6, 2, 16], Art.metal(Color(0.3, 0.31, 0.35), 2.0, 0.4, 0.0, 1.0, 2.3))
	# 3 · Deslizar: persianas a medio bajar (hueco de 1,2 m).
	for x in [-14.0, -9.0, -4.0]:
		_solid([x - 0.2, x + 0.2, 1.2, 6, 2, 16], Art.metal(Color(0.3, 0.31, 0.35), 2.0, 0.4, 0.0, 1.0, 1.2), false, true)
		Art.box(self, Vector3(0.45, 0.08, 14), Vector3(x, 1.24, 9), Art.glow(Art.ALARM, 1.0))
	# 4 · Wall-run: foso de 3 m (hecho en el suelo); rampa de salida que vuelve al principio.
	_ramp(Vector3(2.25, -1.5, 9), Vector3(4.5, 3, 14), "-x", _m_dark)
	for z in [4.0, 9.0, 14.0]:
		Art.box(self, Vector3(18, 0.06, 0.3), Vector3(9.25, -2.96, z), Art.glow(Color(1.0, 0.35, 0.1), 0.6))
	# 5 · Encadenar: dos paredes desplazadas para ir de una a otra.
	_solid([23, 31, 0, 6, 6, 7], _m_wall, true)
	_solid([28.5, 36.5, 0, 6, 11, 12], _m_wall, true)
	# 6 · Disparar: dianas.
	for p in [Vector3(41, 1.5, 13), Vector3(46, 2.5, 15), Vector3(52, 1.5, 11), Vector3(49, 4.0, 7)]:
		var t := PracticeTarget.new()
		t.position = p
		add_child(t)
		targets.append(t)
	_sign(Vector3(48, 6.2, 2.3), "↑ NAVE DE COLADA", "Zona libre: combate")


func _build_hall() -> void:
	var m_tower := Art.metal(Color(0.21, 0.23, 0.27), 1.5, 0.5)
	# Pasarela perimetral a 4 m (2,4 m de ancho) con pilares.
	var walk := Art.metal(Color(0.2, 0.25, 0.32), 1.2, 0.2, 1.0)
	_solid([-56, 56, 3.6, 4, -48, -45.6], walk)
	_solid([-56, -53.6, 3.6, 4, -45.6, -2.4], walk)
	_solid([53.6, 56, 3.6, 4, -45.6, -2.4], walk)
	_solid([-56, 30, 3.6, 4, -2.4, 0], walk)
	for x in range(-44, 30, 12):
		_solid([x - 0.2, x + 0.2, 0, 3.6, -2.2, -1.8], _m_struct)
		_solid([x - 0.2, x + 0.2, 0, 3.6, -46.2, -45.8], _m_struct)
	# Borde de la pasarela marcado en azul acero.
	Art.box(self, Vector3(112, 0.06, 0.08), Vector3(0, 4.01, -45.62), Art.glow(Color(0.3, 0.42, 0.55), 1.0))
	# Rampa de la puerta del muelle a la pasarela sur.
	_ramp(Vector3(37, 2, -1.5), Vector3(14, 4, 3), "-x", _m_floor)
	# Torres de refrigeración 3 / 5 / 7 m.
	_cylinder(Vector2(-46.6, -39), 3.4, 3.0, m_tower)
	_cylinder(Vector2(-39.6, -29), 3.4, 5.0, m_tower)
	_cylinder(Vector2(-46.6, -18), 3.4, 7.0, m_tower)
	# Paredes de wall-run (ámbar).
	_solid([-28.1, -27.1, 0, 8, -39, -17], _m_wall, true)   # paralelas
	_solid([-23.1, -22.1, 0, 8, -39, -17], _m_wall, true)
	_solid([14.4, 40.4, 0, 8, -43.5, -42.5], _m_wall, true)  # pared larga norte
	_solid([29.9, 30.9, 0, 8, -31, -8], _m_wall, true)
	_solid([-11.6, -3.6, 0, 6, -35.5, -34.5], _m_wall, true)
	# Torre grúa (6 m) con rampa de viga hasta la pasarela norte.
	_solid([-3.6, 7.4, 0, 6, -30, -19], m_tower)
	Art.box(self, Vector3(11.2, 0.12, 0.12), Vector3(1.9, 6.01, -19.05), Art.glow(Art.FURNACE, 1.0))
	var beam := StaticBody3D.new()
	var length := sqrt(15.6 * 15.6 + 4.0)
	beam.position = Vector3(1.5, 4.8, -37.8)
	beam.rotation.x = -atan2(2.0, 15.6)
	Art.box(beam, Vector3(3, 0.4, length), Vector3.ZERO, walk)
	var bc := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3, 0.4, length)
	bc.shape = bs
	beam.add_child(bc)
	add_child(beam)
	# Brazo de la grúa (decorado).
	Art.box(self, Vector3(0.8, 6, 0.8), Vector3(1.9, 9, -24.5), _m_struct)
	Art.box(self, Vector3(18, 0.8, 0.8), Vector3(9, 12, -24.5), _m_struct)
	Art.box(self, Vector3(0.1, 4, 0.1), Vector3(16, 10, -24.5), _m_struct)
	# Plataformas.
	_solid([-14.6, -5.6, 0, 5.5, -44, -39], m_tower)
	_solid([18.4, 26.4, 0, 2.5, -25, -19], m_tower)
	_solid([35.4, 43.4, 0, 1.5, -7, -2.6], m_tower)
	# Foso de escoria (-3 m) con rampas y brillo de horno en el fondo.
	_solid([-17.6, 20.4, -5, -3, -13, -5], _m_dark)
	_ramp(Vector3(-14.6, -1.5, -9), Vector3(6, 3, 8), "-x", _m_dark)
	_ramp(Vector3(17.4, -1.5, -9), Vector3(6, 3, 8), "+x", _m_dark)
	for z in [-11.5, -9.0, -6.5]:
		Art.box(self, Vector3(25, 0.05, 0.35), Vector3(1.4, -2.97, z), Art.glow(Color(1.0, 0.3, 0.08), 0.7))
	# Cinta de 40 m para deslizar, con barreras bajas (pasa por debajo deslizando).
	# Banda de la cinta a ras de suelo (solo visual: sin escalón que frene a nadie).
	Art.box(self, Vector3(6, 0.02, 40), Vector3(49, 0.01, -23), Art.metal(Color(0.14, 0.15, 0.17), 1.0, 0.2, 1.0))
	for x in [45.9, 52.1]:
		Art.box(self, Vector3(0.1, 0.1, 40), Vector3(x, 0.2, -23), Art.glow(Art.EMERGENCY, 0.8))
	for z in [-12.0, -24.0, -36.0]:
		_solid([46, 52, 1.25, 2.0, z - 0.2, z + 0.2], Art.metal(Color(0.3, 0.31, 0.35), 2.0, 0.2, 0.0, 1.0, 1.25), false, true)
		_solid([45.6, 46, 0, 2.0, z - 0.2, z + 0.2], _m_struct, false, true)
		_solid([52, 52.4, 0, 2.0, z - 0.2, z + 0.2], _m_struct, false, true)


func _build_lights() -> void:
	# Pocas luces, sin sombras: muelle cálido, nave con contraste ámbar / cian / alarma.
	_light(Vector3(-46, 7, 9), Art.FURNACE, 23.4, 2.2)
	_light(Vector3(-9, 7, 9), Art.EMERGENCY, 23.4, 1.8)
	_light(Vector3(28, 7, 9), Art.FURNACE, 23.4, 2.2)
	_light(Vector3(-36, 10, -28), Art.FURNACE, 31.2, 2.5)
	_light(Vector3(2, 10, -38), Art.EMERGENCY, 31.2, 1.8)
	_light(Vector3(1, 3, -9), Color(1.0, 0.5, 0.1), 16.0, 2.0)
	_light(Vector3(36, 10, -24), Color(0.75, 1.0, 1.4), 26.0, 1.2)
	_light(Vector3(49, 6, -23), Art.EMERGENCY, 23.4, 1.5)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.54, 0.64)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.07, 0.1)
	env.fog_density = 0.012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-60, 35, 0)
	moon.light_color = Color(0.55, 0.62, 0.8)
	moon.light_energy = 0.7
	# Sombras solo si se activan en Configuración > Gráficos (gastan batería en móvil).
	moon.shadow_enabled = bool(Settings.get_value("shadows"))
	moon.directional_shadow_max_distance = 40.0
	moon.add_to_group("shadow_light")
	add_child(moon)


func reset_targets() -> void:
	for t in targets:
		t.reset()
