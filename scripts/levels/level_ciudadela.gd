class_name LevelCiudadela
extends LevelAztec
## NIVEL 7 · LA CIUDADELA DE OBSIDIANA. Fortaleza azteca de piedra volcánica negra tomada
## por las fuerzas del infierno. De oeste a este:
##   A. La calzada: camino de piedra sobre un foso de lava hasta la puerta derribada.
##   B. Patio de armas: torres unidas por puentes (con escaleras), trampas de púas en los
##      flancos e ídolos.
##   C. La gran escalinata: 12 m de escalones entre muros para correr y cabezas de serpiente.
##   D. La plaza alta: pirámide central, torres de vigilancia con escalera y trampas.
##   E. Los puentes de obsidiana: dos puentes sobre la sima apoyados en torres que suben
##      desde el fondo (el del norte es la ruta alternativa).
##   F. El santuario: gran pirámide de obsidiana, pozas de lava y la puerta de serpientes.

const UP := 12.0


func build() -> void:
	level_id = "nivel7"
	title = "MÉXICO 2 · LA CIUDADELA DE OBSIDIANA"
	subtitle = "La fortaleza volcánica de los invasores"
	player_start = Vector3(-160, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -15.0
	aztec_palette()
	setup_environment(Color(0.02, 0.005, 0.005), Color(0.62, 0.16, 0.04), Color(0.02, 0.01, 0.01),
		Color(0.5, 0.45, 0.45), 0.62, Color(0.1, 0.03, 0.02), 0.008, Color(1.0, 0.6, 0.4), 0.6, Vector3(-30, -70, 0))
	_backdrop()
	_zone_calzada()
	_zone_patio()
	_zone_escalinata()
	_zone_plaza()
	_zone_puentes()
	_zone_santuario()
	_gameplay()


# ------------------------------------------------------------------ fondo

func _backdrop() -> void:
	mountains(Vector3(0, 0, 0), 280.0, 16, 7, -25.0)
	# volcán humeante al fondo
	add(Kit.cyl(70.0, 14.0, 95.0, 14), Kit.at(Vector3(320, 20, -170)), M["basalt"], 0)
	add(Kit.cyl(13.0, 13.0, 1.0, 14), Kit.at(Vector3(320, 67.6, -170)), M["lava"], 0)
	glow_light(Vector3(320, 80, -170), Color(1.0, 0.3, 0.05), 90.0, 1.5)
	smoke(Vector3(320, 70, -170), 10.0, 14, Color(0.15, 0.08, 0.06, 0.6), 6.0)


# ------------------------------------------------------------------ A · calzada

func _zone_calzada() -> void:
	ground(-172, -133, -46, 46, 0.0, 2.0, "basalt")
	cliff(Vector2(-174, -46), Vector2(-174, 46), -1.0, 18.0, 1)
	for s: float in [-1.0, 1.0]:
		cliff(Vector2(-172, s * 48), Vector2(-133, s * 48), -1.0, 18.0, 2 + int(s))
	ground(-133, -111, -46, 46, -3.0, 2.0, "basalt")
	lava_pool(-133, -111, -46, 46, -2.0, false)
	stone_bridge(Vector3(-134, 0, 0), Vector3(-110, 0, 0), 8.0)
	for x in [-160.0, -148.0, -138.0]:
		for s: float in [-1.0, 1.0]:
			brazier(Vector3(x, 0, s * 6.0), 1.1)
	idol(Vector3(-152, 0, -20), 8.0, 90.0)
	idol(Vector3(-152, 0, 20), 8.0, 90.0)
	# muralla exterior con la puerta derribada
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(-109, s * 6.5), Vector2(-109, s * 46), 0.0, 10.0, {"t": 4.0})
		serpent_head(Vector3(-111.6, 0, s * 8.0), -90.0, 1.4)
	rubble(Vector3(-106, 0, -4), 2.5, 7, 5, "basalt", false)
	rubble(Vector3(-106, 0, 5), 2.0, 5, 6, "basalt", false)


# ------------------------------------------------------------------ B · patio de armas

func _zone_patio() -> void:
	ground(-111, -44, -46, 46, 0.0, 2.0, "basalt")
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(-107, s * 43), Vector2(-46, s * 43), 0.0, 10.0, {"t": 3.0, "wallrun": true})
		# torres unidas por un puente; se sube por la escalera de la torre oeste
		obsidian_tower(Vector3(-96, 0, s * 28), 9.0, 10.0, false)
		obsidian_tower(Vector3(-62, 0, s * 28), 9.0, 10.0, false)
		stone_bridge(Vector3(-92, 10.0, s * 28), Vector3(-66, 10.0, s * 28), 4.0)
		stone_steps(Vector3(-96, 0, s * 7.2), 10.0, 4.0, 0.0 if s < 0 else 180.0, "basalt")
		spike_trap(Vector3(-80, 0, s * 13.0), Vector2(10, 6), 3.2, 1.6 if s > 0 else 0.0)
		idol(Vector3(-78, 0, s * 35.0), 7.0, 0.0 if s < 0 else 180.0)
	for x in [-100.0, -88.0, -72.0, -58.0]:
		for s: float in [-1.0, 1.0]:
			brazier(Vector3(x, 0, s * 5.5), 1.0)
	for x in [-90.0, -70.0]:
		stela(Vector3(x, 0, -20), 0.0, 4.0)
		stela(Vector3(x, 0, 20), 180.0, 4.0)
	embers(Vector3(-76, 1.0, 0), Vector3(24, 0.5, 20), 18, Color(1.0, 0.4, 0.1))


# ------------------------------------------------------------------ C · gran escalinata

func _zone_escalinata() -> void:
	stone_steps(Vector3(-63, 0, 0), UP, 16.0, -90.0, "basalt")
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(-45.5, s * 8.6), Vector2(-45.5, s * 43), 0.0, UP, {"t": 3.0, "wallrun": true})
		serpent_head(Vector3(-64.6, 0, s * 8.6), -90.0, 1.4)
		ruin_column(Vector3(-38, UP, s * 11.0), 7.0, false, 3 + int(s))


# ------------------------------------------------------------------ D · plaza alta

func _zone_plaza() -> void:
	ground(-44, 62, -46, 46, UP, 14.0, "basalt")
	step_pyramid(Vector3(10, UP, 0), 30.0, 2, "basalt", -90.0)
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(-44, s * 43), Vector2(62, s * 43), UP, 8.0, {"t": 3.0, "wallrun": true})
		obsidian_tower(Vector3(-30, UP, s * 32), 8.0, 6.0)
		stone_steps(Vector3(-16.5, UP, s * 32), 6.0, 4.0, 90.0, "basalt")
		summit_temple(Vector3(40, UP, s * 32), 12.0, 0.0 if s < 0 else 180.0)
	spike_trap(Vector3(10, UP, -32), Vector2(16, 5), 3.0, 0.0)
	spike_trap(Vector3(10, UP, 32), Vector2(16, 5), 3.0, 1.5)
	for p: Vector3 in [Vector3(-20, UP, -16), Vector3(-20, UP, 16), Vector3(44, UP, -14), Vector3(44, UP, 14)]:
		brazier(p, 1.2)
	for x in [-36.0, 52.0]:
		stela(Vector3(x, UP, -38), 0.0, 4.5)
		stela(Vector3(x, UP, 38), 180.0, 4.5)
	embers(Vector3(10, UP + 1.0, 0), Vector3(30, 0.5, 30), 20, Color(1.0, 0.4, 0.1))


# ------------------------------------------------------------------ E · puentes

func _zone_puentes() -> void:
	abyss(62, 104, -60, 60, -40.0)
	cliff(Vector2(64.5, -46), Vector2(64.5, 46), -40.0, UP + 39.5, 21, 5.0)
	cliff(Vector2(101.5, -46), Vector2(101.5, 46), -40.0, UP + 39.5, 22, 5.0)
	# puente principal apoyado en una torre que sube desde el fondo de la sima
	obsidian_tower(Vector3(80, -30, 0), 10.0, UP + 30.0, false)
	stone_bridge(Vector3(61, UP, 0), Vector3(75.5, UP, 0), 6.0)
	stone_bridge(Vector3(84.5, UP, 0), Vector3(105, UP, 0), 6.0)
	# puente norte (ruta alternativa)
	obsidian_tower(Vector3(83, -30, 26), 8.0, UP + 30.0, false)
	stone_bridge(Vector3(61, UP, 26), Vector3(79.5, UP, 26), 4.0)
	stone_bridge(Vector3(86.5, UP, 26), Vector3(105, UP, 26), 4.0)
	for p: Vector3 in [Vector3(80, UP, 3.8), Vector3(80, UP, -3.8)]:
		brazier(p, 0.9)
	glow_light(Vector3(83, -10, 0), Color(1.0, 0.25, 0.05), 40.0, 1.4)
	embers(Vector3(83, -20, 0), Vector3(18, 2, 40), 24, Color(1.0, 0.4, 0.1))


# ------------------------------------------------------------------ F · santuario

func _zone_santuario() -> void:
	ground(103, 172, -46, 46, UP, 14.0, "basalt")
	ground(140, 160, 46, 56, UP, 14.0, "basalt")
	step_pyramid(Vector3(150, UP, -4), 34.0, 3, "basalt", -90.0)
	aztec_wall(Vector2(103, -43), Vector2(172, -43), UP, 10.0, {"t": 3.0, "wallrun": true})
	aztec_wall(Vector2(103, 43), Vector2(141.2, 43), UP, 10.0, {"t": 3.0})
	aztec_wall(Vector2(158.8, 43), Vector2(172, 43), UP, 10.0, {"t": 3.0})
	aztec_wall(Vector2(170.5, -43), Vector2(170.5, 43), UP, 10.0, {"t": 3.0})
	aztec_wall(Vector2(138.5, 44.5), Vector2(138.5, 56), UP, 10.0, {"t": 3.0})
	aztec_wall(Vector2(161.5, 44.5), Vector2(161.5, 56), UP, 10.0, {"t": 3.0})
	aztec_wall(Vector2(138.5, 56.5), Vector2(161.5, 56.5), UP, 10.0, {"t": 3.0})
	stone_gate(Vector3(150, UP, 43), 12.0, 10.0, 180.0)
	lava_pool(110, 128, -38, -24, UP + 0.05, true)
	lava_pool(110, 126, 24, 34, UP + 0.05, true)
	spike_trap(Vector3(124, UP, -12), Vector2(6, 8), 2.8, 0.7)
	for p: Vector3 in [Vector3(112, UP, -12), Vector3(112, UP, 12), Vector3(128, UP, 14), Vector3(132, UP, -22)]:
		brazier(p, 1.2)
	idol(Vector3(150, UP, -35), 9.0, 0.0)
	glow_light(Vector3(150, UP + 4.0, 36), Color(1.0, 0.3, 0.06), 16.0, 1.2)


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	var T := UP + 0.1
	checkpoints = [
		{"area": aabb(-108, -100, -2, 10, -8, 8), "pos": Vector3(-104, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-44, -36, 10, 24, -10, 10), "pos": Vector3(-40, T, 0), "yaw": -PI / 2.0},
		{"area": aabb(104, 112, 10, 24, -8, 8), "pos": Vector3(108, T, 0), "yaw": -PI / 2.0},
	]
	encounters = [
		{"name": "La puerta de la ciudadela", "trigger": aabb(-106, -96, -2, 12, -8, 8), "overlap": 1, "waves": [
			[["condenado", Vector3(-80, 0.1, 6)], ["condenado", Vector3(-80, 0.1, -6)], ["condenado", Vector3(-70, 0.1, 0)],
				["verdugo", Vector3(-66, 0.1, 14)]],
			[["ejecutor", Vector3(-96, 10.1, -28)], ["ejecutor", Vector3(-62, 10.1, 28)], ["desgarrador", Vector3(-66, 0.1, -16)],
				["desgarrador", Vector3(-66, 0.1, 16)], ["loupoli", Vector3(-66, 0.1, -14)]],
		]},
		{"name": "La plaza alta", "trigger": aabb(-44, -34, 10, 24, -10, 10), "overlap": 1, "waves": [
			[["condenado", Vector3(-6, T, -24)], ["condenado", Vector3(-6, T, 24)], ["condenado", Vector3(30, T, -24)],
				["depredador", Vector3(30, T, 24)], ["depredador", Vector3(46, T, 0)], ["ejecutor", Vector3(-30, UP + 6.1, -32)]],
			[["verdugo", Vector3(40, T, -20)], ["verdugo", Vector3(40, T, 20)], ["calavera", Vector3(0, UP + 9.0, -20)],
				["calavera", Vector3(0, UP + 9.0, 20)]],
			[["loupoli", Vector3(50, T, -10)], ["loupoli", Vector3(50, T, 10)], ["depredador", Vector3(-10, T, -30)],
				["ejecutor", Vector3(-30, UP + 6.1, 32)], ["calavera", Vector3(10, UP + 12.0, 0)]],
		]},
		{"name": "Los puentes de obsidiana", "trigger": aabb(54, 64, 10, 24, -12, 30), "overlap": 1, "waves": [
			[["calavera", Vector3(76, UP + 6.0, 12)], ["calavera", Vector3(86, UP + 8.0, -12)], ["calavera", Vector3(92, UP + 7.0, 14)],
				["ejecutor", Vector3(80, UP + 0.1, 0)]],
			[["desgarrador", Vector3(112, T, 4)], ["desgarrador", Vector3(112, T, -4)], ["depredador", Vector3(110, T, 20)]],
		]},
		{"name": "El santuario de obsidiana", "trigger": aabb(104, 116, 10, 24, -20, 20), "overlap": 2, "final": true, "waves": [
			[["verdugo", Vector3(136, T, 22)], ["verdugo", Vector3(136, T, -26)], ["condenado", Vector3(126, T, 4)],
				["condenado", Vector3(132, T, 30)], ["condenado", Vector3(160, T, 30)], ["calavera", Vector3(130, UP + 10.0, 0)]],
			[["loupoli", Vector3(140, T, 26)], ["loupoli", Vector3(128, T, -18)], ["depredador", Vector3(160, T, -28)],
				["depredador", Vector3(118, T, 18)], ["ejecutor", Vector3(145, UP + 9.7, -4)]],
			[["verdugo", Vector3(150, T, 30)], ["desgarrador", Vector3(120, T, 0)], ["desgarrador", Vector3(140, T, 34)],
				["desgarrador", Vector3(126, T, -34)], ["calavera", Vector3(120, UP + 10.0, 20)], ["calavera", Vector3(140, UP + 12.0, -10)]],
		]},
	]
	exit_area = aabb(141, 159, 10, 24, 44, 56)
	nav_areas = [aabb(-172, 172, -4, 34, -46, 56)]
	route = [
		{"p": Vector3(-150, 0, 0)}, {"p": Vector3(-112, 0, 0)}, {"p": Vector3(-100, 0, 0)}, {"p": Vector3(-66, 0, 0)},
		{"p": Vector3(-40, 0, 0)}, {"p": Vector3(-26, 0, -22)}, {"p": Vector3(40, 0, -22)}, {"p": Vector3(58, 0, 0)},
		{"p": Vector3(80, 0, 0)}, {"p": Vector3(108, 0, 0)}, {"p": Vector3(130, 0, 20)}, {"p": Vector3(150, 0, 34), "wait": 3.0},
		{"p": Vector3(150, 0, 50)},
	]
	alt_routes = [
		{"name": "torre del patio y puente entre torres", "start": Vector3(-96, 0.1, -2), "yaw": PI, "points": [
			{"p": Vector3(-96, 0, -7.5)}, {"p": Vector3(-96, 0, -28)}, {"p": Vector3(-64, 0, -28)}], "min_y": 9.5},
		{"name": "gran escalinata subiendo en diagonal", "start": Vector3(-66, 0.1, -6), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-38, 0, 5)}], "min_y": UP - 0.5},
		{"name": "torre de vigilancia de la plaza", "start": Vector3(-10, T, -32), "yaw": PI / 2.0, "points": [
			{"p": Vector3(-16, 0, -32)}, {"p": Vector3(-30, 0, -32)}], "min_y": UP + 5.5},
		{"name": "pirámide de la plaza", "start": Vector3(-16, T, 0), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-10, 0, 0)}, {"p": Vector3(4, 0, 0)}], "min_y": UP + 6.0},
		{"name": "puente norte de la sima", "start": Vector3(56, T, 26), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(62, 0, 26)}, {"p": Vector3(83, 0, 26)}, {"p": Vector3(108, 0, 26)}], "min_y": UP - 0.5},
	]
	wallrun_checks = [
		{"name": "muralla norte del patio", "p": Vector3(-100, 0.1, -40.5), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro de la gran escalinata", "p": Vector3(-48.5, 0.1, -12), "dir": Vector3(0.45, 0, -1)},
		{"name": "muralla sur de la plaza", "p": Vector3(-30, T, 40.5), "dir": Vector3(1, 0, 0.45)},
	]
