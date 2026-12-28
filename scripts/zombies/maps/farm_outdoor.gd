class_name FarmOutdoor
extends FarmFurniture
## Exterior de la GRANJA: vegetación, vallas, vehículos, maquinaria y construcciones auxiliares.

const AXIS_X := Vector3(0, 0, 90)   # inclinación que tumba un cilindro a lo largo de x

static var _plants := {}


# ============================================================ vegetación

## Hoja o tallo fino visible por las dos caras: triángulo de base w y altura h, doblado.
static func _blade(st: SurfaceTool, at: Vector3, yaw: float, w: float, h: float, bend: float, thin := false) -> void:
	var d := Vector3(cos(yaw), 0, sin(yaw))
	var s := Vector3(-d.z, 0, d.x) * w * 0.5
	var mid := at + d * bend * 0.35 + Vector3(0, h * 0.62, 0)
	var tip := at + d * bend + Vector3(0, h * (1.0 if bend < h * 0.5 else 0.72), 0)
	var n := (d + Vector3(0, 0.9, 0)).normalized()
	for t: Array in ([[at - s, at + s, tip]] if thin else [[at - s, at + s, mid + s], [at - s, mid + s, mid - s], [mid - s, mid + s, tip]]):
		for side in 2:
			for i: int in ([0, 1, 2] if side == 0 else [0, 2, 1]):
				st.set_normal(n)
				st.add_vertex(t[i])


static func _plant(kind: String, seed: int) -> Mesh:
	var key := "%s%d" % [kind, seed]
	if _plants.has(key):
		return _plants[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"corn":   # dos cañas de maíz con hojas arqueadas
			for k in 2:
				var c := Vector3(rng.randf_range(-0.25, 0.25), 0, -0.3 + 0.6 * k)
				var h := rng.randf_range(1.9, 2.6)
				var a0 := rng.randf() * TAU
				_blade(st, c, a0, 0.09, h, 0.12)
				for i in 4:
					_blade(st, c + Vector3(0, h * (0.2 + 0.17 * i), 0), a0 + i * 2.5, 0.13, 0.5, 0.75)
		"grass":
			for i in 10:
				_blade(st, Vector3(rng.randf_range(-0.34, 0.34), 0, rng.randf_range(-0.34, 0.34)), rng.randf() * TAU, 0.06,
					rng.randf_range(0.22, 0.5), rng.randf_range(0.08, 0.3), true)
		"cabbage":
			for i in 8:
				_blade(st, Vector3.ZERO, TAU * i / 8.0, 0.26, 0.3, 0.3)
		"wheat":
			for i in 9:
				_blade(st, Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), rng.randf() * TAU, 0.07,
					rng.randf_range(0.7, 1.0), rng.randf_range(0.05, 0.25), true)
	var m := st.commit()
	_plants[key] = m
	return m


func plant(kind: String, p: Vector3, mat: String, seed := 0, size := 1.0, tier := 2) -> void:
	var xf := Kit.at(p, seed * 77.0)
	xf.basis = xf.basis.scaled(Vector3.ONE * size)
	put(_plant(kind, seed % 6), xf, mat, tier)


func tree(p: Vector3, h := 8.0, seed := 0, dry := false, solid_trunk := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1200 + seed
	var o := frame(p, rng.randf_range(0, 360))
	var th := h * 0.45
	var top := Vector3(rng.randf_range(-0.4, 0.4), th, rng.randf_range(-0.4, 0.4))
	put(Kit.cyl(0.36, 0.24, th, 7, false), Kit.span(Vector3(0, -0.1, 0), top), "bark", 0)
	put(Kit.cyl(0.52, 0.34, 0.5, 7, false), Kit.at(Vector3(0, 0.22, 0)), "bark", 1)
	var leaf := "leaves_dry" if dry else "leaves"
	var n := 5
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.4, 0.4)
		var e := top + Vector3(cos(a) * h * 0.24, h * rng.randf_range(0.1, 0.24), sin(a) * h * 0.24)
		put(Kit.cyl(0.13, 0.07, top.distance_to(e), 5, false), Kit.span(top - Vector3(0, 0.3, 0), e), "bark", 1)
		if not dry or i % 2 == 0:
			_crown(snappedf(h * rng.randf_range(0.17, 0.22), 0.2), rng.randi() % 8, e + Vector3(0, h * 0.06, 0), rng.randf_range(0, 360), leaf)
	_crown(snappedf(h * 0.24, 0.2), seed % 8, top + Vector3(0, h * 0.36, 0), seed * 50.0, leaf)
	if solid_trunk:
		col_cyl(F * Vector3(0, th * 0.5, 0), 0.38, th)
	F = o


func _crown(r: float, variant: int, p: Vector3, yaw: float, mat: String) -> void:
	var xf := Kit.at(p, yaw)
	xf.basis = xf.basis.scaled(Vector3(1.0, 1.45, 1.0))
	put(Kit.rock(r, variant), xf, mat, 0)


## Pino sencillo para el bosque del fondo.
func pine(p: Vector3, h := 11.0, seed := 0) -> void:
	var o := frame(p, seed * 53.0)
	put(Kit.cyl(0.26, 0.16, h * 0.4, 6, false), Kit.at(Vector3(0, h * 0.2, 0)), "bark", 0)
	for i in 4:
		var t := i / 4.0
		put(LowPoly.spike(snappedf(h * lerpf(0.22, 0.1, t), 0.1), snappedf(h * 0.36, 0.1), 7, 0.0, 1), Kit.at(Vector3(0, h * (0.18 + 0.2 * i), 0), i * 40.0), "hedge", 0)
	F = o


func bush(p: Vector3, r := 0.9, seed := 0, mat := "hedge") -> void:
	for i in 3:
		var a := seed + i * 2.1
		put(Kit.rock(snappedf(r * (1.0 - 0.18 * i), 0.1), (seed + i) % 8), Kit.at(p + Vector3(cos(a) * r * 0.5 * i, r * 0.32, sin(a) * r * 0.5 * i), seed * 61.0), mat, 1)


# ============================================================ vallas, caminos y campo

## Valla de postes y dos travesaños. `broken` = proporción de tramos caídos (dejan paso).
func fence(p0: Vector3, p1: Vector3, broken := 0.12, seed := 0, mat := "wood_grey") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000 + seed
	var l := p0.distance_to(p1)
	var n := maxi(1, int(round(l / 2.6)))
	var d := (p1 - p0) / n
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	for i in n + 1:
		b(Vector3(0.14, 1.35, 0.14), p0 + d * i + Vector3(0, 0.6, 0), mat, 1, 0.0, yaw, Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-4, 4)))
		if i == n:
			break
		var c := p0 + d * (i + 0.5)
		if rng.randf() < broken:
			b(Vector3(d.length(), 0.13, 0.05), c + Vector3(0, 0.08, 0.5), mat, 1, 0.0, yaw + rng.randf_range(-25, 25))
			continue
		for y: float in [0.5, 1.0]:
			b(Vector3(d.length() + 0.1, 0.14, 0.05), c + Vector3(0, y, 0), mat, 1, 0.0, yaw, Vector3(0, 0, rng.randf_range(-3, 3)))
		solid(c + Vector3(0, 0.6, 0), Vector3(d.length(), 1.2, 0.16), yaw)


## Camino de tierra: cinta irregular pegada al suelo.
func trail(pts: Array, width: float, mat := "dirt", lift := 0.05, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3000 + seed
	var line: Array[Vector3] = []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var n := maxi(1, int(p0.distance_to(p1) / 3.0))
		for k in n:
			line.append(p0.lerp(p1, float(k) / n))
	line.append(pts[-1])
	var l0 := Vector3.ZERO
	var r0 := Vector3.ZERO
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var s := Vector3(-d.z, 0, d.x)
		var l := line[i] + s * width * 0.5 * rng.randf_range(0.84, 1.14)
		var r := line[i] - s * width * 0.5 * rng.randf_range(0.84, 1.14)
		if i > 0:
			var c := (l0 + r0 + l + r) * 0.25
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for q: Vector3 in [l0, r0, r, l0, r, l]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q - c)
			var up := (r0 - l0).cross(r - l0).y
			if up > 0.0:
				st = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for q: Vector3 in [l0, r, r0, l0, l, r]:
					st.set_normal(Vector3.UP)
					st.add_vertex(q - c)
			put(st.commit(), Kit.at(c + Vector3(0, lift, 0)), mat, 0)
		l0 = l
		r0 = r


## Surcos de cultivo (caballones bajos que se pisan sin notarse).
func furrows(x0: float, x1: float, z0: float, z1: float, step := 1.6) -> void:
	var x := x0
	while x <= x1:
		var z := z0
		while z < z1 - 0.1:
			var l := minf(12.0, z1 - z)
			put(LowPoly.block(Vector3(step * 0.72, 0.16, l), 0.2, 0.45), Kit.at(Vector3(x, 0.06, z + l * 0.5)), "soil", 1)
			z += l
		x += step


func bale(p: Vector3, yaw := 0.0, round_bale := true) -> void:
	var o := frame(p, yaw)
	if round_bale:
		put(Kit.cyl(0.8, 0.8, 1.3, 14), Kit.at(Vector3(0, 0.78, 0), 0.0, AXIS_X), "straw", 0)
		for x: float in [-0.35, 0.35]:
			put(Kit.cyl(0.81, 0.81, 0.04, 14, false), Kit.at(Vector3(x, 0.78, 0), 0.0, AXIS_X), "wood_dark", 2)
		solid(Vector3(0, 0.78, 0), Vector3(1.3, 1.56, 1.4))
	else:
		b(Vector3(1.2, 0.55, 0.6), Vector3(0, 0.28, 0), "straw", 1, 0.05)
		for x: float in [-0.3, 0.3]:
			b(Vector3(0.03, 0.57, 0.62), Vector3(x, 0.28, 0), "wood_dark", 2)
		solid(Vector3(0, 0.28, 0), Vector3(1.2, 0.56, 0.6))
	F = o


# ============================================================ vehículos y maquinaria

func _wheel(p: Vector3, r: float, w: float, rim := "metal", flat := false) -> void:
	var c := p + Vector3(0, r * (0.8 if flat else 1.0), 0)
	put(Kit.cyl(r, r, w, 14), Kit.at(c, 0.0, Vector3(90, 0, 0)), "rubber", 1)
	put(Kit.cyl(r * 0.58, r * 0.58, w + 0.03, 10), Kit.at(c, 0.0, Vector3(90, 0, 0)), rim, 1)
	put(Kit.cyl(r * 0.2, r * 0.2, w + 0.08, 8), Kit.at(c, 0.0, Vector3(90, 0, 0)), "metal_dark", 2)


## Chapa curva de un lado (perfil en xy) extruida: carrocerías.
func _shell(key: String, pts: Array, depth: float, mat: String, z := 0.0, tier := 0) -> void:
	put(Kit.extrude(PackedVector2Array(pts), depth, "farm_" + key), Kit.at(Vector3(0, 0, z)), mat, tier)


## Camioneta de granja. Mira hacia +x. `burnt` = calcinada.
func pickup(p: Vector3, yaw := 0.0, mat := "paint_blue", burnt := false, load_bales := false) -> void:
	var o := frame(p, yaw)
	var body := "burnt" if burnt else mat
	# bajos y laterales con pasos de rueda
	_shell("pk_side", [Vector2(-2.6, 0.55), Vector2(-2.1, 0.55), Vector2(-1.95, 0.9), Vector2(-1.4, 0.9), Vector2(-1.22, 0.5), Vector2(1.18, 0.5),
		Vector2(1.36, 0.9), Vector2(1.92, 0.9), Vector2(2.08, 0.55), Vector2(2.62, 0.6), Vector2(2.68, 1.0), Vector2(2.5, 1.16), Vector2(0.95, 1.24), Vector2(-2.62, 1.2)], 1.86, body)
	# cabina: montantes, techo y cristales
	_shell("pk_glass", [Vector2(-0.62, 1.2), Vector2(1.0, 1.2), Vector2(0.52, 1.8), Vector2(-0.56, 1.8)], 1.56, "burnt" if burnt else "window_dark")
	b(Vector3(1.24, 0.09, 1.62), Vector3(-0.03, 1.84, 0), body, 0, 0.03)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(1.02, 1.22, s * 0.76), Vector3(0.55, 1.82, s * 0.74), 0.045, body, 1, 5)
		rod(Vector3(0.12, 1.22, s * 0.79), Vector3(0.1, 1.82, s * 0.77), 0.04, body, 1, 5)
		rod(Vector3(-0.62, 1.2, s * 0.77), Vector3(-0.58, 1.82, s * 0.75), 0.05, body, 1, 5)
		b(Vector3(0.9, 0.14, 0.06), Vector3(1.65, 1.0, s * 0.95), body, 1, 0.02)
		b(Vector3(0.95, 0.14, 0.06), Vector3(-1.68, 1.0, s * 0.95), body, 1, 0.02)
		b(Vector3(1.9, 0.08, 0.16), Vector3(-0.02, 0.45, s * 0.96), "metal_dark", 1)
		b(Vector3(0.14, 0.03, 0.03), Vector3(0.0, 1.08, s * 0.94), "metal", 2)
		b(Vector3(0.1, 0.16, 0.2), Vector3(0.78, 1.36, s * 1.0), "metal_dark", 2)
		b(Vector3(0.06, 0.2, 0.3), Vector3(2.68, 0.92, s * 0.7), "ceramic" if not burnt else "burnt", 1, 0.02)
		b(Vector3(0.05, 0.24, 0.14), Vector3(-2.62, 0.98, s * 0.82), "paint_red" if not burnt else "burnt", 1)
		# caja: laterales
		b(Vector3(1.95, 0.34, 0.08), Vector3(-1.63, 1.36, s * 0.89), body, 0, 0.02)
	b(Vector3(0.08, 0.34, 1.78), Vector3(-0.7, 1.36, 0), body, 1)
	b(Vector3(0.08, 0.34, 1.78), Vector3(-2.58, 1.36, 0), body, 1)
	b(Vector3(0.05, 0.26, 1.02), Vector3(2.68, 0.9, 0), "metal_dark", 1)
	for i in 5:
		b(Vector3(0.03, 0.02, 1.0), Vector3(2.71, 0.81 + i * 0.045, 0), "metal", 2)
	for x: float in [2.78, -2.72]:
		b(Vector3(0.12, 0.18, 1.8), Vector3(x, 0.6, 0), "metal" if not burnt else "burnt", 1, 0.03)
	for x: float in [-1.68, 1.64]:
		for s: float in [-1.0, 1.0]:
			_wheel(Vector3(x, 0, s * 0.82), 0.4, 0.26, "metal" if not burnt else "burnt", burnt or (x > 0.0 and s > 0.0))
	if load_bales:
		b(Vector3(1.2, 0.5, 0.6), Vector3(-1.6, 1.46, 0.35), "straw", 1, 0.05, 6.0)
		b(Vector3(1.2, 0.5, 0.6), Vector3(-1.75, 1.46, -0.4), "straw", 1, 0.05, -10.0)
	solid(Vector3(0, 0.72, 0), Vector3(5.4, 1.35, 1.9))
	solid(Vector3(0, 1.6, 0), Vector3(1.6, 0.6, 1.6))
	F = o


## Turismo familiar. `roll` = volcado (180 = ruedas arriba).
func sedan(p: Vector3, yaw := 0.0, mat := "paint_white", roll := 0.0, burnt := false) -> void:
	var o := frame(p, yaw)
	if roll != 0.0:
		F = F * Kit.at(Vector3(0, 0.8, 0), 0.0, Vector3(roll, 0, 4)) * Kit.at(Vector3(0, -0.8, 0))
	var body := "burnt" if burnt else mat
	_shell("sd_body", [Vector2(-2.3, 0.42), Vector2(-1.8, 0.4), Vector2(-1.64, 0.72), Vector2(-1.14, 0.72), Vector2(-0.98, 0.36), Vector2(1.0, 0.36),
		Vector2(1.16, 0.72), Vector2(1.66, 0.72), Vector2(1.82, 0.4), Vector2(2.3, 0.44), Vector2(2.36, 0.72), Vector2(2.2, 0.88), Vector2(1.2, 0.98), Vector2(-1.5, 1.0), Vector2(-2.3, 0.92)], 1.76, body)
	_shell("sd_glass", [Vector2(-1.5, 0.98), Vector2(1.2, 0.97), Vector2(0.5, 1.42), Vector2(-1.0, 1.42)], 1.42, "burnt" if burnt else "window_dark")
	b(Vector3(1.6, 0.07, 1.46), Vector3(-0.25, 1.44, 0), body, 0, 0.03)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(1.2, 0.98, s * 0.71), Vector3(0.5, 1.43, s * 0.68), 0.035, body, 1, 5)
		rod(Vector3(-0.15, 0.98, s * 0.73), Vector3(-0.2, 1.43, s * 0.7), 0.035, body, 1, 5)
		rod(Vector3(-1.5, 0.99, s * 0.71), Vector3(-1.0, 1.43, s * 0.68), 0.04, body, 1, 5)
		b(Vector3(0.05, 0.14, 0.36), Vector3(2.35, 0.7, s * 0.6), "ceramic" if not burnt else "burnt", 1, 0.02)
		b(Vector3(0.05, 0.12, 0.4), Vector3(-2.3, 0.78, s * 0.6), "paint_red" if not burnt else "burnt", 1)
		b(Vector3(3.6, 0.03, 0.03), Vector3(0, 0.7, s * 0.89), "metal", 2)
	for x: float in [2.36, -2.34]:
		b(Vector3(0.1, 0.16, 1.7), Vector3(x, 0.5, 0), "metal" if not burnt else "burnt", 1, 0.03)
	for x: float in [-1.4, 1.42]:
		for s: float in [-1.0, 1.0]:
			_wheel(Vector3(x, 0, s * 0.76), 0.33, 0.22, "metal", roll == 0.0 and s < 0.0)
	F = o
	o = frame(p, yaw)
	solid(Vector3(0, 0.72, 0), Vector3(4.6, 1.44, 1.8))
	F = o


func tractor(p: Vector3, yaw := 0.0, mat := "paint_red") -> void:
	var o := frame(p, yaw)
	_shell("tr_hood", [Vector2(0.15, 0.85), Vector2(1.85, 0.85), Vector2(1.95, 1.1), Vector2(1.85, 1.48), Vector2(0.15, 1.6)], 0.72, mat)
	b(Vector3(2.9, 0.34, 0.42), Vector3(0.3, 0.72, 0), "metal_dark", 0, 0.04)
	b(Vector3(0.05, 0.5, 0.56), Vector3(1.94, 1.14, 0), "metal_dark", 1)
	for i in 4:
		b(Vector3(0.03, 0.03, 0.54), Vector3(1.97, 0.96 + i * 0.12, 0), "metal", 2)
	for s: float in [-1.0, 1.0]:
		_wheel(Vector3(-0.75, 0, s * 0.92), 0.86, 0.42, "paint_yellow")
		_wheel(Vector3(1.55, 0, s * 0.68), 0.46, 0.24, "paint_yellow")
		for i in 12:   # tacos de la rueda trasera
			var a := TAU * i / 12.0
			b(Vector3(0.12, 0.1, 0.4), Vector3(-0.75 + cos(a) * 0.86, 0.86 + sin(a) * 0.86, s * 0.92), "rubber", 2, 0.0, 0.0, Vector3(0, 0, rad_to_deg(a) + 90.0))
		# guardabarros curvo
		for i in 5:
			var a2 := deg_to_rad(20 + i * 35)
			b(Vector3(0.62, 0.05, 0.46), Vector3(-0.75 + cos(a2) * 1.0, 0.86 + sin(a2) * 1.0, s * 0.9), mat, 1, 0.0, 0.0, Vector3(0, 0, rad_to_deg(a2) - 90.0))
		put(Kit.cyl(0.1, 0.1, 0.08, 8), Kit.at(Vector3(1.9, 1.35, s * 0.42), 0.0, AXIS_X), "ceramic", 2)
	b(Vector3(0.5, 0.1, 0.5), Vector3(-0.75, 1.32, 0), "metal_dark", 1, 0.03)
	b(Vector3(0.09, 0.42, 0.5), Vector3(-0.99, 1.52, 0), "metal_dark", 1, 0.03, 0.0, Vector3(0, 0, 10))
	rod(Vector3(0.12, 1.5, 0), Vector3(-0.22, 1.78, 0), 0.02, "metal_dark", 1)
	put(Kit.torus(0.2, 0.02, TAU, 12, 5), Kit.at(Vector3(-0.24, 1.8, 0), 0.0, Vector3(0, 0, 40)), "metal_dark", 1)
	rod(Vector3(1.1, 1.5, 0.2), Vector3(1.1, 2.2, 0.2), 0.04, "metal_dark", 1)
	solid(Vector3(0.4, 0.8, 0), Vector3(3.2, 1.6, 0.8))
	solid(Vector3(-0.75, 0.88, 0), Vector3(1.7, 1.76, 2.2))
	F = o


## Arado de discos.
func plough(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	rod(Vector3(-1.6, 0.6, 0), Vector3(1.6, 0.6, 0), 0.06, "paint_yellow", 1)
	rod(Vector3(-1.6, 0.62, 0.5), Vector3(1.6, 0.62, 0.5), 0.06, "paint_yellow", 1)
	rod(Vector3(0, 0.6, 0.5), Vector3(0, 0.45, 1.7), 0.06, "paint_yellow", 1)
	for i in 7:
		var x := -1.5 + i * 0.5
		put(Kit.cyl(0.3, 0.28, 0.03, 12), Kit.at(Vector3(x, 0.28, 0), 18.0, AXIS_X), "metal", 1)
		rod(Vector3(x, 0.28, 0), Vector3(x, 0.6, 0.2), 0.03, "metal_dark", 2, 5)
	solid(Vector3(0, 0.35, 0.2), Vector3(3.4, 0.7, 0.9))
	F = o


## Remolque de madera con heno.
func hay_cart(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(Vector3(3.6, 0.12, 1.9), Vector3(0, 0.82, 0), "wood", 0)
	for s: float in [-1.0, 1.0]:
		for y: float in [1.05, 1.35]:
			b(Vector3(3.6, 0.16, 0.05), Vector3(0, y, s * 0.93), "wood_grey", 1)
		for x: float in [-1.7, -0.6, 0.6, 1.7]:
			b(Vector3(0.08, 0.7, 0.08), Vector3(x, 1.12, s * 0.9), "wood", 1)
		for x: float in [-1.1, 1.1]:
			_wheel(Vector3(x, 0, s * 0.86), 0.44, 0.2, "paint_red")
	b(Vector3(0.1, 0.1, 1.8), Vector3(-1.1, 0.55, 0), "metal_dark", 2)
	rod(Vector3(1.8, 0.75, 0), Vector3(3.1, 0.2, 0), 0.06, "metal_dark", 1)
	put(LowPoly.block(Vector3(3.3, 0.8, 1.7), 0.3, 0.7, 0.1, 4), Kit.at(Vector3(0, 1.25, 0)), "straw", 1)
	solid(Vector3(0, 0.85, 0), Vector3(3.7, 1.7, 2.0))
	F = o


# ============================================================ construcciones auxiliares

## Molino de viento metálico; el rotor gira despacio.
func windmill(p: Vector3, h := 11.0) -> void:
	var o := frame(p, 24.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			rod(Vector3(sx * 1.3, 0, sz * 1.3), Vector3(sx * 0.18, h, sz * 0.18), 0.07, "zinc", 0, 5)
	var corners: Array[Vector3] = [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, -1)]
	for i in 5:
		var t := i / 5.0
		var t2 := (i + 1) / 5.0
		var r0 := lerpf(1.3, 0.18, t)
		var r1 := lerpf(1.3, 0.18, t2)
		for k in 4:
			var a := corners[k]
			var c := corners[(k + 1) % 4]
			rod(a * r0 + Vector3(0, h * t, 0), c * r1 + Vector3(0, h * t2, 0), 0.03, "zinc", 1, 4)
			rod(a * r1 + Vector3(0, h * t2, 0), c * r1 + Vector3(0, h * t2, 0), 0.03, "zinc", 1, 4)
	b(Vector3(0.05, 0.9, 1.5), Vector3(0, h + 0.2, -2.0), "paint_red", 1)
	rod(Vector3(0, h + 0.2, 0.5), Vector3(0, h + 0.2, -1.6), 0.05, "metal_dark", 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		if i in [4, 9]:
			continue   # aspas perdidas
		var a := TAU * i / 14.0
		st.append_from(Kit.bbox(Vector3(0.34, 1.25, 0.03), 0.0), 0, Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.5), Vector3(-sin(a), cos(a), 0) * 1.15))
	for r: float in [0.6, 1.6]:
		st.append_from(Kit.torus(r, 0.025, TAU, 20, 4), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	var rotor := MeshInstance3D.new()
	rotor.mesh = st.commit()
	rotor.material_override = M["zinc"]
	rotor.transform = F * Kit.at(Vector3(0, h + 0.2, 0.62))
	rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rotor)
	animate(func(delta: float) -> void: rotor.rotate_object_local(Vector3.BACK, delta * 0.7))
	put(Kit.cyl(1.5, 1.5, 0.7, 16, false), Kit.at(Vector3(3.2, 0.35, 0)), "zinc", 1)   # abrevadero
	put(Kit.cyl(1.45, 1.45, 0.05, 16), Kit.at(Vector3(3.2, 0.55, 0)), "window_dark", 1)
	col_cyl(F * Vector3(3.2, 0.35, 0), 1.5, 0.7)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			solid(Vector3(sx * 1.2, 1.2, sz * 1.2), Vector3(0.2, 2.4, 0.2))
	F = o


func silo(p: Vector3, r := 2.6, h := 11.0) -> void:
	var o := frame(p)
	put(Kit.cyl(r, r, h, 20, false), Kit.at(Vector3(0, h * 0.5, 0)), "zinc", 0)
	put(Kit.cyl(r + 0.1, 0.35, 1.7, 20), Kit.at(Vector3(0, h + 0.85, 0)), "zinc", 0)
	for i in 6:
		put(Kit.cyl(r + 0.05, r + 0.05, 0.1, 20, false), Kit.at(Vector3(0, 0.6 + i * (h - 1.0) / 5.0, 0)), "metal", 1)
	for s: float in [-0.22, 0.22]:
		rod(Vector3(s, 0.2, r + 0.14), Vector3(s, h, r + 0.14), 0.025, "metal_dark", 1, 4)
	for i in 24:
		b(Vector3(0.44, 0.03, 0.03), Vector3(0, 0.5 + i * 0.44, r + 0.14), "metal_dark", 2)
	col_cyl(F * Vector3(0, h * 0.5, 0), r, h)
	F = o


## Pozo de piedra con tejadillo.
func well(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	put(Kit.cyl(0.95, 0.9, 0.9, 12, false), Kit.at(Vector3(0, 0.45, 0)), "brick", 0)
	put(Kit.torus(0.86, 0.13, TAU, 12, 6), Kit.at(Vector3(0, 0.92, 0)), "stone", 1)
	put(Kit.cyl(0.8, 0.8, 0.02, 12), Kit.at(Vector3(0, 0.75, 0)), "window_dark", 1)
	for s: float in [-1.0, 1.0]:
		b(Vector3(0.12, 2.3, 0.12), Vector3(s * 0.98, 1.15, 0), "wood", 1)
	rod(Vector3(-1.0, 1.75, 0), Vector3(1.0, 1.75, 0), 0.07, "wood", 1)
	rod(Vector3(0.1, 1.75, 0), Vector3(0.1, 1.05, 0), 0.015, "cloth", 2, 4)
	put(Kit.cyl(0.14, 0.11, 0.24, 8), Kit.at(Vector3(0.1, 0.95, 0)), "metal", 2)
	for s: float in [-1.0, 1.0]:
		b(Vector3(2.5, 0.06, 1.0), Vector3(0, 2.5, s * 0.4), "roof", 1, 0.0, 0.0, Vector3(s * 34, 0, 0))
	col_cyl(F * Vector3(0, 0.5, 0), 1.0, 1.0)
	F = o


func scarecrow(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(Vector3(0.08, 2.1, 0.08), Vector3(0, 1.05, 0), "wood_grey", 1)
	b(Vector3(1.7, 0.07, 0.07), Vector3(0, 1.55, 0), "wood_grey", 1, 0.0, 0.0, Vector3(0, 0, 5))
	put(LowPoly.block(Vector3(0.5, 0.75, 0.28), 0.08, 1.2, 0.03, 3), Kit.at(Vector3(0, 1.3, 0)), "cloth_red", 1)
	for s: float in [-1.0, 1.0]:
		b(Vector3(0.55, 0.17, 0.17), Vector3(s * 0.45, 1.55, 0), "cloth_red", 1, 0.03, 0.0, Vector3(0, 0, 5))
		plant("grass", Vector3(s * 0.78, 1.4, 0), "straw", 1, 0.5)
	put(Kit.rock(0.2, 2), Kit.at(Vector3(0, 1.93, 0)), "cloth", 1)
	put(Kit.cyl(0.36, 0.34, 0.03, 10), Kit.at(Vector3(0, 2.04, 0), 0.0, Vector3(6, 0, 4)), "straw", 1)
	put(Kit.cyl(0.18, 0.12, 0.22, 8), Kit.at(Vector3(0, 2.14, 0), 0.0, Vector3(6, 0, 4)), "straw", 1)
	col_cyl(F * Vector3(0, 1.0, 0), 0.15, 2.0)
	F = o


func grave(p: Vector3, yaw := 0.0, seed := 0) -> void:
	var o := frame(p, yaw)
	put(LowPoly.block(Vector3(0.95, 0.3, 2.0), 0.25, 0.6, 0.06, seed + 1), Kit.at(Vector3(0, 0.1, 0.3)), "soil", 1)
	b(Vector3(0.09, 1.1, 0.06), Vector3(0, 0.5, -0.85), "wood_grey", 1, 0.0, 0.0, Vector3(0, 0, seed * 4 - 5))
	b(Vector3(0.6, 0.09, 0.06), Vector3(0, 0.78, -0.83), "wood_grey", 1, 0.0, 0.0, Vector3(0, 0, seed * 4 - 5))
	F = o


func pole(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	put(Kit.cyl(0.16, 0.11, 8.5, 7), Kit.at(Vector3(0, 4.25, 0)), "bark", 0)
	b(Vector3(2.0, 0.13, 0.13), Vector3(0, 7.8, 0), "wood_grey", 1)
	for x: float in [-0.85, 0.0, 0.85]:
		put(Kit.cyl(0.05, 0.05, 0.16, 6), Kit.at(Vector3(x, 7.95, 0)), "ceramic", 2)
	col_cyl(F * Vector3(0, 2.0, 0), 0.18, 4.0)
	F = o


## Cable colgante entre dos puntos.
func wire(p0: Vector3, p1: Vector3, sag := 0.8) -> void:
	var prev := p0
	for i in range(1, 7):
		var t := i / 6.0
		var q := p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		rod(prev, q, 0.018, "rubber", 1, 3)
		prev = q
