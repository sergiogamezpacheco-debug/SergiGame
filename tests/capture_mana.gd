extends Node
## Capturas del Maná. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 --path . res://tests/capture_mana.tscn

const OUT := "res://build/screens/"


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	var main_script := load("res://scripts/main.gd")
	main_script.auto_start_combat = false
	main_script.keyboard_debug = false
	main_script.level_kind = "foundry"
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	var player: Player = main.player
	player.invulnerable = true
	player.global_position = Vector3(-49, 0.1, -22)
	player.yaw = deg_to_rad(65)
	player.pitch = deg_to_rad(-8)
	player.add_look(0, 0)
	for i in 50:
		await get_tree().physics_frame
	await _shot("mana_1_contenedores")
	var boxes: Array = main.mana_drops.get_children().filter(func(n: Node) -> bool: return n is ManaContainer)
	player.weapons.damage_hit({"collider": boxes[0], "position": boxes[0].global_position + Vector3(0.4, 0.6, 0), "normal": Vector3.RIGHT}, 1.0)
	for i in 14:
		await get_tree().process_frame
	await _shot("mana_2_salto")
	for i in 60:
		await get_tree().process_frame
	await _shot("mana_3_despues")
	player.yaw = deg_to_rad(0)
	player.global_position = Vector3(-40, 0.1, -14)
	player.add_look(0, 0)
	for k in [["verdugo", Vector3(-43, 0, -24)], ["condenado", Vector3(-38, 0, -25)], ["juggernaut", Vector3(-40, 0, -29)]]:
		main.arena.spawn(k[0], k[1]).global_position = k[1]
	for i in 6:
		await get_tree().physics_frame
	for e in main.arena.alive_enemies.duplicate():
		e.apply_damage(99999.0, e.global_position, -1)
	for i in 16:
		await get_tree().process_frame
	await _shot("mana_4_muertes")
	for i in 14:
		await get_tree().process_frame
	await _shot("mana_5_vuelo")
	for i in 12:
		await get_tree().process_frame
	await _shot("mana_6_recogida")
	get_tree().quit()
