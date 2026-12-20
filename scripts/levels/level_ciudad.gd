class_name LevelCiudad
extends LevelProps
## NIVEL 3 · CIUDAD CONDENADA. Una ciudad futurista destruida y tomada por demonios y
## máquinas, de oeste a este:
##   A. Autopista derrumbada (inicio a 8 m) que cae rota sobre la avenida, con un
##      aparcamiento debajo.
##   B. Gran avenida entre rascacielos (podios para correr por la pared, muros de anuncios,
##      coches calcinados, cráteres) y tres edificios con interior recorrible conectados
##      por las azoteas (puente y saltos).
##   C. La plaza: espacio enorme para el combate multitudinario, con pantallas gigantes,
##      un monumento tomado por pinchos demoníacos y otra autopista partida que sirve de
##      rampa.
##   D. La arena del heraldo: torre demoníaca, anillo de pinchos y la compuerta final
##      (escenario preparado para un futuro jefe).

const ROOF := 15.0


func build() -> void:
	level_id = "nivel3"
	title = "NIVEL 3 · CIUDAD CONDENADA"
	subtitle = "La ciudad tomada por demonios y máquinas"
	player_start = Vector3(-145, 8.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -12.0
	default_palette()
	M["asphalt"] = Mats.surface(1, Color(0.13, 0.13, 0.14), Color(0.07, 0.07, 0.07), Vector2(6, 6), 0.0, 0.55, 0.0, 0.85)
	M["backdrop"] = Mats.facade(Color(0.1, 0.1, 0.12), Color(1.0, 0.6, 0.35), 7.0, Vector2(3.0, 3.6), 0.07, 0.35)
	M["road"] = Mats.surface(4, Color(0.7, 0.66, 0.52), Color(0.2, 0.2, 0.2), Vector2(1, 1), 0.0, 0.7, 0.0, 0.8)
	M["basalt"] = Mats.surface(1, Color(0.09, 0.075, 0.08), Color(0.35, 0.05, 0.03), Vector2(3, 3), 0.2, 0.4, 0.2, 0.6, 0.22)
	setup_environment(Color(0.015, 0.015, 0.04), Color(0.32, 0.07, 0.09), Color(0.02, 0.02, 0.03),
		Color(0.42, 0.46, 0.6), 0.5, Color(0.045, 0.035, 0.06), 0.006, Color(0.65, 0.72, 1.0), 0.32, Vector3(-50, -30, 0))
	_bounds()
	_zone_autopista()
	_zone_avenida()
	_zone_edificios()
	_zone_plaza()
	_zone_arena()
	_gameplay()


# ------------------------------------------------------------------ límites y suelo

func _bounds() -> void:
	floor_slab(-156, 216, -60, 60, 0.0, 1.0, "asphalt")
	# La ciudad que sigue más allá: fachadas altas en el perímetro.
	for w: Array in [[Vector2(-156, -60), Vector2(216, -60)], [Vector2(-156, 60), Vector2(216, 60)],
			[Vector2(-156, -60), Vector2(-156, 60)], [Vector2(216, -60), Vector2(216, 60)]]:
		wall(w[0], w[1], 0, 45.0, 2.0, {"mat": "backdrop", "pitch": 30.0})
	# Aceras junto a las filas de edificios de la avenida.
	floor_slab(-100, 46, -20, -16.5, 0.15, 0.3, "concrete")
	floor_slab(-100, 16, 16.5, 20, 0.15, 0.3, "concrete")


## Cierre entre dos edificios: barricada de hormigón con alambre y luces de aviso.
func _seal(a: Vector2, b: Vector2) -> void:
	wall(a, b, 0, 10.0, 1.2, {"mat": "concrete", "trim": "trim", "pitch": 3.0})
	var d := (b - a).normalized()
	var l := a.distance_to(b)
	add(Kit.cyl(0.04, 0.04, l, 4, false), Transform3D(Kit.along(Vector3(a.x, 10.3, a.y), Vector3(b.x, 10.3, b.y)).basis * Basis(Vector3.RIGHT, PI / 2), Vector3((a.x + b.x) * 0.5, 10.3, (a.y + b.y) * 0.5)), M["steel"], 2)
	add(Kit.bbox(Vector3(0.3, 0.6, l), 0.0), Transform3D(Kit.along(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)).basis, Vector3((a.x + b.x) * 0.5, 2.0, (a.y + b.y) * 0.5)), M["hazard"], 1)
	lamp(Vector3((a.x + b.x) * 0.5, 8.0, (a.y + b.y) * 0.5) + Vector3(d.y, 0, -d.x) * 0.0, Color(1.0, 0.15, 0.08), false)


# ------------------------------------------------------------------ A · autopista derrumbada

func _zone_autopista() -> void:
	highway(Vector3(-154, 8.0, 0), Vector3(-100, 8.0, 0), 14.0, true, true)
	highway_break(Vector3(-100, 8.0, 0), Vector3(1, 0, 0), 14.0, 8.0, 11.0)
	# Escombros y coches calcinados sobre el tablero.
	rubble(Vector3(-152, 8.0, 0), 4.0, 12, 1, "concrete")
	car(Vector3(-135, 8.0, -4.2), 15.0, Color(0.5, 0.1, 0.08), true, 1)
	car(Vector3(-122, 8.0, 4.0), -160.0, Color(0.2, 0.3, 0.4), true, 3)
	car(Vector3(-110, 8.0, -4.2), 80.0, Color(0.6, 0.55, 0.5), true, 6)
	barrier(Vector3(-128, 8.0, 2.5), 75.0)
	sign_panel(Vector3(-118, 14.5, 0), Vector2(10.0, 2.2), 90.0, Color(0.2, 0.9, 0.4))
	ibeam(Vector3(-118, 8.0, -6.6), Vector3(-118, 14.0, -6.6), 0.5, 0.4, "steel", 1)
	ibeam(Vector3(-118, 8.0, 6.6), Vector3(-118, 14.0, 6.6), 0.5, 0.4, "steel", 1)
	ibeam(Vector3(-118, 14.0, -6.6), Vector3(-118, 14.0, 6.6), 0.5, 0.4, "steel", 1)
	# Aparcamiento bajo la autopista.
	for c: Array in [[Vector3(-140, 0, 12), 90.0, 2], [Vector3(-134, 0, -12), 85.0, 4], [Vector3(-118, 0, -13), 100.0, 5],
			[Vector3(-146, 0, -12), 95.0, 7]]:
		car(c[0], c[1], Color(0.3, 0.3, 0.32), true, c[2])
	for z: float in [-8.0, 8.0]:
		for x: float in [-146.0, -138.0, -112.0]:
			add(Kit.bbox(Vector3(0.12, 0.02, 4.6), 0.0), Kit.at(Vector3(x, 0.01, z * 1.5)), M["road"], 2)
	fire(Vector3(-134, 1.2, -12), 1.0, 10)
	smoke(Vector3(-134, 3.0, -12), 2.0, 6, Color(0.08, 0.07, 0.07, 0.5), 2.0)
	# Rascacielos a los lados de la autopista.
	tower(-150, -122, -56, -20, 62.0, 1)
	tower(-116, -92, -52, -20, 44.0, 2, true)
	tower(-150, -122, 20, 56, 52.0, 7)
	tower(-116, -92, 20, 52, 66.0, 8, false, true, true)
	_seal(Vector2(-122, -21), Vector2(-116, -21))
	_seal(Vector2(-122, 21), Vector2(-116, 21))
	_seal(Vector2(-92, -21), Vector2(-86, -21))
	_seal(Vector2(-92, 21), Vector2(-86, 21))
	screen(Vector3(-136, 20.0, -19.4), 14.0, 8.0, 0.0, Color(1.0, 0.15, 0.1), 1.0)
	neon(Vector3(-104, 5.0, 19.4), 7.0, 1.6, 180.0, Color(1.0, 0.2, 0.6), 2)


# ------------------------------------------------------------------ B · la avenida

func _zone_avenida() -> void:
	tower(-86, -58, -56, -20, 72.0, 3, false, true, true)
	tower(-52, -28, -50, -20, 36.0, 4, true)
	tower(-22, 6, -56, -20, 56.0, 5)
	tower(12, 42, -52, -20, 48.0, 6, true)
	tower(-86, -58, 20, 54, 40.0, 9, true)
	for x: Array in [[-58.0, -52.0], [-28.0, -22.0], [6.0, 12.0]]:
		_seal(Vector2(x[0], -21), Vector2(x[1], -21))
	_seal(Vector2(-58, 21), Vector2(-52, 21))
	_seal(Vector2(42, -47), Vector2(48, -47))
	# Mediana con muros de anuncios para correr por ellos.
	floor_slab(-84, 40, -1.2, 1.2, 0.25, 0.5, "concrete", "trim")
	for seg: Array in [[-80.0, -50.0], [-30.0, 0.0]]:
		wall(Vector2(seg[0], 0), Vector2(seg[1], 0), 0.25, 6.0, 0.8, {"wallrun": true, "side": 0, "mat": "concrete", "occlude": false, "pitch": 7.5})
		var mid: float = (seg[0] + seg[1]) * 0.5
		neon(Vector3(mid - 7.0, 4.2, -0.5), 8.0, 1.6, 180.0, Color(0.2, 0.85, 1.0), int(mid))
		neon(Vector3(mid + 7.0, 4.2, 0.5), 8.0, 1.6, 0.0, Color(1.0, 0.25, 0.6), int(mid) + 1)
	# Marcas viales.
	for x in range(-96, 44, 8):
		for z: float in [-8.5, 8.5]:
			add(Kit.bbox(Vector3(3.5, 0.02, 0.18), 0.0), Kit.at(Vector3(x, 0.01, z)), M["road"], 2)
	for x in range(-96, 44, 18):
		streetlight(Vector3(x, 0.15, -16.8), 180.0, x % 4 == 0)
		streetlight(Vector3(x + 9, 0.15, 16.8), 0.0, x % 3 == 0)
	# Coches, cráteres y barricadas.
	for c: Array in [[Vector3(-70, 0, 11), 20.0, 11, true], [Vector3(-60, 0, -13), -70.0, 12, true], [Vector3(-38, 0, 12), 95.0, 13, false],
			[Vector3(-18, 0, -13), 170.0, 14, true], [Vector3(8, 0, 12.5), 60.0, 15, true], [Vector3(24, 0, -13), 100.0, 16, false],
			[Vector3(34, 0, 10), -30.0, 17, true]]:
		car(c[0], c[1], Color(0.45, 0.1, 0.08).lerp(Color(0.15, 0.25, 0.4), float(c[2] % 3) / 2.0), c[3], c[2])
	crater(Vector3(-44, 0, 6), 4.5, 1)
	crater(Vector3(14, 0, -4), 4.0, 2)
	crater(Vector3(-90, 0, 12), 3.5, 3)
	barrier(Vector3(-66, 0, -3.5), 20.0)
	barrier(Vector3(-4, 0, 6), -15.0)
	barrier(Vector3(20, 0, 5), 80.0)
	# Pantallas y neones en las fachadas.
	screen(Vector3(-72, 22.0, -19.4), 16.0, 9.0, 0.0, Color(1.0, 0.15, 0.1), 3.0)
	screen(Vector3(-8, 18.0, -19.4), 12.0, 7.0, 0.0, Color(0.2, 0.8, 1.0), 4.0)
	screen(Vector3(-72, 16.0, 19.4), 12.0, 7.0, 180.0, Color(1.0, 0.4, 0.1), 5.0)
	neon(Vector3(-40, 5.2, -19.4), 8.0, 1.8, 0.0, Color(1.0, 0.2, 0.6), 7)
	neon(Vector3(27, 5.2, -19.4), 6.0, 1.6, 0.0, Color(0.3, 1.0, 0.5), 8)
	# Humo de los edificios partidos.
	fire(Vector3(-38, 0.4, 10), 1.2, 10)
	smoke(Vector3(14, 1.0, -4), 3.0, 6, Color(0.1, 0.08, 0.08, 0.5), 2.0)


# ------------------------------------------------------------------ edificios recorribles

func _zone_edificios() -> void:
	# B1: tres plantas, escaleras interiores hasta la azotea.
	building(-52, -24, 20, 44, 3, 5.0, [{"side": "n", "at": 6.0}, {"side": "n", "at": 22.0}, {"side": "e", "at": 10.0}], 21,
		[{"floor": 0, "base": Vector3(-48, 0, 40), "yaw": 0.0}, {"floor": 1, "base": Vector3(-28, 0, 40), "yaw": 0.0},
			{"floor": 2, "base": Vector3(-48, 0, 40), "yaw": 0.0}],
		[{"side": "e", "at": 14.0, "w": 4.0}])
	# B2: tres plantas, puerta al callejón y puente con B1 en la azotea.
	building(-18, 10, 20, 44, 3, 5.0, [{"side": "n", "at": 6.0}, {"side": "n", "at": 22.0}, {"side": "w", "at": 14.0}], 22,
		[{"floor": 0, "base": Vector3(6, 0, 40), "yaw": 0.0}, {"floor": 1, "base": Vector3(-14, 0, 40), "yaw": 0.0},
			{"floor": 2, "base": Vector3(6, 0, 40), "yaw": 0.0}],
		[{"side": "w", "at": 10.0, "w": 4.0}, {"side": "e", "at": 14.0, "w": 4.0}])
	# B3: dos plantas; desde su azotea se salta a la autopista de la plaza.
	building(16, 40, 22, 44, 2, 5.0, [{"side": "n", "at": 10.0}], 23,
		[{"floor": 0, "base": Vector3(36, 0, 40), "yaw": 0.0}, {"floor": 1, "base": Vector3(20, 0, 40), "yaw": 0.0}],
		[{"side": "w", "at": 8.0, "w": 4.0}, {"side": "e", "at": 14.0, "w": 4.0}])
	bridge(Vector3(-23.8, ROOF, 30), Vector3(-18.2, ROOF, 30), 3.0)
	# Bloques traseros (cierran la manzana).
	tower(-52, -24, 47, 58, 30.0, 24, false)
	tower(-18, 10, 47, 58, 34.0, 25, true)
	tower(16, 40, 47, 58, 28.0, 26, false)
	_seal(Vector2(-24, 46), Vector2(-18, 46))
	_seal(Vector2(10, 46), Vector2(16, 46))
	_seal(Vector2(40, 47), Vector2(48, 47))
	# Atrezo de azoteas y callejones.
	for p: Vector3 in [Vector3(-44, ROOF, 24), Vector3(-2, ROOF, 24)]:
		add(Kit.bbox(Vector3(3.0, 2.2, 2.0), 0.05), Kit.at(p + Vector3(0, 1.1, 0)), M["steel"], 1)
		col_box(p + Vector3(0, 1.1, 0), Vector3(3.0, 2.2, 2.0))
		fan(p + Vector3(0, 2.3, 0), 0.8, 0.0)
	neon(Vector3(-38, ROOF + 2.5, 43.6), 10.0, 2.0, 180.0, Color(1.0, 0.15, 0.3), 31)
	neon(Vector3(28, 10.0 + 2.5, 21.6), 8.0, 1.8, 0.0, Color(0.2, 0.85, 1.0), 32)
	for p: Vector3 in [Vector3(-21, 0, 26), Vector3(13, 0, 36)]:
		barrel(p, Color(0.3, 0.12, 0.06))
		fire(p + Vector3(0, 1.0, 0), 0.6, 8)
	cable(Vector3(-24, 13.0, 24), Vector3(-18, 12.5, 25), 1.0)
	cable(Vector3(10, 12.0, 38), Vector3(16, 9.5, 37), 0.8)


# ------------------------------------------------------------------ C · la plaza

func _zone_plaza() -> void:
	tower(48, 76, -60, -46, 82.0, 10)
	tower(82, 106, -60, -46, 58.0, 11, true)
	tower(112, 136, -60, -46, 70.0, 12)
	tower(48, 74, 46, 60, 66.0, 13)
	tower(80, 104, 46, 60, 50.0, 14, true, true, true)
	tower(110, 136, 46, 60, 76.0, 15)
	_seal(Vector2(76, -47), Vector2(82, -47))
	_seal(Vector2(106, -47), Vector2(112, -47))
	_seal(Vector2(74, 47), Vector2(80, 47))
	_seal(Vector2(104, 47), Vector2(110, 47))
	# Pantallas gigantes sobre la plaza.
	screen(Vector3(62, 22.0, -45.3), 18.0, 10.0, 0.0, Color(1.0, 0.15, 0.1), 6.0)
	screen(Vector3(124, 17.0, -45.3), 14.0, 8.0, 0.0, Color(0.2, 0.8, 1.0), 7.0)
	screen(Vector3(61, 18.0, 45.3), 16.0, 9.0, 180.0, Color(1.0, 0.3, 0.6), 8.0)
	screen(Vector3(123, 23.0, 45.3), 18.0, 10.0, 180.0, Color(1.0, 0.2, 0.1), 9.0)
	# Monumento tomado por pinchos, con rampas este y oeste.
	platform(Vector3(90, 0.6, 0), Vector3(12, 1.2, 12), "concrete", "trim")
	ramp(Vector3(81, 0, 0), 6.0, 1.2, 6.0, -90.0, "concrete")
	ramp(Vector3(99, 0, 0), 6.0, 1.2, 6.0, 90.0, "concrete")
	spikes(Vector3(90, 1.2, 0), 7, 9.0, 31)
	add(Kit.bbox(Vector3(3.0, 4.0, 3.0), 0.1), Kit.at(Vector3(90, 3.2, 0)), M["concrete"], 0)
	# Autopista partida: tablero a 9 m que cae en rampa hacia la plaza.
	highway(Vector3(48, 9.0, 30), Vector3(96, 9.0, 30), 14.0, true, true)
	highway_break(Vector3(96, 9.0, 30), Vector3(1, 0, 0), 14.0, 9.0, 13.0)
	highway_break(Vector3(48, 9.0, 30), Vector3(-1, 0, 0), 14.0, 2.0, 3.0)
	car(Vector3(66, 9.0, 27), 85.0, Color(0.4, 0.1, 0.08), true, 41)
	car(Vector3(84, 9.0, 33.5), 100.0, Color(0.2, 0.2, 0.25), true, 42)
	# Cartelera independiente para correr (pantalla en la cara norte).
	wall(Vector2(104, -24), Vector2(124, -24), 0, 8.0, 1.0, {"wallrun": true, "side": 0, "mat": "concrete", "occlude": false, "pitch": 5.0})
	screen(Vector3(114, 4.5, -24.6), 16.0, 5.0, 180.0, Color(1.0, 0.25, 0.1), 10.0)
	# Grietas incandescentes, cráteres, coches y cobertura.
	_fissure(Vector3(68, 0, -26), 16.0, 25.0)
	_fissure(Vector3(118, 0, 12), 14.0, -40.0)
	_fissure(Vector3(150, 0, 0), 22.0, 90.0)
	crater(Vector3(70, 0, 8), 5.0, 4)
	crater(Vector3(108, 0, -36), 4.0, 5)
	for c: Array in [[Vector3(58, 0, -16), 40.0, 21, true], [Vector3(76, 0, -38), 120.0, 22, true], [Vector3(102, 0, 12), 10.0, 23, true],
			[Vector3(126, 0, -4), 75.0, 24, true], [Vector3(116, 0, 36), 160.0, 25, false]]:
		car(c[0], c[1], Color(0.3, 0.3, 0.33), c[3], c[2])
	for b: Array in [[Vector3(64, 0, 0), 90.0], [Vector3(112, 0, -16.5), 0.0], [Vector3(80, 0, -20), 45.0], [Vector3(128, 0, 16), 90.0]]:
		barrier(b[0], b[1])
	# Marquesina de parada (cobertura) y quiosco.
	_shelter(Vector3(100, 0, -34), 0.0)
	_shelter(Vector3(74, 0, 38), 180.0)
	for x: float in [56.0, 92.0, 128.0]:
		streetlight(Vector3(x, 0, -43.0), 180.0, x == 92.0)
		streetlight(Vector3(x + 6.0, 0, 43.0), 0.0, false)
	neon(Vector3(90, 5.0, -45.4), 8.0, 1.6, 0.0, Color(1.0, 0.85, 0.2), 33)
	neon(Vector3(92, 5.0, 45.4), 8.0, 1.6, 180.0, Color(0.3, 0.6, 1.0), 34)
	smoke(Vector3(94, 9.0, -52), 4.0, 8, Color(0.1, 0.08, 0.08, 0.5), 3.0)


## Grieta incandescente en el asfalto (solo visual: la plaza sigue siendo transitable).
func _fissure(c: Vector3, l: float, yaw_deg: float) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.x * 7 + c.z * 3)
	var n := int(l / 2.0)
	var p := c - basis.z * (-l * 0.5)
	for k in n:
		var q := c - basis.z * (-l * 0.5 + l * (k + 1) / n) + basis.x * rng.randf_range(-0.8, 0.8)
		var xf := Kit.along(p, q)
		add(Kit.bbox(Vector3(rng.randf_range(0.3, 0.7), 0.03, p.distance_to(q) + 0.2), 0.0), Transform3D(xf.basis, (p + q) * 0.5 + Vector3(0, 0.02, 0)), M["lava"], 1)
		if k % 2 == 0:
			add(Kit.rock(rng.randf_range(0.3, 0.6), rng.randi() % 8), Kit.at(q + basis.x * 0.7 + Vector3(0, 0.1, 0)), M["obsidian"], 2)
		p = q
	glow_light(c + Vector3(0, 1.0, 0), Color(1.0, 0.35, 0.08), l * 0.8, 1.2)
	embers(c + Vector3(0, 0.2, 0), Vector3(l * 0.3, 0.1, l * 0.3), 8, Color(1.0, 0.3, 0.05))


## Marquesina de parada de autobús destrozada.
func _shelter(p: Vector3, yaw_deg: float) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	add(Kit.bbox(Vector3(6.0, 0.15, 2.2), 0.02), Transform3D(basis, p + Vector3(0, 2.8, 0)), M["trim"], 1)
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(0.15, 2.8, 0.15), 0.0), Transform3D(basis, p + basis * Vector3(s * 2.8, 1.4, -0.9)), M["steel"], 1)
	add(Kit.bbox(Vector3(5.6, 2.0, 0.06), 0.0), Transform3D(basis, p + basis * Vector3(0, 1.6, -1.0)), M["glass"], 1)
	add(Kit.quad(1.4, 2.0), Transform3D(basis, p + basis * Vector3(2.0, 1.4, -0.95)), Mats.screen(Color(0.2, 0.8, 1.0), p.x), 1)
	col(Transform3D(basis, p + basis * Vector3(0, 1.2, -1.0)), Vector3(5.8, 2.4, 0.2))


# ------------------------------------------------------------------ D · la arena del heraldo

func _zone_arena() -> void:
	tower(142, 168, -60, -38, 46.0, 16, true)
	tower(172, 200, -60, -38, 40.0, 17, true)
	tower(142, 168, 38, 60, 52.0, 18, true)
	tower(172, 200, 38, 60, 38.0, 19, true)
	_seal(Vector2(168, -39), Vector2(172, -39))
	_seal(Vector2(168, 39), Vector2(172, 39))
	_seal(Vector2(136, -47), Vector2(142, -47))
	_seal(Vector2(136, 47), Vector2(142, 47))
	# Entrada: muros rotos y pinchos a ambos lados.
	wall(Vector2(139, -46), Vector2(139, -24), 0, 9.0, 1.4, {"mat": "basalt", "pitch": 5.0})
	wall(Vector2(139, 24), Vector2(139, 46), 0, 9.0, 1.4, {"mat": "basalt", "pitch": 5.0})
	for s: float in [-1.0, 1.0]:
		spikes(Vector3(139, 0, s * 21.0), 6, 10.0, int(40 + s))
	# Torre demoníaca en el centro y anillo de pinchos.
	demon_tower(Vector3(172, 0, 0), 46.0, 7.0)
	for k in 6:
		var a := TAU * k / 6.0
		spikes(Vector3(172 + cos(a) * 14.0, 0, sin(a) * 14.0), 5, 7.0, 50 + k)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		_fissure(Vector3(172 + cos(a) * 11.0, 0, sin(a) * 11.0), 9.0, -rad_to_deg(a))
	# Muros de obsidiana para correr por los lados.
	for s: float in [-1.0, 1.0]:
		wall(Vector2(176, s * 28.0), Vector2(194, s * 28.0), 0, 7.0, 1.0, {"wallrun": true, "side": 0, "mat": "basalt", "occlude": false, "pitch": 6.0})
		wall(Vector2(148, s * 30.0), Vector2(162, s * 30.0), 0, 6.0, 1.0, {"wallrun": true, "side": 0, "mat": "basalt", "occlude": false, "pitch": 6.0})
	# Restos y fuegos.
	for c: Array in [[Vector3(156, 0, -11), 30.0, 51], [Vector3(188, 0, 16), -60.0, 52]]:
		car(c[0], c[1], Color(0.2, 0.2, 0.2), true, c[2])
	for p: Vector3 in [Vector3(150, 0, 12), Vector3(194, 0, -8), Vector3(160, 0, 32)]:
		fire(p + Vector3(0, 0.3, 0), 1.2, 10)
	# Muro final con la compuerta y el túnel de salida.
	wall_openings(Vector2(200, -38), Vector2(200, 38), 0, 20.0, 1.5, [[38.0, 20.0, 16.0, 0.0, "noframe"]], {"mat": "basalt", "pitch": 6.0})
	gate(Vector3(200.75, 0, 0), 16.0, 13.0, 90.0)
	wall(Vector2(201, -10.5), Vector2(216, -10.5), 0, 15, 1.0, {"side": 1, "mat": "concrete"})
	wall(Vector2(201, 10.5), Vector2(216, 10.5), 0, 15, 1.0, {"side": -1, "mat": "concrete"})
	roof(201, 216, -10.5, 10.5, 15.5, true, 0.0, 99)
	glow_light(Vector3(208, 4.0, 0), Color(1.0, 0.1, 0.05), 14.0, 2.0)
	embers(Vector3(208, 0.5, 0), Vector3(6, 0.2, 8), 16, Color(1.0, 0.25, 0.05))


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	checkpoints = [
		{"area": aabb(-95, -80, -2, 12, -17, 17), "pos": Vector3(-84, 0.1, -8), "yaw": -PI / 2.0},
		{"area": aabb(42, 56, -2, 12, -20, 20), "pos": Vector3(50, 0.1, -10), "yaw": -PI / 2.0},
		{"area": aabb(136, 146, -2, 12, -24, 24), "pos": Vector3(141, 0.1, -10), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "Autopista: la emboscada", "trigger": aabb(-112, -88, -2, 14, -18, 18), "overlap": 1, "waves": [
			[["condenado", Vector3(-70, 0.1, -9)], ["condenado", Vector3(-64, 0.1, 9)], ["desgarrador", Vector3(-54, 0.1, -8)],
				["desgarrador", Vector3(-54, 0.1, 8)]],
			[["calavera", Vector3(-80, 10.0, 4)], ["calavera", Vector3(-70, 12.0, -10)], ["ejecutor", Vector3(-46, 0.1, -12)]],
		]},
		{"name": "La avenida", "trigger": aabb(-46, -20, -2, 14, -18, 18), "overlap": 1, "waves": [
			[["condenado", Vector3(8, 0.1, -9)], ["condenado", Vector3(4, 0.1, 9)], ["condenado", Vector3(20, 0.1, -4)],
				["desgarrador", Vector3(30, 0.1, -10)], ["desgarrador", Vector3(30, 0.1, 6)]],
			[["verdugo", Vector3(36, 0.1, -4)], ["ejecutor", Vector3(-36, ROOF + 0.1, 30)], ["calavera", Vector3(0, 12.0, 0)]],
			# Primera aparición del Ninja infernal: solo, para conocer sus habilidades.
			[["ninja", Vector3(24, 0.1, 0)]],
		]},
		{"name": "Oficinas tomadas", "trigger": aabb(-52, -24, -1, 4, 20, 44), "overlap": 0, "waves": [
			[["condenado", Vector3(-30, 5.1, 26)], ["condenado", Vector3(-40, 10.1, 26)], ["desgarrador", Vector3(-36, 5.1, 37)]],
		]},
		{"name": "La plaza del juicio", "trigger": aabb(46, 78, -2, 14, -44, 44), "overlap": 2, "waves": [
			[["condenado", Vector3(90, 0.1, -20)], ["condenado", Vector3(90, 0.1, 20)], ["condenado", Vector3(110, 0.1, -8)],
				["condenado", Vector3(112, 0.1, 6)], ["desgarrador", Vector3(120, 0.1, -32)], ["desgarrador", Vector3(122, 0.1, 30)]],
			[["calavera", Vector3(90, 12.0, -10)], ["calavera", Vector3(100, 14.0, 15)], ["ejecutor", Vector3(72, 9.1, 30)],
				["verdugo", Vector3(124, 0.1, 6)]],
			[["condenado", Vector3(128, 0.1, -20)], ["condenado", Vector3(128, 0.1, 24)], ["condenado", Vector3(96, 0.1, -38)],
				["desgarrador", Vector3(132, 0.1, -10)], ["desgarrador", Vector3(132, 0.1, 10)], ["ejecutor", Vector3(58, 9.1, 30)]],
		]},
		{"name": "La arena del heraldo", "trigger": aabb(142, 160, -2, 14, -36, 36), "overlap": 1, "final": true, "waves": [
			[["condenado", Vector3(184, 0.1, -16)], ["condenado", Vector3(184, 0.1, 16)], ["desgarrador", Vector3(164, 0.1, -22)],
				["desgarrador", Vector3(164, 0.1, 22)], ["desgarrador", Vector3(192, 0.1, 0)]],
			[["verdugo", Vector3(190, 0.1, -14)], ["verdugo", Vector3(190, 0.1, 14)], ["calavera", Vector3(172, 14.0, -18)],
				["calavera", Vector3(172, 14.0, 18)], ["ejecutor", Vector3(196, 0.1, -32)]],
			[["condenado", Vector3(156, 0.1, -24)], ["condenado", Vector3(156, 0.1, 24)], ["condenado", Vector3(186, 0.1, -24)],
				["condenado", Vector3(186, 0.1, 24)], ["desgarrador", Vector3(194, 0.1, -6)], ["desgarrador", Vector3(194, 0.1, 6)]],
		]},
	]
	exit_area = aabb(204, 216, -2, 10, -10, 10)
	nav_areas = [aabb(-157, 217, -3, 17, -61, 61)]
	route = [
		{"p": Vector3(-104, 0, 0)}, {"p": Vector3(-91, 0, 0)}, {"p": Vector3(-88, 0, -8)}, {"p": Vector3(40, 0, -8)},
		{"p": Vector3(60, 0, -10)}, {"p": Vector3(130, 0, -10)}, {"p": Vector3(150, 0, -20)}, {"p": Vector3(192, 0, -20)},
		{"p": Vector3(194, 0, 0), "wait": 3.0}, {"p": Vector3(210, 0, 0)},
	]
	alt_routes = [
		{"name": "bajo la autopista (aparcamiento)", "start": Vector3(-136, 8.1, 3), "yaw": PI, "points": [
			{"p": Vector3(-136, 0, 6.0), "jump": 1}, {"p": Vector3(-136, 0, 12), "land": true}, {"p": Vector3(-104, 0, 12)},
			{"p": Vector3(-88, 0, 12)}]},
		{"name": "interior del edificio hasta la azotea", "start": Vector3(-30, 0.1, 14), "yaw": PI, "points": [
			{"p": Vector3(-30, 0, 18)}, {"p": Vector3(-30, 0, 24)}, {"p": Vector3(-48, 0, 42.5)}, {"p": Vector3(-48, 0, 31.5)},
			{"p": Vector3(-28, 0, 42.5)}, {"p": Vector3(-28, 0, 31.5)}, {"p": Vector3(-36, 0, 30)}, {"p": Vector3(-48, 0, 42.5)},
			{"p": Vector3(-48, 0, 31.5)}, {"p": Vector3(-34, 0, 30)}], "min_y": ROOF - 1.0},
		{"name": "azoteas: puente, saltos y autopista de la plaza", "start": Vector3(-36, ROOF + 0.1, 30), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-24, 0, 30)}, {"p": Vector3(-18, 0, 30)}, {"p": Vector3(8, 0, 30)}, {"p": Vector3(9.5, 0, 30), "jump": 1},
			{"p": Vector3(24, 0, 30), "land": true}, {"p": Vector3(38.5, 0, 30), "jump": 1}, {"p": Vector3(56, 0, 30), "land": true},
			{"p": Vector3(70, 0, 30)}], "min_y": 8.0},
		{"name": "autopista partida de la plaza (subida)", "start": Vector3(112, 0.1, 30), "yaw": PI / 2.0, "points": [
			{"p": Vector3(100, 0, 30)}, {"p": Vector3(90, 0, 30)}, {"p": Vector3(60, 0, 30)}], "min_y": 8.0},
		{"name": "monumento de la plaza", "start": Vector3(74, 0.1, 0), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(84.8, 0, 0)}, {"p": Vector3(85.5, 0, 4.5)}], "min_y": 1.0},
	]
	wallrun_checks = [
		{"name": "muro de anuncios de la avenida", "p": Vector3(-84, 0.1, -4.5), "dir": Vector3(1, 0, 0.45)},
		{"name": "podio de un rascacielos de la avenida", "p": Vector3(-90, 0.1, -15), "dir": Vector3(1, 0, -0.45)},
		{"name": "cartelera de la plaza", "p": Vector3(100, 0.1, -19.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro de basalto de la arena", "p": Vector3(172, 0.1, -23.5), "dir": Vector3(1, 0, -0.45)},
	]
