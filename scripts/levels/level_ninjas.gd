class_name LevelNinjas
extends LevelJapan
## NIVEL 4 · EL CAMINO DE LOS MIL NINJAS. Templos japoneses abandonados en lo alto de una
## montaña, tomados por los seguidores del Samurái infernal. De oeste a este:
##   A. Paso de la montaña (inicio): gran torii, linternas de piedra y el abismo al sur.
##   B. Jardín de piedra destruido: grava rastrillada rota, árboles muertos de hojas rojas,
##      un santuario recorrible, muros para correr y una torre de vigilancia con puente
##      colgante (ruta alternativa hasta lo alto de la escalinata).
##   C. Gran escalinata de piedra entre muros para correr, con torii a la entrada.
##   D. Explanada del templo principal (a 8 m): templo de doble tejado recorrible por dentro,
##      pagoda de cinco pisos, torres de vigilancia con ninjas y estatuas demoníacas.
##   E. Los puentes del precipicio: puente principal de madera y, como alternativa, dos
##      puentes colgantes por un islote de roca con un santuario.
##   F. Patio de la puerta de la fortaleza: estatuas, estandartes, torres y la gran puerta
##      que se abre al vencer a su guardia.

const TOP := 8.0


func build() -> void:
	level_id = "nivel4"
	title = "NIVEL 4 · EL CAMINO DE LOS MIL NINJAS"
	subtitle = "Templos de la montaña tomados por los seguidores del Samurái"
	player_start = Vector3(-152, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -15.0
	japan_palette()
	setup_environment(Color(0.03, 0.005, 0.01), Color(0.55, 0.1, 0.05), Color(0.03, 0.01, 0.01),
		Color(0.52, 0.5, 0.6), 0.6, Color(0.12, 0.04, 0.05), 0.009, Color(0.85, 0.62, 0.62), 0.5, Vector3(-35, -60, 0))
	_backdrop()
	_zone_paso()
	_zone_jardin()
	_zone_escalinata()
	_zone_templo()
	_zone_puentes()
	_zone_puerta()
	_gameplay()


# ------------------------------------------------------------------ fondo

func _backdrop() -> void:
	mountains(Vector3(0, 0, 0), 260.0, 18, 4, -40.0)
	abyss(-170, 180, 20, 120)
	abyss(50, 96, -60, 20)
	abyss(-170, 180, -120, -60, -60.0)


# ------------------------------------------------------------------ A · paso de la montaña

func _zone_paso() -> void:
	ground(-164, -112, -18, 18, 0.0, 3.0, "stone")
	cliff(Vector2(-166, -20), Vector2(-112, -20), -2.0, 26.0, 1, 8.0)
	cliff(Vector2(-166, -20), Vector2(-166, 20), -2.0, 26.0, 2, 8.0)
	# borde del precipicio: barandilla de piedra con pilarcillos (no deja caer sin querer)
	for x in range(-160, -112, 4):
		box(Vector3(0.5, 1.0, 0.5), Kit.at(Vector3(x, 0.5, 17.4)), M["stone"], 1)
	box(Vector3(48.0, 0.3, 0.4), Kit.at(Vector3(-136, 1.05, 17.4)), M["stone"], 1)
	col_box(Vector3(-136, 0.6, 17.4), Vector3(48, 1.2, 0.5))
	torii(Vector3(-140, 0, 0), 11.0, 11.0, 90.0)
	torii(Vector3(-122, 0, 0), 8.0, 8.5, 90.0, "lacquer_black")
	for x in range(-156, -114, 8):
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, 0, s * 7.0), 1.0)
	oni_statue(Vector3(-148, 0, -13), 4.0, 0.0)
	dead_tree(Vector3(-130, 0, 13), 7.0, 1, true)
	rubble(Vector3(-118, 0, -14), 2.5, 8, 2, "stone")
	banner(Vector3(-126, 0, -11), 6.0, 90.0)
	banner(Vector3(-126, 0, 11), 6.0, 90.0, "cloth_red", Color(0.1, 0.1, 0.1))


# ------------------------------------------------------------------ B · jardín destruido

func _zone_jardin() -> void:
	ground(-112, -58, -28, 26, 0.0, 3.0, "earth")
	jwall(Vector2(-112, -28), Vector2(-58, -28), 0, 7.0, {"wallrun": true})
	cliff(Vector2(-112, -34), Vector2(-56, -34), -2.0, 30.0, 3, 8.0)
	# muro sur con un hueco por el que se ve el abismo
	jwall(Vector2(-112, 26), Vector2(-90, 26), 0, 4.5, {"mat": "wood_light"})
	jwall(Vector2(-80, 26), Vector2(-58, 26), 0, 4.5, {"mat": "wood_light"})
	col_box(Vector3(-85, 0.6, 26), Vector3(10, 1.2, 0.6))
	box(Vector3(10, 1.2, 0.6), Kit.at(Vector3(-85, 0.6, 26)), M["stone"], 1)
	rock_garden(-86, -62, -12, 8, 0.0, 3)
	for p: Vector3 in [Vector3(-104, 0, 10), Vector3(-66, 0, -20), Vector3(-92, 0, 18), Vector3(-60, 0, 14)]:
		dead_tree(p, randf_range(7.0, 9.0), int(p.x), true)
	# santuario recorrible al norte del jardín
	hall(-104, -90, -24, -14, 0.0, 4.5, {"s": [0.0], "e": [0.0]}, {"podium": 1.0, "roof_h": 3.4})
	stone_lantern(Vector3(-100, 0, -8), 1.1)
	stone_lantern(Vector3(-94, 0, -8), 1.1)
	oni_statue(Vector3(-109, 0, -9), 4.5, -90.0)
	# estanque seco con puente de piedra roto
	rubble(Vector3(-74, 0, 18), 3.0, 10, 4, "stone")
	brazier(Vector3(-80, 0, -2))
	# torre de vigilancia y puente colgante hasta la cornisa de la escalinata
	watchtower(Vector3(-66, 0, 18), 5.0, 5.0, -90.0)
	rope_bridge(Vector3(-63.3, 5.0, 18), Vector3(-54, 5.0, 18))
	platform(Vector3(-50, 2.5, 18), Vector3(8, 5, 8), "stone", "stone_dark")
	wood_steps(Vector3(-49.8, 5.0, 18), 3.0, 2.2, -90.0)
	smoke(Vector3(-84, 0.5, 22), 2.0, 6, Color(0.15, 0.06, 0.05, 0.4), 1.2)


# ------------------------------------------------------------------ C · gran escalinata

func _zone_escalinata() -> void:
	ground(-60, -45.5, -9, 9, 0.0, 3.0, "stone")
	stone_steps(Vector3(-58, 0, 0), TOP, 14.0, -90.0)
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(-60, s * 9.5), Vector2(-40, s * 9.5), 0, 12.0, {"wallrun": true, "mat": "plaster"})
	torii(Vector3(-59, 0, 0), 12.0, 10.0, 90.0)
	for x in [-54, -50]:
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, (x + 58) * 0.64, s * 7.6), 0.9)


# ------------------------------------------------------------------ D · explanada del templo

func _zone_templo() -> void:
	ground(-45.5, 50, -40, 40, TOP, 10.0, "stone")
	jwall(Vector2(-40, -40), Vector2(50, -40), TOP, 7.0, {"wallrun": true})
	cliff(Vector2(-46, -46), Vector2(50, -46), TOP - 2.0, 24.0, 5, 8.0)
	# cara del acantilado bajo la explanada (se ve desde el jardín y los puentes)
	cliff(Vector2(-46, 9), Vector2(-46, 13.5), -4.0, 12.0, 6, 3.0)
	cliff(Vector2(-46, 22.5), Vector2(-46, 40), -4.0, 12.0, 12, 3.0)
	cliff(Vector2(-46, -40), Vector2(-46, -10), -4.0, 12.0, 7, 3.0)
	cliff(Vector2(50, 6), Vector2(50, 40), -30.0, 37.0, 8, 3.0)
	cliff(Vector2(50, -40), Vector2(50, -6), -30.0, 37.0, 9, 3.0)
	# templo principal de doble tejado (se atraviesa por dentro)
	hall(0, 26, -12, 12, TOP, 6.5, {"w": [0.0], "e": [0.0], "s": [-6.0, 6.0]}, {"podium": 1.2, "second_roof": true})
	for s: float in [-1.0, 1.0]:
		oni_statue(Vector3(-10, TOP, s * 9.0), 4.5, -90.0)
		stone_lantern(Vector3(-6, TOP, s * 5.0), 1.2)
		banner(Vector3(30, TOP, s * 15.0), 7.0, 90.0, "cloth_red" if s > 0 else "cloth_black")
	# pagoda de cinco pisos (sus paredes sirven para correr)
	pagoda(Vector3(-20, TOP, 26), 5, 11.0, 4.5, true)
	# torres de vigilancia
	watchtower(Vector3(-30, TOP, -28), 5.0, 5.0, 0.0)
	watchtower(Vector3(38, TOP, -28), 5.0, 5.0, 0.0)
	watchtower(Vector3(38, TOP, 28), 5.0, 5.0, 180.0)
	# jardín del templo: árboles, rocas y un brasero
	rock_garden(4, 24, 18, 34, TOP, 7)
	dead_tree(Vector3(-2, TOP, 30), 8.0, 11, true)
	dead_tree(Vector3(28, TOP, -22), 7.0, 12, true)
	brazier(Vector3(-28, TOP, 6))
	brazier(Vector3(-28, TOP, -6))
	for x in [10, 20]:
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, TOP, s * 16.0), 1.0)
	torii(Vector3(44, TOP, 0), 9.0, 9.0, 90.0)


# ------------------------------------------------------------------ E · puentes del precipicio

func _zone_puentes() -> void:
	wood_bridge(Vector3(50, TOP, 0), Vector3(96, TOP, 0), 5.0, true)
	# islote de roca con un santuario y los puentes colgantes
	var isl := Vector3(73, TOP, -27)
	platform(isl - Vector3(0, 10, 0), Vector3(16, 20, 14), "rock", "stone_dark")
	add(Kit.rock(9.0, 3), Transform3D(Basis().scaled(Vector3(1.0, 2.2, 0.9)), isl - Vector3(0, 24, 0)), M["rock"], 0)
	hall(69, 77, -33, -27, TOP, 3.8, {"s": [0.0]}, {"podium": 0.5, "inner_cols": false, "roof_h": 2.6})
	stone_lantern(Vector3(67, TOP, -22), 0.9)
	stone_lantern(Vector3(79, TOP, -22), 0.9)
	rope_bridge(Vector3(50, TOP, -24), Vector3(65, TOP, -24))
	rope_bridge(Vector3(81, TOP, -24), Vector3(96, TOP, -24))
	# pilares de roca del precipicio
	for p: Vector3 in [Vector3(62, -20, 22), Vector3(86, -24, 20), Vector3(58, -30, -50)]:
		add(Kit.rock(7.0, int(p.x) % 8), Transform3D(Basis().scaled(Vector3(1.0, 3.0, 1.0)), p), M["rock"], 0)
	for x in [56, 90]:
		paper_lantern(Vector3(x, TOP + 3.0, 0), Color(1.0, 0.15, 0.05), 1.0)
	smoke(Vector3(73, -6, 0), 6.0, 8, Color(0.25, 0.06, 0.03, 0.35), 2.5)


# ------------------------------------------------------------------ F · puerta de la fortaleza

func _zone_puerta() -> void:
	ground(96, 152, -36, 36, TOP, 10.0, "stone")
	cliff(Vector2(96, 6), Vector2(96, 36), -30.0, 37.0, 10, 3.0)
	cliff(Vector2(96, -36), Vector2(96, -6), -30.0, 37.0, 11, 3.0)
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(100, s * 36), Vector2(150, s * 36), TOP, 8.0, {"wallrun": true})
		jwall(Vector2(150, s * 9.2), Vector2(150, s * 36), TOP, 12.0, {"mat": "plaster", "t": 1.2})
		oni_statue(Vector3(118, TOP, s * 14.0), 5.5, -90.0)
		oni_statue(Vector3(138, TOP, s * 14.0), 5.5, -90.0)
		for x in [106, 128, 144]:
			banner(Vector3(x, TOP, s * 22.0), 8.0, 90.0, "cloth_black" if x != 128 else "cloth_red")
		watchtower(Vector3(112, TOP, s * 28.0), 5.0, 5.0, 0.0 if s < 0 else 180.0)
	brazier(Vector3(128, TOP, 11), 1.3)
	brazier(Vector3(128, TOP, -11), 1.3)
	for x in range(102, 148, 9):
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, TOP, s * 6.5), 1.0)
	fortress_gate(Vector3(150.6, TOP, 0), 14.0, 11.0, 90.0)
	ground(151, 170, -8, 8, TOP, 10.0, "stone")
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(151, s * 8.4), Vector2(170, s * 8.4), TOP, 10.0, {"mat": "plaster"})
	jwall(Vector2(170, -8.4), Vector2(170, 8.4), TOP, 10.0, {"mat": "plaster"})
	add(Kit.bbox(Vector3(19, 0.5, 17), 0.0), Kit.at(Vector3(160.5, TOP + 10.2, 0)), M["tile"], 0)
	glow_light(Vector3(162, TOP + 4.0, 0), Color(1.0, 0.1, 0.05), 14.0, 2.0)
	embers(Vector3(162, TOP + 0.5, 0), Vector3(6, 0.2, 6), 16, Color(1.0, 0.25, 0.05))


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	var T := TOP + 0.1
	checkpoints = [
		{"area": aabb(-112, -104, -2, 10, -24, 24), "pos": Vector3(-110, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-44, -34, 6, 20, -30, 30), "pos": Vector3(-40, T, 0), "yaw": -PI / 2.0},
		{"area": aabb(36, 48, 6, 20, -20, 20), "pos": Vector3(42, T, -6), "yaw": -PI / 2.0},
		{"area": aabb(98, 108, 6, 20, -30, 30), "pos": Vector3(102, T, 0), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "Jardín de piedra: los primeros ninjas", "trigger": aabb(-108, -96, -2, 12, -20, 22), "overlap": 1, "waves": [
			[["ninja", Vector3(-70, 0.1, -6)], ["ninja", Vector3(-74, 0.1, 12)], ["condenado", Vector3(-64, 0.1, 2)],
				["condenado", Vector3(-66, 0.1, -12)]],
			[["ninja", Vector3(-66, 5.1, 18)], ["ninja", Vector3(-92, 1.1, -10)], ["desgarrador", Vector3(-62, 0.1, -16)],
				["desgarrador", Vector3(-62, 0.1, 6)]],
		]},
		{"name": "El templo de la montaña", "trigger": aabb(-44, -30, 6, 20, -30, 30), "overlap": 1, "waves": [
			[["ninja", Vector3(-30, T + 5.0, -28)], ["ninja", Vector3(-14, T, 18)], ["ninja", Vector3(30, T, -18)],
				["condenado", Vector3(-4, T, -20)], ["condenado", Vector3(-4, T, 20)]],
			[["ninja", Vector3(38, T + 5.0, -28)], ["ninja", Vector3(38, T + 5.0, 28)], ["loupoli", Vector3(20, T, 24)],
				["depredador", Vector3(12, T, -24)]],
			[["ninja", Vector3(13, T + 1.3, 0)], ["ninja", Vector3(40, T, 10)], ["ninja", Vector3(40, T, -10)],
				["calavera", Vector3(10, T + 8.0, -24)], ["ejecutor", Vector3(-30, T + 5.0, -28)]],
		]},
		{"name": "Los puentes del precipicio", "trigger": aabb(40, 50, 6, 20, -30, 12), "overlap": 1, "waves": [
			[["ninja", Vector3(68, T, -22)], ["ninja", Vector3(78, T, -22)], ["ninja", Vector3(102, T, 6)],
				["ninja", Vector3(102, T, -6)]],
			[["calavera", Vector3(73, T + 6.0, 0)], ["calavera", Vector3(80, T + 8.0, -12)], ["ninja", Vector3(104, T, -20)]],
		]},
		{"name": "La puerta de la fortaleza", "trigger": aabb(98, 112, 6, 20, -30, 30), "overlap": 2, "final": true, "waves": [
			[["ninja", Vector3(132, T, -8)], ["ninja", Vector3(132, T, 8)], ["ninja", Vector3(140, T, -24)],
				["ninja", Vector3(140, T, 24)], ["condenado", Vector3(124, T, -26)], ["condenado", Vector3(124, T, 26)]],
			[["ninja", Vector3(112, T + 5.0, -28)], ["ninja", Vector3(112, T + 5.0, 28)], ["juggernaut", Vector3(140, T, 0)],
				["desgarrador", Vector3(130, T, -18)], ["desgarrador", Vector3(130, T, 18)]],
			[["ninja", Vector3(144, T, -14)], ["ninja", Vector3(144, T, 14)], ["ninja", Vector3(124, T, -10)],
				["ninja", Vector3(124, T, 10)], ["ejecutor", Vector3(112, T + 5.0, 28)]],
		]},
	]
	exit_area = aabb(156, 170, 6, 18, -8, 8)
	nav_areas = [aabb(-165, 171, -3, 26, -41, 37)]
	route = [
		{"p": Vector3(-140, 0, 0)}, {"p": Vector3(-112, 0, 0)}, {"p": Vector3(-60, 0, 0)}, {"p": Vector3(-44, 0, 0)},
		{"p": Vector3(-6, 0, 0)}, {"p": Vector3(13, 0, 0)}, {"p": Vector3(34, 0, 0)}, {"p": Vector3(50, 0, 0)},
		{"p": Vector3(96, 0, 0)}, {"p": Vector3(120, 0, 0)}, {"p": Vector3(144, 0, 0), "wait": 3.0}, {"p": Vector3(162, 0, 0)},
	]
	alt_routes = [
		{"name": "torre del jardín, puente colgante y cornisa", "start": Vector3(-80, 0.1, 18), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-76, 0, 18)}, {"p": Vector3(-68.6, 0, 18)}, {"p": Vector3(-63, 0, 18)}, {"p": Vector3(-54, 0, 18)},
			{"p": Vector3(-50, 0, 18)}, {"p": Vector3(-42, 0, 18)}], "min_y": TOP - 0.5},
		{"name": "interior del santuario del jardín", "start": Vector3(-97, 0.1, -4), "yaw": 0.0, "points": [
			{"p": Vector3(-97, 0, -8)}, {"p": Vector3(-97, 0, -19)}, {"p": Vector3(-89.5, 0, -19)}],
			"min_y": 0.5},
		{"name": "islote del precipicio por los puentes colgantes", "start": Vector3(44, T, -24), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(50, 0, -24)}, {"p": Vector3(65, 0, -24)}, {"p": Vector3(73, 0, -23)}, {"p": Vector3(81, 0, -24)},
			{"p": Vector3(96, 0, -24)}, {"p": Vector3(104, 0, -20)}], "min_y": TOP - 0.5},
		{"name": "gran escalinata subiendo en diagonal", "start": Vector3(-70, 0.1, -6.5), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-40, 0, -3)}], "min_y": TOP - 0.5},
		{"name": "torre de vigilancia del templo", "start": Vector3(38, T, -14), "yaw": 0.0, "points": [
			{"p": Vector3(38, 0, -18)}, {"p": Vector3(38, 0, -25)}, {"p": Vector3(38, 0, -28)}], "min_y": TOP + 4.5},
	]
	wallrun_checks = [
		{"name": "muro norte del jardín", "p": Vector3(-104, 0.1, -25.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro de la escalinata", "p": Vector3(-62, 0.1, -7.0), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro norte del templo", "p": Vector3(-24, T, -37.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro del patio de la puerta", "p": Vector3(116, T, 33.5), "dir": Vector3(1, 0, 0.45)},
	]
