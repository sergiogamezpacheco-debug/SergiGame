class_name FarmFurniture
extends FarmBuild
## Muebles y objetos de la casa de la GRANJA. Todos se apoyan en el suelo del marco actual, miran hacia
## +z y tienen una colisión sencilla para poder rodearlos sin engancharse.

const PASTEL := ["cloth_red", "cloth_blue", "cloth_green", "cloth_brown", "cloth"]


func sofa(p: Vector3, yaw := 0.0, seats := 3, mat := "cloth_brown") -> void:
	var o := frame(p, yaw)
	var w := seats * 0.72
	b(Vector3(w + 0.44, 0.3, 0.95), Vector3(0, 0.27, 0), mat, 1, 0.06)
	b(Vector3(w + 0.4, 0.75, 0.26), Vector3(0, 0.68, -0.4), mat, 1, 0.09, 0.0, Vector3(-8, 0, 0))
	for s: float in [-1.0, 1.0]:
		b(Vector3(0.24, 0.62, 0.98), Vector3(s * (w * 0.5 + 0.12), 0.4, 0), mat, 1, 0.08)
		for z: float in [-0.36, 0.36]:
			b(Vector3(0.08, 0.13, 0.08), Vector3(s * w * 0.5, 0.065, z), "wood_dark", 2)
	for i in seats:
		var x := (i - (seats - 1) * 0.5) * 0.72
		b(Vector3(0.69, 0.2, 0.7), Vector3(x, 0.5, 0.1), mat, 1, 0.07)
		b(Vector3(0.67, 0.5, 0.18), Vector3(x, 0.8, -0.24), mat, 1, 0.07, 0.0, Vector3(-12, 0, 0))
	b(Vector3(0.42, 0.4, 0.14), Vector3(w * 0.32, 0.78, -0.06), "cloth_red", 2, 0.06, 0.0, Vector3(-22, 14, 9))
	solid(Vector3(0, 0.4, 0), Vector3(w + 0.44, 0.8, 0.95))
	F = o


func table(p: Vector3, size: Vector3, yaw := 0.0, mat := "wood") -> void:
	var o := frame(p, yaw)
	b(Vector3(size.x, 0.07, size.z), Vector3(0, size.y - 0.035, 0), mat, 1, 0.02)
	b(Vector3(size.x - 0.2, 0.1, size.z - 0.2), Vector3(0, size.y - 0.12, 0), "wood_dark", 2)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			put(Kit.cyl(0.035, 0.055, size.y - 0.07, 6), Kit.at(Vector3(x * (size.x * 0.5 - 0.12), (size.y - 0.07) * 0.5, z * (size.z * 0.5 - 0.12))), mat, 1)
	solid(Vector3(0, size.y * 0.5, 0), size)
	F = o


## Silla de madera; `fallen` = tirada en el suelo (sin colisión: es baja y se pisa).
func chair(p: Vector3, yaw := 0.0, fallen := false) -> void:
	var o := frame(p, yaw)
	if fallen:
		F = F * Kit.at(Vector3(0, 0.24, 0.2), 0.0, Vector3(-94, 0, 0))
	b(Vector3(0.48, 0.05, 0.46), Vector3(0, 0.47, 0), "wood", 1, 0.015)
	for x: float in [-0.2, 0.2]:
		b(Vector3(0.05, 0.47, 0.05), Vector3(x, 0.235, 0.19), "wood", 1)
		b(Vector3(0.05, 1.0, 0.05), Vector3(x, 0.5, -0.2), "wood", 1)
	for y: float in [0.68, 0.82, 0.95]:
		b(Vector3(0.4, 0.07, 0.025), Vector3(0, y, -0.2), "wood", 2)
	if not fallen:
		solid(Vector3(0, 0.45, 0), Vector3(0.45, 0.9, 0.45))
	F = o


func bed(p: Vector3, yaw := 0.0, w := 1.8, blanket := "cloth_blue") -> void:
	var o := frame(p, yaw)   # cabecero en -z
	b(Vector3(w + 0.16, 1.25, 0.1), Vector3(0, 0.62, -1.08), "wood_dark", 1, 0.03)
	b(Vector3(w + 0.16, 0.6, 0.1), Vector3(0, 0.3, 1.08), "wood_dark", 1, 0.03)
	b(Vector3(w + 0.06, 0.26, 2.1), Vector3(0, 0.27, 0), "wood_dark", 1)
	b(Vector3(w, 0.26, 2.04), Vector3(0, 0.51, 0), "cloth", 1, 0.07)
	b(Vector3(w + 0.1, 0.14, 1.25), Vector3(0.05, 0.62, 0.38), blanket, 1, 0.06, 3.0)
	b(Vector3(0.12, 0.42, 1.1), Vector3(w * 0.5 + 0.09, 0.42, 0.4), blanket, 1, 0.05, 2.0)
	for x: float in ([-0.42, 0.42] if w > 1.3 else [0.0]):
		b(Vector3(0.66, 0.17, 0.4), Vector3(x, 0.71, -0.75), "cloth", 1, 0.07, 7.0 * signf(x))
	solid(Vector3(0, 0.36, 0), Vector3(w + 0.16, 0.72, 2.26))
	F = o


func bunk_bed(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	for x: float in [-0.52, 0.52]:
		for z: float in [-1.02, 1.02]:
			b(Vector3(0.09, 1.95, 0.09), Vector3(x, 0.975, z), "wood", 1)
	for y: float in [0.35, 1.35]:
		b(Vector3(1.0, 0.1, 2.0), Vector3(0, y, 0), "wood", 1)
		b(Vector3(0.96, 0.18, 1.95), Vector3(0, y + 0.13, 0), "cloth", 1, 0.06)
		b(Vector3(1.0, 0.12, 1.25), Vector3(0, y + 0.2, 0.33), "cloth_red" if y < 1.0 else "cloth_green", 1, 0.05)
		b(Vector3(0.6, 0.14, 0.36), Vector3(0, y + 0.26, -0.76), "cloth", 2, 0.05)
	b(Vector3(0.05, 0.12, 1.4), Vector3(0.52, 1.72, -0.3), "wood", 1)
	for i in 4:
		b(Vector3(0.05, 0.05, 0.4), Vector3(0.56, 0.4 + i * 0.32, 0.75), "wood", 2)
	solid(Vector3(0, 0.95, 0), Vector3(1.14, 1.9, 2.14))
	F = o


func wardrobe(p: Vector3, yaw := 0.0, open := false) -> void:
	var o := frame(p, yaw)
	b(Vector3(1.6, 2.3, 0.06), Vector3(0, 1.2, -0.28), "wood_dark", 1)
	for x: float in [-0.78, 0.0, 0.78]:
		b(Vector3(0.05, 2.3, 0.58), Vector3(x, 1.2, 0), "wood_dark", 1)
	for y: float in [0.08, 2.32]:
		b(Vector3(1.7, 0.12, 0.66), Vector3(0, y, 0), "wood_dark", 1, 0.02)
	for s: float in [-1.0, 1.0]:
		if open and s > 0.0:
			b(Vector3(0.05, 2.1, 0.76), Vector3(0.82, 1.2, 0.66), "wood", 1)
			for i in 4:   # ropa colgada
				b(Vector3(0.07, 1.0, 0.42), Vector3(0.16 + i * 0.15, 1.55, 0), PASTEL[i], 2, 0.02, 6.0 * (i - 1.5))
		else:
			b(Vector3(0.76, 2.1, 0.05), Vector3(s * 0.39, 1.2, 0.29), "wood", 1)
			b(Vector3(0.52, 0.8, 0.03), Vector3(s * 0.39, 1.7, 0.32), "wood_dark", 2)
			b(Vector3(0.52, 0.7, 0.03), Vector3(s * 0.39, 0.75, 0.32), "wood_dark", 2)
			b(Vector3(0.03, 0.16, 0.05), Vector3(s * 0.07, 1.2, 0.34), "metal_dark", 2)
	solid(Vector3(0, 1.2, 0), Vector3(1.7, 2.4, 0.66))
	F = o


## Cómoda o aparador con cajones (alguno abierto).
func drawers(p: Vector3, yaw := 0.0, size := Vector3(1.2, 0.95, 0.5), rows := 3, mat := "wood") -> void:
	var o := frame(p, yaw)
	b(size - Vector3(0.06, 0.05, 0.04), Vector3(0, size.y * 0.5, 0), mat, 1)
	b(Vector3(size.x + 0.06, 0.05, size.z + 0.05), Vector3(0, size.y, 0), "wood_dark", 1, 0.015)
	var cols := 2 if size.x > 0.9 else 1
	for i in rows:
		for k in cols:
			var h := (size.y - 0.12) / rows
			var out := 0.16 if (i * 2 + k) % 5 == 3 else 0.0
			var c := Vector3((k - (cols - 1) * 0.5) * (size.x - 0.1) / cols, 0.08 + h * (i + 0.5), size.z * 0.5 + 0.0 + out)
			b(Vector3((size.x - 0.16) / cols, h - 0.05, 0.05 + out * 2.0), c - Vector3(0, 0, out), "wood_dark", 2)
			b(Vector3(0.16, 0.03, 0.04), c + Vector3(0, 0, 0.04), "metal", 2)
	solid(Vector3(0, size.y * 0.5, 0), size + Vector3(0.04, 0, 0.06))
	F = o


## Estantería: "books", "jars" o "boxes".
func shelf(p: Vector3, yaw := 0.0, kind := "books", w := 1.8, h := 2.2, seed := 0) -> void:
	var o := frame(p, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed
	for x: float in [-1.0, 1.0]:
		b(Vector3(0.05, h, 0.36), Vector3(x * w * 0.5, h * 0.5, 0), "wood_dark", 1)
	b(Vector3(w, h, 0.03), Vector3(0, h * 0.5, -0.17), "wood_dark", 1)
	var n := int(h / 0.44)
	for i in n + 1:
		var y := 0.06 + i * (h - 0.09) / n
		b(Vector3(w, 0.04, 0.36), Vector3(0, y, 0), "wood", 1)
		if i == n:
			break
		var x := -w * 0.5 + 0.08
		while x < w * 0.5 - 0.12:
			match kind:
				"books":
					var bw := rng.randf_range(0.04, 0.085)
					var bh := rng.randf_range(0.22, 0.32)
					if rng.randf() < 0.82:
						b(Vector3(bw, bh, 0.22), Vector3(x + bw * 0.5, y + 0.02 + bh * 0.5, 0), PASTEL[rng.randi() % 5], 2,
							0.0, 0.0, Vector3(0, 0, rng.randf_range(-12, 0) if rng.randf() < 0.15 else 0.0))
					x += bw + 0.008
				"jars":
					if rng.randf() < 0.75:
						var r := rng.randf_range(0.055, 0.08)
						put(Kit.cyl(r, r, 0.2, 7), Kit.at(Vector3(x + 0.08, y + 0.12, rng.randf_range(-0.05, 0.08))), ["paint_yellow", "paint_red", "paint_green", "ceramic"][rng.randi() % 4], 2)
						put(Kit.cyl(r * 0.85, r * 0.85, 0.04, 7), Kit.at(Vector3(x + 0.08, y + 0.24, 0)), "metal", 2)
					x += 0.2
				_:
					var s := minf(rng.randf_range(0.26, 0.42), w * 0.5 - 0.04 - x)
					if rng.randf() < 0.8:
						b(Vector3(s, rng.randf_range(0.18, 0.32), 0.3), Vector3(x + s * 0.5, y + 0.15, 0), "cloth_brown" if rng.randf() < 0.6 else "wood", 2, 0.0, rng.randf_range(-7, 7))
					x += s + 0.06
	solid(Vector3(0, h * 0.5, 0), Vector3(w + 0.05, h, 0.38))
	F = o


func rug(p: Vector3, w: float, d: float, mat := "cloth_red", yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(Vector3(w, 0.02, d), Vector3(0, 0.012, 0), "cloth", 1)
	b(Vector3(w - 0.2, 0.02, d - 0.2), Vector3(0, 0.02, 0), mat, 1)
	b(Vector3(w - 0.7, 0.02, d - 0.7), Vector3(0, 0.026, 0), "cloth_brown", 1)
	b(Vector3(w - 0.9, 0.02, d - 0.9), Vector3(0, 0.032, 0), mat, 1)
	F = o


## Cuadro colgado (algunos torcidos). `n` = hacia dónde mira.
func picture(p: Vector3, yaw: float, w := 0.7, h := 0.5, crooked := 0.0, mat := "cloth_green") -> void:
	var o := frame(p, yaw)
	b(Vector3(w, h, 0.04), Vector3(0, 0, 0.02), "wood_dark", 2, 0.0, 0.0, Vector3(0, 0, crooked))
	b(Vector3(w - 0.1, h - 0.1, 0.02), Vector3(0, 0, 0.045), mat, 2, 0.0, 0.0, Vector3(0, 0, crooked))
	F = o


## Lámpara de pie, de mesa o quinqué. Da luz cálida.
func lantern(p: Vector3, light := 1.0, reach := 9.0) -> void:
	var o := frame(p)
	put(Kit.cyl(0.1, 0.12, 0.06, 8), Kit.at(Vector3(0, 0.03, 0)), "metal_dark", 2)
	put(Kit.cyl(0.055, 0.075, 0.17, 8), Kit.at(Vector3(0, 0.14, 0)), "lamp", 2)
	put(Kit.cyl(0.09, 0.03, 0.08, 8), Kit.at(Vector3(0, 0.27, 0)), "metal_dark", 2)
	put(Kit.torus(0.13, 0.008, PI, 8, 4), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.2, 0)), "metal_dark", 2)
	glow_light(F * Vector3(0, 0.5, 0), Color(1.0, 0.66, 0.34), reach, light)
	F = o


func ceiling_lamp(p: Vector3, light := 1.0, reach := 11.0) -> void:
	var o := frame(p)   # p = techo
	rod(Vector3.ZERO, Vector3(0, -0.5, 0), 0.012, "metal_dark", 2, 4)
	put(Kit.cyl(0.32, 0.1, 0.22, 10, false), Kit.at(Vector3(0, -0.58, 0)), "paint_green", 1)
	put(Kit.cyl(0.3, 0.3, 0.02, 10), Kit.at(Vector3(0, -0.62, 0)), "ceramic", 1)
	put(Kit.cyl(0.07, 0.05, 0.12, 8), Kit.at(Vector3(0, -0.68, 0)), "lamp", 2)
	glow_light(F * Vector3(0, -0.8, 0), Color(1.0, 0.76, 0.48), reach, light)
	F = o


func fireplace(p: Vector3, yaw := 0.0, h := 3.4) -> void:
	var o := frame(p, yaw)
	for s: float in [-1.0, 1.0]:
		b(Vector3(0.5, 1.25, 0.7), Vector3(s * 0.85, 0.625, 0), "brick", 1)
	b(Vector3(2.2, 0.35, 0.7), Vector3(0, 1.42, 0), "brick", 1)
	b(Vector3(1.6, h - 1.6, 0.5), Vector3(0, 1.6 + (h - 1.6) * 0.5, -0.1), "brick", 1)
	b(Vector3(1.2, 1.25, 0.1), Vector3(0, 0.625, -0.3), "burnt", 1)
	b(Vector3(2.5, 0.12, 0.85), Vector3(0, 1.66, 0.04), "wood_dark", 1, 0.03)
	b(Vector3(2.4, 0.08, 1.1), Vector3(0, 0.04, 0.2), "stone", 1)
	for i in 3:
		put(Kit.cyl(0.07, 0.08, 0.8, 7), Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.3 * (i - 1)), Vector3(0, 0.16 + (0.1 if i == 1 else 0.0), -0.05 + i * 0.1)), "bark", 2)
	for x: float in [-0.9, -0.6, 0.85]:
		put(Kit.cyl(0.035, 0.035, 0.22, 6), Kit.at(Vector3(x, 1.83, 0.1)), "ceramic", 2)
	glow_light(F * Vector3(0, 0.5, 0.5), Color(1.0, 0.42, 0.14), 8.0, 1.1)
	solid(Vector3(0, h * 0.5, 0), Vector3(2.2, h, 0.7))
	F = o


func old_tv(p: Vector3, yaw := 0.0) -> void:
	drawers(p, yaw, Vector3(1.3, 0.6, 0.5), 1, "wood_dark")
	var o := frame(p + Vector3(0, 0.62, 0), yaw)
	b(Vector3(0.85, 0.62, 0.45), Vector3(0, 0.32, 0), "wood", 1, 0.04)
	b(Vector3(0.58, 0.46, 0.05), Vector3(-0.08, 0.33, 0.22), "window_dark", 1, 0.02)
	for y: float in [0.2, 0.36]:
		put(Kit.cyl(0.035, 0.035, 0.04, 7), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.32, y, 0.24)), "metal", 2)
	rod(Vector3(0, 0.63, 0), Vector3(-0.35, 1.1, 0), 0.008, "metal", 2, 4)
	rod(Vector3(0, 0.63, 0), Vector3(0.3, 1.15, 0), 0.008, "metal", 2, 4)
	F = o


# ============================================================ cocina, baño y despensa

## Encimera con armarios; `parts` = lista de módulos de 0,7 m: "door", "sink", "stove".
func counter(p: Vector3, yaw: float, parts: Array) -> void:
	var o := frame(p, yaw)
	var w := parts.size() * 0.7
	b(Vector3(w, 0.82, 0.58), Vector3(0, 0.47, 0), "green_paint", 1)
	b(Vector3(w, 0.1, 0.5), Vector3(0, 0.05, 0), "wood_dark", 2)
	b(Vector3(w + 0.04, 0.06, 0.66), Vector3(0, 0.91, 0.02), "wood", 1, 0.015)
	for i in parts.size():
		var x := (i - (parts.size() - 1) * 0.5) * 0.7
		match parts[i]:
			"stove":
				b(Vector3(0.7, 0.93, 0.64), Vector3(x, 0.475, 0.03), "ceramic", 1, 0.02)
				b(Vector3(0.5, 0.34, 0.03), Vector3(x, 0.42, 0.36), "window_dark", 1)
				rod(Vector3(x - 0.24, 0.66, 0.4), Vector3(x + 0.24, 0.66, 0.4), 0.014, "metal", 2, 5)
				for k in 4:
					put(Kit.cyl(0.1, 0.1, 0.03, 8), Kit.at(Vector3(x + (-0.16 if k % 2 else 0.16), 0.955, -0.12 if k < 2 else 0.18)), "metal_dark", 2)
				put(Kit.cyl(0.13, 0.14, 0.18, 9), Kit.at(Vector3(x + 0.16, 1.06, -0.12)), "metal", 2)
				b(Vector3(0.7, 0.3, 0.05), Vector3(x, 1.08, -0.28), "ceramic", 1)
			"sink":
				b(Vector3(0.6, 0.05, 0.46), Vector3(x, 0.93, 0.02), "metal", 1, 0.01)
				b(Vector3(0.48, 0.02, 0.34), Vector3(x, 0.957, 0.04), "metal_dark", 2)
				rod(Vector3(x, 0.93, -0.18), Vector3(x, 1.2, -0.18), 0.016, "metal", 2, 5)
				rod(Vector3(x, 1.2, -0.18), Vector3(x, 1.16, 0.02), 0.014, "metal", 2, 5)
				b(Vector3(0.6, 0.6, 0.03), Vector3(x, 0.5, 0.3), "green_paint", 1)
			_:
				b(Vector3(0.6, 0.6, 0.03), Vector3(x, 0.5, 0.3), "green_paint", 1)
				b(Vector3(0.44, 0.44, 0.02), Vector3(x, 0.5, 0.32), "wood_white", 2)
				b(Vector3(0.03, 0.14, 0.03), Vector3(x + 0.24, 0.6, 0.33), "metal", 2)
	solid(Vector3(0, 0.47, 0), Vector3(w, 0.94, 0.62))
	F = o


## Armarios altos de cocina, colgados de la pared (con un hueco de platos).
func wall_units(p: Vector3, yaw: float, n: int) -> void:
	var o := frame(p, yaw)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.7
		if i == n / 2:
			for y: float in [0.02, 0.36, 0.68]:
				b(Vector3(0.7, 0.04, 0.34), Vector3(x, y, 0), "green_paint", 1)
			for k in 5:
				put(Kit.cyl(0.05, 0.12, 0.035, 9), Kit.at(Vector3(x - 0.16, 0.06 + k * 0.03, 0)), "ceramic", 2)
				if k < 3:
					put(Kit.cyl(0.04, 0.05, 0.1, 7), Kit.at(Vector3(x - 0.2 + k * 0.18, 0.44, 0.03)), "ceramic", 2)
			continue
		b(Vector3(0.68, 0.7, 0.34), Vector3(x, 0.35, 0), "green_paint", 1)
		b(Vector3(0.46, 0.5, 0.02), Vector3(x, 0.35, 0.18), "wood_white", 2)
	solid(Vector3(0, 0.35, 0), Vector3(n * 0.7, 0.7, 0.34))
	F = o


func fridge(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(Vector3(0.82, 1.8, 0.62), Vector3(0, 0.92, -0.04), "ceramic", 1, 0.06)
	b(Vector3(0.7, 1.05, 0.04), Vector3(0, 0.62, 0.28), "burnt", 1)
	for y: float in [0.35, 0.65, 0.95]:
		b(Vector3(0.68, 0.02, 0.1), Vector3(0, y, 0.3), "metal", 2)
	b(Vector3(0.8, 0.5, 0.08), Vector3(0, 1.5, 0.32), "ceramic", 1, 0.03)
	b(Vector3(0.08, 1.12, 0.78), Vector3(0.42, 0.62, 0.64), "ceramic", 1, 0.03, 18.0)   # puerta abierta
	solid(Vector3(0, 0.95, 0), Vector3(0.84, 1.9, 0.72))
	F = o


func bathtub(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	for s: float in [-1.0, 1.0]:
		b(Vector3(1.8, 0.56, 0.1), Vector3(0, 0.34, s * 0.36), "ceramic", 1, 0.04)
		b(Vector3(0.1, 0.56, 0.8), Vector3(s * 0.88, 0.34, 0), "ceramic", 1, 0.04)
		for z: float in [-0.28, 0.28]:
			put(Kit.rock(0.09, 1), Kit.at(Vector3(s * 0.75, 0.05, z)), "metal", 2)
	b(Vector3(1.72, 0.1, 0.7), Vector3(0, 0.15, 0), "ceramic", 1)
	b(Vector3(1.66, 0.02, 0.62), Vector3(0, 0.3, 0), "blood", 1)
	rod(Vector3(0.86, 0.6, 0), Vector3(0.86, 0.85, 0), 0.02, "metal", 2)
	rod(Vector3(0.86, 0.85, 0), Vector3(0.68, 0.82, 0), 0.018, "metal", 2)
	# cortina a medio correr
	rod(Vector3(-0.95, 2.1, 0.4), Vector3(0.95, 2.1, 0.4), 0.014, "metal", 2)
	for i in 6:
		b(Vector3(0.13, 1.6, 0.04), Vector3(-0.85 + i * 0.12, 1.28, 0.4), "cloth", 1, 0.0, 32.0 if i % 2 else -32.0)
	solid(Vector3(0, 0.31, 0), Vector3(1.86, 0.62, 0.84))
	F = o


func toilet(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	put(Kit.cyl(0.13, 0.21, 0.4, 10), Kit.at(Vector3(0, 0.2, 0.08)), "ceramic", 1)
	put(Kit.cyl(0.23, 0.23, 0.05, 12), Kit.at(Vector3(0, 0.42, 0.1)), "wood_white", 1)
	b(Vector3(0.46, 0.4, 0.2), Vector3(0, 0.62, -0.22), "ceramic", 1, 0.04)
	b(Vector3(0.42, 0.44, 0.04), Vector3(0, 0.66, -0.08), "wood_white", 2, 0.02, 0.0, Vector3(-9, 0, 0))
	solid(Vector3(0, 0.42, 0), Vector3(0.48, 0.84, 0.66))
	F = o


func washbasin(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	put(Kit.cyl(0.13, 0.09, 0.75, 8), Kit.at(Vector3(0, 0.375, 0)), "ceramic", 1)
	b(Vector3(0.62, 0.16, 0.46), Vector3(0, 0.82, 0.02), "ceramic", 1, 0.05)
	b(Vector3(0.42, 0.02, 0.28), Vector3(0, 0.905, 0.05), "metal_dark", 2)
	rod(Vector3(0, 0.9, -0.14), Vector3(0, 1.05, -0.05), 0.016, "metal", 2)
	b(Vector3(0.66, 0.85, 0.04), Vector3(0, 1.62, -0.24), "wood_dark", 1)
	b(Vector3(0.56, 0.75, 0.02), Vector3(0, 1.62, -0.215), "window_dark", 1)
	solid(Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.5))
	F = o


func washing_machine(p: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(Vector3(0.7, 0.92, 0.66), Vector3(0, 0.46, 0), "ceramic", 1, 0.03)
	put(Kit.torus(0.2, 0.035, TAU, 14, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.45, 0.34)), "metal", 1)
	put(Kit.cyl(0.19, 0.19, 0.03, 12), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.45, 0.335)), "window_dark", 1)
	b(Vector3(0.66, 0.12, 0.02), Vector3(0, 0.83, 0.335), "metal", 2)
	solid(Vector3(0, 0.46, 0), Vector3(0.72, 0.92, 0.68))
	F = o


# ============================================================ objetos sueltos

func crate(p: Vector3, s := 0.7, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(Vector3(s, s, s) * 0.94, Vector3(0, s * 0.5, 0), "wood", 1)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b(Vector3(0.08, s, 0.08), Vector3(x * (s * 0.5 - 0.03), s * 0.5, z * (s * 0.5 - 0.03)), "wood_grey", 1)
	for y: float in [0.05, s - 0.05]:
		b(Vector3(s + 0.02, 0.1, s + 0.02), Vector3(0, y, 0), "wood_grey", 1)
	solid(Vector3(0, s * 0.5, 0), Vector3.ONE * s)
	F = o


func carton(p: Vector3, size: Vector3, yaw := 0.0) -> void:
	var o := frame(p, yaw)
	b(size, Vector3(0, size.y * 0.5, 0), "cloth_brown", 1)
	b(Vector3(size.x + 0.01, 0.01, 0.07), Vector3(0, size.y + 0.004, 0), "cloth", 2)
	solid(Vector3(0, size.y * 0.5, 0), size)
	F = o


func suitcase(p: Vector3, yaw := 0.0, mat := "cloth_brown") -> void:
	var o := frame(p, yaw)
	b(Vector3(0.72, 0.5, 0.22), Vector3(0, 0.25, 0), mat, 2, 0.04)
	for x: float in [-0.2, 0.2]:
		b(Vector3(0.05, 0.51, 0.23), Vector3(x, 0.25, 0), "wood_dark", 2)
	b(Vector3(0.18, 0.04, 0.04), Vector3(0, 0.53, 0), "wood_dark", 2)
	F = o


## Papeles, tablas y cascotes pequeños por el suelo (solo decoración).
func litter(p: Vector3, r: float, n: int, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed
	for i in n:
		var q := p + Vector3(rng.randf_range(-r, r), 0.012, rng.randf_range(-r, r))
		match rng.randi() % 4:
			0, 1: b(Vector3(0.21, 0.006, 0.29), q, "cloth", 2, 0.0, rng.randf_range(0, 360))
			2: b(Vector3(0.1, 0.03, rng.randf_range(0.5, 1.1)), q, "wood_grey", 2, 0.0, rng.randf_range(0, 360))
			_: put(Kit.rock(rng.randf_range(0.05, 0.1), rng.randi() % 8), Kit.at(q), "wall_plain", 2)


## Mancha de sangre seca (plana).
func stain(p: Vector3, r: float, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + seed
	var pts := PackedVector2Array()
	for i in 11:
		var a := TAU * i / 11.0
		pts.append(Vector2(cos(a), sin(a)) * r * rng.randf_range(0.55, 1.0))
	put(Kit.extrude(pts, 0.01, "stain%d_%.2f" % [seed, r]), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0.012, 0)), "blood", 1)
