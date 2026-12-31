extends "res://tests/guns_test.gd"
## Pruebas del sprint, el botón de recarga y el contador de munición, con toques en los botones de verdad.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/sprint_ammo_test.tscn   (ONLY=sprint,reload,ammo,layout,zombies)


func _run() -> void:
	get_tree().root.size = Vector2i(1600, 720)
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = "test"
	game.keyboard_debug = false
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	await _start_game()
	var only := OS.get_environment("ONLY")
	for t in ["sprint", "reload", "ammo", "layout", "zombies"]:
		if only == "" or t in only.split(","):
			await call("test_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


## Un dedo aparte del de _touch.
func _finger(i: int, at: Vector2, down: bool) -> void:
	main.hud.router.handle_touch(i, at, down)


func test_sprint() -> void:
	await _equip(["pistola"])
	var b: SprintButton = main.hud.sprint_button
	var stick: MoveStick = main.hud.move_stick
	player.respawn()
	player.velocity = Vector3.ZERO
	await _frames(5)
	_finger(1, b.center, true)
	await _frames(20)
	check(not player.is_sprinting and player.stamina == 100.0, "Sprint: parado no corre ni gasta")
	_finger(1, b.center, false)
	_finger(0, stick.center, true)
	main.hud.router.handle_drag(0, stick.center + Vector2(stick.radius(), 0), Vector2.ZERO)
	await _frames(15)
	check(absf(_speed() - player.walk_speed()) < 0.1 and player.stamina == 100.0, "Sprint: sin el botón, velocidad normal", "%.2f" % _speed())
	_finger(1, b.center, true)
	await _frames(15)
	check(player.is_sprinting and absf(_speed() - 12.0) < 0.1, "Sprint: con el botón, 12 m/s a la vez que el joystick", "%.2f" % _speed())
	_finger(1, b.center, false)
	await _frames(15)
	check(not player.is_sprinting and absf(_speed() - player.walk_speed()) < 0.1, "Sprint: al soltar vuelve a la velocidad normal", "%.2f" % _speed())
	# Duración, con la barra llena y en círculos para no chocar con nada.
	player.stamina = 100.0
	_finger(1, b.center, true)
	var n := 0
	await _frames(1)
	while player.is_sprinting and n < 600:
		n += 1
		if n % 20 == 0:
			player.global_position = player.spawn_point
		await _frames(1)
	check(absf(n / 60.0 - 4.5) < 0.05, "Sprint: la barra llena dura 4,50 s", "%.2f s" % (n / 60.0))
	await _frames(20)
	check(not player.is_sprinting and absf(_speed() - player.walk_speed()) < 0.1, "Sprint: agotado se apaga aunque siga pulsado", "%.2f" % _speed())
	player.stamina = 0.0
	n = 0
	while player.stamina < 100.0 and n < 600:
		n += 1
		if n % 20 == 0:
			player.global_position = player.spawn_point
		await _frames(1)
	check(absf(n / 60.0 - float(Settings.get_value("stamina_regen_time"))) < 0.05 and not player.is_sprinting, "Estamina: se recupera al ritmo de siempre y no vuelve a correr solo", "%.2f s" % (n / 60.0))
	_finger(1, b.center, false)
	_finger(1, b.center, true)
	await _frames(3)
	check(player.is_sprinting, "Sprint: soltando y pulsando vuelve a correr")
	main.hud.router.release_all()
	await _frames(3)
	check(not player.sprint_held and not player.is_sprinting, "Sprint: al abrir un menú o salir de la app no se queda pegado")


func test_reload() -> void:
	var b: ReloadButton = main.hud.reload_button
	for id: String in WeaponRegistry.ids():
		await _equip([id])
		var w: Weapon = ctrl.weapon()
		if w.mag_size <= 0:
			check(not b.shown() and not b.hit_test(b.center) and not ctrl.reload(), "Recarga: %s no tiene cargador y el botón no sale" % id)
			continue
		var ok := b.shown() and not ctrl.reload()
		w.mag = 1
		await _frames(1)
		var secs: float = (w.mag_size - 1) * w.stat("shell_time") if w is Escopeta else w.stat("reload")
		_finger(1, b.center, true)
		_finger(1, b.center, false)
		ok = ok and w.reload_left > 0.0
		var shots := ctrl.shots_fired
		var moved := 0.0
		var rest: Vector3 = w.left_grip.origin
		ctrl.trigger_down()
		var t := 0
		while w.reload_left > 0.0 and t < 600:
			await _frames(1)
			t += 1
			if ctrl.shots_fired > shots and w.reload_left > 0.0:
				ok = false
			moved = maxf(moved, w.left_grip.origin.distance_to(rest))
			if t == 10:
				ctrl.trigger_up()
			elif t % 7 == 0 and w.reload_left > 0.2:      # más tarde, el toque se guarda y dispara al acabar
				ctrl.trigger_down()
				ctrl.trigger_up()
		ctrl.trigger_up()
		check(ok and w.mag == w.mag_size and absf(t / 60.0 - secs) < 0.05 and moved > 0.03, "Recarga: %s, %.2f s con su animación y sin disparar" % [id, secs], "%s mag %d, %.2f s, mano %.2f, disparos %d" % [ok, w.mag, t / 60.0, moved, ctrl.shots_fired - shots])
		w.reserve_max = 50
		w.mag = 1
		w.reserve = 0
		check(not ctrl.reload(), "Recarga: %s sin reserva no recarga" % id)
		w.reserve = 2
		ctrl.reload()
		await _frames(1 + ceili(secs * 60.0) + 10)
		check(w.mag == mini(3, w.mag_size) and w.reserve == 2 - (w.mag - 1), "Recarga: %s solo mete las que quedan" % id, "%d / %d" % [w.mag, w.reserve])


func test_ammo() -> void:
	var w := await _equip(["ak47", "escopeta", "katana", "voltaico"])
	var hud: Hud = main.hud
	await _frames(1)
	check(hud.ammo_label.text == "30 / ∞" and hud.others_label.text.split("\n").size() == 3, "Contador: cargador y reserva, y las otras tres debajo", hud.ammo_label.text + " | " + hud.others_label.text)
	w.reserve_max = 200
	w.reserve = 150
	_shoot()
	await _frames(1)
	check(hud.ammo_label.text == "%d / 150" % w.mag and w.mag < 30, "Contador: baja al disparar", hud.ammo_label.text)
	ctrl.reload()
	await _frames(200)
	check(hud.ammo_label.text == "30 / %d" % w.reserve and w.reserve < 150, "Contador: cambia al recargar", hud.ammo_label.text)
	ctrl.select(1)
	await _frames(1)
	check(hud.ammo_label.text == "6 / ∞" and hud.others_label.text.contains("30 / %d" % w.reserve), "Contador: al cambiar de arma se intercambian", hud.ammo_label.text + " | " + hud.others_label.text)


func test_layout() -> void:
	var h: Hud = main.hud
	for s in [Vector2(2400, 1080), Vector2(1280, 720), Vector2(800, 480), Vector2(1600, 1200), Vector2(2520, 1080)]:
		var u := minf(s.x, s.y)
		for c in h.router.controls:
			c.apply_layout(s)
		var solid: Array[Rect2] = []
		for c: TouchControl in [h.jump_button, h.dodge_left, h.dodge_right]:
			solid.append(Rect2(c.center - c.half_extent(), c.half_extent() * 2.0))
		var round_ := [[h.move_stick.center, h.move_stick.radius()], [h.special_button.center, h.special_button.radius_px()], [h.wheel.center, h.wheel.button_radius()],
			[MedkitButton.PLACE * s, u * 0.062], [MedkitButton.PLACE * s + Vector2(u * 0.138, 0), u * 0.056]]
		for id in ["ability1", "ability2"]:
			round_.append([Vector2(Settings.DEFAULT_LAYOUT[id]["pos"]) * s, u * 0.068])
		var bad := []
		for b: TouchControl in [h.sprint_button, h.reload_button]:
			var r := b.half_extent().x
			for q in solid:
				if b.center.clamp(q.position, q.end).distance_to(b.center) < r:
					bad.append([b.control_id, q])
			for k in round_:
				if b.center.distance_to(k[0]) < r + float(k[1]):
					bad.append([b.control_id, (k[0] as Vector2) / u])
		check(bad.is_empty(), "Pantalla %dx%d: los botones nuevos no tapan a los demás" % [s.x, s.y], str(bad))
	h.router.relayout()


## En una partida de Zombis: munición limitada, paquetes y botones.
func test_zombies() -> void:
	main.queue_free()
	await _frames(3)
	Settings.values["equipped_weapons"] = ["ak47", "minigun", "katana"]
	Settings.values["favorite_weapons"] = []
	Progression.add_mana(5000)
	Progression.buy_item("weapons", "ak47")
	var explore := load("res://scripts/zombies/zombie_explore.gd")
	explore.playing = true
	explore.keyboard_debug = false
	ZombieMaps.current = "granja"
	var x: Node = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(x)
	for i in 600:
		await _frames(1)
		if x.kit and x.kit.medkits > 0 and x.refuge.game and x.refuge.game.state == "preparing":
			break
	x.waves.process_mode = Node.PROCESS_MODE_DISABLED
	var p: Player = x.player
	p.invulnerable = true
	var i_ak := p.weapons.weapons.find_custom(func(w: Weapon) -> bool: return w.id == "ak47")
	p.weapons.select(i_ak)
	await _frames(2)
	var hud: Hud = x.hud
	check(hud.ammo_label.text == "30 / 120" and hud.others_label.text.contains("300") and hud.others_label.text.contains("—"), "Zombis: reserva de verdad en todas", hud.ammo_label.text + " | " + hud.others_label.text)
	x.kit.receive({"id": "ammo", "type": "pesada", "amount": 1})
	x.kit.receive({"id": "ammo", "type": "fusil", "amount": 1})
	await _frames(1)
	check(hud.ammo_label.text == "30 / 180" and hud.others_label.text.contains("435"), "Zombis: al recoger munición se actualizan las dos", hud.ammo_label.text + " | " + hud.others_label.text)
	p.weapons.weapon().mag = 10
	hud.router.handle_touch(1, hud.reload_button.center, true)
	hud.router.handle_touch(1, hud.reload_button.center, false)
	await _frames(200)
	check(hud.ammo_label.text == "30 / 160", "Zombis: recargar gasta de la reserva", hud.ammo_label.text)
	hud.router.handle_touch(1, hud.sprint_button.center, true)
	p.move_input = Vector2(0, 1)
	await _frames(20)
	check(p.is_sprinting and _speed_of(p) > 11.0, "Zombis: el sprint funciona", "%.1f" % _speed_of(p))
	x.down.fall()
	await _frames(3)
	check(not p.sprint_held and not hud.sprint_button.visible and not hud.reload_button.visible, "Zombis: abatido se sueltan y se esconden")
	check(x.coop == null and hud.router.controls.all(func(c: Control) -> bool: return not c is ThrowButton), "Zombis: jugando solo no hay botón de lanzar")


func _speed_of(p: Player) -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()
