class_name RoninModel
extends Node3D
## Modelo del Ronin carmesí (jefe final de Japón) y sus poses, según la referencia: sombrero de
## paja ancho, calavera de metal con un solo ojo rojo medio oculta, túnica blanca de mangas anchas
## con llamas negras y sangre en el bajo, espada roja larga al hombro y dos espadas envainadas.
##
## Todo lo que no brilla usa una sola textura (tools/gen_ronin.py), así que cada parte del cuerpo es
## una única malla. Las mallas se calculan una vez y las comparten él y sus espectros.
##
## Los brazos se colocan solos: cada pose dice dónde está la mano y hacia dónde apunta la hoja, y
## codo y hombro se calculan para llegar. x = su derecha, -z = hacia delante.

const HIP := 1.0
const SHOULDER := Vector3(0.21, 0.45, 0.0)
const UPPER := 0.29
const FORE := 0.28
const BLADE := 1.38
const HAT_TILT := -0.17        # calado hacia delante: tapa media cara

## Poses. h/l: mano derecha e izquierda desde la cintura ("l" ausente = agarra también la espada).
## b: hacia dónde apunta la hoja. tw: giro del torso. ln: inclinación. cr: cuánto se agacha.
## hd: cabeza (arriba/abajo, lados). st: piernas abiertas (una delante y otra detrás).
const POSES := {
	"calma": {"h": Vector3(0.33, 0.27, -0.27), "b": Vector3(-0.5, 0.36, 0.8), "l": Vector3(-0.33, -0.08, -0.02), "tw": 0.0, "ln": 0.0, "cr": 0.0, "hd": Vector2(-0.1, 0.0), "st": 0.06},
	"baja": {"h": Vector3(0.38, -0.04, -0.12), "b": Vector3(0.3, -0.42, -0.85), "l": Vector3(-0.33, -0.06, -0.04), "tw": -0.12, "ln": 0.05, "cr": 0.02, "hd": Vector2(-0.12, 0.1), "st": 0.12},
	"iai": {"h": Vector3(-0.16, 0.06, -0.3), "b": Vector3(-0.5, -0.16, 0.85), "l": Vector3(-0.33, 0.04, -0.14), "tw": 0.55, "ln": 0.32, "cr": 0.3, "hd": Vector2(0.1, -0.45), "st": 0.34},
	"iai_fin": {"h": Vector3(0.62, 0.3, -0.2), "b": Vector3(0.86, 0.1, -0.5), "l": Vector3(-0.34, 0.0, 0.1), "tw": -0.5, "ln": 0.26, "cr": 0.26, "hd": Vector2(-0.05, 0.3), "st": 0.4},
	"carga_h": {"h": Vector3(0.4, 0.42, 0.06), "b": Vector3(0.45, 0.25, 0.86), "l": Vector3(-0.1, 0.36, -0.46), "tw": -0.6, "ln": 0.02, "cr": 0.12, "hd": Vector2(0.0, 0.5), "st": 0.22},
	"corte_h": {"h": Vector3(-0.22, 0.28, -0.42), "b": Vector3(-0.93, 0.02, -0.36), "l": Vector3(-0.42, 0.1, 0.14), "tw": 0.6, "ln": 0.14, "cr": 0.16, "hd": Vector2(0.0, -0.45), "st": 0.3},
	"carga_d": {"h": Vector3(0.36, 0.74, -0.02), "b": Vector3(0.42, 0.76, 0.5), "l": Vector3(-0.16, 0.3, -0.44), "tw": -0.45, "ln": -0.06, "cr": 0.05, "hd": Vector2(0.0, 0.4), "st": 0.2},
	"corte_d": {"h": Vector3(-0.08, 0.06, -0.38), "b": Vector3(-0.62, -0.46, -0.63), "l": Vector3(-0.42, 0.08, 0.14), "tw": 0.5, "ln": 0.22, "cr": 0.2, "hd": Vector2(0.0, -0.35), "st": 0.32},
	"carga_v": {"h": Vector3(0.06, 0.88, -0.14), "b": Vector3(0.0, 0.7, 0.72), "tw": 0.0, "ln": -0.1, "cr": 0.02, "hd": Vector2(-0.1, 0.0), "st": 0.16},
	"corte_v": {"h": Vector3(0.05, 0.06, -0.46), "b": Vector3(0.0, -0.3, -0.95), "tw": 0.0, "ln": 0.32, "cr": 0.26, "hd": Vector2(0.15, 0.0), "st": 0.36},
	"clavada": {"h": Vector3(0.05, 0.24, -0.42), "b": Vector3(0.0, -1.0, -0.1), "tw": 0.0, "ln": 0.24, "cr": 0.34, "hd": Vector2(0.2, 0.0), "st": 0.26},
	"senalar": {"h": Vector3(0.24, 0.42, -0.48), "b": Vector3(-0.04, 0.02, -1.0), "l": Vector3(-0.33, -0.04, 0.04), "tw": -0.1, "ln": 0.0, "cr": 0.0, "hd": Vector2(-0.12, 0.1), "st": 0.14},
	"juicio": {"h": Vector3(0.07, 0.86, -0.16), "b": Vector3(0.0, 1.0, 0.06), "tw": 0.0, "ln": -0.12, "cr": 0.0, "hd": Vector2(-0.35, 0.0), "st": 0.2},
	"vuelo": {"h": Vector3(0.42, 0.06, 0.2), "b": Vector3(0.12, -0.08, 0.99), "l": Vector3(-0.34, 0.0, 0.2), "tw": -0.2, "ln": 0.6, "cr": 0.2, "hd": Vector2(-0.35, 0.1), "st": 0.5},
	"vendido": {"h": Vector3(0.24, 0.02, -0.34), "b": Vector3(0.06, -0.93, -0.36), "l": Vector3(-0.2, -0.2, -0.28), "tw": -0.1, "ln": 0.42, "cr": 0.46, "hd": Vector2(0.42, 0.0), "st": 0.36},
	"sangre": {"h": Vector3(0.36, -0.02, -0.16), "b": Vector3(0.5, -0.5, -0.7), "l": Vector3(-0.2, 0.62, -0.34), "tw": 0.12, "ln": -0.05, "cr": 0.0, "hd": Vector2(-0.3, -0.1), "st": 0.18},
	"rodillas": {"h": Vector3(0.2, 0.0, -0.34), "b": Vector3(0.0, -1.0, -0.12), "l": Vector3(-0.12, -0.12, -0.34), "tw": 0.0, "ln": 0.3, "cr": 0.62, "hd": Vector2(0.5, 0.0), "st": 0.2},
}

# celdas del atlas (x, y, ancho, alto en 0..1)
const UV_SKIRT := Rect2(0, 0, 1, 0.5)
const UV_SLEEVE := Rect2(0, 0.5, 0.5, 0.25)
const UV_COAT := Rect2(0.5, 0.5, 0.5, 0.25)
const UV_HAT := Rect2(0, 0.75, 0.5, 0.25)
enum Sw { BLACK, IRON, STEEL, LIGHT, BONE, WINE, GLOVE, SHEATH, WHITE, SHADE, WRAP, TABI, LACQUER, BLUE, OBI, RED }

static var _meshes: Dictionary = {}       # parte -> malla con textura
static var _parts_built := false
static var _ghost_cloth: StandardMaterial3D
static var _ghost_blade: StandardMaterial3D

var ghost := false
var pose := "calma"
var rate := 9.0                   # rapidez con que pasa de una pose a otra
var stride := 0.0                 # ángulo del paso
var walk := 0.0                   # 0..1, cuánto camina
var time := 0.0
var flinch := 0.0                 # sacudida al recibir daño
var look := Vector2.ZERO          # gira la cabeza hacia ti
var hat: Node3D
var head: Node3D
var torso: Node3D
var hips: Node3D
var sword: Node3D
var tip: Node3D
var eye_mat: StandardMaterial3D
var blade_mat: StandardMaterial3D
var cloth_mat: StandardMaterial3D

var _upper: Array[Node3D] = []
var _fore: Array[Node3D] = []
var _sleeve: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _skirt: Array[Node3D] = []
var _cords: Array[Node3D] = []
var _h := Vector3.ZERO
var _l := Vector3.ZERO
var _q := Quaternion.IDENTITY
var _v := {"tw": 0.0, "ln": 0.0, "cr": 0.0, "st": 0.0}
var _hd := Vector2.ZERO


func _init(as_ghost := false, enemy: Enemy = null) -> void:
	ghost = as_ghost
	_build_meshes()
	_make_materials(enemy)
	_assemble()
	update(0.0, true)


# ------------------------------------------------------------------ mallas

static func _cell(i: int) -> Vector2:
	return Vector2(0.5 + (i % 8 + 0.5) * 0.0625, 0.75 + (i / 8 + 0.5) * 0.0625)


## Anota una pieza de LowPoly de un color liso.
static func _put(out: Dictionary, mesh: ArrayMesh, xf: Transform3D, sw: int) -> void:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var c := _cell(sw)
	var count := idx.size() if idx.size() > 0 else v.size()
	for i in count:
		var k := idx[i] if idx.size() > 0 else i
		out["v"].append(xf * v[k])
		out["n"].append((xf.basis * n[k]).normalized())
		out["u"].append(c)


static func _tri(out: Dictionary, p: Array[Vector3], uv: Array[Vector2], outward: Vector3) -> void:
	var n := (p[2] - p[0]).cross(p[1] - p[0])
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	var order := [0, 1, 2]
	if n.dot(outward) < 0.0:
		n = -n
		order = [0, 2, 1]
	for i: int in order:
		out["v"].append(p[i])
		out["n"].append(n)
		out["u"].append(uv[i])


## Tela o casco curvo: anillos [y, radio x, radio z, desplaz. x, desplaz. z] de arriba abajo entre los
## ángulos a0 y a1 (0 = delante). folds: pliegues, más marcados cuanto más abajo.
static func _shell(out: Dictionary, rings: Array, a0: float, a1: float, seg: int, cell: Rect2, u0: float, u1: float, xf := Transform3D.IDENTITY, folds := 0.0) -> void:
	var rows: Array = []
	for r: Array in rings:
		var row: Array[Vector3] = []
		var down := float(rings.find(r)) / (rings.size() - 1)
		for k in seg + 1:
			var a := lerpf(a0, a1, float(k) / seg)
			var f := 1.0 + folds * down * (1.0 if k % 2 == 0 else -1.0)
			row.append(xf * Vector3(sin(a) * r[1] * f + float(r[3]), r[0], -cos(a) * r[2] * f + float(r[4])))
		rows.append(row)
	for i in rows.size() - 1:
		var v0 := float(i) / (rows.size() - 1)
		var v1 := float(i + 1) / (rows.size() - 1)
		var mid := xf * Vector3(rings[i][3], (float(rings[i][0]) + float(rings[i + 1][0])) * 0.5, rings[i][4])
		for k in seg:
			var ua := lerpf(u0, u1, float(k) / seg)
			var ub := lerpf(u0, u1, float(k + 1) / seg)
			var p: Array[Vector3] = [rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]
			var t: Array[Vector2] = []
			for q: Vector2 in [Vector2(ua, v0), Vector2(ub, v0), Vector2(ub, v1), Vector2(ua, v1)]:
				t.append(cell.position + Vector2(clampf(q.x, 0.004, 0.996), clampf(q.y, 0.006, 0.994)) * cell.size)
			var outward := (p[0] + p[1] + p[2] + p[3]) * 0.25 - mid
			_tri(out, [p[0], p[1], p[2]], [t[0], t[1], t[2]], outward)
			_tri(out, [p[0], p[2], p[3]], [t[0], t[2], t[3]], outward)


static func _new() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array()}


static func _done(name: String, out: Dictionary) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = out["v"]
	arr[Mesh.ARRAY_NORMAL] = out["n"]
	arr[Mesh.ARRAY_TEX_UV] = out["u"]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[name] = m


static func _at(p: Vector3, r := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(r), p)


static func _build_meshes() -> void:
	if _parts_built:
		return
	_parts_built = true
	var LP := LowPoly
	var o := _new()
	# Falda: dos medias campanas que se solapan delante y detrás y se abren al andar.
	for s: float in [1.0, -1.0]:
		o = _new()
		var rings := [[0.06, 0.15, 0.125, 0.0, 0.0], [-0.2, 0.22, 0.19, s * 0.015, 0.0], [-0.5, 0.31, 0.27, s * 0.03, 0.01], [-0.74, 0.375, 0.335, s * 0.045, 0.015], [-0.9, 0.42, 0.385, s * 0.055, 0.02]]
		var a0 := -0.12 if s > 0.0 else -PI - 0.12
		_shell(o, rings, a0, a0 + PI + 0.24, 11, UV_SKIRT, 0.5 - a0 / TAU, 0.5 - (a0 + PI + 0.24) / TAU, Transform3D.IDENTITY, 0.035)
		_done("skirt_r" if s > 0.0 else "skirt_l", o)

	# Torso: kimono cruzado, chaqueta blanca abierta, faja oscura con lazo, cuello alto y cordones.
	o = _new()
	_put(o, LP.loft([[-0.02, 0.145, 0.115], [0.2, 0.16, 0.12], [0.42, 0.185, 0.125], [0.5, 0.1, 0.085]], 0.05), _at(Vector3.ZERO), Sw.SHADE)
	_shell(o, [[0.54, 0.1, 0.09, 0, 0.01], [0.46, 0.235, 0.135, 0, 0.01], [0.24, 0.225, 0.165, 0, 0.0], [0.06, 0.235, 0.185, 0, 0.0], [-0.03, 0.25, 0.2, 0, 0.0]], 0.42, TAU - 0.42, 13, UV_COAT, 0.95, 0.05)
	_put(o, LP.loft([[-0.07, 0.172, 0.142], [0.13, 0.168, 0.138]], 0.06), _at(Vector3(0, 0, 0)), Sw.OBI)
	_put(o, LP.loft([[-0.012, 0.178, 0.148], [0.012, 0.178, 0.148]], 0.06), _at(Vector3(0, 0.03, 0)), Sw.LIGHT)
	for s: float in [-1.0, 1.0]:
		# solapas del kimono en V
		_put(o, LP.block(Vector3(0.055, 0.42, 0.016), 0.006), _at(Vector3(s * 0.062, 0.3, -0.135), Vector3(0, 0, s * -0.27)), Sw.WHITE)
		_put(o, LP.block(Vector3(0.018, 0.4, 0.018), 0.004), _at(Vector3(s * 0.03, 0.3, -0.137), Vector3(0, 0, s * -0.27)), Sw.IRON)
		# lazo de la faja
		_put(o, LP.loft([[0.0, 0.012, 0.012], [0.07, 0.034, 0.012], [0.11, 0.02, 0.01]], 0.006), _at(Vector3(0, 0.035, -0.155), Vector3(0, 0, s * 1.35)), Sw.WHITE)
		_put(o, LP.loft([[-0.17, 0.02, 0.006], [0.0, 0.012, 0.01]], 0.004), _at(Vector3(s * 0.01, 0.02, -0.158), Vector3(-0.12, 0, s * 0.35)), Sw.WHITE)
		# cuello alto que tapa la mandíbula, forrado de rojo
		_put(o, LP.loft([[0.0, 0.07, 0.014], [0.15, 0.085, 0.012, s * 0.03, -0.01]], 0.01), _at(Vector3(s * 0.105, 0.47, -0.045), Vector3(0.1, s * 0.95, 0)), Sw.WHITE)
		_put(o, LP.loft([[0.01, 0.055, 0.008], [0.135, 0.07, 0.008, s * 0.028, -0.01]], 0.006), _at(Vector3(s * 0.092, 0.475, -0.035), Vector3(0.1, s * 0.95, 0)), Sw.WINE)
		_put(o, LP.loft([[0.0, 0.07, 0.014], [0.16, 0.08, 0.012]], 0.01), _at(Vector3(s * 0.07, 0.47, 0.095), Vector3(-0.18, s * 2.5, 0)), Sw.WHITE)
		# hombrera de tela
		_put(o, LP.loft([[-0.07, 0.085, 0.1], [0.03, 0.07, 0.085], [0.05, 0.03, 0.05]], 0.03), _at(Vector3(s * 0.225, 0.46, 0), Vector3(0, 0, -s * 0.35)), Sw.WHITE)
	# cierres oscuros del cuello y del hombro izquierdo
	for k in 2:
		_put(o, LP.block(Vector3(0.05, 0.024, 0.02), 0.005), _at(Vector3(-0.13, 0.52 + k * 0.045, -0.1), Vector3(0, -0.95, 0.1)), Sw.IRON)
	_put(o, LP.loft([[-0.02, 0.092, 0.108], [0.02, 0.092, 0.108]], 0.03), _at(Vector3(-0.245, 0.42, 0), Vector3(0, 0, 0.35)), Sw.BLACK)
	_put(o, LP.loft([[-0.045, 0.02, 0.006], [0.045, 0.02, 0.006]], 0.004), _at(Vector3(-0.07, 0.48, -0.15), Vector3(0, 0, 0.9)), Sw.RED)
	_put(o, LP.loft([[-0.045, 0.02, 0.006], [0.045, 0.02, 0.006]], 0.004), _at(Vector3(0.04, 0.48, -0.15), Vector3(0, 0, -0.9)), Sw.RED)
	# Dos espadas envainadas en la cadera izquierda: empuñaduras delante, vainas hacia atrás a la derecha.
	for k in 2:
		var dir := Vector3(0.72, -0.13 - k * 0.1, 0.42).normalized()
		var from := Vector3(-0.36, 0.05 - k * 0.1, 0.02 + k * 0.03)
		var b := Transform3D(Basis(Quaternion(Vector3.UP, dir)), from)
		_put(o, LP.loft([[0.0, 0.028, 0.024], [0.5, 0.03, 0.024], [0.92, 0.026, 0.02, 0.0, 0.02]], 0.01), b, Sw.SHEATH)
		_put(o, LP.block(Vector3(0.07, 0.03, 0.066), 0.012), b * _at(Vector3(0, -0.015, 0)), Sw.STEEL)
		_put(o, LP.loft([[-0.27, 0.024, 0.02], [-0.03, 0.022, 0.018]], 0.008), b, Sw.WRAP)
		for j in 3:
			_put(o, LP.block(Vector3(0.052, 0.018, 0.044), 0.006), b * _at(Vector3(0, -0.07 - j * 0.075, 0)), Sw.LACQUER)
	_done("torso", o)

	# Cordones oscuros que cuelgan de la cadera.
	o = _new()
	for c: Array in [[Vector3(-0.17, 0.0, -0.1), Vector3(0.17, -0.03, -0.12), 0.17], [Vector3(-0.2, -0.02, -0.03), Vector3(0.1, -0.04, -0.15), 0.27]]:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		for j in 6:
			var p := a.lerp(b, j / 6.0) - Vector3(0, sin(PI * j / 6.0) * float(c[2]), sin(PI * j / 6.0) * 0.07)
			var q := a.lerp(b, (j + 1) / 6.0) - Vector3(0, sin(PI * (j + 1) / 6.0) * float(c[2]), sin(PI * (j + 1) / 6.0) * 0.07)
			_put(o, LP.loft([[0.0, 0.011, 0.011], [p.distance_to(q) + 0.008, 0.011, 0.011]], 0.005), Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), p), Sw.IRON)
	_done("cords", o)

	# Cabeza: calavera de acero. Solo se ve bien la mandíbula; lo demás queda bajo el sombrero.
	o = _new()
	_put(o, LP.loft([[-0.1, 0.035, 0.05], [0.0, 0.045, 0.05]], 0.02), _at(Vector3(0, 0, 0.02)), Sw.IRON)
	_put(o, LP.loft([[0.03, 0.062, 0.062, 0, 0.01], [0.12, 0.085, 0.092], [0.22, 0.088, 0.1], [0.28, 0.05, 0.06]], 0.03, 0.003, 3), _at(Vector3.ZERO), Sw.STEEL)
	_put(o, LP.loft([[-0.01, 0.045, 0.03, 0, -0.01], [0.05, 0.062, 0.04]], 0.02, 0.002, 4), _at(Vector3(0, 0.0, -0.045)), Sw.LIGHT)
	_put(o, LP.loft([[0.0, 0.058, 0.024], [0.06, 0.066, 0.03]], 0.014, 0.002, 5), _at(Vector3(0, 0.07, -0.072)), Sw.BONE)
	_put(o, LP.block(Vector3(0.024, 0.045, 0.02), 0.006, 0.4), _at(Vector3(0, 0.135, -0.098)), Sw.LACQUER)
	for k in 6:      # dientes
		_put(o, LP.block(Vector3(0.012, 0.03, 0.012), 0.003), _at(Vector3((k - 2.5) * 0.0175, 0.066, -0.1)), Sw.BONE if k % 2 == 0 else Sw.LIGHT)
	_put(o, LP.block(Vector3(0.112, 0.007, 0.014), 0.002), _at(Vector3(0, 0.064, -0.1)), Sw.LACQUER)
	for s: float in [-1.0, 1.0]:
		_put(o, LP.block(Vector3(0.05, 0.04, 0.02), 0.012), _at(Vector3(s * 0.042, 0.168, -0.092), Vector3(0, -s * 0.25, s * 0.2)), Sw.LACQUER)
		_put(o, LP.block(Vector3(0.05, 0.02, 0.03), 0.006), _at(Vector3(s * 0.055, 0.128, -0.082), Vector3(0, -s * 0.5, s * 0.3)), Sw.BONE)
		_put(o, LP.block(Vector3(0.02, 0.07, 0.06), 0.008), _at(Vector3(s * 0.07, 0.06, -0.02), Vector3(0.4, 0, 0)), Sw.IRON)
	_done("head", o)

	# Sombrero ancho, con la punta suave y el interior oscuro.
	o = _new()
	_shell(o, [[0.27, 0.012, 0.012, 0, 0], [0.2, 0.11, 0.11, 0, 0], [0.1, 0.32, 0.32, 0, 0], [0.0, 0.54, 0.54, 0, 0]], 0.0, TAU, 16, UV_HAT, 0.0, 1.0)
	_shell(o, [[0.17, 0.02, 0.02, 0, 0], [-0.012, 0.535, 0.535, 0, 0]], 0.0, TAU, 16, Rect2(_cell(Sw.BLACK), Vector2.ZERO), 0.0, 1.0)
	_shell(o, [[0.004, 0.545, 0.545, 0, 0], [-0.016, 0.54, 0.54, 0, 0]], 0.0, TAU, 16, Rect2(_cell(Sw.IRON), Vector2.ZERO), 0.0, 1.0)
	_done("hat", o)

	# Brazos: por debajo de la tela se ve el antebrazo vendado y el guante (rojo el de la espada).
	for s: float in [1.0, -1.0]:
		var id := "r" if s > 0.0 else "l"
		o = _new()
		_shell(o, [[0.05, 0.085, 0.085, 0, 0], [-0.12, 0.1, 0.1, 0, 0], [-UPPER - 0.04, 0.115, 0.115, 0, 0]], 0.0, TAU, 8, Rect2(UV_SLEEVE.position, Vector2(0.5, 0.19)), 0.0, 1.0)
		_done("upper_" + id, o)
		o = _new()
		_put(o, LP.loft([[-FORE, 0.03, 0.032], [0.0, 0.04, 0.042]], 0.014), _at(Vector3.ZERO), Sw.IRON)
		for k in 3:
			_put(o, LP.loft([[-0.012, 0.038, 0.04], [0.012, 0.038, 0.04]], 0.014), _at(Vector3(0, -0.12 - k * 0.055, 0), Vector3(0.15, 0, 0.1)), Sw.LIGHT)
		_put(o, LP.block(Vector3(0.07, 0.085, 0.085), 0.02), _at(Vector3(0, -FORE - 0.02, 0)), Sw.GLOVE if s > 0.0 else Sw.BLACK)
		for k in 4:
			_put(o, LP.block(Vector3(0.05, 0.02, 0.022), 0.006), _at(Vector3(-s * 0.018, -FORE - 0.045, (k - 1.5) * 0.022)), Sw.WINE if s > 0.0 else Sw.IRON)
		_done("fore_" + id, o)
		# Manga ancha: cuelga del codo, más larga por debajo.
		o = _new()
		_shell(o, [[0.05, 0.1, 0.1, 0, 0], [-0.1, 0.12, 0.15, 0, 0.03], [-0.24, 0.135, 0.225, 0, 0.075], [-0.36, 0.145, 0.29, 0, 0.12]], 0.0, TAU, 10, UV_SLEEVE, 0.0, 1.0, Transform3D.IDENTITY, 0.03)
		_done("sleeve_" + id, o)

	# Pie: pernera oscura, tabi claro y sandalia de madera con dos tacos.
	o = _new()
	_put(o, LP.loft([[-0.26, 0.05, 0.055], [0.0, 0.06, 0.065]], 0.02), _at(Vector3(0, 0.34, 0.0)), Sw.BLACK)
	_put(o, LP.loft([[0.0, 0.052, 0.12], [0.06, 0.045, 0.085, 0, 0.02], [0.11, 0.042, 0.05, 0, 0.045]], 0.02), _at(Vector3(0, 0.055, -0.045)), Sw.TABI)
	_put(o, LP.block(Vector3(0.13, 0.03, 0.31), 0.012), _at(Vector3(0, 0.045, -0.04)), Sw.LACQUER)
	for z: float in [-0.11, 0.05]:
		_put(o, LP.block(Vector3(0.12, 0.035, 0.045), 0.006), _at(Vector3(0, 0.015, z)), Sw.LACQUER)
	_put(o, LP.block(Vector3(0.115, 0.02, 0.03), 0.006), _at(Vector3(0, 0.105, -0.09)), Sw.IRON)
	_done("foot", o)

	# Espada: empuñadura vendada, guarda y hoja larga y curva (la hoja va aparte, brilla).
	o = _new()
	var along := _at(Vector3.ZERO, Vector3(-PI / 2.0, 0, 0))
	_put(o, LP.loft([[-0.27, 0.02, 0.026], [0.1, 0.019, 0.025]], 0.009), along, Sw.WRAP)
	for k in 6:
		_put(o, LP.block(Vector3(0.044, 0.02, 0.056), 0.008), along * _at(Vector3(0, -0.23 + k * 0.055, 0), Vector3(0, 0, 0.35 * (1 if k % 2 == 0 else -1))), Sw.IRON)
	_put(o, LP.loft([[-0.02, 0.024, 0.031], [0.0, 0.018, 0.024]], 0.01), along * _at(Vector3(0, -0.27, 0)), Sw.LACQUER)
	_put(o, LP.loft([[0.0, 0.05, 0.062], [0.018, 0.05, 0.062]], 0.024), along * _at(Vector3(0, 0.1, 0)), Sw.IRON)
	_done("hilt", o)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bl: Array = []
	for i in 8:
		var t := i / 7.0
		bl.append([0.0 + BLADE * t, lerpf(0.013, 0.008, t), lerpf(0.043, 0.056, t) if i < 7 else 0.012, 0.0, -0.11 * t * t if i < 7 else -0.085])
	st.append_from(LP.loft(bl, 0.01), 0, along * _at(Vector3(0, 0.118, 0)))
	_meshes["blade"] = st.commit()
	_meshes["eye"] = LP.block(Vector3(0.036, 0.02, 0.012), 0.005)


# ------------------------------------------------------------------ materiales

## Los suyos pasan por Enemy.make_mat para que se iluminen al recibir daño. Los espectros comparten
## dos: tela gris azulada y hoja apagada. Así se distinguen: solo la espada del verdadero es roja.
func _make_materials(enemy: Enemy) -> void:
	if ghost:
		if _ghost_cloth == null:
			_ghost_cloth = _textured(Color(0.3, 0.33, 0.42))
			_ghost_cloth.emission_enabled = true
			_ghost_cloth.emission = Color(0.03, 0.035, 0.06)
			_ghost_blade = StandardMaterial3D.new()
			_ghost_blade.albedo_color = Color(0.2, 0.21, 0.26)
			_ghost_blade.roughness = 0.6
		cloth_mat = _ghost_cloth
		blade_mat = _ghost_blade
		return
	if enemy == null:
		cloth_mat = _textured(Color.WHITE)
		blade_mat = StandardMaterial3D.new()
		eye_mat = StandardMaterial3D.new()
		return
	cloth_mat = enemy.make_mat(Color.WHITE, 0.0)
	enemy.set_glow(cloth_mat, Color(0.05, 0.05, 0.06))
	cloth_mat.albedo_texture = load("res://assets/textures/ronin.png")
	cloth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth_mat.roughness = 0.85
	blade_mat = enemy.make_mat(Color(0.75, 0.02, 0.03), 0.9, 0.0, 0.35)
	eye_mat = enemy.make_mat(Color(1, 0.04, 0.03), 1.0)


static func _textured(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/ronin.png")
	m.albedo_color = tint
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	return m


# ------------------------------------------------------------------ esqueleto

func _pivot(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	return n


func _mesh(name: String, parent: Node3D, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[name]
	mi.material_override = mat if mat else cloth_mat
	if ghost:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _assemble() -> void:
	hips = _pivot(Vector3(0, HIP, 0), self)
	for id: String in ["r", "l"]:
		var sk := _pivot(Vector3.ZERO, hips)
		_mesh("skirt_" + id, sk)
		_skirt.append(sk)
		var f := _pivot(Vector3((0.13 if id == "r" else -0.13), 0, 0), self)
		_mesh("foot", f)
		_feet.append(f)
	var cords := _pivot(Vector3.ZERO, hips)
	_mesh("cords", cords)
	_cords.append(cords)
	torso = _pivot(Vector3.ZERO, hips)
	_mesh("torso", torso)
	head = _pivot(Vector3(0, 0.56, 0.0), torso)
	_mesh("head", head)
	if not ghost:
		var eye := _mesh("eye", head, eye_mat)
		eye.position = Vector3(0.042, 0.168, -0.103)
		eye.rotation = Vector3(0, -0.25, 0.2)
	hat = _pivot(Vector3(0, 0.205, 0.0), head)
	hat.rotation = Vector3(HAT_TILT, 0, 0.1)
	_mesh("hat", hat)
	for i in 2:
		var id := "r" if i == 0 else "l"
		var u := _pivot(Vector3.ZERO, torso)
		_mesh("upper_" + id, u)
		var f := _pivot(Vector3.ZERO, torso)
		_mesh("fore_" + id, f)
		var sl := _pivot(Vector3.ZERO, f)
		_mesh("sleeve_" + id, sl)
		_upper.append(u)
		_fore.append(f)
		_sleeve.append(sl)
	sword = _pivot(Vector3.ZERO, torso)
	_mesh("hilt", sword)
	_mesh("blade", sword, blade_mat)
	tip = _pivot(Vector3(0, 0.1, -0.1 - BLADE), sword)


func _blade_basis(dir: Vector3) -> Basis:
	dir = dir.normalized()
	return Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.93 else Vector3.BACK * signf(dir.y))


## Avanza hacia la pose pedida. snap = de golpe.
func update(delta: float, snap := false) -> void:
	time += delta
	flinch = move_toward(flinch, 0.0, delta * 4.0)
	var p: Dictionary = POSES[pose]
	var k := 1.0 if snap else 1.0 - exp(-delta * rate)
	var goal := _blade_basis(p["b"]).get_rotation_quaternion()
	_h = _h.lerp(p["h"], k)
	_q = goal if snap else _q.slerp(goal, k).normalized()
	for key: String in _v:
		_v[key] = lerpf(_v[key], p[key], k)
	_hd = _hd.lerp((p["hd"] as Vector2) + look, k)
	var breath := sin(time * 1.7)
	# piernas: pasos cortos y serenos bajo la tela
	var step := sin(stride)
	hips.position.y = HIP - float(_v["cr"]) * 0.8 + absf(cos(stride)) * 0.012 * walk
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var z := clampf(-s * step * 0.24 * walk - s * float(_v["st"]) * 0.75, -0.26, 0.26)
		_feet[i].position.z = z
		_feet[i].position.y = maxf(s * cos(stride), 0.0) * 0.07 * walk
		_feet[i].rotation.x = -maxf(s * cos(stride), 0.0) * 0.25 * walk
		_skirt[i].rotation.x = -z * 0.95 + sin(time * 2.1 + i) * 0.012
		_skirt[i].rotation.z = s * (0.02 + float(_v["cr"]) * 0.2)
		_skirt[i].scale.y = 1.0 - float(_v["cr"]) * 0.8
	torso.rotation = Vector3(-float(_v["ln"]) - flinch * 0.12, float(_v["tw"]), flinch * 0.08 * sin(time * 40.0))
	torso.position.y = breath * 0.004
	_cords[0].rotation.z = sin(time * 1.9) * 0.05 * (1.0 + walk)
	head.rotation = Vector3(-_hd.x + float(_v["ln"]) * 0.7, _hd.y, 0)
	hat.rotation.x = HAT_TILT + breath * 0.008 + flinch * 0.1
	# brazos
	var hand := _h + Vector3(0, breath * 0.005, 0)
	var grip := Transform3D(Basis(_q), hand)
	sword.transform = grip
	var left: Vector3 = p["l"] if p.has("l") else grip * Vector3(0, 0, 0.16)
	_l = left if snap or not p.has("l") and _l.distance_to(left) < 0.03 else _l.lerp(left, minf(k * 1.4, 1.0))
	_arm(0, hand, 1.0)
	_arm(1, _l + Vector3(0, breath * 0.005, 0), -1.0)


## Hombro y codo para que la muñeca llegue a `hand`.
func _arm(i: int, hand: Vector3, s: float) -> void:
	var from := Vector3(SHOULDER.x * s, SHOULDER.y, SHOULDER.z)
	var to := hand - from
	var d := clampf(to.length(), 0.12, UPPER + FORE - 0.01)
	var dir := to.normalized()
	var a := (UPPER * UPPER - FORE * FORE + d * d) / (2.0 * d)
	var h := sqrt(maxf(UPPER * UPPER - a * a, 0.0))
	var pole := Vector3(s * 0.7, -0.7, 0.45)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var elbow := from + dir * a + pole * h
	_upper[i].transform = Transform3D(Enemy.limb_basis(elbow - from), from)
	var end := from + dir * d
	_fore[i].transform = Transform3D(Enemy.limb_basis(end - elbow), elbow)
	# La manga cuelga: su lado largo mira siempre al suelo.
	var fb := _fore[i].basis
	var y := fb.y
	var down := Vector3.DOWN - y * Vector3.DOWN.dot(y)
	if down.length() < 0.25:
		down = Vector3(0, 0, 1) - y * y.z
	down = down.normalized()
	var droop := Basis(y.cross(down).normalized(), y, down)
	_sleeve[i].basis = (fb.inverse() * droop).orthonormalized()


## Punta de la espada en el mundo.
func tip_position() -> Vector3:
	return tip.global_position


## Triángulos del modelo (pruebas).
func triangles() -> int:
	var n := 0
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		n += mi.mesh.get_faces().size() / 3
	return n
