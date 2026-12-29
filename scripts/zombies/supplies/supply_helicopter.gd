class_name SupplyHelicopter
extends Node3D
## El helicóptero del ejército: llega de un lado al azar con las cajas colgando, se para encima de cada sitio, suelta una y se
## marcha. Es solo presencia: no se le puede disparar, no choca con nada y nunca baja a la altura de la casa.

signal release(at: Vector3)
signal gone

enum { COMING, HOVER, LEAVING }

const ACCEL := 11.0
const SLING := 5.6                  # del vientre a la caja que cuelga
const ROTOR := 7.9
const MAST := Vector3(0, 3.5, -0.4)
const TAIL := Vector3(0.36, 3.75, 9.05)

var stage := COMING
var stops: Array[Vector3] = []
var at_stop := 0
var velocity := Vector3.ZERO
var _loads: Array[Node3D] = []
var _hold := 0.0
var _dropped := false
var _exit := Vector3.ZERO
var _t := 0.0
var _hull: Node3D
var _main: Node3D
var _tail: Node3D
var _beam: SpotLight3D
var _night: Node
var _strobes: Array[MeshInstance3D] = []
var _sound: AudioStreamPlayer3D

static var _body_mesh: ArrayMesh
static var _blades: ArrayMesh
static var _tail_blades: ArrayMesh
static var _blur: ArrayMesh
static var _loop: AudioStreamWAV


func setup(at: Array[Vector3], mats: Dictionary, night: Node = null, from_angle := -1.0) -> void:
	stops = at
	_night = night
	name = "helicoptero"
	_make_model()
	for i in stops.size():
		var box := Node3D.new()
		SupplyCrate.build_box(box, mats)
		_hull.add_child(box)
		box.position = Vector3(0, -SLING - SupplyCrate.SIZE.y - 1.15 * (stops.size() - 1 - i), 0.2)
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var rope := MeshInstance3D.new()
			rope.material_override = LootMesh.mat("rope", Color(0.10, 0.10, 0.09), 0.0, 0.9)
			var from := Vector3(s.x * 0.55, SupplyCrate.SIZE.y - 0.05, s.y * 0.35)
			var to := Vector3(0, -box.position.y - 0.05, 0)
			rope.mesh = Kit.cyl(0.018, 0.018, from.distance_to(to), 5, false)
			rope.transform = Kit.span(from, to)
			box.add_child(rope)
		_loads.append(box)
	var a := from_angle if from_angle >= 0.0 else randf() * TAU
	position = _over(0) + Vector3(cos(a), 0, sin(a)) * SupplyConfig.HELI_FROM + Vector3(0, 9, 0)
	var way := _over(0) - position
	velocity = way.normalized() * SupplyConfig.HELI_SPEED
	rotation.y = atan2(-way.x, -way.z)
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = _rotor_loop()
	_sound.bus = "SFX"
	_sound.unit_size = 34.0
	_sound.max_distance = 260.0
	_sound.volume_db = 2.0
	add_child(_sound)
	if Sfx.enabled:
		_sound.play()


## Dónde tiene que estar para soltar la caja `i`: así cae desde SupplyConfig.HEIGHT.
func _over(i: int) -> Vector3:
	return stops[i] + Vector3(0, SupplyConfig.HEIGHT + SupplyConfig.HELI_HEIGHT, 0)


func _physics_process(delta: float) -> void:
	_t += delta
	var goal := _exit if stage == LEAVING else _over(at_stop)
	var way := goal - global_position
	var want := way.normalized() * minf(SupplyConfig.HELI_SPEED, sqrt(2.0 * ACCEL * 0.75 * way.length())) if stage != LEAVING else way.normalized() * SupplyConfig.HELI_SPEED
	if stage == HOVER:
		want = way * 1.5
		_hold += delta
		if not _dropped and _hold >= SupplyConfig.HELI_HOVER * 0.5:
			_dropped = true
			_loads[at_stop].queue_free()
			release.emit(stops[at_stop])
		if _hold >= SupplyConfig.HELI_HOVER:
			_next()
	elif stage == COMING and way.length() < 1.2 and velocity.length() < 6.0:
		stage = HOVER
		_hold = 0.0
		_dropped = false
	elif stage == LEAVING and way.length() < 12.0:
		gone.emit()
		queue_free()
		return
	var before := velocity
	velocity = velocity.move_toward(want, ACCEL * delta)
	global_position += velocity * delta
	_lean((velocity - before) / delta, delta)


func _next() -> void:
	at_stop += 1
	if at_stop < stops.size():
		stage = COMING
		return
	stage = LEAVING
	var out := Vector2(-global_basis.z.x, -global_basis.z.z).normalized().rotated(randf_range(-0.9, 0.9))
	_exit = global_position + Vector3(out.x, 0.14, out.y) * SupplyConfig.HELI_FROM


## Se inclina hacia donde acelera y mira hacia donde va.
func _lean(push: Vector3, delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 4.0:
		rotation.y = rotate_toward(rotation.y, atan2(-velocity.x, -velocity.z), 1.1 * delta)
	var local := global_basis.inverse() * push
	var fwd := (global_basis.inverse() * velocity).z
	_hull.rotation.x = lerpf(_hull.rotation.x, clampf(local.z * 0.022 + fwd * 0.004, -0.3, 0.3), 2.0 * delta)
	_hull.rotation.z = lerpf(_hull.rotation.z, clampf(-local.x * 0.03, -0.35, 0.35) + 0.015 * sin(_t * 1.3), 2.0 * delta)


func _process(delta: float) -> void:
	_main.rotation.y += 27.0 * delta
	_tail.rotation.x += 41.0 * delta
	for s in _strobes:
		s.visible = fmod(_t, 1.1) < 0.09
	var dark := clampf(float(_night.get("dusk")) * 2.0 - 0.8, 0.0, 1.0) if _night else 0.0
	_beam.visible = dark > 0.05
	if _beam.visible:
		_beam.light_energy = 9.0 * dark
		var to := stops[mini(at_stop, stops.size() - 1)]
		if stage != LEAVING and _beam.global_position.distance_to(to) < 75.0:
			_beam.look_at(to, Vector3.FORWARD if absf(_beam.global_position.x - to.x) + absf(_beam.global_position.z - to.z) < 1.0 else Vector3.UP)
		else:
			_beam.rotation = Vector3(-1.1, 0, 0)


## Segundos que faltan, más o menos, para que suelte la primera caja.
func eta() -> float:
	return 0.0 if stage != COMING else global_position.distance_to(_over(at_stop)) / SupplyConfig.HELI_SPEED + 1.5


# ------------------------------------------------------------------ modelo

func _make_model() -> void:
	if _body_mesh == null:
		_build()
	_hull = Node3D.new()
	add_child(_hull)
	_part(_hull, _body_mesh)
	_main = Node3D.new()
	_main.position = MAST
	_hull.add_child(_main)
	_part(_main, _blades)
	_part(_main, _blur)
	_tail = Node3D.new()
	_tail.position = TAIL
	_hull.add_child(_tail)
	_part(_tail, _tail_blades)
	for l: Array in [[Vector3(-1.2, 1.3, -1.6), Color(1, 0.1, 0.08), false], [Vector3(1.2, 1.3, -1.6), Color(0.1, 1, 0.3), false], [Vector3(0, 0.0, 0.8), Color(1, 0.15, 0.1), true], [Vector3(0, 4.35, 9.35), Color(1, 1, 1), true]]:
		var b := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.15
		ball.height = 0.3
		ball.radial_segments = 8
		ball.rings = 4
		b.mesh = ball
		b.material_override = LootMesh.mat("nav" + str(l[1]), l[1], 0.0, 0.5, 4.0)
		b.position = l[0]
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hull.add_child(b)
		if l[2]:
			_strobes.append(b)
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, -0.1, -3.4)
	_beam.spot_range = 70.0
	_beam.spot_angle = 9.0
	_beam.spot_attenuation = 0.5
	_beam.light_color = Color(0.86, 0.93, 1.0)
	_beam.shadow_enabled = false
	_beam.visible = false
	add_child(_beam)
	_beam.add_child(_ray())


## El haz del foco a la vista: un cono sin luz propia que se apaga hacia el suelo. Así se localiza de noche.
func _ray() -> MeshInstance3D:
	const N := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		for k: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			var a: float = TAU * k[0] / N
			var r := 0.25 if k[1] == 0 else 4.2
			st.set_color(Color(0.8, 0.9, 1.0, 0.3 if k[1] == 0 else 0.0))
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -0.3 if k[1] == 0 else -30.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _part(to: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)


## Sección del fuselaje: un cuadrado de esquinas muy redondas. z, media anchura, y de abajo, y de arriba.
static func _section(s: Array, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mid: float = (float(s[2]) + float(s[3])) * 0.5
	var half: float = (float(s[3]) - float(s[2])) * 0.5
	for i in n:
		var a := TAU * i / n
		var c := cos(a)
		var d := sin(a)
		out.append(Vector3(signf(c) * pow(absf(c), 0.62) * float(s[1]), mid + signf(d) * pow(absf(d), 0.62) * half, s[0]))
	return out


## Une secciones con normales suaves. `glass` decide qué caras son cristal.
## `door` aparta las caras del portón: dos superficies, izquierda y derecha.
static func _loft(st: SurfaceTool, glass_st: SurfaceTool, sections: Array, glass := Callable(), door: Array = []) -> void:
	var n := 24
	var rows: Array = []
	for s: Array in sections:
		rows.append(_section(s, n))
	var nor := func(i: int, k: int) -> Vector3:
		var a: Vector3 = rows[i][(k + 1) % n] - rows[i][(k + n - 1) % n]
		var b: Vector3 = rows[mini(i + 1, rows.size() - 1)][k] - rows[maxi(i - 1, 0)][k]
		return b.cross(a).normalized() * -1.0
	for i in rows.size() - 1:
		for k in n:
			var c := [[i, k], [i, (k + 1) % n], [i + 1, (k + 1) % n], [i + 1, k]]
			var mid := (rows[i][k] + rows[i + 1][(k + 1) % n] as Vector3) * 0.5
			var to := glass_st if glass.is_valid() and glass.call(mid) else st
			if not door.is_empty() and is_equal_approx(float(sections[i][0]), DOOR.x) and absf(mid.x) > 0.95 and mid.y > 0.2 and mid.y < 2.15:
				to = door[0] if mid.x < 0.0 else door[1]
			for j: int in [0, 2, 1, 0, 3, 2]:
				to.set_normal(nor.call(c[j][0], c[j][1]))
				to.add_vertex(rows[c[j][0]][c[j][1]])
	for e: int in [0, rows.size() - 1]:
		for k in range(1, n - 1):
			for j: int in ([0, k, k + 1] if e == 0 else [0, k + 1, k]):
				st.set_normal(Vector3(0, 0, -1 if e == 0 else 1))
				st.add_vertex(rows[e][j])


## Superficie de ala: contorno en el plano (a, b) con un grosor, redondeada en los cantos.
static func _fin(st: SurfaceTool, pts: PackedVector2Array, thick: float, xf: Transform3D) -> void:
	st.append_from(Kit.extrude(pts, thick, "heli%d" % hash(pts)), 0, xf)


## De dónde a dónde va el portón (z).
const DOOR := Vector2(-1.5, 1.6)


static func _build() -> void:
	_body_mesh = make_body()
	_make_blades()


## El fuselaje entero. Con `door`, sale con los portones abiertos y sus caras aparte (TransportHeli).
static func make_body(door: Array = []) -> ArrayMesh:
	var open := not door.is_empty()
	var paint := LootMesh.mat("heli", Color(0.17, 0.19, 0.13), 0.15, 0.62)
	var dark := LootMesh.mat("heli_dark", Color(0.055, 0.057, 0.055), 0.3, 0.55)
	var glass := LootMesh.mat("heli_glass", Color(0.035, 0.05, 0.06), 0.75, 0.08)
	var steel := LootMesh.mat("heli_steel", Color(0.30, 0.31, 0.31), 0.7, 0.4)
	var white := LootMesh.mat("heli_mark", Color(0.62, 0.64, 0.58), 0.0, 0.7)
	var p := SurfaceTool.new()
	var g := SurfaceTool.new()
	var d := SurfaceTool.new()
	var s := SurfaceTool.new()
	var w := SurfaceTool.new()
	for x: SurfaceTool in [p, g, d, s, w]:
		x.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fuselaje, con el morro acristalado, y la cola que se afila.
	_loft(p, g, [[-5.45, 0.22, 0.62, 0.92], [-5.25, 0.55, 0.36, 1.12], [-4.75, 0.86, 0.16, 1.36], [-4.25, 1.0, 0.07, 1.58], [-4.1, 1.02, 0.06, 1.66], [-3.55, 1.09, 0.02, 2.05], [-3.05, 1.13, 0.0, 2.3],
		[-2.9, 1.14, 0.0, 2.33], [-1.5, 1.18, 0.0, 2.42], [1.6, 1.18, 0.0, 2.42], [2.5, 1.08, 0.16, 2.38], [3.4, 0.78, 0.72, 2.26], [4.6, 0.5, 1.2, 2.12], [6.8, 0.33, 1.5, 2.04], [8.6, 0.22, 1.66, 2.0], [9.5, 0.12, 1.75, 1.98]],
		func(m: Vector3) -> bool: return m.z > -4.1 and m.z < -3.05 and m.y > 1.0, door)
	# Montantes del parabrisas y puertas de la cabina.
	for x: float in [-0.42, 0.42]:
		d.append_from(Kit.bbox(Vector3(0.05, 0.05, 1.28), 0.012), 0, Kit.along(Vector3(x, 1.62, -4.16), Vector3(x * 1.05, 2.32, -3.02)))
	for x: float in [-1.0, 1.0]:
		g.append_from(Kit.bbox(Vector3(0.05, 0.78, 0.92), 0.02), 0, Transform3D(Basis(), Vector3(x * 1.135, 1.52, -2.42)))
		d.append_from(Kit.bbox(Vector3(0.03, 1.72, 0.035), 0.0), 0, Transform3D(Basis(), Vector3(x * 1.165, 1.2, -1.82)))
		# Portón corredizo, con dos ventanas, su raíl y el escalón.
		for z: float in [] if open else [-0.92, 0.42]:
			g.append_from(Kit.bbox(Vector3(0.05, 0.66, 0.86), 0.03), 0, Transform3D(Basis(), Vector3(x * 1.172, 1.55, z)))
		d.append_from(Kit.bbox(Vector3(0.05, 0.05, 3.1), 0.01), 0, Transform3D(Basis(), Vector3(x * 1.18, 2.02, 0.2)))
		if not open:
			d.append_from(Kit.bbox(Vector3(0.025, 1.7, 0.03), 0.0), 0, Transform3D(Basis(), Vector3(x * 1.187, 1.15, 1.12)))
		d.append_from(Kit.bbox(Vector3(0.16, 0.05, 1.5), 0.02), 0, Transform3D(Basis(), Vector3(x * 1.16, 0.16, -0.3)))
		# Franja clara de identificación.
		w.append_from(Kit.bbox(Vector3(0.02, 0.12, 0.72), 0.0), 0, Transform3D(Basis(), Vector3(x * 1.187, 0.72, 0.42) if not open else Vector3(x * 0.42, 1.68, 6.0)))
		# Motores, con su toma de aire delante y el escape de lado.
		_loft_at(p, [[-1.55, 0.26, -0.22, 0.24], [-1.2, 0.36, -0.32, 0.32], [0.9, 0.38, -0.34, 0.34], [1.9, 0.3, -0.26, 0.26]], Vector3(x * 0.78, 2.86, 0.0))
		d.append_from(Kit.cyl(0.24, 0.2, 0.12, 14), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x * 0.78, 2.87, -1.58)))
		d.append_from(Kit.cyl(0.25, 0.3, 0.7, 14), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, x * 0.45), Vector3(x * 0.9, 2.86, 2.1)))
		# Tren de delante: pata, amortiguador y rueda.
		_rod(d, 0.07, Vector3(x * 0.95, 0.45, -2.3), Vector3(x * 1.42, -0.42, -2.1))
		_rod(s, 0.05, Vector3(x * 1.13, 1.15, -1.95), Vector3(x * 1.42, -0.38, -2.1))
		d.append_from(Kit.torus(0.22, 0.115, TAU, 16, 8), 0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x * 1.55, -0.45, -2.1)))
		s.append_from(Kit.cyl(0.15, 0.15, 0.12, 12), 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x * 1.55, -0.45, -2.1)))
	# Carenado del rotor y mástil.
	_loft_at(p, [[-2.1, 0.2, -0.1, 0.12], [-1.6, 0.52, -0.3, 0.42], [-0.4, 0.62, -0.34, 0.6], [1.4, 0.55, -0.32, 0.5], [2.6, 0.3, -0.25, 0.16], [3.5, 0.12, -0.2, -0.04]], Vector3(0, 2.6, 0))
	s.append_from(Kit.cyl(0.13, 0.11, 0.5, 12), 0, Transform3D(Basis(), MAST - Vector3(0, 0.25, 0)))
	# Deriva inclinada, estabilizador y rueda de cola.
	_fin(p, PackedVector2Array([Vector2(7.7, 1.85), Vector2(9.1, 1.8), Vector2(9.95, 4.25), Vector2(9.15, 4.3)]), 0.17, Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3.ZERO))
	_fin(p, PackedVector2Array([Vector2(-2.1, 8.55), Vector2(2.1, 8.55), Vector2(2.1, 9.25), Vector2(-2.1, 9.35)]), 0.1, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 1.9, 0)))
	_rod(d, 0.05, Vector3(0, 1.6, 6.9), Vector3(0, 0.75, 7.35))
	d.append_from(Kit.torus(0.13, 0.08, TAU, 12, 6), 0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.72, 7.38)))
	s.append_from(Kit.cyl(0.1, 0.1, 0.35, 10), 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), TAIL - Vector3(0.17, 0, 0)))
	d.append_from(Kit.cyl(0.16, 0.2, 0.12, 12), 0, Transform3D(Basis(), Vector3(0, -0.03, 0.2)))      # gancho de carga
	return _mesh([[p, paint], [g, glass], [d, dark], [s, steel], [w, white]])


static func _make_blades() -> void:
	var dark := LootMesh.mat("heli_dark", Color(0.055, 0.057, 0.055), 0.3, 0.55)
	var steel := LootMesh.mat("heli_steel", Color(0.30, 0.31, 0.31), 0.7, 0.4)
	# Cuatro palas con la punta en flecha.
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hub := SurfaceTool.new()
	hub.begin(Mesh.PRIMITIVE_TRIANGLES)
	hub.append_from(Kit.cyl(0.34, 0.28, 0.2, 14), 0, Transform3D(Basis(), Vector3.ZERO))
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * i / 4.0)
		var blade := PackedVector2Array([Vector2(0.9, -0.24), Vector2(ROTOR - 0.6, -0.24), Vector2(ROTOR, -0.02), Vector2(ROTOR, 0.24), Vector2(0.9, 0.26)])
		_fin(b, blade, 0.05, Transform3D(turn * Basis(Vector3.BACK, 0.03) * Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 0.02, 0)))
		_rod(hub, 0.08, turn * Vector3(0.2, 0, 0), turn * Vector3(1.05, 0.03, 0))
	_blades = _mesh([[b, dark], [hub, steel]])
	var tb := SurfaceTool.new()
	tb.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		_fin(tb, PackedVector2Array([Vector2(0.1, -0.1), Vector2(1.6, -0.1), Vector2(1.6, 0.1), Vector2(0.1, 0.1)]), 0.03, Transform3D(Basis(Vector3.RIGHT, TAU * i / 4.0) * Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), Vector3.ZERO))
	_tail_blades = _mesh([[tb, dark]])
	_blur = _disc()


static func _loft_at(st: SurfaceTool, sections: Array, at: Vector3) -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(t, null, sections)
	st.append_from(t.commit(), 0, Transform3D(Basis(), at))


static func _rod(st: SurfaceTool, r: float, a: Vector3, b: Vector3) -> void:
	st.append_from(Kit.cyl(r, r, a.distance_to(b), 8), 0, Kit.span(a, b))


static func _mesh(parts: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for e: Array in parts:
		(e[0] as SurfaceTool).commit(m)
		m.surface_set_material(m.get_surface_count() - 1, e[1])
	return m


## El borrón de las palas girando: un disco casi transparente, más marcado hacia fuera.
static func _disc() -> ArrayMesh:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		for c: Array in [[0, 0.0, 0.05], [i, ROTOR, 0.20], [i + 1, ROTOR, 0.20]]:
			var a := TAU * float(c[0]) / n
			st.set_color(Color(0.06, 0.06, 0.06, c[2]))
			st.add_vertex(Vector3(cos(a) * float(c[1]), 0.06, sin(a) * float(c[1])))
	return _mesh([[st, m]])


static func _rotor_loop() -> AudioStreamWAV:
	if _loop == null:
		_loop = (load("res://assets/sounds/helicoptero.wav") as AudioStreamWAV).duplicate()
		_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_loop.loop_begin = 0
		_loop.loop_end = int(_loop.get_length() * _loop.mix_rate)
	return _loop
