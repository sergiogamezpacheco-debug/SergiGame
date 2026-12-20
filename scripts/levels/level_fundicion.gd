class_name LevelFundicion
extends LevelProps
## NIVEL 2 · FUNDICIÓN. Una fábrica infernal en pleno funcionamiento, de oeste a este:
##   1. Sala de hornos (x -132..-40): muelle de carga a 8 m con rampa de bajada, tres hornos
##      que vierten en un canal de metal fundido, suelo de colada elevado, grúa con cuchara
##      y pasarela alta.
##   2. Línea de prensas (x -40..40): cintas transportadoras (una a favor y otra en contra),
##      tres prensas que golpean con aviso, cadena de ganchos y pasarela colgada.
##   3. El abismo (x 40..120): sin suelo; plataforma central sobre pilares, mirador norte,
##      plataformas colgantes al sur, puente partido y panel colgante para correr.
##   4. El crisol (x 120..190): patio abierto con un crisol gigante vertiendo, chimeneas,
##      plataformas laterales, pasarela elevada y la compuerta final.

const GANTRY_Y := 7.0


func build() -> void:
	level_id = "nivel2"
	title = "NIVEL 2 · FUNDICIÓN"
	subtitle = "Una fábrica infernal en funcionamiento"
	player_start = Vector3(-126, 8.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -12.0
	default_palette()
	# Paleta propia: hollín, ladrillo refractario, acero caliente y maquinaria amarilla.
	M["wall"] = Mats.surface(0, Color(0.23, 0.21, 0.2), Color(0.42, 0.17, 0.05), Vector2(2.4, 1.2), 0.45, 0.7, 0.2, 0.6)
	M["wall2"] = Mats.surface(2, Color(0.38, 0.18, 0.11), Color(0.15, 0.12, 0.11), Vector2(1, 1), 0.0, 0.6, 0.0, 0.9)
	M["floor"] = Mats.surface(0, Color(0.24, 0.22, 0.21), Color(0.42, 0.16, 0.05), Vector2(1.5, 1.5), 0.35, 0.65, 0.3, 0.5)
	M["paint"] = Mats.surface(4, Color(0.62, 0.45, 0.08), Color(0.25, 0.12, 0.04), Vector2(1, 1), 0.5, 0.55, 0.15, 0.55)
	M["paint2"] = Mats.surface(4, Color(0.24, 0.27, 0.22), Color(0.3, 0.12, 0.05), Vector2(1, 1), 0.45, 0.55, 0.15, 0.55)
	M["soot"] = Mats.surface(4, Color(0.1, 0.09, 0.09), Color(0.4, 0.12, 0.04), Vector2(1, 1), 0.3, 0.8, 0.2, 0.7, 0.35)
	M["ingot"] = Mats.surface(4, Color(0.3, 0.28, 0.27), Color(0.5, 0.2, 0.05), Vector2(1, 1), 0.3, 0.5, 0.5, 0.4, 0.15)
	setup_environment(Color(0.07, 0.03, 0.03), Color(0.5, 0.19, 0.06), Color(0.05, 0.03, 0.02),
		Color(0.5, 0.46, 0.46), 0.55, Color(0.1, 0.06, 0.045), 0.008, Color(1.0, 0.72, 0.52), 0.45, Vector3(-42, 140, 0))
	_zone_hornos()
	_zone_prensas()
	_zone_abismo()
	_zone_crisol()
	_gameplay()


# ------------------------------------------------------------------ 1 · sala de hornos

func _zone_hornos() -> void:
	# Suelo partido por el canal de colada (z -27.5..-23.5, x -112..-44).
	floor_slab(-132, -40, -40, -27.5, 0.0, 1.0, "floor")
	floor_slab(-132, -40, -23.5, 40, 0.0, 1.0, "floor")
	floor_slab(-132, -112, -27.5, -23.5, 0.0, 1.0, "floor")
	floor_slab(-44, -40, -27.5, -23.5, 0.0, 1.0, "floor")
	floor_slab(-112, -44, -27.5, -23.5, -2.0, 1.0, "brick_hot")
	molten_channel(Vector2(-112, -25.5), Vector2(-44, -25.5), 4.0, -0.6)
	# Muros (28 m) con la puerta grande y la puerta alta (8 m) hacia las prensas.
	room(-132, -40, -40, 40, 28.0, 1.2, {"e": [[40.0, 14.0, 10.0], [28.0, 5.0, 4.5, 8.0]]},
		{"windows": true, "window_mat": "window_warm", "pitch": 8.0, "mat": "wall"})
	roof(-132, -40, -40, 40, 28.5, true, 0.3, 71)
	# Muelle de carga a 8 m (inicio) con rampa larga de bajada: ideal para deslizarse.
	platform(Vector3(-121, 4.0, 0), Vector3(22, 8.0, 32), "floor", "hazard")
	ramp(Vector3(-98, 0, 0), 12.0, 8.0, 24.0, 90.0, "floor")
	for s: float in [-1.0, 1.0]:
		box(Vector3(24.4, 0.3, 0.3), Transform3D(Basis(Vector3.FORWARD, atan2(8.0, 24.0)), Vector3(-98, 4.15, s * 6.1)), M["hazard"], 1)
		railing(Vector3(-131, 8.0, s * 15.8), Vector3(-110.4, 8.0, s * 15.8))
	_ingots(Vector3(-124, 8.0, -7), 0.0, 3)
	_ingots(Vector3(-126, 8.0, 10), 90.0, 2)
	container(Vector3(-128.5, 8.0, -11.0), 0.0, Color(0.5, 0.36, 0.06))
	lamp(Vector3(-121, 15.0, 0), Color(1.0, 0.7, 0.4), true, Basis(), 18.0)
	sign_panel(Vector3(-131.3, 13.0, 0), Vector2(6.0, 1.4), 90.0, Color(1.0, 0.55, 0.1))
	# Tres hornos al norte que vierten en el canal.
	for x: float in [-104.0, -82.0, -60.0]:
		furnace(Vector3(x, 0, -34), 14.0, 10.0, 14.0, 0.0)
		molten_fall(Vector3(x, 1.1, -27.2), -0.6, 0.35)
		pipe([Vector3(x + 7.5, 3.0, -30), Vector3(x + 9.0, 3.0, -30), Vector3(x + 9.0, 18.0, -30), Vector3(x + 9.0, 18.0, -39.4)], 0.4, "steel", 1)
	for x: float in [-93.0, -71.0]:
		_ingots(Vector3(x, 0, -33), 0.0, 2)
		barrel(Vector3(x + 1.5, 0, -30.5), Color(0.5, 0.36, 0.06))
	# Pasarela alta a 8 m: del muelle a la puerta alta de las prensas.
	catwalk(Vector3(-110, 8.0, -12), Vector3(-40.6, 8.0, -12), 3.0, {"rails": 3, "supports": "posts", "floor_y": 0.0})
	# Pasarela inclinada del muelle al suelo de colada.
	catwalk(Vector3(-110, 8.0, 12), Vector3(-92, 4.0, 28), 3.0, {"rails": 3, "supports": "posts", "floor_y": 0.0})
	# Suelo de colada a 4 m con moldes, escalera y rampa.
	platform(Vector3(-74, 2.0, 28), Vector3(36, 4.0, 16), "floor", "hazard")
	mold_row(Vector3(-88, 4.0, 24), Vector3(-60, 4.0, 24), 7)
	mold_row(Vector3(-88, 4.0, 32), Vector3(-60, 4.0, 32), 7)
	stairs(Vector3(-80, 0, 14.12), 4.0, 3.0, 180.0)
	ramp(Vector3(-50, 0, 28), 6.0, 4.0, 12.0, 90.0, "floor")
	_ladle(Vector3(-62, 4.0, 34.6), 1.4, true)
	railing(Vector3(-91.8, 4.0, 20.2), Vector3(-82, 4.0, 20.2))
	railing(Vector3(-78, 4.0, 20.2), Vector3(-56.2, 4.0, 20.2))
	# Muros térmicos para correr a ambos lados del paso central.
	wall(Vector2(-86, -6), Vector2(-64, -6), 0, 7.0, 1.0, {"wallrun": true, "side": 0, "mat": "wall2", "occlude": false, "pitch": 7.0})
	wall(Vector2(-74, 7), Vector2(-52, 7), 0, 7.0, 1.0, {"wallrun": true, "side": 0, "mat": "wall2", "occlude": false, "pitch": 7.0})
	# Grúa puente con cuchara que recorre la nave.
	crane(Vector3(-126, 22.0, 0), Vector3(-46, 22.0, 0), 74.0, 26.0, true, false, 10.0)
	# Cobertura en el suelo.
	_ladle(Vector3(-106, 0, 30), 2.6, true)
	_ingots(Vector3(-56, 0, -14), 30.0, 3)
	_ingots(Vector3(-92, 0, 9), 0.0, 2)
	container(Vector3(-48, 0, 14), 0.0, Color(0.24, 0.27, 0.22))
	for p: Vector3 in [Vector3(-66, 0, -18), Vector3(-65.2, 0, -18.7), Vector3(-108, 0, -19)]:
		barrel(p, Color(0.45, 0.2, 0.06))
	# Techo: conductos, tuberías y lámparas.
	duct(Vector3(-131, 25.0, 20), Vector3(-41, 25.0, 20), 2.0, 1.4)
	pipe_bundle(Vector3(-131, 20.0, 39.0), Vector3(-41, 20.0, 39.0), 3, 0.3, 0.8, Vector3.DOWN, ["paint", "steel", "paint2"])
	for x: float in [-114.0, -92.0, -70.0, -50.0]:
		lamp(Vector3(x, 16.0, -14.0), Color(1.0, 0.6, 0.3), true, Basis(), 17.0)
		lamp(Vector3(x + 8.0, 16.0, 16.0), Color(1.0, 0.6, 0.3), true, Basis(), 17.0)
	smoke(Vector3(-82, 14.0, -24), 6.0, 10, Color(0.2, 0.12, 0.08, 0.35), 1.2)
	embers(Vector3(-78, 2.0, -25.5), Vector3(32, 1.0, 2.0), 30)
	sparks(Vector3(-60, 9.0, -28))
	sparks(Vector3(-100, 9.0, -28))


# ------------------------------------------------------------------ 2 · línea de prensas

func _zone_prensas() -> void:
	floor_slab(-40, 40, -26, 26, 0.0, 1.0, "floor")
	room(-40, 40, -26, 26, 18.0, 1.2, {}, {"mat": "wall", "pitch": 8.0, "n": {"wallrun": true, "lamps": true}, "s": {"wallrun": true, "lamps": true}}, ["w", "e"])
	roof(-40, 40, -26, 26, 18.5, false, 0.25, 81)
	# Cintas: la norte te lleva hacia el abismo, la sur va en contra.
	conveyor(Vector3(-36, 0.4, -12), Vector3(36, 0.4, -12), 3.0, 7.0)
	conveyor(Vector3(36, 0.4, 12), Vector3(-36, 0.4, 12), 3.0, 5.0)
	# Prensas en el carril central.
	var offs := [0.0, 1.1, 2.2]
	var xs := [-18.0, 2.0, 22.0]
	for i in 3:
		press(Vector3(xs[i], 0, 0), 5.0, 4.0, 7.0, 3.2, offs[i])
		floor_stripe(Vector3(xs[i], 0, 0), Vector2(7.0, 6.0))
	# Cadena de ganchos con lingotes sobre la cinta norte.
	_hook_line(Vector3(-39, 12.0, -16.5), Vector3(39, 12.0, -16.5), 7, 5.0)
	# Pasarela colgada a 8 m: de la puerta alta de los hornos a la del abismo.
	catwalk(Vector3(-39.4, 8.0, -12), Vector3(40.75, 8.0, -12), 3.0, {"rails": 3, "supports": "hang", "hang_y": 18.0})
	# Cobertura en los laterales.
	_ingots(Vector3(-24, 0, 20), 0.0, 3)
	_ingots(Vector3(14, 0, 20), 90.0, 2)
	container(Vector3(-6, 0, 21.5), 90.0, Color(0.5, 0.36, 0.06))
	container(Vector3(30, 0, 21.0), 90.0, Color(0.24, 0.27, 0.22), 2)
	_booth(Vector3(-30, 0, -21.0))
	_ingots(Vector3(26, 0, -21), 0.0, 2)
	barrel(Vector3(10, 0, -22))
	barrel(Vector3(10.8, 0, -21.4), Color(0.5, 0.36, 0.06))
	# Techo técnico y luz de trabajo.
	pipe_bundle(Vector3(-39, 15.0, 25.2), Vector3(39, 15.0, 25.2), 3, 0.22, 0.6, Vector3.DOWN, ["steel", "paint", "paint2"])
	duct(Vector3(-39, 16.0, 4.0), Vector3(39, 16.0, 4.0), 1.6, 1.1)
	for x: float in [-28.0, -8.0, 12.0, 32.0]:
		lamp(Vector3(x, 13.0, 4.0), Color(1.0, 0.75, 0.45), true, Basis(), 15.0)
	sign_panel(Vector3(0, 12.0, 25.3), Vector2(8.0, 1.4), 180.0, Color(1.0, 0.6, 0.1))
	sparks(Vector3(-18, 2.0, 2.5))
	sparks(Vector3(22, 2.0, -2.5))


# ------------------------------------------------------------------ 3 · el abismo

func _zone_abismo() -> void:
	# Muros del pozo (de -40 a 20 m), sin techo: se ve el cielo de humo.
	room(40, 120, -45, 45, 60.0, 1.5, {"w": [[45.0, 14.0, 10.0, 40.0], [33.0, 5.0, 4.5, 48.0]], "e": [[45.0, 14.0, 10.0, 40.0]]},
		{"mat": "wall", "pitch": 9.0}, [], -40.0)
	# Mar de metal fundido al fondo.
	lava_pool(40, 120, -45, 45, -38.0, false)
	for p: Vector3 in [Vector3(60, -30, -25), Vector3(100, -30, 25), Vector3(80, -30, 0)]:
		glow_light(p, Color(1.0, 0.4, 0.08), 40.0, 1.3)
	embers(Vector3(80, -36, 0), Vector3(36, 1.0, 40), 30)
	# Repisas oeste y este pegadas a los muros.
	floor_slab(40, 50, -22, 22, 0.0, 2.0, "floor")
	floor_slab(114, 120, -22, 22, 0.0, 2.0, "floor")
	for z: float in [-18.0, -6.0, 6.0, 18.0]:
		ibeam(Vector3(49.5, -1.8, z), Vector3(40.8, -9.0, z), 0.7, 0.4, "trim", 1)
		ibeam(Vector3(114.5, -1.8, z), Vector3(119.2, -6.0, z), 0.7, 0.4, "trim", 1)
	railing(Vector3(49.6, 0, -21.6), Vector3(49.6, 0, -3.2))
	railing(Vector3(49.6, 0, 3.2), Vector3(49.6, 0, 21.6))
	# Puente a la plataforma central y plataforma sobre pilares.
	bridge(Vector3(50, 0, 0), Vector3(62, 0, 0), 6.0)
	platform(Vector3(77, -1.0, 0), Vector3(30, 2.0, 32), "floor", "hazard")
	for x: float in [65.0, 89.0]:
		for z: float in [-13.0, 13.0]:
			_pillar(Vector3(x, -2.0, z), -38.0)
	truss(Vector3(65, -3.6, -13), Vector3(89, -3.6, -13), 1.6, "trim", 1)
	truss(Vector3(65, -3.6, 13), Vector3(89, -3.6, 13), 1.6, "trim", 1)
	railing(Vector3(62.4, 0, -15.6), Vector3(71.5, 0, -15.6))
	railing(Vector3(76.5, 0, -15.6), Vector3(91.6, 0, -15.6))
	railing(Vector3(80, 0, 15.6), Vector3(91.6, 0, 15.6))
	_ingots(Vector3(70, 0, -6), 0.0, 3)
	_ingots(Vector3(84, 0, 7), 90.0, 3)
	container(Vector3(66, 0, 6), 90.0, Color(0.5, 0.36, 0.06))
	_ladle(Vector3(80, 0, -10), 1.8, true)
	# Mirador norte a 5 m con pasarela inclinada y puente largo desde la puerta alta.
	floor_slab(64, 84, -36, -26, 5.0, 1.0, "floor")
	for x: float in [67.0, 81.0]:
		_pillar(Vector3(x, 4.0, -31), -38.0, 1.2)
	railing(Vector3(64.4, 5.0, -35.6), Vector3(83.6, 5.0, -35.6))
	railing(Vector3(83.6, 5.0, -35.6), Vector3(83.6, 5.0, -26.4))
	railing(Vector3(64.4, 5.0, -26.4), Vector3(71.8, 5.0, -26.4))
	railing(Vector3(76.2, 5.0, -26.4), Vector3(83.6, 5.0, -26.4))
	catwalk(Vector3(74, 0.0, -15.8), Vector3(74, 5.0, -26.2), 3.4, {"rails": 3})
	bridge(Vector3(40.75, 8.0, -12), Vector3(64.6, 5.0, -30.0), 3.0)
	# Plataformas colgantes al sur (saltos encadenados hasta la repisa este).
	for c: Vector3 in [Vector3(70, 0.1, 23.5), Vector3(80, 1.1, 32), Vector3(92, 1.6, 30), Vector3(106, 0.6, 22)]:
		_hung_deck(c, Vector3(6.0, 0.8, 6.0))
	for x: float in [58.0, 70.0, 80.0, 92.0, 99.0, 106.0]:
		ibeam(Vector3(x, 22.0, -44.2), Vector3(x, 22.0, 44.2), 1.0, 0.5, "paint", 0)
	# Puente partido (salto de 5 m) y panel colgante para correr por encima del vacío.
	bridge(Vector3(92, 0, 0), Vector3(114, 0, 0), 5.0, 5.0)
	wall(Vector2(96, -5.5), Vector2(111, -5.5), -6.0, 13.0, 1.0, {"wallrun": true, "side": 0, "mat": "paint", "occlude": false, "pitch": 7.5})
	for x: float in [99.0, 106.0]:
		chain_line(Vector3(x, 7.0, -5.5), Vector3(x, 21.5, -5.5))
	# Grúa con cuchara sobre la plataforma central.
	crane(Vector3(77, 26.0, -44), Vector3(77, 26.0, 44), 30.0, 22.0, true, false, 9.0)
	# Cascadas de metal fundido desde los muros y chimeneas detrás.
	molten_fall(Vector3(48, 16.0, -43.8), -38.0, 0.8)
	molten_fall(Vector3(112, 12.0, 43.8), -38.0, 0.7)
	molten_fall(Vector3(62, 14.0, 43.8), -38.0, 0.6)
	for c: Vector3 in [Vector3(70, 20, -60), Vector3(102, 20, -62), Vector3(86, 20, 60)]:
		chimney(c, 4.0, 46.0, false)
	smoke(Vector3(80, -20, 0), 12.0, 10, Color(0.25, 0.12, 0.06, 0.35), 3.0)
	lamp(Vector3(77, 9.0, 0), Color(1.0, 0.7, 0.4), true, Basis(), 20.0)
	for x: float in [56.0, 80.0, 104.0]:
		lamp(Vector3(x, 10.0, -44.0), Color(1.0, 0.55, 0.25), false, Basis(), 16.0)
		lamp(Vector3(x, 10.0, 44.0), Color(1.0, 0.55, 0.25), false, Basis(), 16.0)
	lamp(Vector3(74, 12.0, -31), Color(1.0, 0.6, 0.3), true, Basis(), 14.0)


# ------------------------------------------------------------------ 4 · el crisol

func _zone_crisol() -> void:
	floor_slab(120, 190, -40, -38, 0.0, 1.0, "floor")
	floor_slab(120, 190, -31.5, 40, 0.0, 1.0, "floor")
	floor_slab(120, 146, -38, -31.5, 0.0, 1.0, "floor")
	floor_slab(166, 190, -38, -31.5, 0.0, 1.0, "floor")
	floor_slab(146, 166, -38, -31.5, -2.0, 1.0, "brick_hot")
	lava_pool(146, 166, -38, -31.5, -0.4, true)
	room(120, 190, -40, 40, 20.0, 1.5, {"e": [[40.0, 20.0, 16.0, 0.0, "noframe"]]},
		{"mat": "wall", "windows": true, "window_mat": "window_warm", "pitch": 8.0, "lamps": true, "lamp_color": Color(1.0, 0.5, 0.2)}, ["w"])
	# El crisol gigante, sobre dos torres, vertiendo en la balsa.
	_crucible(Vector3(156, 17.0, -30), 5.0, 8.0, 0.55)
	for x: float in [148.4, 163.6]:
		_pylon(Vector3(x, 0, -30), 18.0)
	molten_fall(Vector3(156, 19.0, -33.6), -0.4, 1.1)
	smoke(Vector3(156, 3.0, -34), 4.0, 10, Color(0.3, 0.14, 0.06, 0.4), 2.5)
	# Chimeneas en las esquinas.
	for c: Vector3 in [Vector3(126, 0, -34), Vector3(126, 0, 34), Vector3(184, 0, -34), Vector3(184, 0, 34)]:
		chimney(c, 3.0, 40.0)
	# Muros en ángulo para correr hacia el centro.
	wall(Vector2(132, -16), Vector2(150, -8), 0, 7.0, 1.0, {"wallrun": true, "side": 0, "mat": "wall2", "occlude": false, "pitch": 7.0})
	wall(Vector2(132, 16), Vector2(150, 8), 0, 7.0, 1.0, {"wallrun": true, "side": 0, "mat": "wall2", "occlude": false, "pitch": 7.0})
	# Plataforma lateral sur a 3 m con dos rampas.
	platform(Vector3(155, 1.5, 32), Vector3(30, 3.0, 12), "floor", "hazard")
	ramp(Vector3(146, 0, 23), 6.0, 3.0, 6.0, 180.0, "floor")
	ramp(Vector3(164, 0, 23), 6.0, 3.0, 6.0, 180.0, "floor")
	mold_row(Vector3(150, 3.0, 35.5), Vector3(160, 3.0, 35.5), 4)
	# Pasarela elevada norte-sur con escaleras en los extremos.
	catwalk(Vector3(176, GANTRY_Y, -24), Vector3(176, GANTRY_Y, 24), 4.0, {"rails": 3, "supports": "posts", "floor_y": 0.0})
	stairs(Vector3(176, 0, 34.08), GANTRY_Y, 4.0, 0.0, false)
	stairs(Vector3(176, 0, -34.08), GANTRY_Y, 4.0, 180.0, false)
	# Cobertura y atrezo.
	_ladle(Vector3(164, 0, -5), 2.2, true)
	_ingots(Vector3(160, 0, -14), 0.0, 3)
	_ingots(Vector3(160, 0, 14), 0.0, 3)
	container(Vector3(170, 0, -20), 90.0, Color(0.5, 0.36, 0.06))
	container(Vector3(182, 0, 20), 0.0, Color(0.24, 0.27, 0.22))
	for p: Vector3 in [Vector3(134, 0, -26), Vector3(134, 0, 26), Vector3(186, 0, -8), Vector3(186, 0, 8)]:
		barrel(p, Color(0.3, 0.12, 0.06))
		fire(p + Vector3(0, 1.0, 0), 0.6, 8)
	truss(Vector3(121, 18.0, 0), Vector3(189, 18.0, 0), 2.0, "paint", 0)
	chain_line(Vector3(156, 8.0, 0), Vector3(156, 18.0, 0))
	# La compuerta y la salida.
	gate(Vector3(190.75, 0, 0), 16.0, 13.0, 90.0)
	floor_slab(190, 206, -10, 10, 0.0, 1.0, "floor")
	wall(Vector2(191, -10.5), Vector2(206, -10.5), 0, 15, 1.0, {"side": 1})
	wall(Vector2(191, 10.5), Vector2(206, 10.5), 0, 15, 1.0, {"side": -1})
	wall(Vector2(206, -10.5), Vector2(206, 10.5), 0, 15, 1.0, {"side": 1})
	roof(191, 206, -10.5, 10.5, 15.5, true, 0.0, 91)
	glow_light(Vector3(198, 4.0, 0), Color(1.0, 0.3, 0.05), 14.0, 2.0)
	embers(Vector3(198, 0.5, 0), Vector3(6, 0.2, 8), 16)


# ------------------------------------------------------------------ atrezo propio

## Cuchara de colada en el suelo (cobertura), con metal fundido dentro.
func _ladle(p: Vector3, r: float, hot := true) -> void:
	var h := r * 1.5
	add(Kit.cyl(r * 0.85, r, h, 16), Kit.at(p + Vector3(0, h * 0.5, 0)), M["soot"], 0)
	add(Kit.torus(r + 0.04, 0.12, TAU, 16, 5), Kit.at(p + Vector3(0, h - 0.1, 0)), M["trim"], 1)
	add(Kit.torus(r * 0.93, 0.1, TAU, 16, 5), Kit.at(p + Vector3(0, h * 0.4, 0)), M["trim"], 1)
	for s: float in [-1.0, 1.0]:
		add(Kit.cyl(0.25, 0.25, 0.5, 8), Transform3D(Basis(Vector3.FORWARD, PI / 2), p + Vector3(s * (r * 0.92 + 0.2), h * 0.7, 0)), M["steel"], 1)
	if hot:
		add(Kit.cyl(r * 0.9, r * 0.9, 0.05, 16), Kit.at(p + Vector3(0, h - 0.25, 0)), M["lava"], 1)
		glow_light(p + Vector3(0, h + 1.0, 0), Color(1.0, 0.45, 0.1), r * 5.0, 1.3)
	col_cyl(p + Vector3(0, h * 0.5, 0), r, h)


## Pila de lingotes cruzados (cobertura baja o alta según capas).
func _ingots(p: Vector3, yaw_deg: float, layers := 2) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	for k in layers:
		var cross := k % 2 == 1
		for i in 4:
			var off := (-1.5 + i) * 0.62
			var local := Vector3(off, 0.25 + k * 0.5, 0) if not cross else Vector3(0, 0.25 + k * 0.5, off)
			var size := Vector3(0.55, 0.45, 2.4) if not cross else Vector3(2.4, 0.45, 0.55)
			add(Kit.bbox(size, 0.06), Transform3D(basis, p + basis * local), M["ingot"], 1 if k < 2 else 2)
	col(Transform3D(basis, p + Vector3(0, layers * 0.25, 0)), Vector3(2.5, layers * 0.5, 2.5))


## Cabina de control con ventanal y luz.
func _booth(p: Vector3) -> void:
	add(Kit.bbox(Vector3(5.0, 3.2, 3.6), 0.08), Kit.at(p + Vector3(0, 1.6, 0)), M["paint2"], 0)
	add(Kit.bbox(Vector3(4.2, 1.2, 0.05), 0.0), Kit.at(p + Vector3(0, 2.1, 1.82)), M["window_warm"], 1)
	add(Kit.bbox(Vector3(5.3, 0.25, 3.9), 0.03), Kit.at(p + Vector3(0, 3.3, 0)), M["trim"], 1)
	lamp(p + Vector3(0, 3.8, 2.2), Color(1.0, 0.75, 0.4), false)
	col_box(p + Vector3(0, 1.6, 0), Vector3(5.0, 3.2, 3.6))


## Cadena de ganchos en el techo: viga carril y ganchos con lingotes que avanzan.
func _hook_line(a: Vector3, b: Vector3, count: int, speed: float) -> void:
	ibeam(a, b, 0.6, 0.35, "paint", 0)
	var l := a.distance_to(b)
	var basis := Kit.along(a, b).basis
	for k in count:
		var hook := Node3D.new()
		add_child(hook)
		var parts := [[Kit.cyl(0.03, 0.03, 2.4, 5, false), Vector3(0, -1.5, 0), M["steel"]],
			[Kit.bbox(Vector3(0.5, 0.25, 0.3), 0.03), Vector3(0, -0.2, 0), M["trim"]],
			[Kit.torus(0.22, 0.05, PI * 1.5, 8, 4), Vector3(0, -2.85, 0), M["steel"]],
			[Kit.bbox(Vector3(0.6, 0.5, 1.3), 0.05), Vector3(0, -3.4, 0), M["lava"] if k % 2 == 0 else M["ingot"]]]
		for q in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = q[0]
			mi.material_override = q[2]
			mi.position = q[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hook.add_child(mi)
		var st := {"t": float(k) / count}
		animate(func(dt: float) -> void:
			st["t"] = fmod(st["t"] + dt * speed / l, 1.0)
			hook.transform = Transform3D(basis, a.lerp(b, st["t"])))


## Pilar macizo que baja hasta el fondo del abismo.
func _pillar(top: Vector3, bottom_y: float, r := 1.6) -> void:
	var h := top.y - bottom_y
	add(Kit.cyl(r, r * 1.3, h, 12), Kit.at(Vector3(top.x, (top.y + bottom_y) * 0.5, top.z)), M["wall2"], 0)
	for y: float in [top.y - 0.6, top.y - 8.0, top.y - 18.0]:
		add(Kit.torus(r * 1.04, 0.18, TAU, 12, 5), Kit.at(Vector3(top.x, y, top.z)), M["trim"], 1)
	col_cyl(Vector3(top.x, top.y - 6.0, top.z), r, 12.0)


## Plataforma colgada de cadenas (dos cadenas al eje, hasta las vigas a 22 m).
func _hung_deck(c: Vector3, size: Vector3) -> void:
	platform(c, size, "floor", "hazard")
	for s: float in [-1.0, 1.0]:
		var p := c + Vector3(0, size.y * 0.5, s * (size.z * 0.5 - 0.3))
		chain_line(p, Vector3(p.x, 21.5, p.z))
	add(Kit.bbox(Vector3(0.25, 0.25, size.z), 0.0), Kit.at(c + Vector3(0, size.y * 0.5 + 0.12, 0)), M["trim"], 1)


## Crisol gigante inclinado con boca incandescente (solo visual).
func _crucible(c: Vector3, r: float, h: float, tilt: float) -> void:
	var basis := Basis(Vector3.RIGHT, -tilt)
	add(Kit.cyl(r * 0.85, r, h, 20), Transform3D(basis, c), M["soot"], 0)
	for y: float in [-h * 0.3, 0.0, h * 0.3]:
		add(Kit.torus(r * 0.95, 0.25, TAU, 20, 5), Transform3D(basis, c + basis * Vector3(0, y, 0)), M["trim"], 0)
	add(Kit.cyl(r * 0.82, r * 0.82, 0.1, 20), Transform3D(basis, c + basis * Vector3(0, h * 0.5 - 0.3, 0)), M["lava"], 0)
	for s: float in [-1.0, 1.0]:
		add(Kit.cyl(0.7, 0.7, 1.6, 12), Transform3D(Basis(Vector3.FORWARD, PI / 2), c + Vector3(s * (r + 0.6), 0, 0)), M["steel"], 0)
	glow_light(c + basis * Vector3(0, h * 0.5 + 2.0, 0), Color(1.0, 0.5, 0.12), 26.0, 2.2)
	embers(c + basis * Vector3(0, h * 0.5, 0), Vector3(r * 0.6, 0.5, r * 0.6), 16)


## Torre de celosía que sostiene el crisol.
func _pylon(p: Vector3, h: float) -> void:
	add(Kit.bbox(Vector3(3.0, h, 3.0), 0.1), Kit.at(p + Vector3(0, h * 0.5, 0)), M["paint"], 0)
	for s: float in [-1.0, 1.0]:
		truss(p + Vector3(s * 1.6, 0.5, -1.6), p + Vector3(s * 1.6, h - 2.0, -1.6), 1.2, "trim", 1)
	add(Kit.bbox(Vector3(3.4, 1.2, 3.4), 0.05), Kit.at(p + Vector3(0, h + 0.6, 0)), M["trim"], 0)
	add(Kit.bbox(Vector3(3.06, 1.0, 3.06), 0.0), Kit.at(p + Vector3(0, 0.5, 0)), M["hazard"], 1)
	col_box(p + Vector3(0, h * 0.5, 0), Vector3(3.0, h, 3.0))


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	checkpoints = [
		{"area": aabb(-40, -28, -2, 12, -26, 26), "pos": Vector3(-36, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(40, 50, -2, 12, -22, 22), "pos": Vector3(45, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(114, 124, -2, 12, -22, 22), "pos": Vector3(118, 0.1, 0), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "Sala de hornos: la guardia de la fundición", "trigger": aabb(-90, -60, -2, 12, -23, 40), "overlap": 1, "waves": [
			[["condenado", Vector3(-66, 4.1, 28)], ["condenado", Vector3(-84, 4.1, 28)], ["condenado", Vector3(-60, 0.1, -18)],
				["desgarrador", Vector3(-48, 0.1, -16)], ["desgarrador", Vector3(-46, 0.1, 24)]],
			[["calavera", Vector3(-70, 10.0, 0)], ["calavera", Vector3(-84, 10.0, -14)], ["ejecutor", Vector3(-60, 8.1, -12)],
				["desgarrador", Vector3(-44, 0.1, 4)]],
		]},
		{"name": "Línea de prensas", "trigger": aabb(-38, -14, -2, 12, -26, 26), "overlap": 1, "waves": [
			[["condenado", Vector3(10, 0.1, -20)], ["condenado", Vector3(10, 0.1, 19)], ["condenado", Vector3(30, 0.1, 0)],
				["desgarrador", Vector3(34, 0.1, -19)], ["desgarrador", Vector3(36, 0.1, 6)]],
			[["verdugo", Vector3(32, 0.1, 6)], ["ejecutor", Vector3(20, 8.1, -12)], ["calavera", Vector3(0, 9.0, 18)]],
		]},
		{"name": "El abismo", "trigger": aabb(62, 92, -2, 12, -16, 16), "overlap": 1, "waves": [
			[["calavera", Vector3(77, 6.0, -10)], ["calavera", Vector3(86, 7.0, 10)], ["calavera", Vector3(100, 6.0, 20)],
				["condenado", Vector3(88, 0.1, -12)], ["condenado", Vector3(88, 0.1, 12)]],
			[["ejecutor", Vector3(76, 5.1, -32)], ["condenado", Vector3(68, 5.1, -30)], ["desgarrador", Vector3(80, 0.1, 4)]],
		]},
		{"name": "El crisol: acaba con todo", "trigger": aabb(124, 150, -2, 12, -38, 38), "overlap": 1, "final": true, "waves": [
			[["condenado", Vector3(152, 0.1, -10)], ["condenado", Vector3(152, 0.1, 10)], ["condenado", Vector3(160, 3.1, 31)],
				["desgarrador", Vector3(168, 0.1, -6)], ["desgarrador", Vector3(168, 0.1, 6)], ["desgarrador", Vector3(182, 0.1, 0)]],
			[["verdugo", Vector3(170, 0.1, -12)], ["ejecutor", Vector3(176, GANTRY_Y + 0.1, -18)], ["calavera", Vector3(160, 10.0, 0)],
				["calavera", Vector3(150, 10.0, -20)]],
			[["verdugo", Vector3(182, 0.1, 14)], ["condenado", Vector3(140, 0.1, -22)], ["condenado", Vector3(140, 0.1, 22)],
				["desgarrador", Vector3(186, 0.1, -16)], ["ejecutor", Vector3(176, GANTRY_Y + 0.1, 18)]],
		]},
	]
	exit_area = aabb(194, 206, -2, 10, -10, 10)
	nav_areas = [aabb(-133, -39, -3, 14, -41, 41), aabb(-41, 41, -3, 14, -27, 27), aabb(39, 121, -6, 14, -46, 46),
		aabb(119, 191, -3, 14, -41, 41)]
	route = [
		{"p": Vector3(-112, 0, 0)}, {"p": Vector3(-86, 0, 0)}, {"p": Vector3(-58, 0, 0)}, {"p": Vector3(-44, 0, 0)},
		{"p": Vector3(-36, 0, -4)}, {"p": Vector3(-34, 0, -12)}, {"p": Vector3(34, 0, -12)}, {"p": Vector3(38, 0, -4)}, {"p": Vector3(46, 0, 0)},
		{"p": Vector3(62, 0, 0)}, {"p": Vector3(92, 0, 0)}, {"p": Vector3(99.0, 0, 0), "jump": 1}, {"p": Vector3(108, 0, 0)},
		{"p": Vector3(118, 0, 0)}, {"p": Vector3(130, 0, 0)}, {"p": Vector3(170, 0, 3.8)}, {"p": Vector3(182, 0, 3.8)},
		{"p": Vector3(186, 0, 0), "wait": 3.0}, {"p": Vector3(200, 0, 0)},
	]
	alt_routes = [
		{"name": "ruta alta: pasarelas de hornos y prensas hasta el mirador del abismo", "start": Vector3(-116, 8.1, -12), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-110, 0, -12)}, {"p": Vector3(-42, 0, -12)}, {"p": Vector3(40, 0, -12)}, {"p": Vector3(64, 0, -29.6)},
			{"p": Vector3(74, 0, -31)}], "min_y": 4.0},
		{"name": "suelo de colada (escalera, moldes y rampa)", "start": Vector3(-80, 0.1, 10), "yaw": PI, "points": [
			{"p": Vector3(-80, 0, 14.5)}, {"p": Vector3(-80, 0, 21.5)}, {"p": Vector3(-90, 0, 22)}, {"p": Vector3(-90, 0, 28)},
			{"p": Vector3(-58, 0, 28)}, {"p": Vector3(-42, 0, 28)}]},
		{"name": "pasarela inclinada del muelle al suelo de colada", "start": Vector3(-114, 8.1, 8), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-110, 0, 12)}, {"p": Vector3(-92.5, 0, 27.6)}, {"p": Vector3(-86, 0, 28)}], "min_y": 3.5},
		{"name": "mirador norte del abismo (pasarela inclinada)", "start": Vector3(74, 0.1, -8), "yaw": 0.0, "points": [
			{"p": Vector3(74, 0, -16)}, {"p": Vector3(74, 0, -27)}, {"p": Vector3(70, 0, -31)}], "min_y": 4.0},
		{"name": "plataformas colgantes del abismo", "start": Vector3(70, 0.1, 10), "yaw": PI, "points": [
			{"p": Vector3(70, 0, 14.8), "jump": 1}, {"p": Vector3(70, 0, 23.5), "land": true}, {"p": Vector3(72, 0, 25.5), "jump": 1},
			{"p": Vector3(80, 0, 32), "land": true}, {"p": Vector3(82.5, 0, 31.6), "jump": 1}, {"p": Vector3(92, 0, 30), "land": true},
			{"p": Vector3(94.5, 0, 29.0), "jump": 1}, {"p": Vector3(106, 0, 22), "land": true}, {"p": Vector3(108.5, 0, 21.0), "jump": 1},
			{"p": Vector3(117, 0, 18), "land": true}]},
		{"name": "plataforma lateral del crisol", "start": Vector3(146, 0.1, 14), "yaw": PI, "points": [
			{"p": Vector3(146, 0, 20)}, {"p": Vector3(146, 0, 28)}, {"p": Vector3(166, 0, 31)}], "min_y": 2.5},
		{"name": "pasarela elevada del crisol", "start": Vector3(176, 0.1, 37.5), "yaw": 0.0, "points": [
			{"p": Vector3(176, 0, 33)}, {"p": Vector3(176, 0, 24)}, {"p": Vector3(176, 0, -16)}], "min_y": 6.0},
	]
	wallrun_checks = [
		{"name": "muro térmico de la sala de hornos", "p": Vector3(-84, 0.1, -2.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "pared norte de la línea de prensas", "p": Vector3(-24, 0.1, -21.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "panel colgante sobre el abismo", "p": Vector3(85, 0.1, -10.5), "dir": Vector3(1, 0, 0.35)},
		{"name": "muro en ángulo del crisol", "p": Vector3(134, 0.1, -10.5), "dir": Vector3(1, 0, 0)},
	]
