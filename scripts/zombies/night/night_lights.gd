class_name NightLights
extends FarmOutdoor
## Farolas y focos de la GRANJA. En el escenario la luz es "falsa" (se suma en el sombreador, como las lámparas de la
## casa), así que no cuesta dibujo extra. Como tiene que encenderse y apagarse, usa su propia copia del sombreador:
## el de la campaña no cambia. Los personajes reciben luces de verdad que solo les afectan a ellos (CHARACTER_LAYER).

const CHARACTER_LAYER := 1 << 10
const EXTRA_UNIFORMS := """
uniform vec4 np[5];     // farolas y focos: sitio y alcance
uniform vec4 nd[5];     // hacia dónde apuntan y coseno del borde del cono
uniform vec4 nc[5];     // color con su fuerza, y grupo (0 farola, 1 foco)
uniform vec2 night_on = vec2(0.0);
varying vec3 wpos;"""
const EXTRA_LIGHT := """
		if (night_on.x + night_on.y > 0.001) {
			for (int i = 0; i < 5; i++) {
				vec3 d = np[i].xyz - wpos;
				float dist = max(length(d), 0.001);
				float att = clamp(1.0 - dist / max(np[i].w, 0.001), 0.0, 1.0);
				d /= dist;
				float cone = smoothstep(nd[i].w, mix(nd[i].w, 1.0, 0.6), dot(-d, nd[i].xyz));
				fl += nc[i].rgb * (nc[i].a < 0.5 ? night_on.x : night_on.y) * att * att * cone * (0.12 + 0.88 * max(dot(wnorm, d), 0.0));
			}
		}
		vec3 em = col * (fl + b.a);"""

static var _shader: Shader

## {pos, dir, kind: 0 farola | 1 foco}
var night_lights: Array[Dictionary] = []
var switches: Array[LightSwitch] = []
var _mats: Array[ShaderMaterial] = []
var _real: Array = [[], []]          # luces de verdad, por grupo
var _bulbs: Array[StandardMaterial3D] = [null, null]
var _on := Vector2.ZERO


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = RegionMats.SHADER.replace("\nvarying vec3 wpos;", EXTRA_UNIFORMS).replace("\n\t\tvec3 em = col * (fl + b.a);", EXTRA_LIGHT)
	return _shader


func _lit_material(base: ShaderMaterial, center: Vector2) -> ShaderMaterial:
	var m := super(base, center)
	var near: Array = []
	for l in night_lights:
		var p: Vector3 = l["pos"]
		var reach: float = _def(l)["reach"]
		var d := Vector2(p.x, p.z).distance_to(center) - reach - CHUNK * 0.71
		if d < 0.0:
			near.append([d, l])
	if near.is_empty() or m.shader != RegionMats._shader:
		return m
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if m == base:
		m = base.duplicate()
	m.shader = shader()
	var np: Array[Vector4] = []
	var nd: Array[Vector4] = []
	var nc: Array[Vector4] = []
	for i in NightConfig.PER_CHUNK:
		if i >= near.size():
			np.append(Vector4(0, -1000, 0, 0))
			nd.append(Vector4(0, -1, 0, 0))
			nc.append(Vector4.ZERO)
			continue
		var l: Dictionary = near[i][1]
		var def := _def(l)
		var p: Vector3 = l["pos"]
		var a: Vector3 = l["dir"]
		var c: Color = def["color"] * float(def["energy"])
		np.append(Vector4(p.x, p.y, p.z, def["reach"]))
		nd.append(Vector4(a.x, a.y, a.z, def["cone"]))
		nc.append(Vector4(c.r, c.g, c.b, l["kind"]))
	m.set_shader_parameter("np", np)
	m.set_shader_parameter("nd", nd)
	m.set_shader_parameter("nc", nc)
	_mats.append(m)
	return m


static func _def(l: Dictionary) -> Dictionary:
	return NightConfig.LAMP if l["kind"] == 0 else NightConfig.SPOT


## Enciende o apaga un grupo (0 farolas, 1 focos). k = 0..1.
func set_night_lights(kind: int, k: float) -> void:
	if is_equal_approx(_on[kind], k):
		return
	_on[kind] = k
	for m in _mats:
		m.set_shader_parameter("night_on", _on)
	for l: Light3D in _real[kind]:
		l.visible = k > 0.01
		l.light_energy = float((NightConfig.LAMP if kind == 0 else NightConfig.SPOT)["energy"]) * 0.6 * k
	if _bulbs[kind]:
		var c: Color = (NightConfig.LAMP if kind == 0 else NightConfig.SPOT)["color"]
		_bulbs[kind].albedo_color = Color(0.16, 0.16, 0.15).lerp(c * 1.5, k)


func night_level(kind: int) -> float:
	return _on[kind]


## Marca las mallas de un personaje para que le alcancen las farolas y los focos.
static func light_up(n: Node) -> void:
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		g.layers |= CHARACTER_LAYER


func _register(kind: int, pos: Vector3, dir: Vector3) -> void:
	night_lights.append({"pos": pos, "dir": dir.normalized(), "kind": kind})
	var def: Dictionary = NightConfig.LAMP if kind == 0 else NightConfig.SPOT
	var l := SpotLight3D.new()
	l.light_color = def["color"]
	l.spot_range = def["reach"]
	l.spot_angle = rad_to_deg(acos(def["cone"]))
	l.spot_attenuation = 0.6
	l.light_cull_mask = CHARACTER_LAYER
	l.light_specular = 0.2
	l.visible = false
	add_child(l)
	l.look_at_from_position(pos, pos + dir, Vector3.RIGHT if absf(dir.normalized().y) > 0.98 else Vector3.UP)
	(_real[kind] as Array).append(l)


## Cristal de la bombilla: malla propia, porque cambia al encenderse.
func _bulb(kind: int, mesh: Mesh, xf: Transform3D) -> void:
	if _bulbs[kind] == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.16, 0.16, 0.15)
		_bulbs[kind] = m
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = F * xf
	mi.material_override = _bulbs[kind]
	mi.visibility_range_end = 95.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ============================================================ modelos

## Farola de granja: poste de madera, brazo curvo de hierro y pantalla esmaltada.
func street_lamp(p: Vector3, yaw := 0.0, lean := 0.0) -> void:
	var o := frame(p, yaw)
	F = F * Kit.at(Vector3.ZERO, 0, Vector3(0, 0, lean))
	put(Kit.cyl(0.13, 0.09, 5.9, 8), Kit.at(Vector3(0, 2.9, 0)), "bark", 0)
	put(Kit.cyl(0.19, 0.15, 0.5, 8), Kit.at(Vector3(0, 0.2, 0)), "stone", 1)
	var prev := Vector3(0, 5.0, 0)
	for i in range(1, 6):      # brazo curvo
		var a := PI * 0.5 * i / 5.0
		var q := Vector3(sin(a) * 1.15, 5.0 + (1.0 - cos(a)) * 0.0 + sin(a) * 0.62 - 0.28 * (i / 5.0) * (i / 5.0), 0)
		rod(prev, q, 0.03, "metal_dark", 1, 6)
		prev = q
	rod(Vector3(0, 4.55, 0), Vector3(0.62, 5.42, 0), 0.018, "metal_dark", 2, 5)
	for y: float in [4.6, 5.0]:
		put(Kit.cyl(0.13, 0.13, 0.07, 8), Kit.at(Vector3(0, y, 0)), "metal_dark", 1)
	var head := prev + Vector3(0, -0.12, 0)
	put(Kit.cyl(0.07, 0.05, 0.2, 8), Kit.at(head), "metal_dark", 1)
	put(Kit.cyl(0.36, 0.09, 0.2, 12, false), Kit.at(head - Vector3(0, 0.18, 0)), "paint_green", 1)
	put(Kit.cyl(0.335, 0.335, 0.015, 12), Kit.at(head - Vector3(0, 0.24, 0)), "ceramic", 1)
	_bulb(0, Kit.cyl(0.07, 0.11, 0.15, 8), Kit.at(head - Vector3(0, 0.31, 0)))
	# caja con su cable
	b(Vector3(0.2, 0.3, 0.12), Vector3(0, 1.5, 0.14), "metal", 2, 0.02)
	rod(Vector3(0.05, 1.65, 0.11), Vector3(0.05, 4.9, 0.1), 0.012, "rubber", 2, 4)
	_register(0, F * (head - Vector3(0, 0.36, 0)), Vector3.DOWN)
	col_cyl(F * Vector3(0, 1.5, 0), 0.15, 3.0)
	F = o


## Foco de obra atornillado a la fachada. `out` = hacia fuera; `tilt` = grados hacia el suelo.
func flood_light(p: Vector3, out: Vector3, tilt := 38.0) -> void:
	var o := F
	F = Transform3D(Basis.looking_at(out, Vector3.UP), p)      # -z = hacia fuera
	b(Vector3(0.34, 0.34, 0.04), Vector3(0, 0, 0.0), "metal_dark", 1, 0.01)
	for x: float in [-0.12, 0.12]:
		for y: float in [-0.12, 0.12]:
			put(Kit.cyl(0.018, 0.018, 0.03, 6), Kit.at(Vector3(x, y, -0.03), 0, Vector3(90, 0, 0)), "metal", 2)
	rod(Vector3(0, 0, 0), Vector3(0, 0.02, -0.34), 0.03, "metal_dark", 1, 6)
	for x: float in [-0.29, 0.29]:       # horquilla
		b(Vector3(0.025, 0.05, 0.24), Vector3(x, 0.0, -0.42), "metal_dark", 1)
	b(Vector3(0.6, 0.05, 0.05), Vector3(0, 0.0, -0.32), "metal_dark", 1)
	rod(Vector3(0.1, -0.12, -0.02), Vector3(0.12, -0.05, -0.46), 0.012, "rubber", 2, 4)
	F = F * Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(tilt)), Vector3(0, 0, -0.52))
	b(Vector3(0.54, 0.36, 0.16), Vector3(0, 0, 0.02), "paint_yellow", 1, 0.03)
	for i in 5:       # aletas de refrigeración
		b(Vector3(0.44, 0.02, 0.07), Vector3(0, -0.12 + i * 0.06, 0.13), "metal_dark", 2)
	b(Vector3(0.58, 0.03, 0.2), Vector3(0, 0.2, -0.13), "metal_dark", 1)       # visera
	for x: float in [-0.28, 0.28]:
		b(Vector3(0.025, 0.4, 0.05), Vector3(x, 0, -0.07), "metal_dark", 1)
	_bulb(1, Kit.bbox(Vector3(0.46, 0.28, 0.02), 0.0), Kit.at(Vector3(0, 0, -0.075)))
	for x: float in [-0.12, 0.0, 0.12]:       # rejilla
		rod(Vector3(x, -0.15, -0.1), Vector3(x, 0.15, -0.1), 0.006, "metal_dark", 2, 4)
	_register(1, F * Vector3(0, 0, -0.14), -F.basis.z)
	F = o


## Interruptor de palanca de los focos, en una pared. `out` = hacia fuera de la pared.
func light_switch(p: Vector3, out: Vector3) -> void:
	var o := F
	F = Transform3D(Basis.looking_at(out, Vector3.UP), p)
	b(Vector3(0.24, 0.36, 0.09), Vector3(0, 0, -0.04), "metal", 1, 0.015)
	b(Vector3(0.18, 0.06, 0.01), Vector3(0, 0.13, -0.09), "paint_yellow", 2)
	rod(Vector3(0, 0.18, -0.03), Vector3(0, 1.2, -0.02), 0.014, "metal_dark", 2, 5)
	var s := LightSwitch.new()
	s.transform = F * Kit.at(Vector3(0, -0.02, -0.09))
	add_child(s)
	switches.append(s)
	F = o


# ============================================================ alambrada

## Alambrada de espino que alguien levantó con prisa: estacas torcidas y cuatro hilos. `state` da un carácter por tramo:
## "i" entero (no se pasa), "c" hilos cortados, "d" caído, "r" arrollado en el suelo, "." sin nada (paso libre).
## Solo los tramos enteros tienen choque; los demás se cruzan andando.
func barbed(p0: Vector3, p1: Vector3, state: String, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + seed
	var n := state.length()
	var d := (p1 - p0) / n
	var along := d.normalized()
	var side := Vector3(-along.z, 0, along.x)
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var tops: Array = []
	for i in n + 1:
		var l := state[i - 1] if i > 0 else "."
		var r := state[i] if i < n else "."
		var base := p0 + d * i + side * rng.randf_range(-0.16, 0.16)
		if l in ".r" and r in ".r":
			tops.append([])
			if rng.randf() < 0.5:      # estaca arrancada, tirada en el suelo
				rod(base + Vector3(0, 0.06, 0), base + along * 1.1 + side * rng.randf_range(-0.8, 0.8) + Vector3(0, 0.08, 0), 0.05, "bark", 1, 6)
			continue
		var bad := l != "i" or r != "i"
		var tilt := (side * rng.randf_range(-1, 1) + along * rng.randf_range(-0.5, 0.5)) * (0.55 if bad else 0.14)
		var axis := (Vector3.UP + tilt).normalized()
		var h := rng.randf_range(1.35, 1.6)
		rod(base - Vector3(0, 0.1, 0), base + axis * h, rng.randf_range(0.045, 0.06), "bark", 1, 6)
		if l == "." or r == ".":     # tornapuntas en las esquinas
			rod(base + axis * h * 0.8, base + (along if r == "." else -along) * -0.75, 0.04, "bark", 1, 5)
		tops.append([base, axis, h])
	for i in n:
		var a: Array = tops[i]
		var e: Array = tops[i + 1]
		match state[i]:
			"i":
				for k in 4:
					_strand(_on_post(a, k), _on_post(e, k), rng.randf_range(0.02, 0.09), rng)
				if rng.randf() < 0.6:
					_strand(_on_post(a, 0), _on_post(e, 3), 0.03, rng)
				var c := p0 + d * (i + 0.5)
				solid(c + Vector3(0, 0.7, 0), Vector3(d.length(), 1.4, 0.12), yaw)
			"c":      # cortados: cada hilo cuelga de su estaca hasta el suelo
				for k in 4:
					for q: Array in [[a, 1.0], [e, -1.0]]:
						if (q[0] as Array).is_empty() or rng.randf() < 0.2:
							continue
						var from := _on_post(q[0], k)
						var to := from + along * float(q[1]) * rng.randf_range(0.7, 1.35) + side * rng.randf_range(-0.6, 0.6)
						to.y = rng.randf_range(0.03, 0.1)
						_strand(from, to, 0.16, rng)
						_strand(to, to + along * float(q[1]) * rng.randf_range(-0.3, 0.6) + side * rng.randf_range(-0.7, 0.7), -0.05, rng)
			"d":      # vencido: los hilos por el suelo, retorcidos
				for k in 3:
					var from: Vector3 = _on_post(a, k) if not a.is_empty() else p0 + d * i
					var to: Vector3 = _on_post(e, k) if not e.is_empty() else p0 + d * (i + 1)
					var mid := from.lerp(to, rng.randf_range(0.3, 0.7)) + side * rng.randf_range(-0.7, 0.7)
					mid.y = 0.05
					_strand(from, mid, 0.12, rng)
					_strand(mid, to, 0.12, rng)
			"r":
				_coil(p0 + d * (i + 0.5) + side * rng.randf_range(-0.4, 0.4), along, d.length() * 0.8, rng)


func _on_post(post: Array, k: int) -> Vector3:
	return post[0] + (post[1] as Vector3) * float(post[2]) * (0.24 + k * 0.23)


## Hilo con púas.
func _strand(p0: Vector3, p1: Vector3, sag: float, rng: RandomNumberGenerator) -> void:
	var prev := p0
	for i in range(1, 4):
		var t := i / 3.0
		var q := p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		q.y = maxf(q.y, 0.03)
		rod(prev, q, 0.012, "metal", 1, 3)
		prev = q
	var l := p0.distance_to(p1)
	var n := int(l / 0.42)
	for i in n:
		var t := (i + rng.randf_range(0.3, 0.7)) / n
		var q := p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		q.y = maxf(q.y, 0.03)
		put(_barb(), Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)), q), "metal", 2)


static var _barb_mesh: Mesh


## Púa: dos puntas cruzadas de cuatro triángulos en total.
static func _barb() -> Mesh:
	if _barb_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in [[Vector3(0.055, 0.02, 0), Vector3(0, 0, 0.012)], [Vector3(0.0, 0.05, 0.03), Vector3(0.012, 0, 0)]]:
			var tip: Vector3 = q[0]
			var w: Vector3 = q[1]
			for s: float in [1.0, -1.0]:
				for v: Vector3 in ([-tip, w, tip] if s > 0.0 else [tip, w, -tip]):
					st.set_normal((tip.cross(w)).normalized() * s)
					st.add_vertex(v)
		_barb_mesh = st.commit()
	return _barb_mesh


## Rollo de espino medio aplastado.
func _coil(c: Vector3, along: Vector3, l: float, rng: RandomNumberGenerator) -> void:
	var side := Vector3(-along.z, 0, along.x)
	var turns := int(l / 0.42)
	var prev := Vector3.INF
	for i in turns * 7 + 1:
		var t := float(i) / (turns * 7)
		var a := i * TAU / 7.0
		var r := 0.34 + 0.07 * sin(i * 0.37 + rng.randf() * 0.2)
		var q := c + along * (t - 0.5) * l + side * cos(a) * r + Vector3(0, maxf(0.27 + sin(a) * r * 0.75, 0.025), 0)
		if prev != Vector3.INF:
			rod(prev, q, 0.008, "metal", 2, 3)
			if i % 2 == 0:
				put(_barb(), Transform3D(Basis.from_euler(Vector3(a, t * 9.0, 0)), q), "metal", 2)
		prev = q
