extends Node
## Pruebas de la progresión de principio a fin (fase 8): el juego entero, con sus menús, sus cambios de escena y
## sus combates, encadenado como lo haría un jugador. Lo demás (cada sistema por separado) está en su propia prueba.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/integration_test.tscn
## ONLY=guardados,nueva,progresion,jefes,reinicio lanza solo algunas partes.
##
## Las partidas de tests/saves las escribió de verdad cada versión publicada del juego.

const MainScript := preload("res://scripts/main.gd")
const SAVES := "res://tests/saves/"

var failures := 0
var passed := 0


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("  (" + detail + ")" if detail != "" else ""))


func _ready() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	_start.call_deferred()


## Se cuelga de la raíz: así los cambios de escena del juego son los de verdad y no se llevan la prueba por delante.
func _start() -> void:
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size = Vector2i(1280, 576)
	MainScript.keyboard_debug = false
	MainScript.auto_start_combat = false
	Grandullon.default_skip_intro = true
	RoninCarmesi.default_skip_intro = true
	GuardianSerpentino.default_skip_intro = true
	var parts := {"guardados": test_old_saves, "nueva": test_new_game, "progresion": test_progress, "jefes": test_bosses, "reinicio": test_reset}
	var only := OS.get_environment("ONLY").split(",", false)
	for part: String in parts:
		if only.is_empty() or part in only:
			await parts[part].call()
	await _leave()
	Settings.reset_all()
	Progression.new_game()
	print("\n==== INTEGRACIÓN: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ ayudas

func _frames(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame


func _until(ok: Callable, secs: float) -> bool:
	for i in int(secs * 60.0):
		if ok.call():
			return true
		await get_tree().physics_frame
	return ok.call()


func _scene() -> Node:
	return get_tree().current_scene


func _menu() -> MainMenu:
	return _scene() as MainMenu


func _game() -> Node:
	return _scene() if _scene() and _scene().get_script() == MainScript else null


func _leave() -> void:
	get_tree().paused = false
	if _scene():
		_scene().queue_free()
		get_tree().current_scene = null
		await _frames()


func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://menu.tscn")
	await _until(func() -> bool: return _menu() != null and _menu().current != "", 5.0)
	_menu().show_screen("home")   # si la sesión anterior se cortó, se abre por el informe
	await _frames()


func _press(from: Node, name: String) -> bool:
	var b := from.find_child(name, true, false) as Button if from else null
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	b.pressed.emit()
	await _frames()
	return true


## Empieza un nivel desde el menú, como el jugador.
func _play(level: String) -> bool:
	await _to_menu()
	_menu().start_game(level)
	var ok := await _until(func() -> bool: return _game() != null and _game().player != null, 10.0)
	await _frames(10)
	return ok


func _fresh() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.new_game()


## Vuelve a leer la partida del archivo, como al abrir el juego.
func _reopen() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.load_settings()


func _aim(at: Vector3) -> void:
	var p: Player = _game().player
	var d := at - p.camera.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	p.add_look(0, 0)


## Vence a todos los enemigos del encuentro disparándoles. Devuelve el Maná que valen los que han caído.
func _fight(index: int, secs := 120.0) -> int:
	var g := _game()
	var c: Campaign = g.campaign
	var worth := [0]
	var count := func(_e: Enemy, kind: String) -> void: worth[0] += ManaConfig.enemy(kind)
	g.arena.enemy_killed.connect(count)
	var area: AABB = c.level.encounters[index]["trigger"]
	var ctrl: WeaponController = g.player.weapons
	g.player.invulnerable = true
	g.player.global_position = area.get_center() * Vector3(1, 0, 1) + Vector3(0, maxf(area.position.y + 2.2, 0.1), 0)
	await _until(func() -> bool: return c.active == index, 2.0)
	var t := 0
	while c.active == index and t < secs * 60.0:
		var foe: Enemy = null
		for e: Enemy in g.arena.alive_enemies:
			if e.alive:
				foe = e
				break
		if foe:
			g.player.global_position = foe.global_position + Vector3(0, 0.3, 4.0)
			g.player.velocity = Vector3.ZERO
			_aim(foe.global_position + Vector3(0, 0.9, 0))
			if not ctrl.trigger_held:
				ctrl.trigger_down()
			elif not ctrl.weapon().automatic:
				ctrl.trigger_up()
		await get_tree().physics_frame
		t += 1
	ctrl.trigger_up()
	g.arena.enemy_killed.disconnect(count)
	await _until(func() -> bool: return g.mana_drops.orbs.count == 0, 5.0)
	return worth[0]


# ------------------------------------------------------------------ partidas de versiones anteriores

func _install(file: String) -> Dictionary:
	for end in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(Settings.SAVE_PATH + end):
			DirAccess.remove_absolute(Settings.SAVE_PATH + end)
	var f := FileAccess.open(Settings.SAVE_PATH, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(SAVES + file))
	f.close()
	var cfg := ConfigFile.new()
	cfg.load(Settings.SAVE_PATH)
	return cfg.get_value("values", "progression")


func test_old_saves() -> void:
	var files := Array(DirAccess.get_files_at(SAVES)).filter(func(f: String) -> bool: return f.ends_with(".cfg"))
	check(files.size() >= 9, "Guardados: hay partidas de %d versiones" % files.size())
	for file: String in files:
		var was := _install(file)
		Settings.load_settings()
		# Lo pagado por las antiguas mejoras de armas vuelve al saldo, una sola vez.
		var paid := 0
		for weapon: String in was.get("weapon_spent", {}):
			for id: String in was["weapon_spent"][weapon]:
				paid += int(was["weapon_spent"][weapon][id])
		var same := true
		for turn in 2:   # al abrirla y después de guardarla con esta versión
			same = same and Progression.mana() == int(was["mana"]) + paid and is_equal_approx(Settings.get_value("look_sensitivity"), 1.35)
			same = same and Progression.level_done("nivel1") and Progression.level_done("nivel2") and Settings.get_value("best_wave_foundry") == 6
			for id: String in was["upgrades"]:
				same = same and Progression.upgrade_level(id) == int(was["upgrades"][id])
			same = same and not Settings.values["progression"].has("weapon_upgrades") and not Settings.values["progression"].has("weapon_spent")
			for kind in ["secrets", "collectibles", "rewards"]:
				same = same and Progression.list(kind).size() == (was[kind] as Dictionary).size()
			same = same and Progression.active_abilities() == Array(was["active_slots"])
			Settings.save_settings()
			Settings.load_settings()
		check(same, "Guardado %s: conserva Maná (más %d devueltos), mejoras, armas, habilidades, secretos, niveles y ajustes" % [file.get_basename(), paid])
		if file != "v0.39.cfg":
			check(Progression.weapon_unlocked("katana") and Settings.get_value("equipped_weapons") == ["minigun", "katana", "cola", "hojas"], "Guardado %s: no pierde la Katana ganada ni el equipamiento" % file.get_basename())
		var before := Progression.mana()
		var can := before >= 150 and Progression.upgrade_level("move_speed") == 0
		check(not can or Progression.buy_upgrade("move_speed") and Progression.mana() == before - 120, "Guardado %s: se puede seguir comprando" % file.get_basename())


# ------------------------------------------------------------------ A: partida nueva

func test_new_game() -> void:
	_fresh()
	WeaponRegistry.free_slots = false      # la partida de verdad, con dos ranuras
	Progression.add_mana(777)
	await _to_menu()
	await _press(_menu().ui, "NUEVA_PARTIDA")
	await _press(_menu().ui, "confirm_yes")
	check(await _until(func() -> bool: return _game() != null and _game().player != null, 10.0) and MainScript.level_kind == "nivel1" and Progression.mana() == 0,
		"A · NUEVA PARTIDA borra lo anterior, entra en el primer nivel y empieza con 0 de Maná")
	await _frames(10)
	var g := _game()
	check(g.player.weapons.count() == 2 and g.player.weapons.weapons.all(func(w: Weapon) -> bool: return not WeaponRegistry.locked(w.id)), "A · se empieza con dos armas, ninguna bloqueada",
		str(g.player.weapons.weapons.map(func(w: Weapon) -> String: return w.id)))
	var worth := await _fight(0)
	check(g.campaign._done[0] and worth == 27 and Progression.mana() == worth, "A · vencer a los cinco enemigos del primer encuentro da su Maná, ni más ni menos", "%d de %d" % [Progression.mana(), worth])
	# Objeto destructible, disparándole.
	var def: Dictionary = RewardConfig.secrets["nivel1"][1]
	g.player.global_position = def["pos"] + Vector3(0, 0.1, 3.0)
	g.player.velocity = Vector3.ZERO
	await _until(func() -> bool: return g.player.weapons.weapon().can_fire(), 5.0)   # venía de disparar: que recargue
	_aim(def["pos"] + Vector3(0, 0.6, 0))
	g.player.weapons.trigger_down()
	await _until(func() -> bool: return Progression.has("secrets", def["id"]), 1.5)
	g.player.weapons.trigger_up()
	check(Progression.mana() == worth + 30, "A · romper el objeto escondido da su Maná", str(Progression.mana()))
	# Encuentro final y salida.
	var last: int = g.campaign.level.encounters.size() - 1
	worth += await _fight(last)
	check(Progression.mana() == worth + 30 + 20, "A · el encuentro final añade su recompensa", str(Progression.mana()))
	g.player.global_position = g.campaign.level.exit_area.get_center() * Vector3(1, 0, 1) + Vector3(0, 0.2, 0)
	await _until(func() -> bool: return g.campaign.finished, 3.0)
	await _press(g, "btn_menú")
	check(await _until(func() -> bool: return _menu() != null, 5.0) and Progression.level_done("nivel1"), "A · al salir se completa el nivel y se vuelve al menú")
	await _frames(10)
	var mana := Progression.mana()
	_menu().show_screen("upgrades")
	await _frames()
	check(await _press(_menu().ui, "buy_health") and Progression.mana() == mana - 100, "A · con lo ganado en el primer nivel ya se compra una mejora (%d de Maná)" % mana)
	await _reopen()
	_menu().show_screen("home")
	await _press(_menu().ui, "CONTINUAR")
	await _until(func() -> bool: return _game() != null and _game().player != null, 10.0)
	await _frames(10)
	check(MainScript.level_kind == "nivel2" and _game().player.health_max == 115.0 and _game().player.health == 115.0, "A · CONTINUAR lleva al nivel siguiente, con la vida mejorada")


# ------------------------------------------------------------------ B: progresión

## Daño real de un golpe de cada tipo al mismo enemigo.
func _hits() -> Array:
	var g := _game()
	var e: Enemy = g.arena.spawn("verdugo", g.player.global_position + Vector3(0, 0, -2.2))
	e.set_physics_process(false)
	e.max_health = 1.0e6
	e.health = 1.0e6
	await _frames(3)
	_aim(e.global_position + Vector3(0, 0.9, 0))
	var out := []
	for swing: Callable in [func() -> void: g.player.weapons.melee_sweep(3.0, 120.0, 100.0), func() -> void: g.player.weapons.area_damage(e.global_position, 4.0, 100.0)]:
		var hp := e.health
		swing.call()
		out.append(hp - e.health)
	var vol: Array = g.player.weapons.weapons.filter(func(w: Weapon) -> bool: return w.id == "voltaico")
	out.append(vol[0].damage if not vol.is_empty() else 0.0)
	g.arena._clear()
	await _frames()
	return out


func test_progress() -> void:
	WeaponRegistry.free_slots = true
	_fresh()
	Settings.values["equipped_weapons"] = ["voltaico", "hojas", "cola", "infierno"]
	await _play("nivel1")
	var before := await _hits()
	await _to_menu()
	Progression.add_mana(6000)
	var bought := ["melee_damage", "melee_damage", "melee_damage", "health", "armor", "energy_max", "test_unlock_heal", "test_unlock_pulse"].all(func(id: String) -> bool: return Progression.buy_upgrade(id))
	bought = bought and Progression.equip_active(0, "test_heal") and Progression.equip_active(1, "test_pulse")
	check(bought, "B · rama de fuerza, y dos habilidades equipadas")
	var mana := Progression.mana()
	await _reopen()
	await _play("nivel1")
	var after := await _hits()
	check(is_equal_approx(after[0], before[0] * 1.3) and is_equal_approx(after[1], before[1]) and is_equal_approx(after[2], before[2]),
		"B · en combate: cuerpo a cuerpo +30 %, explosiones y armas igual", "%s → %s" % [before, after])
	var g := _game()
	g.player.health = 20.0
	var energy := Progression.energy()
	check(energy == 120.0 and g.abilities.use(0) and g.abilities.use(1) and g.player.health == 60.0 and is_equal_approx(Progression.energy(), energy - 75.0), "B · las dos habilidades funcionan en la partida y gastan su energía", str(Progression.energy()))
	check(not g.abilities.use(0), "B · no se repiten antes de tiempo")
	await _to_menu()
	await _reopen()
	check(Progression.mana() == mana and Progression.active_abilities() == ["test_heal", "test_pulse"] and Progression.upgrade_level("melee_damage") == 3,
		"B · al guardar y cargar todo sigue igual")


# ------------------------------------------------------------------ C: jefes

func test_bosses() -> void:
	_fresh()
	for def: Array in [["grandullon", "nivel3", "minigun"], ["ronin", "nivel5", "katana"], ["guardian", "mexico3", "brazales"]]:
		var boss: String = def[0]
		await _play(def[1])
		check(WeaponRegistry.locked(def[2]), "C · %s: su arma empieza bloqueada" % boss)
		var gains := []
		for turn in 2:
			if turn == 1:
				await _play(def[1])
			var mana := Progression.mana()
			var given := Progression.list("rewards").size()
			var e := await _slay(boss)
			gains.append([not e, Progression.mana() - mana, Progression.list("rewards").size() - given])
			await _reopen()
		var worth := ManaConfig.enemy(boss)
		check(gains[0] == [true, worth, 1], "C · %s: al vencerlo da %d de Maná y queda registrado" % [boss, worth], str(gains[0]))
		check(gains[1] == [true, worth, 0], "C · %s: al repetirlo solo vuelve a dar su Maná; la recompensa exclusiva no se duplica" % boss, str(gains[1]))
		check(Progression.collection()["bosses"][boss] and Progression.collection()["weapons"][def[2]] and not WeaponRegistry.locked(def[2]), "C · %s: sale en la colección y su arma sigue desbloqueada al volver a abrir" % boss)
		await _to_menu()
		_menu().show_screen("collection")
		_menu().collection_screen.show_tab("bosses")
		await _frames()
		var card := _menu().ui.find_child("boss_" + boss, true, false)
		check(card.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "VENCIDO"), "C · %s: la pantalla de colección lo enseña" % boss)


## Vence a un jefe a golpes grandes, respetando sus fases. Devuelve si sigue vivo.
func _slay(boss: String) -> bool:
	var g := _game()
	g.player.invulnerable = true
	var e: Enemy = g.arena.spawn(boss, g.player.global_position + Vector3(0, 0, -6))
	for i in 200:
		await _frames(10)
		if not e.alive:
			break
		e.apply_area_damage(e.max_health * 0.2, e.global_position)
	var alive := e.alive
	await _until(func() -> bool: return g.mana_drops.orbs.count == 0, 6.0)
	return alive


# ------------------------------------------------------------------ D: reinicio

func test_reset() -> void:
	_fresh()
	Progression.add_mana(3000)
	for id in ["health", "health", "armor", "move_speed", "melee_damage", "test_unlock_heal"]:
		Progression.buy_upgrade(id)
	Progression.equip_active(0, "test_heal")
	var left := Progression.mana()
	var spent := Progression.spent_on_upgrades()
	await _to_menu()
	_menu().show_screen("upgrades")
	await _frames()
	await _press(_menu().ui, "reset")
	check(Progression.upgrade_level("health") == 2 and Progression.mana() == left, "D · REINICIAR pide confirmación y todavía no cambia nada")
	await _press(_menu().ui, "confirm_reset")
	var refund := int(spent * UpgradeConfig.REFUND_SHARE)
	check(Progression.mana() == left + refund and Progression.upgrade_levels().is_empty(), "D · devuelve el %d %% de lo gastado: %d de %d" % [UpgradeConfig.REFUND_SHARE * 100, refund, spent])
	await _reopen()
	check(Progression.mana() == left + refund and Progression.active_abilities() == ["", ""], "D · queda guardado")
	await _play("nivel1")
	var p: Player = _game().player
	check(p.health_max == Player.HEALTH_MAX and p.armor == 0.0 and p.move_upgrade == 1.0 and p.melee_upgrade == 1.0, "D · en la partida las estadísticas vuelven a su valor original")
