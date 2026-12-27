class_name GuardianSerpentino
extends Enemy
## JEFE DE MÉXICO: el Guardián Serpentino, guerrero del Templo de la Serpiente. Humanoide
## enorme con armadura de escamas verdes, placas doradas aztecas y penacho. Un brazo es un
## torrente de veneno sujeto por aros de bronce y acabado en unas fauces colosales; el otro es
## una serpiente que se estira. De la espalda le sale una cola.
##
## Todos los ataques avisan antes y se pueden esquivar. Los de una fase siguen en las siguientes.
## Fase 1 (100-60 %), el acechador: ataques sueltos.
##   zarpazo      abanico rojo por delante. Envenena.
##   lluvia       bolas de veneno que caen en los círculos rojos y dejan charcos.
##   cola         anillo rojo y barrido a ras de suelo: se salta.
##   embestida    franja roja y carrera en línea recta. Contra una pared queda aturdido.
##   mordedura    el brazo extensible sale en línea recta. Envenena.
##   erupcion     columnas de veneno en los puntos marcados.
##   minas        bolsas que revientan al acercarte o al rato.
## Fase 2 (60-25 %), la cacería: te rodea, y encadena persecución con veneno en el suelo.
##   cazador      varias embestidas seguidas; entre una y otra corrige el rumbo, con límite.
##   perseguidor  el brazo gira hacia ti mientras avanza, hasta gastar su giro.
##   salto        cae donde ibas a estar y suelta una onda baja: se salta.
##   grietas, charcos, zona   contaminan parte de la arena un rato.
## Fase 3 (25-0 %), la furia: guarda la distancia, lanza veneno andando y encadena hasta tres.
##   rio, anillo, oleada      cortan la arena; siempre hay salida (ver escape_ways).
##
## Los venenos del suelo están en guardian_hazards.gd y la cinemática en guardian_intro.gd.
##
## Los brazos y la cola son curvas: en cada fotograma se colocan sus tramos entre el hombro y
## la mano, así que cada pose se define solo con el punto donde está la mano.

enum State { INTRO, STALK, ZARPAZO_WIND, ZARPAZO, LLUVIA_WIND, LLUVIA, COLA_WIND, COLA,
	EMB_WIND, EMB_DASH, STUNNED, MORD_WIND, MORD_OUT, MORD_BACK, RECOVER, FLINCH, PHASE,
	CAZ_WIND, CAZ_DASH, PERS_WIND, PERS_OUT, PERS_BACK, SALTO_WIND, SALTO_AIR, CAST }

## El jefe que está en pie ahora (lo usa la barra de vida del HUD).
static var current: GuardianSerpentino
## Las pruebas automáticas se saltan la presentación.
static var default_skip_intro := false
## La arena del nivel: {"floor", "rect", "drains", "hide", "out", "flood"}. Vacío = sin cinemática
## (salas de pruebas): entra con su presentación corta.
static var stage := {}
## Ya se ha visto la presentación en la zona de pruebas (en la campaña se guarda en boss_fights).
static var intro_seen_here := false

# ------------------------------------------------------------------ valores ajustables
## Donde hay tres valores son los de [fase 1, fase 2, fase 3].
var health_value := 5600.0            # Samurái 4500
var phase_at := [0.6, 0.25]           # vida a la que empiezan las fases 2 y 3
var model_scale := 2.1                # unos 4,7 m de alto
var walk_speed := [4.6, 5.2, 5.8]
var turn_rate := [2.0, 2.3, 2.6]      # radianes por segundo
var rest := [[1.0, 1.5], [0.6, 0.95], [0.4, 0.7]]
var windup_scale := [1.0, 0.92, 0.82] # los avisos se acortan poco: siempre hay tiempo
var intro_time := 3.6
var phase_time := [1.6, 2.6]          # rugido al pasar a la fase 2 y a la Furia
# Veneno que se queda en el jugador
var poison_dps := 5.0
var poison_time := 4.0
# 1 Zarpazo venenoso
var zar_wind := 0.85
var zar_lock := 0.22                  # al final del aviso deja de girar
var zar_reach := 6.4
var zar_arc := 150.0
var zar_damage := [28.0, 30.0, 32.0]
# 2 Lluvia tóxica
var llu_wind := 0.8
var llu_balls := [5, 7, 8]
var llu_gap := 0.13
var llu_flight := 1.15                # segundos en el aire (el círculo rojo se ve todo ese rato)
var llu_spread := 6.0
var llu_radius := 2.1
var llu_damage := 14.0
var pool_time := [4.5, 6.5, 6.5]
var pool_radius := 2.0
var pool_dps := 10.0
var pool_max := 14
# 3 Latigazo de cola
var cola_wind := 0.85
var cola_time := 0.6                  # una vuelta entera
var cola_reach := 8.5
var cola_height := 0.9                # por encima de esto (saltando) no te alcanza
var cola_damage := [22.0, 24.0, 26.0]
# 4 Embestida de serpiente
var emb_wind := 0.95
var emb_lock := 0.3
var emb_speed := 24.0
var emb_time := 1.15
var emb_turn := 12.0                  # grados por segundo que puede corregir
var emb_width := 2.5
var emb_damage := [30.0, 32.0, 34.0]
var stun_time := [2.4, 2.1, 1.8]
var stun_mult := 1.5
# 5 Mordedura infernal
var mord_wind := 0.75
var mord_lock := 0.22
var mord_range := 16.0
var mord_speed := 36.0
var mord_radius := 1.35
var mord_damage := [26.0, 28.0, 30.0]
# Cazador venenoso (fase 2)
var caz_count := [3, 3, 4]
var caz_first := 0.85                 # aviso de la primera embestida
var caz_wind := 0.62                  # y de las siguientes
var caz_lock := 0.24                  # al final del aviso ya no gira
var caz_turn := 4.2                   # radianes por segundo que corrige entre embestidas
var caz_lead := 0.28                  # apunta un poco por delante si corres siempre hacia el mismo lado
var caz_speed := 27.0
var caz_time := 0.62
var caz_width := 2.4
var caz_damage := [18.0, 18.0, 20.0]
# Brazo perseguidor (fase 2)
var pers_wind := 0.85
var pers_lock := 0.15
var pers_speed := 21.0                # más lento que la mordedura: da tiempo a cambiar de lado
var pers_range := 22.0
var pers_turn := 78.0                 # grados por segundo
var pers_limit := 58.0                # grados en total: gastados, sigue recto
var pers_damage := [24.0, 24.0, 26.0]
# Salto depredador (fase 2)
var salto_wind := 0.6
var salto_time := 0.95                # en el aire (el círculo rojo se ve todo ese rato)
var salto_height := 3.4
var salto_lead := 0.5                 # segundos de carrera tuya que anticipa
var salto_radius := 3.4
var salto_damage := [28.0, 28.0, 30.0]
var onda_speed := 11.0
var onda_radius := 9.5
var onda_damage := 14.0
# Venenos de la arena
var cast_wind := 0.65
var eru_count := [5, 6, 8]            # 7 erupción
var eru_fuse := 1.15
var eru_radius := 1.7
var eru_height := 5.0
var eru_damage := 18.0
var mine_count := [3, 4, 5]           # 8 minas
var mine_life := 9.0
var mine_trigger := 2.3
var mine_fuse := 0.6
var mine_blast := 2.9
var mine_damage := 18.0
var crack_count := [5, 5, 6]          # 9 grietas
var crack_fuse := 0.95
var crack_length := 17.0
var crack_speed := 20.0
var crack_hold := 5.0
var pud_count := [3, 3, 4]            # 10 charcos expansivos
var pud_start := 1.1
var pud_radius := 3.5
var pud_grow := 3.5
var pud_time := 8.0
var pud_damage := 12.0                # si te cae encima el proyectil
var zone_radius := 9.0                # 11 zona contaminada
var zone_fuse := 1.9
var zone_time := 7.0
var river_fuse := 1.4                 # 12 río
var river_width := 5.0
var river_speed := 24.0
var river_hold := 6.0
var ring_radius := 8.5                # 13 anillo
var ring_end := 2.0
var ring_fuse := 1.0
var ring_time := 3.2
var ring_damage := 18.0
var wave_fuse := 1.35                 # 14 oleada
var wave_speed := 15.0
var wave_lane := 5.0
var wave_reach := 34.0
var wave_damage := 22.0
## Fracción de la arena que puede estar envenenada a la vez, y cuántos venenos grandes.
var venom_share := [0.06, 0.17, 0.27]
var big_max := [0, 1, 2]
## Direcciones libres (de 12) que tienen que quedarte siempre a 7 m.
var min_ways := 4
var hit_gap := 0.5                    # nunca recibes dos golpes en menos de esto
# Furia y descansos
var exposed_time := 1.25              # al acabar una cadena se queda vendido
var recover_mult := 1.25
var flinch_every := 420.0             # daño acumulado que le hace encogerse un momento
var crit_mult := 1.6                  # la cabeza es su punto débil
var immobilize_factor := 0.3

# ------------------------------------------------------------------ estado
var state := State.INTRO
var phase := 1
var timer := 0.0
var cooldown := 1.0
var skip_intro := false
var force_attack := ""                 # pruebas: repite este ataque ("ninguno" = no ataca)
var last_attack := ""
var phase_flash := 0.0
var poison_left := 0.0
var unlocked_brazales := false
var venom: GuardianHazards
var intro: GuardianIntro
var dash_count := 0                    # embestidas dadas en este Cazador
var pairs := {}                        # combinaciones usadas: "zona>salto" -> veces
var _quick := false                    # reintento: entra de pie y en 1 s
var _show: Array[String] = []          # ataques recién desbloqueados que aún no ha enseñado
var _used_at := {}                     # ataque -> en qué turno lo usó por última vez
var _cast := ""
var _steer := 0.0
var _back_from := Vector3.ZERO
var _jump_from := Vector3.ZERO
var _jump_to := Vector3.ZERO
var _phase_due := false                # cambia de fase al aterrizar
var _last_hit := -9.0
var _side_t := 0.0
var _side_dir := 1.0
var _spare_balls: Array[MeshInstance3D] = []
var _spare_discs: Array[MeshInstance3D] = []
# Contadores (pruebas)
var used := {}
var hits_by := {}
var wall_hits := 0
var flinches := 0
var combos := 0
var poison_ticks := 0

var _presented := false
## Mapa de caminos a su medida. El de los demás enemigos está hecho para cuerpos de 0,8 m de
## radio: a él lo mandaba por huecos donde no cabe. Lo crea el nivel con bake_nav().
static var own_map := RID()
static var _own_region := RID()
const NAV_RADIUS := 1.6
const NAV_HEIGHT := 4.8
var _goal_point := Vector3.INF
var _reach := true                  # el camino llega hasta el jugador (si no, no puede subir)
var wants_to_walk := false          # este fotograma quiere avanzar (para las pruebas)
var _prev_attack := ""
var _chain := 0                        # ataques que le quedan en la cadena
var _rec_mult := 1.0
var _dir := Vector3.FORWARD
var _hit := false
var _spin := 0.0
var _fired := 0
var _fire_t := 0.0
var _poison_tick := 0.0
var _flinch_dmg := 0.0
var _jerk := 0.0                       # sacudida del torso al recibir daño
var _bite := Vector3.ZERO              # cabeza del brazo serpiente (mundo) al morder
var _bite_from := Vector3.ZERO
var _bite_d := 0.0
var _death_t := 0.0
var _balls: Array = []                 # [{node, mark, p, v}]
var _pools: Array = []                 # [{node, p, t, r}]

# Modelo
var _body: StandardMaterial3D
var _venom: StandardMaterial3D
var _cracks: StandardMaterial3D
var _eyes: StandardMaterial3D
var _parts := {}                       # nodo -> {material -> SurfaceTool}
var _torso: Node3D
var _head: Node3D
var _jaw: Node3D
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _cloth: Array[Node3D] = []
var _arm_v := {}                       # brazo de veneno
var _arm_s := {}                       # brazo serpiente
var _tail := {}
var _drip: CPUParticles3D
var _fan: MeshInstance3D
var _ring: MeshInstance3D
var _line: MeshInstance3D
static var _pool_mat: StandardMaterial3D
static var _ball_mat: StandardMaterial3D

const GREEN_D := Color(0.09, 0.2, 0.07)
const GREEN := Color(0.2, 0.4, 0.1)
const LIME := Color(0.42, 0.55, 0.13)
const GOLD := Color(0.78, 0.55, 0.16)
const BRONZE := Color(0.27, 0.2, 0.13)
const CLOTH := Color(0.66, 0.58, 0.36)
const BONE := Color(0.92, 0.87, 0.7)
const TURQ := Color(0.08, 0.5, 0.45)
const RED := Color(0.55, 0.1, 0.05)
const VENOM_GLOW := Color(0.62, 0.8, 0.05)
const CRACK_GLOW := Color(0.3, 1.0, 0.1)
const EYE_GLOW := Color(1.0, 0.8, 0.1)
const SHOULDER_V := Vector3(0.52, 0.76, 0.0)
const SHOULDER_S := Vector3(-0.52, 0.76, 0.0)


# ------------------------------------------------------------------ modelo

## Añade una pieza al nodo. Todas las del mismo nodo y material acaban en una sola malla
## (pocas llamadas de dibujo); el color va en los vértices, algo distinto en cada cara.
func _put(parent: Node3D, mesh: Mesh, xf: Transform3D, c: Color, mat: StandardMaterial3D = null, vary := 0.12) -> void:
	if mat == null:
		mat = _body
	if not _parts.has(parent):
		_parts[parent] = {}
	if not _parts[parent].has(mat):
		var nst := SurfaceTool.new()
		nst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[parent][mat] = nst
	var st: SurfaceTool = _parts[parent][mat]
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	var n := idx.size() if not idx.is_empty() else vs.size()
	for i in range(0, n, 3):
		var p: Array[Vector3] = []
		for k in 3:
			p.append(xf * vs[idx[i + k] if not idx.is_empty() else i + k])
		var nor := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		var h := sin(p[0].x * 91.7 + p[1].y * 57.3 + p[2].z * 33.1) * vary
		var cc := Color(c.r * (1.0 + h), c.g * (1.0 + h), c.b * (1.0 + h))
		for v in p:
			st.set_color(cc)
			st.set_normal(nor)
			st.add_vertex(v)


func _commit_parts() -> void:
	for node: Node3D in _parts:
		for mat: StandardMaterial3D in _parts[node]:
			add_mesh((_parts[node][mat] as SurfaceTool).commit(), Vector3.ZERO, mat, node)
	_parts.clear()


static func _at(p: Vector3, r := Vector3.ZERO, s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(r).scaled_local(s), p)


## Una escama: placa de seis lados con la punta hacia abajo y el centro levantado (mira a +Z).
static var _scale_mesh: ArrayMesh


static func _scale() -> ArrayMesh:
	if _scale_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var o := [Vector2(-0.35, 0.5), Vector2(0.35, 0.5), Vector2(0.5, 0.1), Vector2(0.0, -0.62), Vector2(-0.5, 0.1)]
		var c := Vector3(0, -0.12, 0.3)
		for k in o.size():
			var a: Vector2 = o[k]
			var b: Vector2 = o[(k + 1) % o.size()]
			st.add_vertex(c)
			st.add_vertex(Vector3(a.x, a.y, 0.0 if a.y > 0.3 else 0.14))
			st.add_vertex(Vector3(b.x, b.y, 0.0 if b.y > 0.3 else 0.14))
		_scale_mesh = st.commit()
	return _scale_mesh


## Filas de escamas alrededor de un cuerpo definido por anillos [y, medio ancho, medio fondo].
## xf coloca el cuerpo dentro del nodo.
func _scales(parent: Node3D, rings: Array, rows: int, per_row: int, size: float, xf := Transform3D.IDENTITY, bevel := 0.06) -> void:
	var y0: float = rings[0][0]
	var y1: float = rings[rings.size() - 1][0]
	for r in rows:
		var y := lerpf(y0, y1, (r + 0.6) / rows)
		var sx := 0.1
		var sz := 0.1
		for i in rings.size() - 1:
			if y >= float(rings[i][0]) and y <= float(rings[i + 1][0]):
				var t := inverse_lerp(float(rings[i][0]), float(rings[i + 1][0]), y)
				sx = lerpf(rings[i][1], rings[i + 1][1], t)
				sz = lerpf(rings[i][2], rings[i + 1][2], t)
		for k in per_row:
			var a := TAU * (k + 0.5 * (r % 2)) / per_row
			var d := Vector2(cos(a), sin(a))
			var q := 1.0 / maxf(absf(d.x) / sx, absf(d.y) / sz)
			q = minf(q, (sx + sz - bevel) / (absf(d.x) + absf(d.y)))
			var nor := Vector3(d.x / sx, 0, d.y / sz).normalized()
			var b := Basis(Vector3.UP.cross(nor), Vector3.UP, nor)
			var c := GREEN.lerp(LIME, 0.5 + 0.5 * sin(k * 2.7 + r * 4.1)) if (k + r) % 3 != 0 else GREEN_D.lerp(GREEN, 0.5)
			_put(parent, _scale(), xf * Transform3D(b.scaled_local(Vector3(size, size * 1.25, size * 0.7)), Vector3(d.x * q, y, d.y * q)), c)


## Cabeza de serpiente que mira a -Z. Las fauces inferiores van en `jaw` para poder abrirlas.
func _snake_head(node: Node3D, jaw: Node3D, s: float, eyes := true) -> void:
	var LP := LowPoly
	var f := Basis(Vector3.RIGHT, -PI / 2.0)      # el eje Y de la pieza pasa a -Z
	var sb := Basis.from_scale(Vector3.ONE * s)
	var at := func(p: Vector3, b := Basis()) -> Transform3D: return Transform3D(sb * b, p * s)
	_put(node, LP.loft([[-0.16, 0.17, 0.15], [0.08, 0.26, 0.19, 0, 0.02], [0.34, 0.25, 0.16, 0, 0.03], [0.6, 0.17, 0.1, 0, 0.0], [0.76, 0.09, 0.06, 0, -0.02]], 0.07), at.call(Vector3(0, 0.1, 0), f), GREEN)
	# escamas grandes del cráneo
	for r in 4:
		for k in 3 - r / 3:
			var x := (k - (1.0 if r < 3 else 0.5)) * 0.15
			_put(node, _scale(), at.call(Vector3(x, 0.29 - r * 0.02 - absf(x) * 0.25, -0.02 - r * 0.15), Basis(Vector3.RIGHT, -PI / 2.0 - 0.15) * Basis.from_scale(Vector3(0.17, 0.2, 0.14))), LIME if (k + r) % 2 == 0 else GREEN)
	for sx: float in [-1.0, 1.0]:
		_put(node, LP.block(Vector3(0.09, 0.07, 0.4), 0.025), at.call(Vector3(sx * 0.22, 0.24, -0.26), Basis(Vector3.UP, sx * 0.25)), GOLD)
		if eyes:
			_put(node, LP.block(Vector3(0.06, 0.08, 0.13), 0.025), at.call(Vector3(sx * 0.245, 0.16, -0.3), Basis(Vector3.UP, sx * 0.25)), Color.WHITE, _eyes, 0.0)
		_put(node, LP.spike(0.045, 0.32, 4, -0.08), at.call(Vector3(sx * 0.1, 0.05, -0.62), Basis(Vector3.RIGHT, PI)), BONE)
		_put(node, LP.spike(0.03, 0.17, 4), at.call(Vector3(sx * 0.17, 0.04, -0.4), Basis(Vector3.RIGHT, PI)), BONE)
		_put(jaw, LP.spike(0.032, 0.2, 4), at.call(Vector3(sx * 0.11, 0.03, -0.56)), BONE)
		# placa dorada de la mandíbula, como un bocado de armadura
		_put(jaw, LP.block(Vector3(0.05, 0.11, 0.5), 0.02), at.call(Vector3(sx * 0.2, 0.0, -0.24), Basis(Vector3.UP, sx * 0.18)), GOLD)
	_put(node, LP.block(Vector3(0.3, 0.03, 0.5), 0.01), at.call(Vector3(0, 0.0, -0.3)), Color.WHITE, _venom, 0.0)
	_put(jaw, LP.loft([[-0.12, 0.16, 0.06], [0.1, 0.21, 0.075], [0.4, 0.17, 0.06], [0.66, 0.08, 0.04]], 0.03), at.call(Vector3(0, -0.03, 0), f), BRONZE)
	_put(jaw, LP.block(Vector3(0.24, 0.03, 0.46), 0.01), at.call(Vector3(0, 0.045, -0.26)), Color.WHITE, _venom, 0.0)


## Brazo o cola: n tramos de largo 1 (se estiran al colocarlos) y un nodo en la punta.
func _make_limb(n: int) -> Dictionary:
	var segs: Array[Node3D] = []
	for i in n:
		segs.append(add_pivot(Vector3.ZERO))
	return {"segs": segs, "end": add_pivot(Vector3.ZERO), "hand": Vector3.ZERO, "bulge": Vector3.ZERO, "look": Vector3.FORWARD}


func _build() -> void:
	plated = true
	enemy_name = "Guardián Serpentino"
	max_health = health_value
	color = Color(0.5, 0.9, 0.1)
	radius = 1.3
	crit_multiplier = crit_mult
	heavy = true
	accel = 24.0
	sight_range = 90.0
	death_time = 4.0
	death_sound = "creature_death"
	skip_intro = default_skip_intro
	var b := BoxShape3D.new()
	b.size = Vector3(2.0, 3.8, 1.5)
	add_shape(b, Vector3(0, 1.95, 0))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.95, 0.95, 1.1)
	weak_shape = add_shape(hb, Vector3(0, 4.35, -0.15))
	_body = make_mat(Color.WHITE, 0.0, 0.15, 0.7)
	_body.vertex_color_use_as_albedo = true
	_body.vertex_color_is_srgb = true
	_glow[_body] = Color(0.035, 0.045, 0.025)   # que no quede negro en las zonas oscuras
	_venom = make_mat(Color(0.78, 0.72, 0.06), 0.0, 0.0, 0.2)
	_glow[_venom] = VENOM_GLOW * 0.45
	_cracks = glow_mat(CRACK_GLOW, 0.7)
	_eyes = glow_mat(EYE_GLOW, 1.6)
	visual.scale = Vector3.ONE * model_scale
	_build_body()
	_build_limbs()
	_commit_parts()
	_drip = _particles(14, Vector3(0.18, 0.1, 0.2), 0.9)
	_drip.position = Vector3(0, -0.1, -0.2)
	(_arm_v["end"] as Node3D).add_child(_drip)
	_fan = _flat_mesh(_sector(zar_reach, zar_arc))
	_ring = make_ground_warning(cola_reach)
	_line = _flat_mesh(box(Vector3.ONE))
	venom = GuardianHazards.new()
	venom.boss = self
	add_child(venom)
	_pose(1.0)


func _ready() -> void:
	super()
	_take_place.call_deferred()


## Decide cómo entra: cinemática la primera vez, directo si ya se ha visto. (Tras add_child, para tener
## ya su sitio y al jugador.)
func _take_place() -> void:
	if not is_inside_tree() or not alive:
		return
	venom.floor_y = float(stage.get("floor", _ground_below()))
	if stage.is_empty() or skip_intro:
		return
	if intro_seen():
		_quick = true
		timer = 1.0
		_presented = true
	else:
		intro = GuardianIntro.new(self, stage)


func _ground_below() -> float:
	var p := global_position
	var g := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 8.0, 0), WeaponController.LAYER_WORLD))
	return p.y if g.is_empty() else (g["position"] as Vector3).y


## Suelo del combate (x, z).
func arena_rect() -> Rect2:
	return stage["rect"] if stage.has("rect") else Rect2(player.global_position.x - 20.0, player.global_position.z - 20.0, 40.0, 40.0)


## En la cinemática: sin barra de vida todavía.
func presenting() -> bool:
	return intro != null and not intro.bar


static func intro_seen() -> bool:
	if WeaponRegistry.in_campaign():
		return bool((Settings.get_value("boss_fights") as Dictionary).get("guardian", {}).get("intro", false))
	return intro_seen_here


## Solo en la campaña: que ya se vio la presentación y cuántos intentos lleva.
func _record() -> void:
	intro_seen_here = true
	if not WeaponRegistry.in_campaign():
		return
	var all: Dictionary = (Settings.get_value("boss_fights") as Dictionary).duplicate(true)
	var mine: Dictionary = all.get("guardian", {})
	mine["intro"] = true
	mine["attempts"] = int(mine.get("attempts", 0)) + 1
	all["guardian"] = mine
	Settings.set_value("boss_fights", all)
	Settings.save_settings()


func _build_body() -> void:
	var LP := LowPoly
	for sx: float in [-1.0, 1.0]:
		var leg := add_pivot(Vector3(sx * 0.23, 0.98, 0))
		var thigh := [[-0.5, 0.13, 0.14], [-0.2, 0.19, 0.2], [0.04, 0.17, 0.18]]
		_put(leg, LP.loft(thigh, 0.05), Transform3D.IDENTITY, GREEN_D)
		_scales(leg, thigh, 4, 8, 0.13)
		_put(leg, LP.block(Vector3(0.27, 0.2, 0.14), 0.05, 0.7), _at(Vector3(0, -0.47, -0.13)), GOLD)
		var shin := add_pivot(Vector3(0, -0.5, 0), leg)
		_put(shin, LP.loft([[-0.4, 0.12, 0.13], [-0.12, 0.17, 0.18], [0.02, 0.13, 0.14]], 0.045), Transform3D.IDENTITY, GREEN_D)
		_put(shin, LP.loft([[-0.38, 0.09, 0.04], [-0.1, 0.13, 0.05], [0.02, 0.07, 0.04]], 0.02), _at(Vector3(0, 0, -0.17)), GOLD)
		_put(shin, LP.block(Vector3(0.035, 0.2, 0.03), 0.01), _at(Vector3(0, -0.18, -0.225)), Color.WHITE, _cracks, 0.0)
		for k in 2:
			_put(shin, LP.block(Vector3(0.36, 0.05, 0.38), 0.06), _at(Vector3(0, -0.12 - k * 0.2, 0)), BRONZE)
		_put(shin, LP.block(Vector3(0.28, 0.13, 0.46), 0.05, 0.7), _at(Vector3(0, -0.41, -0.09)), BRONZE)
		for k in 3:
			_put(shin, LP.spike(0.045, 0.2, 4, 0.05), _at(Vector3((k - 1) * 0.09, -0.43, -0.3), Vector3(-PI / 2.0, 0, 0)), BONE)
		_legs.append(leg)
		_shins.append(shin)

	_torso = add_pivot(Vector3(0, 0.98, 0))
	var chest := [[-0.06, 0.25, 0.19], [0.18, 0.27, 0.2], [0.48, 0.42, 0.27], [0.74, 0.47, 0.28], [0.9, 0.3, 0.21]]
	_put(_torso, LP.loft(chest, 0.1), Transform3D.IDENTITY, GREEN_D)
	_scales(_torso, chest, 7, 14, 0.15, Transform3D.IDENTITY, 0.1)
	# pectorales y vientre marcados con placas grandes
	for sx: float in [-1.0, 1.0]:
		_put(_torso, LP.block(Vector3(0.36, 0.27, 0.12), 0.06, 0.8), _at(Vector3(sx * 0.2, 0.6, -0.27), Vector3(-0.15, sx * -0.2, 0)), GREEN)
		_put(_torso, LP.block(Vector3(0.3, 0.05, 0.14), 0.02), _at(Vector3(sx * 0.2, 0.47, -0.27), Vector3(0, sx * -0.2, sx * 0.12)), GOLD)
		for k in 2:
			_put(_torso, LP.block(Vector3(0.16, 0.12, 0.08), 0.035), _at(Vector3(sx * 0.095, 0.17 + k * 0.14, -0.22)), LIME if k == 0 else GREEN)
	# grietas que se encienden con la Furia
	for c: Array in [[Vector3(-0.17, 0.62, -0.345), 0.6, 0.24], [Vector3(0.24, 0.6, -0.335), -0.5, 0.22], [Vector3(0.0, 0.33, -0.275), 0.25, 0.3], [Vector3(0.12, 0.2, -0.27), -0.8, 0.14], [Vector3(-0.3, 0.4, -0.24), -0.3, 0.2]]:
		_put(_torso, LP.block(Vector3(0.028, c[2], 0.03), 0.008, 0.5), _at(c[0], Vector3(0, 0, c[1])), Color.WHITE, _cracks, 0.0)
	# medallón solar azteca y engranaje antiguo en la espalda
	for k in 8:
		_put(_torso, LP.spike(0.045, 0.13, 3), _at(Vector3(sin(k * TAU / 8.0) * 0.09, 0.73 + cos(k * TAU / 8.0) * 0.09, -0.32), Vector3(0, 0, -k * TAU / 8.0)), GOLD)
		_put(_torso, LP.block(Vector3(0.08, 0.1, 0.09), 0.02), _at(Vector3(sin(k * TAU / 8.0) * 0.21, 0.55 + cos(k * TAU / 8.0) * 0.21, 0.31), Vector3(0, 0, -k * TAU / 8.0)), BRONZE)
	_put(_torso, cylinder(0.1, 0.1, 0.07), _at(Vector3(0, 0.73, -0.33), Vector3(PI / 2.0, 0, 0)), GOLD)
	_put(_torso, cylinder(0.055, 0.055, 0.09, 6), _at(Vector3(0, 0.73, -0.34), Vector3(PI / 2.0, 0, 0)), Color.WHITE, _cracks, 0.0)
	_put(_torso, cylinder(0.2, 0.2, 0.08, 10), _at(Vector3(0, 0.55, 0.31), Vector3(PI / 2.0, 0, 0)), GOLD)
	_put(_torso, cylinder(0.1, 0.1, 0.12, 6), _at(Vector3(0, 0.55, 0.32), Vector3(PI / 2.0, 0, 0)), Color.WHITE, _venom, 0.0)
	# cinturón de discos dorados y faldones de tela
	_put(_torso, LP.loft([[-0.12, 0.29, 0.23], [0.03, 0.29, 0.23]], 0.08), Transform3D.IDENTITY, BRONZE)
	for k in 7:
		var a := (k - 3) * 0.42
		_put(_torso, cylinder(0.085, 0.085, 0.05, 6), _at(Vector3(sin(a) * 0.3, -0.045, -cos(a) * 0.245), Vector3(PI / 2.0, -a, 0)), GOLD)
		_put(_torso, LP.block(Vector3(0.05, 0.07, 0.03), 0.015), _at(Vector3(sin(a) * 0.33, -0.045, -cos(a) * 0.275), Vector3(0, -a, 0)), TURQ if k % 2 == 0 else RED)
	for q: Array in [[Vector3(-0.09, -0.1, -0.24), 0.62], [Vector3(0.1, -0.1, -0.24), 0.5], [Vector3(-0.1, -0.1, 0.22), 0.55], [Vector3(0.1, -0.1, 0.22), 0.66]]:
		var cl := add_pivot(q[0], _torso)
		var l: float = q[1]
		_put(cl, LP.loft([[-l, 0.075, 0.012], [-l * 0.5, 0.095, 0.02], [0.0, 0.085, 0.02]], 0.01), Transform3D.IDENTITY, CLOTH)
		_put(cl, LP.block(Vector3(0.19, 0.05, 0.05), 0.01), _at(Vector3(0, -l * 0.55, 0)), TURQ)
		for k in 3:
			_put(cl, LP.spike(0.03, 0.14, 3), _at(Vector3((k - 1) * 0.055, -l + 0.02, 0), Vector3(PI, 0, 0)), CLOTH)
		_cloth.append(cl)
	# hombro de veneno: aros de bronce; el otro: una cabeza de serpiente como hombrera
	for k in 3:
		_put(_torso, LP.block(Vector3(0.36 - k * 0.05, 0.1, 0.56 - k * 0.07), 0.05, 0.85), _at(Vector3(0.36 + k * 0.1, 0.94 - k * 0.055, 0), Vector3(0, 0, -0.45 - k * 0.2)), GOLD if k % 2 == 0 else BRONZE)
	for k in 3:
		_put(_torso, LP.spike(0.055, 0.3 - k * 0.05, 4, 0.0), _at(Vector3(0.36 + k * 0.12, 1.0 - k * 0.06, 0.14), Vector3(0.3, 0, -0.3 - k * 0.3)), BONE)
	var sh := add_pivot(Vector3(-0.56, 0.86, -0.02), _torso)
	sh.rotation = Vector3(0.25, 0.7, 0.1)
	_snake_head(sh, sh, 0.72)
	# tubos de veneno de la espalda al brazo
	for k in 3:
		_put(_torso, cylinder(0.04, 0.04, 0.5, 6), _at(Vector3(0.24 + k * 0.05, 0.62 + k * 0.1, 0.3 - k * 0.03), Vector3(0.0, 0.25, -1.0)), Color.WHITE, _venom, 0.0)

	# Cabeza: capucha de cobra, hocico de serpiente, ojos amarillos y penacho azteca.
	_put(_torso, LP.loft([[0.84, 0.2, 0.18], [0.98, 0.17, 0.16]], 0.06), Transform3D.IDENTITY, BRONZE)
	_head = add_pivot(Vector3(0, 1.0, -0.02), _torso)
	_jaw = add_pivot(Vector3(0, 0.02, -0.06), _head)
	_snake_head(_head, _jaw, 0.66)
	for sx: float in [-1.0, 1.0]:
		_put(_head, LP.loft([[-0.16, 0.05, 0.03], [0.05, 0.14, 0.04], [0.24, 0.09, 0.03]], 0.02), _at(Vector3(sx * 0.21, 0.04, 0.06), Vector3(0, sx * 0.35, 0)), GREEN)
		_put(_head, LP.block(Vector3(0.03, 0.22, 0.03), 0.01), _at(Vector3(sx * 0.24, 0.05, 0.02), Vector3(0, 0, sx * -0.2)), Color.WHITE, _cracks, 0.0)
		_put(_head, cylinder(0.07, 0.07, 0.05, 6), _at(Vector3(sx * 0.2, 0.12, -0.05), Vector3(0, 0, PI / 2.0)), GOLD)
	_put(_head, LP.block(Vector3(0.4, 0.09, 0.1), 0.03), _at(Vector3(0, 0.24, -0.06), Vector3(-0.2, 0, 0)), GOLD)
	_put(_head, LP.block(Vector3(0.09, 0.09, 0.06), 0.03), _at(Vector3(0, 0.25, -0.12)), Color.WHITE, _cracks, 0.0)
	for k in 9:
		var a := (k - 4) * 0.27
		var l := 0.62 - absf(k - 4) * 0.055
		_put(_head, LP.spike(0.075, l, 4, -0.16), _at(Vector3(sin(a) * 0.16, 0.22 + cos(a) * 0.05, 0.03), Vector3(0.25, 0, -a)), [TURQ, RED, GOLD][k % 3])


func _build_limbs() -> void:
	var LP := LowPoly
	var f := Basis(Vector3.RIGHT, -PI / 2.0)
	# Brazo de veneno: tramos gruesos de líquido entre aros grabados.
	_arm_v = _make_limb(6)
	for i in 6:
		var r := 0.17 + 0.028 * i
		var n: Node3D = _arm_v["segs"][i]
		_put(n, LP.loft([[-0.08, r * 0.9, r * 0.9], [0.35, r * 1.12, r * 1.05], [0.75, r * 1.02, r * 1.1], [1.06, r * 0.95, r * 0.95]], r * 0.55, 0.012, 70 + i), Transform3D(f, Vector3.ZERO), Color.WHITE, _venom, 0.0)
		_put(n, LP.loft([[-0.14, r * 1.2, r * 1.2], [0.14, r * 1.25, r * 1.25]], r * 0.6), Transform3D(f, Vector3.ZERO), BRONZE)
		for sx: float in [-1.0, 1.0]:
			_put(n, LP.block(Vector3(0.03, r * 0.7, 0.16), 0.01), _at(Vector3(sx * r * 1.24, 0, 0)), GOLD)
		_put(n, LP.block(Vector3(r * 0.8, 0.04, 0.16), 0.01), _at(Vector3(0, r * 1.24, 0)), GOLD)
	var jv := add_pivot(Vector3(0, -0.02, 0.06), _arm_v["end"])
	_arm_v["jaw"] = jv
	_snake_head(_arm_v["end"], jv, 1.25)
	# Brazo serpiente: tramos con escamas que se estiran.
	_arm_s = _make_limb(7)
	for i in 7:
		var r := 0.15 - 0.008 * i
		var n: Node3D = _arm_s["segs"][i]
		var ring := [[-0.06, r * 0.95, r * 0.95], [0.5, r * 1.05, r * 1.05], [1.06, r * 0.9, r * 0.9]]
		_put(n, LP.loft(ring, r * 0.5), Transform3D(f, Vector3.ZERO), GREEN_D)
		for k in 6:
			var a := TAU * (k + 0.5 * (i % 2)) / 6.0
			var nor := Vector3(cos(a), sin(a), 0)
			var bb := Basis(Vector3.BACK.cross(nor), Vector3.BACK, nor).scaled_local(Vector3(r * 1.0, 0.85, r * 0.6))
			_put(n, _scale(), Transform3D(bb, nor * r * 0.98 + Vector3(0, 0, -0.5)), LIME if (k + i) % 2 == 0 else GREEN)
		if i % 2 == 0:
			_put(n, LP.loft([[-0.1, r * 1.22, r * 1.22], [0.1, r * 1.22, r * 1.22]], r * 0.55), Transform3D(f, Vector3.ZERO), GOLD)
	var js := add_pivot(Vector3(0, -0.02, 0.04), _arm_s["end"])
	_arm_s["jaw"] = js
	_snake_head(_arm_s["end"], js, 0.85)
	# Cola: se afina hasta un aguijón de bronce.
	_tail = _make_limb(8)
	for i in 8:
		var r := 0.17 - 0.015 * i
		var n: Node3D = _tail["segs"][i]
		_put(n, LP.loft([[-0.06, r, r * 0.9], [1.06, r - 0.012, (r - 0.012) * 0.9]], r * 0.5), Transform3D(f, Vector3.ZERO), GREEN if i % 2 == 0 else GREEN_D)
		_put(n, LP.spike(r * 0.5, r * 1.5, 4, -0.03), _at(Vector3(0, r * 0.75, -0.5), Vector3(0.4, 0, 0)), TURQ if i % 2 == 0 else GOLD)
		_put(n, _scale(), Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN).scaled_local(Vector3(r * 1.3, 0.9, 0.05)), Vector3(0, -r * 0.88, -0.5)), CLOTH)
	for k in 3:
		_put(_tail["end"], LP.spike(0.07 - k * 0.01, 0.5 - k * 0.14, 4), _at(Vector3((k - 1) * 0.05, 0, 0.05), Vector3(-PI / 2.0, (1 - k) * 0.5, 0)), BRONZE if k != 1 else GOLD)


func _particles(amount: int, ext: Vector3, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3.DOWN
	p.spread = 15.0
	p.gravity = Vector3(0, -9, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var m := LowPoly.spike(0.05, 0.16, 4)
	p.mesh = m
	p.material_override = _venom_ball_mat()
	return p


static func _venom_ball_mat() -> StandardMaterial3D:
	if _ball_mat == null:
		_ball_mat = StandardMaterial3D.new()
		_ball_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ball_mat.albedo_color = Color(0.72, 0.95, 0.1)
	return _ball_mat


static func _venom_pool_mat() -> StandardMaterial3D:
	if _pool_mat == null:
		_pool_mat = StandardMaterial3D.new()
		_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool_mat.albedo_color = Color(0.5, 0.85, 0.05, 0.72)
	return _pool_mat


func _flat_mesh(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _warn_material()
	mi.top_level = true
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Abanico plano hacia -Z.
static func _sector(r: float, arc: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for i in n:
		var a := deg_to_rad(-arc * 0.5 + arc * i / n)
		var b := deg_to_rad(-arc * 0.5 + arc * (i + 1) / n)
		for v: Vector3 in [Vector3.ZERO, Vector3(sin(a) * r, 0, -cos(a) * r), Vector3(sin(b) * r, 0, -cos(b) * r)]:
			st.add_vertex(v)
	return st.commit()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if intro:
		intro.cancel()
		intro = null
	if current == self:
		current = null


func eye_position() -> Vector3:
	return global_position + Vector3(0, 3.4, 0)


func _ph(arr: Array) -> Variant:
	return arr[phase - 1]


func _w(t: float) -> float:
	return t * float(windup_scale[phase - 1])


# ------------------------------------------------------------------ daño

func invulnerable() -> bool:
	return state == State.INTRO or state == State.PHASE or _phase_due


func vulnerable_multiplier() -> float:
	return _rec_mult if state == State.RECOVER or state == State.STUNNED else 1.0


func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if not alive:
		return {}
	if shape_idx < 0 and amount > 5000.0:
		# Veneno del templo o caída: a él no lo matan, vuelve a su sitio.
		if _home != Vector3.INF:
			global_position = _home
			velocity = Vector3.ZERO
		return {"blocked": true}
	if invulnerable():
		if Fx.instance:
			Fx.instance.spark(point, CRACK_GLOW, 0.8)
		return {"blocked": true}
	return super.apply_damage(amount, point, shape_idx)


func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if not alive or invulnerable():
		return {}
	return super.apply_area_damage(amount, point)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	if phase < 3:
		# Ningún golpe se salta una fase: se queda en el límite y ruge.
		var limit := max_health * float(phase_at[phase - 1])
		if health - dmg <= limit:
			var res := super._take(maxf(health - limit, 0.0), point, crit)
			if state == State.SALTO_AIR:
				_phase_due = true      # ruge al caer
			else:
				_start_phase()
			return res
	return super._take(dmg, point, crit)


func _on_damaged(dmg: float) -> void:
	_jerk = minf(_jerk + dmg / 120.0, 1.0)
	_flinch_dmg += dmg
	# Se encoge solo si no está atacando: nunca le corta un ataque ya avisado.
	if _flinch_dmg >= flinch_every and state == State.STALK:
		_flinch_dmg = 0.0
		flinches += 1
		state = State.FLINCH
		timer = 0.45
		Sfx.play("guard_hiss", 0.7, -2.0)


func immobilize(t: float) -> void:
	if not invulnerable():
		super.immobilize(t * immobilize_factor)


# ------------------------------------------------------------------ IA

func _ai(delta: float) -> void:
	cooldown -= delta
	phase_flash = maxf(phase_flash - delta, 0.0)
	_jerk = maxf(_jerk - delta * 4.0, 0.0)
	var to_p := player.global_position - global_position
	var dist := Vector2(to_p.x, to_p.z).length()
	var dir := Vector3(to_p.x, 0, to_p.z).normalized() if dist > 0.05 else _fwd()
	var tr: float = _ph(turn_rate)
	timer -= delta
	blocks_player = true
	if state != State.STALK:
		_stop()
	match state:
		State.INTRO:
			_intro(delta, dir)
		State.STALK:
			_stalk(delta, dir, dist, to_p.y, tr)
		State.ZARPAZO_WIND:
			if timer > zar_lock:
				face(dir, delta * tr)
			_show_flat(_fan, _fwd())
			if timer <= 0.0:
				_fan.visible = false
				state = State.ZARPAZO
				timer = 0.2
				_hit = false
				Sfx.play("guard_swipe")
		State.ZARPAZO:
			if not _hit and timer < 0.12:
				_hit = true
				_claw(to_p)
			if timer <= 0.0:
				_after("zarpazo", 0.75)
		State.LLUVIA_WIND:
			face(dir, delta * tr)
			if timer <= 0.0:
				state = State.LLUVIA
				_fired = 0
				_fire_t = 0.0
		State.LLUVIA:
			face(dir, delta * tr * 0.5)
			_fire_t -= delta
			if _fire_t <= 0.0:
				_fire_t = llu_gap
				_throw_ball(_fired)
				_fired += 1
				if _fired >= int(_ph(llu_balls)):
					_after("lluvia", 0.7)
		State.COLA_WIND:
			face(dir, delta * tr)
			_ring.visible = true
			_ring.global_position = global_position + Vector3(0, 0.08, 0)
			if timer <= 0.0:
				_ring.visible = false
				state = State.COLA
				timer = cola_time
				_spin = 0.0
				_hit = false
				Sfx.play("guard_tail")
		State.COLA:
			_sweep_tail(delta, to_p, dist)
			if timer <= 0.0:
				_spin = 0.0
				_after("cola", 0.8)
		State.EMB_WIND:
			if timer > emb_lock:
				face(dir, delta * tr * 1.6)
			_show_line(global_position, _fwd(), emb_width * 1.4, emb_speed * emb_time * 0.8)
			if timer <= 0.0:
				_line.visible = false
				state = State.EMB_DASH
				timer = emb_time
				_dir = _fwd()
				_hit = false
				Sfx.play("guard_dash")
		State.EMB_DASH:
			_dash(delta, to_p, dist, dir)
		State.MORD_WIND:
			if timer > mord_lock:
				face(dir, delta * tr * 1.6)
				_dir = (player_target() - _mouth_origin()).normalized()
				# apunta hacia donde mira: si le sales de delante, no te sigue
				var fl := _fwd() * Vector2(_dir.x, _dir.z).length()
				_dir = Vector3(fl.x, _dir.y, fl.z).normalized()
			_show_line(global_position, _dir, mord_radius * 1.5, mord_range)
			if timer <= 0.0:
				_line.visible = false
				state = State.MORD_OUT
				_bite_from = _mouth_origin()
				_bite = _bite_from
				_bite_d = 0.0
				_hit = false
				Sfx.play("guard_bite")
		State.MORD_OUT:
			_bite_step(delta)
		State.MORD_BACK:
			_bite = _bite_from + _dir * _bite_d * clampf(timer / 0.35, 0.0, 1.0)
			if timer <= 0.0:
				_after("mordedura", 0.8)
		State.CAZ_WIND:
			if timer > caz_lock:
				var ahead := to_p + Vector3(player.velocity.x, 0, player.velocity.z) * caz_lead
				face(Vector3(ahead.x, 0, ahead.z).normalized(), delta * caz_turn)
			_show_line(global_position, _fwd(), caz_width * 1.4, caz_speed * caz_time)
			if timer <= 0.0:
				_line.visible = false
				state = State.CAZ_DASH
				timer = caz_time
				_dir = _fwd()
				_hit = false
				dash_count += 1
				Sfx.play("guard_dash", 1.15)
		State.CAZ_DASH:
			_hunt(to_p, dist)
		State.PERS_WIND:
			if timer > pers_lock:
				face(dir, delta * tr * 1.6)
				_dir = _arm_aim()
			_show_line(global_position, _dir, mord_radius * 2.4, pers_range)
			if timer <= 0.0:
				_line.visible = false
				state = State.PERS_OUT
				_bite_from = _mouth_origin()
				_bite = _bite_from
				_bite_d = 0.0
				_steer = deg_to_rad(pers_limit)
				_hit = false
				Sfx.play("guard_bite", 0.75, 2.0)
		State.PERS_OUT:
			_chase_step(delta)
		State.PERS_BACK:
			_bite = _mouth_origin().lerp(_back_from, clampf(timer / 0.4, 0.0, 1.0))
			if timer <= 0.0:
				_after("perseguidor", 0.9)
		State.SALTO_WIND:
			face(dir, delta * tr * 1.6)
			if timer <= 0.0:
				_jump()
		State.SALTO_AIR:
			_fly()
		State.CAST:
			face(dir, delta * tr)
			if phase == 3:
				# en la Furia no se para para lanzar
				_circle(delta, dir, dist, 0.6)
			if timer <= 0.0:
				var kind := _cast
				if not _release(kind):
					_chain = 0
				_after(kind, 0.3)
				# el veneno en el suelo no le gasta el turno: detrás viene él
				if state == State.RECOVER and (phase > 1 or randf() < 0.5):
					_chain = maxi(_chain, 1)
					timer = 0.25
		State.RECOVER, State.STUNNED:
			if timer <= 0.0:
				_next()
		State.FLINCH:
			if timer <= 0.0:
				state = State.STALK
		State.PHASE:
			_roar_phase()
	_tick_venom(delta)
	_pose(clampf(delta * (13.0 if phase < 3 else 17.0), 0.0, 1.0))


func _fwd() -> Vector3:
	var f := -global_transform.basis.z
	return Vector3(f.x, 0, f.z).normalized()


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _intro(delta: float, dir: Vector3) -> void:
	if intro:
		intro.advance(delta)
		if intro.done:
			intro = null
			state = State.STALK
			cooldown = 0.9
			_record()
		return
	if _quick:
		face(dir, delta * 4.0)
		if timer <= 0.0:
			state = State.STALK
			cooldown = 0.6
			_record()
		return
	if not _presented:
		_presented = true
		timer = 0.0 if skip_intro else intro_time
	var t := intro_time - timer
	face(dir, delta * 1.5)
	if t >= 1.7 and t - delta < 1.7 and not skip_intro:
		_roar(0.75, 0.45)
	if timer <= 0.0:
		state = State.STALK
		cooldown = maxf(cooldown, 0.9)


func _roar(pitch: float, shake: float) -> void:
	Sfx.play("guard_roar", pitch, 3.0)
	player.add_shake(shake)
	if Fx.instance:
		for k in 6:
			var a := TAU * k / 6.0
			Fx.instance.burst(global_position + Vector3(sin(a) * 1.8, 1.0 + k * 0.5, cos(a) * 1.8), VENOM_GLOW, 5, 6.0)


func _stalk(delta: float, dir: Vector3, dist: float, dy: float, tr: float) -> void:
	var sees := can_see_player()
	var go := Vector3.ZERO
	if not sees or dist > 5.0:
		# En su arena siempre sabe dónde estás: así no duda entre el último sitio donde te vio
		# y el actual.
		go = nav_dir(flat_dir_to_player(), delta)
		if own_map.is_valid() and _path_i >= _path.size():
			# Ya está en el punto más cercano a ti al que puede llegar: no empuja la pared.
			go = Vector3.ZERO
	face(dir if sees or go == Vector3.ZERO else go, delta * tr)
	wants_to_walk = go != Vector3.ZERO
	velocity.x = go.x * float(_ph(walk_speed))
	velocity.z = go.z * float(_ph(walk_speed))
	# Fase 2: a media distancia te rodea en vez de venir recto. Fase 3: guarda la distancia.
	if sees and absf(dy) < 2.0 and (phase == 2 and dist > 6.0 and dist < 13.0 or phase == 3 and dist < 15.0):
		wants_to_walk = false
		_circle(delta, dir, dist, 1.0)
	# Atascado contra algo: en vez de empujar, ataca desde donde está.
	if stuck_time > 0.8 and sees:
		cooldown = minf(cooldown, 0.0)
	if cooldown <= 0.0 and force_attack == "" and dy < -3.0 and is_on_floor() and global_position.y > venom.floor_y + 3.0 \
			and venom.hard_left() <= float(LEAD["salto"]) and _jump_spot() != Vector3.INF:
		# Subido a un altar o a un puente contigo abajo: desde ahí no tiene camino de vuelta y repetiría
		# siempre los mismos ataques. Baja de un salto, con su aviso, en cualquier fase.
		state = State.SALTO_WIND
		timer = salto_wind
		Sfx.play("guard_roar", 1.25, -3.0)
		return
	if cooldown <= 0.0 and (sees or dist < 9.0 or not _reach):
		_pick(dist, dy)


## Se mueve de lado alrededor de ti (en la fase 3, además, se aparta si estás encima).
func _circle(delta: float, dir: Vector3, dist: float, k: float) -> void:
	_side_t -= delta
	if _side_t <= 0.0:
		_side_t = randf_range(1.6, 3.0)
		_side_dir = -_side_dir if randf() < 0.6 else _side_dir
	var way := dir.cross(Vector3.UP) * _side_dir
	if phase == 3:
		way = (way - dir * clampf((9.0 - dist) / 5.0, -0.8, 1.2)).normalized()
	way = open_dir(way, delta)
	if own_map.is_valid() and way != Vector3.ZERO:
		# sin salirse de su mapa de caminos: por los rincones se atascaría
		var ahead := global_position + way * 1.5
		var on := NavigationServer3D.map_get_closest_point(own_map, ahead)
		if Vector2(on.x - ahead.x, on.z - ahead.z).length() > 0.4:
			_side_dir = -_side_dir
			_side_t = 1.0
			way = Vector3.ZERO
	velocity.x = way.x * float(_ph(walk_speed)) * k
	velocity.z = way.z * float(_ph(walk_speed)) * k


## Calcula su mapa de caminos con las colisiones del nivel.
## "blocks" = [centro, radio] de lo que tiene que rodear aunque tenga escalones (altares).
## "shut" = zonas donde no entra (techo demasiado bajo para él).
static func bake_nav(level: Node, area: AABB, blocks: Array = [], shut: Array[AABB] = [], width := NAV_RADIUS, tall := NAV_HEIGHT) -> void:
	free_nav()
	var nm := NavigationMesh.new()
	nm.cell_size = 0.4
	nm.cell_height = 0.2
	nm.agent_radius = width
	nm.agent_height = tall
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 42.0
	nm.region_min_size = 4.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.filter_baking_aabb = area
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, level)
	for b: Array in blocks:
		var ring := PackedVector3Array()
		for k in 8:
			ring.append((b[0] as Vector3) + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * float(b[1]))
		src.add_projected_obstruction(ring, (b[0] as Vector3).y - 0.5, 4.0, false)
	# Los canales de veneno no los pisa (Enemy lo frena en el borde): que los rodee.
	for hz: AABB in Enemy.hazard_boxes + shut:
		var box := hz.grow(2.0)   # el freno del borde actúa hasta 1,8 m antes
		src.add_projected_obstruction(PackedVector3Array([box.position, box.position + Vector3(box.size.x, 0, 0),
			box.position + Vector3(box.size.x, 0, box.size.z), box.position + Vector3(0, 0, box.size.z)]), box.position.y - 0.5, box.size.y + 1.0, true)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	own_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(own_map, 0.4)
	NavigationServer3D.map_set_cell_height(own_map, 0.2)
	NavigationServer3D.map_set_active(own_map, true)
	_own_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_own_region, own_map)
	NavigationServer3D.region_set_navigation_mesh(_own_region, nm)


static func free_nav() -> void:
	if _own_region.is_valid():
		NavigationServer3D.free_rid(_own_region)
	if own_map.is_valid():
		NavigationServer3D.free_rid(own_map)
	_own_region = RID()
	own_map = RID()


## Como en Enemy, pero por su mapa.
func _nav_point(goal: Vector3) -> Vector3:
	if not own_map.is_valid():
		return super(goal)
	_path_timer -= get_physics_process_delta_time()
	if _path_timer <= 0.0 or goal.distance_to(_path_goal) > 2.5:
		_path_timer = 0.35 + randf() * 0.2
		_path_goal = goal
		var from := NavigationServer3D.map_get_closest_point(own_map, global_position)
		var to := NavigationServer3D.map_get_closest_point(own_map, goal)
		# Si hay dos sitios casi igual de cerca, se queda con el que ya había elegido.
		if _goal_point != Vector3.INF and _goal_point.distance_to(goal) < to.distance_to(goal) + 1.0:
			to = _goal_point
		_goal_point = to
		_path = NavigationServer3D.map_get_path(own_map, from, to, true)
		# Pegado a una pared (fuera del mapa): primero se separa de ella.
		var off := Vector2(from.x - global_position.x, from.z - global_position.z).length()
		_path_i = 0 if off > 0.3 else 1
		_reach = not _path.is_empty() and _path[-1].distance_to(goal) < 4.0
	while _path_i < _path.size():
		var wp := _path[_path_i]
		if Vector2(wp.x - global_position.x, wp.z - global_position.z).length() > (0.3 if _path_i == 0 else 0.7):
			return wp
		_path_i += 1
	return Vector3.INF


## Su mapa ya rodea las paredes con sitio de sobra: el rodeo de Enemy (al rozar una, probar un
## lado al azar) lo sacaba del camino bueno. Queda solo como salida si aun así no avanza.
func nav_dir(want: Vector3, delta: float) -> Vector3:
	if own_map.is_valid() and stuck_time < 0.6 and _detour_time <= 0.0:
		return want
	return super(want, delta)


# ------------------------------------------------------------------ elección de ataque

const FRONT := ["zarpazo", "embestida", "mordedura", "cazador", "perseguidor"]
const CHASE := ["embestida", "cazador", "perseguidor", "salto"]
const VENOMS := ["erupcion", "minas", "grietas", "charcos", "zona", "rio", "anillo", "oleada"]
const UNLOCKS := {2: ["cazador", "perseguidor", "salto", "grietas", "charcos", "zona"], 3: ["rio", "anillo", "oleada"]}
## Segundos seguros entre empezar un ataque y su primer golpe (los venenos, 1,35).
const LEAD := {"zarpazo": 0.55, "cola": 0.6, "mordedura": 0.55, "embestida": 0.7, "cazador": 0.75, "perseguidor": 0.8, "salto": 1.2}
## Qué sigue bien a qué: veneno que te mueve y luego caza, o caza y luego veneno donde has acabado.
const FOLLOW := {
	"lluvia": ["mordedura", "perseguidor", "embestida", "cazador"],
	"zarpazo": ["cola", "salto", "erupcion", "charcos"],
	"cola": ["zarpazo", "mordedura", "grietas", "oleada"],
	"embestida": ["minas", "erupcion", "zarpazo", "charcos"],
	"mordedura": ["embestida", "salto", "grietas", "zona"],
	"cazador": ["charcos", "minas", "erupcion"],
	"perseguidor": ["zona", "rio", "salto", "lluvia"],
	"salto": ["grietas", "oleada", "cola", "erupcion"],
	"erupcion": ["embestida", "perseguidor", "salto", "mordedura"],
	"minas": ["cazador", "embestida", "anillo", "perseguidor"],
	"grietas": ["perseguidor", "salto", "mordedura", "lluvia"],
	"charcos": ["cazador", "oleada", "embestida", "perseguidor"],
	"zona": ["salto", "perseguidor", "lluvia", "minas"],
	"rio": ["salto", "perseguidor", "erupcion", "charcos"],
	"anillo": ["perseguidor", "embestida", "lluvia"],
	"oleada": ["cazador", "salto", "charcos", "mordedura"],
}


## ¿Puede lanzar ahora ese veneno sin pasarse de la parte de arena que le toca a su fase?
func _venom_fits(kind: String) -> bool:
	if venom.running(kind):
		return false
	var room := arena_rect().get_area()
	var load := venom.load_area() + _pools.size() * PI * pool_radius * pool_radius
	if kind in ["zona", "rio", "grietas", "anillo", "oleada"] and venom.big() >= int(_ph(big_max)):
		return false
	if kind in ["anillo", "zona"] and escape_ways(player.global_position, 11.0) < min_ways + 1:
		return false
	return load < room * float(_ph(venom_share)) * (0.7 if kind in ["zona", "rio"] else 1.0)


## Direcciones (de 12) por las que puedes salir andando a `far` metros sin pared, sin agujero y sin
## acabar en otro peligro.
func escape_ways(p: Vector3, far := 7.0) -> int:
	var list := venom.threats()
	for b: Dictionary in _balls:
		list.append({"shape": "circle", "c": (b["mark"] as Node3D).global_position, "r": llu_radius + 0.3, "hard": true})
	for q: Dictionary in _pools:
		list.append({"shape": "circle", "c": q["p"], "r": pool_radius + 0.2, "hard": false})
	var n := 0
	for i in 12:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
		if reach(p, d, far) < far:
			continue
		var bad := false
		for t: Dictionary in list:
			if t.get("kind", "") == "oleada" or t["shape"] == "shock":
				continue                       # se salta, no hay que irse
			if t["shape"] == "ring":
				# estando dentro, solo se sale andando por el hueco
				bad = GuardianHazards.inside(t, p) and rad_to_deg(d.angle_to(t["gap"])) > GuardianHazards.RING_GAP * 0.5
				if bad:
					break
				continue
			if GuardianHazards.inside(t, p + d * far) or t["hard"] and not GuardianHazards.inside(t, p) and GuardianHazards.inside(t, p + d * far * 0.5):
				bad = true
				break
		if not bad:
			n += 1
	return n


## Metros libres de paredes desde un punto, a la altura del pecho.
func reach(from: Vector3, dir: Vector3, far: float) -> float:
	var a := from + Vector3(0, 1.0, 0)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dir * far, WeaponController.LAYER_WORLD))
	return far if h.is_empty() else a.distance_to(h["position"])


## Empieza un ataque adecuado a la distancia. false = ahora no puede (no te tiene delante, o lo que ya
## ha lanzado todavía está cayendo).
func _pick(dist: float, dy: float) -> bool:
	if force_attack == "ninguno":
		cooldown = 0.5
		return false
	var to := player.global_position - global_position
	var behind := rad_to_deg(_fwd().angle_to(Vector3(to.x, 0, to.z).normalized())) > 50.0 if dist > 0.3 else false
	if behind and force_attack in FRONT:
		return false
	if force_attack != "":
		_begin(force_attack)
		return true
	# Un golpe cada vez: lo que empiece ahora tiene que caer después de lo que ya está marcado.
	var left := maxf(venom.hard_left(), 0.9 if not _balls.is_empty() else 0.0)
	var opts: Array[String] = []
	var high := absf(dy) > 3.0
	if behind:
		# Le has ganado la espalda: solo ataques que no necesitan encararte.
		opts.append_array(["lluvia", "erupcion"])
		if dist < 7.0 and absf(dy) < 3.0:
			opts.append_array(["cola", "cola"])
	elif high:
		# estás en alto (o muy abajo): solo lo que llega hasta ti
		opts.append_array(["lluvia", "erupcion"])
		if dist < mord_range * 0.8:
			opts.append_array(["mordedura", "mordedura"])
	elif dist < 7.0:
		opts.append_array(["zarpazo", "zarpazo", "cola", "cola", "mordedura", "erupcion"])
		if phase > 1:
			opts.append("lluvia")
	elif dist < 15.0:
		opts.append_array(["mordedura", "mordedura", "embestida", "embestida", "lluvia", "erupcion", "minas"])
	else:
		opts.append_array(["lluvia", "embestida", "lluvia", "embestida", "erupcion", "minas"])
	if not high:
		if phase >= 2:
			opts.append_array(["grietas", "charcos", "zona"])
			if not behind and dist > 5.0 and dist < 22.0:
				opts.append_array(["cazador", "perseguidor"])
			if dist > 7.0 and dist < 24.0:
				opts.append("salto")
		if phase >= 3:
			opts.append_array(["rio", "anillo", "oleada"])
	var can := func(o: String) -> bool:
		if o == last_attack or left > float(LEAD.get(o, 1.35)) or o in VENOMS and not _venom_fits(o):
			return false
		return o != "salto" or _jump_spot() != Vector3.INF
	var good: Array[String] = []
	for o in opts:
		if not o in good and can.call(o):
			good.append(o)
	if good.is_empty():
		cooldown = 0.15
		return false
	var pick := _weigh(good, opts, dist)
	if _chain <= 0:
		# cuántos ataques encadena: 1 en la fase 1, hasta 2 en la 2 y hasta 3 en la Furia
		_chain = [1, 1 + int(randf() < 0.65), 2 + int(randf() < 0.45)][phase - 1]
		if _chain > 1:
			combos += 1
	elif last_attack != "":
		var pair := last_attack + ">" + pick
		pairs[pair] = int(pairs.get(pair, 0)) + 1
	_begin(pick)
	return true


## Al estrenar fase enseña lo nuevo. En una cadena, lo que combina con lo anterior. Y siempre tira más
## por lo que lleva tiempo sin usar.
func _weigh(good: Array[String], opts: Array[String], dist: float) -> String:
	for n in _show:
		if n in good:
			return n
	var total := 0.0
	var w := []
	for o in good:
		var k := float(opts.count(o))
		k *= clampf((attacks_started - int(_used_at.get(o, -8))) / 4.0, 0.25, 4.0)
		if _chain > 0 and FOLLOW.has(last_attack):
			k *= 6.0 if o in FOLLOW[last_attack] else 0.3
		if phase == 2 and o in CHASE or phase == 3 and o in VENOMS and dist > 7.0:
			k *= 1.6
		if dist < 7.0 and o in ["zarpazo", "cola"]:
			k *= 1.0 + 0.5 * (phase - 1)   # con más ataques donde elegir, de cerca sigue pegando de cerca
		total += k
		w.append(total)
	var r := randf() * total
	for i in good.size():
		if r <= w[i]:
			return good[i]
	return good[-1]


func _begin(pick: String) -> void:
	_prev_attack = last_attack
	last_attack = pick
	attacks_started += 1
	_used_at[pick] = attacks_started
	_show.erase(pick)
	match pick:
		"cazador":
			state = State.CAZ_WIND
			timer = caz_first
			dash_count = 0
			Sfx.play("guard_roar", 1.7, -2.0)
		"perseguidor":
			state = State.PERS_WIND
			timer = pers_wind
			Sfx.play("guard_hiss", 0.6, 2.0)
		"salto":
			state = State.SALTO_WIND
			timer = salto_wind
			Sfx.play("guard_roar", 1.25, -3.0)
		"erupcion", "minas", "grietas", "charcos", "zona", "rio", "anillo", "oleada":
			state = State.CAST
			_cast = pick
			timer = cast_wind
			Sfx.play("guard_gurgle", 0.8 if pick in ["zona", "rio", "oleada"] else 1.2)
		"zarpazo":
			state = State.ZARPAZO_WIND
			timer = _w(zar_wind)
			Sfx.play("guard_hiss", 0.8)
		"lluvia":
			state = State.LLUVIA_WIND
			timer = _w(llu_wind)
			Sfx.play("guard_gurgle")
		"cola":
			state = State.COLA_WIND
			timer = _w(cola_wind)
			Sfx.play("guard_hiss", 1.3)
		"embestida":
			state = State.EMB_WIND
			timer = _w(emb_wind)
			Sfx.play("guard_roar", 1.4, -4.0)
		"mordedura":
			state = State.MORD_WIND
			timer = _w(mord_wind)
			Sfx.play("guard_hiss", 1.0)


## Fin de un ataque. En mitad de una cadena la pausa es corta; al acabarla se queda vendido.
func _after(name: String, rec: float) -> void:
	used[name] = int(used.get(name, 0)) + 1
	_chain -= 1
	state = State.RECOVER
	_rec_mult = recover_mult
	timer = rec
	if phase > 1:
		timer = 0.32 if _chain > 0 else maxf(rec, exposed_time if phase == 3 else rec)


func _next() -> void:
	if _chain > 0 and can_see_player() and force_attack == "":
		var d := player.global_position - global_position
		if not _pick(Vector2(d.x, d.z).length(), d.y):
			state = State.STALK   # se gira hacia ti y sigue la cadena
			cooldown = 0.1
		return
	_chain = 0
	state = State.STALK
	var r: Array = _ph(rest)
	cooldown = randf_range(r[0], r[1])


# ------------------------------------------------------------------ golpes

func _hit_player(name: String, dmg: float, poison := false) -> void:
	if anim_time - _last_hit < hit_gap:
		return
	_last_hit = anim_time
	hits_by[name] = int(hits_by.get(name, 0)) + 1
	player.take_damage(dmg, global_position)
	player.add_shake(0.15)
	if poison:
		poison_left = poison_time
		_poison_tick = 0.5


func _claw(to_p: Vector3) -> void:
	var flat := Vector3(to_p.x, 0, to_p.z)
	player.add_shake(0.2)
	if Fx.instance:
		for k in 5:
			var d := _fwd().rotated(Vector3.UP, deg_to_rad(-50.0 + k * 25.0))
			Fx.instance.burst(global_position + d * zar_reach * 0.75 + Vector3(0, 0.6, 0), VENOM_GLOW, 5, 6.0)
	var ang := rad_to_deg(_fwd().angle_to(flat.normalized())) if flat.length() > 0.3 else 0.0
	if flat.length() < zar_reach and ang < zar_arc * 0.5 and to_p.y < 3.0 and to_p.y > -1.5:
		_hit_player("zarpazo", _ph(zar_damage), true)


## La cola da una vuelta entera empezando por detrás; te alcanza cuando pasa por donde estás.
func _sweep_tail(delta: float, to_p: Vector3, dist: float) -> void:
	var prev := _spin
	_spin = minf(_spin + TAU * delta / cola_time, TAU)
	if Fx.instance:
		var a := (global_transform.basis.z).rotated(Vector3.UP, _spin)
		Fx.instance.spark(global_position + a * cola_reach * 0.9 + Vector3(0, 0.3, 0), Color(0.8, 0.8, 0.5), 1.4)
	if _hit or dist > cola_reach + 0.3 or to_p.y > cola_height or to_p.y < -1.5:
		return
	var rel := global_transform.basis.z.signed_angle_to(Vector3(to_p.x, 0, to_p.z), Vector3.UP)
	rel = fposmod(rel, TAU)
	if rel >= prev - 0.25 and rel <= _spin + 0.1:
		_hit = true
		_hit_player("cola", _ph(cola_damage))


func _dash(delta: float, to_p: Vector3, dist: float, dir: Vector3) -> void:
	burst_move = true
	blocks_player = false
	# corrige muy poco el rumbo: apartándote de lado falla
	var y := rotate_toward(atan2(_dir.x, _dir.z), atan2(dir.x, dir.z), deg_to_rad(emb_turn) * delta) if to_p.dot(_dir) > 0.0 else atan2(_dir.x, _dir.z)
	_dir = Vector3(sin(y), 0, cos(y))
	face(_dir, 1.0)
	velocity.x = _dir.x * emb_speed
	velocity.z = _dir.z * emb_speed
	if Fx.instance and randf() < 0.5:
		Fx.instance.burst(global_position + Vector3(0, 0.4, 0), VENOM_GLOW, 3, 4.0)
	if not _hit and dist < emb_width and absf(to_p.y + 0.9 - 2.0) < 3.0:
		_hit = true
		_hit_player("embestida", _ph(emb_damage))
	if emb_time - timer > 0.1 and _world_ahead():
		_stop()
		wall_hits += 1
		used["embestida"] = int(used.get("embestida", 0)) + 1
		_chain = 0
		state = State.STUNNED
		_rec_mult = stun_mult
		timer = float(_ph(stun_time))
		player.add_shake(0.3)
		Sfx.play("stomp", 0.8, 2.0)
		if Fx.instance:
			Fx.instance.burst(global_position + _dir * 1.4 + Vector3(0, 2.0, 0), Color(0.7, 0.65, 0.5), 14, 7.0)
	elif timer <= 0.0:
		_stop()
		_after("embestida", 0.9)


## ¿Choca con el escenario? (tres rayos: centro y hombros)
func _world_ahead() -> bool:
	var side := _dir.cross(Vector3.UP)
	for o: float in [-0.8, 0.0, 0.8]:
		var from := global_position + side * o + Vector3(0, 1.3, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + _dir * 1.7, WeaponController.LAYER_WORLD)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return true
	return false


func _mouth_origin() -> Vector3:
	return global_position + global_transform.basis * Vector3(-0.9, 2.2, -1.4)


func _bite_step(delta: float) -> void:
	_bite_d = minf(_bite_d + mord_speed * delta, mord_range)
	var next := _bite_from + _dir * _bite_d
	var q := PhysicsRayQueryParameters3D.create(_bite, next, WeaponController.LAYER_WORLD)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	_bite = next
	if not _hit and _bite.distance_to(player_target()) < mord_radius:
		_hit = true
		_hit_player("mordedura", _ph(mord_damage), true)
	if _hit or not wall.is_empty() or _bite_d >= mord_range:
		if Fx.instance:
			Fx.instance.burst(_bite, VENOM_GLOW, 6, 5.0)
		state = State.MORD_BACK
		timer = 0.35


# ------------------------------------------------------------------ persecución (fase 2)

## Una embestida del Cazador: recta, sin corregir nada mientras corre.
func _hunt(to_p: Vector3, dist: float) -> void:
	burst_move = true
	blocks_player = false
	velocity.x = _dir.x * caz_speed
	velocity.z = _dir.z * caz_speed
	if Fx.instance and randf() < 0.4:
		Fx.instance.burst(global_position + Vector3(0, 0.4, 0), VENOM_GLOW, 3, 4.0)
	if not _hit and dist < caz_width and absf(to_p.y + 0.9 - 2.0) < 3.0:
		_hit = true
		_hit_player("cazador", _ph(caz_damage))
	if caz_time - timer > 0.08 and _world_ahead():
		_stop()
		wall_hits += 1
		used["cazador"] = int(used.get("cazador", 0)) + 1
		_chain = 0
		state = State.STUNNED
		_rec_mult = stun_mult
		timer = float(_ph(stun_time))
		player.add_shake(0.3)
		Sfx.play("stomp", 0.8, 2.0)
	elif timer <= 0.0:
		_stop()
		if dash_count < int(_ph(caz_count)):
			state = State.CAZ_WIND
			timer = caz_wind
			Sfx.play("guard_hiss", 1.4)
		else:
			_chain = 1          # acaba sin aliento: aquí se le puede castigar
			_after("cazador", 1.6)


func _arm_aim() -> Vector3:
	var d := (player_target() - _mouth_origin()).normalized()
	var fl := _fwd() * Vector2(d.x, d.z).length()
	return Vector3(fl.x, d.y, fl.z).normalized()


## El brazo gira hacia ti mientras avanza, a pers_turn grados por segundo y pers_limit en total. En
## cuanto lo rebasas deja de girar.
func _chase_step(delta: float) -> void:
	var to := player_target() - _bite
	if _steer > 0.0 and Vector3(to.x, 0, to.z).dot(_dir) > 0.0:
		var turn := angle_difference(atan2(_dir.x, _dir.z), atan2(to.x, to.z))
		turn = clampf(turn, -deg_to_rad(pers_turn) * delta, deg_to_rad(pers_turn) * delta)
		_steer -= absf(turn)
		_dir = _dir.rotated(Vector3.UP, turn)
	var next := _bite + _dir * pers_speed * delta
	_bite_d += pers_speed * delta
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_bite, next, WeaponController.LAYER_WORLD))
	_bite = next
	if not _hit and _bite.distance_to(player_target()) < mord_radius:
		_hit = true
		_hit_player("perseguidor", _ph(pers_damage), true)
	if _hit or not wall.is_empty() or _bite_d >= pers_range:
		if Fx.instance:
			Fx.instance.burst(_bite, VENOM_GLOW, 6, 5.0)
		_back_from = _bite
		state = State.PERS_BACK
		timer = 0.4


## Donde ibas a estar, si cabe él y no hay nada en medio. INF = ahora no puede saltar.
func _jump_spot() -> Vector3:
	var v := Vector3(player.velocity.x, 0, player.velocity.z) * salto_lead
	var t := player.global_position + v.limit_length(8.0)
	var r := arena_rect().grow(-2.0)
	t = Vector3(clampf(t.x, r.position.x, r.end.x), venom.floor_y, clampf(t.z, r.position.y, r.end.y))
	if own_map.is_valid():
		t = NavigationServer3D.map_get_closest_point(own_map, t)
		if absf(t.y - venom.floor_y) > 0.8:
			return Vector3.INF
		t.y = venom.floor_y
	var d := t - global_position
	d.y = 0.0
	if d.length() < 3.0 or d.length() > 26.0:
		return Vector3.INF
	var space := get_world_3d().direct_space_state
	for h: float in [1.6, 5.0, 7.8]:
		var a := global_position + Vector3(0, h, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d, WeaponController.LAYER_WORLD)).is_empty():
			return Vector3.INF
	return t


func _jump() -> void:
	_jump_to = _jump_spot()
	if _jump_to == Vector3.INF:
		_after("salto", 0.3)      # te has metido donde no llega: lo deja
		used["salto"] = int(used["salto"]) - 1
		return
	_jump_from = global_position
	state = State.SALTO_AIR
	timer = salto_time
	venom.landing(_jump_to, salto_time)
	Sfx.play("guard_dash", 0.8, 1.0)


func _fly() -> void:
	burst_move = true
	blocks_player = false
	collision_mask = 0
	velocity = Vector3.ZERO
	var k := clampf(1.0 - timer / salto_time, 0.0, 1.0)
	global_position = _jump_from.lerp(_jump_to, k) + Vector3(0, 4.0 * salto_height * k * (1.0 - k), 0)
	if k < 1.0:
		return
	collision_mask = WeaponController.LAYER_WORLD | WeaponController.LAYER_PLAYER
	global_position = _jump_to + Vector3(0, 0.05, 0)
	venom.land()
	_after("salto", 1.0)
	if _phase_due:
		_phase_due = false
		_start_phase()


# ------------------------------------------------------------------ venenos de la arena

func _ground_at(p: Vector3) -> Vector3:
	var g := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -9.0, 0), WeaponController.LAYER_WORLD))
	return Vector3.INF if g.is_empty() or (g["normal"] as Vector3).y < 0.8 else g["position"]


## Punto al azar alrededor de `c` separado de los que ya hay. INF si no encuentra.
func _spot_near(c: Vector3, r0: float, r1: float, gap: float, taken: Array) -> Vector3:
	var area := arena_rect()
	for i in 10:
		var d := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		var q := c + d * randf_range(r0, r1)
		if not area.has_point(Vector2(q.x, q.z)) or taken.any(func(o: Vector3) -> bool: return Vector2(o.x - q.x, o.z - q.z).length() < gap):
			continue
		if reach(c, d, c.distance_to(q)) < c.distance_to(q) - 0.1:
			continue
		q = _ground_at(q)
		if q != Vector3.INF:
			return q
	return Vector3.INF


## Suelta el veneno que estaba preparando. Lo que dejaría sin salida al jugador se retira al momento.
func _release(kind: String) -> bool:
	var p := player.global_position
	var spots: Array = []
	var hand := (_arm_v["end"] as Node3D).global_position + Vector3(0, 0.4, 0)
	match kind:
		"erupcion", "minas", "charcos":
			var n: int = _ph({"erupcion": eru_count, "minas": mine_count, "charcos": pud_count}[kind])
			for i in n:
				var q := Vector3.INF
				if kind == "erupcion":
					q = _ground_at(p) if i == 0 else _spot_near(p, 3.0, 9.5, eru_radius * 2.0 + 1.5, spots)
				elif kind == "minas":
					q = _spot_near(p, mine_trigger + 2.0, 11.0, mine_blast * 2.0 + 0.6, spots)
				else:
					var lead := p + Vector3(player.velocity.x, 0, player.velocity.z).limit_length(20.0) * 0.4
					q = _ground_at(lead) if i == 0 else _spot_near(p, 4.0, 12.0, pud_radius * 2.0 + 1.6, spots)
				if q == Vector3.INF:
					continue
				var h: Dictionary
				match kind:
					"erupcion": h = venom.column(q, eru_fuse + i * 0.05)
					"minas": h = venom.mine(hand, q, mine_life + i * 0.4)
					"charcos": h = venom.puddle(hand, q, 0.95 + i * 0.08)
				if h.is_empty():
					break
				if escape_ways(p) < min_ways:
					venom.cancel(h)
					continue
				spots.append(q)
			return not spots.is_empty()
		"grietas":
			var d0 := Vector3(p.x - global_position.x, 0, p.z - global_position.z).normalized()
			var from := global_position + d0 * 1.6
			var n: int = _ph(crack_count)
			for i in n:
				var d := d0.rotated(Vector3.UP, deg_to_rad((i - n / 2) * 34.0 + (0.0 if i == n / 2 else randf_range(-6.0, 6.0))))
				var l := minf(reach(from, d, crack_length), crack_length)
				if l > 4.0:
					var h := venom.crack(from, d, l, crack_fuse, crack_hold)
					if escape_ways(p) < min_ways - 1:
						venom.cancel(h)
			Sfx.play("stomp", 0.9)
			return true
		"zona":
			venom.zone(p, zone_fuse, zone_time)
			return true
		"rio":
			# de lado a lado y por donde estás
			var area := arena_rect()
			var along := randf() < 0.5
			var off := randf_range(-1.6, 1.6)
			var lean := randf_range(-6.0, 6.0)
			var a: Vector3
			var b: Vector3
			if along:
				var f := (p.x - area.position.x) / area.size.x
				var z := clampf(p.z + off, area.position.y + 4.0, area.end.y - 4.0)
				a = Vector3(area.position.x, 0, clampf(z + lean * f, area.position.y + 2.0, area.end.y - 2.0))
				b = Vector3(area.end.x, 0, clampf(z - lean * (1.0 - f), area.position.y + 2.0, area.end.y - 2.0))
			else:
				var f := (p.z - area.position.y) / area.size.y
				var x := clampf(p.x + off, area.position.x + 4.0, area.end.x - 4.0)
				a = Vector3(clampf(x + lean * f, area.position.x + 2.0, area.end.x - 2.0), 0, area.position.y)
				b = Vector3(clampf(x - lean * (1.0 - f), area.position.x + 2.0, area.end.x - 2.0), 0, area.end.y)
			if randf() < 0.5:
				var c := a
				a = b
				b = c
			venom.river(a, b, river_fuse, river_hold)
			return true
		"anillo":
			var best := -INF
			var gap := Vector3.ZERO
			var list := venom.threats()
			for i in 12:
				var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
				var far := ring_radius + 3.5
				var v := reach(p, d, far)
				if v < far:
					continue
				var q := p + d * far
				if list.any(func(t: Dictionary) -> bool: return GuardianHazards.inside(t, q)):
					continue
				var away := q.distance_to(global_position)
				# mejor por donde ya estás mirando: la salida se ve sin girarse
				v += minf(away, 10.0) * 0.5 + 6.0 * d.dot(-player.global_basis.z.rotated(Vector3.UP, player.yaw - player.rotation.y)) + randf() * 2.0
				if v > best:
					best = v
					gap = d
			if gap == Vector3.ZERO:
				return false
			venom.ring(p, gap, ring_fuse)
			return true
		"oleada":
			var dir := Vector3(p.x - global_position.x, 0, p.z - global_position.z).normalized()
			var side := dir.cross(Vector3.UP)
			var from := global_position + dir * 2.0
			var lengths := []
			for i in GuardianHazards.WAVE_LANES:
				lengths.append(reach(from + side * (i - 2) * wave_lane, dir, wave_reach) if absf(i - 2) < 1 or reach(from, side * signf(i - 2), absf(i - 2) * wave_lane) >= absf(i - 2) * wave_lane else 0.0)
			venom.wave(from, dir, wave_fuse, [0, 1, 3, 4][randi() % 4], lengths)
			return true
	return false


func _show_flat(mi: MeshInstance3D, dir: Vector3) -> void:
	mi.visible = true
	mi.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), global_position + Vector3(0, 0.08, 0))


func _show_line(from: Vector3, dir: Vector3, w: float, l: float) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	_line.visible = true
	_line.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP).scaled_local(Vector3(w, 0.04, l)), from + d * l * 0.5 + Vector3(0, 0.08, 0))


# ------------------------------------------------------------------ veneno: bolas, charcos, jugador

func _throw_ball(i: int) -> void:
	# La primera va a donde estás; las demás, repartidas a tu alrededor.
	var t := player.global_position
	if i > 0:
		var a := TAU * i / 5.0 + randf() * 0.9
		t += Vector3(cos(a), 0, sin(a)) * randf_range(2.6, llu_spread)
	var q := PhysicsRayQueryParameters3D.create(t + Vector3(0, 2.0, 0), t + Vector3(0, -9.0, 0), WeaponController.LAYER_WORLD)
	var g := get_world_3d().direct_space_state.intersect_ray(q)
	if g.is_empty():
		return
	t = g["position"]
	var from := (_arm_v["end"] as Node3D).global_position + Vector3(0, 0.5, 0)
	var v := (t - from) / llu_flight + Vector3(0, GRAVITY * 0.5 * llu_flight, 0)
	var mi: MeshInstance3D = _spare_balls.pop_back() if not _spare_balls.is_empty() else null
	if mi == null:
		mi = _flat_mesh(LowPoly.block(Vector3(0.7, 0.7, 0.7), 0.22, 0.9, 0.05, 3))
		mi.material_override = _venom_ball_mat()
	mi.visible = true
	mi.global_position = from
	var mark := _take_disc(llu_radius, _warn_material())
	mark.global_position = t + Vector3(0, 0.07, 0)
	_balls.append({"node": mi, "mark": mark, "p": from, "v": v})
	Sfx.play("guard_spit", randf_range(0.9, 1.2), -3.0)


## Las bolas, los avisos y los charcos se reutilizan: solo se crean los que falten.
func _take_disc(r: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = _spare_discs.pop_back() if not _spare_discs.is_empty() else _flat_mesh(null)
	mi.mesh = _disc(r)
	mi.material_override = mat
	mi.transform = Transform3D.IDENTITY
	mi.visible = true
	return mi


func _give(node: Node, to: Array[MeshInstance3D]) -> void:
	(node as MeshInstance3D).visible = false
	to.append(node as MeshInstance3D)


static var _discs := {}


static func _disc(r: float) -> CylinderMesh:
	if not _discs.has(r):
		_discs[r] = cylinder(r, r, 0.04, 10)
	return _discs[r]


func _splash(at: Vector3, floor_ok: bool) -> void:
	Sfx.play("guard_splash", randf_range(0.9, 1.1), -4.0)
	if Fx.instance:
		Fx.instance.burst(at + Vector3(0, 0.3, 0), VENOM_GLOW, 7, 6.0)
	var d := player.global_position - at
	if Vector2(d.x, d.z).length() < llu_radius + 0.2 and d.y < 1.6 and d.y > -1.8:
		_hit_player("lluvia", llu_damage)
	if not floor_ok or _pools.size() >= pool_max:
		return
	var mi := _take_disc(pool_radius, _venom_pool_mat())
	mi.global_position = at + Vector3(0, 0.04 + 0.004 * _pools.size(), 0)
	mi.rotation.y = randf() * TAU
	_pools.append({"node": mi, "p": at, "t": float(_ph(pool_time)), "max": float(_ph(pool_time))})


func _tick_venom(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for b: Dictionary in _balls.duplicate():
		var p: Vector3 = b["p"]
		var v: Vector3 = b["v"]
		var np := p + v * delta - Vector3(0, GRAVITY * 0.5 * delta * delta, 0)
		b["v"] = v - Vector3(0, GRAVITY * delta, 0)
		b["p"] = np
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, np, WeaponController.LAYER_WORLD))
		(b["node"] as Node3D).global_position = np
		(b["node"] as Node3D).rotation += Vector3(6, 4, 0) * delta
		if not hit.is_empty() or np.y < -200.0:
			if not hit.is_empty():
				_splash(hit["position"], (hit["normal"] as Vector3).y > 0.7)
			_give(b["node"], _spare_balls)
			_give(b["mark"], _spare_discs)
			_balls.erase(b)
	var on_pool := venom.tick(delta)
	var pp := player.global_position
	for q: Dictionary in _pools.duplicate():
		q["t"] = float(q["t"]) - delta
		var c: Vector3 = q["p"]
		var k := minf(minf(float(q["t"]) / 0.6, (float(q["max"]) - float(q["t"])) / 0.2), 1.0)
		(q["node"] as Node3D).scale = Vector3(maxf(k, 0.05), 1, maxf(k, 0.05))
		if k > 0.6 and Vector2(pp.x - c.x, pp.z - c.z).length() < pool_radius and absf(pp.y - c.y) < 0.5:
			on_pool = true
		if float(q["t"]) <= 0.0:
			_give(q["node"], _spare_discs)
			_pools.erase(q)
	# Estar en varios charcos a la vez no suma: el daño es siempre el mismo.
	if on_pool or poison_left > 0.0:
		_poison_tick -= delta
		if _poison_tick <= 0.0:
			_poison_tick = 0.5
			poison_ticks += 1
			player.take_damage((pool_dps if on_pool else poison_dps) * 0.5, player.global_position + Vector3(0, -1, 0))
	else:
		_poison_tick = minf(_poison_tick, 0.15)
	poison_left = maxf(poison_left - delta, 0.0)


# ------------------------------------------------------------------ fases

func _start_phase() -> void:
	phase += 1
	_fan.visible = false
	_ring.visible = false
	_line.visible = false
	_spin = 0.0
	_chain = 0
	_flinch_dmg = 0.0
	state = State.PHASE
	timer = float(phase_time[phase - 2])
	_show.assign(UNLOCKS[phase])
	_show.shuffle()
	if phase == 3:
		phase_flash = 3.5
	_stop()
	_roar(0.8 if phase == 2 else 0.55, 0.5)


func _roar_phase() -> void:
	var total: float = phase_time[phase - 2]
	var k := clampf(1.0 - timer / total, 0.0, 1.0)
	var glow := [0.7, 1.6, 4.5]
	set_glow(_cracks, CRACK_GLOW * lerpf(glow[phase - 2], glow[phase - 1], k))
	set_glow(_eyes, EYE_GLOW * lerpf(1.6, 2.2 if phase == 2 else 4.0, k))
	set_glow(_venom, VENOM_GLOW * lerpf(0.45, 0.6 if phase == 2 else 1.2, k))
	if Fx.instance and randf() < 0.3:
		var a := randf() * TAU
		Fx.instance.burst(global_position + Vector3(sin(a) * 1.8, randf_range(0.5, 4.0), cos(a) * 1.8), CRACK_GLOW, 3, 5.0)
	if timer <= 0.0:
		state = State.STALK
		cooldown = 0.6


# ------------------------------------------------------------------ muerte y recompensa

func _on_death() -> void:
	for mi: MeshInstance3D in [_fan, _ring, _line]:
		mi.visible = false
	for b: Dictionary in _balls:
		_give(b["node"], _spare_balls)
		_give(b["mark"], _spare_discs)
	for q: Dictionary in _pools:
		_give(q["node"], _spare_discs)
	venom.clear()
	_balls.clear()
	_pools.clear()
	poison_left = 0.0
	_spin = 0.0
	_drip.amount = 24
	Sfx.play("guard_roar", 0.45, 4.0)
	# Recompensa: solo al vencerlo en la campaña (no en la zona de pruebas).
	unlocked_brazales = Progression.defeat_boss("guardian")


## Cae de rodillas, el veneno se le escapa por las grietas y se desploma hacia delante.
func _death_anim(k: float) -> void:
	_death_t = k
	_pose(0.12)
	visual.position = Vector3.ZERO
	visual.rotation.x = -1.25 * ease(clampf((k - 0.6) / 0.25, 0.0, 1.0), 2.0)
	var pulse := absf(sin(k * 26.0)) * (1.0 - k)
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + VENOM_GLOW * pulse * 0.5
	if Fx.instance and randf() < 0.25:
		Fx.instance.burst(global_position + Vector3(randf_range(-1.2, 1.2), randf_range(0.4, 3.4) * (1.0 - k * 0.6), randf_range(-1.2, 1.2)), VENOM_GLOW, 4, 4.0)


func _finish_death() -> void:
	if Fx.instance:
		for i in 5:
			Fx.instance.burst(global_position + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-2.5, 0.5)), VENOM_GLOW, 10, 8.0)
	Sfx.play("guard_splash", 0.5, 4.0)
	super._finish_death()


# ------------------------------------------------------------------ animación

## Coloca todo el cuerpo según el estado. f = cuánto se acerca a la pose en este fotograma.
func _pose(f: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / 5.0, 0.0, 1.0)
	var ph := anim_time * 5.5
	var step := sin(ph) * 0.5 * k
	var breath := sin(anim_time * (2.0 if phase < 3 else 5.0)) * 0.03
	var crouch := 0.12
	var lean := 0.1 + 0.08 * k
	var twist := 0.0
	var head := Vector3(-0.05, 0, 0)
	var jaw := 0.12
	# manos y cola en el espacio del modelo (metros sin escalar, -Z delante)
	var hv := Vector3(0.98, 0.45 + breath, -0.42 + step * 0.3)
	var bv := Vector3(0.5, 0.15, 0.1)
	var lv := Vector3(-0.1, -0.35, -1)
	var jv := 0.35 + breath * 3.0
	var hs := Vector3(-0.86, 1.05 - breath, -0.62 - step * 0.2)
	var bs := Vector3(-0.35, -0.35, 0.15)
	var ls := Vector3(0.15, 0.05, -1)
	var js := 0.2
	var ht := Vector3(sin(anim_time * 1.7) * 0.6, 0.16, 1.75)
	var bt := Vector3(-sin(anim_time * 1.7) * 0.4, -0.5, 0.2)
	match state:
		State.INTRO:
			var t := intro_time - timer
			if intro:
				match intro.pose:
					"quieto":
						crouch = 0.2
					"amenaza":
						hv = Vector3(1.25, 2.35, -0.35)
						lv = Vector3(0.0, 0.9, -0.9)
						hs = Vector3(-1.25, 1.3, -0.5)
						jv = 1.0
						js = 0.9
						jaw = 1.0
						head.x = -0.45
						lean = -0.25
						twist = -0.25
					"combate":
						crouch = 0.45
						lean = 0.35
						hv = Vector3(1.05, 0.7, -0.75)
						hs = Vector3(-0.95, 1.15, -0.85)
						js = 0.6
						jaw = 0.35
			elif _quick:
				crouch = 0.4
				lean = 0.3
			elif t < 1.4 and not skip_intro:
				crouch = 1.0
				lean = 0.5
				head.x = 0.5
			else:
				hv = Vector3(1.3, 1.9, -0.3)
				hs = Vector3(-1.3, 1.9, -0.4)
				lv = Vector3(0.2, 0.6, -1)
				ls = Vector3(-0.2, 0.6, -1)
				jv = 0.9
				js = 0.9
				jaw = 0.8
				head.x = -0.45
				lean = -0.2
		State.ZARPAZO_WIND:
			hv = Vector3(1.35, 2.2, 0.35)
			bv = Vector3(0.5, 0.3, 0.3)
			lv = Vector3(-0.2, 0.3, -1)
			jv = 0.95
			twist = -0.55
			lean = -0.12
			crouch = 0.3
		State.ZARPAZO:
			hv = Vector3(-1.1, 0.5, -1.9)
			bv = Vector3(0.7, 0.2, -0.9)
			lv = Vector3(-1, -0.1, -0.6)
			jv = 0.6
			twist = 0.7
			lean = 0.45
			crouch = 0.45
			f = minf(f * 2.2, 1.0)
		State.LLUVIA_WIND, State.LLUVIA:
			hv = Vector3(0.75, 2.35, -0.35)
			bv = Vector3(0.7, -0.1, 0.1)
			lv = Vector3(-0.05, 1.3, -0.8)
			jv = 1.0
			hs = Vector3(-0.95, 0.75, -0.3)
			lean = -0.2
			head.x = -0.35
			jaw = 0.6
			crouch = 0.35
			if state == State.LLUVIA:
				hv.y += sin(_fire_t / llu_gap * PI) * 0.18
		State.COLA_WIND:
			crouch = 0.75
			lean = 0.4
			twist = 0.5
			ht = Vector3(-1.5, 0.3, 1.2)
			bt = Vector3(0.9, 0.5, 0.9)
			hv = Vector3(1.0, 0.7, -0.7)
			hs = Vector3(-1.0, 0.8, -0.7)
		State.COLA:
			crouch = 0.7
			lean = 0.5
			ht = Vector3(0, 0.16, cola_reach / model_scale)
			bt = Vector3(-0.5, -0.2, 0)
			hv = Vector3(1.3, 0.9, -0.2)
			hs = Vector3(-1.3, 1.0, -0.2)
			f = minf(f * 2.0, 1.0)
		State.EMB_WIND, State.CAZ_WIND:
			crouch = 0.95
			lean = 0.75
			head.x = -0.5
			jaw = 0.7
			hv = Vector3(1.05, 0.3, 0.55)
			hs = Vector3(-1.0, 0.4, 0.5)
			lv = Vector3(0.2, -0.2, -1)
		State.EMB_DASH, State.CAZ_DASH:
			crouch = 0.5
			lean = 0.95
			head.x = -0.75
			jaw = 0.9
			step = sin(anim_time * 20.0) * 0.9
			hv = Vector3(0.7, 1.0, -1.5)
			hs = Vector3(-0.6, 1.2, -1.5)
			jv = 0.9
			js = 0.8
			ht = Vector3(0, 0.7, 2.2)
		State.STUNNED:
			crouch = 0.95
			lean = 0.45
			head = Vector3(0.45, 0, sin(anim_time * 5.0) * 0.3)
			hv = Vector3(1.05, 0.2, -0.7)
			hs = Vector3(-0.9, 0.25, -0.7)
			lv = Vector3(0, -0.6, -1)
			ls = Vector3(0, -0.6, -1)
			ht = Vector3(0.6, 0.1, 1.5)
		State.MORD_WIND, State.PERS_WIND:
			hs = Vector3(-0.95, 1.55, 0.35)
			bs = Vector3(-0.6, 0.4, 0.4)
			js = 0.95
			twist = 0.45
			crouch = 0.35
			hv = Vector3(1.05, 0.5, -0.2)
		State.MORD_OUT, State.MORD_BACK, State.PERS_OUT, State.PERS_BACK:
			twist = -0.35
			lean = 0.35
			js = 1.0 if state in [State.MORD_OUT, State.PERS_OUT] else 0.05
			bs = Vector3(0, sin(anim_time * 25.0) * 0.12, 0)
		State.SALTO_WIND:
			crouch = 1.15
			lean = 0.6
			head.x = -0.5
			jaw = 0.5
			hv = Vector3(1.15, 0.2, 0.6)
			hs = Vector3(-1.05, 0.3, 0.6)
			ht = Vector3(0, 0.1, 1.5)
		State.SALTO_AIR:
			# sube abierto y cae con el brazo de veneno por delante
			var fall := clampf(1.0 - timer / salto_time, 0.0, 1.0)
			crouch = 0.9
			lean = lerpf(-0.2, 0.7, fall)
			head.x = -0.4
			jaw = 1.0
			hv = Vector3(1.2, 2.0, 0.2).lerp(Vector3(0.5, 0.2, -1.2), smoothstep(0.55, 1.0, fall))
			hs = Vector3(-1.3, 1.6, 0.2)
			lv = Vector3(0, -0.6, -1)
			jv = 1.0
			ht = Vector3(0, 0.9, 1.9)
		State.CAST:
			jv = 1.0
			jaw = 0.7
			if _cast in ["minas", "charcos"]:
				# las lanza: brazo arriba
				hv = Vector3(0.75, 2.35, -0.35)
				bv = Vector3(0.7, -0.1, 0.1)
				lv = Vector3(-0.05, 1.3, -0.8)
				lean = -0.2
				crouch = 0.35
			elif _cast in ["zona", "anillo"]:
				# las invoca: los dos brazos abiertos
				hv = Vector3(1.4, 1.7 + sin(anim_time * 24.0) * 0.04, -0.3)
				hs = Vector3(-1.35, 1.7 + sin(anim_time * 21.0) * 0.04, -0.3)
				lv = Vector3(0.3, 0.7, -1)
				ls = Vector3(-0.3, 0.7, -1)
				js = 0.9
				head.x = -0.5
				lean = -0.15
			else:
				# clava las fauces de veneno en el suelo
				hv = Vector3(0.7, 0.18, -1.15)
				bv = Vector3(0.6, 0.5, -0.1)
				lv = Vector3(-0.1, -1.0, -0.5)
				hs = Vector3(-1.0, 1.2, 0.2)
				lean = 0.6
				crouch = 0.8
				if timer > cast_wind * 0.55:
					hv = Vector3(1.2, 2.1, 0.0)
		State.RECOVER:
			if phase == 3 and _chain <= 0:
				crouch = 0.6
				lean = 0.45
				head.x = 0.35
			else:
				lean = 0.28
				crouch = 0.3
			hv = Vector3(1.0, 0.3, -0.6)
			hs = Vector3(-0.9, 0.7, -0.6)
		State.FLINCH:
			lean = -0.35
			head = Vector3(-0.4, 0.3, 0)
			hs = Vector3(-0.5, 1.6, -0.75)
			hv = Vector3(1.2, 0.7, 0.1)
		State.PHASE:
			crouch = 0.35
			lean = -0.3
			head.x = -0.6
			jaw = 1.0
			hv = Vector3(1.45, 1.5 + sin(anim_time * 30.0) * 0.04, -0.2)
			hs = Vector3(-1.4, 1.6 + sin(anim_time * 27.0) * 0.04, -0.2)
			lv = Vector3(0.5, 0.5, -1)
			ls = Vector3(-0.5, 0.5, -1)
			jv = 1.0
			js = 1.0
			ht = Vector3(sin(anim_time * 9.0) * 0.9, 0.6, 1.6)
	if not alive:
		var kn := clampf(_death_t / 0.3, 0.0, 1.0)
		crouch = 1.15 * kn
		lean = 0.3 * kn
		twist = 0.0
		head = Vector3(-0.5 + 0.9 * kn, 0, 0)
		jaw = 0.6
		hv = Vector3(1.0, 0.2, -0.6)
		hs = Vector3(-0.9, 0.2, -0.6)
		ht = Vector3(0.7, 0.08, 1.3)
	elif phase == 3 and state != State.STUNNED:
		# Furia: tiembla y los brazos no paran quietos
		var tw := Vector3(sin(anim_time * 23.0), cos(anim_time * 19.0), 0) * 0.04
		hv += tw
		hs -= tw
	lean -= _jerk * 0.22
	head.x -= _jerk * 0.3
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var up := maxf(step * s, 0.0)
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, step * s + crouch * 0.85, f)
		_legs[i].rotation.z = lerpf(_legs[i].rotation.z, (-0.1 if i == 0 else 0.1) * (1.0 + crouch), f)
		_shins[i].rotation.x = lerpf(_shins[i].rotation.x, -crouch * 1.5 - up * 0.9, f)
	var drop := 0.98 - crouch * 0.24
	for l in _legs:
		l.position.y = lerpf(l.position.y, drop, f)
	_torso.position.y = lerpf(_torso.position.y, drop + absf(cos(ph)) * 0.03 * k, f)
	_torso.rotation.x = lerpf(_torso.rotation.x, -lean, f)
	_torso.rotation.y = lerpf(_torso.rotation.y, twist, f)
	_head.rotation = _head.rotation.lerp(head + Vector3(lean * 0.6, -twist * 0.7, 0), f)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -jaw * 0.6, f)
	for i in _cloth.size():
		var front := i < 2
		_cloth[i].rotation.x = lerpf(_cloth[i].rotation.x, lean + (0.55 * crouch + 0.35 * absf(step) if front else -0.25 * k) + sin(anim_time * 3.0 + i) * 0.05, f)
	visual.rotation.y = _spin
	# Brazos y cola
	if state in [State.MORD_OUT, State.MORD_BACK, State.PERS_OUT, State.PERS_BACK]:
		_arm_s["hand"] = visual.to_local(_bite)
		ls = visual.global_transform.basis.inverse() * _dir
	else:
		_arm_s["hand"] = (_arm_s["hand"] as Vector3).lerp(hs, f)
	_arm_v["hand"] = (_arm_v["hand"] as Vector3).lerp(hv, f)
	_tail["hand"] = (_tail["hand"] as Vector3).lerp(ht, f)
	_place_limb(_arm_v, _torso.transform * SHOULDER_V, bv, lv, f)
	_place_limb(_arm_s, _torso.transform * SHOULDER_S, bs, ls, f)
	_place_limb(_tail, _torso.transform * Vector3(0, 0.0, 0.2), bt, Vector3.ZERO, f)
	(_arm_v["jaw"] as Node3D).rotation.x = lerpf((_arm_v["jaw"] as Node3D).rotation.x, -jv * 0.75, f)
	(_arm_s["jaw"] as Node3D).rotation.x = lerpf((_arm_s["jaw"] as Node3D).rotation.x, -js * 0.75, f)


## Reparte los tramos por una curva desde el hombro hasta la mano, estirándolos lo necesario.
func _place_limb(l: Dictionary, from: Vector3, bulge: Vector3, look: Vector3, f: float) -> void:
	l["bulge"] = (l["bulge"] as Vector3).lerp(bulge, f)
	var hand: Vector3 = l["hand"]
	var mid: Vector3 = (from + hand) * 0.5 + l["bulge"]
	var segs: Array[Node3D] = l["segs"]
	var n := segs.size()
	var a := from
	var d := Vector3.FORWARD
	for i in n:
		var t := float(i + 1) / n
		var b := from.lerp(mid, t).lerp(mid.lerp(hand, t), t)
		d = b - a
		var len := maxf(d.length(), 0.01)
		segs[i].transform = Transform3D(_look(d / len).scaled_local(Vector3(1, 1, len)), a)
		a = b
	var end: Node3D = l["end"]
	if look == Vector3.ZERO:
		look = d
	l["look"] = (l["look"] as Vector3).lerp(look.normalized(), f)
	end.transform = Transform3D(_look((l["look"] as Vector3).normalized()), hand)


static func _look(d: Vector3) -> Basis:
	return Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.97 else Vector3.BACK)
