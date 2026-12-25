class_name LevelFortaleza
extends LevelJapan
## JAPÓN 3 · EL TEMPLO DEL SAMURÁI (id nivel5). La fortaleza del señor de la primera capa. De oeste a este:
##   A. Camino de los estandartes y foso de lava con el puente de la puerta principal.
##   B. Patio de armas: murallas con camino de ronda (ninjas arriba), cuerpos de guardia,
##      estatuas de samuráis demoníacos y una gran escalinata a la terraza interior.
##   C. Pasillos de madera cubiertos (emboscadas) entre dos jardines interiores.
##   D. Salón ceremonial de doble tejado y patios con pagodas.
##   E. Puentes elevados sobre el abismo de lava, entre islotes de roca.
##   F. Sala del trono: la arena del Samurái infernal y, cuando cae, del Ronin carmesí. Al vencer al
##      Ronin se abre la puerta norte.

const T2 := 4.0     # terraza interior
const T3 := 12.0    # puentes elevados y sala del trono
const THRONE := Vector3(166, T3, 0)

## Zona de pruebas del jefe: solo se construye la sala del trono y se empieza dentro.
var arena_only := false
## Zona de pruebas del Ronin carmesí: la misma sala, con el Samurái ya casi vencido para ver la entrada.
var duel := false
## Suelo despejado de la sala (x, z), entre las columnas y delante del estrado: por ahí corre la sangre.
const DUEL_RECT := Rect2(118, -21, 42, 42)
var _stage := {}


func build() -> void:
	level_id = "nivel5"
	title = "JAPÓN 3 · EL TEMPLO DEL SAMURÁI"
	subtitle = "El señor de la primera capa espera en su sala del trono"
	player_start = Vector3(-152, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -14.0
	japan_palette()
	setup_environment(Color(0.02, 0.004, 0.008), Color(0.45, 0.06, 0.04), Color(0.03, 0.01, 0.01),
		Color(0.5, 0.46, 0.58), 0.55, Color(0.1, 0.03, 0.04), 0.01, Color(0.9, 0.55, 0.5), 0.45, Vector3(-30, 50, 0))
	mountains(Vector3(0, 0, 0), 280.0, 18, 9, -45.0)
	if arena_only:
		_arena_only()
		return
	_zone_camino()
	_zone_patio()
	_zone_pasillos()
	_zone_salon()
	_zone_puentes()
	_zone_trono()
	_gameplay()


func _arena_only() -> void:
	level_id = "samurai_arena"
	title = "ZONA DE PRUEBAS · SAMURÁI INFERNAL"
	if duel:
		level_id = "ronin_arena"
		title = "ZONA DE PRUEBAS · RONIN CARMESÍ"
	subtitle = "Aquí puedes usar la Katana; vencerlo no la desbloquea en la campaña" if not duel else "Remata al Samurái y prepárate: no da recompensas"
	player_start = Vector3(122, T3 + 0.1, 0)
	_islet(Vector3(101, T3, 0), Vector3(22, 0, 26))
	lava_pool(56, 114, -60, 60, -30.0, false)
	_zone_trono()
	# la puerta oeste queda cerrada: se combate dentro de la sala
	jwall(Vector2(116.2, -3), Vector2(116.2, 3), T3, 7.0, {"mat": "lacquer_black"})
	encounters = [
		{"name": "EL SAMURÁI INFERNAL", "trigger": aabb(117, 130, 10, 24, -10, 10), "overlap": 0, "final": true, "boss": true,
			"waves": [[["samurai", THRONE + Vector3(5.5, 1.1, 0)]]]},
	]
	if duel:
		_add_ronin(encounters[0])
	exit_area = aabb(160, 172, 10, 22, -57, -48)
	nav_areas = [aabb(112, 183, 8, 30, -59, 34)]


## El verdadero jefe final: segunda tanda del combate del Samurái. Si caes contra él, al volver no
## tienes que repetir al Samurái.
func _add_ronin(enc: Dictionary) -> void:
	enc["waves"].append([["ronin", THRONE + Vector3(-16, 0.05, 0)]])
	enc["retry_wave"] = 1
	SamuraiInfernal.awaits_rival = true
	RoninCarmesi.intro_seen_here = false
	_stage = {"floor": T3, "rect": DUEL_RECT, "stand": THRONE + Vector3(-16, 0, 0)}
	RoninCarmesi.stage = _stage


func _exit_tree() -> void:
	super()
	if not _stage.is_empty() and is_same(RoninCarmesi.stage, _stage):
		RoninCarmesi.stage = {}
		SamuraiInfernal.awaits_rival = false


func _physics_process(delta: float) -> void:
	super(delta)
	# En su zona de pruebas el Samurái sale ya en su última fase y con poca vida.
	if duel and SamuraiInfernal.current and SamuraiInfernal.current.phase == 1 and SamuraiInfernal.current.alive:
		var s := SamuraiInfernal.current
		s.health = s.max_health * 0.06
		s.skip_intro = true
		s._start_transform()


# ------------------------------------------------------------------ A · camino y foso

func _zone_camino() -> void:
	ground(-162, -128, -22, 22, 0.0, 4.0, "stone")
	ground(-118, -102, -22, 22, 0.0, 4.0, "stone")
	for s: float in [-1.0, 1.0]:
		cliff(Vector2(-164, s * 24), Vector2(-102, s * 24), -3.0, 22.0, 20 + int(s), 6.0)
	cliff(Vector2(-165, -22), Vector2(-165, 22), -3.0, 22.0, 23, 6.0)
	# foso de lava con el puente de la puerta (con barandillas)
	lava_pool(-128, -118, -22, 22, -2.2)
	box(Vector3(10, 3.0, 44), Kit.at(Vector3(-123, -3.7, 0)), M["stone_dark"], 1)
	wood_bridge(Vector3(-128, 0, 0), Vector3(-118, 0, 0), 6.0, true)
	smoke(Vector3(-123, -1.5, -14), 3.0, 8, Color(0.3, 0.08, 0.03, 0.4), 2.0)
	smoke(Vector3(-123, -1.5, 14), 3.0, 8, Color(0.3, 0.08, 0.03, 0.4), 2.0)
	embers(Vector3(-123, -1.6, 0), Vector3(5, 0.3, 20), 20, Color(1.0, 0.35, 0.05))
	for x in range(-156, -130, 6):
		for s: float in [-1.0, 1.0]:
			banner(Vector3(x, 0, s * 8.0), 7.0, 90.0, "cloth_red" if (x / 6) % 2 == 0 else "cloth_black")
			stone_lantern(Vector3(x + 3, 0, s * 6.0), 1.0)
	torii(Vector3(-146, 0, 0), 10.0, 10.0, 90.0, "lacquer_black")
	samurai_statue(Vector3(-110, 0, -14), 7.0, -90.0)
	samurai_statue(Vector3(-110, 0, 14), 7.0, -90.0)
	# muralla exterior con la gran puerta principal (abierta)
	fortress_gate(Vector3(-104, 0, 0), 14.0, 12.0, 90.0, true)
	castle_wall(Vector2(-104, -46), Vector2(-104, -9), 0.0, 9.0, 4.0, [], -1.0)
	castle_wall(Vector2(-104, 9), Vector2(-104, 46), 0.0, 9.0, 4.0, [], -1.0)
	pagoda(Vector3(-104, 9.0, -30), 3, 7.0, 3.6)
	pagoda(Vector3(-104, 9.0, 30), 3, 7.0, 3.6)


# ------------------------------------------------------------------ B · patio de armas

func _zone_patio() -> void:
	ground(-102, -40, -44, 44, 0.0, 4.0, "gravel")
	# murallas norte y sur con camino de ronda (con escaleras de subida)
	castle_wall(Vector2(-100, -46), Vector2(-40, -46), 0.0, 8.0, 5.0, [12.0], 1.0, true)
	castle_wall(Vector2(-40, 46), Vector2(-100, 46), 0.0, 8.0, 5.0, [12.0], 1.0, true)
	# cuerpos de guardia
	hall(-92, -76, -38, -28, 0.0, 4.5, {"s": [0.0]}, {"podium": 0.8, "roof_h": 3.2})
	hall(-92, -76, 28, 38, 0.0, 4.5, {"n": [0.0]}, {"podium": 0.8, "roof_h": 3.2})
	# avenida de estatuas
	for x in [-90, -74, -58]:
		for s: float in [-1.0, 1.0]:
			samurai_statue(Vector3(x, 0, s * 12.0), 6.0, -90.0 + s * 0.0)
			brazier(Vector3(x + 8, 0, s * 12.0))
	for x in [-96, -66]:
		for s: float in [-1.0, 1.0]:
			banner(Vector3(x, 0, s * 20.0), 8.0, 0.0, "cloth_black")
	rock_garden(-70, -52, 20, 36, 0.0, 21)
	dead_tree(Vector3(-60, 0, -28), 8.0, 22, true)
	dead_tree(Vector3(-84, 0, 20), 7.0, 23, true)
	rubble(Vector3(-52, 0, -30), 3.0, 10, 24, "stone")
	# terraza interior: muro de piedra y gran escalinata central
	castle_wall(Vector2(-40, -44), Vector2(-40, -7), 0.0, T2, 3.0, [], -1.0)
	castle_wall(Vector2(-40, 7), Vector2(-40, 44), 0.0, T2, 3.0, [], -1.0)
	stone_steps(Vector3(-47.5, 0, 0), T2, 12.0, -90.0)
	torii(Vector3(-48, 0, 0), 13.0, 10.0, 90.0)


# ------------------------------------------------------------------ C · pasillos y jardines

func _zone_pasillos() -> void:
	ground(-41.5, 10, -44, 44, T2, 8.0, "stone")
	covered_walkway(Vector3(-38, T2, 0), Vector3(-16, T2, 0), 7.0, 4.6, true)
	covered_walkway(Vector3(-8, T2, 0), Vector3(10, T2, 0), 7.0, 4.6, true)
	# cruce abierto entre los dos jardines (la ruta alternativa los atraviesa)
	torii(Vector3(-12, T2, -8), 6.0, 6.0, 0.0)
	torii(Vector3(-12, T2, 8), 6.0, 6.0, 0.0)
	# jardín sur: estanque seco, rocas y árboles
	rock_garden(-34, -2, 24, 38, T2, 31)
	for p: Vector3 in [Vector3(-30, T2, 40), Vector3(-6, T2, 40), Vector3(-24, T2, 13)]:
		dead_tree(p, 7.5, int(p.x), true)
	jwall(Vector2(-40, 44), Vector2(10, 44), T2, 7.0, {"wallrun": true})
	# jardín norte: santuario y linternas
	hall(-32, -18, -36, -24, T2, 4.2, {"s": [0.0]}, {"podium": 0.8, "roof_h": 3.0})
	for x in [-34, -16, 0]:
		stone_lantern(Vector3(x, T2, -16), 1.1)
	oni_statue(Vector3(-4, T2, -30), 5.0, 180.0)
	jwall(Vector2(-40, -44), Vector2(10, -44), T2, 7.0, {"wallrun": true})


# ------------------------------------------------------------------ D · salón ceremonial

func _zone_salon() -> void:
	ground(10, 52, -44, 44, T2, 8.0, "stone")
	hall(16, 46, -14, 14, T2, 7.0, {"w": [0.0], "e": [0.0], "n": [0.0], "s": [0.0]}, {"podium": 1.2, "second_roof": true, "paper": "paper_red", "inner_cols": false})
	# columnas interiores a los lados: el pasillo central queda libre
	for x in [22.0, 31.0, 40.0]:
		for s: float in [-1.0, 1.0]:
			var cp := Vector3(x, T2 + 1.2, s * 7.0)
			add(Kit.cyl(0.4, 0.44, 7.0, 10), Kit.at(cp + Vector3(0, 3.5, 0)), M["lacquer"], 0)
			add(Kit.cyl(0.58, 0.58, 0.35, 8), Kit.at(cp + Vector3(0, 0.17, 0)), M["stone"], 1)
			col_cyl(cp + Vector3(0, 3.5, 0), 0.44, 7.0)
	for x in [26.5, 35.5]:
		paper_lantern(Vector3(x, T2 + 6.6, 0), Color(0.95, 0.2, 0.06), 1.2)
	pagoda(Vector3(31, T2, -32), 5, 10.0, 4.2, true)
	pagoda(Vector3(31, T2, 32), 5, 10.0, 4.2, true)
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(10, s * 44), Vector2(52, s * 44), T2, 8.0, {"wallrun": true})
		for x in [16, 46]:
			stone_lantern(Vector3(x, T2, s * 22.0), 1.2)
			banner(Vector3(x, T2, s * 18.0), 7.5, 0.0, "cloth_red")
		samurai_statue(Vector3(50, T2, s * 10.0), 7.0, -90.0)
	brazier(Vector3(13, T2, -8))
	brazier(Vector3(13, T2, 8))


# ------------------------------------------------------------------ E · puentes elevados

func _zone_puentes() -> void:
	# escalinata a los puentes
	stone_steps(Vector3(52, T2, 0), T3 - T2, 12.0, -90.0)
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(52, s * 7.0), Vector2(65, s * 7.0), T2, T3 - T2 + 3.0, {"mat": "plaster"})
	# islotes: P1 (llegada), N (ruta alternativa) y P2 (antesala del trono)
	_islet(Vector3(70.5, T3, 0), Vector3(11, 0, 20))
	_islet(Vector3(83, T3, -29), Vector3(16, 0, 16))
	_islet(Vector3(101, T3, 0), Vector3(22, 0, 26))
	wood_bridge(Vector3(76, T3, 0), Vector3(90, T3, 0), 5.0, true, 0.6)
	wood_bridge(Vector3(72, T3, -10), Vector3(79, T3, -22), 3.2, true)
	wood_bridge(Vector3(87, T3, -22), Vector3(94, T3, -13), 3.2, true)
	watchtower(Vector3(80, T3, -31), 3.0, 5.0, 90.0)
	watchtower(Vector3(106, T3, 8), 5.0, 5.0, -90.0)
	pagoda(Vector3(104, T3, -6), 3, 6.0, 3.6)
	# abismo de lava muy abajo
	lava_pool(56, 114, -60, 60, -30.0, false)
	for p: Vector3 in [Vector3(62, -10, 30), Vector3(96, -14, 40), Vector3(74, -16, -50), Vector3(110, -12, -40)]:
		add(Kit.rock(8.0, int(p.z) % 8), Transform3D(Basis().scaled(Vector3(1.0, 3.4, 1.0)), p), M["rock"], 0)
	glow_light(Vector3(85, -10, 0), Color(1.0, 0.3, 0.05), 40.0, 2.0)
	embers(Vector3(85, -6, 0), Vector3(24, 2, 30), 28, Color(1.0, 0.35, 0.05))


## Islote de roca con suelo de piedra arriba (top en c.y).
func _islet(c: Vector3, size: Vector3) -> void:
	platform(c - Vector3(0, 8, 0), Vector3(size.x, 16, size.z), "stone", "stone_dark")
	add(Kit.rock(maxf(size.x, size.z) * 0.6, int(c.x) % 8), Transform3D(Basis().scaled(Vector3(1.0, 2.4, 1.0)), c - Vector3(0, 22, 0)), M["rock"], 0)
	# linternas en los bordes sin puente (no estorban al cruzar)
	for sz: float in [-1.0, 1.0]:
		stone_lantern(c + Vector3(0, 0, sz * (size.z * 0.5 - 1.0)), 0.8)


# ------------------------------------------------------------------ F · sala del trono

func _zone_trono() -> void:
	ground(112, 182, -32, 32, T3, 10.0, "stone")
	cliff(Vector2(112, -34), Vector2(154, -34), T3 - 12.0, 14.0, 40, 3.0)
	cliff(Vector2(178, -34), Vector2(184, -34), T3 - 12.0, 14.0, 42, 3.0)
	cliff(Vector2(112, 34), Vector2(182, 34), T3 - 12.0, 14.0, 41, 3.0)
	# la gran sala (sin columnas interiores: el centro queda libre para el combate)
	hall(116, 176, -24, 24, T3, 13.0, {"w": [0.0], "n": [20.0]}, {"podium": 0.0, "inner_cols": false, "second_roof": true, "paper": "paper_red", "roof_h": 9.0})
	# paredes interiores para correr y columnas gruesas a los lados
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(124, s * 22.6), Vector2(158, s * 22.6), T3, 9.0, {"wallrun": true, "mat": "lacquer_black", "t": 0.5})
		for x in [124, 141, 158]:
			var p := Vector3(x, T3, s * 15.0)
			add(Kit.cyl(0.9, 1.0, 13.0, 12), Kit.at(p + Vector3(0, 6.5, 0)), M["lacquer"], 0)
			add(Kit.cyl(1.3, 1.3, 0.6, 8), Kit.at(p + Vector3(0, 0.3, 0)), M["stone"], 1)
			add(Kit.cyl(1.05, 1.05, 0.4, 12), Kit.at(p + Vector3(0, 9.0, 0)), M["gold"], 2)
			col_cyl(p + Vector3(0, 6.5, 0), 1.0, 13.0)
			banner(Vector3(x + 8.5, T3, s * 21.0), 10.0, 0.0, "cloth_black" if x != 141 else "cloth_red")
		brazier(Vector3(132, T3, s * 9.0), 1.2)
		brazier(Vector3(150, T3, s * 9.0), 1.2)
	# estrado y trono
	var d := THRONE
	box(Vector3(10, 1.0, 16), Kit.at(d + Vector3(4, 0.5, 0)), M["stone_dark"], 0)
	box(Vector3(10.4, 0.15, 16.4), Kit.at(d + Vector3(4, 1.05, 0)), M["gold"], 1)
	col_box(d + Vector3(4, 0.5, 0), Vector3(10, 1.0, 16))
	stone_steps(d + Vector3(-3.0, 0, 0), 1.0, 10.0, -90.0)
	box(Vector3(2.6, 1.2, 3.6), Kit.at(d + Vector3(5.5, 1.6, 0)), M["lacquer_black"], 0)
	box(Vector3(0.8, 5.5, 4.2), Kit.at(d + Vector3(7.0, 3.75, 0)), M["lacquer"], 0)
	box(Vector3(0.9, 0.3, 4.6), Kit.at(d + Vector3(7.0, 6.6, 0)), M["gold"], 1)
	for s: float in [-1.0, 1.0]:
		box(Vector3(2.6, 1.6, 0.4), Kit.at(d + Vector3(5.5, 2.4, s * 2.0)), M["lacquer_black"], 1)
		add(LowPoly.spike(0.35, 2.2, 4, 0.0), Transform3D(Basis.from_euler(Vector3(s * 0.4, 0, 0)), d + Vector3(7.0, 7.0, s * 1.8)), M["gold"], 1)
		samurai_statue(d + Vector3(6.0, 1.0, s * 7.0), 9.0, -90.0, true)
	glow_light(d + Vector3(2, 6, 0), Color(1.0, 0.12, 0.04), 24.0, 2.4)
	embers(d + Vector3(2, 1.2, 0), Vector3(5, 0.3, 7), 18, Color(1.0, 0.25, 0.05))
	# patio norte con la puerta de salida (se abre al vencer al Samurái)
	ground(156, 176, -46, -32, T3, 10.0, "stone")
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(166 + s * 10.2, -26.8), Vector2(166 + s * 10.2, -46), T3, 9.0, {"mat": "plaster"})
	fortress_gate(Vector3(166, T3, -44), 12.0, 10.0, 0.0)
	jwall(Vector2(155.8, -44), Vector2(158.2, -44), T3, 9.0, {"mat": "plaster"})
	jwall(Vector2(173.8, -44), Vector2(176.2, -44), T3, 9.0, {"mat": "plaster"})
	ground(158, 174, -58, -46, T3, 10.0, "stone")
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(166 + s * 8.2, -46), Vector2(166 + s * 8.2, -58), T3, 9.0, {"mat": "plaster"})
	jwall(Vector2(157.8, -58), Vector2(174.2, -58), T3, 9.0, {"mat": "plaster"})


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	var g := 0.1
	var a := T2 + 0.1
	var b := T3 + 0.1
	checkpoints = [
		{"area": aabb(-102, -94, -2, 10, -10, 10), "pos": Vector3(-98, g, 0), "yaw": -PI / 2.0},
		{"area": aabb(-40, -32, 2, 14, -10, 10), "pos": Vector3(-36, a, 0), "yaw": -PI / 2.0},
		{"area": aabb(10, 15, 2, 14, -12, 12), "pos": Vector3(12, a, 0), "yaw": -PI / 2.0},
		{"area": aabb(64, 72, 10, 20, -10, 10), "pos": Vector3(68, b, 0), "yaw": -PI / 2.0},
		{"area": aabb(106, 114, 10, 24, -10, 10), "pos": Vector3(109, b, 0), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "El patio de armas", "trigger": aabb(-100, -90, -2, 12, -20, 20), "overlap": 1, "waves": [
			[["ninja", Vector3(-70, g, -6)], ["ninja", Vector3(-70, g, 6)], ["condenado", Vector3(-60, g, -20)],
				["condenado", Vector3(-60, g, 20)], ["ninja", Vector3(-84, 0.9, -31)]],
			[["ninja", Vector3(-62, 8.1, -46)], ["ninja", Vector3(-62, 8.1, 46)], ["desgarrador", Vector3(-50, g, -10)],
				["desgarrador", Vector3(-50, g, 10)], ["loupoli", Vector3(-56, g, 0)]],
		]},
		{"name": "Emboscada en los pasillos", "trigger": aabb(-36, -28, 2, 14, -4, 4), "overlap": 1, "waves": [
			[["ninja", Vector3(-12, a, 0)], ["ninja", Vector3(-14, a, -12)], ["ninja", Vector3(-14, a, 12)],
				["ninja", Vector3(-52, g, 4)]],
			[["ninja", Vector3(6, a, 0)], ["ninja", Vector3(-25, a, -20)], ["depredador", Vector3(-20, a, 24)],
				["ninja", Vector3(-34, a, 0)]],
		]},
		{"name": "El salón ceremonial", "trigger": aabb(10, 16, 2, 14, -12, 12), "overlap": 1, "waves": [
			[["ninja", Vector3(26.5, 5.3, 3.0)], ["ninja", Vector3(35.5, 5.3, -3.0)], ["ninja", Vector3(35.5, 5.3, 10.5)],
				["verdugo", Vector3(48, a, 0)]],
			[["ninja", Vector3(31, a, -24)], ["ninja", Vector3(31, a, 24)], ["ejecutor", Vector3(48, a, -30)],
				["ejecutor", Vector3(48, a, 30)], ["calavera", Vector3(30, a + 9.0, 0)]],
			[["ninja", Vector3(43, 5.3, -3.5)], ["ninja", Vector3(43, 5.3, 3.5)], ["loupoli", Vector3(48, a, -16)],
				["depredador", Vector3(48, a, 16)]],
		]},
		{"name": "Los puentes de la fortaleza", "trigger": aabb(64, 72, 10, 20, -10, 10), "overlap": 1, "waves": [
			[["ninja", Vector3(80, b + 3.0, -31)], ["ninja", Vector3(86, b, -24)], ["ninja", Vector3(98, b, 8)],
				["ninja", Vector3(98, b, -8)], ["calavera", Vector3(85, b + 6.0, 6)]],
			[["juggernaut", Vector3(104, b, 0)], ["ninja", Vector3(106, b + 5.0, 8)], ["depredador", Vector3(96, b, -10)],
				["depredador", Vector3(96, b, 10)], ["ninja", Vector3(86, b, -34)]],
			[["ninja", Vector3(108, b, -10)], ["ninja", Vector3(108, b, 10)], ["ninja", Vector3(94, b, 0)],
				["ninja", Vector3(72, b, 6)], ["ejecutor", Vector3(80, b + 3.0, -31)], ["calavera", Vector3(100, b + 7.0, -4)]],
		]},
		{"name": "EL SAMURÁI INFERNAL", "trigger": aabb(118, 128, 10, 24, -10, 10), "overlap": 0, "final": true, "boss": true,
			"waves": [[["samurai", THRONE + Vector3(5.5, 1.1, 0)]]]},
	]
	_add_ronin(encounters[-1])
	exit_area = aabb(160, 172, 10, 22, -57, -48)
	nav_areas = [aabb(-164, 183, -3, 30, -59, 47)]
	route = [
		{"p": Vector3(-140, 0, 0)}, {"p": Vector3(-128, 0, 0)}, {"p": Vector3(-116, 0, 0)}, {"p": Vector3(-98, 0, 0)},
		{"p": Vector3(-60, 0, 0)}, {"p": Vector3(-48, 0, 0)}, {"p": Vector3(-36, 0, 0)}, {"p": Vector3(-12, 0, 0)},
		{"p": Vector3(10, 0, 0)}, {"p": Vector3(31, 0, 0)}, {"p": Vector3(50, 0, 0)}, {"p": Vector3(66, 0, 0)},
		{"p": Vector3(90, 0, 0)}, {"p": Vector3(110, 0, 0)}, {"p": Vector3(140, 0, 0)}, {"p": Vector3(158, 0, -14)},
		{"p": Vector3(166, 0, -22)}, {"p": Vector3(166, 0, -38), "wait": 3.0}, {"p": Vector3(166, 0, -53)},
	]
	alt_routes = [
		{"name": "jardines interiores (cruce de los pasillos)", "start": Vector3(-34, a, 18), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-14, 0, 18)}, {"p": Vector3(-12, 0, 10)}, {"p": Vector3(-12, 0, -10)}, {"p": Vector3(-12, 0, -18)},
			{"p": Vector3(-25, 0, -18)}], "min_y": T2 - 0.5},
		{"name": "islote norte por los puentes estrechos", "start": Vector3(68, b, -6), "yaw": PI / 4.0, "points": [
			{"p": Vector3(72, 0, -10)}, {"p": Vector3(79, 0, -22)}, {"p": Vector3(87, 0, -22)}, {"p": Vector3(94, 0, -13)},
			{"p": Vector3(100, 0, -6)}], "min_y": T3 - 0.5},
		{"name": "escalinata de la terraza subiendo en diagonal", "start": Vector3(-60, 0.1, 5), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-36, 0, 2.5)}], "min_y": T2 - 0.5},
		{"name": "escalinata de los puentes subiendo en diagonal", "start": Vector3(49.5, T2 + 0.1, -5), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(70, 0, -2.5)}], "min_y": T3 - 0.5},
		{"name": "camino de ronda de la muralla norte", "start": Vector3(-91, g, -41.9), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-84, 0, -41.9)}, {"p": Vector3(-76.2, 0, -41.9)}, {"p": Vector3(-74.5, 0, -45.5)}, {"p": Vector3(-60, 0, -45.5)}],
			"min_y": 7.5},
	]
	wallrun_checks = [
		{"name": "muralla norte del patio", "p": Vector3(-70, g, -40.0), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro del jardín sur", "p": Vector3(-30, a, 41.5), "dir": Vector3(1, 0, 0.45)},
		{"name": "muro del salón ceremonial", "p": Vector3(16, a, -41.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "pared de la sala del trono", "p": Vector3(128, b, -20.0), "dir": Vector3(1, 0, -0.45)},
	]
