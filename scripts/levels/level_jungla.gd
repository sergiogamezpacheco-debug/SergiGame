class_name LevelJungla
extends LevelAztec
## NIVEL 6 · LA JUNGLA MALDITA. El infierno ha llegado a la superficie: una jungla enorme
## rodea las ruinas aztecas. De oeste a este:
##   A. Claro de llegada (inicio): árboles gigantes, estelas y un ídolo caído.
##   B. Los senderos: sendero principal entre un muro en ruinas (para correr) y la roca, y
##      como alternativa una cueva iluminada por hongos de jade.
##   C. El claro de los sacrificios: gran espacio abierto con una pirámide, templos en
##      ruinas cubiertos de raíces y un muro para correr.
##   D. El barranco: puente de piedra y, como alternativa, puentes colgantes por un islote.
##   E. La pirámide de la jungla: claro final con la gran pirámide y la puerta de serpientes.


func build() -> void:
	level_id = "nivel6"
	title = "MÉXICO 1 · LA JUNGLA MALDITA"
	subtitle = "El infierno ha llegado a la superficie: ruinas aztecas en la jungla"
	player_start = Vector3(-150, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -15.0
	aztec_palette()
	setup_environment(Color(0.01, 0.03, 0.015), Color(0.55, 0.2, 0.05), Color(0.02, 0.03, 0.01),
		Color(0.45, 0.55, 0.45), 0.62, Color(0.05, 0.08, 0.04), 0.011, Color(0.95, 0.72, 0.5), 0.6, Vector3(-40, -50, 0))
	_terrain()
	_zone_llegada()
	_zone_senderos()
	_zone_claro()
	_zone_barranco()
	_zone_piramide()
	_gameplay()


# ------------------------------------------------------------------ terreno y límites

func _terrain() -> void:
	ground(-166, 17, -46, 46, 0.0, 2.0, "moss")
	ground(41, 162, -46, 46, 0.0, 2.0, "moss")
	# límites: paredes de roca cubiertas de jungla
	cliff(Vector2(-168, -46), Vector2(-168, 46), -1.0, 22.0, 1)
	cliff(Vector2(164, -46), Vector2(164, 46), -1.0, 22.0, 2)
	for s: float in [-1.0, 1.0]:
		cliff(Vector2(-166, s * 48), Vector2(15, s * 48), -1.0, 20.0, 3 + int(s))
		cliff(Vector2(43, s * 48), Vector2(162, s * 48), -1.0, 20.0, 6 + int(s))
	mountains(Vector3(0, 0, 0), 260.0, 16, 4, -20.0)
	# caminos de tierra pisada sobre el musgo
	for seg in [[-166, 17, -5, 5], [41, 150, -4, 4], [60, 150, 16, 24]]:
		add(Kit.bbox(Vector3(seg[1] - seg[0], 0.04, seg[3] - seg[2]), 0.0), Kit.at(Vector3((seg[0] + seg[1]) * 0.5, 0.02, (seg[2] + seg[3]) * 0.5)), M["earth"], 1)
	# árboles gigantes repartidos por el borde (forman el muro verde de la jungla)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i in 26:
		var x := lerpf(-160.0, 156.0, i / 25.0)
		if x > 12.0 and x < 46.0:
			continue
		for s: float in [-1.0, 1.0]:
			giant_tree(Vector3(x + rng.randf_range(-3, 3), 0, s * rng.randf_range(38.0, 43.0)), rng.randf_range(20.0, 28.0), i * 2 + int(s))


# ------------------------------------------------------------------ A · llegada

func _zone_llegada() -> void:
	undergrowth(-164, -112, -36, 36, 0.0, 40, 1)
	for p: Vector3 in [Vector3(-146, 0, -14), Vector3(-130, 0, 16), Vector3(-122, 0, -24), Vector3(-156, 0, 22)]:
		giant_tree(p, 24.0, int(p.x))
	for k in 4:
		stela(Vector3(-140 + k * 7, 0, -8 - (k % 2) * 3), 90.0 + k * 8.0, 3.5 + k % 2)
	# ídolo derribado de lado
	var b := Basis(Vector3.FORWARD, 1.3)
	add(LowPoly.block(Vector3(3.0, 6.5, 3.0), 0.3), Transform3D(b, Vector3(-128, 1.5, 6)), M["aztec"], 0)
	add(LowPoly.block(Vector3(1.6, 1.6, 1.4), 0.25), Transform3D(b, Vector3(-122, 1.2, 6)), M["plaster"], 1)
	col_box(Vector3(-126, 1.5, 6), Vector3(8, 3, 3))
	ruin_column(Vector3(-118, 0, -12), 7.0, true, 2)
	ruin_column(Vector3(-118, 0, 12), 7.0, false, 3)
	brazier(Vector3(-114, 0, -6), 1.0)
	brazier(Vector3(-114, 0, 6), 1.0)


# ------------------------------------------------------------------ B · senderos

func _zone_senderos() -> void:
	# muro norte en ruinas para correr y roca entre el sendero y la cueva
	aztec_wall(Vector2(-104, 8.5), Vector2(-66, 8.5), 0.0, 6.0, {"wallrun": true})
	cave(Vector3(-104, 0, -19), Vector3(-66, 0, -19), 8.0, 6.0, 11)
	roots(Vector3(-98, 6.0, 8.5), Vector3(-94, 0, 4.5), 1.0, 1)
	roots(Vector3(-78, 6.0, 8.5), Vector3(-74, 0, 5.0), 1.0, 2)
	for x in [-100.0, -86.0, -72.0]:
		giant_tree(Vector3(x, 0, 16), 22.0, int(x) + 40)
	undergrowth(-104, -66, 10, 34, 0.0, 26, 2)
	undergrowth(-104, -66, -6, 6, 0.0, 8, 3)
	ruin_column(Vector3(-90, 0, -5.5), 5.0, true, 7)
	stela(Vector3(-82, 0, 5.5), 180.0, 3.0)
	fire(Vector3(-84, 0.3, -19), 0.8, 10)
	glow_light(Vector3(-85, 3.0, 0), Color(1.0, 0.4, 0.1), 16.0, 1.0)


# ------------------------------------------------------------------ C · claro de los sacrificios

func _zone_claro() -> void:
	step_pyramid(Vector3(-24, 0, 22), 30.0, 2, "aztec", 180.0)
	aztec_wall(Vector2(-52, -22), Vector2(-20, -22), 0.0, 7.0, {"wallrun": true})
	temple_ruin(Vector3(4, 0, -16), 14.0, 10.0, 5.0, 0.0, 21)
	temple_ruin(Vector3(-44, 0, -10), 12.0, 9.0, 4.0, 90.0, 22)
	for p: Vector3 in [Vector3(-10, 0, -10), Vector3(-2, 0, 12), Vector3(12, 0, 8)]:
		ruin_column(p, 6.5, int(p.x) % 2 == 0, int(p.z))
	idol(Vector3(-24, 0, -34), 8.0, 0.0)
	giant_tree(Vector3(-56, 0, -32), 26.0, 31)
	giant_tree(Vector3(10, 0, 30), 24.0, 32)
	undergrowth(-60, 14, -38, 38, 0.0, 30, 4)
	for p: Vector3 in [Vector3(-34, 0, -6), Vector3(-14, 0, -6)]:
		brazier(p, 1.2)
	embers(Vector3(-24, 1.0, -10), Vector3(14, 0.5, 10), 18, Color(1.0, 0.45, 0.1))


# ------------------------------------------------------------------ D · barranco

func _zone_barranco() -> void:
	abyss(14, 44, -60, 60, -45.0)
	cliff(Vector2(15.5, -46), Vector2(15.5, 46), -40.0, 39.5, 41, 5.0)
	cliff(Vector2(42.5, -46), Vector2(42.5, 46), -40.0, 39.5, 42, 5.0)
	stone_bridge(Vector3(16, 0, 0), Vector3(42, 0, 0), 6.0)
	# islote con santuario y puentes colgantes (ruta alternativa)
	ground(25, 33, -27, -17, 0.0, 30.0, "moss")
	cliff(Vector2(29, -27), Vector2(29, -17), -40.0, 39.5, 43, 7.0)
	rope_bridge(Vector3(17, 0, -22), Vector3(25.2, 0, -22))
	rope_bridge(Vector3(32.8, 0, -22), Vector3(41, 0, -22))
	stela(Vector3(29, 0, -25), 0.0, 3.5)
	brazier(Vector3(29, 0, -19.5), 0.8)
	roots(Vector3(18, 0, 8), Vector3(40, 0, 10), 5.0, 9)
	glow_light(Vector3(29, -12, 0), Color(1.0, 0.25, 0.05), 30.0, 1.2)


# ------------------------------------------------------------------ E · pirámide de la jungla

func _zone_piramide() -> void:
	step_pyramid(Vector3(105, 0, -14), 46.0, 3, "aztec", 0.0)
	for s: float in [-1.0, 1.0]:
		brazier(Vector3(105 + s * 12, 0, 13), 1.3)
	temple_ruin(Vector3(66, 0, -26), 12.0, 9.0, 5.0, 90.0, 51)
	temple_ruin(Vector3(78, 0, 32), 14.0, 9.0, 5.0, 0.0, 52)
	aztec_wall(Vector2(110, 34), Vector2(136, 34), 0.0, 7.0, {"wallrun": true})
	for p: Vector3 in [Vector3(60, 0, 8), Vector3(92, 0, 22), Vector3(122, 0, 24), Vector3(140, 0, -24)]:
		ruin_column(p, 7.0, int(p.x) % 3 == 0, int(p.x))
	giant_tree(Vector3(56, 0, 26), 25.0, 61)
	giant_tree(Vector3(142, 0, 36), 26.0, 62)
	giant_tree(Vector3(146, 0, -34), 24.0, 63)
	undergrowth(46, 160, -40, 40, 0.0, 34, 5)
	idol(Vector3(84, 0, 12), 6.0, 0.0)
	idol(Vector3(126, 0, 12), 6.0, 0.0)
	stone_gate(Vector3(150, 0, 12), 12.0, 10.0, -90.0)
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(151, 12 + s * 8.5), Vector2(162, 12 + s * 8.5), 0.0, 10.0, {})
	glow_light(Vector3(140, 4.0, 12), Color(1.0, 0.3, 0.06), 16.0, 1.2)


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	checkpoints = [
		{"area": aabb(-112, -104, -2, 10, -10, 10), "pos": Vector3(-108, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-62, -54, -2, 10, -12, 12), "pos": Vector3(-58, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(44, 54, -2, 10, -10, 10), "pos": Vector3(48, 0.1, 0), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "Emboscada en el sendero", "trigger": aabb(-108, -98, -2, 10, -6, 7), "overlap": 1, "waves": [
			[["desgarrador", Vector3(-78, 0.1, 2)], ["desgarrador", Vector3(-72, 0.1, -3)], ["condenado", Vector3(-70, 0.1, 4)]],
			[["loupoli", Vector3(-86, 0.1, -19)], ["condenado", Vector3(-68, 0.1, -2)], ["calavera", Vector3(-80, 7.0, 0)]],
		]},
		{"name": "El claro de los sacrificios", "trigger": aabb(-62, -50, -2, 12, -20, 20), "overlap": 1, "waves": [
			[["condenado", Vector3(-30, 0.1, -12)], ["condenado", Vector3(-14, 0.1, -14)], ["condenado", Vector3(2, 0.1, 2)],
				["calavera", Vector3(-20, 9.0, 0)]],
			[["depredador", Vector3(16, 0.1, -16)], ["depredador", Vector3(-6, 0.1, 18)], ["ejecutor", Vector3(-24, 6.5, 18)],
				["desgarrador", Vector3(-40, 0.1, 22)]],
			[["loupoli", Vector3(6, 0.1, 8)], ["calavera", Vector3(-24, 12.0, 10)], ["condenado", Vector3(-56, 0.1, -16)],
				["condenado", Vector3(-4, 0.1, -28)]],
		]},
		{"name": "Las ruinas del barranco", "trigger": aabb(42, 54, -2, 12, -10, 10), "overlap": 1, "waves": [
			[["loupoli", Vector3(70, 0.1, -10)], ["desgarrador", Vector3(74, 0.1, 6)], ["desgarrador", Vector3(76, 0.1, -4)],
				["calavera", Vector3(66, 8.0, 0)]],
		]},
		{"name": "La pirámide de la jungla", "trigger": aabb(80, 96, -2, 14, 8, 30), "overlap": 2, "final": true, "waves": [
			[["condenado", Vector3(118, 0.1, 18)], ["condenado", Vector3(90, 0.1, 22)], ["condenado", Vector3(130, 0.1, -2)],
				["depredador", Vector3(140, 0.1, 18)], ["depredador", Vector3(70, 0.1, 14)], ["calavera", Vector3(105, 14.0, 10)]],
			[["loupoli", Vector3(126, 0.1, 22)], ["loupoli", Vector3(78, 0.1, 18)], ["ejecutor", Vector3(105, 9.7, -8)],
				["verdugo", Vector3(140, 0.1, 6)]],
			[["depredador", Vector3(120, 0.1, 30)], ["desgarrador", Vector3(94, 0.1, 30)], ["desgarrador", Vector3(112, 0.1, 30)],
				["calavera", Vector3(90, 12.0, 0)], ["calavera", Vector3(120, 12.0, 0)], ["verdugo", Vector3(70, 0.1, 0)]],
		]},
	]
	exit_area = aabb(151, 162, -2, 10, 4, 20)
	nav_areas = [aabb(-166, 162, -3, 20, -46, 46)]
	route = [
		{"p": Vector3(-140, 0, 0)}, {"p": Vector3(-110, 0, 0)}, {"p": Vector3(-66, 0, 0)}, {"p": Vector3(-56, 0, 0)},
		{"p": Vector3(-24, 0, -4)}, {"p": Vector3(10, 0, -2)}, {"p": Vector3(42, 0, 0)}, {"p": Vector3(60, 0, 0)},
		{"p": Vector3(76, 0, 20)}, {"p": Vector3(140, 0, 20)}, {"p": Vector3(144, 0, 12), "wait": 3.0}, {"p": Vector3(156, 0, 12)},
	]
	alt_routes = [
		{"name": "cueva de los hongos de jade", "start": Vector3(-110, 0.1, -19), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-104, 0, -19)}, {"p": Vector3(-66, 0, -19)}, {"p": Vector3(-58, 0, -12)}], "min_y": -0.5},
		{"name": "pirámide del claro", "start": Vector3(-24, 0.1, -4), "yaw": 0.0, "points": [
			{"p": Vector3(-24, 0, 1)}, {"p": Vector3(-24, 0, 18.5)}], "min_y": 6.0},
		{"name": "islote del barranco por los puentes colgantes", "start": Vector3(8, 0.1, -22), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(17, 0, -22)}, {"p": Vector3(29, 0, -22)}, {"p": Vector3(41, 0, -22)}, {"p": Vector3(48, 0, -18)}], "min_y": -0.5},
		{"name": "gran pirámide subiendo en diagonal", "start": Vector3(102, 0.1, 18), "yaw": 0.0, "points": [
			{"p": Vector3(106, 0, -6)}], "min_y": 9.0},
	]
	wallrun_checks = [
		{"name": "muro en ruinas del sendero", "p": Vector3(-100, 0.1, 6.5), "dir": Vector3(1, 0, 0.45)},
		{"name": "muro del claro", "p": Vector3(-48, 0.1, -20.0), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro junto a la pirámide", "p": Vector3(114, 0.1, 32.5), "dir": Vector3(1, 0, 0.45)},
	]
