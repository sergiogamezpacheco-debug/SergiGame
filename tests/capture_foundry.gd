extends Node
## Capturas del mapa Fundición Ceniza-4 (Fase 6). Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_foundry.tscn

const OUT := "res://build/screens/"
var main: Node
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("CAPTURA ", name)


func _view(pos: Vector3, yaw_deg: float, pitch_deg: float, frames := 20) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw = deg_to_rad(yaw_deg)
	player.pitch = deg_to_rad(pitch_deg)
	player.add_look(0, 0)
	for i in frames:
		await get_tree().physics_frame
		player.velocity.x = 0
		player.velocity.z = 0


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["show_fps"] = false
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	player.invulnerable = true
	for i in 30:
		await get_tree().physics_frame
	await _shot("f6_01_inicio_muelle")
	await _view(Vector3(-42, 0.1, 10.4), 180, -12)
	await _shot("f6_02_esquirla")
	await _view(Vector3(-22, 2.7, 9), -90, -8)
	await _shot("f6_03_persianas")
	await _view(Vector3(-4, 0.1, 9), -90, -5)
	await _shot("f6_04_foso_wallrun")
	await _view(Vector3(-52, 4.1, -3), -135, -12)
	await _shot("f6_05_nave_desde_pasarela")
	await _view(Vector3(48, 0.3, -1), 0, 0)
	await _shot("f6_06_cinta")
	# Deslizamiento con la mano al suelo.
	await _view(Vector3(-50, 0.1, 6), -90, 0, 10)
	player.move_input = Vector2(0, 1)
	for i in 10:
		await get_tree().physics_frame
	player.start_slide()
	for i in 14:
		await get_tree().physics_frame
	await _shot("f6_07_deslizar_brazos")
	player.stop_slide()
	player.move_input = Vector2.ZERO
	# Wall-run en las paredes paralelas (pared a la izquierda).
	await _view(Vector3(-25.6, 0.1, -14.5), 0, 0, 10)
	player.move_input = Vector2(-0.45, 1).normalized()
	for i in 8:
		await get_tree().physics_frame
	player.request_jump()
	for i in 70:
		await get_tree().physics_frame
		if player.is_wall_running:
			break
	for i in 12:
		await get_tree().physics_frame
	print("wallrun=", player.is_wall_running)
	await _shot("f6_08_wallrun_brazos")
	player.move_input = Vector2.ZERO
	# Combate en la nave.
	await _view(Vector3(0, 0.1, -2), 0, 4)
	for k in [["calavera", Vector3(-6, 4, -16)], ["desgarrador", Vector3(4, 0, -16)], ["verdugo", Vector3(-2, 0, -36)], ["condenado", Vector3(8, 0, -20)], ["ejecutor", Vector3(-10, 0, -22)]]:
		main.arena.spawn(k[0], k[1]).global_position = k[1]
	player.weapons.select(1)
	for i in 30:
		await get_tree().physics_frame
	player.weapons.trigger_down()
	for i in 3:
		await get_tree().physics_frame
	await _shot("f6_09_combate_nave")
	player.weapons.trigger_up()
	get_tree().quit()
