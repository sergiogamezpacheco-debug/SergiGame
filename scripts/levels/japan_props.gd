class_name LevelJapan
extends LevelProps
## Arquitectura japonesa infernal de la primera capa (niveles 4 y 5): tejados curvos con
## los aleros levantados, templos con postes y paneles de papel iluminados, pagodas de
## varios pisos, puertas torii, puertas de fortaleza, linternas de piedra y de papel,
## puentes de madera, escalinatas de piedra, murallas con camino de ronda, torres de
## vigilancia, jardines destruidos, árboles muertos, estatuas demoníacas y de samuráis,
## estandartes y braseros. Todo procedural y fundido por zonas, como el resto de niveles.
##
## Convenciones de juego (las mismas que en los niveles 1-3):
##   - Franjas ámbar = pared por la que se puede correr.
##   - Las torres de vigilancia y las murallas tienen escaleras: los enemigos que aparecen
##     arriba tienen camino hasta el jugador.

const JFIRE := Color(1.0, 0.22, 0.06)


func japan_palette() -> void:
	# Mapas muy abiertos con vistas largas (puentes, patios): los detalles se dibujan hasta
	# más lejos para que no desaparezcan a la vista al alejarse.
	range_medium = 170.0
	range_small = 85.0
	default_palette()
	M["wood"] = Mats.surface(4, Color(0.12, 0.075, 0.055), Color(0.06, 0.035, 0.025), Vector2(1, 1), 0.35, 0.55, 0.0, 0.75)
	M["wood_light"] = Mats.surface(0, Color(0.26, 0.17, 0.11), Color(0.12, 0.07, 0.04), Vector2(0.3, 3.0), 0.2, 0.5, 0.0, 0.8)
	M["floor_wood"] = Mats.surface(0, Color(0.2, 0.13, 0.085), Color(0.1, 0.06, 0.04), Vector2(0.45, 4.0), 0.15, 0.45, 0.0, 0.7)
	M["lacquer"] = Mats.surface(4, Color(0.62, 0.06, 0.04), Color(0.16, 0.03, 0.02), Vector2(1, 1), 0.3, 0.45, 0.1, 0.4)
	M["lacquer_black"] = Mats.surface(4, Color(0.045, 0.04, 0.045), Color(0.2, 0.03, 0.02), Vector2(1, 1), 0.25, 0.3, 0.2, 0.35)
	M["stone"] = Mats.surface(1, Color(0.33, 0.34, 0.37), Color(0.15, 0.15, 0.17), Vector2(1.4, 0.7), 0.0, 0.6, 0.0, 0.9)
	M["stone_dark"] = Mats.surface(1, Color(0.17, 0.16, 0.17), Color(0.3, 0.05, 0.03), Vector2(1.6, 0.8), 0.15, 0.55, 0.0, 0.85)
	M["ishigaki"] = Mats.surface(2, Color(0.3, 0.29, 0.28), Color(0.1, 0.09, 0.09), Vector2(1, 1), 0.0, 0.6, 0.0, 0.95)
	M["tile"] = Mats.surface(2, Color(0.11, 0.115, 0.13), Color(0.04, 0.04, 0.05), Vector2(1, 1), 0.0, 0.35, 0.3, 0.55)
	M["plaster"] = Mats.surface(1, Color(0.58, 0.54, 0.49), Color(0.25, 0.2, 0.17), Vector2(3.0, 3.0), 0.0, 0.75, 0.0, 0.95)
	M["gravel"] = Mats.surface(1, Color(0.4, 0.38, 0.36), Color(0.2, 0.19, 0.18), Vector2(0.6, 0.6), 0.0, 0.5, 0.0, 0.95)
	M["earth"] = Mats.surface(1, Color(0.16, 0.12, 0.1), Color(0.3, 0.06, 0.03), Vector2(4.0, 4.0), 0.2, 0.7, 0.0, 0.95)
	M["gold"] = Mats.surface(4, Color(0.75, 0.52, 0.16), Color(0.35, 0.2, 0.05), Vector2(1, 1), 0.15, 0.2, 0.85, 0.3)
	M["cloth_red"] = Mats.surface(4, Color(0.42, 0.035, 0.03), Color(0.12, 0.02, 0.02), Vector2(1, 1), 0.2, 0.5, 0.0, 0.95)
	M["cloth_black"] = Mats.surface(4, Color(0.035, 0.032, 0.035), Color(0.15, 0.02, 0.02), Vector2(1, 1), 0.2, 0.4, 0.0, 0.95)
	M["dead_wood"] = Mats.surface(1, Color(0.09, 0.07, 0.065), Color(0.35, 0.06, 0.02), Vector2(0.4, 2.0), 0.3, 0.6, 0.0, 0.95)
	M["leaves"] = Mats.surface(1, Color(0.4, 0.035, 0.03), Color(0.7, 0.12, 0.03), Vector2(1, 1), 0.4, 0.3, 0.0, 0.9)
	M["paper"] = Art.glow(Color(0.55, 0.22, 0.09), 1.0)
	M["paper_red"] = Art.glow(Color(0.75, 0.1, 0.05), 1.1)
	M["glow_fire"] = Art.glow(Color(1.0, 0.3, 0.06), 2.6)


# ============================================================ mallas

static var _jcache := {}


## Tejado japonés a cuatro aguas con los faldones cóncavos y las esquinas del alero
## levantadas. Base en y=0 (alero), cumbrera a altura h. `over` = vuelo del alero.
static func curved_roof(w: float, d: float, h: float, over := 1.5, lift := 0.8, thick := 0.35) -> Mesh:
	var key := "roof|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f" % [w, d, h, over, lift, thick]
	if _jcache.has(key):
		return _jcache[key]
	var W := w * 0.5 + over
	var D := d * 0.5 + over
	var R := maxf(W - D, W * 0.12)
	var Rz := maxf(D - W, 0.0)
	var faces := [
		[Vector3(-W, 0, D), Vector3(W, 0, D), Vector3(-R, h, Rz), Vector3(R, h, Rz)],
		[Vector3(W, 0, -D), Vector3(-W, 0, -D), Vector3(R, h, -Rz), Vector3(-R, h, -Rz)],
		[Vector3(W, 0, D), Vector3(W, 0, -D), Vector3(R, h, Rz), Vector3(R, h, -Rz)],
		[Vector3(-W, 0, -D), Vector3(-W, 0, D), Vector3(-R, h, -Rz), Vector3(-R, h, Rz)],
	]
	var NU := 8
	var NV := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in faces:
		var e0: Vector3 = f[0]
		var e1: Vector3 = f[1]
		var r0: Vector3 = f[2]
		var r1: Vector3 = f[3]
		var out_h := ((e0 + e1) * 0.5 - (r0 + r1) * 0.5)
		out_h.y = 0.0
		var grid := []
		for i in NU + 1:
			var row := []
			var u := float(i) / NU
			for j in NV + 1:
				var v := float(j) / NV
				var e := e0.lerp(e1, u)
				var r := r0.lerp(r1, u)
				var p := Vector3(lerpf(e.x, r.x, v), 0.0, lerpf(e.z, r.z, v))
				p.y = h * pow(v, 1.6) + lift * pow(1.0 - v, 2.0) * pow(absf(2.0 * u - 1.0), 4.0)
				row.append(p)
			grid.append(row)
		for i in NU:
			for j in NV:
				var a: Vector3 = grid[i][j]
				var b: Vector3 = grid[i + 1][j]
				var c: Vector3 = grid[i + 1][j + 1]
				var dd: Vector3 = grid[i][j + 1]
				var n_up: Vector3 = (out_h.normalized() * 0.6 + Vector3.UP).normalized()
				Kit._poly(st, [a, b, c], n_up)
				Kit._poly(st, [a, c, dd], n_up)
				var t := Vector3(0, -thick, 0)
				Kit._poly(st, [a + t, b + t, c + t], -n_up)
				Kit._poly(st, [a + t, c + t, dd + t], -n_up)
		# canto del alero (grosor)
		for i in NU:
			var a: Vector3 = grid[i][0]
			var b: Vector3 = grid[i + 1][0]
			Kit._poly(st, [a, b, b + Vector3(0, -thick, 0), a + Vector3(0, -thick, 0)], out_h.normalized())
	var m := st.commit()
	_jcache[key] = m
	return m


## Viga superior de un torii (kasagi) con los extremos curvados hacia arriba; eje x.
static func kasagi(length: float, rise := 0.6, h := 0.5, depth := 0.7) -> Mesh:
	var key := "kasagi|%.2f|%.2f|%.2f|%.2f" % [length, rise, h, depth]
	if _jcache.has(key):
		return _jcache[key]
	var half := length * 0.5
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var x := -half + length * i / n
		var y := rise * pow(absf(x) / half, 2.4)
		top.append(Vector2(x, y + h))
		bot.append(Vector2(x * 0.97, y))
	var prof := PackedVector2Array()
	for p in top:
		prof.append(p)
	for i in range(bot.size() - 1, -1, -1):
		prof.append(bot[i])
	var m := Kit.extrude(prof, depth, "")
	_jcache[key] = m
	return m


# ============================================================ piezas

## Puerta torii: dos pilares lacados con base negra, viga pasante (nuki), poste central
## con placa y viga superior curvada negra sobre otra roja.
func torii(p: Vector3, w := 8.0, h := 9.0, yaw := 0.0, mat_key := "lacquer") -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var r := b.x
	for s: float in [-1.0, 1.0]:
		var c := p + r * s * w * 0.5
		add(Kit.cyl(0.42, 0.36, h, 12), Transform3D(b, c + Vector3(0, h * 0.5, 0)), M[mat_key], 0)
		add(Kit.cyl(0.52, 0.52, 1.0, 12), Transform3D(b, c + Vector3(0, 0.5, 0)), M["lacquer_black"], 1)
		add(Kit.cyl(0.48, 0.48, 0.3, 12), Transform3D(b, c + Vector3(0, h * 0.62, 0)), M["lacquer_black"], 2)
		col_cyl(c + Vector3(0, h * 0.5, 0), 0.45, h)
	add(Kit.bbox(Vector3(w + 1.6, 0.5, 0.45), 0.03), Transform3D(b, p + Vector3(0, h * 0.78, 0)), M[mat_key], 1)
	add(Kit.bbox(Vector3(0.45, h * 0.16, 0.35), 0.02), Transform3D(b, p + Vector3(0, h * 0.89, 0)), M[mat_key], 1)
	add(Kit.bbox(Vector3(1.1, 1.3, 0.12), 0.02), Transform3D(b, p + Vector3(0, h * 0.89, 0.22) * Vector3(1, 1, 0) + b.z * 0.22), M["lacquer_black"], 1)
	add(Kit.bbox(Vector3(0.7, 0.9, 0.05), 0.0), Transform3D(b, p + Vector3(0, h * 0.89, 0) + b.z * 0.3), M["gold"], 2)
	add(kasagi(w + 3.2, 0.55, 0.45, 0.75), Transform3D(b, p + Vector3(0, h * 0.97, 0)), M[mat_key], 0)
	add(kasagi(w + 3.6, 0.6, 0.38, 0.9), Transform3D(b, p + Vector3(0, h * 0.97 + 0.45, 0)), M["lacquer_black"], 0)


## Linterna de piedra (tōrō) con fuego rojo en la caja de luz.
func stone_lantern(p: Vector3, scale := 1.0, color := JFIRE) -> void:
	var s := scale
	add(Kit.cyl(0.6 * s, 0.66 * s, 0.3 * s, 6), Kit.at(p + Vector3(0, 0.15 * s, 0)), M["stone"], 1)
	add(Kit.cyl(0.2 * s, 0.24 * s, 1.2 * s, 8), Kit.at(p + Vector3(0, 0.9 * s, 0)), M["stone"], 1)
	add(Kit.cyl(0.5 * s, 0.42 * s, 0.2 * s, 6), Kit.at(p + Vector3(0, 1.6 * s, 0)), M["stone"], 1)
	add(Kit.bbox(Vector3(0.6, 0.55, 0.6) * s, 0.04), Kit.at(p + Vector3(0, 1.98 * s, 0)), M["stone"], 1)
	add(Kit.bbox(Vector3(0.64, 0.3, 0.34) * s, 0.0), Kit.at(p + Vector3(0, 1.98 * s, 0)), Art.glow(color, 2.6), 1)
	add(Kit.bbox(Vector3(0.34, 0.3, 0.64) * s, 0.0), Kit.at(p + Vector3(0, 1.98 * s, 0)), Art.glow(color, 2.6), 1)
	add(Kit.cyl(0.08 * s, 0.75 * s, 0.4 * s, 6), Kit.at(p + Vector3(0, 2.45 * s, 0)), M["stone"], 1)
	add(Kit.cyl(0.1 * s, 0.1 * s, 0.25 * s, 6), Kit.at(p + Vector3(0, 2.75 * s, 0)), M["stone"], 2)
	col_cyl(p + Vector3(0, 1.4 * s, 0), 0.4 * s, 2.8 * s)
	glow_light(p + Vector3(0, 2.0 * s, 0), color, 8.0 * s, 1.6)


## Farolillo de papel colgante (chōchin), rojo con tapas negras.
func paper_lantern(p: Vector3, color := Color(0.9, 0.15, 0.06), size := 1.0) -> void:
	add(Kit.cyl(0.3 * size, 0.3 * size, 0.7 * size, 10), Kit.at(p), Art.glow(color, 1.6), 1)
	add(Kit.cyl(0.36 * size, 0.38 * size, 0.6 * size, 10), Kit.at(p), Art.glow(color * 0.7, 1.2), 2)
	for y in [-0.38, 0.38]:
		add(Kit.cyl(0.22 * size, 0.22 * size, 0.08 * size, 10), Kit.at(p + Vector3(0, y * size, 0)), M["lacquer_black"], 2)
	add(Kit.cyl(0.015, 0.015, 1.0, 4, false), Kit.at(p + Vector3(0, 0.9 * size, 0)), M["lacquer_black"], 2)
	glow_light(p, color, 7.0, 1.4)


## Estandarte vertical (nobori) con emblema: mástil, travesaño y tela negra o roja.
func banner(p: Vector3, h := 6.0, yaw := 0.0, cloth := "cloth_black", emblem := Color(0.9, 0.15, 0.05)) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	add(Kit.cyl(0.07, 0.08, h, 6), Transform3D(b, p + Vector3(0, h * 0.5, 0)), M["lacquer_black"], 1)
	add(Kit.cyl(0.04, 0.04, 1.1, 4), Transform3D(b * Basis(Vector3.FORWARD, PI / 2), p + Vector3(0, h - 0.2, 0) + b.x * 0.55), M["lacquer_black"], 2)
	var ch := h * 0.62
	var cc := p + Vector3(0, h - 0.25 - ch * 0.5, 0) + b.x * 0.55
	add(Kit.bbox(Vector3(1.0, ch, 0.04), 0.0), Transform3D(b, cc), M[cloth], 1)
	add(Kit.cyl(0.32, 0.32, 0.05, 12), Transform3D(b * Basis(Vector3.RIGHT, PI / 2), cc + Vector3(0, ch * 0.22, 0) + b.z * 0.04), Art.glow(emblem, 1.8), 2)
	add(Kit.cyl(0.32, 0.32, 0.05, 12), Transform3D(b * Basis(Vector3.RIGHT, PI / 2), cc + Vector3(0, ch * 0.22, 0) - b.z * 0.04), Art.glow(emblem, 1.8), 2)
	add(Kit.bbox(Vector3(0.1, ch * 0.45, 0.05), 0.0), Transform3D(b, cc - Vector3(0, ch * 0.18, 0) + b.z * 0.03), Art.glow(emblem * 0.8, 1.4), 2)


## Brasero de piedra con fuego (partículas: pocos y en sitios clave).
func brazier(p: Vector3, size := 1.0, with_fire := true) -> void:
	add(Kit.cyl(0.35 * size, 0.5 * size, 0.9 * size, 8), Kit.at(p + Vector3(0, 0.45 * size, 0)), M["stone_dark"], 1)
	add(Kit.cyl(0.9 * size, 0.45 * size, 0.55 * size, 10), Kit.at(p + Vector3(0, 1.15 * size, 0)), M["lacquer_black"], 1)
	add(Kit.cyl(0.75 * size, 0.75 * size, 0.08, 10), Kit.at(p + Vector3(0, 1.38 * size, 0)), M["glow_fire"], 1)
	col_cyl(p + Vector3(0, 0.7 * size, 0), 0.8 * size, 1.4 * size)
	if with_fire:
		fire(p + Vector3(0, 1.5 * size, 0), 0.8 * size, 10)
	glow_light(p + Vector3(0, 1.8 * size, 0), Color(1.0, 0.3, 0.06), 12.0 * size, 2.0)


## Árbol muerto y retorcido; `leaves` añade copas de hojas rojas (arce infernal).
func dead_tree(p: Vector3, h := 7.0, seed := 0, leaves := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + seed
	var top := p + Vector3(rng.randf_range(-0.6, 0.6), h * 0.6, rng.randf_range(-0.6, 0.6))
	add(Kit.cyl(0.22, 0.42, h * 0.62, 7), Kit.span(p, top), M["dead_wood"], 0)
	col_cyl(p + Vector3(0, h * 0.3, 0), 0.4, h * 0.6)
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf_range(-0.5, 0.5)
		var d := Vector3(cos(a), rng.randf_range(0.4, 0.9), sin(a)).normalized()
		var e := top + d * h * rng.randf_range(0.28, 0.42)
		add(Kit.cyl(0.06, 0.16, top.distance_to(e), 5), Kit.span(top, e), M["dead_wood"], 1)
		for k in 2:
			var a2 := a + rng.randf_range(-1.0, 1.0)
			var d2 := Vector3(cos(a2), rng.randf_range(0.0, 0.7), sin(a2)).normalized()
			var e2 := e + d2 * h * rng.randf_range(0.12, 0.22)
			add(Kit.cyl(0.02, 0.06, e.distance_to(e2), 4), Kit.span(e, e2), M["dead_wood"], 2)
			if leaves:
				add(Kit.rock(rng.randf_range(0.9, 1.5), (seed + i * 2 + k) % 8), Kit.at(e2, rng.randf_range(0, 360)), M["leaves"], 1)


## Estatua demoníaca (oni) sobre pedestal: cuerpo agazapado facetado, cuernos y ojos rojos.
func oni_statue(p: Vector3, h := 5.0, yaw := 0.0) -> void:
	var LP := LowPoly
	var s := h / 5.0
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	add(Kit.bbox(Vector3(2.6, 1.2, 2.6) * s, 0.08), Transform3D(b, p + Vector3(0, 0.6 * s, 0)), M["stone"], 0)
	add(Kit.bbox(Vector3(2.9, 0.25, 2.9) * s, 0.04), Transform3D(b, p + Vector3(0, 1.25 * s, 0)), M["stone_dark"], 1)
	var sb := b.scaled(Vector3.ONE * s)
	var base := p + Vector3(0, 1.35 * s, 0)
	add(LP.loft([[0.0, 0.9, 0.7], [1.0, 1.05, 0.75, 0.0, -0.1], [1.9, 0.95, 0.6, 0.0, -0.3], [2.4, 0.55, 0.45, 0.0, -0.35]], 0.2, 0.03, 61), Transform3D(sb, base), M["stone_dark"], 0)
	add(LP.loft([[0.0, 0.42, 0.4], [0.45, 0.48, 0.45], [0.8, 0.3, 0.32]], 0.12, 0.03, 62), Transform3D(sb, base + b * Vector3(0, 2.3, -0.45) * s), M["stone_dark"], 0)
	for sx: float in [-1.0, 1.0]:
		var horn := Transform3D(sb * Basis(Vector3.FORWARD, -sx * 0.6), base + b * Vector3(sx * 0.3, 3.0, -0.4) * s)
		add(LP.spike(0.12, 0.8, 4, -0.25), horn, M["lacquer_black"], 1)
		add(Kit.bbox(Vector3(0.16, 0.06, 0.04) * s, 0.0), Transform3D(b, base + b * Vector3(sx * 0.16, 2.72, -0.88) * s), M["glow_red"], 1)
		# brazos apoyados en las rodillas, con garras
		add(LP.loft([[0.0, 0.22, 0.22], [1.3, 0.2, 0.2, 0.0, -0.5]], 0.07, 0.02, 63), Transform3D(sb * Basis(Vector3.RIGHT, PI), base + b * Vector3(sx * 1.05, 2.0, -0.2) * s), M["stone_dark"], 1)
		add(LP.block(Vector3(0.6, 0.8, 1.2), 0.15, 0.8, 0.03, 64), Transform3D(sb, base + b * Vector3(sx * 0.6, 0.4, -0.7) * s), M["stone_dark"], 1)
	add(Kit.bbox(Vector3(0.5, 0.08, 0.05) * s, 0.0), Transform3D(b, base + b * Vector3(0, 2.45, -0.9) * s), M["glow_red"], 2)
	col_box(p + Vector3(0, 2.2 * s, 0), Vector3(2.6, 4.4, 2.6) * s, yaw)
	glow_light(p + Vector3(0, 4.0 * s, 0) - b.z * 1.5, Color(1.0, 0.1, 0.05), 6.0, 1.0)


## Estatua de samurái demoníaco (guardianes de la fortaleza): kabuto con cuernos dorados,
## máscara con ojos rojos, hombreras, faldón de placas y katana clavada delante.
func samurai_statue(p: Vector3, h := 8.0, yaw := 0.0, gold_eyes := false) -> void:
	var LP := LowPoly
	var s := h / 8.0
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var sb := b.scaled(Vector3.ONE * s)
	add(Kit.bbox(Vector3(4.0, 1.4, 4.0) * s, 0.1), Transform3D(b, p + Vector3(0, 0.7 * s, 0)), M["stone"], 0)
	add(Kit.bbox(Vector3(4.3, 0.3, 4.3) * s, 0.05), Transform3D(b, p + Vector3(0, 1.45 * s, 0)), M["stone_dark"], 1)
	var o := p + Vector3(0, 1.6 * s, 0)
	var at := func(v: Vector3) -> Vector3: return o + b * (v * s)
	for sx: float in [-1.0, 1.0]:
		add(LP.loft([[0.0, 0.32, 0.4], [2.2, 0.3, 0.32]], 0.1, 0.02, 71), Transform3D(sb, at.call(Vector3(sx * 0.55, 0, 0))), M["stone_dark"], 0)
		add(LP.block(Vector3(0.75, 0.5, 1.0), 0.12, 0.9, 0.0, 72), Transform3D(sb, at.call(Vector3(sx * 0.55, 0.25, -0.15))), M["stone_dark"], 1)
	add(LP.loft([[1.6, 1.15, 0.75], [2.6, 1.0, 0.65], [3.0, 0.8, 0.55]], 0.15, 0.02, 73), Transform3D(sb, at.call(Vector3.ZERO)), M["lacquer"], 0)
	add(LP.loft([[2.9, 0.75, 0.5], [3.9, 0.95, 0.62], [4.7, 0.85, 0.55], [5.1, 0.45, 0.35]], 0.15, 0.02, 74), Transform3D(sb, at.call(Vector3.ZERO)), M["stone_dark"], 0)
	add(Kit.bbox(Vector3(1.4, 0.12, 0.05) * s, 0.0), Transform3D(b, at.call(Vector3(0, 4.3, -0.62))), M["gold"], 1)
	for sx: float in [-1.0, 1.0]:
		var sh := Transform3D(sb * Basis(Vector3.FORWARD, -sx * 0.35), at.call(Vector3(sx * 1.1, 4.5, 0)))
		add(LP.block(Vector3(0.9, 1.1, 1.2), 0.12, 0.85, 0.0, 75), sh, M["lacquer"], 0)
		add(LP.loft([[0.0, 0.22, 0.24], [1.8, 0.24, 0.26]], 0.07, 0.02, 76), Transform3D(sb * Basis(Vector3.RIGHT, PI), at.call(Vector3(sx * 1.05, 4.6, -0.2))), M["stone_dark"], 1)
	# casco, máscara y cuernos
	add(LP.loft([[5.0, 0.42, 0.45], [5.5, 0.5, 0.52], [5.85, 0.38, 0.42], [6.0, 0.1, 0.12]], 0.12, 0.02, 77), Transform3D(sb, at.call(Vector3.ZERO)), M["lacquer_black"], 0)
	add(LP.loft([[0.0, 0.85, 0.7], [0.25, 0.75, 0.62]], 0.1, 0.0, 78), Transform3D(sb, at.call(Vector3(0, 5.15, 0.05))), M["lacquer_black"], 1)
	add(LP.block(Vector3(0.5, 0.45, 0.2), 0.08, 0.8, 0.0, 79), Transform3D(sb, at.call(Vector3(0, 5.35, -0.45))), M["stone_dark"], 1)
	var eye := Art.glow(Color(1.0, 0.7, 0.15) if gold_eyes else Color(1.0, 0.1, 0.04), 2.8)
	for sx: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(0.14, 0.05, 0.04) * s, 0.0), Transform3D(b, at.call(Vector3(sx * 0.12, 5.45, -0.56))), eye, 1)
		add(LP.spike(0.08, 1.3, 4, 0.35), Transform3D(sb * Basis(Vector3.FORWARD, -sx * 0.45), at.call(Vector3(sx * 0.2, 5.75, -0.4))), M["gold"], 1)
	# katana clavada ante él, con las manos sobre la empuñadura
	add(Kit.bbox(Vector3(0.08, 3.0, 0.22) * s, 0.0), Transform3D(b, at.call(Vector3(0, 1.4, -1.2))), M["glow_red"], 1)
	add(Kit.cyl(0.3, 0.3, 0.06, 8), Transform3D(b, at.call(Vector3(0, 2.95, -1.2)) ), M["gold"], 1)
	add(Kit.bbox(Vector3(0.12, 0.9, 0.12) * s, 0.02), Transform3D(b, at.call(Vector3(0, 3.4, -1.2))), M["lacquer_black"], 1)
	col_box(p + Vector3(0, 3.5 * s, 0), Vector3(3.6, 7.0, 3.6) * s, yaw)
	glow_light(at.call(Vector3(0, 3.0, -2.5)), Color(1.0, 0.15, 0.05), 9.0 * s, 1.2)


## Escalinata de piedra (bloques macizos), con colisión de rampa.
func stone_steps(base: Vector3, rise: float, w := 6.0, yaw := 0.0, mat_key := "stone") -> void:
	var steps := maxi(2, int(ceil(rise / 0.32)))
	var sh := rise / steps
	var run := 0.5
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var fwd := -b.z
	for i in steps:
		var p := base + fwd * (run * (i + 0.5)) + Vector3(0, sh * (i + 0.5) - sh * i * 0.5, 0)
		var hh := sh * (i + 1)
		p.y = base.y + hh * 0.5
		add(Kit.bbox(Vector3(w, hh, run), 0.03), Transform3D(b, p), M[mat_key], 0 if i % 3 == 0 else 1)
	for s: float in [-1.0, 1.0]:
		var c := base + fwd * (run * steps * 0.5) + b.x * s * (w * 0.5 + 0.35)
		var l := run * steps
		add(Kit.wedge(0.7, rise + 0.5, l), Transform3D(b, Vector3(c.x, base.y, c.z) + fwd * 0.0), M["stone_dark"], 1)
	# La rampa de colisión llega arriba 0,8 m antes del último peldaño y sigue plana: así
	# no queda un escalón donde empieza el suelo de arriba (bloqueaba al subir en diagonal).
	var top_flat := minf(0.8, run * steps * 0.3)
	var rl := run * steps - top_flat
	col_ramp(base + fwd * (rl * 0.5), w, rise, rl, yaw)
	col(Transform3D(b, base + fwd * (rl + top_flat * 0.5) + Vector3(0, rise - 0.2, 0)), Vector3(w, 0.4, top_flat))


## Escalera de madera (para torres y balcones).
func wood_steps(base: Vector3, rise: float, w := 2.4, yaw := 0.0) -> void:
	var steps := maxi(2, int(ceil(rise / 0.3)))
	var sh := rise / steps
	var run := 0.42
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var fwd := -b.z
	for i in steps:
		var p := base + fwd * (run * (i + 0.5)) + Vector3(0, sh * (i + 1) - 0.05, 0)
		add(Kit.bbox(Vector3(w, 0.1, run * 0.95), 0.01), Transform3D(b, p), M["wood_light"], 1)
	var l := run * steps
	var ang := atan2(rise, l)
	var slope := sqrt(l * l + rise * rise)
	for s: float in [-1.0, 1.0]:
		var c := base + fwd * (l * 0.5) + Vector3(0, rise * 0.5, 0) + b.x * s * (w * 0.5 + 0.08)
		add(Kit.bbox(Vector3(0.12, 0.35, slope), 0.0), Transform3D(b * Basis(Vector3.RIGHT, ang), c), M["wood"], 1)
		add(Kit.bbox(Vector3(0.08, 0.08, slope), 0.0), Transform3D(b * Basis(Vector3.RIGHT, ang), c + Vector3(0, 1.0, 0)), M["lacquer"], 2)
	col_ramp(base + fwd * (l * 0.5), w, rise, l, yaw)


## Suelo de piedra o tierra (losas) con colisión.
func ground(x0: float, x1: float, z0: float, z1: float, top: float, thick := 2.0, mat_key := "stone") -> void:
	floor_slab(x0, x1, z0, z1, top, thick, mat_key)


## Pared japonesa: zócalo de piedra, paño de yeso o madera, postes, viga superior y una
## pequeña cubierta de tejas. `wallrun` añade franjas ámbar y la marca como pared de carrera.
func jwall(a: Vector2, b: Vector2, y0: float, h: float, opts := {}) -> void:
	var d := b - a
	var l := d.length()
	var yaw := rad_to_deg(atan2(-d.x, -d.y))
	var mid := Vector3((a.x + b.x) * 0.5, y0, (a.y + b.y) * 0.5)
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var fwd := -basis.z
	var right := basis.x
	var t: float = opts.get("t", 0.8)
	var wallrun: bool = opts.get("wallrun", false)
	var body: String = opts.get("mat", "plaster")
	var n := maxi(1, ceili(l / 10.0))
	for i in n:
		var off := -l * 0.5 + l / n * (i + 0.5)
		add(Kit.bbox(Vector3(t, 1.2, l / n), 0.0), Transform3D(basis, mid + fwd * off + Vector3(0, 0.6, 0)), M["stone"], 0)
		add(Kit.bbox(Vector3(t * 0.85, h - 1.2, l / n), 0.0), Transform3D(basis, mid + fwd * off + Vector3(0, 1.2 + (h - 1.2) * 0.5, 0)), M[body], 0)
		# cubierta de tejas a dos aguas
		for s: float in [-1.0, 1.0]:
			add(Kit.bbox(Vector3(t * 0.9, 0.12, l / n + 0.05), 0.0), Transform3D(basis * Basis(Vector3.FORWARD, s * 0.45), mid + fwd * off + right * s * t * 0.42 + Vector3(0, h + 0.15, 0)), M["tile"], 1)
		add(Kit.bbox(Vector3(0.22, 0.22, l / n + 0.05), 0.02), Transform3D(basis, mid + fwd * off + Vector3(0, h + 0.4, 0)), M["tile"], 1)
		add(Kit.bbox(Vector3(t + 0.1, 0.22, l / n), 0.0), Transform3D(basis, mid + fwd * off + Vector3(0, h - 0.11, 0)), M["wood"], 1)
		if wallrun:
			for s: float in [-1.0, 1.0]:
				for y in [1.6, minf(h - 1.0, 4.0)]:
					add(Kit.bbox(Vector3(0.05, 0.12, l / n * 0.98), 0.0), Transform3D(basis, mid + fwd * off + right * s * (t * 0.43 + 0.03) + Vector3(0, y, 0)), M["glow_amber"], 1)
	var pitch: float = opts.get("pitch", 3.0)
	var count := int(floor(l / pitch))
	for k in range(count + 1):
		var off3 := -l * 0.5 + (l - count * pitch) * 0.5 + k * pitch
		add(Kit.bbox(Vector3(t + 0.14, h - 1.1, 0.28), 0.02), Transform3D(basis, mid + fwd * off3 + Vector3(0, 1.1 + (h - 1.1) * 0.5, 0)), M["wood"], 1)
	col(Transform3D(basis, mid + Vector3(0, h * 0.5, 0)), Vector3(t, h, l), wallrun)
	# Sin oclusor: estas paredes son finas y están dentro o delante de salas con papel; su
	# oclusor ocultaba en el móvil las paredes de papel de detrás (se veía el cielo).


## Pared de paneles de papel (shōji) entre dos puntos, con celosía y huecos de puerta.
## doors: distancias desde `a` de los centros de las puertas (ancho `door_w`).
func shoji_wall(a: Vector3, b: Vector3, h: float, doors: Array = [], door_w := 3.2, paper := "paper") -> void:
	var l := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	var dir := (b - a)
	dir.y = 0.0
	dir = dir.normalized()
	var basis := Kit.along(a, Vector3(b.x, a.y, b.z)).basis
	var segs: Array = []
	var cursor := 0.0
	var cuts := doors.duplicate()
	cuts.sort()
	for c in cuts:
		var s0 := float(c) - door_w * 0.5
		if s0 > cursor + 0.2:
			segs.append([cursor, s0])
		cursor = float(c) + door_w * 0.5
	if cursor < l - 0.2:
		segs.append([cursor, l])
	for sg: Array in segs:
		var s0: float = sg[0]
		var s1: float = sg[1]
		var sl := s1 - s0
		var c := a + dir * ((s0 + s1) * 0.5)
		add(Kit.bbox(Vector3(0.2, 1.0, sl), 0.0), Transform3D(basis, c + Vector3(0, 0.5, 0)), M["wood"], 0)
		add(Kit.bbox(Vector3(0.12, h - 1.6, sl), 0.0), Transform3D(basis, c + Vector3(0, 1.0 + (h - 1.6) * 0.5, 0)), M[paper], 0)
		add(Kit.bbox(Vector3(0.22, 0.6, sl), 0.0), Transform3D(basis, c + Vector3(0, h - 0.3, 0)), M["wood"], 1)
		# celosía: travesaños y montantes
		for y in [1.0 + (h - 1.6) * 0.33, 1.0 + (h - 1.6) * 0.66]:
			add(Kit.bbox(Vector3(0.32, 0.06, sl), 0.0), Transform3D(basis, c + Vector3(0, y, 0)), M["wood"], 2)
		var nm := int(sl / 0.9)
		for k in range(1, nm):
			add(Kit.bbox(Vector3(0.32, h - 1.6, 0.05), 0.0), Transform3D(basis, a + dir * (s0 + sl * k / nm) + Vector3(0, 1.0 + (h - 1.6) * 0.5, 0)), M["wood"], 2)
		col(Transform3D(basis, c + Vector3(0, h * 0.5, 0)), Vector3(0.3, h, sl))
	for c in cuts:
		var dc := a + dir * float(c)
		add(Kit.bbox(Vector3(0.3, 0.5, door_w + 0.4), 0.02), Transform3D(basis, dc + Vector3(0, h - 0.25, 0)), M["lacquer"], 1)


## Templo / sala: basamento de piedra con escalones, galería exterior (engawa), postes
## lacados, paredes de papel con puertas, interior con columnas y faroles, y tejado curvo.
## doors: {"n": [desplazamientos], "s": [...], "e": [...], "w": [...]} medidos desde el
## centro del lado. opts: podium, roof_h, roof_mat, inner_cols, second_roof.
func hall(x0: float, x1: float, z0: float, z1: float, y0: float, h: float, doors := {}, opts := {}) -> void:
	var ph: float = opts.get("podium", 1.0)
	var fy := y0 + ph
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var w := x1 - x0
	var d := z1 - z0
	var eng := 1.8
	if ph > 0.05:
		floor_slab(x0 - eng, x1 + eng, z0 - eng, z1 + eng, fy, ph, "stone")
		for s: float in [-1.0, 1.0]:
			box(Vector3(w + eng * 2 + 0.3, 0.3, 0.3), Kit.at(Vector3(cx, fy - 0.15, cz + s * (d * 0.5 + eng))), M["stone_dark"], 1)
			box(Vector3(0.3, 0.3, d + eng * 2 + 0.3), Kit.at(Vector3(cx + s * (w * 0.5 + eng), fy - 0.15, cz)), M["stone_dark"], 1)
	# tarima de madera interior y de la galería
	add(Kit.bbox(Vector3(w + eng * 2 - 0.2, 0.08, d + eng * 2 - 0.2), 0.0), Kit.at(Vector3(cx, fy + 0.04, cz)), M["floor_wood"], 0)
	# escalones delante de cada puerta
	var sides := {"n": [Vector3(0, 0, -1), Vector3(1, 0, 0), w], "s": [Vector3(0, 0, 1), Vector3(1, 0, 0), w],
		"e": [Vector3(1, 0, 0), Vector3(0, 0, 1), d], "w": [Vector3(-1, 0, 0), Vector3(0, 0, 1), d]}
	for side: String in sides:
		var nrm: Vector3 = sides[side][0]
		var tan: Vector3 = sides[side][1]
		var half_l: float = float(sides[side][2]) * 0.5
		var edge := Vector3(cx, fy, cz) + nrm * ((d if side in ["n", "s"] else w) * 0.5)
		var a := edge - tan * half_l
		var b := edge + tan * half_l
		var offs: Array = []
		for o in doors.get(side, []):
			offs.append(float(o) + half_l)
		shoji_wall(a, b, h, offs, 3.2, opts.get("paper", "paper"))
		if ph > 0.05:
			for o in doors.get(side, []):
				var sb := Vector3(cx, y0, cz) + nrm * ((d if side in ["n", "s"] else w) * 0.5 + eng) + tan * float(o)
				var yaw := rad_to_deg(atan2(nrm.x, nrm.z))
				# la rampa termina 0,3 m dentro del podio: sin escalón al llegar arriba
				var n_steps := maxi(2, int(ceil(ph / 0.32)))
				stone_steps(sb + nrm * (n_steps * 0.5 - 0.3), ph, 4.0, yaw)
	# postes perimetrales (interiores a la galería y en su borde)
	for ring: float in [0.0, eng - 0.2]:
		var px0 := x0 - ring
		var px1 := x1 + ring
		var pz0 := z0 - ring
		var pz1 := z1 + ring
		var nx := maxi(1, int(round((px1 - px0) / 3.5)))
		var nz := maxi(1, int(round((pz1 - pz0) / 3.5)))
		for i in nx + 1:
			var px := px0 + (px1 - px0) * i / nx
			for z: float in [pz0, pz1]:
				if not _in_door(doors, "n" if z == pz0 else "s", px - cx):
					_post(Vector3(px, fy, z), h, ring > 0.0)
		for j in range(1, nz):
			var pz := pz0 + (pz1 - pz0) * j / nz
			for x: float in [px0, px1]:
				if not _in_door(doors, "w" if x == px0 else "e", pz - cz):
					_post(Vector3(x, fy, pz), h, ring > 0.0)
	# viga perimetral bajo el alero
	for s: float in [-1.0, 1.0]:
		box(Vector3(w + eng * 2, 0.45, 0.35), Kit.at(Vector3(cx, fy + h + 0.1, cz + s * (d * 0.5 + eng - 0.2))), M["lacquer"], 1)
		box(Vector3(0.35, 0.45, d + eng * 2), Kit.at(Vector3(cx + s * (w * 0.5 + eng - 0.2), fy + h + 0.1, cz)), M["lacquer"], 1)
	# columnas interiores
	if opts.get("inner_cols", true) and w > 12.0 and d > 10.0:
		var ix := int(w / 7.0)
		var iz := int(d / 7.0)
		for i in range(1, ix):
			for j in range(1, iz):
				var p := Vector3(x0 + w * i / ix, fy, z0 + d * j / iz)
				add(Kit.cyl(0.38, 0.42, h, 10), Kit.at(p + Vector3(0, h * 0.5, 0)), M["lacquer"], 0)
				add(Kit.cyl(0.55, 0.55, 0.35, 8), Kit.at(p + Vector3(0, 0.17, 0)), M["stone"], 1)
				col_cyl(p + Vector3(0, h * 0.5, 0), 0.42, h)
		for i in range(1, ix):
			paper_lantern(Vector3(x0 + w * (i - 0.5) / ix, fy + h - 1.4, cz), Color(0.95, 0.2, 0.06), 1.1)
	# techo (colisión) y tejado curvo
	add(Kit.bbox(Vector3(w, 0.3, d), 0.0), Kit.at(Vector3(cx, fy + h + 0.15, cz)), M["wood"], 0)
	col_box(Vector3(cx, fy + h + 0.4, cz), Vector3(w + eng * 2, 0.8, d + eng * 2))
	var rh: float = opts.get("roof_h", minf(w, d) * 0.32)
	var rm: String = opts.get("roof_mat", "tile")
	add(curved_roof(w + eng * 2, d + eng * 2, rh, 1.6, minf(1.4, rh * 0.25)), Kit.at(Vector3(cx, fy + h + 0.5, cz)), M[rm], 0)
	_ridge(Vector3(cx, fy + h + 0.5 + rh, cz), maxf(w - d, w * 0.24) + 1.6, w >= d)
	if opts.get("second_roof", false):
		# tejado superior más pequeño (sala de dos alturas)
		var w2 := w * 0.62
		var d2 := d * 0.62
		var y2 := fy + h + 0.5 + rh * 0.55
		add(Kit.bbox(Vector3(w2, rh * 0.7, d2), 0.02), Kit.at(Vector3(cx, y2 + rh * 0.35, cz)), M["wood"], 1)
		add(Kit.bbox(Vector3(w2 + 0.3, rh * 0.35, d2 + 0.3), 0.0), Kit.at(Vector3(cx, y2 + rh * 0.38, cz)), M[opts.get("paper", "paper")], 1)
		var rh2 := minf(w2, d2) * 0.34
		add(curved_roof(w2, d2, rh2, 1.4, 1.0), Kit.at(Vector3(cx, y2 + rh * 0.7, cz)), M[rm], 0)
		_ridge(Vector3(cx, y2 + rh * 0.7 + rh2, cz), maxf(w2 - d2, w2 * 0.24) + 1.0, w2 >= d2)
	glow_light(Vector3(cx, fy + h * 0.6, cz), Color(1.0, 0.25, 0.08), maxf(w, d) * 0.6, 1.3)
	# Sin oclusor: las salas se recorren por dentro, y una caja oclusora en su interior
	# escondía las paredes y todo lo de fuera al entrar.


## ¿Cae este poste (a `off` del centro del lado) dentro del hueco de una puerta?
static func _in_door(doors: Dictionary, side: String, off: float) -> bool:
	for o in doors.get(side, []):
		if absf(off - float(o)) < 2.0:
			return true
	return false


func _post(p: Vector3, h: float, outer: bool) -> void:
	add(Kit.bbox(Vector3(0.36, h, 0.36), 0.03), Kit.at(p + Vector3(0, h * 0.5, 0)), M["lacquer"] if outer else M["wood"], 0 if outer else 1)
	if outer:
		add(Kit.bbox(Vector3(0.5, 0.25, 0.5), 0.02), Kit.at(p + Vector3(0, 0.12, 0)), M["stone_dark"], 2)
		col_box(p + Vector3(0, h * 0.5, 0), Vector3(0.36, h, 0.36))


## Cumbrera con remates de demonio (onigawara) en los extremos.
func _ridge(c: Vector3, length: float, along_x: bool) -> void:
	var yaw := 90.0 if along_x else 0.0
	add(Kit.bbox(Vector3(0.6, 0.55, length), 0.05), Kit.at(c + Vector3(0, 0.15, 0), yaw), M["tile"], 1)
	var dir := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	for s: float in [-1.0, 1.0]:
		var e := c + dir * s * length * 0.5 + Vector3(0, 0.4, 0)
		add(LowPoly.spike(0.32, 1.3, 4, 0.0), Transform3D(Basis.from_euler(Vector3(0, 0, -s * 0.6)) if along_x else Basis.from_euler(Vector3(s * 0.6, 0, 0)), e), M["lacquer_black"], 1)
		add(Kit.bbox(Vector3(0.2, 0.08, 0.05), 0.0), Kit.at(e + Vector3(0, 0.3, 0) + dir * s * 0.2, yaw), M["glow_red"], 2)


## Pagoda de varios pisos con tejados curvos superpuestos y aguja dorada (sōrin).
func pagoda(c: Vector3, floors := 5, base_w := 12.0, fh := 4.5, wallrun := false) -> void:
	var y := c.y
	add(Kit.bbox(Vector3(base_w + 3.0, 1.2, base_w + 3.0), 0.08), Kit.at(c + Vector3(0, 0.6, 0)), M["stone"], 0)
	y += 1.2
	var total := 0.0
	for i in floors:
		var w := base_w * (1.0 - 0.13 * i)
		var hh := fh * (1.0 if i == 0 else 0.78)
		add(Kit.bbox(Vector3(w, hh, w), 0.04), Kit.at(Vector3(c.x, y + hh * 0.5, c.z)), M["wood"], 0)
		for sx: float in [-1.0, 1.0]:
			add(Kit.bbox(Vector3(w * 0.7, hh * 0.55, 0.05), 0.0), Kit.at(Vector3(c.x, y + hh * 0.5, c.z + sx * (w * 0.5 + 0.03))), M["paper"], 1)
			add(Kit.bbox(Vector3(0.05, hh * 0.55, w * 0.7), 0.0), Kit.at(Vector3(c.x + sx * (w * 0.5 + 0.03), y + hh * 0.5, c.z)), M["paper"], 1)
			for sz: float in [-1.0, 1.0]:
				add(Kit.bbox(Vector3(0.45, hh, 0.45), 0.03), Kit.at(Vector3(c.x + sx * w * 0.5, y + hh * 0.5, c.z + sz * w * 0.5)), M["lacquer"], 1)
		y += hh
		add(Kit.bbox(Vector3(w + 0.8, 0.4, w + 0.8), 0.03), Kit.at(Vector3(c.x, y + 0.2, c.z)), M["lacquer"], 1)
		var rh := w * 0.22
		add(curved_roof(w + 0.8, w + 0.8, rh, 1.8 - i * 0.15, 1.1), Kit.at(Vector3(c.x, y + 0.4, c.z)), M["tile"], 0)
		if i == 0:
			paper_lantern(Vector3(c.x + w * 0.5 + 1.2, y - 0.8, c.z + w * 0.5 + 1.2), Color(0.95, 0.15, 0.05), 1.0)
			paper_lantern(Vector3(c.x - w * 0.5 - 1.2, y - 0.8, c.z - w * 0.5 - 1.2), Color(0.95, 0.15, 0.05), 1.0)
		y += rh * 0.55
		total = y
	# aguja
	add(Kit.cyl(0.25, 0.35, 7.0, 8), Kit.at(Vector3(c.x, y + 3.5, c.z)), M["gold"], 1)
	for k in 7:
		add(Kit.torus(0.55 - k * 0.04, 0.08, TAU, 10, 4), Kit.at(Vector3(c.x, y + 1.0 + k * 0.7, c.z)), M["gold"], 2)
	add(Kit.cyl(0.0, 0.25, 0.8, 6), Kit.at(Vector3(c.x, y + 7.4, c.z)), M["glow_red"], 2)
	col_box(Vector3(c.x, c.y + (total - c.y) * 0.5, c.z), Vector3(base_w, total - c.y, base_w), 0.0, wallrun)
	col_box(c + Vector3(0, 0.6, 0), Vector3(base_w + 3.0, 1.2, base_w + 3.0))
	if wallrun:
		for sx: float in [-1.0, 1.0]:
			add(Kit.bbox(Vector3(base_w * 0.9, 0.12, 0.05), 0.0), Kit.at(Vector3(c.x, c.y + 2.6, c.z + sx * (base_w * 0.5 + 0.06))), M["glow_amber"], 1)
			add(Kit.bbox(Vector3(0.05, 0.12, base_w * 0.9), 0.0), Kit.at(Vector3(c.x + sx * (base_w * 0.5 + 0.06), c.y + 2.6, c.z)), M["glow_amber"], 1)
	occluder(Vector3(c.x, c.y + (total - c.y) * 0.4, c.z), Vector3(base_w * 0.8, (total - c.y) * 0.7, base_w * 0.8))
	glow_light(Vector3(c.x, c.y + 6.0, c.z + base_w * 0.7), Color(1.0, 0.2, 0.06), 14.0, 1.2)


## Torre de vigilancia de madera (yagura): plataforma a `ph` m con barandilla baja,
## escalera, tejadillo curvo y un farol. Los enemigos que aparecen arriba pueden bajar.
func watchtower(c: Vector3, ph := 5.0, size := 5.0, stair_yaw := 0.0) -> void:
	var hs := size * 0.5
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var lp := c + Vector3(sx * (hs - 0.25), 0, sz * (hs - 0.25))
			add(Kit.bbox(Vector3(0.4, ph + 3.2, 0.4), 0.03), Kit.at(lp + Vector3(0, (ph + 3.2) * 0.5, 0)), M["wood"], 0)
			col_box(lp + Vector3(0, ph * 0.5, 0), Vector3(0.4, ph, 0.4))
	for s: float in [-1.0, 1.0]:
		add(Kit.cyl(0.08, 0.08, sqrt(size * size + ph * ph) * 0.95, 4), Kit.span(c + Vector3(-hs + 0.3, 0.3, s * (hs - 0.25)), c + Vector3(hs - 0.3, ph - 0.3, s * (hs - 0.25))), M["wood"], 1)
	add(Kit.bbox(Vector3(size + 0.4, 0.35, size + 0.4), 0.03), Kit.at(c + Vector3(0, ph - 0.17, 0)), M["floor_wood"], 0)
	col_box(c + Vector3(0, ph - 0.2, 0), Vector3(size + 0.4, 0.4, size + 0.4))
	# barandilla baja (a la altura de la cadera: deja disparar)
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(size + 0.4, 0.12, 0.12), 0.0), Kit.at(c + Vector3(0, ph + 0.9, s * (hs + 0.15))), M["lacquer"], 1)
		add(Kit.bbox(Vector3(0.12, 0.12, size + 0.4), 0.0), Kit.at(c + Vector3(s * (hs + 0.15), ph + 0.9, 0)), M["lacquer"], 1)
	add(curved_roof(size + 0.6, size + 0.6, size * 0.35, 1.0, 0.6, 0.25), Kit.at(c + Vector3(0, ph + 3.2, 0)), M["tile"], 1)
	paper_lantern(c + Vector3(0, ph + 2.4, 0), Color(1.0, 0.15, 0.05), 0.9)
	var b := Basis.from_euler(Vector3(0, deg_to_rad(stair_yaw), 0))
	var l := maxi(2, int(ceil((ph - 0.05) / 0.3))) * 0.42  # igual que wood_steps
	wood_steps(c - (-b.z) * (hs + l) + b.x * 0.0, ph - 0.05, 2.2, stair_yaw)


## Puente de madera sobre el vacío, con barandillas lacadas que impiden caerse.
func wood_bridge(a: Vector3, b: Vector3, w := 4.0, rails := true, arch := 0.0) -> void:
	var l := a.distance_to(b)
	var tr := Kit.along(a, b)
	var basis := tr.basis
	var right := basis.x
	var fwd := (b - a).normalized()
	var n := int(l / 1.1)
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) + Vector3(0, arch * sin(t * PI), 0)
		add(Kit.bbox(Vector3(w, 0.18, 0.95), 0.02), Transform3D(basis, p - Vector3(0, 0.09, 0)), M["floor_wood"], 0 if i % 2 == 0 else 1)
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(0.3, 0.5, l), 0.02), Transform3D(basis, (a + b) * 0.5 + right * s * (w * 0.5 - 0.15) - Vector3(0, 0.42, 0)), M["wood"], 0)
	col(Transform3D(basis, (a + b) * 0.5 - Vector3(0, 0.15, 0)), Vector3(w, 0.3, l))
	if rails:
		var np := maxi(2, int(l / 3.0))
		for s: float in [-1.0, 1.0]:
			for k in np + 1:
				var p := a + fwd * (l * k / np) + right * s * (w * 0.5 + 0.1)
				add(Kit.bbox(Vector3(0.2, 1.1, 0.2), 0.02), Kit.at(p + Vector3(0, 0.55, 0)), M["lacquer"], 1)
				add(Kit.cyl(0.0, 0.14, 0.25, 6), Kit.at(p + Vector3(0, 1.22, 0)), M["gold"], 2)
			add(Kit.bbox(Vector3(0.14, 0.12, l), 0.0), Transform3D(basis, (a + b) * 0.5 + right * s * (w * 0.5 + 0.1) + Vector3(0, 1.0, 0)), M["lacquer"], 1)
			col(Transform3D(basis, (a + b) * 0.5 + right * s * (w * 0.5 + 0.1) + Vector3(0, 0.6, 0)), Vector3(0.2, 1.2, l))
	# vigas de apoyo en diagonal bajo el tablero
	for s: float in [-1.0, 1.0]:
		add(Kit.cyl(0.12, 0.12, l * 0.55, 6), Kit.span(a + right * s * w * 0.4 - Vector3(0, 0.5, 0), a + fwd * l * 0.35 + right * s * w * 0.4 - Vector3(0, 5.0, 0)), M["wood"], 1)
		add(Kit.cyl(0.12, 0.12, l * 0.55, 6), Kit.span(b + right * s * w * 0.4 - Vector3(0, 0.5, 0), b - fwd * l * 0.35 + right * s * w * 0.4 - Vector3(0, 5.0, 0)), M["wood"], 1)


## Puente colgante estrecho de cuerdas y tablas (rutas alternativas): sin barandilla sólida.
func rope_bridge(a: Vector3, b: Vector3, w := 2.2) -> void:
	var l := a.distance_to(b)
	var basis := Kit.along(a, b).basis
	var right := basis.x
	var n := int(l / 0.9)
	for i in n:
		var t := (i + 0.5) / n
		add(Kit.bbox(Vector3(w, 0.12, 0.7), 0.01), Transform3D(basis * Basis(Vector3.UP, (fmod(i * 7.3, 1.0) - 0.5) * 0.08), a.lerp(b, t) - Vector3(0, 0.06, 0)), M["wood_light"], 1)
	col(Transform3D(basis, (a + b) * 0.5 - Vector3(0, 0.1, 0)), Vector3(w, 0.2, l))
	for s: float in [-1.0, 1.0]:
		for e: Vector3 in [a, b]:
			add(Kit.bbox(Vector3(0.25, 1.6, 0.25), 0.02), Kit.at(e + right * s * (w * 0.5 + 0.2) + Vector3(0, 0.8, 0)), M["wood"], 1)
		cable(a + right * s * (w * 0.5 + 0.2) + Vector3(0, 1.3, 0), b + right * s * (w * 0.5 + 0.2) + Vector3(0, 1.3, 0), 0.6, "wood")


## Pared de roca (acantilado) a lo largo de a→b, con colisión.
func cliff(a: Vector2, b: Vector2, y0: float, h: float, seed := 0, depth := 6.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed
	var l := a.distance_to(b)
	var n := maxi(2, int(l / 6.0))
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		var s := rng.randf_range(4.0, 6.5)
		var sy := h / (s * 1.2)
		var xf := Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3(1.2, sy, 1.0)), Vector3(p.x, y0 + h * 0.45, p.y))
		add(Kit.rock(s, i % 8), xf, M["rock"], 0)
	var d := b - a
	var yaw := rad_to_deg(atan2(-d.x, -d.y))
	col_box(Vector3((a.x + b.x) * 0.5, y0 + h * 0.5, (a.y + b.y) * 0.5), Vector3(depth, h, l), yaw)
	occluder(Vector3((a.x + b.x) * 0.5, y0 + h * 0.5, (a.y + b.y) * 0.5), Vector3(depth * 0.6, h * 0.85, l * 0.9), yaw)


## Montañas de fondo (solo decorado, muy lejos).
func mountains(center: Vector3, radius: float, count := 14, seed := 0, base_y := -30.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1300 + seed
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.15, 0.15)
		var r := radius * rng.randf_range(0.9, 1.15)
		var s := rng.randf_range(28.0, 45.0)
		var p := center + Vector3(cos(a) * r, base_y + s * 0.6, sin(a) * r)
		add(Kit.rock(s, i % 8), Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3(1.0, rng.randf_range(1.4, 2.4), 1.0)), p), M["stone_dark"], 0)


## Abismo: río de fuego muy abajo (solo decorado: antes de llegar ahí se cae al vacío).
func abyss(x0: float, x1: float, z0: float, z1: float, y := -55.0) -> void:
	var c := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	add(Kit.bbox(Vector3(x1 - x0, 1.0, z1 - z0), 0.0), Kit.at(c), M["lava"], 0)
	glow_light(c + Vector3(0, 20, 0), Color(1.0, 0.25, 0.05), (x1 - x0) * 0.6, 0.8)


## Jardín seco destruido: grava, rocas, líneas de rastrillo rotas y faroles caídos.
func rock_garden(x0: float, x1: float, z0: float, z1: float, y: float, seed := 0) -> void:
	add(Kit.bbox(Vector3(x1 - x0, 0.1, z1 - z0), 0.0), Kit.at(Vector3((x0 + x1) * 0.5, y + 0.05, (z0 + z1) * 0.5)), M["gravel"], 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + seed
	var lines := int((z1 - z0) / 0.8)
	for i in lines:
		if rng.randf() < 0.25:
			continue
		var z := z0 + (i + 0.5) * (z1 - z0) / lines
		var xa := x0 + rng.randf_range(0.0, 3.0)
		var xb := x1 - rng.randf_range(0.0, 3.0)
		add(Kit.bbox(Vector3(xb - xa, 0.04, 0.08), 0.0), Kit.at(Vector3((xa + xb) * 0.5, y + 0.12, z)), M["stone_dark"], 2)
	for k in 5:
		var p := Vector3(rng.randf_range(x0 + 2, x1 - 2), y, rng.randf_range(z0 + 2, z1 - 2))
		var s := rng.randf_range(0.8, 1.8)
		add(Kit.rock(s, k % 8), Kit.at(p + Vector3(0, s * 0.35, 0), rng.randf_range(0, 360)), M["stone_dark"], 1)
		col_cyl(p + Vector3(0, s * 0.4, 0), s * 0.8, s * 0.8)


## Puerta de fortaleza japonesa: dos pilares enormes, vigas, tejado curvo y dos hojas de
## madera con refuerzos de hierro que se abren (gate_part) al terminar el combate.
## `opened`: las hojas ya están abiertas y no forman parte de la puerta final del nivel.
func fortress_gate(c: Vector3, width := 14.0, height := 11.0, yaw := 0.0, opened := false) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var right := basis.x
	for s: float in [-1.0, 1.0]:
		var pc := c + right * s * (width * 0.5 + 1.0)
		add(Kit.bbox(Vector3(2.0, height + 2.5, 2.0), 0.06), Transform3D(basis, pc + Vector3(0, (height + 2.5) * 0.5, 0)), M["lacquer_black"], 0)
		add(Kit.bbox(Vector3(2.6, 1.4, 2.6), 0.06), Transform3D(basis, pc + Vector3(0, 0.7, 0)), M["stone"], 1)
		col(Transform3D(basis, pc + Vector3(0, (height + 2.5) * 0.5, 0)), Vector3(2.0, height + 2.5, 2.0))
		for k in 3:
			add(Kit.bbox(Vector3(2.1, 0.2, 2.1), 0.0), Transform3D(basis, pc + Vector3(0, 3.0 + k * 3.5, 0)), M["gold"], 2)
	var top := c + Vector3(0, height + 2.6, 0)
	add(Kit.bbox(Vector3(width + 6.0, 1.0, 2.6), 0.05), Transform3D(basis, top), M["lacquer"], 0)
	add(Kit.bbox(Vector3(width + 4.0, 0.6, 2.2), 0.05), Transform3D(basis, c + Vector3(0, height + 1.0, 0)), M["lacquer_black"], 1)
	add(Kit.bbox(Vector3(3.0, 1.8, 0.2), 0.02), Transform3D(basis, c + Vector3(0, height + 1.9, 0) + basis.z * 1.2), M["lacquer_black"], 1)
	add(Kit.cyl(0.6, 0.6, 0.1, 12), Transform3D(basis * Basis(Vector3.RIGHT, PI / 2), c + Vector3(0, height + 1.9, 0) + basis.z * 1.32), M["glow_red"], 1)
	add(curved_roof(width + 6.0, 4.0, 3.2, 1.8, 1.2), Transform3D(basis, top + Vector3(0, 0.5, 0)), M["tile"], 0)
	_ridge(top + Vector3(0, 3.7, 0), width + 2.0, absf(yaw) < 1.0 or absf(absf(yaw) - 180.0) < 1.0)
	for s: float in [-1.0, 1.0]:
		paper_lantern(c + right * s * (width * 0.5 - 0.5) + Vector3(0, height - 0.6, 0) + basis.z * 1.4, Color(1.0, 0.15, 0.05), 1.3)
		paper_lantern(c + right * s * (width * 0.5 - 0.5) + Vector3(0, height - 0.6, 0) - basis.z * 1.4, Color(1.0, 0.15, 0.05), 1.3)
	var wood: Material = M["wood"]
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.transform = Transform3D(basis, c + right * s * (width * 0.25))
		add_child(leaf)
		var parts := [[Vector3(width * 0.5, height, 0.7), Vector3(0, height * 0.5, 0), wood]]
		for k in 4:
			parts.append([Vector3(width * 0.5 - 0.2, 0.3, 0.8), Vector3(0, 1.2 + k * (height - 2.0) / 3.0, 0), M["lacquer_black"]])
		parts.append([Vector3(0.25, height, 0.8), Vector3(-s * width * 0.25 + s * 0.12, height * 0.5, 0), M["lacquer_black"]])
		for q in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = Kit.bbox(q[0], 0.03)
			mi.material_override = q[2]
			mi.position = q[1]
			leaf.add_child(mi)
		for k in 8:
			var mi := MeshInstance3D.new()
			mi.mesh = Kit.cyl(0.12, 0.12, 0.12, 6)
			mi.material_override = M["gold"]
			mi.rotation.x = PI / 2
			mi.position = Vector3(((k % 4) - 1.5) * width * 0.1, 2.5 + (k / 4) * (height - 5.0), 0.42)
			leaf.add_child(mi)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(width * 0.5, height, 0.7)
		cs.shape = bs
		cs.position = Vector3(0, height * 0.5, 0)
		body.add_child(cs)
		leaf.add_child(body)
		if opened:
			leaf.position += right * s * (width * 0.5 - 0.3)
		else:
			gate_part(leaf, right * s * (width * 0.5 - 0.3))
	glow_light(c + basis.z * 4.0 + Vector3(0, height * 0.6, 0), Color(1.0, 0.18, 0.06), 16.0, 1.6)
	glow_light(c - basis.z * 4.0 + Vector3(0, height * 0.6, 0), Color(1.0, 0.18, 0.06), 16.0, 1.6)


## Muralla de castillo: base de piedra en talud (ishigaki), camino de ronda arriba con
## parapeto de yeso y tejadillo, y saeteras. Escaleras con `stairs_at` (distancias desde a).
func castle_wall(a: Vector2, b: Vector2, y0: float, h := 6.0, top_w := 4.0, stairs_at: Array = [], inner_side := 1.0, wallrun := false) -> void:
	var d := b - a
	var l := d.length()
	var yaw := rad_to_deg(atan2(-d.x, -d.y))
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var fwd := -basis.z
	var right := basis.x
	var mid := Vector3((a.x + b.x) * 0.5, y0, (a.y + b.y) * 0.5)
	var n := maxi(1, ceili(l / 12.0))
	for i in n:
		var off := -l * 0.5 + l / n * (i + 0.5)
		var p := mid + fwd * off
		add(LowPoly.block(Vector3(top_w + 1.6, h, l / n), 0.1, 0.8, 0.0, 80 + i), Transform3D(basis, p + Vector3(0, h * 0.5, 0)), M["ishigaki"], 0)
		add(Kit.bbox(Vector3(top_w, 0.2, l / n), 0.0), Transform3D(basis, p + Vector3(0, h + 0.1, 0)), M["stone"], 1)
		var par := p - right * inner_side * (top_w * 0.5 - 0.25)
		add(Kit.bbox(Vector3(0.5, 1.6, l / n), 0.0), Transform3D(basis, par + Vector3(0, h + 0.8, 0)), M["plaster"], 1)
		add(Kit.bbox(Vector3(0.9, 0.14, l / n + 0.05), 0.0), Transform3D(basis, par + Vector3(0, h + 1.7, 0)), M["tile"], 1)
		for k in int(l / n / 3.0):
			add(Kit.bbox(Vector3(0.55, 0.35, 0.3), 0.0), Transform3D(basis, par + fwd * (-l / n * 0.5 + 1.5 + k * 3.0) + Vector3(0, h + 1.0, 0)), M["lacquer_black"], 2)
	col(Transform3D(basis, mid + Vector3(0, h * 0.5, 0)), Vector3(top_w, h, l), wallrun)
	col(Transform3D(basis, mid - right * inner_side * (top_w * 0.5 - 0.25) + Vector3(0, h + 0.8, 0)), Vector3(0.5, 1.6, l))
	if wallrun:
		for y in [1.6, minf(h - 1.0, 4.2)]:
			add(Kit.bbox(Vector3(0.05, 0.12, l * 0.98), 0.0), Transform3D(basis, mid + right * inner_side * (top_w * 0.5 + 0.05) + Vector3(0, y, 0)), M["glow_amber"], 1)
	for sa in stairs_at:
		var at2 := Vector3(a.x, y0, a.y) + Vector3(fwd.x, 0, fwd.z) * float(sa)
		# escalera pegada a la cara interior, subiendo en el sentido a→b
		var run := ceilf(h / 0.32) * 0.5
		stone_steps(at2 + right * inner_side * (top_w * 0.5 + 1.6) - fwd * run * 0.0, h, 3.0, yaw)
		# rellano arriba, pegado al camino de ronda (se sube de la escalera a la muralla)
		var land := at2 + right * inner_side * (top_w * 0.5 + 1.6) + fwd * (run + 1.5)
		add(LowPoly.block(Vector3(3.0, h, 3.0), 0.06, 1.0, 0.0, 90), Transform3D(basis, land + Vector3(0, h * 0.5, 0)), M["ishigaki"], 1)
		col(Transform3D(basis, land + Vector3(0, h * 0.5, 0)), Vector3(3.0, h, 3.0))
		add(Kit.bbox(Vector3(3.0, h, 0.3), 0.0), Transform3D(basis, at2 + right * inner_side * (top_w * 0.5 + 1.6) + fwd * run * 0.5 + right * inner_side * 1.65 + Vector3(0, h * 0.5, 0)), M["stone_dark"], 2)
	if l >= 8.0 and h >= 5.0:
		occluder(mid + Vector3(0, h * 0.5, 0), Vector3(top_w * 0.8, h * 0.9, l * 0.95), yaw)


## Pasarela elevada de madera con tejadillo (pasillo cubierto) entre dos puntos.
func covered_walkway(a: Vector3, b: Vector3, w := 6.0, h := 4.5, walls := false) -> void:
	var l := a.distance_to(b)
	var basis := Kit.along(a, b).basis
	var right := basis.x
	var fwd := (b - a).normalized()
	var c := (a + b) * 0.5
	add(Kit.bbox(Vector3(w, 0.3, l), 0.02), Transform3D(basis, c - Vector3(0, 0.15, 0)), M["floor_wood"], 0)
	col(Transform3D(basis, c - Vector3(0, 0.15, 0)), Vector3(w, 0.3, l))
	var np := maxi(2, int(l / 3.5))
	for s: float in [-1.0, 1.0]:
		for k in np + 1:
			var p := a + fwd * (l * k / np) + right * s * (w * 0.5 - 0.2)
			add(Kit.bbox(Vector3(0.32, h, 0.32), 0.02), Kit.at(p + Vector3(0, h * 0.5, 0)), M["lacquer"], 1 if k % 2 else 0)
			if not walls:
				col_box(p + Vector3(0, h * 0.5, 0), Vector3(0.32, h, 0.32))
		add(Kit.bbox(Vector3(0.3, 0.35, l), 0.0), Transform3D(basis, c + right * s * (w * 0.5 - 0.2) + Vector3(0, h, 0)), M["lacquer"], 1)
		if walls:
			shoji_wall(a + right * s * (w * 0.5 - 0.2), b + right * s * (w * 0.5 - 0.2), h, [], 3.2, "paper_red")
	add(Kit.bbox(Vector3(w - 0.4, 0.2, l), 0.0), Transform3D(basis, c + Vector3(0, h + 0.25, 0)), M["wood"], 1)
	var rh := w * 0.25
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(w * 0.62, 0.22, l + 1.0), 0.0), Transform3D(basis * Basis(Vector3.FORWARD, -s * 0.5), c + right * s * w * 0.26 + Vector3(0, h + 0.3 + rh * 0.5, 0)), M["tile"], 0)
	add(Kit.bbox(Vector3(0.45, 0.4, l + 1.0), 0.03), Transform3D(basis, c + Vector3(0, h + 0.35 + rh, 0)), M["tile"], 1)
	var nl := maxi(1, int(l / 8.0))
	for k in nl:
		paper_lantern(a + fwd * (l * (k + 0.5) / nl) + Vector3(0, h - 0.8, 0), Color(0.95, 0.18, 0.05), 0.85)
