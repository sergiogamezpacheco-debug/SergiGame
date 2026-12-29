extends "res://tests/capture_zombie_upgrade.gd"
## Capturas de la Fase 6: helicóptero, cajas, botiquines e interfaz.   ONLY=heli,night,open,loot,medkit,hud


func _run() -> void:
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	RenderingServer.render_loop_enabled = false
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.values["effects_level"] = 2
	Explore.keyboard_debug = false
	Explore.with_zombies = true
	ZombieRefuge.wanted = 0
	ZombieMaps.current = "granja"
	Explore.playing = OS.get_environment("ONLY") == "hud"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	director = game.director
	player = game.player
	player.invulnerable = true
	director.hunt = false
	await _wait(60)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	cam.far = 600.0
	add_child(cam)
	RenderingServer.render_loop_enabled = false
	for s in OS.get_environment("ONLY").split(",", false):
		await call("_" + s)
		game.supplies.clear()
	get_tree().quit()


func _heli_at(at: Array[Vector3]) -> SupplyHelicopter:
	var h := SupplyHelicopter.new()
	level.add_child(h)
	h.setup(at, level.M, game.night)
	h.release.connect(func(p: Vector3) -> void: game.supplies.drop(p))
	return h


func _heli() -> void:
	game.hud.visible = false
	var h := _heli_at([Vector3(0, 0, 32), Vector3(14, 0, 28)])
	while h.stage != SupplyHelicopter.HOVER:
		await _wait(1)
	var p := h.global_position
	var f := h.global_basis
	await _shot("heli_cerca", p + f * Vector3(-11, 1.5, -13), p + Vector3(0, -0.6, 0))
	await _shot("heli_lado", p + f * Vector3(16, -2, 1), p + Vector3(0, -1.6, 0))
	await _shot("heli_abajo", p + f * Vector3(-7, -14, -9), p)
	await _wait(75)
	await _shot("heli_suelta", Vector3(-14, 1.7, 14), p + Vector3(0, -16, 0))
	await _wait(200)
	await _shot("heli_casa", Vector3(-22, 2.0, 46), Vector3(0, 16, 20))


func _night() -> void:
	game.hud.visible = false
	game.night.jump_to(1.0)
	var h := _heli_at([Vector3(0, 0, 32)])
	while h.stage != SupplyHelicopter.HOVER:
		await _wait(1)
	await _shot("heli_noche", Vector3(-12, 1.7, 52), Vector3(0, 20, 30))


func _open() -> void:
	game.hud.visible = false
	var k := 0
	for kind in SupplyConfig.KINDS:
		game.supplies.clear()
		var c: SupplyCrate = game.supplies.drop(Vector3(0, 0, 30))
		c.loot = SharedLoot.of(game.supplies.contents(kind))
		c.position.y = 1.0
		c.rotation.y = 0.0
		if k == 0:
			await _wait(14)
			await _shot("impacto", Vector3(-4, 1.7, 36), Vector3(0, 1, 30))
		await _wait(180)
		c.interact("open", player)
		await _wait(40)
		await _shot("abierta_%d" % k, c.global_position + Vector3(-0.9, 1.75, 1.5), c.global_position + Vector3(0, 0.4, 0))
		k += 1


func _loot() -> void:
	game.hud.visible = false
	var x := 0.0
	for e: Array in [["medkit", ""], ["ammo", "fusil"], ["ammo", "cartuchos"], ["ammo", "energia"], ["ammo", ""], ["plates", ""]]:
		var m := LootMesh.make(e[0], e[1])
		level.add_child(m)
		m.position = Vector3(x, 0.02, 30)
		m.rotation.y = 0.35
		x += 0.42
	await _shot("objetos", Vector3(1.05, 1.0, 31.7), Vector3(1.05, 0.1, 30))


func _first(name: String) -> void:
	player.camera.current = true
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/%s.jpg" % name, 0.92)
	RenderingServer.render_loop_enabled = false


func _medkit() -> void:
	_put(Vector3(0, 0.1, 22))
	player.yaw = PI
	await _wait(20)
	player.health = 40.0
	game.medkit.start()
	for t: int in [22, 50, 66, 88]:
		while game.medkit.time >= 0.0 and game.medkit.time < t / 60.0:
			await _wait(1)
		await _first("botiquin_%d" % t)


func _hud() -> void:
	_put(Vector3(0, 0.1, 14))
	player.yaw = PI
	await _wait(10)
	game.waves.left = 0.05
	await _wait(30)
	game.kit.plates = 3
	game.kit.medkits = 2
	player.health = 62.0
	game.supplies._pending.clear()
	game.supplies.fly(2)
	await _wait(60)
	await _first("hud_aviso")
	var w := player.weapons.weapon()
	w.reserve = 6
	w.stock = mini(w.stock, 2)
	await _wait(500)
	await _first("hud_cajas")


func _dbg() -> void:
	game.hud.visible = false
	var c: SupplyCrate = game.supplies.drop(Vector3(0, 0, 30))
	c.position.y = 1.0
	await _wait(14)
	var at := [Vector3(-4, 1.7, 36), Vector3(0, 1, 30)]
	c._smoke.visible = false
	await _shot("d_nosmoke", at[0], at[1])
	c._smoke.visible = true
	c._flare.visible = false
	await _shot("d_noflare", at[0], at[1])
	c._smoke.color_ramp = null
	await _shot("d_noramp", at[0], at[1])
