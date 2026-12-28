extends Node
## Capturas del refugio del modo Zombis (civiles, órdenes, barricadas, martillo, gas y derrota) en GRANJA, con la interfaz.
## Uso: OUT=/tmp/z ONLY=civiles,... xvfb-run godot --rendering-driver opengl3 ... res://tests/capture_zombie_refuge.tscn
## PERF=1 godot --headless ... : solo mide el tiempo de cálculo con los cuatro civiles y distintas cantidades de zombis.

const MainScript := preload("res://scripts/main.gd")
const Explore := preload("res://scripts/zombies/zombie_explore.gd")

var game: Node3D
var level: LevelGranja
var player: Player
var director: ZombieDirector
var refuge: ZombieRefuge
var cam: Camera3D
var out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_environment("OUT")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	Explore.with_zombies = true
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	director = game.director
	refuge = game.refuge
	player.invulnerable = true
	director.hunt = false
	await _wait(60 if out != "" else 30)
	if OS.get_environment("PERF") != "":
		await _perf()
		get_tree().quit()
		return
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	add_child(cam)
	RenderingServer.render_loop_enabled = false
	var only := OS.get_environment("ONLY").split(",", false)
	for s: String in ["civiles", "orden", "sigue", "martillo", "tablones", "roto", "golpean", "agachado", "gas", "derrota", "panel"]:
		if only.is_empty() or s in only:
			await call("_" + s)
			get_tree().paused = false
			director.clear_all()
			level.reset_movables()
			refuge.start(4)
			await _wait(4)
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Desde los ojos del jugador (sin dar posición) o desde una cámara suelta.
func _shot(name: String, from := Vector3.INF, to := Vector3.ZERO) -> void:
	if from == Vector3.INF:
		player.camera.current = true
	else:
		cam.current = true
		cam.look_at_from_position(from, to)
	game.hud.visible = from == Vector3.INF
	player.visible = from == Vector3.INF
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
	RenderingServer.render_loop_enabled = false
	player.camera.current = true


func _stand(p: Vector3, look: Vector3) -> void:
	player.global_position = NavigationServer3D.map_get_closest_point(Enemy.nav_map, p) - Vector3(0, 0.25, 0)
	player.velocity = Vector3.ZERO
	var d := look - (player.global_position + Vector3(0, player.camera.position.y, 0))
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0.0, 0.0)


func _inside(b: Barricade, d: float, side := 0.0) -> Vector3:
	return b.global_position + b.global_basis.z * d + b.global_basis.x * side


func _board(b: Barricade, n := 4) -> void:
	for i in n:
		var s := b.next_slot()
		b.begin(s)
		b.finish(s)


func _civiles() -> void:
	player.global_position = Vector3(20, 0.1, 40)
	for i in 4:
		var c := refuge.civilians[i]
		c.reset(Vector3(-2.1 + i * 1.4, 0, 34))
		c.rotation.y = PI
	await _wait(40)
	await _shot("civiles", Vector3(0, 1.45, 38.4), Vector3(0, 0.95, 34))


func _orden() -> void:
	var c := refuge.civilians[0]
	_stand(c.global_position + Vector3(1.9, 0, 0.6), c.global_position + Vector3(0, 1.35, 0))
	await _wait(40)
	await _shot("interactuar")
	refuge.interaction.key(0)
	await _wait(3)
	await _shot("ordenes")


func _sigue() -> void:
	for c in refuge.civilians:
		c.reset(level.rooms["pasillo"] + Vector3(0, 0, -1.5 + c.index))
		c.give_order("follow", player)
	_stand(Vector3(0, 0, 24), Vector3(0, 1, 10))
	await _wait(170)
	await _shot("sigue")


func _martillo() -> void:
	for spec: Array in [["ventana", 3, 0.0], ["puerta", 0, 0.2]]:
		var b := refuge.barricades[spec[1]]
		_stand(_inside(b, 1.6, spec[2]), b.interact_point() + Vector3(0, 0.15, 0))
		await _wait(30)
		await _shot("clavar_%s_0" % spec[0])
		_board(b, 1)
		refuge.hands.start(b)
		for k in [8, 40, 22, 26, 18]:
			await _wait(k)
			await _shot("clavar_%s_%d" % [spec[0], refuge.hands.time * 100])
		refuge.hands.stop()


func _tablones() -> void:
	for i: int in [0, 3, 10]:
		var b := refuge.barricades[i]
		_board(b)
		await _shot("tablones_%d" % i, _inside(b, 3.4, 0.8) + Vector3(0, 1.5 if not b.portal.is_window else 0.7, 0), b.global_position + Vector3(0, 1.0 if not b.portal.is_window else 0.5, 0))


func _roto() -> void:
	var b := refuge.barricades[3]
	_board(b)
	(b.planks[1] as BarricadePlank).hurt(25.0)
	(b.planks[2] as BarricadePlank).hurt(45.0)
	await _wait(20)
	await _shot("danado", _inside(b, 2.2, 0.3) + Vector3(0, 0.7, 0), b.global_position + Vector3(0, 0.6, 0))
	b.hit(45.0, Vector3.ZERO)
	await _wait(9)
	await _shot("rompe", _inside(b, 2.2, 0.3) + Vector3(0, 0.7, 0), b.global_position + Vector3(0, 0.6, 0))


func _golpean() -> void:
	for b in refuge.barricades:
		_board(b, 2)
	await _wait(4)
	var b := refuge.barricades[3]
	for c in refuge.civilians:
		c.reset(level.rooms["distribuidor"])
	_stand(_inside(b, 3.0), b.interact_point())
	for i in 3:
		var z := director.spawn(["normal", "granjero", "acorazado"][i], b.global_position - b.global_basis.z * (2.5 + i * 0.7) + Vector3(i - 1.0, -1.0, 0))
		z.face(player.global_position - z.global_position, TAU)
		z.hear(player.global_position)
	for i in 600:
		await _wait(1)
		if get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.planks_hit > 1).size() > 0:
			break
	await _wait(6)
	await _shot("golpean")
	await _shot("golpean_fuera", b.global_position - b.global_basis.z * 5.0 + Vector3(2.4, 0.8, 0), b.global_position + Vector3(0, 0.2, 0))


func _agachado() -> void:
	var c := refuge.civilians[0]
	_stand(level.rooms["salón"] + Vector3(0, 0, 0), c.global_position)
	var z := director.spawn("normal", c.post + Vector3(5.0, 0, 0))
	z.set_physics_process(false)
	for i in 400:
		await _wait(1)
		if c.hidden and c.body.cower > 0.95:
			break
	_stand(c.global_position + (z.global_position - c.global_position).normalized().rotated(Vector3.UP, 0.8) * 2.6, c.global_position + Vector3(0, 0.6, 0))
	await _wait(20)
	await _shot("agachado")


func _gas() -> void:
	var b := refuge.barricades[0]
	(b.portal.node as FarmDoor).force_open(b.global_position, 60.0)
	var gas := ToxicGas.get_for(level)
	for i in 150:
		if i % 20 == 0:
			gas.leave(b.global_position - b.global_basis.z * 1.8 + Vector3(0, 1.0, 0), 1.0)
		await _wait(1)
	await _shot("gas", _inside(b, 5.5, 0.4) + Vector3(0, 1.7, 0), b.global_position + Vector3(0, 1.0, 0))


func _derrota() -> void:
	var c := refuge.civilians[1]
	_stand(c.global_position + Vector3(0.6, 0, 2.2), c.global_position + Vector3(0, 0.5, 0))
	await _wait(20)
	c.protected = false
	c.take_damage(200.0, c.global_position + Vector3(0, 0, 1))
	await _wait(70)
	await _shot("muerte")
	for i in 90:
		await get_tree().process_frame
	await _shot("derrota")


func _panel() -> void:
	_stand(Vector3(0, 0, 24), Vector3(0, 1, 10))
	game.panel.toggle()
	await _wait(10)
	await _shot("panel")
	game.panel.toggle()


class Clock:
	extends Node
	static var from := 0
	static var times: PackedFloat32Array = []
	var last := false

	func _physics_process(_d: float) -> void:
		if last:
			times.append((Time.get_ticks_usec() - from) / 1000.0)
		else:
			from = Time.get_ticks_usec()


func _perf() -> void:
	for last: bool in [false, true]:
		var c := Clock.new()
		c.last = last
		c.process_physics_priority = 10000 if last else -10000
		add_child(c)
	for spec: Array in [[0, 0], [4, 0], [0, 8], [4, 8], [0, 16], [4, 16], [0, 24], [4, 24]]:
		director.clear_all()
		refuge.start(spec[0])
		for b in refuge.barricades:
			_board(b, 2)
		for c in refuge.civilians:
			c.protected = true
			c.give_order("follow", player)
		player.global_position = level.rooms["pasillo"]
		await _wait(10)
		var ids := ZombieTypes.ids("granja")
		for i: int in spec[1]:
			var z := director.spawn(ids[i % ids.size()], level.zombie_spawns[i % 11] * 0.45 + Vector3(randf() * 2.0, 0, randf() * 2.0))
			z.hear(player.global_position)
		await _wait(240)
		Clock.times.clear()
		await _wait(480)
		var sorted := Clock.times.duplicate()
		sorted.sort()
		var total := 0.0
		for t in sorted:
			total += t
		print("PERF %d civiles y %d zombis: %.2f ms de media, %.2f ms en el 1 %% peor, memoria %.0f MB" % [spec[0], spec[1], total / sorted.size(),
			sorted[int(sorted.size() * 0.99)], Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
