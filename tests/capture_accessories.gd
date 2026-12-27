extends Node
## Capturas de los accesorios del AK-47 y el M16. Quedan en build/screens/accesorios_*.png.
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1600x900 --path . res://tests/capture_accessories.tscn
## GUN=ak47|m16 para una sola arma. VIEW=estudio (todos los accesorios, de lado), combos o juego (primera
## persona, en la cadera y apuntando). LEVEL=nivel1 (u otro) cambia de mapa.

const SETS := {
	"asalto": ["punto_rojo", "compensador", "culata_tactica", "cargador_rapido", "angular"],
	"apoyo": ["holografica", "silenciador", "culata_pesada", "cargador_ampliado", "vertical"],
	"tirador": ["telescopica", "canon_precision", "culata_ligera", "cargador_ampliado", "precision"],
}

var guns: Array


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	guns = [OS.get_environment("GUN")] if OS.has_environment("GUN") else ["ak47", "m16"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	var view := OS.get_environment("VIEW")
	if view != "juego":
		await _studio(view)
	if view in ["", "juego"]:
		await _game()
	get_tree().quit()


func _studio(view: String) -> void:
	var root := Node3D.new()
	get_tree().root.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.64, 0.67)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.35
	root.add_child(env)
	for a in [Vector3(-50, -50, 0), Vector3(-20, -130, 0)]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = a
		l.light_energy = 1.1
		root.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true
	for gun: String in guns:
		if view in ["", "estudio"]:
			var cells := []
			for slot: String in ["mira", "canon", "culata", "cargador", "empunadura"]:
				for id: String in AccessoryConfig.options(gun, slot):
					cells.append([AccessoryConfig.LIST[id]["name"], [id]])
			for left in [false, true]:
				await _grid(root, cam, gun, cells, 3, left, "accesorios_%s_%s" % [gun, "izquierda" if left else "derecha"])
		if view in ["", "combos"]:
			var cells := [["De fábrica", []]]
			for s: String in SETS:
				cells.append([s.capitalize(), SETS[s]])
			await _grid(root, cam, gun, cells, 2, false, "accesorios_%s_combinaciones" % gun)
	root.queue_free()
	await get_tree().process_frame


func _grid(root: Node3D, cam: Camera3D, gun: String, cells: Array, cols: int, left: bool, file: String) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var step := Vector2(1.22, 0.46) if cols == 3 else Vector2(1.3, 0.62)
	var rows := ceili(cells.size() / float(cols))
	for i in cells.size():
		var w := WeaponRegistry.create(gun) as Rifle
		for id: String in cells[i][1]:
			w.attach(id)
		var spot := Node3D.new()
		holder.add_child(spot)
		# Vista desde la derecha (+X) o la izquierda: el ancho de la pantalla es el eje Z del arma.
		var side := -1.0 if left else 1.0
		var col := (i % cols) - (cols - 1) * 0.5
		var row := (rows - 1) * 0.5 - floorf(i / float(cols))
		spot.position = Vector3(0, row * step.y, -col * step.x * side + 0.2)
		w.build_view_model(spot)
		var label := Label3D.new()
		label.text = cells[i][0]
		label.font_size = 64
		label.pixel_size = 0.0007
		label.modulate = Color(0.08, 0.08, 0.1)
		label.outline_size = 0
		label.rotation.y = PI * 0.5 * side
		label.position = Vector3(0, 0.2, -0.2)
		spot.add_child(label)
	cam.size = maxf(rows * step.y, cols * step.x * 9.0 / 16.0)   # capturas de 16:9
	cam.position = Vector3(-3.0 if left else 3.0, 0, 0)
	cam.rotation = Vector3(0, -PI * 0.5 if left else PI * 0.5, 0)
	for i in 4:
		await get_tree().process_frame
	await _shot(file)
	holder.free()


## Mientras se espera no se dibuja: va mucho más rápido sin tarjeta gráfica. Necesita --fixed-fps.
func _frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = n - i <= 3
		await get_tree().physics_frame


func _game() -> void:
	var settings := get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	var player: Player = main.player
	player.invulnerable = true
	main.arena.stop()
	var ctrl := player.weapons
	var at := player.global_position
	for pos: Vector3 in [Vector3(0.6, 0, -9), Vector3(-1.5, 0, -22)]:
		var e: Enemy = main.arena.spawn("condenado", at + pos)
		e.global_position = at + pos
		e.max_health = 99999.0
		e.health = 99999.0
		e.set_physics_process(false)
	for gun: String in guns:
		var w := WeaponRegistry.create(gun) as Rifle
		w.prepare(ctrl)
		RifleModel.prepare_accessories(gun)
		w.refill()
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.weapon_changed.emit(0)
		player.yaw = 0.0
		player.pitch = 0.0
		player.add_look(0, 0)
		await _frames(30)
		for s: String in SETS:
			w.detach_all()
			for id: String in SETS[s]:
				w.attach(id)
			w.refill()
			await _frames(40)
			await _shot("accesorios_%s_juego_%s_cadera" % [gun, s])
			w.aim = 1.0
			w._raised = 0.6
			await _frames(25)
			await _shot("accesorios_%s_juego_%s_mira" % [gun, s])
			w._raised = 0.0
			await _frames(40)
	main.queue_free()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/screens/%s.png" % shot_name))
