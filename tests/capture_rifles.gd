extends Node
## Capturas del AK-47 y el M16 en partida: en reposo, disparando, recarga paso a paso y modos de tiro.
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1280x720 --path . res://tests/capture_rifles.tscn
## ONLY=ak47, ONLY=m16 u ONLY=menu (ficha de cada uno en Armamento) para una sola parte. LEVEL=foundry (u otro) cambia de mapa. Quedan en build/screens/.

var player: Player
var ctrl: WeaponController


func _ready() -> void:
	_run.call_deferred()


## Mientras se espera no se dibuja: va mucho más rápido sin tarjeta gráfica. Necesita --fixed-fps.
## (Quitar si el juego pasa a usar partículas de GPU.)
func _frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = n - i <= 5
		await get_tree().physics_frame


func _run() -> void:
	var settings := get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	if OS.get_environment("ONLY") in ["", "menu"]:
		await _menu()
	if OS.get_environment("ONLY") == "menu":
		get_tree().quit()
		return
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	main.arena.stop()
	ctrl = player.weapons
	for pos in [Vector3(0.6, 0, -7), Vector3(3.5, 0, -9), Vector3(-2.5, 0, -6)]:
		var e: Enemy = main.arena.spawn("condenado", pos)
		e.global_position = pos
		e.max_health = 99999.0
		e.health = 99999.0
		e.set_physics_process(false)
	for id in ["ak47", "m16"]:
		if OS.has_environment("ONLY") and OS.get_environment("ONLY") != id:
			continue
		var w := WeaponRegistry.create(id) as Rifle
		w.prepare(ctrl)
		w.refill()
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.weapon_changed.emit(0)
		if not OS.has_environment("LEVEL"):
			player.global_position = Vector3(0, 0.05, 0)
		player.yaw = 0.0
		player.pitch = -0.05
		player.add_look(0, 0)
		await _frames(12)
		await _shot(id + "_0_sacar")
		await _frames(40)
		await _shot(id + "_1_reposo")
		ctrl.trigger_down()
		await _frames(10)
		while not w.model._flash.visible or w.model._flash_t < RifleModel.FLASH_TIME * 0.5:
			await _frames(1)
		await _shot(id + "_2_fuego")
		ctrl.trigger_up()
		await _frames(50)
		w.mag = 0
		w.start_reload()
		for t: float in [0.18, 0.33, 0.55, 0.68, 1.02, 1.12]:
			while w.reload_left > 0.0 and RifleModel.phase(w.reload_progress(), true) < t:
				await _frames(1)
			await _shot("%s_3_recarga_%03d" % [id, roundi(t * 100)])
		await _frames(60)
		player.move_input = Vector2(0, 1)
		await _frames(30)
		await _shot(id + "_4_corriendo")
		player.start_slide()
		await _frames(12)
		await _shot(id + "_5_deslizando")
		player.move_input = Vector2.ZERO
		await _frames(60)
	get_tree().quit()


func _menu() -> void:
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("arsenal")
	for id in ["ak47", "m16"]:
		menu.select_weapon(WeaponRegistry.ids().find(id))
		await _frames(100)
		await _shot("menu_" + id)
	menu.queue_free()
	await _frames(5)


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/screens/%s.png" % shot_name))
