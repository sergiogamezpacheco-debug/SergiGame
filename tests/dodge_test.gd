extends Node
## Pruebas de la esquiva lateral. Usa eventos táctiles reales por el mismo camino que Android.
## godot --headless --fixed-fps 60 --path . res://tests/dodge_test.tscn

var main: Node
var player: Player
var hud: Hud
var settings: Node
var failures := 0
var passed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["equipped_weapons"] = ["cola", "katana", "matadora", "misiles"]
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(14)
	player = main.player
	hud = main.hud
	await test_ground()
	await test_direction_and_camera()
	await test_hold_does_not_repeat()
	await test_four_in_a_row()
	await test_not_enough()
	await test_recovery()
	await test_air()
	await test_jump_and_double_jump()
	await test_slide()
	await test_wallrun()
	await test_fire_and_look()
	await test_walls()
	await test_enemies()
	await test_step()
	await test_damage()
	await test_respawn_and_pause()
	await test_animation()
	await test_loading()
	await test_layout()
	print("\nPasadas: %d  Fallidas: %d" % [passed, failures])
	settings.reset_all()
	settings.save_settings()
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ utilidades

func check(cond: bool, text: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + text + ("" if cond or detail == "" else "  -> " + detail))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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


func tap(side: int) -> void:
	var c := (hud.dodge_left if side < 0 else hud.dodge_right).center
	touch(5, c, true)
	touch(5, c, false)


func _floor() -> void:
	for i in 240:
		if player.is_on_floor() and player.velocity.y <= 0.0:
			return
		await get_tree().physics_frame


func _reset(at := Vector3(0, 0.05, 6)) -> void:
	hud.router.release_all()
	player.respawn()
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.weapons.select(0)
	player.global_position = at
	await _frames(3)
	await _floor()
	await _frames(2)
	player.stamina = 100.0


func _box(pos: Vector3, size: Vector3, turn := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	main.add_child(b)
	b.global_position = pos
	b.rotation.y = turn
	return b


func dist() -> float:
	return float(settings.get_value("dodge_distance"))


# ------------------------------------------------------------------ pruebas

func test_ground() -> void:
	for side in [-1, 1]:
		await _reset()
		var p := player.global_position
		tap(side)
		await _frames(14)
		var d := player.global_position - p
		check(absf(d.x - side * dist()) < 0.1 and absf(d.z) < 0.05 and player.is_on_floor(), "Suelo: esquiva %s de %.2f m en 0,2 s" % ["izquierda" if side < 0 else "derecha", absf(d.x)], str(d))
		await _frames(20)
		check(absf(player.global_position.x - p.x - d.x) < 0.02, "Suelo: al terminar no queda inercia")


func test_direction_and_camera() -> void:
	for yaw in [PI / 2.0, 2.2]:
		await _reset()
		player.add_look(-yaw, -0.3)
		var y := player.yaw
		var pi := player.pitch
		var right := player.global_transform.basis.x
		var p := player.global_position
		tap(1)
		await _frames(14)
		var d := player.global_position - p
		check(d.normalized().dot(right) > 0.999 and absf(d.length() - dist()) < 0.1, "Dirección: la derecha es la de la orientación actual (%d°)" % roundi(rad_to_deg(yaw)), str(d))
		check(player.yaw == y and player.pitch == pi, "Cámara: la esquiva no cambia hacia dónde se mira")


func test_hold_does_not_repeat() -> void:
	await _reset()
	var n := player.dodge_count
	touch(5, hud.dodge_right.center, true)
	await _frames(60)
	check(player.dodge_count == n + 1, "Mantener pulsado 1 s hace una sola esquiva")
	touch(5, hud.dodge_right.center, false)
	check(player.dodge_count == n + 1, "Soltar no hace otra")


func test_four_in_a_row() -> void:
	await _reset()
	var p := player.global_position
	var n := player.dodge_count
	var left: Array[float] = []
	for i in 5:
		tap(1 if i % 2 == 0 else -1)
		left.append(player.stamina)
	check(player.dodge_count == n + 4 and str(left) == "[75.0, 50.0, 25.0, 0.0, 0.0]", "Con la barra llena salen 4 esquivas seguidas y la quinta no", str(left))
	await _frames(15)
	check(player.global_position.distance_to(p) < 0.1, "Dos a cada lado: se vuelve al punto de partida")
	await _reset(Vector3(-6, 0.05, 6))
	p = player.global_position
	tap(1)
	await _frames(3)
	tap(1)
	await _frames(15)
	check(absf(player.global_position.x - p.x - dist() * 2.0) < 0.15, "Sin reutilización: pulsar durante una esquiva suma otra entera", "%.2f" % (player.global_position.x - p.x))


func test_not_enough() -> void:
	for pair in [[100.0, 4], [75.0, 3], [50.0, 2], [25.0, 1], [24.9, 0], [0.0, 0]]:
		await _reset()
		player.stamina = pair[0]
		var n := player.dodge_count
		for i in 6:
			tap(1 if i % 2 == 0 else -1)
		check(player.dodge_count - n == pair[1], "Con %.1f %% de estamina: %d esquivas" % pair, str(player.dodge_count - n))
	await _reset()
	player.stamina = 20.0
	var p := player.global_position
	tap(1)
	check(player.stamina == 20.0 and hud.dodge_right._flash > 0.0, "Sin estamina suficiente no gasta nada y el botón avisa")
	await _frames(2)
	check(player.global_position.distance_to(p) < 0.01, "Sin estamina suficiente no se mueve")


func test_recovery() -> void:
	await _reset()
	player.stamina = 0.0
	await _frames(60)
	var normal := player.stamina
	await _reset()
	player.stamina = 25.0
	tap(1)
	await _frames(60)
	check(absf(player.stamina - normal) < 0.5 and normal > 20.0, "Recuperación: igual tras esquivar que tras cualquier otra acción (%.1f y %.1f en 1 s)" % [player.stamina, normal])
	await _frames(240)
	check(player.stamina == 100.0, "Recuperación: vuelve al 100 %")


func test_air() -> void:
	for side in [-1, 1]:
		# Dos saltos idénticos, uno con esquiva: solo debe cambiar la posición lateral.
		var tracks := []
		for with_dodge in [false, true]:
			await _reset()
			player.request_jump()
			await _frames(6)
			var p := player.global_position
			if with_dodge:
				tap(side)
			await _frames(14)
			tracks.append([player.global_position - p, player.velocity])
		var d: Vector3 = tracks[1][0] - tracks[0][0]
		check(absf(d.x - side * dist()) < 0.05 and absf(d.y) < 0.01 and tracks[0][1].is_equal_approx(tracks[1][1]), "Aire: esquiva %s sin alterar la altura ni la velocidad del salto" % ("izquierda" if side < 0 else "derecha"), str(tracks))


func test_jump_and_double_jump() -> void:
	await _reset()
	tap(1)
	await _frames(2)
	check(player.request_jump() and player.velocity.y > 9.0, "Salto en mitad de una esquiva")
	await _frames(15)
	tap(-1)
	await _frames(2)
	check(player.can_air_jump() and player.request_double_jump() and player.velocity.y > 9.0, "Doble salto en mitad de una esquiva: la esquiva no lo gasta")
	# Botones a la vez: el salto sigue siendo salto.
	await _reset()
	var j := player.jump_count
	touch(2, hud.jump_button.center, true)
	tap(1)
	touch(2, hud.jump_button.center, false)
	check(player.jump_count == j + 1, "Pulsar salto y esquiva a la vez hace las dos cosas")


func test_slide() -> void:
	await _reset(Vector3(0, 0.05, 14))
	player.move_input = Vector2(0, 1)
	await _frames(14)
	player.start_slide()
	await _frames(5)
	var dir := player.slide_dir
	var x := player.global_position.x
	tap(1)
	await _frames(14)
	check(player.is_sliding and player.slide_dir == dir and absf(player.global_position.x - x - dist()) < 0.1, "Deslizamiento: la esquiva se suma y se sigue deslizando igual", "x %.2f slide %s" % [player.global_position.x - x, player.is_sliding])
	player.stop_slide()
	player.move_input = Vector2.ZERO


func _wallrun() -> bool:
	await _reset(Vector3(-20.8, 0.05, -5))
	var c := hud.move_stick.center
	touch(0, c, true)
	drag(0, c + Vector2(-150, -150), Vector2(-150, -150))
	await _frames(2)
	player.request_jump()
	for i in 90:
		await get_tree().physics_frame
		if player.is_wall_running:
			return true
	return false


func test_wallrun() -> void:
	for away in [true, false]:
		if not await _wallrun():
			check(false, "Pared: no se pudo empezar la carrera")
			continue
		await _frames(4)
		player.stamina = 100.0
		var side := signi(roundi(player.global_transform.basis.x.dot(player.wall_normal) * 10.0))
		var n := player.wall_normal
		var p := player.global_position
		var jumps := player.jumps_used
		if away:
			tap(side)
			await _frames(3)
			check(not player.is_wall_running and (player.global_position - p).dot(n) > 1.0, "Pared: esquivar hacia fuera te suelta de ella")
			check(player.jumps_used == jumps and player.can_air_jump(), "Pared: después sigue disponible el doble salto")
		else:
			tap(-side)
			await _frames(3)
			check(player.is_wall_running and absf((player.global_position - p).dot(n)) < 0.05, "Pared: esquivar contra ella no la atraviesa ni corta la carrera")
		touch(0, hud.move_stick.center, false)
	# Sin esquivar, engancharse sigue funcionando justo después de una esquiva.
	await _reset()


func test_fire_and_look() -> void:
	await _reset()
	var s := get_tree().root.get_visible_rect().size
	var p := Vector2(s.x * 0.72, s.y * 0.5)
	touch(1, p, true)
	for i in 40:
		await get_tree().process_frame
		if player.weapons.trigger_held:
			break
		OS.delay_msec(12)
	var shots := player.weapons.shots_fired
	check(player.weapons.trigger_held, "Disparo: activo antes de esquivar")
	for side in [1, -1]:
		tap(side)
		drag(1, p + Vector2(20 * side, 0), Vector2(20, 0))
		await _frames(15)
	check(player.weapons.trigger_held and player.weapons.shots_fired > shots + 1, "Disparo: sigue disparando durante las esquivas (%d disparos)" % (player.weapons.shots_fired - shots))
	check(absf(player.yaw) > 0.05, "Cámara: se puede girar mientras se esquiva")
	touch(1, p, false)


func test_walls() -> void:
	for t in [0.2, 0.05]:
		await _reset()
		var w := _box(Vector3(2.0, 2, 6), Vector3(t, 4, 6))
		await _frames(2)
		for i in 4:
			tap(1)
		await _frames(15)
		check(player.global_position.x < 1.65 and player.global_position.x > 1.4, "Pared de %.2f m: cuatro esquivas a la vez no la atraviesan" % t, str(player.global_position))
		w.queue_free()
		await _frames(2)
	await _reset()
	var diagonal := _box(Vector3(2.5, 2, 6), Vector3(0.1, 4, 12), PI / 4.0)
	await _frames(2)
	var p := player.global_position
	tap(1)
	await _frames(15)
	var d := player.global_position - p
	var n := diagonal.global_transform.basis.x
	check((player.global_position - diagonal.global_position).dot(n) < -0.4 and absf(d.z) > 0.5 and absf(d.y) < 0.05, "Pared en ángulo: resbala por ella sin cruzarla ni trepar", str(d))
	diagonal.queue_free()
	# Obstáculo bajo que hay que saltar.
	await _reset()
	var low := _box(Vector3(2.0, 0.5, 6), Vector3(0.4, 1, 6))
	await _frames(2)
	tap(1)
	await _frames(15)
	check(player.global_position.x < 1.45 and player.global_position.y < 0.1, "Obstáculo de 1 m: para la esquiva", str(player.global_position))
	low.queue_free()
	await _frames(2)


func test_enemies() -> void:
	for side in [1, -1]:
		await _reset()
		var e: Enemy = main.arena.spawn("verdugo", Vector3(2.6 * side, 0, 6))
		e.set_physics_process(false)
		e.global_position = Vector3(2.6 * side, 0.05, 6)
		await _frames(2)
		player.invulnerable = true
		for i in 3:
			tap(side)
		await _frames(15)
		check(player.global_position.x * side < 2.3 and absf(player.global_position.x) > 0.5, "Enemigo sólido: la esquiva se para contra él", str(player.global_position))
		# Pegado o dentro de un enemigo se puede salir.
		player.stamina = 100.0
		player.global_position = Vector3(2.6 * side, 0.05, 6)
		await _frames(1)
		tap(-side)
		await _frames(15)
		check(absf(player.global_position.x - 2.6 * side) > 3.0, "Enemigo encima: la esquiva permite salir", str(player.global_position))
		player.stamina = 100.0
		player.global_position = Vector3(0, 0.05, 6)
		e.blocks_player = false
		await _frames(1)
		tap(side)
		await _frames(15)
		check(absf(player.global_position.x) > 4.0, "Enemigo en embestida que ya se dejaba atravesar: no estorba", str(player.global_position))
		player.invulnerable = false
		e.queue_free()
		await _frames(2)


func test_step() -> void:
	await _reset()
	var curb := _box(Vector3(5, 0.15, 6), Vector3(7, 0.3, 6))
	await _frames(2)
	tap(1)
	await _frames(15)
	check(player.global_position.x > 3.5 and player.global_position.y > 0.25, "Bordillo de 0,3 m: se sube sin cortar la esquiva", str(player.global_position))
	curb.queue_free()
	await _frames(2)


func test_damage() -> void:
	await _reset()
	tap(1)
	await _frames(2)
	var h := player.health
	player.take_damage(20.0, player.global_position + Vector3(0, 0, -2))
	check(player.is_dodging() and player.health < h, "Sin invulnerabilidad: a mitad de la esquiva el daño entra")


func test_respawn_and_pause() -> void:
	await _reset()
	tap(1)
	await _frames(1)
	player.respawn()
	var x := player.global_position.x
	await _frames(15)
	check(absf(player.global_position.x - x) < 0.05 and player.stamina == 100.0, "Reaparecer cancela la esquiva en marcha")
	hud.open_pause()
	var n := player.dodge_count
	tap(1)
	check(player.dodge_count == n, "En pausa los botones no responden")
	hud.resume()


func test_animation() -> void:
	await _reset()
	var aim := -player.camera.global_transform.basis.z
	var x := player.global_position.x
	var steps := 0
	var biggest := 0.0
	var lean := 0.0
	tap(1)
	for i in 14:
		await get_tree().physics_frame
		var d := player.global_position.x - x
		x = player.global_position.x
		steps += int(d > 0.01)
		biggest = maxf(biggest, d)
		lean = maxf(lean, player.dodge_lean)
	check(steps >= 10 and biggest < 1.0, "Animación: el recorrido se ve, no es un salto de golpe (%d fotogramas, máximo %.2f m)" % [steps, biggest])
	check(lean > 0.9 and (-player.camera.global_transform.basis.z).is_equal_approx(aim), "Animación: el cuerpo se ladea sin mover la mira")
	await _frames(30)
	check(player.dodge_lean == 0.0 and absf(player.camera.rotation.z) < 0.001, "Animación: al acabar todo vuelve a su sitio")


## Pantalla de carga y preparación previa de las armas (sin ella, el primer misil daba un tirón).
func test_loading() -> void:
	var left := main.get_children().filter(func(n: Node) -> bool: return n is LoadingScreen or n is ShaderWarmup)
	check(left.is_empty(), "Carga: la pantalla y la preparación se quitan solas")
	for w in player.weapons.weapons:
		if w is Lanzamisiles:
			check((w as Lanzamisiles).pool.ready() and not (w as Lanzamisiles)._flash_light.visible, "Lanzamisiles: preparado antes del primer disparo, con la luz apagada")


func test_layout() -> void:
	var j := hud.jump_button
	for s in [Vector2(2400, 1080), Vector2(1280, 720), Vector2(800, 480), Vector2(1600, 1200), Vector2(2520, 1080)]:
		for c in hud.router.controls:
			c.apply_layout(s)
		var bad: Array[String] = []
		for b: DodgeButton in [hud.dodge_left, hud.dodge_right]:
			var r := Rect2(b.center - b.half_extent(), b.half_extent() * 2.0)
			if not Rect2(Vector2.ZERO, s).encloses(r):
				bad.append("fuera de pantalla")
			if r.intersects(Rect2(j.center - j.half_extent(), j.half_extent() * 2.0)):
				bad.append("salto")
			if (b.center.x - j.center.x) * b.side <= 0.0:
				bad.append("lado")
			var circles := [[hud.move_stick.center, hud.move_stick.radius()], [hud.special_button.center, hud.special_button.radius_px()]]
			for id in ["ability1", "ability2"]:
				circles.append([Vector2(settings.DEFAULT_LAYOUT[id]["pos"]) * s, minf(s.x, s.y) * 0.068])
			for k in circles:
				var near: Vector2 = (k[0] as Vector2).clamp(r.position, r.end)
				if near.distance_to(k[0]) < k[1]:
					bad.append("control redondo en %s" % k[0])
		check(bad.is_empty(), "Pantalla %dx%d: botones a los lados del salto sin tapar nada" % [s.x, s.y], str(bad))
	hud.router.relayout()
	settings.set_control("jump", "pos", Vector2(0.55, 0.7))
	check(absf(hud.dodge_left.center.y - j.center.y) < 1.0 and hud.dodge_left.center.x < j.center.x, "Si se mueve el salto en el editor, las esquivas lo siguen")
	settings.set_control("dodge_left", "pos", Vector2(0.4, 0.5))
	settings.save_settings()
	settings.load_settings()
	check(hud.dodge_left.center.distance_to(Vector2(0.4, 0.5) * hud.dodge_left.screen) < 1.0, "Posición propia: se guarda y se recupera")
	settings.reset_layout()
	check(hud.dodge_left.center.y == j.center.y, "Restablecer la disposición los devuelve junto al salto")
