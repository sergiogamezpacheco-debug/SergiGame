class_name BarricadePlank
extends StaticBody3D
## Un tablón clavado. Para al jugador, a los zombis y a las balas que le dan de lleno; por las rendijas se puede
## disparar. Tiene tres aspectos según la vida que le queda: entero, rajado y a punto de partirse.

const H := 0.19
const T := 0.038

static var _meshes: Dictionary = {}
static var _wood: StandardMaterial3D
static var _iron: StandardMaterial3D
static var _steel: StandardMaterial3D

var length := 2.0
var health := RefugeConfig.PLANK_HEALTH
var max_health := RefugeConfig.PLANK_HEALTH
var reinforced := false            # con chapas de acero
var look := 0                      # variante de la veta y de la rotura
var stage := 0
var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _jolt := 0.0


func setup(p_length: float, p_look: int, p_reinforced := false) -> void:
	reinforced = p_reinforced
	max_health = RefugeConfig.PLANK_REINFORCED if reinforced else RefugeConfig.PLANK_HEALTH
	health = max_health
	length = p_length
	look = p_look
	_mesh = MeshInstance3D.new()
	_mesh.visibility_range_end = 60.0
	add_child(_mesh)
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(length, H, 0.08)
	_shape.shape = bs
	add_child(_shape)
	_dress()
	if reinforced:
		var s := MeshInstance3D.new()
		s.mesh = _straps(length)
		s.visibility_range_end = 60.0
		_mesh.add_child(s)


## Mientras se está clavando se ve, pero aún no sujeta nada.
func set_solid(on: bool) -> void:
	_shape.set_deferred("disabled", not on)


func fraction() -> float:
	return clampf(health / max_health, 0.0, 1.0)


## Le dan un golpe. true si se ha roto.
func hurt(amount: float) -> bool:
	health = maxf(health - amount, 0.0)
	_jolt = 1.0
	set_process(true)
	var s := 0 if fraction() > 0.67 else (1 if fraction() > 0.34 else 2)
	if s != stage:
		stage = s
		_dress()
	return health <= 0.0


func shake(k: float) -> void:
	_jolt = maxf(_jolt, k)
	set_process(true)


func _process(delta: float) -> void:
	_jolt = move_toward(_jolt, 0.0, delta * 5.0)
	_mesh.position = Vector3(0, 0, sin(_jolt * 22.0) * 0.025 * _jolt)
	_mesh.rotation.z = sin(_jolt * 17.0) * 0.015 * _jolt
	if _jolt <= 0.0:
		set_process(false)


func _dress() -> void:
	_mesh.mesh = plank_mesh(length, look, stage)


# ------------------------------------------------------------------ malla

static func wood() -> StandardMaterial3D:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.albedo_texture = load("res://assets/textures/tablon.png")
		_wood.roughness = 0.9
	return _wood


static func iron() -> StandardMaterial3D:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_color = Color(0.30, 0.29, 0.28)
		_iron.metallic = 0.7
		_iron.roughness = 0.45
	return _iron


## Dos flejes de acero remachados que abrazan el tablón y una chapa en el centro.
static func _straps(l: float) -> ArrayMesh:
	var key := "s%.2f" % l
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in [[-l * 0.30, 0.085], [l * 0.30, 0.085], [0.0, minf(l * 0.24, 0.5)]]:
			st.append_from(Kit.bbox(Vector3(p[1], H + 0.018, T + 0.016), 0.006), 0, Transform3D(Basis(), Vector3(p[0], 0, 0)))
			for sx: float in [-1.0, 1.0]:
				for y: float in [-0.065, 0.065]:
					st.append_from(Kit.cyl(0.011, 0.008, 0.010, 6), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(p[0] + sx * (float(p[1]) * 0.5 - 0.02), y, T * 0.5 + 0.012)))
		var m := st.commit()
		m.surface_set_material(0, steel())
		_meshes[key] = m
	return _meshes[key]


static func steel() -> StandardMaterial3D:
	if _steel == null:
		_steel = StandardMaterial3D.new()
		_steel.albedo_color = Color(0.43, 0.45, 0.46)
		_steel.metallic = 0.65
		_steel.roughness = 0.42
	return _steel


static func plank_mesh(l: float, look: int, stage: int) -> ArrayMesh:
	var key := "%.2f|%d|%d" % [l, look, stage]
	if not _meshes.has(key):
		_meshes[key] = _build(l, look, stage)
	return _meshes[key]


## Los dos trozos de un tablón roto, para verlos caer.
static func half_mesh(l: float, look: int, side: int) -> ArrayMesh:
	var key := "%.2f|%d|h%d" % [l, look, side]
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var e := _edges(l, look, 0.05)
		_panel(st, e[0] if side < 0 else e[2], e[1] if side < 0 else e[3], Transform3D.IDENTITY, look)
		var m := st.commit()
		m.surface_set_material(0, wood())
		_meshes[key] = m
	return _meshes[key]


## Los cuatro bordes verticales, de arriba abajo: extremo izquierdo, grieta por la izquierda, por la derecha y extremo derecho.
static func _edges(l: float, look: int, gap: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + look * 37
	var at := rng.randf_range(-0.2, 0.2) * l
	var out := [[], [], [], []]
	for r in 6:
		var jag := (0.055 if r % 2 == 0 else -0.045) * rng.randf_range(0.5, 1.4)
		out[0].append(-l * 0.5 + rng.randf_range(0.0, 0.03))
		out[1].append(at + jag - gap * 0.5 * rng.randf_range(0.6, 1.4))
		out[2].append(at + jag + gap * 0.5 * rng.randf_range(0.6, 1.4))
		out[3].append(l * 0.5 - rng.randf_range(0.0, 0.03))
	return out


static func _build(l: float, look: int, stage: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if stage == 0:
		var e := _edges(l, look, 0.0)
		_panel(st, e[0], e[3], Transform3D.IDENTITY, look)
	else:
		var e := _edges(l, look, 0.010 if stage == 1 else 0.045)
		var a := 0.012 if stage == 1 else 0.055
		var bend := 0.02 if stage == 1 else 0.10      # se comban hacia dentro
		for s: int in [-1, 1]:
			var pivot := Vector3(s * l * 0.46, 0, 0)
			var b := Basis.from_euler(Vector3(0, s * bend, -s * a))
			_panel(st, e[0] if s < 0 else e[2], e[1] if s < 0 else e[3], Transform3D(b, pivot - b * pivot), look)
	var mesh := st.commit()
	mesh.surface_set_material(0, wood())
	var ns := SurfaceTool.new()
	ns.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for y: float in [-0.045, 0.045]:
			ns.append_from(Kit.cyl(0.011, 0.011, 0.012, 6), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * (l * 0.5 - 0.11), y, T * 0.5 + 0.003)))
	ns.commit(mesh)
	mesh.surface_set_material(1, iron())
	return mesh


## Trozo de madera entre dos bordes irregulares, con los cantos algo comidos.
static func _panel(st: SurfaceTool, left: Array, right: Array, xf: Transform3D, look: int) -> void:
	var rows := left.size()
	var cols := 8
	var pts: Array = []      # [delante, detrás][fila][columna]
	for side: float in [1.0, -1.0]:
		var grid: Array = []
		for r in rows:
			var line := PackedVector3Array()
			var v := 1.0 - 2.0 * r / (rows - 1)
			for c in cols + 1:
				var x := lerpf(left[r], right[r], float(c) / cols)
				var edge := H * 0.5 + 0.007 * sin(x * 9.0 + look * 2.1 + v) + 0.004 * sin(x * 23.0 + look)
				var inset := 0.006 if absf(v) > 0.99 else 0.0
				line.append(xf * Vector3(x, v * edge, side * (T * 0.5 - inset + 0.0025 * sin(x * 13.0 + v * 4.0 + look))))
			grid.append(line)
		pts.append(grid)
	for r in rows - 1:
		for c in cols:
			_quad(st, pts[0][r][c], pts[0][r][c + 1], pts[0][r + 1][c + 1], pts[0][r + 1][c], look)
			_quad(st, pts[1][r][c + 1], pts[1][r][c], pts[1][r + 1][c], pts[1][r + 1][c + 1], look)
		_quad(st, pts[1][r][0], pts[0][r][0], pts[0][r + 1][0], pts[1][r + 1][0], look)
		_quad(st, pts[0][r][cols], pts[1][r][cols], pts[1][r + 1][cols], pts[0][r + 1][cols], look)
	for c in cols:
		_quad(st, pts[1][0][c], pts[1][0][c + 1], pts[0][0][c + 1], pts[0][0][c], look)
		_quad(st, pts[0][rows - 1][c], pts[0][rows - 1][c + 1], pts[1][rows - 1][c + 1], pts[1][rows - 1][c], look)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, look := 0) -> void:
	st.set_normal((c - a).cross(b - a).normalized())      # visto de frente, a-b-c-d va en el sentido del reloj
	for p: Vector3 in [a, b, c, a, c, d]:
		# La veta va a lo largo y cada variante usa su tabla de la textura.
		st.set_uv(Vector2(p.x * 0.42 + look * 0.31, (look % 3 + 0.5 - clampf((p.y + p.z * 0.15) / H, -0.48, 0.48)) / 3.0))
		st.add_vertex(p)
