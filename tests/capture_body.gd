extends Node
## Capturas en primera persona del cuerpo, los brazos y el aceite del protagonista, en Ceniza-4:
## xvfb-run godot --fixed-fps 60 --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_body.tscn

const OUT := "res://build/screens/"
var main: Node
var player: Player


func _ready() -> void:
	_run.call_deferred()


## Avanza sin dibujar (necesita --fixed-fps 60) y dibuja solo los últimos fotogramas.
func _frames(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await get_tree().physics_frame


func _shot(name: String, frames := 2) -> void:
	RenderingServer.render_loop_enabled = true
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("CAPTURA ", name)


func _place(pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	player.respawn()
	player.global_position = pos
	player.move_input = Vector2.ZERO
	player.yaw = deg_to_rad(yaw_deg)
	player.pitch = deg_to_rad(pitch_deg)
	player.add_look(0, 0)
	await _frames(30)


func _look(pitch_deg: float) -> void:
	player.pitch = deg_to_rad(pitch_deg)
	player.add_look(0, 0)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["show_fps"] = false
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "foundry"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	await _frames(20)
	# Sin interfaz se ven las piernas; HUD=1 la deja puesta.
	if OS.get_environment("HUD") == "":
		main.hud.visible = false
	for i in player.weapons.count():
		if not player.weapons.weapons[i].two_handed:
			player.weapons.select(i)
			break
	await _place(Vector3(-50, 0.1, 6), -90, 0)
	await _shot("cuerpo_01_frente")
	_look(-65)
	await _shot("cuerpo_02_abajo")
	_look(-50)
	player.move_input = Vector2(0, 1)
	await _frames(26)
	await _shot("cuerpo_03_correr")
	await _place(Vector3(-50, 0.1, 6), -90, -12)
	player.move_input = Vector2(0, 1)
	await _frames(14)
	player.start_slide()
	await _frames(16)
	await _shot("cuerpo_04_deslizar")
	await _place(Vector3(-50, 0.1, 6), -90, -40)
	player.move_input = Vector2(0, 1)
	await _frames(10)
	player.request_jump()
	await _frames(12)
	await _shot("cuerpo_05_salto")
	player.global_position.y += 9.0
	await _frames(36)
	await _shot("cuerpo_06_caida")
	await _place(Vector3(-42, 0.1, 9.6), 180, 2)
	await _shot("cuerpo_07_pedestal")
	await _place(Vector3(-50, 0.1, 6), -90, -10)
	player.take_damage(35.0, player.global_position + Vector3(3, 0, 3))
	await _frames(8)
	await _shot("cuerpo_08_golpe")
	player.take_damage(45.0, player.global_position + Vector3(3, 0, -3))
	_look(-30)
	await _frames(50)
	await _shot("cuerpo_09_malherido")
	get_tree().quit()
