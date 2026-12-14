extends Node
## Pruebas automáticas de los controles táctiles.
## Inyectan eventos táctiles reales (InputEventScreenTouch / ScreenDrag) en el viewport,
## por el mismo camino que usa Android, y comprueban el efecto en el jugador.
##
## Ejecutar:  godot --headless --path . res://tests/test_scene.tscn

var main: Node
var player: Player
var hud: Hud
var failures := 0
var passed := 0
var results: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# En modo headless la ventana mide 64x64: se fuerza un tamaño de móvil típico.
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var settings = get_tree().root.get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	hud = main.hud
	print("Viewport: ", get_tree().root.get_visible_rect().size)

	await _wait_floor()
	await test_move_forward_and_diagonal()
	await test_camera_drag_and_fire_same_finger()
	await test_semi_auto_one_shot_per_tap()
	await test_automatic_continuous()
	await test_tap_jump_and_hold_slide()
	await test_double_jump()
	await test_weapon_wheel_select_and_cancel()
	await test_full_multitouch_combo()
	await test_press_release_same_frame()
	await test_finger_ownership()
	await test_layout_scales_with_resolution()
	await test_layout_editor_drag()
	await test_settings_persist()

	print("\n==== RESULTADOS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ utilidades

func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		results.append("OK    " + name)
	else:
		failures += 1
		results.append("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sec(t: float) -> void:
	await get_tree().create_timer(t).timeout


func touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	get_tree().root.push_input(e)


func drag(index: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = rel
	get_tree().root.push_input(e)


func _wait_floor() -> void:
	for i in 240:
		if player.is_on_floor() and player.velocity.y <= 0.0:
			return
		await get_tree().physics_frame


func _reset_player() -> void:
	hud.router.release_all()
	player.respawn()
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.weapons.select(0)
	player.weapons.cooldown = 0.0
	await _frames(3)
	await _wait_floor()
	await _frames(2)


func stick_center() -> Vector2:
	return hud.move_stick.center


func jump_center() -> Vector2:
	return hud.jump_button.center


func look_point() -> Vector2:
	var s := get_tree().root.get_visible_rect().size
	return Vector2(s.x * 0.72, s.y * 0.55)


# ------------------------------------------------------------------ pruebas

func test_move_forward_and_diagonal() -> void:
	await _reset_player()
	var r := hud.move_stick.radius()
	var c := stick_center()
	touch(0, c, true)
	drag(0, c + Vector2(0, -r * 1.5), Vector2(0, -r * 1.5))
	check(player.move_input.is_equal_approx(Vector2(0, 1)), "Joystick: arriba = avanzar a fondo, en el mismo evento", str(player.move_input))
	var z0 := player.global_position.z
	await _frames(20)
	check(player.global_position.z < z0 - 1.0, "Joystick: el jugador avanza", "dz=%f" % (player.global_position.z - z0))
	# Diagonal a fondo: misma velocidad que en línea recta.
	var d := Vector2(1, -1).normalized() * r * 2.0
	drag(0, c + d, d)
	await _frames(2)
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	check(absf(hs - Player.MOVE_SPEED) < 0.05, "Joystick: diagonal sin penalización (%.2f m/s)" % hs)
	check(absf(player.move_input.length() - 1.0) < 0.001, "Joystick: magnitud diagonal = 1")
	# Retroceso y lateral.
	drag(0, c + Vector2(0, r), Vector2.ZERO)
	check(player.move_input.y < -0.9, "Joystick: abajo = retroceder")
	drag(0, c + Vector2(-r, 0), Vector2.ZERO)
	check(player.move_input.x < -0.9, "Joystick: izquierda = lateral")
	touch(0, c + Vector2(-r, 0), false)
	check(player.move_input == Vector2.ZERO, "Joystick: al soltar se para al instante")


func test_camera_drag_and_fire_same_finger() -> void:
	await _reset_player()
	var p := look_point()
	var shots0 := player.weapons.shots_fired
	touch(1, p, true)
	check(player.weapons.shots_fired == shots0 + 1, "Cámara/disparo: el primer disparo sale en el mismo evento de pulsar")
	check(player.weapons.trigger_held, "Cámara/disparo: gatillo apoyado mientras el dedo está abajo")
	var yaw0 := player.yaw
	var pitch0 := player.pitch
	drag(1, p + Vector2(100, 0), Vector2(100, 0))
	check(player.yaw < yaw0 - 0.01, "Cámara: arrastrar a la derecha gira al instante (sin suavizado)", "yaw %f -> %f" % [yaw0, player.yaw])
	check(player.weapons.trigger_held, "Cámara/disparo: sigue disparando mientras se mueve la cámara")
	drag(1, p + Vector2(100, -80), Vector2(0, -80))
	check(player.pitch > pitch0, "Cámara: arrastrar hacia arriba mira arriba")
	touch(1, p + Vector2(100, -80), false)
	check(not player.weapons.trigger_held, "Cámara/disparo: al levantar el dedo deja de disparar")


func test_semi_auto_one_shot_per_tap() -> void:
	await _reset_player()
	player.weapons.select(0)  # pistola (semi)
	var p := look_point()
	var s0 := player.weapons.shots_fired
	touch(1, p, true)
	await _sec(0.6)
	touch(1, p, false)
	check(player.weapons.shots_fired == s0 + 1, "Semiautomática: mantener pulsado = 1 disparo", "disparos=%d" % (player.weapons.shots_fired - s0))
	s0 = player.weapons.shots_fired
	for i in 3:
		touch(1, p, true)
		await _frames(2)
		touch(1, p, false)
		await _sec(0.2)
	check(player.weapons.shots_fired == s0 + 3, "Semiautomática: 3 toques = 3 disparos", "disparos=%d" % (player.weapons.shots_fired - s0))


func test_automatic_continuous() -> void:
	await _reset_player()
	player.weapons.select(2)  # fusil (auto, 12/s)
	var p := look_point()
	var s0 := player.weapons.shots_fired
	touch(1, p, true)
	await _sec(0.5)
	touch(1, p, false)
	var n := player.weapons.shots_fired - s0
	check(n >= 5 and n <= 8, "Automática: mantener 0,5 s dispara de forma continua (%d disparos)" % n)
	await _sec(0.2)
	check(player.weapons.shots_fired - s0 == n, "Automática: al soltar se detiene")


func test_tap_jump_and_hold_slide() -> void:
	await _reset_player()
	var j0 := player.jump_count
	touch(2, jump_center(), true)
	await _frames(4)  # ~66 ms, toque corto normal
	touch(2, jump_center(), false)
	check(player.jump_count == j0 + 1, "Salto: toque corto salta al levantar el dedo")
	check(not player.is_sliding, "Salto: un toque corto no desliza")
	await _frames(2)
	check(player.velocity.y > 0.0, "Salto: velocidad vertical positiva")
	await _wait_floor()
	await _frames(3)
	# Mantener = deslizamiento (con el joystick avanzando).
	var c := stick_center()
	touch(0, c, true)
	drag(0, c + Vector2(0, -200), Vector2(0, -200))
	await _frames(5)
	j0 = player.jump_count
	touch(2, jump_center(), true)
	await _sec(0.35)
	check(player.is_sliding, "Deslizamiento: mantener pulsado desliza")
	check(player.jump_count == j0, "Deslizamiento: mantener no provoca salto")
	touch(2, jump_center(), false)
	await _frames(2)
	check(not player.is_sliding, "Deslizamiento: termina al soltar")
	touch(0, c, false)


func test_double_jump() -> void:
	await _reset_player()
	var d0 := player.double_jump_count
	touch(2, jump_center(), true)
	await _frames(4)
	touch(2, jump_center(), false)
	await _sec(0.15)
	touch(2, jump_center(), true)  # segunda pulsación en el aire: el doble salto sale al pulsar
	check(player.double_jump_count == d0 + 1, "Doble salto: segunda pulsación rápida en el aire, sin esperar a soltar")
	check(player.velocity.y > 9.0, "Doble salto: impulso vertical renovado")
	touch(2, jump_center(), false)
	await _wait_floor()
	# Fuera de la ventana de doble toque no hay doble salto.
	await _frames(3)
	d0 = player.double_jump_count
	touch(2, jump_center(), true)
	await _frames(4)
	touch(2, jump_center(), false)
	await _sec(0.7)
	touch(2, jump_center(), true)
	await _frames(2)
	touch(2, jump_center(), false)
	check(player.double_jump_count == d0, "Doble salto: no se activa fuera de la ventana (450 ms)")


func test_weapon_wheel_select_and_cancel() -> void:
	await _reset_player()
	var w := hud.wheel
	var c := w.center
	touch(3, c, true)
	check(w.open, "Rueda: se abre al instante al pulsar")
	# Arrastrar hacia la ranura del arma 2 (fusil).
	var target := w.slot_position(2)
	var dir := (target - w.wheel_center).normalized() * w.wheel_radius() * 0.6
	drag(3, c + dir, dir)
	check(w.highlighted == 2, "Rueda: arrastrar resalta el arma en esa dirección", "resaltada=%d" % w.highlighted)
	touch(3, c + dir, false)
	check(player.weapons.current == 2 and not w.open, "Rueda: soltar selecciona el arma y cierra la rueda")
	# Tocar sin arrastrar no cambia nada.
	touch(3, c, true)
	touch(3, c, false)
	check(player.weapons.current == 2, "Rueda: soltar sin arrastrar cancela")


func test_full_multitouch_combo() -> void:
	await _reset_player()
	player.weapons.select(2)
	var c := stick_center()
	var r := hud.move_stick.radius()
	var p := look_point()
	var pos0 := player.global_position
	var yaw0 := player.yaw
	var s0 := player.weapons.shots_fired
	var j0 := player.jump_count
	# Tres dedos a la vez: movimiento + cámara/disparo + salto.
	touch(0, c, true)
	drag(0, c + Vector2(0, -r), Vector2(0, -r))
	touch(1, p, true)
	for i in 10:
		drag(1, p + Vector2(8 * (i + 1), 0), Vector2(8, 0))
		await get_tree().physics_frame
	touch(2, jump_center(), true)
	await _frames(3)
	touch(2, jump_center(), false)
	for i in 10:
		drag(1, p + Vector2(80 + 8 * (i + 1), 0), Vector2(8, 0))
		await get_tree().physics_frame
	check(player.global_position.distance_to(pos0) > 1.0, "Combo: el jugador se mueve con el joystick")
	check(absf(player.yaw - yaw0) > 0.05, "Combo: la cámara gira a la vez")
	check(player.weapons.shots_fired - s0 >= 3, "Combo: dispara a la vez (%d disparos)" % (player.weapons.shots_fired - s0))
	check(player.jump_count == j0 + 1, "Combo: salta a la vez sin soltar los otros dedos")
	check(hud.move_stick.is_active() and hud.look_zone.is_active(), "Combo: joystick y cámara siguen activos tras el salto")
	# Cuarto dedo: rueda de armas mientras se mueve y dispara.
	var wc := hud.wheel.center
	touch(3, wc, true)
	var dir := (hud.wheel.slot_position(1) - hud.wheel.wheel_center).normalized() * hud.wheel.wheel_radius() * 0.6
	drag(3, wc + dir, dir)
	touch(3, wc + dir, false)
	check(player.weapons.current == 1, "Combo: cambiar de arma con un cuarto dedo")
	check(player.move_input.length() > 0.5, "Combo: el movimiento no se interrumpe al usar la rueda")
	touch(0, c, false)
	touch(1, p, false)


func test_press_release_same_frame() -> void:
	await _reset_player()
	player.weapons.select(0)
	var s0 := player.weapons.shots_fired
	touch(1, look_point(), true)
	touch(1, look_point(), false)
	check(player.weapons.shots_fired == s0 + 1, "Sin entradas perdidas: toque y suelta en el mismo fotograma dispara")
	var j0 := player.jump_count
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)
	check(player.jump_count == j0 + 1, "Sin entradas perdidas: toque y suelta en el mismo fotograma salta")


func test_finger_ownership() -> void:
	await _reset_player()
	var c := stick_center()
	touch(0, c, true)
	# El dedo del joystick cruza a la derecha: NO debe girar la cámara ni disparar.
	var yaw0 := player.yaw
	var s0 := player.weapons.shots_fired
	drag(0, look_point(), look_point() - c)
	check(player.yaw == yaw0 and player.weapons.shots_fired == s0, "Sin conflictos: un dedo no cambia de control al salir de su zona")
	# Otro dedo que cae sobre el joystick ocupado va a otra zona o se ignora, nunca roba el joystick.
	touch(5, c, true)
	check(hud.router.owner_of.get(0) == hud.move_stick and hud.router.owner_of.get(5) != hud.move_stick, "Sin conflictos: un segundo dedo no roba el joystick")
	touch(5, c, false)
	touch(0, c, false)
	check(hud.router.owner_of.is_empty(), "Sin conflictos: todos los dedos liberados")


func test_layout_scales_with_resolution() -> void:
	var ok := true
	for s in [Vector2(1280, 720), Vector2(2400, 1080), Vector2(1600, 1200), Vector2(800, 480)]:
		for c in hud.router.controls:
			c.apply_layout(s)
			var h: Vector2 = c.half_extent()
			if c.control_id != "" and (c.center.x - h.x < -0.5 or c.center.y - h.y < -0.5 or c.center.x + h.x > s.x + 0.5 or c.center.y + h.y > s.y + 0.5):
				ok = false
				print("Fuera de pantalla: ", c.control_id, " en ", s)
	check(ok, "Disposición: todos los controles caben en 1280x720, 2400x1080, 1600x1200 y 800x480")
	hud.router.relayout()


func test_settings_persist() -> void:
	var settings = get_tree().root.get_node("/root/Settings")
	settings.set_control("jump", "scale", 1.4)
	settings.set_control("move", "pos", Vector2(0.2, 0.7))
	settings.set_control("wheel", "opacity", 0.5)
	settings.set_value("look_sensitivity", 1.7)
	settings.save_settings()
	settings.reset_all()
	settings.load_settings()
	check(is_equal_approx(settings.control_cfg("jump")["scale"], 1.4)
		and settings.control_cfg("move")["pos"].is_equal_approx(Vector2(0.2, 0.7))
		and is_equal_approx(settings.control_cfg("wheel")["opacity"], 0.5)
		and is_equal_approx(settings.get_value("look_sensitivity"), 1.7),
		"Ajustes: tamaño, posición, opacidad y sensibilidad se guardan y se recargan")
	check(is_equal_approx(hud.jump_button.user_scale, 1.4), "Ajustes: el cambio de tamaño se aplica al control")
	settings.reset_all()
	settings.save_settings()


func test_layout_editor_drag() -> void:
	await _reset_player()
	hud.open_settings()
	hud.open_editor()
	await _frames(2)
	var settings = get_tree().root.get_node("/root/Settings")
	var ok := true
	for c in [hud.move_stick, hud.jump_button, hud.wheel]:
		var before: Vector2 = c.center
		var blocked: bool = hud.router._is_blocked(before)
		touch(7, before, true)
		drag(7, before + Vector2(-60, -40), Vector2(-60, -40))
		touch(7, before + Vector2(-60, -40), false)
		await _frames(1)
		if blocked or c.center.distance_to(before) < 30.0:
			ok = false
			print("No se pudo mover: ", c.control_id, " bloqueado=", blocked)
	check(ok, "Editor: joystick, botón de salto y rueda se pueden arrastrar a otra posición")
	hud.router.select(hud.jump_button)
	hud.edit_scale.value = 1.5
	check(is_equal_approx(settings.control_cfg("jump")["scale"], 1.5), "Editor: el deslizador de tamaño cambia el control elegido")
	hud.close_editor()
	check(not get_tree().paused and hud.router.enabled and not hud.router.editing, "Editor: al cerrar, el juego vuelve a estar activo")
	settings.reset_all()
