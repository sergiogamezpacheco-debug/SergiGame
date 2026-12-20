class_name Mats
## Materiales de los niveles de campaña. Todo procedural (sin texturas que descargar ni
## memoria de vídeo extra): relieve por derivadas de pantalla, juntas, tornillos, óxido,
## suciedad y variación por panel. Solo 4 sombreadores distintos para que compilen rápido.
##
## Tipos de superficie del sombreador común (parámetro "kind"):
##   0 chapa metálica con paneles y tornillos · 1 hormigón con encofrado y grietas
##   2 ladrillo refractario · 3 rejilla de pasarela · 4 metal liso pintado (tuberías, vigas)
##   5 franjas de peligro gastadas (base_color / accent, ancho = panel.x)
##
## Luces falsas: cada trozo del nivel recibe hasta 4 luces de colores cercanas (lp/lc) que
## se suman en el propio sombreador. Así hay luz de colores por todo el mapa sin luces
## reales, que en el renderizador del móvil repetirían el dibujo de cada malla por luz.

const SURFACE := """
shader_type spatial;
render_mode cull_back;
uniform int kind = 0;
uniform vec3 base_color : source_color = vec3(0.25);
uniform vec3 accent : source_color = vec3(0.35, 0.15, 0.06);   // óxido / mortero / pintura gastada
uniform vec2 panel = vec2(2.0, 1.0);
uniform float rust = 0.4;
uniform float grime = 0.5;
uniform float metal = 0.5;
uniform float rough = 0.55;
uniform float bump = 1.0;
uniform float heat = 0.0;        // brillo de calor desde abajo (cerca de lava)
uniform vec2 scroll = vec2(0.0);   // desplazamiento con el tiempo (cintas transportadoras)
uniform vec4 lp[4];              // luces falsas: posición (xyz) y alcance (w)
uniform vec4 lc[4];              // color (rgb) e intensidad (a)
varying vec3 wpos;
varying vec3 wnorm;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.6 + vnoise(p * 2.3 + 7.1) * 0.3 + vnoise(p * 5.1 + 3.3) * 0.1; }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.6;
	vec2 uv = top ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	uv += scroll * TIME;
	float h = 0.0;           // altura para el relieve
	vec3 col = base_color;
	float r = rough;
	float m = metal;
	float n1 = fbm(uv * 0.7);
	float n2 = fbm(uv * 3.0 + 11.0);
	if (kind == 0 || kind == 4) {
		vec2 p = uv / panel;
		vec2 c = floor(p); vec2 f = fract(p);
		float v = h21(c);
		if (kind == 0) {
			float seam = 1.0 - smoothstep(0.0, 0.025, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * min(panel.x, panel.y));
			vec2 bp = abs(f - 0.5) * panel;               // tornillos cerca de las esquinas
			vec2 bc = panel * 0.5 - vec2(0.09);
			float bolt = 1.0 - smoothstep(0.018, 0.03, length(bp - bc));
			col *= 0.85 + 0.3 * v;
			h = -seam * 0.6 + bolt * 0.5 + n2 * 0.08;
			col *= 1.0 - seam * 0.55;
			col = mix(col, col * 1.6 + 0.04, bolt * 0.6);
			// churretes bajo las juntas horizontales
			float streak = smoothstep(0.55, 1.0, h21(vec2(floor(uv.x * 3.0), c.y))) * (1.0 - f.y);
			col *= 1.0 - grime * 0.35 * streak;
		} else {
			col *= 0.92 + 0.12 * v;
			h = n2 * 0.1;
		}
		float rmask = smoothstep(0.55, 0.8, n1 + n2 * 0.25) * rust;
		col = mix(col, accent * (0.6 + 0.6 * n2), rmask);
		r = mix(r, 0.9, rmask);
		m = mix(m, 0.1, rmask);
		h -= rmask * 0.15;
	} else if (kind == 1) {
		vec2 p = uv / panel;
		vec2 f = fract(p);
		float form = 1.0 - smoothstep(0.0, 0.012, min(f.y, 1.0 - f.y) * panel.y);  // juntas de encofrado
		float tie = 1.0 - smoothstep(0.02, 0.035, length((f - vec2(0.25, 0.5)) * panel)); // tapones de los latiguillos
		float crack = smoothstep(0.035, 0.0, abs(fbm(uv * 1.3 + 5.0) - 0.5)) * smoothstep(0.5, 0.8, n1);
		col *= 0.75 + 0.35 * n1 + 0.1 * n2;
		h = n2 * 0.25 - form * 0.5 - tie * 0.4 - crack * 0.8;
		col *= 1.0 - form * 0.35 - tie * 0.3 - crack * 0.6;
		r = 0.85; m = 0.0;
	} else if (kind == 2) {
		vec2 p = uv / vec2(0.5, 0.25);
		p.x += step(1.0, mod(floor(p.y), 2.0)) * 0.5;
		vec2 f = fract(p);
		float mortar = 1.0 - smoothstep(0.0, 0.06, min(min(f.x, 1.0 - f.x) * 0.5, min(f.y, 1.0 - f.y)));
		float v = h21(floor(p));
		col = mix(base_color * (0.7 + 0.5 * v) * (0.85 + 0.3 * n2), accent, mortar);
		h = -mortar * 0.7 + n2 * 0.2;
		r = 0.9; m = 0.0;
	} else if (kind == 5) {
		float s = step(0.5, fract((uv.x + uv.y) / panel.x));
		col = mix(base_color, accent, s) * (0.8 + 0.3 * n2);
		float wear = smoothstep(0.55, 0.85, n1 + n2 * 0.3);
		col = mix(col, vec3(0.1, 0.09, 0.08), wear * rust);
		h = n2 * 0.1 - wear * 0.25;
		r = mix(0.5, 0.9, wear); m = 0.2;
	} else {
		// rejilla: barras en un sentido y travesaños en el otro
		vec2 f = fract(uv * vec2(6.0, 1.5));
		float bar = smoothstep(0.35, 0.3, abs(f.x - 0.5));
		float cross = smoothstep(0.08, 0.04, abs(f.y - 0.5));
		float solid = max(bar, cross);
		col = mix(vec3(0.015), base_color * (0.9 + 0.2 * n2), solid);
		h = solid * 0.8;
		r = mix(0.9, rough, solid); m = mix(0.0, metal, solid);
	}
	// suciedad baja (zócalo) y oscurecimiento general por ruido
	if (!top) {
		// churretes verticales de suciedad
		float st = vnoise(vec2(uv.x * 1.7, wpos.y * 0.12));
		col *= 1.0 - grime * 0.4 * smoothstep(0.45, 0.95, st);
	} else {
		col *= 1.0 - grime * 0.25 * smoothstep(0.4, 0.9, n1);
	}
	// relieve por derivadas de pantalla (bump mapping sin texturas)
	float bscale = bump * 0.04;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h) * bscale;
	float dhy = dFdy(h) * bscale;
	vec3 rx = cross(dpdy, NORMAL);
	vec3 ry = cross(NORMAL, dpdx);
	float det = dot(dpdx, rx);
	vec3 grad = sign(det) * (dhx * rx + dhy * ry);
	NORMAL = normalize(abs(det) * NORMAL - grad);
	ALBEDO = col;
	METALLIC = m;
	ROUGHNESS = r;
	vec3 em = vec3(0.0);
	if (heat > 0.0) {
		em = vec3(1.0, 0.35, 0.08) * heat * (0.4 + 0.6 * n2) * smoothstep(0.3, 1.0, n1 + 0.3);
	}
	vec3 fl = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 d = lp[i].xyz - wpos;
		float dist = length(d);
		float att = clamp(1.0 - dist / max(lp[i].w, 0.001), 0.0, 1.0);
		fl += lc[i].rgb * lc[i].a * att * att * (0.3 + 0.7 * max(dot(wnorm, d / max(dist, 0.001)), 0.0));
	}
	EMISSION = em + col * fl;
}
"""

## Metal fundido / lava: flujo con costra que se rompe. Ilumina por sí mismo (emisión).
const LAVA := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec2 flow = vec2(0.0, 0.6);
uniform vec3 hot : source_color = vec3(1.0, 0.45, 0.08);
uniform vec3 core : source_color = vec3(1.0, 0.85, 0.4);
uniform float crust = 0.5;
varying vec3 wpos;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.7 + TIME * 1.3) * cos(wpos.z * 0.6 + TIME) * 0.06;
}
void fragment() {
	vec2 uv = wpos.xz * 0.25 + flow * TIME * 0.25;
	float n = vnoise(uv * 1.5) * 0.6 + vnoise(uv * 4.0 - TIME * 0.2) * 0.4;
	float cells = vnoise(uv * 2.5 + TIME * 0.05);
	float cr = smoothstep(0.45, 0.62, cells) * crust;
	vec3 c = mix(hot, core, smoothstep(0.55, 0.9, n));
	c = mix(c, vec3(0.08, 0.03, 0.02), cr);
	ALBEDO = c * (1.2 + 0.3 * sin(TIME * 2.0 + n * 6.0));
}
"""

## Fachada de rascacielos: rejilla de ventanas con montantes, algunas iluminadas, otras rotas.
const FACADE := """
shader_type spatial;
uniform vec3 wall : source_color = vec3(0.22, 0.23, 0.26);
uniform vec3 glass : source_color = vec3(0.05, 0.07, 0.1);
uniform vec3 lit : source_color = vec3(1.0, 0.6, 0.3);
uniform vec2 cell = vec2(2.5, 3.5);
uniform float lit_ratio = 0.12;
uniform float broken = 0.25;
uniform float seed = 0.0;
uniform vec4 lp[4];
uniform vec4 lc[4];
varying vec3 wpos;
varying vec3 wnorm;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wnorm);
	vec3 fl = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 d = lp[i].xyz - wpos;
		float dist = length(d);
		float att = clamp(1.0 - dist / max(lp[i].w, 0.001), 0.0, 1.0);
		fl += lc[i].rgb * lc[i].a * att * att * (0.3 + 0.7 * max(dot(wnorm, d / max(dist, 0.001)), 0.0));
	}
	if (an.y > 0.6) {
		ALBEDO = wall * 0.6; ROUGHNESS = 0.9;
		EMISSION = wall * 0.6 * fl;
	} else {
		vec2 uv = an.x > an.z ? wpos.zy : wpos.xy;
		vec2 p = uv / cell;
		vec2 c = floor(p); vec2 f = fract(p);
		float win = step(0.12, f.x) * step(f.x, 0.88) * step(0.22, f.y) * step(f.y, 0.9);
		float mull = step(abs(f.x - 0.5), 0.025) * win;
		float r = h21(c + seed);
		float isb = step(1.0 - broken, h21(c * 1.7 + seed + 3.0));
		float isl = step(1.0 - lit_ratio, r) * (1.0 - isb);
		vec3 g = mix(glass, vec3(0.0), isb);
		vec3 col = mix(wall * (0.85 + 0.2 * h21(vec2(c.y, seed))), g, win * (1.0 - mull));
		ALBEDO = col;
		METALLIC = win * 0.6;
		ROUGHNESS = mix(0.85, 0.15, win * (1.0 - isb));
		EMISSION = isl * win * (1.0 - mull) * lit * (0.6 + 0.6 * h21(c + 9.0)) * (0.9 + 0.1 * sin(TIME * 3.0 + r * 40.0)) + col * fl;
	}
}
"""

## Pantalla gigante o cartel luminoso dañado: parpadeo, líneas, bandas de interferencia.
const SCREEN := """
shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color = vec3(1.0, 0.15, 0.1);
uniform float seed = 0.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = TIME + seed * 10.0;
	float band = step(0.93, h21(vec2(floor(uv.y * 20.0 + t * 3.0), floor(t * 4.0))));
	uv.x += band * 0.08;
	vec2 g = floor(uv * vec2(24.0, 10.0));
	float blocks = step(0.55, h21(g + floor(t * 1.5)));          // "texto" que cambia
	float scan = 0.75 + 0.25 * sin(uv.y * 300.0);
	float flick = step(0.06, h21(vec2(floor(t * 12.0), seed)));    // apagones cortos
	float dead = step(0.85, h21(floor(uv * vec2(6.0, 3.0)) + seed)); // trozos muertos
	vec3 c = tint * (0.25 + 0.9 * blocks) * scan * flick * (1.0 - dead * 0.9);
	ALBEDO = c * 1.6;
}
"""

static var _shaders := {}
static var _cache := {}


static func _shader(name: String) -> Shader:
	if not _shaders.has(name):
		var s := Shader.new()
		s.code = {"surface": SURFACE, "lava": LAVA, "facade": FACADE, "screen": SCREEN}[name]
		_shaders[name] = s
	return _shaders[name]


## Superficie común. kind: 0 chapa, 1 hormigón, 2 ladrillo, 3 rejilla, 4 metal liso.
static func surface(kind: int, base: Color, accent := Color(0.33, 0.14, 0.06), panel := Vector2(2.0, 1.0),
		rust := 0.35, grime := 0.5, metallic := 0.5, roughness := 0.55, heat := 0.0, scroll := Vector2.ZERO) -> ShaderMaterial:
	var key := "s|%d|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [kind, base.to_html(), accent.to_html(), panel, rust, grime, metallic, roughness, heat, scroll]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shader("surface")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("base_color", Vector3(base.r, base.g, base.b))
	m.set_shader_parameter("accent", Vector3(accent.r, accent.g, accent.b))
	m.set_shader_parameter("panel", panel)
	m.set_shader_parameter("rust", rust)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("metal", metallic)
	m.set_shader_parameter("rough", roughness)
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("scroll", scroll)
	_cache[key] = m
	return m


static func lava(hot := Color(1.0, 0.45, 0.08), core := Color(1.0, 0.85, 0.4), crust := 0.5, flow := Vector2(0, 0.6)) -> ShaderMaterial:
	var key := "l|%s|%s|%s|%s" % [hot.to_html(), core.to_html(), crust, flow]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shader("lava")
	m.set_shader_parameter("hot", Vector3(hot.r, hot.g, hot.b))
	m.set_shader_parameter("core", Vector3(core.r, core.g, core.b))
	m.set_shader_parameter("crust", crust)
	m.set_shader_parameter("flow", flow)
	_cache[key] = m
	return m


static func facade(wall: Color, lit: Color, seed: float, cell := Vector2(2.5, 3.5), lit_ratio := 0.12, broken := 0.25) -> ShaderMaterial:
	var key := "f|%s|%s|%s|%s|%s|%s" % [wall.to_html(), lit.to_html(), seed, cell, lit_ratio, broken]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shader("facade")
	m.set_shader_parameter("wall", Vector3(wall.r, wall.g, wall.b))
	m.set_shader_parameter("lit", Vector3(lit.r, lit.g, lit.b))
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("lit_ratio", lit_ratio)
	m.set_shader_parameter("broken", broken)
	_cache[key] = m
	return m


static func screen(tint: Color, seed: float) -> ShaderMaterial:
	var key := "sc|%s|%s" % [tint.to_html(), seed]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shader("screen")
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("seed", seed)
	_cache[key] = m
	return m
