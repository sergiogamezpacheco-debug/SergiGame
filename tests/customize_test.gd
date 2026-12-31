extends "res://tests/rifles_test.gd"
## Pruebas del menú de personalización de las armas convencionales, con las utilidades de rifles_test.gd.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/customize_test.tscn   (ONLY=equip,save... para algunas)
##
## Los botones se pulsan con toques simulados. La persistencia se comprueba de verdad: se cierra lo guardado
## y se abre otro proceso del juego (PHASE=restart) que lee el archivo desde cero.

const GUNS := ["ak47", "m16"]
const SLOTS := ["mira", "canon", "culata", "cargador", "empunadura"]
const SET_AK := {"mira": "punto_rojo", "canon": "compensador", "cargador": "cargador_ampliado"}
const SET_M16 := {"mira": "telescopica", "culata": "culata_ligera", "empunadura": "vertical"}

var menu: MainMenu
var screen: CustomizeScreen


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	if OS.get_environment("PHASE") != "":
		Settings.load_settings()      # al arrancar se leyó con las dos ranuras
	get_tree().root.size = Vector2i(1600, 720)
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	if OS.get_environment("PHASE") == "restart":
		await _after_restart()
	else:
		Settings.reset_all()
		Settings.values["tutorial_done"] = true
		Settings.values["progression"] = {"format": 1}      # partida anterior a la tienda: ya tiene los fusiles
		for id: String in AccessoryConfig.LIST:
			Progression._d()["accessories"][id] = 0
		MainMenu.scene_changer = func(_p: String) -> void: pass
		CrashReport.previous_unclean = false
		await _open_menu()
		var only := OS.get_environment("ONLY")
		for t in ["entry", "guns", "equip", "info", "visual", "view", "save", "cost", "layout", "restart", "combat"]:
			if only == "" or t in only.split(","):
				await call("test_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _open_menu() -> void:
	if menu:
		menu.queue_free()
		await _frames(2)
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	screen = menu.customize_screen
	await _frames(45)


func _open_screen(gun := "ak47") -> void:
	menu.show_screen("arsenal")
	menu.select_weapon(WeaponRegistry.ids().find(gun))
	menu.show_screen("customize")
	await _frames(20)


## Pulsa de verdad un botón a la vista: si algo lo tapa o se sale de la pantalla, no responde.
func _tap(id: String, from: Node = screen) -> void:
	var b := from.find_child(id, true, false) as Button
	if b == null or not b.is_visible_in_tree():
		check(false, "Existe el botón " + id)
		return
	var p := b.get_global_rect().get_center()
	_touch(p, true)
	await get_tree().process_frame
	_touch(p, false)
	await _frames(2)


func _drag(index: int, from: Vector2, to: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = to
	ev.relative = to - from
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## Llega a un arma con las flechas, como el jugador.
func _go(gun: String) -> void:
	for i in screen.rifles.size():
		if screen.rifle.id == gun:
			return
		await _tap("gun_next")
	check(screen.rifle.id == gun, "Las flechas llegan a " + gun)


func _wear(attached: Dictionary) -> void:
	for s: String in attached:
		await _tap("slot_" + s)
		await _tap("part_" + attached[s])
		await _tap("equip")


func _fitting(gun: String) -> Array:
	return AccessoryConfig.LIST.keys().filter(func(id: String) -> bool: return AccessoryConfig.fits(id, gun))


func _value(row: String, from: Node) -> String:
	var r := from.find_child("stat_" + row, true, false)
	return (r.find_child("value", true, false) as Label).text if r else ""


func _numbers(w: Rifle) -> Dictionary:
	var out := {}
	for m: String in w.modes:
		w.set_mode(m)
		for k: String in RifleStatText.DEFS:
			out[m + "/" + k] = w.stat(k)
	w.set_mode(w.modes[-1])
	for k: String in ["mag_size", "kick", "move_mult", "sound", "sound_volume", "fire_rate", "aim", "zoom"]:
		out[k] = w.get(k)
	return out


# ------------------------------------------------------------------ menú

func test_entry() -> void:
	menu.show_screen("arsenal")
	menu.select_weapon(WeaponRegistry.ids().find("matadora"))
	check(menu._detail.find_child("customize", true, false) == null, "Las armas legendarias no tienen PERSONALIZAR")
	menu.select_weapon(WeaponRegistry.ids().find("m16"))
	await _frames(3)
	menu._detail_scroll.ensure_control_visible(menu._detail.find_child("customize", true, false))
	await _frames(3)
	await _tap("customize", menu._detail)
	check(menu.current == "customize" and screen.rifle.id == "m16", "Desde Armamento se abre la personalización del arma elegida", menu.current)
	check(not menu.mana_counter.visible, "El contador de Maná no tapa la pantalla")
	await _tap("back")
	check(menu.current == "arsenal" and menu._weapons[menu._selected].id == "m16", "VOLVER regresa a Armamento, en la misma arma", menu.current)
	menu.show_screen("customize")
	menu.go_back()
	check(menu.current == "arsenal", "El botón atrás de Android también vuelve a Armamento")


func test_guns() -> void:
	await _open_screen()
	await _go("m16")
	check(screen.rifle.id == "m16" and screen._title.text == "M16" and menu.bg._shown == screen.rifle, "1. Cambia al M16: nombre, datos y modelo")
	await _go("ak47")
	check(screen.rifle.id == "ak47" and screen._title.text == "AK-47" and menu.bg._shown == screen.rifle, "1. Vuelve al AK-47")
	await _frames(2)
	check(menu.bg.weapon_root.get_child_count() == 1, "1. Solo queda un modelo en pantalla", str(menu.bg.weapon_root.get_child_count()))


func test_equip() -> void:
	for gun: String in WeaponRegistry.CONVENTIONAL:
		await _open_screen(gun)
		var w := screen.rifle
		var clean := _numbers(w)
		var bad := []
		for s: String in RifleConfig.SLOTS:
			var tab := screen.find_child("slot_" + s, true, false) as Button
			if AccessoryConfig.options(gun, s).is_empty():
				if tab.visible:
					bad.append("enseña %s sin tener nada" % s)
				continue
			await _tap("slot_" + s)
			var cards := screen._cards.get_children().map(func(c: Node) -> String: return String(c.name).trim_prefix("part_"))
			if cards != AccessoryConfig.options(gun, s) or cards.is_empty() or cards.any(func(id: String) -> bool: return not AccessoryConfig.fits(id, gun) or AccessoryConfig.slot_of(id) != s):
				bad.append("%s enseña %s" % [s, cards])
			for id: String in cards:
				await _tap("part_" + id)
				if w.attachments.get(s, "") == id:
					bad.append("mirar %s ya lo pone" % id)
				await _tap("equip")
				if w.attachments != {s: id}:
					bad.append("%s: %s" % [id, w.attachments])
				for k: String in RifleStatText.DEFS:
					if not is_equal_approx(w.stat(k), RifleConfig.value(gun, k, w.mode, {s: id})):
						bad.append("%s no aplica %s" % [id, k])
			await _tap("equip")
			if not w.attachments.is_empty():
				bad.append("no se retira " + s)
			if _numbers(w) != clean:
				bad.append("%s deja cambios al quitarlo" % s)
		check(bad.is_empty(), "2-4. %s: sus %d piezas compatibles se ponen, se sustituyen y se quitan" % [gun, _fitting(gun).size()], str(bad))
		if not gun in GUNS:
			continue
		await _wear(SET_AK)
		check(w.attachments == SET_AK, "2. %s: una pieza por categoría, varias a la vez" % gun, str(w.attachments))
		await _tap("clear_all")
		check(w.attachments.is_empty() and _numbers(w) == clean, "3. %s: QUITAR TODO devuelve los valores exactos de fábrica" % gun)
	# Compatibilidad: una pieza que deja de servirle al M16 desaparece de su lista y no se carga.
	var old: Array = AccessoryConfig.LIST["punto_rojo"]["rifles"]
	AccessoryConfig.LIST["punto_rojo"]["rifles"] = ["ak47"]
	screen.select_slot("mira")
	await _go("m16")
	screen.select_slot("mira")
	check(screen._cards.get_child_count() == 2 and AccessoryConfig.clean("m16", {"mira": "punto_rojo"}).is_empty(), "4. Una pieza incompatible no se enseña ni se puede cargar")
	AccessoryConfig.LIST["punto_rojo"]["rifles"] = old


func test_info() -> void:
	await _open_screen()
	var bad := []
	for gun: String in WeaponRegistry.CONVENTIONAL:
		await _go(gun)
		for id: String in _fitting(gun):
			var a: Dictionary = AccessoryConfig.LIST[id]
			screen.select_slot(a["slot"])
			screen.select_accessory(id)
			var texts := screen._detail.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
			for t: String in [a["name"], a["text"]] + a["pros"].map(func(x: String) -> String: return "+  " + x) + a["cons"].map(func(x: String) -> String: return "−  " + x):
				if not t in texts:
					bad.append("%s sin «%s»" % [id, t])
			if ((screen._cards.find_child("part_" + id, true, false) as Node).find_child("picture", true, false) as TextureRect).texture == null:
				bad.append(id + " sin imagen")
			var keys: Array = a.get("add", {}).keys() + a.get("mult", {}).keys()
			keys = keys.filter(func(k: String) -> bool: return RifleConfig.uses(gun, k))
			for k: String in keys:
				if _value(k, screen._detail) == "":
					bad.append("%s no enseña %s" % [id, k])
			if screen._detail.find_children("stat_*", "", true, false).size() != keys.size():
				bad.append(id + " enseña valores que no cambia")
	check(bad.is_empty(), "Cada pieza enseña nombre, imagen, descripción, ventajas, desventajas y lo que modifica", str(bad))
	await _go("ak47")
	screen.remove_all()
	check(_value("mag_size", screen._summary) == "30", "6. Sin accesorios se ve el valor de fábrica", _value("mag_size", screen._summary))
	await _wear({"cargador": "cargador_ampliado", "canon": "silenciador"})
	check(_value("mag_size", screen._summary) == "30  ›  45" and _value("damage", screen._summary) == "20,0  ›  18,6" and _value("reload", screen._summary) == "1,70 s  ›  2,12 s",
		"6. La comparación se actualiza al poner piezas", "%s, %s, %s" % [_value("mag_size", screen._summary), _value("damage", screen._summary), _value("reload", screen._summary)])
	check(RifleStatText.verdict("reload", 1.7, 2.1) == -1 and RifleStatText.verdict("recoil_up", 0.8, 0.6) == 1 and RifleStatText.verdict("damage", 20, 18) == -1 and RifleStatText.verdict("move", 1, 1) == 0,
		"6. Verde si mejora y rojo si empeora, también cuando menos es mejor")
	screen.remove_all()
	check(_value("mag_size", screen._summary) == "30", "6. Y vuelve al quitarlas")


func test_visual() -> void:
	await _open_screen()
	var bad := []
	for gun: String in WeaponRegistry.CONVENTIONAL:
		await _go(gun)
		for id: String in _fitting(gun):
			var a: Dictionary = AccessoryConfig.LIST[id]
			screen.select_slot(a["slot"])
			screen.select_accessory(id)
			screen.toggle_equipped()
			# En el mismo fotograma: la pieza está montada, a la vista y con luz de taller.
			var meshes := screen.rifle.model.body.find_children("*", "MeshInstance3D", true, false)
			if not a.get("factory", false):
				var mesh: Mesh = RifleModel.piece(gun, id)["mesh"]
				var mounted := meshes.filter(func(m: MeshInstance3D) -> bool: return m.mesh == mesh and m.is_visible_in_tree() and m.layers & MenuBackground.BENCH_LAYER)
				if mounted.size() != 1:
					bad.append("%s/%s: %d" % [gun, id, mounted.size()])
			screen.toggle_equipped()
			if not screen.rifle.model._added.is_empty() or not screen.rifle.model._factory.is_empty():
				bad.append("%s/%s no se quita del modelo" % [gun, id])
	check(bad.is_empty(), "5. Cada pieza se monta y se quita del modelo en el mismo fotograma", str(bad))


func test_view() -> void:
	await _open_screen()
	var bg := menu.bg
	var mid := Vector2(740, 330)
	var yaw := bg.weapon_yaw
	_touch(mid, true, 0)
	_drag(0, mid, mid + Vector2(90, 0))
	check(absf(bg.weapon_yaw - yaw) > 0.3 and is_equal_approx(bg.weapon_tilt, MenuBackground.BENCH_TILT), "Un dedo hacia los lados gira el arma", str(bg.weapon_yaw - yaw))
	_drag(0, mid, mid + Vector2(0, 60))
	check(bg.weapon_tilt > MenuBackground.BENCH_TILT + 0.1, "Hacia arriba y abajo la inclina")
	_drag(0, mid, mid + Vector2(0, 5000))
	check(is_equal_approx(bg.weapon_tilt, MenuBackground.MAX_TILT), "La inclinación tiene tope")
	var z := bg.weapon_zoom
	var other := mid + Vector2(60, 0)
	_drag(0, mid, mid)
	_touch(other, true, 1)
	yaw = bg.weapon_yaw
	_drag(1, other, other + Vector2(200, 0))
	check(bg.weapon_zoom > z + 0.2 and is_equal_approx(bg.weapon_yaw, yaw), "Separar dos dedos acerca sin girar", str(bg.weapon_zoom - z))
	_touch(mid, false, 0)
	_touch(other, false, 1)
	z = bg.weapon_zoom
	await _tap("zoom_out")
	check(bg.weapon_zoom < z, "El botón − aleja")
	for i in 8:
		await _tap("zoom_in")
	check(is_equal_approx(bg.weapon_zoom, 1.0), "El botón + acerca, con tope")
	# Un gesto que empieza en un panel no mueve el arma.
	yaw = bg.weapon_yaw
	_touch(Vector2(200, 300), true, 0)
	_drag(0, Vector2(200, 300), Vector2(320, 300))
	_touch(Vector2(320, 300), false, 0)
	check(is_equal_approx(bg.weapon_yaw, yaw), "Deslizar sobre un panel no gira el arma")
	# Entera en el hueco con cualquier largo: el M16 con silenciador es el caso peor.
	for gun: String in GUNS:
		await _go(gun)
		bg.reset_view()
		await _wear({"canon": "silenciador", "culata": "culata_pesada"})
		await _frames(120)
		var out := _outside()
		check(out == "", "%s con silenciador cabe entre los paneles" % gun, out)
		screen.undo()


## Esquinas del arma que caen fuera del hueco entre paneles.
func _outside() -> String:
	var vs := get_viewport().get_visible_rect().size
	for n: Node in menu.bg.weapon_root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for i in 8:
			var p := menu.bg.camera.unproject_position(mi.global_transform * mi.get_aabb().get_endpoint(i))
			if p.x < vs.x * CustomizeScreen.VIEW_LEFT or p.x > vs.x * CustomizeScreen.SPLIT or p.y < vs.y * 0.14 or p.y > vs.y * 0.72:
				return "%s %s" % [mi.name, p]
	return ""


# ------------------------------------------------------------------ guardado

func test_save() -> void:
	Settings.values["rifle_loadouts"] = {}
	await _open_screen()
	screen.remove_all()
	await _wear({"mira": "punto_rojo"})
	check(screen.pending() and not screen._save.disabled and Settings.loadout("ak47").is_empty(), "7. Un cambio queda pendiente hasta GUARDAR")
	await _tap("undo")
	check(screen.rifle.attachments.is_empty() and not screen.pending(), "7. DESHACER vuelve a lo guardado")
	await _wear(SET_AK)
	await _tap("save")
	check(Settings.loadout("ak47") == SET_AK and screen._save.disabled and screen._save.text == "GUARDADO", "7. GUARDAR guarda el AK-47 y lo confirma")
	await _frames(2)
	var cfg := ConfigFile.new()
	cfg.load(Settings.SAVE_PATH)
	check(cfg.get_value("values", "rifle_loadouts", {}) == {"ak47": SET_AK}, "7. Está escrito en el archivo", str(cfg.get_value("values", "rifle_loadouts", {})))
	# Sin pulsar GUARDAR: cambiar de arma, salir y dejar la aplicación no pierden nada.
	await _go("m16")
	check(screen.rifle.attachments.is_empty(), "7. Cada fusil tiene su propia configuración")
	await _wear({"mira": "telescopica"})
	await _go("ak47")
	check(Settings.loadout("m16") == {"mira": "telescopica"} and screen.rifle.attachments == SET_AK, "7. Cambiar de arma guarda lo pendiente")
	await _go("m16")
	await _wear({"culata": "culata_ligera"})
	await _tap("back")
	check(Settings.loadout("m16") == {"mira": "telescopica", "culata": "culata_ligera"}, "7. Salir de la pantalla guarda lo pendiente")
	await _open_screen("m16")
	await _wear({"empunadura": "vertical"})
	menu.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	cfg.load(Settings.SAVE_PATH)
	check(cfg.get_value("values", "rifle_loadouts", {}).get("m16") == SET_M16, "7. Dejar la aplicación escribe lo pendiente en el momento")
	# Datos estropeados o de otra versión.
	var good: Dictionary = Settings.values["rifle_loadouts"].duplicate(true)
	for case: Array in [["texto", {}], [{"ak47": "x", "m16": 3}, {}], [{"ak47": {"mira": "no_existe", "canon": "culata_ligera", "culata": "culata_ligera"}, "otra": {"mira": "punto_rojo"}}, {"ak47": {"culata": "culata_ligera"}}]]:
		Settings.values["rifle_loadouts"] = case[0]
		Settings.save_settings()
		Settings.load_settings()
		check(Settings.get_value("rifle_loadouts") == case[1], "7. Un guardado estropeado no rompe nada", str(Settings.get_value("rifle_loadouts")))
	Settings.values["rifle_loadouts"] = good
	Settings.reset_config()
	check(Settings.get_value("rifle_loadouts") == good, "7. Restablecer los ajustes no borra los accesorios")
	Progression.new_game()
	check(Settings.get_value("rifle_loadouts") == good, "7. Una partida nueva los conserva, como las armas equipadas")


func test_cost() -> void:
	await _open_screen()
	var worst := 0
	var total := 0
	var n := 0
	for gun: String in GUNS:
		screen.select_rifle(screen.rifles[GUNS.find(gun)])
		for id: String in _fitting(gun):
			screen.select_slot(AccessoryConfig.slot_of(id))
			screen.select_accessory(id)
			await get_tree().process_frame
			var t := Time.get_ticks_usec()
			screen.toggle_equipped()
			t = Time.get_ticks_usec() - t
			worst = maxi(worst, t)
			total += t
			n += 1
			await get_tree().process_frame
	print("MEDIDA cambiar una pieza y redibujar el menú: media %d us, peor %d us" % [total / n, worst])
	check(total / n < 6000, "Cambiar una pieza cabe en una parte del fotograma de este equipo", "%d us" % (total / n))
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 60:
		screen.select_accessory(["punto_rojo", "holografica"][i % 2]) if screen.slot == "mira" else screen.select_slot("mira")
		screen.toggle_equipped()
		await get_tree().process_frame
	screen.remove_all()
	await _frames(3)
	check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 40, "Cambiar piezas muchas veces no acumula nodos", "%d > %d" % [nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	screen.undo()


func test_layout() -> void:
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_tree().root.size = size
		await _open_menu()
		await _open_screen()
		var vs := get_viewport().get_visible_rect()
		var bad := []
		for gun: String in WeaponRegistry.CONVENTIONAL:
			await _go(gun)
			if screen._summary.get_global_rect().end.x > vs.size.x * CustomizeScreen.VIEW_LEFT:
				bad.append("%s: el panel de datos se ensancha" % gun)
			var buttons := screen.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.is_visible_in_tree())
			for b: Button in buttons:
				var r := b.get_global_rect()
				if not vs.grow(1).encloses(r):
					bad.append("%s: %s fuera %s" % [gun, b.name, r])
				if minf(r.size.x, r.size.y) < vs.size.y * 0.055:
					bad.append("%s: %s pequeño %s" % [gun, b.name, r.size])
				for o: Button in buttons:
					if o != b and o.get_global_rect().grow(-2).intersects(r.grow(-2)):
						bad.append("%s: %s pisa a %s" % [gun, b.name, o.name])
		check(bad.is_empty(), "%d×%d: los botones caben, no se pisan y tienen buen tamaño" % [size.x, size.y], str(bad))
	get_tree().root.size = Vector2i(1600, 720)
	await _open_menu()


# ------------------------------------------------------------------ reinicio y combate

func test_restart() -> void:
	Settings.values["equipped_weapons"] = ["ak47", "m16"]
	Settings.values["rifle_loadouts"] = {"ak47": SET_AK, "m16": SET_M16}
	Settings.save_settings()
	OS.set_environment("PHASE", "restart")
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "res://tests/customize_test.tscn"], out, true)
	OS.set_environment("PHASE", "")
	var lines := (out[0] as String).split("\n")
	for l in lines:
		if l.begins_with("OK ") or l.begins_with("FALLO"):
			print("   (otro proceso) ", l)
	check(code == 0 and "Pasadas: 5  Fallidas: 0" in lines, "8. Al cerrar y abrir el juego, los dos fusiles conservan sus accesorios", "código %d" % code)


func _after_restart() -> void:
	check(Settings.loadout("ak47") == SET_AK and Settings.loadout("m16") == SET_M16, "Se leen del archivo las dos configuraciones", str(Settings.get_value("rifle_loadouts")))
	await _open_menu()
	await _open_screen("m16")
	check(screen.rifle.attachments == SET_M16 and not screen.pending() and screen.rifle.model._added.size() >= 3, "El menú abre con las piezas del M16 montadas")
	menu.queue_free()
	await _start_game()
	check(ctrl.weapons.size() == 2 and ctrl.weapons[0].attachments == SET_AK and ctrl.weapons[1].attachments == SET_M16, "La partida entra con las dos configuraciones")
	check(ctrl.weapons[0].mag_size == 45 and ctrl.weapons[0].mag == 45, "El AK-47 lleva 45 balas")
	check(is_equal_approx(ctrl.weapons[1].stat("recoil_up"), RifleConfig.value("m16", "recoil_up", "auto", SET_M16)), "El M16 lleva su retroceso cambiado")


func _start_game() -> void:
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons


## La partida de verdad (create_equipped), con las armas que salen de lo guardado.
func test_combat() -> void:
	menu.queue_free()
	menu = null
	Settings.values["equipped_weapons"] = ["ak47", "m16"]
	Settings.values["rifle_loadouts"] = {"ak47": {"cargador": "cargador_ampliado", "canon": "silenciador", "culata": "culata_pesada"}}
	await _start_game()
	var ak: Rifle = ctrl.weapons[0]
	var m16: Rifle = ctrl.weapons[1]
	check(ak.attachments.size() == 3 and ak.model._added.size() == 3 and ak.sound == "ak47_shot_sil", "9. En la partida el AK-47 lleva montado lo guardado, con su sonido")
	check(m16.attachments.is_empty() and m16.mag_size == 30 and is_equal_approx(m16.stat("damage"), 15.0), "10. El M16 sin accesorios sigue igual que de fábrica")
	main.arena.stop()
	player.invulnerable = true
	for def: Array in [[0, 18.6, "9. AK-47 personalizado"], [1, 15.0, "10. M16 sin accesorios"]]:
		ctrl.select(def[0])
		await _frames(30)
		var w: Rifle = ctrl.weapons[def[0]]
		w.set_mode("auto")
		w.refill()
		player.global_position = Vector3(0, 0.05, 6)
		var e := _dummy("condenado", Vector3(0, 0, -4))
		await _frames(3)
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		var hp := e.health
		var mag := w.mag
		ctrl.trigger_down()
		await _frames(1)
		ctrl.trigger_up()
		await _frames(4)
		var shots := mag - w.mag
		var each := (hp - e.health) / maxf(shots, 1.0)
		check(shots >= 1 and is_equal_approx(each, def[1]), def[2] + ": gasta balas y hace su daño a un enemigo", "%d tiros, %.2f de daño" % [shots, each])
		_free(e)
		w.mag = 5
		w.start_reload()
		check(is_equal_approx(w.reload_time, RifleConfig.value(w.rifle, "reload", "auto", w.attachments)), def[2] + ": recarga en su tiempo", str(w.reload_time))
		await _frames(int(w.reload_time * 60.0) + 6)
		check(w.mag == w.mag_size, def[2] + ": y llena su cargador", "%d de %d" % [w.mag, w.mag_size])
