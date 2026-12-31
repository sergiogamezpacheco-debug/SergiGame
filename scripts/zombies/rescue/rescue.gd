class_name Rescue
extends Node3D
## El rescate: tras la última oleada llega un helicóptero al prado, y hay que llevar allí a los civiles entre zombis.
##
##   RADIO     avisan y se marca la zona           BOARD   en el suelo: suben civiles y jugadores
##   APPROACH  se oye, sobrevuela la granja, baja  CLOSE   todos dentro: portones · FLY  despegue y final
##
## GANA el equipo si están dentro todos los civiles y todos los jugadores en pie, al menos uno. Un abatido hay que
## levantarlo (o esperar a que muera); un muerto lo ve como espectador y no cuenta como superviviente. No hay tiempo
## límite: aprietan los zombis, que cada vez llegan más seguidos.
##
## MANDA el anfitrión. Todo cabe en state(), así que vale para quien vuelve de un corte y para quien hereda la partida.

signal stage_changed(stage: int)
signal completed

enum { OFF, RADIO, APPROACH, BOARD, CLOSE, FLY, DONE }

var x: Node                          # la escena (zombie_explore)
var heli: TransportHeli
var hud: RescueHud
var pills: PillBar
var stage := OFF
var time := 0.0                      # segundos en esta fase
var elapsed := 0.0                   # desde que empezó el rescate
var seats := {}                      # "c0" o el uid de un jugador -> asiento
var _flow := 0.0
var _think := 0.0
var _share_t := 0.0
var _cam: Camera3D
var _black: ColorRect
var _hidden: Array = []
var _controls: Array = []
var _flare: Node3D
var _god := false


func setup(scene: Node) -> void:
	x = scene
	name = "rescate"
	hud = RescueHud.new()
	x.hud.root.add_child(hud)
	x.hud.root.move_child(hud, 0)
	hud.setup(self)
	pills = PillBar.new()
	x.hud.router.add_touch_control(pills)
	x.hud.router.controls.erase(pills)
	x.hud.router.controls.push_front(pills)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	x.hud.add_child(_black)
	x.hud.move_child(_black, x.refuge.defeat_screen.get_index())
	x.refuge.interaction.busy.append(func() -> bool: return riding(x.player))


static func possible(level: Node) -> bool:
	return ZombieRules.RESCUE_AFTER_WAVES and "landing" in level


func zone() -> Vector3:
	return x.level.landing["pos"]


func home() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, RescueConfig.YAW), zone())


func authority() -> bool:
	return x.coop == null or x.coop.net.is_host


func active() -> bool:
	return stage != OFF


func riding(who: Node) -> bool:
	return heli != null and heli.riders.has(who)


## El anfitrión, al caer el último zombi de la última oleada.
func start() -> void:
	if stage != OFF or not authority():
		return
	elapsed = 0.0
	_flow = 0.0
	x.supplies._pending.clear()            # ya no vienen más cajas: ese ruido es el del rescate
	_go(RADIO)
	for i in RescueConfig.FLOW_START:
		_send_zombie()


func reset() -> void:
	_end_cinematic()
	if heli:
		heli.empty()
		heli.queue_free()
		heli = null
	if _flare:
		_flare.queue_free()
		_flare = null
	for c: Civilian in x.refuge.civilians:
		c.errand = Vector3.INF
	seats = {}
	stage = OFF
	time = 0.0
	pills.set_pills([])


# ------------------------------------------------------------------ fases

func _go(to: int) -> void:
	stage = to
	time = 0.0
	_enter()
	share()


func _enter() -> void:
	var h: MatchHud = x.match_hud
	if stage >= RADIO and stage <= CLOSE and _flare == null:
		_light_flare()
	if stage >= APPROACH and stage < DONE and heli == null:
		_make_heli()
	match stage:
		RADIO:
			h.say("RESCATE EN CAMINO", "Lleva a los civiles al prado: humo verde", ZombieMenu.GREEN, 5.0, 0.06)
			Sfx.play("warn", 0.8, 0.0)
		APPROACH:
			heli.land(RescueConfig.FROM, RescueConfig.OVER, RescueConfig.FLIGHT)
			heli.time = time
			h.say("SE OYE EL HELICÓPTERO", "Prepara la salida", ZombieMenu.GREEN, 3.6, 0.055)
		BOARD:
			_grounded()
			h.say("¡AL HELICÓPTERO!", "Que no se quede ningún civil atrás", ZombieMenu.GREEN, 4.0, 0.065)
			if authority():
				for c: Civilian in x.refuge.civilians:
					if c.alive and c.order == "stay":
						c.give_order("follow", _nearest_player(c.global_position))
		CLOSE:
			_grounded()
			heli.doors_goal = 0.0
			h.say("TODOS DENTRO", "", ZombieMenu.GREEN, 2.4, 0.06)
		FLY:
			_grounded()
			heli.doors = 0.0
			heli.doors_goal = 0.0
			_seat_all(true)
			heli.leave()
			heli.time = time
			_start_cinematic()
	stage_changed.emit(stage)


## Posado, aunque este móvil no haya visto la llegada (o la viera con un poco de retraso).
func _grounded() -> void:
	if heli.mode == TransportHeli.LANDING:
		heli.time = heli.land_time
	heli.power = 1.0
	heli.power_goal = 1.0


func _make_heli() -> void:
	heli = TransportHeli.new()
	add_child(heli)
	heli.setup(home())
	heli.power = 1.0
	heli.power_goal = 1.0
	heli._sound.max_distance = 700.0
	heli._sound.unit_size = 42.0
	HeliDoor.pair(heli, func(who: Node3D) -> bool: return stage == BOARD and _standing(who), _ask_board)
	heli.boarded.connect(func(_w: Node3D) -> void: Sfx.play("rifle_mag_in", 0.7, -4.0))


func _physics_process(delta: float) -> void:
	if stage == OFF or stage == DONE:
		return
	if x.refuge.game == null or x.refuge.game.state == "finished":
		pills.set_pills([])
		return
	time += delta
	elapsed += delta
	if heli:
		heli.dusk = x.night.dusk
		_wind(delta)
	match stage:
		RADIO:
			if authority() and time >= RescueConfig.RADIO:
				_go(APPROACH)
		APPROACH:
			if authority() and heli.on_ground():
				_go(BOARD)
		BOARD:
			if authority():
				_lead_civilians(delta)
				if missing().is_empty() and _all_in():
					_go(CLOSE)
		CLOSE:
			if authority() and time >= RescueConfig.CLOSE_TIME:
				_go(FLY)
		FLY:
			_shot()
			if time >= RescueConfig.CINEMATIC and authority():
				_done()
	pills.set_pills(_pills())
	if not authority():
		return
	if stage <= BOARD:
		_pressure(delta)
	_share_t += delta
	if _share_t >= 1.0:
		share()


func _done() -> void:
	stage = DONE
	x.stats.rescued = seats.keys().filter(func(k: String) -> bool: return _civilian(k) != null).size()
	x.stats.survivors = seats.size() - x.stats.rescued
	completed.emit()


## Al posarse aparta a quien esté debajo: nadie queda dentro del casco.
func _wind(delta: float) -> void:
	if heli.mode != TransportHeli.LANDING or heli.height() > 5.0:
		return
	var who: Array = [x.player]
	if authority():
		who.append_array(get_tree().get_nodes_in_group("zombies"))
	for n: Node3D in who:
		var l := heli.home.affine_inverse() * n.global_position
		if absf(l.x) < 2.3 and l.z > -5.4 and l.z < 9.6 and l.y < 4.0:
			n.global_position += heli.home.basis.x * (1.0 if l.x >= 0.0 else -1.0) * RescueConfig.WIND * delta


# ------------------------------------------------------------------ zombis

func _pressure(delta: float) -> void:
	var k := clampf(elapsed / RescueConfig.FLOW_RAMP, 0.0, 1.0)
	x.director.max_alive = roundi(lerpf(RescueConfig.ALIVE_START, RescueConfig.ALIVE_MAX, k))
	_flow += delta
	if _flow >= lerpf(RescueConfig.FLOW_EVERY, RescueConfig.FLOW_FASTEST, k):
		_flow = 0.0
		if x.director.alive() + x.director.queue.size() < x.director.max_alive:
			_send_zombie()


func _send_zombie() -> void:
	x.director.points.clear()             # desde cualquier lado
	var all := 0
	for t: String in RescueConfig.MIX:
		all += int(RescueConfig.MIX[t])
	var r := randi() % all
	for t: String in RescueConfig.MIX:
		r -= int(RescueConfig.MIX[t])
		if r < 0:
			x.director.request(t)
			return


# ------------------------------------------------------------------ civiles

func _nearest_player(at: Vector3) -> Player:
	var best: Player = null
	for m: PlayerDown in x.squad.standing():
		if not riding(m.player) and (best == null or m.player.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = m.player
	return best


## Cerca del helicóptero van solos; si quien los guiaba ya no puede, siguen a otro. A quien se le dice que se quede, se queda.
func _lead_civilians(delta: float) -> void:
	_think -= delta
	if _think > 0.0:
		return
	_think = 0.2
	for c: Civilian in x.refuge.civilians:
		if not c.alive or riding(c):
			continue
		var door := heli.door_point(heli.near_side(c.global_position))
		var d := c.global_position.distance_to(door)
		var lead := c.leader as Player if is_instance_valid(c.leader) else null
		var lost := lead == null or riding(lead) or not _standing(lead)
		if c.order == "stay":
			c.errand = Vector3.INF
			continue
		if d < RescueConfig.CALL_RANGE:
			c.errand = door
			if d < RescueConfig.BOARD_RANGE:
				_board("c%d" % c.index)
			continue
		if lost:
			var other := _nearest_player(c.global_position)
			if other:
				c.give_order("follow", other)
				lost = false
		c.errand = door if lost else Vector3.INF


# ------------------------------------------------------------------ asientos

func id_of(who: Node) -> String:
	if who is Civilian:
		return "c%d" % (who as Civilian).index
	if x.coop:
		return x.coop.uid_of(who)
	return "yo" if who == x.player else "otro"


func _civilian(id: String) -> Civilian:
	if id.length() > 2 or not id.begins_with("c"):
		return null
	var i := id.substr(1).to_int()
	return x.refuge.civilians[i] if i < x.refuge.civilians.size() else null


func _who(id: String) -> Node3D:
	var c := _civilian(id)
	return c if c else (x.coop.player_of(id) if x.coop else x.player)


func _standing(who: Node) -> bool:
	return x.squad.members.any(func(m: PlayerDown) -> bool: return m.player == who and m.standing())


func _ask_board(who: Player) -> void:
	if authority():
		_board(id_of(who))


func _board(id: String) -> void:
	var seat := heli.free_seat()
	if stage != BOARD or seats.has(id) or seat < 0:
		return
	seats[id] = seat
	_seat_all()
	share()


## Bajar otra vez, a por quien falte. Lo pide el jugador; en grupo, a través del anfitrión.
func unboard(id: String) -> void:
	if stage == BOARD and seats.has(id):
		seats.erase(id)
		_seat_all()
		share()


func _seat_all(at_once := false) -> void:
	for id: String in seats:
		var n := _who(id)
		if n and not heli.riders.has(n):
			if n == x.player:
				x.refuge.hands.stop()
				x.gear.hands_off()
				_god = x.player.invulnerable
				x.player.invulnerable = true
			heli.board(n, seats[id], at_once)
	for n: Variant in heli.riders.keys():
		if is_instance_valid(n) and not seats.has(id_of(n)):
			heli.unboard(n)
			if n == x.player:
				x.player.invulnerable = _god


## Un jugador deja la partida: su asiento queda libre.
func forget(uid: String) -> void:
	if seats.erase(uid) and authority():
		share()


## Quién falta por subir: civiles vivos, y jugadores conectados que no estén muertos (un abatido cuenta: hay que levantarlo).
func missing() -> Array[String]:
	var out: Array[String] = []
	for c: Civilian in x.refuge.civilians:
		if c.alive and not seats.has("c%d" % c.index):
			out.append("c%d" % c.index)
	for m: PlayerDown in x.squad.members:
		if not m.dead and not m.away and not seats.has(id_of(m.player)):
			out.append(id_of(m.player))
	return out


## Sentados de verdad, y con algún jugador entre ellos.
func _all_in() -> bool:
	var any := false
	for id: String in seats:
		var n := _who(id)
		if n == null or not heli.is_seated(n):
			return false
		any = any or n is Player
	return any


## [dentro, total] de civiles y de jugadores.
func count() -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	for c: Civilian in x.refuge.civilians:
		out[0] += int(seats.has("c%d" % c.index))
		out[1] += 1
	for m: PlayerDown in x.squad.members:
		if not m.dead and not m.away:
			out[2] += int(seats.has(id_of(m.player)))
			out[3] += 1
	return out


func _pills() -> Array:
	if stage == FLY:
		return [{"text": "SALTAR", "action": func() -> void: time = maxf(time, RescueConfig.CINEMATIC - 0.7)}] if x.coop == null and time < RescueConfig.CINEMATIC - 1.0 else []
	if stage != BOARD or not heli.is_seated(x.player):
		return []
	return [{"text": "BAJAR", "sub": "FALTAN %d" % missing().size() if missing().size() > 1 else "FALTA 1", "action": func() -> void:
		if authority():
			unboard(id_of(x.player))
		else:
			x.coop.net.send("bajar")}]


# ------------------------------------------------------------------ en grupo

func state() -> Array:
	return [stage, time, elapsed, seats]


func share() -> void:
	_share_t = 0.0
	if x.coop and authority():
		x.coop.tell("rescate", [stage, time, elapsed, seats.duplicate()])


func apply_state(s: Array) -> void:
	if authority() and x.coop:
		return
	var was := stage
	if int(s[0]) == OFF:
		if was != OFF:
			reset()
		return
	if was == DONE:
		return
	stage = s[0]
	if stage != was or absf(time - float(s[1])) > 0.5:
		time = s[1]
		if stage == was and heli and heli.mode != TransportHeli.GROUND:
			heli.time = time
	elapsed = s[2]
	seats = s[3]
	if stage >= APPROACH and heli == null:
		_make_heli()
	if stage != was:
		_enter()
	if heli:
		_seat_all(was < BOARD and stage > BOARD)


# ------------------------------------------------------------------ zona marcada y final

func _light_flare() -> void:
	_flare = Node3D.new()
	add_child(_flare)
	# Junto al prado, no debajo de las ruedas.
	_flare.global_position = zone() + Vector3(5.5, 0.05, -7.5)
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 5.0
	p.preprocess = 0.5
	p.direction = Vector3(0.25, 1, 0.1)
	p.spread = 9.0
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 2.8
	p.gravity = Vector3(0.25, 0.25, 0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 3.0))
	grow.max_value = 3.0
	p.scale_amount_curve = grow
	p.mesh = QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = TransportHeli._soft()
	p.material_override = m
	var g := Gradient.new()
	g.set_color(0, Color(0.35, 0.95, 0.35, 0.55))
	g.set_color(1, Color(0.25, 0.6, 0.28, 0.0))
	p.color_ramp = g
	_flare.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(0.3, 1.0, 0.35)
	l.light_energy = 2.4
	l.omni_range = 11.0
	l.position.y = 0.6
	_flare.add_child(l)


func _start_cinematic() -> void:
	if _cam:
		return
	x.hud.close_menus()
	x.hud.router.release_all()
	_controls = x.hud.router.controls.duplicate()
	x.hud.router.controls.assign([pills])
	for c in x.hud.root.get_children() + _controls:
		if c is CanvasItem and c != pills and c != x.hud.router and c.visible:
			(c as CanvasItem).visible = false
			_hidden.append([c, c.process_mode])
			(c as Node).process_mode = Node.PROCESS_MODE_DISABLED     # que no vuelva a enseñarse solo
	x.night.torch.visible = false
	_cam = Camera3D.new()
	_cam.fov = 58
	_cam.far = 900
	add_child(_cam)
	_cam.current = true
	_shot()


func _end_cinematic() -> void:
	_black.color.a = 0.0
	if _cam == null:
		return
	_cam.queue_free()
	_cam = null
	for h: Array in _hidden:
		if is_instance_valid(h[0]):
			(h[0] as CanvasItem).visible = true
			(h[0] as Node).process_mode = h[1]
	_hidden.clear()
	x.hud.router.controls.assign(_controls)
	x.player.camera.current = true


## Tres planos: junto al portón, desde la granja y por delante del helicóptero, con la granja quedándose atrás.
func _shot() -> void:
	if _cam == null:
		return
	var h := heli.global_position + Vector3(0, 2.0, 0)
	var b := heli.home.basis
	if time < 4.4:
		_cam.look_at_from_position(heli.home * Vector3(8.5, 1.5 + time * 0.15, -5.5 + time * 0.4), h)
		_cam.fov = 60
	elif time < 9.0:
		_cam.look_at_from_position(heli.home * Vector3(19, 4.5, 15), h)
		_cam.fov = lerpf(52.0, 38.0, (time - 4.4) / 4.6)
	else:
		_cam.look_at_from_position(heli.global_position - b.z * 17.0 + b.x * 7.0 + Vector3(0, 6.5, 0), h + b.z * 12.0 - Vector3(0, 3, 0))
		_cam.fov = 62
	_black.color.a = maxf(1.0 - smoothstep(0.0, 0.5, time), smoothstep(RescueConfig.CINEMATIC - 1.4, RescueConfig.CINEMATIC - 0.1, time))
