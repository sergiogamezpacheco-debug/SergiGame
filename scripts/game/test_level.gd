class_name TestLevel
extends Node3D
## Sala de pruebas en geometría básica (greybox): suelo, plataformas a varias alturas,
## rampa, túnel bajo para el deslizamiento y dianas. Sin gráficos definitivos.

const CHECKER_SHADER := """
shader_type spatial;
uniform vec3 color_a : source_color = vec3(0.55, 0.57, 0.62);
uniform vec3 color_b : source_color = vec3(0.42, 0.44, 0.50);
uniform float cell = 1.0;
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(wnorm);
	vec2 uv = n.y > 0.5 ? wpos.xz : (n.x > 0.5 ? wpos.zy : wpos.xy);
	vec2 c = floor(uv / cell);
	float k = mod(c.x + c.y, 2.0);
	ALBEDO = mix(color_a, color_b, k);
	ROUGHNESS = 0.9;
}
"""

var targets: Array[PracticeTarget] = []
var _shader: Shader


func _ready() -> void:
	_shader = Shader.new()
	_shader.code = CHECKER_SHADER
	_build_environment()
	# Suelo y muros.
	_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80), Color(0.55, 0.57, 0.62), Color(0.42, 0.44, 0.5), 2.0)
	for s in [Vector3(0, 3, -40), Vector3(0, 3, 40)]:
		_box(s, Vector3(80, 6, 1), Color(0.45, 0.5, 0.6), Color(0.38, 0.42, 0.52))
	for s in [Vector3(-40, 3, 0), Vector3(40, 3, 0)]:
		_box(s, Vector3(1, 6, 80), Color(0.45, 0.5, 0.6), Color(0.38, 0.42, 0.52))
	# Plataformas escalonadas: 1 m (salto), 2.5 m y 4 m (doble salto).
	_box(Vector3(8, 0.5, -4), Vector3(4, 1, 4), Color(0.3, 0.6, 0.4), Color(0.25, 0.5, 0.35))
	_box(Vector3(13, 1.25, -9), Vector3(4, 2.5, 4), Color(0.3, 0.5, 0.7), Color(0.25, 0.42, 0.6))
	_box(Vector3(18, 2.0, -15), Vector3(4, 4, 4), Color(0.6, 0.4, 0.7), Color(0.5, 0.33, 0.6))
	# Rampa.
	var ramp := _box(Vector3(-6, 1.0, -18), Vector3(4, 0.5, 10), Color(0.7, 0.6, 0.3), Color(0.6, 0.5, 0.25))
	ramp.rotation.x = deg_to_rad(15)
	# Cierre bajo el extremo alto de la rampa: evita que los enemigos se metan debajo y se encajen.
	_box(Vector3(-6, 1.1, -22.6), Vector3(4, 2.2, 0.4), Color(0.6, 0.5, 0.25), Color(0.5, 0.42, 0.2))
	# Túnel bajo (1.2 m de alto) para practicar el deslizamiento.
	_box(Vector3(-12, 0.6, -2), Vector3(0.5, 1.2, 10), Color(0.7, 0.35, 0.3), Color(0.6, 0.3, 0.25))
	_box(Vector3(-9, 0.6, -2), Vector3(0.5, 1.2, 10), Color(0.7, 0.35, 0.3), Color(0.6, 0.3, 0.25))
	_box(Vector3(-10.5, 1.45, -2), Vector3(3.5, 0.5, 10), Color(0.7, 0.35, 0.3), Color(0.6, 0.3, 0.25))
	# Columnas para moverse alrededor.
	for p in [Vector3(-4, 2, -8), Vector3(4, 2, -14), Vector3(-14, 2, -22), Vector3(10, 2, -26)]:
		_box(p, Vector3(1.5, 4, 1.5), Color(0.5, 0.5, 0.55), Color(0.42, 0.42, 0.47))
	# Paredes válidas para correr (color ámbar, como en la Fundición). Solo estas activan la carrera por paredes,
	# para que columnas y plataformas no enganchen al jugador por accidente.
	for w in [[Vector3(-22, 3.5, -15), Vector3(1, 7, 24)], [Vector3(-28, 3.5, -15), Vector3(1, 7, 24)],
			[Vector3(26, 3.5, 2), Vector3(1, 7, 20)], [Vector3(6, 3.5, -33), Vector3(20, 7, 1)]]:
		var wall := _box(w[0], w[1], Color(0.95, 0.58, 0.18), Color(0.75, 0.42, 0.12), 1.0)
		wall.add_to_group("wallrun")
	# Dianas.
	for p in [Vector3(-3, 1.5, -12), Vector3(0, 2.5, -20), Vector3(4, 1.5, -18),
			Vector3(-8, 4.0, -26), Vector3(12, 5.5, -22), Vector3(-18, 1.5, -10)]:
		var t := PracticeTarget.new()
		t.position = p
		add_child(t)
		targets.append(t)


func reset_targets() -> void:
	for t in targets:
		t.reset()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.12, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.7)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.12, 0.18)
	env.fog_density = 0.01
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.1
	# Sombras solo si se activan en Configuración > Gráficos (gastan batería en móvil).
	sun.shadow_enabled = bool(Settings.get_value("shadows"))
	sun.directional_shadow_max_distance = 40.0
	sun.add_to_group("shadow_light")
	add_child(sun)


func _box(pos: Vector3, size: Vector3, a: Color, b: Color, cell := 1.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("color_a", Vector3(a.r, a.g, a.b))
	mat.set_shader_parameter("color_b", Vector3(b.r, b.g, b.b))
	mat.set_shader_parameter("cell", cell)
	mi.material_override = mat
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body
