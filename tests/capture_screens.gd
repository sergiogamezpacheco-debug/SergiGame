extends Node
## Genera capturas de la demo para revisar el HUD (necesita GPU o Xvfb, no funciona en headless).
## Ejecutar:  godot --path . --resolution 1280x720 res://tests/capture_screens.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	get_tree().root.push_input(e)


func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	get_tree().root.push_input(e)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var settings = get_node("/root/Settings")
	settings.reset_all()
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	for i in 30:
		await get_tree().process_frame
	await _shot("01_tutorial")
	main.tutorial.skip()
	var hud: Hud = main.hud
	var c := hud.move_stick.center
	_touch(0, c, true)
	_drag(0, c + Vector2(40, -70))
	_touch(1, Vector2(900, 420), true)
	_drag(1, Vector2(930, 410))
	_touch(3, hud.wheel.center, true)
	var dir := (hud.wheel.slot_position(2) - hud.wheel.wheel_center).normalized() * hud.wheel.wheel_radius() * 0.6
	_drag(3, hud.wheel.center + dir)
	for i in 10:
		await get_tree().process_frame
	await _shot("02_combo_rueda")
	_touch(3, hud.wheel.center + dir, false)
	_touch(0, c, false)
	_touch(1, Vector2(930, 410), false)
	for i in 5:
		await get_tree().process_frame
	# Carrera por paredes con disparo.
	var player: Player = main.player
	player.global_position = Vector3(-20.8, 0.05, -5)
	player.yaw = -0.5
	player.add_look(0, 0)
	for i in 20:
		await get_tree().physics_frame
	var r := hud.move_stick.radius()
	_touch(0, c, true)
	_drag(0, c + Vector2(-0.45, -0.9).normalized() * r)
	_touch(2, hud.jump_button.center, true)
	await get_tree().physics_frame
	_touch(2, hud.jump_button.center, false)
	for i in 30:
		await get_tree().physics_frame
		if player.is_wall_running:
			break
	_touch(1, Vector2(900, 420), true)
	for i in 25:
		await get_tree().physics_frame
	await _shot("05_carrera_paredes")
	_touch(1, Vector2(900, 420), false)
	_touch(0, c, false)
	for i in 5:
		await get_tree().process_frame
	hud.open_settings()
	for i in 5:
		await get_tree().process_frame
	await _shot("03_ajustes")
	hud.open_editor()
	hud.router.select(hud.jump_button)
	for i in 5:
		await get_tree().process_frame
	await _shot("04_editor")
	get_tree().quit()
