class_name LevelProps
extends LevelBase
## Módulos de arquitectura y atrezo de los niveles: muros con pilastras y molduras,
## columnas, vigas, cerchas, tuberías con bridas, pasarelas con barandilla, escaleras,
## calderas, turbinas, conductos, contenedores, lava, escombros, hornos, chimeneas, grúas,
## prensas, cintas, rascacielos, interiores, autopistas, coches, pantallas y estructuras
## demoníacas. Cada módulo pone su geometría, su colisión y, si toca, luz y partículas.

## Materiales del nivel (cada nivel ajusta la paleta).
var M := {}


func default_palette() -> void:
	M = {
		"wall": Mats.surface(0, Color(0.27, 0.27, 0.29), Color(0.34, 0.15, 0.07), Vector2(2.4, 1.2), 0.35, 0.55, 0.2, 0.55),
		"wall2": Mats.surface(0, Color(0.33, 0.3, 0.27), Color(0.34, 0.15, 0.07), Vector2(1.6, 2.4), 0.45, 0.6, 0.2, 0.6),
		"concrete": Mats.surface(1, Color(0.42, 0.4, 0.38), Color(0.2, 0.18, 0.16), Vector2(2.4, 1.2), 0.0, 0.6, 0.0, 0.85),
		"floor": Mats.surface(0, Color(0.25, 0.25, 0.26), Color(0.3, 0.13, 0.06), Vector2(2.0, 2.0), 0.3, 0.6, 0.25, 0.5),
		"trim": Mats.surface(4, Color(0.16, 0.16, 0.17), Color(0.32, 0.13, 0.06), Vector2(1, 1), 0.3, 0.5, 0.35, 0.45),
		"steel": Mats.surface(4, Color(0.42, 0.42, 0.44), Color(0.32, 0.13, 0.06), Vector2(1, 1), 0.4, 0.4, 0.4, 0.4),
		"paint": Mats.surface(4, Color(0.5, 0.14, 0.09), Color(0.25, 0.1, 0.05), Vector2(1, 1), 0.5, 0.5, 0.15, 0.55),
		"paint2": Mats.surface(4, Color(0.2, 0.3, 0.34), Color(0.3, 0.12, 0.05), Vector2(1, 1), 0.45, 0.5, 0.15, 0.55),
		"grate": Mats.surface(3, Color(0.42, 0.41, 0.4), Color(0.2, 0.1, 0.05), Vector2(1, 1), 0.2, 0.4, 0.4, 0.45),
		"hazard": Mats.surface(5, Color(0.85, 0.6, 0.08), Color(0.05, 0.05, 0.05), Vector2(0.8, 1), 0.6, 0.4, 0.1, 0.6),
		"brick": Mats.surface(2, Color(0.45, 0.2, 0.13), Color(0.18, 0.16, 0.15), Vector2(1, 1), 0.0, 0.5, 0.0, 0.9),
		"brick_hot": Mats.surface(2, Color(0.42, 0.18, 0.12), Color(0.16, 0.13, 0.12), Vector2(1, 1), 0.0, 0.5, 0.0, 0.9, 0.6),
		"rubber": Mats.surface(4, Color(0.06, 0.06, 0.06), Color(0.1, 0.1, 0.1), Vector2(1, 1), 0.0, 0.2, 0.0, 0.9),
		"dark": Mats.surface(4, Color(0.07, 0.07, 0.08), Color(0.1, 0.05, 0.03), Vector2(1, 1), 0.2, 0.3, 0.2, 0.6),
		"rock": Mats.surface(1, Color(0.3, 0.27, 0.25), Color(0.15, 0.12, 0.1), Vector2(3, 3), 0.0, 0.7, 0.0, 0.9),
		"obsidian": Mats.surface(4, Color(0.08, 0.06, 0.07), Color(0.3, 0.03, 0.02), Vector2(1, 1), 0.3, 0.2, 0.3, 0.3, 0.9),
		"lava": Mats.lava(),
		"glow_amber": Art.glow(Color(1.0, 0.55, 0.12), 2.2),
		"glow_cyan": Art.glow(Color(0.2, 0.85, 1.0), 2.0),
		"glow_red": Art.glow(Color(1.0, 0.12, 0.08), 2.5),
		"glow_white": Art.glow(Color(1.0, 0.92, 0.8), 2.0),
		"window": Art.glow(Color(0.32, 0.07, 0.03), 1.0),
		"window_warm": Art.glow(Color(0.36, 0.2, 0.06), 1.0),
		"glass": Mats.surface(4, Color(0.05, 0.07, 0.09), Color(0.05, 0.07, 0.09), Vector2(1, 1), 0.0, 0.1, 0.6, 0.1),
	}


# ============================================================ arquitectura industrial

## Suelo macizo (con colisión) con canto de remate opcional.
func floor_slab(x0: float, x1: float, z0: float, z1: float, top: float, thick := 1.0, mat_key := "floor", edge := "") -> void:
	var c := Vector3((x0 + x1) * 0.5, top - thick * 0.5, (z0 + z1) * 0.5)
	var size := Vector3(absf(x1 - x0), thick, absf(z1 - z0))
	_tiled_box(c, size, M[mat_key], 0, 24.0)
	col_box(c, size)
	if edge != "":
		for s: float in [-1.0, 1.0]:
			box(Vector3(size.x + 0.3, 0.3, 0.3), Kit.at(Vector3(c.x, top - 0.12, c.z + s * size.z * 0.5)), M[edge], 1)
			box(Vector3(0.3, 0.3, size.z), Kit.at(Vector3(c.x + s * size.x * 0.5, top - 0.12, c.z)), M[edge], 1)


## Caja grande partida en trozos (para que cada zona del mapa tenga su parte y se pueda
## descartar fuera de cámara).
func _tiled_box(c: Vector3, size: Vector3, mat: Material, tier: int, tile: float) -> void:
	var nx := maxi(1, ceili(size.x / tile))
	var nz := maxi(1, ceili(size.z / tile))
	for i in nx:
		for j in nz:
			var sx := size.x / nx
			var sz := size.z / nz
			var p := Vector3(c.x - size.x * 0.5 + sx * (i + 0.5), c.y, c.z - size.z * 0.5 + sz * (j + 0.5))
			add(Kit.bbox(Vector3(sx, size.y, sz), 0.0), Kit.at(p), mat, tier)


## Muro de nave industrial entre dos puntos (XZ), con zócalo, cornisa, banda intermedia,
## pilastras de perfil en H y, opcionalmente, ventanales altos y franjas de carrera.
## side: +1/-1 = lado de las pilastras (izquierda/derecha según a→b), 0 = ambos.
func wall(a: Vector2, b: Vector2, y0: float, h: float, t := 0.8, opts := {}) -> void:
	var d := b - a
	var l := d.length()
	var yaw := rad_to_deg(atan2(-d.x, -d.y))   # -z local a lo largo de a→b
	var mid := Vector3((a.x + b.x) * 0.5, y0, (a.y + b.y) * 0.5)
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var right := basis.x   # +x local
	var fwd := -basis.z
	var side: int = opts.get("side", 0)
	var wallrun: bool = opts.get("wallrun", false)
	var mat: Material = M[opts.get("mat", "wall")]
	var trim: Material = M[opts.get("trim", "trim")]
	var pitch: float = opts.get("pitch", 6.0)
	# Núcleo en tramos de ≤ 12 m (cada uno cae en su zona).
	var n := maxi(1, ceili(l / 12.0))
	for i in n:
		var off := -l * 0.5 + l / n * (i + 0.5)
		add(Kit.bbox(Vector3(t, h, l / n), 0.0), Transform3D(basis, mid + fwd * off + Vector3(0, h * 0.5, 0)), mat, 0)
	col(Transform3D(basis, mid + Vector3(0, h * 0.5, 0)), Vector3(t, h, l), wallrun)
	if h >= 5.0 and l >= 8.0 and opts.get("occlude", true):
		occluder(mid + Vector3(0, h * 0.5, 0), Vector3(t * 0.8, h * 0.95, l * 0.95), yaw)
	var sides: Array = [side] if side != 0 else [-1, 1]
	for s in sides:
		var nrm: Vector3 = right * float(s)
		# zócalo y cornisa
		for k in n:
			var off2 := -l * 0.5 + l / n * (k + 0.5)
			var p := mid + fwd * off2 + nrm * (t * 0.5 + 0.12)
			box(Vector3(0.25, 0.9, l / n), Transform3D(basis, p + Vector3(0, 0.45, 0)), trim, 0, 0.05)
			box(Vector3(0.45, 0.5, l / n), Transform3D(basis, p + Vector3(0, h - 0.25, 0)), trim, 1, 0.06)
			if h > 7.0:
				box(Vector3(0.18, 0.3, l / n), Transform3D(basis, p + Vector3(0, h * 0.42, 0)), trim, 1, 0.04)
			if wallrun:
				# franjas ámbar: indican que la pared sirve para correr por ella
				for y in [1.3, minf(h - 1.2, 4.2)]:
					box(Vector3(0.06, 0.14, l / n * 0.98), Transform3D(basis, mid + fwd * off2 + nrm * (t * 0.5 + 0.03) + Vector3(0, y, 0)), M["glow_amber"], 1, 0.0)
		# pilastras
		var count := int(floor(l / pitch))
		for k in range(count + 1):
			var off3 := -l * 0.5 + (l - count * pitch) * 0.5 + k * pitch
			var p := mid + fwd * off3 + nrm * (t * 0.5 + 0.3)
			_hcolumn(p, h - 0.5, 0.6, basis, trim, 1)
			if opts.get("lamps", false) and k % 2 == 1:
				lamp(p + nrm * 0.5 + Vector3(0, h * 0.55, 0), opts.get("lamp_color", Color(1.0, 0.55, 0.15)), false, basis)
		# ventanales altos
		if opts.get("windows", false) and h > 9.0:
			var wn := int(floor(l / pitch))
			for k in wn:
				var off4 := -l * 0.5 + (l - wn * pitch) * 0.5 + (k + 0.5) * pitch
				var wp := mid + fwd * off4 + nrm * (t * 0.5 + 0.02) + Vector3(0, h - 3.2, 0)
				box(Vector3(0.05, 2.2, pitch * 0.62), Transform3D(basis, wp), M[opts.get("window_mat", "glass")], 1, 0.0)
				for q in 3:
					box(Vector3(0.1, 2.3, 0.08), Transform3D(basis, wp + nrm * 0.03 + fwd * (pitch * 0.62 * (q / 2.0 - 0.5))), trim, 2, 0.0)


## Muro con huecos (puertas, portones). openings: [[distancia desde a, ancho, alto], ...].
## Cada hueco lleva marco industrial con franjas de aviso y dintel.
func wall_openings(a: Vector2, b: Vector2, y0: float, h: float, t: float, openings: Array, opts := {}) -> void:
	var l := a.distance_to(b)
	var dir := (b - a) / l
	var cuts: Array = openings.duplicate()
	cuts.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	var cursor := 0.0
	for o in cuts:
		var c0 := float(o[0]) - float(o[1]) * 0.5
		var c1 := float(o[0]) + float(o[1]) * 0.5
		var oh := float(o[2])
		var bottom := float(o[3]) if o.size() > 3 else 0.0
		var framed: bool = o.size() <= 4 or o[4] != "noframe"
		if c0 - cursor > 0.5:
			wall(a + dir * cursor, a + dir * c0, y0, h, t, opts)
		var lo: Dictionary = opts.duplicate()
		lo["occlude"] = false
		lo["wallrun"] = false
		lo["windows"] = false
		lo["lamps"] = false
		# antepecho bajo un hueco elevado
		if bottom > 0.3:
			wall(a + dir * c0, a + dir * c1, y0, bottom, t, lo)
		# dintel sobre el hueco
		if h - oh - bottom > 0.3:
			wall(a + dir * c0, a + dir * c1, y0 + bottom + oh, h - oh - bottom, t, lo)
		if framed:
			door_frame(a + dir * float(o[0]), dir, float(o[1]), oh, y0 + bottom, t)
		cursor = c1
	if l - cursor > 0.5:
		wall(a + dir * cursor, b, y0, h, t, opts)


## Marco de puerta industrial (jambas con franjas de aviso, dintel de acero y luces).
func door_frame(c: Vector2, dir: Vector2, w: float, h: float, y0 := 0.0, t := 0.8) -> void:
	var yaw := rad_to_deg(atan2(-dir.x, -dir.y))
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var fwd := -basis.z
	var p := Vector3(c.x, y0, c.y)
	for s: float in [-1.0, 1.0]:
		var jp := p + fwd * s * (w * 0.5 + 0.3)
		add(Kit.bbox(Vector3(t + 0.5, h + 0.6, 0.6), 0.05), Transform3D(basis, jp + Vector3(0, (h + 0.6) * 0.5, 0)), M["trim"], 0)
		add(Kit.bbox(Vector3(t + 0.56, 1.2, 0.66), 0.0), Transform3D(basis, jp + Vector3(0, 0.6, 0)), M["hazard"], 1)
	add(Kit.bbox(Vector3(t + 0.5, 0.7, w + 1.2), 0.05), Transform3D(basis, p + Vector3(0, h + 0.35, 0)), M["trim"], 0)
	for s: float in [-1.0, 1.0]:
		var lp := p + basis.x * s * (t * 0.5 + 0.3) + Vector3(0, h + 0.35, 0)
		add(Kit.bbox(Vector3(0.1, 0.2, w * 0.6), 0.0), Transform3D(basis, lp), M["glow_amber"], 2)
	glow_light(p + Vector3(0, h - 0.5, 0), Color(1.0, 0.5, 0.15), maxf(8.0, w), 0.9)


## Cubierta de nave: cerchas, correas y chapas (algunas faltan: se ve el cielo).
func roof(x0: float, x1: float, z0: float, z1: float, y: float, trusses_along_z := true, holes := 0.2, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# Techo con colisión (también en los huecos): los voladores no salen por arriba.
	col_box(Vector3((x0 + x1) * 0.5, y + 0.4, (z0 + z1) * 0.5), Vector3(absf(x1 - x0), 0.6, absf(z1 - z0)))
	var span_len := absf(z1 - z0) if trusses_along_z else absf(x1 - x0)
	var run := absf(x1 - x0) if trusses_along_z else absf(z1 - z0)
	var n := maxi(1, int(run / 8.0))
	for k in n + 1:
		var t := float(k) / n
		var a: Vector3
		var b: Vector3
		if trusses_along_z:
			a = Vector3(lerpf(x0, x1, t), y - 1.8, z0)
			b = Vector3(lerpf(x0, x1, t), y - 1.8, z1)
		else:
			a = Vector3(x0, y - 1.8, lerpf(z0, z1, t))
			b = Vector3(x1, y - 1.8, lerpf(z0, z1, t))
		truss(a, b, 1.8, "steel", 0 if k % 2 == 0 else 1)
	# chapas de cubierta en paños de 4 × 8 m
	var cols := maxi(1, int(span_len / 4.0))
	for k in n:
		for j in cols:
			if rng.randf() < holes:
				continue
			var u0 := (k + 0.5) / n
			var v0 := (j + 0.5) / cols
			var pc := Vector3(lerpf(x0, x1, u0 if trusses_along_z else v0), y + 0.1, lerpf(z0, z1, v0 if trusses_along_z else u0))
			var size := Vector3(run / n, 0.15, span_len / cols) if trusses_along_z else Vector3(span_len / cols, 0.15, run / n)
			var sag := Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)) if rng.randf() < 0.15 else Vector3.ZERO
			add(Kit.bbox(size, 0.0), Kit.at(pc, 0.0, sag), M["wall2"], 0)


## Sala rectangular de muros industriales con las pilastras hacia dentro.
## doors: {"n": [[distancia desde x0, ancho, alto], ...], "s": ..., "w": [[distancia desde z0, ...]], "e": ...}
## opts por lado: opts["n"] = {...} se mezcla con las opciones comunes. skip: lados que no se construyen.
func room(x0: float, x1: float, z0: float, z1: float, h: float, t := 1.0, doors := {}, opts := {}, skip: Array = [], y0 := 0.0) -> void:
	var e := t * 0.5
	var sides := {"n": [Vector2(x0 - e, z0), Vector2(x1 + e, z0), 1, e], "s": [Vector2(x0 - e, z1), Vector2(x1 + e, z1), -1, e],
		"w": [Vector2(x0, z0), Vector2(x0, z1), -1, 0.0], "e": [Vector2(x1, z0), Vector2(x1, z1), 1, 0.0]}
	for k in sides:
		if k in skip:
			continue
		var o: Dictionary = opts.duplicate()
		for key in ["n", "s", "e", "w"]:
			o.erase(key)
		o["side"] = sides[k][2]
		o.merge(opts.get(k, {}), true)
		var ops: Array = []
		for d in doors.get(k, []):
			var dd: Array = (d as Array).duplicate()
			dd[0] = float(d[0]) + float(sides[k][3])
			ops.append(dd)
		wall_openings(sides[k][0], sides[k][1], y0, h, t, ops, o)


## Columna de perfil en H con placa base (vertical, desde p.y hacia arriba).
func _hcolumn(p: Vector3, h: float, w: float, basis: Basis, mat: Material, tier: int) -> void:
	var prof := _h_profile(w, w, 0.08, 0.06)
	add(Kit.extrude(prof, h, "H%.2f" % w), Transform3D(basis * Basis(Vector3.RIGHT, -PI / 2), p + Vector3(0, h * 0.5, 0)), mat, tier)
	box(Vector3(w + 0.2, 0.12, w + 0.2), Transform3D(basis, p + Vector3(0, 0.06, 0)), mat, tier, 0.02)


## Columna exenta de perfil en H, con colisión.
func column(p: Vector3, h: float, w := 0.7, mat_key := "trim", wallrun := false) -> void:
	_hcolumn(p, h, w, Basis(), M[mat_key], 0)
	col_box(p + Vector3(0, h * 0.5, 0), Vector3(w, h, w), 0.0, wallrun)
	box(Vector3(w * 1.6, 0.5, w * 1.6), Kit.at(p + Vector3(0, 0.25, 0)), M["concrete"], 1, 0.05)
	if wallrun:
		for f in 4:
			var dir := Vector3(sin(f * PI / 2), 0, cos(f * PI / 2))
			box(Vector3(0.05, 0.12, w * 0.9), Kit.at(p + dir * (w * 0.5 + 0.02) + Vector3(0, 1.4, 0), f * 90.0 + 90.0), M["glow_amber"], 1, 0.0)


static func _h_profile(w: float, h: float, tf: float, tw: float) -> PackedVector2Array:
	var x := w * 0.5
	var y := h * 0.5
	var t := tw * 0.5
	return PackedVector2Array([Vector2(-x, -y), Vector2(x, -y), Vector2(x, -y + tf), Vector2(t, -y + tf), Vector2(t, y - tf),
		Vector2(x, y - tf), Vector2(x, y), Vector2(-x, y), Vector2(-x, y - tf), Vector2(-t, y - tf), Vector2(-t, -y + tf), Vector2(-x, -y + tf)])


## Viga en I entre dos puntos.
func ibeam(a: Vector3, b: Vector3, h := 0.6, w := 0.35, mat_key := "trim", tier := 1) -> void:
	var l := a.distance_to(b)
	add(Kit.extrude(_h_profile(w, h, 0.06, 0.05), l, "I%.2f_%.2f_%.2f" % [w, h, l]), Kit.along(a, b), M[mat_key], tier)


## Cercha (celosía) entre dos puntos: cordones arriba y abajo, montantes y diagonales.
func truss(a: Vector3, b: Vector3, depth := 1.6, mat_key := "steel", tier := 1) -> void:
	var up := Vector3(0, depth, 0)
	var l := a.distance_to(b)
	var mat: Material = M[mat_key]
	add(Kit.bbox(Vector3(0.3, 0.3, l), 0.02), Kit.along(a, b), mat, tier)
	add(Kit.bbox(Vector3(0.3, 0.3, l), 0.02), Kit.along(a + up, b + up), mat, tier)
	var n := maxi(2, int(l / depth))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		add(Kit.bbox(Vector3(0.14, depth, 0.14), 0.0), Kit.at(p + up * 0.5), mat, maxi(tier, 1))
		if i < n:
			var q := a.lerp(b, float(i + 1) / n)
			var s := p if i % 2 == 0 else p + up
			var e := q + up if i % 2 == 0 else q
			add(Kit.bbox(Vector3(0.12, 0.12, s.distance_to(e)), 0.0), Kit.along(s, e), mat, 2)


## Tubería por una lista de puntos, con bridas en las uniones y codos.
func pipe(points: Array, r := 0.25, mat_key := "paint", tier := 1, collide := false) -> void:
	var mat: Material = M[mat_key]
	var fl: Material = M["trim"]
	var segs := 10 if r > 0.35 else 8
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var l := a.distance_to(b)
		if l < 0.01:
			continue
		add(Kit.cyl(r, r, l, segs, false), Kit.span(a, b), mat, tier)
		var dir := (b - a) / l
		# bridas cada ~4 m
		var nfl := maxi(1, int(l / 4.0))
		for k in range(1, nfl):
			var p := a + dir * (l * k / nfl)
			add(Kit.cyl(r * 1.25, r * 1.25, 0.12, segs), Kit.span(p - dir * 0.06, p + dir * 0.06), fl, 2)
		if collide:
			col(Transform3D(Kit.basis_y(dir), (a + b) * 0.5), Vector3(r * 1.8, l, r * 1.8))
	for i in points.size():
		var p: Vector3 = points[i]
		add(Kit.cyl(r * 1.22, r * 1.22, r * 2.4, segs), Transform3D(Basis(), p), fl, tier)


## Haz de tuberías paralelas (en muros y techos).
func pipe_bundle(a: Vector3, b: Vector3, count := 3, r := 0.18, spacing := 0.5, offset_dir := Vector3.UP, mats: Array = ["paint", "steel", "paint2"]) -> void:
	for i in count:
		var o := offset_dir * spacing * i
		pipe([a + o, b + o], r * (1.0 + 0.3 * (i % 2)), mats[i % mats.size()], 1)
	# abrazaderas
	var l := a.distance_to(b)
	var n := maxi(1, int(l / 5.0))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		add(Kit.bbox(Vector3(0.1, spacing * count + 0.3, 0.1), 0.0), Kit.at(p + offset_dir * spacing * (count - 1) * 0.5), M["trim"], 2)


## Pasarela de rejilla con largueros, barandilla y soportes.
## supports: "posts" (pilares hasta y=floor_y), "hang" (tirantes hasta y=hang_y), "" (nada).
func catwalk(a: Vector3, b: Vector3, w := 2.4, opts := {}) -> void:
	var l := a.distance_to(b)
	var xf := Kit.along(a, b)
	var basis := xf.basis
	var right := basis.x
	var fwd := -basis.z
	var mid := (a + b) * 0.5
	add(Kit.bbox(Vector3(w, 0.1, l), 0.0), Transform3D(basis, mid - Vector3(0, 0.05, 0)), M["grate"], 0)
	col(Transform3D(basis, mid - Vector3(0, 0.2, 0)), Vector3(w, 0.4, l))
	var rails: int = opts.get("rails", 3)   # bit 1 izquierda, bit 2 derecha
	# Tramos de barandilla: se dejan huecos donde llegan escaleras, rampas u otras pasarelas.
	var spans: Array = [[float(opts.get("skip_start", 0.0)), l - float(opts.get("skip_end", 0.0))]]
	for g in opts.get("gaps", []):
		var out: Array = []
		for sp in spans:
			if float(g[1]) <= sp[0] or float(g[0]) >= sp[1]:
				out.append(sp)
			else:
				if float(g[0]) > sp[0]:
					out.append([sp[0], float(g[0])])
				if float(g[1]) < sp[1]:
					out.append([float(g[1]), sp[1]])
		spans = out
	for s: float in [-1.0, 1.0]:
		var edge := mid + right * s * (w * 0.5)
		add(Kit.extrude(_c_profile(0.32, 0.12), l, "C"), Transform3D(basis * Basis(Vector3.FORWARD, PI * (0.0 if s > 0 else 1.0)), edge - Vector3(0, 0.16, 0)), M["trim"], 1)
		var bit := 1 if s < 0 else 2
		if not (rails & bit):
			continue
		for sp in spans:
			var r0: float = sp[0]
			var r1: float = sp[1]
			var rl := r1 - r0
			if rl < 0.3:
				continue
			var rc := edge + fwd * (-l * 0.5 + (r0 + r1) * 0.5)
			var n := maxi(1, int(rl / 1.6))
			for k in n + 1:
				var p := edge + fwd * (-l * 0.5 + r0 + rl * k / n) + Vector3(0, 0.55, 0)
				add(Kit.bbox(Vector3(0.06, 1.1, 0.06), 0.0), Transform3D(basis, p), M["steel"], 2)
			add(Kit.cyl(0.035, 0.035, rl, 6, false), Transform3D(basis * Basis(Vector3.RIGHT, PI / 2), rc + Vector3(0, 1.1, 0)), M[opts.get("rail_mat", "paint")], 1)
			add(Kit.cyl(0.025, 0.025, rl, 6, false), Transform3D(basis * Basis(Vector3.RIGHT, PI / 2), rc + Vector3(0, 0.6, 0)), M["steel"], 2)
			add(Kit.bbox(Vector3(0.03, 0.12, rl), 0.0), Transform3D(basis, rc + Vector3(0, 0.06, 0)), M["trim"], 2)
			col(Transform3D(basis, rc + Vector3(0, 0.55, 0)), Vector3(0.12, 1.1, rl))
	var sup: String = opts.get("supports", "")
	if sup != "":
		var n2 := maxi(1, int(l / 7.0))
		for k in n2 + 1:
			var p := mid + fwd * (-l * 0.5 + l * k / n2)
			if sup == "posts":
				var fy: float = opts.get("floor_y", 0.0)
				var h := p.y - 0.3 - fy
				if h > 0.5:
					for s: float in [-1.0, 1.0]:
						var cp := Vector3(p.x, fy, p.z) + right * s * (w * 0.5 - 0.2)
						_hcolumn(cp, h, 0.3, basis, M["trim"], 1)
						col(Transform3D(basis, cp + Vector3(0, h * 0.5, 0)), Vector3(0.3, h, 0.3))
					add(Kit.bbox(Vector3(w, 0.25, 0.25), 0.02), Transform3D(basis, p - Vector3(0, 0.42, 0)), M["trim"], 1)
			elif sup == "hang":
				var hy: float = opts.get("hang_y", p.y + 6.0)
				for s: float in [-1.0, 1.0]:
					var e := p + right * s * (w * 0.5)
					add(Kit.cyl(0.03, 0.03, hy - e.y, 5, false), Kit.span(e, Vector3(e.x, hy, e.z)), M["steel"], 2)
				add(Kit.bbox(Vector3(w + 0.3, 0.18, 0.18), 0.0), Transform3D(basis, p - Vector3(0, 0.25, 0)), M["trim"], 1)


static func _c_profile(h: float, w: float) -> PackedVector2Array:
	var t := 0.04
	return PackedVector2Array([Vector2(0, -h * 0.5), Vector2(w, -h * 0.5), Vector2(w, -h * 0.5 + t), Vector2(t, -h * 0.5 + t),
		Vector2(t, h * 0.5 - t), Vector2(w, h * 0.5 - t), Vector2(w, h * 0.5), Vector2(0, h * 0.5)])


## Barandilla suelta (bordes de muelles y plataformas), con colisión.
func railing(a: Vector3, b: Vector3, mat_key := "paint") -> void:
	var l := a.distance_to(b)
	var xf := Kit.along(a, b)
	var n := maxi(1, int(l / 1.6))
	for k in n + 1:
		add(Kit.bbox(Vector3(0.06, 1.1, 0.06), 0.0), Transform3D(xf.basis, a.lerp(b, float(k) / n) + Vector3(0, 0.55, 0)), M["steel"], 2)
	add(Kit.cyl(0.035, 0.035, l, 6, false), Transform3D(xf.basis * Basis(Vector3.RIGHT, PI / 2), (a + b) * 0.5 + Vector3(0, 1.1, 0)), M[mat_key], 1)
	add(Kit.cyl(0.025, 0.025, l, 6, false), Transform3D(xf.basis * Basis(Vector3.RIGHT, PI / 2), (a + b) * 0.5 + Vector3(0, 0.6, 0)), M["steel"], 2)
	col(Transform3D(xf.basis, (a + b) * 0.5 + Vector3(0, 0.55, 0)), Vector3(0.12, 1.1, l))


## Molde de colada con lingotes incandescentes (atrezo de la fundición).
func mold_row(a: Vector3, b: Vector3, count := 6) -> void:
	var xf := Kit.along(a, b)
	var l := a.distance_to(b)
	add(Kit.bbox(Vector3(1.6, 0.5, l + 0.4), 0.04), Transform3D(xf.basis, (a + b) * 0.5 + Vector3(0, 0.25, 0)), M["trim"], 1)
	for k in count:
		var p := a.lerp(b, (k + 0.5) / count) + Vector3(0, 0.52, 0)
		add(Kit.bbox(Vector3(1.1, 0.06, l / count * 0.7), 0.0), Transform3D(xf.basis, p), M["lava"] if k % 3 != 2 else M["dark"], 1)
	col(Transform3D(xf.basis, (a + b) * 0.5 + Vector3(0, 0.25, 0)), Vector3(1.6, 0.5, l + 0.4))


## Escalera de peldaños (la colisión es una rampa lisa para no frenar al correr).
## Empieza en `base` (pie de la escalera) y sube hacia `dir_yaw`.
func stairs(base: Vector3, rise: float, w := 2.4, yaw_deg := 0.0, rails := true) -> void:
	var steps := maxi(2, int(ceil(rise / 0.3)))
	var sh := rise / steps
	var run := 0.42
	var l := run * steps
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	var fwd := -basis.z
	var right := basis.x
	for i in steps:
		var p := base + fwd * (run * (i + 0.5)) + Vector3(0, sh * (i + 0.5), 0)
		add(Kit.bbox(Vector3(w, sh, run), 0.015), Transform3D(basis, p), M["grate"] if i % 2 == 0 else M["steel"], 1 if i % 2 else 0)
	var slope_len := sqrt(l * l + rise * rise)
	var ang := atan2(rise, l)
	for s: float in [-1.0, 1.0]:
		var c := base + fwd * (l * 0.5) + Vector3(0, rise * 0.5, 0) + right * s * (w * 0.5 + 0.06)
		add(Kit.bbox(Vector3(0.1, 0.35, slope_len), 0.0), Transform3D(basis * Basis(Vector3.RIGHT, ang), c), M["trim"], 0)
		if rails:
			add(Kit.cyl(0.035, 0.035, slope_len, 6, false), Transform3D(basis * Basis(Vector3.RIGHT, ang + PI / 2), c + Vector3(0, 1.0, 0)), M["paint"], 1)
			for k in 4:
				var q := base + fwd * (l * (k + 0.5) / 4.0) + Vector3(0, rise * (k + 0.5) / 4.0 + 0.5, 0) + right * s * (w * 0.5 + 0.06)
				add(Kit.bbox(Vector3(0.05, 1.0, 0.05), 0.0), Transform3D(basis, q), M["steel"], 2)
	col_ramp(base + fwd * (l * 0.5), w, rise, l, yaw_deg)


## Rampa maciza (losa derrumbada, terraplén) con colisión.
func ramp(base: Vector3, w: float, h: float, l: float, yaw_deg := 0.0, mat_key := "concrete") -> void:
	add(Kit.wedge(w, h, l), Kit.at(base, yaw_deg), M[mat_key], 0)
	col_ramp(base, w, h, l, yaw_deg)


## Plataforma maciza (bloque de hormigón o acero) con cantos de remate.
func platform(c: Vector3, size: Vector3, mat_key := "concrete", trim_key := "trim", wallrun := false) -> void:
	add(Kit.bbox(size, 0.08), Kit.at(c), M[mat_key], 0)
	col_box(c, size, 0.0, wallrun)
	var top := c.y + size.y * 0.5
	for s: float in [-1.0, 1.0]:
		box(Vector3(size.x + 0.12, 0.18, 0.18), Kit.at(Vector3(c.x, top - 0.09, c.z + s * size.z * 0.5)), M[trim_key], 1, 0.02)
		box(Vector3(0.18, 0.18, size.z + 0.12), Kit.at(Vector3(c.x + s * size.x * 0.5, top - 0.09, c.z)), M[trim_key], 1, 0.02)
	if wallrun:
		for s: float in [-1.0, 1.0]:
			box(Vector3(size.x * 0.95, 0.12, 0.05), Kit.at(Vector3(c.x, c.y, c.z + s * (size.z * 0.5 + 0.02))), M["glow_amber"], 1, 0.0)
			box(Vector3(0.05, 0.12, size.z * 0.95), Kit.at(Vector3(c.x + s * (size.x * 0.5 + 0.02), c.y, c.z)), M["glow_amber"], 1, 0.0)


## Lámpara de jaula con luz de color (falsa).
func lamp(p: Vector3, color: Color, hanging := true, basis := Basis(), reach := 13.0) -> void:
	var gm := Art.glow(color, 2.4)
	if hanging:
		add(Kit.cyl(0.02, 0.02, 1.2, 4, false), Kit.span(p + Vector3(0, 0.3, 0), p + Vector3(0, 1.5, 0)), M["steel"], 2)
		add(Kit.cyl(0.32, 0.18, 0.3, 10), Transform3D(basis, p + Vector3(0, 0.15, 0)), M["trim"], 1)
		add(Kit.cyl(0.22, 0.22, 0.06, 10), Transform3D(basis, p - Vector3(0, 0.02, 0)), gm, 1)
	else:
		add(Kit.bbox(Vector3(0.5, 0.3, 0.35), 0.03), Transform3D(basis, p), M["trim"], 1)
		add(Kit.bbox(Vector3(0.38, 0.16, 0.37), 0.0), Transform3D(basis, p - Vector3(0, 0.06, 0)), gm, 1)
	glow_light(p - Vector3(0, 0.4, 0), color, reach, 2.2)


## Cable colgante entre dos puntos (catenaria aproximada).
func cable(a: Vector3, b: Vector3, sag := 1.2, mat_key := "rubber") -> void:
	var prev := a
	for i in range(1, 7):
		var t := i / 6.0
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		add(Kit.cyl(0.03, 0.03, prev.distance_to(p), 4, false), Kit.span(prev, p), M[mat_key], 2)
		prev = p


## Caldera vertical: cuerpo con bandas, faldón, cúpula, boca de hombre, manómetros y escalera.
func boiler(p: Vector3, r := 2.2, h := 9.0, mat_key := "paint") -> void:
	var mat: Material = M[mat_key]
	add(Kit.cyl(r * 1.08, r * 1.08, 1.0, 20), Kit.at(p + Vector3(0, 0.5, 0)), M["trim"], 0)
	add(Kit.cyl(r, r, h - 1.0, 20, false), Kit.at(p + Vector3(0, 1.0 + (h - 1.0) * 0.5, 0)), mat, 0)
	add(Kit.cyl(r, r * 0.55, r * 0.55, 20), Kit.at(p + Vector3(0, h + r * 0.275, 0)), mat, 0)
	add(Kit.cyl(r * 0.55, r * 0.2, r * 0.3, 14), Kit.at(p + Vector3(0, h + r * 0.55 + r * 0.15, 0)), M["trim"], 1)
	var y := 2.0
	while y < h - 0.5:
		add(Kit.torus(r + 0.02, 0.07, TAU, 20, 5), Kit.at(p + Vector3(0, y, 0)), M["trim"], 1)
		y += 1.8
	# boca de hombre y manómetros
	add(Kit.cyl(0.55, 0.55, 0.3, 14), Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, 2.2, r + 0.1)), M["trim"], 1)
	for k in 2:
		var g := p + Vector3(0.6 * (k * 2 - 1), 3.6, r + 0.12)
		add(Kit.cyl(0.16, 0.16, 0.08, 10), Transform3D(Basis(Vector3.RIGHT, PI / 2), g), M["steel"], 2)
		add(Kit.cyl(0.12, 0.12, 0.02, 10), Transform3D(Basis(Vector3.RIGHT, PI / 2), g + Vector3(0, 0, 0.05)), M["glow_amber"] if k == 0 else M["glow_red"], 2)
	# escalera de mano
	var lx := p + Vector3(-r - 0.25, 0, 0)
	for s: float in [-0.25, 0.25]:
		add(Kit.bbox(Vector3(0.05, h, 0.05), 0.0), Kit.at(lx + Vector3(0, h * 0.5, s)), M["steel"], 2)
	var ry := 0.5
	while ry < h:
		add(Kit.bbox(Vector3(0.04, 0.04, 0.5), 0.0), Kit.at(lx + Vector3(0, ry, 0)), M["steel"], 2)
		ry += 0.4
	col_cyl(p + Vector3(0, h * 0.5, 0), r * 1.05, h)


## Turbina horizontal sobre bancada, con anillos, cono de admisión y escape.
func turbine(p: Vector3, r := 2.0, l := 9.0, yaw_deg := 0.0, mat_key := "paint2") -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	var axis := basis * Basis(Vector3.RIGHT, PI / 2)    # cilindros a lo largo de -z local
	var fwd := -basis.z
	var cy := p.y + 1.2 + r
	var c := Vector3(p.x, cy, p.z)
	var mat: Material = M[mat_key]
	# bancada
	add(Kit.bbox(Vector3(r * 2.2, 1.2, l * 0.9), 0.08), Transform3D(basis, p + Vector3(0, 0.6, 0)), M["concrete"], 0)
	for s: float in [-0.3, 0.3]:
		add(Kit.bbox(Vector3(r * 2.0, r * 0.9, 0.5), 0.05), Transform3D(basis, p + fwd * l * s + Vector3(0, 1.2 + r * 0.45, 0)), M["trim"], 0)
	# carcasa
	add(Kit.cyl(r, r, l * 0.7, 20, false), Transform3D(axis, c), mat, 0)
	add(Kit.cyl(r, r * 0.45, l * 0.2, 20), Transform3D(axis, c + fwd * l * 0.45), mat, 0)
	add(Kit.cyl(r * 1.15, r, l * 0.12, 20), Transform3D(axis * Basis(Vector3.RIGHT, PI), c - fwd * l * 0.41), M["trim"], 0)
	add(Kit.cyl(r * 0.85, r * 0.85, 0.05, 16), Transform3D(axis, c - fwd * (l * 0.47 + 0.01)), M["glow_red"], 1)
	for k in 5:
		add(Kit.torus(r + 0.03, 0.09, TAU, 20, 5), Transform3D(axis * Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.RIGHT, PI / 2), c + fwd * l * (-0.3 + k * 0.15)), M["trim"], 1)
	# tuberías laterales
	pipe([c + basis.x * (r + 0.3) + fwd * l * 0.3, c + basis.x * (r + 0.3) - fwd * l * 0.3, Vector3(c.x, p.y + 0.3, c.z) + basis.x * (r + 0.3) - fwd * l * 0.3], 0.18, "steel", 1)
	col(Transform3D(basis, p + Vector3(0, (1.2 + r * 2.0) * 0.5, 0)), Vector3(r * 2.1, 1.2 + r * 2.0, l * 0.95))


## Conducto de ventilación rectangular con bridas.
func duct(a: Vector3, b: Vector3, w := 1.4, h := 1.0, mat_key := "steel", collide := false) -> void:
	var l := a.distance_to(b)
	var xf := Kit.along(a, b)
	add(Kit.bbox(Vector3(w, h, l), 0.04), xf, M[mat_key], 1)
	var n := maxi(1, int(l / 2.2))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		add(Kit.bbox(Vector3(w + 0.12, h + 0.12, 0.1), 0.0), Transform3D(xf.basis, p), M["trim"], 2)
	if collide:
		col(xf, Vector3(w, h, l))


## Contenedor de carga (cobertura), con nervios, puertas y cierres.
func container(p: Vector3, yaw_deg := 0.0, color := Color(0.45, 0.12, 0.08), stack := 1) -> void:
	var mat := Mats.surface(0, color, Color(0.32, 0.14, 0.06), Vector2(0.28, 3.0), 0.55, 0.6, 0.45, 0.55)
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	for k in stack:
		var c := p + Vector3(0, 1.3 + 2.6 * k, 0)
		add(Kit.bbox(Vector3(2.44, 2.6, 6.06), 0.05), Transform3D(basis, c), mat, 0)
		for s: float in [-1.0, 1.0]:
			for t: float in [-1.0, 1.0]:
				add(Kit.bbox(Vector3(0.16, 2.62, 0.16), 0.0), Transform3D(basis, c + basis.x * (1.15 * s) - basis.z * (2.96 * t)), M["trim"], 1)
		for q in 4:
			add(Kit.bbox(Vector3(0.06, 2.3, 0.06), 0.0), Transform3D(basis, c - basis.z * 3.05 + basis.x * (-0.75 + q * 0.5)), M["steel"], 2)
	col(Transform3D(basis, p + Vector3(0, 1.3 * stack, 0)), Vector3(2.44, 2.6 * stack, 6.06))


## Bidón.
func barrel(p: Vector3, color := Color(0.5, 0.2, 0.08)) -> void:
	var mat := Mats.surface(4, color, Color(0.3, 0.12, 0.05), Vector2(1, 1), 0.6, 0.6, 0.4, 0.6)
	add(Kit.cyl(0.3, 0.3, 0.9, 10), Kit.at(p + Vector3(0, 0.45, 0)), mat, 1)
	for y: float in [0.25, 0.65]:
		add(Kit.torus(0.31, 0.025, TAU, 10, 4), Kit.at(p + Vector3(0, y, 0)), M["trim"], 2)
	col_cyl(p + Vector3(0, 0.45, 0), 0.3, 0.9)


## Piscina de líquido incandescente: superficie, borde, daño, brasas y luz.
func lava_pool(x0: float, x1: float, z0: float, z1: float, surface_y := -0.4, rim := true, mat_key := "lava") -> void:
	var c := Vector3((x0 + x1) * 0.5, surface_y, (z0 + z1) * 0.5)
	var size := Vector3(absf(x1 - x0), 0.05, absf(z1 - z0))
	_tiled_box(c, size, M[mat_key], 0, 16.0)
	col_hazard_floor(c - Vector3(0, 0.5, 0), Vector3(size.x, 0.6, size.z))
	hazards.append({"area": aabb(x0, x1, surface_y - 3.0, surface_y + 0.7, z0, z1), "dps": 60.0, "lift": 9.0})
	if rim:
		for s: float in [-1.0, 1.0]:
			box(Vector3(size.x + 0.6, 0.5, 0.3), Kit.at(Vector3(c.x, surface_y + 0.15, c.z + s * (size.z * 0.5 + 0.15))), M["brick_hot"], 1, 0.03)
			box(Vector3(0.3, 0.5, size.z), Kit.at(Vector3(c.x + s * (size.x * 0.5 + 0.15), surface_y + 0.15, c.z)), M["brick_hot"], 1, 0.03)
	var area := size.x * size.z
	embers(c + Vector3(0, 0.5, 0), Vector3(size.x * 0.45, 0.2, size.z * 0.45), clampi(int(area / 12.0), 8, 40))
	var lights := clampi(int(maxf(size.x, size.z) / 14.0), 1, 4)
	var long_x := size.x >= size.z
	for i in lights:
		var t := (i + 0.5) / lights
		var lp := Vector3(lerpf(x0, x1, t) if long_x else c.x, surface_y + 1.5, c.z if long_x else lerpf(z0, z1, t))
		glow_light(lp, Color(1.0, 0.42, 0.1), maxf(14.0, minf(size.x, size.z) * 1.6), 2.6)


## Montón de escombros (los trozos grandes tienen colisión aproximada).
func rubble(c: Vector3, radius := 3.0, count := 10, seed := 0, mat_key := "rock", collide := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 13
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var s := rng.randf_range(0.25, 0.9) * (1.0 - d / radius * 0.5)
		var p := c + Vector3(cos(a) * d, s * 0.35, sin(a) * d)
		var xf := Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)), p)
		add(Kit.rock(s, rng.randi() % 8), xf, M[mat_key], 2 if s < 0.5 else 1)
		if collide and s > 0.7:
			col_box(p, Vector3(s * 1.2, s * 0.7, s * 1.2), rng.randf() * 90.0)


## Viga caída en diagonal (estructura derrumbada; sirve de rampa).
func fallen_beam(a: Vector3, b: Vector3, h := 0.8) -> void:
	ibeam(a, b, h, 0.5, "trim", 0)
	var xf := Kit.along(a, b)
	col(xf, Vector3(0.6, h, a.distance_to(b)))


## Franja de aviso pintada en el suelo.
func floor_stripe(c: Vector3, size: Vector2, yaw_deg := 0.0) -> void:
	add(Kit.bbox(Vector3(size.x, 0.02, size.y), 0.0), Kit.at(c + Vector3(0, 0.01, 0), yaw_deg), M["hazard"], 1)


## Ventilador de pared (gira).
func fan(p: Vector3, r := 1.6, yaw_deg := 0.0) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	add(Kit.torus(r, 0.18, TAU, 20, 6), Transform3D(basis * Basis(Vector3.RIGHT, PI / 2), p), M["trim"], 1)
	add(Kit.bbox(Vector3(r * 2.4, r * 2.4, 0.3), 0.05), Transform3D(basis, p - basis.z * -0.25), M["dark"], 1)
	var rotor := Node3D.new()
	rotor.transform = Transform3D(basis, p)
	add_child(rotor)
	var bm := Kit.bbox(Vector3(0.36, r * 0.92, 0.05), 0.0)
	for k in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = M["steel"]
		mi.transform = Transform3D(Basis(Vector3.BACK, k * TAU / 6) * Basis(Vector3.UP, 0.4), Basis(Vector3.BACK, k * TAU / 6) * Vector3(0, r * 0.48, 0))
		mi.visibility_range_end = RANGE_MEDIUM
		rotor.add_child(mi)
	animate(func(dt: float) -> void: rotor.rotate_object_local(Vector3.BACK, dt * 2.5))


## Cartel luminoso rectangular (salidas, avisos).
func sign_panel(p: Vector3, size: Vector2, yaw_deg := 0.0, color := Color(1.0, 0.2, 0.1)) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	add(Kit.bbox(Vector3(size.x + 0.2, size.y + 0.2, 0.12), 0.02), Transform3D(basis, p), M["trim"], 1)
	add(Kit.bbox(Vector3(size.x, size.y, 0.02), 0.0), Transform3D(basis, p + basis.z * 0.07), Art.glow(color, 2.2), 1)
	glow_light(p + basis.z * 1.0, color, 6.0, 0.8)


## Puerta industrial gigante de dos hojas (se abre hacia los lados al terminar el nivel).
func gate(c: Vector3, width := 14.0, height := 12.0, yaw_deg := 0.0) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	var right := basis.x
	# marco: pilares con franjas de aviso, dintel con luces
	for s: float in [-1.0, 1.0]:
		var pc := c + right * s * (width * 0.5 + 1.0) + Vector3(0, (height + 2.0) * 0.5, 0)
		add(Kit.bbox(Vector3(2.0, height + 2.0, 2.4), 0.1), Transform3D(basis, pc), M["trim"], 0)
		add(Kit.bbox(Vector3(2.06, 1.2, 2.46), 0.0), Transform3D(basis, pc - Vector3(0, (height + 2.0) * 0.5 - 0.6, 0)), M["hazard"], 1)
		col(Transform3D(basis, pc), Vector3(2.0, height + 2.0, 2.4))
	var lc := c + Vector3(0, height + 1.5, 0)
	add(Kit.bbox(Vector3(width + 4.0, 3.0, 2.6), 0.1), Transform3D(basis, lc), M["trim"], 0)
	add(Kit.bbox(Vector3(width + 4.06, 0.5, 2.66), 0.0), Transform3D(basis, lc - Vector3(0, 1.3, 0)), M["hazard"], 1)
	for k in 5:
		var lp := lc + right * (-width * 0.4 + k * width * 0.2) + basis.z * 1.35 - Vector3(0, 0.6, 0)
		add(Kit.cyl(0.25, 0.25, 0.25, 10), Transform3D(basis * Basis(Vector3.RIGHT, PI / 2), lp), M["glow_red"], 1)
	glow_light(lc + basis.z * 3.0 - Vector3(0, 3, 0), Color(1.0, 0.15, 0.08), 18.0, 1.6)
	glow_light(lc - basis.z * 3.0 - Vector3(0, 3, 0), Color(1.0, 0.15, 0.08), 18.0, 1.6)
	# hojas
	var ribs := Mats.surface(0, Color(0.24, 0.23, 0.22), Color(0.35, 0.15, 0.06), Vector2(1.5, 0.75), 0.5, 0.65, 0.6, 0.5)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.transform = Transform3D(basis, c + right * s * (width * 0.25))
		add_child(leaf)
		var parts := [[Vector3(width * 0.5, height, 0.8), Vector3(0, height * 0.5, 0), ribs],
			[Vector3(width * 0.5 + 0.02, 1.0, 0.86), Vector3(0, 0.5, 0), M["hazard"]],
			[Vector3(0.3, height, 0.9), Vector3(-s * width * 0.25 + s * 0.15, height * 0.5, 0), M["trim"]]]
		for k in 6:
			parts.append([Vector3(width * 0.5 - 0.4, 0.35, 0.95), Vector3(0, 1.8 + k * (height - 2.5) / 5.0, 0), M["trim"]])
		for q in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = Kit.bbox(q[0], 0.04)
			mi.material_override = q[2]
			mi.position = q[1]
			leaf.add_child(mi)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(width * 0.5, height, 0.8)
		cs.shape = bs
		cs.position = Vector3(0, height * 0.5, 0)
		body.add_child(cs)
		leaf.add_child(body)
		gate_part(leaf, right * s * (width * 0.5 - 0.3))


# ============================================================ fundición

## Horno gigante de ladrillo refractario con boca incandescente, zunchos y chimenea.
func furnace(p: Vector3, w := 12.0, d := 10.0, h := 14.0, yaw_deg := 0.0) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	var front := basis.z
	var right := basis.x
	add(Kit.bbox(Vector3(w, h, d), 0.15), Transform3D(basis, p + Vector3(0, h * 0.5, 0)), M["brick_hot"], 0)
	col(Transform3D(basis, p + Vector3(0, h * 0.5, 0)), Vector3(w, h, d))
	occluder(p + Vector3(0, h * 0.5, 0), Vector3(w * 0.9, h * 0.9, d * 0.9), yaw_deg)
	# contrafuertes y zunchos
	for s: float in [-1.0, -0.33, 0.33, 1.0]:
		add(Kit.bbox(Vector3(0.9, h + 0.4, d + 0.5), 0.05), Transform3D(basis, p + right * s * (w * 0.5 - 0.3) + Vector3(0, h * 0.5 + 0.2, 0)), M["trim"], 0)
	for y in [h * 0.3, h * 0.65, h - 0.4]:
		add(Kit.bbox(Vector3(w + 0.3, 0.4, d + 0.3), 0.04), Transform3D(basis, p + Vector3(0, y, 0)), M["trim"], 1)
	# boca: marco, interior incandescente y labio de colada
	var mw := w * 0.42
	var mh := h * 0.3
	var mc := p + front * (d * 0.5) + Vector3(0, 1.2 + mh * 0.5, 0)
	add(Kit.bbox(Vector3(mw + 1.2, mh + 1.0, 0.8), 0.08), Transform3D(basis, mc + front * 0.3), M["trim"], 0)
	add(Kit.bbox(Vector3(mw, mh, 0.1), 0.0), Transform3D(basis, mc + front * 0.72), M["lava"], 0)
	add(Kit.bbox(Vector3(mw * 0.6, 0.35, 2.4), 0.05), Transform3D(basis, p + front * (d * 0.5 + 1.0) + Vector3(0, 1.0, 0)), M["trim"], 1)
	add(Kit.bbox(Vector3(mw * 0.4, 0.06, 2.2), 0.0), Transform3D(basis, p + front * (d * 0.5 + 1.0) + Vector3(0, 1.2, 0)), M["lava"], 1)
	glow_light(mc + front * 3.0, Color(1.0, 0.45, 0.12), 20.0, 2.0)
	embers(mc + front * 1.5, Vector3(mw * 0.4, mh * 0.3, 0.6), 16)
	# chimenea del horno
	chimney(p + Vector3(0, h, 0) - front * (d * 0.15), minf(w, d) * 0.18, h * 0.9, false)


## Chimenea alta de ladrillo con anillos de acero, remate y baliza roja.
func chimney(p: Vector3, r := 2.0, h := 30.0, base := true) -> void:
	if base:
		add(Kit.bbox(Vector3(r * 3.0, 3.0, r * 3.0), 0.1), Kit.at(p + Vector3(0, 1.5, 0)), M["concrete"], 0)
		col_box(p + Vector3(0, h * 0.5, 0), Vector3(r * 2.0, h, r * 2.0))
	add(Kit.cyl(r, r * 0.78, h, 18, false), Kit.at(p + Vector3(0, h * 0.5, 0)), M["brick"], 0)
	var y := 4.0
	while y < h - 1.0:
		var rr := lerpf(r, r * 0.78, y / h)
		add(Kit.torus(rr + 0.03, 0.1, TAU, 18, 5), Kit.at(p + Vector3(0, y, 0)), M["trim"], 1)
		y += 4.5
	add(Kit.torus(r * 0.8, 0.22, TAU, 18, 6), Kit.at(p + Vector3(0, h, 0)), M["trim"], 0)
	add(Kit.cyl(r * 0.7, r * 0.7, 0.1, 16), Kit.at(p + Vector3(0, h - 0.4, 0)), M["lava"], 1)
	add(Kit.cyl(0.25, 0.25, 0.4, 8), Kit.at(p + Vector3(r * 0.8, h + 0.3, 0)), M["glow_red"], 1)
	smoke(p + Vector3(0, h + 1.0, 0), r * 0.6, 8, Color(0.1, 0.08, 0.08, 0.6), 2.5)


## Grúa puente: dos vigas carril sobre columnas, puente móvil, carro y cuchara de colada
## colgando de cadenas. El puente recorre el carril de un extremo a otro.
func crane(a: Vector3, b: Vector3, span := 14.0, travel_time := 18.0, ladle := true, columns := true, hang := 8.0) -> void:
	var xf := Kit.along(a, b)
	var basis := xf.basis
	var right := basis.x
	var l := a.distance_to(b)
	for s: float in [-1.0, 1.0]:
		var ra := a + right * s * span * 0.5
		var rb := b + right * s * span * 0.5
		ibeam(ra, rb, 1.2, 0.6, "paint", 0)
		var n := maxi(1, int(l / 12.0))
		for k in n + 1:
			var cp := ra.lerp(rb, float(k) / n)
			if columns and cp.y > 1.0:
				_hcolumn(Vector3(cp.x, 0.0, cp.z), cp.y - 0.6, 0.8, basis, M["trim"], 0)
				col_box(Vector3(cp.x, (cp.y - 0.6) * 0.5, cp.z), Vector3(0.8, cp.y - 0.6, 0.8))
	var bridge := Node3D.new()
	add_child(bridge)
	var meshes := [[Kit.bbox(Vector3(span + 1.0, 1.4, 1.2), 0.06), Vector3(0, 1.2, 0.8), M["paint"]],
		[Kit.bbox(Vector3(span + 1.0, 1.4, 1.2), 0.06), Vector3(0, 1.2, -0.8), M["paint"]],
		[Kit.bbox(Vector3(span + 1.0, 0.5, 2.8), 0.0), Vector3(0, 2.1, 0), M["hazard"]],
		[Kit.bbox(Vector3(2.6, 1.6, 3.0), 0.08), Vector3(0, 0.6, 0), M["trim"]],
		[Kit.cyl(1.1, 1.1, 0.12, 12), Vector3(0, -0.2, 0), M["glow_amber"]]]
	var chain_len := hang
	if ladle:
		for s: float in [-0.5, 0.5]:
			for k in int(chain_len / 0.3):
				var lk := Kit.bbox(Vector3(0.05 if k % 2 else 0.16, 0.3, 0.16 if k % 2 else 0.05), 0.0)
				meshes.append([lk, Vector3(s, -0.3 - k * 0.3, 0), M["steel"]])
		var ly := -chain_len - 1.4
		meshes.append([Kit.cyl(1.0, 1.4, 2.2, 16), Vector3(0, ly, 0), M["trim"]])
		meshes.append([Kit.torus(1.42, 0.12, TAU, 16, 5), Vector3(0, ly + 1.1, 0), M["steel"]])
		meshes.append([Kit.cyl(1.3, 1.3, 0.06, 16), Vector3(0, ly + 0.95, 0), M["lava"]])
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.material_override = m[2]
		mi.position = m[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bridge.add_child(mi)
	var phase := randf() * TAU
	var t := [phase]
	animate(func(dt: float) -> void:
		t[0] += dt * TAU / travel_time
		var k := 0.5 - 0.5 * cos(t[0])
		bridge.transform = Transform3D(basis, a.lerp(b, k) + Vector3(0, 0.6, 0)))


## Prensa hidráulica: yunque, columnas, corona, cilindros y martillo que golpea con aviso.
func press(p: Vector3, w := 5.0, d := 4.0, h := 7.0, period := 3.2, offset := 0.0) -> void:
	add(Kit.bbox(Vector3(w + 1.0, 1.0, d + 1.0), 0.08), Kit.at(p + Vector3(0, 0.5, 0)), M["trim"], 0)
	add(Kit.bbox(Vector3(w, 0.06, d), 0.0), Kit.at(p + Vector3(0, 1.03, 0)), M["hazard"], 1)
	col_box(p + Vector3(0, 0.5, 0), Vector3(w + 1.0, 1.0, d + 1.0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var cp := p + Vector3(sx * (w * 0.5 + 0.2), 0, sz * (d * 0.5 + 0.2))
			add(Kit.cyl(0.32, 0.32, h, 12), Kit.at(cp + Vector3(0, h * 0.5, 0)), M["steel"], 0)
			col_cyl(cp + Vector3(0, h * 0.5, 0), 0.32, h)
	add(Kit.bbox(Vector3(w + 1.6, 1.6, d + 1.6), 0.1), Kit.at(p + Vector3(0, h + 0.8, 0)), M["paint"], 0)
	for sx: float in [-0.25, 0.25]:
		add(Kit.cyl(0.6, 0.6, 2.4, 14), Kit.at(p + Vector3(sx * w, h + 2.6, 0)), M["steel"], 1)
	var warn := MeshInstance3D.new()
	warn.mesh = Kit.cyl(0.3, 0.3, 0.3, 10)
	var warn_mat := StandardMaterial3D.new()
	warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warn_mat.albedo_color = Color(0.25, 0.04, 0.03)
	warn.material_override = warn_mat
	warn.position = p + Vector3(0, h + 1.75, d * 0.5 + 0.85)
	warn.rotation.x = PI / 2
	add_child(warn)
	var ram := Node3D.new()
	add_child(ram)
	var rm := MeshInstance3D.new()
	rm.mesh = Kit.bbox(Vector3(w - 0.2, 1.2, d - 0.2), 0.08)
	rm.material_override = M["trim"]
	ram.add_child(rm)
	var rod := MeshInstance3D.new()
	rod.mesh = Kit.cyl(0.35, 0.35, h, 10)
	rod.material_override = M["steel"]
	rod.position = Vector3(0, h * 0.5 + 0.6, 0)
	ram.add_child(rod)
	var stripe := MeshInstance3D.new()
	stripe.mesh = Kit.bbox(Vector3(w - 0.15, 0.3, d - 0.15), 0.0)
	stripe.material_override = M["hazard"]
	stripe.position = Vector3(0, -0.45, 0)
	ram.add_child(stripe)
	var top_y := p.y + h - 0.6
	var low_y := p.y + 1.65
	var st := {"t": offset}
	var area := aabb(p.x - w * 0.5, p.x + w * 0.5, p.y + 1.0, p.y + 3.2, p.z - d * 0.5, p.z + d * 0.5)
	# 0..0.55 arriba (aviso en el último tercio), 0.55..0.65 baja de golpe, 0.65..1 sube.
	var phase_of := func() -> float: return fposmod(st["t"] / period, 1.0)
	animate(func(dt: float) -> void:
		st["t"] += dt
		var ph: float = phase_of.call()
		var y := top_y
		if ph >= 0.55 and ph < 0.65:
			y = lerpf(top_y, low_y, (ph - 0.55) / 0.1)
		elif ph >= 0.65:
			y = lerpf(low_y, top_y, (ph - 0.65) / 0.35)
		ram.position = Vector3(p.x, y, p.z)
		var warning := ph > 0.3 and ph < 0.65
		warn_mat.albedo_color = Color(1.0, 0.1, 0.05) if warning and fmod(st["t"] * 6.0, 1.0) < 0.6 else Color(0.25, 0.04, 0.03))
	var slamming := func() -> bool:
		var ph: float = phase_of.call()
		return ph > 0.6 and ph < 0.7
	timed_hazards.append({"area": area, "active": slamming, "damage": 45.0, "push": 14.0})
	glow_light(p + Vector3(0, h + 2.0, d * 0.5 + 2.0), Color(1.0, 0.2, 0.1), 8.0, 0.8)


## Cinta transportadora: bastidor, patas, rodillos y banda que se mueve (y te arrastra).
func conveyor(a: Vector3, b: Vector3, w := 3.0, speed := 6.0) -> void:
	var xf := Kit.along(a, b)
	var basis := xf.basis
	var right := basis.x
	var fwd := -basis.z
	var l := a.distance_to(b)
	var mid := (a + b) * 0.5
	var scroll := Vector2.ZERO
	if absf(fwd.x) > absf(fwd.z):
		scroll = Vector2(-signf(fwd.x) * speed, 0)
	else:
		scroll = Vector2(0, -signf(fwd.z) * speed)
	var belt := Mats.surface(3, Color(0.12, 0.11, 0.1), Color(0.1, 0.1, 0.1), Vector2(1, 1), 0.0, 0.3, 0.3, 0.8, 0.0, scroll)
	add(Kit.bbox(Vector3(w, 0.12, l), 0.0), Transform3D(basis, mid - Vector3(0, 0.06, 0)), belt, 0)
	col(Transform3D(basis, mid - Vector3(0, 0.35, 0)), Vector3(w + 0.6, 0.7, l))
	for s: float in [-1.0, 1.0]:
		add(Kit.extrude(_c_profile(0.5, 0.15), l, "Cb"), Transform3D(basis * Basis(Vector3.FORWARD, PI * (0.0 if s > 0 else 1.0)), mid + right * s * (w * 0.5 + 0.05) - Vector3(0, 0.2, 0)), M["paint"], 0)
		add(Kit.bbox(Vector3(0.06, 0.1, l), 0.0), Transform3D(basis, mid + right * s * (w * 0.5 + 0.12) + Vector3(0, 0.1, 0)), M["hazard"], 1)
	var n := int(l / 0.7)
	for k in n:
		var p := mid + fwd * (-l * 0.5 + (k + 0.5) * l / n) - Vector3(0, 0.22, 0)
		add(Kit.cyl(0.12, 0.12, w, 8, false), Transform3D(basis * Basis(Vector3.FORWARD, PI / 2), p), M["steel"], 2)
	var nl := maxi(1, int(l / 4.0))
	for k in nl + 1:
		var p := mid + fwd * (-l * 0.5 + l * k / nl)
		if p.y > 0.8:
			for s: float in [-1.0, 1.0]:
				add(Kit.bbox(Vector3(0.18, p.y - 0.4, 0.18), 0.02), Transform3D(basis, Vector3(p.x, (p.y - 0.4) * 0.5, p.z) + right * s * (w * 0.5 - 0.1)), M["trim"], 1)
	var ab := AABB(mid, Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			ab = ab.expand(mid + right * s * w * 0.5 + fwd * t * l * 0.5)
	ab = ab.grow(0.1)
	ab.position.y = minf(a.y, b.y) - 0.2
	ab.size.y = 1.2
	pushers.append({"area": ab, "vel": fwd * speed})
	# lingotes incandescentes viajando por la banda
	for k in 3:
		var ingot := MeshInstance3D.new()
		ingot.mesh = Kit.bbox(Vector3(0.6, 0.3, 1.1), 0.05)
		ingot.material_override = M["lava"]
		add_child(ingot)
		var st := {"t": float(k) / 3.0}
		animate(func(dt: float) -> void:
			st["t"] = fmod(st["t"] + dt * speed / l, 1.0)
			ingot.transform = Transform3D(basis, a.lerp(b, st["t"]) + Vector3(0, 0.15, 0)))


## Canal de metal fundido en línea recta, con muretes a ambos lados.
func molten_channel(a: Vector2, b: Vector2, width := 4.0, surface_y := -0.6, bank_h := 0.6) -> void:
	var x0 := minf(a.x, b.x) - (width * 0.5 if absf(a.y - b.y) > absf(a.x - b.x) else 0.0)
	var x1 := maxf(a.x, b.x) + (width * 0.5 if absf(a.y - b.y) > absf(a.x - b.x) else 0.0)
	var z0 := minf(a.y, b.y) - (width * 0.5 if absf(a.x - b.x) >= absf(a.y - b.y) else 0.0)
	var z1 := maxf(a.y, b.y) + (width * 0.5 if absf(a.x - b.x) >= absf(a.y - b.y) else 0.0)
	lava_pool(x0, x1, z0, z1, surface_y, false)
	var along_x := absf(a.x - b.x) >= absf(a.y - b.y)
	for s: float in [-1.0, 1.0]:
		var c := Vector3((x0 + x1) * 0.5, surface_y + bank_h * 0.5, (z0 + z1) * 0.5)
		var size := Vector3(x1 - x0, bank_h + 0.6, 0.5) if along_x else Vector3(0.5, bank_h + 0.6, z1 - z0)
		if along_x:
			c.z += s * ((z1 - z0) * 0.5 + 0.25)
		else:
			c.x += s * ((x1 - x0) * 0.5 + 0.25)
		c.y = surface_y + (bank_h - 0.6) * 0.5 + 0.3
		box(size, Kit.at(c), M["brick_hot"], 0, 0.05)
		col_box(c, size)


## Plataforma colgada de cadenas sobre el vacío.
func hanging_platform(c: Vector3, size: Vector3, chain_top := 30.0, wallrun := false) -> void:
	platform(c, size, "floor", "hazard" if not wallrun else "trim", wallrun)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := c + Vector3(sx * (size.x * 0.5 - 0.3), size.y * 0.5, sz * (size.z * 0.5 - 0.3))
			chain_line(p, Vector3(p.x, chain_top, p.z))


func chain_line(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var n := int(l / 0.5)
	var xf := Kit.span(a, b)
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		add(Kit.bbox(Vector3(0.06 if k % 2 else 0.2, 0.52, 0.2 if k % 2 else 0.06), 0.0), Transform3D(xf.basis, p), M["steel"], 1 if k % 3 == 0 else 2)


## Chorro de metal fundido cayendo (visual).
func molten_fall(top: Vector3, bottom_y: float, r := 0.6) -> void:
	add(Kit.cyl(r, r * 0.8, top.y - bottom_y, 10, false), Kit.at(Vector3(top.x, (top.y + bottom_y) * 0.5, top.z)), M["lava"], 0)
	glow_light(Vector3(top.x, bottom_y + 2.0, top.z), Color(1.0, 0.45, 0.1), 14.0, 1.4)
	embers(Vector3(top.x, bottom_y + 0.5, top.z), Vector3(1.5, 0.3, 1.5), 10)
	smoke(Vector3(top.x, bottom_y + 1.0, top.z), 1.0, 5, Color(0.25, 0.2, 0.18, 0.4), 2.0)


# ============================================================ ciudad

## Rascacielos: podio con escaparates y marquesina, fuste con fachada de ventanas y
## costillas verticales, retranqueo, coronación con maquinaria y antena; puede estar
## partido (sin remate, vigas al aire y fuego).
func tower(x0: float, x1: float, z0: float, z1: float, h: float, seed := 0, broken := false, collide := true, wallrun := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + 7
	var c := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	var w := absf(x1 - x0)
	var d := absf(z1 - z0)
	var wall_col := Color(0.16, 0.16, 0.18).lerp(Color(0.3, 0.27, 0.24), rng.randf())
	var lit: Color = [Color(1.0, 0.55, 0.25), Color(0.9, 0.85, 0.7), Color(0.4, 0.8, 1.0)][rng.randi() % 3]
	var fac := Mats.facade(wall_col, lit, float(seed), Vector2(rng.randf_range(2.2, 3.2), 3.6), rng.randf_range(0.04, 0.12), rng.randf_range(0.2, 0.45))
	var podium_h := 7.2
	# podio
	add(Kit.bbox(Vector3(w + 1.0, podium_h, d + 1.0), 0.1), Kit.at(c + Vector3(0, podium_h * 0.5, 0)), M["concrete"], 0)
	for s: float in [-1.0, 1.0]:
		for axis in 2:
			var face := Vector3(0, 0, s * (d * 0.5 + 0.52)) if axis == 0 else Vector3(s * (w * 0.5 + 0.52), 0, 0)
			var length := w if axis == 0 else d
			var yaw := 0.0 if axis == 0 else 90.0
			add(Kit.bbox(Vector3(length * 0.92, 3.2, 0.06), 0.0), Kit.at(c + face + Vector3(0, 2.0, 0), yaw), M["glass"], 1)
			add(Kit.bbox(Vector3(length + 1.6, 0.35, 1.8), 0.04), Kit.at(c + face * 1.02 + Vector3(0, 4.0, 0), yaw), M["trim"], 1)
			var nm := int(length / 4.0)
			for k in nm + 1:
				var off := -length * 0.46 + length * 0.92 * k / maxf(nm, 1)
				var mp := c + face + (Vector3(off, 2.0, 0) if axis == 0 else Vector3(0, 2.0, off))
				add(Kit.bbox(Vector3(0.25, 3.4, 0.2), 0.0), Kit.at(mp, yaw), M["trim"], 2)
	# fuste
	var top := h
	if broken:
		top = h * rng.randf_range(0.55, 0.8)
	var setback := top * 0.62 if top > 40.0 else top + 1.0
	var segs := [[podium_h, minf(setback, top), w, d]]
	if setback < top:
		segs.append([setback, top, w * 0.78, d * 0.78])
	for sg in segs:
		var y0: float = sg[0]
		var y1: float = sg[1]
		var sw: float = sg[2]
		var sd: float = sg[3]
		var sh := y1 - y0
		var sc := c + Vector3(0, y0 + sh * 0.5, 0)
		var ny := maxi(1, ceili(sh / 24.0))
		for k in ny:
			add(Kit.bbox(Vector3(sw, sh / ny, sd), 0.0), Kit.at(sc + Vector3(0, -sh * 0.5 + sh / ny * (k + 0.5), 0)), fac, 0)
		# costillas verticales
		for s: float in [-1.0, 1.0]:
			var nf := int(sw / 3.0)
			for k in nf + 1:
				var fx := -sw * 0.5 + sw * k / maxf(nf, 1)
				add(Kit.bbox(Vector3(0.25, sh, 0.35), 0.0), Kit.at(sc + Vector3(fx, 0, s * (sd * 0.5 + 0.15))), M["trim"], 1)
			var nf2 := int(sd / 3.0)
			for k in nf2 + 1:
				var fz := -sd * 0.5 + sd * k / maxf(nf2, 1)
				add(Kit.bbox(Vector3(0.35, sh, 0.25), 0.0), Kit.at(sc + Vector3(s * (sw * 0.5 + 0.15), 0, fz)), M["trim"], 1)
		# cornisa del tramo
		add(Kit.bbox(Vector3(sw + 0.8, 0.6, sd + 0.8), 0.05), Kit.at(c + Vector3(0, y1 - 0.3, 0)), M["trim"], 1)
	var top_w: float = segs[-1][2]
	var top_d: float = segs[-1][3]
	if not broken:
		# coronación: peto, casetas, depósito y antena con baliza
		add(Kit.bbox(Vector3(top_w * 0.4, 3.0, top_d * 0.35), 0.06), Kit.at(c + Vector3(-top_w * 0.15, top + 1.5, 0)), M["concrete"], 1)
		add(Kit.cyl(1.6, 1.6, 2.4, 12), Kit.at(c + Vector3(top_w * 0.25, top + 1.2, top_d * 0.2)), M["steel"], 1)
		var ah := rng.randf_range(8.0, 16.0)
		add(Kit.cyl(0.25, 0.08, ah, 6), Kit.at(c + Vector3(0, top + ah * 0.5, 0)), M["steel"], 1)
		add(Kit.cyl(0.3, 0.3, 0.4, 6), Kit.at(c + Vector3(0, top + ah, 0)), M["glow_red"], 1)
	else:
		# rotura: bloques desiguales, vigas al aire, fuego y humo
		for k in 5:
			var bw := rng.randf_range(0.2, 0.45) * top_w
			var bd := rng.randf_range(0.2, 0.45) * top_d
			var bh := rng.randf_range(2.0, 9.0)
			var bp := c + Vector3(rng.randf_range(-0.3, 0.3) * top_w, top + bh * 0.5, rng.randf_range(-0.3, 0.3) * top_d)
			add(Kit.bbox(Vector3(bw, bh, bd), 0.0), Kit.at(bp), fac, 0)
		for k in 6:
			var bp := c + Vector3(rng.randf_range(-0.5, 0.5) * top_w, top + rng.randf_range(0.0, 6.0), rng.randf_range(-0.5, 0.5) * top_d)
			ibeam(bp, bp + Vector3(rng.randf_range(-3, 3), rng.randf_range(1, 5), rng.randf_range(-3, 3)), 0.5, 0.3, "steel", 1)
		fire(c + Vector3(rng.randf_range(-0.2, 0.2) * top_w, top + 1.0, top_d * 0.3), 2.0, 12)
		smoke(c + Vector3(0, top + 6.0, 0), 3.0, 8, Color(0.08, 0.06, 0.06, 0.6), 3.0)
		glow_light(c + Vector3(0, top + 2.0, top_d * 0.4), Color(1.0, 0.4, 0.1), 22.0, 1.4)
	if collide:
		col_box(c + Vector3(0, podium_h * 0.5, 0), Vector3(w + 1.0, podium_h, d + 1.0), 0.0, wallrun)
		col_box(c + Vector3(0, (podium_h + top) * 0.5, 0), Vector3(w, top - podium_h, d))
	if wallrun:
		# franjas ámbar: el podio admite carrera por la pared
		for s: float in [-1.0, 1.0]:
			add(Kit.bbox(Vector3(w + 1.0, 0.14, 0.05), 0.0), Kit.at(c + Vector3(0, 5.6, s * (d * 0.5 + 0.53))), M["glow_amber"], 1)
			add(Kit.bbox(Vector3(0.05, 0.14, d + 1.0), 0.0), Kit.at(c + Vector3(s * (w * 0.5 + 0.53), 5.6, 0)), M["glow_amber"], 1)
		occluder(c + Vector3(0, top * 0.5, 0), Vector3(w * 0.95, top * 0.98, d * 0.95))


## Edificio con interior recorrible: forjados, fachada con huecos, pilares, tabiques con
## puertas, rampas entre plantas y tejado accesible.
## doors: lista de {side: "n"/"s"/"e"/"w", at: posición a lo largo del lado, w}
## roof_gaps: huecos en el peto del tejado {side, at, w} para puentes y saltos entre azoteas.
func building(x0: float, x1: float, z0: float, z1: float, floors := 2, fh := 5.0, doors: Array = [], seed := 0, ramps: Array = [], roof_gaps: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 17 + 3
	var w := x1 - x0
	var d := z1 - z0
	var wall_mat := Mats.surface(1, Color(0.32, 0.3, 0.29).lerp(Color(0.24, 0.24, 0.27), rng.randf()), Color(0.15, 0.14, 0.13), Vector2(3.0, 1.5), 0.0, 0.65, 0.0, 0.85)
	var h := floors * fh
	# forjados (planta baja: la calle) y tejado
	for f in range(1, floors + 1):
		var y := f * fh
		var holes: Array = []
		for r in ramps:
			if int(r["floor"]) == f - 1:
				holes.append(r)
		_slab_with_holes(x0, x1, z0, z1, y, holes, fh)
	# fachada con huecos de ventana (machones + antepechos + dinteles)
	var sides := {"s": [Vector2(x0, z1), Vector2(x1, z1)], "n": [Vector2(x1, z0), Vector2(x0, z0)],
		"e": [Vector2(x1, z1), Vector2(x1, z0)], "w": [Vector2(x0, z0), Vector2(x0, z1)]}
	for key in sides:
		var a: Vector2 = sides[key][0]
		var b: Vector2 = sides[key][1]
		var l := a.distance_to(b)
		var dir := (b - a) / l
		var yaw := rad_to_deg(atan2(-dir.x, -dir.y))
		var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
		var bay := 4.0
		var n := maxi(1, int(round(l / bay)))
		bay = l / n
		for f in floors:
			var y0 := f * fh
			for k in n:
				var center := a + dir * (bay * (k + 0.5))
				var door := false
				for dd in doors:
					if dd["side"] == key and absf(float(dd["at"]) - bay * (k + 0.5)) < bay * 0.5 and f == int(dd.get("floor", 0)):
						door = true
				var p := Vector3(center.x, y0, center.y)
				# machón
				var mp := Vector3(a.x + dir.x * bay * k, y0, a.y + dir.y * bay * k)
				add(Kit.bbox(Vector3(0.6, fh, 0.6), 0.04), Kit.at(mp + Vector3(0, fh * 0.5, 0), yaw), wall_mat, 0)
				col_box(mp + Vector3(0, fh * 0.5, 0), Vector3(0.6, fh, 0.6), yaw)
				var sill := 0.0 if door else 1.0
				var head := 3.4 if door else 3.6
				if sill > 0.0:
					add(Kit.bbox(Vector3(bay - 0.6, sill, 0.4), 0.02), Transform3D(basis, p + Vector3(0, sill * 0.5, 0)), wall_mat, 0)
					col(Transform3D(basis, p + Vector3(0, sill * 0.5, 0)), Vector3(bay - 0.6, sill, 0.4))
				add(Kit.bbox(Vector3(bay - 0.6, fh - head, 0.5), 0.02), Transform3D(basis, p + Vector3(0, head + (fh - head) * 0.5, 0)), wall_mat, 0)
				col(Transform3D(basis, p + Vector3(0, head + (fh - head) * 0.5, 0)), Vector3(bay - 0.6, fh - head, 0.5))
				if not door:
					# ventana rota: cristal solo en algunas, marco siempre
					if rng.randf() < 0.35:
						add(Kit.bbox(Vector3(bay - 0.7, head - sill, 0.04), 0.0), Transform3D(basis, p + Vector3(0, (sill + head) * 0.5, 0)), M["glass"], 1)
						col(Transform3D(basis, p + Vector3(0, (sill + head) * 0.5, 0)), Vector3(bay - 0.7, head - sill, 0.1))
					else:
						col(Transform3D(basis, p + Vector3(0, (sill + head) * 0.5 + 0.3, 0)), Vector3(bay - 0.7, head - sill - 0.6, 0.1))
					add(Kit.bbox(Vector3(bay - 0.6, 0.08, 0.5), 0.0), Transform3D(basis, p + Vector3(0, sill + 0.04, 0)), M["trim"], 2)
		# esquina final y peto del tejado
		add(Kit.bbox(Vector3(0.6, h, 0.6), 0.04), Kit.at(Vector3(b.x, h * 0.5, b.y)), wall_mat, 0)
		var segs: Array = [[0.0, l]]
		for g in roof_gaps:
			if g["side"] != key:
				continue
			var g0 := float(g["at"]) - float(g.get("w", 4.0)) * 0.5
			var g1 := float(g["at"]) + float(g.get("w", 4.0)) * 0.5
			var out: Array = []
			for sg in segs:
				if g1 <= sg[0] or g0 >= sg[1]:
					out.append(sg)
				else:
					if g0 > sg[0]:
						out.append([sg[0], g0])
					if g1 < sg[1]:
						out.append([g1, sg[1]])
			segs = out
		for sg in segs:
			var sl: float = sg[1] - sg[0]
			if sl < 0.2:
				continue
			var mid2: Vector2 = a + dir * ((float(sg[0]) + float(sg[1])) * 0.5)
			add(Kit.bbox(Vector3(0.35, 1.0, sl), 0.03), Transform3D(basis, Vector3(mid2.x, h + 0.5, mid2.y)), wall_mat, 1)
			col(Transform3D(basis, Vector3(mid2.x, h + 0.5, mid2.y)), Vector3(0.35, 1.0, sl))
	# pilares interiores
	var nx := maxi(1, int(w / 9.0))
	var nz := maxi(1, int(d / 9.0))
	for i in range(1, nx):
		for j in range(1, nz):
			var cp := Vector3(x0 + w * i / nx, 0, z0 + d * j / nz)
			add(Kit.bbox(Vector3(0.7, h, 0.7), 0.05), Kit.at(cp + Vector3(0, h * 0.5, 0)), M["concrete"], 0)
			col_box(cp + Vector3(0, h * 0.5, 0), Vector3(0.7, h, 0.7))
	# rampas entre plantas
	for r in ramps:
		var f: int = r["floor"]
		var base: Vector3 = r["base"]
		stairs(Vector3(base.x, f * fh, base.z), fh, 2.6, r.get("yaw", 0.0), true)
	# atrezo interior: mesas volcadas, archivadores, luces de techo rotas
	for f in floors:
		for k in int(w * d / 70.0):
			var p := Vector3(rng.randf_range(x0 + 2, x1 - 2), f * fh, rng.randf_range(z0 + 2, z1 - 2))
			var near_ramp := false
			for r in ramps:
				if Vector2(p.x, p.z).distance_to(Vector2((r["base"] as Vector3).x, (r["base"] as Vector3).z)) < 6.0:
					near_ramp = true
			if near_ramp:
				continue
			if rng.randf() < 0.6:
				add(Kit.bbox(Vector3(1.6, 0.75, 0.8), 0.03), Kit.at(p + Vector3(0, 0.38, 0), rng.randf() * 180.0), M["trim"], 2)
			else:
				add(Kit.bbox(Vector3(0.6, 1.4, 0.6), 0.03), Kit.at(p + Vector3(0, 0.7, 0), rng.randf() * 180.0, Vector3(0, 0, rng.randf_range(-20, 20))), M["paint2"], 2)
		var lc := Vector3((x0 + x1) * 0.5, (f + 1) * fh - 0.6, (z0 + z1) * 0.5)
		lamp(lc, Color(0.95, 0.85, 0.6) if f % 2 == 0 else Color(1.0, 0.3, 0.15), false)


## Forjado con huecos rectangulares para las escaleras.
func _slab_with_holes(x0: float, x1: float, z0: float, z1: float, y: float, holes: Array, fh := 5.0) -> void:
	if holes.is_empty():
		floor_slab(x0, x1, z0, z1, y, 0.4, "concrete")
		return
	# Un único hueco por forjado (suficiente aquí): se rodea con cuatro losas.
	var r: Dictionary = holes[0]
	var base: Vector3 = r["base"]
	var yaw: float = r.get("yaw", 0.0)
	var hl := 0.42 * ceilf(fh / 0.3) + 0.5
	var hx0: float
	var hx1: float
	var hz0: float
	var hz1: float
	if is_equal_approx(fposmod(yaw, 180.0), 0.0):
		hx0 = base.x - 1.5; hx1 = base.x + 1.5
		hz0 = base.z - hl if fposmod(yaw, 360.0) < 90.0 else base.z
		hz1 = base.z if fposmod(yaw, 360.0) < 90.0 else base.z + hl
	else:
		hz0 = base.z - 1.5; hz1 = base.z + 1.5
		hx0 = base.x - hl if fposmod(yaw, 360.0) < 180.0 else base.x
		hx1 = base.x if fposmod(yaw, 360.0) < 180.0 else base.x + hl
	if hz0 > z0: floor_slab(x0, x1, z0, hz0, y, 0.4, "concrete")
	if hz1 < z1: floor_slab(x0, x1, hz1, z1, y, 0.4, "concrete")
	if hx0 > x0: floor_slab(x0, hx0, hz0, hz1, y, 0.4, "concrete")
	if hx1 < x1: floor_slab(hx1, x1, hz0, hz1, y, 0.4, "concrete")


## Autopista elevada: tablero, pretiles, marcas, farolas, vigas inferiores y pilas en T.
func highway(a: Vector3, b: Vector3, w := 14.0, pillars := true, lights := true) -> void:
	var xf := Kit.along(a, b)
	var basis := xf.basis
	var right := basis.x
	var fwd := -basis.z
	var l := a.distance_to(b)
	var mid := (a + b) * 0.5
	var asphalt := Mats.surface(1, Color(0.12, 0.12, 0.13), Color(0.08, 0.08, 0.08), Vector2(6, 6), 0.0, 0.5, 0.0, 0.9)
	var n := maxi(1, ceili(l / 16.0))
	for k in n:
		var p := mid + fwd * (-l * 0.5 + l / n * (k + 0.5))
		add(Kit.bbox(Vector3(w, 0.3, l / n), 0.0), Transform3D(basis, p - Vector3(0, 0.15, 0)), asphalt, 0)
		add(Kit.bbox(Vector3(w * 0.9, 1.1, l / n), 0.06), Transform3D(basis, p - Vector3(0, 0.85, 0)), M["concrete"], 0)
	col(Transform3D(basis, mid - Vector3(0, 0.7, 0)), Vector3(w, 1.4, l))
	var jersey := PackedVector2Array([Vector2(-0.35, 0), Vector2(0.35, 0), Vector2(0.2, 0.3), Vector2(0.12, 1.0), Vector2(-0.12, 1.0), Vector2(-0.2, 0.3)])
	for s: float in [-1.0, 1.0]:
		var e := mid + right * s * (w * 0.5 - 0.35)
		add(Kit.extrude(jersey, l, "J%.1f" % l), Transform3D(basis, e), M["concrete"], 0)
		col(Transform3D(basis, e + Vector3(0, 0.5, 0)), Vector3(0.6, 1.0, l))
		add(Kit.bbox(Vector3(0.15, 0.03, l), 0.0), Transform3D(basis, mid + right * s * (w * 0.5 - 1.2) + Vector3(0, 0.01, 0)), Art.glow(Color(0.85, 0.8, 0.6), 0.9), 2)
	# línea discontinua central
	var nd := int(l / 6.0)
	for k in nd:
		add(Kit.bbox(Vector3(0.15, 0.02, 3.0), 0.0), Transform3D(basis, mid + fwd * (-l * 0.5 + 6.0 * (k + 0.5)) + Vector3(0, 0.01, 0)), Art.glow(Color(0.9, 0.7, 0.2), 0.8), 2)
	if lights:
		var nlg := int(l / 18.0)
		for k in nlg:
			var s := 1.0 if k % 2 == 0 else -1.0
			streetlight(mid + fwd * (-l * 0.5 + 18.0 * (k + 0.5)) + right * s * (w * 0.5 - 0.4), rad_to_deg(atan2(right.x * -s, right.z * -s)), k % 3 == 2)
	if pillars:
		var np := maxi(1, int(l / 20.0))
		for k in np + 1:
			var p := mid + fwd * (-l * 0.5 + l * k / np)
			var ph := p.y - 1.4
			if ph > 1.0:
				add(Kit.bbox(Vector3(2.2, ph, 2.2), 0.1), Kit.at(Vector3(p.x, ph * 0.5, p.z)), M["concrete"], 0)
				add(Kit.wedge(w * 0.8, 1.2, 2.4), Transform3D(basis * Basis(Vector3.RIGHT, PI), p - Vector3(0, 1.4, 0)), M["concrete"], 0)
				col_box(Vector3(p.x, ph * 0.5, p.z), Vector3(2.2, ph, 2.2))


## Extremo roto de un tablero de autopista: losa inclinada colgando y armaduras al aire.
func highway_break(edge: Vector3, dir: Vector3, w := 14.0, drop := 6.0, run := 9.0) -> void:
	var fwd := dir.normalized()
	var right := Vector3(-fwd.z, 0, fwd.x)
	var a := edge
	var b := edge + fwd * run + Vector3(0, -drop, 0)
	var xf := Kit.along(a, b)
	add(Kit.bbox(Vector3(w * 0.85, 1.2, a.distance_to(b)), 0.08), Transform3D(xf.basis, (a + b) * 0.5 - Vector3(0, 0.6, 0)), M["concrete"], 0)
	col(Transform3D(xf.basis, (a + b) * 0.5 - Vector3(0, 0.6, 0)), Vector3(w * 0.85, 1.2, a.distance_to(b)))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(edge.x * 13 + edge.z * 7)
	for k in 10:
		var p := b + right * rng.randf_range(-w * 0.4, w * 0.4) - Vector3(0, 0.3, 0)
		add(Kit.cyl(0.03, 0.03, 1.8, 4, false), Kit.span(p, p + fwd * rng.randf_range(0.6, 1.6) + Vector3(0, rng.randf_range(-1.2, 0.6), 0)), M["rust"] if M.has("rust") else M["steel"], 2)
	if b.y < 1.0:
		rubble(Vector3(b.x, 0, b.z) + fwd * 3.0, 4.0, 10, int(edge.x), "concrete", false)


## Farola (puede estar rota y apagada).
func streetlight(p: Vector3, yaw_deg := 0.0, broken := false) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	var tilt := Basis(Vector3.RIGHT, 0.25) if broken else Basis()
	add(Kit.cyl(0.12, 0.08, 8.0, 8), Transform3D(basis * tilt, p + Vector3(0, 4.0, 0)), M["steel"], 1)
	var head := p + (basis * tilt) * Vector3(0, 8.0, 0) + basis * Vector3(0, 0, -1.4)
	add(Kit.bbox(Vector3(0.12, 0.12, 1.6), 0.0), Transform3D(basis, head + basis * Vector3(0, 0, 0.7)), M["steel"], 2)
	add(Kit.bbox(Vector3(0.5, 0.18, 0.9), 0.03), Transform3D(basis, head), M["trim"], 2)
	if not broken:
		add(Kit.bbox(Vector3(0.4, 0.04, 0.7), 0.0), Transform3D(basis, head - Vector3(0, 0.1, 0)), Art.glow(Color(1.0, 0.75, 0.45), 2.0), 2)
		glow_light(head - Vector3(0, 2.0, 0), Color(1.0, 0.7, 0.4), 12.0, 0.9)
	col_cyl(p + Vector3(0, 2.0, 0), 0.15, 4.0)


## Coche (silueta extruida, cabina con cristal, ruedas). Puede estar calcinado y volcado.
func car(p: Vector3, yaw_deg := 0.0, color := Color(0.5, 0.1, 0.08), wrecked := false, seed := 0) -> void:
	var body_prof := PackedVector2Array([Vector2(-2.2, 0.3), Vector2(2.2, 0.3), Vector2(2.3, 0.6), Vector2(2.2, 0.95),
		Vector2(1.2, 1.05), Vector2(-1.4, 1.05), Vector2(-2.25, 0.95), Vector2(-2.3, 0.55)])
	var cab_prof := PackedVector2Array([Vector2(-1.3, 1.0), Vector2(1.0, 1.0), Vector2(0.45, 1.55), Vector2(-0.9, 1.55)])
	var paint := Mats.surface(4, color if not wrecked else Color(0.08, 0.07, 0.07), Color(0.3, 0.12, 0.05), Vector2(1, 1), 0.6 if wrecked else 0.2, 0.6, 0.6, 0.35 if not wrecked else 0.8)
	var tilt := Vector3.ZERO
	if wrecked:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		tilt = Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-12, 12))
	var basis := Basis.from_euler(Vector3(deg_to_rad(tilt.x), deg_to_rad(yaw_deg), deg_to_rad(tilt.z)))
	var side := basis * Basis(Vector3.UP, PI / 2)   # la silueta (XY) mira de lado
	add(Kit.extrude(body_prof, 1.8, "carbody"), Transform3D(side, p), paint, 0)
	add(Kit.extrude(cab_prof, 1.5, "carcab"), Transform3D(side, p), M["glass"], 0)
	for sx: float in [-1.4, 1.45]:
		for sz: float in [-0.8, 0.8]:
			add(Kit.cyl(0.36, 0.36, 0.28, 10), Transform3D(basis * Basis(Vector3.FORWARD, PI / 2), p + basis * Vector3(sz, 0.36, sx)), M["rubber"], 1)
	if not wrecked:
		for sz: float in [-0.6, 0.6]:
			add(Kit.bbox(Vector3(0.35, 0.12, 0.05), 0.0), Transform3D(basis, p + basis * Vector3(sz, 0.75, -2.3)), M["glow_white"], 2)
			add(Kit.bbox(Vector3(0.35, 0.12, 0.05), 0.0), Transform3D(basis, p + basis * Vector3(sz, 0.75, 2.32)), M["glow_red"], 2)
	else:
		if seed % 3 == 0:
			fire(p + Vector3(0, 1.2, 0), 0.8, 8)
	col(Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0)), p + Vector3(0, 0.75, 0)), Vector3(1.8, 1.5, 4.6))


## Pantalla gigante parpadeante con marco y soportes.
func screen(p: Vector3, w: float, h: float, yaw_deg := 0.0, tint := Color(1.0, 0.15, 0.1), seed := 0.0) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	add(Kit.bbox(Vector3(w + 0.6, h + 0.6, 0.5), 0.06), Transform3D(basis, p - basis.z * 0.26), M["trim"], 0)
	add(Kit.quad(w, h), Transform3D(basis, p + basis.z * 0.01), Mats.screen(tint, seed), 0)
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(0.3, 0.3, 1.6), 0.0), Transform3D(basis, p + basis.x * s * (w * 0.35) - basis.z * 1.0 + Vector3(0, h * 0.3, 0)), M["steel"], 2)
	glow_light(p + basis.z * 4.0, tint, maxf(w, h) * 1.6, 1.3)


## Letrero de neón sobre panel (algunos tubos parpadean).
func neon(p: Vector3, w: float, h: float, yaw_deg := 0.0, color := Color(1.0, 0.2, 0.6), seed := 0) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0))
	add(Kit.bbox(Vector3(w, h, 0.15), 0.03), Transform3D(basis, p), M["dark"], 1)
	var gm := Art.glow(color, 2.6)
	var flick := Mats.screen(color, float(seed))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# marco de tubo + trazos interiores
	for s: float in [-1.0, 1.0]:
		add(Kit.bbox(Vector3(w - 0.2, 0.08, 0.08), 0.0), Transform3D(basis, p + basis * Vector3(0, s * (h * 0.5 - 0.15), 0.1)), gm, 1)
		add(Kit.bbox(Vector3(0.08, h - 0.2, 0.08), 0.0), Transform3D(basis, p + basis * Vector3(s * (w * 0.5 - 0.15), 0, 0.1)), gm, 1)
	var n := int(w / 0.8)
	for k in n:
		var x := -w * 0.5 + 0.5 + (w - 1.0) * (k + 0.5) / n
		var vertical := rng.randf() < 0.5
		var size := Vector3(0.07, h * 0.5, 0.07) if vertical else Vector3(0.45, 0.07, 0.07)
		add(Kit.bbox(size, 0.0), Transform3D(basis, p + basis * Vector3(x, rng.randf_range(-0.15, 0.15) * h, 0.1)), flick if rng.randf() < 0.3 else gm, 1)
	glow_light(p + basis.z * 2.0, color, maxf(w, 6.0), 1.0)


## Cráter con borde de cascotes, fondo calcinado y humo.
func crater(c: Vector3, r := 5.0, seed := 0) -> void:
	add(Kit.cyl(r, r, 0.03, 18), Kit.at(c + Vector3(0, 0.02, 0)), M["dark"], 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in int(r * 3.0):
		var a := TAU * k / int(r * 3.0) + rng.randf() * 0.2
		var s := rng.randf_range(0.3, 0.8)
		add(Kit.rock(s, rng.randi() % 8), Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), c + Vector3(cos(a), 0.15, sin(a)) * r), M["concrete"], 2)
	smoke(c + Vector3(0, 0.5, 0), r * 0.4, 4, Color(0.12, 0.1, 0.1, 0.4), 1.0)
	embers(c + Vector3(0, 0.2, 0), Vector3(r * 0.5, 0.1, r * 0.5), 6, Color(1.0, 0.3, 0.05))


## Barrera de hormigón tipo New Jersey (cobertura).
func barrier(p: Vector3, yaw_deg := 0.0, l := 3.0) -> void:
	var jersey := PackedVector2Array([Vector2(-0.35, 0), Vector2(0.35, 0), Vector2(0.2, 0.3), Vector2(0.12, 1.0), Vector2(-0.12, 1.0), Vector2(-0.2, 0.3)])
	add(Kit.extrude(jersey, l, "jb%.1f" % l), Kit.at(p, yaw_deg), M["concrete"], 1)
	add(Kit.bbox(Vector3(0.26, 0.1, l), 0.0), Kit.at(p + Vector3(0, 0.75, 0), yaw_deg), M["hazard"], 2)
	col(Kit.at(p + Vector3(0, 0.5, 0), yaw_deg), Vector3(0.6, 1.0, l))


## Pinchos demoníacos de obsidiana con vetas incandescentes.
func spikes(c: Vector3, count := 6, h := 6.0, seed := 0, collide := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in count:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, h * 0.35)
		var sh := h * rng.randf_range(0.5, 1.0)
		var r := sh * 0.09
		var base := c + Vector3(cos(a) * d, 0, sin(a) * d)
		var tilt := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
		add(Kit.cyl(r, 0.02, sh, 6), Transform3D(tilt, base + tilt * Vector3(0, sh * 0.5, 0)), M["obsidian"], 0)
	if collide:
		col_cyl(c + Vector3(0, h * 0.3, 0), h * 0.22, h * 0.6)
	glow_light(c + Vector3(0, 1.0, 0), Color(1.0, 0.1, 0.05), h * 1.8, 1.0)


## Torre demoníaca retorcida con núcleo incandescente (escenario del futuro jefe).
func demon_tower(c: Vector3, h := 40.0, r := 6.0) -> void:
	var n := 12
	for k in n:
		var t := float(k) / n
		var rr := r * (1.0 - t * 0.7)
		var y := h * t
		var seg_h := h / n * 1.05
		var basis := Basis(Vector3.UP, t * 2.2)
		add(Kit.bbox(Vector3(rr * 1.6, seg_h, rr * 1.6), 0.15), Transform3D(basis, c + Vector3(0, y + seg_h * 0.5, 0)), M["obsidian"], 0)
		for q in 4:
			var dir := basis * Vector3(cos(q * PI / 2), 0, sin(q * PI / 2))
			var sp := c + Vector3(0, y + seg_h * 0.5, 0) + dir * rr * 0.85
			var tip := sp + dir * rr * 0.9 + Vector3(0, rr * 0.6, 0)
			add(Kit.cyl(rr * 0.18, 0.02, sp.distance_to(tip), 5), Kit.span(sp, tip), M["obsidian"], 1)
	for k in 3:
		var y := h * (0.25 + k * 0.25)
		add(Kit.torus(r * (1.0 - y / h * 0.7) * 0.95, 0.25, TAU, 16, 5), Kit.at(c + Vector3(0, y, 0)), M["glow_red"], 1)
	add(Kit.cyl(r * 0.5, r * 0.5, 3.0, 14), Kit.at(c + Vector3(0, h * 0.5, 0)), M["lava"], 0)
	col_box(c + Vector3(0, h * 0.5, 0), Vector3(r * 1.5, h, r * 1.5))
	glow_light(c + Vector3(0, 6.0, 0), Color(1.0, 0.1, 0.05), 30.0, 2.0)
	embers(c + Vector3(0, 2.0, 0), Vector3(r * 1.5, 1.0, r * 1.5), 30, Color(1.0, 0.25, 0.05))
	smoke(c + Vector3(0, h + 2.0, 0), 4.0, 8, Color(0.15, 0.03, 0.02, 0.6), 3.0)


## Puente metálico entre edificios (con hueco si está roto).
func bridge(a: Vector3, b: Vector3, w := 3.0, gap := 0.0) -> void:
	if gap <= 0.0:
		catwalk(a, b, w, {"rails": 3, "rail_mat": "paint"})
		truss(a + Kit.along(a, b).basis.x * (w * 0.5 + 0.15) - Vector3(0, 1.8, 0), b + Kit.along(a, b).basis.x * (w * 0.5 + 0.15) - Vector3(0, 1.8, 0), 1.5, "steel", 1)
		truss(a - Kit.along(a, b).basis.x * (w * 0.5 + 0.15) - Vector3(0, 1.8, 0), b - Kit.along(a, b).basis.x * (w * 0.5 + 0.15) - Vector3(0, 1.8, 0), 1.5, "steel", 1)
		return
	var l := a.distance_to(b)
	var dir := (b - a) / l
	var half := (l - gap) * 0.5
	var a2 := a + dir * half
	var b2 := b - dir * half
	catwalk(a, a2, w, {"rails": 3})
	catwalk(b2, b, w, {"rails": 3})
	# extremos doblados
	ibeam(a2, a2 + dir * 1.5 + Vector3(0, -1.2, 0), 0.4, 0.3, "steel", 1)
	ibeam(b2, b2 - dir * 1.5 + Vector3(0, -1.0, 0), 0.4, 0.3, "steel", 1)
	sparks(a2 - Vector3(0, 0.3, 0))
