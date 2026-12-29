class_name LevelHelipuerto
extends FarmOutdoor
## HELIPUERTO: la base militar de donde sale el equipo. Pista con el helicóptero, barracón de preparación, sacos terreros,
## muros de hormigón, torre de vigilancia, focos y material. Se recorre entera; aquí no hay enemigos ni se dispara.
## El sur es +z. No es un mapa de partidas: no sale en ZombieMaps.

const HALF := Vector2(30, 24)
const PAD := Vector3(9, 0, -5)

## Dónde se posa y hacia dónde sale el helicóptero.
var pad := Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), PAD)
## Interior del barracón, para la prueba de recorrido.
var barracks := Vector3(-18, 0.15, 2)


func build() -> void:
	level_id = "helipuerto"
	title = "HELIPUERTO"
	player_start = Vector3(-10.5, 0.1, 8)
	player_yaw = deg_to_rad(-58.0)
	kill_y = -10.0
	farm_palette()
	_army_palette()
	setup_environment(Color(0.13, 0.20, 0.32), Color(0.70, 0.52, 0.42), Color(0.13, 0.13, 0.13), Color(0.55, 0.63, 0.78), 0.95,
		Color(0.42, 0.38, 0.38), 0.0055, Color(1.0, 0.76, 0.56), 1.1, Vector3(-13, 118, 0))
	_ground()
	_pad()
	_barracks()
	_walls_and_fence()
	_tower(Vector3(24, 0, 17))
	_stores()
	_radar(Vector3(-24, 0, -16))
	_outside()
	for p: Array in [[Vector3(-4, 0, -17), 25.0], [Vector3(22, 0, -17), -35.0], [Vector3(22, 0, 8), -140.0], [Vector3(-6, 0, 15), 150.0]]:
		_floodlight(p[0], p[1])


func _army_palette() -> void:
	for d: Array in [["concrete", 4, 3.2, Color(1.05, 1.2, 1.42), {"relief": 0.35, "rough": 0.9}], ["slab", 4, 2.6, Color(0.78, 0.9, 1.08), {"relief": 0.3}],
			["tarmac", 4, 2.4, Color(0.34, 0.41, 0.52), {"relief": 0.45}], ["olive", 7, 2.4, Color(0.27, 0.30, 0.17), {"rough": 0.75}], ["olive_dark", 7, 2.0, Color(0.15, 0.17, 0.10), {"rough": 0.8}],
			["sand", 11, 0.9, Color(0.74, 0.64, 0.45), {}], ["canvas", 11, 1.4, Color(0.34, 0.37, 0.23), {}], ["ply", 1, 1.1, Color(0.95, 0.80, 0.62), {}],
			["paint_line", 7, 4.0, Color(0.95, 0.93, 0.84), {"rough": 0.85, "relief": 0.3}], ["corr", 7, 2.4, Color(0.42, 0.47, 0.40), {"rough": 0.6, "metal": 0.2}]]:
		var o: Dictionary = (d[4] as Dictionary).duplicate()
		o["tint"] = d[3]
		M[d[0]] = RegionMats.make(region, d[1], d[2], o)
	M["bulb"] = Art.glow(Color(0.86, 0.93, 1.0), 2.2)
	M["green_glow"] = Art.glow(Color(0.25, 1.0, 0.45), 2.0)
	M["red_glow"] = Art.glow(Color(1.0, 0.12, 0.08), 2.2)
	M["warm_glow"] = Art.glow(Color(1.0, 0.78, 0.5), 1.6)


func _ground() -> void:
	_tiled_box(Vector3(0, -0.5, 0), Vector3(150, 1, 140), M["dirt"], 0, 30.0)
	_tiled_box(Vector3(0, -0.24, 0), Vector3(HALF.x * 2.0, 0.5, HALF.y * 2.0), M["tarmac"], 0, 20.0)
	col_box(Vector3(0, -1.0, 0), Vector3(HALF.x * 2.0 + 10.0, 2.02, HALF.y * 2.0 + 10.0))
	var hx := HALF.x - 0.6
	var hz := HALF.y - 0.6
	for e: Array in [[-hx - 1, -hx, -hz, hz], [hx, hx + 1, -hz, hz], [-hx, hx, -hz - 1, -hz], [-hx, hx, hz, hz + 1]]:
		boundary(e[0], e[1], e[2], e[3], -1.0, 30.0)
	# Camino peatonal pintado, del barracón a la pista.
	for z: float in [2.4, 5.2]:
		for i in 7:
			b(Vector3(1.1, 0.012, 0.13), Vector3(-10.5 + i * 1.7, 0.017, z), "paint_line", 1)
	for i in 5:
		b(Vector3(0.34, 0.012, 1.7), Vector3(-1.2 + i * 0.62, 0.018, 3.8), "paint_yellow", 1)


## Pista de hormigón con la H, el círculo y las luces verdes.
func _pad() -> void:
	var o := frame(PAD)
	b(Vector3(21, 0.05, 19), Vector3(0, 0.0, 0), "slab", 0)
	for i in 4:
		b(Vector3(21, 0.054, 0.05), Vector3(0, 0.001, -7.6 + i * 5.05), "metal_dark", 1)
	const N := 40
	for i in N:
		var a := TAU * i / N
		b(Vector3(1.32, 0.01, 0.34), Vector3(cos(a) * 8.1, 0.032, sin(a) * 8.1), "paint_line", 0, 0.0, -rad_to_deg(a) + 90.0)
	F = F * Kit.at(Vector3.ZERO, -90.0)
	for x: float in [-1.55, 1.55]:
		b(Vector3(0.62, 0.01, 5.2), Vector3(x, 0.034, 0), "paint_line", 0)
	b(Vector3(2.6, 0.01, 0.62), Vector3(0, 0.034, 0), "paint_line", 0)
	F = Transform3D(Basis(), PAD)
	for i in 16:
		var a := TAU * (i + 0.5) / 16
		var p := Vector3(cos(a) * 9.2, 0, sin(a) * 9.2)
		put(Kit.cyl(0.13, 0.1, 0.1, 10), Kit.at(p + Vector3(0, 0.07, 0)), "metal_dark", 1)
		put(Kit.cyl(0.07, 0.05, 0.07, 8), Kit.at(p + Vector3(0, 0.15, 0)), "green_glow", 1)
		if i % 4 == 0:
			glow_light(F * p + Vector3(0, 0.4, 0), Color(0.2, 1.0, 0.45), 5.0, 0.7)
	F = o
	_sign(Vector3(-1.9, 0, -1.2), 0.0, "ZONA DE EMBARQUE", "Sube por cualquiera de los dos lados")
	_sign(Vector3(16.5, 0, 6.6), -30.0, "PELIGRO", "Palas en movimiento", "paint_red")
	# Manga de viento.
	rod(Vector3(21, 0, -13), Vector3(21, 6.4, -13), 0.05, "paint_white", 1)
	var sock := MeshInstance3D.new()
	sock.mesh = Kit.cyl(0.13, 0.32, 1.9, 12, false)
	sock.material_override = LootMesh.mat("manga", Color(0.95, 0.38, 0.08), 0.0, 0.9)
	(sock.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var pivot := Node3D.new()
	pivot.position = Vector3(21, 6.3, -13)
	add_child(pivot)
	pivot.add_child(sock)
	sock.position = Vector3(1.0, 0, 0)
	sock.rotation.z = PI * 0.5
	var t := [0.0]
	animate(func(d: float) -> void:
		t[0] += d
		pivot.rotation = Vector3(0, 0.5 + 0.18 * sin(t[0] * 0.9), -0.2 + 0.07 * sin(t[0] * 3.1)))


## Barracón de preparación: chapa ondulada, abierto hacia la pista, con mesa de mapas, taquillas y armero.
func _barracks() -> void:
	var o := frame(Vector3(-18, 0, 2))
	slab(-6, 6, -5, 5, 0.12, 0.2, "concrete", "concrete")
	F = F * Kit.at(Vector3(0, 0.12, 0))
	fwall(Vector3(6, 0, 4.9), Vector3(-6, 0, 4.9), 3.4, "corr", "ply", [window(3.0, 1.7, false), window(9.0, 1.7, false)], 0.2, false)
	fwall(Vector3(-6, 0, -4.9), Vector3(6, 0, -4.9), 3.4, "corr", "ply", [window(6.0, 1.7, false)], 0.2, false)
	fwall(Vector3(-5.9, 0, 5), Vector3(-5.9, 0, -5), 3.4, "corr", "ply", [], 0.2, false)
	fwall(Vector3(5.9, 0, -5), Vector3(5.9, 0, 5), 3.4, "corr", "ply", [gap(5.0, 3.4, 2.8)], 0.2, false)
	for i in 21:      # la chapa, por fuera
		for s: float in [-1.0, 1.0]:
			b(Vector3(0.09, 3.36, 0.05), Vector3(-5.9 + i * 0.59, 1.7, s * 5.03), "corr", 2)
	froof(PackedVector2Array([Vector2(-5.5, 3.3), Vector2(-3.2, 4.5), Vector2(0, 5.0), Vector2(3.2, 4.5), Vector2(5.5, 3.3)]), 12.8, Vector3.ZERO, 90, "olive", 0.12)
	for s: float in [-1.0, 1.0]:
		gable(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3.0, 1.0), Vector2(0, 1.5), Vector2(-3.0, 1.0)]), Vector3(s * 5.9, 3.4, 0), 90, "corr", "barr_gable", 0.18)
	for x: float in [-4.0, -1.3, 1.3, 4.0]:
		b(Vector3(0.12, 0.14, 9.6), Vector3(x, 3.35, 0), "metal_dark", 1)
	for x: float in [-2.6, 2.6]:
		b(Vector3(0.2, 0.06, 1.7), Vector3(x, 3.18, 0), "metal", 1)
		b(Vector3(0.12, 0.03, 1.6), Vector3(x, 3.14, 0), "bulb", 1)
		glow_light(F * Vector3(x, 2.9, 0), Color(0.9, 0.95, 1.0), 9.0, 0.9)
	# Mesa de mapas, con el plano de la granja.
	table(Vector3(-0.8, 0, 0), Vector3(2.6, 0.92, 1.3), 0)
	b(Vector3(1.7, 0.01, 1.05), Vector3(-0.8, 0.935, 0), "paint_line", 1, 0.0, 4.0)
	for p: Array in [[Vector3(-0.9, 0.945, 0.0), Vector3(0.34, 0.012, 0.24), "paint_red"], [Vector3(-0.3, 0.945, -0.25), Vector3(0.22, 0.012, 0.3), "paint_green"], [Vector3(-1.35, 0.945, 0.24), Vector3(0.2, 0.012, 0.2), "paint_blue"]]:
		b(p[1], p[0], p[2], 2)
	rod(Vector3(-0.1, 0.94, 0.4), Vector3(-0.1, 1.06, 0.4), 0.03, "paint_red", 2)
	lantern(Vector3(0.3, 0.92, 0.45), 0.8, 5.0)
	# Taquillas, armero con fusiles, estantería, literas y radio.
	for i in 6:
		var x := -5.35 + i * 0.62
		b(Vector3(0.58, 1.95, 0.5), Vector3(x, 0.98, -4.5), "olive", 0, 0.015)
		b(Vector3(0.05, 0.12, 0.03), Vector3(x + 0.19, 1.05, -4.235), "metal", 2)
		for k in 3:
			b(Vector3(0.3, 0.02, 0.02), Vector3(x, 1.6 + k * 0.07, -4.24), "metal_dark", 2)
	solid(Vector3(-3.8, 0.98, -4.5), Vector3(3.8, 1.96, 0.55))
	b(Vector3(2.6, 0.1, 0.34), Vector3(3.6, 0.42, -4.55), "wood", 1)
	b(Vector3(2.6, 0.1, 0.18), Vector3(3.6, 1.25, -4.66), "wood", 1)
	for i in 7:
		var x := 2.6 + i * 0.33
		rod(Vector3(x, 0.47, -4.5), Vector3(x, 1.0, -4.58), 0.035, "metal_dark", 1)
		b(Vector3(0.045, 0.2, 0.12), Vector3(x, 0.62, -4.48), "wood_dark", 2)
		rod(Vector3(x, 1.0, -4.58), Vector3(x, 1.48, -4.65), 0.014, "metal_dark", 1)
	solid(Vector3(3.6, 0.75, -4.6), Vector3(2.7, 1.5, 0.5))
	shelf(Vector3(-5.5, 0, 2.6), 90, "boxes", 2.4, 2.0, 5)
	for i in 2:
		var z := 3.9
		for y: float in [0.45, 1.5]:
			b(Vector3(2.0, 0.08, 0.85), Vector3(-2.6 + i * 3.2, y, z + 0.4), "metal_dark", 1)
			b(Vector3(1.9, 0.16, 0.8), Vector3(-2.6 + i * 3.2, y + 0.12, z + 0.4), "canvas", 1, 0.05)
			b(Vector3(0.4, 0.12, 0.6), Vector3(-3.3 + i * 3.2, y + 0.25, z + 0.4), "ceramic", 1, 0.05)
		for x: float in [-1.0, 1.0]:
			for dz: float in [0.0, 0.8]:
				rod(Vector3(-2.6 + i * 3.2 + x, 0, z + dz), Vector3(-2.6 + i * 3.2 + x, 1.95, z + dz), 0.03, "metal_dark", 1)
		solid(Vector3(-2.6 + i * 3.2, 0.95, z + 0.4), Vector3(2.1, 1.9, 0.95))
	table(Vector3(4.6, 0, 2.9), Vector3(1.6, 0.85, 0.75), 90)
	b(Vector3(0.6, 0.36, 0.42), Vector3(4.6, 1.04, 2.7), "olive_dark", 1, 0.02)
	b(Vector3(0.02, 0.1, 0.24), Vector3(4.29, 1.1, 2.7), "green_glow", 2)
	rod(Vector3(4.75, 1.2, 2.85), Vector3(4.75, 2.6, 2.95), 0.008, "metal", 2, 3)
	# Mapa mural y rótulo de fuera.
	b(Vector3(0.04, 1.3, 2.4), Vector3(-5.76, 1.75, -1.2), "wood_dark", 1)
	b(Vector3(0.02, 1.16, 2.24), Vector3(-5.73, 1.75, -1.2), "paint_green", 1)
	for p: Array in [[-0.5, 0.3], [0.4, -0.2], [0.1, 0.35], [-0.7, -0.3]]:
		b(Vector3(0.012, 0.14, 0.34), Vector3(-5.715, 1.75 + p[1], -1.2 + p[0]), ["paint_line", "paint_red", "paint_line", "paint_yellow"][int(absf(p[0]) * 10) % 4], 2)
	F = o
	_text(Vector3(-11.93, 3.42, 2), 90.0, "PREPARACIÓN", 0.0042)
	b(Vector3(0.06, 0.5, 3.0), Vector3(-11.98, 3.42, 2), "olive_dark", 1)
	b(Vector3(0.3, 0.14, 0.4), Vector3(-11.8, 3.95, 2), "metal_dark", 1)
	b(Vector3(0.22, 0.04, 0.32), Vector3(-11.78, 3.86, 2), "warm_glow", 1)
	glow_light(Vector3(-11.4, 3.4, 2), Color(1.0, 0.75, 0.5), 8.0, 0.9)


## Alambrada con postes, muros de hormigón en T y la entrada con su barrera.
func _walls_and_fence() -> void:
	var x := HALF.x - 0.9
	var z := HALF.y - 0.9
	for e: Array in [[Vector3(-x, 0, -z), Vector3(x, 0, -z)], [Vector3(x, 0, -z), Vector3(x, 0, z)], [Vector3(-x, 0, z), Vector3(-x, 0, -z)]]:
		_chain_fence(e[0], e[1])
	_chain_fence(Vector3(x, 0, z), Vector3(4, 0, z))
	_chain_fence(Vector3(-4, 0, z), Vector3(-x, 0, z))
	for i in 6:
		_t_wall(Vector3(-27.5 + i * 2.06, 0, 21.0))
	for i in 5:
		_t_wall(Vector3(10.0 + i * 2.06, 0, 21.0))
	for i in 7:
		_t_wall(Vector3(-28.0, 0, -13.0 + i * 2.06), 90.0)
	# Entrada: garita, barrera de paso y barreras de hormigón en zigzag.
	var o := frame(Vector3(5.6, 0, 20.2))
	b(Vector3(1.8, 2.4, 1.8), Vector3(0, 1.2, 0), "corr", 0, 0.03)
	b(Vector3(2.2, 0.12, 2.2), Vector3(0, 2.46, 0), "olive_dark", 0, 0.02)
	b(Vector3(1.3, 0.8, 0.04), Vector3(0, 1.6, -0.91), "window_dark", 1)
	b(Vector3(0.04, 0.8, 1.3), Vector3(-0.91, 1.6, 0), "window_dark", 1)
	solid(Vector3(0, 1.2, 0), Vector3(1.85, 2.4, 1.85))
	F = o
	rod(Vector3(3.6, 1.05, 22.4), Vector3(-3.6, 1.05, 22.4), 0.055, "paint_white", 1)
	for i in 6:
		rod(Vector3(3.2 - i * 1.2, 1.05, 22.4), Vector3(2.6 - i * 1.2, 1.05, 22.4), 0.06, "paint_red", 1)
	for s: float in [-1.0, 1.0]:
		b(Vector3(0.3, 1.1, 0.4), Vector3(s * 3.7, 0.55, 22.4), "metal_dark", 1, 0.02)
	for p: Array in [[Vector3(-3.0, 0, 18.6), 0.0], [Vector3(2.4, 0, 17.0), 0.0], [Vector3(-1.0, 0, 15.2), 8.0], [Vector3(20.8, 0, 2.2), 82.0], [Vector3(21.2, 0, -1.4), 94.0], [Vector3(-3.4, 0, -13.2), 40.0]]:
		_jersey(p[0], p[1])
	# Sacos terreros: nidos en la entrada, junto a la pista y delante del barracón.
	_sandbags(Vector3(-7.4, 0, 17.6), 0.0, 4.0, 5)
	_sandbags(Vector3(-9.3, 0, 16.4), 90.0, 2.4, 5)
	_sandbags(Vector3(10.4, 0, 16.6), 0.0, 4.6, 5)
	_sandbags(Vector3(8.0, 0, 15.6), 90.0, 2.0, 4)
	_sandbags(Vector3(-11.0, 0, -1.6), 90.0, 2.6, 4)
	_sandbags(Vector3(-11.0, 0, 6.6), 90.0, 2.6, 4)
	_sandbags(Vector3(21.5, 0, -8.5), 90.0, 4.0, 4)
	_sandbags(Vector3(0.5, 0, -18.2), 0.0, 5.0, 4)


func _chain_fence(p0: Vector3, p1: Vector3) -> void:
	var l := p0.distance_to(p1)
	var n := maxi(1, roundi(l / 3.0))
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / n)
		rod(p, p + Vector3(0, 2.7, 0), 0.045, "metal", 1, 6)
		rod(p + Vector3(0, 2.7, 0), p + Vector3(0, 3.05, 0) + (p1 - p0).normalized().cross(Vector3.UP) * 0.3, 0.03, "metal", 2, 4)
	for h: float in [0.12, 1.4, 2.66]:
		rod(p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), 0.022, "metal", 1, 4)
	var out := (p1 - p0).normalized().cross(Vector3.UP)
	for k in 3:
		wire(p0 + Vector3(0, 2.8 + k * 0.1, 0) + out * (0.08 + k * 0.09), p1 + Vector3(0, 2.8 + k * 0.1, 0) + out * (0.08 + k * 0.09), 0.02)
	var mesh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(l, 2.55)
	mesh.mesh = q
	mesh.material_override = _mesh_mat(l)
	mesh.transform = Transform3D(Basis(Vector3.UP, atan2(-(p1.z - p0.z), p1.x - p0.x)), (p0 + p1) * 0.5 + Vector3(0, 1.38, 0))
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


static var _wire_tex: ImageTexture


## Malla de rombos dibujada en una textura pequeña que se repite.
static func _mesh_mat(l: float) -> StandardMaterial3D:
	if _wire_tex == null:
		var im := Image.create_empty(32, 32, true, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var on := absi((x + y) % 32 - 16) < 2 or absi((x - y + 32) % 32 - 16) < 2
				im.set_pixel(x, y, Color(0.62, 0.65, 0.67, 1.0 if on else 0.0))
		im.generate_mipmaps()
		_wire_tex = ImageTexture.create_from_image(im)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _wire_tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(l * 5.0, 2.55 * 5.0, 1)
	m.roughness = 0.6
	return m


func _t_wall(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	put(Kit.extrude(PackedVector2Array([Vector2(-0.75, 0), Vector2(0.75, 0), Vector2(0.72, 0.28), Vector2(0.2, 0.5), Vector2(0.13, 3.1), Vector2(-0.13, 3.1), Vector2(-0.2, 0.5), Vector2(-0.72, 0.28)]), 2.0, "t_wall"), Kit.at(Vector3.ZERO, 90.0), "concrete", 0)
	put(Kit.torus(0.07, 0.018, PI, 8, 5), Kit.at(Vector3(0, 3.1, 0)), "metal_dark", 2)
	solid(Vector3(0, 1.55, 0), Vector3(2.02, 3.1, 0.34))
	solid(Vector3(0, 0.2, 0), Vector3(2.02, 0.4, 1.4))
	F = o


func _jersey(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	put(Kit.extrude(PackedVector2Array([Vector2(-0.32, 0), Vector2(0.32, 0), Vector2(0.32, 0.1), Vector2(0.15, 0.36), Vector2(0.09, 0.92), Vector2(-0.09, 0.92), Vector2(-0.15, 0.36), Vector2(-0.32, 0.1)]), 3.0, "jersey"), Kit.at(Vector3.ZERO, 90.0), "concrete", 0)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			b(Vector3(0.3, 0.12, 0.012), Vector3(-0.9 + i * 0.9, 0.72, s * 0.118), "paint_yellow", 2, 0.0, 0.0, Vector3(s * 6.0, 0, 0))
	solid(Vector3(0, 0.46, 0), Vector3(3.0, 0.92, 0.5))
	F = o


## Pared de sacos: hiladas al tresbolillo, cada saco un poco distinto.
func _sandbags(p: Vector3, yaw: float, length: float, rows: int) -> void:
	var o := frame(p, yaw)
	var bag := Kit.bbox(Vector3(0.62, 0.2, 0.36), 0.085)
	for r in rows:
		var n := int(length / 0.6) - r % 2
		for i in n:
			var k := sin((i * 12.9 + r * 78.2 + p.x) * 3.7)
			put(bag, Kit.at(Vector3((i - (n - 1) * 0.5) * 0.6, 0.1 + r * 0.178, 0.02 * k), 3.0 * k, Vector3(0, 0, 2.5 * k)), "sand", 1)
			if r < 2:
				put(bag, Kit.at(Vector3((i - (n - 1) * 0.5) * 0.6, 0.1 + r * 0.178, 0.34 + 0.02 * k), -3.0 * k), "sand", 1)
	solid(Vector3(0, rows * 0.089, 0.05), Vector3(length, rows * 0.178, 0.46))
	F = o


## Torre de vigilancia con su escalera, su parapeto y su foco.
func _tower(p: Vector3) -> void:
	var o := frame(p, 20.0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			rod(Vector3(x * 1.5, 0, z * 1.5), Vector3(x * 1.15, 5.2, z * 1.15), 0.11, "wood_dark", 0, 6)
			rod(Vector3(x * 1.15, 5.2, z * 1.15), Vector3(x * 1.15, 7.6, z * 1.15), 0.07, "wood_dark", 1, 6)
			solid(Vector3(x * 1.4, 1.5, z * 1.4), Vector3(0.3, 3.0, 0.3))
	for y: float in [0.4, 2.6]:
		for s: float in [-1.0, 1.0]:
			rod(Vector3(-1.4, y, s * 1.4), Vector3(1.25, y + 2.1, s * 1.25), 0.05, "wood", 1, 5)
			rod(Vector3(s * 1.4, y, 1.4), Vector3(s * 1.25, y + 2.1, -1.25), 0.05, "wood", 1, 5)
	b(Vector3(3.0, 0.14, 3.0), Vector3(0, 5.2, 0), "wood", 0)
	for s: float in [-1.0, 1.0]:
		b(Vector3(3.0, 1.0, 0.07), Vector3(0, 5.76, s * 1.46), "ply", 0)
		b(Vector3(0.07, 1.0, 3.0), Vector3(s * 1.46, 5.76, 0), "ply", 0)
	put(Kit.extrude(PackedVector2Array([Vector2(-1.9, 0), Vector2(1.9, 0), Vector2(0, 0.95)]), 3.7, "tower_roof"), Kit.at(Vector3(0, 7.55, 0)), "olive", 0)
	for i in 14:
		rod(Vector3(-0.28, 0.35 + i * 0.36, -1.75 + i * 0.022), Vector3(0.28, 0.35 + i * 0.36, -1.75 + i * 0.022), 0.022, "metal", 2, 4)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(s * 0.28, 0, -1.78), Vector3(s * 0.28, 5.4, -1.45), 0.03, "metal", 1, 5)
	b(Vector3(0.45, 0.4, 0.34), Vector3(-1.0, 6.5, -1.6), "metal_dark", 1, 0.03, 30.0)
	F = o
	var top := p + Vector3(0, 6.4, 0)
	b(Vector3(0.36, 0.32, 0.03), top + Vector3(-1.5, 0.1, -1.5), "bulb", 1, 0.0, 40.0)
	glow_light(Vector3(17, 0.8, 9), Color(0.8, 0.9, 1.0), 12.0, 0.9)


func _floodlight(p: Vector3, yaw: float) -> void:
	var o := frame(p, yaw)
	b(Vector3(0.9, 0.3, 0.9), Vector3(0, 0.15, 0), "concrete", 1, 0.03)
	rod(Vector3(0, 0.3, 0), Vector3(0, 7.2, 0), 0.09, "metal", 0, 8)
	b(Vector3(2.1, 0.1, 0.1), Vector3(0, 7.1, 0), "metal_dark", 1)
	for x: float in [-0.85, -0.28, 0.28, 0.85]:
		b(Vector3(0.48, 0.38, 0.2), Vector3(x, 7.32, 0.1), "metal_dark", 1, 0.03, 0.0, Vector3(32, 0, 0))
		b(Vector3(0.4, 0.3, 0.02), Vector3(x, 7.26, 0.2), "bulb", 1, 0.0, 0.0, Vector3(32, 0, 0))
	solid(Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6))
	var spot := F * Vector3(0, 1.2, 6.5)
	F = o
	glow_light(spot, Color(0.78, 0.88, 1.0), 15.0, 1.25)


## Material: contenedor, palés de cajas, munición, bidones, depósito y un camión con lona.
func _stores() -> void:
	var o := frame(Vector3(-22, 0, -9.5), 0.0)
	b(Vector3(6.0, 2.5, 2.4), Vector3(0, 1.3, 0), "olive", 0, 0.03)
	for i in 14:
		for s: float in [-1.0, 1.0]:
			b(Vector3(0.16, 2.3, 0.05), Vector3(-2.8 + i * 0.43, 1.3, s * 1.21), "olive_dark", 1)
	solid(Vector3(0, 1.3, 0), Vector3(6.05, 2.6, 2.45))
	F = o
	var spots := [Vector3(-14.5, 0, -8.5), Vector3(-12.2, 0, -9.6), Vector3(-15.0, 0, -11.4), Vector3(17.6, 0, 9.4), Vector3(19.6, 0, 11.2), Vector3(-1.8, 0, -8.8), Vector3(1.4, 0, 10.6), Vector3(12.8, 0, 11.4)]
	for i in spots.size():
		_pallet(spots[i], i * 23.0, 1 + i % 3)
	for i in 6:
		var p := Vector3(16.0 + (i % 3) * 0.72, 0, 13.6 + (i / 3) * 0.75)
		put(Kit.cyl(0.29, 0.29, 0.9, 14), Kit.at(p + Vector3(0, 0.45, 0)), ["paint_green", "olive", "paint_red", "olive", "paint_green", "olive"][i], 1)
		for h: float in [0.3, 0.6]:
			put(Kit.torus(0.29, 0.016, TAU, 14, 5), Kit.at(p + Vector3(0, h, 0), 0.0), "metal_dark", 2)
		col_cyl(p + Vector3(0, 0.45, 0), 0.3, 0.9)
	_truck(Vector3(-20, 0, 14.5), 12.0)
	pickup(Vector3(25, 0, -5.5), 96.0, "olive")


func _pallet(p: Vector3, yaw: float, kind: int) -> void:
	var o := frame(p, yaw)
	for i in 5:
		b(Vector3(1.3, 0.025, 0.16), Vector3(0, 0.13, -0.48 + i * 0.24), "ply", 1)
	for z: float in [-0.45, 0.0, 0.45]:
		b(Vector3(1.3, 0.09, 0.08), Vector3(0, 0.065, z), "wood", 1)
	match kind:
		1:       # cajas de madera con sus listones
			for i in 3:
				var at := Vector3(-0.3 + (i % 2) * 0.62, 0.43 + (i / 2) * 0.57, 0.0)
				b(Vector3(0.58, 0.54, 0.85), at, "ply", 0, 0.01, 4.0 * i)
				for s: float in [-1.0, 1.0]:
					b(Vector3(0.6, 0.07, 0.03), at + Vector3(0, s * 0.2, 0.43), "wood", 2, 0.0, 4.0 * i)
			solid(Vector3(0, 0.6, 0), Vector3(1.3, 1.2, 1.1))
		2:       # latas de munición
			for y in 3:
				for i in 8:
					var at := Vector3(-0.48 + (i % 4) * 0.32, 0.25 + y * 0.21, -0.24 + (i / 4) * 0.46)
					b(Vector3(0.15, 0.19, 0.3), at, "olive", 1, 0.01)
					b(Vector3(0.1, 0.016, 0.02), at + Vector3(0, 0.105, 0), "metal_dark", 2)
			solid(Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 1.1))
		_:       # bulto tapado con lona y correas
			b(Vector3(1.2, 0.9, 1.05), Vector3(0, 0.6, 0), "canvas", 0, 0.09)
			for x: float in [-0.3, 0.3]:
				b(Vector3(0.06, 0.93, 1.08), Vector3(x, 0.6, 0), "olive_dark", 1, 0.09)
			solid(Vector3(0, 0.55, 0), Vector3(1.25, 1.1, 1.1))
	F = o


## Camión militar con la caja cubierta de lona. Mira hacia +x.
func _truck(p: Vector3, yaw: float) -> void:
	var o := frame(p, yaw)
	b(Vector3(7.2, 0.24, 0.9), Vector3(-0.2, 0.86, 0), "metal_dark", 0)
	_shell("truck_cab", [Vector2(1.35, 0.8), Vector2(3.45, 0.8), Vector2(3.5, 1.72), Vector2(2.72, 1.85), Vector2(2.5, 2.72), Vector2(1.35, 2.78)], 2.2, "olive")
	_shell("truck_glass", [Vector2(1.7, 1.92), Vector2(2.7, 1.92), Vector2(2.48, 2.6), Vector2(1.7, 2.6)], 2.23, "window_dark", 0.0, 1)
	b(Vector3(0.03, 0.62, 1.9), Vector3(2.63, 2.22, 0), "window_dark", 1, 0.0, 0.0, Vector3(0, 0, 14))
	b(Vector3(0.14, 0.26, 2.3), Vector3(3.56, 0.84, 0), "metal_dark", 1, 0.03)
	b(Vector3(0.04, 0.6, 1.1), Vector3(3.51, 1.32, 0), "metal_dark", 1)
	for s: float in [-1.0, 1.0]:
		put(Kit.cyl(0.13, 0.13, 0.06, 12), Kit.at(Vector3(3.52, 1.3, s * 0.82), 0.0, Vector3(0, 0, 90)), "ceramic", 1)
		b(Vector3(1.3, 0.1, 0.4), Vector3(2.6, 1.22, s * 1.0), "olive_dark", 1, 0.03)
	b(Vector3(4.7, 0.5, 2.3), Vector3(-1.2, 1.25, 0), "olive", 0, 0.02)
	put(Kit.extrude(PackedVector2Array([Vector2(-1.15, 0), Vector2(1.15, 0), Vector2(1.12, 1.15), Vector2(0.8, 1.5), Vector2(0, 1.62), Vector2(-0.8, 1.5), Vector2(-1.12, 1.15)]), 4.6, "truck_top"), Kit.at(Vector3(-1.2, 1.48, 0), 90.0), "canvas", 0)
	for i in 5:
		b(Vector3(0.05, 1.16, 2.34), Vector3(-3.3 + i * 1.05, 2.06, 0), "olive_dark", 1)
	for x: float in [2.55, -1.6, -2.75]:
		for s: float in [-1.0, 1.0]:
			_wheel(Vector3(x, 0, s * 0.95), 0.52, 0.34, "olive_dark")
	solid(Vector3(0, 1.5, 0), Vector3(7.3, 3.0, 2.3))
	F = o


## Antena con luz roja y plato que gira.
func _radar(p: Vector3) -> void:
	var o := frame(p)
	for k in 3:
		var a := TAU * k / 3.0
		rod(Vector3(cos(a) * 0.55, 0, sin(a) * 0.55), Vector3(cos(a) * 0.18, 12, sin(a) * 0.18), 0.045, "metal", 0, 5)
		for i in 9:
			var h := i * 1.3
			var r0 := lerpf(0.55, 0.18, h / 12.0)
			var r1 := lerpf(0.55, 0.18, (h + 1.3) / 12.0)
			var a2 := a + TAU / 3.0
			rod(Vector3(cos(a) * r0, h, sin(a) * r0), Vector3(cos(a2) * r1, h + 1.3, sin(a2) * r1), 0.022, "metal", 1, 4)
	put(Kit.cyl(0.12, 0.12, 0.24, 10), Kit.at(Vector3(0, 12.15, 0)), "red_glow", 1)
	b(Vector3(2.4, 1.6, 1.8), Vector3(3.6, 0.8, 0.4), "olive", 0, 0.04)
	solid(Vector3(3.6, 0.8, 0.4), Vector3(2.4, 1.6, 1.8))
	solid(Vector3(0, 1.5, 0), Vector3(1.0, 3.0, 1.0))
	F = o
	var dish := Node3D.new()
	dish.position = p + Vector3(3.6, 1.75, 0.4)
	add_child(dish)
	for e: Array in [[Kit.cyl(0.08, 0.12, 0.7, 10), Vector3(0, 0.35, 0), Vector3.ZERO], [Kit.bbox(Vector3(2.2, 0.72, 0.1), 0.04), Vector3(0, 0.95, 0), Vector3(-0.25, 0, 0)], [Kit.cyl(0.03, 0.03, 0.8, 6), Vector3(0, 0.85, -0.4), Vector3(PI * 0.5, 0, 0)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.position = e[1]
		mi.rotation = e[2]
		mi.material_override = LootMesh.mat("radar", Color(0.32, 0.36, 0.26), 0.2, 0.6)
		dish.add_child(mi)
	animate(func(d: float) -> void: dish.rotation.y += 1.4 * d)


## Lo que se ve al otro lado de la valla: pinos, postes de la luz y unas lomas.
func _outside() -> void:
	for i in 34:
		var a := TAU * i / 34.0
		var r := 1.0 + 0.16 * sin(i * 5.3)
		var p := Vector3(cos(a) * 46.0 * r, -0.05, sin(a) * 40.0 * r)
		if absf(p.x) < 9.0 and p.z > 0.0:
			continue
		if i % 4 == 3:
			tree(p, 7.0 + sin(i * 2.1), i, i % 3 == 0, false)
		else:
			pine(p, 10.0 + 3.0 * sin(i * 3.3), i)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		put(Kit.rock(1.0, i % 8), Transform3D(Basis(Vector3.UP, a).scaled(Vector3(26, 7.0 + 2.0 * sin(i * 2.0), 18)), Vector3(cos(a) * 66.0, -2.5, sin(a) * 60.0)), "grass", 0)
	for i in 4:
		pole(Vector3(8.0, 0, 28 + i * 14.0), 90)


func _sign(p: Vector3, yaw: float, big: String, small: String, mat := "olive_dark") -> void:
	var o := frame(p, yaw)
	for x: float in [-0.7, 0.7]:
		rod(Vector3(x, 0, 0), Vector3(x, 1.75, 0), 0.03, "metal", 1, 5)
	b(Vector3(1.75, 0.72, 0.05), Vector3(0, 1.42, 0.02), mat, 1, 0.01)
	F = o
	var at := Kit.at(p, yaw)
	_text(at * Vector3(0, 1.52, 0.055), yaw, big, 0.0023)
	_text(at * Vector3(0, 1.26, 0.055), yaw, small, 0.0012)


func _text(p: Vector3, yaw: float, t: String, size: float) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = UiTheme.bold_font()
	l.font_size = 64
	l.pixel_size = size
	l.modulate = Color(0.95, 0.94, 0.86)
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = p
	l.rotation.y = deg_to_rad(yaw)
	add_child(l)


## Aquí no camina nadie que necesite un mapa.
func _bake_navigation() -> void:
	for m in _movables:
		add_child(m)
