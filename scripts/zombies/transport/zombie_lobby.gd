extends Node3D
## El helipuerto: donde aparece el equipo antes de una partida del modo Zombis, solo o en una sala. Se recorre a pie, se sube
## al helicóptero y, cuando el anfitrión da la orden, despega y viaja a la granja.
##
## MANDA el anfitrión: reparte los asientos y lleva la cuenta atrás. Los demás piden subir o bajar. Cada uno mueve lo suyo.
## NADIE SE QUEDA FUERA: al dar la orden de despegar hay BOARD_WAIT segundos; quien no haya subido, va a su asiento solo.

const EXPLORE := "res://zombie_explore.tscn"
const MENU := "res://menu.tscn"
const BOARD_WAIT := 10.0            # segundos para subir desde la orden de despegar
const CLOSE_WAIT := 2.6             # con todos dentro: cierre de portones y motores
const CINEMATIC := 12.0
const SEND_EVERY := 1.0 / 15.0

enum { WAIT, CALL, CLOSE, FLY, GONE }

var level: LevelHelipuerto
var heli: TransportHeli
var player: Player
var hud: Hud
var abilities: AbilityRunner
var pills: PillBar
var panel: LobbyPanel
var interaction: RefugeInteraction
var net: NetSession                 # null jugando solo
var remotes := {}
var stage := WAIT
var left := 0.0
var _cam: Camera3D
var _black: ColorRect
var _send_t := 0.0
var _state_t := 0.0
var _seats := {}                    # uid -> asiento
var _leaving := false
var _last_seq := -1
var _seq := 0


func _ready() -> void:
	net = NetSession.instance if NetSession.online() else null
	print("[zombis] helipuerto, ", "en sala" if net else "solo")
	level = LevelHelipuerto.new()
	add_child(level)
	add_child(Fx.new())
	heli = TransportHeli.new()
	add_child(heli)
	heli.setup(level.pad)
	heli.power = 0.3
	heli.power_goal = 0.3
	heli.dusk = 0.6
	player = Player.new()
	player.spawn_point = start_point(net.slot(net.me) if net else 0)
	player.spawn_yaw = level.player_yaw
	add_child(player)
	player.respawn()
	player.invulnerable = true
	player.weapons.locked = true
	player.arms.visible = false
	var arena := Arena.new()
	arena.player = player
	add_child(arena)
	abilities = AbilityRunner.new()
	add_child(abilities)
	abilities.setup(player, arena)
	hud = Hud.new()
	hud.abilities = abilities
	add_child(hud)
	hud.setup(player)
	_trim_hud()
	var hands := HammerHands.new()
	player.camera.add_child(hands)
	hands.setup(player)
	interaction = RefugeInteraction.new()
	interaction.setup(player, hands)
	pills = PillBar.new()
	for c: TouchControl in [interaction, pills]:
		hud.router.add_touch_control(c)
		hud.router.controls.erase(c)
		hud.router.controls.push_front(c)
	panel = LobbyPanel.new()
	hud.root.add_child(panel)
	hud.root.move_child(panel, 0)
	panel.setup(self)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(_black)
	HeliDoor.pair(heli, func(who: Node3D) -> bool: return stage <= CALL and heli.free_seat() >= 0 and not heli.riders.has(who), _ask_board)
	interaction.relay = _relay
	if net:
		hud.pauses = false
		for m in net.others():
			_add_remote(m)
		net.message.connect(_on_message)
		net.changed.connect(_on_members)
		net.left.connect(_remove)
		net.ended.connect(_on_ended)
		net.promoted.connect(_on_promoted)
		net.recovered.connect(func() -> void: panel.say("CONEXIÓN RECUPERADA", ZombieMenu.GREEN))
		net.lost.connect(func() -> void: panel.say("SIN CONEXIÓN: intentando volver...", UiTheme.AMBER, 30.0))
	else:
		panel.visible = true
	_finish_loading()


func _finish_loading() -> void:
	var screen := LoadingScreen.instance
	if not is_instance_valid(screen):
		screen = LoadingScreen.new()
		add_child(screen)
	var warm := ShaderWarmup.new()
	add_child(warm)
	await warm.run(self, screen.progress)
	warm.queue_free()
	screen.finish()
	create_tween().tween_property(_black, "color:a", 0.0, 0.6)


## Aquí no se dispara: quedan moverse, mirar, saltar, esquivar y el menú.
func _trim_hud() -> void:
	hud.mana_counter.visible = false
	hud.combat.visible = false
	hud.crosshair.visible = false
	hud.ammo_label.hide()
	hud.others_label.hide()
	hud.show_ammo = false
	var keep: Array = [hud.move_stick, hud.look_zone, hud.jump_button, hud.dodge_left, hud.dodge_right, hud.sprint_button]
	for c in hud.router.controls.duplicate():
		if not c in keep:
			c.visible = false
			hud.router.controls.erase(c)
	hud.menu_requested.connect(back_to_menu)
	for b: Button in hud.pause_buttons:
		if b.name == "REINICIAR_NIVEL":
			b.visible = false


func start_point(slot: int) -> Vector3:
	return level.player_start + [Vector3.ZERO, Vector3(0.3, 0, 1.7), Vector3(-1.7, 0, 0.3), Vector3(-1.4, 0, 2.0)][clampi(slot, 0, 3)]


func authority() -> bool:
	return net == null or net.is_host


func uid_of(who: Node) -> String:
	return (who as RemotePlayer).uid if who is RemotePlayer else (net.me if net else "yo")


func player_of(uid: String) -> Player:
	return player if uid == (net.me if net else "yo") else remotes.get(uid)


# ------------------------------------------------------------------ subir, bajar y despegar

func _relay(who: Node, option: String) -> bool:
	if authority() or not who is HeliDoor:
		return false
	net.send("subir")
	return option == "board"


func _ask_board(who: Player) -> void:
	if authority():
		_board(uid_of(who))


func _board(uid: String) -> void:
	var seat := heli.free_seat()
	if _seats.has(uid) or seat < 0 or stage > CALL:
		return
	_seats[uid] = seat
	_apply_seats()
	_share()


func _unboard(uid: String) -> void:
	if _seats.has(uid) and stage <= CALL:
		_seats.erase(uid)
		_apply_seats()
		_share()


func _apply_seats(at_once := false) -> void:
	for uid: String in _seats:
		var p := player_of(uid)
		if p and not heli.riders.has(p):
			heli.board(p, _seats[uid], at_once)
	for p: Variant in heli.riders.keys():
		if is_instance_valid(p) and not _seats.has(uid_of(p)):
			heli.unboard(p)
	player.arms.visible = false
	player.weapons.locked = true


## Quién falta por subir (solo cuentan los que están conectados).
func missing() -> Array:
	var out := []
	for uid: String in _everyone():
		if not _seats.has(uid):
			out.append(uid)
	return out


func _everyone() -> Array:
	if net == null:
		return ["yo"]
	return net.members.filter(func(m: Dictionary) -> bool: return m["online"]).map(func(m: Dictionary) -> String: return m["uid"])


## La orden de despegar, del anfitrión.
func take_off() -> void:
	if not authority() or stage != WAIT:
		return
	stage = CLOSE if missing().is_empty() else CALL
	left = CLOSE_WAIT if stage == CLOSE else BOARD_WAIT
	if net:
		net.set_phase("match")      # desde aquí no entra nadie nuevo
	_enter()
	_share()


func cancel() -> void:
	if authority() and stage == CALL:
		stage = WAIT
		if net:
			net.set_phase("room")
		_enter()
		_share()


func _enter() -> void:
	match stage:
		WAIT:
			heli.power_goal = 0.3
			heli.doors_goal = 1.0
		CALL:
			heli.power_goal = 0.6
			Sfx.play("warn", 0.8, 0.0)
		CLOSE:
			heli.power_goal = 1.0
			heli.doors_goal = 0.0
		FLY:
			heli.doors_goal = 0.0
			heli.doors = 0.0
			heli.power = 1.0
			heli.leave()
			_start_cinematic()


func _step(delta: float) -> void:
	if stage in [CALL, CLOSE, FLY]:
		left -= delta
	if stage == CALL and (left <= 0.0 or missing().is_empty()):
		if not authority():
			return
		for uid: String in missing():
			_board(uid)
		stage = CLOSE
		left = CLOSE_WAIT
		_enter()
		_share()
	elif stage == CLOSE and left <= 0.0:
		if not authority():
			return
		stage = FLY
		left = CINEMATIC
		_enter()
		_share()
	elif stage == FLY:
		_shot()
		if left <= 0.0:
			_go()


## Jugando solo se puede saltar el viaje.
func skip() -> void:
	if net == null and stage == FLY:
		left = minf(left, 0.6)


func _go() -> void:
	stage = GONE
	if net:
		net.set_patience(45.0)
	var Explore: GDScript = load("res://scripts/zombies/zombie_explore.gd")
	Explore.set("with_zombies", false)
	Explore.set("playing", true)
	Explore.set("arriving", true)
	heli.empty()
	MainMenu.change_scene(get_tree(), EXPLORE)


# ------------------------------------------------------------------ cinemática

func _start_cinematic() -> void:
	hud.router.set_enabled(false)
	hud.close_menus()
	for c in hud.root.get_children():
		if c is CanvasItem and c != pills and c != hud.router:
			(c as CanvasItem).visible = false
	for c in hud.router.controls:
		c.visible = c == pills
	hud.router.controls.assign([pills])
	hud.router.set_enabled(net == null)
	_cam = Camera3D.new()
	_cam.fov = 58
	_cam.far = 400
	add_child(_cam)
	_cam.current = true
	for uid: String in remotes:
		(remotes[uid] as RemotePlayer).model.visible = true
	_apply_seats(true)
	_shot()


## Tres planos: junto a la pista, desde la torre y siguiéndolo mientras se aleja.
func _shot() -> void:
	var t := CINEMATIC - left
	var h := heli.global_position + Vector3(0, 2.0, 0)
	if t < 4.2:
		_cam.look_at_from_position(level.PAD + Vector3(-9.5 + t * 0.5, 1.3 + t * 0.12, 8.5), h, Vector3.UP)
		_cam.fov = 58
	elif t < 8.2:
		_cam.look_at_from_position(Vector3(24, 8.6, 16) + Vector3(-0.3, 0, -0.3) * (t - 4.2), h)
		_cam.fov = lerpf(50.0, 38.0, (t - 4.2) / 4.0)
	else:
		var back := heli.home.basis.z
		_cam.look_at_from_position(heli.global_position + back * 19.0 + Vector3(0, 5.5, 0) + heli.home.basis.x * 5.0, h - back * 8.0)
		_cam.fov = 60
	_black.color.a = maxf(1.0 - smoothstep(0.0, 0.5, t), smoothstep(1.4, 0.1, left))


# ------------------------------------------------------------------ red

func _share() -> void:
	panel.refresh()
	if net and net.is_host:
		net.send("helipuerto", [stage, left, _seats])


func _on_message(from: String, kind: String, a: Array) -> void:
	if net.is_host:
		match kind:
			"yo":
				if remotes.has(from) and a.size() == 1 and a[0] is PackedByteArray and a[0].size() == RemotePlayer.BYTES:
					var b := StreamPeerBuffer.new()
					b.data_array = a[0]
					RemotePlayer.read(b, remotes[from])
					(remotes[from] as Node).set_meta("raw", a[0])
			"subir":
				var p := player_of(from)
				if p and minf(p.global_position.distance_to(heli.door_point(-1)), p.global_position.distance_to(heli.door_point(1))) < 6.0:
					_board(from)
			"bajar": _unboard(from)
			"hola": _share()
		return
	match kind:
		"helipuerto":
			var was := stage
			_seats = a[2]
			stage = a[0]
			left = a[1]
			_apply_seats()
			if stage != was:
				_enter()
			panel.refresh()
		"todos":
			var b := StreamPeerBuffer.new()
			b.data_array = a[0]
			var seq := b.get_u16()
			if _last_seq >= 0 and ((seq - _last_seq) & 0xffff) > 0x8000:
				return
			_last_seq = seq
			for i in b.get_u8():
				var t := b.get_u32()
				var who: RemotePlayer = null
				for uid: String in remotes:
					if CoopMatch.tag(uid) == t:
						who = remotes[uid]
				RemotePlayer.read(b, who)


func _sync(delta: float) -> void:
	if net == null or net.state != NetSession.ROOM:
		return
	_send_t += delta
	if _send_t >= SEND_EVERY:
		_send_t = fmod(_send_t, SEND_EVERY)
		var b := StreamPeerBuffer.new()
		if net.is_host:
			_seq = (_seq + 1) & 0xffff
			var others := remotes.keys().filter(func(uid: String) -> bool: return (remotes[uid] as Node).has_meta("raw"))
			b.put_u16(_seq)
			b.put_u8(others.size() + 1)
			b.put_u32(CoopMatch.tag(net.me))
			RemotePlayer.write(player, b, {})
			for uid: String in others:
				b.put_u32(CoopMatch.tag(uid))
				b.put_data((remotes[uid] as Node).get_meta("raw"))
			net.send("todos", [b.data_array], false)
		else:
			RemotePlayer.write(player, b, {})
			net.send("yo", [b.data_array], false)
	_state_t += delta
	if _state_t >= 1.0:
		_state_t = 0.0
		if net.is_host:
			_share()


func _add_remote(m: Dictionary) -> void:
	var r := RemotePlayer.new()
	r.setup_remote(m)
	add_child(r)
	remotes[m["uid"]] = r
	r.global_position = start_point(net.slot(m["uid"]))
	r.move.push(r.global_position, level.player_yaw)


func _remove(uid: String) -> void:
	if not remotes.has(uid):
		return
	_seats.erase(uid)
	heli.riders.erase(remotes[uid])
	(remotes[uid] as Node).queue_free()
	remotes.erase(uid)
	_share()


func _on_members() -> void:
	for m in net.others():
		if not remotes.has(m["uid"]):
			_add_remote(m)
			panel.say("%s HA LLEGADO" % String(m["name"]).to_upper(), ZombieMenu.GREEN)
			if net.is_host:
				_share()
		(remotes[m["uid"]] as RemotePlayer).away = not m["online"]
	for uid: String in remotes.keys():
		if net.member(uid).is_empty():
			_remove(uid)
	panel.refresh()


func _on_promoted() -> void:
	panel.say("AHORA ERES EL ANFITRIÓN", UiTheme.AMBER)
	_on_members()


func _on_ended(why: String) -> void:
	ZombieMenu.notice = why
	back_to_menu()


func back_to_menu() -> void:
	if _leaving or stage == GONE:
		return
	_leaving = true
	Settings.save_settings()
	if net:
		net.leave()
	MainMenu.open_screen = "zombies"
	get_tree().paused = false
	MainMenu.change_scene(get_tree(), MENU)


# ------------------------------------------------------------------ cada paso

func _physics_process(delta: float) -> void:
	_step(delta)
	if stage == GONE:
		return
	_sync(delta)
	if player.global_position.y < level.kill_y:
		player.respawn()
	pills.set_pills(_pills())
	if OS.has_feature("mobile") or hud.move_stick.is_active() or not keyboard_debug:
		return
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
	if k != Vector2.ZERO or player.move_input != Vector2.ZERO:
		player.move_input = k.limit_length(1.0)


static var keyboard_debug := true


func _pills() -> Array:
	if stage == FLY:
		return [{"text": "SALTAR", "action": skip}] if net == null and left > 1.0 else []
	if stage > CALL or not heli.is_seated(player):
		return []
	var out := [{"text": "BAJAR", "action": func() -> void:
		if authority():
			_unboard(uid_of(player))
		else:
			net.send("bajar")}]
	if authority() and stage == WAIT:
		var n := missing().size()
		out.append({"text": "DESPEGAR", "sub": "" if n == 0 else ("FALTA 1 POR SUBIR" if n == 1 else "FALTAN %d POR SUBIR" % n), "action": take_off, "main": true})
	elif authority():
		out.append({"text": "ESPERAR", "sub": "CANCELAR LA SALIDA", "action": cancel})
	return out


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE when not heli.riders.has(player): player.request_jump()
			KEY_F:
				if pills.pills.is_empty():
					interaction.key(0)
				else:
					pills.press(pills.pills.size() - 1)
