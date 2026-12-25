class_name LevelSerpiente
extends LevelSerpent
## MÉXICO 3 · EL TEMPLO DE LA SERPIENTE. Complejo ceremonial azteca invadido por el infierno.
## Solo el escenario: ni enemigos ni el Guardián Serpentino. Baja del exterior a las
## profundidades:
##   A. La selva (inicio) y la avenida de columnas.
##   B. La gran plaza (y 0): altar, juego de pelota, Templo del Sol (norte) y Templo de la Lluvia
##      (sur), unidos por puentes a la Gran Pirámide.
##   C. La Gran Pirámide: escalinata de 16 m entre serpientes y el pozo que la atraviesa.
##   D. El pozo de la serpiente: escaleras de 16 m a -14 m alrededor de una serpiente colosal.
##      También se entra por el túnel norte (y 0) y por el pasadizo de la cripta (y -7).
##   E. Las cámaras (y -14): altares, galería de columnas (norte) y ofrendas (sur).
##   F. El corazón del templo (y -20): caverna amplia con galería, pilares, puentes, canales de
##      veneno y la puerta de la serpiente. El cenote del patio trasero cae directamente aquí.

const P := Vector3(20, 0, 0)   # centro de la Gran Pirámide
const TOP := 16.0
const D1 := -7.0
const D2 := -14.0
const D3 := -20.0

## Zona de pruebas del jefe: solo la caverna final, cerrada (la pone main.gd).
var arena_only := false

## Los ocho desagües del corazón del templo: por ahí sale el veneno en la presentación del jefe.
const DRAINS := [Vector3(91, D3, -9), Vector3(91, D3, 9), Vector3(111, D3, -20), Vector3(107, D3, 7),
	Vector3(125, D3, -18), Vector3(121, D3, 19), Vector3(141, D3, -10), Vector3(141, D3, 10)]
## Lo que necesita el Guardián para su cinemática y sus venenos (GuardianSerpentino.stage).
var _stage := {}
var _canals: Array = []            # venenos de los canales del corazón: [zona de daño]
var _canal_mat: Material


func build() -> void:
	level_id = "mexico3"
	title = "MÉXICO 3 · EL TEMPLO DE LA SERPIENTE"
	subtitle = "El complejo sagrado que desciende hasta el corazón del infierno"
	player_start = Vector3(-144, 0.1, 0)
	player_yaw = -PI / 2.0
	kill_y = -34.0
	deep_y = -1.9
	serpent_palette()
	setup_environment(Color(0.02, 0.07, 0.07), Color(0.62, 0.5, 0.2), Color(0.03, 0.05, 0.03),
		Color(0.55, 0.64, 0.58), 0.72, Color(0.13, 0.17, 0.1), 0.0055, Color(1.0, 0.88, 0.62), 0.95, Vector3(-42, -118, 0))
	if arena_only:
		_arena_only()
		return
	_backdrop()
	_ground()
	_zone_selva()
	_zone_plaza()
	_zone_templos()
	_zone_piramide()
	_zone_pozo()
	_zone_cripta()
	_zone_camaras()
	_zone_corazon()
	_zone_patio_trasero()
	_limits()
	_gameplay()


# ------------------------------------------------------------------ zona de pruebas del jefe

func _arena_only() -> void:
	level_id = "guardian_arena"
	title = "ZONA DE PRUEBAS · GUARDIÁN SERPENTINO"
	subtitle = "El corazón del Templo de la Serpiente"
	player_start = Vector3(92, D3 + 0.1, 0)
	mountains(Vector3(117, 0, 0), 200.0, 12, 31, -10.0)
	# el techo de la caverna, con el hueco del cenote
	ground(80, 110, -40, 40, 0.0, 1.8, "plaza")
	ground(110, 124, -40, -7, 0.0, 1.8, "plaza")
	ground(110, 124, 7, 40, 0.0, 1.8, "plaza")
	ground(124, 170, -40, 40, 0.0, 1.8, "plaza")
	_zone_corazon()
	encounters = [
		{"name": "EL GUARDIÁN SERPENTINO", "trigger": aabb(84, 149, -21, -4, -36, 36), "overlap": 0, "final": true, "boss": true,
			"waves": [[["guardian", Vector3(138, D3 + 0.1, 0)]]]},
	]
	exit_area = aabb(154, 166, -21, -8, -8, 8)
	nav_areas = [aabb(84, 167, -22, -3, -36, 36)]


func _bake_navigation() -> void:
	super()
	# Solo la caverna del corazón. Rodea el altar y las escaleras, y no se mete bajo la galería
	# norte (la roza con la cabeza).
	GuardianSerpentino.bake_nav(self, aabb(84, 167, -22, -3, -36, 36), [[Vector3(122, D3, 0), 6.0]], [
		aabb(84, 142, D3 - 0.5, D3 + 5.5, -36, -24),
		aabb(137.2, 141.8, D3 - 0.5, D3 + 5.5, -30, -19.5), aabb(103, 113.2, D3 - 0.5, D3 + 5.5, 14, 18)])


func _exit_tree() -> void:
	super()
	GuardianSerpentino.free_nav()
	if is_same(GuardianSerpentino.stage, _stage):
		GuardianSerpentino.stage = {}


# ------------------------------------------------------------------ fondo, suelo y límites

func _backdrop() -> void:
	mountains(Vector3(10, 0, 0), 320.0, 16, 31, -25.0)
	_tiled_box(Vector3(10, -3.5, -160), Vector3(560, 2, 180), M["jungle_dark"], 0, 110.0)
	_tiled_box(Vector3(10, -3.5, 160), Vector3(560, 2, 180), M["jungle_dark"], 0, 110.0)
	_tiled_box(Vector3(-220, -3.5, 0), Vector3(120, 2, 140), M["jungle_dark"], 0, 110.0)
	_tiled_box(Vector3(230, -3.5, 0), Vector3(120, 2, 140), M["jungle_dark"], 0, 110.0)
	# otras pirámides asomando entre la selva
	for q in [[Vector3(-60, -3, -150), 60.0], [Vector3(90, -3, 160), 74.0], [Vector3(230, -3, -50), 84.0]]:
		var c: Vector3 = q[0]
		for i in 5:
			var w: float = float(q[1]) * 0.5 * (1.0 - i * 0.17)
			add(LowPoly.loft([[0.0, w, w], [7.0, w - 2.0, w - 2.0]], 0.5), Kit.at(c + Vector3(0, i * 7.0, 0), 12.0), M["aztec_dark"] if i % 2 else M["aztec_hot"], 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in 44:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(rng.randf_range(-150, 165), 3.0, side * rng.randf_range(74, 100))
		add(Kit.rock(rng.randf_range(6.0, 10.0), i % 8), Transform3D(Basis.from_scale(Vector3(1.2, 1.1, 1.2)), p), M["jungle"] if i % 3 else M["jungle_dark"], 0)


## Suelo exterior con dos huecos: la bajada a la cripta y el cenote.
func _ground() -> void:
	ground(-160, -34, -66, 66, 0.0, 1.8, "plaza")
	ground(-34, -14, -66, 51.4, 0.0, 1.8, "plaza")
	ground(-34, -14, 56.6, 66, 0.0, 1.8, "plaza")
	ground(-14, 7, -66, 66, 0.0, 1.8, "plaza")
	ground(7, 33, -66, -13, 0.0, 1.8, "plaza")
	ground(7, 33, 13, 66, 0.0, 1.8, "plaza")
	ground(33, 110, -66, 66, 0.0, 1.8, "plaza")
	ground(110, 124, -66, -7, 0.0, 1.8, "plaza")
	ground(110, 124, 7, 66, 0.0, 1.8, "plaza")
	ground(124, 170, -66, 66, 0.0, 1.8, "plaza")
	# lo de fuera tapa lo de abajo y al revés
	for q in [[-97.0, 0.0, 120.0, 120.0], [71.5, 0.0, 70.0, 120.0], [147.0, 0.0, 40.0, 120.0], [20.0, -39.0, 80.0, 48.0], [20.0, 39.0, 60.0, 48.0]]:
		occluder(Vector3(q[0], -0.95, q[1]), Vector3(q[2], 0.9, q[3]))
	var spots := [Vector3(-138, 0, 10), Vector3(-126, 0, -14), Vector3(-108, 0, 30), Vector3(-104, 0, -34), Vector3(-50, 0, 36), Vector3(-44, 0, -50),
		Vector3(-34, 0, 24), Vector3(-6, 0, -55), Vector3(36, 0, 55), Vector3(56, 0, -54), Vector3(78, 0, 18), Vector3(88, 0, -28), Vector3(134, 0, 22), Vector3(140, 0, -30)]
	for i in spots.size():
		patch(spots[i], 6.0 + (i % 3) * 2.0, "moss" if i % 3 else "earth", i, 0.04 + (i % 3) * 0.012)


func _limits() -> void:
	for s: float in [-1.0, 1.0]:
		aztec_wall(Vector2(-120, s * 63), Vector2(166, s * 63), 0.0, 9.0, {"t": 2.4, "mat": "aztec", "wallrun": true})
		boundary(-161, 171, s * 65.0 - 0.5, s * 65.0 + 0.5, -4.0, 60.0)
		cliff(Vector2(-156, s * 36), Vector2(-120, s * 36), -2.0, 18.0, 3 + int(s), 8.0)
		aztec_wall(Vector2(-120, s * 14), Vector2(-120, s * 63), 0.0, 9.0, {"t": 2.4, "mat": "aztec"})
	cliff(Vector2(-157, -36), Vector2(-157, 36), -2.0, 20.0, 9, 8.0)
	aztec_wall(Vector2(166, -63), Vector2(166, 63), 0.0, 9.0, {"t": 2.4, "mat": "aztec"})
	boundary(-160.5, -159.5, -66, 66, -4.0, 60.0)
	boundary(168.0, 169.0, -66, 66, -4.0, 60.0)


# ------------------------------------------------------------------ A · la selva

func _zone_selva() -> void:
	for q in [[Vector3(-150, 0, -20), 24.0, 1], [Vector3(-134, 0, 24), 26.0, 2], [Vector3(-128, 0, -26), 22.0, 3], [Vector3(-150, 0, 22), 23.0, 4]]:
		giant_tree(q[0], q[1], q[2])
	undergrowth(-152, -122, -30, -9, 0.0, 26, 1)
	undergrowth(-152, -122, 9, 30, 0.0, 26, 2)
	# puerta de las serpientes
	for s: float in [-1.0, 1.0]:
		glyph_column(Vector3(-120, 0, s * 9.5), 10.0, 3.0, true)
		colossal_head(Vector3(-121, 1.2, s * 9.5), -90.0, 0.9, 0.0, BLOOD if s > 0 else VENOM)
		stela(Vector3(-136, 0, s * 9.0), -90.0, 4.4)
	box(Vector3(2.6, 1.6, 23.0), Kit.at(Vector3(-120, 10.8, 0)), M["greca_jade"], 0)
	col_box(Vector3(-120, 10.8, 0), Vector3(2.6, 1.6, 23.0))
	roots(Vector3(-120, 11.6, 6), Vector3(-126, 0, 16), 1.5, 3)
	fissure(Vector3(-138, 0, -5), Vector3(-126, 0, 6), 1.0, 1)


# ------------------------------------------------------------------ B · gran plaza

func _zone_plaza() -> void:
	altar(Vector3(-98, 0, 0), 6.0, VENOM)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			glyph_column(Vector3(-112 + i * 9.0, 0, s * 13.0), 8.0, 1.8, i % 2 == 0)
	for s: float in [-1.0, 1.0]:
		box(Vector3(29.0, 1.0, 2.2), Kit.at(Vector3(-98.5, 8.4, s * 13.0)), M["greca"], 0)
		col_box(Vector3(-98.5, 8.4, s * 13.0), Vector3(29.0, 1.0, 2.2))
		ember_bowl(Vector3(-86, 0, s * 6.0), BLOOD, 1.1)
		ember_bowl(Vector3(-34, 0, s * 12.0), VENOM, 1.2)
	ball_court(Vector3(-50, 0, 0))
	fissure(Vector3(-92, 0, 3), Vector3(-72, 0, 14), 1.5, 2)
	fissure(Vector3(-104, 0, -4), Vector3(-116, 0, -28), 1.2, 3)
	fissure(Vector3(-40, 0, 28), Vector3(-22, 0, 44), 1.4, 4)
	idol(Vector3(-110, 0, -48), 9.0, 45.0)
	idol(Vector3(-110, 0, 48), 9.0, 135.0)
	spikes(Vector3(-52, 0, 50), 7, 9.0, 5)
	giant_tree(Vector3(-46, 0, -54), 24.0, 7)
	giant_tree(Vector3(-112, 0, 24), 20.0, 8)
	undergrowth(-118, -96, 40, 60, 0.0, 14, 3)
	undergrowth(-58, -36, -61, -46, 0.0, 14, 4)
	rubble(Vector3(-62, 0, 24), 3.0, 9, 6, "aztec")
	embers(Vector3(-76, 1.0, 0), Vector3(28, 0.5, 24), 18, Color(0.4, 1.0, 0.4))


# ------------------------------------------------------------------ templos y puentes altos

func _zone_templos() -> void:
	step_pyramid(Vector3(-78, 0, -41), 32.0, 3, "aztec", 0.0, 8.0)
	step_pyramid(Vector3(-78, 0, 41), 32.0, 3, "basalt_jade", 180.0, 8.0)
	for s: float in [-1.0, 1.0]:
		# puentes a la altura de las cimas (9,6 m): templo, torre y Gran Pirámide
		obsidian_tower(Vector3(-46, 0, s * 37), 8.0, 9.6, false)
		stone_bridge(Vector3(-73, 9.6, s * 37), Vector3(-49.5, 9.6, s * 37), 3.6)
		stone_bridge(Vector3(-42.5, 9.6, s * 36), Vector3(-12.6, 9.6, s * 31), 3.6)
	# torre partida a mitad del puente sur: hay que saltar el hueco
	ember_bowl(Vector3(-46, 9.6, -34), VENOM, 1.0)
	ember_bowl(Vector3(-46, 9.6, 34), BLOOD, 1.0)


# ------------------------------------------------------------------ C · la Gran Pirámide

func _zone_piramide() -> void:
	great_pyramid(P, 90.0, 5, 13.0, 16.0, [-4.0, 4.0])
	# serpientes que bajan por las alfardas y acaban en cabeza
	for s: float in [-1.0, 1.0]:
		var z := s * 9.4
		var pts: Array = []
		var rad: Array = []
		for i in 13:
			var t := i / 12.0
			pts.append(Vector3(lerpf(-3.0, -29.5, t), lerpf(17.2, 1.4, t) + sin(t * 18.0) * 0.35, z + sin(t * 12.0) * 0.5))
			rad.append(lerpf(0.55, 1.25, t))
		serpent_body(pts, rad)
		colossal_head(Vector3(-31.0, 1.5, z), -90.0, 1.25, 0.0, VENOM)
		col(Kit.along(Vector3(-30, 0.8, z), Vector3(-5, 16.8, z)), Vector3(1.8, 1.8, 30.0))
	# santuario abierto alrededor del pozo
	for x in [4.0, 12.0, 28.0, 36.0]:
		for s: float in [-1.0, 1.0]:
			glyph_column(Vector3(x, TOP, s * 16.5), 7.0, 1.8, true)
	for s: float in [-1.0, 1.0]:
		box(Vector3(36.0, 1.1, 2.4), Kit.at(Vector3(20, TOP + 7.5, s * 16.5)), M["greca_jade"], 0)
		col_box(Vector3(20, TOP + 7.5, s * 16.5), Vector3(36.0, 1.1, 2.4))
		summit_temple(Vector3(39.0, TOP, s * 20.5), 8.0, -90.0)
	colossal_head(Vector3(40.0, TOP + 0.6, 0), -90.0, 2.0, 0.0, BLOOD)
	for z in [-13.5, 13.5]:
		ember_bowl(Vector3(0.0, TOP, z), BLOOD, 1.3)
	for k in 8:
		# pretil bajo del pozo (deja libre la escalera del noroeste)
		if k != 0:
			var a := TAU * k / 8.0
			ember_bowl(Vector3(20 + cos(a) * 14.6, TOP, sin(a) * 14.2), VENOM, 0.8)


# ------------------------------------------------------------------ D · el pozo de la serpiente

func _zone_pozo() -> void:
	# muros del pozo: de -14 a 16 m
	var y0 := D2
	var h := TOP - D2
	wall_run(true, -12.5, 7.0, 33.0, y0, h, [[20.0, 6.0, 5.0, -D2]], "glyph_big", 1.0, "")
	wall_run(true, 12.5, 7.0, 33.0, y0, h, [], "glyph_big", 1.0, "")
	wall_run(false, 7.5, -12.0, 12.0, y0, h, [[10.0, 3.6, 4.4, D1 - D2]], "aztec_dark", 1.0, "")
	wall_run(false, 32.5, -12.0, 12.0, y0, h, [[0.0, 6.0, 5.5]], "aztec_dark", 1.0, "")
	floor_slab(7, 33, -13, 13, D2, 1.0, "plaza_jade")
	for y in [-10.4, 5.6, 12.0]:
		for s: float in [-1.0, 1.0]:
			box(Vector3(24, 0.8, 0.3), Kit.at(Vector3(20, y + 0.4, s * 11.95)), M["greca_jade"], 1)
	# escaleras alrededor
	stone_steps(Vector3(20.5, 8, -10), 8.0, 3.4, 90.0, "aztec")
	_landing(20.5, 32, -12, -8, 8.0)
	stone_steps(Vector3(30, 0, 4.5), 8.0, 3.4, 0.0, "aztec")
	_landing(24, 32, 4.5, 12, 0.0)
	stone_steps(Vector3(13, D1, 10), -D1, 3.4, -90.0, "aztec")
	_landing(8, 13, 8, 12, D1)
	stone_steps(Vector3(10, D2, -3), D1 - D2, 3.4, 180.0, "aztec")
	# balcón del túnel norte y puente hasta la escalera
	_landing(14, 28, -12, -8, 0.0)
	stone_bridge(Vector3(25.6, 0.0, -8.2), Vector3(25.6, 0.0, 4.7), 4.0)
	# pared para correr de un lado a otro del pozo
	run_face(Vector3(8.1, 0.0, -2), Vector3(1, 0, 0), 16.0, 7.0)
	# la serpiente colosal enroscada
	var pts: Array = []
	var rad: Array = []
	for i in 38:
		var t := i / 37.0
		var a := t * TAU * 3.6 + 0.6
		var r := lerpf(4.2, 1.6, t)
		pts.append(Vector3(18.0 + cos(a) * r, lerpf(D2 + 1.0, 6.5, t), -0.4 + sin(a) * r))
		rad.append(lerpf(1.25, 1.0, t) * (0.4 if i == 0 else 1.0))
	serpent_body(pts, rad, true, "scales_big")
	add(Kit.cyl(2.2, 1.2, 19.0, 8), Kit.at(Vector3(18.0, D2 + 9.5, -0.4)), M["basalt_jade"], 0)
	col_cyl(Vector3(18.0, D2 + 5.0, -0.4), 5.0, 10.0)
	col_cyl(Vector3(18.0, D2 + 15.0, -0.4), 3.4, 11.0)
	colossal_head(Vector3(17.0, 7.8, -0.4), -90.0, 1.5, -12.0, VENOM)
	for y in [-10.0, 1.0, 11.0]:
		glow_light(Vector3(20, y, 0), VENOM if y < 5.0 else BLOOD, 20.0, 1.6)
	embers(Vector3(20, D2 + 1.0, 0), Vector3(10, 0.5, 10), 20, Color(0.3, 1.0, 0.4))
	# túnel norte a ras de suelo
	floor_slab(17, 23, -46.5, -13, 0.04, 0.3, "plaza_deep")
	chamber(17, 23, -46, -13, 0.0, 5.0, {}, {"skip": ["n", "s"], "floor": "", "wall": "glyph", "band": "", "light": BLOOD})
	ribs(false, -44, -14, 20.0, 0.0, 6.0, 5.0, BLOOD)
	for s: float in [-1.0, 1.0]:
		glyph_column(Vector3(20 + s * 4.4, 0, -47.4), 7.0, 2.0, true)
	box(Vector3(12.0, 1.4, 6.6), Kit.at(Vector3(20, 6.9, -43.5)), M["greca_hot"], 0)
	col_box(Vector3(20, 6.9, -43.5), Vector3(12.0, 1.4, 6.6))
	colossal_head(Vector3(20, 7.8, -46.0), 180.0, 1.2, 0.0, BLOOD)


## Rellano de piedra del pozo con ménsulas.
func _landing(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	floor_slab(x0, x1, z0, z1, y, 1.0, "plaza_deep")
	add(Kit.bbox(Vector3(x1 - x0 + 0.1, 0.8, z1 - z0 + 0.1), 0.05), Kit.at(Vector3((x0 + x1) * 0.5, snappedf(y, 0.8) - 1.2, (z0 + z1) * 0.5)), M["greca_hot"], 1)


# ------------------------------------------------------------------ pasadizo de la cripta (y -7)

func _zone_cripta() -> void:
	# bajada desde la plaza sur
	stone_steps(Vector3(-23, D1, 54), -D1, 5.0, 90.0, "aztec")
	for s: float in [-1.0, 1.0]:
		box(Vector3(20.8, 1.1, 0.6), Kit.at(Vector3(-24.0, 0.45, 54 + s * 2.9)), M["greca_jade"], 0)
		col_box(Vector3(-24.0, 0.45, 54 + s * 2.9), Vector3(20.8, 1.1, 0.6))
		wall_run(true, 54 + s * 3.0, -34.5, -13.5, D1, -D1 - 0.1, [], "glyph", 1.0, "")
		glyph_column(Vector3(-36, 0, 54 + s * 4.2), 6.0, 1.6)
	floor_slab(-35, -8, 51, 57, D1, 1.0, "plaza_deep")
	box(Vector3(0.8, 1.1, 6.6), Kit.at(Vector3(-13.6, 0.45, 54)), M["greca_jade"], 0)
	col_box(Vector3(-13.6, 0.45, 54), Vector3(0.8, 1.1, 6.6))
	wall_run(true, 51, -13.5, -8, D1, 4.8, [], "glyph", 1.0, "")
	wall_run(true, 57, -13.5, -8, D1, 4.8, [], "glyph", 1.0, "")
	floor_slab(-14, -8, 51, 57, D1 + 5.0, 0.4, "aztec_dark")
	# cripta con sarcófagos
	chamber(-8, 8, 30, 58, D1, 4.8, {"w": [[54.0, 5.0, 4.2]], "n": [[0.0, 5.0, 4.2]]}, {"wall": "glyph", "band": "", "roof": "aztec_dark"})
	for z in [36.0, 43.0, 50.0]:
		for s: float in [-1.0, 1.0]:
			if s > 0.0 or z < 48.0:
				add(LowPoly.block(Vector3(2.4, 1.3, 4.4), 0.2, 0.88), Kit.at(Vector3(s * 5.2, D1 + 0.65, z)), M["basalt"], 0)
				add(LowPoly.block(Vector3(2.6, 0.4, 4.6), 0.15, 0.8), Kit.at(Vector3(s * 5.2 + (0.6 if z == 43.0 else 0.0), D1 + 1.5, z), 9.0 if z == 43.0 else 0.0), M["greca_jade"], 0)
				col_box(Vector3(s * 5.2, D1 + 0.85, z), Vector3(2.6, 1.7, 4.6))
	ember_bowl(Vector3(0, D1, 47), VENOM, 1.0)
	chamber(-3, 3, 7, 29.5, D1, 4.8, {"e": [[10.0, 3.8, 4.4]]}, {"skip": ["s"], "wall": "aztec_dark", "band": ""})
	ribs(false, 9, 29, 0.0, D1, 6.0, 4.8, VENOM)
	chamber(3.5, 7.0, 8, 12, D1, 4.4, {}, {"skip": ["w", "e"], "wall": "aztec_dark", "band": ""})


# ------------------------------------------------------------------ E · las cámaras (y -14)

func _zone_camaras() -> void:
	# paso desde el pozo
	chamber(33, 43.5, -3.5, 3.5, D2, 5.6, {}, {"skip": ["w", "e"], "wall": "glyph", "band": ""})
	ribs(true, 33, 43.5, 0.0, D2, 7.0, 5.6, VENOM)
	# cámara de los altares
	chamber(44, 70, -14, 14, D2, 9.0, {"w": [[0.0, 6.0, 5.5]], "e": [[0.0, 7.0, 6.0]], "n": [[57.0, 5.0, 5.0]], "s": [[57.0, 5.0, 5.0]]}, {"wall": "stucco"})
	altar(Vector3(57, D2, 0), 4.0, BLOOD)
	for x in [48.5, 65.5]:
		for s: float in [-1.0, 1.0]:
			glyph_column(Vector3(x, D2, s * 9.5), 9.0, 2.0, s > 0.0)
			ember_bowl(Vector3(x, D2, s * 5.0), VENOM, 0.9)
	# galería de columnas (norte)
	chamber(54, 60, -21.5, -14.5, D2, 5.4, {}, {"skip": ["n", "s"], "wall": "glyph", "band": ""})
	chamber(44, 74, -46, -22, D2, 9.0, {"s": [[57.0, 5.0, 5.0]], "e": [[-32.0, 5.0, 5.0]]}, {"wall": "aztec", "band": "greca_hot", "light": BLOOD})
	for i in 4:
		for k in 2:
			if not (i == 1 and k == 1):
				glyph_column(Vector3(48.0 + i * 7.4, D2, -40.0 + k * 11.0), 9.0, 2.0, i % 2 == 0)
	rubble(Vector3(55.4, D2, -29), 2.4, 9, 11, "aztec", true)
	idol(Vector3(47.5, D2, -34), 7.0, 90.0)
	fissure(Vector3(50, D2, -42), Vector3(70, D2, -26), 1.2, 12)
	chamber(74.5, 83.5, -35, -29, D2, 5.4, {}, {"skip": ["w", "e"], "wall": "aztec_dark", "band": ""})
	ribs(true, 74.5, 83.5, -32.0, D2, 6.0, 5.4, BLOOD)
	# cámara de las ofrendas (sur)
	chamber(54, 60, 14.5, 21.5, D2, 5.4, {}, {"skip": ["n", "s"], "wall": "glyph", "band": ""})
	chamber(44, 74, 22, 44, D2, 9.0, {"n": [[57.0, 5.0, 5.0]], "e": [[30.0, 6.0, 5.4]]}, {"wall": "stucco"})
	venom_pool(48, 60, 34, 41, D2)
	for x in [47.0, 54.0, 61.0]:
		stela(Vector3(x, D2, 42.6), 180.0, 4.6)
	colossal_head(Vector3(68, D2 + 1.2, 40.5), 180.0, 1.3, 0.0, VENOM)
	for x in [64.0, 72.0]:
		ember_bowl(Vector3(x, D2, 25.0), VENOM, 1.0)
	# escaleras hacia el corazón (centro y sur)
	for q in [[0.0, 8.0], [30.0, 7.0]]:
		var z: float = q[0]
		var w: float = q[1]
		var x0 := 70.5 if z == 0.0 else 74.5
		chamber(x0, 83.5, z - w * 0.5, z + w * 0.5, D3, 12.0, {}, {"skip": ["w", "e"], "wall": "glyph_big", "band": ""})
		stone_steps(Vector3(84.0 if z > 0.0 else 81.5, D3, z), D2 - D3, w - 1.8, 90.0, "aztec")
		if z == 0.0:
			floor_slab(70, 72.1, z - w * 0.5, z + w * 0.5, D2, 5.9, "plaza_deep")


# ------------------------------------------------------------------ F · el corazón del templo (y -20)

func _zone_corazon() -> void:
	var west := [[0.0, 8.0, 11.0], [30.0, 7.0, 11.0], [-32.0, 5.0, 5.0, D2 - D3]]
	chamber(84, 150, -36, 36, D3, 18.0, {
		"w": [] if arena_only else west,
		"e": [[0.0, 12.4, 10.2]]}, {"wall": "rock", "band": "", "roof": ""})
	# paredes de caverna y friso ceremonial
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var p := Vector3(88.0 + i * 7.4, D3 + 11.0 + (i % 3) * 1.6, s * 37.0)
			add(Kit.rock(5.0, (i + int(s) + 1) % 8), Transform3D(Basis.from_euler(Vector3(0, i * 1.3, 0)).scaled(Vector3(1.0, 0.9, 0.6)), p), M["rock"] if i % 3 else M["rock_jade"], 0)
	stalactites(88, 148, -33, 33, -1.9, 46, 1, aabb(107, 127, -8, 2, -10, 10))
	run_face(Vector3(114, D3, 35.4), Vector3(0, 0, -1), 50.0, 8.0)
	run_face(Vector3(149.4, D3, -24), Vector3(-1, 0, 0), 18.0, 8.0)
	# galería norte (y -14) que llega de la galería de columnas
	floor_slab(84, 142, -36, -29, D2, 1.0, "plaza_deep")
	box(Vector3(58, 0.8, 0.5), Kit.at(Vector3(113, D2 - 0.4, -28.9)), M["greca_jade"], 0)
	for i in 6:
		glyph_column(Vector3(89.0 + i * 10.0, D3, -29.9), 5.0, 1.6, i % 2 == 0)
	stone_steps(Vector3(139.5, D3, -19.5), D2 - D3, 4.6, 0.0, "aztec")
	# pilares unidos por puentes sobre la arena
	for s: float in [-1.0, 1.0]:
		add(LowPoly.loft([[0.0, 4.6, 4.6], [4.8, 3.7, 3.7], [6.0, 3.8, 3.8]], 0.5), Kit.at(Vector3(100, D3, s * 16.0)), M["basalt_jade"], 0)
		col_box(Vector3(100, D3 + 3.0, s * 16.0), Vector3(7.6, 6.0, 7.6))
	stone_bridge(Vector3(100, D2, -29.2), Vector3(100, D2, -19.4), 3.4)
	stone_bridge(Vector3(100, D2, -12.6), Vector3(100, D2, 12.6), 3.4)
	stone_steps(Vector3(113.2, D3, 16), D2 - D3, 4.0, 90.0, "aztec")
	# canales de veneno con pasos de piedra
	# (con su propio material: hasta que empieza la presentación del jefe están secos)
	var venom: Material = M["venom"]
	_canal_mat = ShaderMaterial.new()
	(_canal_mat as ShaderMaterial).shader = (venom as ShaderMaterial).shader
	for k: String in ["hot", "core", "crust", "flow"]:
		(_canal_mat as ShaderMaterial).set_shader_parameter(k, (venom as ShaderMaterial).get_shader_parameter(k))
	M["venom"] = _canal_mat
	var first := hazards.size()
	venom_pool(92, 110, 23, 28, D3)
	venom_pool(116, 142, 23, 28, D3)
	venom_pool(92, 134, -27.6, -23.6, D3)
	_canals = hazards.slice(first)
	M["venom"] = venom
	for d: Vector3 in DRAINS:
		_drain(d)
	# altar bajo el cenote
	altar(Vector3(122, D3, 0), 6.0, VENOM)
	add(Kit.cyl(5.5, 3.8, 17.0, 8, false), Kit.at(Vector3(117, D3 + 9.0, 0)), _beam(), 0)
	glow_light(Vector3(117, D3 + 8.0, 0), Color(0.55, 1.0, 0.6), 30.0, 1.6)
	for q in [[106.0, -14.0], [132.0, -14.0], [132.0, 14.0]]:
		for k in 1:
			ember_bowl(Vector3(q[0], D3, q[1]), BLOOD, 1.4)
	fissure(Vector3(126, D3, 5), Vector3(140, D3, 17), 1.4, 21)
	fissure(Vector3(116, D3, -5), Vector3(106, D3, -18), 1.4, 22)
	# puerta de la serpiente
	stone_gate(Vector3(149.6, D3, 0), 12.0, 10.0, -90.0)
	colossal_head(Vector3(146.0, D3 + 14.0, 0), -90.0, 2.3, 14.0, VENOM)
	for s: float in [-1.0, 1.0]:
		var pts: Array = []
		var rad: Array = []
		for i in 13:
			var t := i / 12.0
			pts.append(Vector3(147.4 - sin(t * PI) * 1.4, D3 + 14.0 - t * 13.4 + sin(t * 9.0) * 0.8, s * (2.5 + t * 17.0)))
			rad.append(lerpf(1.7, 0.6, t))
		serpent_body(pts, rad, true, "scales_big")
		for k in 4:
			col_box(Vector3(147.6, D3 + 2.0 + k * 3.2, s * (18.0 - k * 4.0)), Vector3(3.0, 3.0, 4.0))
	embers(Vector3(118, D3 + 1.0, 0), Vector3(28, 0.5, 28), 26, Color(0.35, 1.0, 0.4))
	# paso tras la puerta
	chamber(150.5, 166, -8, 8, D3, 11.0, {}, {"skip": ["w"], "wall": "glyph_big", "band": "", "light": BLOOD})
	chamber(150.5, 152.0, -8, 8, D3, 11.0, {}, {"skip": ["w", "n", "s", "e"], "floor": "", "roof": "", "light": VENOM})


## Desagüe de piedra a ras de suelo con reja de bronce. Sin colisión: no estorba a nadie.
func _drain(p: Vector3) -> void:
	add(Kit.cyl(1.35, 1.25, 0.07, 10), Kit.at(p + Vector3(0, 0.035, 0)), M["greca_jade"], 0)
	add(Kit.cyl(1.0, 1.0, 0.03, 10), Kit.at(p + Vector3(0, 0.075, 0)), M["dark"], 0)
	for k in 4:
		var x := (k - 1.5) * 0.46
		add(Kit.bbox(Vector3(0.14, 0.05, 2.0 * sqrt(1.0 - x * x)), 0.0), Kit.at(p + Vector3(x, 0.1, 0)), M["gold"], 0)


func _ready() -> void:
	super()
	_stage = {"floor": D3, "rect": Rect2(86, -22, 58, 44), "room": Rect2(84, -36, 66, 72), "drains": DRAINS,
		"hide": Vector3(100.5, D3, -21.7), "out": Vector3(112, D3, -17), "front": Vector3(0.9, 0, 0.5),
		"hide_far": Vector3(143.5, D3, 0), "out_far": Vector3(135, D3, 0), "front_far": Vector3(-1, 0, 0.35),
		"wide": Vector3(146, D3 + 13, 27), "wide_at": Vector3(113, D3, -1), "flood": _fill_canals}
	GuardianSerpentino.stage = _stage
	if not GuardianSerpentino.intro_seen():
		_fill_canals(false)


## Canales del corazón llenos o secos. Secos no queman.
func _fill_canals(full: bool) -> void:
	for n in get_children():
		var mi := n as MeshInstance3D
		if mi and mi.material_override == _canal_mat:
			mi.visible = full
	for hz: Dictionary in _canals:
		hazards.erase(hz)
		if full:
			hazards.append(hz)


## Haz de luz del cenote (aditivo, sin sombras, dos caras).
func _beam() -> Material:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.35, 0.8, 0.45, 0.07)
	return m


# ------------------------------------------------------------------ patio trasero y cenote

func _zone_patio_trasero() -> void:
	for s: float in [-1.0, 1.0]:
		box(Vector3(15.6, 1.0, 0.9), Kit.at(Vector3(117, 0.3, s * 7.5)), M["greca_jade"], 0)
		box(Vector3(0.9, 1.0, 14.2), Kit.at(Vector3(117 + s * 7.4, 0.3, 0)), M["greca_jade"], 0)
		col_box(Vector3(117, 0.3, s * 7.5), Vector3(15.6, 1.0, 0.9))
		col_box(Vector3(117 + s * 7.4, 0.3, 0), Vector3(0.9, 1.0, 14.2))
		glyph_column(Vector3(107.5, 0, s * 10.0), 7.0, 1.8)
		glyph_column(Vector3(126.5, 0, s * 10.0), 7.0, 1.8, true)
		ember_bowl(Vector3(98, 0, s * 8.0), VENOM, 1.1)
	# pórtico en ruinas alrededor del cenote y serpientes que lo guardan
	for s: float in [-1.0, 1.0]:
		box(Vector3(23.0, 1.0, 2.2), Kit.at(Vector3(117, 7.4, s * 10.0)), M["greca_jade"], 0)
		col_box(Vector3(117, 7.4, s * 10.0), Vector3(23.0, 1.0, 2.2))
		glyph_column(Vector3(107.5, 0, s * 19.0), 7.0, 1.8, true)
		glyph_column(Vector3(126.5, 0, s * 19.0), 4.2, 1.8)
		box(Vector3(2.2, 1.0, 11.0), Kit.at(Vector3(107.5, 7.4, s * 15.6)), M["greca"], 0)
		col_box(Vector3(107.5, 7.4, s * 15.6), Vector3(2.2, 1.0, 11.0))
		colossal_head(Vector3(134, 1.2, s * 9.0), -90.0, 1.4, 0.0, BLOOD if s < 0.0 else VENOM)
		altar(Vector3(84, 0, s * 12.0), 4.0, BLOOD if s > 0.0 else VENOM)
		stela(Vector3(100, 0, s * 14.0), -90.0, 4.6)
	undergrowth(126, 134, -18, -12, 0.0, 10, 8)
	undergrowth(100, 108, 20, 26, 0.0, 10, 9)
	rubble(Vector3(124, 0, 15), 3.0, 10, 15, "aztec")
	step_pyramid(Vector3(96, 0, 40), 24.0, 2, "basalt_jade", 180.0, 6.0)
	temple_ruin(Vector3(92, 0, -42), 16.0, 11.0, 5.5, 0.0, 6)
	temple_ruin(Vector3(142, 0, 40), 14.0, 10.0, 5.0, 90.0, 7)
	giant_tree(Vector3(140, 0, -22), 24.0, 12)
	giant_tree(Vector3(122, 0, 48), 25.0, 13)
	giant_tree(Vector3(74, 0, -54), 22.0, 14)
	idol(Vector3(156, 0, 0), 10.0, -90.0)
	undergrowth(128, 160, -58, -30, 0.0, 22, 5)
	undergrowth(70, 90, 16, 26, 0.0, 12, 6)
	undergrowth(104, 118, -58, -44, 0.0, 12, 7)
	fissure(Vector3(128, 0, -4), Vector3(146, 0, -14), 1.3, 31)
	fissure(Vector3(76, 0, -10), Vector3(90, 0, 6), 1.1, 32)
	# pasos laterales de la pirámide
	for x in [-12.0, 4.0, 36.0, 52.0]:
		for s: float in [-1.0, 1.0]:
			ember_bowl(Vector3(x, 0, s * 58.5), VENOM if s < 0 else BLOOD, 1.0)
	rubble(Vector3(30, 0, 54), 3.0, 9, 14, "aztec")


# ------------------------------------------------------------------ jugabilidad

func _gameplay() -> void:
	var d := D2 + 0.1
	var e := D3 + 0.1
	checkpoints = [
		{"area": aabb(-118, -110, -2, 12, -12, 12), "pos": Vector3(-115, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-34, -30, -2, 12, -8, 8), "pos": Vector3(-33, 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(-6, 6, 15, 26, -24, 24), "pos": Vector3(0, TOP + 0.1, 0), "yaw": -PI / 2.0},
		{"area": aabb(34, 44, -15, -8, -4, 4), "pos": Vector3(40, d, 0), "yaw": -PI / 2.0},
		{"area": aabb(85, 91, -21, -8, -35, 35), "pos": Vector3(88, e, 0), "yaw": -PI / 2.0},
	]
	# Solo el jefe final: al vencerlo se abre la puerta y se desbloquean los Brazales Serpiente.
	encounters = [
		{"name": "EL GUARDIÁN SERPENTINO", "trigger": aabb(94, 149, -21, -4, -36, 36), "overlap": 0, "final": true, "boss": true,
			"waves": [[["guardian", Vector3(138, D3 + 0.1, 0)]]]},
	]
	exit_area = aabb(154, 166, -21, -8, -8, 8)
	nav_areas = [aabb(-158, 167, -22, 28, -62, 62)]
	route = [
		{"p": Vector3(-120, 0, 0)}, {"p": Vector3(-98, 0, 9)}, {"p": Vector3(-66, 0, 0)}, {"p": Vector3(-32, 0, 0)}, {"p": Vector3(-1, 0, 0)},
		{"p": Vector3(4, 0, -10)}, {"p": Vector3(24, 0, -10)}, {"p": Vector3(30, 0, -10)}, {"p": Vector3(30, 0, 7)}, {"p": Vector3(26, 0, 10)},
		{"p": Vector3(10.5, 0, 10)}, {"p": Vector3(10, 0, -5)}, {"p": Vector3(14, 0, -9)}, {"p": Vector3(28, 0, -7)}, {"p": Vector3(31, 0, 0)},
		{"p": Vector3(46, 0, 0)}, {"p": Vector3(52, 0, 6.5)}, {"p": Vector3(62, 0, 6.5)}, {"p": Vector3(68, 0, 0)}, {"p": Vector3(86, 0, 0)},
		{"p": Vector3(112, 0, -8)}, {"p": Vector3(130, 0, -8)}, {"p": Vector3(144, 0, 0), "wait": 3.0}, {"p": Vector3(160, 0, 0)},
	]
	alt_routes = [
		{"name": "túnel norte y puente del pozo", "start": Vector3(20, 0.1, -54), "yaw": PI, "points": [
			{"p": Vector3(20, 0, -46)}, {"p": Vector3(20, 0, -10)}, {"p": Vector3(26.4, 0, -10)}, {"p": Vector3(25.6, 0, 8)}], "min_y": -0.2},
		{"name": "bajada a la cripta y pasadizo hasta el pozo", "start": Vector3(-40, 0.1, 54), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-34, 0, 54)}, {"p": Vector3(-20, 0, 54)}, {"p": Vector3(-4, 0, 54)}, {"p": Vector3(1.8, 0, 50)}, {"p": Vector3(1.8, 0, 42)}, {"p": Vector3(0, 0, 32)},
			{"p": Vector3(0, 0, 10)}, {"p": Vector3(10.5, 0, 10)}], "min_y": D1 - 0.2},
		{"name": "Templo del Sol, puentes altos y pirámide", "start": Vector3(-78, 0.1, -14), "yaw": 0.0, "points": [
			{"p": Vector3(-78, 0, -20)}, {"p": Vector3(-78, 0, -36.4)}, {"p": Vector3(-70, 0, -36.8)}, {"p": Vector3(-46, 0, -37)}, {"p": Vector3(-42, 0, -36)}, {"p": Vector3(-13, 0, -31.2)}], "min_y": 9.0},
		{"name": "Templo de la Lluvia, puentes altos y pirámide", "start": Vector3(-78, 0.1, 14), "yaw": PI, "points": [
			{"p": Vector3(-78, 0, 20)}, {"p": Vector3(-78, 0, 36.4)}, {"p": Vector3(-70, 0, 36.8)}, {"p": Vector3(-46, 0, 37)}, {"p": Vector3(-42, 0, 36)}, {"p": Vector3(-13, 0, 31.2)}], "min_y": 9.0},
		{"name": "gran escalinata en diagonal", "start": Vector3(-34, 0.1, -5), "yaw": -PI / 2.0, "points": [{"p": Vector3(-2, 0, 5)}], "min_y": TOP - 0.5},
		{"name": "muro del juego de pelota", "start": Vector3(-64, 0.1, 14.2), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(-60, 0, 14.2)}, {"p": Vector3(-49.5, 0, 14.2)}, {"p": Vector3(-46, 0, 10.5)}], "min_y": 5.5},
		{"name": "galería de columnas y puente de los pilares", "start": Vector3(57, d, -10), "yaw": 0.0, "points": [
			{"p": Vector3(57, 0, -24)}, {"p": Vector3(66.5, 0, -33.5)}, {"p": Vector3(78, 0, -32)}, {"p": Vector3(100, 0, -32)}, {"p": Vector3(100, 0, -16)}, {"p": Vector3(100, 0, 15)}], "min_y": D2 - 0.5},
		{"name": "galería del corazón y su escalera", "start": Vector3(110, d, -32), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(139.5, 0, -32)}, {"p": Vector3(139.5, 0, -17)}], "min_y": D3 - 0.2},
		{"name": "cámara de las ofrendas y escalera sur", "start": Vector3(57, d, 10), "yaw": PI, "points": [
			{"p": Vector3(57, 0, 25)}, {"p": Vector3(70, 0, 30)}, {"p": Vector3(88, 0, 30)}, {"p": Vector3(113, 0, 31)}, {"p": Vector3(113, 0, 20)}], "min_y": D3 - 0.2},
		{"name": "escalera del pilar sur", "start": Vector3(117, e, 16), "yaw": PI / 2.0, "points": [{"p": Vector3(112, 0, 16)}, {"p": Vector3(100, 0, 16)}], "min_y": D2 - 0.5},
		{"name": "salto al cenote desde el patio trasero", "start": Vector3(100, 0.1, 0), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(106.5, 0, 0), "jump": 1}, {"p": Vector3(113, 0, 0), "land": true}], "min_y": D3 - 0.2},
		{"name": "rodeo de la pirámide por el sur", "start": Vector3(-14, 0.1, 60), "yaw": -PI / 2.0, "points": [
			{"p": Vector3(24, 0, 60)}, {"p": Vector3(70, 0, 61)}, {"p": Vector3(80, 0, 20)}], "min_y": -0.2},
	]
	wallrun_checks = [
		{"name": "juego de pelota", "p": Vector3(-60, 0.1, -6.0), "dir": Vector3(1, 0, -0.45)},
		{"name": "muralla norte", "p": Vector3(-20, 0.1, -59.4), "dir": Vector3(1, 0, -0.45)},
		{"name": "muro sur del corazón", "p": Vector3(96, e, 33), "dir": Vector3(1, 0, 0.45)},
		{"name": "pared del pozo", "p": Vector3(18.5, 0.1, -11.0), "dir": Vector3(-1, 0, 0.5)},
	]
