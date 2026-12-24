extends Node
## Capturas de las habilidades: menú, árbol y partida. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1600x720 --path . res://tests/capture_abilities.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, frames := 25) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var size := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "habilidades_%d_%s.png" % [size.x, name]))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.new_game()
	Progression.add_mana(5000)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	for id in ["test_unlock_heal", "test_unlock_pulse", "test_pulse_power", "energy_max", "test_unlock_passive"]:
		Progression.buy_upgrade(id)
	Progression.equip_active(0, "test_heal")
	menu.show_screen("abilities")
	await _shot("menu")
	Progression.equip_active(1, "test_pulse")
	menu.show_screen("upgrades")
	menu.upgrades_screen.show_tree(true)
	(menu.upgrades_screen.tree.get_parent() as ScrollContainer).scroll_vertical = 100000
	await _shot("arbol")
	menu.queue_free()
	await get_tree().process_frame
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = "foundry"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _shot("partida")
	main.player.health = 40.0
	main.abilities.use(0)
	for i in 3:
		main.abilities.use(1)
	Progression.use_energy(Progression.energy() - 12.0)
	main.abilities._uses[1] = 1
	main.abilities.use(1)
	await _shot("gastada", 4)
	Progression.new_game()
	get_tree().quit()
