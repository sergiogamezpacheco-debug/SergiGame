class_name LevelCity
extends LevelRegion
## Piezas de ciudad japonesa (Japón 2): casas con tejado a dos aguas TRANSITABLE, casas en
## ruinas, terrazas de tejado, pagodas y torres de castillo rotas, puente de piedra en arco,
## vegetación que invade las calles, grietas infernales y ciudad de fondo.
## Usa la textura compartida "japon" (RegionMats) en todos los materiales, también en las
## piezas heredadas de LevelJapan.
##
## Colisiones: los tejados tienen la misma forma que se ve (se puede correr por ellos) y las
## paredes con franja ámbar sirven para correr, como en el resto de niveles.

func city_palette() -> void:
	japan_palette()
	region = "japon"
	range_medium = 150.0
	range_small = 70.0
	var J := "japon"
	M["plaster"] = RegionMats.make(J, 0, 3.6, {"blend": 1.0, "tint": Color(0.95, 0.9, 0.86)})
	M["wood"] = RegionMats.make(J, 1, 1.7, {"tint": Color(0.62, 0.58, 0.58)})
	M["wood_light"] = RegionMats.make(J, 1, 1.9, {"tint": Color(1.6, 1.55, 1.45)})
	M["floor_wood"] = RegionMats.make(J, 1, 2.2, {"tint": Color(1.1, 1.05, 1.0), "rough": 0.75})
	M["lacquer"] = RegionMats.make(J, 1, 2.4, {"tint": Color(2.3, 0.42, 0.7), "rough": 0.5, "relief": 0.5})
	M["lacquer_black"] = RegionMats.make(J, 1, 2.4, {"tint": Color(0.3, 0.4, 0.75), "rough": 0.45, "relief": 0.5})
	M["cloth_red"] = RegionMats.make(J, 0, 2.6, {"tint": Color(0.75, 0.035, 0.04), "relief": 0.4})
	M["cloth_black"] = RegionMats.make(J, 0, 2.6, {"tint": Color(0.075, 0.07, 0.1), "relief": 0.4})
	M["gold"] = RegionMats.make(J, 0, 2.0, {"tint": Color(1.3, 0.75, 0.25), "rough": 0.35, "metal": 0.5})
	M["tile"] = RegionMats.make(J, 2, 2.0, {"slope": 1.0, "rough": 0.6, "tint": Color(1.3, 1.25, 1.2)})
	M["tile_burnt"] = RegionMats.make(J, 2, 2.0, {"slope": 1.0, "tint": Color(0.7, 0.52, 0.48), "glow": 1.1})
	M["street"] = RegionMats.make(J, 3, 4.2, {"blend": 1.0})
	M["street_hot"] = RegionMats.make(J, 3, 4.2, {"tint": Color(0.5, 0.42, 0.42), "glow": 2.4})
	M["stone"] = RegionMats.make(J, 0, 2.8, {"blend": 1.0, "tint": Color(0.5, 0.54, 0.62)})
	M["stone_dark"] = RegionMats.make(J, 0, 2.2, {"blend": 1.0, "tint": Color(0.27, 0.27, 0.32)})
	M["ishigaki"] = RegionMats.make(J, 4, 4.0, {"blend": 1.0, "tint": Color(1.25, 1.2, 1.15)})
	M["ishigaki_hot"] = RegionMats.make(J, 4, 4.0, {"tint": Color(0.7, 0.6, 0.6), "glow": 2.2})
	M["rock"] = RegionMats.make(J, 4, 6.5, {"blend": 1.0, "tint": Color(0.8, 0.74, 0.72)})
	M["burnt"] = RegionMats.make(J, 5, 2.0, {"tint": Color(1.25, 1.15, 1.1)})
	M["burnt_hot"] = RegionMats.make(J, 5, 2.0, {"tint": Color(1.2, 1.05, 1.0), "glow": 2.6})
	M["obsidian"] = RegionMats.make(J, 5, 2.6, {"tint": Color(1.0, 0.5, 0.6), "glow": 4.0, "rough": 0.3})
	M["dead_wood"] = RegionMats.make(J, 5, 1.6, {"tint": Color(2.2, 1.8, 1.6)})
	M["rubber"] = M["burnt"]
	M["earth"] = RegionMats.make(J, 6, 4.0, {"blend": 1.0, "tint": Color(0.9, 0.85, 0.85)})
	M["gravel"] = RegionMats.make(J, 3, 1.4, {"tint": Color(1.3, 1.25, 1.2)})
	M["green"] = RegionMats.make(J, 6, 3.0, {"tint": Color(0.85, 0.95, 0.8)})
	M["green_dark"] = RegionMats.make(J, 6, 2.2, {"tint": Color(0.42, 0.55, 0.45)})
	M["leaves"] = RegionMats.make(J, 6, 2.0, {"tint": Color(2.6, 0.32, 0.55)})
	M["paper"] = RegionMats.make(J, 7, 2.4, {"lum": 0.5, "relief": 0.6, "tint": Color(1.0, 0.72, 0.5)})
	M["paper_red"] = RegionMats.make(J, 7, 2.4, {"lum": 0.7, "relief": 0.6, "tint": Color(1.0, 0.22, 0.12)})
	M["paper_dead"] = RegionMats.make(J, 7, 2.4, {"relief": 0.6, "tint": Color(0.42, 0.42, 0.5)})


# ============================================================ colisiones con forma

## Colisión de un curved_roof (mismos parámetros): dos troncos de pirámide que siguen la curva.
func roof_col(at: Vector3, w: float, d: float, h: float, over := 1.5) -> void:
	var W := w * 0.5 + over
	var D := d * 0.5 + over
	var R := maxf(W - D, W * 0.12)
	var Rz := maxf(D - W, 0.0)
	var ring := func(v: float) -> Array:
		return [lerpf(W, R, v), lerpf(D, Rz, v), h * pow(v, 1.6)]
	for seg in [[0.0, 0.5], [0.5, 1.0]]:
		var a: Array = ring.call(seg[0])
		var b: Array = ring.call(seg[1])
		var pts := PackedVector3Array()
		for r: Array in [[a[0], a[1], a[2] - 0.3], a, b]:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					pts.append(Vector3(sx * float(r[0]), float(r[2]), sz * float(r[1])))
		col_hull(Transform3D(Basis(), at), pts)


# ============================================================ casas

## Tejado a dos aguas transitable. `at`: centro a la altura del alero; cumbrera según x local.
func gable_roof(at: Vector3, w: float, d: float, rise: float, yaw := 0.0, over := 1.0, mat_key := "tile") -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var hd := d * 0.5 + over
	var len := w + over * 1.6
	var prof := PackedVector2Array([Vector2(-hd, 0.12), Vector2(-hd + 1.0, 0.32), Vector2(0, rise), Vector2(hd - 1.0, 0.32), Vector2(hd, 0.12),
		Vector2(hd, -0.14), Vector2(hd - 1.0, 0.04), Vector2(0, rise - 0.4), Vector2(-hd + 1.0, 0.04), Vector2(-hd, -0.14)])
	var turn := Basis(Vector3.UP, PI * 0.5)
	var xf := Transform3D(b * turn, at)
	add(Kit.extrude(prof, len, "gable%.2f_%.2f" % [hd, rise]), xf, M[mat_key], 0)
	# hastial (triángulo bajo el tejado)
	var tri := PackedVector2Array([Vector2(-d * 0.5, -0.05), Vector2(0, rise - 0.3), Vector2(d * 0.5, -0.05)])
	add(Kit.extrude(tri, w - 0.1, "hast%.2f_%.2f" % [d, rise]), xf, M["burnt" if mat_key == "tile_burnt" else "plaster"], 0)
	# cumbrera con remates y tablas del hastial
	add(Kit.bbox(Vector3(len + 0.2, 0.4, 0.5), 0.06), Transform3D(b, at + Vector3(0, rise + 0.02, 0)), M["tile"], 0)
	for s: float in [-1.0, 1.0]:
		add(LowPoly.spike(0.3, 0.9, 4), Transform3D(b * Basis(Vector3.FORWARD, s * 0.5), at + b.x * s * len * 0.5 + Vector3(0, rise + 0.1, 0)), M["lacquer_black"], 1)
		var ang := atan2(rise - 0.32, hd - 1.0)
		for t: float in [-1.0, 1.0]:
			var l := Vector2(rise - 0.32, hd - 1.0).length()
			add(Kit.bbox(Vector3(0.12, 0.34, l), 0.0), Transform3D(b * Basis(Vector3.RIGHT, t * ang), at + b * Vector3(s * (len * 0.5 - 0.1), (rise + 0.32) * 0.5 - 0.32, t * (hd - 1.0) * 0.5)), M["wood"], 1)
	# colisión: cuerpo a dos aguas + los dos aleros más tendidos
	var x := len * 0.5
	var e := hd - 1.0
	var pts := PackedVector3Array()
	for sx: float in [-x, x]:
		pts.append_array([Vector3(sx, 0.0, -e), Vector3(sx, 0.0, e), Vector3(sx, 0.32, -e), Vector3(sx, 0.32, e), Vector3(sx, rise, 0)])
	col_hull(Transform3D(b, at), pts)
	for t: float in [-1.0, 1.0]:
		var p2 := PackedVector3Array()
		for sx: float in [-x, x]:
			p2.append_array([Vector3(sx, 0.02, t * e), Vector3(sx, 0.32, t * e), Vector3(sx, 0.12, t * hd), Vector3(sx, -0.12, t * hd)])
		col_hull(Transform3D(b, at), p2)


## Casa japonesa (machiya). w = largo de la cumbrera (x local), d = fondo; la fachada mira a
## +z local. Alero a 4,0 m (1 planta) o 7,0 m (2 plantas); cumbrera 2,2 m más arriba.
## opts: burnt, run (["left","right","back"]: caras para correr), dark (sin luz), lantern.
func machiya(c: Vector3, w: float, d: float, floors := 1, yaw := 0.0, opts := {}) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var burnt: bool = opts.get("burnt", false)
	var eave := 4.0 if floors == 1 else 7.0
	var at := func(v: Vector3) -> Transform3D: return Transform3D(b, c + b * v)
	var post: Material = M["burnt"] if burnt else M["wood"]
	var paper: Material = M["paper_dead"] if (burnt or opts.get("dark", false)) else M["paper"]
	add(Kit.bbox(Vector3(w + 0.4, 0.5, d + 0.4), 0.05), at.call(Vector3(0, 0.25, 0)), M["ishigaki"], 0)
	add(Kit.bbox(Vector3(w, 3.2, d), 0.0), at.call(Vector3(0, 2.1, 0)), M["burnt_hot"] if burnt else M["wood"], 0)
	add(Kit.bbox(Vector3(w, eave - 3.6, d), 0.0), at.call(Vector3(0, 3.7 + (eave - 3.6) * 0.5, 0)), M["burnt"] if burnt else M["plaster"], 0)
	# estructura vista: postes en fachada y trasera, y vigas
	var n := maxi(2, int(round(w / 3.0)))
	for s: float in [-1.0, 1.0]:
		for i in n + 1:
			var x := -w * 0.5 + w * i / n
			add(Kit.bbox(Vector3(0.28, eave - 0.5, 0.28), 0.0), at.call(Vector3(x, 0.5 + (eave - 0.5) * 0.5, s * d * 0.5)), post, 0 if i == 0 or i == n else 1)
		add(Kit.bbox(Vector3(w + 0.3, 0.3, 0.34), 0.0), at.call(Vector3(0, 3.65, s * d * 0.5)), post, 1)
	# fachada: puerta corredera en el centro y ventanas de papel
	var bay := w / n
	for i in n:
		var x := -w * 0.5 + bay * (i + 0.5)
		if i == n / 2:
			add(Kit.bbox(Vector3(bay * 0.72, 2.5, 0.1), 0.0), at.call(Vector3(x, 1.75, d * 0.5 + 0.02)), M["wood_light"] if not burnt else M["burnt"], 1)
			add(Kit.bbox(Vector3(bay * 0.8, 0.75, 0.05), 0.0), at.call(Vector3(x, 2.75, d * 0.5 + 0.16)), M["cloth_red"], 1)
		else:
			add(Kit.bbox(Vector3(bay * 0.74, 1.6, 0.12), 0.0), at.call(Vector3(x, 2.1, d * 0.5 + 0.02)), paper, 1)
	add(Kit.bbox(Vector3(w * 0.3, 1.2, 0.12), 0.0), at.call(Vector3(0, 2.2, -d * 0.5 - 0.02)), paper, 1)
	if floors > 1:
		for s: float in [-1.0, 1.0]:
			add(Kit.bbox(Vector3(w * 0.62, 1.5, 0.12), 0.0), at.call(Vector3(0, 5.4, s * (d * 0.5 + 0.02))), paper, 1)
			# tejadillo entre plantas: sirve de escalón para subir al tejado
			var sk := Transform3D(b * Basis(Vector3.RIGHT, s * 0.32), c + b * Vector3(0, 3.95, s * (d * 0.5 + 0.55)))
			add(Kit.bbox(Vector3(w + 0.8, 0.16, 1.5), 0.0), sk, M["tile_burnt" if burnt else "tile"], 0)
			col(sk, Vector3(w + 0.8, 0.16, 1.5))
	gable_roof(c + Vector3(0, eave, 0), w, d, 2.2, yaw, 1.0, "tile_burnt" if burnt else "tile")
	col(at.call(Vector3(0, (eave + 0.05) * 0.5, 0)), Vector3(w, eave + 0.05, d))
	for side: String in opts.get("run", []):
		var nrm: Vector3 = b * {"left": Vector3.LEFT, "right": Vector3.RIGHT, "back": Vector3.FORWARD}[side]
		var half := d * 0.5 if side == "back" else w * 0.5
		run_face(c + nrm * (half + 0.12), nrm, w if side == "back" else d, eave)
	if opts.get("lantern", false):
		paper_lantern(c + b * Vector3(bay * 0.9, 2.9, d * 0.5 + 0.7), Color(0.95, 0.2, 0.06), 1.0)
	elif not burnt and not opts.get("dark", false):
		glow_light(c + b * Vector3(0, 2.2, d * 0.5 + 1.2), Color(1.0, 0.42, 0.14), 7.0, 0.9)
	# Macizo y cerrado: puede llevar oclusor (nadie entra).
	occluder(c + Vector3(0, eave * 0.5, 0), Vector3(w - 0.8, eave - 0.8, d - 0.8), yaw)


## Casa quemada y hundida, transitable por dentro: postes carbonizados, muros rotos y un
## faldón del tejado caído que hace de rampa.
func ruin_house(c: Vector3, w := 10.0, d := 8.0, yaw := 0.0, seed := 0, with_fire := false) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5200 + seed
	var at := func(v: Vector3) -> Transform3D: return Transform3D(b, c + b * v)
	add(Kit.bbox(Vector3(w + 0.6, 0.3, d + 0.6), 0.06), at.call(Vector3(0, 0.15, 0)), M["burnt_hot"], 0)
	col(at.call(Vector3(0, 0.15, 0)), Vector3(w + 0.6, 0.3, d + 0.6))
	for sz: float in [-1.0, 1.0]:
		for i in 4:
			var x := -w * 0.5 + w * i / 3.0
			var h := rng.randf_range(1.6, 5.2)
			add(LowPoly.loft([[0.0, 0.2, 0.2], [h * 0.8, 0.17, 0.17], [h, 0.05, 0.08, 0.06]], 0.05, 0.03, seed + i), at.call(Vector3(x, 0.3, sz * d * 0.5)), M["burnt"], 0)
			col(at.call(Vector3(x, 0.3 + h * 0.5, sz * d * 0.5)), Vector3(0.4, h, 0.4))
	# dos paños de muro con el borde roto
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(-d * 0.5, 0)])
		for k in 6:
			pts.append(Vector2(-d * 0.5 + d * k / 5.0, rng.randf_range(1.0, 3.8)))
		pts.append(Vector2(d * 0.5, 0))
		add(Kit.extrude(pts, 0.35), Transform3D(b * Basis(Vector3.UP, PI * 0.5), c + b * Vector3(s * w * 0.5, 0.3, 0)), M["plaster"], 0)
		col(at.call(Vector3(s * w * 0.5, 1.4, 0)), Vector3(0.35, 2.2, d))
	# faldón caído: del suelo a la viga trasera (se puede subir)
	var a := c + b * Vector3(w * 0.1, 0.25, d * 0.42)
	var e := c + b * Vector3(w * 0.1, 3.2, -d * 0.45)
	var xf := Kit.along(a, e)
	add(Kit.bbox(Vector3(w * 0.45, 0.3, a.distance_to(e)), 0.0), xf, M["tile_burnt"], 0)
	col(xf, Vector3(w * 0.45, 0.3, a.distance_to(e)))
	for k in 3:
		var p0 := c + b * Vector3(rng.randf_range(-w * 0.45, -w * 0.15), 0.4, rng.randf_range(-d * 0.3, d * 0.4))
		var p1 := p0 + b * Vector3(rng.randf_range(-1.0, 3.0), rng.randf_range(1.2, 3.0), rng.randf_range(-3.0, 1.0))
		add(Kit.bbox(Vector3(0.24, 0.28, p0.distance_to(p1)), 0.03), Kit.along(p0, p1), M["burnt"], 1)
	rubble(c + b * Vector3(-w * 0.25, 0.3, 0), 2.4, 7, seed, "burnt", false)
	glow_light(c + Vector3(0, 1.0, 0), Color(1.0, 0.28, 0.06), 9.0, 1.3)
	if with_fire:
		fire(c + b * Vector3(-w * 0.28, 0.5, -d * 0.2), 1.3, 12)


## Terraza de madera sobre postes, entre tejados. `c` = centro de la cara de arriba.
func roof_deck(c: Vector3, sx: float, sz: float, ground_y: float) -> void:
	add(Kit.bbox(Vector3(sx, 0.24, sz), 0.03), Kit.at(c - Vector3(0, 0.12, 0)), M["floor_wood"], 0)
	col_box(c - Vector3(0, 0.15, 0), Vector3(sx, 0.3, sz))
	var h := c.y - ground_y - 0.2
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := Vector3(c.x + x * (sx * 0.5 - 0.25), ground_y + h * 0.5, c.z + z * (sz * 0.5 - 0.25))
			add(Kit.bbox(Vector3(0.36, h, 0.36), 0.03), Kit.at(p), M["wood"], 0)
			col_box(p, Vector3(0.36, h, 0.36))
		add(Kit.bbox(Vector3(0.22, 0.3, sz), 0.0), Kit.at(c + Vector3(x * (sx * 0.5 - 0.25), -0.38, 0)), M["lacquer"], 1)


## Pagoda rota: `whole` pisos enteros, el siguiente inclinado y ardiendo, y cristales
## infernales que la atraviesan. Se puede correr por la planta baja.
func pagoda_ruin(c: Vector3, whole := 2, base_w := 10.0, seed := 0) -> void:
	add(Kit.bbox(Vector3(base_w + 3.0, 1.0, base_w + 3.0), 0.08), Kit.at(c + Vector3(0, 0.5, 0)), M["stone_dark"], 0)
	col_box(c + Vector3(0, 0.5, 0), Vector3(base_w + 3.0, 1.0, base_w + 3.0))
	var y := c.y + 1.0
	for i in whole + 1:
		var last := i == whole
		var w := base_w * (1.0 - 0.14 * i)
		var hh := 4.4 if i == 0 else 3.4
		var tb := Basis.from_euler(Vector3(0.16, 0.12, -0.2)) if last else Basis()
		var o := Vector3(c.x + (0.8 if last else 0.0), y - (0.5 if last else 0.0), c.z)
		add(Kit.bbox(Vector3(w, hh, w), 0.0), Transform3D(tb, o + tb * Vector3(0, hh * 0.5, 0)), M["burnt_hot"] if last else M["wood"], 0)
		for sx: float in [-1.0, 1.0]:
			if not last:
				add(Kit.bbox(Vector3(w * 0.6, hh * 0.45, 0.1), 0.0), Kit.at(o + Vector3(0, hh * 0.55, sx * (w * 0.5 + 0.02))), M["paper_red"], 1)
				add(Kit.bbox(Vector3(0.1, hh * 0.45, w * 0.6), 0.0), Kit.at(o + Vector3(sx * (w * 0.5 + 0.02), hh * 0.55, 0)), M["paper_red"], 1)
			for sz: float in [-1.0, 1.0]:
				add(Kit.bbox(Vector3(0.42, hh, 0.42), 0.0), Transform3D(tb, o + tb * Vector3(sx * w * 0.5, hh * 0.5, sz * w * 0.5)), M["burnt"] if last else M["lacquer"], 1)
		if last:
			for k in 5:
				add(Kit.bbox(Vector3(0.3, rng_h(seed + k, 1.5, 4.0), 0.3), 0.0), Transform3D(tb * Basis.from_euler(Vector3(0.3 * sin(k * 2.0), 0, 0.3 * cos(k * 2.0))), o + tb * Vector3((k - 2) * w * 0.2, hh + 0.8, sin(k * 1.7) * w * 0.3)), M["burnt_hot"], 1)
			col_box(o + Vector3(0, hh * 0.5, 0), Vector3(w, hh, w))
			break
		col_box(o + Vector3(0, hh * 0.5, 0), Vector3(w, hh, w), 0.0, i == 0)
		if i == 0:
			for sx: float in [-1.0, 1.0]:
				add(Kit.bbox(Vector3(w * 0.92, 0.12, 0.08), 0.0), Kit.at(o + Vector3(0, 1.5, sx * (w * 0.5 + 0.06))), M["glow_amber"], 1)
				add(Kit.bbox(Vector3(0.08, 0.12, w * 0.92), 0.0), Kit.at(o + Vector3(sx * (w * 0.5 + 0.06), 1.5, 0)), M["glow_amber"], 1)
			occluder(o + Vector3(0, hh * 0.5, 0), Vector3(w * 0.85, hh * 0.85, w * 0.85))
		y += hh
		var rh := w * 0.22
		add(curved_roof(w + 0.6, w + 0.6, rh, 1.7, 1.0), Kit.at(Vector3(c.x, y + 0.2, c.z)), M["tile_burnt"] if i == whole - 1 else M["tile"], 0)
		roof_col(Vector3(c.x, y + 0.2, c.z), w + 0.6, w + 0.6, rh, 1.7)
		y += rh * 0.55
	spikes(c + Vector3(base_w * 0.62, 0.0, base_w * 0.5), 5, 9.0, seed + 3)
	glow_light(Vector3(c.x, y + 2.0, c.z), Color(1.0, 0.2, 0.05), 20.0, 1.8)
	fire(Vector3(c.x - 1.0, y + 3.6, c.z), 2.2, 14)


static func rng_h(seed: int, a: float, b: float) -> float:
	return lerpf(a, b, fposmod(sin(seed * 12.9898) * 43758.5453, 1.0))


## Torre de castillo (yagura): base de piedra en talud y dos pisos de yeso con tejados
## curvos. `broken`: el piso alto está reventado y arde.
func castle_tower(c: Vector3, w := 11.0, stone_h := 5.0, broken := false, seed := 0) -> void:
	var hw := w * 0.5
	add(LowPoly.loft([[0.0, hw + 1.6, hw + 1.6], [stone_h * 0.5, hw + 0.8, hw + 0.8], [stone_h, hw + 0.3, hw + 0.3]], 0.3), Kit.at(c), M["ishigaki_hot"] if broken else M["ishigaki"], 0)
	col_box(c + Vector3(0, stone_h * 0.5, 0), Vector3(w + 1.6, stone_h, w + 1.6))
	var y := c.y + stone_h
	for i in 2:
		var fw := w * (1.0 - 0.2 * i)
		var fh := 4.2 - i * 0.6
		var gone := broken and i == 1
		if gone:
			for s: float in [-1.0, 1.0]:
				var pts := PackedVector2Array([Vector2(-fw * 0.5, 0)])
				for k in 7:
					pts.append(Vector2(-fw * 0.5 + fw * k / 6.0, rng_h(seed + k + int(s) * 9, 0.8, fh)))
				pts.append(Vector2(fw * 0.5, 0))
				add(Kit.extrude(pts, 0.6), Kit.at(Vector3(c.x, y, c.z + s * fw * 0.45)), M["plaster"], 0)
				add(Kit.extrude(pts, 0.6), Kit.at(Vector3(c.x + s * fw * 0.45, y, c.z), 90.0), M["burnt_hot"], 0)
			col_box(Vector3(c.x, y + fh * 0.4, c.z), Vector3(fw, fh * 0.8, fw))
			fire(Vector3(c.x, y + 0.8, c.z), 2.0, 12)
			break
		add(Kit.bbox(Vector3(fw, fh, fw), 0.0), Kit.at(Vector3(c.x, y + fh * 0.5, c.z)), M["plaster"], 0)
		add(Kit.bbox(Vector3(fw + 0.2, fh * 0.35, fw + 0.2), 0.0), Kit.at(Vector3(c.x, y + fh * 0.18, c.z)), M["lacquer_black"], 0)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var o := (k - 1) * fw * 0.3
				add(Kit.bbox(Vector3(0.9, 1.1, 0.15), 0.0), Kit.at(Vector3(c.x + o, y + fh * 0.62, c.z + s * fw * 0.5)), M["paper_red"], 1)
				add(Kit.bbox(Vector3(0.15, 1.1, 0.9), 0.0), Kit.at(Vector3(c.x + s * fw * 0.5, y + fh * 0.62, c.z + o)), M["paper_red"], 1)
		col_box(Vector3(c.x, y + fh * 0.5, c.z), Vector3(fw, fh, fw))
		y += fh
		var rh := fw * (0.2 if i == 0 else 0.36)
		add(curved_roof(fw, fw, rh, 1.5, 0.9), Kit.at(Vector3(c.x, y, c.z)), M["tile"], 0)
		roof_col(Vector3(c.x, y, c.z), fw, fw, rh, 1.5)
		y += rh * 0.6
	occluder(c + Vector3(0, stone_h * 0.5 + 1.5, 0), Vector3(w * 0.85, stone_h + 2.0, w * 0.85))


## Puente de piedra en arco (taiko-bashi) con pretiles; colisión por tramos.
func stone_arch(a: Vector3, b: Vector3, w := 8.0, rise := 1.6) -> void:
	var n := 8
	var pts: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) + Vector3(0, rise * sin(t * PI), 0))
	for i in n:
		var xf := Kit.along(pts[i], pts[i + 1])
		var l := pts[i].distance_to(pts[i + 1]) + 0.12
		add(Kit.bbox(Vector3(w, 0.7, l), 0.0), xf * Transform3D(Basis(), Vector3(0, -0.35, 0)), M["street"], 0)
		col(xf * Transform3D(Basis(), Vector3(0, -0.35, 0)), Vector3(w, 0.7, l))
		for s: float in [-1.0, 1.0]:
			var o := Vector3(s * (w * 0.5 - 0.2), 0.45, 0)
			add(Kit.bbox(Vector3(0.45, 0.95, l), 0.0), xf * Transform3D(Basis(), o), M["stone_dark"], 0)
			col(xf * Transform3D(Basis(), o + Vector3(0, 0.1, 0)), Vector3(0.45, 1.1, l))
			if i % 2 == 0:
				add(Kit.bbox(Vector3(0.62, 1.5, 0.62), 0.08), Kit.at(pts[i] + xf.basis.x * s * (w * 0.5 - 0.2) + Vector3(0, 0.75, 0), rad_to_deg(atan2(-(b - a).x, -(b - a).z))), M["stone_dark"], 1)
	# arco inferior (tímpanos)
	var len := a.distance_to(b)
	var prof := PackedVector2Array([Vector2(-len * 0.5, -0.4)])
	for i in range(1, n):
		var t := float(i) / n
		prof.append(Vector2((t - 0.5) * len, -0.4 + rise * sin(t * PI)))
	prof.append(Vector2(len * 0.5, -0.4))
	prof.append(Vector2(len * 0.5, -3.2))
	for i in range(n, -1, -1):
		var t := float(i) / n
		prof.append(Vector2((t - 0.5) * len * 0.86, -3.2 + (rise + 1.9) * sin(t * PI)))
	prof.append(Vector2(-len * 0.5, -3.2))
	var dir := b - a
	var yaw := rad_to_deg(atan2(-dir.z, dir.x))
	add(Kit.extrude(prof, w - 0.8), Kit.at((a + b) * 0.5, yaw), M["ishigaki"], 0)


# ============================================================ atrezo

## Bambú: cañas facetadas con hojas.
func bamboo(c: Vector3, count := 8, r := 2.0, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6900 + seed
	for i in count:
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * r * sqrt(rng.randf())
		var h := rng.randf_range(6.0, 9.5)
		var top := p + Vector3(rng.randf_range(-0.9, 0.9), h, rng.randf_range(-0.9, 0.9))
		add(Kit.cyl(0.05, 0.1, h, 5, false), Kit.span(p, top), M["green"], 1)
		for k in 4:
			var q := p.lerp(top, 0.5 + k * 0.15)
			add(LowPoly.spike(0.28, 1.6, 3, 0.7, 2), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -1.3), q), M["green_dark"], 2)
	col_cyl(c + Vector3(0, 1.5, 0), r * 0.6, 3.0)


## Puesto de mercado con toldo inclinado y mostrador (se puede saltar encima).
func stall(p: Vector3, yaw := 0.0, cloth := "cloth_red") -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	for sx: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(0.16, 2.6, 0.16), 0.0), Transform3D(b, p + b * Vector3(sx * 1.7, 1.3, 0.9)), M["wood"], 1)
		add(Kit.bbox(Vector3(0.16, 3.2, 0.16), 0.0), Transform3D(b, p + b * Vector3(sx * 1.7, 1.6, -0.9)), M["wood"], 1)
	var top := Transform3D(b * Basis(Vector3.RIGHT, 0.3), p + b * Vector3(0, 3.0, 0))
	add(Kit.bbox(Vector3(4.0, 0.1, 2.7), 0.0), top, M[cloth], 0)
	col(top, Vector3(4.0, 0.12, 2.7))
	add(Kit.bbox(Vector3(3.4, 1.0, 0.8), 0.04), Transform3D(b, p + b * Vector3(0, 0.5, 0.6)), M["wood_light"], 0)
	col(Transform3D(b, p + b * Vector3(0, 0.5, 0.6)), Vector3(3.4, 1.0, 0.8))


## Cajas y barriles apilados (escalón para subir a tejados bajos).
func crates(p: Vector3, yaw := 0.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	for q in [[Vector3(0, 0.65, 0), 1.3], [Vector3(1.45, 0.55, 0.1), 1.1], [Vector3(0.1, 1.85, 0), 1.1]]:
		var xf := Transform3D(b, p + b * (q[0] as Vector3))
		add(Kit.bbox(Vector3.ONE * float(q[1]), 0.05), xf, M["wood_light"], 0)
		add(Kit.bbox(Vector3(float(q[1]) + 0.06, 0.12, float(q[1]) + 0.06), 0.0), xf, M["wood"], 2)
		col(xf, Vector3.ONE * float(q[1]))


## Farol de calle: poste lacado con brazo y farolillo.
func lamp_post(p: Vector3, yaw := 0.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	add(Kit.bbox(Vector3(0.24, 3.8, 0.24), 0.03), Transform3D(b, p + Vector3(0, 1.9, 0)), M["lacquer_black"], 1)
	add(Kit.bbox(Vector3(1.3, 0.14, 0.16), 0.0), Transform3D(b, p + b * Vector3(0.5, 3.6, 0)), M["lacquer"], 1)
	paper_lantern(p + b * Vector3(0.95, 2.9, 0), Color(0.95, 0.22, 0.07), 1.0)


## Castillo ardiendo en el horizonte (solo decorado).
func far_castle(c: Vector3, s := 1.0) -> void:
	add(LowPoly.loft([[0.0, 34.0 * s, 30.0 * s], [16.0 * s, 26.0 * s, 22.0 * s]], 1.0), Kit.at(c), M["ishigaki"], 0)
	var y := c.y + 16.0 * s
	for i in 5:
		var w := (40.0 - i * 6.6) * s
		var d := (32.0 - i * 5.4) * s
		var h := (8.0 - i * 0.6) * s
		add(Kit.bbox(Vector3(w, h, d), 0.0), Kit.at(Vector3(c.x, y + h * 0.5, c.z)), M["plaster"], 0)
		add(Kit.bbox(Vector3(w * 0.86, h * 0.3, d + 0.6), 0.0), Kit.at(Vector3(c.x, y + h * 0.5, c.z)), M["paper_red"], 0)
		add(Kit.bbox(Vector3(w + 0.6, h * 0.3, d * 0.86), 0.0), Kit.at(Vector3(c.x, y + h * 0.5, c.z)), M["paper_red"], 0)
		y += h
		var rh := (4.5 if i < 4 else 10.0) * s
		add(curved_roof(w, d, rh, 3.0 * s, 2.0 * s, 0.8), Kit.at(Vector3(c.x, y, c.z)), M["tile_burnt"], 0)
		y += rh * 0.5
	smoke(Vector3(c.x - 6.0 * s, y, c.z), 8.0, 12, Color(0.13, 0.05, 0.05, 0.6), 7.0)
	glow_light(Vector3(c.x - 40.0 * s, c.y + 30.0 * s, c.z), Color(1.0, 0.2, 0.05), 80.0 * s, 1.6)


## Tejados lejanos fuera de las murallas: la capital sigue hasta el horizonte (decorado).
func far_city(x0: float, x1: float, z0: float, z1: float, y: float, count: int, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7300 + seed
	for i in count:
		var w := rng.randf_range(10.0, 18.0)
		var d := rng.randf_range(8.0, 12.0)
		var h := rng.randf_range(4.0, 10.0)
		var p := Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))
		var yaw := 90.0 * (i % 2) + rng.randf_range(-6, 6)
		add(Kit.bbox(Vector3(w, h, d), 0.0), Kit.at(p + Vector3(0, h * 0.5, 0), yaw), M["burnt_hot"] if i % 3 == 0 else M["plaster"], 0)
		var hd := d * 0.5 + 1.2
		add(Kit.extrude(PackedVector2Array([Vector2(-hd, 0), Vector2(0, 3.6), Vector2(hd, 0)]), 20.0, "far%.1f" % snappedf(hd, 0.5)), Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw + 90.0), 0)) * Basis.from_scale(Vector3(1, 1, (w + 2.0) / 20.0)), p + Vector3(0, h, 0)), M["tile_burnt"] if i % 3 == 0 else M["tile"], 0)
