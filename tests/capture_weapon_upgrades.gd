extends Node
## Capturas de las mejoras de armas: la pantalla y el aspecto de cada arma por etapas. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1600x720 --path . res://tests/capture_weapon_upgrades.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 25:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var size := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "armas_%d_%s.png" % [size.x, name]))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Progression.new_game()
	Progression.add_mana(900)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("arsenal")
	await _shot("ficha")
	menu.show_weapon_upgrades(true)
	for id in ["damage", "damage", "chain"]:
		Progression.buy_weapon_upgrade("voltaico", id)
	await _shot("mejoras")
	menu._detail_scroll.scroll_vertical = 100000
	await _shot("mejoras_abajo")
	# Cada arma, sin mejoras y con todas.
	menu.bg.set_process(false)
	menu.ui.visible = false
	for full in [false, true]:
		for w in menu._weapons:
			for id: String in ProgressionCatalog.weapon_upgrades[w.id]:
				Progression.set_weapon_upgrade_level(w.id, id, ProgressionCatalog.max_level(ProgressionCatalog.weapon_upgrade(w.id, id)) if full else 0)
			for i in 2:
				await get_tree().process_frame   # deja pasar el refresco de la pantalla
			menu.bg.show_weapon(w)
			menu.bg.weapon_root.rotation.y = PI * 0.5 + 0.5
			await _shot("%s_%d" % [w.id, int(full)])
	Progression.new_game()
	get_tree().quit()
