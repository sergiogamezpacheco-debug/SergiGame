extends Node
## Capturas del arsenal oficial en primera persona, en partida (con su HUD): en reposo y en acción.
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_weapons.tscn

const IDS := ["voltaico", "katana", "misiles", "minigun", "cola", "matadora", "infierno", "hojas"]
## Fotogramas con el gatillo apoyado antes de la captura en acción.
const HOLD := {"voltaico": 1, "katana": 9, "misiles": 1, "minigun": 60, "cola": 30, "matadora": 1, "infierno": 1, "hojas": 4}
const AFTER := {"voltaico": 3, "katana": 0, "misiles": 14, "minigun": 0, "cola": 0, "matadora": 2, "infierno": 12, "hojas": 0}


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
	for pos in [Vector3(0.5, 0, -7), Vector3(3.5, 0, -9), Vector3(-2.5, 0, -6)]:
		var e: Enemy = main.arena.spawn("condenado", pos)
		e.global_position = pos
		e.max_health = 99999.0
		e.health = 99999.0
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
		player.stamina = Player.STAMINA_MAX
		player.add_look(0, 0)
		for i in 30:
			await get_tree().physics_frame
		await _shot("arma_%s_0" % id)
		ctrl.trigger_down()
		for i in HOLD[id]:
			await get_tree().physics_frame
		if id != "minigun" and id != "cola" and id != "katana":
			ctrl.trigger_up()
		for i in AFTER[id]:
			await get_tree().physics_frame
		await _shot("arma_%s_1" % id)
		ctrl.trigger_up()
		# Especiales: motosierra de la Matadora y púas de las Hojas.
		if id == "matadora":
			ctrl.special()
			for i in 12:
				await get_tree().physics_frame
			await _shot("arma_matadora_2")
			for i in 30:
				await get_tree().physics_frame
			ctrl.trigger_down()
			for i in 20:
				await get_tree().physics_frame
			await _shot("arma_matadora_3")
			ctrl.trigger_up()
		if id == "hojas":
			ctrl.special()
			for i in 8:
				await get_tree().physics_frame
			await _shot("arma_hojas_2")
		# Deja terminar los efectos (llamarada, explosiones) antes de cambiar de arma.
		for i in 45:
			await get_tree().physics_frame
		print("CAPTURA ", id)
	get_tree().quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/screens/%s.png" % name))
