extends "res://tests/shop_test.gd"
## Pruebas de la pistola pesada, la escopeta de corredera y la skin Angry Shark: combate en la sala de pruebas (con
## el mismo camino que el gesto táctil), menús con toques simulados y guardado.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/guns_test.tscn   (ONLY=pistol,pump... para algunas)

const NEW := ["pistola", "escopeta"]
const SHARK := "angry_shark"


func _run() -> void:
	get_tree().root.size = Vector2i(1600, 720)
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = "test"
	game.keyboard_debug = false
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	var only := OS.get_environment("ONLY")
	if OS.get_environment("PHASE") == "guns_restart":
		_after_guns_restart()
	else:
		for t in ["shop", "arsenal", "accessories", "skin_menu", "restart"]:
			if only == "" or t in only.split(","):
				await call("test_new_" + t)
		if menu:
			menu.queue_free()
			menu = null
		Settings.reset_all()
		Settings.values["tutorial_done"] = true
		await _start_game()
		for t in ["models", "pistol", "pellets", "range", "pump", "shells", "interrupt", "switching", "effects", "recoil", "movement", "enemies", "touch", "performance", "skin_play"]:
			if only == "" or t in only.split(","):
				await call("test_new_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _tri(root: Node) -> int:
	var n := 0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			n += m.mesh.get_faces().size() / 3
	return n


## Pulsa sin parar n fotogramas. Devuelve en cuáles ha salido un disparo.
func _tap_fire(n: int) -> Array:
	var times := []
	for i in n:
		var before := ctrl.shots_fired
		ctrl.trigger_down()
		ctrl.trigger_up()
		await _frames(1)
		if ctrl.shots_fired > before:
			times.append(i)
	return times


func _shoot() -> int:
	var before := ctrl.shots_fired
	ctrl.trigger_down()
	ctrl.trigger_up()
	return ctrl.shots_fired - before


# ------------------------------------------------------------------ menús

func test_new_shop() -> void:
	await _new_player(1250)
	var old := [ShopConfig.price("weapons", "ak47"), ShopConfig.price("weapons", "m16"), ShopConfig.price("weapons", "minigun"), ShopConfig.price("weapons", "katana"), ShopConfig.price("weapons", "brazales")]
	check(old == [500, 600, 1200, 1500, 1500], "11. Los precios de las armas que ya había no cambian", str(old))
	for def: Array in [["pistola", 450, 800, "ARMA SECUNDARIA"], ["escopeta", 750, 50, "ARMA PRINCIPAL"]]:
		var id: String = def[0]
		shop.select(id)
		await _frames(4)
		var w := shop._weapon()
		var texts := _texts()
		check(menu.bg.shown() == w and _tri(menu.bg._holder) > 3000 and w.display_name.to_upper() in texts and w.description in texts and def[3] in texts and shop._price.text.contains(str(def[1])) and shop._state.text == "DISPONIBLE", "11. %s: modelo, nombre, descripción, tipo, precio y estado" % id, str(texts))
		check(w.stats().all(func(s: Array) -> bool: return s[2] in texts), "11. %s: enseña sus estadísticas" % id)
		await _buy()
		check(Progression.bought("weapons", id) and Progression.mana() == def[2] and shop._state.text == "COMPRADA", "11. %s: se compra por %d" % [id, def[1]], str(Progression.mana()))
		check(not Progression.buy_item("weapons", id) and Progression.mana() == def[2] and not shop._action.visible, "11. %s: no se puede comprar dos veces" % id)
		check(_saved()["weapons"].get(id) == def[1], "12. %s: la compra ya está escrita en el archivo" % id)
	Progression.new_game()
	check(Progression.bought("weapons", "pistola") and Progression.bought("weapons", "escopeta") and Progression.mana() == 0, "12. NUEVA PARTIDA borra el Maná y conserva las dos armas")
	await _new_player(449)
	for id: String in NEW:
		await _press("item_" + id)
		await _press("action")
		await _frames(12)
		var d := menu.ui.find_child("confirm_dialog", true, false)
		var texts := d.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) if d else []
		check("NO TIENES SUFICIENTE MANÁ" in texts and str(ShopConfig.price("weapons", id) - 449) in texts, "11. %s: avisa si falta Maná" % id, str(texts))
		await _press("confirm_no", menu.ui)
	check(Progression.mana() == 449 and not Progression.bought("weapons", "pistola"), "11. Sin Maná suficiente no cobra ni da nada")


func test_new_arsenal() -> void:
	await _new_player(5000)
	for id: String in NEW:
		var at := WeaponRegistry.ids().find(id)
		menu.show_screen("arsenal")
		menu.select_weapon(at)
		await _frames(3)
		check(menu._detail.find_child("equip", true, false) == null and not WeaponRegistry.usable_here(id), "10. %s: sin comprar no se puede equipar" % id)
		Progression.buy_item("weapons", id)
		menu._refresh_arsenal()
		var w := menu._weapons[at]
		var row := menu._list_box.find_child("weapon_" + id, true, false)
		var labels := row.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		var kind := "secundaria" if id == "pistola" else "principal"
		check(w.slot == kind and labels.any(func(s: String) -> bool: return s.ends_with(kind)), "10. %s: aparece como arma %s" % [id, kind], str(labels))
		var texts := menu._detail.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		check(menu.bg.shown() == w and w.stats().all(func(s: Array) -> bool: return s[2] in texts), "10. %s: modelo y estadísticas en su ficha" % id)
		menu.toggle_equipped(Settings.get_value("equipped_weapons")[0])
		menu.toggle_equipped(id)
		check(id in Settings.get_value("equipped_weapons"), "10. %s: se equipa" % id)
	check(WeaponRegistry.create_equipped().size() == WeaponRegistry.MAX_EQUIPPED, "10. Se siguen llevando cuatro armas: el límite no cambia")
	check(menu._weapons[9].slot == "principal" and menu._weapons[10].slot == "principal", "10. El AK-47 y el M16 son principales")


func test_new_accessories() -> void:
	await _new_player(5000)
	for id: String in NEW:
		var w := WeaponRegistry.create(id) as Rifle
		var forced := AccessoryConfig.LIST.keys().filter(func(a: String) -> bool: return w.attach(a))
		check(forced.is_empty() and w.attachments.is_empty() and not w.customizable(), "13. %s: no admite los accesorios de los fusiles" % id, str(forced))
		var plain := WeaponRegistry.create(id) as Rifle
		plain.set_attachments({"mira": "punto_rojo", "canon": "silenciador"})
		check(plain.attachments.is_empty() and _numbers(plain) == _numbers(w), "13. %s: unos accesorios guardados que no valen se ignoran" % id)
		Progression.buy_item("weapons", id)
		menu.show_screen("arsenal")
		menu.select_weapon(WeaponRegistry.ids().find(id))
		check(menu._detail.find_child("customize", true, false) == null and menu._detail.find_child("no_accessories", true, false) != null, "13. %s: su ficha dice que aún no tiene accesorios" % id)
		var model := RifleModel.new(id, Node3D.new())
		var missing := ["mira", "canon", "culata", "cargador", "empunadura"].filter(func(s: String) -> bool: return not model.anchors.has(s))
		check(missing.is_empty(), "13. %s: el modelo ya trae los puntos de anclaje para accesorios" % id, str(missing))
		model.body.get_parent().free()
	check(menu.customize_screen.rifles.map(func(r: Rifle) -> String: return r.id) == ["ak47", "m16"], "13. La personalización sigue siendo del AK-47 y el M16")


func test_new_skin_menu() -> void:
	await _new_player(1000, "cosmetics")
	await _press("item_" + SHARK)
	await _frames(5)
	check(is_instance_valid(menu.bg.figure) and menu.bg.figure.skin == SHARK and "ANGRY SHARK" in _texts() and shop._price.text.contains("800"), "14. La tienda enseña al personaje con la skin y su precio", shop._price.text)
	check(menu.bg.model.skin == "" and not Progression.equip_cosmetic("personaje", SHARK), "14. Verla no la da")
	await _buy()
	check(Progression.bought("cosmetics", SHARK) and Progression.mana() == 200 and shop._action.text == "EQUIPAR", "14. Se compra")
	await _press("action")
	check(Progression.cosmetic_on("personaje") == SHARK and shop._action.text == "RETIRAR" and menu.bg.model.skin == SHARK, "14. EQUIPAR la pone, también en el menú de personaje")
	await _press("item_" + RED)
	check(menu.bg.shown() != null and menu.bg.shown().id == "ak47", "14. De la skin a un arma: vuelve a verse el arma")
	await _press("back")
	menu.show_screen("character")
	await _frames(3)
	var std := menu._skin_list.find_child("skin_estandar", true, false) as Button
	var own := menu._skin_list.find_child("skin_" + SHARK, true, false) as Button
	check(own.button_pressed and not std.button_pressed, "14. PERSONAJE marca la apariencia puesta")
	std.pressed.emit()
	await _frames(3)
	check(Progression.cosmetic_on("personaje") == "" and menu.bg.model.skin == "" and Progression.bought("cosmetics", SHARK), "14. Se quita desde PERSONAJE y sigue siendo tuya")
	(menu._skin_list.find_child("skin_" + SHARK, true, false) as Button).pressed.emit()
	await _frames(3)
	check(menu.bg.model.skin == SHARK, "14. Y se vuelve a poner")
	Settings.reset_all()
	menu.show_screen("character")
	await _frames(3)
	(menu._skin_list.find_child("skin_" + SHARK, true, false) as Button).pressed.emit()
	await _frames(3)
	check(menu.current == "shop" and shop.item == SHARK, "14. Sin comprarla, PERSONAJE lleva a su ficha de la tienda")


func test_new_restart() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(2100)
	for def: Array in [["weapons", "pistola"], ["weapons", "escopeta"], ["cosmetics", SHARK]]:
		Progression.buy_item(def[0], def[1])
	Progression.equip_cosmetic("personaje", SHARK)
	Settings.set_value("equipped_weapons", ["pistola", "escopeta", "katana"])
	Settings.save_settings()
	OS.set_environment("PHASE", "guns_restart")
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "res://tests/guns_test.tscn"], out, true)
	OS.set_environment("PHASE", "")
	for l in (out[0] as String).split("\n"):
		if l.begins_with("OK ") or l.begins_with("FALLO"):
			print("   (otro proceso) ", l)
	check(code == 0, "12. Al cerrar y abrir el juego siguen las dos armas, lo equipado y la skin", "código %d" % code)


func _after_guns_restart() -> void:
	check(Progression.bought("weapons", "pistola") and Progression.bought("weapons", "escopeta") and Progression.mana() == 100, "Compradas y saldo correcto")
	var ids := WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id)
	check("pistola" in ids and "escopeta" in ids, "Siguen equipadas", str(ids))
	check(ProtagonistMesh.worn_skin() == SHARK, "La skin sigue puesta")


# ------------------------------------------------------------------ combate

func test_new_models() -> void:
	for id: String in NEW:
		var w := await _equip([id])
		var need := ["cajon", "canon", "cierre", "gatillo"] + (["cargador", "empunadura", "martillo"] if id == "pistola" else ["guardamanos", "culata", "cartucho"])
		var miss := need.filter(func(p: String) -> bool: return not w.model.parts.has(p))
		var tris := _tri(w.model.body)
		check(miss.is_empty() and tris > 3000 and tris < 9000, "1. %s: carga con todas sus piezas (%d triángulos)" % [id, tris], str(miss))
		check(w is Rifle and w.mode_text() != "" and not w.has_special and not w.automatic, "1. %s: un disparo por pulsación" % id)


func test_new_pistol() -> void:
	var w := await _equip(["pistola"])
	check(w.stat("damage") == 65.0 and w.fire_rate == 2.0 and w.mag_size == 7 and w.stat("reload") == 1.6, "5. Pistola: 65 de daño, 2 disparos/s, 7 balas y 1,6 s")
	var e := _dummy("condenado", Vector3(0, 0, -4))
	await _frames(2)
	_aim_at(e.global_position + Vector3(0, 0.9, 0))
	var hp := e.health
	check(_shoot() == 1, "3. Pistola: dispara en el mismo instante de la pulsación")
	await _frames(2)
	check(absf(hp - e.health - 65.0) < 0.1, "4. Pistola: 65 de daño a un enemigo", "%.1f" % (hp - e.health))
	_free(e)
	w = await _equip(["pistola"])
	var times := await _tap_fire(155)
	var fired := times.size()
	var gap := float(times[-1] - times[0]) / (times.size() - 1)
	check(absf(gap - 30.0) < 0.6 and w.mag == 7 - fired, "5. Pistola: pulsando sin parar, uno cada 0,5 s y gasta una bala cada vez", "%.1f pasos, %d tiros, %d balas" % [gap, fired, w.mag])
	check(await _hold(60) <= 1, "5. Pistola: mantener pulsado no dispara sola")
	w = await _equip(["pistola"])
	w.mag = 1
	_shoot()
	check(w.mag == 0 and w.reload_left > 0.0, "6. Pistola: al vaciarse recarga sola")
	var gone := false
	var open := 0.0
	var t := 0
	while w.reload_left > 0.0 and t < 200:
		await _frames(1)
		gone = gone or not (w.model.parts["cargador"] as Node3D).visible
		if t < 60:
			open = maxf(open, (w.model.parts["cierre"] as Node3D).position.z - (w.model._home["cierre"] as Vector3).z)
		t += 1
	check(w.mag == 7 and absf(t / 60.0 - 1.6) < 0.05, "7. Pistola: recarga las siete en 1,6 s", "%.2f s" % (t / 60.0))
	check(gone and open > 0.03, "2. Pistola: la corredera queda abierta y sale el cargador", "%s %.3f" % [gone, open])
	await _frames(20)
	check((w.model.parts["cierre"] as Node3D).position.is_equal_approx(w.model._home["cierre"]), "2. Pistola: al acabar, todo vuelve a su sitio")


func test_new_pellets() -> void:
	var w := await _equip(["escopeta"]) as Escopeta
	check(w.stat("damage") * w.stat("pellets") == 120.0 and int(w.stat("pellets")) == 8 and w.fire_rate == 1.2 and w.mag_size == 6 and w.stat("shell_time") == 0.5, "5. Escopeta: 8 perdigones de 15 (120), 1,2 disparos/s, 6 cartuchos y 0,5 s cada uno")
	var e := _dummy("condenado", Vector3(0, 0, 3.4))
	e.health = 1000.0
	await _frames(2)
	_aim_at(e.global_position + Vector3(0, 0.9, 0))
	var hp := e.health
	var hits := [0]
	var count := func(_e: Node, _d: float, _c: bool) -> void: hits[0] += 1
	ctrl.enemy_hit.connect(count)
	check(_shoot() == 1 and w.mag == 5, "6. Escopeta: un disparo gasta un cartucho")
	ctrl.enemy_hit.disconnect(count)
	check(hits[0] == 8 and w.pellet_hits == 8 and absf(hp - e.health - 120.0) < 0.1, "3. Escopeta: de cerca dan los ocho a la vez y hacen 120", "%d, %.1f" % [hits[0], hp - e.health])
	_free(e)


func test_new_range() -> void:
	var average := []
	for d: float in [3.0, 8.0, 14.0, 22.0]:
		var w := await _equip(["escopeta"]) as Escopeta
		var e := _dummy("condenado", Vector3(0, 0, 6.0 - d))
		await _frames(2)
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		var hits := 0
		var bad := []
		var watch := func(_e: Node, dealt: float, crit: bool) -> void:
			if not crit and absf(dealt - 15.0) > 0.1:
				bad.append(dealt)
		ctrl.enemy_hit.connect(watch)
		for i in 12:
			w.refill()
			ctrl.cooldown = 0.0
			w.climb = 0.0
			_aim_at(e.global_position + Vector3(0, 0.9, 0))
			_shoot()
			hits += w.pellet_hits
		average.append(hits / 12.0)
		ctrl.enemy_hit.disconnect(watch)
		check(bad.is_empty(), "4. Escopeta a %d m: cada perdigón que da hace 15 (más si es en la cabeza)" % int(d), str(bad))
		_free(e)
	print("MEDIDA perdigones que dan a 3, 8, 14 y 22 m: ", average)
	check(average[0] > 7.5 and average[1] < average[0] and average[2] < average[1] and average[3] < average[2] and average[3] < 2.5, "4. Escopeta: cuanto más lejos, menos perdigones dan", str(average))


func test_new_pump() -> void:
	var w := await _equip(["escopeta"]) as Escopeta
	var grip: Node3D = w.model.parts["guardamanos"]
	var home := grip.position
	var hand := w.model.left_hand.origin
	var shells := w.casings.ejected
	_shoot()
	check(not w.pumped and w.casings.ejected == shells, "8. Corredera: tras el disparo hay que moverla y el cartucho aún no ha salido")
	var back := 0.0
	var hand_back := 0.0
	var at := 0
	var out := 0
	for i in 60:
		await _frames(1)
		back = maxf(back, grip.position.z - home.z)
		hand_back = maxf(hand_back, w.model.left_hand.origin.z - hand.z)
		if w.casings.ejected > shells and out == 0:
			out = i + 1
		if w.pumped and at == 0:
			at = i + 1
	check(back > 0.06 and hand_back > 0.05, "8. Corredera: va atrás con la mano y vuelve", "%.3f %.3f" % [back, hand_back])
	check(out > 0 and out < at and w.casings.ejected == shells + 1, "8. Corredera: expulsa un cartucho al abrirse", "sale en %d, lista en %d" % [out, at])
	check(at < 60 and grip.position.is_equal_approx(home) and w.pumps > 0, "8. Corredera: lista antes del siguiente disparo", "%.2f s" % (at / 60.0))
	w = await _equip(["escopeta"]) as Escopeta
	var times := await _tap_fire(260)
	var gap := float(times[-1] - times[0]) / (times.size() - 1)
	check(absf(gap - 50.0) < 1.1, "5. Escopeta: pulsando sin parar, 1,2 disparos por segundo", "%.1f pasos" % gap)


func test_new_shells() -> void:
	var w := await _equip(["escopeta"]) as Escopeta
	w.mag = 2
	(main.hud.reload_button as Button).pressed.emit()
	var seen := []
	var red := false
	var far := 0.0
	var t := 0
	while w.reload_left > 0.0 and t < 400:
		await _frames(1)
		t += 1
		red = red or (w.model.parts["cartucho"] as Node3D).visible
		far = maxf(far, w.model.left_hand.origin.distance_to((w.model._poses[0] as Transform3D).origin))
		if seen.is_empty() or seen[-1][0] != w.mag:
			seen.append([w.mag, t])
	check(seen.map(func(s: Array) -> int: return s[0]) == [2, 3, 4, 5, 6], "7. Escopeta: los cartuchos entran de uno en uno", str(seen))
	check(absf(t / 60.0 - 4 * 0.5) < 0.05 and absf((seen[2][1] - seen[1][1]) / 60.0 - 0.5) < 0.04, "7. Escopeta: 0,5 s por cartucho", "%.2f s los cuatro" % (t / 60.0))
	check(red and far > 0.2, "2. Escopeta: la mano mete cada cartucho", "%.2f" % far)
	check(w.pumped and w.can_fire(), "7. Escopeta: si quedaba alguno, no hace falta montarla")
	await _frames(30)
	check(not (w.model.parts["cartucho"] as Node3D).visible, "2. Escopeta: el cartucho de la mano desaparece al acabar")
	w = await _equip(["escopeta"]) as Escopeta
	w.mag = 1
	_shoot()
	check(w.mag == 0 and w.reload_left <= 0.0, "7. Escopeta: con el último disparo, primero expulsa el cartucho")
	t = 0
	while not (w.mag == 6 and w.pumped and w.reload_left <= 0.0) and t < 500:
		await _frames(1)
		t += 1
	check(t < 290, "7. Escopeta: después recarga sola los seis y se monta", "%.2f s" % (t / 60.0))


func test_new_interrupt() -> void:
	var w := await _equip(["escopeta"]) as Escopeta
	w.mag = 2
	ctrl.reload()
	await _frames(40)
	check(w.mag == 3 and _shoot() == 1 and w.reload_left <= 0.0 and w.mag == 2, "7. Escopeta: disparar corta la recarga y dispara al instante", str(w.mag))
	w = await _equip(["escopeta"]) as Escopeta
	w.mag = 0
	ctrl.reload()
	await _frames(10)
	check(_shoot() == 0 and w.reload_left > 0.0, "7. Escopeta: sin ningún cartucho dentro no se corta")
	await _frames(30)
	var before := ctrl.shots_fired
	_shoot()
	check(w.reload_left <= 0.0 and not w.pumped and ctrl.shots_fired == before, "7. Escopeta: si estaba vacía, antes hay que montarla")
	await _frames(35)
	check(ctrl.shots_fired == before + 1, "7. Escopeta: y dispara sola en cuanto está montada")


func test_new_switching() -> void:
	var list := await _equip(["escopeta", "pistola", "ak47", "voltaico"])
	var s := list as Escopeta
	_shoot()
	ctrl.select(1)
	check(_shoot() == 1, "2. Cambio: la pistola dispara en cuanto se cambia")
	await _frames(20)
	ctrl.select(0)
	check(_shoot() == 0 and not s.pumped, "8. Cambio: la escopeta sigue pendiente de mover la corredera")
	await _frames(45)
	check(s.pumped and s.casings.ejected > 0, "8. Cambio: al sacarla termina el movimiento sola")
	s.mag = 2
	ctrl.reload()
	await _frames(40)
	ctrl.select(1)
	await _frames(3)
	check(s.mag == 3 and s.reload_left <= 0.0, "7. Cambio: corta la recarga y conserva los cartuchos metidos", str(s.mag))
	for i in 40:
		ctrl.select(i % 4)
		await _frames(2)
	await _frames(20)
	check(main.find_children("casquillos", "", true, false).size() == 1 and main.find_children("cartuchos", "", true, false).size() == 1, "2. Cambio: cambiar muchas veces no acumula nada")


func test_new_effects() -> void:
	var names := ["pistola_shot", "pistola_mag_out", "pistola_mag_in", "pistola_slide", "escopeta_shot", "escopeta_pump", "escopeta_shell"]
	check(names.all(func(n: String) -> bool: return Sfx._streams.get(n) != null), "9. Sonidos propios cargados")
	for id: String in NEW:
		var w := await _equip([id])
		await _frames(30)
		var rest := w.model.body.transform
		var before := w.casings.ejected
		_shoot()
		var flash := w.model._flash.visible
		var moved := 0.0
		for i in 40:
			await _frames(1)
			moved = maxf(moved, w.model.body.transform.origin.distance_to(rest.origin))
		check(flash and moved > 0.02 and not w.model._flash.visible and w.casings.ejected == before + 1, "9. %s: fogonazo, golpe y casquillo" % id, "%s %.3f" % [flash, moved])
		check(Gore.PROFILES.has(id) and Wounds.PROFILES.has(id) and Dismember.PROFILES.has(id), "9. %s: sangre, heridas y desmembramiento propios" % id)


func test_new_recoil() -> void:
	var up := {}
	for id: String in ["m16", "ak47", "pistola", "escopeta"]:
		var w := await _equip([id])
		var from := player.pitch
		_shoot()
		var top := 0.0
		for i in 60:
			await _frames(1)
			top = maxf(top, rad_to_deg(player.pitch - from))
		up[id] = top
		check(absf(rad_to_deg(player.pitch - from)) < 0.25, "2. %s: la mira vuelve sola" % id, "%.2f" % rad_to_deg(player.pitch - from))
	check(up["pistola"] > up["ak47"] * 2.0 and up["escopeta"] > up["pistola"] * 1.4, "2. Retroceso: alto en la pistola y muy alto en la escopeta", str(up))
	check(RifleConfig.value("pistola", "spread") < 0.2 and RifleConfig.value("escopeta", "spread") > 3.0, "3. Precisión alta en la pistola y dispersión media-alta en la escopeta")


func test_new_movement() -> void:
	for id: String in NEW:
		var w := await _equip([id])
		check(w.move_mult == 1.0 and w.slide_mult == 1.0 and w.allow_wallrun, "15. %s: no cambia el movimiento" % id)
		var shots := 0
		player.move_input = Vector2(0, 1)
		shots += _shoot()
		await _frames(10)
		player.request_jump()
		await _frames(8)
		player.request_jump()
		await _frames(22)
		var jumped := not player.is_on_floor()
		shots += _shoot()
		await _frames(40)
		player.stamina = Player.STAMINA_MAX
		var slid := player.start_slide()
		shots += _shoot()
		await _frames(20)
		player.stop_slide()
		player.stamina = Player.STAMINA_MAX
		var dodged := player.dodge(1)
		player.move_input = Vector2.ZERO
		await _frames(40)
		shots += _shoot()
		check(jumped and slid and dodged and shots >= 3, "15. %s: dispara mientras corre, salta, se desliza y esquiva" % id, "%s %s %s %d" % [jumped, slid, dodged, shots])


func test_new_enemies() -> void:
	for kind: String in ["condenado", "desgarrador", "verdugo", "ejecutor", "calavera", "loupoli", "depredador", "juggernaut", "ninja"]:
		var killed := []
		for id: String in NEW:
			var w := await _equip([id])
			var e := _dummy(kind, Vector3(0, 0, 2), 300.0)
			await _frames(2)
			var body: Node3D = e.find_children("*", "CollisionShape3D", true, false)[0]
			for i in 30:
				if not is_instance_valid(e) or not e.alive:
					break
				_aim_at(body.global_position)
				w.refill()
				ctrl.cooldown = 0.0
				_shoot()
				await _frames(2)
			killed.append(not is_instance_valid(e) or not e.alive or e.health <= 1.0)     # el Ninja aguanta con 1 para su último ataque
			_free(e)
			await _frames(2)
		check(killed == [true, true], "4. Las dos vencen a: " + kind, str(killed))


## Con los botones de verdad del HUD.
func test_new_touch() -> void:
	for id: String in NEW:
		var w := await _equip([id, "katana"])
		check(not main.hud.special_button.shown(), "15. %s: sin botones nuevos en pantalla" % id)
		check(main.hud.reload_button.visible and main.hud.reload_button.text.begins_with(w.ammo_text()), "6. %s: el HUD enseña la munición" % id, main.hud.reload_button.text)
		w.mag = 3
		await _frames(2)
		var b := main.hud.reload_button as Button
		var pos := b.get_global_rect().get_center()
		_touch(pos, true)
		await _frames(2)
		_touch(pos, false)
		await _frames(2)
		check(w.reload_left > 0.0, "15. %s: tocar la munición recarga" % id)


func test_new_performance() -> void:
	var cost := {}
	for id: String in ["matadora", "pistola", "escopeta"]:
		var w := WeaponRegistry.create(id)
		w.refill()
		w.prepare(ctrl)
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.weapon_changed.emit(0)
		player.global_position = Vector3(0, 0.05, 6)
		var e := _dummy("condenado", Vector3(0, 0, 2))
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		await _frames(20)
		var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var worst := 0
		var us := 0
		for i in 20:
			w.refill()
			ctrl.cooldown = 0.0
			var t := Time.get_ticks_usec()
			ctrl.trigger_down()
			t = Time.get_ticks_usec() - t
			ctrl.trigger_up()
			us += t
			worst = maxi(worst, t if i > 0 else 0)
			await _frames(3)
		cost[id] = us / 20
		print("MEDIDA %s: %d us por disparo, peor %d" % [id, us / 20, worst])
		if id != "matadora":
			check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 4, "9. %s: disparar no crea nodos" % id, "%d -> %d" % [nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		_free(e)
		await _frames(2)
	check(cost["pistola"] < 4000 and cost["escopeta"] < 8000, "Rendimiento: el disparo cuesta menos de medio fotograma en este equipo", str(cost))


func test_new_skin_play() -> void:
	main.queue_free()
	await _frames(5)
	var numbers := {}
	var seen := {}
	for on: bool in [false, true]:
		Settings.reset_all()
		Settings.values["tutorial_done"] = true
		if on:
			Progression.add_mana(800)
			Progression.buy_item("cosmetics", SHARK)
			Progression.equip_cosmetic("personaje", SHARK)
		await _start_game()
		await _frames(10)
		numbers[on] = [player.health, Player.STAMINA_MAX, player.melee_upgrade, ctrl.weapons.map(func(w: Weapon) -> Array: return [w.id, w.fire_rate, w.mag_size, w.move_mult])]
		var arms := main.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh == ProtagonistMesh.part("fp_arm_r", SHARK))
		var legs := main.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh == ProtagonistMesh.part("shin_r", SHARK))
		seen[on] = [arms.size(), legs.size()]
		main.queue_free()
		await _frames(5)
	check(seen[false] == [0, 0] and seen[true][0] == 1 and seen[true][1] == 1, "14. En la partida la llevan los brazos y las piernas", str(seen))
	check(numbers[false] == numbers[true], "14. No cambia vida, estamina ni armas")
	var tris := {}
	for s: String in ["", SHARK]:
		tris[s] = 0
		for p: String in ["head", "torso", "antenna", "hips", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r"]:
			tris[s] += ProtagonistMesh.part(p, s).get_faces().size() / 3
	print("MEDIDA triángulos del personaje: ", tris)
	check(tris[SHARK] < 16000, "14. La skin tiene un modelo ligero", str(tris))
