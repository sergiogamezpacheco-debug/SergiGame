class_name LevelBase
extends Node3D
## Base de los niveles de campaña.
##
## Cada nivel describe su arquitectura con piezas (Kit) y módulos (LevelProps). Aquí se
## funden en pocas mallas grandes, agrupadas por zona del mapa (trozos de 32 m), material y
## nivel de detalle:
##   - detalle 0: estructura (siempre visible si está en pantalla)
##   - detalle 1: detalle medio (tuberías, barandillas, molduras) → se oculta a 85 m
##   - detalle 2: detalle pequeño (tornillería, cables, cascotes) → se oculta a 45 m
## Las mallas fuera de cámara no se dibujan (cada trozo tiene su caja) y los muros grandes
## llevan oclusores para no dibujar lo que tapan. Las luces de colores son "falsas" (se suman
## en el sombreador, 4 por trozo) para no multiplicar el dibujo en el móvil.

const CHUNK := 32.0
const RANGE_MEDIUM := 85.0
const RANGE_SMALL := 45.0
## Distancia a la que dejan de dibujarse los detalles medianos y pequeños (cada nivel la ajusta).
var range_medium := RANGE_MEDIUM
var range_small := RANGE_SMALL
## Capa de los suelos bajo la lava: el jugador la pisa, los enemigos no (y el mapa de
## navegación no la incluye, así que no caminan hacia la lava).
const HAZARD_LAYER := 16

## --- Datos que rellena cada nivel ---------------------------------------------------
var level_id := ""
var title := ""
var subtitle := ""
var player_start := Vector3.ZERO
var player_yaw := 0.0
var kill_y := -20.0
## Encuentros: {name, trigger: AABB, waves: [[[tipo, Vector3], ...], ...], final: bool}
var encounters: Array = []
## Puntos de control: {area: AABB, pos: Vector3, yaw: float}
var checkpoints: Array = []
## Zonas que hacen daño: {area: AABB, dps: float, lift: float}
var hazards: Array = []
## Cintas transportadoras: {area: AABB, vel: Vector3}
var pushers: Array = []
## Zonas peligrosas con tiempo (prensas): {area: AABB, active: Callable -> bool, damage}
var timed_hazards: Array = []
## Salida (tras la puerta final).
var exit_area := AABB()
## Recorrido de referencia para la prueba automática: {p: Vector3, jump: 0|1|2, wait: float}
var route: Array = []
## Rutas alternativas (prueba automática): {start: Vector3, yaw: float, points: [...]}
var alt_routes: Array = []
## Comprobaciones de carrera por pared (prueba automática): {p: Vector3, dir: Vector3}
var wallrun_checks: Array = []
## Zonas donde se calcula el mapa de navegación de los enemigos.
var nav_areas: Array[AABB] = []
## Tamaño de celda y radio de quien camina al calcular la navegación (interiores estrechos: más fino).
var nav_cell := 0.4
var nav_radius := 0.8
## Puerta final (se abre al terminar el último encuentro).
var gate_open := false
var _gate_parts: Array = []

## Luces falsas: [Vector3 pos, Color color, float alcance, float intensidad]
var fake_lights: Array = []

var _buckets := {}
var _world: StaticBody3D
var _walls: StaticBody3D
var _hazard_floor: StaticBody3D
var _anims: Array[Callable] = []
var _occluders := 0
var build_ms := 0
var nav_ms := 0
var nav_region: NavigationRegion3D
var stats := {}


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_world = StaticBody3D.new()
	_world.name = "Mundo"
	add_child(_world)
	_walls = StaticBody3D.new()
	_walls.name = "ParedesCarrera"
	_walls.add_to_group("wallrun")
	add_child(_walls)
	_hazard_floor = StaticBody3D.new()
	_hazard_floor.name = "SueloLava"
	_hazard_floor.collision_layer = HAZARD_LAYER
	_hazard_floor.collision_mask = 0
	add_child(_hazard_floor)
	build()
	_flush()
	build_ms = Time.get_ticks_msec() - t0
	var t1 := Time.get_ticks_msec()
	_bake_navigation()
	nav_ms = Time.get_ticks_msec() - t1
	print("[nivel] %s construido en %d ms (navegación %d ms): %s" % [level_id, build_ms, nav_ms, stats])


## Cada nivel lo sobrescribe.
func build() -> void:
	pass


func _physics_process(delta: float) -> void:
	for a in _anims:
		a.call(delta)


## Animación por fotograma (prensas, grúas, ventiladores...).
func animate(f: Callable) -> void:
	_anims.append(f)


# ====================================================================== geometría

## Añade una pieza a la malla fundida de su zona.
func add(mesh: Mesh, xf: Transform3D, mat: Material, tier := 0) -> void:
	var o := xf.origin
	var key := "%d,%d|%d|%d" % [floori(o.x / CHUNK), floori(o.z / CHUNK), mat.get_instance_id(), tier]
	var b: Dictionary = _buckets.get(key, {})
	if b.is_empty():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		b = {"st": st, "mat": mat, "tier": tier, "c": Vector2(floori(o.x / CHUNK) + 0.5, floori(o.z / CHUNK) + 0.5) * CHUNK, "n": 0}
		_buckets[key] = b
	(b["st"] as SurfaceTool).append_from(mesh, 0, xf)
	b["n"] += 1


func box(size: Vector3, xf: Transform3D, mat: Material, tier := 0, bevel := 0.04) -> void:
	add(Kit.bbox(size, bevel), xf, mat, tier)


## Luz de color "falsa" (no cuesta dibujo extra). Opcionalmente con una pieza que brilla.
func glow_light(pos: Vector3, color: Color, reach := 14.0, energy := 1.0) -> void:
	fake_lights.append([pos, color, reach, energy])


func _flush() -> void:
	var meshes := 0
	var tris := 0
	for key in _buckets:
		var b: Dictionary = _buckets[key]
		var st: SurfaceTool = b["st"]
		var mesh := st.commit()
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat: Material = b["mat"]
		if mat is ShaderMaterial and (mat as ShaderMaterial).shader and "lp" in (mat as ShaderMaterial).shader.code:
			mat = _lit_material(mat as ShaderMaterial, b["c"])
		mi.material_override = mat
		var tier: int = b["tier"]
		if tier >= 1:
			mi.visibility_range_end = range_medium if tier == 1 else range_small
			mi.visibility_range_end_margin = 5.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		meshes += 1
		tris += mesh.surface_get_array_len(0) / 3
	_buckets.clear()
	stats = {"mallas": meshes, "triangulos": tris, "oclusores": _occluders, "luces": fake_lights.size()}


## Copia del material con las 4 luces falsas más cercanas a ese trozo del mapa.
func _lit_material(base: ShaderMaterial, center: Vector2) -> ShaderMaterial:
	var near: Array = []
	for l in fake_lights:
		var p: Vector3 = l[0]
		var d := Vector2(p.x, p.z).distance_to(center) - float(l[2]) - CHUNK * 0.71
		if d < 0.0:
			near.append([d, l])
	if near.is_empty():
		return base
	near.sort_custom(func(a, b): return float(a[1][2]) * float(a[1][3]) - a[0] > float(b[1][2]) * float(b[1][3]) - b[0])
	var lp: Array[Vector4] = []
	var lc: Array[Vector4] = []
	for i in 4:
		if i < near.size():
			var l: Array = near[i][1]
			var p: Vector3 = l[0]
			var c: Color = l[1]
			lp.append(Vector4(p.x, p.y, p.z, l[2]))
			lc.append(Vector4(c.r, c.g, c.b, l[3]))
		else:
			lp.append(Vector4(0, -1000, 0, 0))
			lc.append(Vector4.ZERO)
	var m := base.duplicate() as ShaderMaterial
	m.set_shader_parameter("lp", lp)
	m.set_shader_parameter("lc", lc)
	return m


# ====================================================================== colisiones

## Caja de colisión con transformación libre. `wall` = superficie de carrera por pared.
func col(xf: Transform3D, size: Vector3, wall := false) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = xf
	(_walls if wall else _world).add_child(cs)


func col_box(center: Vector3, size: Vector3, yaw_deg := 0.0, wall := false) -> void:
	col(Kit.at(center, yaw_deg), size, wall)


func col_cyl(center: Vector3, r: float, h: float) -> void:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	cs.position = center
	_world.add_child(cs)


## Suelo bajo la lava (solo lo pisa el jugador).
func col_hazard_floor(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = center
	_hazard_floor.add_child(cs)


## Rampa con colisión convexa: base en `base_center` (y del suelo bajo), sube `h` en el
## sentido -z local (girada `yaw_deg`).
func col_ramp(base_center: Vector3, w: float, h: float, l: float, yaw_deg := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	var x := w * 0.5
	var z := l * 0.5
	sh.points = PackedVector3Array([Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z),
		Vector3(x, h, -z), Vector3(-x, h, -z)])
	cs.shape = sh
	cs.transform = Kit.at(base_center, yaw_deg)
	_world.add_child(cs)


## Oclusor: lo que queda detrás de esta caja no se dibuja.
func occluder(center: Vector3, size: Vector3, yaw_deg := 0.0) -> void:
	var oi := OccluderInstance3D.new()
	var bo := BoxOccluder3D.new()
	bo.size = size
	oi.occluder = bo
	oi.transform = Kit.at(center, yaw_deg)
	add_child(oi)
	_occluders += 1


# ====================================================================== ambiente

## Cielo, niebla, luz ambiente y luz direccional (con sombras si están activadas).
func setup_environment(sky_top: Color, sky_horizon: Color, ground: Color, ambient: Color, ambient_energy: float,
		fog_color: Color, fog_density: float, sun_color: Color, sun_energy: float, sun_rot: Vector3) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY_SHADER
	sm.shader = sh
	sm.set_shader_parameter("top", Vector3(sky_top.r, sky_top.g, sky_top.b))
	sm.set_shader_parameter("horizon", Vector3(sky_horizon.r, sky_horizon.g, sky_horizon.b))
	sm.set_shader_parameter("ground", Vector3(ground.r, ground.g, ground.b))
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.fog_sky_affect = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = bool(Settings.get_value("shadows"))
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.add_to_group("shadow_light")
	add_child(sun)


const SKY_SHADER := """
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 ground : source_color;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(horizon, top, smoothstep(0.0, 0.55, y));
	vec2 p = EYEDIR.xz / max(y + 0.25, 0.08) * 1.6;
	float cl = vn(p) * 0.6 + vn(p * 2.7 + 3.0) * 0.3 + vn(p * 6.1) * 0.1;
	c = mix(c, horizon * 1.15 + vec3(0.04, 0.01, 0.0), smoothstep(0.45, 0.85, cl) * smoothstep(0.0, 0.2, y) * (1.0 - smoothstep(0.25, 0.8, y)) * 0.6);
	c = mix(ground, c, smoothstep(-0.12, 0.02, y));
	COLOR = c;
}
"""


# ====================================================================== partículas

static var _soft_tex: Texture2D


static func soft_texture() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.width = 64
		gt.height = 64
		_soft_tex = gt
	return _soft_tex


func _particles(pos: Vector3, amount: int, life: float, additive: bool, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(2, int(round(amount * Settings.effects_factor())))
	p.lifetime = life
	p.position = pos
	p.preprocess = life
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = soft_texture()
	m.disable_receive_shadows = true
	mesh.material = m
	p.mesh = mesh
	p.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 24, 24))
	add_child(p)
	return p


## Brasas que suben (lava, hornos, fuego).
func embers(pos: Vector3, extents: Vector3, amount := 24, color := Color(1.0, 0.5, 0.1)) -> void:
	var p := _particles(pos, amount, 3.0, true, 0.09)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0.3, 1.2, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.add_point(0.15, Color(color * 1.4, 1.0))
	g.set_color(g.get_point_count() - 1, Color(color, 0.0))
	p.color_ramp = g


## Humo que sube y se abre.
func smoke(pos: Vector3, radius := 1.5, amount := 10, color := Color(0.12, 0.1, 0.1, 0.55), rise := 1.5) -> void:
	var p := _particles(pos, amount, 6.0, false, 3.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 15.0
	p.gravity = Vector3(0.25, rise * 0.3, 0)
	p.initial_velocity_min = rise * 0.5
	p.initial_velocity_max = rise
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.add_point(0.2, color)
	g.set_color(g.get_point_count() - 1, Color(color, 0.0))
	p.color_ramp = g


## Fuego (llamas aditivas).
func fire(pos: Vector3, size := 1.0, amount := 14) -> void:
	var p := _particles(pos, amount, 0.9, true, 1.1 * size)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45 * size
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 2.5 * size, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6 * size
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
	g.add_point(0.4, Color(1.0, 0.35, 0.05, 0.7))
	g.set_color(g.get_point_count() - 1, Color(0.4, 0.05, 0.0, 0.0))
	p.color_ramp = g
	smoke(pos + Vector3(0, 1.6 * size, 0), 0.6 * size, 5, Color(0.08, 0.06, 0.06, 0.5), 1.8)


## Chispas que saltan cada cierto tiempo (cables rotos, soldaduras, maquinaria).
func sparks(pos: Vector3, color := Color(1.0, 0.8, 0.35), every := 2.5) -> void:
	var p := _particles(pos, 18, 0.7, true, 0.07)
	p.one_shot = false
	p.explosiveness = 0.95
	p.direction = Vector3.DOWN
	p.spread = 70.0
	p.gravity = Vector3(0, -12, 0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.lifetime = every
	p.preprocess = 0.0
	var g := Gradient.new()
	g.set_color(0, Color(color * 1.6, 1.0))
	g.add_point(0.12, Color(color, 1.0))
	g.add_point(0.3, Color(color, 0.0))
	g.set_color(g.get_point_count() - 1, Color(color, 0.0))
	p.color_ramp = g


# ====================================================================== puerta final

## Registra piezas de la puerta: se desplazan `offset` al abrirse (con su colisión).
func gate_part(node: Node3D, offset: Vector3) -> void:
	_gate_parts.append([node, node.position, offset])


func open_gate() -> void:
	if gate_open:
		return
	gate_open = true
	Sfx.play("explosion", 0.5, -4.0)
	for gp in _gate_parts:
		var n: Node3D = gp[0]
		var tw := create_tween()
		tw.tween_property(n, "position", (gp[1] as Vector3) + (gp[2] as Vector3), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func close_gate() -> void:
	gate_open = false
	for gp in _gate_parts:
		var n: Node3D = gp[0]
		n.position = gp[1]


# ====================================================================== navegación

## Calcula el mapa de navegación de los enemigos en las zonas de combate (solo el suelo
## caminable; la lava y el vacío quedan fuera).
func _bake_navigation() -> void:
	if nav_areas.is_empty():
		return
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, nav_cell)
	NavigationServer3D.map_set_cell_height(map, 0.2)
	# Una sola malla para todo el nivel (unión de las zonas jugables): así los caminos
	# cruzan de una zona a otra sin costuras entre regiones.
	var area: AABB = nav_areas[0]
	for a in nav_areas:
		area = area.merge(a)
	var nm := NavigationMesh.new()
	nm.cell_size = nav_cell
	nm.cell_height = 0.2
	nm.agent_radius = nav_radius
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 42.0
	nm.region_min_size = 4.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.filter_baking_aabb = area
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	_prepare_navigation(src)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Navegacion"
	nav_region.navigation_mesh = nm
	add_child(nav_region)
	Enemy.nav_map = map
	Enemy.bounds = area
	Enemy.hazard_boxes = []
	for hz in hazards:
		Enemy.hazard_boxes.append(hz["area"])


## Para que un mapa recorte sitios del suelo caminable antes de calcularlo.
func _prepare_navigation(_src: NavigationMeshSourceGeometryData3D) -> void:
	pass


func _exit_tree() -> void:
	Enemy.nav_map = RID()
	Enemy.bounds = AABB()
	Enemy.hazard_boxes = []


# ====================================================================== utilidades

static func aabb(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	return AABB(Vector3(minf(x0, x1), minf(y0, y1), minf(z0, z1)), Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)))
