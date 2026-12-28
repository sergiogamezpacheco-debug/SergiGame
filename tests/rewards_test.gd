extends Node
## Pruebas de las recompensas de jefes y de exploración (fase 6).
## Ejecutar:  godot --headless --path . res://tests/rewards_test.tscn
## Que cada secreto se puede alcanzar de verdad lo comprueba levels_test, recorriendo las rutas.

const MainScript := preload("res://scripts/main.gd")

var failures := 0
var passed := 0
var main: Node
var granted: Array = []


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("  (" + detail + ")" if detail != "" else ""))


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _open(kind: String) -> void:
	await _close()
	MainScript.level_kind = kind
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	main.player.invulnerable = true


func _close() -> void:
	if main:
		main.queue_free()
		main = null
		await _frames(3)


## Lo que hay escrito en el archivo en este momento.
func _on_disk(key: String):
	var cfg := ConfigFile.new()
	cfg.load(Settings.SAVE_PATH)
	return cfg.get_value("values", key, null)


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	Settings.reset_all()
	Progression.new_game()
	Settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	Campaign.enemies_enabled = false
	GuardianSerpentino.default_skip_intro = true   # su cinemática no se prueba aquí
	Progression.reward_granted.connect(func(title: String, subject: String, lines: PackedStringArray) -> void:
		granted.append([title, subject, lines]))
	test_config()
	RoninCarmesi.default_skip_intro = true
	Grandullon.default_skip_intro = true
	await test_samurai()
	await test_boss("ronin", "nivel5", "ronin", "katana")
	await test_boss("grandullon", "nivel3", "grandullon", "minigun")
	await test_boss("guardian", "mexico3", "guardian", "brazales")
	test_old_save()
	await test_secrets()
	await test_reopen()
	await _close()
	Settings.reset_all()
	Progression.new_game()
	print("\n==== RECOMPENSAS: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func test_config() -> void:
	var ids := {}
	var bad := []
	for level: String in RewardConfig.secrets:
		if not level in Campaign.LEVEL_ORDER:
			bad.append(level)
		for def: Dictionary in RewardConfig.secrets[level]:
			if ids.has(def["id"]) or not def["kind"] in ["room", "path", "zone", "hard", "destructible"]:
				bad.append(def["id"])
			ids[def["id"]] = true
			for key: String in def["reward"]:
				if not key in ["mana", "collectibles", "items", "visuals"]:
					bad.append(def["id"] + "/" + key)
			for c in def["reward"].get("collectibles", []):
				if not RewardConfig.COLLECTIBLES.has(c):
					bad.append(c)
	check(bad.is_empty() and RewardConfig.secrets.size() == Campaign.LEVEL_ORDER.size(),
		"Configuración: %d secretos en los 9 niveles, sin repetir y sin dar estadísticas ni habilidades" % ids.size(), str(bad))
	for id: String in RewardConfig.bosses:
		var w: String = RewardConfig.bosses[id].get("weapon", "")
		check((WeaponRegistry.ALL.has(w) or id == "samurai") and Settings.DEFAULTS.has(id + "_defeated") and id + "_defeated" in Progression.CAMPAIGN_KEYS,
			"Configuración: %s tiene su arma exclusiva (%s) y dónde guardar su derrota" % [id, w])


func _kill(kind: String) -> Enemy:
	var e: Enemy = main.arena.spawn(kind, main.level.player_start + Vector3(0, 0, -6))
	await _frames(5)
	if e is GuardianSerpentino:
		e.phase = 3   # ningún golpe se salta una fase
	for i in 60:      # al rugir o esquivar no recibe daño
		if not e.alive:
			break
		e.apply_area_damage(e.health + 10.0, e.global_position)
		if e.alive:
			await _frames(10)
	return e


func test_boss(boss: String, level: String, zone: String, weapon: String) -> void:
	var reward := {"mana": 7, "collectibles": ["p_col_" + boss], "items": ["p_obj_" + boss]}
	RewardConfig.bosses[boss]["reward"] = reward
	granted.clear()
	await _open(zone)
	var e := await _kill(boss)
	check(not e.alive and not Progression.boss_defeated(boss) and WeaponRegistry.locked(weapon) and granted.is_empty(),
		"%s: vencerlo en la zona de pruebas no da nada" % boss)

	await _open(level)
	check(not Progression.boss_defeated(boss) and WeaponRegistry.locked(weapon), "%s: entrar en su nivel sin vencerlo no da nada" % boss)
	var before := Progression.mana()
	e = await _kill(boss)
	var gained := Progression.mana() - before
	check(not e.alive and Progression.boss_defeated(boss) and Progression.weapon_unlocked(weapon) and WeaponRegistry.usable_here(weapon),
		"%s: vencerlo en la campaña desbloquea %s" % [boss, weapon])
	check(gained >= 7 and Progression.has("collectibles", "p_col_" + boss) and Progression.has("items", "p_obj_" + boss),
		"%s: entrega también las recompensas secundarias" % boss, "+%d" % gained)
	var disk = _on_disk("progression")
	check(_on_disk(boss + "_defeated") == true and disk is Dictionary and disk["rewards"].has("jefe/" + boss) and disk["items"].has("p_obj_" + boss),
		"%s: todo queda escrito en el archivo en el momento" % boss)
	check(granted.size() == 1 and granted[0][2].size() == 4 and main.hud.reward_notice.visible, "%s: el aviso enseña lo ganado" % boss, str(granted))

	# Repetir el combate, reiniciando el nivel: ni la marca ni el aviso vuelven.
	await _open(level)
	granted.clear()
	var again := [Progression.list("collectibles").size(), Progression.list("rewards").size()]
	var mana := Progression.mana()
	e = await _kill(boss)
	check(not e.alive and granted.is_empty() and Progression.mana() - mana < 7 and WeaponRegistry.usable_here(weapon)
		and again == [Progression.list("collectibles").size(), Progression.list("rewards").size()],
		"%s: repetir el combate no vuelve a dar la recompensa única" % boss, "+%d" % (Progression.mana() - mana))
	RewardConfig.bosses[boss]["reward"] = {}


## Guardado anterior a esta fase: jefe vencido y ninguna marca.
func test_old_save() -> void:
	var data: Dictionary = Settings.values["progression"]
	data.erase("items")
	data["rewards"].erase("jefe/samurai")
	Settings.values["ronin_defeated"] = false
	Settings.values["boss_fights"] = {}
	Settings.save_settings()
	# como lo dejaba la v0.38: sin las claves nuevas
	var cfg := ConfigFile.new()
	cfg.load(Settings.SAVE_PATH)
	cfg.erase_section_key("values", "ronin_defeated")
	cfg.erase_section_key("values", "kept_weapons")
	cfg.save(Settings.SAVE_PATH)
	Settings.load_settings()
	check(Progression.weapon_unlocked("katana") and Progression.boss_defeated("samurai") and Progression.list("items").is_empty(),
		"Guardado antiguo: quien ganó la Katana con el Samurái la conserva")
	check(not Progression.boss_defeated("ronin"), "Guardado antiguo: el Ronin sigue sin vencer")
	granted.clear()
	MainScript.level_kind = "nivel5"
	check(not Progression.defeat_boss("ronin") and Progression.boss_defeated("ronin") and granted.is_empty(), "Guardado antiguo: al vencer al Ronin no se anuncia una Katana que ya tenía")


## El Samurái ya no da nada: ni arma, ni Maná, ni aviso. Solo consta como vencido.
func test_samurai() -> void:
	await _open("nivel5")
	granted.clear()
	var mana := Progression.mana()
	var e := await _kill("samurai")
	await _frames(60)
	check(not e.alive and Progression.boss_defeated("samurai") and WeaponRegistry.locked("katana") and granted.is_empty() and Progression.mana() == mana and main.mana_drops.orbs.pending() == 0,
		"samurai: vencerlo consta en la partida y no da nada")


func test_secrets() -> void:
	for level: String in RewardConfig.secrets:
		await _open(level)
		var defs: Array = RewardConfig.secrets[level]
		check(main.secrets.get_child_count() == defs.size(), "%s: sus %d secretos están colocados" % [level, defs.size()])
		var ok := true
		for def: Dictionary in defs:
			var id: String = def["id"]
			var mana := Progression.mana()
			granted.clear()
			if def["kind"] == "destructible":
				var box: ManaContainer = main.secrets.get_node(id)
				var hit := {"collider": box, "position": box.global_position + Vector3(0, 0.6, 0), "normal": Vector3.RIGHT}
				main.player.weapons.damage_hit(hit, 1.0)
				box.on_hit()   # un segundo impacto en el mismo instante
			else:
				main.player.global_position = def["pos"] + Vector3(0, 0.2, 0)
				await _frames(4)
			await _frames(2)
			var got: bool = Progression.has("secrets", id) and Progression.mana() == mana + int(def["reward"].get("mana", 0)) and granted.size() == 1
			for c in def["reward"].get("collectibles", []):
				got = got and Progression.has("collectibles", c)
			if not got or Progression.discover_secret(id):
				ok = false
				print("   ", id, " maná ", Progression.mana() - mana, " avisos ", granted)
		check(ok, "%s: cada secreto da su recompensa una vez y queda registrado" % level)
		if level in ["nivel1", "mexico3"]:
			var total := Progression.mana()
			await _open(level)
			main.player.global_position = defs[0]["pos"] + Vector3(0, 0.2, 0)
			await _frames(6)
			check(main.secrets.get_child_count() == 0 and Progression.mana() == total, "%s: al volver a entrar, ni secretos ni coleccionables reaparecen" % level)


func test_reopen() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(Progression.SAVE_DELAY + 0.3).timeout
	var was := var_to_str(Progression.collection())
	var mana := Progression.mana()
	Settings.load_settings()
	check(var_to_str(Progression.collection()) == was and Progression.mana() == mana and mana > 0, "Guardado: colección, armas y Maná vuelven iguales al reabrir")
	var c := Progression.collection()
	check(c["secrets"].size() == 18 and not false in c["secrets"].values() and not false in c["collectibles"].values()
		and c["bosses"] == {"samurai": true, "ronin": true, "guardian": true, "grandullon": true} and c["weapons"].size() == WeaponRegistry.ALL.size(), "Colección: jefes, armas, coleccionables y secretos listos para la fase 7")
	Settings.reset_config()
	check(Progression.boss_defeated("samurai") and Progression.has("secrets", "nivel1_almacen"), "Restablecer la configuración conserva las recompensas")
	Progression.new_game()
	check(not true in Progression.collection()["secrets"].values() and WeaponRegistry.locked("katana") and WeaponRegistry.locked("minigun") and Progression.mana() == 0, "Partida nueva: todo vuelve a poder ganarse")
