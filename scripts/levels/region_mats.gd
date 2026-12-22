class_name RegionMats
## Materiales con textura de las regiones (Japón, México). Cada región usa UNA sola textura
## (Texture2DArray de 8 capas de 512 px, comprimida y con mipmaps; la genera
## tools/gen_textures.py) y UN solo sombreador.
##
## Cada "material" es una fila de una tabla (capa, escala, tinte, brillo...). LevelRegion funde
## todas las piezas de una zona en una única malla y guarda en UV2.x el número de fila: una
## zona entera del mapa, con todos sus materiales, se dibuja en una sola llamada.
##
## Las UV se calculan en coordenadas del mundo: la escala es la misma en todas las piezas, sin
## estirarse, y las piezas vecinas casan entre sí. Para que no se note la repetición, las
## capas irregulares (yeso, losas, roca) mezclan dos muestras desplazadas y todas llevan una
## variación de tono de baja frecuencia. El canal alfa es la altura: da el relieve y las
## grietas de energía infernal (glow).
##
## Los parámetros lp/lc (luces falsas) los rellena LevelBase, igual que en Mats. Los colores van
## como vectores lineales sin "source_color": así ShaderMaterial.duplicate() los conserva.

const MAX_ROWS := 64
const SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ta[64];   // capa (-1 = color luminoso liso), metros por repetición, tejado, mezcla
uniform vec4 tb[64];   // tinte (rgb) y luz propia de las zonas claras (paneles de papel)
uniform vec4 tc[64];   // energía infernal en las juntas, aspereza, metal, relieve
uniform vec4 td[64];   // color de la energía infernal
uniform float deep = -1000.0;   // por debajo de esta altura (subterráneo) no llega la luz del cielo
uniform vec4 lp[4];
uniform vec4 lc[4];
varying vec3 wpos;
varying vec3 wnorm;
varying flat vec4 a;
varying flat vec4 b;
varying flat vec4 c;
varying flat vec3 gcol;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	int row = int(UV2.x + 0.5);
	a = ta[row];
	b = tb[row];
	c = tc[row];
	gcol = td[row].rgb;
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.6;
	bool xside = an.x > an.z;
	bool slope = a.z > 0.5;
	vec2 w = top ? (slope && xside ? wpos.zx : wpos.xz) : (xside ? wpos.zy : wpos.xy);
	if (!top || (slope && (xside ? wnorm.x : wnorm.z) < 0.0)) { w.y = -w.y; }
	vec2 uv = w / a.y;
	float layer = max(a.x, 0.0);
	vec4 t = texture(tex, vec3(uv, layer));
	vec4 t2 = texture(tex, vec3(uv.yx * 0.83 + vec2(0.37, 0.61), layer));
	float macro = vnoise(w * 0.13 + 4.0);
	t = mix(t, t2, a.w * smoothstep(0.47, 0.53, vnoise(w * 0.21 + 17.0)));
	vec3 col = t.rgb * b.rgb * (0.78 + 0.4 * macro);
	float h = t.a;
	// relieve por derivadas de pantalla; se apaga a lo lejos para que no centellee
	float bs = c.w * 0.05 * clamp(1.0 - length(VERTEX) / 45.0, 0.0, 1.0);
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 rx = cross(dpdy, NORMAL);
	vec3 ry = cross(NORMAL, dpdx);
	float det = dot(dpdx, rx);
	vec3 grad = sign(det) * (dFdx(h) * bs * rx + dFdy(h) * bs * ry);
	if (a.x < -0.5) {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = b.rgb;
	} else {
		NORMAL = normalize(abs(det) * NORMAL - grad);
		ALBEDO = col * mix(0.34, 1.0, smoothstep(deep - 5.0, deep, wpos.y));
		METALLIC = c.z;
		ROUGHNESS = c.y;
		vec3 fl = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec3 d = lp[i].xyz - wpos;
			float dist = length(d);
			float att = clamp(1.0 - dist / max(lp[i].w, 0.001), 0.0, 1.0);
			fl += lc[i].rgb * lc[i].a * att * att * (0.3 + 0.7 * max(dot(wnorm, d / max(dist, 0.001)), 0.0));
		}
		vec3 em = col * (fl + b.a);
		if (c.x > 0.0) {
			float veins = smoothstep(0.42, 0.08, h) * smoothstep(0.42, 0.62, vnoise(w * 0.35 + 9.0));
			em += gcol * c.x * veins * (0.8 + 0.2 * sin(TIME * 1.7 + macro * 12.0));
		}
		EMISSION = em;
	}
}
"""

static var _shader: Shader
static var _cache := {}


## Fila de la tabla. opts: tint, rough, metal, relief, blend, slope, lum, glow, glow_color.
static func _row(layer: int, tile: float, o: Dictionary) -> Array[Vector4]:
	var t: Color = o.get("tint", Color.WHITE)
	var g: Color = o.get("glow_color", Color(1.0, 0.13, 0.02))
	return [Vector4(layer, tile, o.get("slope", 0.0), o.get("blend", 0.0)),
		Vector4(t.r, t.g, t.b, o.get("lum", 0.0)),
		Vector4(o.get("glow", 0.0), o.get("rough", 0.9), o.get("metal", 0.0), o.get("relief", 1.0)),
		Vector4(g.r, g.g, g.b, 0.0)]


static func _material(region: String, rows: Array) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tex", load("res://assets/textures/%s.png" % region))
	for k in 4:
		var p := PackedVector4Array()
		p.resize(MAX_ROWS)
		for i in rows.size():
			p[i] = rows[i][k]
		m.set_shader_parameter(["ta", "tb", "tc", "td"][k], p)
	return m


## Material suelto (tabla de una fila): sirve también para piezas móviles (hojas de puerta).
static func make(region: String, layer: int, tile: float, opts := {}) -> ShaderMaterial:
	var key := "%s|%d|%s|%s" % [region, layer, tile, opts]
	if _cache.has(key):
		return _cache[key]
	var row := _row(layer, tile, opts)
	var m := _material(region, [row])
	m.set_meta("region_row", row)
	_cache[key] = m
	return m


## Fila que corresponde a un material, o [] si no se puede fundir (lava, transparencias).
static func row_of(mat: Material) -> Array:
	if mat.has_meta("region_row"):
		return mat.get_meta("region_row")
	var sm := mat as StandardMaterial3D
	if sm and sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm.albedo_texture == null:
		var c := sm.albedo_color.srgb_to_linear()
		return _row(-1, 1.0, {"tint": c})
	return []


## Material común de toda la región con la tabla completa.
static func table(region: String, rows: Array, deep := -1000.0) -> ShaderMaterial:
	var m := _material(region, rows)
	m.set_shader_parameter("deep", deep)
	return m
