extends Node
## Captura el HUD en combate a la resolución de la ventana (para revisar distintas pantallas).
## xvfb-run godot --resolution 2400x1080 --path . res://tests/capture_hud.tscn -- nombre [estamina]

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var name: String = args[0] if args.size() > 0 else "hud"
	var stamina := float(args[1]) if args.size() > 1 else 45.0
	get_node("/root/Settings").reset_all()
	get_node("/root/Settings").values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	for i in 10:
		await get_tree().physics_frame
	var player: Player = main.player
	player.invulnerable = true
	for k in [["calavera", Vector3(-4, 4, -8)], ["desgarrador", Vector3(3, 0, -9)], ["verdugo", Vector3(-1, 0, -14)]]:
		main.arena.spawn(k[0], k[1]).global_position = k[1]
	main.arena.wave = 3
	main.arena.wave_started.emit(3)
	var s := get_tree().root.get_visible_rect().size
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = Vector2(s.x * 0.72, s.y * 0.55)
	e.pressed = true
	get_tree().root.push_input(e)
	var m := InputEventScreenTouch.new()
	m.index = 0
	m.position = main.hud.move_stick.center
	m.pressed = true
	get_tree().root.push_input(m)
	player.stamina = stamina
	for i in 40:
		await get_tree().physics_frame
	player.invulnerable = false
	player.take_damage(30.0, player.global_position + Vector3(3, 0, -2))
	player.stamina = stamina
	for i in 3:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/screens/hud_%s.png" % name))
	print("CAPTURA ", name, " ", s, " escala3d ", get_tree().root.scaling_3d_scale)
	get_tree().quit()
