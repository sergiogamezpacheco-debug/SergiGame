class_name MenuBackground
extends Node3D
## Fondo 3D del menú: la sala de hornos de una instalación infernal.
## Canal de escoria, pilares, braseros con fuego, ascuas y humo; luces rojas y naranjas
## que parpadean. La cámara gira despacio en la portada y viaja al pedestal del personaje
## o al expositor de armas. Pocas mallas, sin sombras y partículas ajustadas a "Efectos".

const PEDESTAL := Vector3(7.0, 0.0, 2.0)
const STAND := Vector3(-7.0, 1.25, 2.0)
## Personalización: el arma flota por encima del expositor, lejos del suelo.
const BENCH := STAND + Vector3(0, 3.0, 0)
const BENCH_YAW := PI * 0.5 + 0.35
const BENCH_TILT := 0.12
const FIT_ZOOM := 0.24
const FIGURE_ZOOM := 0.5       # el personaje, alto y estrecho, llena más el hueco
const MAX_TILT := 1.1
const PALE_LAYER := 4           # un personaje casi blanco: las luces de taller lo quemarían y solo lleva la de frente
const BENCH_LAYER := 2          # la luz de taller solo alumbra el arma, no la sala

var camera: Camera3D
var model: ProtagonistModel
var figure: ProtagonistModel     # el personaje en la tienda
var weapon_root: Node3D
var _shown: Weapon
var mode := "home"        # home / character / arsenal / customize / shop
var model_yaw := PI + 0.5  # el visor mira a -z: así se ve de frente y algo de lado
var zoom := 0.5            # 0 = lejos (cuerpo entero), 1 = cerca (torso)
var weapon_yaw := BENCH_YAW     # giro del arma en la personalización
var weapon_tilt := BENCH_TILT
var _front: DirectionalLight3D
var weapon_zoom := FIT_ZOOM         # 0 = entera y con aire, 1 = un detalle
var _bench: Node3D              # luces y fondo oscuro, solo a la vista en la personalización
var _stand: Array[Node3D] = []  # expositor y sus luces, que ahí se esconden
var _env: Environment
## Hueco de la pantalla donde se enseña el arma en esos dos modos.
var view := CustomizeScreen.VIEW
var accent := UiTheme.ORANGE    # color del fondo (la tienda pone el del arma)
var _back_mat: StandardMaterial3D
var _size := Vector2(1.6, 0.4)  # largo y alto del arma y dónde hay que ponerla para centrarla
var _size_goal := Vector2(1.6, 0.4)
var _center_goal := Vector3.ZERO
var _holder: Node3D
var _t := 0.0
var _flicker: Array[OmniLight3D] = []
var _base_energy: Array[float] = []
var _cam_pos := Vector3(0, 3.2, 13)
var _cam_look := Vector3(0, 2.0, 0)
var _particles: Array[CPUParticles3D] = []


func _ready() -> void:
	_build_world()
	_build_pedestal()
	_build_stand()
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.far = 120.0
	add_child(camera)
	camera.current = true
	_update_camera(1.0)
	Settings.changed.connect(_apply_effects)
	_apply_effects()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.005, 0.005)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.08, 0.05)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.04, 0.02)
	env.fog_density = 0.035
	# Sin resplandor (glow): en algunas gráficas móviles con el renderizador Compatibility
	# da problemas; el brillo lo dan los materiales emisivos.
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var floor_mat := Art.metal(Color(0.09, 0.07, 0.07), 2.0, 0.8, 0.4)
	var wall_mat := Art.metal(Color(0.11, 0.08, 0.08), 3.0, 0.7)
	var dark := Art.plate(Color(0.05, 0.04, 0.04), 0.6, 0.6)
	var hazard := Art.metal(Color(0.15, 0.1, 0.08), 1.0, 0.5, 0.0, 1.0, 0.0)
	# Suelo, a dos lados del canal de escoria.
	Art.box(self, Vector3(40, 0.4, 13), Vector3(0, -0.2, 6.0), floor_mat)
	Art.box(self, Vector3(40, 0.4, 13), Vector3(0, -0.2, -11.5), floor_mat)
	# Canal de escoria incandescente (z de -5 a -2).
	Art.box(self, Vector3(40, 0.2, 3.0), Vector3(0, -0.9, -3.5), Art.glow(Color(1.0, 0.3, 0.05), 3.0))
	Art.box(self, Vector3(40, 0.5, 0.25), Vector3(0, -0.25, -1.9), hazard)
	Art.box(self, Vector3(40, 0.5, 0.25), Vector3(0, -0.25, -5.1), hazard)
	# Pared del fondo con hornos.
	Art.box(self, Vector3(40, 16, 1), Vector3(0, 8, -18), wall_mat)
	for i in 4:
		var x := -12.0 + i * 8.0
		Art.box(self, Vector3(4.5, 5.0, 0.6), Vector3(x, 2.6, -17.3), dark)
		Art.box(self, Vector3(3.2, 2.4, 0.2), Vector3(x, 2.0, -16.95), Art.glow(Color(1.0, 0.36, 0.06), 2.5))
		Art.box(self, Vector3(1.2, 9.0, 1.2), Vector3(x, 10.0, -17.0), dark)
	# Pilares a los lados y vigas del techo.
	for side in [-1.0, 1.0]:
		for k in 4:
			var z := 8.0 - k * 7.0
			Art.box(self, Vector3(1.4, 14, 1.4), Vector3(side * 15.0, 7, z), wall_mat)
			Art.box(self, Vector3(0.25, 3.0, 0.08), Vector3(side * 14.25, 4, z), Art.glow(Color(0.9, 0.12, 0.05), 1.8))
	for k in 4:
		Art.box(self, Vector3(32, 0.9, 0.9), Vector3(0, 13, 8.0 - k * 7.0), dark)
	# Cadenas colgando y un crisol suspendido.
	Art.box(self, Vector3(3.0, 2.2, 3.0), Vector3(0, 9.5, -8), dark)
	Art.box(self, Vector3(2.4, 0.3, 2.4), Vector3(0, 8.35, -8), Art.glow(Color(1.0, 0.45, 0.1), 2.0))
	for x in [-1.2, 1.2]:
		Art.box(self, Vector3(0.12, 3.5, 0.12), Vector3(x, 11.8, -8), dark)
	# Braseros con fuego.
	for p in [Vector3(-4.5, 0, 6.5), Vector3(4.5, 0, 6.5), Vector3(-10, 0, -9), Vector3(10, 0, -9)]:
		_brazier(p)
	# Luces: la escoria (naranja), los hornos (rojo) y un contraluz.
	_light(Vector3(0, 1.0, -3.5), Color(1.0, 0.4, 0.1), 3.0, 18.0, true)
	_light(Vector3(-8, 3.0, -15), Color(1.0, 0.2, 0.06), 2.5, 16.0, true)
	_light(Vector3(8, 3.0, -15), Color(1.0, 0.2, 0.06), 2.5, 16.0, true)
	_light(Vector3(0, 9.0, 10), Color(0.8, 0.15, 0.1), 1.2, 22.0, false)
	# Ascuas que suben desde el canal y humo bajo el techo.
	_particles.append(_embers(Vector3(0, -0.5, -3.5), Vector3(18, 0.2, 1.5), 90))
	_particles.append(_smoke(Vector3(0, 9, -9), Vector3(14, 1.5, 6), 14))


func _brazier(p: Vector3) -> void:
	var dark := Art.plate(Color(0.06, 0.05, 0.05), 0.7, 0.5)
	Art.box(self, Vector3(0.9, 0.9, 0.9), p + Vector3(0, 0.45, 0), dark)
	Art.box(self, Vector3(0.7, 0.1, 0.7), p + Vector3(0, 0.92, 0), Art.glow(Color(1.0, 0.5, 0.1), 3.0))
	_light(p + Vector3(0, 1.8, 0), Color(1.0, 0.45, 0.12), 1.6, 7.0, true)
	var f := _embers(p + Vector3(0, 1.0, 0), Vector3(0.3, 0.05, 0.3), 22)
	f.gravity = Vector3(0, 2.2, 0)
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 1.4
	f.lifetime = 0.9
	f.scale_amount_min = 1.6
	f.scale_amount_max = 3.2
	_particles.append(f)


func _light(p: Vector3, c: Color, energy: float, rng: float, flicker: bool) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	add_child(l)
	if flicker:
		_flicker.append(l)
		_base_energy.append(energy)


func _embers(p: Vector3, box: Vector3, amount: int) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.position = p
	e.amount = amount
	e.lifetime = 3.0
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = box
	e.direction = Vector3.UP
	e.spread = 25.0
	e.gravity = Vector3(0, 0.6, 0)
	e.initial_velocity_min = 0.8
	e.initial_velocity_max = 2.2
	e.scale_amount_min = 0.6
	e.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	e.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.8, 0.3, 1.0))
	g.set_color(1, Color(1.0, 0.15, 0.02, 0.0))
	e.color_ramp = g
	add_child(e)
	return e


func _smoke(p: Vector3, box: Vector3, amount: int) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.position = p
	s.amount = amount
	s.lifetime = 9.0
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = box
	s.gravity = Vector3(0.25, 0.08, 0)
	s.initial_velocity_min = 0.1
	s.initial_velocity_max = 0.3
	s.scale_amount_min = 0.7
	s.scale_amount_max = 1.3
	s.preprocess = 9.0
	var q := QuadMesh.new()
	q.size = Vector2(6, 6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _soft_dot()
	q.material = m
	s.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(0.15, 0.06, 0.05, 0.0))
	g.add_point(0.3, Color(0.15, 0.06, 0.05, 0.35))
	g.set_color(g.get_point_count() - 1, Color(0.1, 0.04, 0.04, 0.0))
	s.color_ramp = g
	add_child(s)
	return s


func _soft_dot() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2))
	return ImageTexture.create_from_image(img)


func _build_pedestal() -> void:
	var dark := Art.plate(Color(0.07, 0.06, 0.06), 0.7, 0.4)
	Art.box(self, Vector3(2.6, 0.3, 2.6), PEDESTAL + Vector3(0, 0.15, 0), dark)
	# Solo un filo encendido alrededor del pedestal (que no deslumbre).
	var rim := Art.glow(Color(0.9, 0.12, 0.05), 1.2)
	for k in 4:
		var a := k * PI * 0.5
		var off := Vector3(sin(a), 0, cos(a)) * 1.3
		var sz := Vector3(2.62, 0.05, 0.06) if k % 2 == 0 else Vector3(0.06, 0.05, 2.62)
		Art.box(self, sz, PEDESTAL + off + Vector3(0, 0.29, 0), rim)
	model = ProtagonistModel.new()
	model.position = PEDESTAL + Vector3(0, 0.31, 0)
	add_child(model)
	model.set_pose("idle")
	_dress_model()
	Progression.shop_changed.connect(_dress_model)
	# Luz roja de presentación y un relleno frío tenue para leer la silueta.
	_light(PEDESTAL + Vector3(-2.2, 3.0, 2.0), Color(1.0, 0.2, 0.1), 2.6, 8.0, false)
	_light(PEDESTAL + Vector3(0.5, 2.0, 3.0), Color(1.0, 0.85, 0.75), 2.4, 7.0, false)  # luz de frente
	_light(PEDESTAL + Vector3(2.0, 2.5, -2.0), Color(0.4, 0.55, 0.8), 1.2, 6.0, false)  # contraluz frío


func _build_stand() -> void:
	var dark := Art.plate(Color(0.07, 0.06, 0.06), 0.7, 0.4)
	var before := get_child_count()
	Art.box(self, Vector3(1.6, 1.0, 1.0), STAND + Vector3(0, -0.75, 0), dark)
	Art.box(self, Vector3(1.7, 0.04, 1.1), STAND + Vector3(0, -0.24, 0), Art.glow(Color(1.0, 0.35, 0.08), 1.5))
	_light(STAND + Vector3(0.8, 1.2, 1.5), Color(1.0, 0.45, 0.2), 2.0, 5.0, false)
	_light(STAND + Vector3(-0.6, 0.8, 1.6), Color(1.0, 0.9, 0.8), 2.4, 4.0, false)
	for i in range(before, get_child_count()):
		_stand.append(get_child(i))
	weapon_root = Node3D.new()
	weapon_root.position = STAND + Vector3(0, 0.1, 0)
	add_child(weapon_root)
	# Luz neutra de taller, solo en la personalización: que se lea también el M16, que es negro.
	_bench = Node3D.new()
	_bench.visible = false
	add_child(_bench)
	for l: Array in [[Vector3(-28, 25, 0), Color(1.0, 0.96, 0.9), 1.5], [Vector3(-20, 165, 0), Color(1.0, 0.5, 0.25), 1.3], [Vector3(20, -45, 0), Color(0.65, 0.78, 1.0), 0.7]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = false
		d.light_cull_mask = BENCH_LAYER
		_bench.add_child(d)
	# Un fondo oscuro tapa la sala: el arma se recorta mejor y el móvil dibuja menos.
	var g := Gradient.new()
	g.set_color(0, Color(0.17, 0.07, 0.05))
	g.set_color(1, Color(0.025, 0.012, 0.012))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.72)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_texture = gt
	_back_mat = m
	var q := QuadMesh.new()
	q.size = Vector2(34, 20)
	q.material = m
	var back := MeshInstance3D.new()
	back.mesh = q
	back.position = BENCH + Vector3(0, 0, -1.4)
	_bench.add_child(back)


## Coloca el modelo 3D del arma elegida en el expositor (el mismo que se ve en partida).
func show_weapon(w: Weapon) -> void:
	for c in weapon_root.get_children():
		c.queue_free()
	figure = null
	_shown = w
	if w == null:
		return
	var holder := Node3D.new()
	_holder = holder
	holder.scale = Vector3.ONE * 2.3 * w.show_scale
	holder.position = Vector3(0, 0, 0.25) + w.show_offset
	weapon_root.add_child(holder)
	w.build_view_model(holder)
	if on_bench():
		fit_weapon()
		_holder.position = _center_goal
		_size = _size_goal


## El personaje del pedestal, con la skin que tenga puesta.
func _dress_model() -> void:
	model.set_skin(ProtagonistMesh.worn_skin())


## El unicornio es más alto (cuerno) y casi blanco: algo más lejos y con menos luz de frente. El payaso (peluca) y el
## Peaky (boina), igual. Con menos luz, además, lo negro sigue siendo negro.
func _fit_figure() -> void:
	weapon_zoom = FIGURE_ZOOM - {"unicornio": 0.15, "payaso": 0.12, "peaky": 0.06}.get(figure.skin, 0.0)
	_front.light_energy = {"unicornio": 0.75, "reactor": 0.8, "payaso": 0.8, "peaky": 0.7, "alien": 0.9}.get(figure.skin, 1.5)


func _has_figure() -> bool:
	return is_instance_valid(figure) and not _holder.is_queued_for_deletion()


## Enseña al personaje de cuerpo entero en el sitio del arma, con ese aspecto (tienda).
func show_character(skin: String) -> void:
	if _has_figure():
		figure.set_skin(skin)
		fit_weapon()
		_fit_figure()
		return
	show_weapon(null)
	_holder = Node3D.new()
	weapon_root.add_child(_holder)
	figure = ProtagonistModel.new()
	figure.skin = skin
	figure.rotation.y = PI - BENCH_YAW + 0.45     # de frente con el giro inicial
	_holder.add_child(figure)
	figure.set_pose("idle")
	# Una luz de frente: su blindaje es más oscuro que las armas.
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-18, -12, 0)
	front.light_energy = 1.5
	front.shadow_enabled = false
	front.light_cull_mask = BENCH_LAYER | PALE_LAYER
	front.top_level = true
	_holder.add_child(front)
	_front = front
	_fit_figure()
	fit_weapon()
	_holder.position = _center_goal
	_size = _size_goal


func on_bench() -> bool:
	return mode in ["customize", "shop"]


func shown() -> Weapon:
	return _shown if is_instance_valid(_holder) and not _holder.is_queued_for_deletion() else null


## Mide el arma con lo que lleva puesto: gira alrededor de su centro y cabe entera en el hueco. Al cambiar
## una pieza se recoloca poco a poco.
func fit_weapon() -> void:
	var box := AABB()
	for n: Node in _holder.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = 1 | (PALE_LAYER if _has_figure() and figure.skin in ["unicornio", "reactor", "payaso", "peaky", "alien"] else BENCH_LAYER)
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := weapon_root.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	_center_goal = _holder.position - box.get_center()
	# Lo que tiene de fondo también cuenta: girada, ocupa sitio a lo ancho.
	_size_goal = Vector2(maxf(box.size.z, box.size.x) + minf(box.size.z, box.size.x) * 0.3, box.size.y)


func reset_view() -> void:
	weapon_yaw = BENCH_YAW
	weapon_tilt = BENCH_TILT
	if _has_figure():
		_fit_figure()
	else:
		weapon_zoom = FIT_ZOOM


## by: lo arrastrado, en partes del alto de la pantalla.
func turn_weapon(by: Vector2) -> void:
	weapon_yaw = wrapf(weapon_yaw + by.x * 4.0, -PI, PI)
	weapon_tilt = clampf(weapon_tilt + by.y * 2.5, -MAX_TILT, MAX_TILT)


func zoom_weapon(z: float) -> void:
	weapon_zoom = clampf(z, 0.0, 1.0)


func set_mode(m: String) -> void:
	mode = m
	var bench := on_bench()
	view = ShopScreen.VIEW if m == "shop" else CustomizeScreen.VIEW
	if m == "customize":
		accent = UiTheme.ORANGE
	_bench.visible = bench
	for n in _stand:
		n.visible = not bench
	_env.ambient_light_color = Color(0.55, 0.55, 0.6) if bench else Color(0.32, 0.08, 0.05)
	weapon_root.position = BENCH if bench else STAND + Vector3(0, 0.1, 0)
	model.set_pose("idle")


func _apply_effects() -> void:
	var f := Settings.effects_factor()
	for p in _particles:
		if not p.has_meta("base"):
			p.set_meta("base", p.amount)
		var n := maxi(4, int(int(p.get_meta("base")) * f))
		if p.amount != n:
			p.amount = n


func _process(delta: float) -> void:
	_t += delta
	for i in _flicker.size():
		var n := sin(_t * 7.0 + i * 1.7) * 0.5 + sin(_t * 13.0 + i * 3.1) * 0.3
		_flicker[i].light_energy = _base_energy[i] * (0.85 + 0.15 * n)
	model.rotation.y = model_yaw
	# El arma se ve de lado y se balancea despacio.
	if on_bench():
		var k := minf(delta * 8.0, 1.0)
		if is_instance_valid(_holder):
			_holder.position = _holder.position.lerp(_center_goal, k)
		_size = _size.lerp(_size_goal, k)
		var glow := Color.WHITE.lerp(accent.lerp(Color.WHITE, 0.35) * 1.6, 0.0 if mode == "customize" else 0.8)
		_back_mat.albedo_color = _back_mat.albedo_color.lerp(glow, k)
		weapon_root.basis = Basis(Vector3.RIGHT, weapon_tilt) * Basis(Vector3.UP, weapon_yaw)
	else:
		weapon_root.rotation = Vector3(0, PI * 0.5 + sin(_t * 0.6) * 0.7, 0)
	_update_camera(minf(delta * 3.0, 1.0))


func _update_camera(k: float) -> void:
	var pos: Vector3
	var look: Vector3
	match mode:
		"character":
			var far := lerpf(4.8, 2.0, zoom)
			# El modelo queda a la derecha de la pantalla; a la izquierda va el panel.
			look = PEDESTAL + Vector3(-far * 0.3, lerpf(1.15, 1.5, zoom), 0)
			pos = look + Vector3(0, 0.2, far)
		"arsenal":
			look = STAND + Vector3(-1.5, 0.15, 0)
			pos = look + Vector3(0, 0.5, 2.4)
		"customize", "shop":
			# De frente, con el arma en su hueco (view): la distancia sale de lo que mide el arma con lo que lleva
			# puesto y de lo ancha que es la pantalla.
			var vs := get_viewport().get_visible_rect().size
			var high := 2.0 * tan(deg_to_rad(camera.fov * 0.5))      # alto que se ve a 1 m
			var fit := maxf(_size.x * 1.22 / (vs.x / vs.y * view.size.x), _size.y * 1.15 / view.size.y) / high
			var d := fit * lerpf(1.2, 0.35, weapon_zoom) + _size.x * 0.2      # la punta girada hacia la cámara queda más cerca
			var mid := view.get_center()
			look = BENCH + Vector3((0.5 - mid.x) * vs.x / vs.y, mid.y - 0.5, 0) * high * d
			pos = look + Vector3(0, 0, d)
		_:
			var a := _t * 0.05
			look = Vector3(0, 2.2, -4)
			pos = Vector3(sin(a) * 6.0, 3.4 + sin(_t * 0.2) * 0.3, 12.0 + cos(a) * 1.5)
	_cam_pos = _cam_pos.lerp(pos, k)
	_cam_look = _cam_look.lerp(look, k)
	camera.look_at_from_position(_cam_pos, _cam_look)
