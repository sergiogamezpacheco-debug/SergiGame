extends Node
## Pruebas del árbol general de mejoras: disponibilidad, requisitos, compra, límites, efectos reales en
## el jugador, reinicio y guardado. Usa las mejoras del juego sin depender de sus cantidades.
## Ejecutar:  godot --headless --path . res://tests/upgrades_test.tscn

const MainScript := preload("res://scripts/main.gd")

var failures := 0
var passed := 0
var main: Node
var player: Player


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("" if cond or detail == "" else "  -> " + detail))


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Partida vacía con Maná de sobra y, si se pide, los jefes vencidos.
func _fresh(mana := 1000000, bosses := true) -> void:
	Progression.new_game()
	Settings.values["samurai_defeated"] = bosses
	Settings.values["guardian_defeated"] = bosses
	Progression.add_mana(mana)


## Compra todo lo que se pueda, varias vueltas, como haría un jugador que lo quiere todo.
func _buy_everything() -> void:
	var bought := true
	while bought:
		bought = false
		for id in ProgressionCatalog.upgrades:
			bought = Progression.buy_upgrade(id) or bought


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	MainScript.level_kind = "test"
	test_config()
	test_requirements()
	test_buying()
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	await _frames(10)
	await test_health()
	await test_movement()
	await test_melee()
	await test_limits()
	test_reset()
	await test_save()
	main.queue_free()
	await get_tree().process_frame
	await test_screen()
	Settings.reset_all()
	Progression.new_game()
	print("\n==== MEJORAS: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func test_config() -> void:
	var bad := []
	var stats := {}
	for id in ProgressionCatalog.upgrades:
		var d := ProgressionCatalog.upgrade(id)
		if not (d.get("name", "") != "" and d.get("text", "") != "" and UpgradeConfig.CATEGORIES.has(d.get("category"))
				and d.get("stat") in ProgressionCatalog.STATS and d.get("visual") in UpgradeConfig.VISUAL_PARTS):
			bad.append(id)
		stats[d.get("stat")] = true
		if d.get("ready", true):
			var prices: Array = d["prices"]
			for i in prices.size():
				if prices[i] <= 0 or (i > 0 and prices[i] <= prices[i - 1]):
					bad.append(id)
			if prices.is_empty() or not (d.has("add") or d.has("mult")) or not UpgradeConfig.LIMITS.has(d["stat"]):
				bad.append(id)
		var req: Dictionary = d.get("requires", {})
		for levels: Dictionary in [req.get("upgrades", {})] + req.get("any", []):
			for other in levels:
				if not ProgressionCatalog.upgrades.has(other):
					bad.append(id)
	check(bad.is_empty(), "Configuración: todas las mejoras están completas, con precios crecientes y tope", str(bad))
	check(stats.size() == ProgressionCatalog.STATS.size(), "Configuración: están las diez estadísticas pedidas")


func test_requirements() -> void:
	_fresh(1000000, false)
	var open := []
	var locked := []
	for id in ProgressionCatalog.upgrades:
		match Progression.upgrade_state(id):
			"available": open.append(id)
			"locked": locked.append(id)
	check(open == ["health", "move_speed", "melee_damage"], "Al empezar solo está abierta la raíz de tres ramas", str(open))
	var refused := true
	for id in locked:
		refused = refused and not Progression.buy_upgrade(id)
	check(locked.size() > 0 and refused and Progression.mana() == 1000000, "Bloqueadas: no se pueden comprar ni cobran")
	Progression.buy_upgrade("move_speed")
	check(Progression.upgrade_state("slide_speed") == "available" and Progression.upgrade_state("wallrun_speed") == "locked", "Requisito previo: abre solo la mejora que toca")
	Progression.buy_upgrade("slide_speed")
	check(Progression.upgrade_state("wallrun_speed") == "available", "Caminos distintos: un requisito alternativo basta")
	_buy_everything()
	check(Progression.upgrade_state("health_core") == "locked" and Progression.upgrade_state("move_core") == "locked", "Ramas de jefe: cerradas hasta vencerlo")
	Settings.values["samurai_defeated"] = true
	check(Progression.upgrade_state("health_core") == "available" and Progression.upgrade_state("move_core") == "locked", "Ramas de jefe: cada jefe abre la suya")
	Settings.values["guardian_defeated"] = true
	_buy_everything()
	var missing := []
	for id in ProgressionCatalog.upgrades:
		if Progression.upgrade_state(id) != "max" and ProgressionCatalog.upgrade(id).get("ready", true):
			missing.append(id)
	check(missing.is_empty(), "Todas las mejoras se pueden conseguir en la misma partida", str(missing))
	check(Progression.upgrade_state("energy_max") == "not_ready" and not Progression.buy_upgrade("energy_max"), "Energía: preparada, pero no cobra algo que aún no tendría efecto")
	# Requisito de secreto: preparado para la fase 6, con una mejora solo de esta prueba.
	var real := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = {"p": {"prices": [1], "requires": {"secret": "s"}}}
	var before := Progression.upgrade_state("p")
	Progression.unlock("secrets", "s")
	check(before == "locked" and Progression.upgrade_state("p") == "available", "Requisito de secreto: funciona")
	ProgressionCatalog.upgrades = real


func test_buying() -> void:
	var prices: Array = ProgressionCatalog.upgrade("health")["prices"]
	_fresh(prices[0] - 1)
	check(Progression.upgrade_state("health") == "no_mana" and not Progression.buy_upgrade("health")
		and Progression.mana() == prices[0] - 1 and Progression.upgrade_level("health") == 0, "Sin Maná suficiente no se compra ni se cobra")
	_fresh()
	var exact := true
	for i in prices.size():
		var before := Progression.mana()
		exact = exact and Progression.buy_upgrade("health") and before - Progression.mana() == prices[i] and Progression.upgrade_level("health") == i + 1
	check(exact, "Repetible: cada nivel cobra exactamente su precio")
	var left := Progression.mana()
	check(not Progression.buy_upgrade("health") and Progression.mana() == left and Progression.upgrade_state("health") == "max", "Repetible: se para en su nivel máximo")
	Progression.buy_upgrade("health_core")
	left = Progression.mana()
	check(Progression.upgrade_level("health_core") == 1 and not Progression.buy_upgrade("health_core") and Progression.mana() == left, "Única: no se compra dos veces")


func test_health() -> void:
	_fresh()
	check(player.health_max == Player.HEALTH_MAX and player.health == Player.HEALTH_MAX, "Sin mejoras, la vida es la de siempre")
	Progression.buy_upgrade("health")
	var most := player.health_max
	check(most > Player.HEALTH_MAX and player.health == most, "Vida máxima: sube de verdad en plena partida (%d)" % most)
	player.take_damage(40.0, Vector3.ZERO)
	check(is_equal_approx(player.health, most - 40.0), "Sin armadura el daño llega entero")
	player._since_damage = 100.0
	await _frames(150)
	check(player.health == most, "La vida se regenera hasta el nuevo máximo")
	Progression.buy_upgrade("armor")
	player.health = most
	player.take_damage(40.0, Vector3.ZERO)
	var with_armor := most - player.health
	check(is_equal_approx(with_armor, 40.0 - player.armor) and player.armor > 0.0, "Armadura: resta su cantidad a cada golpe (40 -> %.1f)" % with_armor)
	player.health = most
	player.take_damage(1.0, Vector3.ZERO)
	check(most - player.health >= 1.0 - UpgradeConfig.ARMOR_MAX_SHARE - 0.001, "Armadura: un golpe pequeño nunca queda en nada")
	Progression.buy_upgrade("armor")
	Progression.buy_upgrade("damage_reduction")
	player.health = most
	player.take_damage(40.0, Vector3.ZERO)
	check(is_equal_approx(most - player.health, (40.0 - player.armor) * (1.0 - player.damage_reduction)) and player.damage_reduction > 0.0,
		"Reducción de daño: se combina con la armadura (40 -> %.1f)" % (most - player.health))
	player.take_damage(9999.0, Vector3.ZERO)
	check(player.health == player.health_max, "Al morir se reaparece con la vida mejorada")


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


## Mide de verdad: corre, camina, se desliza y se engancha a una pared. [correr, caminar, pico, sostenida, pared]
func _measure() -> Array:
	var out := []
	for stick: float in [1.0, 0.5]:
		player.respawn()
		player.global_position = Vector3(36, 0.05, 34)
		player.yaw = PI / 2.0
		player.add_look(0, 0)
		await _frames(5)
		player.move_input = Vector2(0, stick)
		await _frames(30)
		out.append(_speed())
	player.move_input = Vector2(0, 1)
	await _frames(15)
	player.start_slide()
	await _frames(1)
	out.append(player.slide_peak)
	await _frames(45)
	out.append(_speed())
	player.stop_slide()
	await _frames(60)
	out.append(_speed())
	player.move_input = Vector2.ZERO
	# Pared ámbar A (x = -22): salta contra ella corriendo hacia -z.
	player.respawn()
	player.global_position = Vector3(-21.0, 1.5, -6)
	player.yaw = 0.0
	player.add_look(0, 0)
	player.velocity = Vector3(-3, 3, -15)
	player.move_input = Vector2(-0.45, 0.9).normalized()
	for i in 60:
		await get_tree().physics_frame
		if player.is_wall_running:
			break
	await _frames(3)
	out.append(_speed() if player.is_wall_running else 0.0)
	player.request_jump()
	await _frames(3)
	out.append(1.0 if not player.is_wall_running and player.velocity.y > 0.0 else 0.0)
	player.move_input = Vector2.ZERO
	await _frames(60)
	return out


func test_movement() -> void:
	_fresh()
	var a: Array = await _measure()
	check(absf(a[0] - float(Settings.get_value("move_speed"))) < 0.2 and a[5] > 0.0, "Sin mejoras, el movimiento es el de siempre", str(a))
	Progression.buy_upgrade("move_speed")
	var b: Array = await _measure()
	var k := player.move_upgrade
	check(k > 1.0 and absf(b[0] - a[0] * k) < 0.2 and absf(b[1] - a[1] * k) < 0.2, "Velocidad: corre %.1f -> %.1f y camina %.1f -> %.1f m/s" % [a[0], b[0], a[1], b[1]])
	Progression.buy_upgrade("slide_speed")
	var c: Array = await _measure()
	check(absf(c[2] - b[2] - player.slide_upgrade) < 0.3 and absf(c[3] - b[3] - player.slide_upgrade) < 0.3 and absf(c[0] - b[0]) < 0.1,
		"Deslizamiento: pico %.1f -> %.1f y sostenida %.1f -> %.1f m/s, sin tocar la carrera" % [b[2], c[2], b[3], c[3]])
	Progression.buy_upgrade("wallrun_speed")
	var d: Array = await _measure()
	check(d[5] > 0.0 and absf(d[5] - c[5] - player.wallrun_upgrade) < 0.4, "Pared: %.1f -> %.1f m/s" % [c[5], d[5]])
	_buy_everything()
	var e: Array = await _measure()
	check(absf(e[4] - player.move_speed()) < 0.3, "Con todo mejorado: al terminar de deslizar vuelve a correr normal (%.1f m/s)" % e[4])
	check(e[5] > d[5] and e[6] == 1.0, "Con todo mejorado: se engancha a la pared y salta de ella")
	check(maxf(e[2], e[5]) <= float(Settings.get_value("max_speed")), "Con todo mejorado: no pasa de la velocidad máxima del juego (%.1f)" % maxf(e[2], e[5]))


func test_melee() -> void:
	_fresh()
	player.respawn()
	player.global_position = Vector3(0, 0.05, 6)
	player.yaw = 0.0
	player.pitch = 0.0
	player.add_look(0, 0)
	await _frames(3)
	var done := []
	for round in 2:
		var e: Enemy = main.arena.spawn("verdugo", Vector3(0, 0.05, 4))
		e.set_physics_process(false)
		await _frames(2)
		var before := e.health
		player.weapons.melee_sweep(4.0, 90.0, 20.0)
		done.append(before - e.health)
		before = e.health
		player.weapons.damage_hit({"collider": e, "position": e.global_position, "shape": 0}, 20.0)
		done.append(before - e.health)
		main.arena.stop()
		await _frames(2)
		Progression.buy_upgrade("melee_damage")
	check(done[0] > 0.0 and is_equal_approx(done[2], done[0] * (1.0 + float(ProgressionCatalog.upgrade("melee_damage")["mult"]))), "Cuerpo a cuerpo: el enemigo pierde más vida (%.1f -> %.1f)" % [done[0], done[2]])
	check(is_equal_approx(done[1], done[3]), "Cuerpo a cuerpo: los disparos no cambian")


func test_limits() -> void:
	_fresh()
	# Con las cantidades del juego, ningún nivel se desperdicia contra el tope.
	var wasted := []
	var bases := {"health_max": Player.HEALTH_MAX, "move_speed": 1.0, "melee_damage": 1.0}
	for id in ProgressionCatalog.upgrades:
		var d := ProgressionCatalog.upgrade(id)
		if d.get("ready", true):
			for i in ProgressionCatalog.max_level(d):
				Progression.set_upgrade_level(id, i)
				var before := Progression.stat(d["stat"], bases.get(d["stat"], 0.0))
				Progression.set_upgrade_level(id, i + 1)
				if Progression.stat(d["stat"], bases.get(d["stat"], 0.0)) <= before:
					wasted.append(id)
	check(wasted.is_empty(), "Límites: ningún nivel que se cobre se queda sin efecto", str(wasted))
	# Con una mejora exagerada, solo de esta prueba, cada estadística se para en su tope.
	var real := ProgressionCatalog.upgrades
	var huge := {}
	for stat in UpgradeConfig.LIMITS:
		huge["p_" + stat] = {"prices": [1], "stat": stat, "add": 1000.0}
	ProgressionCatalog.upgrades = huge
	for id in huge:
		Progression.set_upgrade_level(id, 1)
	var l := UpgradeConfig.LIMITS
	check(player.health_max == l["health_max"]["max"] and player.armor == l["armor"]["max"] and player.damage_reduction == l["damage_reduction"]["max"]
		and is_equal_approx(player.move_upgrade, l["move_speed"]["ratio"]) and player.slide_upgrade == l["slide_speed"]["max"]
		and player.wallrun_upgrade == l["wallrun_speed"]["max"] and is_equal_approx(player.melee_upgrade, l["melee_damage"]["ratio"]), "Límites: cada estadística tiene el suyo")
	var m: Array = await _measure()
	check(m[5] > 0.0 and m[6] == 1.0 and maxf(m[2], m[5]) <= float(Settings.get_value("max_speed")) + 0.1, "Límites: en el tope de movilidad, deslizar, pared y salto siguen bien", str(m))
	ProgressionCatalog.upgrades = real


func test_reset() -> void:
	for share: float in [0.0, 0.3, 1.0]:
		_fresh(5000)
		Progression.refund_share = share
		Progression.buy_upgrade("health")
		Progression.buy_upgrade("health")
		Progression.buy_upgrade("armor")
		var spent := 5000 - Progression.mana()
		var left := Progression.mana()
		var got := Progression.reset_upgrades()
		check(got == int(spent * share) and Progression.mana() == left + got and Progression.upgrade_level("health") == 0
			and player.health_max == Player.HEALTH_MAX and player.health <= Player.HEALTH_MAX and player.armor == 0.0,
			"Reinicio al %d %%: gastado %d, devuelve %d y quita los efectos" % [roundi(share * 100), spent, got])
		check(Progression.reset_upgrades() == 0 and Progression.mana() == left + got, "Reinicio repetido: no regala Maná")
	Progression.refund_share = UpgradeConfig.REFUND_SHARE


func test_save() -> void:
	_fresh(5000)
	Progression.buy_upgrade("health")
	Progression.buy_upgrade("move_speed")
	var mana := Progression.mana()
	var refund := Progression.upgrades_refund()
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.load_settings()   # como cerrar y abrir el juego
	main.queue_free()
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	check(Progression.mana() == mana and Progression.upgrade_level("health") == 1 and Progression.upgrades_refund() == refund, "Guardado: Maná, niveles y lo gastado se conservan")
	check(player.health_max > Player.HEALTH_MAX and player.health == player.health_max and player.move_upgrade > 1.0, "Guardado: al volver a abrir, los efectos siguen aplicados")
	check(Progression.visual_progress("chest") > 0.0 and Progression.visual_progress("arms") == 0.0, "Aspecto del robot: cada parte sabe cuánto ha avanzado")
	Progression.reset_upgrades()
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.load_settings()
	check(Progression.upgrade_level("health") == 0 and Progression.mana() == mana + refund, "Guardado: el reinicio también se conserva")


func test_screen() -> void:
	_fresh(100000, false)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("upgrades")
	var s := menu.upgrades_screen
	var shown := 0
	for cat: String in UpgradeConfig.CATEGORIES:
		s.show_category(cat)
		await get_tree().process_frame
		shown += s.find_children("buy_*", "Button", true, false).size()
	check(shown == ProgressionCatalog.upgrades.size(), "Pantalla: aparecen todas, cada una en su categoría")
	s.show_category("survival")
	var buy := s.find_child("buy_health", true, false) as Button
	check(not buy.disabled and (s.find_child("buy_armor", true, false) as Button).disabled, "Pantalla: distingue disponibles y bloqueadas")
	buy.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check(Progression.upgrade_level("health") == 1 and not (s.find_child("buy_armor", true, false) as Button).disabled, "Pantalla: comprar funciona y abre la siguiente")
	var reset := s.find_child("reset", true, false) as Button
	reset.pressed.emit()
	check(Progression.upgrade_level("health") == 1, "Pantalla: reiniciar pide confirmación")
	reset.pressed.emit()
	check(Progression.upgrade_level("health") == 0, "Pantalla: al confirmar, reinicia")
	menu.go_back()
	check(menu.current == "home", "Pantalla: el botón Atrás vuelve a la portada")
	menu.queue_free()
	await get_tree().process_frame
