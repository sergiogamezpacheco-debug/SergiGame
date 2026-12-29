class_name TransportHeli
extends Node3D
## El helicóptero de transporte: portones que se abren, ocho asientos y vuelo. Lo usan el helipuerto y el rescate.
##
## No decide nada: quién sube, cuándo se cierra y cuándo vuela se lo dicen Heliport y Rescue. Los vuelos dependen solo del
## tiempo (`land`, `leave`), así que todos los móviles lo ven en el mismo sitio.

signal boarded(who: Node3D)

const S := 1.15                      # un poco más grande que el de suministros
const HULL_Y := 0.785 * S            # del suelo a la panza, con las ruedas apoyadas
const FLOOR := HULL_Y + 0.15 * S
const SEATS := 8
const BOARD_TIME := 1.15
const DOOR_TIME := 1.3
const EYE := 1.2                     # la vista de quien va sentado
const LAND_DOWN := 6.0               # segundos del descenso final
const LEAVE_TIME := 13.0

enum { GROUND, LANDING, LEAVING }

var mode := GROUND
var time := 0.0                      # del vuelo
var land_time := 24.0
var home := Transform3D.IDENTITY     # donde se posa
var power := 0.0                     # motor: 0 parado, 1 a tope
var power_goal := 0.0
var doors := 1.0                     # 1 = abiertas
var doors_goal := 1.0
var riders := {}                     # quién -> asiento
var dusk := 0.0
var _in := {}                        # quién -> [avance, desde dónde]
var _hull: Node3D
var _main: Node3D
var _tail: Node3D
var _blur: MeshInstance3D
var _panels: Array[Node3D] = []
var _strobes: Array[MeshInstance3D] = []
var _cabin_light: OmniLight3D
var _beam: SpotLight3D
var _sound: AudioStreamPlayer3D
var _dust: CPUParticles3D
var _leaves: CPUParticles3D
var _solid: StaticBody3D
var _curve: Curve3D
var _t := 0.0

static var _mesh_open: ArrayMesh
static var _door_l: ArrayMesh
static var _door_r: ArrayMesh
static var _cabin: ArrayMesh


func setup(at: Transform3D) -> void:
	home = at
	name = "transporte"
	_make()
	global_transform = at


# ------------------------------------------------------------------ asientos

## Suelo del asiento `i`, respecto al helicóptero: cuatro de espaldas a los pilotos y cuatro enfrente.
static func seat(i: int) -> Transform3D:
	var front := i < 4
	var x := (float(i % 4) - 1.5) * 0.5 * S
	return Transform3D(Basis(Vector3.UP, PI if front else 0.0), Vector3(x, FLOOR, (-2.05 if front else 1.95) * S))


## Punto del suelo junto al portón de ese lado (-1 izquierda, 1 derecha).
func door_point(side: float) -> Vector3:
	return global_transform * Vector3(side * 2.35, 0.05, 0.05)


func near_side(p: Vector3) -> float:
	return -1.0 if to_local(p).x < 0.0 else 1.0


func free_seat() -> int:
	for i in [1, 6, 2, 5, 0, 7, 3, 4]:
		if not i in riders.values():
			return i
	return -1


## Sube a pie, por el portón de su lado. El asiento lo elige quien manda.
func board(who: Node3D, seat_index: int, at_once := false) -> void:
	if riders.has(who) or seat_index < 0:
		return
	riders[who] = seat_index
	_in[who] = [1.0 if at_once else 0.0, who.global_position]
	who.set_meta("riding", true)
	if who is Civilian:
		(who as Civilian).ride(true)
	if who is Player:
		var p := who as Player
		p.stop_slide()
		p.velocity = Vector3.ZERO
		p.collision_layer = 0
		if p is RemotePlayer:
			(p as RemotePlayer).riding = true
		else:
			p.set_physics_process(false)
			p.weapons.locked = true
			p.arms.visible = false
			p.body.visible = false
	Sfx.play("tablon_quita", 0.6, -4.0)


func unboard(who: Node3D) -> void:
	if not riders.has(who):
		return
	var at := door_point(near_side(_in[who][1]))
	riders.erase(who)
	_in.erase(who)
	if not is_instance_valid(who):
		return
	who.remove_meta("riding")
	if who is Civilian:
		(who as Civilian).ride(false)
	who.global_position = at + Vector3(0, 0.1, 0)
	if who is Player:
		var p := who as Player
		p.collision_layer = WeaponController.LAYER_PLAYER
		if p is RemotePlayer:
			(p as RemotePlayer).riding = false
			(p as RemotePlayer).move.push(p.global_position, p.yaw)
		else:
			p.velocity = Vector3.ZERO
			p.camera.position.y = Player.EYE_STAND
			p.set_physics_process(true)
			p.weapons.locked = false
			p.arms.visible = true
			p.body.visible = true


func empty() -> void:
	for who: Variant in riders.keys():
		if is_instance_valid(who):
			unboard(who)
	riders.clear()
	_in.clear()


func is_seated(who: Node3D) -> bool:
	return riders.has(who) and _in[who][0] >= 1.0


func _place_riders(delta: float) -> void:
	for who: Variant in riders.keys():
		if not is_instance_valid(who) or not (who as Node).is_inside_tree():
			riders.erase(who)
			_in.erase(who)
			continue
		var n := who as Node3D
		var s: Array = _in[who]
		var to := global_transform * seat(riders[who])
		if s[0] < 1.0:
			s[0] = minf(s[0] + delta / BOARD_TIME, 1.0)
			var sill := global_transform * Vector3(near_side(s[1]) * 1.05 * S, FLOOR, 0.05)
			var k: float = s[0]
			n.global_position = (s[1] as Vector3).lerp(sill, smoothstep(0.0, 0.5, k)) + Vector3(0, 0.12 * sin(PI * clampf(k * 2.0, 0.0, 1.0)), 0) if k < 0.5 else sill.lerp(to.origin, smoothstep(0.5, 1.0, k))
			if s[0] >= 1.0:
				_turn(n, to.basis.get_euler().y)
				boarded.emit(n)
		else:
			n.global_position = to.origin
		if n is RemotePlayer:
			_turn(n, to.basis.get_euler().y)
		elif n is Player:
			var p := n as Player
			p.camera.position.y = lerpf(Player.EYE_STAND, EYE, smoothstep(0.5, 1.0, s[0]))


func _turn(n: Node3D, yaw: float) -> void:
	if n is Player:
		(n as Player).yaw = yaw
		(n as Player).pitch = 0.0
		if not n is RemotePlayer:
			(n as Player).add_look(0.0, 0.0)
	n.rotation.y = yaw


# ------------------------------------------------------------------ vuelo

## Llega de `from`, pasa por encima de `over` y se posa en su sitio en land_time segundos.
func land(from: Vector3, over: Vector3, seconds := 24.0) -> void:
	mode = LANDING
	time = 0.0
	land_time = seconds
	power = 1.0
	power_goal = 1.0
	doors = 1.0
	doors_goal = 1.0
	var top := home.origin + Vector3(0, 15, 0)
	var fwd := -home.basis.z
	_curve = Curve3D.new()
	_curve.bake_interval = 2.0
	_curve.add_point(from, Vector3.ZERO, (over - from) * 0.4)
	var side := (over - from).normalized() * 26.0
	_curve.add_point(over, -side, side)
	_curve.add_point(top, -fwd * 34.0 + Vector3(0, 8, 0), Vector3.ZERO)
	_pose()


func leave() -> void:
	mode = LEAVING
	time = 0.0
	power_goal = 1.0


## Segundos que faltan para tocar el suelo.
func eta() -> float:
	return maxf(land_time - time, 0.0) if mode == LANDING else 0.0


func on_ground() -> bool:
	return mode == GROUND


func height() -> float:
	return global_position.y - home.origin.y


## Dónde está según el tiempo de vuelo.
func _pose() -> void:
	if mode == GROUND:
		global_transform = home
		_hull.rotation = Vector3(0, 0, 0)
		return
	if mode == LANDING:
		var cruise := land_time - LAND_DOWN
		if time < cruise:
			var k := time / cruise
			var s := _curve.get_baked_length() * (1.0 - pow(1.0 - k, 1.6))
			var p := _curve.sample_baked(s)
			var q := _curve.sample_baked(minf(s + 3.0, _curve.get_baked_length()))
			var before := _curve.sample_baked(maxf(s - 5.0, 0.0))
			var way := q - p
			var yaw := atan2(-way.x, -way.z) if Vector2(way.x, way.z).length() > 0.05 else home.basis.get_euler().y
			if k > 0.8:
				yaw = lerp_angle(yaw, home.basis.get_euler().y, smoothstep(0.8, 1.0, k))
			global_position = p
			rotation = Vector3(0, yaw, 0)
			var bend := wrapf(atan2(-way.x, -way.z) - atan2(-(p - before).x, -(p - before).z), -PI, PI)
			_hull.rotation = Vector3(0.14 * smoothstep(0.45, 0.8, k) * (1.0 - smoothstep(0.88, 1.0, k)) - 0.08 * (1.0 - k), 0, clampf(bend * 2.2, -0.4, 0.4) * (1.0 - smoothstep(0.8, 1.0, k)))
		else:
			var k := clampf((time - cruise) / LAND_DOWN, 0.0, 1.0)
			var h := 15.0 * pow(1.0 - k, 1.7)
			global_transform = home.translated(Vector3(0, h, 0))
			_hull.rotation = Vector3(0.02, 0, 0.012 * sin(_t * 1.7)) * (1.0 - k)
		return
	var up := 16.0 * smoothstep(0.0, 1.0, time / 6.0) + 2.6 * maxf(time - 5.0, 0.0)
	var go := 1.9 * pow(maxf(time - 3.2, 0.0), 2.0)
	global_transform = home.translated(Vector3(0, up, 0) - home.basis.z * go)
	_hull.rotation = Vector3(-0.2 * smoothstep(3.0, 5.0, time), 0, 0.02 * sin(_t * 1.4))


func _physics_process(delta: float) -> void:
	_t += delta
	power = move_toward(power, power_goal, delta / 3.5)
	doors = move_toward(doors, doors_goal, delta / DOOR_TIME)
	if mode != GROUND:
		time += delta
		if mode == LANDING and time >= land_time:
			mode = GROUND
			_curve = null
	_pose()
	_solid.process_mode = Node.PROCESS_MODE_INHERIT
	_solid.collision_layer = WeaponController.LAYER_WORLD if mode == GROUND else 0
	_place_riders(delta)


func _process(delta: float) -> void:
	_main.rotation.y += 27.0 * power * delta
	_tail.rotation.x += 41.0 * power * delta
	_blur.visible = power > 0.55
	for s in _strobes:
		s.visible = power > 0.05 and fmod(_t, 1.1) < 0.09
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var k := smoothstep(0.0, 1.0, doors)
		_panels[i].position = Vector3(side * 0.07 * smoothstep(0.0, 0.15, k), 0, 2.75 * k)
	var h := height()
	var windy := power > 0.45 and h < 11.0
	_dust.emitting = windy
	_leaves.emitting = windy
	for p: CPUParticles3D in [_dust, _leaves]:
		p.global_position = Vector3(global_position.x, home.origin.y + 0.15, global_position.z)
	var dark := clampf(dusk * 2.0 - 0.8, 0.0, 1.0)
	_beam.visible = dark > 0.05 and mode != LEAVING
	_beam.light_energy = 9.0 * dark
	_cabin_light.visible = doors > 0.02
	if Sfx.enabled:
		if power > 0.02 and not _sound.playing:
			_sound.play()
		_sound.pitch_scale = lerpf(0.45, 1.0, power)
		_sound.volume_db = lerpf(-24.0, 3.0, sqrt(power))
		if power <= 0.02:
			_sound.stop()


# ------------------------------------------------------------------ modelo

func _make() -> void:
	if SupplyHelicopter._body_mesh == null:
		SupplyHelicopter._build()
	if _mesh_open == null:
		_build()
	_hull = Node3D.new()
	add_child(_hull)
	var model := Node3D.new()
	model.scale = Vector3.ONE * S
	model.position.y = HULL_Y
	_hull.add_child(model)
	_part(model, _mesh_open)
	_part(model, _cabin)
	for m: ArrayMesh in [_door_l, _door_r]:
		var d := Node3D.new()
		model.add_child(d)
		_part(d, m)
		_panels.append(d)
	_main = Node3D.new()
	_main.position = SupplyHelicopter.MAST
	model.add_child(_main)
	_part(_main, SupplyHelicopter._blades)
	_blur = _part(_main, SupplyHelicopter._blur)
	_tail = Node3D.new()
	_tail.position = SupplyHelicopter.TAIL
	model.add_child(_tail)
	_part(_tail, SupplyHelicopter._tail_blades)
	for l: Array in [[Vector3(0, -0.05, 0.8), Color(1, 0.15, 0.1)], [Vector3(0, 4.35, 9.35), Color.WHITE]]:
		var b := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.13
		ball.height = 0.26
		ball.radial_segments = 8
		ball.rings = 4
		b.mesh = ball
		b.material_override = LootMesh.mat("nav" + str(l[1]), l[1], 0.0, 0.5, 4.0)
		b.position = l[0]
		model.add_child(b)
		_strobes.append(b)
	_cabin_light = OmniLight3D.new()
	_cabin_light.position = Vector3(0, 2.0, 0)
	_cabin_light.omni_range = 3.4
	_cabin_light.light_energy = 0.9
	_cabin_light.light_color = Color(1.0, 0.62, 0.45)
	model.add_child(_cabin_light)
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, HULL_Y, -3.6 * S)
	_beam.rotation.x = -0.9
	_beam.spot_range = 45.0
	_beam.spot_angle = 22.0
	_beam.light_color = Color(0.86, 0.93, 1.0)
	_beam.visible = false
	_hull.add_child(_beam)
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = SupplyHelicopter._rotor_loop()
	_sound.bus = "SFX"
	_sound.unit_size = 30.0
	_sound.max_distance = 380.0
	add_child(_sound)
	_solid = StaticBody3D.new()
	add_child(_solid)
	for c: Array in [[Vector3(2.75, 2.9, 6.6) , Vector3(0, FLOOR + 1.3, -1.1)], [Vector3(0.9, 1.4, 6.6), Vector3(0, 2.9, 5.6)]]:
		var sh := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = c[0]
		sh.shape = box
		sh.position = c[1]
		_solid.add_child(sh)
	_dust = _cloud(70, 1.7, null, Color(0.52, 0.45, 0.36, 0.34))
	_leaves = _cloud(46, 1.5, null, Color(0.42, 0.40, 0.18))


## Lo que levanta el aire de las palas: sale en círculo desde debajo.
func _cloud(n: int, life: float, mesh: Mesh, col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var dust := col.a < 0.9
	p.amount = n
	p.lifetime = life
	p.emitting = false
	p.top_level = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 7.0
	p.emission_ring_inner_radius = 2.0
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0, 0.3 if dust else -1.0, 0)
	p.radial_accel_min = 9.0
	p.radial_accel_max = 16.0
	p.tangential_accel_min = 2.0
	p.tangential_accel_max = 6.0
	p.scale_amount_min = 1.6 if dust else 0.06
	p.scale_amount_max = 3.6 if dust else 0.13
	p.angle_max = 360.0
	p.angular_velocity_max = 30.0 if dust else 500.0
	var q := QuadMesh.new()
	p.mesh = mesh if mesh else q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if dust else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	if dust:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _soft()
	else:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.material_override = m
	p.color = col
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0 if dust else 1.0))
	g.add_point(0.2, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0 if dust else 1.0))
	p.color_ramp = g
	add_child(p)
	return p


static var _soft_tex: GradientTexture2D


static func _soft() -> GradientTexture2D:
	if _soft_tex == null:
		_soft_tex = GradientTexture2D.new()
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(0.5, 0.0)
		_soft_tex.width = 64
		_soft_tex.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex.gradient = g
	return _soft_tex


func _part(to: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	to.add_child(mi)
	return mi


static func _two_sided(name_: String, col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = LootMesh.mat(name_, col, metal, rough)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _build() -> void:
	var l := SurfaceTool.new()
	var r := SurfaceTool.new()
	for st: SurfaceTool in [l, r]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh_open = SupplyHelicopter.make_body([l, r])
	var skin := _two_sided("heli_two", Color(0.17, 0.19, 0.13), 0.15, 0.62)
	_mesh_open.surface_set_material(0, skin)
	var glass := LootMesh.mat("heli_glass", Color(0.035, 0.05, 0.06), 0.75, 0.08)
	var doors_made: Array[ArrayMesh] = []
	for e: Array in [[l, -1.0], [r, 1.0]]:
		var g := SurfaceTool.new()
		g.begin(Mesh.PRIMITIVE_TRIANGLES)
		for z: float in [-0.78, 0.72]:
			g.append_from(Kit.bbox(Vector3(0.05, 0.66, 0.92), 0.03), 0, Transform3D(Basis(), Vector3(float(e[1]) * 1.172, 1.5, z)))
		doors_made.append(SupplyHelicopter._mesh([[e[0], skin], [g, glass]]))
	_door_l = doors_made[0]
	_door_r = doors_made[1]
	# La cabina por dentro: suelo antideslizante, techo, mamparas, asientos de lona y correas.
	var floor_ := SurfaceTool.new()
	var wall := SurfaceTool.new()
	var cloth := SurfaceTool.new()
	var tube := SurfaceTool.new()
	var strap := SurfaceTool.new()
	for st: SurfaceTool in [floor_, wall, cloth, tube, strap]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := func(st: SurfaceTool, size: Vector3, at: Vector3, bevel := 0.0) -> void:
		st.append_from(Kit.bbox(size, bevel), 0, Transform3D(Basis(), at))
	box.call(floor_, Vector3(2.18, 0.05, 5.1), Vector3(0, 0.12, -0.2))
	for i in 9:
		box.call(tube, Vector3(2.0, 0.012, 0.03), Vector3(0, 0.15, -2.2 + i * 0.5))
	box.call(wall, Vector3(1.9, 0.04, 5.0), Vector3(0, 2.28, -0.2))
	box.call(wall, Vector3(2.1, 2.1, 0.05), Vector3(0, 1.2, -2.72))
	box.call(wall, Vector3(1.9, 2.0, 0.05), Vector3(0, 1.22, 2.42))
	for i in SEATS:
		var xf := seat(i)
		var at := Vector3(xf.origin.x / S, 0.15, xf.origin.z / S)
		var back := 1.0 if i >= 4 else -1.0
		box.call(cloth, Vector3(0.42, 0.05, 0.42), at + Vector3(0, 0.43, 0.0), 0.015)
		box.call(cloth, Vector3(0.42, 0.72, 0.05), at + Vector3(0, 0.86, back * 0.24), 0.015)
		for x: float in [-0.23, 0.23]:
			SupplyHelicopter._rod(tube, 0.014, at + Vector3(x, 0, back * 0.24), at + Vector3(x, 1.95, back * 0.26))
			SupplyHelicopter._rod(tube, 0.014, at + Vector3(x, 0, -back * 0.19), at + Vector3(x, 0.42, -back * 0.19))
		for x: float in [-0.1, 0.1]:
			box.call(strap, Vector3(0.035, 0.66, 0.012), at + Vector3(x, 0.86, back * 0.205))
	_cabin = SupplyHelicopter._mesh([[floor_, LootMesh.mat("heli_floor", Color(0.10, 0.10, 0.10), 0.3, 0.8)], [wall, LootMesh.mat("heli_wall", Color(0.23, 0.25, 0.20), 0.0, 0.9)],
		[cloth, LootMesh.mat("heli_cloth", Color(0.34, 0.12, 0.08), 0.0, 0.95)], [tube, LootMesh.mat("heli_steel", Color(0.30, 0.31, 0.31), 0.7, 0.4)], [strap, LootMesh.mat("heli_strap", Color(0.42, 0.40, 0.30), 0.0, 0.9)]])
