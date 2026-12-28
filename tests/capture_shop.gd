extends Node
## Capturas de la tienda. Necesita Xvfb y --fixed-fps 60:
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1600x720 --path . res://tests/capture_shop.tscn
## SHOTS: letras de las capturas (todas si está vacío). TAG: prefijo de los archivos.

const OUT := "res://build/screens/"
var menu: MainMenu
var shop: ShopScreen


func _ready() -> void:
	_run.call_deferred()


func _shot(letter: String, name: String, frames := 70) -> void:
	var want := OS.get_environment("SHOTS")
	if want != "" and not letter in want:
		return
	# Mientras espera no dibuja (no hay partículas de GPU): así tarda una fracción.
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + OS.get_environment("TAG") + name + ".png"))
	print("CAPTURA ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(_p: String) -> void: pass
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	shop = menu.shop_screen
	Progression.add_mana(1300)
	await _shot("a", "portada", 100)
	menu.show_screen("shop")
	await _shot("b", "normales")
	# ARSENAL=scar,m4... fichas de esas armas.
	for id: String in OS.get_environment("ARSENAL").split(",", false):
		shop.select(id)
		await _shot("b", "tienda_" + id)
	shop._ask()
	await _shot("c", "confirmar")
	ConfirmDialog.close_in(menu.ui)
	shop._pay("weapons", "ak47")
	await _shot("d", "comprada", 20)
	shop.show_tab("legendary")
	for id: String in shop.items("legendary"):
		shop.select(id)
		await _shot("e", "legendaria_" + id)
	shop.select("katana")
	shop.act()
	await _shot("f", "sin_mana")
	ConfirmDialog.close_in(menu.ui)
	shop.show_tab("cosmetics")
	await _shot("g", "cosmeticos_ak47")
	Progression.buy_item("cosmetics", "prueba_ak47_rojo")
	Progression.equip_cosmetic("ak47", "prueba_ak47_rojo")
	shop.select("prueba_m16_arena")
	await _shot("h", "cosmeticos_m16")
	menu.show_screen("arsenal")
	menu.select_weapon(WeaponRegistry.ids().find("m16"))
	await _shot("i", "armamento_m16")
	menu.select_weapon(WeaponRegistry.ids().find("ak47"))
	await _shot("j", "armamento_ak47")
	get_tree().quit()
