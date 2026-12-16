extends Node
## Capturas de las armas nuevas en primera persona, en partida (con su HUD de munición).
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_weapons.tscn

const IDS := ["voltaico", "revolver", "escopeta", "clavadora", "rifle", "lanzador", "plasma", "espada", "puno", "sierra", "guantelete"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	for i in 10:
		await get_tree().physics_frame
	var player: Player = main.player
	player.invulnerable = true
	main.arena.stop()
	var e: Enemy = main.arena.spawn("condenado", Vector3(0.5, 0, -7))
	e.global_position = Vector3(0.5, 0, -7)
	e.set_physics_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	var ctrl := player.weapons
	for id in IDS:
		var w := WeaponRegistry.create(id)
		w.refill()
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.weapon_changed.emit(0)
		player.global_position = Vector3(0, 0.05, 0)
		player.yaw = 0.0
		player.pitch = -0.05
		player.add_look(0, 0)
		for i in 30:
			await get_tree().physics_frame
		# Dispara (o ataca) y captura en mitad del efecto.
		ctrl.trigger_down()
		var hold := 1 if id == "voltaico" else 70 if id in ["rifle", "plasma", "clavadora", "sierra"] else 4
		for i in hold:
			await get_tree().physics_frame
		if id != "rifle":
			ctrl.trigger_up()
		for i in 3:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/screens/arma_%s.png" % id))
		ctrl.trigger_up()
		print("CAPTURA ", id)
	get_tree().quit()
