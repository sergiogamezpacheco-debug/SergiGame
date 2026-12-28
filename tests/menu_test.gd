extends Node
## Pruebas del menú principal, Personaje y arsenal, Configuración, pausa y guardado (Prompt 9).
## Ejecutar:  godot --headless --path . res://tests/menu_test.tscn
##
## Los cambios de escena y el botón SALIR se interceptan (MainMenu.scene_changer y
## quit_handler) para que la prueba pueda seguir: se comprueba a qué escena se iría y
## la prueba crea esa escena ella misma.

const MainScript := preload("res://scripts/main.gd")

var failures := 0
var passed := 0
var results: Array[String] = []
var menu: MainMenu
var main: Node
var last_scene := ""
var quit_called := false
var settings: Node


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		results.append("OK    " + name)
	else:
		failures += 1
		results.append("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	MainScript.keyboard_debug = false
	MainMenu.scene_changer = func(p: String) -> void: last_scene = p
	MainMenu.quit_handler = func() -> void: quit_called = true
	CrashReport.previous_unclean = false

	await _open_menu()
	await test_home()
	await test_character()
	await test_arsenal()
	await test_settings()
	await test_quit_and_back()
	await test_start_game()
	await test_pause()
	await test_edit_layout_from_menu()
	await test_persistence()

	print("\n==== RESULTADOS MENÚ ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().paused = false
	get_tree().quit(1 if failures > 0 else 0)


func _open_menu() -> void:
	if main:
		main.queue_free()
		main = null
	if menu:
		menu.queue_free()
	await _frames(2)
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(5)


func _open_game(level: String) -> void:
	if menu:
		menu.queue_free()
		menu = null
	await _frames(2)
	MainScript.level_kind = level
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)


func _btn(root: Node, name: String) -> Button:
	return root.find_child(name, true, false) as Button


func _btn_text(root: Node, text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			return b
	return null


## Pulsación real con el dedo (evento táctil) sobre el centro de un botón.
func tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = at
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(2)
	var r := InputEventScreenTouch.new()
	r.index = 0
	r.position = at
	r.pressed = false
	Input.parse_input_event(r)
	await _frames(3)


func _visible(name: String) -> bool:
	return (menu.screens[name] as Control).visible


# ------------------------------------------------------------------ portada

func test_home() -> void:
	check(_visible("home"), "M-1: al arrancar aparece la portada del menú")
	var names := ["CONTINUAR", "NUEVA_PARTIDA", "TIENDA", "MEJORAS", "ARMAMENTO", "MODO_ZOMBIS", "COLECCIÓN", "OPCIONES", "ELEGIR_NIVEL", "PERSONAJE", "SALIR"]
	var found := 0
	for n in names:
		if _btn(menu.screens["home"], n):
			found += 1
	check(found == names.size(), "M-2: la portada tiene sus ocho secciones, elegir nivel, personaje y salir", "encontrados %d" % found)
	check(menu.bg.camera.current and menu.bg._particles.size() >= 3, "M-3: fondo 3D con cámara y partículas (ascuas, fuego y humo)")
	var p0: Vector3 = menu.bg.camera.global_position
	await _frames(60)
	check(menu.bg.camera.global_position.distance_to(p0) > 0.001, "M-4: la cámara del fondo se mueve despacio")
	await tap(_btn(menu.screens["home"], "ELEGIR_NIVEL"))
	check(_visible("levels") and not _visible("home"), "M-5: ELEGIR NIVEL (con el dedo) abre la selección de nivel")
	var lv := _btn(menu.screens["levels"], "level_foundry")
	check(lv != null and _btn(menu.screens["levels"], "level_test") != null, "M-6: se puede elegir Fundición Ceniza-4 o Sala de pruebas")
	await tap(_btn_text(menu.screens["levels"], "‹ VOLVER"))
	check(_visible("home"), "M-7: VOLVER regresa a la portada")


# ------------------------------------------------------------------ personaje

func test_character() -> void:
	_btn(menu.screens["home"], "PERSONAJE").pressed.emit()
	await _frames(40)
	check(_visible("character") and menu.bg.mode == "character", "M-8: PERSONAJE Y ARSENAL abre el personaje y la cámara va al pedestal")
	var dist: float = menu.bg.camera.global_position.distance_to(MenuBackground.PEDESTAL)
	check(dist < 7.0, "M-9: la cámara enfoca al personaje en 3D", "distancia %.1f" % dist)
	var yaw: float = menu.bg.model_yaw
	var at := Vector2(1000, 360)
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = at
	e.pressed = true
	menu._unhandled_input(e)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = at + Vector2(120, 0)
	d.relative = Vector2(120, 0)
	menu._unhandled_input(d)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = d.position
	menu._unhandled_input(up)
	check(absf(menu.bg.model_yaw - yaw) > 0.5, "M-10: arrastrar sobre el personaje lo gira", "%.2f -> %.2f" % [yaw, menu.bg.model_yaw])
	# Pellizco con dos dedos para acercar.
	var z0: float = menu.bg.zoom
	for i in 2:
		var t := InputEventScreenTouch.new()
		t.index = i
		t.position = Vector2(900 + i * 100, 360)
		t.pressed = true
		menu._unhandled_input(t)
	var pd := InputEventScreenDrag.new()
	pd.index = 1
	pd.position = Vector2(1200, 360)
	pd.relative = Vector2(200, 0)
	menu._unhandled_input(pd)
	for i in 2:
		var t := InputEventScreenTouch.new()
		t.index = i
		menu._unhandled_input(t)
	check(menu.bg.zoom > z0 + 0.1, "M-11: pellizcar acerca la cámara", "%.2f -> %.2f" % [z0, menu.bg.zoom])
	menu._zoom_slider.value = 0.0
	check(is_equal_approx(menu.bg.zoom, 0.0), "M-12: la barra de zoom aleja la cámara")
	_btn_text(menu.screens["character"], "Deslizar").pressed.emit()
	check(menu.bg.model.pose == "slide", "M-13: los botones de postura cambian la pose del personaje")
	await _frames(2)
	var eq := (settings.get_value("equipped_weapons") as Array).size()
	check(menu._equip_list.get_child_count() == eq, "M-14: se muestra el equipamiento actual", "%d filas, %d equipadas" % [menu._equip_list.get_child_count(), eq])


# ------------------------------------------------------------------ arsenal

func test_arsenal() -> void:
	_btn_text(menu.screens["character"], "ARMAS").pressed.emit()
	await _frames(5)
	check(_visible("arsenal") and menu.bg.mode == "arsenal", "M-15: la pestaña ARMAS abre el arsenal")
	var n_fire := 0
	var n_melee := 0
	for id in WeaponRegistry.ids():
		if WeaponRegistry.create(id).is_melee():
			n_melee += 1
		else:
			n_fire += 1
	var listed := menu._list_box.find_children("weapon_*", "Button", true, false).size()
	check(listed == n_fire, "M-16: ARMAS DE FUEGO lista solo las implementadas (%d)" % n_fire, "listadas %d" % listed)
	check(menu.bg.weapon_root.get_child_count() > 0, "M-17: el arma elegida se ve en 3D en el expositor")
	menu._set_cat("cuerpo")
	await _frames(2)
	var melee := menu._list_box.find_children("weapon_*", "Button", true, false).size()
	check(melee == n_melee and n_melee == 3, "M-18: CUERPO A CUERPO lista las 3 armas cuerpo a cuerpo", "listadas %d" % melee)
	# Límite de 4 armas equipadas (de fuego o cuerpo a cuerpo).
	var keep: Array = (settings.get_value("equipped_weapons") as Array).duplicate()
	settings.set_value("equipped_weapons", ["voltaico", "misiles", "minigun", "matadora"])
	_btn(menu._list_box, "weapon_hojas").pressed.emit()
	await _frames(2)
	check(_btn(menu._detail, "equip").disabled, "M-18b: con 4 equipadas no se puede equipar una quinta")
	_btn(menu._detail, "favorite").pressed.emit()
	await _frames(2)
	check(not "hojas" in settings.get_value("favorite_weapons") and (settings.get_value("equipped_weapons") as Array).size() == 4, "M-18c: marcar favorita no se salta el límite de 4")
	settings.set_value("equipped_weapons", ["voltaico", "misiles", "minigun"])
	menu._refresh_arsenal()
	await _frames(2)
	_btn(menu._detail, "equip").pressed.emit()
	await _frames(2)
	check("hojas" in settings.get_value("equipped_weapons"), "M-18d: se puede llevar un arma cuerpo a cuerpo entre las 4")
	settings.set_value("equipped_weapons", keep)
	menu._set_cat("fuego")
	await _frames(2)
	var cadena := _btn(menu._list_box, "weapon_minigun")
	cadena.pressed.emit()
	await _frames(2)
	var bars := menu._detail.find_children("*", "ProgressBar", true, false).size()
	check(bars >= 2, "M-19: el arma muestra estadísticas en barras y su descripción", "barras %d" % bars)
	_btn(menu._detail, "equip").pressed.emit()
	await _frames(2)
	check(not "minigun" in settings.get_value("equipped_weapons"), "M-20: DESEQUIPAR quita el arma del equipamiento")
	_btn(menu._detail, "equip").pressed.emit()
	await _frames(2)
	check("minigun" in settings.get_value("equipped_weapons"), "M-21: EQUIPAR la vuelve a poner")
	# No se puede quedar sin armas.
	settings.set_value("equipped_weapons", ["voltaico"])
	menu.select_weapon(0)
	await _frames(2)
	check(_btn(menu._detail, "equip").disabled, "M-22: no se puede desequipar la última arma")
	settings.set_value("equipped_weapons", ["voltaico", "misiles", "matadora"])
	_btn(menu._list_box, "weapon_matadora").pressed.emit()
	await _frames(2)
	_btn(menu._detail, "favorite").pressed.emit()
	await _frames(2)
	check("matadora" in settings.get_value("favorite_weapons"), "M-23: se puede marcar un arma como favorita")
	check(_btn(menu._list_box, "weapon_matadora").find_children("*", "Label", true, false).any(func(l): return (l as Label).text.begins_with("★")), "M-24: la favorita aparece con estrella en la lista")
	var made := WeaponRegistry.create_equipped()
	var ids := made.map(func(w): return w.id)
	check(ids == ["matadora", "voltaico", "misiles"], "M-25: en partida van las equipadas con la favorita primero", str(ids))
	menu.go_back()
	await _frames(2)
	check(_visible("home"), "M-26: VOLVER desde el arsenal regresa a la portada")


# ------------------------------------------------------------------ configuración

func _find_key(root: Node, key: String) -> Control:
	for c in root.find_children("*", "", true, false):
		if c.has_meta("key") and c.get_meta("key") == key:
			return c
	return null


func test_settings() -> void:
	_btn(menu.screens["home"], "OPCIONES").pressed.emit()
	await _frames(3)
	var ss: SettingsScreen = menu.settings_screen
	check(_visible("settings") and ss.visible, "M-27: OPCIONES abre los ajustes")
	check(ss._pages.size() == 5, "M-28: pestañas Gráficos, Controles, Audio, Juego y Avanzado")
	var needed := ["quality", "render_scale", "effects_level", "shadows", "fps_limit", "look_sensitivity", "aim_sensitivity",
		"controls_scale", "global_opacity", "master_volume", "music_volume", "sfx_volume", "show_fps", "show_speed",
		"show_damage_dirs", "show_wave_info", "vibration"]
	var missing := []
	for k in needed:
		if _find_key(ss, k) == null:
			missing.append(k)
	check(missing.is_empty(), "M-29: están todos los ajustes pedidos", "faltan " + str(missing))
	# Calidad Baja: aplica el preajuste.
	ss.show_tab(0)
	var q: OptionButton = _find_key(ss, "quality")
	q.select(0)
	q.item_selected.emit(0)
	await _frames(2)
	check(is_equal_approx(float(settings.get_value("render_scale")), 0.7) and int(settings.get_value("effects_level")) == 0 and not settings.get_value("shadows"),
		"M-30: calidad Baja baja resolución, efectos y quita sombras")
	check(is_equal_approx(get_tree().root.scaling_3d_scale, 0.7), "M-31: la escala de renderizado se aplica de verdad", str(get_tree().root.scaling_3d_scale))
	var sh: CheckButton = _find_key(ss, "shadows")
	sh.button_pressed = true
	await _frames(2)
	check(settings.get_value("shadows") == true and int(settings.get_value("quality")) == -1, "M-32: cambiar una opción suelta pasa a calidad Personalizada")
	await _frames(1)
	check(q.selected == 3, "M-33: el desplegable muestra Personalizada")
	var fps: OptionButton = _find_key(ss, "fps_limit")
	fps.select(0)
	fps.item_selected.emit(0)
	check(Engine.max_fps == 30, "M-34: el límite de FPS se aplica (30)")
	ss.show_tab(1)
	var sens: HSlider = _find_key(ss, "look_sensitivity")
	sens.value = 1.7
	check(is_equal_approx(float(settings.get_value("look_sensitivity")), 1.7), "M-35: la sensibilidad de cámara se guarda al moverla")
	var aim: HSlider = _find_key(ss, "aim_sensitivity")
	aim.value = 0.6
	var size: HSlider = _find_key(ss, "controls_scale")
	size.value = 1.3
	check(is_equal_approx(float(settings.get_value("controls_scale")), 1.3), "M-36: el tamaño de los botones se guarda")
	ss.show_tab(2)
	var music: HSlider = _find_key(ss, "music_volume")
	music.value = 0.25
	var bus := AudioServer.get_bus_index("Music")
	var vol := db_to_linear(AudioServer.get_bus_volume_db(bus))
	check(bus >= 0 and absf(vol - 0.25) < 0.02, "M-37: el volumen de música cambia el bus de música", "%.2f" % vol)
	var master: HSlider = _find_key(ss, "master_volume")
	master.value = 0.0
	check(AudioServer.is_bus_mute(0) or AudioServer.get_bus_volume_db(0) < -60.0, "M-38: volumen general a 0 silencia el juego")
	master.value = 0.9
	ss.show_tab(3)
	(_find_key(ss, "show_speed") as CheckButton).button_pressed = false
	(_find_key(ss, "show_wave_info") as CheckButton).button_pressed = false
	check(settings.get_value("show_speed") == false and settings.get_value("show_wave_info") == false, "M-39: los indicadores se pueden ocultar")
	(_find_key(ss, "vibration") as CheckButton).button_pressed = false
	check(settings.get_value("vibration") == false, "M-40: la vibración se puede desactivar")
	# Restablecer: vuelve la configuración pero se conserva el equipamiento.
	var eq_before: Array = (settings.get_value("equipped_weapons") as Array).duplicate()
	_btn_text(ss, "Restablecer").pressed.emit()
	check(ConfirmDialog.close_in(ss) and is_equal_approx(sens.value, float(settings.get_value("look_sensitivity"))), "M-40b: Restablecer pide confirmación y cancelar no cambia nada")
	_btn_text(ss, "Restablecer").pressed.emit()
	_btn(ss, "confirm_yes").pressed.emit()
	await _frames(2)
	check(is_equal_approx(float(settings.get_value("look_sensitivity")), float(settings.DEFAULTS["look_sensitivity"])) and settings.get_value("equipped_weapons") == eq_before,
		"M-41: Restablecer vuelve a los valores por defecto sin perder el equipamiento")
	check(is_equal_approx(sens.value, float(settings.DEFAULTS["look_sensitivity"])), "M-42: los controles de la pantalla se actualizan al restablecer")
	# Dejamos valores conocidos para la prueba de guardado.
	settings.set_value("look_sensitivity", 1.7)
	settings.set_value("aim_sensitivity", 0.6)
	settings.set_value("show_speed", false)
	_btn_text(ss, "VOLVER").pressed.emit()
	await _frames(2)
	check(_visible("home"), "M-43: VOLVER cierra la configuración")


# ------------------------------------------------------------------ salir y atrás

func test_quit_and_back() -> void:
	menu.show_screen("character")
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	check(_visible("home"), "M-44: el botón Atrás de Android vuelve a la portada")
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	check(_visible("quit"), "M-45: Atrás en la portada pregunta si quieres salir")
	_btn_text(menu.screens["quit"], "CANCELAR").pressed.emit()
	await _frames(2)
	check(_visible("home"), "M-46: CANCELAR no sale del juego")
	_btn(menu.screens["home"], "SALIR").pressed.emit()
	await _frames(2)
	_btn(menu.screens["quit"], "confirm_quit").pressed.emit()
	check(quit_called, "M-47: SALIR y confirmar cierra el juego")


# ------------------------------------------------------------------ partida

func test_start_game() -> void:
	last_scene = ""
	menu.show_screen("levels")
	_btn(menu.screens["levels"], "level_test").pressed.emit()
	await _frames(40)
	check(last_scene == "res://main.tscn" and MainScript.level_kind == "test", "M-48: elegir un nivel inicia la partida en ese nivel", last_scene)
	check(settings.get_value("last_level") == "test", "M-49: se recuerda el último nivel jugado")
	MainScript.auto_start_combat = false
	await _open_game("test")
	var ids: Array = main.player.weapons.weapons.map(func(w): return w.id)
	check(ids == ["matadora", "voltaico", "misiles"], "M-50: la partida usa el equipamiento elegido en el menú", str(ids))
	check(main.player.weapons.weapon().id == "matadora", "M-51: se empieza con la primera favorita")
	check(main.player.weapons.weapons.size() == 3, "M-52: la rueda de armas muestra solo las equipadas")
	check(not main.hud.speed_label.visible, "M-53: el indicador de velocidad oculto en el menú sigue oculto en partida")


func test_pause() -> void:
	var hud: Hud = main.hud
	var arena: Arena = main.arena
	arena.spawn("condenado", main.player.global_position + Vector3(0, 0, -12))
	main.projectiles.spawn(main.player.global_position + Vector3(3, 1.5, -10), Vector3(0, 0, 6), 5.0)
	await _frames(10)
	await tap(hud.menu_button)
	check(get_tree().paused and hud.pause_panel.visible, "M-54: el botón de pausa (con el dedo) abre la pausa y congela la partida")
	var names := ["CONTINUAR", "CONFIGURACIÓN", "REINICIAR_NIVEL", "VOLVER_AL_MENÚ_PRINCIPAL"]
	var found := 0
	for n in names:
		if _btn(hud.pause_panel, n):
			found += 1
	check(found == 4, "M-55: la pausa tiene CONTINUAR, CONFIGURACIÓN, REINICIAR NIVEL y VOLVER AL MENÚ", "encontrados %d" % found)
	var e: Enemy = arena.alive_enemies[0] if arena.alive_enemies.size() > 0 else null
	var ep: Vector3 = e.global_position if e else Vector3.ZERO
	var pp: Vector3 = main.projectiles._pos[0]
	await _frames(40)
	check(e != null and e.global_position.distance_to(ep) < 0.001, "M-56: con la pausa los enemigos se detienen")
	check(main.projectiles._pos[0].distance_to(pp) < 0.001, "M-57: con la pausa los proyectiles se detienen")
	check(not hud.router.enabled, "M-58: con la pausa los controles táctiles no responden")
	_btn(hud.pause_panel, "CONFIGURACIÓN").pressed.emit()
	await _frames(2)
	check(hud.settings_panel.visible and not hud.pause_panel.visible, "M-59: CONFIGURACIÓN desde la pausa abre los ajustes")
	_btn_text(hud.settings_panel, "VOLVER").pressed.emit()
	await _frames(2)
	check(hud.pause_panel.visible and get_tree().paused, "M-60: al cerrar los ajustes se vuelve a la pausa")
	_btn(hud.pause_panel, "CONTINUAR").pressed.emit()
	await _frames(20)
	check(not get_tree().paused and hud.router.enabled and not hud.pause_panel.visible, "M-61: CONTINUAR reanuda la partida")
	check(main.projectiles._pos[0].distance_to(pp) > 0.01 or main.projectiles.active_count() == 0, "M-62: al continuar todo vuelve a moverse")
	# Reiniciar nivel.
	main.player.global_position += Vector3(4, 0, 4)
	hud.open_pause()
	_btn(hud.pause_panel, "REINICIAR_NIVEL").pressed.emit()
	await _frames(3)
	check(not get_tree().paused and arena.alive_enemies.is_empty() and main.projectiles.active_count() == 0, "M-63: REINICIAR NIVEL quita enemigos y proyectiles y reanuda")
	check(main.player.global_position.distance_to(main.player.spawn_point) < 1.5, "M-64: REINICIAR NIVEL devuelve al jugador al inicio")
	# Atrás de Android abre y cierra la pausa.
	hud._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hud.pause_panel.visible and get_tree().paused, "M-65: el botón Atrás de Android pausa la partida")
	hud._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not get_tree().paused, "M-66: Atrás otra vez reanuda")
	# Volver al menú.
	last_scene = ""
	hud.open_pause()
	_btn(hud.pause_panel, "VOLVER_AL_MENÚ_PRINCIPAL").pressed.emit()
	await _frames(40)
	check(last_scene == "res://menu.tscn" and not get_tree().paused, "M-67: VOLVER AL MENÚ PRINCIPAL vuelve al menú sin dejar la partida en pausa", last_scene)
	# Récord de oleada guardado.
	settings.set_value("best_wave_test", 0)
	arena.start(1)
	await _frames(3)
	check(int(settings.get_value("best_wave_test")) >= 1, "M-68: la mejor oleada se guarda como progreso del nivel")
	arena.stop()


func test_edit_layout_from_menu() -> void:
	await _open_menu()
	menu.show_screen("settings")
	menu.settings_screen.show_tab(1)
	last_scene = ""
	_btn_text(menu.settings_screen, "Editar distribución táctil").pressed.emit()
	await _frames(40)
	check(last_scene == "res://main.tscn" and MainScript.edit_layout_on_start, "M-69: Editar distribución táctil abre los controles en modo edición")
	await _open_game(str(settings.get_value("last_level")))
	await _frames(3)
	check(main.hud.edit_panel.visible and main.hud.router.editing, "M-70: el editor de controles se abre directamente")
	check(not main.arena.active, "M-71: mientras editas no aparecen enemigos")
	last_scene = ""
	main.hud.close_editor()
	await _frames(40)
	check(last_scene == "res://menu.tscn" and MainMenu.open_screen == "settings", "M-72: al terminar de editar se vuelve a Configuración del menú")
	await _open_menu()
	check(_visible("settings"), "M-73: el menú se abre en Configuración al volver del editor")


func test_persistence() -> void:
	settings.save_settings()
	# Se borran los valores en memoria y se vuelven a leer del archivo, como al reabrir el juego.
	settings.values["look_sensitivity"] = 0.3
	settings.values["equipped_weapons"] = ["voltaico"]
	settings.values["favorite_weapons"] = []
	settings.values["show_speed"] = true
	settings.load_settings()
	check(is_equal_approx(float(settings.get_value("look_sensitivity")), 1.7), "M-74: la configuración se conserva al cerrar y abrir", str(settings.get_value("look_sensitivity")))
	check(settings.get_value("equipped_weapons") == ["voltaico", "misiles", "matadora"] and settings.get_value("favorite_weapons") == ["matadora"],
		"M-75: el equipamiento y las favoritas se conservan", "%s %s" % [settings.get_value("equipped_weapons"), settings.get_value("favorite_weapons")])
	check(settings.get_value("show_speed") == false, "M-76: los indicadores elegidos se conservan")
	check(int(settings.get_value("best_wave_test")) >= 1, "M-77: el progreso de niveles se conserva")
