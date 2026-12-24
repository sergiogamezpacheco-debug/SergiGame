extends Node
## Capturas de la pantalla provisional de mejoras. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1600x720 --path . res://tests/capture_upgrades.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Progression.new_game()
	Progression.add_mana(900)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("upgrades")
	Progression.buy_upgrade("health")
	Progression.buy_upgrade("move_speed")
	for cat in ["survival", "mobility", "energy"]:
		menu.upgrades_screen.show_category(cat)
		for i in 50:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "mejoras_" + cat + ".png"))
	get_tree().quit()
