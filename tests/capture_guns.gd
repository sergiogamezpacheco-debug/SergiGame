extends "res://tests/capture_rifles.gd"
## Capturas de la pistola pesada, la escopeta y la skin Angry Shark, en los menús y en partida.
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1600x720 --path . res://tests/capture_guns.tscn
## ONLY=menu, ONLY=pistola u ONLY=escopeta para una sola parte. LEVEL=nivel1 (u otro) cambia de mapa. Quedan en build/screens/.

static var SHARK := OS.get_environment("SKIN") if OS.has_environment("SKIN") else "angry_shark"


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	var only := OS.get_environment("ONLY")
	if only in ["", "menu"]:
		await _menus()
	Progression.add_mana(9000)
	Progression.buy_item("cosmetics", SHARK)
	Progression.equip_cosmetic("personaje", SHARK)
	for id: String in ["pistola", "escopeta"]:
		if only in ["", id]:
			await _play(id)
	get_tree().quit()


func _menus() -> void:
	Progression.add_mana(2400)
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	for id: String in ["pistola", "escopeta", SHARK].slice(2 if OS.has_environment("SKIN") else 0):
		menu.open_shop(id)
		await _frames(100)
		await _shot("tienda_" + id)
	menu.bg.turn_weapon(Vector2(0.72, 0))
	await _frames(30)
	await _shot("tienda_%s_espalda" % SHARK)
	Progression.buy_item("cosmetics", SHARK)
	Progression.equip_cosmetic("personaje", SHARK)
	menu.show_screen("character")
	await _frames(100)
	await _shot("personaje_" + SHARK)
	for id: String in ["pistola", "escopeta"]:
		Progression.buy_item("weapons", id)
		menu.show_screen("arsenal")
		menu.select_weapon(WeaponRegistry.ids().find(id))
		await _frames(100)
		await _shot("armamento_" + id)
	menu.queue_free()
	await _frames(5)


func _play(id: String) -> void:
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	main.arena.stop()
	ctrl = player.weapons
	if not OS.has_environment("LEVEL"):
		player.global_position = Vector3(0, 0.05, 0)
		player.yaw = 0.0
	player.pitch = -0.05
	player.add_look(0, 0)
	var ahead := -Vector3(sin(player.yaw), 0, cos(player.yaw))
	for d: Array in [[4.5, 0.4], [8.0, -2.0]]:
		var e: Enemy = main.arena.spawn("condenado", Vector3.ZERO)
		e.global_position = player.global_position + ahead * d[0] + ahead.cross(Vector3.UP) * d[1]
		e.max_health = 99999.0
		e.health = 99999.0
		e.set_physics_process(false)
	var w := WeaponRegistry.create(id) as Rifle
	w.prepare(ctrl)
	w.refill()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	await _frames(50)
	await _shot(id + "_1_reposo")
	RenderingServer.render_loop_enabled = true
	ctrl.trigger_down()
	ctrl.trigger_up()
	await _frames(1)
	await _shot(id + "_2_fuego")
	if id == "escopeta":
		await _frames(20)
		await _shot(id + "_3_corredera")
		await _frames(60)
		w.mag = 2
		ctrl.reload()
		await _frames(18)
		await _shot(id + "_4_cartucho")
	else:
		await _frames(40)
		w.mag = 0
		ctrl.reload()
		while RifleModel.phase(w.reload_progress(), true) < 0.55:
			await _frames(1)
		await _shot(id + "_4_recarga")
	await _frames(90)
	player.move_input = Vector2(0, 1)
	await _frames(20)
	player.start_slide()
	await _frames(12)
	await _shot(id + "_5_deslizando")
	main.queue_free()
	await _frames(5)
