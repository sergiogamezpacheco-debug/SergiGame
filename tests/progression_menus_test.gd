extends Node
## Pruebas de los menús de la progresión (fase 7), pulsando los botones de verdad.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/progression_menus_test.tscn

const SIZES := [Vector2i(1280, 576), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(2400, 1080), Vector2i(960, 540)]

var failures := 0
var passed := 0
var menu: MainMenu
var scenes: Array = []


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("  (" + detail + ")" if detail != "" else ""))


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().root.size = SIZES[0]
	MainMenu.scene_changer = func(p: String) -> void: scenes.append(p)
	await test_navigation()
	await test_continue_and_new_game()
	await test_tree()
	await test_buying()
	await test_abilities()
	await test_weapons()
	await test_collection()
	await test_visuals()
	await test_reset_and_save()
	await test_sizes()
	await test_speed()
	Settings.reset_all()
	print("\n==== MENÚS DE PROGRESIÓN: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _open(screen := "home") -> void:
	if menu:
		menu.queue_free()
		await _frames()
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen(screen)
	await _frames()


func _fresh(mana := 0, screen := "home") -> void:
	Settings.reset_all()
	Progression.new_game()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(mana)
	await _open(screen)


func _find(name: String, from: Node = null) -> Node:
	return (from if from else menu.ui).find_child(name, true, false)


## Pulsa como el jugador: un botón apagado u oculto no hace nada.
func _press(name: String, from: Node = null) -> bool:
	var b := _find(name, from) as Button
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	b.pressed.emit()
	await _frames()
	return true


func _texts(from: Node) -> String:
	var out := PackedStringArray()
	for l: Label in from.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			out.append(l.text)
	return "\n".join(out)


func test_navigation() -> void:
	await _fresh()
	var ok := true
	for def: Array in [["TIENDA", "shop"], ["MEJORAS", "upgrades"], ["ARMAMENTO", "arsenal"], ["COLECCIÓN", "collection"], ["OPCIONES", "settings"], ["ELEGIR_NIVEL", "levels"], ["PERSONAJE", "character"], ["SALIR", "quit"]]:
		ok = await _press(def[0], menu.screens["home"]) and menu.current == def[1] and ok
		menu.go_back()
		ok = ok and menu.current == "home"
	check(ok, "Navegación: cada botón abre su apartado y Atrás vuelve a la portada")
	ok = true
	var ids := ["upgrades", "abilities", "arsenal", "collection", "character"]
	for from: String in ids:
		for to: String in ids:
			menu.show_screen(from)
			var tabs := {"upgrades": "MEJORAS", "abilities": "HABILIDADES", "arsenal": "ARMAS", "collection": "COLECCIÓN", "character": "PERSONAJE"}
			for b: Button in menu.screens[from].find_children("*", "Button", true, false):
				if b.text == tabs[to]:
					b.pressed.emit()
					break
			ok = ok and menu.current == to
	check(ok, "Navegación: se salta de cualquier apartado a cualquier otro")
	menu.show_screen("home")
	Progression.add_mana(37)
	await _frames()
	check(menu.mana_counter.is_visible_in_tree() and menu.mana_counter._gain == 37, "Maná: el contador se ve en la portada y recoge lo ganado")


func test_continue_and_new_game() -> void:
	await _fresh()
	check(MainMenu.next_level() == Campaign.LEVEL_ORDER[0] and not Progression.has_progress(), "Continuar: una partida vacía empieza por el primer nivel")
	Settings.values["campaign_progress"] = {Campaign.LEVEL_ORDER[0]: {"done": true}, Campaign.LEVEL_ORDER[1]: {"done": true}}
	Progression.add_mana(300)
	Progression.buy_upgrade("health")
	var sens: float = Settings.get_value("look_sensitivity") * 1.3
	Settings.set_value("look_sensitivity", sens)
	menu.show_screen("home")
	check(MainMenu.next_level() == Campaign.LEVEL_ORDER[2] and MainMenu.level_name(Campaign.LEVEL_ORDER[2]) in _texts(menu.screens["home"]), "Continuar: indica el primer nivel sin completar")
	await _press("NUEVA_PARTIDA")
	check(_find("confirm_dialog") != null and Progression.level_done(Campaign.LEVEL_ORDER[0]), "Nueva partida: pide confirmación antes de borrar")
	menu.go_back()
	check(_find("confirm_dialog") == null and menu.current == "home" and Progression.upgrade_level("health") == 1, "Nueva partida: Atrás la cancela")
	await _press("NUEVA_PARTIDA")
	await _press("confirm_no")
	check(Progression.upgrade_level("health") == 1 and scenes.is_empty(), "Nueva partida: CANCELAR no borra nada")
	await _press("NUEVA_PARTIDA")
	await _press("confirm_yes")
	await get_tree().create_timer(1.0).timeout
	check(not Progression.has_progress() and is_equal_approx(Settings.get_value("look_sensitivity"), sens), "Nueva partida: borra el progreso y conserva las opciones")
	check(scenes.size() == 1 and str(Settings.get_value("last_level")) == Campaign.LEVEL_ORDER[0], "Nueva partida: entra en el primer nivel", "%s %s" % [scenes, Settings.get_value("last_level")])


func test_tree() -> void:
	await _fresh(100000, "upgrades")
	var s := menu.upgrades_screen
	s.show_tree(true)
	var bad := []
	for id: String in ProgressionCatalog.upgrades:
		s.pick(id)
		await _frames(1)
		var text := _texts(s)
		if not UpgradeText.name_of(id) in text:
			bad.append(id + " sin nombre")
		for need in UpgradeText.missing(id):
			if not need in text:
				bad.append(id + " no dice qué falta")
		var buy := _find("tree_buy", s) as Button
		if (buy != null and not buy.disabled) != (Progression.upgrade_state(id) == "available"):
			bad.append(id + " botón mal")
	check(bad.is_empty(), "Árbol: cada mejora enseña su detalle, lo que falta y si se puede comprar", str(bad))
	s.pick("health")
	await _frames()
	await _press("tree_buy", s)
	check(Progression.upgrade_level("health") == 1 and "nivel 1 de" in _texts(s), "Árbol: se compra desde el árbol y se actualiza al momento")


## Lo que dice la pantalla que cambiará, contra lo que cambia de verdad.
func test_buying() -> void:
	await _fresh(1000000, "upgrades")
	for boss: String in RewardConfig.bosses:
		Settings.values[boss + "_defeated"] = true
	var wrong := []
	var again := true
	while again:
		again = false
		for id: String in ProgressionCatalog.upgrades:
			if Progression.upgrade_state(id) != "available":
				continue
			var says := UpgradeText.change(id)
			Progression.buy_upgrade(id)
			again = true
			var def := ProgressionCatalog.upgrade(id)
			if def.has("stat") and not def.has("ability"):
				var real := UpgradeText.stat_value(def["stat"], Progression.stat(def["stat"], UpgradeConfig.STAT_INFO[def["stat"]]["base"]))
				if not says.ends_with("→ " + real):
					wrong.append("%s dice «%s» y queda en %s" % [id, says, real])
			elif says == "":
				wrong.append(id + " no dice qué cambia")
	check(wrong.is_empty(), "Compra: el cambio anunciado es el que ocurre, en todas las mejoras y niveles", str(wrong))
	await _fresh(119, "upgrades")
	var price: int = ProgressionCatalog.price(ProgressionCatalog.upgrade("health"), 0)
	Progression.spend_mana(Progression.mana())
	Progression.add_mana(price - 1)
	await _frames()
	check(not await _press("buy_health", menu.upgrades_screen) and Progression.upgrade_level("health") == 0, "Compra: con Maná insuficiente el botón no responde")
	menu.upgrades_screen.show_tree(true)
	menu.upgrades_screen.pick("health")
	await _frames()
	check("Te faltan 1 de Maná" in _texts(menu.upgrades_screen), "Compra: dice cuánto Maná falta")
	# Una mejora cara pide confirmación.
	var id := ""
	await _fresh(1000000, "upgrades")
	for boss: String in RewardConfig.bosses:
		Settings.values[boss + "_defeated"] = true
	while id == "":
		var before := Progression.mana()
		for u: String in ProgressionCatalog.upgrades:
			if Progression.upgrade_state(u) == "available":
				if ProgressionCatalog.price(ProgressionCatalog.upgrade(u), Progression.upgrade_level(u)) >= UpgradeConfig.CONFIRM_FROM:
					id = u
					break
				Progression.buy_upgrade(u)
		if Progression.mana() == before:
			break
	if id != "":
		menu.upgrades_screen.show_tree(true)
		menu.upgrades_screen.pick(id)
		await _frames()
		var level := Progression.upgrade_level(id)
		var mana := Progression.mana()
		await _press("tree_buy", menu.upgrades_screen)
		check(Progression.mana() == mana and _find("confirm_dialog") != null, "Compra cara: pide confirmación", id)
		await _press("confirm_yes")
		check(Progression.upgrade_level(id) == level + 1 and Progression.mana() < mana, "Compra cara: al confirmar se compra una sola vez")
	else:
		print("      ninguna mejora general llega a %d de Maná" % UpgradeConfig.CONFIRM_FROM)


func test_abilities() -> void:
	await _fresh(1000000, "abilities")
	for boss: String in RewardConfig.bosses:
		Settings.values[boss + "_defeated"] = true
	for i in 6:
		for id: String in ProgressionCatalog.upgrades:
			Progression.buy_upgrade(id)
	menu.abilities_screen.refresh()
	await _frames()
	var actives := ProgressionCatalog.abilities.keys().filter(func(id: String) -> bool: return ProgressionCatalog.ability(id)["kind"] == "active" and Progression.has_ability(id))
	for id: String in actives:
		for b: Button in menu.abilities_screen.find_children("*%s*" % id, "Button", true, false):
			if not b.disabled:
				b.pressed.emit()
				break
		await _frames()
	var slots: Array = Settings.values["progression"]["active_slots"]
	var used := slots.filter(func(id: String) -> bool: return id != "").size()
	check(actives.size() > 2 and slots.size() == 2 and used == 2, "Habilidades: con %d activas, nunca más de dos equipadas" % actives.size(), str(slots))
	var text := _texts(menu.abilities_screen)
	check("PASIVAS PERMANENTES" in text or "PASIVAS EQUIPABLES" in text, "Habilidades: las pasivas permanentes y equipables van separadas")
	check("Energía" in text and "Reutilización" in text, "Habilidades: se ven su coste y su tiempo de reutilización")


func test_weapons() -> void:
	await _fresh(1000000, "arsenal")
	menu.show_weapon_upgrades(true)
	await _frames()
	var id: String = menu._weapons[0].id
	var text := _texts(menu._detail)
	check("ASPECTO" in text and "al llegar al nivel" in text, "Armamento: enseña los aspectos y cuándo llegan")
	# Los niveles anunciados, contra el sistema real.
	var bad := []
	for w: String in WeaponUpgradeConfig.UPGRADES:
		Progression.new_game()
		Progression.add_mana(1000000)
		var stage := 0
		var most := Progression.weapon_max_level(w) - 1
		var again := true
		while again:
			again = false
			for def_id: String in WeaponUpgradeConfig.UPGRADES[w]:
				if Progression.buy_weapon_upgrade(w, def_id):
					again = true
					var now := WeaponLooks.stage_of(Progression.weapon_progress(w))
					if now > stage:
						stage = now
						var at := maxi(1 + ceili(WeaponUpgradeConfig.LOOK_STAGES[now - 1] * most - 0.0001), 2)
						if Progression.weapon_level(w) != at:
							bad.append("%s aspecto %d: nivel %d, anunciado %d" % [w, now, Progression.weapon_level(w), at])
	check(bad.is_empty(), "Armamento: el aspecto llega en el nivel que se anuncia, en las %d armas" % WeaponUpgradeConfig.UPGRADES.size(), str(bad))
	# Compra cara de arma: confirmación.
	Progression.new_game()
	for boss: String in RewardConfig.bosses:   # algunas mejoras especiales piden un jefe
		Settings.values[boss + "_defeated"] = true
	Progression.add_mana(1000000)
	menu._cat = "fuego"
	menu.select_weapon(0)
	await _frames()
	var asked := false
	for i in 40:
		var buys := menu._detail.find_children("buy_*", "Button", true, false).filter(func(b: Button) -> bool: return not b.disabled)
		if buys.is_empty():
			break
		var level := Progression.weapon_level(id)
		(buys[0] as Button).pressed.emit()
		await _frames()
		if _find("confirm_dialog"):
			asked = asked or Progression.weapon_level(id) == level
			await _press("confirm_yes")
		if Progression.weapon_level(id) != level + 1:
			bad.append("no compra")
			break
	check(asked and bad.is_empty() and Progression.weapon_level(id) == Progression.weapon_max_level(id), "Armamento: se completa un arma pulsando; las compras grandes se confirman", "%d/%d %s" % [Progression.weapon_level(id), Progression.weapon_max_level(id), bad])


func test_collection() -> void:
	await _fresh(0, "collection")
	var s := menu.collection_screen
	s.show_tab("collectibles")
	await _frames()
	var hidden := true
	for id: String in RewardConfig.COLLECTIBLES:
		hidden = hidden and not RewardConfig.COLLECTIBLES[id] in _texts(s)
	s.show_tab("secrets")
	await _frames()
	for level: String in RewardConfig.secrets:
		for def: Dictionary in RewardConfig.secrets[level]:
			hidden = hidden and _find("secret_" + def["id"], s) != null and not _capital(def["name"]) in _texts(s)
	check(hidden, "Colección: lo no descubierto sale, pero como desconocido")
	var bad := []
	s.show_tab("weapons")
	await _frames()
	for id: String in WeaponRegistry.ids():
		if ("BLOQUEADA" in _texts(_find("weapon_" + id, s))) == Progression.weapon_unlocked(id):
			bad.append(id)
	check(bad.is_empty(), "Colección: las armas bloqueadas son las de verdad", str(bad))
	for level: String in RewardConfig.secrets:
		for def: Dictionary in RewardConfig.secrets[level]:
			Progression.discover_secret(def["id"])
	for boss: String in RewardConfig.bosses:
		Settings.values[boss + "_defeated"] = true
	Progression.add_mana(5000)
	for id: String in WeaponRegistry.CONVENTIONAL:
		Progression.buy_item("weapons", id)
	s.show_tab("collectibles")
	await _frames()
	var text := _texts(s)
	check(RewardConfig.COLLECTIBLES.values().all(func(n: String) -> bool: return n in text) and not "Desconocido" in text and "Coleccionables 9/9" in text and "Secretos 18/18" in text and "Jefes 4/4" in text and "Armas %d/%d" % [WeaponRegistry.ALL.size(), WeaponRegistry.ALL.size()] in text,
		"Colección: al conseguirlo todo, todo aparece con su nombre", s._total.text)
	s.show_tab("bosses")
	await _frames()
	check("Katana infernal, 250 de Maná" in _texts(_find("boss_ronin", s)) and "Sin recompensa" in _texts(_find("boss_samurai", s)), "Colección: cada jefe enseña su recompensa real")


func _capital(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## No hay modificaciones definidas: se prueba con dos inventadas que solo existen aquí.
func test_visuals() -> void:
	await _fresh(0, "collection")
	var s := menu.collection_screen
	s.show_tab("visuals")
	await _frames()
	check(UpgradeConfig.VISUAL_PARTS.all(func(p: String) -> bool: return _find("part_" + p, s) != null) and _texts(s).count("Todavía no hay modificaciones") == 5, "Robot: las cinco partes, sin inventar piezas")
	RewardConfig.VISUALS = {"t_a": {"name": "Prueba A", "part": "arms"}, "t_b": {"name": "Prueba B", "part": "arms"}}
	Progression.unlock("visuals", "t_a")
	s.refresh()
	await _frames()
	check((_find("visual_t_b", s) as Button).disabled and not Progression.equip_visual("arms", "t_b") and not Progression.equip_visual("legs", "t_a"), "Robot: no se equipa una bloqueada ni en otra parte")
	await _press("visual_t_a", s)
	check(Progression.equipped_visual("arms") == "t_a" and "EQUIPADA" in _texts(s), "Robot: se equipa y se ve equipada")
	Settings.load_settings()
	check(Progression.equipped_visual("arms") == "t_a", "Robot: la elección se guarda")
	await _press("visual_t_a", s)
	check(Progression.equipped_visual("arms") == "", "Robot: se puede quitar")
	RewardConfig.VISUALS = {}


func test_reset_and_save() -> void:
	await _fresh(5000, "upgrades")
	for id in ["health", "health", "move_speed"]:
		Progression.buy_upgrade(id)
	Progression.discover_secret(RewardConfig.secrets["nivel1"][0]["id"])
	Settings.values["ronin_defeated"] = true
	Settings.save_settings()
	var mana := Progression.mana()
	Settings.load_settings()
	check(Progression.mana() == mana and Progression.upgrade_level("health") == 2 and Progression.weapon_unlocked("katana") and Progression.collection()["secrets"].values().count(true) == 1, "Guardado: compras, Maná, secretos y recompensas vuelven al cargar")
	await _open("upgrades")
	var sum := Progression.reset_summary()
	await _press("reset", menu.upgrades_screen)
	var text := _texts(menu.ui)
	check(Progression.upgrade_level("health") == 2 and str(sum["spent"]) in text and str(sum["refund"]) in text and str(sum["spent"] - sum["refund"]) in text, "Reinicio: enseña lo invertido, lo que vuelve y lo que se pierde", str(sum))
	menu.go_back()
	check(Progression.upgrade_level("health") == 2, "Reinicio: Atrás lo cancela")


## En cada forma de pantalla: nada se sale, y los botones que se tocan son grandes.
func test_sizes() -> void:
	await _fresh(4000)
	for size: Vector2i in SIZES:
		get_tree().root.size = size
		await _open()
		var view := menu.get_viewport().get_visible_rect()
		var bad := []
		for name: String in ["home", "shop", "levels", "upgrades", "abilities", "arsenal", "collection", "character", "settings"]:
			menu.show_screen(name)
			await _frames()
			for b: Button in menu.screens[name].find_children("*", "Button", true, false):
				if not b.is_visible_in_tree():
					continue
				var r := b.get_global_rect()
				var scrolled := false
				var p := b.get_parent()
				while p != menu.screens[name]:
					scrolled = scrolled or p is ScrollContainer
					p = p.get_parent()
				if r.end.x > view.end.x + 1.0 or r.position.x < -1.0 or not scrolled and (r.end.y > view.end.y + 1.0 or r.position.y < -1.0):
					bad.append("%s: %s fuera" % [name, b.text])
				if name in ["home", "collection", "upgrades"] and r.size.y < menu.u * 0.08:
					bad.append("%s: %s pequeño" % [name, b.text])
		check(bad.is_empty(), "Pantalla %dx%d: nada se sale y todo se puede tocar" % [size.x, size.y], str(bad))
	get_tree().root.size = SIZES[0]


func test_speed() -> void:
	await _fresh(4000, "collection")
	var worst := 0
	for t: Array in CollectionScreen.TABS:
		var t0 := Time.get_ticks_usec()
		menu.collection_screen.show_tab(t[0])
		worst = maxi(worst, Time.get_ticks_usec() - t0)
	await _frames()
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 30:
		menu.show_screen("collection" if i % 2 else "upgrades")
		menu.collection_screen.show_tab(CollectionScreen.TABS[i % 5][0])
		await _frames(1)
	menu.show_screen("collection")
	menu.collection_screen.show_tab("visuals")
	await _frames()
	var after := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	check(after <= nodes + 60, "Rendimiento: abrir y cerrar apartados no acumula nada", "%d → %d" % [nodes, after])
	print("      apartado más lento de abrir: %.1f ms" % (worst / 1000.0))
