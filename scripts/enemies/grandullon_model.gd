class_name GrandullonModel
extends Node3D
## Modelo del Grandullón: cuerpo, minigun, lanzamisiles y escudo holográfico, con sus poses.
## No decide nada: el jefe (grandullon.gd) elige la pose y llama a las funciones de abajo.
##
## Mira a -Z, así que su derecha es +X:
##   - Minigun: cuelga de `hand_r`, agarrada por el asa. Al girar la mano gira el arma, y el
##     brazo se coloca solo (hombro y codo) para llegar a la mano. No puede soltarse.
##   - Lanzamisiles: `rack`, en la parte izquierda (-X) de la espalda. Cinco misiles como el 5
##     de un dado, uno a uno (launch / reload).
##   - Escudo: `shield`, proyectado desde `hand_l` (set_shield / shield_hit).
##   - Francotirador plegable y propulsores: `gear` (grandullon_gear.gd).

const NAVY := Color(0.17, 0.235, 0.29)
const NAVY_D := Color(0.105, 0.145, 0.185)
const SUIT := Color(0.055, 0.06, 0.075)
const TEAL := Color(0.24, 0.45, 0.48)
const PALE := Color(0.7, 0.75, 0.69)
const PAD := Color(0.5, 0.54, 0.49)
const RUST := Color(0.68, 0.32, 0.2)
const YELLOW := Color(0.8, 0.68, 0.25)
const STEEL := Color(0.36, 0.42, 0.48)
const EYE_GLOW := Color(1.0, 0.25, 0.02)
const EYE_OFF := Color(0.03, 0.02, 0.02)
const HOT_GLOW := Color(1.0, 0.25, 0.05)
const HOLO := Color(0.2, 0.8, 1.0)

const SHOULDER := Vector3(0.66, 0.8, 0.02)    # x según el lado
const UPPER := 0.47
const FORE := 0.47
const HIP := 1.02
const MISSILE_AT: Array[Vector2] = [Vector2(-0.13, 0.13), Vector2(0.13, 0.13), Vector2(0, 0), Vector2(-0.13, -0.13), Vector2(0.13, -0.13)]
const BELT_LINKS := 16

## Poses. hr/hl: dónde está cada mano (espacio del torso, hl con su lado ya puesto). gun: giro
## del arma [cabeceo, guiñada]. lean: inclinación del torso. sink: cuánto flexiona las piernas.
## rack: 0 plegado, 1 abierto y levantado.
const POSES := {
	"calma": {"hr": Vector3(0.84, 0.0, -0.3), "hl": Vector3(-0.92, -0.02, -0.12), "gun": Vector2(-0.3, 0.1), "lean": 0.1, "sink": 0.03, "rack": 0.0},
	"sentado": {"hr": Vector3(0.98, 0.33, -0.34), "hl": Vector3(-0.94, 0.12, -0.32), "gun": Vector2(0.0, 0.0), "lean": 0.02, "sink": 0.0, "rack": 0.0},
	"apuntar": {"hr": Vector3(0.74, 0.2, -0.5), "hl": Vector3(-0.86, 0.02, -0.25), "gun": Vector2(0.0, 0.0), "lean": 0.12, "sink": 0.1, "rack": 0.0},
	"barrido": {"hr": Vector3(0.72, 0.02, -0.55), "hl": Vector3(-0.95, 0.12, -0.05), "gun": Vector2(0.0, 0.0), "lean": 0.2, "sink": 0.2, "rack": 0.0},
	"misiles": {"hr": Vector3(0.88, 0.0, -0.22), "hl": Vector3(-0.92, 0.1, -0.2), "gun": Vector2(-0.45, -0.1), "lean": 0.24, "sink": 0.16, "rack": 1.0},
	"escudo": {"hr": Vector3(0.84, 0.06, -0.25), "hl": Vector3(-0.36, 0.45, -0.72), "gun": Vector2(-0.25, -0.05), "lean": 0.16, "sink": 0.12, "rack": 0.0},
	"escudo_misiles": {"hr": Vector3(0.86, 0.02, -0.22), "hl": Vector3(-0.36, 0.45, -0.72), "gun": Vector2(-0.35, -0.05), "lean": 0.18, "sink": 0.14, "rack": 1.0},
	"cortina": {"hr": Vector3(0.74, 0.12, -0.5), "hl": Vector3(-0.92, 0.1, -0.2), "gun": Vector2(0.0, 0.0), "lean": 0.18, "sink": 0.18, "rack": 1.0},
	"descarga": {"hr": Vector3(0.86, 0.0, -0.22), "hl": Vector3(-0.4, 0.2, -0.75), "gun": Vector2(-0.35, -0.05), "lean": 0.3, "sink": 0.3, "rack": 0.0},
	"pisoton": {"hr": Vector3(0.95, 0.2, -0.12), "hl": Vector3(-1.0, 0.3, -0.1), "gun": Vector2(-0.2, -0.3), "lean": -0.12, "sink": 0.02, "rack": 0.0},
	"recalentada": {"hr": Vector3(0.82, -0.04, -0.32), "hl": Vector3(-0.72, 0.0, -0.42), "gun": Vector2(-0.6, 0.0), "lean": 0.42, "sink": 0.24, "rack": 0.0},
	"aturdido": {"hr": Vector3(0.9, -0.04, -0.15), "hl": Vector3(-0.98, 0.3, 0.12), "gun": Vector2(-0.5, -0.25), "lean": -0.16, "sink": 0.16, "rack": 0.0},
	"rugido": {"hr": Vector3(1.0, 0.22, -0.18), "hl": Vector3(-1.05, 0.3, -0.18), "gun": Vector2(0.25, -0.35), "lean": -0.14, "sink": 0.1, "rack": 0.5},
	"plomo": {"hr": Vector3(0.72, 0.1, -0.54), "hl": Vector3(-0.96, 0.1, -0.1), "gun": Vector2(0.0, 0.0), "lean": 0.2, "sink": 0.24, "rack": 0.0},
	"golpe_alto": {"hr": Vector3(0.92, 0.1, -0.1), "hl": Vector3(-0.72, 1.42, -0.42), "gun": Vector2(-0.2, -0.25), "lean": -0.18, "sink": 0.04, "rack": 0.0},
	"golpe_bajo": {"hr": Vector3(0.9, 0.16, -0.1), "hl": Vector3(-0.5, -0.02, -0.55), "gun": Vector2(-0.05, -0.25), "lean": 0.72, "sink": 0.44, "rack": 0.0},
	"carga": {"hr": Vector3(0.88, 0.12, -0.05), "hl": Vector3(-0.3, 0.42, -0.74), "gun": Vector2(-0.1, -0.1), "lean": 0.42, "sink": 0.2, "rack": 0.0},
	"precision": {"hr": Vector3(0.86, 0.02, -0.3), "hl": Vector3(-0.86, 0.02, -0.4), "gun": Vector2(-0.3, 0.0), "lean": 0.14, "sink": 0.24, "rack": 0.0},
	"cruzado": {"hr": Vector3(0.74, 0.1, -0.5), "hl": Vector3(-0.92, 0.1, -0.2), "gun": Vector2(0.0, 0.0), "lean": 0.14, "sink": 0.2, "rack": 0.0},
	"retro": {"hr": Vector3(0.74, 0.18, -0.52), "hl": Vector3(-0.98, 0.25, -0.1), "gun": Vector2(0.0, 0.0), "lean": -0.12, "sink": 0.16, "rack": 0.0},
	"impulso": {"hr": Vector3(0.94, 0.16, 0.1), "hl": Vector3(-0.96, 0.42, 0.3), "gun": Vector2(-0.1, -0.15), "lean": 0.5, "sink": 0.14, "rack": 0.0},
	"volar": {"hr": Vector3(0.76, 0.12, -0.5), "hl": Vector3(-0.98, 0.16, -0.05), "gun": Vector2(0.0, 0.0), "lean": 0.16, "sink": 0.0, "rack": 0.0},
	"bombardeo": {"hr": Vector3(0.9, 0.06, -0.15), "hl": Vector3(-0.98, 0.18, -0.05), "gun": Vector2(-0.25, 0.0), "lean": 0.26, "sink": 0.0, "rack": 1.0},
	"picado": {"hr": Vector3(0.96, 0.3, 0.1), "hl": Vector3(-0.6, 0.12, -0.62), "gun": Vector2(0.0, -0.15), "lean": 0.3, "sink": 0.0, "rack": 0.0},
	"rodillas": {"hr": Vector3(0.86, -0.02, -0.3), "hl": Vector3(-0.8, -0.05, -0.35), "gun": Vector2(-0.5, 0.0), "lean": 0.5, "sink": 0.46, "rack": 0.0},
}

var pose := "calma"
var aim := Vector2.ZERO             # corrección del arma [cabeceo, guiñada], en radianes
var stride := 0.0                   # fase del paso
var walk := 0.0                     # 0 quieto, 1 andando
var stomp := 0.0                    # 0-1: pierna derecha levantada
var spin := 0.0                     # vueltas por segundo de los cañones
var recoil := 0.0
var jerk := 0.0                     # sacudida al recibir daño, 0-1
# Solo los usa la presentación (grandullon_intro.gd); en combate no cambian nada.
var seat_down := 0.0                # 1 = sentado: cuánto baja la cadera...
var seat_back := 0.0                # ...y cuánto queda por detrás de los pies
var tilt := 0.0                     # inclinación de más hacia delante
var look := Vector2.ZERO            # giro de la cabeza [arriba, izquierda], en radianes
var twist := 0.0                    # giro del torso
var fly := 0.0                      # 1 = en el aire: las piernas cuelgan
var pitch := 0.0                    # inclinación de todo el cuerpo en vuelo (+ = hacia delante)
var power := 1.0                    # 0 = apagado: luces del cuerpo
var ease_rate := 9.0                # lo deprisa que cambia de pose
var shield_on := false
var shield_power := 1.0             # brillo del escudo (baja cuando está dañado)
var missiles_left := 5

var torso: Node3D
var head: Node3D
var hand_r: Node3D
var hand_l: Node3D
var gun: Node3D
var barrels: Node3D
var muzzle: Node3D
var rack: Node3D
var shield: MeshInstance3D
var missiles: Array[Node3D] = []
var cables: Array[Node3D] = []       # cables que asoman donde ha saltado una placa
var plates: Array[Node3D] = []       # [pecho, antebrazo derecho, hombrera izquierda]
var eyes: StandardMaterial3D
var hot: StandardMaterial3D
var emitter: StandardMaterial3D

var gear: GrandullonGear

var _enemy: Enemy
var _body: StandardMaterial3D
var _parts := {}
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _upper: Array[Node3D] = []       # [derecho, izquierdo]
var _fore: Array[Node3D] = []
var _lid: Node3D
var _belt: MultiMesh
var _shield_mat: ShaderMaterial
var _shield_k := 0.0
var _hit_t := 1.0
var _load_k := 0.0                    # 1 = acaba de entrar un misil en su hueco
var _loose: Array = []               # placas en el aire: [nodo, velocidad, giro, tiempo]
var _cur := {}
var _rack_rest := Vector3(-0.52, 1.4, 0.36)


func setup(enemy: Enemy) -> void:
	_enemy = enemy
	_body = enemy.make_mat(Color.WHITE, 0.0, 0.25, 0.6)
	_body.vertex_color_use_as_albedo = true
	_body.vertex_color_is_srgb = true
	enemy.set_glow(_body, Color(0.02, 0.025, 0.032))     # que no quede negro en zonas oscuras
	eyes = enemy.glow_mat(EYE_GLOW, 1.3)
	hot = enemy.glow_mat(Color(0.16, 0.13, 0.12), 0.2)
	emitter = enemy.glow_mat(HOLO, 0.5)
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	_build_gun()
	_build_rack()
	gear = GrandullonGear.new(self, enemy)
	_commit()
	_build_belt()
	_build_shield()
	_cur = (POSES["calma"] as Dictionary).duplicate()
	update(0.0, true)


# ------------------------------------------------------------------ piezas

## Añade una pieza al nodo. Las del mismo nodo y material acaban en una sola malla; el color
## va en los vértices, algo distinto en cada cara.
func _put(parent: Node3D, mesh: Mesh, p: Vector3, c: Color, r := Vector3.ZERO, mat: StandardMaterial3D = null) -> void:
	if mat == null:
		mat = _body
	if not _parts.has(parent):
		_parts[parent] = {}
	if not _parts[parent].has(mat):
		var nst := SurfaceTool.new()
		nst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[parent][mat] = nst
	var st: SurfaceTool = _parts[parent][mat]
	var xf := Transform3D(Basis.from_euler(r), p)
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	var n := idx.size() if not idx.is_empty() else vs.size()
	for i in range(0, n, 3):
		var q: Array[Vector3] = []
		for k in 3:
			q.append(xf * vs[idx[i + k] if not idx.is_empty() else i + k])
		var nor := (q[2] - q[0]).cross(q[1] - q[0]).normalized()
		var h := sin(q[0].x * 91.7 + q[1].y * 57.3 + q[2].z * 33.1) * 0.09
		st.set_color(Color(c.r * (1.0 + h), c.g * (1.0 + h), c.b * (1.0 + h)))
		for v in q:
			st.set_normal(nor)
			st.add_vertex(v)


func _commit() -> void:
	for node: Node3D in _parts:
		for mat: StandardMaterial3D in _parts[node]:
			_enemy.add_mesh((_parts[node][mat] as SurfaceTool).commit(), Vector3.ZERO, mat, node)
	_parts.clear()


func _pivot(p: Vector3, parent: Node3D = null) -> Node3D:
	return _enemy.add_pivot(p, parent if parent else self)


## Placa de blindaje que puede saltar (ver break_plate).
func _plate(parent: Node3D) -> Node3D:
	var n := _pivot(Vector3.ZERO, parent)
	plates.append(n)
	return n


## Manojo de cables bajo una placa: no se ve hasta que la placa salta. yaw: hacia dónde da.
func _cables(parent: Node3D, at: Vector3, yaw: float) -> void:
	var n := _pivot(at, parent)
	n.rotation.y = yaw
	n.visible = false
	for k in 5:
		var c: Color = [RUST, YELLOW, Color(0.7, 0.08, 0.06), TEAL, YELLOW][k]
		_put(n, Enemy.cylinder(0.016, 0.016, 0.26 - (k % 2) * 0.06, 5), Vector3((k - 2) * 0.062, (k % 3) * 0.03 - 0.03, 0), c, Vector3(0.2 - k * 0.1, 0, (k - 2) * 0.22))
	_put(n, LowPoly.block(Vector3(0.12, 0.05, 0.03), 0.01), Vector3(0.05, -0.05, 0.0), Color.WHITE, Vector3.ZERO, emitter)
	cables.append(n)


func _build_legs() -> void:
	var LP := LowPoly
	for sx: float in [1.0, -1.0]:
		var leg := _pivot(Vector3(sx * 0.3, HIP, 0.02))
		_put(leg, LP.loft([[-0.5, 0.15, 0.16], [-0.2, 0.2, 0.21], [0.05, 0.18, 0.2]], 0.06), Vector3.ZERO, SUIT)
		# muslera ancha, con la placa de fuera clara
		_put(leg, LP.loft([[-0.42, 0.19, 0.12], [-0.12, 0.25, 0.17], [0.08, 0.2, 0.14]], 0.07), Vector3(sx * 0.04, 0, -0.1), NAVY)
		_put(leg, LP.loft([[-0.3, 0.05, 0.13], [-0.08, 0.06, 0.18], [0.1, 0.045, 0.13]], 0.03), Vector3(sx * 0.25, 0, -0.03), TEAL, Vector3(0, 0, sx * 0.06))
		_put(leg, LP.block(Vector3(0.26, 0.09, 0.05), 0.02), Vector3(sx * 0.05, -0.04, -0.27), PALE, Vector3(0.12, 0, 0))
		_put(leg, LP.block(Vector3(0.05, 0.13, 0.03), 0.01), Vector3(sx * 0.16, -0.24, -0.245), YELLOW, Vector3(0, 0, 0.7))
		_put(leg, LP.block(Vector3(0.36, 0.1, 0.36), 0.08), Vector3(0, -0.43, 0), SUIT)
		var shin := _pivot(Vector3(0, -0.48, 0), leg)
		_put(shin, LP.loft([[-0.42, 0.13, 0.14], [-0.12, 0.17, 0.18], [0.03, 0.14, 0.15]], 0.05), Vector3.ZERO, SUIT)
		# rodillera en cuña y espinillera
		_put(shin, LP.loft([[-0.1, 0.13, 0.05], [0.03, 0.17, 0.08], [0.14, 0.1, 0.04]], 0.04), Vector3(0, 0, -0.18), PALE)
		_put(shin, LP.loft([[-0.42, 0.13, 0.07], [-0.18, 0.18, 0.09], [-0.08, 0.15, 0.06]], 0.04), Vector3(0, 0, -0.14), NAVY)
		_put(shin, LP.block(Vector3(0.05, 0.2, 0.04), 0.012), Vector3(sx * 0.08, -0.25, -0.235), TEAL)
		_put(shin, LP.block(Vector3(0.4, 0.07, 0.4), 0.08), Vector3(0, -0.32, 0.01), NAVY_D)
		_put(shin, LP.loft([[-0.38, 0.15, 0.06], [-0.1, 0.17, 0.07]], 0.04), Vector3(0, 0, 0.14), NAVY_D)
		var foot := _pivot(Vector3(0, -0.44, 0), shin)
		_put(foot, LP.loft([[-0.1, 0.19, 0.29, 0, -0.07], [-0.02, 0.19, 0.28, 0, -0.06], [0.1, 0.14, 0.17, 0, 0.0]], 0.07), Vector3.ZERO, NAVY)
		_put(foot, LP.block(Vector3(0.42, 0.05, 0.6), 0.08), Vector3(0, -0.085, -0.07), SUIT)
		_put(foot, LP.block(Vector3(0.3, 0.1, 0.13), 0.04, 0.8), Vector3(0, 0.0, -0.31), STEEL, Vector3(0.25, 0, 0))
		_legs.append(leg)
		_shins.append(shin)
		_feet.append(foot)


func _build_torso() -> void:
	var LP := LowPoly
	torso = _pivot(Vector3(0, HIP, 0))
	# cadera, faldón blindado y vientre con bandas
	_put(torso, LP.loft([[-0.14, 0.27, 0.2], [0.04, 0.36, 0.25]], 0.1), Vector3.ZERO, NAVY_D)
	_put(torso, LP.loft([[-0.32, 0.08, 0.04], [-0.12, 0.17, 0.06], [0.06, 0.2, 0.06]], 0.04), Vector3(0, 0, -0.27), NAVY, Vector3(0.1, 0, 0))
	for k in 4:
		_put(torso, LP.loft([[0.0, 0.36 + k * 0.03, 0.25 + k * 0.012], [0.1, 0.38 + k * 0.03, 0.26 + k * 0.012]], 0.1), Vector3(0, 0.05 + k * 0.11, 0), SUIT if k % 2 == 0 else NAVY_D)
	_put(torso, LP.loft([[0.0, 0.2, 0.06], [0.2, 0.25, 0.08], [0.46, 0.24, 0.09]], 0.05), Vector3(0, 0.02, -0.27), NAVY)
	# pecho: bloque ancho que se abre hacia los hombros
	_put(torso, LP.loft([[0.42, 0.4, 0.28], [0.62, 0.54, 0.36], [0.86, 0.6, 0.36], [1.02, 0.42, 0.28]], 0.14), Vector3.ZERO, NAVY)
	_put(_plate(torso), LP.loft([[0.5, 0.26, 0.05], [0.66, 0.36, 0.08], [0.86, 0.33, 0.07]], 0.05), Vector3(0, 0, -0.36), TEAL)
	_cables(torso, Vector3(0, 0.68, -0.365), 0.0)
	_put(torso, LP.block(Vector3(0.52, 0.07, 0.1), 0.03, 0.9), Vector3(0, 0.89, -0.36), NAVY)
	for sx: float in [1.0, -1.0]:
		_put(torso, LP.block(Vector3(0.07, 0.5, 0.06), 0.015), Vector3(sx * 0.29, 0.68, -0.43), SUIT, Vector3(0.05, 0, sx * -0.12))
		_put(torso, LP.block(Vector3(0.09, 0.07, 0.05), 0.015), Vector3(sx * 0.31, 0.84, -0.46), RUST)
		_put(torso, LP.block(Vector3(0.16, 0.18, 0.3), 0.05), Vector3(sx * 0.44, 0.44, -0.08), NAVY_D)
	# tres cartuchos amarillos en el vientre
	_put(torso, LP.block(Vector3(0.36, 0.06, 0.07), 0.02), Vector3(0, 0.3, -0.36), SUIT)
	for k in 3:
		var x := (k - 1) * 0.115
		_put(torso, Enemy.cylinder(0.05, 0.05, 0.2, 7), Vector3(x, 0.3, -0.4), YELLOW)
		for y: float in [0.205, 0.395]:
			_put(torso, Enemy.cylinder(0.054, 0.054, 0.035, 7), Vector3(x, y, -0.4), NAVY_D)
	# cuello acolchado: un arco grueso que rodea la cabeza por detrás y baja al pecho
	for k in 13:
		var a := lerpf(-2.2, 2.2, k / 12.0)
		var p := Vector3(sin(a) * 0.31, 1.07 + cos(a) * 0.22, 0.1 - (1.0 - cos(a)) * 0.17)
		var w := 0.082 if k % 3 == 0 else 0.09       # costuras del acolchado
		_put(torso, LP.loft([[-0.075, w, 0.15], [0.075, w, 0.15]], 0.055), p, PAD if k % 3 == 0 else PAD.lerp(PALE, 0.45), Vector3(0, 0, -a - PI / 2.0))
	_put(torso, LP.loft([[0.85, 0.3, 0.2], [1.1, 0.27, 0.18], [1.24, 0.18, 0.1]], 0.1), Vector3(0, 0, 0.12), SUIT)
	# espalda: mochila de munición (de aquí sale la cinta de la minigun) y salidas de aire
	_put(torso, LP.block(Vector3(0.7, 0.56, 0.24), 0.08, 0.85), Vector3(0.0, 0.66, 0.42), NAVY_D)
	_put(torso, LP.loft([[-0.2, 0.15, 0.15], [0.2, 0.15, 0.15]], 0.06), Vector3(0.24, 0.5, 0.52), NAVY)
	_put(torso, LP.block(Vector3(0.2, 0.05, 0.26), 0.02), Vector3(0.24, 0.72, 0.52), RUST)
	for k in 3:
		_put(torso, LP.block(Vector3(0.26, 0.035, 0.04), 0.01), Vector3(-0.16, 0.46 + k * 0.08, 0.55), SUIT)


func _build_head() -> void:
	var LP := LowPoly
	head = _pivot(Vector3(0, 1.08, -0.12), torso)
	_put(head, LP.loft([[-0.13, 0.12, 0.13], [0.02, 0.165, 0.18], [0.16, 0.16, 0.175], [0.25, 0.09, 0.11]], 0.06), Vector3(0, 0, 0.02), NAVY)
	_put(head, LP.block(Vector3(0.05, 0.09, 0.3), 0.02, 0.7), Vector3(0, 0.235, 0.02), PALE, Vector3(-0.05, 0, 0))
	_put(head, LP.block(Vector3(0.1, 0.05, 0.05), 0.015), Vector3(0.05, 0.19, -0.15), RUST, Vector3(-0.6, 0, 0.3))
	# máscara de calavera: frente, pómulos y mandíbula con dientes
	_put(head, LP.loft([[-0.02, 0.09, 0.03], [0.06, 0.135, 0.045], [0.17, 0.12, 0.035]], 0.03), Vector3(0, 0, -0.17), PALE)
	_put(head, LP.loft([[-0.15, 0.055, 0.03], [-0.07, 0.085, 0.04], [0.0, 0.09, 0.035]], 0.02), Vector3(0, 0, -0.165), PALE)
	_put(head, LP.block(Vector3(0.035, 0.05, 0.02), 0.008, 0.3), Vector3(0, -0.005, -0.212), SUIT)
	for k in 5:
		_put(head, LP.block(Vector3(0.008, 0.05, 0.012), 0.002), Vector3((k - 2) * 0.024, -0.085, -0.207), SUIT)
	for sx: float in [1.0, -1.0]:
		_put(head, LP.block(Vector3(0.088, 0.062, 0.03), 0.02), Vector3(sx * 0.062, 0.055, -0.208), SUIT, Vector3(0, 0, sx * 0.22))
		_put(head, LP.block(Vector3(0.05, 0.03, 0.02), 0.01), Vector3(sx * 0.06, 0.052, -0.224), Color.WHITE, Vector3(0, 0, sx * 0.22), eyes)
		_put(head, LP.block(Vector3(0.05, 0.17, 0.2), 0.02), Vector3(sx * 0.165, -0.02, -0.02), NAVY_D)


func _build_arms() -> void:
	var LP := LowPoly
	for sx: float in [1.0, -1.0]:
		var up := _pivot(Vector3.ZERO, torso)
		var fo := _pivot(Vector3.ZERO, torso)
		_put(up, LP.loft([[-UPPER, 0.13, 0.14], [-0.2, 0.17, 0.18], [0.08, 0.17, 0.18]], 0.06), Vector3.ZERO, SUIT)
		for k in 3:
			_put(up, LP.block(Vector3(0.36 - k * 0.02, 0.055, 0.37 - k * 0.02), 0.08), Vector3(0, -0.24 - k * 0.09, 0), NAVY_D)
		# hombrera grande: parte alta clara, faja azul verdosa y borde óxido
		var pad := up if sx > 0.0 else _plate(up)
		if sx < 0.0:
			_cables(up, Vector3(sx * 0.18, -0.04, 0), PI / 2.0)
		_put(pad, LP.loft([[-0.2, 0.09, 0.2], [0.0, 0.17, 0.27], [0.18, 0.15, 0.22], [0.27, 0.07, 0.12]], 0.09), Vector3(sx * 0.11, 0.02, 0), PALE, Vector3(0, 0, sx * 0.16))
		_put(pad, LP.loft([[-0.12, 0.05, 0.21], [0.1, 0.06, 0.24]], 0.03), Vector3(sx * 0.255, 0.02, 0), TEAL, Vector3(0, 0, sx * 0.16))
		_put(pad, LP.block(Vector3(0.22, 0.07, 0.46), 0.05), Vector3(sx * 0.15, -0.2, 0), RUST, Vector3(0, 0, sx * 0.16))
		_put(fo, LP.loft([[-FORE + 0.06, 0.13, 0.13], [-0.18, 0.18, 0.18], [0.04, 0.15, 0.15]], 0.06), Vector3.ZERO, SUIT)
		for k in 2:
			_put(fo, LP.block(Vector3(0.39, 0.06, 0.39), 0.08), Vector3(0, -0.12 - k * 0.17, 0), NAVY_D)
		var cover := _plate(fo) if sx > 0.0 else fo
		if sx > 0.0:
			_cables(fo, Vector3(sx * 0.17, -0.18, 0), PI / 2.0)
		_put(cover, LP.loft([[-0.4, 0.06, 0.13], [-0.16, 0.08, 0.2], [0.06, 0.06, 0.14]], 0.05), Vector3(sx * 0.15, 0, 0), PALE)
		_put(cover, LP.loft([[-0.42, 0.04, 0.15], [-0.28, 0.06, 0.18]], 0.03), Vector3(sx * 0.19, 0, 0), TEAL)
		_put(cover, LP.block(Vector3(0.04, 0.05, 0.1), 0.01), Vector3(sx * 0.235, -0.1, 0), YELLOW)
		_upper.append(up)
		_fore.append(fo)
		# Mano: palma arriba del puño y dedos cerrados. Eje del agarre a lo largo de Z.
		var h := _pivot(Vector3.ZERO, torso)
		_put(h, LP.block(Vector3(0.24, 0.13, 0.26), 0.05), Vector3(0, 0.07, 0), NAVY)
		_put(h, LP.block(Vector3(0.18, 0.05, 0.2), 0.03), Vector3(sx * 0.02, 0.145, 0), NAVY_D)
		for k in 4:
			var z := -0.1 + k * 0.066
			_put(h, LP.block(Vector3(0.07, 0.15, 0.058), 0.02), Vector3(sx * 0.105, -0.02, z), SUIT, Vector3(0, 0, sx * -0.15))
			_put(h, LP.block(Vector3(0.13, 0.055, 0.058), 0.02), Vector3(sx * 0.03, -0.085, z), SUIT)
			_put(h, LP.block(Vector3(0.05, 0.05, 0.06), 0.015), Vector3(sx * 0.13, 0.045, z), STEEL)
		_put(h, LP.block(Vector3(0.07, 0.13, 0.08), 0.025), Vector3(sx * -0.1, -0.02, -0.08), SUIT, Vector3(0, 0, sx * 0.25))
		if sx > 0.0:
			hand_r = h
		else:
			hand_l = h
			# proyector del escudo en el dorso de la mano
			_put(h, LP.block(Vector3(0.15, 0.13, 0.06), 0.03), Vector3(0, 0.06, -0.15), STEEL)
			_put(h, Enemy.cylinder(0.045, 0.055, 0.03, 8), Vector3(0, 0.06, -0.19), Color.WHITE, Vector3(-PI / 2.0, 0, 0), emitter)


func _build_gun() -> void:
	var LP := LowPoly
	var f := Vector3(-PI / 2.0, 0, 0)                 # el eje Y de la pieza pasa a -Z
	gun = _pivot(Vector3(0, -0.045, 0), hand_r)       # el origen es el asa, dentro del puño
	_put(gun, LP.loft([[-0.2, 0.035, 0.035], [0.2, 0.035, 0.035]], 0.02), Vector3.ZERO, STEEL, f)
	for z: float in [-0.19, 0.19]:
		_put(gun, LP.block(Vector3(0.09, 0.17, 0.07), 0.02), Vector3(0, -0.06, z), NAVY)
	# carcasa, anillo amarillo, cuerpo de los cañones
	_put(gun, LP.loft([[-0.42, 0.17, 0.17], [-0.3, 0.235, 0.235], [0.18, 0.25, 0.25], [0.28, 0.2, 0.2]], 0.1), Vector3(0, -0.36, 0), NAVY, f)
	_put(gun, LP.block(Vector3(0.56, 0.2, 0.34), 0.06), Vector3(0, -0.36, 0.02), NAVY_D)
	for sx: float in [1.0, -1.0]:
		_put(gun, LP.block(Vector3(0.05, 0.26, 0.4), 0.02, 0.8), Vector3(sx * 0.27, -0.34, -0.05), TEAL)
		_put(gun, LP.block(Vector3(0.03, 0.05, 0.12), 0.01), Vector3(sx * 0.3, -0.27, 0.06), YELLOW)
	_put(gun, LP.loft([[0.0, 0.21, 0.21], [0.06, 0.21, 0.21]], 0.1), Vector3(0, -0.36, -0.26), YELLOW, f)
	_put(gun, LP.block(Vector3(0.18, 0.18, 0.2), 0.04), Vector3(-0.16, -0.36, 0.36), NAVY_D)   # entrada de la cinta
	barrels = _pivot(Vector3(0, -0.36, -0.32), gun)
	_put(barrels, LP.loft([[0.0, 0.17, 0.17], [0.42, 0.165, 0.165]], 0.08), Vector3.ZERO, STEEL, f)
	for k in 3:
		_put(barrels, LP.block(Vector3(0.12, 0.04, 0.06), 0.015), Vector3(0, 0.175, -0.1 - k * 0.11), RUST)
	for k in 6:
		var a := TAU * k / 6.0
		var at := Vector3(cos(a) * 0.105, sin(a) * 0.105, -0.36)
		_put(barrels, Enemy.cylinder(0.042, 0.042, 0.6, 6), at + Vector3(0, 0, -0.3), STEEL, f)
		_put(barrels, Enemy.cylinder(0.032, 0.032, 0.02, 6), at + Vector3(0, 0, -0.605), Color.WHITE, f, hot)
	_put(barrels, LP.loft([[0.0, 0.18, 0.18], [0.09, 0.18, 0.18]], 0.08), Vector3(0, 0, -0.6), NAVY, f)
	_put(barrels, LP.loft([[0.0, 0.185, 0.185], [0.12, 0.17, 0.17]], 0.08), Vector3(0, 0, -0.8), NAVY_D, f)
	muzzle = _pivot(Vector3(0, -0.36, -1.32), gun)


func _build_rack() -> void:
	var LP := LowPoly
	rack = _pivot(_rack_rest, torso)
	# caja cuadrada: fondo y cuatro paredes, abierta por delante
	var s := 0.27
	_put(rack, LP.block(Vector3(s * 2.0, s * 2.0, 0.3), 0.04), Vector3(0, 0, 0.12), NAVY_D)
	for sx: float in [1.0, -1.0]:
		_put(rack, LP.block(Vector3(0.06, s * 2.0 + 0.05, 0.6), 0.015), Vector3(sx * s, 0, 0), NAVY)
		_put(rack, LP.block(Vector3(s * 2.0 + 0.05, 0.06, 0.6), 0.015), Vector3(0, sx * s, 0), NAVY)
		_put(rack, LP.block(Vector3(0.03, 0.3, 0.3), 0.01), Vector3(sx * (s + 0.035), 0, 0.02), TEAL)
	_put(rack, LP.block(Vector3(0.5, 0.5, 0.03), 0.02), Vector3(0, 0, -0.12), SUIT)
	_lid = _pivot(Vector3(0, s + 0.03, -0.29), rack)
	_put(_lid, LP.block(Vector3(s * 2.0 + 0.07, 0.035, 0.2), 0.015), Vector3(0, 0, -0.07), NAVY)
	_put(_lid, LP.block(Vector3(0.2, 0.02, 0.06), 0.01), Vector3(0, 0.022, -0.1), RUST)
	for at in MISSILE_AT:
		_put(rack, Enemy.cylinder(0.082, 0.082, 0.14, 8), Vector3(at.x, at.y, -0.17), STEEL, Vector3(-PI / 2.0, 0, 0))
		_put(rack, Enemy.cylinder(0.068, 0.068, 0.02, 8), Vector3(at.x, at.y, -0.238), Color(0.01, 0.01, 0.012), Vector3(-PI / 2.0, 0, 0))
		var m := _pivot(Vector3(at.x, at.y, -0.2), rack)
		build_missile(m)
		missiles.append(m)
	# brazo que la une a la espalda
	_put(torso, LP.block(Vector3(0.2, 0.62, 0.16), 0.04), Vector3(-0.46, 0.92, 0.42), STEEL)


## Un misil que mira a -Z (el del lanzador; el que vuela usa las mismas medidas).
func build_missile(m: Node3D) -> void:
	var f := Vector3(-PI / 2.0, 0, 0)
	_put(m, Enemy.cylinder(0.055, 0.055, 0.2, 7), Vector3(0, 0, 0.02), PALE, f)
	_put(m, Enemy.cylinder(0.0, 0.058, 0.12, 7), Vector3(0, 0, -0.14), Color(0.75, 0.09, 0.05), f)
	_put(m, Enemy.cylinder(0.06, 0.06, 0.03, 7), Vector3(0, 0, -0.06), Color(0.75, 0.09, 0.05), f)


## Cinta de munición de la mochila a la minigun: eslabones iguales, una sola llamada de dibujo.
func _build_belt() -> void:
	_belt = MultiMesh.new()
	_belt.transform_format = MultiMesh.TRANSFORM_3D
	_belt.mesh = LowPoly.block(Vector3(0.13, 0.05, 0.085), 0.015)
	_belt.instance_count = BELT_LINKS
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _belt
	var m := StandardMaterial3D.new()
	m.albedo_color = STEEL
	m.metallic = 0.3
	m.roughness = 0.6
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3, 3, 3))
	torso.add_child(mi)


func _build_shield() -> void:
	# Panel curvo de 1,15 × 1,5 (unos 2,4 × 3,2 m con la escala del jefe).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 8
	var pt := func(i: int, j: int) -> void:
		var u := float(i) / nx
		var x := (u - 0.5) * 2.0
		st.set_uv(Vector2(u, 1.0 - j))
		st.add_vertex(Vector3(x * 0.575, (j - 0.5) * 1.5, x * x * 0.2))
	for i in nx:
		for q: Vector2i in [Vector2i(i, 0), Vector2i(i, 1), Vector2i(i + 1, 1), Vector2i(i, 0), Vector2i(i + 1, 1), Vector2i(i + 1, 0)]:
			pt.call(q.x, q.y)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.2, 0.8, 1.0);
uniform float power = 1.0;
uniform float open = 1.0;
uniform vec2 hit_uv = vec2(0.5);
uniform float hit_t = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.15, 1.5);
	// contorno de seis lados (esquinas cortadas)
	float edge = min(min(0.56 - abs(p.x), 0.74 - abs(p.y)), (1.02 - abs(p.x) - abs(p.y)) * 0.707);
	float vis = step(0.0, edge) * step(abs(p.y), 0.76 * open);
	// panal
	vec2 q = p * 9.0;
	vec2 s = vec2(1.0, 1.732);
	vec2 a = mod(q, s) - s * 0.5;
	vec2 b = mod(q + s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	g = abs(g);
	float hexd = 0.5 - max(g.x, dot(g, vec2(0.5, 0.866)));
	float cells = smoothstep(0.07, 0.0, hexd);
	float rim = smoothstep(0.05, 0.0, edge);
	float scan = 0.5 + 0.5 * sin(p.y * 60.0 - TIME * 7.0);
	// onda del impacto
	float d = length((UV - hit_uv) * vec2(1.15, 1.5));
	float ring = smoothstep(0.12, 0.0, abs(d - hit_t * 0.9)) * (1.0 - hit_t);
	float core = smoothstep(0.3, 0.0, d) * (1.0 - hit_t);
	float k = 0.1 + cells * 0.22 + rim * 0.85 + scan * 0.04 + ring * 1.2 + core * 0.9;
	ALBEDO = mix(tint, vec3(1.0), clamp(ring * 0.5 + core * 0.7, 0.0, 1.0)) * k * power * vis;
}
"""
	_shield_mat = ShaderMaterial.new()
	_shield_mat.shader = sh
	shield = MeshInstance3D.new()
	shield.mesh = st.commit()
	shield.material_override = _shield_mat
	shield.position = Vector3(0.18, 0.0, -0.42)
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.visible = false
	hand_l.add_child(shield)


# ------------------------------------------------------------------ lo que usa el jefe

func set_shield(on: bool) -> void:
	shield_on = on


## Onda en el punto del impacto (coordenadas del mundo).
func shield_hit(at: Vector3) -> void:
	var p := shield.to_local(at)
	_shield_mat.set_shader_parameter("hit_uv", Vector2(clampf(p.x / 1.15 + 0.5, 0.0, 1.0), clampf(0.5 - p.y / 1.5, 0.0, 1.0)))
	_hit_t = 0.0


## Saca el siguiente misil: lo oculta en su hueco y devuelve desde dónde sale (o null si no quedan).
func launch() -> Variant:
	if missiles_left <= 0:
		return null
	var m := missiles[5 - missiles_left]
	missiles_left -= 1
	_load_k = 0.0
	m.position.z = -0.2
	m.visible = false
	return m.global_transform


func reload() -> void:
	missiles_left = 5
	_load_k = 0.0
	for m in missiles:
		m.visible = true
		m.position.z = -0.2


## Repone un misil (el último que salió): sube desde el fondo de su hueco y el lanzador da un golpe.
func reload_one() -> void:
	if missiles_left < 5:
		missiles_left += 1
		missiles[5 - missiles_left].visible = true
		_load_k = 1.0


## Salta una placa de blindaje y deja los cables al aire. Devuelve dónde estaba.
func break_plate(i: int, push: Vector3) -> Vector3:
	var n := plates[i]
	var hole := cables[i]
	hole.visible = true
	if n.top_level:
		return hole.global_position
	var xf := n.global_transform
	n.top_level = true
	n.global_transform = xf
	_loose.append([n, push, Vector3(3.0, 2.0, 4.0), 2.5])
	return hole.global_position


func _update_loose(delta: float) -> void:
	for l: Array in _loose.duplicate():
		var n: Node3D = l[0]
		l[1] = (l[1] as Vector3) - Vector3(0, 20.0, 0) * delta
		l[3] = float(l[3]) - delta
		n.global_position += (l[1] as Vector3) * delta
		n.global_basis = Basis.from_euler((l[2] as Vector3) * delta) * n.global_basis
		if float(l[3]) <= 0.0:
			n.visible = false
			_loose.erase(l)


## Calor de la boca de la minigun, de 0 a 1.
func set_heat(k: float) -> void:
	_enemy.set_glow(hot, Color(0.03, 0.025, 0.02).lerp(HOT_GLOW * 3.5, k))


# ------------------------------------------------------------------ poses

func update(delta: float, snap := false) -> void:
	var f := 1.0 if snap else 1.0 - exp(-delta * ease_rate)
	var goal: Dictionary = POSES[pose]
	for k: String in goal:
		_cur[k] = lerp(_cur[k], goal[k], f)
	var sw := sin(stride) * walk
	var lift := absf(cos(stride)) * walk
	# Piernas: flexión para que los pies sigan en el suelo aunque baje el cuerpo.
	var sink: float = _cur["sink"] + 0.03 * lift
	var bend := acos(clampf(1.0 - sink / 0.96, 0.1, 1.0))
	position.y = -sink
	for i in 2:
		var s := sw if i == 0 else -sw
		var up := stomp if i == 0 else 0.0
		_legs[i].rotation = Vector3(bend + s * 0.42 + up * 1.1, 0, (1.0 if i == 0 else -1.0) * (0.07 + sink * 0.35))
		_shins[i].rotation.x = -bend * 2.0 - maxf(-s, 0.0) * 0.5 - up * 1.0
		_feet[i].rotation.x = bend - s * 0.42 + maxf(-s, 0.0) * 0.5 - up * 0.1
		_feet[i].rotation.z = -_legs[i].rotation.z
		if fly > 0.0:
			# Colgando: una pierna algo adelantada, las rodillas dobladas y la punta del pie hacia abajo.
			_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 0.4 if i == 0 else 0.08, fly)
			_shins[i].rotation.x = lerpf(_shins[i].rotation.x, -0.75 if i == 0 else -0.55, fly)
			_feet[i].rotation.x = lerpf(_feet[i].rotation.x, -0.3, fly)
	rotation.x = -pitch
	if seat_down > 0.0 or seat_back > 0.0:
		_sit(sink)
	else:
		position.z = 0.0
		if pitch != 0.0:
			# gira alrededor de la cadera, no de los pies
			position += Vector3(0, HIP, 0) - Vector3(0, HIP, 0).rotated(Vector3.RIGHT, -pitch)
	jerk = move_toward(jerk, 0.0, delta * 4.0)
	var level: float = _cur["lean"] + tilt - jerk * 0.16
	torso.rotation = Vector3(-level, sw * 0.07 + twist, sw * 0.035)
	head.rotation = Vector3(level * 0.7 + jerk * 0.25 + look.x, look.y, 0)
	# Manos y armas. El arma y el escudo compensan la inclinación del torso.
	recoil = move_toward(recoil, 0.0, delta * 0.6)
	var g: Vector2 = _cur["gun"]
	hand_r.position = _cur["hr"] + Vector3(0, sw * 0.02 + tilt * 0.4, recoil - sw * 0.05)      # (al echarse hacia delante, el arma no baja al suelo)
	hand_r.rotation = Vector3(level + g.x + aim.x, g.y + aim.y, 0)
	hand_l.position = _cur["hl"] + Vector3(0, 0, sw * 0.08)
	hand_l.rotation = Vector3(level, 0, 0)
	_reach(0, 1.0, hand_r)
	_reach(1, -1.0, hand_l)
	barrels.rotation.z += spin * TAU * delta
	var r: float = _cur["rack"]
	rack.position = _rack_rest + Vector3(0, 0.12, -0.04) * r
	if _load_k > 0.0:
		_load_k = maxf(_load_k - delta * 2.2, 0.0)
		missiles[5 - missiles_left if missiles_left > 0 else 0].position.z = -0.2 + 0.26 * _load_k
	var bump := sin(_load_k * PI)
	rack.position.y -= 0.05 * bump
	rack.rotation.x = level * 0.6 + 0.35 * r - 0.1 * bump
	_lid.rotation.x = maxf(1.9 * r, 0.9 * bump)
	_update_belt()
	gear.update(delta)
	if not _loose.is_empty():
		_update_loose(delta)
	# Escudo: se despliega desde el centro.
	_shield_k = float(shield_on) if snap else move_toward(_shield_k, 1.0 if shield_on else 0.0, delta * 5.0)
	_hit_t = minf(_hit_t + delta * 2.2, 1.0)
	shield.visible = _shield_k > 0.01
	if shield.visible:
		_shield_mat.set_shader_parameter("open", _shield_k)
		_shield_mat.set_shader_parameter("power", shield_power)
		_shield_mat.set_shader_parameter("hit_t", _hit_t)
	emitter.albedo_color = HOLO * lerpf(0.12, 1.0, power)
	_enemy.set_glow(emitter, HOLO * (0.5 + 2.5 * _shield_k) * power)


## Sentado en el trono y apagado (los ojos aparte).
func sit_down() -> void:
	pose = "sentado"
	seat_down = 1.0
	seat_back = 1.0
	power = 0.0
	look = Vector2(-0.4, 0.0)
	update(0.0, true)


## Sentado o levantándose: la cadera baja y se va hacia atrás, y los pies no se mueven del sitio.
func _sit(sink: float) -> void:
	const THIGH := 0.48
	const SHIN := 0.44
	var down := sink + THIGH * seat_down
	var back := THIGH * seat_back
	position = Vector3(0, -down, back)
	var h := THIGH + SHIN - down
	var d := clampf(Vector2(back, h).length(), 0.1, (THIGH + SHIN) * 0.9999)
	var knee := PI - acos(clampf((THIGH * THIGH + SHIN * SHIN - d * d) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var hip := atan2(back, h) + acos(clampf((THIGH * THIGH + d * d - SHIN * SHIN) / (2.0 * THIGH * d), -1.0, 1.0))
	for i in 2:
		_legs[i].rotation = Vector3(hip, 0, (1.0 if i == 0 else -1.0) * (0.07 + sink * 0.35))
		_shins[i].rotation.x = -knee
		_feet[i].rotation.x = knee - hip
		_feet[i].rotation.z = -_legs[i].rotation.z


## Coloca brazo y antebrazo para que la muñeca llegue a la mano (codo hacia atrás y fuera).
func _reach(i: int, side: float, hand: Node3D) -> void:
	var a := Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z)
	var b := hand.position + hand.basis.y * 0.12
	var d := b - a
	var l := minf(d.length(), (UPPER + FORE) * 0.995)
	var n := d.normalized()
	var h := sqrt(maxf(UPPER * UPPER - l * l * 0.25, 0.0))
	var out := Vector3(side * 0.7, -0.2, 0.75)
	out = (out - n * out.dot(n)).normalized()
	var elbow := a + n * l * 0.5 + out * h
	_upper[i].transform = Transform3D(_along(elbow - a), a)
	_fore[i].transform = Transform3D(_along(b - elbow), elbow)


static func _along(d: Vector3) -> Basis:
	var y := -d.normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	return Basis(x, y, x.cross(y))


func _update_belt() -> void:
	var a := Vector3(0.24, 0.32, 0.52)
	var b := hand_r.transform * (gun.position + Vector3(-0.16, -0.36, 0.46))
	var c := (a + b) * 0.5 + Vector3(0.05, -0.42, 0.42)
	var prev := a
	for k in BELT_LINKS:
		var t := (k + 0.5) / BELT_LINKS
		var p := a.lerp(c, t).lerp(c.lerp(b, t), t)
		var dir := (p - prev).normalized() if k > 0 else (c - a).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		_belt.set_instance_transform(k, Transform3D(Basis.looking_at(dir, up), p))
		prev = p
