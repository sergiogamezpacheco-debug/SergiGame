class_name LevelGranja
extends NightLights
## GRANJA: primer mapa del modo Zombis. Granja aislada con una casa de dos plantas (el futuro refugio),
## granero, cobertizo, huerto, maizal, campo de trigo, camino de acceso y un prado despejado.
## El sur es +z (por donde llega el camino). La casa está en el centro, a 0,3 m del suelo.
##
## Aquí solo está el escenario. Los puntos de abajo son los sitios que usarán las fases siguientes;
## la prueba automática comprueba que se llega andando a todos.

const HALF := 62.0     # límite jugable en x y z
const FLOOR_Y := 0.3   # suelo de la planta baja
const UPPER_Y := 4.0   # suelo de la planta alta

## Habitaciones de la casa: {nombre: centro despejado}.
var rooms := {}
## Accesos a la planta baja: {pos, normal (hacia fuera), kind, w, h}. Los huecos no se estrechan.
var entries: Array[Dictionary] = []
## Todo lo que cuenta como casa: dentro, cada puerta y ventana se puede tapiar.
var house_box := aabb(-12.6, 12.6, 0.0, 9.0, -8.6, 8.6)
## Rutas para trepar a los tejados: por el alero del porche y por la chimenea hasta el tejado de la casa. Puntos de
## los pies, de abajo arriba. Las de las ventanas altas las busca solas ZombiePortal.
var climb_routes: Array[PackedVector3Array] = [
	PackedVector3Array([Vector3(-8.6, 0.3, 12.9), Vector3(-8.6, 0.3, 12.2), Vector3(-8.6, 4.0, 12.2), Vector3(-8.6, 4.15, 10.6)]),
	PackedVector3Array([Vector3(4.2, 0.3, 12.9), Vector3(4.2, 0.3, 12.2), Vector3(4.2, 4.0, 12.2), Vector3(4.2, 4.15, 10.6)]),
	PackedVector3Array([Vector3(8.9, 0.3, 12.9), Vector3(8.9, 0.3, 12.2), Vector3(8.9, 4.0, 12.2), Vector3(8.9, 4.15, 10.6)]),
	PackedVector3Array([Vector3(-13.9, 0.3, 3.5), Vector3(-13.18, 0.3, 3.5), Vector3(-13.18, 12.45, 3.5), Vector3(-11.4, 12.45, 3.5), Vector3(-11.2, 10.4, 3.5)]),
]
## Bordes del mapa desde los que podrán aparecer zombis.
var zombie_spawns: Array[Vector3] = []
## Prado del helicóptero.
var landing := {"pos": Vector3(-38, 0, 36), "radius": 13.0}


func build() -> void:
	level_id = "granja"
	title = "GRANJA"
	player_start = Vector3(6, 0.1, 40)
	player_yaw = 0.0
	kill_y = -10.0
	farm_palette()
	setup_environment(Color(0.20, 0.23, 0.27), Color(0.62, 0.48, 0.31), Color(0.17, 0.15, 0.11), Color(0.60, 0.60, 0.62), 0.62,
		Color(0.45, 0.39, 0.30), 0.0052, Color(1.0, 0.80, 0.55), 1.15, Vector3(-33, 52, 0))
	_terrain()
	var o := frame(Vector3(0, FLOOR_Y, 0))
	_house_shell()
	_ground_floor()
	_upper_floor()
	_house_roof()
	F = o
	_porch()
	_yard()
	_barn()
	_shed()
	_fields()
	_road()
	_edges()
	_night_lights()
	_barbed_wire()
	_markers()
	nav_cell = 0.25
	nav_radius = 0.5
	nav_areas = [aabb(-HALF, HALF, -1.0, 15.0, -HALF, HALF)]      # hasta el tejado de la casa


# ============================================================ terreno

func _terrain() -> void:
	_tiled_box(Vector3(0, -0.5, 0), Vector3(192, 1, 192), M["grass"], 0, 32.0)
	col_box(Vector3(0, -1.0, 0), Vector3(2 * HALF + 10, 2, 2 * HALF + 10))
	for e: Array in [[-HALF - 1, -HALF, -HALF, HALF], [HALF, HALF + 1, -HALF, HALF], [-HALF, HALF, -HALF - 1, -HALF], [-HALF, HALF, HALF, HALF + 1]]:
		boundary(e[0], e[1], e[2], e[3], -1.0, 30.0)


# ============================================================ casa

func _house_shell() -> void:
	# Cimientos (se ven alrededor) y suelo de la planta baja.
	b(Vector3(24.5, 0.34, 16.5), Vector3(0, -0.21, 0), "brick", 0)
	slab(-12, 12, -8, 8, 0.0, 0.28, "floor_wood", "wood_dark")
	b(Vector3(8.85, 0.02, 7.85), Vector3(7.5, 0.01, 4.0), "tiles", 0)     # cocina
	b(Vector3(8.85, 0.02, 7.85), Vector3(7.5, 0.01, -4.0), "tiles", 0)    # baño y despensa
	var up := UPPER_Y - FLOOR_Y
	for f in 2:
		var y := up * f
		var h := up if f == 0 else 3.4
		var win: Array = []
		# fachada sur, de oeste a este (fuera = +z): se recorre de este a oeste
		win = [window(2.5), window(6.5), window(17.5), window(21.5)]
		win.append(door(12.0, "green_paint") if f == 0 else window(12.0))
		fwall(Vector3(12, y, 7.85), Vector3(-12, y, 7.85), h, "siding", "wall_plain", win)
		# fachada norte
		win = [window(4.5), window(22.0 if f == 0 else 19.5)]
		if f == 0:
			win.append(window(17.2, 1.5))
			win.append(door(13.0, "green_paint"))
		else:
			win.append(window(13.0))
		fwall(Vector3(-12, y, -7.85), Vector3(12, y, -7.85), h, "siding", "wall_plain", win)
		# oeste (chimenea en z = 3,5) y este
		win = [window(3.5), window(8.7), window(14.4)]
		fwall(Vector3(-11.85, y, 8), Vector3(-11.85, y, -8), h, "siding", "wall_plain", [window(1.6, 1.7), window(7.4, 1.7), window(12.5)])
		win = [window(4.0), window(13.5)]
		if f == 0:
			win.append(door(10.0, "green_paint"))
		fwall(Vector3(11.85, y, -8), Vector3(11.85, y, 8), h, "siding", "wall_plain", win)
		# esquineros y cornisa entre plantas
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b(Vector3(0.36, h, 0.36), Vector3(sx * 11.9, y + h * 0.5, sz * 7.9), "wood_white", 0)
		for sz: float in [-1.0, 1.0]:
			b(Vector3(24.3, 0.24, 0.1), Vector3(0, y + h - 0.12, sz * 8.04), "wood_white", 1)
			b(Vector3(0.1, 0.24, 16.2), Vector3(sz * 12.04, y + h - 0.12, 0), "wood_white", 1)
	# forjado con el hueco de la escalera (x -3..-1, z -3,5..3)
	for r: Array in [[-11.7, -3, -7.7, 7.7], [-1, 11.7, -7.7, 7.7], [-3, -1, -7.7, -3.5], [-3, -1, 3, 7.7]]:
		slab(r[0], r[1], r[2], r[3], up, 0.3, "floor_wood", "ceiling")
	for x in range(-10, 12, 3):   # vigas vistas
		if x < -3 or x > -1:
			b(Vector3(0.16, 0.14, 15.4), Vector3(x + 0.5, up - 0.36, 0), "wood_dark", 1)


## Papel pintado o azulejo: una lámina sobre las caras interiores de una habitación.
func _paper(x0: float, x1: float, z0: float, z1: float, y: float, h: float, mat: String, faces: String, holes := {}) -> void:
	for c in faces:
		var a: Vector3
		var e: Vector3
		match c:
			"n": a = Vector3(x0, y, z0); e = Vector3(x1, y, z0)
			"s": a = Vector3(x1, y, z1); e = Vector3(x0, y, z1)
			"e": a = Vector3(x1, y, z0); e = Vector3(x1, y, z1)
			_: a = Vector3(x0, y, z1); e = Vector3(x0, y, z0)
		var l := a.distance_to(e)
		var old := F
		F = F * Transform3D(Basis(Vector3.UP, atan2(-(e.z - a.z), e.x - a.x)), a)
		var x := 0.0
		var hs: Array = holes.get(c, [])
		hs.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["at"] < q["at"])
		for o: Dictionary in hs:
			var u: float = o["at"] - o["w"] * 0.5
			var v: float = o["at"] + o["w"] * 0.5
			_sheet(x, u, 0.0, h, mat)
			_sheet(u, v, 0.0, o["y0"], mat)
			_sheet(u, v, o["y1"], h, mat)
			x = v
		_sheet(x, l, 0.0, h, mat)
		F = old


func _sheet(a: float, e: float, y0: float, y1: float, mat: String) -> void:
	if e - a > 0.02 and y1 - y0 > 0.02:
		b(Vector3(e - a, y1 - y0, 0.02), Vector3((a + e) * 0.5, (y0 + y1) * 0.5, 0.008), mat, 0)


func _ground_floor() -> void:
	var h := UPPER_Y - FLOOR_Y - 0.3
	# tabiques: pasillo oeste, pasillo este, salón/dormitorio, cocina/fondo, baño/despensa
	fwall(Vector3(-3.1, 0, 7.7), Vector3(-3.1, 0, -7.7), h, "wall_cream", "wall_plain", [gap(2.2, 3.0), door(13.7)], 0.2)
	fwall(Vector3(3.1, 0, -7.7), Vector3(3.1, 0, 7.7), h, "wall_cream", "wall_plain", [door(3.7), gap(12.7, 2.6)], 0.2)
	fwall(Vector3(-11.7, 0, -1), Vector3(-3.2, 0, -1), h, "wall_rose", "wall_green", [door(2.0)], 0.2)
	fwall(Vector3(11.7, 0, 0), Vector3(3.2, 0, 0), h, "wall_blue", "wall_plain", [door(1.7)], 0.2)
	fwall(Vector3(7.5, 0, -0.1), Vector3(7.5, 0, -7.7), h, "tiles_wall", "wall_plain", [], 0.2)
	_hall()
	_living_room()
	_bedroom_down()
	_kitchen()
	_bathroom()
	_pantry()


func _hall() -> void:
	rooms["pasillo"] = Vector3(1.2, FLOOR_Y, 0)
	wood_stairs(Vector3(-2, 0, 3), 2.0, UPPER_Y - FLOOR_Y, 6.5)
	var up := UPPER_Y - FLOOR_Y
	railing(Vector3(-1.0, 0.1, 2.8), Vector3(-1.0, up, -3.4), "wood_dark", 0.3)
	rug(Vector3(0.9, 0, 0.6), 1.5, 8.5, "cloth_red")
	drawers(Vector3(2.65, 0, 1.2), -90, Vector3(1.4, 0.85, 0.42), 1, "wood_dark")
	lantern(Vector3(2.65, 0.88, 1.6), 1.0, 9.0)
	picture(Vector3(3.0, 1.9, 1.2), -90, 0.9, 0.7, 7.0)
	picture(Vector3(3.0, 1.9, -1.8), -90, 0.5, 0.65, 0.0, "cloth_brown")
	ceiling_lamp(Vector3(0.6, up - 0.3, 5.6), 0.8)
	# maletas abandonadas junto a la puerta
	suitcase(Vector3(2.3, 0, 6.9), 24, "cloth_blue")
	suitcase(Vector3(1.75, 0, 7.2), -12)
	b(Vector3(0.72, 0.2, 0.5), Vector3(2.4, 0.1, 6.2), "cloth_red", 2, 0.04, 40)
	# perchero
	for i in 4:
		b(Vector3(0.05, 0.05, 0.14), Vector3(-2.7 + i * 0.35, 1.85, 7.62), "metal_dark", 2)
	b(Vector3(1.5, 0.12, 0.04), Vector3(-2.2, 1.85, 7.68), "wood_dark", 2)
	b(Vector3(0.42, 0.95, 0.16), Vector3(-2.35, 1.4, 7.55), "cloth_green", 2, 0.05)
	litter(Vector3(1, 0, -4.5), 1.6, 9, 1)
	stain(Vector3(0.9, 0.035, 2.6), 0.6, 1)
	stain(Vector3(1.2, 0.01, -5.4), 0.8, 2)


func _living_room() -> void:
	rooms["salón"] = Vector3(-6.2, FLOOR_Y, 4.2)
	fireplace(Vector3(-11.35, 0, 3.5), 90, UPPER_Y - FLOOR_Y - 0.3)
	rug(Vector3(-7.9, 0, 3.6), 3.2, 4.0, "cloth_blue")
	sofa(Vector3(-7.6, 0, 1.5), 0, 3, "cloth_brown")
	sofa(Vector3(-8.6, 0, 6.2), 205, 1, "cloth_green")
	table(Vector3(-8.5, 0, 3.6), Vector3(1.3, 0.45, 0.7), 84, "wood_dark")
	old_tv(Vector3(-11.3, 0, 0.75), 60)
	shelf(Vector3(-5.6, 0, -0.68), 0, "books", 2.2, 2.4, 1)
	drawers(Vector3(-3.55, 0, 1.9), -90, Vector3(1.5, 0.9, 0.45), 2)
	lantern(Vector3(-3.55, 0.93, 1.5), 0.9)
	picture(Vector3(-3.22, 1.9, 2.0), -90, 1.0, 0.7, -5.0, "cloth_blue")
	picture(Vector3(-11.05, 2.35, 3.5), 90, 1.2, 0.75, 3.0, "cloth_green")
	chair(Vector3(-5.6, 0, 6.6), 130, true)
	litter(Vector3(-6.5, 0, 4.5), 2.4, 12, 2)
	ceiling_lamp(Vector3(-6.6, UPPER_Y - FLOOR_Y - 0.3, 3.4), 0.55)


func _bedroom_down() -> void:
	rooms["dormitorio de abajo"] = Vector3(-6.0, FLOOR_Y, -3.2)
	bed(Vector3(-9.3, 0, -6.5), 0, 1.8, "cloth_red")
	drawers(Vector3(-11.3, 0, -7.1), 0, Vector3(0.6, 0.6, 0.45), 2)
	lantern(Vector3(-11.3, 0.62, -7.1), 0.9)
	wardrobe(Vector3(-4.6, 0, -7.35), 0, true)
	drawers(Vector3(-6.6, 0, -1.4), 180, Vector3(1.4, 0.95, 0.5), 3)
	b(Vector3(0.9, 0.8, 0.05), Vector3(-6.6, 1.6, -1.13), "wood_dark", 1)
	b(Vector3(0.78, 0.68, 0.03), Vector3(-6.6, 1.6, -1.165), "window_dark", 1)
	rug(Vector3(-7.0, 0, -4.2), 2.2, 1.6, "cloth_green", 6)
	picture(Vector3(-11.68, 1.95, -5.6), 90, 0.6, 0.8, -8.0)
	litter(Vector3(-5.5, 0, -4.5), 1.8, 8, 3)
	stain(Vector3(-7.4, 0.03, -4.9), 0.55, 3)


func _kitchen() -> void:
	rooms["cocina"] = Vector3(4.6, FLOOR_Y, 2.4)
	_paper(3.2, 11.7, 0.1, 7.7, 0.0, 1.2, "tiles_wall", "n", {"n": [door(6.8)]})
	counter(Vector3(6.15, 0, 0.46), 0, ["door", "sink", "door", "stove", "door"])
	wall_units(Vector3(6.15, 1.75, 0.3), 0, 5)
	fridge(Vector3(3.7, 0, 0.55), 0)
	table(Vector3(8.1, 0, 5.0), Vector3(2.2, 0.8, 1.1), 0)
	chair(Vector3(7.5, 0, 5.95), 180)
	chair(Vector3(8.8, 0, 4.05), -8)
	chair(Vector3(6.4, 0, 5.1), 95)
	chair(Vector3(10.0, 0, 6.3), 40, true)
	for i in 3:
		put(Kit.cyl(0.05, 0.13, 0.03, 9), Kit.at(Vector3(7.5 + i * 0.6, 0.82, 5.0 + 0.25 * (i % 2)), 0), "ceramic", 2)
		put(Kit.cyl(0.04, 0.035, 0.11, 7), Kit.at(Vector3(7.75 + i * 0.6, 0.86, 4.8)), "metal", 2)
	lantern(Vector3(8.3, 0.8, 5.25), 0.8)
	ceiling_lamp(Vector3(8.1, UPPER_Y - FLOOR_Y - 0.3, 5.0), 0.7)
	shelf(Vector3(4.6, 0, 7.45), 180, "jars", 1.2, 1.9, 2)
	litter(Vector3(6, 0.02, 3), 2.0, 9, 4)
	for i in 5:
		put(Kit.rock(0.09, i), Kit.at(Vector3(5.4 + i * 0.32, 0.06, 2.0 + 0.4 * (i % 3))), "ceramic", 2)


func _bathroom() -> void:
	rooms["baño"] = Vector3(5.2, FLOOR_Y, -4.2)
	_paper(3.2, 7.4, -7.7, -0.1, 0.0, 2.0, "tiles_wall", "nsw", {"n": [{"at": 2.0, "w": 1.5, "y0": 0.75, "y1": 3.0}], "w": [door(3.7)]})
	bathtub(Vector3(4.4, 0, -0.62), 180)
	toilet(Vector3(7.05, 0, -6.6), -90)
	washbasin(Vector3(7.1, 0, -3.6), -90)
	b(Vector3(0.9, 0.03, 0.6), Vector3(5.4, 0.03, -2.0), "cloth_blue", 2, 0.0, 12)
	crate(Vector3(3.65, 0, -7.2), 0.55, 10)
	lantern(Vector3(3.65, 0.56, -7.2), 0.8, 7.0)
	stain(Vector3(5.3, 0.02, -5.4), 0.7, 5)


func _pantry() -> void:
	rooms["despensa"] = Vector3(9.4, FLOOR_Y, -3.8)
	shelf(Vector3(7.85, 0, -2.4), 90, "jars", 2.4, 2.4, 6)
	shelf(Vector3(7.85, 0, -5.2), 90, "boxes", 2.4, 2.4, 7)
	washing_machine(Vector3(11.25, 0, -6.9), -90)
	crate(Vector3(11.2, 0, -2.2), 0.8, 8)
	crate(Vector3(11.2, 0.8, -2.2), 0.6, 24)
	for i in 3:   # sacos
		put(LowPoly.block(Vector3(0.75, 0.32, 0.5), 0.14, 0.8, 0.05, i), Kit.at(Vector3(11.1, 0.16 + 0.26 * i, -5.6), 80 + i * 9), "cloth", 1)
	solid(Vector3(11.1, 0.45, -5.6), Vector3(0.6, 0.9, 0.8))
	ceiling_lamp(Vector3(9.6, UPPER_Y - FLOOR_Y - 0.3, -3.8), 0.7, 8.0)


func _upper_floor() -> void:
	var y := UPPER_Y - FLOOR_Y
	var h := 3.4
	fwall(Vector3(-3.1, y, 7.7), Vector3(-3.1, y, -7.7), h, "wall_cream", "wall_plain", [door(2.2), door(13.7)], 0.2)
	fwall(Vector3(3.1, y, -7.7), Vector3(3.1, y, 7.7), h, "wall_cream", "wall_plain", [door(3.7), door(12.7)], 0.2)
	fwall(Vector3(-11.7, y, -1), Vector3(-3.2, y, -1), h, "wall_blue", "wall_rose", [], 0.2)
	fwall(Vector3(11.7, y, 0), Vector3(3.2, y, 0), h, "wall_plain", "wall_green", [], 0.2)
	slab(-11.9, 11.9, -7.9, 7.9, y + h + 0.16, 0.16, "wood_grey", "ceiling")
	var o := frame(Vector3(0, y, 0))
	# distribuidor
	rooms["distribuidor"] = Vector3(1.0, UPPER_Y, 0)
	railing(Vector3(-0.95, 0, 3.05), Vector3(-0.95, 0, -3.5), "wood_dark")
	railing(Vector3(-3.0, 0, 3.05), Vector3(-0.95, 0, 3.05), "wood_dark")
	rug(Vector3(1.0, 0, 0), 1.3, 7.0, "cloth_green")
	drawers(Vector3(2.7, 0, 0.6), -90, Vector3(1.1, 0.85, 0.4), 2)
	lantern(Vector3(2.7, 0.88, 0.6), 0.9)
	picture(Vector3(3.0, 1.9, -1.8), -90, 0.7, 0.5, -11.0, "cloth_blue")
	ceiling_lamp(Vector3(1.0, h, -5.2), 0.6)
	litter(Vector3(0.8, 0, -5), 1.6, 7, 8)
	# dormitorio principal
	rooms["dormitorio principal"] = Vector3(-5.6, UPPER_Y, 2.6)
	bed(Vector3(-8.0, 0, 0.35), 0, 2.0, "cloth_blue")
	for x: float in [-9.5, -6.5]:
		drawers(Vector3(x, 0, -0.6), 0, Vector3(0.6, 0.6, 0.45), 2)
	lantern(Vector3(-6.5, 0.62, -0.6), 0.9)
	wardrobe(Vector3(-11.3, 0, 3.4), 90, false)
	drawers(Vector3(-3.55, 0, 2.6), -90, Vector3(1.4, 0.95, 0.5), 3)
	rug(Vector3(-8.0, 0, 3.4), 3.0, 2.0, "cloth_red", -4)
	chair(Vector3(-10.6, 0, 7.0), 150)
	picture(Vector3(-8.0, 1.95, -0.88), 0, 1.1, 0.7, 4.0, "cloth_brown")
	litter(Vector3(-6, 0, 5), 2.0, 8, 9)
	# cuarto de los niños
	rooms["cuarto de los niños"] = Vector3(-6.6, UPPER_Y, -4.4)
	bunk_bed(Vector3(-11.05, 0, -2.3), 0)
	bed(Vector3(-9.9, 0, -6.5), 0, 1.0, "cloth_green")
	table(Vector3(-4.6, 0, -1.55), Vector3(1.4, 0.7, 0.65), 0)
	chair(Vector3(-4.6, 0, -2.3), 170)
	shelf(Vector3(-6.9, 0, -1.32), 180, "boxes", 1.4, 1.3, 11)
	rug(Vector3(-7.2, 0, -4.4), 2.2, 2.2, "cloth_blue", 20)
	for i in 9:   # cubos de juguete
		b(Vector3.ONE * 0.13, Vector3(-7.6 + 0.29 * (i % 4), 0.1 + (0.13 if i == 8 else 0.0), -4.7 + 0.3 * (i / 4)), ["paint_red", "paint_blue", "paint_yellow", "paint_green"][i % 4], 2, 0.0, i * 31.0)
	put(Kit.rock(0.16, 3), Kit.at(Vector3(-6.4, 0.16, -5.2)), "paint_red", 2)
	picture(Vector3(-3.22, 1.7, -3.2), -90, 0.6, 0.45, 9.0, "paint_yellow")
	# despacho
	rooms["despacho"] = Vector3(6.4, UPPER_Y, 3.2)
	table(Vector3(8.6, 0, 1.0), Vector3(1.9, 0.78, 0.85), 0, "wood_dark")
	chair(Vector3(8.5, 0, 1.95), 172)
	lantern(Vector3(9.2, 0.78, 0.9), 0.9)
	b(Vector3(0.5, 0.3, 0.26), Vector3(8.2, 0.94, 0.85), "metal_dark", 2, 0.02)   # radio
	rod(Vector3(8.4, 1.08, 0.85), Vector3(8.6, 1.65, 0.85), 0.008, "metal", 2, 4)
	shelf(Vector3(5.4, 0, 0.34), 0, "books", 2.2, 2.4, 12)
	shelf(Vector3(11.45, 0, 1.3), -90, "books", 1.8, 2.4, 13)
	sofa(Vector3(10.0, 0, 6.6), 215, 1, "cloth_red")
	rug(Vector3(7.4, 0, 4.4), 3.0, 2.2, "cloth_brown", 8)
	b(Vector3(1.6, 1.0, 0.03), Vector3(8.6, 1.9, 0.12), "cloth", 1)              # mapa en la pared
	for i in 5:
		b(Vector3(0.05, 0.05, 0.03), Vector3(8.1 + i * 0.24, 1.7 + 0.17 * ((i * 2) % 4), 0.15), "paint_red", 2)
	litter(Vector3(7, 0, 4), 2.2, 11, 14)
	# trastero
	rooms["trastero"] = Vector3(6.0, UPPER_Y, -4.0)
	for c: Array in [[10.9, -1.0, 0.9], [10.8, -2.1, 0.7], [9.8, -0.9, 0.7], [11.1, -6.9, 0.8]]:
		crate(Vector3(c[0], 0, c[1]), c[2], c[0] * 13.0)
	crate(Vector3(10.9, 0.9, -1.0), 0.6, 30)
	carton(Vector3(4.0, 0, -0.8), Vector3(0.9, 0.6, 0.7), 8)
	carton(Vector3(4.05, 0.6, -0.8), Vector3(0.6, 0.45, 0.5), -14)
	carton(Vector3(5.2, 0, -0.75), Vector3(0.7, 0.8, 0.6), -5)
	shelf(Vector3(4.9, 0, -7.45), 0, "boxes", 2.0, 2.3, 15)
	sofa(Vector3(9.2, 0, -5.2), 140, 2, "cloth")
	lantern(Vector3(10.8, 0.7, -2.1), 0.8, 8.0)
	litter(Vector3(7, 0, -3.5), 2.0, 8, 16)
	F = o


func _house_roof() -> void:
	var y := UPPER_Y - FLOOR_Y + 3.4
	var prof := PackedVector2Array([Vector2(-9.0, -0.35), Vector2(0, 4.3), Vector2(9.0, -0.35)])
	froof(prof, 25.6, Vector3(0, y + 0.3, 0), 90, "roof")
	for s: float in [-1.0, 1.0]:
		gable(PackedVector2Array([Vector2(-7.95, 0), Vector2(7.95, 0), Vector2(0, 4.12)]), Vector3(s * 11.88, y, 0), 90, "siding", "house_gable")
		# ventanuco del desván
		b(Vector3(0.1, 1.3, 1.1), Vector3(s * 12.0, y + 1.5, 0), "wood_white", 1)
		b(Vector3(0.12, 1.05, 0.85), Vector3(s * 12.01, y + 1.5, 0), "window_dark", 1)
	b(Vector3(25.7, 0.16, 0.5), Vector3(0, y + 4.56, 0), "roof", 1, 0.04)
	# buhardillas
	for x: float in [-6.0, 6.0]:
		var o := frame(Vector3(x, y + 1.05, 5.1))
		b(Vector3(1.9, 1.7, 2.6), Vector3(0, 0.6, 0), "siding", 0)
		b(Vector3(1.2, 1.1, 0.08), Vector3(0, 0.75, 1.3), "wood_white", 1)
		b(Vector3(1.0, 0.9, 0.1), Vector3(0, 0.75, 1.31), "window_dark", 1)
		froof(PackedVector2Array([Vector2(-1.25, 1.35), Vector2(0, 2.3), Vector2(1.25, 1.35)]), 3.4, Vector3(0, 0, -0.1), 0, "roof", 0.12)
		put(Kit.extrude(PackedVector2Array([Vector2(-0.95, 1.4), Vector2(0.95, 1.4), Vector2(0, 2.15)]), 2.6, "farm_dormer"), Transform3D.IDENTITY, "siding", 0)
		solid(Vector3(0, 0.6, 0), Vector3(1.9, 1.7, 2.6))
		F = o
	# chimenea por fuera de la fachada oeste
	b(Vector3(0.7, 12.4, 1.7), Vector3(-12.35, 5.9, 3.5), "brick", 0)
	b(Vector3(0.95, 0.3, 1.95), Vector3(-12.35, 12.1, 3.5), "stone", 0)
	for z: float in [3.1, 3.9]:
		put(Kit.cyl(0.18, 0.15, 0.6, 8), Kit.at(Vector3(-12.35, 12.5, z)), "brick", 1)
	solid(Vector3(-12.35, 5.9, 3.5), Vector3(0.7, 12.4, 1.7))


func _porch() -> void:
	var o := frame(Vector3(0, FLOOR_Y, 0))
	slab(-11, 11, 8.0, 11.2, 0.0, 0.3, "wood_grey", "wood_dark")
	froof(PackedVector2Array([Vector2(-1.9, 0.62), Vector2(1.95, 0.0)]), 22.8, Vector3(0, 3.35, 9.75), -90, "roof")
	for x: float in [-10.8, -6.4, -2.0, 2.0, 6.4, 10.8]:
		b(Vector3(0.2, 3.3, 0.2), Vector3(x, 1.65, 11.0), "wood_white", 0, 0.02)
		b(Vector3(0.32, 0.2, 0.32), Vector3(x, 0.1, 11.0), "wood_white", 1)
		b(Vector3(0.32, 0.14, 0.32), Vector3(x, 3.2, 11.0), "wood_white", 1)
		solid(Vector3(x, 1.65, 11.0), Vector3(0.2, 3.3, 0.2))
	for x: Array in [[-10.8, -6.4], [-6.4, -2.0], [2.0, 6.4]]:
		railing(Vector3(x[0], 0, 11.0), Vector3(x[1], 0, 11.0))
	for z: float in [11.35]:
		b(Vector3(4.0, 0.16, 0.7), Vector3(0, -0.2, z + 0.15), "wood_grey", 1)
	solid(Vector3(0, -0.21, 11.5), Vector3(4.0, 0.18, 0.7))
	# banco, mecedora, macetas y leña
	b(Vector3(1.9, 0.08, 0.5), Vector3(-4.0, 0.46, 8.7), "wood", 1)
	b(Vector3(1.9, 0.5, 0.06), Vector3(-4.0, 0.8, 8.44), "wood", 1)
	for x: float in [-4.8, -3.2]:
		b(Vector3(0.08, 0.46, 0.46), Vector3(x, 0.23, 8.7), "wood", 1)
	solid(Vector3(-4.0, 0.45, 8.65), Vector3(1.9, 0.9, 0.55))
	for x: float in [-1.7, 1.7]:
		put(Kit.cyl(0.2, 0.28, 0.45, 9), Kit.at(Vector3(x, 0.22, 8.55)), "brick", 1)
		plant("grass", Vector3(x, 0.4, 8.55), "corn_dry", 3, 1.3, 1)
	for i in 14:
		put(Kit.cyl(0.11, 0.11, 0.9, 6), Kit.at(Vector3(8.0 + (i % 5) * 0.23 + 0.11 * (i / 5), 0.12 + 0.2 * (i / 5), 8.65), 0, Vector3(90, 0, 0)), "bark", 1)
	solid(Vector3(8.5, 0.35, 8.65), Vector3(1.4, 0.7, 0.9))
	lantern(Vector3(-3.4, 0.5, 8.7), 1.0, 10.0)
	stain(Vector3(0.4, 0.012, 9.4), 0.7, 7)
	F = o
	# peldaños de las otras dos puertas (norte y este)
	for s: Array in [[Vector3(1.0, 0.08, -8.55), Vector3(3.0, 0.16, 1.0)], [Vector3(12.55, 0.08, 2.0), Vector3(1.0, 0.16, 3.0)]]:
		b(s[1], s[0], "stone", 1, 0.03)
		solid(s[0], s[1])


# ============================================================ patio y edificios

func _yard() -> void:
	# huerto detrás de la casa, con espantapájaros
	for x: float in [-9.0, -6.6, -4.2]:
		b(Vector3(1.5, 0.14, 8.0), Vector3(x, 0.05, -17.5), "soil", 1)
		for i in 8:
			if (i + int(x)) % 5 != 0:
				plant("cabbage", Vector3(x, 0.1, -21 + i), "grass_blade", i, 1.2, 1)
	scarecrow(Vector3(-5.4, 0, -14.6), 200)
	fence(Vector3(-11, 0, -23), Vector3(-2, 0, -23), 0.0, 1, "wood_white")
	fence(Vector3(-11, 0, -23), Vector3(-11, 0, -13), 0.25, 2, "wood_white")
	well(Vector3(7.5, 0, -14.5), 20)
	# tendedero
	for x: float in [14.5, 20.5]:
		b(Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, -9), "wood_grey", 1)
		b(Vector3(0.08, 0.08, 1.2), Vector3(x, 2.2, -9), "wood_grey", 1)
		solid(Vector3(x, 1.15, -9), Vector3(0.12, 2.3, 0.12))
	for z: float in [-9.5, -8.5]:
		wire(Vector3(14.5, 2.22, z), Vector3(20.5, 2.22, z), 0.12)
	for c: Array in [[15.8, -9.5, "cloth"], [17.4, -9.5, "cloth_blue"], [18.7, -8.5, "cloth_red"]]:
		b(Vector3(1.1, 1.15, 0.02), Vector3(c[0], 1.52, c[1]), c[2], 1, 0.0, 0.0, Vector3(5, 0, 2))
	# tumbas bajo el roble
	tree(Vector3(-17.5, 0, -12.5), 10.5, 3)
	for i in 3:
		grave(Vector3(-20.8 + i * 1.7, 0, -8.4), 0, i)
	# delante: columpio de neumático, buzón, camioneta cargada para huir
	tree(Vector3(-15.0, 0, 14.0), 9.5, 8)
	rod(Vector3(-13.4, 5.2, 14.6), Vector3(-13.4, 1.1, 14.6), 0.02, "cloth", 1, 4)
	put(Kit.torus(0.36, 0.13, TAU, 12, 6), Kit.at(Vector3(-13.4, 0.75, 14.6), 30, Vector3(90, 0, 0)), "rubber", 1)
	pickup(Vector3(12.5, 0, 17.0), 205, "paint_blue", false, true)
	suitcase(Vector3(9.3, 0, 15.6), 60, "cloth_red")
	suitcase(Vector3(9.9, 0, 18.6), -20)
	litter(Vector3(10.5, 0.05, 16.5), 2.5, 10, 20)
	stain(Vector3(9.0, 0.09, 17.4), 0.9, 9)
	windmill(Vector3(22, 0, -22))
	for i in 5:
		bush(Vector3([-11.4, -8.0, 8.8, 13.2, 13.0][i], 0, [12.3, 12.2, 12.2, 7.0, -6.6][i]), 0.8, i)
	fence(Vector3(-13, 0, 21), Vector3(1.5, 0, 21), 0.0, 3, "wood_white")
	fence(Vector3(10.5, 0, 21), Vector3(19, 0, 21), 0.0, 4, "wood_white")
	fence(Vector3(19, 0, 21), Vector3(19, 0, 8), 0.3, 5, "wood_white")


func _barn() -> void:
	# cumbrera a lo largo de x; portones al este (hacia la casa) y al oeste
	var o := frame(Vector3(-38, 0, -18), 90)   # marco: z local = x del mundo, x local = -z
	var w := 8.0
	var l := 11.0
	var h := 4.6
	b(Vector3(w * 2, 0.1, l * 2), Vector3(0, 0.02, 0), "soil", 0)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(-w, 0, -l) if s < 0.0 else Vector3(w, 0, l)
		var e := Vector3(w, 0, -l) if s < 0.0 else Vector3(-w, 0, l)
		fwall(a, e, h, "barn_red", "wood_grey", [{"at": w, "w": 4.6, "y0": 0.0, "y1": 4.0, "kind": "gap"}], 0.24, false)
		var g := Vector3(0, h, s * (l - 0.02))
		gable(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.62, 3.3), Vector2(0, 5.0), Vector2(-w * 0.62, 3.3)]), g, 0, "barn_red", "barn_gable")
		# portón corredero abierto, con aspa blanca, y ventana del pajar
		for k: float in ([-1.0, 1.0] if s > 0.0 else [1.0]):
			var c := Vector3(k * 3.55, 2.0, s * (l + 0.22))
			b(Vector3(2.35, 3.9, 0.1), c, "barn_red", 0)
			for y: float in [-1.85, 0.0, 1.85]:
				b(Vector3(2.35, 0.16, 0.05), c + Vector3(0, y, s * 0.07), "wood_white", 1)
			for t: float in [-1.0, 1.0]:
				b(Vector3(0.14, 3.9, 0.05), c + Vector3(t * 1.1, 0, s * 0.07), "wood_white", 1)
				b(Vector3(0.13, 2.8, 0.05), c + Vector3(0, t * 0.92, s * 0.07), "wood_white", 1, 0.0, 0.0, Vector3(0, 0, 50.0 * t))
			solid(c, Vector3(2.35, 3.9, 0.12))
		b(Vector3(1.9, 1.9, 0.1), g + Vector3(0, 1.7, s * 0.14), "wood_white", 1)
		b(Vector3(1.6, 1.6, 0.12), g + Vector3(0, 1.7, s * 0.15), "burnt", 1)
	fwall(Vector3(w, 0, -l), Vector3(w, 0, l), h, "barn_red", "wood_grey", [window(5.0, 1.6, false), window(16.5, 1.6, false)], 0.24, false)
	fwall(Vector3(-w, 0, l), Vector3(-w, 0, -l), h, "barn_red", "wood_grey", [window(5.0, 1.6, false), door(12.0, "barn_red"), window(18.5, 1.6, false)], 0.24, false)
	froof(PackedVector2Array([Vector2(-w - 0.6, h - 0.45), Vector2(-w * 0.62, h + 3.45), Vector2(0, h + 5.15), Vector2(w * 0.62, h + 3.45), Vector2(w + 0.6, h - 0.45)]), l * 2 + 1.2, Vector3.ZERO, 0, "roof_red")
	# estructura interior
	for z: float in [-7.0, 0.0, 7.0]:
		for x: float in [-4.6, 4.6]:
			b(Vector3(0.28, h + 3.0, 0.28), Vector3(x, (h + 3.0) * 0.5, z), "wood", 0, 0.02)
			solid(Vector3(x, 2.4, z), Vector3(0.28, 4.8, 0.28))
		b(Vector3(9.4, 0.26, 0.24), Vector3(0, h + 3.0, z), "wood", 1)
	# pajar al fondo (oeste) con rampa de tablas
	slab(-7.8, 7.8, -10.8, -4.4, 3.5, 0.2, "wood", "wood_grey")
	wood_stairs(Vector3(6.3, 0, 1.4), 1.8, 3.5, 5.8, "wood", "wood_grey")
	railing(Vector3(5.35, 0.1, 1.2), Vector3(5.35, 3.5, -4.3), "wood_grey", 0.6)
	railing(Vector3(-7.8, 3.5, -4.5), Vector3(5.35, 3.5, -4.5), "wood_grey", 0.6)
	for c: Array in [[-6.6, -9.8, 0], [-5.2, -9.9, 0], [-6.6, -8.8, 90], [-3.6, -9.9, 4], [2.0, -10.0, -6]]:
		bale(Vector3(c[0], 3.5, c[1]), c[2], false)
	bale(Vector3(-6.0, 4.05, -9.8), 8, false)
	bale(Vector3(5.0, 3.5, -9.4), 30, true)
	# establos al norte y al sur
	for z: float in [0.9, 4.0, 7.2]:
		b(Vector3(3.0, 1.4, 0.1), Vector3(-6.4, 0.75, z), "wood_grey", 1)
		solid(Vector3(-6.4, 0.75, z), Vector3(3.0, 1.5, 0.12))
	for z: float in [2.4, 5.6]:
		b(Vector3(1.6, 0.4, 0.6), Vector3(-7.4, 0.3, z), "straw", 1, 0.06, 90)
	hay_cart(Vector3(6.0, 0, 6.6), 90)
	bale(Vector3(-2.9, 0, -8.6), 12, true)
	bale(Vector3(-6.4, 0, -7.2), 80, true)
	for c: Array in [[-4.0, 9.6], [-2.8, 9.9]]:
		bale(Vector3(c[0], 0, c[1]), 5, false)
	lantern(Vector3(-4.0, 0.56, 9.6), 1.2, 13.0)
	lantern(Vector3(2.0, 4.05, -10.0), 1.0, 12.0)
	# herramientas en la pared
	for i in 4:
		rod(Vector3(7.72, 0.3, 8.6 + i * 0.45), Vector3(7.72, 1.9, 8.6 + i * 0.45), 0.025, "wood", 2, 5)
		b(Vector3(0.05, 0.25, 0.28), Vector3(7.7, 0.35, 8.6 + i * 0.45), "metal", 2)
	stain(Vector3(0.6, 0.08, 1.5), 1.2, 12)
	trail([Vector3(0, 0, 9), Vector3(-0.5, 0, 0), Vector3(0, 0, -9)], 2.0, "straw", 0.09, 9)
	F = o
	silo(Vector3(-29.5, 0, -32.5))
	silo(Vector3(-35.5, 0, -33.5), 2.2, 8.5)
	for c: Array in [[-24.5, -28.0, 10], [-23.5, -25.8, 60], [-52.0, -8.5, 30]]:
		bale(Vector3(c[0], 0, c[1]), c[2])


func _shed() -> void:
	var o := frame(Vector3(35, 0, -22), 180)   # la puerta mira al norte local -> hacia la casa
	slab(-4, 4, -3, 3, 0.12, 0.2, "wood_grey", "wood_dark")
	F = F * Kit.at(Vector3(0, 0.12, 0))
	fwall(Vector3(4, 0, 2.9), Vector3(-4, 0, 2.9), 3.5, "wood_grey", "wood", [window(4.0, 1.7, false)], 0.2, false)
	fwall(Vector3(-4, 0, -2.9), Vector3(4, 0, -2.9), 3.5, "wood_grey", "wood", [door(4.0, "wood_dark")], 0.2, false)
	fwall(Vector3(-3.9, 0, 3), Vector3(-3.9, 0, -3), 3.5, "wood_grey", "wood", [], 0.2, false)
	fwall(Vector3(3.9, 0, -3), Vector3(3.9, 0, 3), 3.5, "wood_grey", "wood", [gap(4.2, 2.0)], 0.2, false)
	froof(PackedVector2Array([Vector2(-3.7, 3.25), Vector2(0, 5.0), Vector2(3.7, 3.25)]), 9.0, Vector3.ZERO, 90, "zinc", 0.1)
	for s: float in [-1.0, 1.0]:
		gable(PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(0, 1.36)]), Vector3(s * 3.9, 3.5, 0), 90, "wood_grey", "shed_gable", 0.18)
	table(Vector3(-2.2, 0, 2.3), Vector3(2.4, 0.95, 0.8), 0)
	for i in 5:
		b(Vector3(0.1, 0.08, 0.42), Vector3(-3.0 + i * 0.4, 0.99, 2.3), ["metal", "paint_red", "metal_dark", "paint_yellow", "metal"][i], 2, 0.0, i * 37.0)
	shelf(Vector3(-3.6, 0, -0.6), 90, "boxes", 2.0, 2.0, 21)
	for i in 3:
		put(Kit.cyl(0.29, 0.29, 0.86, 12), Kit.at(Vector3(2.9 - i * 0.66, 0.43, 2.3)), ["paint_red", "paint_blue", "paint_red"][i], 1)
		col_cyl(F * Vector3(2.9 - i * 0.66, 0.43, 2.3), 0.29, 0.86)
	lantern(Vector3(-1.4, 0.95, 2.2), 1.0, 8.0)
	F = o
	plough(Vector3(28.5, 0, -23.5), 70)
	tractor(Vector3(42.5, 0, -14.5), 130)


# ============================================================ cultivos

func _fields() -> void:
	# maizal al este: hileras altas que tapan la vista, con un camino y un claro
	var x := 26.0
	furrows(26, 58, -4, 46)
	var row := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	while x <= 58.0:
		var z := -4.0
		while z <= 46.0:
			var lane := absf(z - (18.0 + 4.0 * sin(x * 0.17))) < 2.2 or absf(x - 41.2) < 1.5
			var ring := Vector2(x - 47.0, z - 32.0).length() < 5.5
			if not lane and not ring and rng.randf() < 0.9:
				plant("corn", Vector3(x, 0.1, z), "corn" if rng.randf() < 0.55 else "corn_dry", rng.randi() % 997, rng.randf_range(0.85, 1.1), 1)
			z += 1.25
		x += 1.6
		row += 1
	scarecrow(Vector3(47, 0, 32), -120)
	tractor(Vector3(51.0, 0, 18.5), 172, "paint_green")
	fence(Vector3(24, 0, -6), Vector3(24, 0, 15), 0.2, 11)
	fence(Vector3(24, 0, 21.5), Vector3(24, 0, 48), 0.2, 12)
	fence(Vector3(24, 0, 48), Vector3(60, 0, 48), 0.25, 13)
	# trigo al noroeste
	rng.seed = 92
	for i in 520:
		var p := Vector3(rng.randf_range(-58, -36), 0, rng.randf_range(-58, -38))
		plant("wheat", p, "corn_dry", rng.randi() % 997, rng.randf_range(0.9, 1.2), 1)
	fence(Vector3(-60, 0, -36.5), Vector3(-39, 0, -36.5), 0.25, 14)
	# frutales al norte
	for i in 12:
		var p := Vector3(-14 + (i % 4) * 9.0, 0, -54 + (i / 4) * 9.0)
		tree(p + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), rng.randf_range(5.6, 7.0), 30 + i, i in [2, 7, 9])
	for c: Array in [[-9.0, -49.0], [5.0, -41.5]]:
		crate(Vector3(c[0], 0, c[1]), 0.6, c[0] * 9.0)
		for k in 6:
			put(Kit.rock(0.09, k), Kit.at(Vector3(c[0] - 0.18 + 0.18 * (k % 3), 0.62, c[1] - 0.1 + 0.2 * (k / 3))), "paint_red", 2)
	# prado del helicóptero: nada dentro del círculo; balas y valla alrededor
	var c := landing["pos"] as Vector3
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		if i in [0, 4]:
			continue   # entradas del prado
		bale(c + Vector3(cos(a), 0, sin(a)) * (landing["radius"] + 2.6 + (i % 3)), rad_to_deg(-a) + i * 14.0)
	_sos(c)
	fence(Vector3(-60, 0, 14), Vector3(-26, 0, 14), 0.25, 15)
	fence(Vector3(-18, 0, 26), Vector3(-18, 0, 58), 0.25, 16)


## SOS hecho con piedras encaladas en el prado: planas, no estorban.
func _sos(c: Vector3) -> void:
	var glyphs := {"S": [[1, 0], [0, 0], [0, 1], [0, 2], [1, 2], [2, 2], [2, 3], [2, 4], [1, 4], [0, 4], [2, 0]],
		"O": [[0, 0], [1, 0], [2, 0], [0, 1], [2, 1], [0, 2], [2, 2], [0, 3], [2, 3], [0, 4], [1, 4], [2, 4]]}
	var k := 0
	for i in 3:
		for q: Array in glyphs["O" if i == 1 else "S"]:
			for j in 2:
				k += 1
				b(Vector3(0.62, 0.08, 0.5), c + Vector3((i - 1) * 5.6 + (q[0] - 1) * 1.2 + (0.32 if j else -0.3), 0.04, (q[1] - 2) * 1.2 + 0.1 * (k % 3)), "ceramic", 1, 0.03, k * 23.0)


# ============================================================ camino y bordes

func _road() -> void:
	trail([Vector3(-90, 0, 56), Vector3(-30, 0, 55), Vector3(20, 0, 56), Vector3(90, 0, 55)], 8.0, "asphalt", 0.045, 1)
	trail([Vector3(6, 0, 53), Vector3(5.5, 0, 38), Vector3(6, 0, 24), Vector3(3, 0, 15), Vector3(0, 0, 11.5)], 5.0, "dirt", 0.06, 2)
	trail([Vector3(3, 0, 16), Vector3(-10, 0, 17), Vector3(-20, 0, 8), Vector3(-24, 0, -10), Vector3(-28, 0, -18)], 4.0, "dirt", 0.05, 3)
	trail([Vector3(1, 0, -9), Vector3(4, 0, -20), Vector3(20, 0, -27), Vector3(35, 0, -27)], 3.0, "dirt", 0.05, 4)
	trail([Vector3(13, 0, 2), Vector3(20, 0, 10), Vector3(24, 0, 18), Vector3(34, 0, 17.5)], 2.6, "dirt", 0.05, 5)
	trail([Vector3(4, 0, -20), Vector3(0, 0, -34), Vector3(3, 0, -58)], 2.4, "dirt", 0.055, 6)
	trail([Vector3(-20, 0, 8), Vector3(-24, 0, 14), Vector3(-26, 0, 24)], 3.0, "dirt", 0.055, 7)
	# entrada de la finca: portada de madera con el nombre borrado y buzón
	for x: float in [1.6, 10.4]:
		b(Vector3(0.34, 4.6, 0.34), Vector3(x, 2.3, 47.5), "wood", 0, 0.03)
		solid(Vector3(x, 2.3, 47.5), Vector3(0.34, 4.6, 0.34))
	b(Vector3(9.8, 0.3, 0.3), Vector3(6, 4.4, 47.5), "wood", 0, 0.03, 0.0, Vector3(0, 0, -2))
	b(Vector3(3.6, 0.95, 0.1), Vector3(5.4, 3.5, 47.5), "wood_grey", 1, 0.0, 0.0, Vector3(0, 0, -9))
	for x: float in [3.9, 6.9]:
		rod(Vector3(x, 4.3, 47.5), Vector3(x, 3.8 - (x - 5.4) * 0.15, 47.5), 0.015, "metal_dark", 2, 4)
	fence(Vector3(-17, 0, 47.5), Vector3(1.4, 0, 47.5), 0.15, 21)
	fence(Vector3(10.6, 0, 47.5), Vector3(24, 0, 47.5), 0.15, 22)
	b(Vector3(0.1, 1.1, 0.1), Vector3(11.6, 0.55, 51.2), "wood_grey", 1)
	b(Vector3(0.28, 0.26, 0.5), Vector3(11.6, 1.2, 51.2), "metal", 1, 0.05, 12)
	# el atasco de la huida
	sedan(Vector3(-6, 0, 55.5), 12, "paint_white")
	sedan(Vector3(15.5, 0, 55.0), 118, "paint_red", 180.0)
	pickup(Vector3(27, 0, 56.0), -8, "paint_green", true)
	sedan(Vector3(-22.5, 0, 53.2), 165, "paint_blue", 0.0, true)
	fire(Vector3(28.6, 1.3, 56.2), 0.9, 10)
	smoke(Vector3(-22.5, 1.4, 53.2), 0.9, 6, Color(0.1, 0.09, 0.09, 0.5), 2.0)
	glow_light(Vector3(28.6, 2.0, 56.0), Color(1.0, 0.45, 0.12), 13.0, 1.4)
	for c: Array in [[-3.2, 53.6, 20], [18.5, 52.6, -40], [12.6, 57.6, 75]]:
		suitcase(Vector3(c[0], 0.03, c[1]), c[2], PASTEL[int(absf(c[0])) % 5])
	stain(Vector3(13.0, 0.06, 53.0), 1.0, 15)
	litter(Vector3(14, 0.06, 54), 4.0, 14, 30)
	var prev := Vector3.ZERO
	for i in 7:
		var p := Vector3(-72 + i * 24, 0, 61.0)
		pole(p, 90)
		if i > 0:
			for dz: float in [-0.85, 0.85]:
				wire(prev + Vector3(0, 8.0, dz), p + Vector3(0, 8.0, dz), 1.1)
		prev = p


func _edges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	# seto y valla en el límite: el tope invisible queda justo detrás
	for side in 3:
		for i in 25:
			var t := -HALF + 2.5 + i * 5.0
			var p := [Vector3(-HALF - 0.6, 0, t), Vector3(HALF + 0.6, 0, t), Vector3(t, 0, -HALF - 0.6)][side] as Vector3
			bush(p + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), rng.randf_range(1.5, 2.1), rng.randi() % 50)
	fence(Vector3(-HALF, 0, HALF - 0.4), Vector3(HALF, 0, HALF - 0.4), 0.0, 40)
	# bosque alrededor
	for i in 96:
		var a := TAU * i / 96.0
		var r := rng.randf_range(76, 92)
		var p := Vector3(cos(a), 0, sin(a)) * r
		if absf(p.z - 55.5) < 7.0:
			continue
		if rng.randf() < 0.6:
			pine(p, rng.randf_range(10, 16), rng.randi() % 60)
		else:
			tree(p, rng.randf_range(8, 12), rng.randi() % 60, rng.randf() < 0.3, false)
	# matas y hierba alta por toda la finca, fuera de caminos y edificios
	var placed := 0
	while placed < 900:
		var p := Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-60, 52))
		if _busy(p):
			continue
		plant("grass", p, "grass_blade" if rng.randf() < 0.6 else "corn_dry", rng.randi() % 997, rng.randf_range(0.9, 1.7), 2)
		placed += 1
	for i in 16:
		var p := Vector3(rng.randf_range(-58, 58), 0, rng.randf_range(-58, 50))
		if not _busy(p) and p.distance_to(landing["pos"]) > 17.0:
			bush(p, rng.randf_range(0.7, 1.2), i)
	# columnas de humo lejanas
	for p: Vector3 in [Vector3(-120, 6, -90), Vector3(110, 6, -120)]:
		smoke(p, 5.0, 12, Color(0.13, 0.11, 0.11, 0.6), 7.0)


## Sitios donde no se planta hierba suelta.
func _busy(p: Vector3) -> bool:
	for r: Rect2 in [Rect2(-14, -10, 28, 23), Rect2(-50, -27, 25, 18), Rect2(29, -27, 13, 11), Rect2(24, -6, 36, 54), Rect2(-60, -60, 26, 24), Rect2(2, 11, 8, 42), Rect2(-12, -24, 12, 12)]:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


# ============================================================ luces de noche y alambrada

func _night_lights() -> void:
	# farolas: entrada, camino, patio, granero, cobertizo y senda de atrás. Entre una y otra queda oscuro.
	for l: Array in [[10.2, 44.5, 180, 0], [9.6, 29.5, 180, 3], [-6.5, 19.2, -90, 0], [-20.5, 11.0, 0, -4], [-25.2, -11.5, 180, 0],
			[7.8, -21.5, 90, 0], [30.0, -29.5, -90, 5], [21.8, 15.0, 0, 0], [-15.5, 50.5, -90, 0], [21.0, 50.6, -90, -3]]:
		street_lamp(Vector3(l[0], 0, l[1]), l[2], l[3])
	# focos de la fachada: dos delante (sobre el porche), dos detrás y uno a cada lado
	for f: Array in [[Vector3(-7.5, 7.0, 8.04), Vector3.BACK, 40], [Vector3(7.5, 7.0, 8.04), Vector3.BACK, 40],
			[Vector3(-3.2, 3.95, -8.04), Vector3.FORWARD, 34], [Vector3(7.6, 3.95, -8.04), Vector3.FORWARD, 34],
			[Vector3(-12.04, 3.95, -2.0), Vector3.LEFT, 34], [Vector3(12.04, 3.95, -1.0), Vector3.RIGHT, 34]]:
		flood_light(f[0], f[1], f[2])
	# el interruptor, junto a la puerta principal por dentro y junto a la de atrás por fuera
	light_switch(Vector3(1.75, FLOOR_Y + 1.35, 7.7), Vector3.FORWARD)
	light_switch(Vector3(2.75, FLOOR_Y + 1.35, -8.0), Vector3.FORWARD)


## Restos de una defensa anterior a tu llegada. Deja libres los caminos y los puntos por donde aparecen los zombis.
func _barbed_wire() -> void:
	barbed(Vector3(8, 0, -47), Vector3(38, 0, -46), "iic.diicr.ii", 1)
	barbed(Vector3(50, 0, -44), Vector3(51, 0, -10), "ic.iiidr.iic", 2)
	barbed(Vector3(-53, 0, -4), Vector3(-53, 0, 11), "icr.ii", 3)
	barbed(Vector3(-53.5, 0, 19), Vector3(-53, 0, 46), "ii.cid.ric", 4)
	barbed(Vector3(-32, 0, -41), Vector3(-15, 0, -35), "cii.dr", 5)
	barbed(Vector3(-13, 0, 50.0), Vector3(0, 0, 50.2), "iidc", 6)
	barbed(Vector3(24.5, 0, 50.4), Vector3(46, 0, 50.0), "iir.ciid", 7)
	# un puesto abandonado: sacos terreros, casquillos y sangre
	for g: Array in [[Vector3(-3.5, 0, 48.7), 4.0], [Vector3(28, 0, -43.5), 176.0]]:
		var o := frame(g[0], g[1])
		for y in 3:
			for i in 4 - y:
				put(LowPoly.block(Vector3(0.78, 0.26, 0.42), 0.12, 0.8, 0.05, i + y), Kit.at(Vector3((i - (3 - y) * 0.5) * 0.76, 0.13 + y * 0.23, 0.05 * (i % 2)), 4.0 * (i - 1)), "cloth_brown", 1)
		solid(Vector3(0, 0.38, 0), Vector3(3.0, 0.76, 0.42))
		for i in 12:
			rod(Vector3(-0.9 + 0.17 * i, 0.03, 0.55 + 0.2 * ((i * 7) % 4)), Vector3(-0.86 + 0.17 * i, 0.03, 0.6 + 0.2 * ((i * 7) % 4)), 0.012, "paint_yellow", 2, 5)
		stain(Vector3(0.4, 0.07, 1.0), 0.8, 31)
		F = o


# ============================================================ datos para las fases siguientes

func _markers() -> void:
	for e: Array in [
			[Vector3(0, 0, 8), Vector3.BACK, "door"], [Vector3(1, 0, -8), Vector3.FORWARD, "door"], [Vector3(12, 0, 2), Vector3.RIGHT, "door"],
			[Vector3(-9.5, 0, 8), Vector3.BACK, "window"], [Vector3(-5.5, 0, 8), Vector3.BACK, "window"], [Vector3(5.5, 0, 8), Vector3.BACK, "window"], [Vector3(9.5, 0, 8), Vector3.BACK, "window"],
			[Vector3(-7.5, 0, -8), Vector3.FORWARD, "window"], [Vector3(5.2, 0, -8), Vector3.FORWARD, "window"], [Vector3(10, 0, -8), Vector3.FORWARD, "window"],
			[Vector3(-12, 0, 6.4), Vector3.LEFT, "window"], [Vector3(-12, 0, 0.6), Vector3.LEFT, "window"], [Vector3(-12, 0, -4.5), Vector3.LEFT, "window"],
			[Vector3(12, 0, -4), Vector3.RIGHT, "window"], [Vector3(12, 0, 5.5), Vector3.RIGHT, "window"]]:
		entries.append({"pos": e[0] + Vector3(0, FLOOR_Y, 0), "normal": e[1], "kind": e[2]})
	zombie_spawns = [Vector3(-40, 0, 55), Vector3(4, 0, 58), Vector3(50, 0, 54), Vector3(57, 0, 24), Vector3(56, 0, -30),
		Vector3(24, 0, -57), Vector3(2, 0, -58), Vector3(-30, 0, -56), Vector3(-57, 0, -28), Vector3(-57, 0, 8), Vector3(-57, 0, 44)]
