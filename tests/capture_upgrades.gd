extends Node
## Capturas de la pantalla de mejoras. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1600x720 --path . res://tests/capture_upgrades.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 25:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var size := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "mejoras_%d_%s.png" % [size.x, name]))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Progression.new_game()
	Progression.add_mana(1500)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("upgrades")
	for id in ["health", "health", "move_speed", "slide_speed", "armor"]:
		Progression.buy_upgrade(id)
	var s := menu.upgrades_screen
	await _shot("lista")
	s.show_tree(true)
	await _shot("arbol")
	s.pick("melee_core")
	(s.tree.get_parent() as ScrollContainer).scroll_vertical = 100000
	await _shot("arbol_abajo")
	s.show_in_list("health_core")
	await _shot("bloqueada")
	(s.find_child("reset", true, false) as Button).pressed.emit()
	await _shot("reinicio")
	Progression.new_game()
	get_tree().quit()
