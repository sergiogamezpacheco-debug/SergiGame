class_name LootMesh
## Los objetos que se recogen: maletín de botiquín, lata de munición con la franja de su tipo y chapas remachadas.
## Cada malla se calcula una vez y se comparte.

static var _meshes := {}
static var _mats := {}


static func make(id: String, type := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id, type)
	mi.visibility_range_end = 45.0
	return mi


static func mesh(id: String, type := "") -> ArrayMesh:
	var key := id + type
	if not _meshes.has(key):
		var parts := {}
		match id:
			"medkit": _medkit(parts)
			"plates": _plates(parts)
			"pills": _pills(parts)
			"adrenaline": _adrenaline(parts)
			_: _ammo(parts, type)
		var m := ArrayMesh.new()
		for mat: Material in parts:
			(parts[mat] as SurfaceTool).commit(m)
			m.surface_set_material(m.get_surface_count() - 1, mat)
		_meshes[key] = m
	return _meshes[key]


static func mat(key: String, col: Color, metal := 0.0, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.metallic = metal
		m.roughness = rough
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]


static func _put(parts: Dictionary, m: Material, what: Mesh, at: Vector3, basis := Basis()) -> void:
	if not parts.has(m):
		parts[m] = SurfaceTool.new()
		(parts[m] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	(parts[m] as SurfaceTool).append_from(what, 0, Transform3D(basis, at))


## Maletín blanco de cantos redondos, con ribete, asa, cierres y la cruz roja por delante y por arriba.
static func _medkit(p: Dictionary) -> void:
	var white := mat("white", Color(0.86, 0.87, 0.84), 0.0, 0.45)
	var red := mat("red", Color(0.82, 0.08, 0.07), 0.0, 0.5, 0.25)
	var dark := mat("dark", Color(0.12, 0.13, 0.13), 0.3, 0.5)
	var steel := mat("steel", Color(0.62, 0.64, 0.66), 0.8, 0.3)
	_put(p, white, Kit.bbox(Vector3(0.34, 0.115, 0.24), 0.022), Vector3(0, 0.0605, 0))
	_put(p, white, Kit.bbox(Vector3(0.34, 0.10, 0.24), 0.022), Vector3(0, 0.171, 0))
	_put(p, dark, Kit.bbox(Vector3(0.346, 0.012, 0.246), 0.004), Vector3(0, 0.119, 0))
	_put(p, dark, Kit.torus(0.05, 0.009, PI, 10, 6), Vector3(0, 0.215, 0))
	for x: float in [-0.1, 0.1]:
		_put(p, steel, Kit.bbox(Vector3(0.035, 0.05, 0.012), 0.004), Vector3(x, 0.12, 0.122))
	for s: Vector3 in [Vector3(0.10, 0.032, 0.006), Vector3(0.032, 0.10, 0.006)]:
		_put(p, red, Kit.bbox(s, 0.002), Vector3(0, 0.075 + 0.04, 0.1235))
		_put(p, red, Kit.bbox(Vector3(s.x, 0.006, s.y), 0.002), Vector3(0.09, 0.2215, 0))


## Lata militar: cuerpo con nervios, tapa que sobresale, asa, bisagra y la franja del tipo.
static func _ammo(p: Dictionary, type: String) -> void:
	var green := mat("green", Color(0.24, 0.28, 0.16), 0.35, 0.6)
	var edge := mat("green2", Color(0.17, 0.20, 0.12), 0.4, 0.55)
	var steel := mat("steel", Color(0.62, 0.64, 0.66), 0.8, 0.3)
	var col: Color = AmmoConfig.TYPES[type]["color"] if type != "" else Color(0.9, 0.85, 0.6)
	var band := mat("band" + type, col, 0.0, 0.55, 0.2)
	_put(p, green, Kit.bbox(Vector3(0.24, 0.17, 0.15), 0.012), Vector3(0, 0.087, 0))
	_put(p, edge, Kit.bbox(Vector3(0.255, 0.032, 0.165), 0.01), Vector3(0, 0.185, 0))
	_put(p, band, Kit.bbox(Vector3(0.243, 0.032, 0.153), 0.004), Vector3(0, 0.125, 0))
	for z: float in [-1.0, 1.0]:
		_put(p, edge, Kit.bbox(Vector3(0.17, 0.06, 0.008), 0.003), Vector3(0, 0.06, z * 0.077))
	_put(p, steel, Kit.torus(0.055, 0.007, PI, 10, 6), Vector3(0, 0.198, 0))
	_put(p, steel, Kit.bbox(Vector3(0.012, 0.07, 0.04), 0.003), Vector3(0.127, 0.155, 0))
	_put(p, steel, Kit.cyl(0.008, 0.008, 0.1, 8), Vector3(-0.128, 0.175, -0.05), Basis(Vector3.RIGHT, PI * 0.5))


## Un paquete de chapas de acero atadas con una correa.
static func _plates(p: Dictionary) -> void:
	var steel := mat("plate", Color(0.47, 0.49, 0.50), 0.7, 0.4)
	var dark := mat("dark", Color(0.12, 0.13, 0.13), 0.3, 0.5)
	for i in 4:
		_put(p, steel, Kit.bbox(Vector3(0.25, 0.012, 0.2), 0.004), Vector3(0.006 * sin(i * 2.1), 0.008 + 0.016 * i, 0.005 * cos(i * 3.3)), Basis(Vector3.UP, 0.05 * sin(i * 1.9)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_put(p, dark, Kit.cyl(0.011, 0.008, 0.01, 6), Vector3(x * 0.1, 0.068, z * 0.075))
	_put(p, dark, Kit.bbox(Vector3(0.03, 0.07, 0.212), 0.004), Vector3(0, 0.034, 0))


## Bote de pastillas: naranja translúcido por fuera, tapa blanca estriada y etiqueta con la cruz.
static func _pills(p: Dictionary) -> void:
	var amber := mat("pill", Color(0.92, 0.42, 0.08), 0.0, 0.25, 0.12)
	var white := mat("white", Color(0.86, 0.87, 0.84), 0.0, 0.45)
	var red := mat("red", Color(0.82, 0.08, 0.07), 0.0, 0.5, 0.25)
	_put(p, amber, Kit.cyl(0.058, 0.058, 0.135, 14), Vector3(0, 0.068, 0))
	_put(p, white, Kit.cyl(0.0595, 0.0595, 0.07, 14), Vector3(0, 0.065, 0))
	_put(p, white, Kit.cyl(0.064, 0.066, 0.042, 14), Vector3(0, 0.157, 0))
	for i in 12:
		var a := TAU * i / 12.0
		_put(p, white, Kit.bbox(Vector3(0.008, 0.036, 0.008), 0.002), Vector3(cos(a) * 0.065, 0.157, sin(a) * 0.065), Basis(Vector3.UP, -a))
	for z: float in [-1.0, 1.0]:
		for s: Vector3 in [Vector3(0.036, 0.012, 0.006), Vector3(0.012, 0.036, 0.006)]:
			_put(p, red, Kit.bbox(s, 0.002), Vector3(0, 0.065, z * 0.0585))


## Autoinyector de adrenalina tumbado: cuerpo amarillo, tapón, ventana del líquido y punta negra.
static func _adrenaline(p: Dictionary) -> void:
	var yellow := mat("adrena", Color(0.95, 0.76, 0.10), 0.0, 0.4, 0.15)
	var dark := mat("dark", Color(0.12, 0.13, 0.13), 0.3, 0.5)
	var serum := mat("adrena2", Color(1.0, 0.45, 0.15), 0.0, 0.2, 0.9)
	var steel := mat("steel", Color(0.62, 0.64, 0.66), 0.8, 0.3)
	var side := Basis(Vector3.BACK, PI * 0.5)
	_put(p, yellow, Kit.cyl(0.026, 0.026, 0.18, 12), Vector3(0, 0.028, 0), side)
	_put(p, serum, Kit.cyl(0.0272, 0.0272, 0.05, 12), Vector3(0.02, 0.028, 0), side)
	_put(p, dark, Kit.cyl(0.028, 0.028, 0.03, 12), Vector3(-0.09, 0.028, 0), side)
	_put(p, dark, Kit.cyl(0.018, 0.014, 0.045, 10), Vector3(0.11, 0.028, 0), side)
	_put(p, steel, Kit.cyl(0.006, 0.006, 0.02, 6), Vector3(0.142, 0.028, 0), side)
	_put(p, dark, Kit.bbox(Vector3(0.10, 0.006, 0.012), 0.002), Vector3(-0.03, 0.055, 0))
