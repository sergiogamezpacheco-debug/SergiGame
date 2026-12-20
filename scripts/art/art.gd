class_name Art
## Materiales compartidos de la dirección artística "fundición oscura, luz de horno".
## Todo procedural (sin texturas importadas): ligero en memoria y en móviles.

const GRAPHITE := Color(0.08, 0.09, 0.11)
const STEEL := Color(0.23, 0.25, 0.29)
const ASH := Color(0.55, 0.58, 0.63)
const FURNACE := Color(1.0, 0.54, 0.12)     # ámbar: lo que se puede usar (paredes de wall-run)
const EMERGENCY := Color(0.17, 0.85, 0.91)  # cian: la jugadora y la estamina
const ALARM := Color(1.0, 0.22, 0.2)

## Chapa metálica con juntas entre paneles, variación por panel y suciedad cerca del suelo.
const METAL_SHADER := """
shader_type spatial;
uniform vec3 base_color : source_color = vec3(0.23, 0.25, 0.29);
uniform float panel = 2.0;
uniform float grime = 0.5;
uniform float metal = 0.15;
uniform float grate = 0.0;      // rejilla fina en las caras de arriba (suelos)
uniform float hazard = 0.0;     // franjas de aviso diagonales en una banda horizontal
uniform float hazard_y = 0.0;   // altura (mundo) donde empieza la banda de 0,3 m
varying vec3 wpos;
varying vec3 wnorm;
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(wnorm);
	bool top = n.y > 0.5;
	vec2 uv = top ? wpos.xz : (n.x > 0.5 ? wpos.zy : wpos.xy);
	vec2 cell = floor(uv / panel);
	vec2 f = fract(uv / panel);
	float h = h21(cell);
	float seam = max(max(step(f.x, 0.015), step(0.985, f.x)), max(step(f.y, 0.015), step(0.985, f.y)));
	vec3 col = base_color * (0.82 + 0.36 * h);
	col *= 1.0 - seam * 0.6;
	if (top && grate > 0.0) {
		float g = step(0.82, fract(uv.x * 5.0)) + step(0.82, fract(uv.y * 5.0));
		col *= 1.0 - clamp(g, 0.0, 1.0) * 0.35 * grate;
	}
	if (!top) {
		float low = 1.0 - smoothstep(0.0, 2.2, wpos.y);
		float streak = h21(vec2(floor(uv.x * 2.0), 7.0));
		col *= 1.0 - grime * (0.45 * low + 0.18 * streak * smoothstep(0.0, 1.0, f.y));
		if (hazard > 0.0) {
			float band = step(0.5, fract((uv.x + uv.y) * 1.2));
			float in_band = step(hazard_y, wpos.y) * step(wpos.y, hazard_y + 0.3);
			col = mix(col, mix(vec3(0.05), vec3(0.9, 0.55, 0.1), band), in_band * hazard);
		}
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = 0.5 + 0.35 * h;
}
"""

static var _shader: Shader
static var _cache := {}


static func metal(base: Color, panel := 2.0, grime := 0.5, grate := 0.0, hazard := 0.0, hazard_y := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s|%s" % [base.to_html(), panel, grime, grate, hazard, hazard_y]
	if _cache.has(key):
		return _cache[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = METAL_SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("base_color", Vector3(base.r, base.g, base.b))
	m.set_shader_parameter("panel", panel)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("grate", grate)
	m.set_shader_parameter("hazard", hazard)
	m.set_shader_parameter("hazard_y", hazard_y)
	_cache[key] = m
	return m


## Luz pintada (franjas, pantallas, visor): no ilumina, solo brilla. Coste casi nulo.
static func glow(c: Color, energy := 1.0) -> StandardMaterial3D:
	var key := "glow|%s|%s" % [c.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy)
	_cache[key] = m
	return m


## Material liso para el personaje y los brazos (ligeramente metálico).
static func plate(c: Color, metallic := 0.4, roughness := 0.55) -> StandardMaterial3D:
	var key := "plate|%s|%s|%s" % [c.to_html(), metallic, roughness]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = roughness
	_cache[key] = m
	return m


## Material con brillo regulable en tiempo real (placas que se calientan, luces de estamina).
static func heatable(base: Color, hot: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.metallic = 0.3
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = hot
	m.emission_energy_multiplier = 0.0
	return m


## Caja visual (sin colisión) como hija de `parent`.
static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Pieza visual con una malla cualquiera (piezas facetadas de LowPoly, cilindros...).
static func part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Cilindro facetado (sin suavizar) a lo largo de -z, para cañones y tubos.
static func tube(parent: Node3D, r: float, length: float, pos: Vector3, mat: Material, sides := 8, r_end := -1.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r if r_end < 0.0 else r_end
	cm.height = length
	cm.radial_segments = sides
	cm.rings = 1
	return part(parent, cm, pos, mat, Vector3(-PI / 2.0, 0, 0))
