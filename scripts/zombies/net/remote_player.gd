class_name RemotePlayer
extends Player
## Un compañero que juega en otro móvil. Para los zombis, los civiles, las puertas y el equipo es un jugador más (grupo
## "player", take_damage, health...), pero ni se mueve ni decide nada: hace lo que cuenta su dueño, con el cuerpo entero.
##
## VIDA: la lleva su dueño, que es quien tiene su armadura y sus mejoras. Cuando algo le pega en el móvil del anfitrión, se
## le manda el golpe (hurt_remote) y él contesta con la vida que le queda.

signal hurt_remote(amount: float, from: Vector3)

const HOLD := Vector3(0.15, 0.27, -0.36)       # la empuñadura, desde el pecho
const UPPER := 0.262
const FORE := 0.335

var uid := ""
var title := "Jugador"
var grounded := true
var remote_weapons: RemoteWeapons
var model: ProtagonistModel
var move := NetMotion.new()
var net_velocity := Vector3.ZERO
var wall_side := 0.0
var hammering := false
var healing := false
var item := 0                      # objeto médico en la mano: 1 botiquín, 2 pastillas, 3 adrenalina (0 = el arma)
var reviving := false
var gesturing := false             # recoge, suelta o empuja
var lying := false                 # abatido o muerto
var riding := false                # sentado en el helicóptero
var away := false                  # sin conexión
var _held_at: Node3D               # el arma en la mano
var _left_at: Node3D
var _hammer: Node3D
var _injector: MeshInstance3D
var _torch: SpotLight3D
var _shots := -1
var _jumps := -1
var _t := 0.0
var _beat := 0.0
var _fall := 0.0
var _seat := 0.0
var _swap := 0.0
var _pitch_shown := 0.0


## Se llama antes de añadirlo a la escena.
func setup_remote(m: Dictionary) -> void:
	uid = m["uid"]
	title = m["name"]
	name = "remoto_" + uid
	health_max = float(m["profile"].get("health_max", HEALTH_MAX))
	health = health_max
	set_meta("profile", m["profile"])


func _ready() -> void:
	var profile: Dictionary = get_meta("profile")
	add_to_group("player")
	add_to_group("remote_players")
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.4
	_capsule.height = STAND_HEIGHT
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	_shape.position.y = STAND_HEIGHT * 0.5
	add_child(_shape)
	collision_layer = WeaponController.LAYER_PLAYER
	collision_mask = 0
	camera = Camera3D.new()             # sus ojos: por aquí apuntan sus armas. Nunca es la cámara de este móvil
	camera.position.y = EYE_STAND
	add_child(camera)
	camera.current = false
	arms = FirstPersonArms.new()        # sin brazos en primera persona: existen para quien pregunte por ellos
	arms.set_process(false)
	camera.add_child(arms)
	arms.visible = false
	body = FirstPersonBody.new()
	body.set_process(false)
	add_child(body)
	model = ProtagonistModel.new()
	model.skin = ProtagonistMesh.look_of(str(profile.get("skin", "")))
	add_child(model)
	model.set_process(false)
	_held_at = Node3D.new()
	add_child(_held_at)
	_left_at = Node3D.new()
	add_child(_left_at)
	remote_weapons = RemoteWeapons.new()
	weapons = remote_weapons
	add_child(remote_weapons)
	remote_weapons.setup_remote(camera, self, profile)
	remote_weapons.weapon_changed.connect(func(_i: int) -> void: _show_weapon())
	_torch = SpotLight3D.new()
	_torch.light_color = NightConfig.TORCH["color"]
	_torch.spot_range = float(NightConfig.TORCH["reach"]) * 0.7
	_torch.spot_angle = NightConfig.TORCH["angle"]
	_torch.light_energy = float(NightConfig.TORCH["energy"]) * 0.7
	_torch.shadow_enabled = false
	_torch.distance_fade_enabled = true
	_torch.distance_fade_begin = 28.0
	_torch.distance_fade_length = 8.0
	_torch.position = Vector3(0, 0.1, -0.35)
	_torch.visible = false
	camera.add_child(_torch)
	_show_weapon()


func _show_weapon() -> void:
	for at: Node3D in [_held_at, _left_at]:
		for c in at.get_children():
			c.queue_free()
	var w := weapons.weapon()
	var vm := Node3D.new()
	_held_at.add_child(vm)
	var lvm := Node3D.new()
	_left_at.add_child(lvm)
	vm.set_meta("left", lvm)
	w.vm = vm
	w.build_view_model(vm)
	_swap = 0.3


func far() -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position.distance_to(global_position) if cam else 0.0


# ------------------------------------------------------------------ lo que hace un jugador normal y aquí no

func _apply_upgrades() -> void:
	pass


func add_look(_y: float, _p: float) -> void:
	pass


func add_recoil(_y: float, _p: float) -> void:
	pass


func lunge(_dir: Vector3, _speed: float, _time := 0.18) -> void:
	pass


func add_shake(_amount: float) -> void:
	pass


func add_bonus_health(_amount: float) -> float:
	return 0.0


func respawn() -> void:
	pass


func can_be_targeted() -> bool:
	return not away and not riding


func take_damage(amount: float, from_position: Vector3) -> void:
	if health <= 0.0 or away or lying or not NetSession.authority():
		return
	hurt_remote.emit(amount, from_position)


# ------------------------------------------------------------------ lo que cuenta su dueño

## Estado de un jugador, en pocos bytes. Lo escribe su dueño y lo reenvía el anfitrión tal cual.
static func write(p: Player, b: StreamPeerBuffer, extra: Dictionary) -> void:
	var w := p.weapons.weapon()
	var flags := 0
	var on := [p.is_on_floor(), p.is_sliding, p.is_wall_running, p.weapons.trigger_held, w.reload_left > 0.0, extra.get("hammer", false),
		extra.get("heal", false), extra.get("torch", false), p.wall_normal.dot(p.global_basis.x) > 0.0, extra.get("ride", false), p.is_crouching, extra.get("revive", false),
		int(extra.get("item", 0)) & 1 != 0, int(extra.get("item", 0)) & 2 != 0, extra.get("gesture", false)]
	for i in on.size():
		flags |= int(on[i]) << i
	b.put_u16(flags)
	put_pos(b, p.global_position)
	b.put_u16(int(fposmod(p.yaw, TAU) / TAU * 65535.0))
	b.put_8(clampi(roundi(p.pitch / PITCH_LIMIT * 127.0), -127, 127))
	b.put_16(clampi(roundi(p.velocity.x * 100.0), -32767, 32767))
	b.put_16(clampi(roundi(p.velocity.y * 100.0), -32767, 32767))
	b.put_16(clampi(roundi(p.velocity.z * 100.0), -32767, 32767))
	b.put_8(clampi(roundi(p.dodge_lean * 100.0), -127, 127))
	b.put_u8(p.weapons.current)
	b.put_u8(p.weapons.shots_fired & 255)
	b.put_u8((p.jump_count + p.double_jump_count) & 127 | (128 if p.jumps_used >= 2 else 0))
	b.put_u8(clampi(int(maxf(w.reload_progress(), 0.0) * 255.0), 0, 255))
	b.put_u8(int(w.get("mode")) if not w is Rifle and "mode" in w and w.get("mode") is int else 0)
	b.put_u16(clampi(ceili(p.health * 10.0), 0, 65535))
	b.put_u16(clampi(ceili(p.health_max * 10.0), 0, 65535))
	b.put_u8(clampi(roundi(p.bonus_health), 0, 255))


static func put_pos(b: StreamPeerBuffer, p: Vector3) -> void:
	for v: float in [p.x, p.y, p.z]:
		b.put_16(clampi(roundi(v * 100.0), -32767, 32767))


static func get_pos(b: StreamPeerBuffer) -> Vector3:
	var x := b.get_16()
	var y := b.get_16()
	return Vector3(x, y, b.get_16()) * 0.01


const BYTES := 28


## Lee un estado escrito con write(). Con `who` null solo lo salta.
static func read(b: StreamPeerBuffer, who: RemotePlayer) -> void:
	if who == null:
		b.seek(b.get_position() + BYTES)
		return
	var f := b.get_u16()
	var at := get_pos(b)
	var y := b.get_u16() / 65535.0 * TAU
	who.pitch = b.get_8() / 127.0 * PITCH_LIMIT
	who.net_velocity = Vector3(b.get_16(), 0, 0) * 0.01
	who.net_velocity.y = b.get_16() * 0.01
	who.net_velocity.z = b.get_16() * 0.01
	who.velocity = who.net_velocity
	who.dodge_lean = b.get_8() / 100.0
	who.grounded = f & 1 != 0
	who.is_sliding = f & 2 != 0
	who.is_wall_running = f & 4 != 0
	who.hammering = f & 32 != 0
	who.healing = f & 64 != 0
	who.is_crouching = f & 1024 != 0
	who.reviving = f & 2048 != 0
	who.item = f >> 12 & 3
	who.gesturing = f & 16384 != 0
	who._torch.visible = f & 128 != 0 and not who.lying
	who.wall_side = -1.0 if f & 256 != 0 else 1.0
	if not who.riding:
		who.move.push(at, y)
	var rw := who.remote_weapons
	var weapon_index := b.get_u8()
	if weapon_index != rw.current:
		rw.take_out(weapon_index)
	var shots := b.get_u8()
	var jumps := b.get_u8()
	var reload := b.get_u8() / 255.0
	rw.set_mode_index(b.get_u8())
	rw.hold(f & 8 != 0 and not who.lying)
	var w := rw.weapon()
	w.reload_left = w.reload_time * (1.0 - reload) if f & 16 != 0 else 0.0
	if who._shots >= 0:
		for i in mini((shots - who._shots) & 255, 3):
			rw.shoot()
	who._shots = shots
	if who._jumps >= 0 and jumps & 127 != who._jumps & 127 and jumps & 128 != 0 and not who.lying:
		who.model.set_pose("double_jump")
	who._jumps = jumps
	who._set_health(b.get_u16() * 0.1, b.get_u16() * 0.1)
	who.bonus_health = b.get_u8()


## La vida que dice su dueño. El anfitrión la revisa antes (CoopMatch.trusted_health).
var trust := Callable()


func _set_health(h: float, top: float) -> void:
	if trust.is_valid():
		h = trust.call(self, h)
	else:
		health_max = maxf(top, 1.0)
	if lying:
		return
	if h < health - 0.5 and Gore.instance and h > 0.0:
		Gore.instance.player_hit(self, health - h, global_position + global_basis.z * -1.0)
	health = h


# ------------------------------------------------------------------ cada fotograma

func _physics_process(delta: float) -> void:
	if not riding:
		move.step(delta)
		global_position = move.pos
		yaw = move.yaw
		rotation.y = yaw
	camera.rotation.x = pitch
	camera.position.y = EYE_SLIDE if is_sliding else EYE_CROUCH if is_crouching and not lying else (0.42 if lying else EYE_STAND)
	_update_oil(delta)


func _process(delta: float) -> void:
	_t += delta
	_swap = maxf(_swap - delta, 0.0)
	_pitch_shown = lerpf(_pitch_shown, pitch, 1.0 - exp(-18.0 * delta))
	var d := far()
	model.visible = d < 90.0 and not away
	_held_at.visible = model.visible and not lying and not hammering and not healing and item == 0 and not riding and d < 60.0
	_left_at.visible = _held_at.visible
	if not model.visible:
		return
	_fall = move_toward(_fall, 1.0 if lying else 0.0, delta * 2.8)
	_seat = move_toward(_seat, 1.0 if riding else 0.0, delta * 3.0)
	_pose_body()
	model.advance(delta)
	model.rotation.x = 1.42 * smoothstep(0.0, 1.0, _fall)
	model.position = Vector3(0, 0.16 * _fall - 0.0 - 0.42 * _seat, 0.9 * _fall)
	if lying:
		return
	if riding:
		_sit()
		return
	_hold_things(delta)


func _pose_body() -> void:
	var local := global_basis.inverse() * net_velocity
	var flat := Vector2(local.x, -local.z)
	var speed := flat.length()
	var pose := "idle"
	var turn := 0.0
	model.stride_scale = 1.0
	if lying or riding:
		pose = "idle"
	elif model.pose == "double_jump" and model.pose_time < ProtagonistModel.FLIP_TIME and not grounded:
		pose = "double_jump"
	elif is_sliding:
		pose = "slide"
		turn = clampf(-atan2(flat.x, flat.y), -1.0, 1.0)
	elif is_wall_running:
		pose = "wallrun"
		model.wall_side = wall_side
		model.stride_speed = clampf(speed / 5.5, 1.8, 3.2)
	elif absf(dodge_lean) > 0.3:
		pose = "dodge"
		model.dodge_side = signf(dodge_lean)
	elif not grounded:
		pose = "jump" if net_velocity.y > 1.0 else "fall"
	elif is_crouching:
		pose = "crouch"
	elif speed > 0.6:
		pose = "run"
		var back := flat.y < -0.1
		turn = clampf(-atan2(flat.x, absf(flat.y)), -0.9, 0.9) * (-1.0 if back else 1.0)
		model.stride_scale = clampf(speed / float(Settings.get_value("move_speed")), 0.4, 1.0)
		model.stride_speed = clampf(speed / 5.5, 1.0, 3.2) * (-1.0 if back else 1.0)
	if pose != model.pose:
		model.set_pose(pose)
	model.rotation.y = lerp_angle(model.rotation.y, turn, 0.2)
	model.heat = 0.6 if is_sliding or is_wall_running else 0.1


## Pone el arma delante del pecho, apuntando a donde mira, y lleva las manos a ella.
func _hold_things(delta: float) -> void:
	var chest: Vector3 = (model.joints["torso"] as Node3D).global_position
	var side := global_basis.orthonormalized()
	(model.joints["head"] as Node3D).global_basis = side * Basis(Vector3.RIGHT, clampf(_pitch_shown, -0.9, 0.9))
	if hammering:
		_work(delta, chest, side)
		return
	if _hammer:
		_hammer.visible = false
	if healing or item > 0:
		_heal(chest, side)
		if reviving:
			_reach("l", chest + side * Vector3(-0.05, -0.25, -0.5), side)
		return
	if _injector:
		_injector.visible = false
	var w := weapons.weapon()
	w.view_model_tick(delta, remote_weapons.held)
	var tilt := clampf(_pitch_shown, -1.2, 1.2) - 0.9 * smoothstep(0.0, 0.3, _swap)
	var aim := side * Basis(Vector3.RIGHT, tilt)
	var shoulder := chest + side * Vector3(0.0, 0.36, 0.0)
	var grip := shoulder + aim * (HOLD - Vector3(0.0, 0.36, 0.0) + (Vector3(0.05, 0.02, 0) if w.is_melee() else Vector3.ZERO))
	_held_at.global_transform = Transform3D(aim, grip)
	_reach("r", grip + aim * Vector3(0, -0.02, 0.02), side)
	var other: Vector3
	if w.dual or w.is_melee():
		other = shoulder + aim * Vector3(-0.2, -0.12, -0.34)
	elif w.holds_left:
		other = _held_at.global_transform * w.left_grip.origin
	else:
		other = grip + aim * Vector3(-0.03, 0.03, -0.24 if w.two_handed else -0.02)
	_left_at.global_transform = Transform3D(aim, other)
	if reviving:            # la mano tendida hacia el que está en el suelo
		other = chest + side * Vector3(-0.05, -0.25, -0.5)
	elif gesturing:
		other = chest + side * Vector3(-0.08, 0.2, -0.58)
	_reach("l", other, side)


## Lleva una mano a un punto doblando el codo hacia abajo y hacia fuera.
func _reach(s: String, to: Vector3, side: Basis) -> void:
	var upper: Node3D = model.joints["arm_" + s]
	var fore: Node3D = model.joints["fore_" + s]
	var from := upper.global_position
	var d := to - from
	var l := clampf(d.length(), 0.12, UPPER + FORE - 0.006)
	d = d.normalized()
	var out := side * Vector3(0.45 if s == "r" else -0.45, -1.0, 0.15)
	var axis := d.cross(out).normalized()
	if axis.length() < 0.5:
		axis = side.x
	var a := acos(clampf((UPPER * UPPER + l * l - FORE * FORE) / (2.0 * UPPER * l), -1.0, 1.0))
	var elbow_dir := d.rotated(axis, a)
	var elbow := from + elbow_dir * UPPER
	upper.global_basis = _along(elbow_dir, side)
	fore.global_basis = _along((from + d * l - elbow).normalized(), side)
	(model.joints["hand_" + s] as Node3D).rotation = Vector3(0.12, 0, 0)


## Un hueso que cuelga (−Y) puesto en esa dirección, con su derecha hacia la derecha del cuerpo.
static func _along(dir: Vector3, side: Basis) -> Basis:
	var y := -dir
	var x := (side.x - y * side.x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


# ------------------------------------------------------------------ martillo, botiquín y asiento

func _work(delta: float, chest: Vector3, side: Basis) -> void:
	if _hammer == null:
		_hammer = Node3D.new()
		add_child(_hammer)
		for p: Array in [[Kit.cyl(0.016, 0.014, 0.32, 8), Vector3(0, 0.1, 0), LootMesh.mat("mango", Color(0.42, 0.27, 0.14), 0.0, 0.8), Vector3.ZERO],
				[Kit.cyl(0.028, 0.028, 0.13, 10), Vector3(0, 0.27, -0.02), LootMesh.mat("steel", Color(0.62, 0.64, 0.66), 0.8, 0.3), Vector3(PI * 0.5, 0, 0)]]:
			var mi := MeshInstance3D.new()
			mi.mesh = p[0]
			mi.position = p[1]
			mi.rotation = p[3]
			mi.material_override = p[2]
			_hammer.add_child(mi)
	_hammer.visible = true
	var beat := (RefugeConfig.PLACE_TIME - HammerHands.LIFT) / HammerHands.BLOWS
	_beat += delta
	if _beat > beat:
		_beat -= beat
		var was := Sfx.offset_db
		Sfx.offset_db = -far() * 0.55
		Sfx.play("martillo%d" % (1 + randi() % 3), randf_range(0.94, 1.06), -3.0)
		Sfx.offset_db = was
	var u := _beat / beat
	var up := smoothstep(0.1, 0.75, u) * (1.0 - smoothstep(0.86, 1.0, u))
	var hand := chest + side * Vector3(0.16, 0.34 + 0.2 * up, -0.42 + 0.14 * up)
	_reach("r", hand, side)
	_hammer.global_transform = Transform3D(side * Basis(Vector3.RIGHT, -0.9 + 1.2 * up), hand)
	_reach("l", chest + side * Vector3(-0.12, 0.3, -0.45), side)


## Un objeto médico en la mano, quieto o usándose.
func _heal(chest: Vector3, side: Basis) -> void:
	if _injector == null:
		_injector = MeshInstance3D.new()
		add_child(_injector)
	var id: String = FieldKit.MEDICAL.keys()[clampi(item - 1, 0, 2)]
	_injector.mesh = MedkitHands._injector_mesh(true) if id == "adrenaline" else LootMesh.mesh(id)
	_injector.visible = true
	var size_ := Vector3.ONE * float(MedkitHands.SCALES[id])
	if not healing:
		var at := chest + side * Vector3(0.17, 0.12, -0.36)
		_reach("r", at, side)
		_reach("l", chest + side * Vector3(-0.2, 0.0, -0.3), side)
		_injector.global_transform = Transform3D(side.scaled(size_), at - Vector3(0, 0.1 if id == "medkit" else 0.0, 0))
		return
	if id == "pills":
		var up := chest + side * Vector3(0.06, 0.44 + 0.02 * sin(_t * 14.0), -0.24)
		_reach("r", up, side)
		_injector.global_transform = Transform3D((side * Basis(Vector3.RIGHT, 1.2)).scaled(size_), up)
		return
	var arm := chest + side * Vector3(0.05, 0.22, -0.33)
	_reach("l", arm, side)
	var turn := _t * 9.0
	var hand := arm + side * (Vector3(0.03, 0.09 + 0.03 * sin(turn), -0.02) if id == "adrenaline" else Vector3(0.05 * cos(turn), 0.06 * sin(turn), -0.03))
	_reach("r", hand, side)
	_injector.global_transform = Transform3D((side * Basis(Vector3.BACK, -PI * 0.5)).scaled(size_), hand)


func _sit() -> void:
	for s: String in ["l", "r"]:
		(model.joints["leg_" + s] as Node3D).rotation = Vector3(1.45, 0, 0.12 if s == "r" else -0.12)
		(model.joints["shin_" + s] as Node3D).rotation = Vector3(-1.45, 0, 0)
		(model.joints["foot_" + s] as Node3D).rotation = Vector3.ZERO
		(model.joints["arm_" + s] as Node3D).rotation = Vector3(0.5, 0, 0.1 if s == "r" else -0.1)
		(model.joints["fore_" + s] as Node3D).rotation = Vector3(0.75, 0, 0)


## Abatido o muerto: en el suelo. Vuelve a levantarse con false.
func lie(on: bool) -> void:
	lying = on
	if on:
		health = 0.0
		is_sliding = false
		remote_weapons.hold(false)
		_torch.visible = false
