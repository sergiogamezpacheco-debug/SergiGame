class_name SamuraiInfernal
extends Enemy
## JEFE FINAL DE LA PRIMERA CAPA: el Samurái infernal, señor de la fortaleza del nivel 5.
## Armadura samurái lacada negra y roja con bordes dorados y grietas rojas, kabuto con
## grandes cuernos dorados, máscara de calavera con ojos rojos, capa desgarrada, katana
## gigantesca al rojo y un cuervo que vuela siempre sobre él (así se reconoce al verdadero).
##
## Habilidades (todas avisan antes y se pueden esquivar):
##   1 Corte dimensional    se envuelve en humo, desaparece y reaparece DELANTE de ti; alza la
##                          katana (anillo rojo) y da un tajo horizontal con estela roja.
##                          Se esquiva saltando o saliendo del anillo.
##   2 Danza de las 4 muertes  cuatro cortes, cada uno desde un lado distinto (se mueve a tu
##                          alrededor); el último es un golpe al suelo con una onda que avanza
##                          por el suelo (sáltala).
##   3 Espada ardiente      clava la katana (franja roja en el suelo), la saca en llamas y
##                          lanza una ola de fuego ancha hacia delante (apártate o sáltala).
##   4 Persecución infernal varias embestidas hacia ti (cada una corrige poco el rumbo) y un
##                          corte vertical devastador en línea (franja roja).
##   5 Mil hojas            anillo rojo a su alrededor y una lluvia de cortes dentro; al
##                          terminar se queda arrodillado y vendido (recibe más daño).
##   6 Réplicas demoníacas  tres copias de energía roja te atacan desde distintos lados; solo
##                          el verdadero (cuernos dorados y el cuervo encima) recibe daño.
##   7 Contraataque perfecto  postura de guardia: desvía los disparos frontales (no las
##                          explosiones, los rayos ni el cuerpo a cuerpo); si te acercas,
##                          contraataca. No la aguanta mucho y al bajarla queda vendido.
## Segunda fase "Rey de las llamas" al 40 % de vida: se transforma (grietas al rojo, katana
## más grande envuelta en fuego, capa agitada, la sala se tiñe de rojo), es más rápido,
## encadena habilidades (corte dimensional → persecución, danza → espada ardiente), lanza
## tres olas de fuego y sus cortes dejan el suelo ardiendo.
## Todos los valores ajustables están justo debajo.

enum State { INTRO, STALK, DIM_TELL, DIM_GONE, DIM_WIND, DANZA_MOVE, DANZA_WIND, DANZA_SLAM,
	ARD_PLANT, ARD_RELEASE, PERS_WIND, PERS_DASH, PERS_PAUSE, PERS_CUT_WIND, MIL_WIND, MIL_CUTS,
	REPLICAS, GUARD, COUNTER, RECOVER, TRANSFORM }

## El jefe que está en pie ahora (lo usa la barra de vida del HUD).
static var current: SamuraiInfernal
## Las pruebas automáticas se saltan la presentación.
static var default_skip_intro := false
## El nivel la activa cuando otro jefe viene detrás (Ronin carmesí): al morir se queda de rodillas en
## vez de arder, y en `fallen` lo espera quien lo va a rematar. Si nadie viene, se va igualmente.
static var awaits_rival := false
static var fallen: SamuraiInfernal

# ------------------------------------------------------------------ valores ajustables
var health_value := 4500.0            # Juggernaut 650, Ninja 150
var phase2_at := 0.4                  # fracción de vida a la que empieza "Rey de las llamas"
var model_scale := 1.85               # el Ninja mide 1 (unos 1,9 m); él, unos 3,6 m
var walk_speed := [5.0, 6.5]          # [fase 1, fase 2]
var turn_rate := [2.2, 3.0]           # radianes por segundo (gira con peso)
var rest := [[1.3, 1.9], [0.7, 1.1]]  # descanso entre habilidades (mín., máx.)
var windup_scale := [1.0, 0.78]       # los avisos duran menos en la fase 2
var intro_time := 4.4
var transform_time := 3.2
# 1 Corte dimensional
var dim_tell := 0.7
var dim_gone := 0.35
var dim_front := 3.4                  # a cuántos metros delante de ti reaparece
var dim_wind := 0.5
var dim_reach := 4.6
var dim_arc := 160.0
var dim_damage := [26.0, 30.0]
# 2 Danza de las cuatro muertes
var danza_move := 0.22
var danza_offset := 3.6
var danza_clear := 1.6      # distancia a la que te rodea al cambiar de lado
var danza_wind := 0.42
var danza_reach := 4.0
var danza_damage := [14.0, 17.0]
var slam_wind := 0.5
var wave_speed := 15.0                # onda por el suelo
var wave_max := [18.0, 22.0]
var wave_damage := [20.0, 24.0]
# 3 Espada ardiente
var ard_plant := 1.1
var fire_speed := 15.0
var fire_width := 9.0
var fire_height := 1.5                # por encima de esto (saltando) no te alcanza
var fire_range := 30.0
var fire_damage := [30.0, 34.0]
# 4 Persecución infernal
var pers_wind := 0.5
var pers_dashes := [3, 4]
var pers_speed := [22.0, 25.0]
var pers_dash_time := 0.3
var pers_pause := 0.22
var pers_turn := 50.0                 # grados que puede corregir entre embestidas
var pers_contact := 12.0
var pers_cut_wind := 0.55
var pers_cut_len := 7.0
var pers_cut_width := 2.6
var pers_cut_damage := [36.0, 40.0]
# 5 Mil hojas
var mil_wind := 0.9
var mil_time := [1.8, 2.2]
var mil_radius := 5.5
var mil_tick := 0.12
var mil_damage := [5.0, 6.0]
var exposed_time := [1.8, 1.3]
var exposed_mult := 1.6
# 6 Réplicas
var rep_cast := 0.9
var rep_radius := 9.0
var rep_wind := 0.55
var rep_lunge_speed := 20.0
var rep_reach := 3.2
var rep_ghost_damage := 14.0
var rep_real_damage := 22.0
# 7 Contraataque perfecto
var guard_time := [2.2, 1.6]
var guard_max_damage := 60.0          # impactos directos más fuertes le atraviesan la guardia
var guard_arc := 75.0
var counter_range := 4.6
var counter_damage := [30.0, 34.0]
# Comunes
var recover_mult := 1.3               # daño extra que recibe mientras se recupera de un ataque
var burn_dps := 12.0                  # suelo ardiendo (fase 2)
var burn_time := 2.5
var crit_mult := 1.6                  # la máscara (cabeza) es su punto débil
var immobilize_factor := 0.35         # las llamas del Infierno líquido le clavan menos tiempo
var cooldowns := {"replicas": 16.0, "mil_hojas": 9.0, "guardia": 7.0, "ardiente": 6.0}

# ------------------------------------------------------------------ estado
var state := State.INTRO
var phase := 1
var timer := 0.0
var cooldown := 1.0
var skip_intro := false
var force_attack := ""
var last_attack := ""
var phase_flash := 0.0                 # el HUD muestra "REY DE LAS LLAMAS" mientras > 0
var vanished := false
# Contadores (pruebas)
var used := {}
var hits_by := {}
var deflects := 0
var counters := 0
var ghosts_made := 0
var ghost_hits_taken := 0
var transforms := 0
var fire_waves := 0
var ground_waves := 0

var hold_pose := false                 # ya lo están cortando: no mueve nada

var _cds := {}
var _recent_dmg := 0.0
var _rec_vuln := 1.0
var _sub := 0
var _dir := Vector3.FORWARD
var _target := Vector3.ZERO
var _queue: Array[String] = []
var _dash_hit := false
var _mil_t := 0.0
var _danza_base := 0.0
var _danza_speed := 0.0
var _danza_path: Array[Vector3] = []   # puntos que le quedan por recorrer en el paso actual
var _attackers: Array = []            # réplicas: [{node, real, t, stage, dir, from, hit}]
var _waves: Array = []                # olas de fuego: [{node, pos, dir, w, d, hit}]
var _rings: Array = []                # ondas por el suelo: [{node, c, r, max, hit}]
var _burns: Array = []                # suelo ardiendo: [{node, p, t}]
var _trails: Array = []               # estelas: [{node, t, max}]
var _base_layer := 0
var _env_from := {}
var _env: Environment

var _legs: Array[Node3D] = []
var _torso: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _sword: Node3D
var _blade: Node3D
var _cape: Array[Node3D] = []
var _skirt: Array[Node3D] = []
var _crow: Node3D
var _crow_wings: Array[Node3D] = []
var _flames: CPUParticles3D
var _eye_mat: StandardMaterial3D
var _blade_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _ring_mil: MeshInstance3D
var _ring_dim: MeshInstance3D
var _line: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _wave_mat: StandardMaterial3D
var _fire_mat: StandardMaterial3D


func _build() -> void:
	plated = true
	enemy_name = "Samurái infernal"
	max_health = health_value
	color = Color(1, 0.12, 0.06)
	radius = 1.0
	crit_multiplier = crit_mult
	heavy = true
	accel = 26.0
	sight_range = 90.0
	death_time = 3.8
	death_sound = "creature_death"
	_base_layer = WeaponController.LAYER_ENEMY
	skip_intro = default_skip_intro
	var S := model_scale
	var b := BoxShape3D.new()
	b.size = Vector3(1.4, 3.0, 1.0)
	add_shape(b, Vector3(0, 1.5, 0))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.62, 0.62, 0.62)
	weak_shape = add_shape(hb, Vector3(0, 3.34, 0))

	var black := make_mat(Color(0.045, 0.04, 0.05), 0.02, 0.45, 0.4)
	var lacquer := make_mat(Color(0.42, 0.035, 0.03), 0.06, 0.3, 0.35)
	_gold_mat = make_mat(Color(0.8, 0.55, 0.16), 0.18, 0.9, 0.3)
	var bone := make_mat(Color(0.78, 0.74, 0.64), 0.04, 0.0, 0.7)
	var cloth := make_mat(Color(0.06, 0.04, 0.05), 0.02, 0.0, 0.95)
	_crack_mat = glow_mat(Color(1, 0.12, 0.04), 0.7)
	_eye_mat = glow_mat(Color(1, 0.05, 0.03), 0.2)
	_blade_mat = glow_mat(Color(1, 0.3, 0.06), 0.6)
	var LP := LowPoly
	visual.scale = Vector3.ONE * S

	# Piernas: muslo acorazado, rodillera, espinillera roja con dorado (suneate) y bota.
	for sx in [-1.0, 1.0]:
		var leg := add_pivot(Vector3(sx * 0.19, 0.95, 0))
		add_mesh(LP.loft([[-0.48, 0.11, 0.12], [-0.2, 0.14, 0.15], [0.02, 0.13, 0.14]], 0.04, 0.01, 41), Vector3.ZERO, black, leg)
		add_mesh(LP.block(Vector3(0.2, 0.16, 0.1), 0.03, 0.7, 0.0, 42), Vector3(0, -0.5, -0.12), _gold_mat, leg)
		add_mesh(LP.loft([[-0.9, 0.1, 0.11], [-0.52, 0.13, 0.14]], 0.035, 0.01, 43), Vector3.ZERO, lacquer, leg)
		add_mesh(box(Vector3(0.02, 0.3, 0.02)), Vector3(0, -0.72, -0.15), _gold_mat, leg)
		add_mesh(LP.block(Vector3(0.2, 0.1, 0.36), 0.035, 0.75, 0.0, 44), Vector3(0, -0.9, -0.08), black, leg)
		_legs.append(leg)

	_torso = add_pivot(Vector3(0, 0.95, 0))
	# Faldar de placas (kusazuri): cuatro placas rojas que se mecen al andar.
	for i in 4:
		var a := i * PI / 2.0
		var pl := add_pivot(Vector3(sin(a) * 0.2, 0.02, cos(a) * 0.15), _torso)
		pl.rotation.y = a
		add_mesh(LP.loft([[-0.42, 0.2, 0.03], [0.0, 0.15, 0.03]], 0.02, 0.0, 45 + i), Vector3(0, 0, 0.03), lacquer, pl)
		add_mesh(box(Vector3(0.38, 0.03, 0.035)), Vector3(0, -0.4, 0.05), _gold_mat, pl)
		for k in 2:
			add_mesh(box(Vector3(0.36, 0.02, 0.04)), Vector3(0, -0.13 - k * 0.13, 0.05), black, pl)
		_skirt.append(pl)
	# Coraza (do) negra con franjas doradas y grietas rojas que brillan.
	add_mesh(LP.loft([[-0.02, 0.22, 0.16], [0.2, 0.27, 0.19], [0.5, 0.34, 0.22], [0.72, 0.33, 0.2], [0.8, 0.2, 0.15]], 0.07, 0.01, 50), Vector3.ZERO, black, _torso)
	for k in 3:
		add_mesh(box(Vector3(0.6 - k * 0.04, 0.025, 0.02)), Vector3(0, 0.22 + k * 0.16, -0.21), _gold_mat, _torso)
	for c: Array in [[Vector3(-0.1, 0.45, -0.215), 0.5, 0.26], [Vector3(0.12, 0.33, -0.215), -0.7, 0.2], [Vector3(0.02, 0.6, -0.21), 0.2, 0.18], [Vector3(-0.16, 0.25, -0.2), -0.3, 0.14]]:
		var cr := add_mesh(box(Vector3(0.022, c[2], 0.02)), c[0], _crack_mat, _torso)
		cr.rotation.z = c[1]
	# Hombreras (sode) grandes en capas, rojas con borde dorado.
	for sx in [-1.0, 1.0]:
		var sh := add_pivot(Vector3(sx * 0.4, 0.74, 0), _torso)
		for k in 3:
			var pl := add_mesh(LP.block(Vector3(0.32, 0.12, 0.34), 0.03, 0.92, 0.0, 51 + k), Vector3(sx * 0.03 * k, -k * 0.11, 0), lacquer if k < 2 else black, sh)
			pl.rotation.z = -sx * (0.35 + k * 0.08)
			add_mesh(box(Vector3(0.33, 0.02, 0.35)), Vector3(sx * 0.03 * k, -k * 0.11 - 0.06, 0), _gold_mat, sh).rotation.z = -sx * (0.35 + k * 0.08)
	# Capa desgarrada: cinco tiras que cuelgan de los hombros.
	for i in 5:
		var cp := add_pivot(Vector3((i - 2) * 0.13, 0.74, 0.2), _torso)
		var l := 1.05 + (0.15 if i % 2 == 0 else -0.05)
		add_mesh(LP.loft([[-l, 0.05, 0.012], [-l * 0.5, 0.075, 0.014], [0.0, 0.08, 0.016]], 0.01), Vector3.ZERO, cloth, cp)
		add_mesh(LP.spike(0.06, 0.22, 3), Vector3(0, -l - 0.08, 0), cloth, cp).rotation.x = PI
		_cape.append(cp)

	# Cabeza: kabuto con visera, cubrenuca ancho, cuernos dorados y máscara de calavera.
	_head = add_pivot(Vector3(0, 0.8, 0), _torso)
	add_mesh(LP.loft([[0.06, 0.15, 0.15], [0.2, 0.17, 0.17], [0.3, 0.12, 0.13], [0.36, 0.04, 0.05]], 0.05, 0.01, 60), Vector3.ZERO, black, _head)
	add_mesh(LP.loft([[0.0, 0.32, 0.27, 0.0, 0.04], [0.1, 0.2, 0.19, 0.0, 0.02]], 0.04, 0.0, 61), Vector3(0, 0.02, 0.02), lacquer, _head)
	add_mesh(box(Vector3(0.62, 0.025, 0.5)), Vector3(0, 0.0, 0.06), _gold_mat, _head)
	add_mesh(box(Vector3(0.34, 0.04, 0.1)), Vector3(0, 0.22, -0.16), _gold_mat, _head)
	for sx in [-1.0, 1.0]:
		var horn := add_mesh(LP.spike(0.045, 0.62, 4, -0.5), Vector3(sx * 0.1, 0.24, -0.16), _gold_mat, _head)
		horn.rotation = Vector3(-0.15, 0, -sx * 0.5)
	# Adorno central (oni rojo) y máscara de calavera con ojos rojos.
	add_mesh(LP.block(Vector3(0.1, 0.12, 0.05), 0.02, 0.7, 0.0, 62), Vector3(0, 0.3, -0.17), lacquer, _head)
	add_mesh(LP.loft([[-0.1, 0.09, 0.07], [0.04, 0.13, 0.08], [0.16, 0.12, 0.07]], 0.04, 0.012, 63), Vector3(0, 0.0, -0.1), bone, _head)
	for sx in [-1.0, 1.0]:
		add_mesh(box(Vector3(0.06, 0.045, 0.02)), Vector3(sx * 0.05, 0.1, -0.175), black, _head)
		var eye := add_mesh(box(Vector3(0.04, 0.025, 0.02)), Vector3(sx * 0.05, 0.1, -0.185), _eye_mat, _head)
		eye.rotation.z = sx * 0.25
	for k in 4:
		add_mesh(box(Vector3(0.018, 0.04, 0.02)), Vector3((k - 1.5) * 0.035, -0.06, -0.165), black, _head)

	# Brazos acorazados: el derecho empuña la katana gigantesca.
	for sx in [-1.0, 1.0]:
		var arm := add_pivot(Vector3(sx * 0.42, 0.66, 0), _torso)
		add_mesh(LP.loft([[-0.32, 0.08, 0.085], [0.0, 0.1, 0.1]], 0.03, 0.01, 64), Vector3.ZERO, black, arm)
		add_mesh(LP.loft([[-0.66, 0.075, 0.08], [-0.32, 0.095, 0.1]], 0.03, 0.01, 65), Vector3.ZERO, lacquer, arm)
		add_mesh(box(Vector3(0.022, 0.2, 0.022)), Vector3(sx * 0.07, -0.5, -0.07), _crack_mat, arm)
		add_mesh(LP.block(Vector3(0.14, 0.12, 0.16), 0.03, 0.9, 0.0, 66), Vector3(0, -0.72, 0), black, arm)
		_arms.append(arm)
	_sword = add_pivot(Vector3(0, -0.74, 0), _arms[1])
	add_mesh(LP.loft([[-0.2, 0.03, 0.03], [0.2, 0.03, 0.03]], 0.01), Vector3.ZERO, black, _sword).rotation.x = -PI / 2.0
	add_mesh(LP.loft([[-0.018, 0.1, 0.1], [0.018, 0.1, 0.1]], 0.04), Vector3(0, 0, -0.22), _gold_mat, _sword).rotation.x = -PI / 2.0
	_blade = add_pivot(Vector3(0, 0, -0.24), _sword)
	var bl := add_mesh(LP.loft([[0.0, 0.02, 0.06], [0.8, 0.016, 0.058, 0.0, -0.03], [1.35, 0.01, 0.045, 0.0, -0.08]], 0.006), Vector3.ZERO, _blade_mat, _blade)
	bl.rotation.x = -PI / 2.0
	add_mesh(LP.spike(0.045, 0.24, 3, 0.2), Vector3(0, 0.08, -1.5), _blade_mat, _blade).rotation.x = -PI / 2.0
	# Llamas de la hoja (fase 2).
	_flames = CPUParticles3D.new()
	_flames.amount = 24
	_flames.lifetime = 0.45
	_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flames.emission_box_extents = Vector3(0.03, 0.05, 0.7)
	_flames.position = Vector3(0, 0.02, -0.75)
	_flames.direction = Vector3(0, 1, 0)
	_flames.spread = 25.0
	_flames.gravity = Vector3(0, 3.0, 0)
	_flames.initial_velocity_min = 0.6
	_flames.initial_velocity_max = 1.6
	_flames.scale_amount_min = 0.6
	_flames.scale_amount_max = 1.2
	var fm := QuadMesh.new()
	fm.size = Vector2(0.14, 0.2)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.albedo_color = Color(1, 0.45, 0.1, 0.8)
	fm.material = fmat
	_flames.mesh = fm
	_flames.emitting = false
	_blade.add_child(_flames)

	# El cuervo: siempre vuela sobre el verdadero (fuera del modelo escalado).
	_crow = Node3D.new()
	add_child(_crow)
	var crow_mat := make_mat(Color(0.03, 0.03, 0.035), 0.0, 0.2, 0.6)
	add_mesh(LP.loft([[-0.22, 0.05, 0.06], [0.0, 0.09, 0.1], [0.18, 0.06, 0.07], [0.3, 0.02, 0.02]], 0.02), Vector3.ZERO, crow_mat, _crow).rotation.x = -PI / 2.0
	add_mesh(LP.spike(0.03, 0.12, 3), Vector3(0, 0.02, -0.34), _gold_mat, _crow).rotation.x = -PI / 2.0
	add_mesh(box(Vector3(0.02, 0.02, 0.02)), Vector3(0.04, 0.05, -0.22), _eye_mat, _crow)
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 0.06, 0.02, 0)
		_crow.add_child(w)
		var wm := add_mesh(LP.loft([[0.0, 0.1, 0.012], [0.5, 0.07, 0.01], [0.75, 0.02, 0.008]], 0.01), Vector3.ZERO, crow_mat, w)
		wm.rotation.z = -sx * PI / 2.0
		_crow_wings.append(w)
	add_mesh(LP.loft([[0.0, 0.08, 0.01], [0.22, 0.05, 0.01]], 0.01), Vector3(0, 0, 0.2), crow_mat, _crow).rotation.x = PI / 2.0

	# Avisos en el suelo.
	_ring_mil = make_ground_warning(mil_radius)
	_ring_dim = make_ground_warning(dim_reach)
	_line = MeshInstance3D.new()
	_line.mesh = box(Vector3(1, 1, 1))
	_line.material_override = _warn_material()
	_line.top_level = true
	_line.visible = false
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_ghost_mat = _fx_mat(Color(1, 0.1, 0.06, 0.45), 2.0)
	_wave_mat = _fx_mat(Color(1, 0.25, 0.08, 0.75), 3.0)
	_fire_mat = _fx_mat(Color(1, 0.42, 0.08, 0.8), 3.5)


func _fx_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r * energy * 0.5, c.g * energy * 0.5, c.b * energy * 0.5, c.a)
	return m


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	if fallen == self:
		fallen = null
	for l: Array in [_waves, _rings, _burns, _trails]:
		for d: Dictionary in l:
			if is_instance_valid(d["node"]):
				(d["node"] as Node).queue_free()
	for a: Dictionary in _attackers:
		if not a["real"] and is_instance_valid(a["node"]):
			(a["node"] as Node).queue_free()


func _ph(arr: Array) -> Variant:
	return arr[phase - 1]


func _w(t: float) -> float:
	return t * float(windup_scale[phase - 1])


# ------------------------------------------------------------------ daño

func invulnerable() -> bool:
	return state == State.INTRO or state == State.TRANSFORM or vanished


func vulnerable_multiplier() -> float:
	if state == State.RECOVER:
		return _rec_vuln
	return 1.0


func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if not alive:
		return {}
	if invulnerable():
		if Fx.instance:
			Fx.instance.spark(point, Color(1, 0.3, 0.1), 0.8)
		return {"blocked": true}
	if state == State.GUARD and amount <= guard_max_damage and _is_frontal(point):
		_deflect(point)
		return {"blocked": true, "deflected": true}
	return super.apply_damage(amount, point, shape_idx)


func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if not alive or invulnerable():
		return {}
	return super.apply_area_damage(amount, point)


func _is_frontal(point: Vector3) -> bool:
	var to := point - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return true
	return rad_to_deg((-global_transform.basis.z).angle_to(to.normalized())) <= guard_arc


func _deflect(point: Vector3) -> void:
	deflects += 1
	if Fx.instance:
		Fx.instance.spark(point, Color(1, 0.85, 0.5), 1.6)
	Sfx.play("samurai_clang", randf_range(0.9, 1.1), -2.0)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	var limit := max_health * phase2_at
	if phase == 1 and health - dmg <= limit:
		# Ningún golpe se salta la segunda fase: se queda en el 40 % y se transforma.
		dmg = maxf(health - limit, 0.0)
		var res := super._take(dmg, point, crit)
		_start_transform()
		return res
	_recent_dmg += dmg
	return super._take(dmg, point, crit)


func immobilize(t: float) -> void:
	if invulnerable():
		return
	super.immobilize(t * immobilize_factor)


func _on_interrupt() -> bool:
	return false   # es un jefe: los golpes no le cortan los ataques


# ------------------------------------------------------------------ IA

func _ai(delta: float) -> void:
	for k in _cds.keys():
		_cds[k] = float(_cds[k]) - delta
	cooldown -= delta
	_recent_dmg = maxf(_recent_dmg - delta * 30.0, 0.0)
	phase_flash = maxf(phase_flash - delta, 0.0)
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	var tr: float = _ph(turn_rate)
	blocks_player = true
	uses_gravity = true
	match state:
		State.INTRO:
			_intro(delta, dir, dist)
		State.STALK:
			var want := dir if dist > 5.0 else Vector3.ZERO
			var go := nav_dir(want, delta) if want != Vector3.ZERO else Vector3.ZERO
			if not can_see_player():
				go = hunt_dir(delta)
			face(dir, delta * tr)
			var sp: float = _ph(walk_speed)
			velocity.x = go.x * sp
			velocity.z = go.z * sp
			if cooldown <= 0.0 and (can_see_player() or dist < 10.0) and absf(to_p.y) < 4.0:
				_pick(dist)
		State.DIM_TELL:
			_stop()
			face(dir, delta * tr)
			timer -= delta
			if Fx.instance and fmod(timer, 0.1) < delta:
				Fx.instance.burst(global_position + Vector3(0, randf_range(0.5, 3.0), 0), Color(0.3, 0.02, 0.03), 3, 3.0)
			set_glow(_eye_mat, Color(1, 0.05, 0.03) * (3.0 + 5.0 * absf(sin(anim_time * 20.0))))
			if timer <= 0.0:
				_vanish()
		State.DIM_GONE:
			_stop()
			uses_gravity = false
			timer -= delta
			if timer <= 0.0:
				_reappear()
		State.DIM_WIND:
			_stop()
			face(dir, delta * tr * 1.5)
			_ring_dim.visible = true
			_ring_dim.global_position = global_position + Vector3(0, 0.06, 0)
			set_glow(_blade_mat, Color(1, 0.3, 0.06) * (2.0 + 6.0 * (1.0 - timer / maxf(_w(dim_wind), 0.01))))
			timer -= delta
			if timer <= 0.0:
				_ring_dim.visible = false
				_sweep("dimensional", dim_reach, dim_arc, _ph(dim_damage), true)
				_after_attack("dimensional", 0.7 if phase == 1 else 0.45)
		State.DANZA_MOVE:
			burst_move = true
			_danza_move(delta)
			face(dir, delta * 12.0)
			timer -= delta
			if Fx.instance:
				Fx.instance.spark(global_position + Vector3(0, 1.4, 0), Color(1, 0.15, 0.05), 1.2)
			if timer <= 0.0 or _hit_wall():
				_stop()
				state = State.DANZA_SLAM if _sub == 3 else State.DANZA_WIND
				timer = _w(slam_wind if _sub == 3 else danza_wind)
				Sfx.play("samurai_tick", 1.0 + _sub * 0.1, -2.0)
				if _sub == 3:
					_ring_dim.visible = true
		State.DANZA_WIND:
			_stop()
			face(dir, delta * 6.0)
			set_glow(_blade_mat, Color(1, 0.3, 0.06) * (2.0 + 5.0 * absf(sin(anim_time * 30.0))))
			timer -= delta
			if timer <= 0.0:
				_sweep("danza", danza_reach, 150.0, _ph(danza_damage), false)
				_sub += 1
				_danza_step()
		State.DANZA_SLAM:
			_stop()
			face(dir, delta * 4.0)
			_ring_dim.global_position = global_position + Vector3(0, 0.06, 0)
			timer -= delta
			if timer <= 0.0:
				_ring_dim.visible = false
				_slam()
				_after_attack("danza", 1.0)
		State.ARD_PLANT:
			_stop()
			face(dir, delta * tr * 0.5)
			var k := 1.0 - timer / maxf(_w(ard_plant), 0.01)
			_show_line(global_position, -global_transform.basis.z, fire_width * (1.6 if phase == 2 else 1.0), fire_range * minf(k * 1.5, 1.0))
			if Fx.instance and randf() < 0.5:
				Fx.instance.spark(global_position - global_transform.basis.z * 1.6 + Vector3(randf_range(-0.5, 0.5), 0.2, 0), Color(1, 0.4, 0.1), 1.4)
			timer -= delta
			if timer <= 0.0:
				_line.visible = false
				_release_fire()
				state = State.ARD_RELEASE
				timer = 0.35
		State.ARD_RELEASE:
			_stop()
			timer -= delta
			if timer <= 0.0:
				_after_attack("ardiente", 0.9)
		State.PERS_WIND:
			_stop()
			face(dir, delta * tr * 2.0)
			set_glow(_eye_mat, Color(1, 0.05, 0.03) * (3.0 + 4.0 * absf(sin(anim_time * 18.0))))
			timer -= delta
			if timer <= 0.0:
				_dir = dir
				_start_dash()
		State.PERS_DASH:
			burst_move = true
			var spd: float = _ph(pers_speed)
			velocity.x = _dir.x * spd
			velocity.z = _dir.z * spd
			face(_dir, delta * 14.0)
			if Fx.instance and randf() < 0.6:
				Fx.instance.burst(global_position + Vector3(0, 1.2, 0), Color(0.6, 0.05, 0.03), 2, 2.0)
			if not _dash_hit and global_position.distance_to(player.global_position) < 2.0:
				_dash_hit = true
				_hit_player("embestida", pers_contact)
			timer -= delta
			if timer <= 0.0 or (dist < 2.6 and timer < pers_dash_time - 0.08) or _wall_ahead(_dir):
				_stop()
				_sub += 1
				if _sub >= int(_ph(pers_dashes)):
					state = State.PERS_CUT_WIND
					timer = _w(pers_cut_wind)
					Sfx.play("samurai_roar", 1.3, -6.0)
				else:
					state = State.PERS_PAUSE
					timer = pers_pause
		State.PERS_PAUSE:
			_stop()
			face(dir, delta * 8.0)
			timer -= delta
			if timer <= 0.0:
				# Corrige el rumbo, pero como mucho pers_turn grados.
				var a := atan2(_dir.x, _dir.z)
				var b := atan2(dir.x, dir.z)
				var y := rotate_toward(a, b, deg_to_rad(pers_turn))
				_dir = Vector3(sin(y), 0, cos(y))
				_start_dash()
		State.PERS_CUT_WIND:
			_stop()
			face(dir, delta * 1.5)   # apunta despacio: corriendo de lado a 12 m/s se sale de la franja
			_show_line(global_position, -global_transform.basis.z, pers_cut_width, pers_cut_len)
			set_glow(_blade_mat, Color(1, 0.3, 0.06) * (2.0 + 6.0 * absf(sin(anim_time * 26.0))))
			timer -= delta
			if timer <= 0.0:
				_line.visible = false
				_vertical_cut()
				_after_attack("persecucion", 1.0)
		State.MIL_WIND:
			_stop()
			face(dir, delta * tr)
			var k2 := clampf(1.0 - timer / maxf(_w(mil_wind), 0.01), 0.0, 1.0)
			_ring_mil.visible = true
			_ring_mil.global_position = global_position + Vector3(0, 0.06, 0)
			var s := 0.5 + 0.5 * k2
			_ring_mil.scale = Vector3(s, 0.05, s)
			timer -= delta
			if timer <= 0.0:
				_ring_mil.scale = Vector3(1, 0.05, 1)
				state = State.MIL_CUTS
				timer = float(_ph(mil_time))
				_mil_t = 0.0
				Sfx.play("samurai_roar", 1.5, -4.0)
		State.MIL_CUTS:
			if phase == 2 and dist > 2.0:
				velocity.x = dir.x * 2.0
				velocity.z = dir.z * 2.0
			else:
				_stop()
			_ring_mil.global_position = global_position + Vector3(0, 0.06, 0)
			_mil_t -= delta
			if _mil_t <= 0.0:
				_mil_t = mil_tick
				_mil_cut(dist, to_p.y)
			timer -= delta
			if timer <= 0.0:
				_ring_mil.visible = false
				used["mil_hojas"] = int(used.get("mil_hojas", 0)) + 1
				_recover(float(_ph(exposed_time)), exposed_mult)
		State.REPLICAS:
			_stop()
			_tick_replicas(delta)
		State.GUARD:
			_stop()
			face(dir, delta * tr * 1.5)
			set_glow(_blade_mat, Color(1, 0.75, 0.4) * (2.5 + absf(sin(anim_time * 8.0))))
			timer -= delta
			if dist < counter_range and absf(to_p.y) < 2.5:
				state = State.COUNTER
				timer = 0.14
				Sfx.play("samurai_clang", 0.7, 0.0)
			elif timer <= 0.0:
				used["guardia"] = int(used.get("guardia", 0)) + 1
				set_glow(_blade_mat, _blade_glow())
				_recover(0.8, recover_mult)
		State.COUNTER:
			_stop()
			face(dir, delta * 20.0)
			timer -= delta
			if timer <= 0.0:
				counters += 1
				used["guardia"] = int(used.get("guardia", 0)) + 1
				set_glow(_blade_mat, _blade_glow())
				_sweep("contraataque", counter_range + 0.4, 180.0, _ph(counter_damage), false)
				_recover(0.6, 1.0)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0, delta * 30.0)
			velocity.z = move_toward(velocity.z, 0, delta * 30.0)
			timer -= delta
			if timer <= 0.0:
				_next_or_rest()
		State.TRANSFORM:
			_transform(delta)
	_tick_effects(delta)
	_animate(delta)


# ------------------------------------------------------------------ entrada

func _intro(delta: float, dir: Vector3, dist: float) -> void:
	if skip_intro:
		timer = intro_time
	if timer == 0.0:
		Sfx.play("samurai_crow", 1.0, -2.0)
	timer += delta
	_stop()
	var t := timer
	set_glow(_eye_mat, Color(1, 0.05, 0.03) * clampf(t * 3.0, 0.2, 3.0))
	if t > 1.6:
		face(dir, delta * 2.0)
	if t >= 2.0 and t - delta < 2.0:
		Sfx.play("samurai_roar", 0.8, 2.0)
		player.add_shake(0.4)
		if Fx.instance:
			for k in 6:
				Fx.instance.burst(global_position + Vector3(randf_range(-1, 1), 2.6, randf_range(-1, 1)), Color(1, 0.35, 0.08), 6, 7.0)
	if t >= 3.2 and t - delta < 3.2 and not skip_intro:
		# Salta del estrado hacia el centro de la sala.
		var land := global_position + dir * clampf(dist - 7.0, 0.0, 12.0)
		var d := land - global_position
		var tt := 0.8
		velocity = Vector3(d.x / tt, GRAVITY * tt * 0.5, d.z / tt)
		burst_move = true
	if t > 3.2 and t < intro_time:
		burst_move = true
	if timer >= intro_time:
		_stop()
		if not skip_intro:
			_ground_wave(10.0, 0.0)
		set_glow(_blade_mat, _blade_glow())
		state = State.STALK
		cooldown = maxf(cooldown, 0.8)


# ------------------------------------------------------------------ elección de habilidad

func _pick(dist: float) -> void:
	var opts: Array[String] = []
	if dist < 7.0:
		opts.append_array(["danza", "mil_hojas", "dimensional"])
	elif dist < 16.0:
		opts.append_array(["persecucion", "ardiente", "dimensional", "danza", "replicas"])
	else:
		opts.append_array(["dimensional", "ardiente", "persecucion", "replicas"])
	if _recent_dmg > 50.0 and dist > 6.0:
		opts.append("guardia")
		opts.append("guardia")
	opts = opts.filter(func(o: String) -> bool: return float(_cds.get(o, 0.0)) <= 0.0)
	var pick := force_attack
	if pick == "ninguno":
		cooldown = 1.0
		return
	if pick == "":
		if opts.size() > 1:
			opts.erase(last_attack)
		if opts.is_empty():
			cooldown = 0.4
			return
		pick = opts[randi() % opts.size()]
	_begin(pick)


func _begin(pick: String) -> void:
	last_attack = pick
	attacks_started += 1
	if cooldowns.has(pick):
		_cds[pick] = float(cooldowns[pick]) * (0.75 if phase == 2 else 1.0)
	set_glow(_eye_mat, _eye_glow())
	match pick:
		"dimensional":
			state = State.DIM_TELL
			timer = _w(dim_tell)
			Sfx.play("samurai_vanish", 0.8, -2.0)
		"danza":
			_sub = 0
			_danza_base = randf() * TAU
			_danza_step()
		"ardiente":
			state = State.ARD_PLANT
			timer = _w(ard_plant)
			Sfx.play("samurai_fire", 0.6, -3.0)
		"persecucion":
			_sub = 0
			state = State.PERS_WIND
			timer = _w(pers_wind)
			Sfx.play("samurai_roar", 1.2, -4.0)
		"mil_hojas":
			state = State.MIL_WIND
			timer = _w(mil_wind)
			Sfx.play("samurai_tick", 0.7, 0.0)
		"replicas":
			_start_replicas()
		"guardia":
			state = State.GUARD
			timer = float(_ph(guard_time))
			Sfx.play("samurai_clang", 1.3, -6.0)


## Tras un ataque: en la fase 2 encadena otra habilidad; si no, se recupera.
func _after_attack(name: String, rec: float) -> void:
	used[name] = int(used.get(name, 0)) + 1
	set_glow(_blade_mat, _blade_glow())
	set_glow(_eye_mat, _eye_glow())
	if phase == 2 and force_attack == "":
		match name:
			"dimensional":
				if randf() < 0.5:
					_queue.append("persecucion")
			"danza":
				_queue.append("ardiente")
			"persecucion":
				if global_position.distance_to(player.global_position) < 6.0 and float(_cds.get("mil_hojas", 0.0)) <= 0.0:
					_queue.append("mil_hojas")
	_recover(rec, recover_mult)


func _recover(t: float, mult: float) -> void:
	state = State.RECOVER
	timer = t
	_rec_vuln = mult


func _next_or_rest() -> void:
	if not _queue.is_empty():
		_begin(_queue.pop_front())
		return
	state = State.STALK
	var r: Array = _ph(rest)
	cooldown = randf_range(float(r[0]), float(r[1]))


# ------------------------------------------------------------------ 1 corte dimensional

func _vanish() -> void:
	vanished = true
	state = State.DIM_GONE
	timer = dim_gone
	visual.visible = false
	collision_layer = 0
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 1.8, 0), Color(0.5, 0.03, 0.04), 14, 6.0)
	Sfx.play("samurai_vanish", 1.2, 0.0)


func _reappear() -> void:
	var pf := -player.global_transform.basis.z
	pf.y = 0.0
	pf = pf.normalized() if pf.length() > 0.1 else Vector3.FORWARD
	var p := player.global_position
	var want := p + pf * dim_front
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), want + Vector3(0, 1.0, 0), WeaponController.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = (hit["position"] as Vector3) - pf * 1.2
		want.y = p.y
	var down := PhysicsRayQueryParameters3D.create(want + Vector3(0, 2.0, 0), want + Vector3(0, -6.0, 0), WeaponController.LAYER_WORLD)
	var g := get_world_3d().direct_space_state.intersect_ray(down)
	if not g.is_empty():
		want.y = (g["position"] as Vector3).y
	global_position = want
	velocity = Vector3.ZERO
	face(p - want, TAU)
	vanished = false
	visual.visible = true
	collision_layer = _base_layer
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 1.8, 0), Color(1, 0.08, 0.05), 14, 6.0)
	Sfx.play("samurai_vanish", 0.7, 0.0)
	state = State.DIM_WIND
	timer = _w(dim_wind)


# ------------------------------------------------------------------ 2 danza

func _danza_step() -> void:
	if _sub > 3:
		return
	var a := _danza_base + _sub * PI * 0.5 + randf_range(-0.35, 0.35)
	var to := player.global_position + Vector3(sin(a), 0, cos(a)) * danza_offset
	to.y = global_position.y
	_danza_path = _danza_route(to)
	var length := 0.0
	var prev := global_position
	for p in _danza_path:
		length += prev.distance_to(p)
		prev = p
	_danza_speed = minf(length / danza_move, 30.0)
	state = State.DANZA_MOVE
	timer = maxf(danza_move, length / 30.0)
	Sfx.play("ninja_dash", 0.6, -2.0)


## Camino hasta "to": directo, o rodeando al jugador si está en medio (antes chocaba con él y
## se quedaba pegado). Si hay paredes por todos lados, vacío: se queda donde está.
func _danza_route(to: Vector3) -> Array[Vector3]:
	var from := global_position
	var d := to - from
	var direct: Array[Vector3] = [to]
	var none: Array[Vector3] = []
	if d.length() < 0.1:
		return none
	var rel := player.global_position - from
	rel.y = 0.0
	var t := clampf(rel.dot(d) / d.length_squared(), 0.0, 1.0)
	if t <= 0.0 or (rel - d * t).length() >= danza_clear:
		return direct if _danza_free(from, to) else none
	var side := Vector3(-d.z, 0, d.x).normalized()
	if side.dot(rel) > 0.0:
		side = -side   # primero por el lado más corto
	for k: float in [1.0, -1.0]:
		var mid := from + rel + side * k * (danza_clear + 0.3)
		if _danza_free(from, mid) and _danza_free(mid, to):
			var around: Array[Vector3] = [mid, to]
			return around
	return none


func _danza_free(from: Vector3, to: Vector3) -> bool:
	var up := Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from + up, to + up, WeaponController.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _danza_move(delta: float) -> void:
	var step := Vector3.ZERO
	while not _danza_path.is_empty():
		step = _danza_path[0] - global_position
		step.y = 0.0
		if step.length() > _danza_speed * delta * 0.5:
			break
		_danza_path.pop_front()
		step = Vector3.ZERO
	var v := step.normalized() * minf(_danza_speed, step.length() / delta)
	velocity.x = v.x
	velocity.z = v.z


## Tocar al jugador también cuenta en is_on_wall(); aquí solo importan las paredes.
func _hit_wall() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider() != player and absf(c.get_normal().y) < 0.5:
			return true
	return false


func _slam() -> void:
	player.add_shake(0.35)
	Sfx.play("explosion", 0.7, -3.0)
	if Fx.instance:
		Fx.instance.burst(global_position - global_transform.basis.z * 2.0 + Vector3(0, 0.3, 0), Color(1, 0.2, 0.05), 14, 8.0)
	_ground_wave(float(_ph(wave_max)), float(_ph(wave_damage)))


## Onda que avanza por el suelo desde sus pies: se esquiva saltando.
func _ground_wave(max_r: float, dmg: float) -> void:
	ground_waves += 1
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = _wave_mat
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = global_position + Vector3(0, 0.15, 0)
	_rings.append({"node": mi, "c": global_position, "r": 0.5, "max": max_r, "dmg": dmg, "hit": dmg <= 0.0})


# ------------------------------------------------------------------ 3 espada ardiente

func _release_fire() -> void:
	Sfx.play("samurai_fire", 1.0, 2.0)
	player.add_shake(0.3)
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var dirs: Array[Vector3] = [fwd]
	if phase == 2:
		dirs.append(fwd.rotated(Vector3.UP, deg_to_rad(25.0)))
		dirs.append(fwd.rotated(Vector3.UP, deg_to_rad(-25.0)))
	for d in dirs:
		fire_waves += 1
		var node := Node3D.new()
		node.top_level = true
		add_child(node)
		for k in 9:
			var f := MeshInstance3D.new()
			f.mesh = LowPoly.spike(0.55, randf_range(1.3, 2.1), 4, 0.0)
			f.material_override = _fire_mat if k % 2 == 0 else _wave_mat
			f.position = Vector3((k - 4) * fire_width / 9.0, 0.0, randf_range(-0.3, 0.3))
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(f)
		node.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), global_position + d * 1.5 + Vector3(0, 0.05, 0))
		_waves.append({"node": node, "pos": global_position + d * 1.5, "dir": d, "d": 1.5, "hit": false})


# ------------------------------------------------------------------ 4 persecución

func _start_dash() -> void:
	state = State.PERS_DASH
	timer = pers_dash_time
	_dash_hit = false
	Sfx.play("ninja_dash", 0.5, 0.0)


func _vertical_cut() -> void:
	Sfx.play("samurai_slash", 0.7, 2.0)
	player.add_shake(0.4)
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	if Fx.instance:
		for k in 8:
			Fx.instance.burst(global_position + fwd * (k * pers_cut_len / 8.0 + 0.5) + Vector3(0, 0.3, 0), Color(1, 0.25, 0.05), 3, 5.0)
	_trail_line(global_position + Vector3(0, 0.1, 0), fwd, pers_cut_len)
	var to := player.global_position - global_position
	var along := to.dot(fwd)
	var side := absf(to.dot(fwd.cross(Vector3.UP)))
	if along > -0.5 and along < pers_cut_len + 0.4 and side < pers_cut_width * 0.5 + 0.3 and to.y < 2.2 and to.y > -1.5:
		_hit_player("persecucion", _ph(pers_cut_damage))
	if phase == 2:
		_burn(global_position + fwd * (pers_cut_len * 0.6))


# ------------------------------------------------------------------ 5 mil hojas

func _mil_cut(dist: float, dy: float) -> void:
	Sfx.play("ninja_slash", randf_range(0.7, 1.0), -4.0)
	if Fx.instance:
		var a := randf() * TAU
		Fx.instance.burst(global_position + Vector3(sin(a) * 2.5, randf_range(0.8, 2.6), cos(a) * 2.5), Color(1, 0.15, 0.05), 3, 5.0)
	rotate_y(0.5)
	if dist < mil_radius and dy < 2.4 and dy > -1.5:
		_hit_player("mil_hojas", _ph(mil_damage))


# ------------------------------------------------------------------ 6 réplicas

func _start_replicas() -> void:
	state = State.REPLICAS
	timer = 0.0
	_attackers.clear()
	Sfx.play("samurai_roar", 1.1, -2.0)
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 2.0, 0), Color(1, 0.05, 0.03), 16, 7.0)


func _make_ghost() -> Node3D:
	ghosts_made += 1
	var g := visual.duplicate() as Node3D
	g.top_level = true
	add_child(g)
	_ghostify(g)
	return g


func _ghostify(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = _ghost_mat
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c is CPUParticles3D:
			(c as CPUParticles3D).emitting = false
		_ghostify(c)


func _tick_replicas(delta: float) -> void:
	timer += delta
	if _attackers.is_empty():
		if timer < _w(rep_cast):
			return
		# Tres copias alrededor de ti y el verdadero en el cuarto hueco.
		var p := player.global_position
		var base := atan2(global_position.x - p.x, global_position.z - p.z)
		var order: Array = [1, 2, 3]
		order.shuffle()
		var real_slot := 3 if phase == 1 else randi() % 4
		var slots: Array[Vector3] = []
		for k in 4:
			var a := base + k * PI * 0.5
			var at := p + Vector3(sin(a), 0, cos(a)) * rep_radius
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), at + Vector3(0, 1.0, 0), WeaponController.LAYER_WORLD)
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty():
				at = (h["position"] as Vector3) - (at - p).normalized() * 1.5
			at.y = global_position.y
			slots.append(at)
		var step := 0.7 if phase == 1 else 0.5
		var n := 0
		for k in 4:
			var is_real := k == real_slot
			var node: Node3D = self if is_real else _make_ghost()
			var at: Vector3 = slots[0] if is_real and phase == 1 else slots[(order[k % 3] if not is_real else 0) if phase == 1 else k]
			if is_real:
				global_position = at if phase == 2 else global_position
			else:
				node.global_position = at
				node.global_basis = Basis.looking_at(Vector3(p.x - at.x, 0, p.z - at.z).normalized(), Vector3.UP).scaled(Vector3.ONE * model_scale)
				if Fx.instance:
					Fx.instance.burst(at + Vector3(0, 1.8, 0), Color(1, 0.05, 0.03), 8, 5.0)
			_attackers.append({"node": node, "real": is_real, "t": 0.3 + step * n, "stage": 0, "dir": Vector3.ZERO, "from": Vector3.ZERO, "hit": false})
			n += 1
		# El verdadero ataca el último en la fase 1.
		if phase == 1:
			_attackers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (not a["real"]) and b["real"])
			for i in _attackers.size():
				_attackers[i]["t"] = 0.3 + step * i
		return
	var all_done := true
	for a: Dictionary in _attackers:
		if a["stage"] >= 4:
			continue
		all_done = false
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			a["stage"] = 4
			continue
		a["t"] = float(a["t"]) - delta
		var pos := node.global_position
		var to := player.global_position - pos
		to.y = 0.0
		match int(a["stage"]):
			0:
				if a["real"]:
					face(to, delta * 4.0)
				if float(a["t"]) <= 0.0:
					a["stage"] = 1
					a["t"] = _w(rep_wind)
					Sfx.play("samurai_tick", 1.2 if a["real"] else 1.5, -4.0)
			1:
				if a["real"]:
					face(to, delta * 6.0)
					set_glow(_blade_mat, Color(1, 0.3, 0.06) * (2.0 + 5.0 * absf(sin(anim_time * 30.0))))
				if float(a["t"]) <= 0.0:
					a["stage"] = 2
					a["dir"] = to.normalized() if to.length() > 0.1 else Vector3.FORWARD
					a["from"] = pos
					a["t"] = minf(10.0, maxf(to.length() - 2.0, 0.0)) / rep_lunge_speed
			2:
				var d: Vector3 = a["dir"]
				if a["real"]:
					burst_move = true
					velocity.x = d.x * rep_lunge_speed
					velocity.z = d.z * rep_lunge_speed
					face(d, delta * 10.0)
				else:
					var stepv := d * rep_lunge_speed * delta
					var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.0, 0), pos + stepv * 3.0 + Vector3(0, 1.0, 0), WeaponController.LAYER_WORLD)
					if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						node.global_position = pos + stepv
				if Fx.instance and randf() < 0.5:
					Fx.instance.spark(pos + Vector3(0, 1.6, 0), Color(1, 0.1, 0.05), 1.0)
				if float(a["t"]) <= 0.0:
					a["stage"] = 3
					if a["real"]:
						_stop()
						_sweep("replicas", rep_reach, 140.0, rep_real_damage, false)
					else:
						_ghost_cut(node)
					a["t"] = 0.3
			3:
				if not a["real"]:
					node.scale = Vector3.ONE * model_scale * maxf(float(a["t"]) / 0.3, 0.05)
				if float(a["t"]) <= 0.0:
					a["stage"] = 4
					if not a["real"]:
						node.queue_free()
	if all_done:
		_attackers.clear()
		_after_attack("replicas", 1.0)


func _ghost_cut(g: Node3D) -> void:
	Sfx.play("ninja_slash", 0.8, -3.0)
	var fwd := -g.global_transform.basis.z.normalized()
	fwd.y = 0.0
	fwd = fwd.normalized()
	if Fx.instance:
		Fx.instance.burst(g.global_position + fwd * 1.5 + Vector3(0, 1.4, 0), Color(1, 0.1, 0.05), 6, 5.0)
	var to := player.global_position - g.global_position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() < rep_reach + 0.3 and rad_to_deg(fwd.angle_to(flat.normalized())) < 70.0 and to.y < 2.2 and to.y > -1.2:
		ghost_hits_taken += 1
		_hit_player("replicas", rep_ghost_damage, g.global_position)


# ------------------------------------------------------------------ golpes comunes

## Tajo horizontal delante de él (arco). `trail` deja una estela roja.
func _sweep(name: String, reach: float, arc: float, dmg: float, trail: bool) -> void:
	Sfx.play("samurai_slash", randf_range(0.9, 1.1), 0.0)
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	_trail_arc(global_position + Vector3(0, 1.6, 0), fwd, reach, arc * (1.0 if trail else 0.8))
	var to := player.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var ang := rad_to_deg(fwd.angle_to(flat.normalized())) if flat.length() > 0.05 else 0.0
	if flat.length() < reach + 0.3 and ang < arc * 0.5 and to.y < 1.9 and to.y > -1.2:
		_hit_player(name, dmg)
		if phase == 2:
			_burn(player.global_position)


func _hit_player(name: String, dmg: float, from := Vector3.INF) -> void:
	hits_by[name] = int(hits_by.get(name, 0)) + 1
	player.take_damage(dmg, global_position if from == Vector3.INF else from)
	player.add_shake(0.15)


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _show_line(from: Vector3, dir: Vector3, w: float, l: float) -> void:
	dir.y = 0.0
	dir = dir.normalized()
	if l < 0.2:
		_line.visible = false
		return
	_line.visible = true
	_line.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), from + dir * (l * 0.5) + Vector3(0, 0.06, 0))
	_line.scale = Vector3(w, 0.05, l)


# ------------------------------------------------------------------ efectos (olas, ondas, estelas, fuego)

func _trail_arc(c: Vector3, fwd: Vector3, r: float, arc: float) -> void:
	var node := Node3D.new()
	node.top_level = true
	add_child(node)
	var n := 9
	for k in n:
		var a := deg_to_rad(-arc * 0.5 + arc * k / (n - 1))
		var d := fwd.rotated(Vector3.UP, a)
		var mi := MeshInstance3D.new()
		mi.mesh = box(Vector3(0.12, 0.08, r * 0.38))
		mi.material_override = _ghost_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		mi.global_transform = Transform3D(Basis.looking_at(d.cross(Vector3.UP), Vector3.UP), c + d * r * 0.85)
	_trails.append({"node": node, "t": 0.6, "max": 0.6})


func _trail_line(from: Vector3, dir: Vector3, l: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = box(Vector3(0.5, 0.1, l))
	mi.material_override = _wave_mat
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), from + dir * l * 0.5)
	_trails.append({"node": mi, "t": 0.8, "max": 0.8})


func _burn(p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.2
	cm.bottom_radius = 2.2
	cm.height = 0.06
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = _fire_mat
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(p.x, global_position.y + 0.05, p.z)
	_burns.append({"node": mi, "p": mi.global_position, "t": burn_time})


func _tick_effects(delta: float) -> void:
	var pp := player.global_position
	# Olas de fuego: avanzan; te queman si te alcanzan sin saltar por encima.
	for w: Dictionary in _waves.duplicate():
		var node: Node3D = w["node"]
		var dir: Vector3 = w["dir"]
		var prev: float = w["d"]
		var d := prev + fire_speed * delta
		w["d"] = d
		var base: Vector3 = w["pos"] - dir * 1.5
		var at := base + dir * d
		node.global_position = at + Vector3(0, 0.05, 0)
		for f in node.get_children():
			(f as Node3D).scale = Vector3(1, 0.8 + 0.35 * absf(sin(anim_time * 14.0 + f.get_index())), 1)
		if Fx.instance and randf() < 0.4:
			Fx.instance.spark(at + dir.cross(Vector3.UP) * randf_range(-fire_width * 0.5, fire_width * 0.5) + Vector3(0, 0.6, 0), Color(1, 0.45, 0.1), 1.4)
		var rel := pp - base
		var along := rel.dot(dir)
		var side := absf(rel.dot(dir.cross(Vector3.UP)))
		if not w["hit"] and along >= prev - 0.6 and along <= d + 0.6 and side < fire_width * 0.5 and pp.y - at.y < fire_height:
			w["hit"] = true
			_hit_player("ardiente", _ph(fire_damage), at)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.8, 0), at + dir * 1.0 + Vector3(0, 0.8, 0), WeaponController.LAYER_WORLD)
		if d >= fire_range or not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			node.queue_free()
			_waves.erase(w)
	# Ondas por el suelo: se esquivan saltando.
	for r: Dictionary in _rings.duplicate():
		var mi: MeshInstance3D = r["node"]
		var prev_r: float = r["r"]
		var nr := prev_r + wave_speed * delta
		r["r"] = nr
		mi.scale = Vector3(nr, 1.0, nr)
		var c: Vector3 = r["c"]
		var dd := Vector2(pp.x - c.x, pp.z - c.z).length()
		if not r["hit"] and dd >= prev_r - 0.7 and dd <= nr + 0.7 and pp.y - c.y < 0.7 and pp.y - c.y > -1.5:
			r["hit"] = true
			_hit_player("onda", float(r["dmg"]), c)
		if nr >= float(r["max"]):
			mi.queue_free()
			_rings.erase(r)
	# Suelo ardiendo.
	for b: Dictionary in _burns.duplicate():
		b["t"] = float(b["t"]) - delta
		var bp: Vector3 = b["p"]
		if Vector2(pp.x - bp.x, pp.z - bp.z).length() < 2.2 and absf(pp.y - bp.y) < 1.2:
			player.take_damage(burn_dps * delta, bp)
		if Fx.instance and randf() < 0.15:
			Fx.instance.spark(bp + Vector3(randf_range(-1.5, 1.5), 0.3, randf_range(-1.5, 1.5)), Color(1, 0.4, 0.1), 1.2)
		if float(b["t"]) <= 0.0:
			(b["node"] as Node).queue_free()
			_burns.erase(b)
	# Estelas que se desvanecen.
	for t: Dictionary in _trails.duplicate():
		t["t"] = float(t["t"]) - delta
		var k := clampf(float(t["t"]) / float(t["max"]), 0.0, 1.0)
		var n: Node3D = t["node"]
		n.scale = Vector3(1, maxf(k, 0.05), 1) if n is MeshInstance3D else Vector3.ONE * (0.6 + 0.4 * k)
		if float(t["t"]) <= 0.0:
			n.queue_free()
			_trails.erase(t)


# ------------------------------------------------------------------ segunda fase

func _start_transform() -> void:
	if phase != 1:
		return
	phase = 2
	transforms += 1
	# Cancela lo que estuviera haciendo (avisos, copias).
	_ring_mil.visible = false
	_ring_dim.visible = false
	_line.visible = false
	for a: Dictionary in _attackers:
		if not a["real"] and is_instance_valid(a["node"]):
			(a["node"] as Node).queue_free()
	_attackers.clear()
	_queue.clear()
	if vanished:
		vanished = false
		visual.visible = true
		collision_layer = _base_layer
	state = State.TRANSFORM
	timer = 0.0
	phase_flash = 4.0
	_stop()
	Sfx.play("samurai_roar", 0.6, 4.0)
	_env = _find_env()
	if _env:
		_env_from = {"amb": _env.ambient_light_color, "fog": _env.fog_light_color, "dens": _env.fog_density}


func _find_env() -> Environment:
	var vp := get_viewport()
	if vp and vp.world_3d and vp.world_3d.environment:
		return vp.world_3d.environment
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		return (we as WorldEnvironment).environment
	return null


func _transform(delta: float) -> void:
	_stop()
	timer += delta
	var k := clampf((timer - 0.6) / 2.0, 0.0, 1.0)
	set_glow(_crack_mat, Color(1, 0.12, 0.04) * (0.7 + 3.5 * k))
	set_glow(_eye_mat, Color(1, 0.1, 0.03) * (2.0 + 3.0 * k))
	set_glow(_blade_mat, Color(1, 0.4, 0.06) * (1.0 + 3.0 * k))
	_blade.scale = Vector3.ONE * (1.0 + 0.45 * k)
	if k > 0.2:
		_flames.emitting = true
	if _env and not _env_from.is_empty():
		_env.ambient_light_color = (_env_from["amb"] as Color).lerp(Color(0.9, 0.35, 0.25), k * 0.7)
		_env.fog_light_color = (_env_from["fog"] as Color).lerp(Color(0.45, 0.08, 0.02), k)
		_env.fog_density = lerpf(float(_env_from["dens"]), 0.018, k)
	if Fx.instance and randf() < 0.3:
		var a := randf() * TAU
		Fx.instance.burst(global_position + Vector3(sin(a) * 2.0, randf_range(0.3, 3.4), cos(a) * 2.0), Color(1, 0.3, 0.06), 4, 5.0)
	if timer >= transform_time - 0.6 and timer - delta < transform_time - 0.6:
		player.add_shake(0.5)
		Sfx.play("samurai_fire", 0.7, 3.0)
		_ground_wave(12.0, 15.0)
	if timer >= transform_time:
		state = State.STALK
		cooldown = 0.5
		_queue.clear()
		if force_attack == "":
			_queue.append("dimensional")   # vuelve al combate con un corte dimensional


func _blade_glow() -> Color:
	return Color(1, 0.3, 0.06) * (0.6 if phase == 1 else 4.0)


func _eye_glow() -> Color:
	return Color(1, 0.05, 0.03) * (3.0 if phase == 1 else 5.0)


# ------------------------------------------------------------------ muerte y recompensa

func _on_death() -> void:
	_ring_mil.visible = false
	_ring_dim.visible = false
	_line.visible = false
	visual.visible = true
	_flames.emitting = false
	for a: Dictionary in _attackers:
		if not a["real"] and is_instance_valid(a["node"]):
			(a["node"] as Node).queue_free()
	_attackers.clear()
	Sfx.play("samurai_roar", 0.5, 4.0)
	# Solo consta al vencerlo en la campaña. No da nada: la Katana la da el Ronin carmesí.
	Progression.defeat_boss("samurai")
	if awaits_rival:
		fallen = self
		death_time = 10.0
		_clear_effects()
	if _env and not _env_from.is_empty():
		var tw := create_tween()
		tw.tween_property(_env, "fog_density", float(_env_from["dens"]), 3.0)


## Olas, ondas, suelo ardiendo y estelas que quedaran en la sala.
func _clear_effects() -> void:
	for l: Array in [_waves, _rings, _burns, _trails]:
		for d: Dictionary in l:
			if is_instance_valid(d["node"]):
				(d["node"] as Node).queue_free()
		l.clear()


## De rodillas, apoyado en la katana, a punto de morir.
func _last_stand() -> void:
	if hold_pose:
		return
	var kn := smoothstep(0.0, 0.9, _dying)
	_torso.rotation.x = lerpf(_torso.rotation.x, -0.42 * kn, 0.2) + sin(anim_time + _dying * 5.0) * 0.006
	_torso.position.y = 0.95 - 0.35 * kn
	_legs[0].rotation.x = -1.2 * kn
	_legs[1].rotation.x = 0.4 * kn
	_arms[1].rotation = Vector3(1.0, 0, 0.1) * kn
	_sword.rotation = Vector3(PI, 0, 0) * kn
	_head.rotation.x = -0.35 * kn
	visual.rotation.x = 0.0
	visual.position.y = -0.2 * kn
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - 0.6 * kn)
	if is_instance_valid(_crow):
		_crow.position += Vector3(0.0, 4.0, -3.0) * get_physics_process_delta_time()


func _death_anim(k: float) -> void:
	if fallen == self or hold_pose:
		_last_stand()
		return
	# Se arrodilla, clava la katana y arde hasta estallar.
	var kn := clampf(k / 0.35, 0.0, 1.0)
	_torso.rotation.x = lerpf(_torso.rotation.x, -0.5 * kn, 0.2)
	_torso.position.y = 0.95 - 0.35 * kn
	_legs[0].rotation.x = -1.2 * kn
	_legs[1].rotation.x = 0.4 * kn
	_arms[1].rotation = Vector3(1.0, 0, 0.1) * kn
	_sword.rotation = Vector3(PI, 0, 0) * kn
	visual.rotation.x = 0.0
	visual.position.y = -0.2 * kn
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.25, 0.05) * sin(k * PI) * 1.2
	if Fx.instance and randf() < 0.25:
		Fx.instance.burst(global_position + Vector3(randf_range(-1, 1), randf_range(0.5, 3.2), randf_range(-1, 1)), Color(1, 0.3, 0.05), 4, 4.0)
	if is_instance_valid(_crow):
		_crow.position += Vector3(0.0, 4.0, -3.0) * get_physics_process_delta_time()


func _finish_death() -> void:
	if Fx.instance:
		for i in 5:
			Fx.instance.burst(global_position + Vector3(randf_range(-1.2, 1.2), randf_range(0.5, 3.0), randf_range(-1.2, 1.2)), Color(1, 0.35, 0.08), 12, 9.0)
	Sfx.play("explosion", 0.6, 4.0)
	super._finish_death()


# ------------------------------------------------------------------ animación

func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / 6.0, 0.0, 1.3)
	var ph := anim_time * 7.0
	var f := clampf(delta * 14.0, 0.0, 1.0)
	var leg_swing := sin(ph) * 0.55 * minf(k, 1.0)
	var lean := 0.12 * k
	var crouch := 0.0
	var arm_l := Vector3(-leg_swing * 0.5, 0, 0.15)
	var arm_r := Vector3(0.5, 0, -0.25)            # katana baja, en guardia
	var sword := Vector3(-1.0, 0, 0)
	var head := Vector3.ZERO
	var cape_amp := 0.15 + 0.4 * minf(k, 1.0) + (0.5 if phase == 2 else 0.0)
	match state:
		State.INTRO:
			var t := timer
			var stand := clampf((t - 1.0) / 1.0, 0.0, 1.0)
			crouch = 1.2 * (1.0 - stand)
			arm_r = Vector3(0.3, 0, -0.2).lerp(Vector3(2.9, 0, 0.3), clampf((t - 2.0) / 0.5, 0.0, 1.0)) if t < 3.2 else Vector3(1.6, 0, 0.3)
			sword = Vector3(-0.3, 0, 0) if t > 2.0 else Vector3(PI * 0.9, 0, 0)
			head = Vector3(0.3 * (1.0 - stand), 0, 0)
		State.DIM_TELL:
			crouch = 0.7
			arm_r = Vector3(-0.3, 0, -0.6)
			sword = Vector3(-1.6, 0, 0)
			lean = 0.3
		State.DIM_WIND, State.DANZA_WIND:
			arm_r = Vector3(1.6, -1.2, 0.9)          # katana atrás, lista para el barrido
			sword = Vector3(-1.5, 0, 0)
			lean = -0.1
			crouch = 0.3
		State.DANZA_MOVE, State.PERS_DASH:
			lean = 0.6
			arm_r = Vector3(-0.4, 0, -0.5)
			sword = Vector3(-1.8, 0, 0)
			leg_swing = sin(anim_time * 22.0) * 0.9
		State.DANZA_SLAM, State.PERS_CUT_WIND:
			arm_r = Vector3(3.0, 0, 0.2)             # katana alzada sobre la cabeza
			arm_l = Vector3(2.8, 0, -0.2)
			sword = Vector3(-0.2, 0, 0)
			lean = -0.2
		State.ARD_PLANT:
			crouch = 0.9
			arm_r = Vector3(1.2, 0, 0.0)
			arm_l = Vector3(1.2, 0, 0.0)
			sword = Vector3(PI, 0, 0)                # clavada en el suelo
			lean = 0.4
		State.ARD_RELEASE:
			arm_r = Vector3(2.4, 0, 0.0)
			sword = Vector3(-0.6, 0, 0)
			lean = -0.2
		State.PERS_WIND:
			crouch = 0.6
			lean = 0.5
			arm_r = Vector3(-0.6, 0, -0.5)
			sword = Vector3(-1.9, 0, 0)
		State.MIL_WIND:
			arm_r = Vector3(1.2, -1.5, 0.8)
			sword = Vector3(-1.5, 0, 0)
			crouch = 0.4
		State.MIL_CUTS:
			var s := sin(anim_time * 40.0)
			arm_r = Vector3(1.4, s * 1.6, 0.6)
			sword = Vector3(-1.5, 0, 0)
			lean = 0.2
		State.REPLICAS:
			arm_r = Vector3(2.8, 0, 0.3)
			sword = Vector3(-0.3, 0, 0)
		State.GUARD:
			arm_r = Vector3(1.3, 0.9, 0.3)           # katana horizontal delante
			arm_l = Vector3(1.3, -0.7, -0.3)
			sword = Vector3(-1.5, 0, -1.4)
			crouch = 0.35
		State.COUNTER:
			arm_r = Vector3(1.6, -1.4, 0.6)
			sword = Vector3(-1.5, 0, 0)
			lean = 0.4
		State.RECOVER:
			if _rec_vuln >= exposed_mult - 0.01:
				crouch = 1.2                         # arrodillado, vendido
				arm_r = Vector3(1.0, 0, 0.1)
				sword = Vector3(PI, 0, 0)
				head = Vector3(0.4, 0, 0)
			else:
				lean = 0.3
				crouch = 0.25
				arm_r = Vector3(0.2, 0, -0.1)
		State.TRANSFORM:
			var tt := timer / transform_time
			if tt < 0.7:
				crouch = 1.1
				arm_r = Vector3(1.0, 0, 0.1)
				sword = Vector3(PI, 0, 0)
				head = Vector3(-0.6, 0, 0)            # mira al techo rugiendo
			else:
				arm_r = Vector3(3.0, 0, 0.3)
				sword = Vector3(-0.2, 0, 0)
			cape_amp = 1.4
	for i in _legs.size():
		var s2 := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, leg_swing * s2 - crouch * 0.7, f)
	_torso.rotation.x = lerpf(_torso.rotation.x, -lean - crouch * 0.15, f)
	_torso.position.y = lerpf(_torso.position.y, 0.95 - crouch * 0.28, f)
	bob.y = absf(sin(ph)) * 0.06 * minf(k, 1.0)
	_arms[0].rotation = _arms[0].rotation.lerp(arm_l, f)
	_arms[1].rotation = _arms[1].rotation.lerp(arm_r, f)
	_sword.rotation = _sword.rotation.lerp(sword, f)
	_head.rotation = _head.rotation.lerp(head, f)
	for i in _skirt.size():
		_skirt[i].rotation.x = lerpf(_skirt[i].rotation.x, (leg_swing * 0.4 if i % 2 == 0 else -leg_swing * 0.4) - crouch * 0.3, f)
	for i in _cape.size():
		var fl := sin(anim_time * (6.0 + cape_amp * 6.0) + i * 1.3) * 0.2 * cape_amp
		_cape[i].rotation.x = lerpf(_cape[i].rotation.x, 0.15 + 0.5 * minf(k, 1.0) + cape_amp * 0.3 + fl, f)
	# Cuervo: da vueltas sobre él batiendo las alas.
	if is_instance_valid(_crow):
		var ca := anim_time * 1.4
		var cr := 2.6
		_crow.position = Vector3(sin(ca) * cr, 5.4 + sin(anim_time * 2.3) * 0.3, cos(ca) * cr)
		_crow.rotation.y = ca + PI * 0.5 - rotation.y * 0.0
		var flap := sin(anim_time * 12.0) * 0.6
		_crow_wings[0].rotation.z = flap
		_crow_wings[1].rotation.z = -flap
