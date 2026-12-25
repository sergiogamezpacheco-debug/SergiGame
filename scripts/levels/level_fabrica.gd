class_name LevelFabrica
extends LevelAztec
## NIVEL 3 · LA FÁBRICA DE GUERRA. Bajo las ruinas aztecas, los invasores han convertido un
## complejo subterráneo en una fábrica militar infernal. De oeste a este:
##   A. El descenso: galería azteca tallada que baja a la fábrica, invadida de tuberías.
##   B. La línea de ensamblaje: cadenas con cuerpos de Condenados a medio montar (el ejército
##      de máquinas), prensas, grúa y cintas.
##   C. La fundición: suelo de lava, pasarela fija junto al muro norte y, como atajo, islotes
##      unidos por plataformas móviles.
##   D. Los hornos: hornos gigantes, canal de metal fundido, calderas y prensas.
##   E. El Proyecto Grandullón: en una cuna de montaje, el Grandullón a tamaño gigante,
##      todavía sin vida, y la puerta de salida.

const H_B := 22.0

## Donde el Grandullón tiene los pies cuando está sentado (mira a la entrada, a -X), y los
## metros que se aparta al levantarse.
const THRONE := Vector3(171.2, 0, 20)
const THRONE_OUT := Vector3(-2.8, 0, 0)

## Solo la nave de montaje, como zona de pruebas del jefe Grandullón.
var arena_only := false
## NIVEL 10 · la misma nave, con una galería de entrada: el final de la campaña (con arena_only).
var final_level := false


func build() -> void:
	level_id = "nivel3"
	title = "NIVEL 3 · LA FÁBRICA DE GUERRA"
	subtitle = "Bajo las ruinas, los demonios fabrican un ejército de máquinas"
	player_start = Vector3(-165, 8.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -15.0
	aztec_palette()
	setup_environment(Color(0.01, 0.005, 0.005), Color(0.14, 0.035, 0.02), Color(0.01, 0.01, 0.01),
		Color(0.45, 0.4, 0.38), 0.75, Color(0.07, 0.03, 0.02), 0.011, Color(0.7, 0.45, 0.3), 0.25, Vector3(-60, -40, 0))
	if arena_only:
		_arena()
		return
	_zone_descenso()
	_zone_ensamblaje()
	_zone_fundicion()
	_zone_hornos()
	_zone_grandullon()
	_gameplay()


## Zona de pruebas: la misma nave, con la cuna vacía y unas coberturas contra el barrido.
func _arena() -> void:
	level_id = "grandullon_arena"
	title = "ZONA DE PRUEBAS · GRANDULLÓN"
	subtitle = "La nave de montaje de la fábrica de guerra"
	player_start = Vector3(116, 0.1, 10)
	if final_level:
		level_id = "nivel10"
		title = "NIVEL 10 · EL TRONO DEL GRANDULLÓN"
		subtitle = "La máquina de guerra espera en la nave de montaje"
		player_start = Vector3(74, 0.1, 10)
		_entrance()
	_zone_grandullon()
	for p: Vector3 in [Vector3(130, 0, 24), Vector3(130, 0, -1), Vector3(156, 0, 27), Vector3(158, 0, 0)]:
		add(Kit.bbox(Vector3(4.5, 2.6, 1.8), 0.08), Kit.at(p + Vector3(0, 1.3, 0), 90.0), M["trim"], 0)
		add(Kit.bbox(Vector3(4.6, 0.25, 1.9), 0.0), Kit.at(p + Vector3(0, 2.45, 0), 90.0), M["hazard"], 1)
		col_box(p + Vector3(0, 1.3, 0), Vector3(1.8, 2.6, 4.5))
	_throne(THRONE)
	Grandullon.intro_seen_here = false
	Grandullon.stage = {"seat": THRONE, "stand": THRONE + THRONE_OUT + Vector3(0, 0.02, 0), "yaw": PI / 2.0, "room": aabb(140, 176, -2, 30, -40, 40)}      # a unos 30 m del trono: desde la puerta casi no se le vería
	encounters = [
		{"name": "EL GRANDULLÓN", "trigger": aabb(78 if final_level else 110, 176, -2, 12, -40, 40), "overlap": 0, "final": true, "boss": true, "quiet": true,
			"waves": [[["grandullon", THRONE + THRONE_OUT]]]},
	]
	exit_area = aabb(177, 190, -2, 10, -7, 7)
	nav_areas = [aabb(66 if final_level else 110, 190, -6, 30, -40, 40)]
	if final_level:
		checkpoints = [{"area": aabb(112, 120, -2, 10, 3, 17), "pos": Vector3(115, 0.1, 10), "yaw": -PI / 2.0}]
		route = [{"p": Vector3(90, 0, 10)}, {"p": Vector3(116, 0, 10)}, {"p": Vector3(145, 0, 12)}, {"p": Vector3(168, 0, 2), "wait": 3.0}, {"p": Vector3(184, 0, 0)}]
		alt_routes = [{"name": "pasarela sobre la nave", "start": Vector3(122, 0.1, -24), "yaw": PI, "points": [
			{"p": Vector3(122, 0, -21)}, {"p": Vector3(122, 0, -8)}, {"p": Vector3(150, 0, -8)}], "min_y": 7.5}]
		wallrun_checks = []


## Galería que lleva a la nave. La puerta deja ver el trono del fondo desde lejos.
func _entrance() -> void:
	floor_slab(66, 110, 3, 17, 0.0, 1.0, "floor")
	room(66, 110, 3, 17, 11.0, 1.0, {}, _room_opts(), ["e"])
	roof(66, 110, 3, 17, 11.5, true, 0.0, 85)
	for s: float in [-1.0, 1.0]:
		pipe([Vector3(67, 9.0, 10 + s * 6.2), Vector3(109, 9.0, 10 + s * 6.2)], 0.4, "paint", 1)
		pipe([Vector3(67, 1.0, 10 + s * 6.3), Vector3(109, 1.0, 10 + s * 6.3)], 0.25, "steel", 1)
		for x: float in [78.0, 90.0, 102.0]:
			ibeam(Vector3(x, 0, 10 + s * 6.4), Vector3(x, 10.8, 10 + s * 6.4), 0.5, 0.4, "trim", 1)
		# cuerpos sin terminar, a los lados
		for x: float in [84.0, 96.0]:
			machine_display("condenado", Vector3(x, 0.0, 10 + s * 5.0), 180.0 if s > 0 else 0.0, 1.25)
			col_box(Vector3(x, 1.3, 10 + s * 5.0), Vector3(1.4, 2.6, 1.2))
	for x: float in [74.0, 88.0, 102.0]:
		lamp(Vector3(x, 9.5, 10), Color(1.0, 0.45, 0.22), true, Basis(), 14.0)
	sparks(Vector3(96, 1.8, 14.2), Color(0.6, 0.85, 1.0), 2.0)


func _bake_navigation() -> void:
	super()
	if arena_only:
		# Rodea la cuna, las coberturas y la escalera de la pasarela (que no sube).
		GuardianSerpentino.bake_nav(self, aabb(111, 175, -1, 7, -39, 39), [], [aabb(120, 124, -0.5, 8, -21, -8), aabb(139, 161, -0.5, 8, -31, -17), aabb(172, 176, -0.5, 8, 16.5, 23.5)])


func _exit_tree() -> void:
	super()
	if arena_only:
		GuardianSerpentino.free_nav()
		Grandullon.stage = {}


## Trono de carga del Grandullón, contra la pared del este y mirando a la entrada. Las medidas van
## con su cuerpo sentado: a su derecha el apoyo es bajo, para la minigun; a su izquierda, un reposabrazos.
## Coordenadas: x = su izquierda, z = hacia delante, con el origen entre sus pies.
func _throne(p: Vector3) -> void:
	var xf := Transform3D(Basis(Vector3.UP, -PI / 2.0), p)
	var put := func(size: Vector3, at: Vector3, mat: Material, bevel := 0.08, solid := false) -> void:
		add(Kit.bbox(size, bevel), xf * Transform3D(Basis(), at), mat, 0)
		if solid:
			col_box(xf * at, Vector3(size.z, size.y, size.x))
	put.call(Vector3(2.5, 0.62, 2.5), Vector3(0, 0.31, -1.75), M["trim"], 0.08, true)          # asiento
	put.call(Vector3(2.6, 0.12, 0.3), Vector3(0, 0.56, -0.55), M["hazard"], 0.0)
	put.call(Vector3(4.6, 6.4, 0.7), Vector3(0, 3.2, -3.35), M["trim"], 0.2, true)             # respaldo
	put.call(Vector3(3.0, 1.5, 0.6), Vector3(0, 7.0, -3.4), M["trim"], 0.3)
	for sx: float in [-1.0, 1.0]:
		put.call(Vector3(0.7, 7.6, 1.0), Vector3(sx * 2.5, 3.8, -3.3), M["steel"], 0.15, true)
		put.call(Vector3(0.8, 0.25, 1.1), Vector3(sx * 2.5, 5.6, -3.3), M["hazard"], 0.0)
		put.call(Vector3(0.12, 5.0, 0.06), Vector3(sx * 1.95, 3.6, -2.97), Art.glow(Color(0.8, 0.12, 0.03), 1.4), 0.0)
		pipe([xf * Vector3(sx * 2.5, 7.4, -3.4), xf * Vector3(sx * 3.4, 9.0, -3.7), xf * Vector3(sx * 3.4, 0.4, -3.7)], 0.16, "steel", 1)
	put.call(Vector3(0.9, 0.9, 2.3), Vector3(1.95, 0.45, -1.7), M["steel"], 0.08, true)        # reposabrazos
	put.call(Vector3(1.2, 0.4, 1.5), Vector3(-2.0, 0.2, -1.9), M["steel"], 0.08, true)         # apoyo de la minigun
	# foco sobre él: su blindaje es oscuro y sin luz no se le vería sentado
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.72, 0.5)
	fl.light_energy = 6.0
	fl.omni_range = 20.0
	fl.position = xf * Vector3(1.5, 8.5, 6.5)
	add_child(fl)


func _room_opts() -> Dictionary:
	return {"mat": "wall", "pitch": 8.0, "occlude": false}


# ------------------------------------------------------------------ A · descenso

func _zone_descenso() -> void:
	ground(-174, -150, -9, 9, 8.0, 10.0, "aztec")
	ground(-150, -120, -9, 9, 0.0, 2.0, "basalt")
	stone_steps(Vector3(-137.5, 0, 0), 8.0, 12.0, 90.0, "aztec")
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(-174, s * 10), Vector2(-121, s * 10), 0.0, 16.0, {"t": 2.0, "merlons": false})
		serpent_head(Vector3(-136.4, 0, s * 7.0), 90.0, 1.2)
		# tuberías de la fábrica que invaden la galería
		pipe([Vector3(-172, 13.0, s * 8.6), Vector3(-121, 13.0, s * 8.6)], 0.5, "paint", 1)
		pipe([Vector3(-160, 11.6, s * 8.8), Vector3(-121, 11.6, s * 8.8)], 0.3, "steel", 1)
	aztec_wall(Vector2(-174.5, -9), Vector2(-174.5, 9), 0.0, 16.0, {"t": 1.5, "merlons": false})
	add(Kit.bbox(Vector3(54, 1.5, 22), 0.0), Kit.at(Vector3(-147.5, 16.75, 0)), M["basalt"], 0)
	col_box(Vector3(-147.5, 16.75, 0), Vector3(54, 1.5, 22))
	for x in [-166.0, -156.0, -128.0, -124.0]:
		for s: float in [-1.0, 1.0]:
			brazier(Vector3(x, 0.0 if x > -150 else 8.0, s * 6.5), 0.9)
	idol(Vector3(-171, 8.0, 0), 7.0, 90.0)
	sign_panel(Vector3(-121.6, 9.0, 0), Vector2(6.0, 1.2), -90.0, Color(1.0, 0.3, 0.1))


# ------------------------------------------------------------------ B · línea de ensamblaje

func _zone_ensamblaje() -> void:
	floor_slab(-120, -40, -36, 36, 0.0, 1.0, "floor")
	room(-120, -40, -36, 36, H_B, 1.5, {"w": [[36.0, 10.0, 8.0]], "e": [[8.0, 10.0, 8.0], [42.0, 8.0, 6.0]]}, _room_opts())
	roof(-120, -40, -36, 36, H_B + 0.5, true, 0.0, 81)
	for s: float in [-1.0, 1.0]:
		conveyor(Vector3(-112, 0.4, s * 12), Vector3(-64, 0.4, s * 12), 3.0, 4.0 * s)
		# el ejército: cuerpos de Condenados colgados en la cadena de montaje
		for k in 7:
			var x := -110.0 + k * 9.0
			machine_display("condenado", Vector3(x, 0.9, s * 12), 0.0 if s > 0 else 180.0, 1.0)
			chain_line(Vector3(x, 2.6, s * 12), Vector3(x, H_B - 2.0, s * 12))
			machine_display("condenado", Vector3(x, 0.0, s * 30), 180.0 if s > 0 else 0.0, 1.25)
			add(Kit.bbox(Vector3(2.6, 0.3, 2.6), 0.05), Kit.at(Vector3(x, 0.15, s * 30)), M["hazard"], 1)
			ibeam(Vector3(x - 1.4, 0, s * 31.5), Vector3(x - 1.4, 5.0, s * 31.5), 0.4, 0.3, "trim", 1)
			ibeam(Vector3(x + 1.4, 0, s * 31.5), Vector3(x + 1.4, 5.0, s * 31.5), 0.4, 0.3, "trim", 1)
			ibeam(Vector3(x - 1.4, 5.0, s * 31.5), Vector3(x + 1.4, 5.0, s * 31.5), 0.4, 0.3, "trim", 2)
			if k % 2 == 0:
				sparks(Vector3(x, 1.6, s * 29.0), Color(1.0, 0.8, 0.35), 1.6 + k * 0.3)
		col_box(Vector3(-80, 2.5, s * 30.5), Vector3(66, 5.0, 3.0))
		press(Vector3(-92, 0, s * 21.0), 5.0, 4.0, 7.0, 3.4, 0.0 if s > 0 else 1.7)
	machine_display("desgarrador", Vector3(-56, 0.0, -21), 30.0, 1.3)
	machine_display("desgarrador", Vector3(-56, 0.0, 21), 150.0, 1.3)
	crane(Vector3(-116, 18.0, 0), Vector3(-44, 18.0, 0), 66.0, 24.0, false, false, 6.0)
	for x in [-110.0, -80.0, -50.0]:
		lamp(Vector3(x, H_B - 3.0, 0), Color(1.0, 0.55, 0.3), true, Basis(), 20.0)


# ------------------------------------------------------------------ C · fundición

func _zone_fundicion() -> void:
	room(-40, 40, -36, 36, 26.0, 1.5, {"e": [[8.0, 10.0, 8.0], [42.0, 8.0, 6.0]]}, _room_opts(), ["w"])
	roof(-40, 40, -36, 36, 26.5, true, 0.0, 82)
	# pasarela fija (norte) y andén sur
	floor_slab(-40, 40, -36, -22, 0.0, 1.0, "floor", "hazard")
	floor_slab(-40, 40, 24, 36, 0.0, 1.0, "floor", "hazard")
	floor_slab(-40, 40, -22, 24, -5.0, 1.0, "brick_hot")
	lava_pool(-40, 40, -22, 24, -3.0, false)
	# islotes y plataformas móviles (atajo por el centro)
	floor_slab(-40, -36, 2, 10, 0.0, 1.0, "floor", "hazard")
	floor_slab(36, 40, 2, 10, 0.0, 1.0, "floor", "hazard")
	for x in [-18.0, 2.0, 22.0]:
		platform(Vector3(x, -3.0, 6), Vector3(6, 6, 6), "floor", "hazard")
	moving_platform(Vector3(-33.5, -0.3, 6), Vector3(-23.5, -0.3, 6), Vector3(5, 0.6, 5), 6.0, 0.0)
	moving_platform(Vector3(-12.5, -0.3, 6), Vector3(-3.5, -0.3, 6), Vector3(5, 0.6, 5), 5.5, 1.5)
	moving_platform(Vector3(7.5, -0.3, 6), Vector3(16.5, -0.3, 6), Vector3(5, 0.6, 5), 5.5, 3.0)
	moving_platform(Vector3(27.5, -0.3, 6), Vector3(33.5, -0.3, 6), Vector3(5, 0.6, 5), 5.0, 0.5)
	for x in [-24.0, 0.0, 24.0]:
		furnace(Vector3(x, 0, 31), 10.0, 6.0, 12.0, 180.0)
		molten_fall(Vector3(x + 6.0, 24.0, 20.0), -3.0, 0.5)
	crane(Vector3(-36, 20.0, 0), Vector3(36, 20.0, 0), 44.0, 20.0, true, false, 8.0)
	railing(Vector3(-39, 0, -22.2), Vector3(39, 0, -22.2))
	for x in [-30.0, -10.0, 10.0, 30.0]:
		chain_line(Vector3(x, 0.5, -22.5), Vector3(x, 26.0, -22.5))
		lamp(Vector3(x, 18.0, -30), Color(1.0, 0.5, 0.25), true, Basis(), 16.0)


# ------------------------------------------------------------------ D · hornos

func _zone_hornos() -> void:
	room(40, 110, -36, 36, 24.0, 1.5, {"e": [[36.0, 12.0, 10.0]]}, _room_opts(), ["w"])
	roof(40, 110, -36, 36, 24.5, true, 0.0, 83)
	floor_slab(40, 110, -36, 16, 0.0, 1.0, "floor")
	floor_slab(40, 110, 24, 36, 0.0, 1.0, "floor")
	floor_slab(40, 110, 16, 24, -2.0, 1.0, "brick_hot")
	molten_channel(Vector2(41, 20), Vector2(109, 20), 8.0, -0.8)
	for x in [56.0, 76.0, 96.0]:
		furnace(Vector3(x, 0, 30), 12.0, 8.0, 16.0, 180.0)
		chimney(Vector3(x, 16.0, 31), 2.2, 10.0, false)
		bridge(Vector3(x - 8.0, 0, 15.5), Vector3(x - 8.0, 0, 24.5), 3.0)
	for x in [62.0, 90.0]:
		boiler(Vector3(x, 0, -30), 2.6, 12.0)
	press(Vector3(70, 0, -12), 5.0, 4.0, 7.0, 3.0, 0.0)
	press(Vector3(86, 0, -12), 5.0, 4.0, 7.0, 3.0, 1.5)
	pipe_bundle(Vector3(42, 10.0, -34.5), Vector3(108, 10.0, -34.5), 4, 0.3, 0.7)
	turbine(Vector3(100, 0, -24), 2.4, 9.0, 0.0)
	for x in [50.0, 75.0, 100.0]:
		lamp(Vector3(x, 18.0, 0), Color(1.0, 0.5, 0.25), true, Basis(), 18.0)


# ------------------------------------------------------------------ E · Proyecto Grandullón

func _zone_grandullon() -> void:
	floor_slab(110, 176, -40, 40, 0.0, 1.0, "floor")
	var doors := {"e": [[40.0, 14.0, 12.0]]}
	if final_level:
		doors["w"] = [[50.0, 10.0, 9.0]]
	room(110, 176, -40, 40, 36.0, 1.5, doors, _room_opts(), [] if arena_only else ["w"])
	roof(110, 176, -40, 40, 36.5, true, 0.0, 84)
	# cuna de montaje con la máquina de guerra gigante (sin vida todavía)
	var c := Vector3(150, 0, -24)
	add(Kit.bbox(Vector3(22, 1.2, 14), 0.1), Kit.at(c + Vector3(0, 0.6, 0)), M["trim"], 0)
	add(Kit.bbox(Vector3(22.1, 0.2, 14.1), 0.0), Kit.at(c + Vector3(0, 1.1, 0)), M["hazard"], 1)
	col_box(c + Vector3(0, 0.6, 0), Vector3(22, 1.2, 14))
	# (algo echada hacia atrás: la minigun, en su mano derecha, llega casi al borde de la cuna)
	if not arena_only:
		machine_display("grandullon", c + Vector3(0, 1.2, -4), 180.0, 7.0, true)
	# panel de montaje encendido detrás (recorta su silueta) y focos de verdad sobre él:
	# su blindaje es oscuro y sin luz no se distinguiría
	add(Kit.bbox(Vector3(20, 18, 0.2), 0.0), Kit.at(Vector3(150, 9.5, -38.9)), Art.glow(Color(0.5, 0.12, 0.04), 0.9), 0)
	for sx: float in [-1.0, 1.0]:
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.75, 0.55)
		fl.light_energy = 2.2
		fl.omni_range = 22.0
		fl.position = c + Vector3(sx * 7.0, 10.0, 9.0)
		if arena_only:
			# en la zona de pruebas alumbran el centro de la nave, donde se pelea
			fl.light_energy = 3.0
			fl.omni_range = 34.0
			fl.position = Vector3(143 + sx * 15.0, 13.0, 12.0)
		add_child(fl)
	if not arena_only:
		col_box(c + Vector3(0, 8.0, -4), Vector3(12, 14, 6))
		col_box(c + Vector3(-5.9, 4.0, 1.0), Vector3(3.6, 5.6, 11))   # la minigun
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var cp := c + Vector3(sx * 10.0, 0, sz * 6.0)
			column(cp, 26.0, 1.0, "trim")
			chain_line(cp + Vector3(-sx * 4.0, 25.0, 0), c + Vector3(sx * 4.6, 14.5, -4 + sz * 1.5))
		truss(c + Vector3(sx * 10.0, 25.5, -6), c + Vector3(sx * 10.0, 25.5, 6), 1.6, "steel", 0)
	truss(c + Vector3(-10, 25.5, 0), c + Vector3(10, 25.5, 0), 1.6, "steel", 0)
	for k in 5:
		sparks(c + Vector3(-4.0 + k * 2.0, 4.0 + (k % 3) * 3.5, -0.5), Color(0.6, 0.85, 1.0), 1.2 + k * 0.4)
	for sx: float in [-1.0, 1.0]:
		lamp(c + Vector3(sx * 9.0, 24.0, 10.0), Color(1.0, 0.15, 0.08), true, Basis(), 22.0)
	# pasarela de observación
	catwalk(Vector3(118, 8.0, -8), Vector3(170, 8.0, -8), 3.0, {"rails": 3, "supports": "posts", "floor_y": 0.0, "gaps": [[2.3, 5.7]]})
	stairs(Vector3(122, 0, -20.8), 8.0, 3.0, 180.0, true)
	for x in [120.0, 166.0]:
		for s: float in [-1.0, 1.0]:
			barrel(Vector3(x, 0, s * 30.0), Color(0.5, 0.2, 0.08))
	gate(Vector3(176, 0, 0), 14.0, 12.0, 90.0)
	floor_slab(176, 190, -8, 8, 0.0, 1.0, "floor")
	room(176, 190, -8, 8, 14.0, 1.0, {}, _room_opts(), ["w"])


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	checkpoints = [
		{"area": aabb(-118, -108, -2, 10, -10, 10), "pos": Vector3(-112, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-38, -30, -2, 10, -36, -22), "pos": Vector3(-34, 0.1, -28), "yaw": -PI / 2.0},
		{"area": aabb(42, 52, -2, 10, -36, -20), "pos": Vector3(46, 0.1, -28), "yaw": -PI / 2.0},
		{"area": aabb(112, 122, -2, 10, -10, 10), "pos": Vector3(116, 0.1, 0), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "La línea de ensamblaje", "trigger": aabb(-118, -106, -2, 10, -8, 8), "overlap": 1, "waves": [
			[["condenado", Vector3(-84, 0.1, -4)], ["condenado", Vector3(-84, 0.1, 4)], ["condenado", Vector3(-54, 0.1, -16)],
				["condenado", Vector3(-54, 0.1, 16)]],
			[["desgarrador", Vector3(-60, 0.1, -6)], ["desgarrador", Vector3(-60, 0.1, 6)], ["loupoli", Vector3(-50, 0.1, 0)],
				["condenado", Vector3(-100, 0.1, -20)], ["condenado", Vector3(-100, 0.1, 20)]],
		]},
		{"name": "La fundición", "trigger": aabb(-40, -30, -2, 10, -36, -20), "overlap": 1, "waves": [
			[["calavera", Vector3(-10, 6.0, 0)], ["calavera", Vector3(10, 7.0, 10)], ["calavera", Vector3(24, 6.0, -8)],
				["ejecutor", Vector3(30, 0.1, -33)]],
			[["desgarrador", Vector3(20, 0.1, -28)], ["desgarrador", Vector3(30, 0.1, -30)], ["verdugo", Vector3(34, 0.1, -26)],
				["calavera", Vector3(0, 8.0, -4)]],
			# primera aparición del Ninja infernal: solo, para conocer sus habilidades
			[["ninja", Vector3(20, 0.1, -28)]],
		]},
		{"name": "Los hornos", "trigger": aabb(40, 52, -2, 10, -36, -14), "overlap": 1, "waves": [
			[["condenado", Vector3(66, 0.1, 2)], ["condenado", Vector3(80, 0.1, -4)], ["condenado", Vector3(94, 0.1, 6)],
				["verdugo", Vector3(100, 0.1, -6)], ["calavera", Vector3(78, 9.0, 0)]],
			[["loupoli", Vector3(98, 0.1, -16)], ["loupoli", Vector3(98, 0.1, 10)], ["depredador", Vector3(78, 0.1, 10)],
				["depredador", Vector3(60, 0.1, 8)], ["ejecutor", Vector3(104, 0.1, -30)]],
		]},
		{"name": "El Proyecto Grandullón", "trigger": aabb(110, 122, -2, 12, -10, 10), "overlap": 2, "final": true, "waves": [
			[["verdugo", Vector3(160, 0.1, 10)], ["verdugo", Vector3(140, 0.1, 20)], ["condenado", Vector3(136, 0.1, 0)],
				["condenado", Vector3(150, 0.1, 4)], ["condenado", Vector3(164, 0.1, -2)], ["condenado", Vector3(146, 0.1, 30)]],
			[["loupoli", Vector3(166, 0.1, 24)], ["loupoli", Vector3(132, 0.1, 30)], ["desgarrador", Vector3(156, 0.1, 30)],
				["desgarrador", Vector3(168, 0.1, -12)], ["calavera", Vector3(140, 12.0, 0)], ["calavera", Vector3(160, 12.0, 10)],
				["ejecutor", Vector3(150, 8.1, -8)]],
			[["verdugo", Vector3(166, 0.1, 0)], ["depredador", Vector3(130, 0.1, 16)], ["depredador", Vector3(158, 0.1, 24)],
				["calavera", Vector3(130, 10.0, -6)], ["calavera", Vector3(166, 10.0, 14)], ["condenado", Vector3(140, 0.1, -13)],
				["condenado", Vector3(124, 0.1, 22)]],
		]},
	]
	exit_area = aabb(177, 190, -2, 10, -7, 7)
	nav_areas = [aabb(-174, 190, -6, 30, -40, 40)]
	route = [
		{"p": Vector3(-155, 0, 0)}, {"p": Vector3(-130, 0, 0)}, {"p": Vector3(-112, 0, 0)}, {"p": Vector3(-62, 0, 0)},
		{"p": Vector3(-46, 0, -28)}, {"p": Vector3(34, 0, -28)}, {"p": Vector3(46, 0, -28)}, {"p": Vector3(60, 0, 0)},
		{"p": Vector3(104, 0, 0)}, {"p": Vector3(130, 0, 6)}, {"p": Vector3(168, 0, 0), "wait": 3.0}, {"p": Vector3(184, 0, 0)},
	]
	alt_routes = [
		{"name": "pasarela de observación del Grandullón", "start": Vector3(122, 0.1, -24), "yaw": PI, "points": [
			{"p": Vector3(122, 0, -21)}, {"p": Vector3(122, 0, -8)}, {"p": Vector3(150, 0, -8)}], "min_y": 7.5},
		{"name": "puente sobre el canal de los hornos", "start": Vector3(68, 0.1, 10), "yaw": 0.0, "points": [
			{"p": Vector3(68, 0, 14)}, {"p": Vector3(68, 0, 27)}], "min_y": -0.5},
	]
	wallrun_checks = []
