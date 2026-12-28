class_name FarmNight
extends Node
## El paso del tiempo en el mapa: mueve el cielo, el sol, la luna, la niebla y la luz ambiente, y enciende farolas, focos
## y linternas. `dusk` va poco a poco hacia `goal` (NightConfig.dusk_for según la oleada): nunca oscurece de golpe.
##
## Solo hay una luz con sombras: es el sol hasta que se apaga y después la luna, así que de noche no se dibuja nada más.

const ARMS_LAYER := 1 << 11

var level: LevelGranja
var player: Player
var dusk := 0.0
var goal := 0.0
var spots_on := false
var torch: SpotLight3D
var torch_on := false
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var _keys: Array[Dictionary] = []
var _applied := -1.0
var _t := 0.0
var _lamps := 0.0
var _spots := 0.0
var _was_dark := false
var _lanterns := {}          # civil -> farolillo


func setup(p_level: LevelGranja, p_player: Player) -> void:
	level = p_level
	player = p_player
	for c in level.get_children():
		if c is DirectionalLight3D:
			sun = c
		elif c is WorldEnvironment:
			env = c.environment
	sky = env.sky.sky_material
	var top: Vector3 = sky.get_shader_parameter("top")
	var hor: Vector3 = sky.get_shader_parameter("horizon")
	var gro: Vector3 = sky.get_shader_parameter("ground")
	_keys.append({"at": 0.0, "top": Color(top.x, top.y, top.z), "horizon": Color(hor.x, hor.y, hor.z), "ground": Color(gro.x, gro.y, gro.z),
		"ambient": env.ambient_light_color, "ambient_energy": env.ambient_light_energy, "fog": env.fog_light_color,
		"sun": sun.light_color, "energy": sun.light_energy, "rot": sun.rotation_degrees})
	for k: Dictionary in NightConfig.KEYS:
		_keys.append(k)
	var sh := Shader.new()
	sh.code = LevelBase.SKY_SHADER.replace("\nvoid sky() {", MOON_UNIFORMS + "\nvoid sky() {").replace("\n\tCOLOR = c;", MOON_SKY)
	sky.shader = sh
	sky.set_shader_parameter("moon_dir", Basis.from_euler(NightConfig.MOON_ROT * (PI / 180.0)).z)
	for s in level.switches:
		s.attach(self)
	_make_torch()
	reset()


const MOON_UNIFORMS := """
uniform float night = 0.0;
uniform vec3 moon_dir = vec3(0.0, 1.0, 0.0);
"""
## Estrellas, halo y una luna con manchas; las nubes del cielo pasan por delante.
const MOON_SKY := """
	if (night > 0.0) {
		vec2 sp = EYEDIR.xz / (abs(y) + 0.35) * 34.0;
		vec2 cell = floor(sp);
		float s = h21(cell);
		float star = smoothstep(0.13, 0.0, length(fract(sp) - vec2(0.3 + 0.4 * h21(cell + 3.0), 0.3 + 0.4 * h21(cell + 7.0)))) * step(0.90, s) * (0.35 + 0.65 * h21(cell + 11.0));
		float veil = 1.0 - 0.75 * smoothstep(0.42, 0.78, cl);
		c += vec3(0.75, 0.85, 1.0) * star * smoothstep(0.03, 0.3, y) * night * veil * 0.8;
		float d = dot(EYEDIR, moon_dir);
		c += vec3(0.16, 0.24, 0.42) * night * (pow(max(d, 0.0), 220.0) * 0.9 + pow(max(d, 0.0), 18.0) * 0.22);
		float disc = smoothstep(0.99893, 0.99908, d);
		vec3 mx = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir));
		vec2 mp = vec2(dot(EYEDIR, mx), dot(EYEDIR, cross(moon_dir, mx))) / 0.045;
		float seas = smoothstep(0.38, 0.72, vn(mp * 2.1 + 5.3) * 0.65 + vn(mp * 5.0 + 1.7) * 0.35);
		vec3 moon = mix(vec3(0.98, 0.98, 0.94), vec3(0.60, 0.65, 0.74), seas * 0.8) * (0.80 + 0.2 * sqrt(max(1.0 - dot(mp, mp), 0.0)));
		c = mix(c, moon, disc * smoothstep(0.0, 0.7, night) * veil);
	}
	COLOR = c;"""


func _make_torch() -> void:
	torch = SpotLight3D.new()
	torch.light_color = NightConfig.TORCH["color"]
	torch.spot_range = NightConfig.TORCH["reach"]
	torch.spot_angle = NightConfig.TORCH["angle"]
	torch.light_energy = NightConfig.TORCH["energy"]
	torch.spot_attenuation = 0.5
	torch.light_cull_mask &= ~ARMS_LAYER      # a un palmo, quemaría los brazos y el arma
	torch.spot_angle_attenuation = 0.9
	torch.light_specular = 0.3
	torch.position = Vector3(0.22, -0.14, 0.1)
	torch.rotation_degrees = Vector3(0.6, 0.6, 0)
	torch.visible = false
	player.camera.add_child(torch)
	player.weapons.weapon_changed.connect(func(_i: int) -> void: _mark_arms.call_deferred())
	_mark_arms.call_deferred()


func _mark_arms() -> void:
	for n: Node in [player.arms, player.body]:
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			g.layers = ARMS_LAYER


func reset() -> void:
	dusk = 0.0
	goal = 0.0
	_was_dark = false
	_lamps = 0.0
	_spots = 0.0
	spots_on = false
	_show_switches()
	_auto()
	_applied = -1.0
	_apply()


## Salta a un momento sin transición (pruebas y capturas).
func jump_to(v: float) -> void:
	goal = v
	dusk = v
	_auto()
	_lamps = float(dusk >= NightConfig.LAMPS_AT)
	_spots = float(spots_on)
	_apply()


func set_spots(on: bool) -> void:
	spots_on = on
	_show_switches()


func _show_switches() -> void:
	for s in level.switches:
		s.show_state(spots_on)


func _process(delta: float) -> void:
	dusk = move_toward(dusk, goal, NightConfig.SPEED * delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = NightConfig.STEP
	_auto()
	# Al encenderse parpadean un momento, como lámparas viejas.
	_lamps = _warm(_lamps, dusk >= NightConfig.LAMPS_AT)
	_spots = _warm(_spots, spots_on)
	_apply()


static func _warm(k: float, on: bool) -> float:
	if not on:
		return 0.0
	if k >= 1.0:
		return 1.0
	k = minf(k + 0.12, 1.0)
	return k if k >= 1.0 or randf() > 0.35 else maxf(k - 0.2, 0.05)


## Los focos se encienden solos una vez, al caer la noche; desde ahí manda el interruptor.
func _auto() -> void:
	var dark := dusk >= NightConfig.SPOTS_AT
	if dark and not _was_dark:
		set_spots(true)
	_was_dark = dark
	torch_on = dusk >= NightConfig.TORCH_AT and player.health > 0.0
	torch.visible = torch_on
	_light_civilians(dusk >= NightConfig.TORCH_AT)


func _apply() -> void:
	level.set_night_lights(0, _lamps)
	level.set_night_lights(1, _spots)
	if is_equal_approx(_applied, dusk):
		return
	_applied = dusk
	var i := 0
	while i < _keys.size() - 2 and dusk > float(_keys[i + 1]["at"]):
		i += 1
	var a := _keys[i]
	var b := _keys[i + 1]
	var k := clampf(inverse_lerp(a["at"], b["at"], dusk), 0.0, 1.0)
	for n: String in ["top", "horizon", "ground"]:
		var c := (a[n] as Color).lerp(b[n], k)
		sky.set_shader_parameter(n, Vector3(c.r, c.g, c.b))
	env.ambient_light_color = (a["ambient"] as Color).lerp(b["ambient"], k)
	env.ambient_light_energy = lerpf(a["ambient_energy"], b["ambient_energy"], k)
	env.fog_light_color = (a["fog"] as Color).lerp(b["fog"], k)
	var night := clampf(inverse_lerp(NightConfig.SWAP, 1.0, dusk), 0.0, 1.0)
	sky.set_shader_parameter("night", clampf(inverse_lerp(0.6, 0.95, dusk), 0.0, 1.0))
	if dusk < NightConfig.SWAP:
		sun.rotation_degrees = (a["rot"] as Vector3).lerp(b["rot"], k)
		sun.light_color = (a["sun"] as Color).lerp(b["sun"], k)
		sun.light_energy = lerpf(a["energy"], b["energy"], k)
	else:
		sun.rotation_degrees = NightConfig.MOON_ROT
		sun.light_color = NightConfig.MOON_COLOR
		sun.light_energy = NightConfig.MOON_ENERGY * night


# ------------------------------------------------------------------ farolillos de los civiles

func _light_civilians(on: bool) -> void:
	for c: Civilian in get_tree().get_nodes_in_group("civilians"):
		if not _lanterns.has(c):
			_lanterns[c] = _make_lantern(c)
		(_lanterns[c] as Node3D).visible = on and c.alive
	for c: Variant in _lanterns.keys():
		if not is_instance_valid(c):
			_lanterns.erase(c)


## Un farol pequeño colgado del cinturón, con luz corta y sin sombras.
func _make_lantern(c: Civilian) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0.21, 0.93, -0.12)
	c.add_child(root)
	var dark := Art.plate(Color(0.10, 0.10, 0.11), 0.4, 0.5)
	for p: Array in [[Kit.cyl(0.055, 0.06, 0.03, 8), -0.075, dark], [Kit.cyl(0.04, 0.045, 0.11, 8), 0.0, Art.glow(Color(1.0, 0.78, 0.45), 1.6)],
			[Kit.cyl(0.05, 0.02, 0.04, 8), 0.075, dark]]:
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.position.y = p[1]
		m.material_override = p[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 45.0
		root.add_child(m)
	var l := OmniLight3D.new()
	l.light_color = NightConfig.CIVIL["color"]
	l.omni_range = NightConfig.CIVIL["reach"]
	l.light_energy = NightConfig.CIVIL["energy"]
	l.light_specular = 0.1
	l.position = Vector3(0.16, 0.25, -0.3)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	l.distance_fade_length = 6.0
	root.add_child(l)
	return root


static func title_for(v: float) -> String:
	return "Día" if v < 0.1 else ("Atardecer" if v < 0.62 else ("Anochecer" if v < 0.95 else "Noche"))
