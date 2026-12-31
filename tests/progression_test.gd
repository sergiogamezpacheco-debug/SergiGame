extends Node
## Pruebas de la arquitectura de progresión y de su guardado.
## Ejecutar:  godot --headless --path . res://tests/progression_test.tscn
## Las mejoras de prueba se añaden al catálogo solo aquí; no son valores del juego.

var failures := 0
var passed := 0


func check(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name)


## Como cerrar y volver a abrir el juego: se olvida la memoria y se lee el archivo.
func _reopen() -> void:
	Settings.load_settings()


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.reset_all()
	Progression.new_game()
	ProgressionCatalog.upgrades = {
		"p_vida": {"max_level": 3, "stat": "health_max", "add": 10.0},
		"p_vida2": {"max_level": 1, "stat": "health_max", "mult": 0.5},
	}
	ProgressionCatalog.abilities = {
		"p_a": {"kind": "active"},
		"p_b": {"kind": "passive"},
	}
	await test_api()
	await test_save()
	test_damaged()
	test_old_data()
	test_moved_buttons()
	test_new_game()
	ProgressionCatalog.upgrades = {}
	Settings.reset_all()
	Progression.new_game()
	print("\n==== PROGRESIÓN: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func test_api() -> void:
	var seen := []
	var cb := func(total: int, delta: int) -> void: seen.append([total, delta])
	Progression.mana_changed.connect(cb)
	Progression.add_mana(30)
	Progression.add_mana(-5)
	check(Progression.mana() == 30 and not Progression.spend_mana(31) and Progression.spend_mana(10), "Maná: suma, no deja gastar de más y gasta")
	check(seen == [[30, 30], [20, -10]], "Maná: avisa de cada cambio")
	Progression.mana_changed.disconnect(cb)

	check(Progression.stat("health_max", 100.0) == 100.0, "Sin mejoras, la estadística no cambia")
	check(Progression.set_upgrade_level("p_vida", 2) and not Progression.set_upgrade_level("p_vida", 4)
		and not Progression.set_upgrade_level("no_existe", 1), "Mejoras: respetan su nivel máximo y el catálogo")
	Progression.set_upgrade_level("p_vida2", 1)
	check(is_equal_approx(Progression.stat("health_max", 100.0), 180.0) and Progression.stat("move_speed", 20.0) == 20.0, "Mejoras: solo modifican su estadística")

	var most := AbilityConfig.ENERGY_MAX
	Progression.add_energy(most * 2.0)
	check(Progression.energy() == most and Progression.use_energy(most * 0.4) and not Progression.use_energy(most * 0.61) and is_equal_approx(Progression.energy(), most * 0.6),
		"Energía: tope, consumo y rechazo si no llega")

	check(not Progression.equip_active(0, "p_a"), "Habilidades: no se equipa una bloqueada")
	Progression.unlock_ability("p_a")
	Progression.unlock_ability("p_b")
	Progression.equip_active(0, "p_a")
	Progression.equip_active(1, "p_a")
	check(Progression.active_abilities() == ["", "p_a"] and not Progression.equip_active(2, "p_a") and not Progression.equip_active(0, "p_b"), "Habilidades: dos espacios, sin repetir y sin pasivas")
	check(not Progression.equip_passive("p_a", true) and Progression.equip_passive("p_b", true) and Progression.passive_equipped("p_b"), "Habilidades: pasiva equipada")

	var before := Progression.mana()
	var reward := {"mana": 5, "collectibles": ["p_c"], "visuals": ["p_v"]}
	check(Progression.claim_reward("p_jefe", reward) and not Progression.claim_reward("p_jefe", reward) and Progression.mana() == before + 5,
		"Recompensas: se entregan una sola vez")
	check(Progression.unlock("secrets", "p_s") and not Progression.unlock("secrets", "p_s") and not Progression.unlock("otra", "x"), "Secretos: se registran una sola vez")
	await get_tree().process_frame


func _snapshot() -> String:
	return var_to_str(Settings.get_value("progression"))


func test_save() -> void:
	await get_tree().process_frame
	var snap := _snapshot()
	_reopen()
	check(Progression.mana() == 25 and _snapshot() == snap, "Guardado: los cambios importantes se escriben solos y vuelven iguales")
	Progression.add_mana(7)
	await get_tree().create_timer(Progression.SAVE_DELAY + 0.3).timeout
	_reopen()
	check(Progression.mana() == 32, "Guardado: el Maná recogido se escribe solo")
	check(not Progression.claim_reward("p_jefe", {"mana": 5}) and Progression.mana() == 32, "Guardado: al reabrir, la recompensa no se repite")
	Settings.reset_config()
	check(Progression.mana() == 32, "Restablecer la configuración conserva la progresión")


func test_damaged() -> void:
	Settings.save_settings()
	Settings.save_settings()
	_write(Settings.SAVE_PATH, "")
	_reopen()
	check(Progression.mana() == 32, "Archivo vacío: se recupera la copia")
	Settings.save_settings()
	Settings.save_settings()
	_write(Settings.SAVE_PATH, "[meta]\nversion=11\n[values]\nprogression={\"mana\": 3")
	_reopen()
	check(Progression.mana() == 32, "Archivo cortado: se recupera la copia")
	Settings.save_settings()
	DirAccess.rename_absolute(Settings.SAVE_PATH, Settings.SAVE_PATH + ".tmp")
	_reopen()
	check(Progression.mana() == 32, "Cierre entre los dos cambios de nombre: no se pierde nada")
	Settings.save_settings()


func test_old_data() -> void:
	# Guardado anterior a la progresión: conserva la campaña y empieza la progresión vacía.
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", Settings.SETTINGS_VERSION - 1)
	cfg.set_value("values", "campaign_progress", {"nivel1": {"done": true, "best_time": 50.0}})
	cfg.set_value("values", "samurai_defeated", true)
	cfg.save(Settings.SAVE_PATH)
	_reopen()
	check(Progression.mana() == 0 and Progression.level_done("nivel1") and not Progression.campaign_done()
		and Progression.weapon_unlocked("katana") and not Progression.weapon_unlocked("brazales"), "Guardado antiguo: conserva campaña y armas")
	# Datos incompletos, con tipos equivocados y con una clave de una versión futura.
	cfg.set_value("values", "progression", {"mana": "x", "upgrades": {"p_vida": 2, "mal": "y"}, "active_slots": ["p_z"], "secrets": 4, "futuro": 9})
	cfg.save(Settings.SAVE_PATH)
	_reopen()
	check(Progression.mana() == 0 and Progression.upgrade_level("p_vida") == 2 and Progression.upgrade_level("mal") == 0
		and Progression.active_abilities() == ["", ""] and Progression.list("secrets").is_empty()
		and Settings.get_value("progression")["futuro"] == 9, "Datos dañados: se limpian sin perder lo válido")


## v0.65.1: sprint, agacharse y habilidad 2 cambian de sitio, salvo si el jugador los había movido.
func test_moved_buttons() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 13)
	cfg.set_value("values", "walk_speed", 8.5)
	cfg.set_value("values", "move_speed", 18.0)
	cfg.set_value("layout_sprint", "pos", Vector2(0.19, 0.933))
	cfg.set_value("layout_crouch", "pos", Vector2(0.4, 0.5))
	cfg.save(Settings.SAVE_PATH)
	_reopen()
	check(Settings.control_cfg("sprint")["pos"] == Settings.DEFAULT_LAYOUT["sprint"]["pos"] and Settings.control_cfg("crouch")["pos"] == Vector2(0.4, 0.5),
		"Botones: los de serie pasan al sitio nuevo y los movidos se respetan")
	check(Settings.get_value("walk_speed") == 10.0 and Settings.get_value("move_speed") == 18.0, "Velocidad: la de serie pasa a la nueva y la elegida a mano se respeta")


func test_new_game() -> void:
	Progression.add_mana(9)
	Progression.claim_reward("p_jefe", {"mana": 1})
	Settings.values["look_sensitivity"] = 0.77
	var old := Progression.game_id()
	Progression.new_game()
	for i in 2:
		check(Progression.mana() == 0 and Progression.game_id() != old and Progression.upgrade_level("p_vida") == 0
			and not Progression.has("rewards", "p_jefe") and not Progression.level_done("nivel1") and not Progression.weapon_unlocked("katana"),
			"Partida nueva: no hereda nada" + (" tras reabrir" if i == 1 else ""))
		check(Settings.get_value("look_sensitivity") == 0.77, "Partida nueva: conserva la configuración")
		_reopen()
	check((Settings.DEFAULTS["campaign_progress"] as Dictionary).is_empty() and (Settings.DEFAULTS["progression"] as Dictionary).is_empty(), "Los valores por defecto siguen intactos")
