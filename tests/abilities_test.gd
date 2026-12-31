extends Node
## Pruebas de las habilidades y la energía (fase 4): desbloqueo, equipamiento, consumo, reutilización,
## efectos reales, partículas, mejoras, guardado, botones táctiles y pantalla.
## Ejecutar:  godot --headless --path . res://tests/abilities_test.tscn

const MainScript := preload("res://scripts/main.gd")

var failures := 0
var passed := 0
var main: Node
var player: Player
var run: AbilityRunner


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


func _fresh() -> void:
	Progression.new_game()
	Progression.add_mana(1000000)


func _close() -> void:
	if main:
		main.queue_free()
		await get_tree().process_frame
		main = null


func _open() -> void:
	await _close()
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	run = main.abilities
	await _frames(5)


## Desbloquea con Maná, por el árbol, como el jugador.
func _buy(ids: Array) -> bool:
	return ids.all(func(id: String) -> bool: return Progression.buy_upgrade(id))


func _reopen() -> void:
	for i in 2:
		await get_tree().process_frame
	Settings.load_settings()


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	MainScript.level_kind = "test"
	ManaDrops.training_gives = true   # se comprueba que la energía y el Maná van aparte
	get_tree().root.size = Vector2i(1600, 720)
	test_config()
	test_unlock()
	test_equip()
	test_requirements()
	await test_save()
	await test_without_abilities()
	await test_energy()
	await test_effects()
	await test_cooldowns()
	await test_particles()
	await test_touch()
	await test_upgrades()
	await test_passives()
	await test_lock()
	await _close()
	await test_screen()
	Settings.reset_all()
	Progression.new_game()
	print("\n==== HABILIDADES: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func test_config() -> void:
	var bad := []
	for id: String in ProgressionCatalog.abilities:
		var d := ProgressionCatalog.ability(id)
		var ok: bool = d.get("name", "") != "" and d.get("text", "") != "" and float(d.get("power", 0.0)) > 0.0 and ProgressionCatalog.unlocker(id) != ""
		if ProgressionCatalog.is_active(id):
			ok = ok and d.has("label") and d.get("effect") in ["heal", "area_damage", "boost"] and (float(d["cost"]) > 0.0 or float(d["cooldown"]) > 0.0)
			ok = ok and float(d["cost"]) <= AbilityConfig.ENERGY_MAX
			ok = ok and (d["effect"] != "area_damage" or d.has("radius")) and (d["effect"] != "boost" or d.has("duration"))
		else:
			ok = ok and ProgressionCatalog.is_passive(id) and d.has("permanent")
		if not ProgressionCatalog.is_active(id) or d["effect"] == "boost":
			ok = ok and d.get("stat") in ProgressionCatalog.STATS and d.get("mode") in ["add", "mult"]
		if not ok:
			bad.append(id)
	for id: String in ProgressionCatalog.upgrades:
		var d := ProgressionCatalog.upgrade(id)
		var of: String = d.get("ability", d.get("unlocks", ""))
		if of == "":
			continue
		if not ProgressionCatalog.abilities.has(of) or (d["prices"] as Array).is_empty():
			bad.append(id)
		if d.has("ability") and not (AbilityConfig.BOUNDS.has(d["stat"]) and ProgressionCatalog.ability(of).has(d["stat"])):
			bad.append(id)
	check(bad.is_empty(), "Configuración: habilidades y sus mejoras completas", str(bad))
	check(AbilityConfig.abilities(false) == AbilityConfig.ABILITIES and AbilityConfig.test_upgrades(false).is_empty() and not AbilityConfig.abilities(true).is_empty(),
		"Las habilidades de prueba no existen en una versión normal")


func test_unlock() -> void:
	_fresh()
	check(not Progression.has_ability("test_heal") and not Progression.equip_active(0, "test_heal"), "Bloqueada: no se puede equipar")
	var before := Progression.mana()
	check(_buy(["test_unlock_heal"]) and Progression.has_ability("test_heal") and before - Progression.mana() == ProgressionCatalog.upgrade("test_unlock_heal")["prices"][0],
		"Se desbloquea comprándola en el árbol, a su precio")
	check(not Progression.buy_upgrade("test_unlock_heal"), "No se compra dos veces")


func test_equip() -> void:
	_fresh()
	_buy(["test_unlock_heal", "test_unlock_pulse", "test_unlock_boost", "test_unlock_guard"])
	check(Progression.equip_active(0, "test_heal") and Progression.equip_active(1, "test_pulse"), "Se equipan dos activas")
	check(not Progression.equip_active(2, "test_boost") and not Progression.equip_active(-1, "test_boost") and Progression.active_abilities() == ["test_heal", "test_pulse"],
		"No hay sitio para una tercera")
	check(not Progression.equip_active(0, "test_guard") and not Progression.equip_passive("test_heal", true), "Una pasiva no ocupa un botón, ni al revés")
	Progression.equip_active(1, "test_boost")
	check(Progression.active_abilities() == ["test_heal", "test_boost"], "Se puede cambiar una por otra")
	Progression.equip_active(0, "test_boost")
	check(Progression.active_abilities() == ["test_boost", ""], "La misma no ocupa los dos espacios")


func test_requirements() -> void:
	_fresh()
	check(Progression.upgrade_state("test_unlock_boost") == "locked", "Requisito: pide otra mejora antes")
	# Avanzada, solo de esta prueba: mejora, jefe y secreto a la vez.
	var real := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = real.merged({"p": {"prices": [1], "unlocks": "test_heal", "requires": {"upgrades": {"health": 1}, "boss": "samurai", "secret": "s"}}})
	ProgressionCatalog.upgrades.erase("test_unlock_heal")
	var steps := []
	for step: Callable in [func() -> void: pass, func() -> void: Progression.buy_upgrade("health"),
			func() -> void: Settings.values["samurai_defeated"] = true, func() -> void: Progression.unlock("secrets", "s")]:
		step.call()
		steps.append(Progression.missing_requirements("p").size())
	check(steps == [3, 2, 1, 0] and Progression.buy_upgrade("p") and Progression.has_ability("test_heal"), "Avanzada: combina mejora, jefe y secreto", str(steps))
	ProgressionCatalog.upgrades = real


func test_save() -> void:
	_fresh()
	_buy(["test_unlock_heal", "test_unlock_pulse", "test_pulse_power", "test_unlock_passive", "test_unlock_guard"])
	Progression.equip_active(0, "test_pulse")
	Progression.equip_active(1, "test_heal")
	Progression.equip_passive("test_guard", true)
	var mana := Progression.mana()
	for i in 2:
		await _reopen()
	check(Progression.mana() == mana and Progression.active_abilities() == ["test_pulse", "test_heal"] and Progression.ability_level("test_pulse") == 2
		and Progression.passive_working("test_passive") and Progression.passive_equipped("test_guard") and not Progression.has_ability("test_boost"),
		"Guardado: desbloqueadas, equipadas, mejoras y pasivas vuelven iguales al reabrir")
	# Un guardado de la fase 3 traía la energía dentro y no tenía habilidades.
	Settings.values["progression"] = {"format": 1, "mana": 7, "energy": 3.0, "energy_max": 0.0, "upgrades": {"health": 2}, "upgrade_spent": {"health": 260}}
	Progression.refill_energy()
	check(Progression.mana() == 7 and Progression.upgrade_level("health") == 2 and Progression.energy_max() == AbilityConfig.ENERGY_MAX
		and Progression.energy() > 0.0 and Progression.active_abilities() == ["", ""], "Guardado de la fase 3: se conserva y la energía funciona")
	_fresh()
	_buy(["test_unlock_heal", "test_unlock_guard"])
	Progression.unlock_ability("test_pulse")   # conseguida sin el árbol
	Progression.equip_active(0, "test_heal")
	Progression.equip_active(1, "test_pulse")
	Progression.equip_passive("test_guard", true)
	check(Progression.reset_summary()["abilities"] == 2, "Reinicio: avisa de las habilidades que se pierden")
	Progression.reset_upgrades()
	await _reopen()
	check(Progression.active_abilities() == ["", "test_pulse"] and not Progression.passive_equipped("test_guard"), "Reinicio: quita y desequipa solo las compradas en el árbol")
	_buy(["test_unlock_heal"])
	check(Progression.active_abilities() == ["", "test_pulse"], "Reinicio: al volver a comprarla hay que equiparla de nuevo")


func test_without_abilities() -> void:
	_fresh()
	await _open()
	var hud: Hud = main.hud
	check(not run.is_physics_processing() and run.orbs == null and hud.energy_bar == null
		and hud.ability_buttons.all(func(b: AbilityButton) -> bool: return not b.hit_test(b.center)),
		"Sin habilidades: ni barra, ni toques robados, ni coste por fotograma")


func _equip(a: String, b := "") -> void:
	_fresh()
	Progression.loadout_locked = false
	_buy(["test_unlock_heal", "test_unlock_pulse", "test_unlock_boost"])
	Progression.equip_active(0, a)
	Progression.equip_active(1, b)
	await _open()
	player.invulnerable = false


func test_energy() -> void:
	await _equip("test_heal", "test_pulse")
	check(Progression.energy() == Progression.energy_max() and EnergyBar.charges() == int(AbilityConfig.ENERGY_MAX / AbilityConfig.ENERGY_CHARGE), "Se empieza con la barra y las cargas llenas")
	player.health = 10.0
	check(run.use(0) and is_equal_approx(Progression.energy(), 50.0) and EnergyBar.charges() == 2, "Consumo: gasta exactamente su coste")
	await _frames(30)
	check(is_equal_approx(Progression.energy(), 50.0), "Regeneración: espera un momento después de gastar")
	await _frames(40)
	var from := Progression.energy()
	await _frames(60)
	check(absf(Progression.energy() - from - AbilityConfig.ENERGY_REGEN) < 0.15, "Regeneración: %.2f de energía en un segundo" % (Progression.energy() - from))
	Progression.add_energy(1000.0)
	check(Progression.energy() == Progression.energy_max(), "Nunca pasa del máximo")
	run.restart()
	Progression.use_energy(Progression.energy() - 20.0)
	player.health = 10.0
	var seen := []
	run.denied.connect(func(s: int, why: String) -> void: seen.append([s, why]))
	check(not run.use(0) and not run.use(1) and player.health == 10.0 and is_equal_approx(Progression.energy(), 20.0) and run.uses(0) == 1
		and seen == [[0, "energy"], [1, "energy"]], "Sin energía suficiente no se usa, no gasta y avisa", str(seen))


func test_effects() -> void:
	await _equip("test_heal", "test_pulse")
	var full := Progression.energy()
	check(not run.use(0) and Progression.energy() == full, "Curación: con la vida llena no se malgasta")
	player.health = 30.0
	run.use(0)
	check(is_equal_approx(player.health, 70.0), "Curación: recupera su potencia (30 -> %.0f)" % player.health)
	player.respawn()
	var near: Enemy = main.arena.spawn("verdugo", player.global_position + Vector3(3, 0, 0))
	var far: Enemy = main.arena.spawn("verdugo", player.global_position + Vector3(0, 0, -20))
	for e in [near, far]:
		e.set_physics_process(false)
	await _frames(2)
	var hp := [near.health, far.health]
	run.use(1)
	check(near.health < hp[0] and far.health == hp[1], "Onda: daña solo a los de alrededor (%.0f)" % (hp[0] - near.health))
	main.arena.stop()
	await _equip("test_boost")
	var speed := player.move_speed()
	run.use(0)
	check(is_equal_approx(player.move_speed(), speed * 1.25), "Aceleración: corre más (%.1f -> %.1f m/s)" % [speed, player.move_speed()])
	player.move_input = Vector2(0, 1)
	player.set_sprint(true)
	await _frames(40)
	check(Vector2(player.velocity.x, player.velocity.z).length() > speed + 0.5, "Aceleración: se nota de verdad al moverse")
	player.set_sprint(false)
	player.move_input = Vector2.ZERO
	await _frames(60 * 4 + 40)
	check(is_equal_approx(player.move_speed(), speed), "Aceleración: al acabar vuelve la velocidad normal")
	run.restart()
	run.use(0)
	player.take_damage(9999.0, Vector3.ZERO)
	check(is_equal_approx(player.move_speed(), speed), "Aceleración: se pierde al morir")
	run.restart()
	run.use(0)
	await _close()
	check(Progression.stat("move_speed", 1.0) == 1.0 and not Progression.loadout_locked, "Salir a mitad de un efecto no lo deja puesto")


func test_cooldowns() -> void:
	await _equip("test_heal", "test_pulse")
	player.health = 1.0
	run.use(0)
	Progression.add_energy(1000.0)
	player.health = 1.0
	var why := []
	run.denied.connect(func(_s: int, w: String) -> void: why.append(w))
	check(not run.use(0) and why == ["cooldown"] and Progression.energy() == Progression.energy_max(), "Reutilización: no se repite aunque sobre energía")
	check(run.use(1) and run.use(1) and run.uses(1) == 0 and not run.use(1), "Dos usos guardados: se repite sin esperar, hasta agotarlos")
	var t := run._cooldown[1]
	await _frames(int(t * 60.0) - 10)
	check(run.uses(1) == 0, "Reutilización: no vuelve antes de tiempo")
	await _frames(20)
	check(run.uses(1) == 1, "Reutilización: recupera un uso a los %.0f s" % t)
	await _frames(int(t * 60.0))
	check(run.uses(1) == 2 and run.wait_left(1) == 0.0, "Reutilización: recupera el segundo después")
	await _frames(20)
	check(run.uses(0) == 1, "Reutilización: cada espacio lleva la suya")
	run.use(1)
	main.restart_level()
	check(run.uses(1) == 2 and Progression.energy() == Progression.energy_max(), "Reiniciar el nivel devuelve usos y energía")


func test_particles() -> void:
	await _equip("test_heal")
	player.invulnerable = true
	check(ManaConfig.BOSSES.keys().all(func(boss: String) -> bool: return AbilityConfig.DROPS.get(boss, 0) == 50), "Todos los jefes sueltan la misma energía")
	for kind in ["condenado", "verdugo"]:
		run._since_use = -1000.0   # sin regeneración: solo cuentan las partículas
		Progression.use_energy(Progression.energy())
		var mana := Progression.mana()
		var e: Enemy = main.arena.spawn(kind, Vector3(0, 0.5, -12))
		e.apply_damage(99999.0, e.global_position, -1)
		e.killed.emit(e)   # un segundo aviso de la misma muerte
		check(run.orbs.pending() == AbilityConfig.drop(kind) and Progression.energy() == 0.0, "%s: suelta su energía una sola vez" % kind)
		var t := 0.0
		while (run.orbs.count > 0 or main.mana_drops.orbs.count > 0) and t < 3.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		check(is_equal_approx(Progression.energy(), AbilityConfig.drop(kind)) and Progression.mana() == mana + ManaConfig.enemy(kind), "%s: al llegar llenan la barra, y el Maná va aparte" % kind)
	run.orbs.burst(Vector3(0, 1, -10), 500)
	check(run.orbs.count <= int(ManaOrbs.MAX_ORBS[2] * run.orbs.pool_share) and not main.mana_drops.orbs is EnergyOrbs, "Partículas: con su propio tope")
	run.orbs.collect_all()


func test_touch() -> void:
	await _equip("test_heal", "test_pulse")
	var hud: Hud = main.hud
	var router := hud.router
	var b := hud.ability_buttons
	player.health = 20.0
	router.handle_touch(0, hud.move_stick.center, true)
	router.handle_drag(0, hud.move_stick.center + Vector2(0, -200), Vector2(0, -200))
	router.handle_touch(1, b[0].center, true)
	check(player.health > 20.0 and player.move_input.y > 0.5, "Botón: actúa al apoyar el dedo, a la vez que se mueve")
	router.handle_touch(2, b[1].center, true)
	check(run.uses(1) == 1, "Botón 2: usa la suya")
	router.handle_touch(3, b[1].center + Vector2(4, 4), true)
	check(run.uses(1) == 1, "Un segundo dedo encima no la repite")
	for i in 4:
		router.handle_touch(i, Vector2.ZERO, false)
	check(b.all(func(x: AbilityButton) -> bool: return not x.is_active()), "Botones: se sueltan bien")
	# Los controles de siempre siguen en su sitio y reciben sus toques.
	var wrong := []
	for size: Vector2i in [Vector2i(2400, 1080), Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_tree().root.size = size
		await get_tree().process_frame
		for x in b:
			if x.radius_px() * 2.0 < minf(size.x, size.y) * 0.13:
				wrong.append("%s pequeño" % x.control_id)
			if not Rect2(Vector2.ZERO, size).encloses(Rect2(x.center - x.half_extent(), x.half_extent() * 2.0)):
				wrong.append("%s fuera en %s" % [x.control_id, size])
			for other: TouchControl in router.controls:
				if other != x and other.control_id != "" and other.editor_hit_test(x.center + (other.center - x.center).normalized() * x.radius_px()):
					wrong.append("%s tapa %s en %s" % [x.control_id, other.control_id, size])
	check(wrong.is_empty(), "Botones: tamaño cómodo, dentro de la pantalla y sin pisar otros controles", str(wrong))
	get_tree().root.size = Vector2i(1600, 720)
	await get_tree().process_frame
	hud.open_editor()
	router.handle_touch(0, b[0].center, true)
	router.handle_drag(0, Vector2(900, 300), Vector2.ZERO)
	router.handle_touch(0, Vector2(900, 300), false)
	check(b[0].center.distance_to(Vector2(900, 300)) < 5.0 and hud.edit_title.text == "Habilidad 1", "Botones: se pueden recolocar en el editor de controles")
	hud.close_editor()
	Settings.reset_layout()


func test_upgrades() -> void:
	_fresh()
	Progression.loadout_locked = false
	_buy(["test_unlock_heal", "test_unlock_pulse", "test_unlock_boost"])
	var before := {}
	var fields := [["test_heal", "cooldown", "test_heal_cooldown"], ["test_pulse", "power", "test_pulse_power"], ["test_pulse", "cost", "test_pulse_cost"], ["test_boost", "duration", "test_boost_duration"]]
	for f: Array in fields:
		before[f[2]] = Progression.ability_value(f[0], f[1])
	var ok := true
	for f: Array in fields:
		_buy([f[2]])
		var k: float = 1.0 + float(ProgressionCatalog.upgrade(f[2])["mult"])
		ok = ok and is_equal_approx(Progression.ability_value(f[0], f[1]), before[f[2]] * k)
	check(ok and Progression.ability_value("test_heal", "cost") == 50.0, "Árbol: potencia, consumo, reutilización y duración, cada una en su habilidad")
	Progression.equip_active(0, "test_pulse")
	Progression.equip_active(1, "test_heal")
	await _open()
	var energy := Progression.energy()
	run.use(0)
	check(is_equal_approx(energy - Progression.energy(), 22.5), "En partida se gasta el coste mejorado (%.1f)" % (energy - Progression.energy()))
	player.health = 10.0
	run.use(1)
	check(is_equal_approx(run.wait_left(1), 10.8), "En partida cuenta la reutilización mejorada (%.1f s)" % run.wait_left(1))
	var most := Progression.energy_max()
	_buy(["energy_max", "energy_regen", "ability_power"])
	check(Progression.energy_max() == most + float(ProgressionCatalog.upgrade("energy_max")["add"]), "Fase 3, capacidad: %.0f -> %.0f" % [most, Progression.energy_max()])
	check(is_equal_approx(run._regen, AbilityConfig.ENERGY_REGEN * 1.15), "Fase 3, recuperación: %.2f por segundo" % run._regen)
	run.restart()
	player.health = 10.0
	run.use(1)
	check(is_equal_approx(player.health, 10.0 + 40.0 * 1.08), "Fase 3, potencia de habilidades: cura %.1f" % (player.health - 10.0))
	var real := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = real.merged({
		"p_cost": {"prices": [1], "ability": "test_heal", "stat": "cost", "mult": -5.0},
		"p_cool": {"prices": [1], "ability": "test_heal", "stat": "cooldown", "mult": -5.0},
		"p_power": {"prices": [1], "ability": "test_heal", "stat": "power", "mult": 50.0}})
	_buy(["p_cost", "p_cool", "p_power"])
	check(Progression.ability_value("test_heal", "cost") == 25.0 and Progression.ability_value("test_heal", "cooldown") == 6.0
		and Progression.ability_value("test_heal", "power") == 80.0, "Topes: ni gratis, ni sin espera, ni potencia sin límite")
	ProgressionCatalog.upgrades = real


func test_passives() -> void:
	await _close()
	_fresh()
	_buy(["test_unlock_passive", "test_unlock_guard"])
	await _open()
	check(is_equal_approx(run._regen, AbilityConfig.ENERGY_REGEN * 1.1) and player.armor == 0.0, "Permanente: funciona sola; equipable: sin equipar no hace nada")
	await _close()
	Progression.equip_passive("test_guard", true)
	await _open()
	player.health = 100.0
	player.take_damage(20.0, Vector3.ZERO)
	check(player.armor == 1.0 and is_equal_approx(player.health, 81.0) and Progression.active_abilities() == ["", ""], "Equipable: equipada hace efecto y no ocupa un botón")
	await _close()
	Progression.equip_passive("test_guard", false)
	await _open()
	check(player.armor == 0.0, "Equipable: al quitarla deja de hacer efecto")
	await _close()
	Progression.passive_limit = 1
	var real := ProgressionCatalog.abilities
	ProgressionCatalog.abilities = real.merged({"p": {"kind": "passive", "stat": "armor", "power": 1.0}})
	Progression.unlock_ability("p")
	check(Progression.equip_passive("p", true) and not Progression.equip_passive("test_guard", true), "Tope de pasivas: se respeta si se configura")
	ProgressionCatalog.abilities = real
	Progression.passive_limit = AbilityConfig.PASSIVE_LIMIT


func test_lock() -> void:
	await _equip("test_heal", "test_pulse")
	check(not Progression.equip_active(0, "test_boost") and not Progression.equip_active(0, "") and run.slots == ["test_heal", "test_pulse"], "En plena misión no se cambian")


func test_screen() -> void:
	_fresh()
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("abilities")
	var s := menu.abilities_screen
	var press := func(name: String) -> void:
		(s.find_child(name, true, false) as Button).pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
	check(ProgressionCatalog.abilities.keys().all(func(id: String) -> bool: return s.find_child("ability_" + id, true, false) != null), "Pantalla: aparecen todas")
	await press.call("ability_test_heal")
	check(menu.current == "upgrades" and menu.upgrades_screen.category == "abilities", "Pantalla: una bloqueada lleva a su mejora en el árbol")
	_buy(["test_unlock_heal", "test_unlock_pulse", "test_unlock_boost", "test_unlock_passive", "test_unlock_guard"])
	menu.show_screen("abilities")
	await press.call("ability_test_heal")
	await press.call("ability_test_boost")
	check(Progression.active_abilities() == ["test_heal", "test_boost"] and (s.find_child("ability_test_pulse", true, false) as Button).disabled, "Pantalla: con dos equipadas no deja la tercera")
	await press.call("slot_1")
	await press.call("ability_test_pulse")
	await press.call("ability_test_guard")
	check(Progression.active_abilities() == ["test_pulse", "test_boost"] and Progression.passive_equipped("test_guard")
		and (s.find_child("ability_test_passive", true, false) as Button).disabled, "Pantalla: se quita, se cambia y se equipan pasivas")
	var bad := []
	for size: Vector2i in [Vector2i(2400, 1080), Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(800, 360)]:
		menu.queue_free()
		await get_tree().process_frame
		get_tree().root.size = size
		menu = load("res://menu.tscn").instantiate()
		get_tree().root.add_child(menu)
		menu.show_screen("abilities")
		s = menu.abilities_screen
		for i in 4:
			await get_tree().process_frame
		var screen := Rect2(Vector2.ZERO, size)
		if not screen.encloses((s.get_parent().get_parent() as Control).get_global_rect()):
			bad.append([size, "panel", (s.get_parent().get_parent() as Control).get_global_rect()])
		for b: Button in s.find_children("*", "Button", true, false):
			var r := b.get_global_rect()
			if r.size.y < s.u * 0.084 or r.position.x < 0.0 or r.end.x > size.x:
				bad.append([size, b.name, r])
		if (s.find_child("scroll", true, false) as Control).size.y < s.u * 0.3:
			bad.append([size, "lista baja"])
	check(bad.is_empty(), "Pantalla: cabe y se toca bien en cinco tamaños", str(bad))
	menu.queue_free()
	await get_tree().process_frame
