extends Node
## Capturas del menú principal, personaje, arsenal, configuración y pausa. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_menu.tscn

const OUT := "res://build/screens/"
const MainScript := preload("res://scripts/main.gd")
var menu: MainMenu


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("CAPTURA ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var settings := get_node("/root/Settings")
	settings.values["tutorial_done"] = true
	settings.values["favorite_weapons"] = ["voltaico"]
	MainMenu.scene_changer = func(_p: String) -> void: pass
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	if OS.get_environment("ONLY") == "personaje":
		menu.show_screen("character")
		await _shot("m9_personaje", 90)
		for p in ["slide", "hurt"]:
			menu._pose(p)
			await _shot("m9_personaje_" + p, 14)
		get_tree().quit()
		return
	await _shot("m9_portada", 90)
	menu.show_screen("levels")
	await _shot("m9_niveles")
	menu.show_screen("character")
	menu.bg.model_yaw = PI + 0.5
	await _shot("m9_personaje", 90)
	menu.show_screen("arsenal")
	await _shot("m9_arsenal", 90)
	menu.show_screen("settings")
	await _shot("m9_configuracion")
	menu.settings_screen.show_tab(1)
	await _shot("m9_config_controles", 5)
	menu.queue_free()
	await get_tree().process_frame
	MainScript.auto_start_combat = false
	MainScript.level_kind = "foundry"
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _shot("m9_partida", 60)
	main.hud.open_pause()
	await _shot("m9_pausa", 10)
	get_tree().paused = false
	get_tree().quit()
