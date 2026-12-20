class_name LevelDespertar
extends LevelProps
## NIVEL 1 · DESPERTAR — complejo industrial infernal abandonado.
##
## Recorrido de oeste a este (unos 270 × 150 m):
##   A  Sala de calderas (inicio): cuatro calderas, pasarela alta, muro este reventado.
##   B  Galería de turbinas: turbinas a los lados, paredes largas para correr, conducto
##      caído que obliga a deslizarse o a hacer doble salto. Primer combate.
##   C  Nave central: foso de metal fundido con puente, pasarelas a 6 m en todo el
##      perímetro, losa derrumbada que sirve de rampa, pilares y muros blindados para
##      correr. Gran combate en tres tandas.
##   D  Salas laterales: al norte la sala de ventilación (entreplanta a 6 m, ruta alta)
##      y al sur el almacén derrumbado (ruta baja, cascotes y charcos incandescentes).
##   E  Patio de la compuerta: canal de lava con puentes, plataformas altas, depósitos,
##      muros blindados y la gran compuerta. Combate final; la compuerta se abre al
##      terminarlo.

const FLOOR_Y := 0.0


func build() -> void:
	level_id = "nivel1"
	title = "NIVEL 1 · DESPERTAR"
	subtitle = "Complejo industrial infernal abandonado"
	player_start = Vector3(-124, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -12.0
	default_palette()
	M["wall2"] = Mats.surface(0, Color(0.31, 0.28, 0.25), Color(0.34, 0.15, 0.07), Vector2(1.2, 3.0), 0.5, 0.6, 0.2, 0.6)
	setup_environment(Color(0.05, 0.01, 0.01), Color(0.36, 0.08, 0.03), Color(0.04, 0.02, 0.02),
		Color(0.44, 0.49, 0.6), 0.6, Color(0.06, 0.045, 0.05), 0.012, Color(1.0, 0.62, 0.5), 0.35, Vector3(-58, 25, 0))
	_zone_a()
	_zone_b()
	_zone_c()
	_zone_d_north()
	_zone_d_south()
	_zone_e()
	_gameplay()


# ------------------------------------------------------------------ A · sala de calderas

func _zone_a() -> void:
	floor_slab(-132, -90, -22, 22, FLOOR_Y, 1.0, "floor")
	room(-132, -90, -22, 22, 16.0, 1.0, {"e": [[22.0, 12.0, 9.0]]}, {"lamps": true, "windows": true, "window_mat": "window"})
	roof(-132, -90, -22, 22, 16.5, true, 0.25, 11)
	for p: Vector3 in [Vector3(-119, 0, -14), Vector3(-104, 0, -14), Vector3(-119, 0, 14), Vector3(-104, 0, 14)]:
		boiler(p, 3.0, 10.0, "paint")
		pipe([p + Vector3(0, 11.5, 0), p + Vector3(0, 13.5, 0), Vector3(p.x, 13.5, 21.0 * signf(p.z))], 0.35, "steel", 1)
		pipe([p + Vector3(2.4, 1.2, 0), p + Vector3(5.0, 1.2, 0), p + Vector3(5.0, 0.4, 0)], 0.22, "paint2", 1)
		glow_light(p + Vector3(0, 4.0, -3.5 * signf(p.z)), Color(1.0, 0.4, 0.12), 9.0, 0.9)
	# pasarela norte a 5 m con escalera, y haz de tuberías sobre la sala
	catwalk(Vector3(-128, 5.0, -19.0), Vector3(-94, 5.0, -19.0), 2.6, {"rails": 3, "supports": "posts", "floor_y": 0.0, "skip_end": 3.9})
	stairs(Vector3(-96.5, 0, -10.4), 5.0, 2.4, 0.0)
	pipe_bundle(Vector3(-131, 11.0, 21.0), Vector3(-91, 11.0, 21.0), 3, 0.2, 0.55, Vector3.DOWN)
	duct(Vector3(-130, 13.6, 0), Vector3(-92, 13.6, 0), 1.6, 1.1)
	# panel de control y cables en el arranque
	_control_desk(Vector3(-128.2, 0, 0), 90.0)
	cable(Vector3(-131, 9.0, -8), Vector3(-119, 8.5, -11), 1.5)
	cable(Vector3(-131, 9.0, 8), Vector3(-119, 8.5, 11), 1.8)
	sparks(Vector3(-119, 8.0, -11))
	smoke(Vector3(-111, 1.0, -3.5), 2.5, 6, Color(0.14, 0.1, 0.1, 0.35), 0.6)
	# muro este reventado: cascotes en el hueco y vigas caídas
	rubble(Vector3(-92, 0, 8.5), 2.8, 12, 1, "concrete")
	rubble(Vector3(-92, 0, -8.5), 2.6, 10, 2, "concrete")
	fallen_beam(Vector3(-96, 0.4, 7.5), Vector3(-90, 4.5, 4.0), 0.7)
	sign_panel(Vector3(-90.6, 10.6, 0), Vector2(4.0, 1.0), -90.0, Color(1.0, 0.2, 0.1))
	barrel(Vector3(-126, 0, -8))
	barrel(Vector3(-125.2, 0, -8.6), Color(0.2, 0.25, 0.3))
	barrel(Vector3(-126, 0, 9), Color(0.55, 0.45, 0.1))
	container(Vector3(-111, 0, -6.5), 90.0, Color(0.28, 0.3, 0.33))


func _control_desk(p: Vector3, yaw: float) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	add(Kit.bbox(Vector3(4.0, 1.0, 1.2), 0.05), Transform3D(basis, p + Vector3(0, 0.5, 0)), M["trim"], 1)
	add(Kit.bbox(Vector3(4.0, 0.7, 0.2), 0.03), Transform3D(basis * Basis(Vector3.RIGHT, -0.5), p + Vector3(0, 1.25, -0.4)), M["dark"], 1)
	add(Kit.quad(3.6, 0.5), Transform3D(basis * Basis(Vector3.RIGHT, -0.5), p + Vector3(0, 1.3, -0.29)), Mats.screen(Color(1.0, 0.3, 0.1), 3.0), 1)
	col(Transform3D(basis, p + Vector3(0, 0.5, 0)), Vector3(4.0, 1.0, 1.2))


# ------------------------------------------------------------------ B · galería de turbinas

func _zone_b() -> void:
	floor_slab(-90, -30, -14, 14, FLOOR_Y, 1.0, "floor")
	# paredes largas para correr a los lados
	room(-90, -30, -14, 14, 12.0, 1.0, {}, {"n": {"wallrun": true, "lamps": true}, "s": {"wallrun": true, "lamps": true}}, ["w", "e"])
	roof(-90, -30, -14, 14, 12.5, true, 0.3, 21)
	# turbinas en el eje central: dos carriles junto a las paredes de carrera
	for x: float in [-80.0, -62.0]:
		turbine(Vector3(x, 0, 0), 1.7, 11.0, -90.0)
	# conducto caído atravesado: deslizarse por debajo o doble salto por encima.
	# Se partió junto a la pared sur: queda un paso de 4 m para rodearlo.
	duct(Vector3(-48, 1.6, -13.4), Vector3(-48, 1.6, 8.6), 1.4, 1.1, "paint", true)
	for z: float in [-12.8, -4.0, 4.0, 8.0]:
		add(Kit.bbox(Vector3(0.3, 1.05, 0.3), 0.0), Kit.at(Vector3(-48, 0.52, z)), M["trim"], 1)
	floor_stripe(Vector3(-50.5, 0, -2.4), Vector2(1.0, 22.0))
	floor_stripe(Vector3(-45.5, 0, -2.4), Vector2(1.0, 22.0))
	rubble(Vector3(-46.8, 0, 12.4), 0.8, 5, 4, "steel", false)
	sparks(Vector3(-48, 2.0, 8.9))
	# techo técnico
	duct(Vector3(-89, 10.2, -6), Vector3(-31, 10.2, -6), 1.4, 0.9)
	pipe_bundle(Vector3(-89, 9.0, 12.6), Vector3(-31, 9.0, 12.6), 3, 0.18, 0.5, Vector3.DOWN, ["paint2", "steel", "paint"])
	pipe_bundle(Vector3(-89, 9.0, -12.6), Vector3(-31, 9.0, -12.6), 2, 0.25, 0.65, Vector3.DOWN, ["steel", "paint"])
	for x: float in [-84.0, -70.0, -56.0, -42.0]:
		lamp(Vector3(x, 9.6, 6.0), Color(1.0, 0.6, 0.25))
		lamp(Vector3(x + 7.0, 9.6, -6.0), Color(1.0, 0.6, 0.25))
	containers_b()
	rubble(Vector3(-71, 0, 0), 1.6, 6, 3, "concrete", false)
	smoke(Vector3(-62, 5.0, 0), 1.0, 5, Color(0.18, 0.15, 0.14, 0.35), 1.0)


func containers_b() -> void:
	container(Vector3(-36, 0, 9.0), 0.0, Color(0.42, 0.11, 0.07))
	container(Vector3(-38, 0, -5.0), 15.0, Color(0.15, 0.22, 0.26))
	barrel(Vector3(-33, 0, -11))
	barrel(Vector3(-32.3, 0, -10.4))


# ------------------------------------------------------------------ C · nave central

func _zone_c() -> void:
	# suelo alrededor del foso
	floor_slab(-30, 60, -45, -12, FLOOR_Y, 1.0, "floor")
	floor_slab(-30, 60, 12, 45, FLOOR_Y, 1.0, "floor")
	floor_slab(-30, 0, -12, 12, FLOOR_Y, 1.0, "floor")
	floor_slab(30, 60, -12, 12, FLOOR_Y, 1.0, "floor")
	# foso de metal fundido con su vaso de ladrillo
	floor_slab(0, 30, -12, 12, -3.0, 1.0, "brick_hot")
	for s: float in [-1.0, 1.0]:
		box(Vector3(30, 3.0, 0.8), Kit.at(Vector3(15, -1.5, s * 12.4)), M["brick_hot"], 0, 0.05)
		box(Vector3(0.8, 3.0, 24), Kit.at(Vector3(15 + s * 15.4, -1.5, 0)), M["brick_hot"], 0, 0.05)
	lava_pool(0, 30, -12, 12, -0.9, true)
	# puente central con pilas dentro del foso
	catwalk(Vector3(-1, 0.0, 0), Vector3(31, 0.0, 0), 4.0, {"rails": 3, "supports": "posts", "floor_y": -1.0})
	# muros de la nave (24 m): puertas a B (oeste), salas laterales (norte/sur) y patio (este)
	room(-30, 60, -45, 45, 24.0, 1.2,
		{"w": [[45.0, 14.0, 9.0]], "n": [[46.0, 12.0, 9.0], [62.0, 6.0, 4.5, 6.0]], "s": [[46.0, 12.0, 9.0]], "e": [[45.0, 16.0, 10.0]]},
		{"windows": true, "window_mat": "window", "pitch": 7.5})
	roof(-30, 60, -45, 45, 24.5, true, 0.35, 31)
	# pasarelas perimetrales a 6 m (con huecos en la barandilla donde llegan escaleras y rampa;
	# la puerta alta del muro norte da a la sala de ventilación)
	catwalk(Vector3(-26, 6.0, -42.2), Vector3(55.7, 6.0, -42.2), 3.0, {"rails": 2, "supports": "posts", "floor_y": 0.0, "skip_start": 3.0, "gaps": [[31.0, 37.0]]})
	catwalk(Vector3(-26, 6.0, 42.2), Vector3(55.7, 6.0, 42.2), 3.0, {"rails": 1, "supports": "posts", "floor_y": 0.0, "skip_end": 5.5})
	catwalk(Vector3(57.2, 6.0, -43.7), Vector3(57.2, 6.0, -9.5), 3.0, {"rails": 2, "supports": "posts", "floor_y": 0.0, "skip_start": 3.2})
	catwalk(Vector3(57.2, 6.0, 9.5), Vector3(57.2, 6.0, 43.7), 3.0, {"rails": 2, "supports": "posts", "floor_y": 0.0, "skip_end": 3.2})
	catwalk(Vector3(32.0, 6.0, -42.0), Vector3(32.0, 6.0, -46.5), 4.0, {"rails": 0})
	stairs(Vector3(-24.5, 0, -32.3), 6.0, 2.6, 0.0)
	stairs(Vector3(52.0, 0, 32.3), 6.0, 2.6, 180.0)
	# losa derrumbada: rampa natural hasta la pasarela norte
	ramp(Vector3(8.0, 0, -32.7), 5.0, 6.0, 16.0, 0.0, "concrete")
	rubble(Vector3(8.0, 0, -24.0), 3.0, 10, 4, "concrete", false)
	ibeam(Vector3(5.5, 0.3, -26), Vector3(6.0, 6.2, -40.5), 0.5, 0.3, "steel", 1)
	# pilares para correr y muros blindados junto al foso
	for x: float in [-14.0, 44.0]:
		for z: float in [-26.0, 26.0]:
			column(Vector3(x, 0, z), 23.0, 1.4, "trim", true)
	for z: float in [-19.0, 19.0]:
		wall(Vector2(2, z), Vector2(28, z), 0, 6.5, 1.0, {"wallrun": true, "side": 0, "mat": "wall2", "occlude": false, "pitch": 6.5})
	# maquinaria en las esquinas
	turbine(Vector3(-18, 0, 36), 2.6, 14.0, 90.0, "paint")
	turbine(Vector3(46, 0, -35), 2.6, 14.0, -90.0, "paint2")
	boiler(Vector3(-13, 0, -37), 3.5, 12.0, "paint2")
	boiler(Vector3(43, 0, 36), 3.5, 12.0, "paint")
	# cobertura
	container(Vector3(-6, 0, -30), 0.0, Color(0.42, 0.12, 0.07))
	container(Vector3(36, 0, 28), 90.0, Color(0.16, 0.24, 0.28), 2)
	container(Vector3(40, 0, -22), 35.0, Color(0.3, 0.3, 0.32))
	container(Vector3(-8, 0, 22), 80.0, Color(0.45, 0.3, 0.08))
	for p: Vector3 in [Vector3(20, 0, 30), Vector3(21, 0, 31), Vector3(-20, 0, -14), Vector3(50, 0, 15)]:
		barrel(p)
	# techo: tuberías gruesas, conductos, cadenas y lámparas
	pipe([Vector3(-29, 19, -30), Vector3(59, 19, -30)], 0.6, "paint", 1)
	pipe([Vector3(-29, 18, 30), Vector3(59, 18, 30)], 0.5, "steel", 1)
	pipe([Vector3(15, 21.5, -44), Vector3(15, 21.5, 44)], 0.7, "paint2", 1)
	duct(Vector3(-29, 20.5, 0), Vector3(59, 20.5, 0), 2.0, 1.4)
	for x: float in [-10.0, 15.0, 40.0]:
		for z: float in [-20.0, 20.0]:
			lamp(Vector3(x, 14.0, z), Color(1.0, 0.55, 0.2), true, Basis(), 16.0)
	chain_line(Vector3(10, 4.0, -6), Vector3(10, 22.0, -6))
	chain_line(Vector3(20, 6.0, 6), Vector3(20, 22.0, 6))
	sparks(Vector3(15, 19.5, 0))
	fire(Vector3(-24, 0.2, 12.0), 1.1)
	smoke(Vector3(15, 2.0, 0), 6.0, 10, Color(0.2, 0.08, 0.05, 0.35), 1.6)
	sign_panel(Vector3(59.2, 11.0, 0), Vector2(5.0, 1.2), -90.0, Color(1.0, 0.3, 0.1))


# ------------------------------------------------------------------ D · salas laterales

func _zone_d_north() -> void:
	floor_slab(-2, 52, -76, -45, FLOOR_Y, 1.0, "floor")
	room(-2, 52, -76, -45, 14.0, 1.0, {"e": [[8.5, 12.0, 9.0], [23.5, 5.0, 4.5, 6.0]]}, {"lamps": true}, ["s"])
	roof(-2, 52, -76, -45, 14.5, false, 0.3, 41)
	# entreplanta a 6 m (ruta alta): conecta la puerta alta de la nave con el pasillo norte
	platform(Vector3(40, 3.0, -52.5), Vector3(22, 6.0, 13.0), "wall2", "hazard")
	stairs(Vector3(44.0, 0, -67.4), 6.0, 2.6, 180.0)
	# ventiladores gigantes y conductos
	fan(Vector3(10, 7.0, -75.3), 3.2, 0.0)
	fan(Vector3(24, 7.0, -75.3), 3.2, 0.0)
	for x: float in [10.0, 24.0]:
		duct(Vector3(x, 7.0, -73.5), Vector3(x, 7.0, -64.0), 3.4, 3.4)
		duct(Vector3(x, 7.0, -64.0), Vector3(x, 12.8, -64.0), 3.4, 3.4)
	duct(Vector3(-1, 11.5, -58), Vector3(51, 11.5, -58), 2.2, 1.4)
	for p: Vector3 in [Vector3(4, 0, -55), Vector3(18, 0, -68), Vector3(34, 6, -57)]:
		barrel(p)
	container(Vector3(6, 0, -66), 90.0, Color(0.2, 0.24, 0.27))
	rubble(Vector3(17, 0, -52), 2.0, 8, 5, "concrete", false)
	smoke(Vector3(17, 1.0, -64), 2.0, 6, Color(0.2, 0.2, 0.22, 0.3), 2.0)
	# pasillo norte: tramo este a ras de suelo y pasarela alta hasta el patio
	floor_slab(52, 76, -76, -45, FLOOR_Y, 1.0, "floor")
	floor_slab(61, 76, -45, -35, FLOOR_Y, 1.0, "floor")
	wall(Vector2(52, -76.5), Vector2(77, -76.5), 0, 14, 1.0, {"side": 1})
	wall(Vector2(76.5, -76.5), Vector2(76.5, -35), 0, 14, 1.0, {"side": 1, "wallrun": true})
	wall(Vector2(61.1, -45), Vector2(61.1, -35), 0, 14, 1.0, {"side": -1})
	roof(52, 76.5, -76.5, -45, 14.5, true, 0.4, 42)
	catwalk(Vector3(50.5, 6.0, -52.5), Vector3(70.5, 6.0, -52.5), 3.0, {"rails": 3, "supports": "posts", "floor_y": 0.0, "skip_start": 1.5, "skip_end": 3.0})
	catwalk(Vector3(69, 6.0, -54), Vector3(69, 6.0, -33.5), 3.0, {"rails": 3, "supports": "posts", "floor_y": 0.0, "skip_start": 3.0, "skip_end": 1.0})
	for x: float in [58.0, 70.0]:
		lamp(Vector3(x, 11.0, -68), Color(1.0, 0.25, 0.1))
	lamp(Vector3(69, 11.0, -40), Color(1.0, 0.25, 0.1))
	pipe_bundle(Vector3(75.8, 3.0, -75), Vector3(75.8, 3.0, -36), 2, 0.2, 0.6, Vector3.UP)


func _zone_d_south() -> void:
	floor_slab(-2, 52, 45, 76, FLOOR_Y, 1.0, "floor")
	room(-2, 52, 45, 76, 14.0, 1.0, {"e": [[23.5, 12.0, 9.0]]}, {"lamps": true, "lamp_color": Color(1.0, 0.3, 0.1)}, ["n"])
	roof(-2, 52, 45, 76, 14.5, false, 0.55, 51)
	# techo derrumbado: losas inclinadas que hacen de rampas y montones de cascotes
	ramp(Vector3(12, 0, 62), 7.0, 3.0, 9.0, 90.0, "concrete")
	platform(Vector3(4.5, 1.5, 62), Vector3(6.0, 3.0, 8.0), "concrete", "trim")
	ramp(Vector3(34, 0, 56), 6.0, 2.2, 8.0, 180.0, "concrete")
	platform(Vector3(34, 1.1, 63), Vector3(8.0, 2.2, 6.0), "concrete", "trim")
	for p: Vector3 in [Vector3(20, 0, 70), Vector3(40, 0, 68), Vector3(28, 0, 52), Vector3(8, 0, 50)]:
		rubble(p, 2.8, 12, int(p.x), "concrete")
	fallen_beam(Vector3(22, 0.4, 58), Vector3(30, 5.5, 66), 0.8)
	fallen_beam(Vector3(44, 0.4, 50), Vector3(48, 7.0, 58), 0.8)
	truss(Vector3(14, 0.2, 74), Vector3(26, 6.0, 66), 1.6, "steel", 1)
	# charcos incandescentes
	lava_pool(14, 22, 48, 56, -0.35, true)
	lava_pool(38, 46, 62, 71, -0.35, true)
	fire(Vector3(30, 0.2, 72), 1.4)
	fire(Vector3(6, 3.1, 64), 0.9)
	sparks(Vector3(26, 13.0, 60))
	smoke(Vector3(25, 2.0, 60), 6.0, 9, Color(0.15, 0.1, 0.09, 0.4), 1.2)
	container(Vector3(44, 0, 50), 70.0, Color(0.4, 0.13, 0.07))
	# pasillo sur hasta el patio
	floor_slab(52, 76, 45, 76, FLOOR_Y, 1.0, "floor")
	floor_slab(61, 76, 35, 45, FLOOR_Y, 1.0, "floor")
	wall(Vector2(52, 76.5), Vector2(77, 76.5), 0, 14, 1.0, {"side": -1})
	wall(Vector2(76.5, 35), Vector2(76.5, 76.5), 0, 14, 1.0, {"side": 1, "wallrun": true})
	wall(Vector2(61.1, 35), Vector2(61.1, 45), 0, 14, 1.0, {"side": 1})
	roof(52, 76.5, 45, 76.5, 14.5, true, 0.5, 52)
	lamp(Vector3(64, 11.0, 68), Color(1.0, 0.25, 0.1))
	lamp(Vector3(69, 11.0, 47), Color(1.0, 0.25, 0.1))
	rubble(Vector3(69, 0, 52), 2.0, 8, 9, "concrete", false)


# ------------------------------------------------------------------ E · patio de la compuerta

func _zone_e() -> void:
	floor_slab(60, 88, -35, 35, FLOOR_Y, 1.0, "concrete")
	floor_slab(92, 132, -35, 35, FLOOR_Y, 1.0, "concrete")
	# canal de lava atravesado (4 m: se salta) con tres puentes
	floor_slab(88, 92, -35, 35, -2.4, 1.0, "brick_hot")
	lava_pool(88, 92, -35, 35, -0.8, true)
	for z: float in [-24.0, 0.0, 24.0]:
		catwalk(Vector3(86.5, 0.0, z), Vector3(93.5, 0.0, z), 6.0 if z == 0.0 else 3.0, {"rails": 3})
	# muros del patio (sin techo: cielo infernal). Entradas: nave (oeste), pasillos (norte/sur)
	room(60, 132, -35, 35, 18.0, 1.2,
		{"w": [[35.0, 16.0, 10.0]], "n": [[9.0, 14.0, 10.0]], "s": [[9.0, 14.0, 10.0]], "e": [[35.0, 20.0, 16.0, 0.0, "noframe"]]},
		{"windows": true, "window_mat": "window_warm", "pitch": 8.0, "lamps": true, "lamp_color": Color(1.0, 0.2, 0.08)}, ["w"])
	# plataformas altas (a 6 m) donde llegan las pasarelas de los pasillos
	platform(Vector3(71, 3.0, -29.0), Vector3(10.0, 6.0, 10.0), "wall2", "hazard")
	platform(Vector3(71, 3.0, 29.0), Vector3(10.0, 6.0, 10.0), "wall2", "hazard")
	stairs(Vector3(84.4, 0, -28.0), 6.0, 2.4, 90.0)
	stairs(Vector3(84.4, 0, 28.0), 6.0, 2.4, 90.0)
	# muros blindados para correr hacia la compuerta y depósitos de refrigeración
	for z: float in [-13.0, 13.0]:
		wall(Vector2(96, z), Vector2(124, z), 0, 7.0, 1.0, {"wallrun": true, "side": 0, "mat": "wall2", "occlude": false, "pitch": 7.0})
	boiler(Vector3(110, 0, -26), 4.0, 14.0, "paint2")
	boiler(Vector3(110, 0, 26), 4.0, 14.0, "paint2")
	pipe([Vector3(110, 14.5, -26), Vector3(110, 16.5, -26), Vector3(131, 16.5, -26)], 0.5, "steel", 1)
	pipe([Vector3(110, 14.5, 26), Vector3(110, 16.5, 26), Vector3(131, 16.5, 26)], 0.5, "steel", 1)
	# estrado central con rampas
	platform(Vector3(104, 0.6, 0), Vector3(10.0, 1.2, 10.0), "floor", "hazard")
	ramp(Vector3(96.0, 0, 0), 6.0, 1.2, 6.0, -90.0, "floor")
	ramp(Vector3(112.0, 0, 0), 6.0, 1.2, 6.0, 90.0, "floor")
	container(Vector3(84, 0, -12), 0.0, Color(0.42, 0.12, 0.07))
	container(Vector3(84, 0, 14), 0.0, Color(0.2, 0.24, 0.27))
	container(Vector3(120, 0, -30), 90.0, Color(0.3, 0.3, 0.32), 2)
	barrier(Vector3(68, 0, -6), 90.0)
	barrier(Vector3(68, 0, 6), 90.0)
	# grúa estática y cadenas, fuego en bidones
	truss(Vector3(62, 15.0, 0), Vector3(130, 15.0, 0), 2.0, "paint", 0)
	chain_line(Vector3(100, 6.0, 0), Vector3(100, 15.0, 0))
	for p: Vector3 in [Vector3(80, 0, -2), Vector3(122, 0, 8), Vector3(98, 1.2, -4)]:
		barrel(p, Color(0.3, 0.12, 0.06))
		fire(p + Vector3(0, 1.0, 0), 0.6, 8)
	# la gran compuerta y la salida
	gate(Vector3(132.6, 0, 0), 16.0, 13.0, 90.0)
	floor_slab(132, 150, -10, 10, FLOOR_Y, 1.0, "floor")
	wall(Vector2(133, -10.5), Vector2(150, -10.5), 0, 15, 1.0, {"side": 1})
	wall(Vector2(133, 10.5), Vector2(150, 10.5), 0, 15, 1.0, {"side": -1})
	wall(Vector2(150, -10.5), Vector2(150, 10.5), 0, 15, 1.0, {"side": 1})
	roof(133, 150, -10.5, 10.5, 15.5, true, 0.0, 61)
	glow_light(Vector3(142, 4.0, 0), Color(1.0, 0.1, 0.05), 14.0, 2.0)
	embers(Vector3(142, 0.5, 0), Vector3(6, 0.2, 8), 16, Color(1.0, 0.25, 0.05))
	for s: float in [-1.0, 1.0]:
		smoke(Vector3(118, 0.5, s * 33.0), 2.0, 6, Color(0.2, 0.08, 0.05, 0.4), 1.5)


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	checkpoints = [
		{"area": aabb(-30, -20, -2, 10, -14, 14), "pos": Vector3(-28, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(60, 70, -2, 10, -35, 35), "pos": Vector3(62, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(62, 76, -2, 10, -60, -35), "pos": Vector3(69, 0.1, -40), "yaw": PI},
		{"area": aabb(62, 76, -2, 10, 35, 60), "pos": Vector3(69, 0.1, 40), "yaw": 0.0},
	]
	encounters = [
		{"name": "Galería de turbinas: ¡te han oído!", "trigger": aabb(-86, -60, -2, 12, -14, 14), "overlap": 1, "waves": [
			[["condenado", Vector3(-50, 0.1, -7)], ["condenado", Vector3(-44, 0.1, 5)], ["condenado", Vector3(-42, 0.1, -2)]],
			[["desgarrador", Vector3(-32, 0.1, 4)], ["desgarrador", Vector3(-32, 0.1, -10)]],
		]},
		{"name": "Nave central: elimina a todos", "trigger": aabb(-27, -15, -2, 12, -16, 16), "overlap": 1, "waves": [
			[["condenado", Vector3(6, 0.1, -25)], ["condenado", Vector3(26, 0.1, -25)], ["condenado", Vector3(6, 0.1, 25)],
				["condenado", Vector3(26, 0.1, 25)], ["desgarrador", Vector3(40, 0.1, -8)], ["desgarrador", Vector3(40, 0.1, 8)]],
			[["calavera", Vector3(15, 6.0, -22)], ["calavera", Vector3(15, 6.0, 22)], ["condenado", Vector3(20, 6.1, -42.2)], ["condenado", Vector3(20, 6.1, 42.2)]],
			[["verdugo", Vector3(46, 0.1, 0)], ["ejecutor", Vector3(50, 6.1, -42.2)], ["ejecutor", Vector3(50, 6.1, 42.2)]],
		]},
		{"name": "Almacén derrumbado", "trigger": aabb(-2, 30, -2, 12, 47, 76), "overlap": 0, "waves": [
			[["desgarrador", Vector3(40, 0.1, 56)], ["condenado", Vector3(30, 0.1, 70)], ["condenado", Vector3(6, 3.1, 62)]],
		]},
		{"name": "Sala de ventilación", "trigger": aabb(-2, 30, -2, 12, -76, -47), "overlap": 0, "waves": [
			[["condenado", Vector3(40, 6.1, -54)], ["ejecutor", Vector3(46, 6.1, -50)], ["desgarrador", Vector3(20, 0.1, -55)]],
		]},
		{"name": "La compuerta: acaba con su guardia", "trigger": aabb(62, 90, -2, 12, -34, 34), "overlap": 1, "final": true, "waves": [
			[["condenado", Vector3(100, 0.1, -6)], ["condenado", Vector3(100, 0.1, 6)], ["condenado", Vector3(118, 0.1, -20)],
				["condenado", Vector3(118, 0.1, 20)], ["desgarrador", Vector3(110, 0.1, 0)], ["desgarrador", Vector3(124, 0.1, 0)]],
			[["verdugo", Vector3(122, 0.1, 0)], ["ejecutor", Vector3(104, 1.3, 0)], ["calavera", Vector3(100, 6.0, -20)], ["calavera", Vector3(100, 6.0, 20)]],
		]},
	]
	exit_area = aabb(136, 150, -2, 10, -10, 10)
	nav_areas = [aabb(-91, -29, -3, 14, -15, 15), aabb(-31, 61, -3, 14, -46, 46), aabb(-3, 53, -3, 14, -77, -44),
		aabb(-3, 53, -3, 14, 44, 77), aabb(59, 133, -3, 14, -36, 36)]
	route = [
		{"p": Vector3(-100, 0, 0)}, {"p": Vector3(-88, 0, 0)}, {"p": Vector3(-84, 0, 7)}, {"p": Vector3(-59, 0, 7)},
		{"p": Vector3(-58, 0, 7), "jump": 2}, {"p": Vector3(-44, 0, 7)}, {"p": Vector3(-33, 0, 0)}, {"p": Vector3(-20, 0, 0)},
		{"p": Vector3(-6, 0, 15)}, {"p": Vector3(34, 0, 15)}, {"p": Vector3(50, 0, 0)}, {"p": Vector3(66, 0, 0)},
		{"p": Vector3(85, 0, 0)}, {"p": Vector3(94, 0, 0)}, {"p": Vector3(96, 0, -9)}, {"p": Vector3(126, 0, -9)},
		{"p": Vector3(128, 0, 0), "wait": 3.0}, {"p": Vector3(142, 0, 0)},
	]
	alt_routes = [
		{"name": "ruta alta (pasarelas y sala de ventilación)", "start": Vector3(-24.5, 0.1, -28), "yaw": 0.0, "points": [
			{"p": Vector3(-24.5, 0, -36)}, {"p": Vector3(-24.5, 0, -42.2)}, {"p": Vector3(32, 0, -42.2)}, {"p": Vector3(32, 0, -48)},
			{"p": Vector3(40, 0, -52.5)}, {"p": Vector3(52, 0, -52.5)}, {"p": Vector3(69, 0, -52.5)}, {"p": Vector3(69, 0, -36)},
			{"p": Vector3(71, 0, -29)}], "min_y": 5.0},
		{"name": "ruta sur (almacén derrumbado)", "start": Vector3(16, 0.1, 40), "yaw": PI, "points": [
			{"p": Vector3(16, 0, 47)}, {"p": Vector3(50, 0, 47)}, {"p": Vector3(50, 0, 68.5)}, {"p": Vector3(60, 0, 68.5)},
			{"p": Vector3(62.5, 0, 62)}, {"p": Vector3(62.5, 0, 22)}, {"p": Vector3(80, 0, 10)}]},
		{"name": "ruta norte a ras de suelo (sala de ventilación)", "start": Vector3(16, 0.1, -40), "yaw": 0.0, "points": [
			{"p": Vector3(16, 0, -47)}, {"p": Vector3(22, 0, -60)}, {"p": Vector3(22, 0, -71)}, {"p": Vector3(60, 0, -71)},
			{"p": Vector3(62.5, 0, -62)}, {"p": Vector3(62.5, 0, -22)}, {"p": Vector3(80, 0, -10)}]},
		{"name": "losa derrumbada hasta la pasarela norte", "start": Vector3(8, 0.1, -22), "yaw": 0.0, "points": [
			{"p": Vector3(8, 0, -36)}, {"p": Vector3(8, 0, -42.2)}, {"p": Vector3(20, 0, -42.2)}], "min_y": 5.0},
		{"name": "escalera sureste hasta la pasarela sur", "start": Vector3(52, 0.1, 28), "yaw": PI, "points": [
			{"p": Vector3(52, 0, 36)}, {"p": Vector3(52, 0, 42.2)}, {"p": Vector3(30, 0, 42.2)}], "min_y": 5.0},
	]
	wallrun_checks = [
		{"name": "galería de turbinas, pared norte", "p": Vector3(-70, 0.1, -9), "dir": Vector3(1, 0, -0.45)},
		{"name": "galería de turbinas, pared sur", "p": Vector3(-50, 0.1, 9), "dir": Vector3(1, 0, 0.45)},
		{"name": "muro blindado junto al foso", "p": Vector3(2, 0.1, -15.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro blindado del patio", "p": Vector3(97, 0.1, -9), "dir": Vector3(1, 0, -0.45)},
		{"name": "pasillo norte, pared este", "p": Vector3(72, 0.1, -66), "dir": Vector3(0.45, 0, 1)},
	]
