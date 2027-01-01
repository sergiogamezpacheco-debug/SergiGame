extends "res://tests/capture_guns.gd"
## Capturas de la KRISS Vector (disparo, recarga, inspección) y de la mirilla Smile apuntando.
## Mismo comando que capture_guns. PARTES=vector,smile,mapa elige. Quedan en build/screens/vector_*.png y smile_*.png.

const SMILE := ["vector", "ak47", "m16", "m4", "pistola", "echelon"]


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens/"))
	var parts := OS.get_environment("PARTES").split(",", false)
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	ctrl = player.weapons
	if parts.is_empty() or "mapa" in parts:
		await _hold("vector", {"mira": "smile"})
		await _shot("mapa_" + game.level_kind)
	if main.arena:
		main.arena.stop()
	if parts.is_empty() or "vector" in parts:
		var w := await _hold("vector", {})
		await _shot("vector_1_reposo")
		ctrl.trigger_down()
		ctrl.trigger_up()
		await _frames(1)
		await _shot("vector_2_fuego")
		await _frames(50)
		w.mag = 0
		ctrl.reload()
		for at: Array in [[0.34, "3_cargador_fuera"], [0.60, "4_cargador_dentro"], [1.09, "5_monta"]]:
			while RifleModel.phase(w.reload_progress(), true) < at[0]:
				await _frames(1)
			await _shot("vector_" + at[1])
		await _frames(80)
		ctrl.inspect()
		for at: Array in [[0.28, "6_mira_izquierda"], [0.54, "7_mira_recamara"], [0.84, "8_mira_derecha"]]:
			while (w.model as VectorModel)._look < at[0]:
				await _frames(1)
			await _shot("vector_" + at[1])
	if parts.is_empty() or "smile" in parts:
		for id: String in SMILE:
			await _hold(id, {"mira": "smile"})
			ctrl.aiming = true
			await _frames(40)
			await _shot("smile_" + id)
			ctrl.aiming = false
	get_tree().quit()


func _hold(id: String, attached: Dictionary) -> Rifle:
	var w := WeaponRegistry.create(id) as Rifle
	w.set_attachments(attached)
	w.prepare(ctrl)
	w.refill()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	await _frames(60)
	return w
