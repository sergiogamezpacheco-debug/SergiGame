extends Node
## Un «móvil» de coop_test: el juego entero en su propio proceso, conectado a los otros por la red. Obedece las órdenes de la
## prueba, que llegan por otra conexión: `-- --mando=PUERTO`. No es una partida simulada, pero tampoco un teléfono.

const Explore := preload("res://scripts/zombies/zombie_explore.gd")

var x: Node3D
var coop: CoopMatch
var net: NetSession
var p: Player
var walk := Vector3.INF               # hacia dónde anda solo
var fire := false
var aim := false                      # apunta al zombi más cercano que vea
var god := true
var notes: Array = []
var _tcp := StreamPeerTCP.new()
var _peer := PacketPeerStream.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -50
	await get_tree().process_frame
	reparent(get_tree().root)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mando="):
			_tcp.connect_to_host("127.0.0.1", int(a.trim_prefix("--mando=")))
		if a.begins_with("--salas="):
			by_net = true
	_peer.stream_peer = _tcp
	_peer.input_buffer_max_size = 1 << 20
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = _change
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	net = NetSession.open(get_tree())
	net.ended.connect(func(why: String) -> void: notes.append("fin de la sala: " + why))
	net.promoted.connect(func() -> void: notes.append("anfitrión"))


var by_net := false


func drop_here(at: Vector3) -> void:
	var c: SupplyCrate = x.supplies.drop(at)
	c.global_position.y = minf(c.global_position.y, 12.0)


func profile(n: String, weapons: Array) -> Dictionary:
	Settings.values["equipped_weapons"] = weapons
	Settings.values["favorite_weapons"] = weapons
	var mine := WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id)
	return {"name": n, "weapons": mine, "parts": {}, "wskins": {}, "skin": "", "health_max": 100.0}


func create(n: String, weapons: Array) -> void:
	net.create(profile(n, weapons), by_net)


func join(code: String, n: String, weapons: Array) -> void:
	net.join(code, profile(n, weapons))


func _change(path: String) -> void:
	if path == MainMenu.ZOMBIE_EXPLORE_SCENE and lobby:
		notes.append("granja")
		lobby.queue_free()
		lobby = null
		p = null
		x = null
		await get_tree().process_frame
		play()
	else:
		notes.append("menú")


var lobby: Node3D


## Entra al helipuerto, como desde el menú.
func heliport() -> void:
	(load("res://scripts/main.gd") as GDScript).set("level_kind", "zombis")
	ZombieMaps.current = "granja"
	lobby = (load("res://zombie_lobby.tscn") as PackedScene).instantiate()
	lobby.keyboard_debug = false
	get_tree().root.add_child(lobby)
	x = lobby
	p = lobby.player


func play() -> void:
	if net.is_host:
		net.set_phase("match")
	Explore.with_zombies = false
	Explore.playing = true
	ZombieMaps.current = "granja"
	(load("res://scripts/main.gd") as GDScript).set("level_kind", "zombis")
	x = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(x)
	coop = x.coop
	p = x.player
	if coop == null:
		return
	coop.finished.connect(func(r: String, _s: Dictionary) -> void: notes.append("final: " + r))


func halt() -> void:
	walk = Vector3.INF
	p.move_input = Vector2.ZERO


func put(at: Vector3, look := Vector3.INF) -> void:
	p.global_position = at + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	if look != Vector3.INF:
		face(look)


func face(look: Vector3) -> void:
	var d := look - (p.global_position + Vector3(0, p.camera.position.y, 0))
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	p.add_look(0.0, 0.0)


func spawn(type: String, at: Vector3) -> int:
	var z: Zombie = x.director.spawn(type, at)
	return z.net_id


func zombie(id: int) -> Zombie:
	return coop._any(id)


## {id: [posición, vida, vivo, estado]} de todos los zombis.
func zombies() -> Dictionary:
	var out := {}
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.alive:
			out[z.net_id] = [z.global_position, z.health, z.type, int(z.state)]
	return out


func freeze(id: int) -> void:
	zombie(id).immobilize(60.0)


func use(id: String, option: String) -> void:
	var n := coop.target_of(id)
	if n == null:                    # otro se lo ha llevado ya: se pide igual, como si el toque llegara tarde
		if not net.is_host:
			net.send("usa", [id, option])
		return
	if net.is_host:
		n.call("interact", option, p)
	else:
		coop._ask(n, option)


## Da la mano a un caído, como con el botón REANIMAR.
func revive(uid: String) -> void:
	x.gear._start(coop.downs[uid], "revive")


## Deja un arma en el suelo (anfitrión).
func gun_here(at: Vector3, id: String, mag: int, reserve: int) -> String:
	var w := WeaponRegistry.create(id)
	AmmoConfig.limit(w)
	w.mag = mag
	w.reserve = reserve
	var q := WeaponPickup.place(x.level, WeaponRegistry.pack(w), at, MapPickup.next_id(x.pickups))
	x.pickups.append(q)
	coop._own_pickups()
	coop.share_pickups()
	return coop.target_id(q)


func hurt_civilian(i: int, at: Vector3, health: float) -> void:
	var c: Civilian = x.refuge.civilians[i]
	c.give_order("stay", null)
	c.global_position = at
	c.process_mode = Node.PROCESS_MODE_DISABLED      # si no, se vuelve a casa andando
	c.health = health


## Toca el botón LANZAR de la pantalla.
func tap_throw() -> void:
	get_tree().root.size = Vector2i(1600, 720)      # sin pantalla la ventana es diminuta y todo se pisa
	x.hud.router.relayout()
	var r: TouchRouter = x.hud.router
	r.handle_touch(7, coop.hand_over.button.center, true)
	r.handle_touch(7, coop.hand_over.button.center, false)


func remote(uid: String) -> RemotePlayer:
	return coop.remotes.get(uid)


func set_on(o: Object, what: String, v: Variant) -> void:
	o.set(what, v)


func wave(n: int) -> void:
	x.waves.begin(n)


func clear() -> void:
	x.director.clear_all()


func kill_all() -> void:
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z.alive:
			z.die()


func boom() -> void:
	net.cut()


func quit() -> void:
	get_tree().quit()


func _physics_process(_d: float) -> void:
	if p == null or not is_instance_valid(p):
		return
	if rushing and x.waves.game:
		x.waves.left = minf(x.waves.left, 1.0)
		if x.waves.game.state == "wave" and Engine.get_physics_frames() % 45 == 0 and (x.director.alive() >= x.director.max_alive or x.director.queue.is_empty()):
			for z: Zombie in get_tree().get_nodes_in_group("zombies"):
				z.die()
	if god and coop:
		p.invulnerable = true
	if walk != Vector3.INF:
		var d := walk - p.global_position
		d.y = 0.0
		face(p.global_position + d + Vector3(0, 1.6, 0))
		p.move_input = Vector2(0, 1) if d.length() > 0.4 else Vector2.ZERO
	if aim:
		var best: Zombie = null
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			if z.alive and (best == null or z.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
				best = z
		if best:
			face(best.global_position + Vector3(0, 1.1, 0))
	if fire and not p.weapons.trigger_held or fire and not p.weapons.weapon().automatic and Engine.get_physics_frames() % 40 == 0:
		if p.weapons.trigger_held:
			p.weapons.trigger_up()
		p.weapons.trigger_down()
	elif not fire and p.weapons.trigger_held:
		p.weapons.trigger_up()


func _process(_d: float) -> void:
	var ms := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_cost[0] += ms
	_cost[1] = maxf(_cost[1], ms)
	_cost[2] += 1
	_tcp.poll()
	if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTING:
			get_tree().quit()
		return
	while _peer.get_available_packet_count() > 0:
		var m: Array = _peer.get_var()
		var e := Expression.new()
		var out: Variant = null
		if e.parse(m[0], ["x", "coop", "net", "p"]) == OK:
			out = e.execute([x, coop, net, p], self, true)
			if e.has_execute_failed():
				print("ORDEN FALLIDA ", m[0], " ", e.get_error_text())
		else:
			print("ORDEN MAL ESCRITA ", m[0], " ", e.get_error_text())
		_peer.put_var(out if not out is Object else str(out))


func door_index() -> int:
	for i in coop._movables().size():
		var d: Node = coop._movables()[i]
		if d is FarmDoor and absf((d as Node3D).global_position.y) < 1.0:
			return i
	return -1


func window_index() -> int:
	for i in coop._movables().size():
		if coop._movables()[i] is FarmWindow:
			return i
	return -1


func medkit_pickup() -> String:
	for q: MapPickup in coop._pickups():
		if not q is WeaponPickup and q.state()["loot"]["lots"][0]["id"] == "medkit":
			return coop.target_id(q)
	return ""


func put_near_board(i: int) -> void:
	var b: Barricade = x.refuge.barricades[i]
	put(b.interact_point() + b.global_basis.z.normalized() * 1.0 - Vector3(0, b.interact_point().y - 0.1, 0), b.interact_point())


func all_seated() -> bool:
	return x.rescue.heli != null and x.refuge.civilians.all(func(c: Civilian) -> bool: return x.rescue.heli.is_seated(c))


func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/screens")
	get_viewport().get_texture().get_image().save_png("res://build/screens/%s.png" % n)


var rushing := false                  # oleadas deprisa: descansos de un segundo y zombis que mueren al llegar al máximo
var _cost: Array = [0.0, 0.0, 0]
var _from := [0, 0, 0]


func measure_from() -> void:
	_cost = [0.0, 0.0, 0]
	_from = [net.sent_bytes, net.received_bytes, Time.get_ticks_msec()]


## [ms de lógica por fotograma, el peor, KB/s que manda, KB/s que recibe, MB de memoria]
func measured() -> Array:
	var s := (Time.get_ticks_msec() - int(_from[2])) / 1000.0
	return [snappedf(_cost[0] / maxi(_cost[2], 1), 0.01), snappedf(_cost[1], 0.01), snappedf((net.sent_bytes - _from[0]) / s / 1024.0, 0.1),
		snappedf((net.received_bytes - _from[1]) / s / 1024.0, 0.1), roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)]


func speed(k: float) -> void:
	Engine.time_scale = k
