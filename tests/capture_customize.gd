extends Node
## Capturas del menú de personalización. Necesita Xvfb y --fixed-fps 60:
## SHOTS=a xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1600x720 --path . res://tests/capture_customize.tscn
## SHOTS: letras de las capturas (todas si está vacío). TAG: prefijo de los archivos.

const OUT := "res://build/screens/"
const SETS := {
	"ak47": {"mira": "holografica", "canon": "compensador", "culata": "culata_tactica", "cargador": "cargador_ampliado", "empunadura": "vertical"},
	"m16": {"mira": "telescopica", "canon": "silenciador", "culata": "culata_pesada", "cargador": "cargador_rapido", "empunadura": "angular"},
}
var menu: MainMenu
var screen: CustomizeScreen


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String, frames := 70) -> void:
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
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.values["progression"] = {"format": 1}      # con los fusiles ya comprados
	for id: String in WeaponRegistry.CONVENTIONAL:
		Progression._d()["weapons"][id] = 0
	Settings.values["show_fps"] = false
	MainMenu.scene_changer = func(_p: String) -> void: pass
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	screen = menu.customize_screen
	var ak: Rifle = screen.rifles[0]
	var m16: Rifle = screen.rifles[1]
	var want := OS.get_environment("SHOTS")
	menu.show_screen("arsenal")
	menu.select_weapon(menu._weapons.find(ak))
	if want == "" or "a" in want:
		await _shot("armamento")
	menu.show_screen("customize")
	if want == "" or "b" in want:
		await _shot("ak47_fabrica")
	ak.set_attachments(SETS["ak47"])
	screen.select_slot("canon")
	if want == "" or "c" in want:
		await _shot("ak47_completo")
	if want == "" or "d" in want:
		screen.select_accessory("silenciador")
		menu.bg.turn_weapon(Vector2(0.28, 0.1))
		menu.bg.zoom_weapon(0.75)
		await _shot("ak47_girado")
	menu.bg.reset_view()
	screen.select_rifle(m16)
	m16.set_attachments(SETS["m16"])
	screen.select_slot("mira")
	if want == "" or "e" in want:
		await _shot("m16_completo")
	if want == "" or "f" in want:
		screen.select_slot("cargador")
		menu.bg.turn_weapon(Vector2(-0.5, 0.12))
		await _shot("m16_girado")
	if want == "" or "g" in want:
		# La partida, con lo que se ha guardado en el menú.
		screen.save()
		Settings.set_loadout("ak47", SETS["ak47"])
		Settings.values["equipped_weapons"] = ["ak47", "m16"]
		menu.queue_free()
		await get_tree().process_frame
		var game := load("res://scripts/main.gd") as GDScript
		game.set("auto_start_combat", false)
		game.set("level_kind", "test")
		var main: Node = load("res://main.tscn").instantiate()
		get_tree().root.add_child(main)
		await _shot("partida_ak47")
		main.player.weapons.select(1)
		await _shot("partida_m16")
	# ARSENAL=scar,m4... cada una con una pieza por hueco, en la ranura SLOT (canon si no se dice).
	for id: String in OS.get_environment("ARSENAL").split(",", false):
		for r: Rifle in screen.rifles:
			if r.id == id:
				screen.select_rifle(r)
				menu.bg.reset_view()
				for s: String in RifleConfig.SLOTS:
					var o := AccessoryConfig.options(id, s)
					if not o.is_empty():
						r.attach(o[0])
				screen.select_slot(OS.get_environment("SLOT") if OS.has_environment("SLOT") else "canon")
				await _shot("personalizar_" + id)
	get_tree().quit()
