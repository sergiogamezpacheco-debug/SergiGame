class_name LevelAztec
extends LevelJapan
## Piezas de la ZONA AZTECA (niveles 6-8): pirámides escalonadas con su escalinata,
## templos de cima, muros tallados con almenas, cabezas de serpiente, árboles gigantes de la
## jungla con raíces y lianas, helechos, columnas en ruinas, cuevas, torres de obsidiana,
## trampas de púas, plataformas móviles y máquinas de guerra a medio montar.
## Reutiliza de LevelJapan el suelo, las escalinatas de piedra, los acantilados y el fondo.

const JADE := Color(0.15, 1.0, 0.55)

## Plataformas móviles del nivel (las pruebas comprueban que llevan al jugador).
var movers: Array[AnimatableBody3D] = []


func aztec_palette() -> void:
	japan_palette()
	M["basalt"] = Mats.surface(2, Color(0.055, 0.05, 0.06), Color(0.02, 0.018, 0.022), Vector2(2.4, 1.2), 0.0, 0.35, 0.15, 0.45)
	M["aztec"] = Mats.surface(2, Color(0.4, 0.34, 0.27), Color(0.18, 0.14, 0.1), Vector2(1.5, 0.75), 0.1, 0.7, 0.0, 0.9)
	M["aztec_carved"] = Mats.surface(0, Color(0.33, 0.27, 0.21), Color(0.13, 0.1, 0.07), Vector2(1.1, 1.1), 0.2, 0.7, 0.0, 0.9)
	M["moss"] = Mats.surface(1, Color(0.13, 0.24, 0.07), Color(0.06, 0.12, 0.03), Vector2(2, 2), 0.0, 0.5, 0.0, 0.95)
	M["jungle"] = Mats.surface(1, Color(0.09, 0.3, 0.06), Color(0.28, 0.48, 0.08), Vector2(1, 1), 0.2, 0.2, 0.0, 0.8)
	M["jungle_dark"] = Mats.surface(1, Color(0.03, 0.1, 0.035), Color(0.14, 0.05, 0.02), Vector2(1, 1), 0.3, 0.4, 0.0, 0.9)
	M["bark"] = Mats.surface(1, Color(0.14, 0.1, 0.07), Color(0.06, 0.04, 0.03), Vector2(0.4, 2.5), 0.2, 0.6, 0.0, 0.95)
	M["jade"] = Mats.surface(4, Color(0.05, 0.38, 0.28), Color(0.02, 0.14, 0.1), Vector2(1, 1), 0.2, 0.3, 0.3, 0.35)
	M["turquoise"] = Mats.surface(4, Color(0.07, 0.42, 0.48), Color(0.03, 0.15, 0.18), Vector2(1, 1), 0.3, 0.4, 0.2, 0.5)
	M["glow_jade"] = Art.glow(JADE, 2.0)
	# castle_wall usa "ishigaki": en esta zona es piedra volcánica.
	M["ishigaki"] = M["basalt"]


# ============================================================ arquitectura

## Pirámide escalonada (talud y tablero) con escalinata frontal con alfardas. La pendiente de
## los cuerpos coincide con la de la escalera, así la escalera nunca choca con un cuerpo.
## `yaw`: la escalera mira hacia +z local girado `yaw` grados. Devuelve la altura de la cima.
func step_pyramid(c: Vector3, base: float, tiers := 4, mat_key := "aztec", yaw := 0.0, stair_w := 0.0, temple := true) -> float:
	var th := 3.2
	var inset := 5.0
	var H := th * tiers
	# la cima es la cara de arriba del último cuerpo
	var top := base - 2.0 * inset * (tiers - 1)
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var sw := stair_w if stair_w > 0.0 else maxf(5.0, top * 0.3)
	for i in tiers:
		var w := base - 2.0 * inset * i
		var y0 := c.y + th * i
		var hw := w * 0.5
		# talud inclinado y tablero tallado con cornisa
		add(LowPoly.loft([[0.0, hw, hw], [th * 0.62, hw - 0.5, hw - 0.5]], 0.25), Transform3D(b, Vector3(c.x, y0, c.z)), M[mat_key], 0)
		add(Kit.bbox(Vector3(w - 1.0, th * 0.3, w - 1.0), 0.04), Transform3D(b, Vector3(c.x, y0 + th * 0.77, c.z)), M["aztec_carved"], 0)
		add(Kit.bbox(Vector3(w - 0.7, th * 0.08, w - 0.7), 0.03), Transform3D(b, Vector3(c.x, y0 + th * 0.96, c.z)), M["basalt"], 1)
		col(Transform3D(b, Vector3(c.x, y0 + th * 0.5, c.z)), Vector3(w - 0.4, th, w - 0.4))
		# piedras de jade en las esquinas del tablero
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				add(Kit.bbox(Vector3(0.6, 0.6, 0.6), 0.05), Transform3D(b, Vector3(c.x, y0 + th * 0.77, c.z) + b * Vector3(sx * (hw - 0.45), 0, sz * (hw - 0.45))), M["jade"], 2)
	# escalinata: empieza un retranqueo por delante del pie y llega al borde de la cima;
	# así en el borde de cada cuerpo la escalera está justo a la altura de su cara de arriba
	var steps_base := c + b * Vector3(0, 0, base * 0.5 + inset)
	steps_base.y = c.y
	stone_steps(steps_base, H, sw, yaw, mat_key)
	# cabezas de serpiente al pie de las alfardas
	for s: float in [-1.0, 1.0]:
		serpent_head(c + b * Vector3(s * (sw * 0.5 + 0.35), 0, base * 0.5 + inset + 1.4), yaw, 1.0)
	var top_c := Vector3(c.x, c.y + H, c.z)
	if temple:
		summit_temple(top_c + b * Vector3(0, 0, -top * 0.12), minf(top * 0.7, 12.0), yaw)
	return c.y + H


## Templo de la cima: muros tallados, puerta oscura hacia la escalera, friso de jade, techo
## de almenas escalonadas y dos braseros.
func summit_temple(c: Vector3, w: float, yaw := 0.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var d := w * 0.75
	var h := w * 0.6
	add(LowPoly.loft([[0.0, w * 0.5, d * 0.5], [h * 0.8, w * 0.47, d * 0.47]], 0.2), Transform3D(b, c), M["aztec_carved"], 0)
	add(Kit.bbox(Vector3(w * 1.02, h * 0.18, d * 1.02), 0.05), Transform3D(b, c + Vector3(0, h * 0.88, 0)), M["turquoise"], 1)
	add(Kit.bbox(Vector3(w * 1.06, h * 0.06, d * 1.06), 0.02), Transform3D(b, c + Vector3(0, h * 0.99, 0)), M["basalt"], 1)
	col(Transform3D(b, c + Vector3(0, h * 0.5, 0)), Vector3(w, h, d))
	# puerta (hueco oscuro) y dintel
	add(Kit.bbox(Vector3(w * 0.3, h * 0.5, 0.2), 0.0), Transform3D(b, c + b * Vector3(0, h * 0.25, d * 0.5 + 0.02)), M["dark"], 1)
	add(Kit.bbox(Vector3(w * 0.4, 0.5, 0.5), 0.04), Transform3D(b, c + b * Vector3(0, h * 0.53, d * 0.5 + 0.1)), M["gold"], 1)
	# almenas escalonadas en el techo
	var n := maxi(3, int(w / 1.8))
	for i in n:
		var x := -w * 0.45 + w * 0.9 * i / (n - 1)
		for s: float in [-1.0, 1.0]:
			var p := c + b * Vector3(x, h, s * d * 0.45)
			add(Kit.bbox(Vector3(0.9, 0.5, 0.5), 0.03), Transform3D(b, p + Vector3(0, 0.25, 0)), M["aztec"], 2)
			add(Kit.bbox(Vector3(0.5, 0.45, 0.4), 0.03), Transform3D(b, p + Vector3(0, 0.72, 0)), M["aztec"], 2)
	for s: float in [-1.0, 1.0]:
		brazier(c + b * Vector3(s * w * 0.42, 0, d * 0.5 + 2.2), 0.9)
	glow_light(c + b * Vector3(0, h * 0.4, d * 0.5 + 1.5), Color(1.0, 0.3, 0.06), 10.0, 1.2)


## Cabeza de serpiente emplumada de piedra: hocico facetado, colmillos, ojos de jade y cresta.
func serpent_head(p: Vector3, yaw := 0.0, s := 1.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var head := LowPoly.loft([[0.0, 0.7 * s, 0.9 * s], [0.9 * s, 0.75 * s, 0.95 * s, 0.0, 0.25 * s], [1.5 * s, 0.5 * s, 0.6 * s, 0.0, 0.35 * s]], 0.22)
	add(head, Transform3D(b, p), M["aztec"], 1)
	# mandíbula abierta hacia delante
	add(LowPoly.block(Vector3(1.3 * s, 0.35 * s, 1.2 * s), 0.1), Transform3D(b, p + b * Vector3(0, 0.2 * s, 0.95 * s)), M["aztec_carved"], 1)
	for x: float in [-0.4, 0.4]:
		add(LowPoly.spike(0.12 * s, 0.55 * s, 4), Transform3D(b * Basis(Vector3.RIGHT, PI), p + b * Vector3(x * s, 1.0 * s, 1.15 * s)), M["plaster"], 2)
		add(Kit.bbox(Vector3(0.22, 0.22, 0.1) * s, 0.02), Transform3D(b, p + b * Vector3(x * s, 1.25 * s, 1.31 * s)), M["glow_jade"], 2)
	for k in 4:
		var a := -0.6 + k * 0.4
		add(LowPoly.spike(0.18 * s, 1.0 * s, 4, 0.3 * s), Transform3D(b * Basis(Vector3.FORWARD, a), p + b * Vector3(a * 0.4 * s, 1.4 * s, -0.1 * s)), M["jade"], 2)
	col(Transform3D(b, p + Vector3(0, 0.75 * s, 0.2 * s)), Vector3(1.5, 1.5, 2.0) * s)


## Muro azteca: talud, paño tallado con glifos, cornisa y almenas escalonadas.
## opts: wallrun (franjas ámbar y pared de carrera), mat, merlons (true).
func aztec_wall(a: Vector2, b: Vector2, y0: float, h: float, opts := {}) -> void:
	var d := b - a
	var l := d.length()
	var yaw := rad_to_deg(atan2(-d.x, -d.y))
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var fwd := -basis.z
	var right := basis.x
	var mid := Vector3((a.x + b.x) * 0.5, y0, (a.y + b.y) * 0.5)
	var t: float = opts.get("t", 1.4)
	var wallrun: bool = opts.get("wallrun", false)
	var body: String = opts.get("mat", "aztec_carved")
	var n := maxi(1, ceili(l / 12.0))
	for i in n:
		var off := -l * 0.5 + l / n * (i + 0.5)
		var pc := mid + fwd * off
		add(LowPoly.loft([[0.0, t * 0.75, l / n * 0.5], [1.4, t * 0.5, l / n * 0.5]], 0.0), Transform3D(basis, pc), M["basalt"], 0)
		add(Kit.bbox(Vector3(t, h - 1.4, l / n), 0.0), Transform3D(basis, pc + Vector3(0, 1.4 + (h - 1.4) * 0.5, 0)), M[body], 0)
		add(Kit.bbox(Vector3(t + 0.3, 0.35, l / n), 0.02), Transform3D(basis, pc + Vector3(0, h - 0.17, 0)), M["basalt"], 1)
		if wallrun:
			for s: float in [-1.0, 1.0]:
				for y in [1.8, minf(h - 1.0, 4.2)]:
					add(Kit.bbox(Vector3(0.05, 0.12, l / n * 0.98), 0.0), Transform3D(basis, pc + right * s * (t * 0.5 + 0.03) + Vector3(0, y, 0)), M["glow_amber"], 1)
	# glifos tallados (jade o rojo) cada 4 m en las dos caras
	var g := int(l / 4.0)
	for k in g:
		var off2 := -l * 0.5 + (k + 0.5) * l / g
		for s: float in [-1.0, 1.0]:
			var gp := mid + fwd * off2 + right * s * (t * 0.5 + 0.04) + Vector3(0, h * 0.62, 0)
			add(Kit.bbox(Vector3(0.08, 0.9, 0.9), 0.02), Transform3D(basis, gp), M["aztec"], 2)
			add(Kit.bbox(Vector3(0.1, 0.3, 0.3), 0.0), Transform3D(basis, gp + right * s * 0.03), M["glow_jade"] if (k % 2 == 0) else M["glow_red"], 2)
	if opts.get("merlons", true):
		var m := int(l / 2.2)
		for k in m:
			var off3 := -l * 0.5 + (k + 0.5) * l / m
			var mp := mid + fwd * off3 + Vector3(0, h, 0)
			add(Kit.bbox(Vector3(t * 0.7, 0.55, 1.1), 0.03), Transform3D(basis, mp + Vector3(0, 0.27, 0)), M["aztec"], 2)
			add(Kit.bbox(Vector3(t * 0.5, 0.45, 0.6), 0.03), Transform3D(basis, mp + Vector3(0, 0.77, 0)), M["aztec"], 2)
	col(Transform3D(basis, mid + Vector3(0, h * 0.5, 0)), Vector3(t, h, l), wallrun)


## Columna azteca rota o entera: tambores facetados, banda tallada y capitel.
func ruin_column(p: Vector3, h := 6.0, broken := false, seed := 0) -> void:
	var hh := h * (0.55 if broken else 1.0)
	var drums := maxi(2, int(hh / 1.4))
	for i in drums:
		var dh := hh / drums
		var j := 0.06 * (i % 3)
		add(LowPoly.loft([[0.0, 0.75, 0.75], [dh * 0.96, 0.72 - j, 0.72 - j]], 0.28, 0.03, seed + i), Kit.at(p + Vector3(0, i * dh, 0), (seed * 37 + i * 11) % 90), M["aztec"], 0 if i == 0 else 1)
	add(Kit.bbox(Vector3(1.6, 0.35, 1.6), 0.05), Kit.at(p + Vector3(0, hh * 0.45, 0)), M["aztec_carved"], 1)
	if not broken:
		add(Kit.bbox(Vector3(2.0, 0.6, 2.0), 0.06), Kit.at(p + Vector3(0, h - 0.3, 0)), M["basalt"], 1)
	else:
		rubble(p + Vector3(1.8, 0, 0.6), 1.6, 4, seed, "aztec", false)
	col_cyl(p + Vector3(0, hh * 0.5, 0), 0.8, hh)


## Estela tallada con cara de glifos de jade.
func stela(p: Vector3, yaw := 0.0, h := 4.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	add(LowPoly.block(Vector3(1.8, h, 0.7), 0.12), Transform3D(b, p + Vector3(0, h * 0.5, 0)), M["aztec_carved"], 1)
	for k in 3:
		add(Kit.bbox(Vector3(0.9, 0.55, 0.08), 0.0), Transform3D(b, p + b * Vector3(0, h * (0.3 + k * 0.22), 0.37)), M["glow_jade"] if k == 1 else M["jade"], 2)
	col(Transform3D(b, p + Vector3(0, h * 0.5, 0)), Vector3(1.8, h, 0.7))


## Ídolo demoníaco azteca sentado (máscara de calavera, tocado de plumas de obsidiana).
func idol(p: Vector3, h := 7.0, yaw := 0.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var s := h / 7.0
	add(LowPoly.block(Vector3(3.2, 1.4, 3.2) * s, 0.15), Transform3D(b, p + Vector3(0, 0.7 * s, 0)), M["basalt"], 0)
	add(LowPoly.loft([[0.0, 1.2 * s, 0.9 * s], [2.4 * s, 1.0 * s, 0.75 * s], [3.0 * s, 0.7 * s, 0.6 * s]], 0.25), Transform3D(b, p + Vector3(0, 1.4 * s, 0)), M["aztec"], 0)
	add(LowPoly.block(Vector3(1.5, 1.6, 1.3) * s, 0.25), Transform3D(b, p + Vector3(0, 5.1 * s, 0.1 * s)), M["plaster"], 1)
	for x: float in [-0.35, 0.35]:
		add(Kit.bbox(Vector3(0.36, 0.3, 0.1) * s, 0.02), Transform3D(b, p + b * Vector3(x * s, 5.3 * s, 0.78 * s)), M["glow_red"], 2)
	for k in 7:
		var a := -0.9 + k * 0.3
		add(LowPoly.spike(0.3 * s, 2.4 * s, 4, 0.4 * s), Transform3D(b * Basis(Vector3.FORWARD, a), p + Vector3(0, 5.6 * s, -0.2 * s) + b * Vector3(a * 0.6 * s, 0, 0)), M["obsidian"], 2)
	for sx: float in [-1.0, 1.0]:
		add(LowPoly.block(Vector3(0.6, 2.0, 0.7) * s, 0.15), Transform3D(b * Basis(Vector3.FORWARD, sx * 0.25), p + b * Vector3(sx * 1.35 * s, 3.0 * s, 0.4 * s)), M["aztec"], 1)
	col(Transform3D(b, p + Vector3(0, 3.0 * s, 0)), Vector3(3.2, 6.0, 3.2) * s)


## Torre de obsidiana: cuerpo de basalto con talud, bandas de jade y corona de almenas.
## La cima (a altura h) es transitable.
func obsidian_tower(c: Vector3, w := 8.0, h := 14.0, crown := true) -> void:
	var hw := w * 0.5
	add(LowPoly.loft([[0.0, hw + 0.8, hw + 0.8], [3.0, hw, hw], [h - 0.6, hw, hw], [h, hw + 0.5, hw + 0.5]], 0.3), Kit.at(c), M["basalt"], 0)
	for y in [h * 0.35, h * 0.7]:
		add(Kit.bbox(Vector3(w + 0.1, 0.5, w + 0.1), 0.03), Kit.at(c + Vector3(0, y, 0)), M["jade"], 1)
	for s: float in [-1.0, 1.0]:
		for k in (3 if crown else 0):
			var x := (k - 1) * w * 0.32
			add(Kit.bbox(Vector3(0.9, 0.7, 0.6), 0.03), Kit.at(c + Vector3(x, h + 0.35, s * (hw + 0.2))), M["obsidian"], 2)
			add(Kit.bbox(Vector3(0.6, 0.7, 0.9), 0.03), Kit.at(c + Vector3(s * (hw + 0.2), h + 0.35, x)), M["obsidian"], 2)
		# troneras de fuego
		add(Kit.bbox(Vector3(0.5, 1.2, 0.1), 0.0), Kit.at(c + Vector3(0, h * 0.55, s * (hw + 0.02))), M["glow_fire"], 2)
	col_box(c + Vector3(0, h * 0.5, 0), Vector3(w + 0.6, h, w + 0.6), 0.0, true)
	glow_light(c + Vector3(0, h + 2.0, 0), Color(1.0, 0.3, 0.06), 10.0, 1.0)


## Puente de piedra volcánica con pretiles tallados (entre torres o sobre fosos).
func stone_bridge(a: Vector3, b: Vector3, w := 4.0) -> void:
	var l := a.distance_to(b)
	var xf := Kit.along(a, b)
	var basis := xf.basis
	var mid := (a + b) * 0.5
	add(Kit.bbox(Vector3(w, 0.8, l), 0.05), Transform3D(basis, mid - Vector3(0, 0.4, 0)), M["basalt"], 0)
	add(Kit.bbox(Vector3(w - 0.6, 0.6, l), 0.0), Transform3D(basis, mid - Vector3(0, 1.0, 0)), M["aztec_carved"], 1)
	col(Transform3D(basis, mid - Vector3(0, 0.4, 0)), Vector3(w, 0.8, l))
	for s: float in [-1.0, 1.0]:
		var rc := mid + basis.x * s * (w * 0.5 - 0.2) + Vector3(0, 0.45, 0)
		add(Kit.bbox(Vector3(0.4, 0.9, l), 0.03), Transform3D(basis, rc), M["aztec"], 1)
		col(Transform3D(basis, rc + Vector3(0, 0.3, 0)), Vector3(0.4, 1.5, l))
		var n := int(l / 6.0)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n) + basis.x * s * (w * 0.5 - 0.2) + Vector3(0, 1.05, 0)
			add(Kit.bbox(Vector3(0.5, 0.3, 0.5), 0.02), Kit.at(p), M["jade"], 2)


# ============================================================ jungla

## Árbol gigante de la jungla: tronco retorcido facetado, raíces de contrafuerte, copa de
## hojas y lianas. Su tronco tiene colisión.
func giant_tree(p: Vector3, h := 22.0, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2100 + seed
	var r := h * 0.07
	var rings: Array = []
	var ox := 0.0
	var oz := 0.0
	for i in 6:
		var t := i / 5.0
		ox += rng.randf_range(-0.35, 0.35)
		oz += rng.randf_range(-0.35, 0.35)
		var rr := lerpf(r * 1.5, r * 0.6, t)
		rings.append([h * 0.8 * t, rr, rr, ox, oz])
	add(LowPoly.loft(rings, r * 0.5, 0.05, seed), Kit.at(p), M["bark"], 0)
	col_cyl(p + Vector3(0, h * 0.4, 0), r * 1.2, h * 0.8)
	# raíces de contrafuerte
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		var e := p + dir * r * rng.randf_range(2.6, 3.6)
		var top := p + dir * r * 0.6 + Vector3(0, h * 0.14, 0)
		add(Kit.cyl(0.15, r * 0.45, top.distance_to(e), 5), Kit.span(e, top), M["bark"], 1)
	# ramas y copa
	var crown := p + Vector3(ox, h * 0.8, oz)
	for k in 5:
		var a2 := TAU * k / 5.0 + rng.randf_range(-0.4, 0.4)
		var e2 := crown + Vector3(cos(a2) * h * 0.28, rng.randf_range(0.5, 3.0), sin(a2) * h * 0.28)
		add(Kit.cyl(r * 0.18, r * 0.4, crown.distance_to(e2), 5), Kit.span(crown, e2), M["bark"], 1)
		var leaf_s := h * rng.randf_range(0.17, 0.24)
		add(Kit.rock(leaf_s, (seed + k) % 8), Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3(1.4, 0.55, 1.4)), e2 + Vector3(0, 0.8, 0)), M["jungle"], 1)
		# lianas colgando
		var hang := e2 + Vector3(rng.randf_range(-1, 1), -h * rng.randf_range(0.35, 0.6), rng.randf_range(-1, 1))
		add(Kit.cyl(0.05, 0.05, e2.distance_to(hang), 4, false), Kit.span(hang, e2), M["jungle_dark"], 2)
	add(Kit.rock(h * 0.3, seed % 8), Transform3D(Basis().scaled(Vector3(1.3, 0.6, 1.3)), crown + Vector3(0, 2.5, 0)), M["jungle_dark"], 1)


## Helechos y matas de la jungla (sin colisión) repartidos en un rectángulo.
func undergrowth(x0: float, x1: float, z0: float, z1: float, y: float, count := 20, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2600 + seed
	for i in count:
		var p := Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))
		if i % 3 == 0:
			add(Kit.rock(rng.randf_range(0.9, 1.6), i % 8), Transform3D(Basis().scaled(Vector3(1.2, 0.7, 1.2)), p + Vector3(0, 0.3, 0)), M["jungle_dark"], 2)
			continue
		var s := rng.randf_range(0.8, 1.4)
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf_range(-0.3, 0.3)
			var bb := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.9)
			add(LowPoly.spike(0.32 * s, 1.5 * s, 3, 0.4 * s), Transform3D(bb, p), M["jungle"], 2)


## Raíces gruesas que trepan por encima de una ruina (de a hasta b, con un arco).
func roots(a: Vector3, b: Vector3, arch := 2.0, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3100 + seed
	for strand in 3:
		var off := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
		var prev := a + off
		for i in range(1, 7):
			var t := i / 6.0
			var q := a.lerp(b, t) + off + Vector3(0, arch * 4.0 * t * (1.0 - t), 0) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
			add(Kit.cyl(0.12, 0.3 - 0.03 * i, prev.distance_to(q), 5), Kit.span(prev, q), M["bark"], 1)
			prev = q


## Ruina de templo derruido: zócalo, muros rotos de altura irregular, columnas y escombros,
## cubierto de raíces y musgo. Se puede cruzar por el hueco central.
func temple_ruin(c: Vector3, w := 14.0, d := 10.0, h := 5.0, yaw := 0.0, seed := 0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	add(Kit.bbox(Vector3(w + 2.0, 0.8, d + 2.0), 0.08), Transform3D(b, c + Vector3(0, 0.4, 0)), M["aztec"], 0)
	col(Transform3D(b, c + Vector3(0, 0.4, 0)), Vector3(w + 2.0, 0.8, d + 2.0))
	ramp(c + b * Vector3(0, 0, d * 0.5 + 2.2), 6.0, 0.8, 2.4, yaw + 180.0, "aztec")
	ramp(c + b * Vector3(0, 0, -d * 0.5 - 2.2), 6.0, 0.8, 2.4, yaw, "aztec")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3500 + seed
	for s: float in [-1.0, 1.0]:
		var hh := h * rng.randf_range(0.6, 1.0)
		var wc := c + b * Vector3(s * w * 0.5, 0.8, 0)
		var a2 := Vector2(wc.x, wc.z) + Vector2(b.z.x, b.z.z) * d * 0.5
		var b2 := Vector2(wc.x, wc.z) - Vector2(b.z.x, b.z.z) * d * 0.5
		aztec_wall(a2, b2, 0.8 + c.y, hh, {"t": 1.2, "merlons": false})
		roots(wc + Vector3(0, hh, 0) + b * Vector3(0, 0, -d * 0.3), wc + b * Vector3(s * 3.0, -0.8, d * 0.4), 1.5, seed + int(s))
		add(Kit.bbox(Vector3(1.4, 0.4, d * 0.8), 0.0), Transform3D(b, wc + Vector3(0, hh + 0.1, 0)), M["moss"], 2)
	for k in 2:
		ruin_column(c + b * Vector3((k - 0.5) * w * 0.45, 0.8, d * 0.5 - 0.5), h + 1.0, k == 1, seed + k)
	rubble(c + b * Vector3(w * 0.2, 0.8, -d * 0.2), 2.5, 6, seed, "aztec", true)


## Cueva: paredes de roca, techo de roca con colisión y hongos de jade que brillan.
func cave(a: Vector3, b: Vector3, w := 8.0, h := 6.0, seed := 0) -> void:
	var d := b - a
	var right := Vector3(-d.z, 0, d.x).normalized()
	for s: float in [-1.0, 1.0]:
		var o := right * s * (w * 0.5 + 3.0)
		cliff(Vector2(a.x + o.x, a.z + o.z), Vector2(b.x + o.x, b.z + o.z), a.y - 1.0, h + 6.0, seed + int(s * 3.0), 6.0)
	var l := Vector2(d.x, d.z).length()
	var yaw := rad_to_deg(atan2(-d.x, -d.z))
	var mid := (a + b) * 0.5
	var n := maxi(2, int(l / 5.0))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n) + Vector3(0, h + 2.0, 0)
		add(Kit.rock(w * 0.75, (seed + i) % 8), Transform3D(Basis.from_euler(Vector3(0, i * 1.3, 0)).scaled(Vector3(1.3, 0.6, 1.0)), p), M["rock"], 0)
	col_box(mid + Vector3(0, h + 1.5, 0), Vector3(w + 6.0, 3.0, l), yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + seed
	for i in n * 2:
		var s2 := -1.0 if i % 2 == 0 else 1.0
		var p2 := a.lerp(b, rng.randf()) + right * s2 * (w * 0.5 - 0.3) + Vector3(0, rng.randf_range(0.3, h - 1.0), 0)
		add(Kit.cyl(0.25, 0.05, 0.25, 6), Kit.at(p2), M["glow_jade"], 2)
	for i in n:
		glow_light(a.lerp(b, (i + 0.5) / n) + Vector3(0, h * 0.5, 0), JADE, w * 1.3, 0.9)


# ============================================================ trampas y fábrica

## Trampa de púas de obsidiana: se iluminan en rojo (aviso) y salen del suelo cada `period` s.
func spike_trap(c: Vector3, size: Vector2, period := 3.0, offset := 0.0) -> void:
	add(Kit.bbox(Vector3(size.x, 0.1, size.y), 0.0), Kit.at(c + Vector3(0, 0.03, 0)), M["basalt"], 1)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = Color(0.2, 0.03, 0.02)
	for s: float in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		e.mesh = Kit.bbox(Vector3(size.x, 0.06, 0.2), 0.0)
		e.material_override = glow_mat
		e.position = c + Vector3(0, 0.1, s * (size.y * 0.5 + 0.1))
		add_child(e)
	var spikes_node := Node3D.new()
	add_child(spikes_node)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = LowPoly.spike(0.22, 1.6, 4)
	var nx := maxi(1, int(size.x / 1.0))
	var nz := maxi(1, int(size.y / 1.0))
	mm.instance_count = nx * nz
	for i in nx:
		for k in nz:
			mm.set_instance_transform(i * nz + k, Transform3D(Basis(), Vector3(-size.x * 0.5 + (i + 0.5) * size.x / nx, 0, -size.y * 0.5 + (k + 0.5) * size.y / nz)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = M["obsidian"]
	spikes_node.add_child(mmi)
	var st := {"t": offset}
	var phase_of := func() -> float: return fposmod(st["t"] / period, 1.0)
	# 0..0.45 escondidas, 0.45..0.7 aviso, 0.7..0.9 fuera, 0.9..1 bajan.
	animate(func(dt: float) -> void:
		st["t"] += dt
		var ph: float = phase_of.call()
		var y := -1.7
		if ph >= 0.7 and ph < 0.9:
			y = lerpf(-1.7, 0.0, minf((ph - 0.7) / 0.04, 1.0))
		elif ph >= 0.9:
			y = lerpf(0.0, -1.7, (ph - 0.9) / 0.1)
		spikes_node.position = c + Vector3(0, y, 0)
		var warn := ph > 0.45 and ph < 0.9
		glow_mat.albedo_color = Color(1.0, 0.1, 0.05) if warn and fmod(st["t"] * 6.0, 1.0) < 0.6 else Color(0.2, 0.03, 0.02))
	var up := func() -> bool:
		var ph: float = phase_of.call()
		return ph > 0.72 and ph < 0.92
	timed_hazards.append({"area": aabb(c.x - size.x * 0.5, c.x + size.x * 0.5, c.y - 0.2, c.y + 1.6, c.z - size.y * 0.5, c.z + size.y * 0.5),
		"active": up, "damage": 35.0, "push": 10.0})


## Plataforma móvil entre a y b (ida y vuelta, `period` s). Lleva al jugador encima. Se añade
## después de calcular la navegación para que los enemigos no la tomen por suelo fijo.
func moving_platform(a: Vector3, b: Vector3, size := Vector3(5, 0.6, 5), period := 8.0, offset := 0.0) -> void:
	_add_mover.call_deferred(a, b, size, period, offset)


func _add_mover(a: Vector3, b: Vector3, size: Vector3, period: float, offset: float) -> void:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	body.position = a
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var parts := [[Kit.bbox(size, 0.06), Vector3.ZERO, M["steel"]],
		[Kit.bbox(Vector3(size.x + 0.1, 0.12, 0.25), 0.0), Vector3(0, size.y * 0.5 - 0.06, size.z * 0.5), M["hazard"]],
		[Kit.bbox(Vector3(size.x + 0.1, 0.12, 0.25), 0.0), Vector3(0, size.y * 0.5 - 0.06, -size.z * 0.5), M["hazard"]],
		[Kit.bbox(Vector3(size.x * 0.6, 0.6, size.z * 0.6), 0.1), Vector3(0, -size.y * 0.5 - 0.3, 0), M["trim"]],
		[Kit.cyl(0.35, 0.35, 0.2, 10), Vector3(0, -size.y * 0.5 - 0.7, 0), M["glow_amber"]]]
	for q in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.position = q[1]
		mi.material_override = q[2]
		body.add_child(mi)
	add_child(body)
	movers.append(body)
	var st := {"t": offset}
	animate(func(dt: float) -> void:
		st["t"] += dt
		var k := 0.5 - 0.5 * cos(TAU * st["t"] / period)
		body.position = a.lerp(b, k))


## Máquina de guerra sin vida (sin IA ni colisión): el cuerpo de un enemigo a escala, en una
## cuna de montaje. Para la fábrica del nivel 8.
func machine_display(kind: String, p: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var e: Enemy = Arena.create_enemy(kind)
	e.visual = Node3D.new()
	e._build()
	var v := e.visual
	e.free()
	# Sin pintar todavía: las piezas que no brillan quedan en metal de imprimación (gris
	# claro), así la máquina se distingue en la penumbra de la fábrica.
	var primer := Art.plate(Color(0.42, 0.4, 0.38), 0.6, 0.45)
	var stack: Array[Node] = [v]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var m := mi.material_override
			var glows := false
			if m is StandardMaterial3D:
				var sm := m as StandardMaterial3D
				# (los enemigos llevan emisión en todo para el destello al recibir daño: solo
				# cuenta como pieza luminosa si su emisión de verdad se ve)
				glows = sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or (sm.emission_enabled and sm.emission.v * sm.emission_energy_multiplier > 0.35)
			if not glows:
				mi.material_override = primer
	v.transform = Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)).scaled(Vector3.ONE * scale), p)
	add_child(v)
	return v


## Puerta azteca de la salida: pilares con cabezas de serpiente, dintel tallado y dos losas
## de piedra que se hunden en el suelo al abrirse. `yaw`: hacia dónde mira la puerta.
func stone_gate(c: Vector3, width := 12.0, height := 10.0, yaw := 0.0) -> void:
	var b := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var right := b.x
	for s: float in [-1.0, 1.0]:
		var pc := c + right * s * (width * 0.5 + 1.4)
		add(LowPoly.loft([[0.0, 1.8, 1.8], [height + 2.0, 1.4, 1.4]], 0.25), Transform3D(b, pc), M["basalt"], 0)
		col(Transform3D(b, pc + Vector3(0, (height + 2.0) * 0.5, 0)), Vector3(3.2, height + 2.0, 3.2))
		serpent_head(pc + b * Vector3(0, height + 2.0, 0.6), yaw, 1.3)
		for k in 3:
			add(Kit.bbox(Vector3(0.5, 0.5, 0.1), 0.0), Transform3D(b, pc + b * Vector3(0, 2.0 + k * height * 0.3, 1.5)), M["glow_jade"], 2)
	var lc := c + Vector3(0, height + 1.0, 0)
	add(Kit.bbox(Vector3(width + 2.0, 2.0, 2.6), 0.08), Transform3D(b, lc), M["aztec_carved"], 0)
	add(Kit.bbox(Vector3(width + 2.2, 0.4, 2.8), 0.02), Transform3D(b, lc + Vector3(0, 1.1, 0)), M["gold"], 1)
	col(Transform3D(b, lc), Vector3(width + 2.0, 2.0, 2.6))
	glow_light(lc + b.z * 3.0 - Vector3(0, 3, 0), Color(1.0, 0.3, 0.06), 16.0, 1.4)
	var slab := Mats.surface(2, Color(0.12, 0.11, 0.12), Color(0.35, 0.08, 0.03), Vector2(1.2, 1.2), 0.2, 0.6, 0.0, 0.8)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.transform = Transform3D(b, c + right * s * (width * 0.25))
		add_child(leaf)
		for q in [[Vector3(width * 0.5, height, 1.0), Vector3(0, height * 0.5, 0), slab],
				[Vector3(width * 0.3, width * 0.3, 0.2), Vector3(0, height * 0.55, 0.55), M["aztec_carved"]],
				[Vector3(width * 0.12, width * 0.12, 0.1), Vector3(0, height * 0.55, 0.7), M["glow_red"]]]:
			var mi := MeshInstance3D.new()
			mi.mesh = Kit.bbox(q[0], 0.05)
			mi.material_override = q[2]
			mi.position = q[1]
			leaf.add_child(mi)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(width * 0.5, height, 1.0)
		cs.shape = bs
		cs.position = Vector3(0, height * 0.5, 0)
		body.add_child(cs)
		leaf.add_child(body)
		gate_part(leaf, Vector3(0, -height - 0.3, 0))


## Rótulo luminoso de la fábrica (texto 3D que se lee de lejos).
func factory_label(text: String, p: Vector3, yaw := 0.0, size := 1.0, color := Color(1.0, 0.25, 0.1)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = 0.02 * size
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0.05, 0.0, 0.0)
	l.shaded = false
	l.double_sided = false
	l.transform = Kit.at(p, yaw)
	add_child(l)
	glow_light(p + Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)).z * 2.0, color, 8.0 * size, 0.8)
