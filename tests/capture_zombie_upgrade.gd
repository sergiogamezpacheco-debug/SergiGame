extends Node3D
## Capturas y rendimiento de las mejoras del modo Zombis (v0.60.0): escalada, barricadas de arriba, patadas, cajas, gore y robot.
## Uso: OUT=/tmp/z ONLY=climb,... xvfb-run godot --rendering-driver opengl3 ... res://tests/capture_zombie_upgrade.tscn
## PERF=1 godot --headless ... : solo mide el tiempo de cálculo del gore con muchos restos.

const Explore := preload("res://scripts/zombies/zombie_explore.gd")
var game: Node3D
var level: LevelGranja
var cam: Camera3D
var director: ZombieDirector
var player: Player
var out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("OUT")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	RenderingServer.render_loop_enabled = false      # solo se dibuja al capturar (con --fixed-fps 60)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.values["effects_level"] = int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 2
	Explore.keyboard_debug = false
	Explore.with_zombies = true
	ZombieRefuge.wanted = 0
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	director = game.director
	player = game.player
	player.invulnerable = true
	director.hunt = false
	await _wait(40)
	if OS.get_environment("PERF") != "":
		await _perf()
		get_tree().quit()
		return
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 600.0
	add_child(cam)
	game.hud.visible = false
	RenderingServer.render_loop_enabled = false
	var only := OS.get_environment("ONLY").split(",", false)
	for s: String in ["climb", "roof", "boards", "kick", "crate", "gore", "head", "blast", "plates", "cut", "drag"]:
		if only.is_empty() or s in only:
			await call("_" + s)
			director.clear_all()
			level.reset_movables()
			Gore.instance.clear()
			GoreBodies.instance.clear()
			Dismember.instance.clear()
			game.supplies.clear()
			await _wait(3)
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _put(p: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO


func _shot(name: String, from: Vector3, to: Vector3) -> void:
	cam.current = true
	cam.look_at_from_position(from, to)
	player.visible = false
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
	RenderingServer.render_loop_enabled = false


## Los rayos de sangre miran a la cámara activa: se coloca antes de disparar.
func _look(from: Vector3, to: Vector3) -> void:
	cam.current = true
	cam.look_at_from_position(from, to)


func _hit(z: Zombie, dmg: float, fx: String, height := 1.1, from := Vector3.INF) -> void:
	var eye := cam.global_position if from == Vector3.INF else from
	var at := z.global_position + Vector3(0, height, 0)
	at += (eye - at).slide(Vector3.UP).normalized() * z.radius * 0.7
	player.weapons._report(z, z.apply_damage(dmg, at, 0), at, fx, eye)


func _roof() -> void:
	Zombie.climb_share = 1.0
	_put(Vector3(-4.0, 11.0, 1.2))
	await _wait(20)
	var z := director.spawn("granjero", Vector3(-16, 0.3, 3.5))
	for i in 1200:
		await get_tree().physics_frame
		z.hear(player.global_position)
		if z.scaling and z.global_position.y > 6.5:
			await _shot("escalada_tejado", z.global_position + Vector3(-7, 1.5, 5.5), z.global_position + Vector3(0, 0.9, 0))
			return
	print("nadie ha trepado al tejado")


func _climbers(roof: bool) -> void:
	Zombie.climb_share = 1.0
	_put(level.rooms["pasillo"] if not roof else level.rooms["pasillo"] + Vector3(0, 3.2, 0))
	for i in 5:
		var z := director.spawn(["normal", "granjero"][i % 2], Vector3(-6 + i * 3.0, 0, 13))
		z._high = true
		z.hear(player.global_position)
	for i in 900:
		await get_tree().physics_frame
		var up := get_tree().get_nodes_in_group("zombies").filter(func(q: Zombie) -> bool: return q.scaling and q.global_position.y > 1.6)
		if up.size() >= (2 if i < 500 else 1):
			var c: Vector3 = up[0].global_position
			var off := (c - level.house_box.get_center()).slide(Vector3.UP).normalized()
			await _shot("escalada_tejado" if roof else "escalada", c + off * 5.5 + Vector3(2.2, 0.4, 0), c + Vector3(0, 0.9, 0))
			return
	print("nadie ha trepado")


func _climb() -> void:
	await _climbers(false)


func _boards() -> void:
	for b: Barricade in game.refuge.barricades:
		for i in 4:
			b.begin(i)
			b.finish(i)
	await _wait(20)
	var n := 0
	for p: ZombiePortal in ZombiePortal.all:
		if p.is_window and p.a.y > 2.5 and n < 3:
			n += 1
			var into := (p.a - p.b).slide(Vector3.UP).normalized()
			await _shot("ventana_arriba_%d" % n, p.a + into * 1.9 + into.cross(Vector3.UP) * 0.8 + Vector3(0, 1.6, 0), p.center() + Vector3(0, 0.6, 0))


func _kick() -> void:
	var p: ZombiePortal = ZombiePortal.all[0]
	_put(p.a - (p.b - p.a).normalized() * 6.0)
	var z := director.spawn("granjero", p.b)
	z._windows = 0.0
	z.hear(player.global_position)
	for i in 400:
		await get_tree().physics_frame
		if z._phase == "kick" and z._t > 0.5:
			break
	var out_dir := (p.b - p.a).slide(Vector3.UP).normalized()
	await _shot("patada", p.b + out_dir * 1.6 + out_dir.cross(Vector3.UP) * 2.6 + Vector3(0, 1.4, 0), p.center() + Vector3(0, 0.9, 0))


func _crate() -> void:
	var c: SupplyCrate = game.supplies.drop(Vector3.INF)
	await _wait(400)
	await _shot("caja_cayendo", c.ground + Vector3(5, 1.7, 13), c.global_position + Vector3(0, -2, 0))
	while not c.on_ground:
		await _wait(1)
	await _wait(110)
	for i in 4:
		var z := director.spawn(["normal", "granjero", "perro", "acorazado"][i], c.ground + Vector3(-4 + i * 1.7, 0, -5))
		z.face(c.ground - z.global_position, TAU)
	await _wait(25)
	await _shot("caja", c.global_transform * Vector3(-2.6, 1.7, -3.4), c.ground + Vector3(0, 0.7, 0))


func _row(ids: Array, z0 := 33.0) -> Array:
	var got := []
	for i in ids.size():
		var z := director.spawn(ids[i], Vector3((i - (ids.size() - 1) * 0.5) * 1.7, 0, z0))
		z.rotation.y = 0.0 if z0 > 40 else PI
		got.append(z)
	return got


func _gore() -> void:
	_look(Vector3(0, 1.6, 38.5), Vector3(0, 0.8, 33))
	_put(Vector3(0, 0, 38.5))
	var got := _row(["normal", "granjero", "quimico", "normal"])
	await _wait(6)
	var guns := ["escopeta", "ak47", "katana", "scar"]
	for n in 3:
		for i in 4:
			_hit(got[i], got[i].max_health * 0.24, guns[i], 0.9 + 0.2 * n)
		await _wait(5)
	await _shot("sangre_vivos", Vector3(0.4, 1.5, 37.4), Vector3(0, 0.95, 33.4))
	for i in 4:
		_hit(got[i], 9999.0, guns[i], [1.6, 1.0, 1.4, 1.65][i])
	await _wait(9)
	await _shot("sangre_impacto", Vector3(0.4, 1.5, 38.0), Vector3(0, 0.95, 33.4))
	await _wait(300)
	await _shot("sangre_restos", Vector3(0.4, 2.3, 37.4), Vector3(0, 0.1, 32.6))


func _head() -> void:
	_look(Vector3(0, 1.6, 36.5), Vector3(0, 1.3, 33))
	_put(Vector3(0, 0, 36.5))
	var z: Zombie = _row(["granjero"])[0]
	await _wait(6)
	z.health = 1.0
	_hit(z, 200.0, "recortada", 1.68)
	await _wait(5)
	await _shot("cabeza", Vector3(1.0, 1.6, 35.9), z.global_position + Vector3(0, 1.3, 0))


func _blast() -> void:
	_look(Vector3(0, 1.6, 40), Vector3(0, 1.0, 33))
	_put(Vector3(0, 0, 40))
	var got := _row(["normal", "granjero", "normal", "granjero"])
	await _wait(6)
	for z: Zombie in got:
		_hit(z, 9999.0, "misiles", 0.8, Vector3(0, 0.3, 34.2))
	await _wait(14)
	await _shot("explosion", Vector3(1.5, 1.6, 39.0), Vector3(0, 1.0, 33))
	await _wait(300)
	await _shot("explosion_restos", Vector3(1.5, 2.6, 38.0), Vector3(0, 0.1, 32))


func _plates() -> void:
	_look(Vector3(0, 1.6, 37), Vector3(0, 1.1, 33))
	_put(Vector3(0, 0, 37))
	var got := _row(["acorazado", "panzer"])
	await _wait(6)
	for n in 12:
		for z: Zombie in got:
			_hit(z, z.max_health * 0.16, "scar", randf_range(0.9, 1.35))
		await _wait(4)
	await _shot("blindaje", Vector3(0.3, 1.5, 36.6), Vector3(0, 1.0, 33.2))


func _cut() -> void:
	_look(Vector3(0, 1.6, 36), Vector3(0, 1.1, 33))
	_put(Vector3(0, 0, 36))
	var z: Zombie = _row(["normal"])[0]
	await _wait(6)
	z.health = z.max_health * 0.2
	Dismember.instance.sever(z, "arm_l", Vector3(0.7, 0, -0.5).normalized(), 0.5)
	_hit(z, 9999.0, "katana", 1.4)
	await _wait(32)
	await _shot("rodillas", Vector3(1.6, 1.4, 35.4), z.global_position + Vector3(0, 0.8, 0))


func _drag() -> void:
	_put(Vector3(0, 0, 26))
	_look(Vector3(2.5, 1.7, 30), Vector3(0, 0.3, 35))
	var z: Zombie = director.spawn("normal", Vector3(0, 0, 38))
	z.hear(player.global_position)
	await _wait(20)
	Dismember.instance.sever(z, "leg_l", Vector3.BACK, 0.4)
	await _wait(230)
	var p := z.global_position
	await _shot("arrastrandose", p + Vector3(1.7, 1.5, -2.8), p + Vector3(0, 0.2, 1.4))


# ------------------------------------------------------------------ rendimiento

func _measure(label: String, frames := 240) -> void:
	var all: Array[float] = []
	for i in frames:
		await get_tree().process_frame
		all.append((Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
	all.sort()
	print("%s: mediana %.2f ms, percentil 95 %.2f ms, trozos %d, piezas %d, manchas %d, charcos %d, nodos %d" % [label, all[all.size() / 2], all[int(all.size() * 0.95)],
		GoreBodies.instance.active_chunks(), Dismember.instance.active_pieces(), Gore.instance.active_stains(), GoreBodies.instance.active_pools(), get_tree().get_node_count()])


func _perf() -> void:
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.6, 26), Vector3(0, 1, 36))
	_put(Vector3(0, 0, 26))
	await _measure("vacío")
	director.hunt = true
	for i in 16:
		director.spawn(["normal", "granjero", "quimico", "acorazado"][i % 4], Vector3(-8 + (i % 8) * 2.2, 0, 42 + (i / 8) * 2))
	await _measure("16 zombis")
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		Dismember.instance.sever(z, ["arm_l", "forearm_r", "leg_l"][randi() % 3], Vector3.BACK, 0.7)
		_hit(z, z.max_health * 0.6, "escopeta")
	await _measure("16 zombis heridos y mutilados")
	var cost := {"trozos y charcos": GoreBodies.instance._process, "rastros": GoreBodies.instance._physics_process, "sangre": Gore.instance._process,
		"piezas": Dismember.instance._physics_process, "heridas": Wounds.instance._process, "goteo": Wounds.instance._physics_process}
	for k: String in cost:
		var t := Time.get_ticks_usec()
		for i in 50:
			(cost[k] as Callable).call(0.0)
		print("   coste de %s: %.3f ms por fotograma" % [k, (Time.get_ticks_usec() - t) / 50000.0])
	for r in 3:
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			_hit(z, 99999.0, "misiles")
		for i in 16:
			director.spawn(["normal", "granjero", "quimico", "acorazado"][i % 4], Vector3(-8 + (i % 8) * 2.2, 0, 42 + (i / 8) * 2))
		await _measure("tanda %d: 16 muertos de golpe y 16 más vivos" % (r + 1), 90)
	await _measure("con los restos en el suelo", 200)
