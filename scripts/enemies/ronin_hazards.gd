class_name RoninHazards
extends Node3D
## Todo lo que el Ronin carmesí deja en la arena: cortes que explotan, lunas de energía, cuchillas
## que salen del suelo, círculos de ejecución, el Juicio carmesí y el río de sangre.
##
## Reservas fijas creadas al aparecer el jefe: en combate no nace ni muere ningún nodo. Cada peligro
## tiene su aviso (franja o anillo rojo en el suelo) desde que se marca hasta que hace daño, y nada
## sigue al jugador una vez marcado. Lo que ya está marcado continúa aunque el jefe cambie de ataque.

const MAX_LINES := 14
const MAX_MOONS := 6
const MAX_BLADES := 72
const FX_FAR := 32.0              # más lejos no salen partículas
const LIFT := 0.13                # las tarimas sobresalen 8 cm del suelo que se pisa
const BURST_TIME := 0.24
const MOON_HEIGHT := 0.95         # altura de las lunas horizontales: se saltan o se pasan deslizándose
const MOON_LENGTH := 4.6
const BLADE_GAP := 1.5
const BLADE_SPEED := 34.0
const BLADE_HOLD := 0.38

const SHEET := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float life = 1.0;
void fragment() {
	float h = 1.0 - UV.y;
	float rag = 0.5 + 0.5 * sin(UV.x * 61.0 + sin(UV.x * 23.0) * 3.0);
	float core = smoothstep(life * (0.75 + 0.5 * rag), 0.0, h);
	float ends = smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
	float k = core * ends * life;
	ALBEDO = mix(vec3(0.9, 0.0, 0.02), vec3(1.0, 0.75, 0.7), k * k * 0.8);
	ALPHA = k;
}"

const RIVER := "shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float front = 0.0;   // hasta dónde ha llegado la corriente, en metros
uniform float danger = 0.0;  // 0 = sangre quieta, 1 = corriente que hace daño
uniform float warn = 0.0;    // el cauce marcado antes de que llegue
uniform float fade = 1.0;
uniform float clock = 0.0;
void fragment() {
	float d = UV.y;
	float x = abs(UV.x * 2.0 - 1.0);
	float speed = mix(0.25, 9.0, danger);
	float wob = sin(d * 1.7 + clock * danger * 3.0) * 0.05 + sin(d * 4.3 - clock * danger * 5.0) * 0.03;
	float edge = 0.9 + wob;
	float body = 1.0 - smoothstep(edge - 0.06, edge, x);
	float head = 1.0 - smoothstep(front - 0.7, front, d + x * x * 1.6);
	float s = d - clock * speed;
	float streak = sin(s * 1.9 + sin(UV.x * 9.0 + s * 0.6) * 1.8) * 0.5 + 0.5;
	streak *= sin(UV.x * 24.0 + sin(s * 0.8) * 2.0) * 0.5 + 0.5;
	float foam = smoothstep(edge - 0.2, edge - 0.05, x);
	float on = body * head;
	vec3 blood = mix(vec3(0.2, 0.0, 0.006), vec3(0.62 + 0.38 * danger, 0.01, 0.02), streak * (0.35 + 0.65 * danger));
	blood = mix(blood, vec3(1.0, 0.45, 0.3), foam * danger);
	// crestas claras que corren con la corriente: de lejos se ve que quema y hacia donde va
	float crest = smoothstep(0.78, 0.95, fract((s + x * 1.4) * 0.3)) * step(x, 0.8);
	blood = mix(blood, vec3(1.0, 0.5, 0.36), crest * danger * 0.8);
	// aviso: bordes encendidos y flechas que corren hacia donde irá la corriente
	float rim = smoothstep(0.84, 0.88, x) * (1.0 - smoothstep(0.96, 1.0, x));
	float arrow = step(0.55, fract((d + x * 1.6) * 0.28 - clock * 1.7)) * step(x, 0.62);
	float w = warn * max(rim, arrow * 0.45) * (1.0 - on);
	ALBEDO = mix(vec3(1.0, 0.12, 0.05), blood, on);
	EMISSION = ALBEDO * (w * 1.2 + on * danger * (0.55 + foam * 0.9 + streak * 0.4 + crest * 0.5));
	ROUGHNESS = mix(0.5, 0.12, on);
	SPECULAR = 0.6;
	ALPHA = max(on * 0.96, w * 0.75) * fade;
}"

enum River { NONE, REST, WARN, FLOW, DRY }

static var _shaders: Dictionary = {}

var boss: RoninCarmesi
var floor_y := 0.0
var rect := Rect2()               # suelo del combate (x, z): el río lo cruza de lado a lado
var stats := {"lines": 0, "moons": 0, "blades": 0, "circles": 0, "judgements": 0, "rivers": 0}

var _lines: Array[Dictionary] = []
var _moons: Array[Dictionary] = []
var _rows: Array[Dictionary] = []         # hileras de cuchillas
var _blades: MultiMesh
var _blade_node: MultiMeshInstance3D
var _circles: Array[Dictionary] = []
var _judge: Dictionary = {}
var _strips: Array[MeshInstance3D] = []   # avisos de las hileras de cuchillas
var _hit := {}                            # golpes que ya han hecho daño
var _group := 0

# río
var river := River.NONE
var river_width := 5.0
var river_t := 0.0
var river_len := 0.0
var _r_node: MeshInstance3D
var _r_mat: ShaderMaterial
var _r_pts := PackedVector3Array()
var _r_front := 0.0
var _r_speed := 20.0
var _r_hold := 5.0
var _r_warn := 1.5
var _r_tick := 0.0
var _r_wet := 0.0
var _r_awake := false             # la primera vez es la sangre que ya estaba en el suelo

static var _hot: StandardMaterial3D
static var _wire: StandardMaterial3D
static var _moon_mat: StandardMaterial3D
static var _disc: StandardMaterial3D
static var _moon_mesh: ArrayMesh


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var warn := Enemy._warn_material()
	if _hot == null:
		_hot = _add_mat(Color(1.0, 0.16, 0.1, 0.8))
		_wire = _add_mat(Color(1.0, 0.1, 0.08, 1.0))
		_moon_mat = StandardMaterial3D.new()
		_moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_moon_mat.albedo_color = Color(1.0, 0.07, 0.07)
		_disc = _add_mat(Color(0.5, 0.0, 0.01, 0.35))
		_moon_mesh = _crescent()
	var unit := Enemy.box(Vector3.ONE)
	for i in MAX_LINES:
		var burst := _node(_quad(), _sheet_mat())
		_lines.append({"on": false, "strip": _node(unit, warn), "wire": _node(unit, _wire), "burst": burst})
	for i in MAX_MOONS:
		_moons.append({"on": false, "node": _node(_moon_mesh, _moon_mat), "strip": _node(unit, _disc)})
	for i in 7:
		_strips.append(_node(unit, warn))
	for i in 2:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.965
		ring.outer_radius = 1.0
		ring.rings = 40
		ring.ring_segments = 4
		_circles.append({"on": false, "ring": _node(ring, _hot), "disc": _node(Enemy.cylinder(1.0, 1.0, 0.02, 28), warn), "wave": _node(_quad(), _sheet_mat()), "side": _node(unit, _wire)})
	_judge = {"on": false, "strip": _node(unit, warn), "wall_a": _node(_quad(), _sheet_mat()), "wall_b": _node(_quad(), _sheet_mat()), "scar": _node(unit, _hot)}
	_blades = MultiMesh.new()
	_blades.transform_format = MultiMesh.TRANSFORM_3D
	_blades.mesh = LowPoly.spike(0.3, 2.7, 4, 0.6)
	_blades.instance_count = MAX_BLADES
	_blades.visible_instance_count = 0
	_blade_node = MultiMeshInstance3D.new()
	_blade_node.multimesh = _blades
	_blade_node.material_override = _moon_mat
	_blade_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blade_node.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 300, 1000))
	add_child(_blade_node)
	_r_mat = ShaderMaterial.new()
	_r_mat.shader = _shader(RIVER)
	_r_node = _node(null, _r_mat)


static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


static func _sheet_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(SHEET)
	return m


static func _add_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


func _node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Lámina vertical de 1x1 m: x a lo largo, y hacia arriba desde el suelo.
static func _quad() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset = Vector3(0, 0.5, 0)
	return q


## Media luna que avanza hacia -z, larga en x. Con cuerpo: se ve también de canto.
static func _crescent() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var rows: Array = []
	for i in n + 1:
		var a := lerpf(-1.15, 1.15, float(i) / n)
		var r := MOON_LENGTH * 0.5 / sin(1.15)
		var c := Vector3(sin(a) * r, 0, -cos(a) * r + r * 0.7)
		var out := Vector3(sin(a), 0, -cos(a))
		var k := cos(a / 1.15 * PI * 0.5)
		rows.append([c + out * 0.12, c + Vector3(0, 0.13 * k + 0.01, 0) - out * 0.1 * k, c - out * 0.62 * k, c - Vector3(0, 0.13 * k + 0.01, 0) - out * 0.1 * k])
	for i in n:
		for j in 4:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][(j + 1) % 4]
			var c: Vector3 = rows[i + 1][(j + 1) % 4]
			var d: Vector3 = rows[i + 1][j]
			for v: Vector3 in [a, b, c, a, c, d, a, c, b, a, d, c]:
				st.add_vertex(v)
	return st.commit()


# ------------------------------------------------------------------ utilidades

func new_group() -> int:
	_group += 1
	return _group


func _near(p: Vector3) -> bool:
	return boss.player.global_position.distance_to(p) < FX_FAR


func _burst(p: Vector3, n: int, speed: float) -> void:
	if Fx.instance and _near(p):
		Fx.instance.burst(p, Color(1.0, 0.1, 0.08), n, speed)


## Franja en el suelo entre dos puntos.
func _lay(mi: MeshInstance3D, a: Vector3, b: Vector3, w: float, y := LIFT, h := 0.02) -> void:
	var d := b - a
	d.y = 0.0
	var l := d.length()
	if l < 0.05:
		mi.visible = false
		return
	mi.visible = true
	mi.global_transform = Transform3D(Basis.looking_at(d / l, Vector3.UP) * Basis.from_scale(Vector3(w, h, l)), Vector3((a.x + b.x) * 0.5, floor_y + y, (a.z + b.z) * 0.5))


## Lámina vertical entre dos puntos.
func _stand(mi: MeshInstance3D, a: Vector3, b: Vector3, h: float) -> void:
	var d := b - a
	d.y = 0.0
	var l := maxf(d.length(), 0.05)
	var x := d / l
	mi.visible = true
	mi.global_transform = Transform3D(Basis(x * l, Vector3.UP * h, x.cross(Vector3.UP)), Vector3((a.x + b.x) * 0.5, floor_y + 0.05, (a.z + b.z) * 0.5))


## (a lo largo, al lado) del jugador respecto a una recta en el suelo.
func _along(a: Vector3, dir: Vector3) -> Vector2:
	var r := boss.player.global_position - a
	return Vector2(r.x * dir.x + r.z * dir.z, r.x * -dir.z + r.z * dir.x)


func _height() -> float:
	return boss.player.global_position.y - floor_y


func _strike(name: String, dmg: float, from: Vector3, group: int) -> bool:
	if _hit.has(group):
		return false
	if boss.hurt_player(name, dmg, from):
		_hit[group] = true
		return true
	return false


## Hasta el borde de la arena en esa dirección (como mucho `far`).
func reach(from: Vector3, dir: Vector3, far: float) -> float:
	if rect.size != Vector2.ZERO and rect.has_point(Vector2(from.x, from.z)):
		var t := far
		if absf(dir.x) > 0.001:
			t = minf(t, ((rect.end.x if dir.x > 0.0 else rect.position.x) - from.x) / dir.x)
		if absf(dir.z) > 0.001:
			t = minf(t, ((rect.end.y if dir.z > 0.0 else rect.position.y) - from.z) / dir.z)
		return maxf(t, 2.0)
	var up := Vector3(0, 1.0, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, from + up + dir * far, WeaponController.LAYER_WORLD))
	return far if hit.is_empty() else from.distance_to(hit["position"])


## Segundos que faltan para que termine lo que está marcado (el río no cuenta).
func pending() -> float:
	var t := 0.0
	for l in _lines:
		if l["on"] and not l["burst_on"]:
			t = maxf(t, l["t"])
	for r in _rows:
		t = maxf(t, float(r["t"]) + maxf(float(r["len"]) - float(r["d"]), 0.0) / BLADE_SPEED)
	for c in _circles:
		if c["on"]:
			t = maxf(t, float(c["t"]) + float(c["left"]))
	for m in _moons:
		if m["on"]:
			t = maxf(t, minf(float(m["left"]), 0.6))
	if _judge["on"] and not _judge["done"]:
		t = maxf(t, _judge["t"])
	return t


func active() -> int:
	var n := _rows.size() + int(_judge["on"])
	for list: Array in [_lines, _moons, _circles]:
		for h: Dictionary in list:
			n += int(h["on"])
	return n


# ------------------------------------------------------------------ 1 y 6: cortes que explotan

## Corte rojo entre dos puntos: explota al pasar `fuse` segundos.
func line(a: Vector3, b: Vector3, w: float, fuse: float, dmg: float, name: String, group := -1) -> void:
	for l in _lines:
		if l["on"]:
			continue
		l.merge({"on": true, "a": a, "b": b, "w": w, "t": fuse, "fuse": fuse, "dmg": dmg, "name": name, "burst_on": false, "group": group if group >= 0 else new_group()}, true)
		stats["lines"] += 1
		(l["strip"] as MeshInstance3D).material_override = Enemy._warn_material()
		_lay(l["strip"], a, b, w)
		_lay(l["wire"], a, b, 0.07, 1.15, 0.07)
		(l["burst"] as Node3D).visible = false
		return


func _tick_lines(delta: float) -> void:
	for l in _lines:
		if not l["on"]:
			continue
		l["t"] = float(l["t"]) - delta
		var t: float = l["t"]
		var a: Vector3 = l["a"]
		var b: Vector3 = l["b"]
		if not l["burst_on"]:
			if t < 0.13:
				(l["strip"] as MeshInstance3D).material_override = _hot
			var k := 1.0 - clampf(t / maxf(l["fuse"], 0.01), 0.0, 1.0)
			_lay(l["wire"], a, b, 0.05 + 0.14 * k, 1.15, 0.05 + 0.14 * k)
			if t > 0.0:
				continue
			l["burst_on"] = true
			l["t"] = BURST_TIME
			(l["wire"] as Node3D).visible = false
			Sfx.play("ronin_burst", randf_range(0.95, 1.15), -3.0)
			var dir := (b - a)
			dir.y = 0.0
			var length := dir.length()
			dir /= maxf(length, 0.01)
			for i in 3:
				_burst(a.lerp(b, (i + 0.5) / 3.0) + Vector3(0, 0.8, 0), 3, 7.0)
			var at := _along(a, dir)
			if at.x > -0.3 and at.x < length + 0.3 and absf(at.y) < float(l["w"]) * 0.5 + 0.2 and _height() < 2.1 and _height() > -1.5:
				_strike(l["name"], l["dmg"], a.lerp(b, clampf(at.x / maxf(length, 0.01), 0.0, 1.0)), l["group"])
			continue
		var f := clampf(t / BURST_TIME, 0.0, 1.0)
		_stand(l["burst"], a, b, 2.6)
		((l["burst"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("life", f)
		_lay(l["strip"], a, b, float(l["w"]) * f)
		if t <= 0.0:
			_off(l, ["strip", "wire", "burst"])


func _off(h: Dictionary, nodes: Array) -> void:
	h["on"] = false
	for n: String in nodes:
		(h[n] as Node3D).visible = false


# ------------------------------------------------------------------ 2: lunas sangrientas

## roll: 0 = horizontal (se salta o se pasa deslizándose), PI/2 = vertical, en medio = diagonal.
func moon(from: Vector3, dir: Vector3, roll: float, speed: float, dmg: float) -> void:
	for m in _moons:
		if m["on"]:
			continue
		dir.y = 0.0
		dir = dir.normalized()
		var flat := absf(sin(roll)) < 0.2
		var pos := Vector3(from.x, floor_y + (MOON_HEIGHT if flat else 1.5), from.z)
		m.merge({"on": true, "pos": pos, "dir": dir, "roll": roll, "speed": speed, "dmg": dmg, "left": 46.0 / speed, "group": new_group()}, true)
		stats["moons"] += 1
		_place_moon(m)
		return


func _place_moon(m: Dictionary) -> void:
	var n: Node3D = m["node"]
	n.visible = true
	n.global_transform = Transform3D(Basis.looking_at(m["dir"], Vector3.UP) * Basis(Vector3.BACK, m["roll"]), m["pos"])
	# sombra roja en el suelo: enseña por dónde pasa
	var p: Vector3 = m["pos"]
	var side := (m["dir"] as Vector3).cross(Vector3.UP) * (MOON_LENGTH * 0.5 * maxf(absf(cos(m["roll"])), 0.12))
	_lay(m["strip"], p - side, p + side, 1.1)


func _tick_moons(delta: float) -> void:
	for m in _moons:
		if not m["on"]:
			continue
		var step: float = float(m["speed"]) * delta
		var pos: Vector3 = m["pos"]
		m["left"] = float(m["left"]) - delta
		var next := pos + (m["dir"] as Vector3) * step
		var q := PhysicsRayQueryParameters3D.create(pos, next + (m["dir"] as Vector3) * 0.6, WeaponController.LAYER_WORLD)
		if float(m["left"]) <= 0.0 or not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			_burst(pos, 5, 6.0)
			_off(m, ["node", "strip"])
			continue
		m["pos"] = next
		_place_moon(m)
		if _hit.has(m["group"]):
			continue
		var inv := (m["node"] as Node3D).global_transform.affine_inverse()
		var feet := boss.player.global_position
		for h: float in ([0.2, 0.45] if boss.player.is_sliding else [0.2, 0.7, 1.2, 1.6]):
			var p: Vector3 = inv * (feet + Vector3(0, h, 0))
			if absf(p.x) < MOON_LENGTH * 0.5 + 0.1 and absf(p.y) < 0.42 and p.z > -1.0 - 0.3 and p.z < 0.6 + step:
				_strike("luna", m["dmg"], pos, m["group"])
				break


# ------------------------------------------------------------------ 4: sepultura roja

## Hilera de cuchillas que sale del suelo y avanza. group: un mismo lanzamiento hace daño una vez.
func blades(from: Vector3, dir: Vector3, length: float, w: float, fuse: float, dmg: float, group: int) -> void:
	if _rows.size() >= _strips.size():
		return
	dir.y = 0.0
	stats["blades"] += 1
	var strip: MeshInstance3D = null
	for s in _strips:
		if not s.visible:
			strip = s
			break
	if strip == null:
		return
	dir = dir.normalized()
	strip.material_override = Enemy._warn_material()
	_lay(strip, from, from + dir * length, w)
	_rows.append({"a": from, "dir": dir, "len": length, "w": w, "t": fuse, "d": 0.0, "dmg": dmg, "group": group, "strip": strip})


func _tick_blades(delta: float) -> void:
	var n := 0
	for i in range(_rows.size() - 1, -1, -1):
		var r := _rows[i]
		var a: Vector3 = r["a"]
		var dir: Vector3 = r["dir"]
		if float(r["t"]) > 0.0:
			r["t"] = float(r["t"]) - delta
			if float(r["t"]) < 0.14:
				(r["strip"] as MeshInstance3D).material_override = _hot
			if float(r["t"]) <= 0.0:
				Sfx.play("ronin_blades", randf_range(0.9, 1.1), -2.0)
			continue
		var d := float(r["d"]) + BLADE_SPEED * delta
		r["d"] = d
		var length: float = r["len"]
		var tail := d - BLADE_HOLD * BLADE_SPEED
		var side := dir.cross(Vector3.UP)
		var k := maxi(int(maxf(tail, 0.0) / BLADE_GAP), 0)
		while k * BLADE_GAP < minf(d, length) and n < MAX_BLADES:
			var x := k * BLADE_GAP
			var age := (d - x) / BLADE_SPEED
			var rise := smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(BLADE_HOLD - 0.12, BLADE_HOLD, age))
			var j := sin(k * 12.9 + i * 3.1)
			var at := a + dir * x + side * (j * float(r["w"]) * 0.28)
			var b := Basis(Vector3.UP, atan2(-dir.x, -dir.z) + j * 0.5) * Basis(Vector3.BACK, j * 0.3)
			_blades.set_instance_transform(n, Transform3D(b * Basis.from_scale(Vector3(1, maxf(rise, 0.01), 1) * (0.85 + 0.25 * absf(j))), Vector3(at.x, floor_y - 0.05, at.z)))
			n += 1
			k += 1
		if fmod(d, 4.0) < BLADE_SPEED * delta and d < length:
			_burst(a + dir * d + Vector3(0, 0.3, 0), 2, 6.0)
		var p := _along(a, dir)
		if p.x < minf(d, length) + 0.3 and p.x > maxf(tail, 0.0) and absf(p.y) < float(r["w"]) * 0.5 + 0.15 and _height() < 2.1:
			_strike("sepultura", r["dmg"], a + dir * p.x, r["group"])
		if tail > length:
			(r["strip"] as Node3D).visible = false
			_rows.remove_at(i)
	_blades.visible_instance_count = n


# ------------------------------------------------------------------ 5: círculo de ejecución

## Zona marcada (no se mueve). Al acabar `fuse`, una onda baja la cruza en la dirección `dir`:
## se esquiva saliendo del círculo o saltándola. La barra encendida del borde dice por dónde entra.
func circle(center: Vector3, r: float, fuse: float, dir: Vector3, speed: float, dmg: float) -> void:
	for c in _circles:
		if c["on"]:
			continue
		dir.y = 0.0
		c.merge({"on": true, "c": center, "r": r, "t": fuse, "dir": dir.normalized(), "speed": speed, "d": -r, "left": 2.0 * r / speed, "dmg": dmg, "group": new_group()}, true)
		stats["circles"] += 1
		var at := Vector3(center.x, floor_y + LIFT, center.z)
		(c["ring"] as Node3D).visible = true
		(c["ring"] as Node3D).global_transform = Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), at)
		(c["disc"] as Node3D).visible = true
		(c["disc"] as Node3D).global_transform = Transform3D(Basis.from_scale(Vector3(0.05, 1, 0.05)), at)
		return


func _tick_circles(delta: float) -> void:
	for c in _circles:
		if not c["on"]:
			continue
		var center: Vector3 = c["c"]
		var r: float = c["r"]
		var dir: Vector3 = c["dir"]
		var side := dir.cross(Vector3.UP)
		if float(c["t"]) > 0.0:
			# el disco se llena: cuando llega al borde, sale la onda
			c["fuse"] = maxf(float(c.get("fuse", 0.0)), c["t"])
			c["t"] = float(c["t"]) - delta
			var k := clampf(1.0 - float(c["t"]) / float(c["fuse"]), 0.05, 1.0)
			(c["disc"] as Node3D).scale = Vector3(r * k, 1, r * k)
			var e := center - dir * r
			_lay(c["side"], e - side * 2.6, e + side * 2.6, 0.35, 0.3, 0.35)
			if float(c["t"]) <= 0.0:
				c["fuse"] = 0.0
				(c["side"] as Node3D).visible = false
				Sfx.play("ronin_cut", 0.75, 0.0)
			continue
		var before: float = c["d"]
		var d := before + float(c["speed"]) * delta
		c["d"] = d
		c["left"] = maxf((r - d) / float(c["speed"]), 0.0)
		if d >= r:
			_off(c, ["ring", "disc", "wave", "side"])
			continue
		var half := sqrt(maxf(r * r - d * d, 0.01))
		var m := center + dir * d
		_stand(c["wave"], m - side * half, m + side * half, 1.25)
		((c["wave"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("life", 1.0)
		_burst(m + side * randf_range(-half, half) + Vector3(0, 0.3, 0), 1, 5.0)
		var p := _along(center, dir)
		if p.x > before - 0.4 and p.x < d + 0.4 and absf(p.y) < half and _height() < 0.8 and _height() > -1.0:
			_strike("circulo", c["dmg"], m, c["group"])


# ------------------------------------------------------------------ 8: juicio carmesí

## Mientras carga, la franja gira con él. Queda fija en cuanto deja de llamarse.
func aim_judgement(from: Vector3, dir: Vector3, w: float, far: float, left: float) -> void:
	var l := reach(from, dir, far)
	_judge.merge({"on": true, "a": from, "b": from + dir * l, "dir": dir, "len": l, "w": w, "t": left, "done": false}, true)
	var strip: MeshInstance3D = _judge["strip"]
	strip.material_override = _hot if left < 0.4 and fmod(left, 0.13) < 0.065 else Enemy._warn_material()
	_lay(strip, from, _judge["b"], w)


func cancel_judgement() -> void:
	if _judge["on"] and not _judge["done"]:
		_off(_judge, ["strip", "wall_a", "wall_b", "scar"])


func fire_judgement(dmg: float) -> void:
	stats["judgements"] += 1
	_judge["done"] = true
	_judge["t"] = 0.9
	(_judge["strip"] as Node3D).visible = false
	var a: Vector3 = _judge["a"]
	var b: Vector3 = _judge["b"]
	var dir: Vector3 = _judge["dir"]
	Sfx.play("ronin_judgement", 1.0, 4.0)
	Sfx.play("ronin_cut", 0.5, 2.0)
	boss.player.add_shake(0.6)
	for i in 9:
		_burst(a.lerp(b, (i + 0.5) / 9.0) + Vector3(0, 0.4, 0), 4, 11.0)
	var p := _along(a, dir)
	if p.x > -0.5 and p.x < float(_judge["len"]) + 0.5 and absf(p.y) < float(_judge["w"]) * 0.5 + 0.1 and _height() < 12.0:
		_strike("juicio", dmg, a + dir * p.x, new_group())


func _tick_judge(delta: float) -> void:
	if not _judge["on"] or not _judge["done"]:
		return
	_judge["t"] = float(_judge["t"]) - delta
	var k := clampf(float(_judge["t"]) / 0.9, 0.0, 1.0)
	var a: Vector3 = _judge["a"]
	var b: Vector3 = _judge["b"]
	var side := (_judge["dir"] as Vector3).cross(Vector3.UP) * float(_judge["w"]) * 0.42 * (1.0 - k * 0.8)
	for s: Array in [["wall_a", 1.0], ["wall_b", -1.0]]:
		_stand(_judge[s[0]], a + side * s[1], b + side * s[1], 13.0)
		((_judge[s[0]] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("life", k * k)
	_lay(_judge["scar"], a, b, float(_judge["w"]) * k)
	if k <= 0.0:
		_off(_judge, ["strip", "wall_a", "wall_b", "scar"])


# ------------------------------------------------------------------ 7: río de sangre

## Cauce de A a B, algo ondulado. start: metros más ancho al principio (el charco del que nace).
func _carve(a: Vector3, b: Vector3, w: float, start := 0.0) -> void:
	river_width = w
	var d := b - a
	d.y = 0.0
	river_len = d.length()
	var dir := d / maxf(river_len, 0.01)
	var side := dir.cross(Vector3.UP)
	var n := maxi(int(river_len / 1.6), 4)
	var ph := randf() * TAU
	_r_pts = PackedVector3Array()
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var t := float(i) / n
		var c := a + d * t + side * (sin(t * 7.0 + ph) * 1.1 * smoothstep(0.0, 0.2, t))
		c.y = floor_y + LIFT - 0.02
		_r_pts.append(c)
		var half := w * 0.5 * (1.0 + 0.12 * sin(t * 17.0 + ph)) + start * maxf(1.0 - t * river_len / 5.0, 0.0)
		for s: float in [-1.0, 1.0]:
			v.append(c + side * half * s)
			uv.append(Vector2(0.5 + 0.5 * s, t * river_len))
			nor.append(Vector3.UP)
		if i < n:
			var k := i * 2
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_r_node.mesh = m
	_r_node.visible = true
	_set_river({"front": 0.0, "danger": 0.0, "warn": 0.0, "fade": 1.0})


func _set_river(p: Dictionary) -> void:
	for k: String in p:
		_r_mat.set_shader_parameter(k, p[k])


## La sangre del Samurái: corre por el suelo hasta el borde de la arena y se queda quieta. No hace daño.
func spill(from: Vector3, instant := false) -> void:
	var best := Vector3.RIGHT
	var far := 0.0
	for i in 12:       # hacia donde haya más sitio
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
		var l := reach(from, d, 34.0)
		if l > far:
			far = l
			best = d
	if rect.size != Vector2.ZERO and not rect.has_point(Vector2(from.x, from.z)):
		# ha caído fuera del ruedo (junto al trono): la sangre entra y lo cruza
		var c := Vector3(rect.get_center().x, from.y, rect.get_center().y)
		best = (c - from).normalized()
		far = from.distance_to(c) + reach(c, best, 34.0)
	_carve(from, from + best * far, 4.0, 1.6)
	river = River.REST
	river_t = 0.0
	_r_speed = 13.0
	_r_front = river_len + 2.0 if instant else 0.5


## Empieza a moverse. La primera vez usa el mismo cauce de la cinemática; las demás abre otro que
## cruza la arena cerca del jugador (no justo encima).
func surge(warn: float, hold: float, speed: float, w: float, near: Vector3) -> void:
	stats["rivers"] += 1
	_r_awake = river == River.REST
	if not _r_awake:
		var c := Vector2(near.x, near.z)
		var area := rect if rect.size != Vector2.ZERO else Rect2(c - Vector2(20, 20), Vector2(40, 40))
		var off := randf_range(-5.0, 5.0)       # pasa cerca, a veces por donde estabas
		var lean := randf_range(-6.0, 6.0)
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		if stats["rivers"] % 2 == 0:
			var x := clampf(c.x + off, area.position.x + 5.0, area.end.x - 5.0)
			a = Vector3(clampf(x + lean, area.position.x, area.end.x), floor_y, area.position.y)
			b = Vector3(clampf(x - lean, area.position.x, area.end.x), floor_y, area.end.y)
		else:
			var z := clampf(c.y + off, area.position.y + 5.0, area.end.y - 5.0)
			a = Vector3(area.position.x, floor_y, clampf(z + lean * 0.6, area.position.y, area.end.y))
			b = Vector3(area.end.x, floor_y, clampf(z - lean * 0.6, area.position.y, area.end.y))
		if randf() < 0.5:
			var s := a
			a = b
			b = s
		_carve(a, b, w)
	river = River.WARN
	river_t = 0.0
	_r_front = river_len + 2.0 if _r_awake else 0.0
	_r_warn = warn
	_r_hold = hold
	_r_speed = speed
	Sfx.play("ronin_river", 0.8, 0.0)


func river_dangerous() -> bool:
	return river == River.WARN or river == River.FLOW


## ¿Está ese punto dentro del cauce (con margen)?
func in_river(p: Vector3, margin := 0.0) -> bool:
	if river == River.NONE or river == River.DRY:
		return false
	for i in _r_pts.size() - 1:
		var a := Vector2(_r_pts[i].x, _r_pts[i].z)
		var b := Vector2(_r_pts[i + 1].x, _r_pts[i + 1].z)
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
		if q.distance_to(Vector2(p.x, p.z)) < river_width * 0.45 + margin:
			return i * river_len / (_r_pts.size() - 1) <= _r_front or river == River.WARN
	return false


func _tick_river(delta: float) -> void:
	if river == River.NONE:
		return
	river_t += delta
	_r_mat.set_shader_parameter("clock", river_t)
	match river:
		River.REST:
			if _r_front < river_len + 2.0:
				_r_front += _r_speed * delta * clampf(1.2 - _r_front / river_len, 0.25, 1.0)
				_set_river({"front": _r_front})
		River.WARN:
			var k := clampf(river_t / _r_warn, 0.0, 1.0)
			_set_river({"warn": 0.55 + 0.45 * absf(sin(river_t * 7.0)), "front": _r_front, "danger": k})
			if river_t >= _r_warn:
				river = River.FLOW
				river_t = 0.0
				Sfx.play("ronin_river", 1.1, 3.0)
		River.FLOW:
			_r_front += _r_speed * delta
			_set_river({"front": _r_front, "warn": 0.0 if _r_front > river_len else 1.0, "danger": 1.0})
			_soak(delta)
			if _r_front < river_len:
				var i := clampi(int(_r_front / river_len * (_r_pts.size() - 1)), 0, _r_pts.size() - 1)
				_burst(_r_pts[i] + Vector3(0, 0.3, 0), 1, 6.0)
			if river_t > _r_hold:
				river = River.DRY
				river_t = 0.0
		River.DRY:
			var f := 1.0 - river_t / 0.8
			_set_river({"fade": maxf(f, 0.0), "danger": maxf(f, 0.0)})
			if f <= 0.0:
				river = River.NONE
				_r_node.visible = false


## Daño por tiempo dentro de la corriente. Cruzarla corriendo o saltándola no hace nada.
func _soak(delta: float) -> void:
	_r_tick -= delta
	if _height() < 0.5 and _height() > -1.0 and in_river(boss.player.global_position):
		_r_wet += delta
		if _r_wet > boss.river_grace and _r_tick <= 0.0:
			_r_tick = boss.river_every
			var p := boss.player.global_position
			boss.hurt_player("rio", boss.river_damage, p + Vector3(0, -0.5, 0), true)
			_burst(p + Vector3(0, 0.3, 0), 5, 5.0)
	else:
		_r_wet = 0.0


# ------------------------------------------------------------------ bucle

func _physics_process(delta: float) -> void:
	if boss == null or boss.player == null:
		return
	_tick_river(delta)
	if not boss.alive:
		return
	_tick_lines(delta)
	_tick_moons(delta)
	_tick_blades(delta)
	_tick_circles(delta)
	_tick_judge(delta)


## Quita todo menos el río.
func clear() -> void:
	for l in _lines:
		_off(l, ["strip", "wire", "burst"])
	for m in _moons:
		_off(m, ["node", "strip"])
	for c in _circles:
		_off(c, ["ring", "disc", "wave", "side"])
		c["fuse"] = 0.0
	for r in _rows:
		(r["strip"] as Node3D).visible = false
	_rows.clear()
	_blades.visible_instance_count = 0
	_off(_judge, ["strip", "wall_a", "wall_b", "scar"])


## Al morir él, la corriente se seca.
func dry() -> void:
	if river != River.NONE and river != River.DRY:
		river = River.DRY
		river_t = 0.0
