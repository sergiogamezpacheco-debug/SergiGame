extends Node
## Capturas del menú del modo Zombis. Necesita Xvfb y --fixed-fps 60:
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1600x720 --path . res://tests/capture_zombies.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	RenderingServer.render_loop_enabled = false
	for i in 70:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	CrashReport.previous_unclean = false
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _shot("zombis_portada")
	menu.show_screen("zombies")
	await _shot("zombis_menu")
	for page: String in ["maps", "stats"]:
		menu.zombie_menu.show_page(page)
		await _shot("zombis_" + page)
	# La visita a la granja, con el jugador y su HUD: en el camino, dentro de la casa y rompiendo una ventana.
	menu.queue_free()
	ZombieMaps.current = "granja"
	var game: Node3D = load("res://zombie_explore.tscn").instantiate()
	get_tree().root.add_child(game)
	await _shot("granja_visita")
	for def: Array in [["granja_visita_casa", Vector3(-3.6, 0.35, 6.4), 58.0], ["granja_visita_escalera", Vector3(1.6, 4.05, -6.0), 200.0], ["granja_visita_puerta", Vector3(0.4, 0.35, 10.2), 0.0]]:
		game.player.global_position = def[1]
		game.player.yaw = deg_to_rad(def[2])
		await _shot(def[0])
	get_tree().quit()
