extends Node
## Pruebas del árbol sin las antiguas mejoras de armas (v0.52.0): que no queda nada de ellas, que el árbol
## sigue entero, que las partidas antiguas se abren bien y que las armas disparan como antes sin mejorar.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/tree_cleanup_test.tscn

const MainScript := preload("res://scripts/main.gd")
const SAVE := "res://tests/saves/v0.51.cfg"   # con mejoras de armas, compras, accesorios y skin
## Lo que ya no debe aparecer en ningún script (salvo la conversión de partidas antiguas).
const GONE := ["WeaponUpgrade", "WeaponPrice", "WeaponLooks", "weapon_upgrade", "weapon_spent", "weapon_level", "weapon_stat", "weapon_progress"]

var failures := 0
var passed := 0
var menu: MainMenu
var main: Node
var player: Player
var ctrl: WeaponController


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("" if cond or detail == "" else "  -> " + detail))


func _ready() -> void:
	_run.call_deferred()


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	MainScript.level_kind = "test"
	get_tree().root.size = Vector2i(1600, 720)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	test_gone()
	test_tree()
	test_old_save()
	test_broken_saves()
	await test_menus()
	await test_buy_tree()
	await test_game()
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	Settings.reset_all()
	Progression.new_game()
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ 1 y 2: no queda nada

func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out


func test_gone() -> void:
	var bad := []
	var files := _scripts("res://scripts")
	for path: String in files:
		var text := FileAccess.get_file_as_string(path)
		for word: String in GONE:
			if word in text and not path.ends_with("progression_data.gd"):
				bad.append("%s: %s" % [path.get_file(), word])
	check(files.size() > 100 and bad.is_empty(), "1. Ningún script nombra las antiguas mejoras de armas", str(bad))
	bad = []
	for id: String in ProgressionCatalog.upgrades:
		var def := ProgressionCatalog.upgrade(id)
		if not UpgradeConfig.CATEGORIES.has(def.get("category", "")) or def.has("stat") and not def.has("ability") and not def["stat"] in ProgressionCatalog.STATS:
			bad.append(id)
	check(bad.is_empty(), "1. Todas las mejoras del árbol son del jugador: ninguna cambia un arma", str(bad))
	check(not ProgressionData.blank().has("weapon_upgrades") and not ProgressionData.blank().has("weapon_spent"), "1. Una partida nueva ya no guarda esos datos")


func test_tree() -> void:
	var bad := []
	var count := {}
	for id: String in ProgressionCatalog.upgrades:
		var def := ProgressionCatalog.upgrade(id)
		count[def["category"]] = int(count.get(def["category"], 0)) + 1
		for l: Dictionary in ProgressionCatalog.links(id):
			var from := ProgressionCatalog.upgrade(l["from"])
			if from.is_empty() or l["level"] > ProgressionCatalog.max_level(from):
				bad.append("%s pide %s" % [id, l["from"]])
		var boss: String = def.get("requires", {}).get("boss", "")
		if boss != "" and not RewardConfig.bosses.has(boss) and not UpgradeConfig.BOSSES.has(boss):
			bad.append("%s pide el jefe %s" % [id, boss])
	check(bad.is_empty(), "2. Cada requisito apunta a una mejora que existe y a un nivel que se puede alcanzar", str(bad))
	check(count.get("survival") == 4 and count.get("mobility") == 4 and count.get("power") == 2 and count.get("energy") == 11, "3. Resistencia 4, Movilidad 4, Potencia 2 y Energía 11: siguen todas", str(count))
	check(UpgradeConfig.CATEGORIES.has("special"), "3. Sistemas especiales sigue reservada, como estaba")


# ------------------------------------------------------------------ 6 y 7: partidas antiguas

func _install(text: String) -> void:
	for end in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(Settings.SAVE_PATH + end):
			DirAccess.remove_absolute(Settings.SAVE_PATH + end)
	var f := FileAccess.open(Settings.SAVE_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	Settings.load_settings()


func test_old_save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	var was: Dictionary = cfg.get_value("values", "progression")
	var paid := 0
	for weapon: String in was["weapon_spent"]:
		for id: String in was["weapon_spent"][weapon]:
			paid += int(was["weapon_spent"][weapon][id])
	check(paid == 1485 and (was["weapon_upgrades"] as Dictionary).size() == 5, "7. La partida de prueba de la v0.51.0 tiene cinco armas mejoradas", str(paid))
	var text := FileAccess.get_file_as_string(SAVE)
	_install(text)
	var want := int(was["mana"]) + int(paid * ProgressionData.WEAPON_REFUND)
	check(Progression.mana() == want, "6. Conserva el Maná y devuelve el de las mejoras quitadas", "%d de %d" % [Progression.mana(), want])
	_install(text)   # se cerró antes de guardar: se convierte otra vez desde el mismo archivo
	check(Progression.mana() == want, "6. Si el juego se cierra sin guardar, no se pierde ni se duplica")
	for i in 3:
		Settings.save_settings()
		Settings.load_settings()
	check(Progression.mana() == want, "6. Guardar y abrir varias veces no lo devuelve otra vez", str(Progression.mana()))
	var now: Dictionary = Settings.values["progression"]
	check(not now.has("weapon_upgrades") and not now.has("weapon_spent"), "7. Los datos antiguos desaparecen del guardado")
	var bad := []
	for key: String in was:
		if not key in ["format", "mana", "weapon_upgrades", "weapon_spent"] and str(now[key]) != str(was[key]):
			bad.append(key)
	check(bad.is_empty(), "7. Todo lo demás queda igual: mejoras del árbol, habilidades, secretos, jefes y compras", str(bad))
	check(["ak47", "m16", "pistola", "escopeta"].all(func(id: String) -> bool: return Progression.bought("weapons", id)) and Progression.cosmetic_on("personaje") == "angry_shark", "7. Las armas compradas y la skin puesta siguen ahí")
	check(Settings.loadout("ak47") == {"mira": "holografica", "canon": "compensador"} and (WeaponRegistry.create("ak47") as Rifle).attachments == Settings.loadout("ak47"), "9. Los accesorios guardados siguen montados en el AK-47")
	check(Progression.buy_upgrade("move_speed") or Progression.upgrade_level("move_speed") > 0, "7. Se puede seguir comprando en el árbol")
	check(Progression.spent_on_upgrades() < want and Progression.reset_upgrades() >= 0, "7. REINICIAR el árbol sigue funcionando")


func test_broken_saves() -> void:
	var bad := []
	for v: Variant in [null, 3, "x", [], {"katana": null}, {"katana": 7}, {"katana": {"damage": "x"}}, {"katana": {"damage": -50}}, {"arma_rara": {"y": 40}}]:
		var out := ProgressionData.clean({"mana": 100, "upgrades": {"health": 2}, "weapon_upgrades": v, "weapon_spent": v})
		var want := 140 if v is Dictionary and v.has("arma_rara") else 100
		if out["mana"] != want or out["upgrades"] != {"health": 2} or out.has("weapon_spent") or out.has("weapon_upgrades"):
			bad.append(str(v))
	check(bad.is_empty(), "7. Unos datos antiguos dañados se ignoran sin tocar el resto", str(bad))
	var old := ProgressionData.clean({"mana": 5, "weapon_upgrades": {"katana": {"damage": 1}}})
	check(old["mana"] == 5 and old["format"] == ProgressionData.FORMAT, "7. Una partida sin el Maná pagado apuntado también se abre")


# ------------------------------------------------------------------ 4, 5, 10 y 12: menús

func _open_menu() -> void:
	if menu:
		menu.queue_free()
		await _frames()
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames()


func _texts(root: Node) -> String:
	var out := PackedStringArray()
	for c in root.find_children("*", "", true, false):
		if (c is Label or c is Button) and (c as Control).is_visible_in_tree():
			out.append(c.text)
	return "\n".join(out)


func _btn(root: Node, name: String) -> Button:
	return root.find_child(name, true, false) as Button


func test_menus() -> void:
	Progression.new_game()
	Progression.add_mana(9000)
	for id: String in WeaponRegistry.CONVENTIONAL:
		Progression.buy_item("weapons", id)
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_tree().root.size = size
		await _open_menu()
		menu.show_screen("arsenal")
		var bad := []
		var vs := get_viewport().get_visible_rect()
		for i in menu._weapons.size():
			var w := menu._weapons[i]
			menu._cat = w.category
			menu.select_weapon(i)
			await _frames(2)
			var text := _texts(menu._detail)
			if "MEJORAS" in text or "Nivel" in text or menu._detail.find_child("view_*", true, false) or not w.display_name.to_upper() in text:
				bad.append(w.id + ": textos")
			if _btn(menu._detail, "equip") == null or menu._detail.get_children().any(func(c: Control) -> bool: return c.visible and c.size.y < 1.0):
				bad.append(w.id + ": huecos o sin EQUIPAR")
			if (w is Rifle and (w as Rifle).customizable()) != (_btn(menu._detail, "customize") != null and not _btn(menu._detail, "customize").disabled):
				bad.append(w.id + ": PERSONALIZAR")
		check(bad.is_empty(), "10. %d×%d: Armamento enseña la ficha de las 13 armas, sin restos de mejoras" % [size.x, size.y], str(bad))
		menu.show_screen("upgrades")
		for tree_view: bool in [false, true]:
			menu.upgrades_screen.show_tree(tree_view)
			await _frames(2)
			var out := []
			for b: Button in menu.upgrades_screen.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and b.text == "" and not b.name.begins_with("node_"):
					out.append("botón vacío " + b.name)
			var tree := menu.upgrades_screen.tree
			var ids: Array = tree.nodes.keys()
			if ids.size() != ProgressionCatalog.upgrades.size():
				out.append("nodos %d" % ids.size())
			for a in ids.size():
				for c in range(a + 1, ids.size()):
					if (tree.nodes[ids[a]] as Button).get_rect().intersects((tree.nodes[ids[c]] as Button).get_rect()):
						out.append("%s sobre %s" % [ids[a], ids[c]])
			for path: Dictionary in tree.paths:
				if not tree.nodes.has(path["from"]) or not tree.nodes.has(path["to"]):
					out.append("línea suelta %s" % path)
			if not vs.grow(2).encloses((menu.upgrades_screen.panel as Control).get_global_rect()):
				out.append("panel fuera")
			check(out.is_empty(), "5. %d×%d: %s sin huecos, solapes ni líneas sueltas" % [size.x, size.y, "el árbol" if tree_view else "la lista"], str(out))
	get_tree().root.size = Vector2i(1600, 720)
	await _open_menu()
	menu.show_screen("collection")
	menu.collection_screen.show_tab("weapons")
	await _frames()
	var text := _texts(menu.collection_screen)
	check("Legendaria" in text and "Convencional" in text and not "Nivel" in text, "10. Colección: las armas ya no tienen nivel")
	menu.show_screen("shop")
	await _frames()
	check(menu.current == "shop" and menu.ui.is_visible_in_tree(), "10. La tienda se abre")


## Compra todo el árbol pulsando los botones de la lista, rama a rama.
func test_buy_tree() -> void:
	Progression.new_game()
	Settings.values["samurai_defeated"] = true
	Settings.values["guardian_defeated"] = true
	Progression.add_mana(100000)
	await _open_menu()
	menu.show_screen("upgrades")
	var cost := 0
	var bought := 0
	var again := true
	while again:
		again = false
		for cat: String in UpgradeConfig.CATEGORIES:
			menu.upgrades_screen.show_category(cat)
			await _frames(1)
			for id: String in ProgressionCatalog.upgrades:
				if ProgressionCatalog.upgrade(id)["category"] != cat or Progression.upgrade_state(id) != "available":
					continue
				var level := Progression.upgrade_level(id)
				var price := ProgressionCatalog.price(ProgressionCatalog.upgrade(id), level)
				_btn(menu.upgrades_screen, "buy_" + id).pressed.emit()
				var yes := _btn(menu.ui, "confirm_yes")
				if yes:
					yes.pressed.emit()
				await _frames(2)
				if Progression.upgrade_level(id) == level + 1:
					again = true
					bought += 1
					cost += price
	var left := ProgressionCatalog.upgrades.keys().filter(func(id: String) -> bool: return Progression.upgrade_state(id) != "max")
	check(left.is_empty() and bought > 50, "4. Se compran todas las mejoras del árbol pulsando sus botones (%d niveles)" % bought, str(left))
	check(Progression.mana() == 100000 - cost and Progression.spent_on_upgrades() == cost, "4. Cada compra cobra su precio exacto")
	check(Progression.stat("health_max", 100.0) == 200.0 and is_equal_approx(Progression.stat("move_speed", 1.0), 1.24) and is_equal_approx(Progression.stat("melee_damage", 1.0), 1.7) and Progression.stat("energy_max", 100.0) == 160.0, "3. Vida, velocidad, golpes y energía suben lo de siempre",
		str([Progression.stat("health_max", 100.0), Progression.stat("move_speed", 1.0), Progression.stat("melee_damage", 1.0), Progression.stat("energy_max", 100.0)]))
	menu.queue_free()
	menu = null
	await _frames()


# ------------------------------------------------------------------ 8 y 9: en partida

func _hold(id: String, saw := false) -> Weapon:
	var w := WeaponRegistry.create(id)
	w.refill()
	ctrl.trigger_up()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.cooldown = 0.0
	ctrl.buffered_press = 0.0
	ctrl.weapon_changed.emit(0)
	if saw:
		w.special_pressed(ctrl)
		await _frames(60)
	return w


## Ataques por segundo de verdad, con munición y estamina sin límite.
func _rate(id: String, saw := false) -> float:
	var w: Weapon = await _hold(id, saw)
	ctrl.trigger_down()
	await _frames(100)
	var first := -1
	var last := 0
	var count := 0
	for i in 300:
		player.stamina = Player.STAMINA_MAX
		w.energy = 1.0
		if w is MinigunDoble:
			(w as MinigunDoble).heat = 0.0
		var before := ctrl.shots_fired
		await get_tree().physics_frame
		# La Katana se cuenta por combos enteros, de primer golpe a primer golpe.
		if ctrl.shots_fired > before and not (w is KatanaInfernal and (w as KatanaInfernal).last_step != 0):
			if first < 0:
				first = i
			else:
				count += ctrl.shots_fired - before
			last = i
		if not w.automatic:
			ctrl.trigger_up()
			ctrl.trigger_down()
	ctrl.trigger_up()
	return count * 60.0 / maxf(last - first, 1.0)


func test_game() -> void:
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons
	player.invulnerable = true
	main.arena.stop()
	# Con el árbol entero comprado: las armas no cambian.
	for c: Array in [["minigun", 20.0], ["cola", 7.5], ["hojas", 6.67], ["brazales", 7.5], ["matadora", 1.25], ["matadora", 12.0], ["katana", 60.0 / 61.0]]:
		var got := await _rate(c[0], c[1] == 12.0)
		check(absf(got - c[1]) < 0.06, "8. %s: dispara a la cadencia de siempre (%.2f por segundo)" % [c[0], c[1]], str(got))
	var bad := []
	for id: String in WeaponRegistry.ids():
		var w: Weapon = await _hold(id)
		await _frames(30)
		var before := ctrl.shots_fired
		ctrl.trigger_down()
		await _frames(60)
		ctrl.trigger_up()
		if ctrl.shots_fired == before or w.vm == null or w.vm.get_child_count() == 0:
			bad.append(id)
		await _frames(5)
	check(bad.is_empty(), "8. Las 13 armas se cargan, enseñan su modelo y disparan", str(bad))
	var vol: CanonVoltaico = await _hold("voltaico")
	Progression.set_upgrade_level("health", 1)
	await _frames()
	check(vol.damage == 220.0 and player.health_max < 200.0, "8. Cambiar una mejora del árbol afecta al jugador y no al arma")
	main.queue_free()
	await _frames()
