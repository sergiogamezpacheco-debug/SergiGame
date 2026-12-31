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
	# Las reglas se prueban con el árbol del juego; las pantallas, también con las mejoras de prueba.
	var with_trial := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = UpgradeConfig.UPGRADES
	test_config()
	test_requirements()
	test_links()
	test_messages()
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
	get_tree().root.size = Vector2i(1600, 720)   # sin pantalla real la ventana es diminuta
	ProgressionCatalog.upgrades = with_trial
	await test_screen()
	await test_tree()
	await test_reset_dialog()
	await test_sizes()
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
	check(stats.size() == ProgressionCatalog.STATS.size(), "Configuración: están todas las estadísticas")


func test_requirements() -> void:
	_fresh(1000000, false)
	var open := []
	var locked := []
	for id in ProgressionCatalog.upgrades:
		match Progression.upgrade_state(id):
			"available": open.append(id)
			"locked": locked.append(id)
	check(open == ["health", "move_speed", "melee_damage", "energy_max", "energy_pickup"], "Al empezar solo están abiertas las raíces de cada rama", str(open))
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
	# Mejoras solo de esta prueba: una sin terminar y otra con un requisito de secreto (fase 6).
	var real := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = {"p": {"prices": [1], "ready": false}}
	check(Progression.upgrade_state("p") == "not_ready" and not Progression.buy_upgrade("p"), "Sin terminar: se ve, pero no cobra algo que aún no tendría efecto")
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
		player.set_sprint(true)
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
	player.stamina = 100.0
	await _frames(60)
	out.append(_speed())
	player.move_input = Vector2.ZERO
	player.set_sprint(false)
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
	check(player.walk_speed() < player.move_speed(), "Sin sprint se va más despacio")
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
	for id in ProgressionCatalog.upgrades:
		var d := ProgressionCatalog.upgrade(id)
		if d.get("ready", true):
			for i in ProgressionCatalog.max_level(d):
				Progression.set_upgrade_level(id, i)
				var before := Progression.stat(d["stat"], UpgradeConfig.STAT_INFO[d["stat"]]["base"])
				Progression.set_upgrade_level(id, i + 1)
				if Progression.stat(d["stat"], UpgradeConfig.STAT_INFO[d["stat"]]["base"]) <= before:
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
	var menu := _menu()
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
	reset.pressed.emit()
	check(Progression.upgrade_level("health") == 1, "Pantalla: pulsar REINICIAR, aunque sea dos veces, no reinicia nada")
	menu.go_back()
	check(menu.current == "upgrades" and s._dialog == null and Progression.upgrade_level("health") == 1, "Pantalla: Atrás cierra la confirmación sin reiniciar")
	menu.go_back()
	check(menu.current == "home", "Pantalla: el botón Atrás vuelve a la portada")
	menu.queue_free()
	await get_tree().process_frame


func _menu() -> MainMenu:
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("upgrades")
	return menu


## Las líneas del árbol contra las reglas de compra: se prueba comprando, no comparando tablas.
func test_links() -> void:
	var wrong := []
	for id: String in ProgressionCatalog.upgrades:
		if not ProgressionCatalog.upgrade(id).get("ready", true):
			continue
		var must := ProgressionCatalog.links(id).filter(func(l: Dictionary) -> bool: return not l["any"])
		var any := ProgressionCatalog.links(id).filter(func(l: Dictionary) -> bool: return l["any"])
		var sets := []   # combinaciones mínimas que deberían abrirla: lo obligatorio y una alternativa
		for option in any if not any.is_empty() else [null]:
			sets.append(must + ([option] if option else []))
		for links: Array in sets:
			_fresh()
			for l: Dictionary in links:
				Progression.set_upgrade_level(l["from"], l["level"])
			if Progression.upgrade_state(id) != "available":
				wrong.append("%s no se abre con %s" % [id, links])
			for l: Dictionary in links:
				Progression.set_upgrade_level(l["from"], l["level"] - 1)
				if Progression.upgrade_state(id) != "locked":
					wrong.append("%s se abre sin %s" % [id, l])
				Progression.set_upgrade_level(l["from"], l["level"])
	check(wrong.is_empty(), "Árbol: cada línea es un requisito real, y no falta ninguno", str(wrong))


func test_messages() -> void:
	_fresh(1000000, false)
	var bad := []
	for id: String in ProgressionCatalog.upgrades:
		var text := " ".join(UpgradeText.missing(id))
		if Progression.upgrade_state(id) == "locked":
			for l: Dictionary in ProgressionCatalog.links(id):
				if not ("%s al nivel %d" % [UpgradeText.name_of(l["from"]), l["level"]]) in text:
					bad.append(id)
			if ProgressionCatalog.upgrade(id)["requires"].has("boss") and not "derrotar" in text:
				bad.append(id)
		elif Progression.upgrade_state(id) == "available" and text != "":
			bad.append(id)
		var boss: String = ProgressionCatalog.upgrade(id).get("requires", {}).get("boss", "samurai")
		if not UpgradeConfig.BOSSES.has(boss):
			bad.append(id)
	check(bad.is_empty(), "Bloqueadas: se explica cada requisito que falta", str(bad))
	Progression.set_upgrade_level("health", 3)
	check(" ".join(UpgradeText.missing("health_core")) == "Necesitas derrotar al Samurái Infernal (Japón 3).", "Bloqueadas: lo ya cumplido deja de pedirse", str(UpgradeText.missing("health_core")))
	var real := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = {"p": {"prices": [1], "requires": {"secret": "s"}}}
	check("descubrir" in " ".join(UpgradeText.missing("p")), "Bloqueadas: también explica un secreto")
	ProgressionCatalog.upgrades = real
	check(UpgradeConfig.test_mana(false) == 0 and UpgradeConfig.test_mana(true) == UpgradeConfig.TEST_MANA, "Maná de prueba: no existe en una versión normal")


func _finger(pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame


## Arrastre con el dedo, como en el móvil.
func _swipe(from: Vector2, by: Vector2) -> void:
	await _finger(from, true)
	for i in 10:
		var e := InputEventScreenDrag.new()
		e.position = from + by * (i + 1) / 10.0
		e.relative = by / 10.0
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame
	await _finger(from + by, false)


func test_tree() -> void:
	_fresh(100000, false)
	var menu := _menu()
	var s := menu.upgrades_screen
	await get_tree().create_timer(0.8).timeout
	(s.find_child("view", true, false) as Button).pressed.emit()
	for i in 3:
		await get_tree().process_frame
	var t := s.tree
	check(s.tree_view and t.is_visible_in_tree() and t.nodes.size() == ProgressionCatalog.upgrades.size(), "Árbol: un nodo por mejora")
	var links := 0
	var crossed := []
	for id: String in t.nodes:
		links += ProgressionCatalog.links(id).size()
		for other: String in t.nodes:
			if id != other and (t.nodes[id] as Button).get_rect().intersects((t.nodes[other] as Button).get_rect()):
				crossed.append([id, other])
		var box := (t.nodes[id] as Button).get_rect().grow(-2.0)
		for p: Dictionary in t.paths:
			for i in 3:
				var seg := Rect2(p["points"][i], Vector2.ZERO).expand(p["points"][i + 1]).grow(0.5)
				if box.intersects(seg):
					crossed.append([id, p["from"], p["to"]])
	check(t.paths.size() == links and links > 0, "Árbol: una línea por requisito (%d)" % links)
	check(crossed.is_empty(), "Árbol: ni nodos encimados ni líneas que crucen otra mejora", str(crossed))
	# Con el dedo: arrastrar desde un nodo mueve el árbol sin elegirlo; un toque lo elige.
	var scroll := t.get_parent() as ScrollContainer
	var node: Button = t.nodes["armor"]
	await _swipe(node.get_global_rect().get_center(), Vector2(0, -150))
	await get_tree().process_frame
	check(scroll.scroll_vertical > 50 and t.selected == "", "Táctil: el árbol se arrastra también desde un nodo (%d px)" % scroll.scroll_vertical)
	await get_tree().create_timer(0.8).timeout
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	await _finger(node.get_global_rect().get_center(), true)
	await _finger(node.get_global_rect().get_center(), false)
	check(t.selected == "armor", "Táctil: un toque en el nodo lo explica")
	var said := func() -> String: return " ".join(s._detail.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check(UpgradeText.missing("armor")[0] in said.call(), "Árbol: el detalle dice qué falta", said.call())
	# Lista y árbol, los mismos datos en varios momentos de la partida.
	var differ := []
	for step in ["", "health", "health", "armor", "move_speed", "slide_speed", "melee_damage"]:
		if step != "":
			Progression.buy_upgrade(step)
		for id: String in t.nodes:
			s.show_tree(true)
			s.pick(id)
			var tree_says: String = said.call()
			s.show_tree(false)
			s.show_category(ProgressionCatalog.upgrade(id)["category"])
			var card := s._list.find_child("card_" + id, false, false)
			var buy := s.find_child("buy_" + id, true, false) as Button
			var level := UpgradeText.level(id)
			if not buy.text in tree_says or buy.disabled != (Progression.upgrade_state(id) != "available"):
				differ.append(id)
			for l: Label in card.find_children("*", "Label", true, false):
				for part in l.text.split("  ·  "):
					if not part in tree_says:
						differ.append([id, part])
			if level != "" and not level in tree_says:
				differ.append(id)
	check(differ.is_empty(), "La lista y el árbol dicen lo mismo de cada mejora", str(differ))
	# La lista, con el dedo sobre un botón de compra.
	s.show_tree(false)
	s.show_category("survival")
	for i in 3:
		await get_tree().process_frame
	var mana := Progression.mana()
	await _swipe((s.find_child("buy_armor", true, false) as Button).get_global_rect().get_center(), Vector2(0, -120))
	check(s._scroll.scroll_vertical > 30 and Progression.mana() == mana, "Táctil: la lista se arrastra desde un botón sin comprar (%d px)" % s._scroll.scroll_vertical)
	await get_tree().create_timer(0.8).timeout
	s.show_category("survival")
	for i in 3:
		await get_tree().process_frame
	var at := (s.find_child("buy_health", true, false) as Button).get_global_rect().get_center()
	await _finger(at, true)
	await _finger(at, false)
	check(Progression.mana() < mana, "Táctil: un toque compra")
	menu.queue_free()
	await get_tree().process_frame


func test_reset_dialog() -> void:
	_fresh(100000)
	Progression.refund_share = 0.3
	var menu := _menu()
	var s := menu.upgrades_screen
	check((s.find_child("reset", true, false) as Button).disabled, "Reinicio: sin mejoras no hay nada que reiniciar")
	for id in ["health", "health", "armor", "move_speed"]:
		Progression.buy_upgrade(id)
	await get_tree().process_frame
	var mana := Progression.mana()
	var spent := 100000 - mana
	(s.find_child("reset", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var text := " | ".join(s._dialog.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	var wanted := ["3 (4 niveles)", str(spent), "(30 %)", str(int(spent * 0.3)), str(spent - int(spent * 0.3)), "Vida máxima", "Armadura", "Velocidad de movimiento",
		"%d  a  %d" % [roundi(Progression.stat("health_max", Player.HEALTH_MAX)), roundi(Player.HEALTH_MAX)]]
	check(wanted.all(func(w: String) -> bool: return w in text) and not "Daño cuerpo a cuerpo" in text, "Reinicio: la ventana dice mejoras, Maná gastado, recuperado y perdido, y solo las estadísticas que cambian", text)
	(s._dialog.find_child("cancel_reset", true, false) as Button).pressed.emit()
	check(s._dialog == null and Progression.mana() == mana and Progression.upgrade_level("health") == 2, "Reinicio: cancelar no cambia nada")
	(s.find_child("reset", true, false) as Button).pressed.emit()
	(s._dialog.find_child("confirm_reset", true, false) as Button).pressed.emit()
	check(Progression.mana() == mana + int(spent * 0.3) and Progression.reset_summary()["stats"].is_empty() and Progression.upgrade_level("health") == 0,
		"Reinicio: confirmar devuelve solo la parte configurada y restaura las estadísticas")
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.load_settings()
	check(Progression.mana() == mana + int(spent * 0.3) and Progression.upgrade_level("health") == 0, "Reinicio: queda guardado")
	Progression.refund_share = UpgradeConfig.REFUND_SHARE
	var parts := {}
	for part: String in UpgradeConfig.VISUAL_PARTS:
		parts[part] = Progression.visual_levels(part).size()
	Progression.buy_upgrade("armor")
	Progression.buy_upgrade("health")
	check(not 0 in parts.values() and Progression.visual_levels("chest")["health"] == 1, "Aspecto del robot: cada parte tiene mejoras de las que depender", str(parts))
	menu.queue_free()
	await get_tree().process_frame


## Móviles alargados, 16:9, tableta y una pantalla pequeña: nada cortado y botones cómodos.
func test_sizes() -> void:
	var before := get_tree().root.size
	for size: Vector2i in [Vector2i(2400, 1080), Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(800, 360)]:
		get_tree().root.size = size
		await get_tree().process_frame
		_fresh()
		var menu := _menu()
		var s := menu.upgrades_screen
		_buy_everything()
		var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
		var bad := []
		for view in ["list", "tree", "dialog"]:
			s.show_tree(view == "tree")
			if view == "tree":
				s.pick("melee_core")
			if view == "dialog":
				s._open_reset()
			for i in 4:
				await get_tree().process_frame
			var root: Control = s._dialog if view == "dialog" else s.panel
			if view != "dialog" and not screen.encloses(root.get_global_rect()):
				bad.append([view, root.get_global_rect()])
			for b: Button in root.find_children("*", "Button", true, false):
				if not b.is_visible_in_tree():
					continue
				var in_scroll := s._scroll.is_ancestor_of(b) or s._tree_row.is_ancestor_of(b)
				if b.size.y < s.u * 0.084 or (not in_scroll and not screen.encloses(b.get_global_rect())):
					bad.append([view, b.name, b.get_global_rect()])
			if view == "list" and s._scroll.size.y < s.u * 0.25:
				bad.append(["lista baja", s._scroll.size])
			if view == "tree" and s.tree.get_parent_control().size.y < s.u * 0.3:
				bad.append(["árbol bajo", s.tree.get_parent_control().size])
		check(bad.is_empty() and screen.size == Vector2(size), "Pantalla de %dx%d: todo dentro y botones de tamaño cómodo" % [size.x, size.y], str(bad))
		menu.queue_free()
		await get_tree().process_frame
	get_tree().root.size = before
