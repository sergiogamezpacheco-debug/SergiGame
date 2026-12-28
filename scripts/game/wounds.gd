class_name Wounds
extends Node3D
## Heridas visibles y deterioro progresivo. Lo crea Fx y lo llama el WeaponController con cada
## impacto que hace daño, entre Gore y Dismember. Solo dibuja: no toca vida, daño ni modelos.
## Actúa sobre los enemigos que declaran partes (Enemy.add_cut); los demás no cambian.
##
## CÓMO SE COLOCAN: un rayo busca el punto exacto del modelo (no de la cápsula de colisión) y la
## marca se recorta de sus propios triángulos: sigue la forma, no flota y no asoma por los bordes.
## Va unida a la parte tocada, así que se mueve con ella y se va con ella si la pierde.
##
## DETERIORO: tres estados según la vida que queda (STATE_2, STATE_3). Al empeorar aparecen más
## daños alrededor de los impactos ya recibidos, y en el último el enemigo gotea o suelta chispas.
##
## Rendimiento (móvil): un solo material y una textura para todo. Las marcas de una misma parte
## forman una sola malla (una llamada de dibujo). Reserva fija de mallas, tope de marcas por
## enemigo y en total, y pocas colocaciones por fotograma: el resto espera su turno.

const ATLAS := "res://assets/textures/heridas.png"
const STATE_2 := 0.66             # por debajo de esta parte de la vida: salud media
const STATE_3 := 0.33             # salud baja
# Topes según "Efectos visuales" (Bajos, Medios, Altos).
const MAX_LAYERS := [28, 48, 72]
const MAX_MARKS := [60, 120, 190]
const MAX_PER_ENEMY := [16, 30, 42]
const PER_FRAME := [2, 3, 5]
const BUDGET := 1200              # microsegundos por fotograma; pasado el tope, se espera
const MAX_JOBS := 60
const FAR := 26.0                 # más lejos: solo la marca principal, sin detalles
const HIDE := 48.0                # más lejos no se dibujan
const FACING := 0.28              # caras más de lado que esto no reciben la marca

# Celdas del atlas (ver tools/gen_wounds.py).
const BLOOD := [13, 14]
const DRIP := [15]
const OIL := [29]
const OIL_DRIP := [30]
const BARE := [27]
const CRACK := [28]
const SCRATCH := [18]
const TORN := [21, 22]
const OPEN := [31]

const HEAT := Color(1.0, 0.36, 0.06)
const VOLT := Color(0.35, 0.8, 1.0)
const VENOM := Color(0.3, 1.0, 0.08)

## Cada arma: celdas en carne y en metal, tamaño (m), marcas extra repartidas, brillo y segundos
## que tarda en apagarse. cut = alineada con el tajo. spread = apertura de las marcas extra.
const PROFILES := {
	"minigun": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.19},
	"ak47": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.22},
	"m16": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.18},
	"pistola": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.27},
	"escopeta": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.17},
	"usc": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.2},
	"mp7": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.16},
	"hk416": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.2},
	"scar": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.25},
	"ksg": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.17},
	"kral": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.17},
	"m4": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.16},
	"recortada": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.18},
	"echelon": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.19},
	"staccato": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.21},
	"matadora": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.23},
	"voltaico": {"flesh": [9], "metal": [24], "size": 0.55, "glow": VOLT, "cool": 2.6},
	"misiles": {"flesh": [6, 7], "metal": [21, 22], "size": 0.62, "extra": 3, "spread": 0.5, "small": [[0, 1, 2], [18, 16, 27]], "glow": HEAT, "cool": 2.2},
	"sierra": {"flesh": [5], "metal": [20], "size": 0.42, "cut": true},
	"katana": {"flesh": [3, 4], "metal": [19], "size": 0.72, "cut": true, "glow": HEAT, "cool": 3.0},
	"hojas": {"flesh": [3, 4], "metal": [19, 18], "size": 0.42, "cut": true},
	"infierno": {"flesh": [10, 11], "metal": [25], "size": 0.55, "extra": 2, "spread": 0.35, "small": [[10, 11], [25]], "glow": HEAT, "cool": 5.0, "dry": true},
	"brazales": {"flesh": [8], "metal": [23], "size": 0.36, "glow": VENOM, "cool": 6.0},
	"cola": {"flesh": [12], "metal": [26], "size": 0.21, "dry": true},
	"reventon": {"flesh": [12], "metal": [26], "size": 0.55, "extra": 2, "spread": 0.45, "small": [[12], [26]]},
	# Daño con el tiempo: empeora de vez en cuando lo que ya tiene quemado o envenenado.
	"quemadura": {"flesh": [10, 11], "metal": [25], "size": 0.34, "glow": HEAT, "cool": 3.0, "dry": true, "slow": 0.22},
	"veneno": {"flesh": [8], "metal": [23], "size": 0.26, "glow": VENOM, "cool": 5.0, "slow": 0.3},
}
const DEFAULT_PROFILE := {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.22}

const SHADER := "
shader_type spatial;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float now = 0.0;
varying flat vec4 hot;
void vertex() {
	// Mismo sitio en pantalla, un pelo más cerca de la cámara: pegada al modelo sin separarse.
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.998 - 0.00006 * UV2.y;
	POSITION = PROJECTION_MATRIX * v;
	float age = now - UV2.x;
	hot = vec4(CUSTOM0.rgb, clamp(1.0 - age / max(CUSTOM0.a, 0.01), 0.0, 1.0));
}
void fragment() {
	vec4 t = texture(atlas, UV);
	if (t.a < 0.35) discard;
	ALBEDO = t.rgb * COLOR.rgb;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	EMISSION = ALBEDO * 0.22 + hot.rgb * hot.a * hot.a * smoothstep(0.7, 0.95, t.a) * 2.2;
}
"

static var instance: Wounds
static var _prepared: Dictionary = {}     # tipos de enemigo con sus mallas ya preparadas

var _mat: ShaderMaterial
var _pool: Array[MeshInstance3D] = []     # libres
var _layers: Array[Dictionary] = []       # {mi, node, rel, marks, dirty, enemy, piece}
var _enemies: Dictionary = {}             # id -> {e, meshes, state, spots, count, ooze}
var _jobs: Array[Dictionary] = []
var _prep: Array = []
var _placed := 0
var _spent := 0
var _time := 0.0
var _order := 0
var _marks := 0
var _warm := 4

# Estadísticas para pruebas.
var stats := {"marks": 0, "merged": 0, "missed": 0, "evicted": 0}


func _ready() -> void:
	instance = self
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("atlas", load(ATLAS))
	for i in MAX_LAYERS[2]:
		var mi := MeshInstance3D.new()
		mi.top_level = true
		mi.visible = false
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.mesh = ArrayMesh.new()
		add_child(mi)
		_pool.append(mi)


func _level() -> int:
	return clampi(int(Settings.get_value("effects_level")), 0, 2)


# ------------------------------------------------------------------ impactos

## Impacto con daño. aim = hacia dónde iba el golpe (en cuerpo a cuerpo, la mira).
func hit(e: Enemy, at: Vector3, from: Vector3, aim: Vector3, fx: String, res: Dictionary) -> void:
	if e.limbs.is_empty():
		return
	var p: Dictionary = PROFILES.get(fx, DEFAULT_PROFILE)
	var r := _record(e)
	if p.has("slow"):
		if randf() < float(p["slow"]):
			_worsen(r, p)
	else:
		var into := at - from
		into = into.normalized() if into.length() > 0.05 else Vector3.DOWN
		# Golpe fuerte (en proporción a su vida) = marca más grande.
		var force := clampf(float(res.get("dealt", 0.0)) / e.max_health * 3.0, 0.0, 1.0)
		var size: float = float(p["size"]) * lerpf(0.9, 1.3, force) * randf_range(0.88, 1.14) * (1.2 if e.heavy else 1.0)
		var dir := into
		var start := at - into * 0.6
		var along := Vector3.ZERO
		if p.get("cut", false):
			dir = aim.normalized()
			start = from
			var side := dir.cross(Vector3.UP)
			side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
			along = (side + Vector3.UP * randf_range(-0.75, 0.75)).normalized()
		var main := {"from": start, "dir": dir, "at": at, "cells": [p["flesh"], p["metal"]], "size": size, "along": along,
			"glow": p.get("glow", Color.BLACK), "cool": p.get("cool", 0.0), "wound": true, "dry": p.get("dry", false)}
		_ask(r, main)
		if e.global_position.distance_to(_eye()) < FAR:
			for i in roundi(float(p.get("extra", 0)) * Settings.effects_factor()):
				var j := main.duplicate()
				var s: float = p["spread"]
				# Metralla y llamas: alrededor del impacto, en lo que encuentren.
				j["from"] = at - into * 0.7 + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))
				j["near"] = false
				j["cells"] = p["small"]
				j["size"] = size * randf_range(0.35, 0.6)
				_ask(r, j)
	_update_state(r)


func _record(e: Enemy) -> Dictionary:
	var id := e.get_instance_id()
	if not _enemies.has(id):
		_enemies[id] = {"e": e, "meshes": [], "state": 1, "spots": [], "count": 0, "ooze": 0.5}
	return _enemies[id]


## Quemadura o veneno: extiende el daño alrededor de una herida que ya tiene.
func _worsen(r: Dictionary, p: Dictionary) -> void:
	var e: Enemy = r["e"]
	if e.global_position.distance_to(_eye()) > FAR:
		return
	_around(r, [p["flesh"], p["metal"]], float(p["size"]), 0.22, p.get("glow", Color.BLACK), p.get("cool", 0.0), true)


## 1 = casi intacto, 2 = salud media, 3 = a punto de caer.
static func state_for(e: Enemy) -> int:
	var k := e.health / e.max_health
	return 3 if k <= STATE_3 else (2 if k <= STATE_2 else 1)


func state_of(e: Enemy) -> int:
	return int(_enemies[e.get_instance_id()]["state"]) if _enemies.has(e.get_instance_id()) else 1


func _update_state(r: Dictionary) -> void:
	var e: Enemy = r["e"]
	var now := state_for(e)
	while int(r["state"]) < now:
		r["state"] += 1
		var big := 1.35 if e.heavy else (0.8 if e.radius < 0.56 and not e.uses_gravity else 1.0)
		var low := int(r["state"]) == 3
		var k := Settings.effects_factor()
		if e.biological:
			for i in roundi((4.0 if low else 3.0) * k):
				_around(r, [BLOOD, BLOOD], randf_range(0.36, 0.55) * big, 0.3 if low else 0.18)
			for i in roundi((4.0 if low else 2.0) * k):
				_around(r, [DRIP, DRIP], randf_range(0.32, 0.5) * big, 0.25)
			if low:
				for i in roundi(3.0 * k):
					_around(r, [[0, 1, 2, 3, 4], SCRATCH], randf_range(0.2, 0.34) * big, 0.3, Color.BLACK, 0.0, true)
		else:
			for i in 2 if low else 1:
				_around(r, [BARE, BARE], randf_range(0.32, 0.46) * big, 0.2, Color.BLACK, 0.0, true)
			for i in roundi((3.0 if low else 2.0) * k):
				_around(r, [CRACK, CRACK if randf() < 0.5 else SCRATCH], randf_range(0.36, 0.55) * big, 0.3, Color.BLACK, 0.0, true)
			_around(r, [OIL_DRIP, OIL_DRIP], randf_range(0.34, 0.5) * big, 0.2)
			if low:
				for i in 1 + roundi(k):
					_around(r, [TORN, TORN], randf_range(0.42, 0.56) * big, 0.3, HEAT, 3.0, true)
				for i in roundi(3.0 * k):
					_around(r, [OPEN, OPEN], randf_range(0.3, 0.4) * big, 0.32, Color.BLACK, 0.0, true)
					_around(r, [OIL, OIL_DRIP], randf_range(0.3, 0.5) * big, 0.3)


## Pide una marca cerca de un impacto ya recibido (nunca en un sitio cualquiera del cuerpo).
func _around(r: Dictionary, cells: Array, size: float, spread: float, glow := Color.BLACK, cool := 0.0, wound := false) -> void:
	_ask(r, {"spot": true, "spread": spread, "cells": cells, "size": size, "along": Vector3.ZERO, "glow": glow, "cool": cool, "wound": wound, "dry": true, "extra": true})


## La coloca ya si queda hueco en este fotograma; si no, en los siguientes.
func _ask(r: Dictionary, job: Dictionary) -> void:
	var e: Enemy = r["e"]
	job["r"] = r
	if _has_time() and not job.has("spot"):
		_do(job)
		return
	if _jobs.size() >= MAX_JOBS:
		if job.has("extra"):
			return
		_jobs.pop_front()
	# En espera se guarda respecto al enemigo, que mientras tanto se mueve.
	if job.has("from"):
		var inv := e.global_transform.affine_inverse()
		for k: String in ["from", "at"]:
			job[k] = inv * (job[k] as Vector3)
		for k: String in ["dir", "along"]:
			job[k] = inv.basis * (job[k] as Vector3)
		job["local"] = true
	_jobs.append(job)


func _has_time() -> bool:
	return _placed == 0 or (_placed < PER_FRAME[_level()] and _spent < BUDGET)


func _do(job: Dictionary) -> void:
	var t := Time.get_ticks_usec()
	_place(job)
	_placed += 1
	_spent += Time.get_ticks_usec() - t


func _place(job: Dictionary) -> void:
	var r: Dictionary = job["r"]
	if not is_instance_valid(r["e"]):
		return
	var e: Enemy = r["e"]
	if job.has("local"):
		var xf := e.global_transform
		for k: String in ["from", "at"]:
			job[k] = xf * (job[k] as Vector3)
		for k: String in ["dir", "along"]:
			job[k] = xf.basis * (job[k] as Vector3)
	var h := {}
	if job.has("spot"):
		var spots: Array = r["spots"]
		if spots.is_empty():
			return
		for t in 3:
			var s: Dictionary = spots.pick_random()
			if not is_instance_valid(s["node"]):
				continue
			var xf := (s["node"] as Node3D).global_transform
			var n := (xf.basis * (s["n"] as Vector3)).normalized()
			var p: Vector3 = xf * (s["p"] as Vector3)
			var w: float = job["spread"]
			var off := Vector3(randf_range(-w, w), randf_range(-w, w), randf_range(-w, w)).slide(n)
			h = _trace(r, p + off + n * 0.35, p + off - n * 0.3)
			if not h.is_empty():
				break
	else:
		var from: Vector3 = job["from"]
		var dir: Vector3 = job["dir"]
		h = _trace(r, from, from + dir * (from.distance_to(job["at"]) + e.radius * 2.0 + 0.8))
		if h.is_empty() and job.get("near", true):
			# La cápsula es más ancha que el modelo: el golpe va a la parte más cercana.
			var c := _nearest(e, from, dir)
			var d := (c - from).normalized()
			h = _trace(r, from, c + d * 0.6)
	if h.is_empty():
		stats["missed"] += 1
		return
	_mark(r, h, job)


func _nearest(e: Enemy, from: Vector3, dir: Vector3) -> Vector3:
	var best := e.global_position + Vector3(0, e.radius, 0)
	var gap := INF
	if not e.body_zone.is_empty():
		best = (e.body_zone["node"] as Node3D).global_transform * (((e.body_zone["a"] as Vector3) + (e.body_zone["b"] as Vector3)) * 0.5)
		gap = Dismember._ray_gap(from, dir, best) - float(e.body_zone["r"])
	for limb: String in e.limbs:
		if e.has_limb(limb):
			var c := Dismember.limb_center(e, limb)
			var g := Dismember._ray_gap(from, dir, c) - float(e.limbs[limb]["r"])
			if g < gap:
				gap = g
				best = c
	return best


# ------------------------------------------------------------------ geometría

## Mallas del enemigo que admiten marcas: las suyas, menos ojos, núcleos y llamas.
func _meshes(r: Dictionary) -> Array:
	if (r["meshes"] as Array).is_empty():
		r["meshes"] = _targets(r["e"])
	return r["meshes"]


static func _targets(e: Enemy) -> Array:
	var out := []
	for mi: MeshInstance3D in e.visual.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null or not e._mats.has(mi.material_override):
			continue
		var g: Color = e._glow[mi.material_override]
		if maxf(g.r, maxf(g.g, g.b)) < 0.35:
			out.append(mi)
	return out


## Triángulos de una malla, calculados una vez y guardados con ella.
static func _tris(m: Mesh) -> Dictionary:
	if m.has_meta("wounds"):
		return m.get_meta("wounds")
	var f := m.get_faces()
	var n := PackedVector3Array()
	var c := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in range(0, f.size(), 3):
		var mid := (f[i] + f[i + 1] + f[i + 2]) / 3.0
		n.append((f[i + 2] - f[i]).cross(f[i + 1] - f[i]).normalized())
		c.append(mid)
		rad.append(sqrt(maxf(mid.distance_squared_to(f[i]), maxf(mid.distance_squared_to(f[i + 1]), mid.distance_squared_to(f[i + 2])))))
	var d := {"v": f, "n": n, "c": c, "r": rad, "tm": m.generate_triangle_mesh(), "box": m.get_aabb().grow(0.01)}
	m.set_meta("wounds", d)
	return d


## Primer punto visible del modelo entre dos puntos: {mi, pos, n} en el espacio del padre de la malla.
func _trace(r: Dictionary, a: Vector3, b: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for mi in _meshes(r):
		if not is_instance_valid(mi) or not mi.visible:
			continue
		var xf: Transform3D = mi.global_transform
		var inv := xf.affine_inverse()
		var la := inv * a
		var lb := inv * b
		var t := _tris(mi.mesh)
		if (t["box"] as AABB).intersects_segment(la, lb) == null:
			continue
		var h: Dictionary = (t["tm"] as TriangleMesh).intersect_segment(la, lb)
		if h.is_empty():
			continue
		var d := (xf * (h["position"] as Vector3)).distance_squared_to(a)
		if d < best_d:
			best_d = d
			var n: Vector3 = h["normal"]
			if n.dot(lb - la) > 0.0:
				n = -n
			best = {"mi": mi, "pos": mi.transform * (h["position"] as Vector3), "n": (mi.transform.basis * n).normalized()}
	return best


## Recorta de las mallas de esa parte los triángulos que caen dentro de la marca.
func _project(r: Dictionary, node: Node3D, m: Dictionary) -> bool:
	var pos: Vector3 = m["pos"]
	var n: Vector3 = m["n"]
	var x: Vector3 = m["x"]
	var y := n.cross(x)
	var half: float = m["size"] * 0.5
	var cell: int = m["cell"]
	var uv0 := Vector2(cell % 8, floori(cell / 8.0)) / Vector2(8, 4)
	var flip := -1.0 if m["flip"] else 1.0
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	for mi in _meshes(r):
		if not is_instance_valid(mi) or not mi.visible or mi.get_parent() != node:
			continue
		var xf: Transform3D = mi.transform
		var inv := xf.affine_inverse()
		var o := inv * pos
		var ln := (inv.basis * n).normalized()
		var lx := (inv.basis * x).normalized()
		var ly := (inv.basis * y).normalized()
		var t := _tris(mi.mesh)
		if not (t["box"] as AABB).grow(half * 1.5).has_point(o):
			continue
		var tv: PackedVector3Array = t["v"]
		var tn: PackedVector3Array = t["n"]
		var tc: PackedVector3Array = t["c"]
		var tr: PackedFloat32Array = t["r"]
		var planes: Array[Plane] = [Plane(lx, o + lx * half), Plane(-lx, o - lx * half), Plane(ly, o + ly * half), Plane(-ly, o - ly * half)]
		var reach := half * 1.42
		for i in tc.size():
			if tn[i].dot(ln) < FACING:
				continue
			var d := tc[i] - o
			var rr := tr[i]
			if absf(d.dot(ln)) > half * 0.9 + rr or absf(d.dot(lx)) > half + rr or absf(d.dot(ly)) > half + rr or d.length() > reach + rr:
				continue
			var poly := PackedVector3Array([tv[i * 3], tv[i * 3 + 1], tv[i * 3 + 2]])
			for pl in planes:
				poly = Geometry3D.clip_polygon(poly, pl)
				if poly.size() < 3:
					break
			if poly.size() < 3:
				continue
			var fn := (xf.basis * tn[i]).normalized()
			var first := vs.size()
			for k in range(1, poly.size() - 1):
				vs.append(xf * poly[0])
				vs.append(xf * poly[k])
				vs.append(xf * poly[k + 1])
			for k in range(first, vs.size()):
				var q := vs[k] - pos
				ns.append(fn)
				uvs.append(uv0 + Vector2((0.5 + 0.5 * flip * q.dot(x) / half) / 8.0, (0.5 - 0.5 * q.dot(y) / half) / 4.0))
	if vs.is_empty():
		return false
	m["v"] = vs
	m["nn"] = ns
	m["uv"] = uvs
	return true


# ------------------------------------------------------------------ marcas

func _mark(r: Dictionary, h: Dictionary, job: Dictionary) -> void:
	var e: Enemy = r["e"]
	var mi: MeshInstance3D = h["mi"]
	var node := mi.get_parent() as Node3D
	var mat := mi.material_override as StandardMaterial3D
	# Armas y corazas de los de carne: se abollan, no sangran.
	var gun: Node = e.parts.get("weapon")
	var metal := not e.biological or mat.metallic >= 0.5 or (gun != null and (gun == node or gun.is_ancestor_of(node)))
	var size: float = job["size"]
	var spots: Array = r["spots"]
	if not job.has("spot"):
		spots.append({"node": node, "p": h["pos"], "n": h["n"]})
		if spots.size() > 10:
			spots.remove_at(randi() % 9)
	var cells: Array = job["cells"][1 if metal else 0]
	var kind := str(job["cells"][0])
	var layer := _layer_of(r, node)
	# Otro impacto igual casi encima: la herida se abre en vez de amontonarse.
	if not layer.is_empty():
		for m: Dictionary in layer["marks"]:
			if m["kind"] == kind and (m["pos"] as Vector3).distance_to(h["pos"]) < float(m["size"]) * 0.3 and (m["n"] as Vector3).dot(h["n"]) > 0.6:
				m["hits"] += 1
				stats["merged"] += 1
				if job["glow"] != Color.BLACK:
					m["born"] = _time
					_paint(m)
					layer["dirty"] = true
				if int(m["hits"]) % 3 == 0 and float(m["size"]) < float(m["base"]) * 1.8:
					var was := float(m["size"])
					m["size"] = was * 1.2
					if _project(r, node, m):
						_paint(m)
						layer["dirty"] = true
					else:
						m["size"] = was
				return
	var n: Vector3 = h["n"]
	var binv := node.global_transform.basis.inverse()
	var x: Vector3 = binv * (job["along"] as Vector3)
	var hanging := cells == DRIP or cells == OIL_DRIP
	if hanging:
		x = (binv * Vector3.UP).cross(n)       # los chorretones caen hacia abajo
	x = x.slide(n)
	if x.length() < 0.15:
		x = n.cross(Vector3.UP if absf(n.y) < 0.8 else Vector3.RIGHT).normalized().rotated(n, 0.0 if hanging else randf() * TAU)
	x = x.normalized()
	_order = (_order + 1) % 40
	var shade := randf_range(0.82, 1.1)
	if cells == BLOOD or cells == DRIP:
		shade *= 1.45                          # fresca: que se vea sobre ropa oscura
	var m := {"pos": h["pos"], "n": n, "x": x, "size": size, "base": size, "cell": cells.pick_random(), "flip": randf() < 0.5, "kind": kind,
		"hits": 1, "born": _time, "glow": job["glow"], "cool": job["cool"], "wound": job["wound"], "order": _order + (40 if job["wound"] else 0),
		"tint": Color(shade, shade, shade)}
	if not _project(r, node, m):
		stats["missed"] += 1
		return
	_paint(m)
	_make_room(r)
	layer = _layer_of(r, node)             # hacer sitio puede haberla vaciado
	if layer.is_empty():
		layer = _new_layer(node, e)
		if layer.is_empty():
			return
	layer["marks"].append(m)
	layer["dirty"] = true
	r["count"] += 1
	_marks += 1
	stats["marks"] += 1
	# Sangre alrededor de la herida: poca con salud alta, casi siempre al final.
	if e.biological and not metal and not job["dry"] and e.global_position.distance_to(_eye()) < FAR and randf() < [0.2, 0.55, 0.8][state_for(e) - 1]:
		_around(r, [BLOOD if randf() < 0.6 else DRIP, BLOOD], clampf(size * 1.7, 0.28, 0.6), 0.06)


## Con el tope alcanzado se quita una marca antigua, mejor si es pequeña.
func _make_room(r: Dictionary) -> void:
	var lv := _level()
	if int(r["count"]) >= MAX_PER_ENEMY[lv]:
		_evict(r["e"])
	elif _marks >= MAX_MARKS[lv]:
		_evict(null)


func _evict(e: Enemy) -> void:
	var worst := INF
	var from := {}
	var at := -1
	for l in _layers:
		if e != null and l["enemy"] != e:
			continue
		for i in (l["marks"] as Array).size():
			var m: Dictionary = l["marks"][i]
			var score := float(m["size"]) * 8.0 + (2.0 if m["wound"] else 0.0) - (_time - float(m["born"])) * 0.15
			if score < worst:
				worst = score
				from = l
				at = i
	if at < 0:
		return
	(from["marks"] as Array).remove_at(at)
	from["dirty"] = true
	stats["evicted"] += 1
	_forget(from, 1)
	if (from["marks"] as Array).is_empty():
		_free_layer(from)


func _forget(l: Dictionary, n: int) -> void:
	_marks -= n
	if l["enemy"] != null and is_instance_valid(l["enemy"]):
		var id: int = l["enemy"].get_instance_id()
		if _enemies.has(id):
			_enemies[id]["count"] -= n


func _layer_of(r: Dictionary, node: Node3D) -> Dictionary:
	for l in _layers:
		if is_same(l["node"], node) and is_same(l["enemy"], r["e"]):
			return l
	return {}


func _new_layer(node: Node3D, e: Enemy, rel := Transform3D.IDENTITY) -> Dictionary:
	if _layers.size() >= MAX_LAYERS[_level()] or _pool.is_empty():
		_free_layer(_layers[0])        # la más antigua
	var mi: MeshInstance3D = _pool.pop_back()
	var l := {"mi": mi, "node": node, "rel": rel, "marks": [], "dirty": true, "enemy": e}
	_layers.append(l)
	return l


func _free_layer(l: Dictionary) -> void:
	_forget(l, (l["marks"] as Array).size())
	for i in _layers.size():
		if is_same(_layers[i], l):
			_layers.remove_at(i)
			break
	var mi: MeshInstance3D = l["mi"]
	mi.visible = false
	(mi.mesh as ArrayMesh).clear_surfaces()
	_pool.append(mi)


## Color, brillo y orden de la marca, vértice a vértice (así rehacer una malla es solo juntar).
static func _paint(m: Dictionary) -> void:
	var n := (m["v"] as PackedVector3Array).size()
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	uv2.fill(Vector2(m["born"], m["order"]))
	var col := PackedColorArray()
	col.resize(n)
	col.fill(m["tint"])
	var g: Color = m["glow"]
	var hot := PackedFloat32Array()
	hot.resize(n * 4)
	for i in range(0, n * 4, 4):
		hot[i] = g.r
		hot[i + 1] = g.g
		hot[i + 2] = g.b
		hot[i + 3] = m["cool"]
	m["uv2"] = uv2
	m["col"] = col
	m["hot"] = hot


func _rebuild(l: Dictionary) -> void:
	l["dirty"] = false
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var hot := PackedFloat32Array()
	for m: Dictionary in l["marks"]:
		v.append_array(m["v"])
		n.append_array(m["nn"])
		uv.append_array(m["uv"])
		uv2.append_array(m["uv2"])
		col.append_array(m["col"])
		hot.append_array(m["hot"])
	var mesh := (l["mi"] as MeshInstance3D).mesh as ArrayMesh
	mesh.clear_surfaces()
	if v.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_CUSTOM0] = hot
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


# ------------------------------------------------------------------ desmembramientos

## Lo llama Dismember al soltar una parte. Las marcas que había en ella se van con la pieza (y
## desaparecen con ella); las que cruzaban el corte se parten por el mismo plano que el modelo.
func sever(e: Enemy, d: Dictionary, piece: MeshInstance3D, stump: Transform3D) -> void:
	release(piece)
	var id := e.get_instance_id()
	if not _enemies.has(id):
		return
	var r: Dictionary = _enemies[id]
	var node: Node3D = d["node"]
	var slice: Node3D = d["slice"]
	var level := -float(d["cut"])
	var inv := node.global_transform.affine_inverse()
	for l in _layers.duplicate():
		if not is_same(l["enemy"], e):
			continue
		var n: Node3D = l["node"]
		if is_same(n, slice):
			_split(l, level, piece, inv * n.global_transform)
		elif _inside(n, d):
			_forget(l, (l["marks"] as Array).size())
			_marks += (l["marks"] as Array).size()     # siguen contando en el total
			l["enemy"] = null
			l["rel"] = inv * n.global_transform
			l["node"] = piece
	r["spots"] = (r["spots"] as Array).filter(func(s: Dictionary) -> bool:
		if not is_instance_valid(s["node"]):
			return false
		if is_same(s["node"], slice):
			return (s["p"] as Vector3).y > level + 0.03
		return not _inside(s["node"], d))
	r["meshes"] = []
	# Lo que queda junto al corte se mancha: la unión no parece recién pintada.
	if float(d["stump_r"]) > 0.0:
		var up := stump.basis.y.normalized()
		var side := up.cross(Vector3.UP if absf(up.y) < 0.8 else Vector3.RIGHT).normalized()
		for i in 3:
			var out := side.rotated(up, TAU * (i + randf() * 0.4) / 3.0)
			var at := stump.origin - up * randf_range(0.05, 0.11)
			_ask(r, {"from": at + out * 0.45, "dir": -out, "at": at, "near": false, "cells": [BLOOD, OIL] if e.biological else [OIL, OIL],
				"size": clampf(float(d["stump_r"]) * 3.2, 0.22, 0.5), "along": Vector3.ZERO, "glow": Color.BLACK, "cool": 0.0, "wound": false, "dry": true, "extra": true})


static func _inside(n: Node, d: Dictionary) -> bool:
	for root: Node in [d["node"]] + (d["along"] as Array):
		if n == root or root.is_ancestor_of(n):
			return true
	return false


func _split(l: Dictionary, level: float, piece: MeshInstance3D, rel: Transform3D) -> void:
	var keep := []
	var gone := []
	for m: Dictionary in l["marks"]:
		var up := _clip(m, level, 1.0)
		var down := _clip(m, level, -1.0)
		if not up.is_empty():
			keep.append(up)
		if not down.is_empty():
			gone.append(down)
	_forget(l, (l["marks"] as Array).size() - keep.size())
	l["marks"] = keep
	l["dirty"] = true
	if keep.is_empty():
		_free_layer(l)
	if not gone.is_empty():
		var p := _new_layer(piece, null, rel)
		p["marks"] = gone
		_marks += gone.size()


## Parte de una marca a un lado del plano y = level (side = 1 arriba, -1 abajo).
static func _clip(m: Dictionary, level: float, side: float) -> Dictionary:
	var v: PackedVector3Array = m["v"]
	var n: PackedVector3Array = m["nn"]
	var uv: PackedVector2Array = m["uv"]
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	for i in range(0, v.size(), 3):
		var pv: Array[Vector3] = []
		var pu: Array[Vector2] = []
		for j in 3:
			var a := v[i + j]
			var b := v[i + (j + 1) % 3]
			var da := (a.y - level) * side
			var db := (b.y - level) * side
			if da >= 0.0:
				pv.append(a)
				pu.append(uv[i + j])
			if da * db < 0.0:
				var t := da / (da - db)
				pv.append(a.lerp(b, t))
				pu.append(uv[i + j].lerp(uv[i + (j + 1) % 3], t))
		for k in range(1, pv.size() - 1):
			for q: int in [0, k, k + 1]:
				ov.append(pv[q])
				on.append(n[i])
				ou.append(pu[q])
	if ov.is_empty():
		return {}
	var out := m.duplicate()
	out["v"] = ov
	out["nn"] = on
	out["uv"] = ou
	_paint(out)
	return out


## La pieza se recicla: fuera lo que llevara de antes.
func release(piece: MeshInstance3D) -> void:
	for l in _layers.duplicate():
		if is_same(l["node"], piece):
			_free_layer(l)


# ------------------------------------------------------------------ bucle

## Prepara las mallas de un tipo de enemigo la primera vez que aparece, una por fotograma.
func prepare(e: Enemy) -> void:
	var kind := (e.get_script() as Script).resource_path
	if not _prepared.has(kind):
		_prepared[kind] = true
		_prep.append_array(_targets(e).map(func(mi: MeshInstance3D) -> Mesh: return mi.mesh))


func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return cam.global_position if cam else Vector3.ZERO


func _physics_process(delta: float) -> void:
	_placed = 0
	_spent = 0
	while not _jobs.is_empty() and _has_time():
		_do(_jobs.pop_front())
	for id: int in _enemies.keys():
		var r: Dictionary = _enemies[id]
		if not is_instance_valid(r["e"]):
			_enemies.erase(id)
		elif int(r["state"]) == 3 and (r["e"] as Enemy).alive:
			r["ooze"] -= delta
			if r["ooze"] <= 0.0:
				_ooze(r)


## Salud baja: sus heridas gotean sangre, o sueltan aceite, chispas y calambres.
func _ooze(r: Dictionary) -> void:
	var e: Enemy = r["e"]
	var g := Gore.instance
	r["ooze"] = randf_range(0.16, 0.34) / Settings.effects_factor()
	var spots: Array = r["spots"]
	if g == null or spots.is_empty() or e.global_position.distance_to(_eye()) > FAR:
		return
	var s: Dictionary = spots.pick_random()
	if not is_instance_valid(s["node"]):
		return
	var xf := (s["node"] as Node3D).global_transform
	var n := (xf.basis * (s["n"] as Vector3)).normalized()
	var at := xf * (s["p"] as Vector3) + n * 0.03
	if e.biological:
		g.drop(at, n * 0.7, g._blood_color(), randf_range(0.05, 0.1), 0.55)
		if randf() < 0.16:
			g.fling("blood", at, Vector3.DOWN, randf_range(0.3, 0.6), 2.5)
		return
	g.drop(at, n * 0.5, Color(0.05, 0.04, 0.05), randf_range(0.05, 0.08), 0.5)
	var k := randf()
	if k < 0.3:
		g._sparks(at, n, 3, 4.5)
	elif k < 0.42:
		g.flash("volt", Gore.BOLTS, at, n, 0.4, 0.09)
	elif k < 0.5:
		g.fling("oil", at, Vector3.DOWN, randf_range(0.25, 0.45), 2.5)


func _process(delta: float) -> void:
	_time += delta
	_mat.set_shader_parameter("now", _time)
	if not _prep.is_empty():
		_tris(_prep.pop_back())
	if _warm > 0:
		_warm_up()
	var eye := _eye()
	var i := 0
	while i < _layers.size():
		var l := _layers[i]
		if not is_instance_valid(l["node"]):
			_free_layer(l)
			continue
		var node: Node3D = l["node"]
		var mi: MeshInstance3D = l["mi"]
		var shown := node.is_visible_in_tree()
		if not shown and l["enemy"] == null:
			_free_layer(l)             # la pieza suelta ya ha desaparecido
			continue
		i += 1
		if l["dirty"]:
			_rebuild(l)
		var xf := node.global_transform * (l["rel"] as Transform3D)
		mi.visible = shown and xf.origin.distance_squared_to(eye) < HIDE * HIDE
		if mi.visible:
			mi.global_transform = xf


## Dibuja una marca minúscula al empezar: el sombreador se prepara ahí y no en pleno combate.
func _warm_up() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _pool.is_empty():
		return
	_warm -= 1
	var mi: MeshInstance3D = _pool[0]
	if _warm == 0:
		mi.visible = false
		(mi.mesh as ArrayMesh).clear_surfaces()
		return
	var m := {"v": PackedVector3Array([Vector3.ZERO, Vector3(0.002, 0, 0), Vector3(0, 0.002, 0)]),
		"nn": PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), "uv": PackedVector2Array([Vector2.ZERO, Vector2(0.1, 0), Vector2(0, 0.1)]),
		"born": 0.0, "order": 0, "tint": Color.WHITE, "glow": Color.BLACK, "cool": 0.0}
	_paint(m)
	_rebuild({"mi": mi, "dirty": true, "marks": [m]})
	mi.global_transform = Transform3D(Basis.IDENTITY, cam.global_position - cam.global_transform.basis.z * 0.6)
	mi.visible = true


func active_marks(e: Enemy = null) -> int:
	var n := 0
	for l in _layers:
		if e == null or is_same(l["enemy"], e):
			n += (l["marks"] as Array).size()
	return n


func clear() -> void:
	while not _layers.is_empty():
		_free_layer(_layers.back())
	_enemies.clear()
	_jobs.clear()
	_marks = 0
