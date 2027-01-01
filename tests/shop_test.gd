extends "res://tests/customize_test.gd"
## Pruebas de la TIENDA: compras, saldo, guardado, cosméticos e integración con Armamento y la partida. Usa las
## utilidades de customize_test.gd: los botones se pulsan con toques simulados.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/shop_test.tscn   (ONLY=buy,save... para algunas)

const RED := "prueba_ak47_rojo"
const SAND := "prueba_m16_arena"
var shop: ShopScreen


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	get_tree().root.size = Vector2i(1600, 720)
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = "test"
	game.keyboard_debug = false
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	if OS.get_environment("PHASE") == "restart":
		await _after_restart()
	else:
		var only := OS.get_environment("ONLY")
		for t in ["config", "access", "normal", "legendary", "poor", "double", "cosmetics", "arsenal", "old_save", "damaged", "new_game", "layout", "cost", "restart", "play"]:
			if only == "" or t in only.split(","):
				await call("test_shop_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Jugador nuevo con ese Maná, en la tienda.
func _new_player(mana: int, tab := "normal") -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(mana)
	await _open_shop(tab)


func _open_shop(tab := "normal") -> void:
	await _open_menu()
	shop = menu.shop_screen
	menu.show_screen("shop")
	await _frames(5)
	await _press("tab_" + tab)
	await _frames(15)


func _press(id: String, from: Node = null) -> void:
	# Las últimas fichas quedan fuera de la fila: primero se desliza hasta ellas, como haría el jugador.
	if from == null and id.begins_with("item_"):
		var tile := shop._row.find_child(id, false, false) as Control
		if tile:
			shop._row_scroll.ensure_control_visible(tile)
			await _frames(2)
	await _tap(id, from if from else shop)


## Compra lo que está elegido, con su confirmación.
func _buy() -> void:
	await _press("action")
	await _frames(12)
	await _press("confirm_yes", menu.ui)
	await _frames(3)


func _saved() -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(Settings.SAVE_PATH)
	return cfg.get_value("values", "progression", {})


func _texts() -> Array:
	return shop.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)


func test_shop_config() -> void:
	var bad := []
	for id: String in ShopConfig.WEAPONS:
		if not WeaponRegistry.ALL.has(id) or ShopConfig.WEAPONS[id] <= 0:
			bad.append(id)
	for id: String in ShopConfig.cosmetics():
		var c := ShopConfig.cosmetic(id)
		if not ShopConfig.KINDS.has(c["kind"]) or not (WeaponRegistry.ALL.has(c["target"]) or c["target"] == "personaje") or c["price"] <= 0 or c["text"] == "":
			bad.append(id)
		for k: String in c["look"]:
			if not k in ["tint", "texture", "roughness", "metallic", "model"]:
				bad.append("%s cambia %s, que no es aspecto" % [id, k])
	check(bad.is_empty() and ShopConfig.COSMETICS.keys() == ["angry_shark", "unicornio", "reactor", "payaso", "peaky", "alien"], "Catálogo: artículos válidos, y los cosméticos definitivos son las seis skins del personaje", str(bad))


func test_shop_access() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	await _open_menu()
	shop = menu.shop_screen
	await _press("TIENDA", menu.screens["home"])
	check(menu.current == "shop" and shop.is_visible_in_tree(), "1. TIENDA se abre desde el menú principal")
	var seen := []
	for t: String in ["legendary", "cosmetics", "normal"]:
		await _press("tab_" + t)
		seen.append(shop._row.get_children().map(func(c: Node) -> String: return c.get_meta("item")))
		check(menu.mana_counter.is_visible_in_tree() and (menu.bg.shown() != null or is_instance_valid(menu.bg.figure)), "2. Sección %s: con el Maná a la vista y el arma en 3D" % t)
	check(seen[0] == ["voltaico", "katana", "misiles", "minigun", "cola", "matadora", "infierno", "hojas", "brazales"] and seen[2] == WeaponRegistry.CONVENTIONAL and seen[1] == ["angry_shark", "unicornio", "reactor", "payaso", "peaky", "alien", RED, SAND], "2. Cada sección enseña lo suyo, sin repetir", str(seen))
	var bad := []
	for t: String in ["normal", "legendary"]:
		shop.show_tab(t)
		for id: String in shop.items(t):
			shop.select(id)
			var w := shop._weapon()
			var texts := _texts()
			var wanted := [w.display_name.to_upper(), w.description] + w.stats().map(func(s: Array) -> String: return s[2])
			for x: String in wanted:
				if not x in texts:
					bad.append("%s sin «%s»" % [id, x])
			if menu.bg.shown() != w:
				bad.append(id + " sin modelo")
			if Progression.item_state("weapons", id) == "no_mana" and not shop._price.text.contains(str(ShopConfig.price("weapons", id))):
				bad.append(id + " sin precio")
	check(bad.is_empty(), "2. Cada arma enseña modelo, nombre, descripción, características y precio", str(bad))
	await _press("back")
	check(menu.current == "home", "1. VOLVER regresa al menú")


func test_shop_normal() -> void:
	await _new_player(1200)
	for def: Array in [["ak47", 500, 700], ["m16", 600, 100]]:
		await _press("item_" + def[0])
		check(shop._state.text == "DISPONIBLE" and WeaponRegistry.unbought(def[0]) and not WeaponRegistry.usable_here(def[0]), "3. %s: sin comprar no se puede usar" % def[0])
		await _press("action")
		await _frames(12)
		check(menu.ui.find_child("confirm_dialog", true, false) != null and not Progression.bought("weapons", def[0]), "3. %s: pide confirmación antes de cobrar" % def[0])
		await _press("confirm_no", menu.ui)
		check(not Progression.bought("weapons", def[0]) and Progression.mana() == def[2] + def[1], "3. %s: CANCELAR no compra ni cobra" % def[0])
		await _buy()
		check(Progression.weapon_unlocked(def[0]) and WeaponRegistry.usable_here(def[0]) and shop._state.text == "COMPRADA" and shop._banner.visible, "3. %s: comprada, con su aviso" % def[0])
		check(Progression.mana() == def[2], "8. %s: descuenta su precio exacto" % def[0], str(Progression.mana()))
		check(_saved()["weapons"].get(def[0]) == def[1] and _saved()["mana"] == def[2], "10. %s: la compra y el saldo ya están escritos en el archivo" % def[0])
	check(Progression.spent_in_shop() == 1100, "8. Queda guardado el Maná gastado")


func test_shop_legendary() -> void:
	await _new_player(4200, "legendary")
	var state := {}
	for id: String in shop.items("legendary"):
		state[id] = shop._status(id)[0]
	check(state.values().count("DE SERIE") == 6 and state["katana"] == "BLOQUEADA" and state["minigun"] == "BLOQUEADA" and state["brazales"] == "BLOQUEADA", "4. Seis legendarias de serie y tres de jefe bloqueadas", str(state))
	load("res://scripts/main.gd").level_kind = "nivel1"
	for id: String in ["minigun", "katana", "brazales"]:
		shop.select(id)
		await _frames(3)
		check(shop._detail.find_child("condition", true, false) != null and not WeaponRegistry.usable_here(id), "4. %s: dice a qué jefe hay que vencer y no se usa en la campaña" % id)
		var before := Progression.mana()
		await _buy()
		check(WeaponRegistry.usable_here(id) and not WeaponRegistry.locked(id) and Progression.mana() == before - ShopConfig.price("weapons", id), "4. %s: comprada, se usa en la campaña" % id)
		check(not Progression.boss_defeated(RewardConfig.boss_of_weapon(id)), "4. %s: comprarla no da al jefe por vencido" % id)
	load("res://scripts/main.gd").level_kind = "test"
	# El otro camino sigue igual: vencer al jefe.
	Settings.reset_all()
	Settings.values["grandullon_defeated"] = true
	shop.select("minigun")
	check(Progression.item_state("weapons", "minigun") == "owned" and shop._state.text == "GANADA" and not Progression.buy_item("weapons", "minigun"), "4. Ganada al jefe, ya no se vende")


func test_shop_poor() -> void:
	await _new_player(499)
	for id: String in ["ak47", "m16"]:
		await _press("item_" + id)
		await _press("action")
		await _frames(12)
		var d := menu.ui.find_child("confirm_dialog", true, false)
		var texts := d.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) if d else []
		check("NO TIENES SUFICIENTE MANÁ" in texts and str(ShopConfig.price("weapons", id) - 499) in texts and d.find_child("confirm_yes", true, false) == null, "6. %s sin Maná: avisa de cuánto falta y no deja comprar" % id, str(texts))
		await _press("confirm_no", menu.ui)
		check(not Progression.buy_item("weapons", id) and Progression.mana() == 499 and not Progression.bought("weapons", id), "6. %s sin Maná: no cambia nada" % id)
	Progression.add_mana(1)
	await _press("item_ak47")
	await _buy()
	check(Progression.mana() == 0 and Progression.bought("weapons", "ak47"), "6. Con el Maná justo sí se compra y el saldo queda a 0")


func test_shop_double() -> void:
	await _new_player(3000)
	# Dos confirmaciones seguidas de la misma compra.
	shop._pay("weapons", "ak47")
	shop._pay("weapons", "ak47")
	check(Progression.mana() == 2500, "7. Confirmar dos veces cobra una", str(Progression.mana()))
	check(not Progression.buy_item("weapons", "ak47") and not Progression.buy_item("weapons", "matadora") and not Progression.buy_item("weapons", "no_existe") and not Progression.buy_item("otra", "ak47") and Progression.mana() == 2500, "7. Lo que ya se tiene, no se vende o no existe no se cobra")
	await _press("item_ak47")
	check(not shop._action.visible, "7. Un arma comprada ya no tiene botón de comprar")
	Progression.buy_item("cosmetics", RED)
	check(not Progression.buy_item("cosmetics", RED) and Progression.mana() == 2350, "7. Un cosmético tampoco se compra dos veces")


func test_shop_cosmetics() -> void:
	await _new_player(300, "cosmetics")
	var ak: Rifle = menu._weapons[WeaponRegistry.ids().find("ak47")]
	await _press("item_" + RED)
	var stats := _numbers(ak)
	var plain := RifleModel.material("ak47")
	var body := func() -> Material: return (ak.model.parts["cajon"] as MeshInstance3D).material_override
	check(ak.skin == RED and body.call() == RifleModel.material("ak47", RED) and body.call() != plain, "5. El cosmético se ve puesto antes de comprarlo")
	await _press("tab_normal")
	check(ak.skin == "" and body.call() == plain, "5. Verlo no lo da: fuera de la sección vuelve el aspecto de fábrica")
	check(not Progression.equip_cosmetic("ak47", RED), "5. Sin comprarlo no se puede equipar")
	await _press("tab_cosmetics")
	await _buy()
	check(Progression.bought("cosmetics", RED) and Progression.mana() == 150 and shop._action.text == "EQUIPAR", "5. Comprado y listo para equipar")
	await _press("action")
	check(Progression.cosmetic_on("ak47") == RED and shop._state.text == "PUESTO" and shop._action.text == "RETIRAR", "5. EQUIPAR lo pone")
	check(_numbers(ak) == stats and _numbers(WeaponRegistry.create("ak47") as Rifle) == stats, "5. No cambia ningún valor de combate")
	check(not Progression.equip_cosmetic("m16", RED), "5. No se puede poner en otra arma")
	await _press("back")
	check(ak.skin == RED and body.call() == RifleModel.material("ak47", RED), "5. Al salir de la tienda el arma lo lleva")
	menu.show_screen("shop")
	await _frames(5)
	await _press("action")
	check(Progression.cosmetic_on("ak47") == "" and Progression.bought("cosmetics", RED), "5. RETIRAR lo quita y sigue siendo tuyo")


func test_shop_arsenal() -> void:
	await _new_player(500)
	var at := WeaponRegistry.ids().find("ak47")
	menu.show_screen("arsenal")
	menu.select_weapon(at)
	check(menu._detail.find_child("equip", true, false) == null, "9. En Armamento, un arma sin comprar no se puede equipar")
	menu.toggle_equipped("ak47")
	menu.toggle_favorite("ak47")
	check(not "ak47" in Settings.get_value("equipped_weapons") and Settings.get_value("favorite_weapons").is_empty(), "9. Ni marcar favorita")
	Settings.set_loadout("ak47", SET_AK)
	menu._weapons[at].set_attachments(SET_AK)
	menu._refresh_arsenal()
	await _frames(3)
	menu._detail_scroll.ensure_control_visible(menu._detail.find_child("to_shop", true, false))
	await _frames(3)
	await _press("to_shop", menu._detail)
	check(menu.current == "shop" and shop.item == "ak47", "9. Desde Armamento se va a su ficha de la tienda")
	await _buy()
	await _press("to_arsenal")
	check(menu.current == "arsenal" and menu._weapons[menu._selected].id == "ak47" and menu._detail.find_child("equip", true, false) != null, "9. Comprada: VER EN ARMAMENTO la enseña y ya se puede equipar")
	menu.toggle_equipped("matadora")
	menu.toggle_equipped("ak47")
	check("ak47" in Settings.get_value("equipped_weapons"), "9. Se equipa")
	check((menu._weapons[at] as Rifle).attachments == SET_AK and Settings.loadout("ak47") == SET_AK, "11. Conserva los accesorios que tenía guardados")
	menu.select_weapon(at)
	menu.show_screen("customize")
	check(menu.current == "customize" and screen.rifle.id == "ak47", "11. La personalización sigue funcionando")


## Una partida de la v0.49.0: lo que se tenía se conserva.
func test_shop_old_save() -> void:
	Settings.reset_all()
	Settings.values["equipped_weapons"] = ["ak47", "m16", "matadora", "katana"]
	Settings.values["rifle_loadouts"] = {"ak47": SET_AK, "m16": SET_M16}
	Settings.values["kept_weapons"] = ["katana"]
	Settings.values["grandullon_defeated"] = true
	var old := ProgressionData.blank()
	old["mana"] = 321
	old["upgrades"] = {"health": 1}
	for k: String in ProgressionData.SHOP_KEYS:
		old.erase(k)
	Settings.values["progression"] = old
	Settings.save_settings()
	Settings.load_settings()
	check(Progression.weapon_unlocked("ak47") and Progression.weapon_unlocked("m16") and Progression.mana() == 321 and Progression.upgrade_level("health") == 1 and Progression.spent_in_shop() == 0, "12. Partida anterior: conserva los dos fusiles sin cobrarlos, el Maná y las mejoras")
	check(Progression.weapon_unlocked("katana") and Progression.weapon_unlocked("minigun") and not Progression.weapon_unlocked("brazales"), "12. Y las armas ganadas a los jefes")
	check(Settings.get_value("equipped_weapons") == ["ak47", "m16", "matadora", "katana"] and Settings.loadout("ak47") == SET_AK and Settings.loadout("m16") == SET_M16, "12. Y el equipamiento y los accesorios")
	await _open_shop()
	check(shop._status("ak47")[0] == "YA ERA TUYA" and not shop._action.visible, "12. La tienda las da por tuyas")
	# Un guardado aún más viejo, sin progresión.
	Settings.values.erase("progression")
	Settings.save_settings()
	Settings.load_settings()
	check(Progression.weapon_unlocked("ak47"), "12. También con una partida sin datos de progresión")


func test_shop_damaged() -> void:
	var bad := {"weapons": {"ak47": "x", "no_existe": 5}, "cosmetics": 3, "cosmetics_on": {"ak47": RED, "m16": 7}, "mana": -4}
	Settings.reset_all()
	Settings.values["progression"] = bad
	check(Progression.bought("weapons", "ak47") and not Progression.bought("weapons", "m16") and Progression.mana() == 0 and Progression.cosmetic_on("ak47") == "" and Progression.cosmetic_on("m16") == "", "10. Datos estropeados: se queda lo válido y no se pone un cosmético sin comprar")
	await _open_shop()
	check(shop.items("normal").slice(0, 2) == ["ak47", "m16"], "10. Y la tienda abre igual")
	# Archivo cortado a la mitad: se recupera la copia anterior.
	Settings.reset_all()
	Progression.add_mana(1200)
	Progression.buy_item("weapons", "ak47")
	Progression.buy_item("weapons", "m16")
	var f := FileAccess.open(Settings.SAVE_PATH, FileAccess.WRITE)
	f.store_string("[meta]\n\nversion=11\n\n[values]\n\nprogression={\"weap")
	f.close()
	Settings.load_settings()
	check(Progression.bought("weapons", "ak47") and Progression.mana() >= 100, "10. Archivo incompleto: se usa la copia de seguridad", "%s, %d" % [Settings.values["progression"].get("weapons"), Progression.mana()])


func test_shop_new_game() -> void:
	await _new_player(1000)
	Progression.buy_item("weapons", "ak47")
	Progression.buy_item("cosmetics", RED)
	Progression.equip_cosmetic("ak47", RED)
	Progression.spend_mana(Progression.mana())
	check(not Progression.has_progress(), "Partida nueva: las compras no cuentan como algo que se pierda")
	Progression.add_mana(50)
	Progression.new_game()
	check(Progression.bought("weapons", "ak47") and Progression.cosmetic_on("ak47") == RED and Progression.mana() == 0 and not Progression.bought("weapons", "m16"), "10. Una partida nueva borra el Maná y conserva las compras")


func test_shop_layout() -> void:
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_tree().root.size = size
		await _new_player(100)
		var vs := get_viewport().get_visible_rect()
		var bad := []
		for t: String in ["normal", "legendary", "cosmetics"]:
			shop.show_tab(t)
			for id: String in shop.items(t):
				shop.select(id)
				await _frames(2)
				var all := shop.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not shop._row.is_ancestor_of(b))
				for b: Button in all:
					var r := b.get_global_rect()
					if not vs.grow(1).encloses(r) or r.size.y < vs.size.y * 0.055 or r.intersects(menu.mana_counter.get_global_rect().grow(-2)):
						bad.append("%s/%s: %s %s" % [t, id, b.name, r])
				if shop._scroll.size.y < vs.size.y * 0.15:
					bad.append("%s: ficha de %d px" % [id, int(shop._scroll.size.y)])
				await _frames(90 if size.x == 1600 else 0)
				var out := _off_view() if size.x == 1600 else ""
				if out != "":
					bad.append("%s fuera de su hueco: %s" % [id, out])
		check(bad.is_empty(), "%d×%d: todo cabe, sin tapar el Maná, y las armas entran en su hueco" % [size.x, size.y], str(bad))
	get_tree().root.size = Vector2i(1600, 720)


func _off_view() -> String:
	var vs := get_viewport().get_visible_rect().size
	var area := Rect2(ShopScreen.VIEW.position * vs, ShopScreen.VIEW.size * vs).grow(vs.y * 0.03)
	for n: Node in menu.bg.weapon_root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for i in 8:
			var p := menu.bg.camera.unproject_position(mi.global_transform * mi.get_aabb().get_endpoint(i))
			if not area.has_point(p):
				return "%s %s" % [mi.name, p]
	return ""


func test_shop_cost() -> void:
	await _new_player(0, "legendary")
	var total := 0
	var worst := 0
	var ids := shop.items("legendary")
	for pass_n in 2:
		for id: String in ids:
			var t := Time.get_ticks_usec()
			shop.select(id)
			t = Time.get_ticks_usec() - t
			if pass_n == 1:
				total += t
				worst = maxi(worst, t)
			await _frames(2)
	print("MEDIDA cambiar de arma en la tienda: media %d us, peor %d us" % [total / ids.size(), worst])
	check(total / ids.size() < 16000, "Cambiar de arma cuesta menos de un fotograma en este equipo", "%d us" % (total / ids.size()))
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 40:
		shop.select(ids[i % ids.size()])
		await get_tree().process_frame
	shop.select(ids[-1])
	await _frames(3)
	check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 60, "Mirar armas muchas veces no acumula nodos", "%d > %d" % [nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


func test_shop_restart() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.set_loadout("ak47", SET_AK)
	Progression.add_mana(3000)
	for def: Array in [["weapons", "ak47"], ["weapons", "katana"], ["cosmetics", RED]]:
		Progression.buy_item(def[0], def[1])
	Progression.equip_cosmetic("ak47", RED)
	Settings.set_value("equipped_weapons", ["ak47", "katana"])
	Settings.save_settings()
	OS.set_environment("PHASE", "restart")
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "res://tests/shop_test.tscn"], out, true)
	OS.set_environment("PHASE", "")
	var lines := (out[0] as String).split("\n")
	for l in lines:
		if l.begins_with("OK ") or l.begins_with("FALLO"):
			print("   (otro proceso) ", l)
	check(code == 0 and "Pasadas: 4  Fallidas: 0" in lines, "10. Al cerrar y abrir el juego siguen las armas, los cosméticos, lo equipado y el saldo", "código %d" % code)


func _after_restart() -> void:
	check(Progression.bought("weapons", "ak47") and Progression.bought("weapons", "katana") and not Progression.bought("weapons", "m16"), "Las armas compradas siguen compradas")
	check(Progression.bought("cosmetics", RED) and Progression.cosmetic_on("ak47") == RED, "El cosmético sigue comprado y puesto")
	check(Progression.mana() == 850 and Progression.spent_in_shop() == 2150, "El saldo y lo gastado cuadran", str(Progression.mana()))
	load("res://scripts/main.gd").level_kind = "nivel1"
	check(WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id) == ["katana", "ak47"], "Se puede entrar en la campaña con ellas")


## En una partida de verdad: comprada se usa, dispara y lleva sus accesorios y su cosmético; sin comprar, no entra.
func test_shop_play() -> void:
	if menu:
		menu.queue_free()
		menu = null
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.values["equipped_weapons"] = ["ak47", "m16"]
	Settings.values["rifle_loadouts"] = {"ak47": SET_AK}
	Progression.add_mana(1000)
	Progression.buy_item("weapons", "ak47")
	Progression.buy_item("cosmetics", RED)
	Progression.equip_cosmetic("ak47", RED)
	WeaponRegistry.free_slots = false
	await _start_game()
	WeaponRegistry.free_slots = true
	var ids := ctrl.weapons.map(func(w: Weapon) -> String: return w.id)
	check("ak47" in ids and not "m16" in ids and ids.size() == 2, "9. En la partida entra la comprada; la que no se tiene se cambia por otra", str(ids))
	ctrl.select(ids.find("ak47"))
	await _frames(30)
	var ak := ctrl.weapon() as Rifle
	check(ak.attachments == SET_AK and ak.mag_size == 45, "11. Con sus accesorios")
	check(ak.skin == RED and (ak.model.parts["cajon"] as MeshInstance3D).material_override == RifleModel.material("ak47", RED), "5. Con su cosmético en primera persona")
	main.arena.stop()
	player.invulnerable = true
	player.global_position = Vector3(0, 0.05, 6)
	var e := _dummy("condenado", Vector3(0, 0, -4))
	await _frames(3)
	_aim_at(e.global_position + Vector3(0, 0.9, 0))
	var hp := e.health
	await _hold(1)
	await _frames(4)
	check(is_equal_approx(hp - e.health, 20.0) and ak.mag == 44, "9. Dispara y hace su daño de siempre", "%.1f" % (hp - e.health))
	_free(e)
