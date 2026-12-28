extends "res://tests/capture_guns.gd"
## Capturas en primera persona de las armas del arsenal ampliado, de serie y con accesorios.
## GUN=usc,mp7 elige las armas. Mismo comando que capture_guns. Quedan en build/screens/arsenal_*.png.

const GUNS := ["usc", "mp7", "hk416", "scar", "ksg", "kral", "m4", "recortada", "echelon", "staccato"]


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	main.arena.stop()
	ctrl = player.weapons
	var ahead := -Vector3(sin(player.yaw), 0, cos(player.yaw))
	for d: Array in [[7.0, 0.8], [16.0, -2.0]]:
		var e: Enemy = main.arena.spawn("condenado", Vector3.ZERO)
		e.global_position = player.global_position + ahead * d[0] + ahead.cross(Vector3.UP) * d[1]
		e.max_health = 99999.0
		e.health = 99999.0
		e.set_physics_process(false)
	var guns: Array = Array(OS.get_environment("GUN").split(",")) if OS.has_environment("GUN") else GUNS
	for id: String in guns:
		await _gun(id)
	get_tree().quit()


func _gun(id: String) -> void:
	var w := WeaponRegistry.create(id) as Rifle
	w.prepare(ctrl)
	RifleModel.prepare_accessories(id)
	w.refill()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	await _frames(50)
	await _shot("arsenal_%s_1_reposo" % id)
	RenderingServer.render_loop_enabled = true
	ctrl.trigger_down()
	ctrl.trigger_up()
	await _frames(1)
	await _shot("arsenal_%s_2_fuego" % id)
	await _frames(50)
	w.mag = 0 if (w.stat("shell_time") if RifleConfig.uses(id, "shell_time") else 0.0) <= 0.0 else 2
	ctrl.reload()
	if (w.stat("shell_time") if RifleConfig.uses(id, "shell_time") else 0.0) > 0.0:
		await _frames(20)
	else:
		while RifleModel.phase(w.reload_progress(), true) < 0.4:
			await _frames(1)
	await _shot("arsenal_%s_3_recarga" % id)
	await _frames(240)
	# Una pieza de cada ranura: la primera y la última que admite.
	for pick in 2:
		w.detach_all()
		for slot: String in RifleConfig.SLOTS:
			var options := AccessoryConfig.options(id, slot)
			if not options.is_empty():
				w.attach(options[0] if pick == 0 else options[-1])
		w.refill()
		await _frames(50)
		await _shot("arsenal_%s_%d_cadera" % [id, 4 + pick * 2])
		if w.attachments.has("mira"):
			w.aim = 1.0
			w._raised = 0.6
			await _frames(25)
			await _shot("arsenal_%s_%d_mira" % [id, 5 + pick * 2])
			w._raised = 0.0
			await _frames(40)
