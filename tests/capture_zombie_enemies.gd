extends Node3D
## Capturas y rendimiento de los enemigos del modo Zombis en GRANJA.
## Uso: OUT=/tmp/z ONLY=lineup,... xvfb-run godot --rendering-driver opengl3 ... res://tests/capture_zombie_enemies.tscn
## PERF=1 godot --headless ... : solo mide el tiempo de cálculo con distintas cantidades.

var level: LevelGranja
var cam: Camera3D
var director: ZombieDirector
var dummy: Player
var out := ""


func _ready() -> void:
	out = OS.get_environment("OUT")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	level = LevelGranja.new()
	add_child(level)
	add_child(Fx.new())
	dummy = Player.new()
	dummy.spawn_point = Vector3(0, 0, 25)
	add_child(dummy)
	dummy.respawn()
	dummy.invulnerable = true
	director = ZombieDirector.new()
	add_child(director)
	director.setup(level, "granja")
	director.hunt = false
	for i in 12:
		await get_tree().physics_frame
	if OS.get_environment("PERF") != "":
		await _perf()
		get_tree().quit()
		return
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 600.0
	add_child(cam)
	cam.current = true
	RenderingServer.render_loop_enabled = false
	var only := OS.get_environment("ONLY").split(",", false)
	for s: String in ["lineup", "back", "chase", "door", "window", "stairs", "gas", "attack", "dogs", "death", "crawl", "panel"]:
		if only.is_empty() or s in only:
			await call("_" + s)
			director.clear_all()
			level.reset_movables()
			await _wait(3)
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name: String, from: Vector3, to: Vector3) -> void:
	cam.current = true
	cam.look_at_from_position(from, to)
	dummy.visible = false
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
	RenderingServer.render_loop_enabled = false


func _hide_player(p: Vector3) -> void:
	dummy.global_position = p
	dummy.velocity = Vector3.ZERO


func _line(turn: float) -> void:
	_hide_player(level.rooms["trastero"])
	var ids := ["normal", "granjero", "quimico", "acorazado", "panzer", "perro"]
	for i in 6:
		var z := director.spawn(ids[i], Vector3(-3.6 + i * 1.45, 0, 34))
		z.rotation.y = turn
		z._t = -99.0
	await _wait(50)
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		z.rotation.y = turn


func _lineup() -> void:
	await _line(PI)
	await _shot("lineup", Vector3(0, 1.4, 39.2), Vector3(0, 0.95, 34))


func _back() -> void:
	await _line(0.5)
	await _shot("back", Vector3(0, 1.4, 39.2), Vector3(0, 0.95, 34))


func _hunt(n: int, at: Vector3, who: Array, spread := 1.8) -> void:
	for i in n:
		var z := director.spawn(who[i % who.size()], at + Vector3((i % 4 - 1.5) * spread, 0, floorf(i / 4.0) * spread))
		z.face(dummy.global_position - at, TAU)
		z.hear(dummy.global_position)


func _chase() -> void:
	_hide_player(Vector3(0, 0, 27))
	_hunt(9, Vector3(0, 0, 44), ["normal", "granjero", "acorazado", "quimico", "perro", "panzer", "granjero", "normal", "normal"])
	await _wait(110)
	await _shot("chase", Vector3(1.2, 1.6, 27), Vector3(0, 0.9, 36))


func _door() -> void:
	_hide_player(level.rooms["cocina"])
	var p := ZombiePortal.all[0]
	var z := director.spawn("granjero", p.b)
	z._windows = 0.0
	z.hear(level.rooms["pasillo"])
	director.spawn("normal", p.b + Vector3(0.9, 0, 1.6)).hear(level.rooms["pasillo"])
	for i in 300:
		await get_tree().physics_frame
		if (p.node as FarmDoor).is_open:
			break
	await _wait(14)
	await _shot("door", level.rooms["pasillo"] + Vector3(0.2, 1.6, 2.0), p.center() + Vector3(0, 1.1, 0))


func _window() -> void:
	_hide_player(level.rooms["trastero"])
	var p: ZombiePortal = ZombiePortal.all.filter(func(q: ZombiePortal) -> bool: return q.is_window)[2]
	var z := director.spawn("normal", p.b)
	z._banned = ((1 << 20) - 1) & ~(1 | p.layer)
	z._ban_t = 60.0
	z._windows = 1.0
	z.hear(p.a)
	for i in 400:
		await get_tree().physics_frame
		if z._phase == "climb" and z._t > 0.75:
			break
	await _shot("window_in", p.a + Vector3(-1.6, 1.4, -2.2), p.center() + Vector3(0, 0.6, 0))
	await _shot("window_out", p.b + Vector3(-2.2, 1.3, 2.4), p.center() + Vector3(0, 0.5, 0))


func _stairs() -> void:
	_hide_player(level.rooms["distribuidor"])
	_hunt(4, level.rooms["pasillo"] + Vector3(-0.5, 0, 3), ["normal", "quimico", "perro", "granjero"], 0.8)
	for i in 600:
		await get_tree().physics_frame
		var up := 0
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			up += int(z.global_position.y > 1.4)
		if up >= 2:
			break
	var mid := Vector3.ZERO
	var zs := get_tree().get_nodes_in_group("zombies")
	for z: Zombie in zs:
		mid += z.global_position / zs.size()
	for z: Zombie in zs:
		print(z.type, " ", z.global_position)
	# Desde lo alto de la escalera, mirando hacia abajo.
	var top := NavigationServer3D.map_get_closest_point(Enemy.nav_map, level.rooms["distribuidor"])
	await _shot("stairs", Vector3(-2.0, 5.5, mid.z + (3.4 if top.z > mid.z else -3.4)), mid + Vector3(0, 0.9, 0))


func _gas() -> void:
	_hide_player(Vector3(0, 0, 24))
	var z := director.spawn("quimico", Vector3(-4, 0, 40))
	z.hear(dummy.global_position)
	z.apply_damage(100.0, z.global_position + Vector3(0, 1.2, -0.3), 0)
	await _wait(190)
	await _shot("gas", z.global_position + Vector3(4.2, 1.7, -4.2), z.global_position + Vector3(-0.4, 0.8, 1.4))


func _attack() -> void:
	_hide_player(Vector3(0, 0, 25))
	var z := director.spawn("panzer", Vector3(-0.4, 0, 27))
	z.face(Vector3(0, 0, -1), TAU)
	z.hear(dummy.global_position)
	for i in 300:
		await get_tree().physics_frame
		if z.state == Zombie.State.ATTACK and z._phase == "windup" and z._t > 0.75:
			break
	await _shot("attack_panzer", Vector3(1.4, 1.5, 23.6), z.global_position + Vector3(0, 1.2, 0))
	z.queue_free()
	z = director.spawn("normal", Vector3(0, 0, 26.2))
	z.face(Vector3(0, 0, -1), TAU)
	z.hear(dummy.global_position)
	for i in 300:
		await get_tree().physics_frame
		if z._phase == "strike" and z._t > 0.08:
			break
	await _shot("attack_normal", Vector3(1.5, 1.5, 24.0), z.global_position + Vector3(0, 1.1, 0))


func _dogs() -> void:
	_hide_player(Vector3(0, 0, 25))
	_hunt(3, Vector3(0, 0, 44), ["perro"], 2.2)
	await _wait(66)
	var zs := get_tree().get_nodes_in_group("zombies")
	await _shot("dogs", zs[0].global_position + Vector3(2.6, 0.9, -3.4), zs[0].global_position + Vector3(0.8, 0.5, 0))
	for i in 200:
		await get_tree().physics_frame
		var hit: Array = zs.filter(func(d: Zombie) -> bool: return d.attack.get("id", "") == "pounce" and d._phase == "strike" and d._t > 0.2)
		if not hit.is_empty():
			await _shot("pounce", hit[0].global_position + Vector3(2.4, 0.6, -1.4), hit[0].global_position + Vector3(0, 0.5, 0))
			break


func _death() -> void:
	await _line(PI)
	var i := 0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if z is ZombieHuman:
			z._fall = i % 3
		i += 1
		z.apply_damage(9999.0, z.global_position + Vector3(0, 1.1, 0.4 if i % 2 == 0 else -0.4), 0)
	await _wait(26)
	await _shot("death_mid", Vector3(0, 1.9, 39.4), Vector3(0, 0.6, 34))
	await _wait(60)
	await _shot("death", Vector3(0, 2.8, 39), Vector3(0, 0.2, 34))


func _crawl() -> void:
	_hide_player(Vector3(0, 0, 25))
	var z := director.spawn("normal", Vector3(0, 0, 34))
	z.hear(dummy.global_position)
	await _wait(10)
	Dismember.instance.sever(z, "shin_l", Vector3.BACK, 0.4)
	await _wait(100)
	await _shot("crawl", z.global_position + Vector3(1.8, 1.0, -2.2), z.global_position + Vector3(0, 0.3, 0))


func _panel() -> void:
	_hide_player(Vector3(0, 0, 25))
	var hud := Hud.new()
	var runner := AbilityRunner.new()
	var arena := Arena.new()
	arena.player = dummy
	add_child(arena)
	add_child(runner)
	runner.setup(dummy, arena)
	hud.abilities = runner
	add_child(hud)
	hud.setup(dummy)
	hud.mana_counter.visible = false
	var p := ZombiePanel.new()
	hud.add_child(p)
	p.setup(director, hud)
	p.toggle()
	_hunt(5, Vector3(0, 0, 42), ["normal", "granjero", "acorazado", "quimico", "panzer"])
	await _wait(60)
	await _shot("panel", Vector3(0, 1.6, 27), Vector3(0, 1.0, 36))
	hud.queue_free()


## Cronómetro: un nodo que corre el primero de cada paso y otro el último.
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


## Milisegundos por paso de física con distintas cantidades, todos persiguiendo. Y lo que cuesta crear uno.
func _perf() -> void:
	for last: bool in [false, true]:
		var c := Clock.new()
		c.last = last
		c.process_physics_priority = 10000 if last else -10000
		add_child(c)
	var ids := ZombieTypes.ids("granja")
	for round_i in 2:
		var line := ""
		for id in ids:
			var t := Time.get_ticks_usec()
			director.spawn(id, Vector3(0, 0, 40))
			line += "%s %.1f ms  " % [id, (Time.get_ticks_usec() - t) / 1000.0]
			await _wait(4)
		print("zombis: crear (vuelta %d): %s" % [round_i + 1, line])
	for n: int in [0, 5, 10, 16, 24, 40]:
		director.clear_all()
		await _wait(5)
		_hide_player(level.rooms["salón"])
		for i in n:
			var z := director.spawn(ids[i % ids.size()], level.zombie_spawns[i % 11] + Vector3(randf() * 2.0, 0, randf() * 2.0))
			if z.type == "quimico":
				z.leak = 0.6
			z.hear(dummy.global_position)
		await _wait(120)
		Clock.times.clear()
		for i in 480:
			await get_tree().physics_frame
			if i % 60 == 0:
				for z: Zombie in get_tree().get_nodes_in_group("zombies"):
					z.hear(dummy.global_position)
		var sorted := Clock.times.duplicate()
		sorted.sort()
		var total := 0.0
		for t in sorted:
			total += t
		print("%d zombis: %.2f ms de media, %.2f ms en el 1 %% peor, %.2f ms el peor paso, memoria %.0f MB" % [n, total / sorted.size(),
			sorted[int(sorted.size() * 0.99)], sorted[-1], Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
