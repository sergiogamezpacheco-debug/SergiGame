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
var _wall_speed_from_walk := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# En modo headless la ventana mide 64x64: se fuerza un tamaño de móvil típico.
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var settings = get_tree().root.get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	# Armas para estas pruebas: 0 semiautomática (Matadora), 1 cuerpo a cuerpo (Katana),
	# 2 automática (Burst Cola), 3 explosiva (Lanzamisiles).
	settings.values["equipped_weapons"] = ["matadora", "katana", "cola", "misiles"]
	settings.values["favorite_weapons"] = ["matadora", "katana", "cola", "misiles"]
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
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
	await test_p3_1_look_left_no_fire()
	await test_p3_2_look_right_no_fire()
	await test_p3_3_hold_fires()
	await test_p3_4_hold_drag_fire()
	await test_p3_5_no_mode_switch()
	await test_p3_6_fire_while_wallrun()
	await test_p3_7_exhaust_on_wall()
	await test_p3_8_recover_stamina()
	await test_p3_9_combo()
	await test_slide_stamina()
	await test_p3_9_slide_boost()
	await test_p3_11_chain()
	await test_p3_13_multitouch_stress()
	await test_p4_1_all_weapons_fire()
	await test_p4_2_weapon_switch()
	await test_p4_3_enemies_attack()
	await test_p4_3b_dodge()
	await test_p4_4_enemies_take_damage()
	await test_p4_5_fire_while_moving()
	await test_p4_arena_flow()
	await test_p4_7_performance()
	await test_settings_persist()
	await test_p5_enemies_not_stuck()
	await test_p5_bot_fight()
	await test_p5_combo_sequence()
	await test_p5_many_presses()
	await test_p5_restart_and_reload()
	await test_p7_walk_and_run()
	await test_p7_direction_change()
	await test_p7_jump_keeps_momentum()
	await test_p7_run_jump_slide()
	await test_p7_small_bumps()
	await test_p7_fov()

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


## Espera lo justo para que una pulsación quieta pase a modo disparo (umbral + margen).
func _hold() -> void:
	await _sec(float(get_tree().root.get_node("/root/Settings").get_value("fire_hold_ms")) / 1000.0 + 0.06)


func hspeed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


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
	player.set_sprint(false)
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
	check(absf(hs - player.walk_speed()) < 0.05, "Joystick: diagonal sin penalización (%.2f m/s)" % hs)
	check(absf(player.move_input.length() - 1.0) < 0.001, "Joystick: magnitud diagonal = 1")
	# Retroceso y lateral.
	drag(0, c + Vector2(0, r), Vector2.ZERO)
	check(player.move_input.y < -0.9, "Joystick: abajo = retroceder")
	drag(0, c + Vector2(-r, 0), Vector2.ZERO)
	check(player.move_input.x < -0.9, "Joystick: izquierda = lateral")
	touch(0, c + Vector2(-r, 0), false)
	check(player.move_input == Vector2.ZERO, "Joystick: al soltar se para al instante")


func test_camera_drag_and_fire_same_finger() -> void:
	# Modo A: mantener quieto -> dispara; arrastrar sin levantar -> gira y sigue disparando.
	await _reset_player()
	var p := look_point()
	var shots0 := player.weapons.shots_fired
	touch(1, p, true)
	await _sec(0.2)
	check(player.weapons.shots_fired == shots0, "Modo A: a los 0,2 s todavía no dispara (umbral 0,3 s, sin disparos accidentales)")
	await _sec(0.16)
	check(player.weapons.shots_fired == shots0 + 1 and player.weapons.trigger_held, "Modo A: mantener quieto 0,3 s empieza a disparar")
	var yaw0 := player.yaw
	var pitch0 := player.pitch
	drag(1, p + Vector2(100, 0), Vector2(100, 0))
	check(player.yaw < yaw0 - 0.01, "Modo A: arrastrar gira la cámara al instante", "yaw %f -> %f" % [yaw0, player.yaw])
	check(player.weapons.trigger_held, "Modo A: sigue disparando mientras se mueve la cámara")
	drag(1, p + Vector2(100, -80), Vector2(0, -80))
	check(player.pitch > pitch0, "Cámara: arrastrar hacia arriba mira arriba")
	touch(1, p + Vector2(100, -80), false)
	check(not player.weapons.trigger_held, "Modo A: al levantar el dedo deja de disparar")


func test_semi_auto_one_shot_per_tap() -> void:
	await _reset_player()
	player.weapons.select(0)  # Matadora (semi)
	var p := look_point()
	var s0 := player.weapons.shots_fired
	touch(1, p, true)
	await _sec(0.6)
	touch(1, p, false)
	check(player.weapons.shots_fired == s0 + 1, "Semiautomática: mantener pulsado = 1 disparo", "disparos=%d" % (player.weapons.shots_fired - s0))
	await _sec(0.6)
	s0 = player.weapons.shots_fired
	for i in 3:
		touch(1, p, true)
		await _hold()
		touch(1, p, false)
		await _sec(0.85)  # la Matadora dispara 1,25 veces por segundo
	check(player.weapons.shots_fired == s0 + 3, "Semiautomática: 3 pulsaciones mantenidas = 3 disparos", "disparos=%d" % (player.weapons.shots_fired - s0))


func test_automatic_continuous() -> void:
	await _reset_player()
	player.weapons.select(2)  # Burst Cola (auto, 8/s)
	var p := look_point()
	var s0 := player.weapons.shots_fired
	touch(1, p, true)
	await _sec(0.8)
	touch(1, p, false)
	var n := player.weapons.shots_fired - s0
	check(n >= 4 and n <= 8, "Automática: mantener 0,8 s dispara de forma continua (%d disparos)" % n)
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
	# Arrastrar hacia la ranura del arma 2 (Burst Cola).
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
	await _hold()  # mantener quieto: modo A (dispara)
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
	check(player.weapons.shots_fired == s0 + 1, "Semiautomática: un toque rápido dispara un tiro (aunque empiece y acabe en el mismo fotograma)")
	player.weapons.select(2)
	player.weapons.cooldown = 0.0
	s0 = player.weapons.shots_fired
	touch(1, look_point(), true)
	await _frames(3)
	touch(1, look_point(), false)
	check(player.weapons.shots_fired == s0, "Automática: un toque rápido no dispara (sin disparos accidentales)")
	player.weapons.select(0)
	await _sec(0.85)
	s0 = player.weapons.shots_fired
	# Pulsación mantenida que termina antes de que llegue el siguiente fotograma: no se pierde.
	touch(1, look_point(), true)
	OS.delay_msec(360)
	touch(1, look_point(), false)
	check(player.weapons.shots_fired == s0 + 1, "Sin entradas perdidas: pulsación mantenida que acaba entre fotogramas dispara")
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


# ------------------------------------------------------------------ Fase 3: pruebas obligatorias

func _look_swipe(dir_x: float) -> Dictionary:
	# Toca y arrastra enseguida (gesto de solo cámara), luego sigue arrastrando 0,4 s.
	var p := look_point()
	var s0 := player.weapons.shots_fired
	var yaw0 := player.yaw
	touch(1, p, true)
	var pos := p
	for i in 24:
		pos += Vector2(dir_x * 10, 0)
		drag(1, pos, Vector2(dir_x * 10, 0))
		await get_tree().physics_frame
	var res := {"shots": player.weapons.shots_fired - s0, "dyaw": player.yaw - yaw0,
		"gesture": hud.look_zone.gesture}
	touch(1, pos, false)
	return res


func test_p3_1_look_left_no_fire() -> void:
	await _reset_player()
	var r := await _look_swipe(-1.0)  # con la Matadora (semi): arrastrar nunca dispara
	check(r["dyaw"] > 0.3 and r["shots"] == 0 and r["gesture"] == LookFireZone.Gesture.LOOK,
		"P3-1a: mirar a la izquierda sin disparar (giro %.0f°, %d disparos)" % [rad_to_deg(r["dyaw"]), r["shots"]])


func test_p3_2_look_right_no_fire() -> void:
	await _reset_player()
	var r := await _look_swipe(1.0)
	check(r["dyaw"] < -0.3 and r["shots"] == 0 and r["gesture"] == LookFireZone.Gesture.LOOK,
		"P3-1b: mirar a la derecha sin disparar (giro %.0f°, %d disparos)" % [rad_to_deg(r["dyaw"]), r["shots"]])


func test_p3_3_hold_fires() -> void:
	await _reset_player()
	player.weapons.select(2)
	var s0 := player.weapons.shots_fired
	var yaw0 := player.yaw
	touch(1, look_point(), true)
	await _sec(0.9)
	var n := player.weapons.shots_fired - s0
	touch(1, look_point(), false)
	check(n >= 4 and is_equal_approx(player.yaw, yaw0), "P3-2: mantener pulsado dispara (%d disparos en 0,9 s, cámara quieta)" % n)


func test_p3_4_hold_drag_fire() -> void:
	await _reset_player()
	player.weapons.select(2)
	var p := look_point()
	touch(1, p, true)
	await _hold()
	var s0 := player.weapons.shots_fired
	var yaw0 := player.yaw
	var pos := p
	for i in 24:
		# Cambia de dirección a mitad del arrastre.
		pos += Vector2(-12, 4) if i < 12 else Vector2(12, -6)
		drag(1, pos, Vector2(-12, 4))
		await get_tree().physics_frame
	var n := player.weapons.shots_fired - s0
	var dyaw := player.yaw - yaw0
	var firing := hud.look_zone.is_firing()
	touch(1, pos, false)
	check(n >= 3 and absf(dyaw) < 0.2 and firing and player.total_look > 0.5, "P3-3: disparar mientras se arrastra y se cambia de dirección (%d disparos)" % n)


func test_p3_5_no_mode_switch() -> void:
	await _reset_player()
	player.weapons.select(2)
	var p := look_point()
	var s0 := player.weapons.shots_fired
	touch(1, p, true)
	drag(1, p + Vector2(40, 0), Vector2(40, 0))   # gesto de cámara
	await _sec(0.8)                               # luego se queda quieto mucho tiempo
	drag(1, p + Vector2(41, 0), Vector2(1, 0))
	await _sec(0.2)
	check(player.weapons.shots_fired == s0 and not hud.look_zone.is_firing(),
		"P3-4: tras empezar un gesto de cámara es imposible disparar sin levantar el dedo")
	touch(1, p + Vector2(41, 0), false)
	touch(1, p, true)
	await _hold()
	check(player.weapons.shots_fired > s0, "P3-5: al levantar y volver a mantener, dispara")
	touch(1, p, false)


func _place_at_wall() -> void:
	await _reset_player()
	player.global_position = Vector3(-20.8, 0.05, -5)
	player.yaw = 0
	player.pitch = 0
	player.add_look(0, 0)
	await _frames(3)
	await _wait_floor()


## Corre hacia la pared ámbar A con el joystick, salta y espera a engancharse.
func _start_wallrun() -> bool:
	var c := stick_center()
	var r := hud.move_stick.radius()
	touch(0, c, true)
	var d := Vector2(-0.45, -0.9).normalized() * r
	drag(0, c + d, d)
	await _frames(2)
	touch(2, jump_center(), true)
	await _frames(3)
	touch(2, jump_center(), false)
	for i in 60:
		await get_tree().physics_frame
		if player.is_wall_running:
			return true
	return false


func test_p3_6_fire_while_wallrun() -> void:
	await _place_at_wall()
	var ok := await _start_wallrun()
	check(ok, "Carrera por paredes: se activa sola al saltar contra una pared válida")
	if not ok:
		touch(0, stick_center(), false)
		return
	await _frames(3)
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	check(hs > player.move_speed() + 6.0, "P3-10: impulso al engancharse a la pared (%.1f m/s; correr = %.0f)" % [hs, player.move_speed()])
	_wall_speed_from_walk = player.wall_speed
	player.weapons.select(2)
	var s0 := player.weapons.shots_fired
	var yaw0 := player.yaw
	var p := look_point()
	touch(1, p, true)
	await _hold()
	drag(1, p + Vector2(60, 0), Vector2(60, 0))
	await _sec(0.15)
	var running := player.is_wall_running
	var n := player.weapons.shots_fired - s0
	touch(1, p + Vector2(60, 0), false)
	check(running and n >= 2 and player.yaw != yaw0, "P3-6: disparar y girar la cámara durante la carrera por paredes (%d disparos)" % n)
	touch(0, stick_center(), false)


func test_p3_7_exhaust_on_wall() -> void:
	await _place_at_wall()
	var reasons: Array[String] = []
	var cb := func(reason: String): reasons.append(reason)
	player.wallrun_ended.connect(cb)
	var ok := await _start_wallrun()
	if not ok:
		check(false, "P3-7: no se pudo iniciar la carrera por paredes")
		player.wallrun_ended.disconnect(cb)
		return
	player.stamina = 12.0  # se agota en ~0,35 s
	var saw_residual := false
	var residual_speed := 0.0
	for i in 90:
		await get_tree().physics_frame
		if player.wall_residual > 0.0:
			saw_residual = true
			residual_speed = maxf(residual_speed, Vector2(player.velocity.x, player.velocity.z).length())
		if not player.is_wall_running:
			break
	var b0 := player.bonus_speed
	await _sec(0.2)
	var b1 := player.bonus_speed
	check(b0 > 6.0 and b1 > 0.0 and b1 < b0, "Al terminar el wall-run la velocidad extra baja poco a poco, no de golpe (+%.1f -> +%.1f m/s en 0,2 s)" % [b0, b1])
	check(saw_residual and residual_speed > player.move_speed(), "P3-7: al agotarse conserva un impulso residual en la pared (%.1f m/s)" % residual_speed)
	check(reasons.has("estamina") and not player.is_wall_running, "P3-7: la carrera termina por falta de estamina", str(reasons))
	await _frames(6)
	check(player.velocity.y < 0.0, "P3-7: después se separa de la pared y cae")
	# Con el joystick aún empujando hacia la pared no vuelve a engancharse hasta tocar el suelo.
	await _sec(0.6)
	check(not player.is_wall_running, "P3-7: no se vuelve a enganchar sin estamina hasta aterrizar")
	touch(0, stick_center(), false)
	check(player.bonus_speed == 0.0, "Al terminar el wall-run vuelve a la velocidad de correr en ~0,5 s (pedido por Sergio)")
	player.wallrun_ended.disconnect(cb)


func test_p3_8_recover_stamina() -> void:
	await _reset_player()
	player.stamina = 0.0
	await _frames(1)
	var t0 := Time.get_ticks_msec()
	await _sec(0.15)
	check(player.stamina > 0.0, "P3-8: la recuperación empieza sin espera (%.1f tras 0,15 s)" % player.stamina)
	while player.stamina < Player.STAMINA_MAX and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().physics_frame
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	check(secs >= 4.0 and secs <= 5.0, "P3-8: recuperación completa en %.2f s (objetivo 4-5 s)" % secs)


func test_p3_9_combo() -> void:
	await _reset_player()
	var c := stick_center()
	var r := hud.move_stick.radius()
	var p := look_point()
	# a) Mover + mirar sin disparar + saltar.
	var pos0 := player.global_position
	var s0 := player.weapons.shots_fired
	var yaw0 := player.yaw
	var j0 := player.jump_count
	touch(0, c, true)
	drag(0, c + Vector2(r * 0.3, -r), Vector2(r * 0.3, -r))
	touch(1, p, true)
	var lp := p
	for i in 6:
		lp += Vector2(9, 0)
		drag(1, lp, Vector2(9, 0))
		await get_tree().physics_frame
	touch(2, jump_center(), true)
	await _frames(3)
	touch(2, jump_center(), false)
	for i in 10:
		lp += Vector2(9, 0)
		drag(1, lp, Vector2(9, 0))
		await get_tree().physics_frame
	check(player.global_position.distance_to(pos0) > 1.0 and absf(player.yaw - yaw0) > 0.1
		and player.jump_count == j0 + 1 and player.weapons.shots_fired == s0,
		"P3-12a: moverse + mirar sin disparar + saltar a la vez")
	touch(1, lp, false)
	await _wait_floor()
	# b) Mover + disparar apuntando + saltar.
	player.weapons.select(2)
	s0 = player.weapons.shots_fired
	yaw0 = player.yaw
	j0 = player.jump_count
	touch(1, p, true)
	await _hold()
	touch(2, jump_center(), true)
	await _frames(3)
	touch(2, jump_center(), false)
	lp = p
	for i in 12:
		lp += Vector2(-9, 0)
		drag(1, lp, Vector2(-9, 0))
		await get_tree().physics_frame
	check(player.weapons.shots_fired - s0 >= 3 and absf(player.yaw - yaw0) > 0.1
		and player.jump_count == j0 + 1 and player.move_input.length() > 0.5,
		"P3-12b: moverse + disparar apuntando + saltar a la vez")
	touch(1, lp, false)
	touch(0, c, false)


func test_slide_stamina() -> void:
	await _reset_player()
	var c := stick_center()
	touch(0, c, true)
	drag(0, c + Vector2(0, -200), Vector2(0, -200))
	await _frames(3)
	touch(2, jump_center(), true)
	await _sec(0.5)
	var spent := Player.STAMINA_MAX - player.stamina
	touch(2, jump_center(), false)
	check(spent > 5.0, "Estamina: el deslizamiento la consume (%.1f puntos en ~0,3 s)" % spent)
	await _frames(2)
	player.stamina = 0.0
	touch(2, jump_center(), true)
	await _sec(0.3)
	check(not player.is_sliding, "Estamina: sin estamina (menos de 10) no se puede deslizar")
	touch(2, jump_center(), false)
	touch(0, c, false)


func test_p3_9_slide_boost() -> void:
	await _reset_player()
	# Fase 7: corriendo a 12 m/s el recorrido es largo; se empieza al fondo de la sala.
	player.global_position = Vector3(0, 0.1, 30)
	await _frames(2)
	var c := stick_center()
	touch(0, c, true)
	drag(0, c + Vector2(0, -200), Vector2(0, -200))
	await _frames(10)
	var run := hspeed()
	touch(2, jump_center(), true)
	var peak := 0.0
	for i in 30:
		await get_tree().physics_frame
		if player.is_sliding:
			peak = maxf(peak, hspeed())
	check(peak >= run + 10.0, "P3-9: golpe de velocidad al empezar a deslizar (%.1f -> %.1f m/s)" % [run, peak])
	await _sec(0.5)
	var sustained := hspeed()
	check(player.is_sliding and sustained < peak - 5.0 and sustained > run, "P3-9: el golpe baja rápido mientras sigues deslizando (%.1f m/s a los ~0,8 s)" % sustained)
	touch(2, jump_center(), false)
	await _frames(2)
	var released := hspeed()
	await _sec(0.25)
	var mid := hspeed()
	await _sec(0.4)
	var after := hspeed()
	check(mid < released and mid > run, "P3-9: al terminar de deslizar la velocidad se reduce poco a poco (%.1f -> %.1f m/s a 0,25 s)" % [released, mid])
	check(absf(after - run) < 0.3, "P3-9: a los ~0,6 s vuelve a la velocidad normal (%.1f m/s)" % after)
	touch(0, c, false)


func test_p3_11_chain() -> void:
	# Deslizar -> saltar -> wall-run: la velocidad se acumula.
	await _reset_player()
	player.global_position = Vector3(-15, 0.05, -6)
	await _frames(3)
	await _wait_floor()
	var c := stick_center()
	var r := hud.move_stick.radius()
	touch(0, c, true)
	var d := Vector2(-0.45, -0.9).normalized() * r
	drag(0, c + d, d)
	await _frames(8)
	touch(2, jump_center(), true)
	await _sec(0.32)  # sale del deslizamiento en pleno golpe
	var slide := player.slide_speed
	touch(2, jump_center(), false)
	await _frames(2)
	touch(2, jump_center(), true)
	await _frames(2)
	touch(2, jump_center(), false)
	var ok := false
	for i in 90:
		await get_tree().physics_frame
		if player.is_wall_running:
			ok = true
			break
	await _frames(2)
	# Desde que el deslizamiento frena al terminar (decisión de Sergio), llegar a la pared tras
	# deslizar ya no suma velocidad; lo que se comprueba es que se encadena sin bloqueos.
	check(ok and player.wall_speed >= _wall_speed_from_walk - 0.5,
		"P3-11: encadenar deslizamiento, salto y wall-run sin bloqueos (pared %.1f m/s; llegando andando %.1f; deslizamiento %.1f)" % [player.wall_speed, _wall_speed_from_walk, slide])
	touch(0, c, false)
	# Pasillo entre las dos paredes ámbar: wall-run, salto a la pared de enfrente, otro wall-run.
	await _reset_player()
	player.global_position = Vector3(-25, 0.05, -4)
	await _frames(3)
	await _wait_floor()
	touch(0, c, true)
	drag(0, c + d, d)  # hacia la pared de la izquierda (-x) y adelante
	await _frames(4)
	touch(2, jump_center(), true)
	await _frames(2)
	touch(2, jump_center(), false)
	var first := false
	for i in 60:
		await get_tree().physics_frame
		if player.is_wall_running:
			first = true
			break
	var count := player.wallrun_count
	var speed1 := player.wall_speed
	await _frames(6)
	touch(2, jump_center(), true)
	await _frames(2)
	touch(2, jump_center(), false)
	var d2 := Vector2(0.45, -0.9).normalized() * r
	drag(0, c + d2, d2 - d)  # ahora empuja hacia la pared de la derecha
	for i in 90:
		await get_tree().physics_frame
		if player.wallrun_count > count:
			break
	await _frames(2)
	check(first and player.wallrun_count > count, "P3-11: saltar de una pared a la de enfrente encadena otro wall-run (%.1f -> %.1f m/s)" % [speed1, player.wall_speed])
	touch(0, c, false)


func test_p3_13_multitouch_stress() -> void:
	# Ráfaga de toques intercalados de 4 dedos en el mismo fotograma: nada se pierde ni se cruza.
	await _reset_player()
	var j0 := player.jump_count
	var c := stick_center()
	var p := look_point()
	var lost := 0
	for k in 20:
		touch(0, c, true)
		touch(1, p, true)
		touch(3, hud.wheel.center, true)
		touch(2, jump_center(), true)
		touch(2, jump_center(), false)
		if not (hud.move_stick.is_active() and hud.look_zone.is_active() and hud.wheel.is_active()):
			lost += 1
		touch(3, hud.wheel.center, false)
		touch(1, p, false)
		touch(0, c, false)
		await _wait_floor()
		await _frames(2)
	check(player.jump_count == j0 + 20 and lost == 0 and hud.router.owner_of.is_empty(),
		"P3-13: 20 ráfagas de 4 dedos simultáneos sin entradas perdidas (%d saltos, %d perdidas)" % [player.jump_count - j0, lost])


# ------------------------------------------------------------------ Fase 4: combate

func _arena() -> Arena:
	return main.arena


func _spawn_frozen(kind: String, pos: Vector3) -> Enemy:
	var e := _arena().spawn(kind, pos)
	e.global_position = pos
	e.set_physics_process(false)  # quieto, como diana
	return e


func _clear_enemies() -> void:
	_arena().stop()
	await _frames(2)


func _aim_at(target: Vector3) -> void:
	var cam := player.camera.global_position
	var d := target - cam
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0, 0)


func _fire_hold(t: float) -> void:
	var p := look_point()
	touch(1, p, true)
	await _sec(t)
	touch(1, p, false)


func test_p4_1_all_weapons_fire() -> void:
	await _reset_player()
	await _clear_enemies()
	var names: Array[String] = []
	for i in player.weapons.count():
		player.weapons.select(i)
		# Cuerpo a cuerpo: el enemigo justo delante; a distancia, a unos metros.
		var zpos := player.global_position.z - 2.2 if player.weapons.weapon().is_melee() else -2.0
		var e := _spawn_frozen("condenado", Vector3(0, 0, zpos))
		await _frames(2)
		player.weapons.cooldown = 0.0
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		var s0 := player.weapons.shots_fired
		await _fire_hold(0.45)
		if player.weapons.weapon() is Lanzamisiles:
			await _sec(0.6)  # vuelo del misil
		var w := player.weapons.weapon()
		var ok := player.weapons.shots_fired > s0 and (not is_instance_valid(e) or e.damage_taken > 0.0)
		names.append("%s %s" % [w.display_name, "OK" if ok else "FALLO"])
		var detail := "" if ok else "disparos=%d cámara=%s enemigo=%s yaw=%.2f pitch=%.2f deslizando=%s" % [player.weapons.shots_fired - s0, player.camera.global_position, e.global_position if is_instance_valid(e) else Vector3.ZERO, player.yaw, player.pitch, player.is_sliding]
		check(ok, "P4-1: %s dispara y hace daño (%.0f de daño)" % [w.display_name, e.damage_taken if is_instance_valid(e) else -1.0], detail)
		await _clear_enemies()


func test_p4_2_weapon_switch() -> void:
	await _reset_player()
	var ok := true
	var w := hud.wheel
	for i in [3, 1, 2, 0]:
		var c := w.center
		touch(3, c, true)
		var dir := (w.slot_position(i) - w.wheel_center).normalized() * w.wheel_radius() * 0.6
		drag(3, c + dir, dir)
		touch(3, c + dir, false)
		if player.weapons.current != i:
			ok = false
	check(ok, "P4-2: la rueda cambia a cada una de las %d armas, al instante" % player.weapons.count())
	# Cambiar mientras se dispara no bloquea nada.
	player.weapons.select(2)
	var p := look_point()
	touch(1, p, true)
	await _hold()
	player.weapons.select(0)
	await _frames(2)
	check(hud.look_zone.is_firing() and player.weapons.current == 0, "P4-2: cambiar de arma mientras se dispara no corta el gesto")
	touch(1, p, false)


func _wait_damage(seconds: float) -> float:
	var h0 := player.health
	var hits := [0]
	var cb := func(_a, _f): hits[0] += 1
	player.damaged.connect(cb)
	var t := 0.0
	while t < seconds and hits[0] == 0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	player.damaged.disconnect(cb)
	return 100.0 - player.health if hits[0] > 0 else 0.0


func test_p4_3_enemies_attack() -> void:
	var cases := [["condenado", Vector3(0, 0, -8), 6.0], ["desgarrador", Vector3(0, 0, -8), 6.0],
		["calavera", Vector3(0, 4.5, -8), 6.0], ["verdugo", Vector3(0, 0, -6), 6.0], ["ejecutor", Vector3(0, 0, -14), 14.0]]
	for c in cases:
		await _reset_player()
		await _clear_enemies()
		var e := _arena().spawn(c[0], c[1])
		e.global_position = c[1]
		var dmg := await _wait_damage(c[2])
		var started := e.attacks_started if is_instance_valid(e) else 1
		check(dmg > 0.0 and started > 0, "P4-3: %s detecta y ataca al jugador quieto (%.0f de daño)" % [c[0], dmg])
	await _clear_enemies()


func test_p4_3b_dodge() -> void:
	# Correr de lado desde el aviso evita casi toda la ráfaga de la minigun del Blindado.
	await _reset_player()
	await _clear_enemies()
	player.global_position = Vector3(-36, 0.1, 20)
	var b := _arena().spawn("verdugo", Vector3(-4, 0, 4)) as Verdugo
	b.global_position = Vector3(-4, 0, 4)
	b.cooldown = 0.2
	for i in 300:
		await get_tree().physics_frame
		if b.state == Verdugo.State.WINDUP:
			break
	var h0 := player.health
	# Con el joystick táctil: la entrada de teclado anula move_input si se pone a mano.
	var c := stick_center()
	player.set_sprint(true)
	touch(0, c, true)
	drag(0, c + Vector2(200, 0), Vector2(200, 0))
	await _sec(3.5)
	touch(0, c + Vector2(200, 0), false)
	check(player.global_position.x > 0.0 and b.bullets >= 15 and h0 - player.health <= 20.0, "P4-3: correr de lado esquiva la minigun del Blindado (%d balas, %.0f de daño)" % [b.bullets, h0 - player.health], "x=%.0f" % player.global_position.x)
	await _clear_enemies()


func test_p4_4_enemies_take_damage() -> void:
	await _reset_player()
	await _clear_enemies()
	# Arma de precisión para medir el daño: el Cañón voltaico (un rayo, sin dispersión).
	# Se le llena la batería antes de cada disparo para no esperar su recarga de 3 s.
	var saved: Weapon = player.weapons.weapons[0]
	var volt := WeaponRegistry.create("voltaico") as CanonVoltaico
	volt.refill()
	player.weapons.weapons[0] = volt
	player.weapons.select(1)
	player.weapons.select(0)
	var dmg := volt.damage
	# Cabeza (punto débil) frente a cuerpo.
	var e := _spawn_frozen("condenado", Vector3(0, 0, -2))
	e.max_health = 5000.0
	e.health = 5000.0
	var killed := [false]
	e.killed.connect(func(_x): killed[0] = true)
	await _frames(2)
	_aim_at(e.global_position + Vector3(0, 0.9, 0))
	volt.energy = 1.0
	await _fire_hold(0.4)
	var body := e.damage_taken
	await _sec(0.3)
	_aim_at(e.global_position + Vector3(0, 1.72, 0))
	var before := e.damage_taken
	volt.energy = 1.0
	player.weapons.cooldown = 0.0
	await _fire_hold(0.4)
	var head := e.damage_taken - before
	check(body > 0.0 and head >= body * 1.9, "P4-4: el punto débil hace daño crítico (cuerpo %.0f, cabeza %.0f)" % [body, head])
	# Muerte: animación corta y desaparece.
	e.health = 300.0
	for k in 6:
		if not is_instance_valid(e) or not e.alive:
			break
		volt.energy = 1.0
		player.weapons.cooldown = 0.0
		await _fire_hold(0.35)
		await _sec(0.26)
	await _sec(1.0)
	check(killed[0] and not is_instance_valid(e) and _arena().alive_enemies.is_empty(), "P4-4: el enemigo muere al llegar a 0, hace su animación y desaparece")
	# Blindaje del Verdugo: el cuerpo recibe poco daño; el núcleo del pecho, crítico.
	var b := _spawn_frozen("verdugo", Vector3(0, 0, -4))
	b.rotation.y = PI  # mira al jugador
	b.max_health = 5000.0
	b.health = 5000.0
	await _frames(2)
	_aim_at(b.global_position + Vector3(0.55, 1.0, 0))
	volt.energy = 1.0
	player.weapons.cooldown = 0.0
	await _fire_hold(0.4)
	var armored := b.damage_taken
	_aim_at(b.global_transform * Vector3(0, 1.85, -0.55))
	volt.energy = 1.0
	player.weapons.cooldown = 0.0
	await _fire_hold(0.4)
	var core := b.damage_taken - armored
	check(armored > 0.0 and armored <= dmg * 0.36 and core >= dmg * 2.4, "P4-4: el blindaje del Verdugo reduce el daño y el núcleo del pecho recibe crítico (%.1f / %.1f)" % [armored, core])
	player.weapons.weapons[0] = saved
	# Las explosiones también le dañan (reducidas por el blindaje).
	player.weapons.select(3)
	player.weapons.cooldown = 0.0
	var before_m := b.damage_taken
	_aim_at(b.global_position + Vector3(0, 1.2, 0))
	await _fire_hold(0.4)
	await _sec(1.0)
	check(b.damage_taken > before_m, "P4-4: la explosión del misil daña al Verdugo (%.0f)" % (b.damage_taken - before_m))
	await _clear_enemies()


func test_p4_5_fire_while_moving() -> void:
	# Deslizándose: Burst Cola contra un enemigo delante.
	await _reset_player()
	await _clear_enemies()
	var e := _spawn_frozen("verdugo", Vector3(0, 0, -14))
	e.rotation.y = PI  # mira al jugador
	player.weapons.select(2)
	await _frames(2)
	var c := stick_center()
	player.set_sprint(true)
	touch(0, c, true)
	drag(0, c + Vector2(0, -200), Vector2(0, -200))
	await _frames(5)
	touch(2, jump_center(), true)
	await _sec(0.2)
	_aim_at(e.global_transform * Vector3(0, 1.85, -0.55))
	var p := look_point()
	touch(1, p, true)
	await _sec(0.5)
	var sliding := player.is_sliding
	var dmg := e.damage_taken
	touch(1, p, false)
	touch(2, jump_center(), false)
	touch(0, c, false)
	check(sliding and dmg > 0.0, "P4-5: disparar mientras te deslizas (%.0f de daño)" % dmg)
	# Saltando: un tiro de Matadora en el aire.
	await _reset_player()
	await _clear_enemies()
	var t := _spawn_frozen("verdugo", Vector3(0, 0, -6))
	t.rotation.y = PI
	player.weapons.select(0)
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)
	await _frames(6)
	_aim_at(t.global_transform * Vector3(0, 1.85, -0.55))
	touch(1, look_point(), true)
	touch(1, look_point(), false)  # toque rápido: un tiro (semiautomática)
	var air := t.damage_taken
	check(not player.is_on_floor() and air > 0.0, "P4-5: saltar y disparar en el aire (%.1f de daño)" % air)
	# Corriendo por la pared.
	await _place_at_wall()
	await _clear_enemies()
	var w := _spawn_frozen("verdugo", Vector3(-17, 0, -26))
	var ok := await _start_wallrun()
	player.weapons.select(0)  # Matadora: impacto instantáneo
	var dmg_w := 0.0
	if ok:
		touch(1, look_point(), true)
		for i in 30:
			_aim_at(w.global_position + Vector3(0, 1.0, 0))
			await get_tree().physics_frame
		dmg_w = w.damage_taken
		touch(1, look_point(), false)
	touch(0, stick_center(), false)
	check(ok and dmg_w > 0.0, "P4-5: disparar durante el wall-run y acertar (%.0f de daño)" % dmg_w)
	await _clear_enemies()


func test_p4_arena_flow() -> void:
	await _reset_player()
	var a := _arena()
	var started := []
	var cleared := []
	var cb1 := func(n): started.append(n)
	var cb2 := func(n): cleared.append(n)
	a.wave_started.connect(cb1)
	a.wave_cleared.connect(cb2)
	a.start(1)
	var t := 0.0
	while not a.queue.is_empty() and t < 6.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	for e in a.alive_enemies.duplicate():
		e.apply_area_damage(9999.0, e.global_position)
	await _sec(3.5)
	check(cleared.has(1) and started.has(2), "P4: al eliminar la oleada 1 empieza la 2 (%s / %s)" % [str(started), str(cleared)])
	# Al morir se reaparece al instante y la oleada vuelve a empezar.
	var n_before := started.size()
	player.take_damage(1000.0, player.global_position + Vector3(0, 0, -3))
	await _frames(2)
	check(player.health == Player.HEALTH_MAX and started.size() > n_before and started.back() == 2, "P4: al morir reapareces con la vida llena y la oleada vuelve a empezar")
	a.wave_started.disconnect(cb1)
	a.wave_cleared.disconnect(cb2)
	await _clear_enemies()
	# Recuperación de vida con el tiempo.
	player.take_damage(40.0, player.global_position + Vector3(3, 0, 0))
	await _sec(1.5)
	var h1 := player.health
	await _sec(1.5)
	check(h1 == 60.0 and player.health > h1, "P4: la vida se recupera con el tiempo tras 2 s sin daño (%.0f -> %.0f)" % [h1, player.health])


func test_p4_7_performance() -> void:
	# Mide el coste de CPU de la lógica con 10 enemigos activos y disparo continuo.
	# OJO: es la CPU de este servidor, no un móvil. No mide el dibujado (no hay GPU).
	await _reset_player()
	await _clear_enemies()
	var a := _arena()
	var kinds := ["condenado", "desgarrador", "calavera", "verdugo", "ejecutor", "condenado", "desgarrador", "calavera", "condenado", "ejecutor"]
	for i in kinds.size():
		var e := a.spawn(kinds[i], Arena.spawn_list[i % Arena.spawn_list.size()])
		e.global_position = Arena.spawn_list[i % Arena.spawn_list.size()]
	player.weapons.select(2)
	var p := look_point()
	touch(1, p, true)
	var samples := 0
	var phys := 0.0
	var proc := 0.0
	var worst := 0.0
	for i in 120:
		await get_tree().physics_frame
		var ph := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		phys += ph
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		worst = maxf(worst, ph)
		samples += 1
	touch(1, p, false)
	phys /= samples
	proc /= samples
	print("RENDIMIENTO: física %.2f ms de media (peor %.2f ms), proceso %.2f ms, enemigos vivos %d" % [phys, worst, proc, a.alive_enemies.size()])
	check(phys < 8.0, "P4-7: lógica de combate con 10 enemigos: %.2f ms de física por paso en esta CPU (presupuesto 16,6 ms)" % phys)
	await _clear_enemies()


# ------------------------------------------------------------------ Fase 5: integración

## Enemigos atascados: el jugador (invulnerable) se queda en sitios difíciles y los enemigos
## deben acercarse. Atascado = a más de 4 m y moviéndose menos de 0,5 m en 3 s.
func test_p5_enemies_not_stuck() -> void:
	await _reset_player()
	player.invulnerable = true
	var spots := {"centro": Vector3(0, 0.1, 0), "plataforma alta": Vector3(18, 4.1, -15),
		"pasillo entre paredes": Vector3(-25, 0.1, -15), "tras un pilar": Vector3(4, 0.1, -15.5)}
	for spot in spots:
		await _clear_enemies()
		player.global_position = spots[spot]
		player.velocity = Vector3.ZERO
		var i := 0
		for k in ["desgarrador", "desgarrador", "verdugo", "condenado", "condenado", "calavera", "ejecutor"]:
			var pnt: Vector3 = Arena.spawn_list[i % Arena.spawn_list.size()]
			i += 3
			_arena().spawn(k, pnt).global_position = pnt
		var last := {}
		var path := {}  # recorrido acumulado (no desplazamiento: los que disparan van y vienen de lado)
		var prev := {}
		var stuck: Array[String] = []
		for t in 10 * 60:
			await get_tree().physics_frame
			player.global_position = spots[spot]
			for e: Enemy in _arena().alive_enemies:
				var eid: int = e.get_instance_id()
				if prev.has(eid):
					path[eid] = float(path.get(eid, 0.0)) + e.global_position.distance_to(prev[eid])
				prev[eid] = e.global_position
			if t % 180 == 179:
				for e: Enemy in _arena().alive_enemies:
					var id: int = e.get_instance_id()
					var d: float = Vector2(e.global_position.x - player.global_position.x, e.global_position.z - player.global_position.z).length()
					# A distancia: los que disparan pueden quedarse quietos si te ven. Si el jugador está en una plataforma
					# alta, los enemigos de suelo esperan al pie (no pueden subir): no es atasco.
					var ranged_ok := not (e is Desgarrador) and e.can_see_player()
					var waiting_below := player.global_position.y - e.global_position.y > 2.0 and d < 9.0
					if last.has(id) and (float(path.get(id, 0.0)) < 0.5 or (e is Desgarrador and e.global_position.distance_to(last[id]) < 0.5)) and d > 4.0 and not ranged_ok and not waiting_below:
						stuck.append("%s en %s" % [e.enemy_name, str(e.global_position.snapped(Vector3.ONE))])
					last[id] = e.global_position
					path[id] = 0.0
		var out := 0
		for e: Enemy in _arena().alive_enemies:
			if e.global_position.y < -1.0 or absf(e.global_position.x) > 40.0 or absf(e.global_position.z) > 40.0:
				out += 1
		check(stuck.is_empty() and out == 0, "P5: ningún enemigo se queda atascado ni sale de la sala (jugador en %s)" % spot, str(stuck))
	player.invulnerable = false
	await _clear_enemies()


## Partida real simulada con dedos: oleadas reales, el "jugador" se mueve con el joystick,
## apunta arrastrando el mismo dedo que dispara, salta, se desliza y cambia de arma con la rueda.
func test_p5_bot_fight() -> void:
	await _reset_player()
	await _clear_enemies()
	player.global_position = Vector3(0, 0.1, 0)
	var a := _arena()
	var kills0 := a.kills
	var deaths0 := player.deaths
	Arena.wave_list = Arena.WAVES  # oleadas de varios enemigos (la sala empieza de uno en uno)
	a.start(1)
	var screen := get_tree().root.get_visible_rect().size
	var k := float(get_tree().root.get_node("/root/Settings").get_value("look_sensitivity")) * PI / screen.y
	var c := stick_center()
	var r := hud.move_stick.radius()
	var lp := look_point()
	touch(0, c, true)
	touch(1, lp, true)
	var finger_pos := lp
	var still := 22  # el dedo se queda quieto 0,3 s para entrar en modo disparo (regla de Sergio)
	var shots0 := player.weapons.shots_fired
	var dmg0 := player.weapons.damage_dealt
	var switches := 0
	var switch_ok := 0
	var jumps := [0]
	var cbj := func(_n): jumps[0] += 1
	player.jumped.connect(cbj)
	var slides := 0
	var worst_phys := 0.0
	var sum_phys := 0.0
	var max_enemies := 0
	var frames := 0
	var slide_left := 0
	var wave_max := 1
	# El combate depende del azar (oleadas, rebotes, misiles que fallan): dura 50 s y, si aún no
	# hay daño y bajas suficientes, sigue hasta 100 s. Lo que se exige no cambia.
	for f in 100 * 60:
		if f >= 50 * 60 and player.weapons.damage_dealt - dmg0 > 100.0 and a.kills > kills0:
			break
		frames += 1
		await get_tree().physics_frame
		var ph := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		worst_phys = maxf(worst_phys, ph)
		sum_phys += ph
		max_enemies = maxi(max_enemies, a.alive_enemies.size())
		wave_max = maxi(wave_max, a.wave)
		# Joystick: avanza en zigzag.
		var ang := sin(f / 60.0 * 1.3) * 1.2
		var d := Vector2(sin(ang), -cos(ang)) * r * 0.95
		drag(0, c + d, Vector2.ONE)
		# Apuntar: arrastra hacia el enemigo visible más cercano.
		var best: Enemy = null
		var best_d := 1e9
		for e: Enemy in a.alive_enemies:
			var dd := e.global_position.distance_to(player.global_position)
			if dd < best_d and e.can_see_player():
				best = e
				best_d = dd
		if still > 0:
			still -= 1
		elif best:
			var to := best.global_position + Vector3(0, 0.9, 0) - player.camera.global_position
			var want_yaw := atan2(-to.x, -to.z)
			var want_pitch := atan2(to.y, Vector2(to.x, to.z).length())
			var rel := Vector2(wrapf(player.yaw - want_yaw, -PI, PI) / k, (player.pitch - want_pitch) / k)
			rel = rel.limit_length(70.0)
			# Mantiene el dedo dentro de la zona derecha (como haría un pulgar).
			if finger_pos.x + rel.x > screen.x * 0.97 or finger_pos.x + rel.x < screen.x * 0.55 or finger_pos.y + rel.y < screen.y * 0.25 or finger_pos.y + rel.y > screen.y * 0.75:
				touch(1, finger_pos, false)
				finger_pos = lp
				touch(1, finger_pos, true)
				still = 22
			else:
				finger_pos += rel
				drag(1, finger_pos, rel)
		# Salto cada 2 s; deslizamiento cada 5 s.
		if f % 120 == 60:
			touch(2, jump_center(), true)
			touch(2, jump_center(), false)
		if f % 300 == 200 and player.is_on_floor():
			touch(2, jump_center(), true)
			slide_left = 30
			slides += 1
		if slide_left > 0:
			slide_left -= 1
			if slide_left == 0:
				touch(2, jump_center(), false)
		# Cambio de arma con la rueda cada 6 s (dedo 3, sin soltar los otros).
		if f % 360 == 340:
			var target := (player.weapons.current + 1) % player.weapons.count()
			var w := hud.wheel
			touch(3, w.center, true)
			var dir := (w.slot_position(target) - w.wheel_center).normalized() * w.wheel_radius() * 0.6
			drag(3, w.center + dir, dir)
			touch(3, w.center + dir, false)
			switches += 1
			if player.weapons.current == target:
				switch_ok += 1
		if a.wave >= 3:
			break
	touch(0, c, false)
	touch(1, finger_pos, false)
	touch(2, jump_center(), false)
	player.jumped.disconnect(cbj)
	var kills := a.kills - kills0
	var shots := player.weapons.shots_fired - shots0
	print("PARTIDA: %d s, oleada %d, %d eliminados, %d muertes, %d tiros, %d saltos, %d deslizamientos, cambios de arma %d/%d, enemigos a la vez máx %d, física media %.2f ms (peor %.2f ms)" % [frames / 60, wave_max, kills, player.deaths - deaths0, shots, jumps[0], slides, switch_ok, switches, max_enemies, sum_phys / frames, worst_phys])
	# El "jugador" automático apunta peor que una persona: se comprueba que el combate funciona
	# de principio a fin con solo dedos (daño, bajas), no lo bien que juega.
	var dmg := player.weapons.damage_dealt - dmg0
	check(shots > 50 and dmg > 100.0 and kills >= 1, "P5-6: partida simulada solo con dedos contra varios enemigos (%d tiros, %.0f de daño, %d eliminados, oleada %d, %d muertes)" % [shots, dmg, kills, wave_max, player.deaths - deaths0])
	check(switches > 0 and switch_ok == switches, "P5-5: cambiar de arma con la rueda en pleno combate, sin soltar los otros dedos (%d/%d)" % [switch_ok, switches])
	check(jumps[0] >= 10, "P5-1: moverse, apuntar-disparar y saltar a la vez durante el combate (%d saltos)" % jumps[0])
	check(sum_phys / frames < 8.0, "P5-9: coste de la lógica en combate: %.2f ms de media por paso de física en esta CPU (peor %.2f ms)" % [sum_phys / frames, worst_phys])
	a.stop()
	await _frames(2)


## Encadenar: deslizar -> saltar -> wall-run -> saltar a la otra pared, disparando todo el rato
## y cambiando de arma en el aire.
func test_p5_combo_sequence() -> void:
	await _place_at_wall()
	player.global_position = Vector3(-25, 0.05, 4)
	player.yaw = 0
	player.add_look(0, 0)
	await _frames(3)
	player.weapons.select(2)
	var shots0 := player.weapons.shots_fired
	var c := stick_center()
	var r := hud.move_stick.radius()
	touch(0, c, true)
	drag(0, c + Vector2(0.12, -1).normalized() * r, Vector2.ONE)
	touch(1, look_point(), true)
	await _frames(20)
	touch(2, jump_center(), true)  # deslizar
	await _sec(0.35)
	var slid := player.is_sliding
	touch(2, jump_center(), false)  # al soltar tras deslizar no salta; salto aparte
	await _frames(2)
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)
	var wall := false
	var max_speed := 0.0
	var switched := false
	for i in 120:
		await get_tree().physics_frame
		max_speed = maxf(max_speed, hspeed())
		if player.is_wall_running:
			wall = true
		if not player.is_on_floor() and not switched and i > 10:
			var w := hud.wheel
			touch(3, w.center, true)
			var dir := (w.slot_position(0) - w.wheel_center).normalized() * w.wheel_radius() * 0.6
			drag(3, w.center + dir, dir)
			touch(3, w.center + dir, false)
			switched = player.weapons.current == 0
		if wall and not player.is_wall_running:
			break
	var firing := hud.look_zone.is_firing()
	touch(1, look_point(), false)
	touch(0, c, false)
	var shots := player.weapons.shots_fired - shots0
	# Tras cambiar en el aire a la Matadora (semiautomática) mantener el dedo ya no repite tiros.
	check(slid and wall and switched and firing and shots >= 4, "P5-4: deslizar, saltar, wall-run y cambiar de arma en el aire sin dejar de disparar (%d tiros, máx %.1f m/s)" % [shots, max_speed], "slid=%s wall=%s switched=%s firing=%s" % [slid, wall, switched, firing])


## Miles de pulsaciones aleatorias con hasta 5 dedos; después todo debe seguir respondiendo.
func test_p5_many_presses() -> void:
	await _reset_player()
	await _clear_enemies()
	var screen := get_tree().root.get_visible_rect().size
	var down := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var events := 0
	# Los toques aleatorios pueden abrir la pausa; aquí no se permite salir al menú.
	var to_menu: Button = hud.pause_buttons[3]
	to_menu.disabled = true
	for f in 600:
		for n in 6:
			var idx := rng.randi_range(0, 4)
			var pos := Vector2(rng.randf() * screen.x, rng.randf() * screen.y)
			if down.has(idx):
				if rng.randf() < 0.35:
					touch(idx, down[idx], false)
					down.erase(idx)
				else:
					var np: Vector2 = down[idx] + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
					drag(idx, np, np - down[idx])
					down[idx] = np
			else:
				touch(idx, pos, true)
				down[idx] = pos
			events += 1
		await get_tree().physics_frame
		if hud.edit_panel.visible:
			hud.close_editor()
		if hud.is_paused():
			hud.resume()
	to_menu.disabled = false
	for idx in down:
		touch(idx, down[idx], false)
	await _frames(3)
	var clean := hud.router.owner_of.is_empty() and player.move_input == Vector2.ZERO and not hud.look_zone.is_firing() and not player.is_sliding
	check(clean, "P5-8: tras %d eventos táctiles aleatorios con 5 dedos no queda ningún dedo ni control enganchado" % events, "owners=%s move=%s" % [str(hud.router.owner_of), str(player.move_input)])
	await _reset_player()
	await _wait_floor()
	# Y todo sigue respondiendo.
	var c := stick_center()
	touch(0, c, true)
	drag(0, c + Vector2(0, -hud.move_stick.radius()), Vector2(0, -50))
	await _frames(5)
	var moving := hspeed() > 5.0
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)
	await _frames(4)
	var jumped := player.velocity.y > 0.0
	var s0 := player.weapons.shots_fired
	player.weapons.select(2)
	touch(1, look_point(), true)
	await _hold()
	await _frames(6)
	var fired := player.weapons.shots_fired > s0
	touch(1, look_point(), false)
	touch(0, c, false)
	check(moving and jumped and fired, "P5-8: después de esas pulsaciones moverse, saltar y disparar siguen funcionando", "moving=%s jumped=%s fired=%s" % [moving, jumped, fired])


## Reiniciar oleadas, morir y volver a cargar la escena completa varias veces.
func test_p5_restart_and_reload() -> void:
	var a := _arena()
	a.start(2)
	await _sec(2.0)
	for i in 3:
		a.restart_wave()
		await _frames(90)
	var enemies_in_tree := get_tree().get_nodes_in_group("enemies").size()
	check(enemies_in_tree > 0 and enemies_in_tree == a.alive_enemies.size(), "P5-10: reiniciar la oleada 3 veces no deja enemigos sueltos (%d en escena, %d vivos)" % [enemies_in_tree, a.alive_enemies.size()])
	player.take_damage(1000.0, player.global_position + Vector3(1, 0, 0))
	await _frames(5)
	check(player.health == Player.HEALTH_MAX and player.is_inside_tree(), "P5-10: morir y reaparecer en mitad de una oleada")
	a.stop()
	# Recarga completa de la partida, 3 veces, midiendo tiempo de carga y objetos en memoria.
	var objs: Array[int] = []
	var load_ms: Array[int] = []
	for i in 3:
		hud.router.release_all()
		main.queue_free()
		await _frames(3)
		objs.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		var t0 := Time.get_ticks_msec()
		main = load("res://main.tscn").instantiate()
		get_tree().root.add_child(main)
		load_ms.append(Time.get_ticks_msec() - t0)
		await _frames(10)
		player = main.player
		hud = main.hud
		main.arena.start(1)
		await _sec(1.5)
		main.arena.stop()
	await _wait_floor()
	var c := stick_center()
	touch(0, c, true)
	drag(0, c + Vector2(0, -hud.move_stick.radius()), Vector2(0, -50))
	await _frames(5)
	var moving := hspeed() > 5.0
	touch(0, c, false)
	print("RECARGA: objetos tras liberar %s, carga %s ms, memoria estática %.1f MB" % [str(objs), str(load_ms), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	check(moving and absi(objs[2] - objs[1]) < 50, "P5-10: recargar la partida 3 veces funciona y no acumula objetos (%s)" % str(objs))
	check(load_ms.max() < 1500, "P5: la partida carga en %d ms en esta CPU" % load_ms.max())


# ------------------------------------------------------------------ Fase 7: movimiento ultrarrápido

## Empieza al fondo de la sala para tener recorrido a 12 m/s.
func _p7_start() -> void:
	await _reset_player()
	player.global_position = Vector3(0, 0.1, 30)
	player.yaw = 0.0
	player.add_look(0, 0)
	await _frames(3)
	player.set_sprint(true)          # las pruebas P7 son corriendo


func _stick(v: Vector2) -> void:
	var c := stick_center()
	var r := hud.move_stick.radius()
	drag(0, c + v * r, v * r)


func test_p7_walk_and_run() -> void:
	await _p7_start()
	var c := stick_center()
	touch(0, c, true)
	_stick(Vector2(0, -0.5))
	await _frames(12)
	var walk := hspeed()
	_stick(Vector2(0, -1.5))
	var t_full := -1
	for i in 30:
		await get_tree().physics_frame
		if hspeed() >= player.move_speed() - 0.1 and t_full < 0:
			t_full = i + 1
	var run := hspeed()
	touch(0, c, false)
	var stop_frames := 0
	for i in 30:
		await get_tree().physics_frame
		stop_frames = i + 1
		if hspeed() < 0.1:
			break
	check(walk > player.walk_speed() * 0.45 and walk < player.walk_speed(), "P7-1: joystick a medias = caminar (%.1f m/s)" % walk)
	check(absf(run - player.move_speed()) < 0.2, "P7-2: joystick al borde con sprint = correr a %.1f m/s (antes 13)" % run)
	check(t_full > 0 and t_full <= 8, "P7-1: de medio joystick a correr en %d fotogramas (%.2f s)" % [t_full, t_full / 60.0])
	check(stop_frames <= 8, "P7-1: al soltar se para en %d fotogramas, sin deslizar como sobre hielo" % stop_frames)


func test_p7_direction_change() -> void:
	await _p7_start()
	var c := stick_center()
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	await _frames(20)
	_stick(Vector2(1.5, 0))  # 90°: de frente a la derecha
	await _frames(2)
	var v := Vector2(player.velocity.x, player.velocity.z)
	var right := Vector2(1, 0)
	var side_ok := v.normalized().dot(right) > 0.98 and v.length() > player.move_speed() - 0.5
	var side_speed := v.length()
	_stick(Vector2(-1.5, 0))  # 180°
	await _frames(2)
	v = Vector2(player.velocity.x, player.velocity.z)
	var back_ok := v.normalized().dot(-right) > 0.98 and v.length() > player.move_speed() * 0.9
	touch(0, c, false)
	check(side_ok, "P7-3: giro de 90° en 2 fotogramas sin perder velocidad (%.1f m/s)" % side_speed)
	check(back_ok, "P7-3: media vuelta en 2 fotogramas a %.1f m/s" % v.length())


func test_p7_jump_keeps_momentum() -> void:
	# Correr, deslizar y saltar desde el deslizamiento: en el aire se conserva el impulso.
	await _p7_start()
	var c := stick_center()
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	await _frames(15)
	touch(2, jump_center(), true)
	await _sec(0.35)  # mantener = deslizar
	var before := hspeed()
	touch(2, jump_center(), false)  # soltar termina el deslizamiento...
	await _frames(2)
	touch(2, jump_center(), true)   # ...y un toque rápido salta
	touch(2, jump_center(), false)
	await _frames(3)
	var took_off := not player.is_on_floor()
	var min_air := 999.0
	var frames_air := 0
	for i in 60:
		await get_tree().physics_frame
		if player.is_on_floor():
			break
		frames_air += 1
		min_air = minf(min_air, hspeed())
	var landed := hspeed()
	await _sec(0.6)
	var later := hspeed()
	touch(0, c, false)
	var keep: float = Settings.get_value("jump_keep")
	var expect: float = player.move_speed() + (before - player.move_speed()) * keep - 0.5
	check(took_off and frames_air > 10 and min_air >= expect, "P7-4: saltar desde el deslizamiento conserva el impulso en el aire (%.1f -> mínimo %.1f m/s en %d fotogramas)" % [before, min_air, frames_air])
	check(landed > player.move_speed() + 2.0 and absf(later - player.move_speed()) < 0.5, "P7-4: al aterrizar la velocidad sobrante se pierde poco a poco (%.1f -> %.1f m/s a los 0,6 s)" % [landed, later])
	# Saltar corriendo no frena.
	await _p7_start()
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	await _frames(15)
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)
	await _frames(15)
	var air_run := hspeed()
	# Tirar del joystick hacia atrás en el aire frena (para aterrizar donde quieras).
	_stick(Vector2(0, 1.5))
	await _frames(10)
	var braked := hspeed()
	touch(0, c, false)
	await _wait_floor()
	check(absf(air_run - player.move_speed()) < 0.3, "P7-4: saltar corriendo mantiene %.1f m/s en el aire" % air_run)
	check(braked < air_run - 8.0, "P7-4: joystick hacia atrás frena en el aire (%.1f -> %.1f m/s en 10 fotogramas)" % [air_run, braked])


func test_p7_run_jump_slide() -> void:
	# Correr -> saltar -> mantener el botón al caer = deslizar al aterrizar, sin perder velocidad.
	await _p7_start()
	var c := stick_center()
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	await _frames(15)
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)
	await _sec(0.5)  # fuera de la ventana de doble salto, aún en el aire
	var in_air := not player.is_on_floor()
	touch(2, jump_center(), true)  # mantener al caer
	var slid := false
	var peak := 0.0
	var min_speed := 999.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 900:
		await get_tree().physics_frame
		min_speed = minf(min_speed, hspeed())
		if player.is_sliding:
			slid = true
			peak = maxf(peak, hspeed())
	touch(2, jump_center(), false)
	await _frames(2)
	touch(2, jump_center(), true)
	touch(2, jump_center(), false)  # y otra vez a saltar desde el deslizamiento
	await _frames(4)
	var jumped_again := not player.is_on_floor()
	touch(0, c, false)
	await _wait_floor()
	check(in_air and slid and peak > player.move_speed() + 6.0, "P7-5: carrera -> salto -> deslizamiento al aterrizar (pico %.1f m/s)" % peak, "en el aire=%s deslizó=%s" % [in_air, slid])
	check(min_speed > player.move_speed() - 1.0, "P7-5: en toda la transición no baja de correr (mínimo %.1f m/s)" % min_speed)
	check(jumped_again, "P7-5: desde el deslizamiento se vuelve a saltar")


func test_p7_small_bumps() -> void:
	# Un bordillo de 0,35 m no para al jugador; un muro de 1 m sí.
	await _p7_start()
	var low := _bump(Vector3(0, 0.175, 22), Vector3(6, 0.35, 1))
	var c := stick_center()
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	var steps0 := player.steps_climbed
	var min_speed := 999.0
	for i in 66:
		await get_tree().physics_frame
		if i > 8:
			min_speed = minf(min_speed, hspeed())
	var over := player.global_position.z < 20.5
	touch(0, c, false)
	low.queue_free()
	await _p7_start()
	var high := _bump(Vector3(0, 0.5, 22), Vector3(6, 1.0, 1))
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	await _frames(66)
	var blocked := player.global_position.z > 22.4
	touch(0, c, false)
	high.queue_free()
	await _frames(2)
	check(over and player.steps_climbed > steps0 and min_speed > player.move_speed() - 3.0, "P7-6: un bordillo de 0,35 m se sube sin frenar (mínimo %.1f m/s)" % min_speed)
	check(blocked, "P7-6: un obstáculo de 1 m sigue parando (hay que saltarlo)")


func _bump(pos: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	main.add_child(b)
	b.global_position = pos
	return b


func test_p7_fov() -> void:
	await _p7_start()
	var c := stick_center()
	touch(0, c, true)
	_stick(Vector2(0, -1.5))
	await _sec(0.6)
	var fov_run := player.camera.fov
	touch(2, jump_center(), true)
	var fov_max := 0.0
	var max_step := 0.0
	var prev := player.camera.fov
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 900:
		await get_tree().process_frame
		fov_max = maxf(fov_max, player.camera.fov)
		max_step = maxf(max_step, absf(player.camera.fov - prev))
		prev = player.camera.fov
	touch(2, jump_center(), false)
	touch(0, c, false)
	await _wait_floor()
	check(absf(fov_run - Player.FOV_BASE) < 0.5, "P7-2: corriendo el campo de visión no cambia (%.1f°)" % fov_run)
	check(fov_max > Player.FOV_BASE + 3.0 and fov_max <= Player.FOV_BASE + Player.FOV_BOOST, "P7-2: deslizando se abre progresivamente hasta %.1f° (máx. +%d°)" % [fov_max, int(Player.FOV_BOOST)])
	check(max_step < 1.0, "P7-2: sin tirones de cámara (cambio máximo %.2f° por fotograma)" % max_step)
