class_name LevelCapital
extends LevelCity
## JAPÓN 2 · LA CAPITAL CAÍDA. Una capital japonesa conquistada por el infierno. Solo el
## escenario: todavía no tiene enemigos (encounters lleva una única entrada vacía que abre la
## puerta final al llegar). De oeste a este:
##   A. Puerta oeste (inicio): explanada y puerta de la muralla forzada.
##   B. Barrio bajo: la avenida, dos callejones paralelos y el mercado, con casas de tejado
##      transitable. El cruce de las pasarelas (x -54) sube de la calle a los tejados y cruza
##      la avenida por arriba. Muralla norte con camino de ronda.
##   C. Gran plaza: galería elevada, oni gigante roto, salón recorrible, pagoda reventada y,
##      detrás, el barrio quemado.
##   D. El canal de fuego: puente de piedra en arco, puente de madera, puente colgante y una
##      pared para cruzarlo corriendo.
##   E. Embarcadero: casas junto al muro de la ciudad alta (los tejados llegan a su altura).
##   F. Ciudad alta (6 m): gran pagoda, jardín, salón del consejo y torres.
##   G. Explanada del castillo (10 m): torres del castillo y la puerta hacia Japón 3.

const T1 := 6.0
const T2 := 10.0


func build() -> void:
	level_id = "japon2"
	title = "JAPÓN 2 · LA CAPITAL CAÍDA"
	subtitle = "La gran capital, conquistada por el infierno"
	player_start = Vector3(-130, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -12.0
	city_palette()
	setup_environment(Color(0.05, 0.02, 0.05), Color(0.78, 0.26, 0.1), Color(0.05, 0.02, 0.02),
		Color(0.62, 0.55, 0.62), 0.72, Color(0.26, 0.09, 0.07), 0.0055, Color(1.0, 0.68, 0.48), 0.85, Vector3(-32, -128, 0))
	_backdrop()
	_ground()
	_zone_puerta_oeste()
	_zone_barrio_norte()
	_zone_barrio_sur()
	_zone_pasarelas()
	_zone_plaza()
	_zone_canal()
	_zone_embarcadero()
	_zone_ciudad_alta()
	_zone_castillo()
	_murallas()
	_gameplay()


# ------------------------------------------------------------------ fondo y suelos

func _backdrop() -> void:
	mountains(Vector3(20, 0, 0), 330.0, 16, 21, -30.0)
	_tiled_box(Vector3(20, -5.0, 0), Vector3(560, 2, 440), M["earth"], 0, 110.0)
	far_city(-120, 160, -120, -72, -4.0, 16, 1)
	far_city(-120, 160, 72, 120, -4.0, 16, 2)
	far_castle(Vector3(262, -4, -10), 1.25)


func _ground() -> void:
	ground(-142, 46, -60, 60, 0.0, 4.0, "street")
	ground(58, 80, -60, 60, 0.0, 4.0, "street")
	ground(78, 124, -60, 60, T1, 9.0, "street")
	ground(122, 168, -60, 60, T2, 13.0, "street")
	# patios de tierra y musgo entre las casas (rompen el enlosado)
	var spots := [Vector3(-92, 0, -47), Vector3(-76, 0, -48), Vector3(-60, 0, -47), Vector3(-44, 0, -48), Vector3(-28, 0, -47),
		Vector3(-78, 0, 27), Vector3(-66, 0, 38), Vector3(-90, 0, 24), Vector3(-44, 0, 47), Vector3(-24, 0, 46),
		Vector3(-10, 0, -46), Vector3(8, 0, -46), Vector3(26, 0, -45), Vector3(-8, 0, 22), Vector3(36, 0, -18), Vector3(64, 0, 4),
		Vector3(110, T1, -46), Vector3(112, T1, 14), Vector3(86, T1, 48), Vector3(116, T1, -30), Vector3(136, T2, 22), Vector3(130, T2, -16)]
	for i in spots.size():
		patch(spots[i], 5.5 + (i % 3) * 1.6, "earth" if i % 3 else "green", i, 0.04 + (i % 3) * 0.012)


func _murallas() -> void:
	castle_wall(Vector2(-104, -56), Vector2(78, -56), 0.0, 8.0, 4.0, [14.0, 134.0], 1.0, true)
	castle_wall(Vector2(-104, 56), Vector2(78, 56), 0.0, 8.0, 4.0, [], -1.0, true)
	for s: float in [-1.0, 1.0]:
		castle_wall(Vector2(78, s * 56), Vector2(122, s * 56), T1, 7.0, 4.0, [], -s, true)
		castle_wall(Vector2(122, s * 56), Vector2(150, s * 56), T2, 7.0, 4.0, [], -s, true)
		castle_wall(Vector2(-104, s * 9.5), Vector2(-104, s * 56), 0.0, 8.0, 4.0, [], -s)
		boundary(-143, 169, s * 59.5 - 0.5, s * 59.5 + 0.5, -4.0, 60.0)
	boundary(-142.5, -141.5, -60, 60, -4.0, 60.0)
	boundary(167.5, 168.5, -60, 60, -4.0, 60.0)
	for i in 9:
		ivy(Vector3(-98 + i * 19.0, 1.5, -53.8), Vector3(0, 0, 1), 5.0, 6.5, i)
		ivy(Vector3(-94 + i * 19.0, 1.5, 53.8), Vector3(0, 0, -1), 5.0, 6.5, 20 + i)


# ------------------------------------------------------------------ A · puerta oeste

func _zone_puerta_oeste() -> void:
	for s: float in [-1.0, 1.0]:
		cliff(Vector2(-140, s * 25), Vector2(-106, s * 25), -2.0, 20.0, 31 + int(s), 8.0)
	cliff(Vector2(-142, -24), Vector2(-142, 24), -2.0, 22.0, 34, 6.0)
	fortress_gate(Vector3(-104, 0, 0), 14.0, 10.0, 90.0, true)
	torii(Vector3(-122, 0, 0), 11.0, 10.0, 90.0)
	for x in [-128.0, -116.0]:
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, 0, s * 8.0), 1.1)
	banner(Vector3(-110, 0, -11), 7.0, 90.0)
	banner(Vector3(-110, 0, 11), 7.0, 90.0, "cloth_red", Color(0.1, 0.1, 0.1))
	crates(Vector3(-114, 0, -15), 20.0)
	rubble(Vector3(-108, 0, 5), 2.5, 8, 3, "stone_dark", false)
	fissure(Vector3(-120, 0, 12), Vector3(-108, 0, -7), 1.0, 1)
	dead_tree(Vector3(-132, 0, 13), 8.0, 21, true)
	bamboo(Vector3(-133, 0, -13), 9, 2.5, 1)
	weeds(-138, -110, -20, -12, 0.0, 14, 1)
	weeds(-138, -110, 12, 20, 0.0, 14, 2)


# ------------------------------------------------------------------ B · barrio bajo

func _zone_barrio_norte() -> void:
	# hilera de la avenida (fachada al sur)
	machiya(Vector3(-93, 0, -12.5), 10, 9, 2, 0.0, {"lantern": true})
	machiya(Vector3(-78.5, 0, -12.5), 11, 9, 1, 0.0, {})
	machiya(Vector3(-64, 0, -12.5), 10, 9, 2, 0.0, {"run": ["back"]})
	machiya(Vector3(-45, 0, -12.5), 10, 9, 2, 0.0, {"lantern": true, "run": ["back"]})
	machiya(Vector3(-32, 0, -12.5), 10, 9, 2, 0.0, {"burnt": true})
	# hilera del callejón (fachada al norte)
	machiya(Vector3(-92.5, 0, -25.5), 11, 9, 1, 180.0, {})
	ruin_house(Vector3(-77.5, 0, -25.5), 10, 8, 0.0, 1, true)
	machiya(Vector3(-64, 0, -25.5), 10, 9, 1, 180.0, {"lantern": true})
	machiya(Vector3(-44.5, 0, -25.5), 11, 9, 1, 180.0, {"dark": true})
	machiya(Vector3(-31, 0, -25.5), 10, 9, 2, 180.0, {"run": ["back", "right"]})
	# hilera de la muralla (fachada al sur)
	machiya(Vector3(-91, 0, -39), 10, 8, 2, 0.0, {"run": ["back"]})
	machiya(Vector3(-77, 0, -39), 10, 8, 1, 0.0, {"lantern": true})
	machiya(Vector3(-63, 0, -39), 10, 8, 1, 0.0, {})
	machiya(Vector3(-47, 0, -39), 10, 8, 1, 0.0, {"burnt": true})
	ruin_house(Vector3(-32.5, 0, -39.5), 10, 7, 180.0, 2)
	# calles
	for x in [-86.0, -71.0, -39.0]:
		lamp_post(Vector3(x, 0, -6.8), 90.0)
	lamp_post(Vector3(-70.5, 0, -31.5), -90.0)
	crates(Vector3(-85.6, 0, -18.5), 0.0)
	crates(Vector3(-38.4, 0, -32.0), 90.0)
	fissure(Vector3(-84, 0, -33), Vector3(-66, 0, -31.5), 0.9, 2)
	weeds(-100, -26, -52, -44, 0.0, 34, 3)
	for p: Vector3 in [Vector3(-84, 0, -48), Vector3(-54, 0, -46), Vector3(-36, 0, -49)]:
		dead_tree(p, 8.5, int(-p.x), true)
	bamboo(Vector3(-69, 0, -48.5), 9, 2.2, 2)
	# puente colgante de la muralla al tejado de la hilera (ruta alta)
	rope_bridge(Vector3(-77, 8.0, -53.8), Vector3(-77, 6.35, -39.2))
	ivy(Vector3(-83.4, 0.5, -12.5), Vector3(-1, 0, 0), 5.0, 3.6, 40)
	ivy(Vector3(-86.8, 0.5, -25.5), Vector3(1, 0, 0), 5.0, 3.6, 41)


func _zone_barrio_sur() -> void:
	machiya(Vector3(-92.5, 0, 12.5), 11, 9, 1, 180.0, {"lantern": true})
	machiya(Vector3(-78, 0, 12.5), 10, 9, 2, 180.0, {})
	machiya(Vector3(-64, 0, 12.5), 10, 9, 2, 180.0, {"run": ["back"]})
	machiya(Vector3(-45, 0, 12.5), 10, 9, 1, 180.0, {})
	machiya(Vector3(-32, 0, 12.5), 10, 9, 2, 180.0, {"lantern": true, "run": ["back"]})
	machiya(Vector3(-45, 0, 25.5), 10, 9, 1, 0.0, {"dark": true, "run": ["left"]})
	machiya(Vector3(-31, 0, 25.5), 10, 9, 1, 0.0, {"burnt": true})
	machiya(Vector3(-46.5, 0, 39), 10, 8, 2, 180.0, {"lantern": true})
	pagoda_ruin(Vector3(-28, 0, 42), 2, 8.0, 4)
	# mercado: puestos, pozo, gran árbol y un santuario recorrible
	hall(-96, -84, 37, 46, 0.0, 4.4, {"n": [0.0], "e": [0.0]}, {"podium": 0.8, "roof_h": 3.2, "inner_cols": false})
	roof_col(Vector3(-90, 5.7, 41.5), 15.6, 12.6, 3.2, 1.6)
	for q in [[Vector3(-90, 0, 27), 180.0, "cloth_red"], [Vector3(-82, 0, 23), 0.0, "cloth_black"], [Vector3(-74, 0, 32), 90.0, "cloth_red"],
			[Vector3(-66, 0, 24), 0.0, "cloth_red"], [Vector3(-64, 0, 32), -90.0, "cloth_black"]]:
		stall(q[0], q[1], q[2])
	dead_tree(Vector3(-79, 0, 38), 12.0, 31, true)
	brazier(Vector3(-72, 0, 25), 1.0)
	stone_lantern(Vector3(-87, 0, 32), 1.1)
	stone_lantern(Vector3(-93, 0, 32), 1.1)
	fissure(Vector3(-86, 0, 22), Vector3(-66, 0, 44), 1.3, 3)
	spikes(Vector3(-62, 0, 48), 6, 7.0, 11)
	weeds(-100, -60, 47, 53, 0.0, 18, 4)
	weeds(-58, -22, 46, 53, 0.0, 18, 5)
	for x in [-85.5, -70.5, -38.5]:
		lamp_post(Vector3(x, 0, 6.8), -90.0)
	crates(Vector3(-52.0, 0, 22.0), 0.0)
	ivy(Vector3(-50.2, 0.5, 39), Vector3(-1, 0, 0), 4.5, 6.0, 42)


## El cruce: de la calle a los tejados por escaleras y terrazas, y puente sobre la avenida.
func _zone_pasarelas() -> void:
	roof_deck(Vector3(-54.5, 6.2, -25.5), 7.4, 4.0, 0.0)
	roof_deck(Vector3(-54.5, 9.2, -14.6), 7.4, 9.4, 0.0)
	wood_steps(Vector3(-56.8, 0, -14.7), 6.2, 2.2, 0.0)
	wood_steps(Vector3(-52.6, 6.2, -23.6), 3.0, 2.2, 180.0)
	wood_bridge(Vector3(-54.5, 9.2, -10.0), Vector3(-54.5, 9.2, 10.0), 4.0, true)
	roof_deck(Vector3(-54.5, 9.2, 13.5), 7.4, 7.0, 0.0)
	rope_bridge(Vector3(-54.5, 9.2, 17.0), Vector3(-54.5, 9.2, 36.0))
	roof_deck(Vector3(-54.5, 9.2, 39.0), 6.0, 6.0, 0.0)
	wood_steps(Vector3(-70.5, 0, 39.0), 9.2, 2.4, -90.0)
	for z in [-10.0, 10.0]:
		paper_lantern(Vector3(-57.6, 11.0, z), Color(0.95, 0.2, 0.06), 1.0)
		paper_lantern(Vector3(-51.4, 11.0, z), Color(0.95, 0.2, 0.06), 1.0)
	# galería elevada a la entrada de la plaza
	covered_walkway(Vector3(-22, 7.6, -34), Vector3(-22, 7.6, 17), 5.0, 4.2)
	col_box(Vector3(-22, 12.2, -8.5), Vector3(5.6, 0.6, 51))
	for z in [-33.0, -21.0, -9.5, 9.5, 16.5]:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(-22 + s * 2.1, 3.65, z)
			add(Kit.bbox(Vector3(0.7, 7.3, 0.7), 0.06), Kit.at(p), M["lacquer"], 0)
			add(Kit.bbox(Vector3(1.1, 0.9, 1.1), 0.06), Kit.at(Vector3(p.x, 0.45, z)), M["stone_dark"], 1)
			col_box(p, Vector3(0.7, 7.3, 0.7))


# ------------------------------------------------------------------ C · gran plaza

func _zone_plaza() -> void:
	# estrado con el oni gigante partido y las grietas que salen de él
	for i in 3:
		platform(Vector3(14, 0.2 + i * 0.4, 0), Vector3(15.0 - i * 2.4, 0.4, 15.0 - i * 2.4), "stone_dark", "stone")
	oni_statue(Vector3(14, 1.2, 0), 9.0, 90.0)
	spikes(Vector3(18, 1.2, 4), 6, 8.0, 5)
	fissure(Vector3(6, 0, 5), Vector3(-15, 0, 18), 1.6, 5)
	fissure(Vector3(21, 0, -5), Vector3(38, 0, -21), 1.5, 6)
	fissure(Vector3(22, 0, 5), Vector3(40, 0, 11), 1.2, 7)
	embers(Vector3(14, 1.0, 0), Vector3(22, 0.5, 20), 22, Color(1.0, 0.4, 0.1))
	for x in [-12.0, 0.0, 28.0, 40.0]:
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, 0, s * 9.0), 1.15)
	for x in [-14.0, 42.0]:
		for s: float in [-1.0, 1.0]:
			banner(Vector3(x, 0, s * 20.0), 8.0, 90.0, "cloth_black" if s > 0 else "cloth_red")
	dead_tree(Vector3(36, 0, -17), 9.0, 41, true)
	dead_tree(Vector3(-9, 0, 23), 9.5, 42, true)
	weeds(-17, -4, 17, 26, 0.0, 14, 6)
	weeds(30, 44, -24, -13, 0.0, 14, 7)
	# lado norte: casas con el tejado al nivel de la galería
	machiya(Vector3(-8.5, 0, -31.5), 11, 9, 2, 0.0, {"lantern": true, "run": ["back"]})
	machiya(Vector3(8, 0, -31.5), 12, 9, 1, 0.0, {"dark": true})
	machiya(Vector3(25, 0, -31.5), 12, 9, 2, 0.0, {"burnt": true})
	# lado sur: salón del gremio (recorrible) y la gran pagoda reventada
	hall(-9, 13, 32, 46, 0.0, 5.0, {"n": [-5.0, 5.0], "s": [0.0]}, {"podium": 1.0, "roof_h": 4.4})
	roof_col(Vector3(2, 6.5, 39), 25.6, 17.6, 4.4, 1.6)
	pagoda_ruin(Vector3(31, 0, 36), 3, 12.0, 8)
	# barrio quemado
	ruin_house(Vector3(-10, 0, -46.5), 10, 8, 0.0, 3, true)
	ruin_house(Vector3(6, 0, -47), 11, 8, 180.0, 4)
	ruin_house(Vector3(22, 0, -46), 10, 8, 0.0, 5, true)
	watchtower(Vector3(37, 0, -48), 5.0, 5.0, 0.0)
	fissure(Vector3(-16, 0, -39), Vector3(30, 0, -39.5), 1.0, 8)
	smoke(Vector3(6, 1.0, -47), 3.0, 8, Color(0.1, 0.06, 0.06, 0.5), 2.2)
	weeds(-20, 34, -53, -51, 0.0, 14, 8)


# ------------------------------------------------------------------ D · canal de fuego

func _zone_canal() -> void:
	ground(46, 58, -60, 60, -3.0, 2.0, "ishigaki")
	lava_pool(46, 58, -53, 53, -1.7, false)
	for s: float in [-1.0, 1.0]:
		# el canal pasa bajo las murallas por una bóveda enrejada
		ground(46, 58, minf(s * 53, s * 60), maxf(s * 53, s * 60), 0.0, 3.0, "ishigaki")
		for k in 5:
			add(Kit.bbox(Vector3(0.2, 1.9, 0.2), 0.0), Kit.at(Vector3(48 + k * 2.0, -0.9, s * 52.8)), M["lacquer_black"], 1)
	for x in [45.8, 58.2]:
		for z in range(-52, 53, 8):
			if absf(z) > 5.0 and absf(z + 39.0) > 3.0 and absf(z - 40.0) > 3.0:
				add(Kit.bbox(Vector3(0.5, 0.35, 7.6), 0.05), Kit.at(Vector3(x, 0.17, z)), M["stone_dark"], 1)
	stone_arch(Vector3(45, 0, 0), Vector3(59, 0, 0), 9.0, 1.7)
	wood_bridge(Vector3(45, 0.02, -39), Vector3(59, 0.02, -39), 4.0, true)
	rope_bridge(Vector3(45, 0.05, 40), Vector3(59, 0.05, 40), 2.4)
	# pared que cruza el canal: se pasa corriendo por ella
	jwall(Vector2(35, -25.6), Vector2(65, -25.6), 0.0, 7.0, {"wallrun": true, "t": 1.0})
	box(Vector3(12, 3.0, 1.4), Kit.at(Vector3(52, -1.4, -25.6)), M["ishigaki"], 0)
	for z in [-14.0, 14.0]:
		for x in [43.5, 60.5]:
			lamp_post(Vector3(x, 0, z), 0.0 if x < 50.0 else 180.0)


# ------------------------------------------------------------------ E · embarcadero

func _zone_embarcadero() -> void:
	machiya(Vector3(71.2, 0, -43), 10, 8, 2, -90.0, {"lantern": true})
	machiya(Vector3(71.2, 0, -17.5), 9, 8, 1, -90.0, {})
	machiya(Vector3(71.2, 0, 19), 11, 8, 2, -90.0, {"lantern": true, "run": ["left"]})
	machiya(Vector3(71.2, 0, 36), 11, 8, 1, -90.0, {"dark": true})
	# muro de la ciudad alta, con dos escalinatas
	for q in [[-54.0, -8.0], [8.0, 46.4], [51.6, 54.0]]:
		var l: float = q[1] - q[0]
		var c := Vector3(77.9, 0, (q[0] + q[1]) * 0.5)
		_tiled_box(c + Vector3(0, T1 * 0.5 - 0.02, 0), Vector3(0.7, T1 - 0.04, l), M["ishigaki"], 0, 24.0)
		add(Kit.bbox(Vector3(1.0, 0.3, l), 0.04), Kit.at(c + Vector3(0, T1 - 0.1, 0)), M["stone_dark"], 0)
		run_face(c + Vector3(-0.42, 0, 0), Vector3(-1, 0, 0), l, T1)
	stone_steps(Vector3(68.4, 0, 0), T1, 14.0, -90.0)
	stone_steps(Vector3(68.4, 0, 49), T1, 4.4, -90.0)
	for s: float in [-1.0, 1.0]:
		oni_statue(Vector3(66, 0, s * 9.8), 4.0, 90.0)
	crates(Vector3(62, 0, 28), 30.0)
	crates(Vector3(65.4, 0, -36.0), 0.0)
	bamboo(Vector3(74, 0, -29.5), 7, 1.6, 3)
	fissure(Vector3(60, 0, -20), Vector3(66, 0, -6), 0.9, 9)
	weeds(59, 77, -54, -49, 0.0, 10, 9)


# ------------------------------------------------------------------ F · ciudad alta

func _zone_ciudad_alta() -> void:
	torii(Vector3(83, T1, 0), 13.0, 11.0, 90.0)
	pagoda(Vector3(101, T1, -36), 5, 12.0, 4.6, true)
	roof_col(Vector3(101, T1 + 6.2, -36), 12.8, 12.8, 2.64, 1.8)
	watchtower(Vector3(86, T1, -47), 5.0, 5.0, 0.0)
	rock_garden(104, 118, -24, -12, T1, 9)
	for p: Vector3 in [Vector3(88, T1, -20), Vector3(117, T1, -44), Vector3(114, T1, 16), Vector3(84, T1, 20)]:
		dead_tree(p, 9.0, int(p.z), true)
	bamboo(Vector3(115, T1, -50), 9, 2.2, 4)
	# salón del consejo (recorrible)
	hall(89, 109, 24, 38, T1, 5.2, {"n": [0.0], "s": [0.0], "w": [0.0]}, {"podium": 1.0, "roof_h": 4.4, "second_roof": true, "paper": "paper_red"})
	roof_col(Vector3(99, T1 + 6.7, 31), 23.6, 17.6, 4.4, 1.6)
	# torre del sur y puente colgante hasta la explanada del castillo
	watchtower(Vector3(112, T1, 48), 5.0, 5.0, -90.0)
	rope_bridge(Vector3(114.6, T1 + 5.0, 48), Vector3(123.0, T2 + 0.05, 48))
	for x in [90.0, 100.0, 110.0]:
		for s: float in [-1.0, 1.0]:
			stone_lantern(Vector3(x, T1, s * 7.5), 1.2)
	fissure(Vector3(88, T1, 9), Vector3(106, T1, -8), 1.4, 10)
	fissure(Vector3(92, T1, 42), Vector3(108, T1, 52), 1.0, 11)
	spikes(Vector3(120, T1, 34), 6, 8.0, 14)
	weeds(80, 120, -54, -50, T1, 16, 10)
	weeds(80, 100, 42, 53, T1, 14, 11)
	brazier(Vector3(86, T1, 10), 1.2)
	brazier(Vector3(86, T1, -10), 1.2)
	# muro de la explanada del castillo
	for s: float in [-1.0, 1.0]:
		var l := 54.0 - 8.0
		var c := Vector3(121.9, T1, s * 31.0)
		_tiled_box(c + Vector3(0, 1.98, 0), Vector3(0.7, 3.96, l), M["ishigaki_hot"], 0, 24.0)
		add(Kit.bbox(Vector3(1.0, 0.3, l), 0.04), Kit.at(c + Vector3(0, 3.9, 0)), M["stone_dark"], 0)
	stone_steps(Vector3(115.4, T1, 0), T2 - T1, 14.0, -90.0)


# ------------------------------------------------------------------ G · explanada del castillo

func _zone_castillo() -> void:
	castle_tower(Vector3(133, T2, -36), 11.0, 5.0, true, 3)
	castle_tower(Vector3(133, T2, 34), 11.0, 5.0, false)
	for s: float in [-1.0, 1.0]:
		samurai_statue(Vector3(138, T2, s * 13.0), 7.0, 90.0)
		banner(Vector3(128, T2, s * 14.0), 8.0, 90.0, "cloth_black")
		banner(Vector3(143, T2, s * 20.0), 8.0, 90.0, "cloth_red")
		jwall(Vector2(147, s * 9.2), Vector2(147, s * 54), T2, 11.0, {"wallrun": true, "t": 1.4})
		brazier(Vector3(142, T2, s * 8.5), 1.3)
		for x in [127.0, 135.0]:
			stone_lantern(Vector3(x, T2, s * 6.5), 1.2)
	fissure(Vector3(128, T2, -22), Vector3(142, T2, -10), 1.4, 12)
	spikes(Vector3(142, T2, -46), 7, 9.0, 17)
	dead_tree(Vector3(142, T2, 44), 9.0, 51, true)
	weeds(124, 146, 46, 53, T2, 10, 12)
	fortress_gate(Vector3(147.6, T2, 0), 14.0, 11.0, 90.0)
	# paso cubierto hacia el Templo del Samurái
	for s: float in [-1.0, 1.0]:
		jwall(Vector2(148, s * 8.4), Vector2(166, s * 8.4), T2, 10.0, {})
	jwall(Vector2(166, -8.4), Vector2(166, 8.4), T2, 10.0, {})
	add(Kit.bbox(Vector3(19, 0.5, 18), 0.0), Kit.at(Vector3(157, T2 + 10.2, 0)), M["wood"], 0)
	col_box(Vector3(157, T2 + 10.2, 0), Vector3(19, 0.5, 18))
	glow_light(Vector3(158, T2 + 4.0, 0), Color(1.0, 0.12, 0.05), 14.0, 2.0)


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	var a := T1 + 0.1
	var b := T2 + 0.1
	checkpoints = [
		{"area": aabb(-101, -94, -2, 12, -8, 8), "pos": Vector3(-98, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-18, -8, -2, 14, -26, 26), "pos": Vector3(-12, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(59, 66, -2, 14, -53, 53), "pos": Vector3(62, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(79, 88, 5, 20, -53, 53), "pos": Vector3(86, a, 3), "yaw": -PI / 2.0},
		{"area": aabb(123, 130, 9, 24, -53, 53), "pos": Vector3(126, b, 0), "yaw": -PI / 2.0},
	]
	# Sin enemigos todavía: una entrada vacía que abre la puerta final al acercarse.
	encounters = [
		{"name": "La puerta del castillo", "trigger": aabb(130, 146, 9, 24, -12, 12), "final": true, "waves": [[]]},
	]
	exit_area = aabb(152, 166, 9, 20, -8, 8)
	nav_areas = [aabb(-142, 168, -4, 32, -58, 58)]
	route = [
		{"p": Vector3(-104, 0, 0)}, {"p": Vector3(-60, 0, 0)}, {"p": Vector3(-22, 0, 0)}, {"p": Vector3(-2, 0, -11)},
		{"p": Vector3(30, 0, -11)}, {"p": Vector3(42, 0, 0)}, {"p": Vector3(62, 0, 0)}, {"p": Vector3(80, 0, 0)},
		{"p": Vector3(112, 0, 0)}, {"p": Vector3(126, 0, 0)}, {"p": Vector3(144, 0, 0), "wait": 3.0}, {"p": Vector3(158, 0, 0)},
	]
	alt_routes = [
		{"name": "de la calle a los tejados y puente sobre la avenida", "start": Vector3(-56.8, 0.1, -10), "yaw": 0.0, "points": [
			{"p": Vector3(-56.8, 0, -15)}, {"p": Vector3(-56.8, 0, -25)}, {"p": Vector3(-52.6, 0, -25.6)}, {"p": Vector3(-52.6, 0, -17.5)},
			{"p": Vector3(-54.5, 0, -11)}, {"p": Vector3(-54.5, 0, 15)}, {"p": Vector3(-54.5, 0, 38)}], "min_y": 9.0},
		{"name": "escalera del mercado a la terraza sur", "start": Vector3(-74, 0.1, 39), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-70, 0, 39)}, {"p": Vector3(-55, 0, 39)}], "min_y": 9.0},
		{"name": "tejados de la avenida hasta la galería de la plaza", "start": Vector3(-53, 9.3, -12.5), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-47, 0, -12.5)}, {"p": Vector3(-39.8, 0, -12.5), "jump": 1}, {"p": Vector3(-34, 0, -12.5)},
			{"p": Vector3(-26.8, 0, -12.5), "jump": 1}, {"p": Vector3(-22, 0, -12.5)}, {"p": Vector3(-22, 0, -30)}], "min_y": 7.4},
		{"name": "de la galería a los tejados del norte de la plaza", "start": Vector3(-22, 7.7, -31.5), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-20.2, 0, -31.5), "jump": 2}, {"p": Vector3(-9, 0, -31.5), "land": true}, {"p": Vector3(-2.6, 0, -31.5), "jump": 1},
			{"p": Vector3(8, 0, -31.5), "land": true}], "min_y": 5.5},
		{"name": "camino de ronda y puente colgante a los tejados", "start": Vector3(-93, 0.1, -52.4), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-90, 0, -52.4)}, {"p": Vector3(-75.6, 0, -52.4)}, {"p": Vector3(-74, 0, -56)}, {"p": Vector3(-77, 0, -54.6)},
			{"p": Vector3(-77, 0, -40)}], "min_y": 5.8},
		{"name": "puente de madera del canal", "start": Vector3(40, 0.1, -39), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(45, 0, -39)}, {"p": Vector3(62, 0, -39)}], "min_y": -0.2},
		{"name": "puente colgante del canal y escalinata sur", "start": Vector3(42, 0.1, 40), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(45, 0, 40)}, {"p": Vector3(61, 0, 40)}, {"p": Vector3(65, 0, 49)}, {"p": Vector3(81, 0, 49)}], "min_y": T1 - 0.5},
		{"name": "gran escalinata en diagonal", "start": Vector3(65, 0.1, -5.5), "yaw": -PI / 2.0, "points": [{"p": Vector3(80, 0, 4)}], "min_y": T1 - 0.5},
		{"name": "tejado del embarcadero a la ciudad alta", "start": Vector3(71.2, 9.4, 19), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(75, 0, 19), "jump": 1}, {"p": Vector3(81, 0, 19)}], "min_y": T1 - 0.5},
		{"name": "salón del gremio por dentro", "start": Vector3(-3, 0.1, 26), "yaw": PI, "points": [
			{"p": Vector3(-3, 0, 34)}, {"p": Vector3(2, 0, 44)}, {"p": Vector3(2, 0, 50.5)}], "min_y": -0.2},
		{"name": "salón del consejo por dentro", "start": Vector3(99, a, 17), "yaw": PI, "points": [
			{"p": Vector3(99, 0, 26)}, {"p": Vector3(95, 0, 31)}, {"p": Vector3(99, 0, 36.5)}, {"p": Vector3(99, 0, 44)}], "min_y": T1 - 0.2},
		{"name": "torre del sur y puente a la explanada del castillo", "start": Vector3(100, a, 48), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(103, 0, 48)}, {"p": Vector3(112, 0, 48)}, {"p": Vector3(126, 0, 48)}], "min_y": T2 - 0.5},
		{"name": "casa quemada por dentro", "start": Vector3(-81.0, 0.1, -20.0), "yaw": 0.0, "points": [
			{"p": Vector3(-81.0, 0, -28.0)}], "min_y": -0.2},
	]
	wallrun_checks = [
		{"name": "muralla norte", "p": Vector3(-60, 0.1, -51.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "pared del canal", "p": Vector3(37, 0.1, -23.4), "dir": Vector3(1, 0, -0.4)},
		{"name": "callejón norte", "p": Vector3(-69, 0.1, -19.0), "dir": Vector3(1, 0, 0.45)},
		{"name": "muro de la ciudad alta", "p": Vector3(76.0, 0.1, 9.5), "dir": Vector3(0.45, 0, 1)},
		{"name": "gran pagoda", "p": Vector3(96, a + 1.2, -29.0), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro del castillo", "p": Vector3(144.8, b, 14), "dir": Vector3(0.45, 0, 1)},
	]
