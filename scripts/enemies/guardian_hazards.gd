class_name GuardianHazards
extends Node3D
## Los ocho venenos que el Guardián Serpentino deja en la arena y la onda de su salto.
##
## Reservas fijas creadas al aparecer el jefe: en combate no nace ni muere ningún nodo y no hay
## colisiones de física, solo cuentas de distancia. Todo avisa en ROJO donde va a hacer daño y está en
## VERDE mientras lo hace. Nada sigue al jugador una vez marcado.
##
## Los valores ajustables (daños, tiempos, radios) están en guardian_serpentino.gd.

const MAX_COLUMNS := 8
const MAX_MINES := 8
const MAX_CRACKS := 6
const MAX_PUDDLES := 5
const WAVE_LANES := 5
const FX_FAR := 34.0              # más lejos no salen partículas
const LIFT := 0.07
const COLUMN_TIME := 0.55
const LOW := 0.75                 # por encima de esto (saltando) el veneno del suelo no te toca
const WALL_LOW := 1.35            # altura del anillo y de la oleada: también se saltan

## Mancha redonda: borde rojo donde va a llegar, verde por donde ya hay veneno.
const BLOT := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fill = 0.0;    // 0..1 del radio con veneno
uniform float warn = 1.0;    // 1 = aviso rojo, 0 = solo el borde del limite
uniform float fade = 1.0;
uniform float clock = 0.0;
uniform float size = 3.0;    // radio en metros
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float wob = (sin(a * 5.0 + clock * 1.3) + sin(a * 9.0 - clock * 1.9)) * 0.12 / size;
	float w = 0.16 / size;
	float inside = (1.0 - smoothstep(fill - w, fill, d + wob * step(fill, 0.98))) * step(0.01, fill);
	float rim = smoothstep(1.0 - w * 1.9, 1.0 - w * 1.2, d) * (1.0 - smoothstep(1.0 - w * 0.4, 1.0, d));
	float shore = inside * smoothstep(fill - w * 3.0, fill - w, d + wob);
	vec2 m = p * size;
	float swirl = sin(m.x * 1.7 + sin(m.y * 1.3 + clock) * 1.6) * sin(m.y * 1.9 - clock * 0.8 + sin(m.x * 1.1) * 1.4);
	vec3 green = mix(vec3(0.16, 0.36, 0.02), vec3(0.5, 0.85, 0.06), 0.5 + 0.5 * swirl);
	green = mix(green, vec3(0.88, 1.0, 0.35), shore);
	vec3 red = vec3(1.0, 0.14, 0.05);
	float pulse = 0.65 + 0.35 * sin(clock * 9.0);
	float ra = max(rim * 0.95, warn * 0.26 * pulse * (1.0 - smoothstep(0.98, 1.0, d)));
	ALBEDO = mix(red, green, inside * (1.0 - rim * 0.7));
	ALPHA = max(inside * 0.78, ra) * fade * (1.0 - step(1.0, d));
}"

## Franja (grieta o corriente): se llena desde el principio. Aviso rojo con flechas hacia donde ira.
const STRIP := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float front = 0.0;   // metros recorridos
uniform float len = 10.0;
uniform float warn = 1.0;
uniform float fade = 1.0;
uniform float clock = 0.0;
uniform float flow = 7.0;    // velocidad del dibujo
uniform float crack = 0.0;   // 1 = grieta: centro oscuro y bordes encendidos
void fragment() {
	float d = UV.y * len;
	float x = abs(UV.x * 2.0 - 1.0);
	float edge = 0.92 + sin(d * 1.9 + clock * 2.0) * 0.05;
	float on = (1.0 - smoothstep(edge - 0.05, edge, x)) * (1.0 - smoothstep(front - 0.6, front, d + x * 0.8));
	float s = d - clock * flow;
	float streak = 0.5 + 0.5 * sin(s * 1.7 + sin(UV.x * 9.0 + s * 0.5) * 1.7);
	vec3 river = mix(vec3(0.2, 0.42, 0.02), vec3(0.6, 0.95, 0.1), streak);
	river = mix(river, vec3(0.93, 1.0, 0.5), smoothstep(0.7, 0.86, x));
	float vein = smoothstep(0.12, 0.42, x);
	vec3 fissure = mix(vec3(0.95, 1.0, 0.5), vec3(0.3, 0.75, 0.05), vein);
	fissure *= 0.8 + 0.35 * streak;
	vec3 venom = mix(river, fissure, crack);
	float va = mix(0.86, mix(1.0, 0.55, vein), crack);
	float rim = smoothstep(0.84, 0.88, x) * (1.0 - smoothstep(0.97, 1.0, x));
	float arrow = step(0.55, fract((d + x * 1.8) * 0.3 - clock * 1.6)) * step(x, 0.62);
	float w = warn * max(rim, max(arrow * 0.6, 0.2)) * (1.0 - on);
	ALBEDO = mix(vec3(1.0, 0.14, 0.05), venom, on);
	ALPHA = max(on * va, w * 0.8) * fade;
}"

## Veneno de pie (columnas, anillo, oleada): sube, espuma arriba y se deshace por el borde.
const WALL := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fade = 1.0;
uniform float clock = 0.0;
uniform float hot = 0.0;     // 1 = todavia es un aviso
uniform float rep = 9.0;
void fragment() {
	float h = 1.0 - UV.y;
	float n = 0.5 + 0.5 * sin(UV.x * rep * 6.28 + sin(h * 5.0 - clock * 6.0) * 1.6);
	float m = 0.5 + 0.5 * sin(h * 11.0 - clock * 13.0 + UV.x * rep * 12.0);
	float top = 1.0 - smoothstep(0.62 + 0.3 * n, 1.0, h);
	vec3 c = mix(vec3(0.22, 0.45, 0.02), vec3(0.62, 0.95, 0.12), m * 0.6 + n * 0.4);
	c = mix(c, vec3(0.95, 1.0, 0.6), smoothstep(0.5, 0.95, h));
	ALBEDO = mix(c, vec3(1.0, 0.16, 0.05), hot);
	ALPHA = top * mix(0.88, 0.6, hot) * fade;
}"

static var _shaders := {}
static var _exit_mat: StandardMaterial3D

var boss: GuardianSerpentino
var floor_y := 0.0
var clock := 0.0
## Cuántos de cada uno ha lanzado (pruebas).
var stats := {}

var _columns: Array[Dictionary] = []
var _mines: Array[Dictionary] = []
var _cracks: Array[Dictionary] = []
var _puddles: Array[Dictionary] = []
var _zone := {}
var _river := {}
var _ring := {}
var _wave := {}
var _shock := {}
var _wall_mat: ShaderMaterial        # lo comparten columnas, anillo y oleada
var _next_id := 0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_wall_mat = _mat(WALL)
	var tube := _tube()
	for i in MAX_COLUMNS:
		_columns.append({"on": false, "mark": _blot(), "tube": _node(tube, _wall_mat)})
	var sac := _sac()
	for i in MAX_MINES:
		_mines.append({"on": false, "mark": _blot(), "sac": _node(sac, boss._body), "core": _node(LowPoly.block(Vector3(0.62, 0.5, 0.62), 0.2, 0.7), GuardianSerpentino._venom_ball_mat())})
	for i in MAX_CRACKS:
		var pts := _zigzag(i)
		_cracks.append({"on": false, "shape": pts, "node": _node(_ribbon(pts), _mat(STRIP))})
	for i in MAX_PUDDLES:
		_puddles.append({"on": false, "mark": _blot(), "ball": _node(LowPoly.block(Vector3(0.9, 0.9, 0.9), 0.28, 0.9, 0.05, 3), GuardianSerpentino._venom_ball_mat())})
	_zone = {"on": false, "mark": _blot()}
	_river = {"on": false, "node": _node(_plane(), _mat(STRIP))}
	_ring = {"on": false, "wall": _node(_arc_wall(), _mat(WALL)), "exit": _node(_arrow(), _exit_material())}
	((_ring["wall"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("rep", 40.0)
	_wave = {"on": false, "lanes": []}
	for i in WAVE_LANES:
		(_wave["lanes"] as Array).append({"on": false, "wall": _node(_crest(), _mat(WALL)), "strip": _node(_plane(), _mat(STRIP))})
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.rings = 36
	torus.ring_segments = 4
	_shock = {"on": false, "mark": _blot(), "ring": _node(torus, GuardianSerpentino._venom_ball_mat())}


# ------------------------------------------------------------------ mallas y materiales

static func _mat(code: String) -> ShaderMaterial:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	return m


## La salida del anillo: flecha turquesa, el único color que no es rojo ni verde veneno.
static func _exit_material() -> StandardMaterial3D:
	if _exit_mat == null:
		_exit_mat = StandardMaterial3D.new()
		_exit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_exit_mat.albedo_color = Color(0.25, 0.95, 1.0)
		_exit_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _exit_mat


func _node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func _blot() -> MeshInstance3D:
	return _node(_plane(), _mat(BLOT))


static var _plane_mesh: PlaneMesh


static func _plane() -> PlaneMesh:
	if _plane_mesh == null:
		_plane_mesh = PlaneMesh.new()
		_plane_mesh.size = Vector2(1, 1)
	return _plane_mesh


## Tubo de 1 m de radio y 1 m de alto, más ancho abajo.
static func _tube() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		_quad(st, Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b)), Vector3(cos(a) * 0.6, 1, sin(a) * 0.6), Vector3(cos(b) * 0.6, 1, sin(b) * 0.6), i / 12.0, (i + 1) / 12.0)
	return st.commit()


## Cuatro esquinas con UV: v = 1 en el suelo, 0 arriba.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0: float, u1: float) -> void:
	for v: Array in [[a, u0, 1.0], [b, u1, 1.0], [c, u0, 0.0], [b, u1, 1.0], [d, u1, 0.0], [c, u0, 0.0]]:
		st.set_uv(Vector2(v[1], v[2]))
		st.add_vertex(v[0])


## Pared del anillo: radio 1, con la salida hacia -Z (RING_GAP grados).
const RING_GAP := 84.0


static func _arc_wall() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := deg_to_rad(RING_GAP * 0.5)
	var n := 30
	for i in n:
		var a := lerpf(g, TAU - g, float(i) / n)
		var b := lerpf(g, TAU - g, float(i + 1) / n)
		var pa := Vector3(sin(a), 0, -cos(a))
		var pb := Vector3(sin(b), 0, -cos(b))
		_quad(st, pa, pb, pa * 0.97 + Vector3.UP, pb * 0.97 + Vector3.UP, float(i) / n, float(i + 1) / n)
	return st.commit()


## Cresta de la oleada: 1 m de ancho y de alto, inclinada hacia delante (-Z).
static func _crest() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var x0 := -0.5 + k * 0.25
		var x1 := x0 + 0.25
		_quad(st, Vector3(x0, 0, 0.9), Vector3(x1, 0, 0.9), Vector3(x0, 1, -0.25), Vector3(x1, 1, -0.25), k * 0.25, (k + 1) * 0.25)
		_quad(st, Vector3(x0, 0, 0.0), Vector3(x1, 0, 0.0), Vector3(x0, 1, -0.25), Vector3(x1, 1, -0.25), k * 0.25, (k + 1) * 0.25)
	return st.commit()


## Flecha plana de 1 m que apunta a -Z.
static func _arrow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var z := 0.5 - k * 0.38
		for s: float in [-1.0, 1.0]:
			for v: Vector3 in [Vector3(0, 0, z - 0.32), Vector3(s * 0.5, 0, z), Vector3(s * 0.5, 0, z + 0.16),
					Vector3(0, 0, z - 0.32), Vector3(s * 0.5, 0, z + 0.16), Vector3(0, 0, z - 0.16)]:
				st.add_vertex(v)
	return st.commit()


## Recorrido de una grieta: 1 de largo hacia -Z, en zigzag (se estira al colocarla).
static func _zigzag(i: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in 8:
		var t := k / 7.0
		pts.append(Vector3(sin(k * 2.3 + i * 1.7) * 0.055 * minf(t * 4.0, 1.0), 0, -t))
	return pts


## Cinta a lo largo del recorrido: x = 1 de ancho sin escalar (el ancho real lo da la escala en x).
static func _ribbon(pts: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size() - 1
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var wa := CRACK_ASPECT * (1.0 - 0.45 * i / n)
		var wb := CRACK_ASPECT * (1.0 - 0.45 * (i + 1) / n)
		for v: Array in [[a, -wa, 0.0, i], [a, wa, 1.0, i], [b, -wb, 0.0, i + 1], [a, wa, 1.0, i], [b, wb, 1.0, i + 1], [b, -wb, 0.0, i + 1]]:
			st.set_uv(Vector2(v[2], float(v[3]) / n))
			st.add_vertex((v[0] as Vector3) + Vector3(v[1], 0, 0))
	return st.commit()


const CRACK_ASPECT := 0.06        # medio ancho de la grieta respecto a su largo


## Bolsa de veneno: saco de escamas con pinchos de hueso.
static var _sac_mesh: ArrayMesh


static func _sac() -> ArrayMesh:
	if _sac_mesh:
		return _sac_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(mesh: Mesh, xf: Transform3D, c: Color) -> void:
		var arr := mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var n := vs.size() if idx.is_empty() else idx.size()
		for i in range(0, n, 3):
			var p: Array[Vector3] = []
			for k in 3:
				p.append(xf * vs[i + k if idx.is_empty() else idx[i + k]])
			var nor := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
			for v in p:
				st.set_color(c)
				st.set_normal(nor)
				st.add_vertex(v)
	put.call(LowPoly.loft([[0.0, 0.5, 0.5], [0.18, 0.62, 0.62], [0.42, 0.42, 0.42]], 0.18), Transform3D.IDENTITY, Color(0.2, 0.4, 0.1))
	for k in 5:
		var a := TAU * k / 5.0
		put.call(LowPoly.spike(0.1, 0.55, 4), Transform3D(Basis.from_euler(Vector3(0, -a, 0)) * Basis(Vector3.BACK, -0.7), Vector3(cos(a) * 0.5, 0.25, sin(a) * 0.5)), Color(0.92, 0.87, 0.7))
	_sac_mesh = st.commit()
	return _sac_mesh


func _param(n: MeshInstance3D, p: Dictionary) -> void:
	for k: String in p:
		(n.material_override as ShaderMaterial).set_shader_parameter(k, p[k])


func _lay_blot(n: MeshInstance3D, at: Vector3, r: float) -> void:
	n.visible = true
	n.global_transform = Transform3D(Basis.from_scale(Vector3(r * 2.0, 1, r * 2.0)), at + Vector3(0, LIFT, 0))
	_param(n, {"size": r, "fill": 0.0, "warn": 1.0, "fade": 1.0})


## Franja plana desde `a` hacia `dir`. La UV.y va de 0 (en a) a 1.
func _lay_strip(n: MeshInstance3D, a: Vector3, dir: Vector3, length: float, w: float) -> void:
	n.visible = true
	var b := Basis.looking_at(-dir, Vector3.UP)      # +Z local hacia delante: UV.y crece con +Z
	n.global_transform = Transform3D(b.scaled_local(Vector3(w, 1, length)), a + dir * length * 0.5 + Vector3(0, LIFT + 0.01, 0))
	_param(n, {"len": length, "front": 0.0, "warn": 1.0, "fade": 1.0})


func _count(name: String) -> int:
	stats[name] = int(stats.get(name, 0)) + 1
	_next_id += 1
	return _next_id


func _burst(at: Vector3, n: int, speed: float) -> void:
	if Fx.instance and at.distance_to(boss.player.global_position) < FX_FAR:
		Fx.instance.burst(at, GuardianSerpentino.VENOM_GLOW, n, speed)


func _flat(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length()


func _off(h: Dictionary, nodes: Array) -> void:
	h["on"] = false
	for n: String in nodes:
		(h[n] as Node3D).visible = false


# ------------------------------------------------------------------ consultas (IA y pruebas)

## Lo que hay marcado o activo, con un margen para no rozarlo. "low": se puede saltar.
## "hard": golpe que aún no ha caído (no se puede atravesar corriendo).
func threats() -> Array:
	var out: Array = []
	for c in _columns:
		if c["on"]:
			out.append({"id": c["id"], "shape": "circle", "c": c["p"], "r": boss.eru_radius + 0.5, "low": false, "hard": true, "kind": "erupcion"})
	for m in _mines:
		if m["on"]:
			out.append({"id": m["id"], "shape": "circle", "c": m["p"], "r": boss.mine_blast + 0.4, "low": false, "hard": true, "kind": "minas"})
	for k in _cracks:
		if k["on"]:
			var pts: PackedVector3Array = k["pts"]
			for i in pts.size() - 1:
				out.append({"id": k["id"], "shape": "strip", "a": pts[i], "b": pts[i + 1], "half": float(k["w"]) * (1.0 - 0.45 * i / 7.0) + 0.45, "low": true, "hard": false, "kind": "grietas"})
	for q in _puddles:
		if q["on"]:
			out.append({"id": q["id"], "shape": "circle", "c": q["p"], "r": boss.pud_radius + 0.4, "low": true, "hard": false, "kind": "charcos"})
	if _zone["on"]:
		out.append({"id": _zone["id"], "shape": "circle", "c": _zone["p"], "r": boss.zone_radius + 0.5, "low": false, "hard": false, "kind": "zona"})
	if _river["on"]:
		out.append({"id": _river["id"], "shape": "strip", "a": _river["a"], "b": _river["b"], "half": boss.river_width * 0.5 + 0.5, "low": true, "hard": false, "kind": "rio"})
	if _ring["on"]:
		out.append({"id": _ring["id"], "shape": "ring", "c": _ring["p"], "r": _ring["r"], "gap": _ring["dir"], "low": true, "hard": true, "kind": "anillo"})
	if _wave["on"]:
		for l: Dictionary in _wave["lanes"]:
			if l["on"]:
				var a: Vector3 = l["a"]
				var d: Vector3 = _wave["dir"]
				var x: float = maxf(_wave["d"], 0.0)
				if x < float(l["len"]):
					out.append({"id": _wave["id"], "shape": "strip", "a": a + d * maxf(x - 1.5, 0.0), "b": a + d * float(l["len"]), "half": boss.wave_lane * 0.5 + 0.3, "low": true, "hard": true, "kind": "oleada", "front": a + d * x, "dir": d})
	if _shock["on"]:
		var s := {"id": _shock["id"], "shape": "circle", "c": _shock["p"], "r": boss.salto_radius + 0.6, "low": false, "hard": true, "kind": "salto"}
		if float(_shock["t"]) <= 0.0:
			s = {"id": _shock["id"], "shape": "shock", "c": _shock["p"], "r": _shock["r"], "low": true, "hard": true, "kind": "onda"}
		out.append(s)
	return out


static func inside(t: Dictionary, p: Vector3) -> bool:
	match t["shape"]:
		"circle":
			return Vector2(p.x - t["c"].x, p.z - t["c"].z).length() < float(t["r"])
		"strip":
			var a: Vector3 = t["a"]
			var b: Vector3 = t["b"]
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			return q.distance_to(Vector2(p.x, p.z)) < float(t["half"])
		"ring":
			return Vector2(p.x - t["c"].x, p.z - t["c"].z).length() < float(t["r"]) + 0.8
	return false


## Segundos hasta que caiga el último golpe marcado (los charcos y corrientes que solo queman no cuentan).
func hard_left() -> float:
	var t := 0.0
	for c in _columns:
		if c["on"]:
			t = maxf(t, float(c["t"]) + 0.15)
	# El anillo y la oleada dejan de contar en cuanto has salido de uno o te ha pasado la otra.
	var p := boss.player.global_position
	if _ring["on"] and Vector2(p.x - _ring["p"].x, p.z - _ring["p"].z).length() < float(_ring["r"]) + 2.0:
		t = maxf(t, _ring["left"])
	if _wave["on"] and not _wave["hit"]:
		var to: float = (p - (_wave["at"] as Vector3)).dot(_wave["dir"]) + 1.5 - float(_wave["d"])
		if to > 0.0:
			t = maxf(t, maxf(float(_wave["t"]), 0.0) + minf(to, float(_wave["far"]) - float(_wave["d"])) / boss.wave_speed)
	if _shock["on"]:
		t = maxf(t, 0.4)
	return t


## Superficie envenenada ahora mismo, en metros cuadrados.
func load_area() -> float:
	var s := 0.0
	for q in _puddles:
		if q["on"]:
			s += PI * boss.pud_radius * boss.pud_radius
	for k in _cracks:
		if k["on"]:
			s += float(k["len"]) * float(k["w"]) * 1.5
	for m in _mines:
		if m["on"]:
			s += PI * boss.mine_trigger * boss.mine_trigger
	if _zone["on"]:
		s += PI * boss.zone_radius * boss.zone_radius
	if _river["on"]:
		s += _river["len"] * boss.river_width
	return s


func running(kind: String) -> bool:
	match kind:
		"zona": return _zone["on"]
		"rio": return _river["on"]
		"anillo": return _ring["on"]
		"oleada": return _wave["on"]
	var list: Array = {"erupcion": _columns, "minas": _mines, "grietas": _cracks, "charcos": _puddles}.get(kind, [])
	return list.any(func(h: Dictionary) -> bool: return h["on"])


## Venenos de los que ocupan mucho sitio que hay en marcha.
func big() -> int:
	return int(running("zona")) + int(running("rio")) + int(running("grietas")) + int(running("anillo")) + int(running("oleada"))


func active() -> int:
	var n := big()
	for list: Array in [_columns, _mines, _cracks, _puddles]:
		for h: Dictionary in list:
			n += int(h["on"])
	return n


# ------------------------------------------------------------------ 7: erupción venenosa

func column(at: Vector3, fuse: float) -> Dictionary:
	for c in _columns:
		if c["on"]:
			continue
		c.merge({"on": true, "p": at, "t": fuse, "fuse": fuse, "id": _count("erupcion"), "hit": false}, true)
		_lay_blot(c["mark"], at, boss.eru_radius)
		(c["tube"] as Node3D).visible = false
		return c
	return {}


func _tick_columns(delta: float, p: Vector3) -> void:
	for c in _columns:
		if not c["on"]:
			continue
		var at: Vector3 = c["p"]
		c["t"] = float(c["t"]) - delta
		var t: float = c["t"]
		if t > 0.0:
			_param(c["mark"], {"clock": clock, "fill": 0.75 * (1.0 - t / float(c["fuse"]))})
			continue
		var tube: MeshInstance3D = c["tube"]
		if not tube.visible:
			tube.visible = true
			Sfx.play("guard_erupt", randf_range(0.9, 1.15), -4.0)
			_burst(at + Vector3(0, 0.4, 0), 4, 9.0)
		var k := clampf(-t / COLUMN_TIME, 0.0, 1.0)
		var h := boss.eru_height * sin(minf(k * 1.6, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.7, 1.0, k))
		tube.global_transform = Transform3D(Basis.from_scale(Vector3(boss.eru_radius * 0.9, maxf(h, 0.05), boss.eru_radius * 0.9)), at)
		_param(c["mark"], {"clock": clock, "fill": 0.97, "warn": 0.0, "fade": 1.0 - k})
		if not c["hit"] and k < 0.6 and _flat(p, at) < boss.eru_radius + 0.1 and p.y - at.y < h and p.y - at.y > -1.5:
			c["hit"] = true
			boss._hit_player("erupcion", boss.eru_damage)
		if k >= 1.0:
			_off(c, ["mark", "tube"])


# ------------------------------------------------------------------ 8: minas tóxicas

func mine(from: Vector3, at: Vector3, life: float) -> Dictionary:
	for m in _mines:
		if m["on"]:
			continue
		m.merge({"on": true, "p": at, "from": from, "fly": 0.8, "life": life, "fuse": -1.0, "id": _count("minas")}, true)
		_lay_blot(m["mark"], at, boss.mine_trigger)
		(m["sac"] as Node3D).visible = true
		(m["core"] as Node3D).visible = true
		return m
	return {}


func _tick_mines(delta: float, p: Vector3) -> void:
	for m in _mines:
		if not m["on"]:
			continue
		var at: Vector3 = m["p"]
		var sac: Node3D = m["sac"]
		var core: Node3D = m["core"]
		if float(m["fly"]) > 0.0:
			m["fly"] = float(m["fly"]) - delta
			var k := clampf(1.0 - float(m["fly"]) / 0.8, 0.0, 1.0)
			var q := (m["from"] as Vector3).lerp(at, k) + Vector3(0, sin(k * PI) * 3.5, 0)
			sac.global_transform = Transform3D(Basis(Vector3.RIGHT, k * TAU), q)
			core.global_transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 0.3, 0))
			_param(m["mark"], {"clock": clock})
			if float(m["fly"]) <= 0.0:
				Sfx.play("guard_splash", 1.4, -8.0)
			continue
		m["life"] = float(m["life"]) - delta
		# se enciende si te acercas o cuando se le acaba el tiempo; luego hay `mine_fuse` para apartarse
		if float(m["fuse"]) < 0.0 and (float(m["life"]) <= 0.0 or _flat(p, at) < boss.mine_trigger and absf(p.y - at.y) < 2.5):
			m["fuse"] = boss.mine_fuse
			Sfx.play("guard_mine", 1.0, 0.0)
			_lay_blot(m["mark"], at, boss.mine_blast)
		var beat := 1.0 + 0.07 * sin(clock * 5.0 + at.x)
		if float(m["fuse"]) >= 0.0:
			m["fuse"] = float(m["fuse"]) - delta
			var k := 1.0 - maxf(float(m["fuse"]), 0.0) / boss.mine_fuse
			beat = 1.0 + 0.5 * k + 0.12 * sin(clock * 45.0)
			_param(m["mark"], {"fill": 0.9 * k})
			if float(m["fuse"]) <= 0.0:
				Sfx.play("guard_erupt", 1.3, -1.0)
				_burst(at + Vector3(0, 0.5, 0), 9, 9.0)
				if _flat(p, at) < boss.mine_blast and p.y - at.y < 2.2 and p.y - at.y > -1.5:
					boss._hit_player("minas", boss.mine_damage)
				_off(m, ["mark", "sac", "core"])
				continue
		_param(m["mark"], {"clock": clock, "warn": 0.35 if float(m["fuse"]) < 0.0 else 1.0})
		sac.global_transform = Transform3D(Basis.from_scale(Vector3(beat, 2.0 - beat if beat < 1.2 else beat, beat)), at)
		core.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * beat), at + Vector3(0, 0.3, 0))


# ------------------------------------------------------------------ 9: grietas venenosas

## Grieta desde `from` hacia `dir`: primero la línea roja, luego se abre y suelta veneno un rato.
func crack(from: Vector3, dir: Vector3, length: float, fuse: float, hold: float) -> Dictionary:
	for i in _cracks.size():
		var k := _cracks[i]
		if k["on"]:
			continue
		var xf := Transform3D(Basis.looking_at(dir, Vector3.UP).scaled_local(Vector3(length, 1, length)), Vector3(from.x, floor_y + LIFT, from.z))
		var pts := PackedVector3Array()
		for q: Vector3 in k["shape"]:
			pts.append(xf * q)
		k.merge({"on": true, "pts": pts, "len": length, "w": length * CRACK_ASPECT, "t": fuse, "fuse": fuse, "front": 0.0, "hold": hold, "id": _count("grietas")}, true)
		var n: MeshInstance3D = k["node"]
		n.visible = true
		n.global_transform = xf
		_param(n, {"len": length, "front": 0.0, "warn": 1.0, "fade": 1.0, "crack": 1.0, "flow": 3.0})
		return k
	return {}


func _tick_cracks(delta: float, p: Vector3) -> bool:
	var on := false
	for k in _cracks:
		if not k["on"]:
			continue
		var n: MeshInstance3D = k["node"]
		if float(k["t"]) > 0.0:
			k["t"] = float(k["t"]) - delta
			_param(n, {"clock": clock})
			if float(k["t"]) <= 0.0:
				Sfx.play("guard_crack", randf_range(0.9, 1.1), -5.0)
			continue
		var length: float = k["len"]
		if float(k["front"]) < length + 1.0:
			k["front"] = float(k["front"]) + boss.crack_speed * delta
			var pts: PackedVector3Array = k["pts"]
			if fmod(float(k["front"]), 3.0) < boss.crack_speed * delta:
				_burst(pts[clampi(int(float(k["front"]) / length * 7.0), 0, 7)] + Vector3(0, 0.2, 0), 2, 5.0)
		k["hold"] = float(k["hold"]) - delta
		var f := clampf(float(k["hold"]) / 0.6, 0.0, 1.0)
		_param(n, {"clock": clock, "front": k["front"], "fade": f, "warn": f})
		if f > 0.5 and p.y - floor_y < LOW and p.y - floor_y > -1.0:
			var pts: PackedVector3Array = k["pts"]
			for i in pts.size() - 1:
				if (i + 0.5) / 7.0 * length > float(k["front"]):
					break
				var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(pts[i].x, pts[i].z), Vector2(pts[i + 1].x, pts[i + 1].z))
				if q.distance_to(Vector2(p.x, p.z)) < float(k["w"]) * (1.0 - 0.45 * i / 7.0):
					on = true
		if float(k["hold"]) <= 0.0:
			_off(k, ["node"])
	return on


# ------------------------------------------------------------------ 10: charcos expansivos

func puddle(from: Vector3, at: Vector3, fly: float) -> Dictionary:
	for q in _puddles:
		if q["on"]:
			continue
		q.merge({"on": true, "p": at, "from": from, "fly": fly, "total": fly, "t": 0.0, "id": _count("charcos")}, true)
		_lay_blot(q["mark"], at, boss.pud_radius)      # desde el principio enseña hasta dónde va a crecer
		(q["ball"] as Node3D).visible = true
		return q
	return {}


func _tick_puddles(delta: float, p: Vector3) -> bool:
	var on := false
	for q in _puddles:
		if not q["on"]:
			continue
		var at: Vector3 = q["p"]
		var ball: Node3D = q["ball"]
		if float(q["fly"]) > 0.0:
			q["fly"] = float(q["fly"]) - delta
			var k := clampf(1.0 - float(q["fly"]) / float(q["total"]), 0.0, 1.0)
			ball.global_transform = Transform3D(Basis.from_euler(Vector3(k * 7.0, k * 4.0, 0)), (q["from"] as Vector3).lerp(at, k) + Vector3(0, sin(k * PI) * 4.5, 0))
			_param(q["mark"], {"clock": clock})
			if float(q["fly"]) <= 0.0:
				ball.visible = false
				Sfx.play("guard_splash", 0.8, -3.0)
				_burst(at + Vector3(0, 0.3, 0), 5, 6.0)
				if _flat(p, at) < boss.pud_start + 0.2 and p.y - at.y < 1.6 and p.y - at.y > -1.5:
					boss._hit_player("charcos", boss.pud_damage)
			continue
		q["t"] = float(q["t"]) + delta
		var t: float = q["t"]
		var r := lerpf(boss.pud_start, boss.pud_radius, smoothstep(0.0, 1.0, t / boss.pud_grow))
		var f := clampf((boss.pud_time - t) / 0.7, 0.0, 1.0)
		_param(q["mark"], {"clock": clock, "fill": minf(r / boss.pud_radius, 0.985), "warn": 0.4 * (1.0 - minf(t / boss.pud_grow, 1.0)), "fade": f})
		if f > 0.5 and _flat(p, at) < r and p.y - at.y < LOW and p.y - at.y > -1.0:
			on = true
		if f <= 0.0:
			_off(q, ["mark", "ball"])
	return on


# ------------------------------------------------------------------ 11: zona contaminada

func zone(at: Vector3, fuse: float, hold: float) -> void:
	_zone.merge({"on": true, "p": Vector3(at.x, floor_y, at.z), "t": fuse, "fuse": fuse, "hold": hold, "id": _count("zona")}, true)
	_lay_blot(_zone["mark"], _zone["p"], boss.zone_radius)
	Sfx.play("guard_gurgle", 0.6, 2.0)


func _tick_zone(delta: float, p: Vector3) -> bool:
	if not _zone["on"]:
		return false
	var at: Vector3 = _zone["p"]
	if float(_zone["t"]) > 0.0:
		_zone["t"] = float(_zone["t"]) - delta
		# las burbujas crecen por dentro mientras avisa: cuando llegan al borde, quema
		_param(_zone["mark"], {"clock": clock, "fill": 0.0})
		if float(_zone["t"]) <= 0.0:
			Sfx.play("guard_flood", 1.1, 0.0)
		elif fmod(float(_zone["t"]), 0.25) < delta:
			_burst(at + Vector3(randf_range(-1, 1), 0.02, randf_range(-1, 1)) * boss.zone_radius * 0.6 + Vector3(0, 0.2, 0), 2, 4.0)
		return false
	_zone["hold"] = float(_zone["hold"]) - delta
	_zone["t"] = float(_zone["t"]) - delta
	var grow := clampf(-float(_zone["t"]) / 0.35, 0.0, 1.0)
	var f := clampf(float(_zone["hold"]) / 0.9, 0.0, 1.0)
	_param(_zone["mark"], {"clock": clock, "fill": 0.985 * grow, "warn": 0.0, "fade": f})
	if float(_zone["hold"]) <= 0.0:
		_off(_zone, ["mark"])
		return false
	return f > 0.5 and _flat(p, at) < boss.zone_radius * grow and p.y - floor_y < LOW and p.y - floor_y > -1.0


# ------------------------------------------------------------------ 12: río tóxico

func river(a: Vector3, b: Vector3, fuse: float, hold: float) -> void:
	a.y = floor_y
	b.y = floor_y
	var d := b - a
	_river.merge({"on": true, "a": a, "b": b, "len": d.length(), "t": fuse, "hold": hold, "front": 0.0, "id": _count("rio")}, true)
	_lay_strip(_river["node"], a, d.normalized(), d.length(), boss.river_width)
	_param(_river["node"], {"flow": 9.0})
	Sfx.play("guard_flood", 0.8, 0.0)


func _tick_river(delta: float, p: Vector3) -> bool:
	if not _river["on"]:
		return false
	var n: MeshInstance3D = _river["node"]
	if float(_river["t"]) > 0.0:
		_river["t"] = float(_river["t"]) - delta
		_param(n, {"clock": clock})
		if float(_river["t"]) <= 0.0:
			Sfx.play("guard_flood", 1.2, 3.0)
		return false
	_river["front"] = float(_river["front"]) + boss.river_speed * delta
	_river["hold"] = float(_river["hold"]) - delta
	var f := clampf(float(_river["hold"]) / 0.8, 0.0, 1.0)
	_param(n, {"clock": clock, "front": _river["front"], "fade": f, "warn": f})
	var a: Vector3 = _river["a"]
	var dir := ((_river["b"] as Vector3) - a).normalized()
	if float(_river["front"]) < float(_river["len"]):
		_burst(a + dir * float(_river["front"]) + Vector3(0, 0.3, 0), 1, 6.0)
	if float(_river["hold"]) <= 0.0:
		_off(_river, ["node"])
		return false
	var rel := p - a
	return f > 0.5 and rel.dot(dir) > 0.0 and rel.dot(dir) < minf(_river["front"], _river["len"]) and absf(rel.dot(dir.cross(Vector3.UP))) < boss.river_width * 0.46 and p.y - floor_y < LOW and p.y - floor_y > -1.0


# ------------------------------------------------------------------ 13: anillo venenoso

## Alrededor de `at`, con la salida hacia `gap`. El centro no se mueve aunque te muevas tú.
func ring(at: Vector3, gap: Vector3, fuse: float) -> void:
	gap.y = 0.0
	_ring.merge({"on": true, "p": Vector3(at.x, floor_y, at.z), "dir": gap.normalized(), "t": fuse, "r": boss.ring_radius, "left": fuse + boss.ring_time, "id": _count("anillo"), "hit": 0.0}, true)
	Sfx.play("guard_ring", 1.0, 0.0)


func _tick_ring(delta: float, p: Vector3) -> void:
	if not _ring["on"]:
		return
	var at: Vector3 = _ring["p"]
	var wall: MeshInstance3D = _ring["wall"]
	var ex: MeshInstance3D = _ring["exit"]
	_ring["left"] = float(_ring["left"]) - delta
	_ring["hit"] = maxf(float(_ring["hit"]) - delta, 0.0)
	var warming := float(_ring["t"]) > 0.0
	if warming:
		_ring["t"] = float(_ring["t"]) - delta
	else:
		_ring["r"] = move_toward(float(_ring["r"]), boss.ring_end, (boss.ring_radius - boss.ring_end) / boss.ring_time * delta)
	var r: float = _ring["r"]
	var h := 0.55 if warming else 1.6
	var b := Basis.looking_at(_ring["dir"], Vector3.UP)
	wall.visible = true
	wall.global_transform = Transform3D(b.scaled_local(Vector3(r, h, r)), at)
	_param(wall, {"clock": clock, "hot": 1.0 if warming else 0.0, "fade": 1.0})
	ex.visible = fmod(clock, 0.5) < 0.38
	var w := 3.4
	ex.global_transform = Transform3D(b.scaled_local(Vector3(w, 1, 4.0)), at + (_ring["dir"] as Vector3) * r + Vector3(0, LIFT + 0.03, 0))
	if not warming and float(_ring["hit"]) <= 0.0 and p.y - floor_y < WALL_LOW and p.y - floor_y > -1.0:
		var to := Vector3(p.x - at.x, 0, p.z - at.z)
		var out := rad_to_deg((_ring["dir"] as Vector3).angle_to(to.normalized())) < RING_GAP * 0.5 if to.length() > 0.1 else false
		if absf(to.length() - r) < 0.45 and not out:
			_ring["hit"] = 1.0
			boss._hit_player("anillo", boss.ring_damage)
	if float(_ring["left"]) <= 0.0:
		_burst(at + Vector3(0, 0.5, 0), 14, 10.0)
		Sfx.play("guard_erupt", 0.8, 0.0)
		if _flat(p, at) < boss.ring_end + 0.3 and p.y - floor_y < 2.5 and p.y - floor_y > -1.0:
			boss._hit_player("anillo", boss.ring_damage)
		_off(_ring, ["wall", "exit"])


# ------------------------------------------------------------------ 14: oleada venenosa

## Carriles paralelos que avanzan desde `from`. `skip`: el carril que no lleva ola (hueco seguro).
## `lengths`: hasta dónde llega cada uno.
func wave(from: Vector3, dir: Vector3, fuse: float, skip: int, lengths: Array) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	_wave.merge({"on": true, "at": from, "dir": dir, "t": fuse, "fuse": fuse, "d": 0.0, "far": 0.0, "hit": false, "id": _count("oleada")}, true)
	var lanes: Array = _wave["lanes"]
	for i in lanes.size():
		var l: Dictionary = lanes[i]
		l["on"] = i != skip and float(lengths[i]) > 3.0
		if not l["on"]:
			continue
		var a := from + side * (i - (WAVE_LANES - 1) * 0.5) * boss.wave_lane
		a.y = floor_y
		l["a"] = a
		l["len"] = lengths[i]
		_wave["far"] = maxf(_wave["far"], lengths[i])
		_lay_strip(l["strip"], a, dir, lengths[i], boss.wave_lane * 0.96)
	Sfx.play("guard_wave", 0.8, 2.0)


func _tick_wave(delta: float, p: Vector3) -> void:
	if not _wave["on"]:
		return
	var dir: Vector3 = _wave["dir"]
	var side := dir.cross(Vector3.UP).normalized()
	var warming := float(_wave["t"]) > 0.0
	if warming:
		_wave["t"] = float(_wave["t"]) - delta
		if float(_wave["t"]) <= 0.0:
			Sfx.play("guard_wave", 1.1, 4.0)
	else:
		_wave["d"] = float(_wave["d"]) + boss.wave_speed * delta
	var d: float = _wave["d"]
	var k := 1.0 - maxf(float(_wave["t"]), 0.0) / float(_wave["fuse"])
	for l: Dictionary in _wave["lanes"]:
		if not l["on"]:
			continue
		var wall: MeshInstance3D = l["wall"]
		var a: Vector3 = l["a"]
		var end := clampf((float(l["len"]) - d) / 2.0, 0.0, 1.0)
		wall.visible = true
		wall.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled_local(Vector3(boss.wave_lane, lerpf(0.4, 1.5, k) * maxf(end, 0.02), 1.6)), a + dir * d)
		_param(wall, {"clock": clock, "rep": 3.0, "fade": 1.0})
		_param(l["strip"], {"clock": clock, "fade": 1.0 if warming else 0.55})
		if d >= float(l["len"]):
			_off(l, ["wall", "strip"])
			continue
		if warming or _wave["hit"] or p.y - floor_y > 1.0 or p.y - floor_y < -1.0:
			continue
		var rel := p - a
		if absf(rel.dot(side)) < boss.wave_lane * 0.5 and absf(rel.dot(dir) - d) < 0.75:
			_wave["hit"] = true
			boss._hit_player("oleada", boss.wave_damage, true)
	if not warming and d >= float(_wave["far"]):
		_wave["on"] = false


# ------------------------------------------------------------------ 6: impacto del salto

## Marca donde va a caer; land() suelta el golpe y la onda baja que se salta.
func landing(at: Vector3, fuse: float) -> void:
	_shock.merge({"on": true, "p": at, "t": fuse, "fuse": fuse, "r": 0.0, "hit": false, "id": _count("salto")}, true)
	_lay_blot(_shock["mark"], at, boss.salto_radius)
	(_shock["ring"] as Node3D).visible = false


func land() -> void:
	var at: Vector3 = _shock["p"]
	var p := boss.player.global_position
	_shock["t"] = 0.0
	_shock["r"] = 1.0          # nace bajo sus pies: da tiempo a saltarla
	Sfx.play("stomp", 0.7, 4.0)
	boss.player.add_shake(0.45 * clampf(1.0 - _flat(p, at) / 25.0, 0.2, 1.0))
	for i in 5:
		_burst(at + Vector3(sin(i * TAU / 5.0) * 2.0, 0.3, cos(i * TAU / 5.0) * 2.0), 3, 9.0)
	(_shock["mark"] as Node3D).visible = false
	(_shock["ring"] as Node3D).visible = true
	if _flat(p, at) < boss.salto_radius and p.y - at.y < 2.0 and p.y - at.y > -1.5:
		_shock["hit"] = true
		boss._hit_player("salto", boss.salto_damage[boss.phase - 1])
		# te aparta: que no te quedes metido debajo de él
		var away := Vector3(p.x - at.x, 0, p.z - at.z)
		boss.player.apply_impulse((away.normalized() if away.length() > 0.2 else -boss._fwd()) * 11.0 + Vector3(0, 5, 0))


func _tick_shock(delta: float, p: Vector3) -> void:
	if not _shock["on"]:
		return
	var at: Vector3 = _shock["p"]
	if float(_shock["t"]) > 0.0:
		_shock["t"] = maxf(float(_shock["t"]) - delta, 0.001)      # el golpe lo da land()
		_param(_shock["mark"], {"clock": clock, "fill": 0.9 * (1.0 - float(_shock["t"]) / float(_shock["fuse"]))})
		return
	_shock["r"] = float(_shock["r"]) + boss.onda_speed * delta
	var r: float = _shock["r"]
	(_shock["ring"] as Node3D).global_transform = Transform3D(Basis.from_scale(Vector3(r, 6.0 * (1.0 - r / (boss.onda_radius * 1.15)), r)), at + Vector3(0, 0.15, 0))
	if not _shock["hit"] and absf(_flat(p, at) - r) < 0.5 and p.y - at.y < LOW and p.y - at.y > -1.0:
		_shock["hit"] = true
		boss._hit_player("onda", boss.onda_damage)
	if r >= boss.onda_radius:
		_off(_shock, ["mark", "ring"])


# ------------------------------------------------------------------ bucle

## Avanza todo. Devuelve true si el jugador está pisando veneno de los que queman poco a poco
## (el daño lo pone el jefe, una sola vez aunque pises varios).
func tick(delta: float) -> bool:
	clock += delta
	_wall_mat.set_shader_parameter("clock", clock)
	var p := boss.player.global_position
	_tick_columns(delta, p)
	_tick_mines(delta, p)
	_tick_ring(delta, p)
	_tick_wave(delta, p)
	_tick_shock(delta, p)
	var on := _tick_cracks(delta, p)
	on = _tick_puddles(delta, p) or on
	on = _tick_zone(delta, p) or on
	on = _tick_river(delta, p) or on
	return on


func cancel(h: Dictionary) -> void:
	if h.is_empty():
		return
	for k: String in ["mark", "tube", "sac", "core", "ball", "node"]:
		if h.has(k):
			(h[k] as Node3D).visible = false
	h["on"] = false


func clear() -> void:
	for list: Array in [_columns, _mines, _cracks, _puddles]:
		for h: Dictionary in list:
			cancel(h)
	_off(_zone, ["mark"])
	_off(_river, ["node"])
	_off(_ring, ["wall", "exit"])
	_wave["on"] = false
	for l: Dictionary in _wave["lanes"]:
		_off(l, ["wall", "strip"])
	_off(_shock, ["mark", "ring"])
