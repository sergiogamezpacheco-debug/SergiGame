extends Node
## Capturas de los menús de la progresión. Necesita Xvfb; se lanza con varias resoluciones para ver
## cómo se adaptan:
## xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --resolution 1280x576 --path . res://tests/capture_progression_menus.tscn

const OUT := "res://build/screens/"
var menu: MainMenu


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, frames := 25) -> void:
	# Solo se dibujan los últimos fotogramas (necesita --fixed-fps; quitar si el menú usa partículas de GPU).
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path("%sf7_%dx%d_%s.png" % [OUT, im.get_width(), im.get_height(), name]))
	print("CAPTURA ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Progression.new_game()
	Settings.values["tutorial_done"] = true
	Settings.values["campaign_progress"] = {"nivel1": {"done": true}, "nivel2": {"done": true}, "nivel3": {"done": true}}
	Settings.values["grandullon_defeated"] = true
	Progression.add_mana(4200)
	for level in ["nivel1", "nivel2"]:
		Progression.discover_secret(RewardConfig.secrets[level][0]["id"])
	for id in ["health", "health", "armor", "move_speed"]:
		Progression.buy_upgrade(id)
	for i in 3:
		Progression.buy_weapon_upgrade("voltaico", "damage")
	MainMenu.scene_changer = func(_p: String) -> void: pass
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _shot("portada", 90)
	menu.ask_new_game()
	await _shot("nueva_partida")
	menu.go_back()
	menu.show_screen("upgrades")
	await _shot("mejoras")
	menu.upgrades_screen.show_tree(true)
	menu.upgrades_screen.pick("health")
	await _shot("arbol")
	menu.upgrades_screen.pick("energy_on_kill")
	(menu.upgrades_screen.tree.get_parent() as ScrollContainer).ensure_control_visible.call_deferred(menu.upgrades_screen.tree.nodes["ability_haste"])
	await _shot("arbol_energia")
	menu.upgrades_screen.show_tree(false)
	menu.upgrades_screen.show_category("energy")
	await _shot("energia")
	menu.show_screen("abilities")
	await _shot("habilidades")
	menu.show_screen("arsenal")
	menu.show_weapon_upgrades(true)
	await _shot("armamento", 60)
	menu.show_screen("collection")
	for t: Array in CollectionScreen.TABS:
		menu.collection_screen.show_tab(t[0])
		await _shot("coleccion_" + t[0])
	menu.show_screen("character")
	await _shot("personaje")
	get_tree().quit()
