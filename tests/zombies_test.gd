extends Node
## Pruebas de la estructura del modo Zombis: acceso y navegación de su menú, reglas, datos de la partida,
## guardado propio y que la campaña no se entera de nada.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombies_test.tscn

const MainScript := preload("res://scripts/main.gd")
const OPTIONS := ["JUGAR", "CREAR_SALA", "UNIRSE_A_UNA_SALA", "MAPAS", "ESTADÍSTICAS", "VOLVER"]

var failures := 0
var passed := 0
var menu: MainMenu
var zombies: ZombieMenu
var last_scene := ""


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		print("OK    " + name)
	else:
		failures += 1
		print("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(p: String) -> void: last_scene = p
	MainMenu.quit_handler = func() -> void: pass
	CrashReport.previous_unclean = false
	_erase_save()
	test_rules()
	test_match()
	test_save()
	await test_navigation()
	await test_stats_page()
	await test_maps_page()
	await test_play()
	await test_layout()
	await test_campaign_untouched()
	_erase_save()
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _erase_save() -> void:
	for end in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(ZombieSave.PATH + end):
			DirAccess.remove_absolute(ZombieSave.PATH + end)
	ZombieSave.reload()


func _open_menu(size := Vector2i(1280, 720)) -> void:
	if menu:
		menu.queue_free()
		await _frames()
	get_tree().root.size = size
	menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	zombies = menu.zombie_menu
	await _frames(5)


func _button(name: String, from: Node) -> Button:
	for b: Button in from.find_children("*", "Button", true, false):
		if b.name == name and b.is_visible_in_tree():
			return b
	return null


## Pulsación real con el dedo sobre el centro de un botón.
func _tap(c: Control) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = c.get_global_rect().get_center()
		e.pressed = down
		Input.parse_input_event(e)
		await _frames()


func _texts(from: Node) -> String:
	var out := PackedStringArray()
	for l: Label in from.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			out.append(l.text)
	return "\n".join(out)


func _finished(result: String, wave: int, time: float) -> ZombieMatch:
	var m := ZombieMatch.create("casa", 1, 3)
	m.set_wave(wave)
	m.time = time
	m.finish(result)
	return m


func test_rules() -> void:
	check(WaveConfig.count() == 10 and WaveConfig.rest(1) > 0.0, "Reglas: diez oleadas con descansos")
	check(ZombieRules.ZOMBIES_ATTACK_PLAYERS and ZombieRules.ZOMBIES_ATTACK_CIVILIANS and not ZombieRules.CIVILIANS_CAN_FIGHT
		and ZombieRules.CIVILIANS_HIDE and ZombieRules.CIVILIAN_DEATHS_TO_FAIL == 1, "Reglas: zombis y civiles")
	check(not ZombieRules.PLAYER_HEALTH_REGEN and ZombieRules.MAP_AMMO and ZombieRules.MAP_MEDKITS and ZombieRules.ARMY_DROPS
		and ZombieRules.CRATE_NOISE_ATTRACTS and ZombieRules.RESCUE_AFTER_WAVES, "Reglas: vida, recursos, suministros y rescate")
	var rising := true
	for w in range(2, WaveConfig.count() + 1):
		rising = rising and WaveConfig.pressure(w) > WaveConfig.pressure(w - 1)
	check(rising, "Reglas: la dificultad sube en cada oleada")


func test_match() -> void:
	var m := ZombieMatch.create("casa", 2, 3)
	check(m.map == "casa" and m.players.size() == 2 and m.civilians.size() == 3 and m.wave == 0 and m.state == "preparing" and m.result == "",
		"Partida: guarda mapa, jugadores, civiles, oleada, estado, tiempo y resultado")
	check(ZombieMatch.create("casa", 99, 0).players.size() == ZombieRules.MAX_PLAYERS, "Partida: no pasa del máximo de jugadores")
	m.players["player1"]["health"] = 20.0
	check(m.players["player2"]["health"] == 100.0, "Partida: cada jugador tiene su propio estado")
	var heard := []
	m.state_changed.connect(func(s: String) -> void: heard.append(s))
	m.wave_changed.connect(func(n: int) -> void: heard.append(n))
	m.finished.connect(func(r: String) -> void: heard.append(r))
	m.set_state("wave")
	m.set_state("inventado")
	m.set_wave(4)
	m.time = 95.5
	m.civilians["civilian2"]["hidden"] = true
	var copy := ZombieMatch.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	check(copy.to_dict() == m.to_dict(), "Partida: se convierte a datos y se recupera igual")
	m.finish("inventado")
	m.finish("civilian_died")
	m.finish("rescued")
	m.set_wave(9)
	check(heard == ["wave", 4, "finished", "civilian_died"] and m.wave == 4 and not m.won(), "Partida: avisa de cada cambio y solo termina una vez", str(heard))
	var bad := ZombieMatch.from_dict({"map": 7, "players": [1], "civilians": {"a": {"health": "x", "alive": 3}, "b": 2}, "wave": -3, "time": NAN, "state": "x", "result": 5})
	check(bad.map == "" and bad.players.is_empty() and bad.civilians.size() == 1 and bad.civilians["a"]["alive"] and bad.wave == 0
		and bad.time == 0.0 and bad.state == "preparing" and bad.result == "", "Partida: unos datos dañados no la rompen", str(bad.to_dict()))


func test_save() -> void:
	check(ZombieSave.stats() == ZombieSave.STATS and ZombieSave.last_match() == null, "Guardado: sin partidas, todo a cero")
	ZombieSave.record(ZombieMatch.create("casa", 1, 1))
	check(ZombieSave.stats()["games"] == 0, "Guardado: una partida sin terminar no cuenta")
	ZombieSave.record(_finished("civilian_died", 6, 300.0))
	ZombieSave.record(_finished("rescued", 10, 700.0))
	ZombieSave.record(_finished("abandoned", 2, 50.0))
	ZombieSave.reload()
	var want := {"games": 3, "wins": 1, "best_wave": 10, "best_time": 700.0, "total_time": 1050.0}
	check(ZombieSave.stats() == want and ZombieSave.last_match().result == "abandoned", "Guardado: las estadísticas vuelven del archivo", str(ZombieSave.stats()))
	var f := FileAccess.open(ZombieSave.PATH, FileAccess.WRITE)
	f.store_string("[stats]\ngames=")
	f.close()
	ZombieSave.reload()
	check(ZombieSave.stats()["games"] == 2, "Guardado: con el archivo dañado se usa la copia anterior", str(ZombieSave.stats()))
	_erase_save()


func test_navigation() -> void:
	await _open_menu()
	var enter := _button("MODO_ZOMBIS", menu.screens["home"])
	check(enter != null and not enter.disabled and _button("CONTINUAR", menu.screens["home"]) != null, "Portada: aparece MODO ZOMBIS y siguen los demás botones")
	await _tap(enter)
	check(menu.current == "zombies" and zombies.is_visible_in_tree() and zombies.page == "home", "Entrar: se abre con el dedo su propio menú")
	check(OPTIONS.all(func(n: String) -> bool: return _button(n, zombies) != null), "Menú: tiene las seis opciones")
	check(not menu.mana_counter.visible, "Menú: no enseña el Maná de la campaña")
	last_scene = ""
	check(_button("VOLVER_A_LA_PARTIDA", zombies) == null, "Menú: VOLVER A LA PARTIDA solo sale si hay una a medias")
	for def: Array in [["CREAR_SALA", "create", "MISMA WIFI"], ["UNIRSE_A_UNA_SALA", "join", "ENTRAR"]]:
		await _tap(_button(def[0], zombies))
		check(zombies.page == def[1] and _button({"create": "same_wifi", "join": "enter"}[def[1]], zombies) != null and last_scene == "", "Menú: %s abre su pantalla" % def[0])
		if def[1] == "create":
			check(RelayConfig.available() == (zombies.find_child("internet", true, false) != null), "Crear sala: POR INTERNET solo sale si hay servidor de salas")
		else:
			await _tap(_button("enter", zombies))
			check("Escribe el código" in _texts(zombies), "Unirse: sin código no intenta nada y lo dice")
			zombies._code_edit.text = "AAAAAAA"
			await _tap(_button("enter", zombies))
			check("no es válido" in _texts(zombies) and last_scene == "", "Unirse: un código mal escrito se avisa", _texts(zombies))
			zombies._name_edit["join"].text_changed.emit("  Sergio  ")
			ZombieSave.reload()
			check(ZombieSave.player_name() == "Sergio", "Salas: el nombre se guarda en el guardado de Zombis")
		await _tap(_button("back", zombies))
	for def: Array in [["MAPAS", "maps", "GRANJA"], ["ESTADÍSTICAS", "stats", "Partidas jugadas"]]:
		await _tap(_button(def[0], zombies))
		check(zombies.page == def[1] and def[2] in _texts(zombies), "Menú: %s abre su pantalla" % def[0])
		await _tap(_button("back", zombies))
		check(zombies.page == "home" and menu.current == "zombies", "Menú: VOLVER de %s regresa al menú Zombis" % def[0])
	await _tap(_button("VOLVER", zombies))
	check(menu.current == "home" and not zombies.is_visible_in_tree() and menu.mana_counter.visible, "Salir: VOLVER regresa al menú principal")
	await _tap(_button("MODO_ZOMBIS", menu.screens["home"]))
	zombies.show_page("maps")
	menu._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var step := menu.current == "zombies" and zombies.page == "home"
	menu._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(step and menu.current == "home", "Salir: el botón Atrás de Android retrocede de uno en uno")
	zombies.show_page("stats")
	menu.show_screen("zombies")
	check(zombies.page == "home", "Entrar: siempre empieza por la portada del modo")
	menu.show_screen("home")


func test_stats_page() -> void:
	ZombieSave.record(_finished("rescued", 7, 125.0))
	menu.show_screen("zombies")
	zombies.show_page("stats")
	await _frames()
	var t := _texts(zombies)
	check("7 de 10" in t and "2:05" in t and "Rescatados" in t, "Estadísticas: enseña lo guardado", t)
	_erase_save()


func test_maps_page() -> void:
	await _open_menu()
	menu.show_screen("zombies")
	zombies.show_page("maps")
	await _frames()
	var pics := zombies.find_children("*", "TextureRect", true, false).filter(func(t: TextureRect) -> bool: return t.is_visible_in_tree() and t.texture != null)
	check(pics.size() == ZombieMaps.MAPS.size() and _button("choose", zombies).disabled and ZombieMaps.selected() == "granja", "Mapas: GRANJA sale con su imagen y elegida")
	var before := FileAccess.get_md5(Settings.SAVE_PATH)
	last_scene = ""
	await _tap(_button("explore", zombies))
	await _frames(40)
	check(last_scene == MainMenu.ZOMBIE_EXPLORE_SCENE and ZombieMaps.current == "granja", "Mapas: EXPLORAR abre la visita a la granja", last_scene)
	check(not MainMenu.ZombieExplore.with_zombies and not MainMenu.ZombieExplore.playing, "Mapas: EXPLORAR sigue siendo un paseo sin zombis")
	ZombieSave.reload()
	check(ZombieSave.selected_map() == "granja" and ZombieSave.stats()["games"] == 0, "Mapas: el elegido se guarda y la visita no cuenta como partida")
	check(FileAccess.get_md5(Settings.SAVE_PATH) == before, "Mapas: la visita no cambia el guardado de la campaña")
	_erase_save()
	ZombieSave.select_map("no_existe")
	check(ZombieMaps.selected() == "granja", "Mapas: un mapa guardado que ya no existe no rompe nada")
	_erase_save()


func test_play() -> void:
	await _open_menu()
	menu.show_screen("zombies")
	await _frames()
	last_scene = ""
	await _tap(_button("JUGAR", zombies))
	await _frames(40)
	check(last_scene == MainMenu.ZOMBIE_LOBBY_SCENE and ZombieMaps.current == "granja", "Menú: JUGAR lleva al helipuerto", last_scene)
	MainMenu.ZombieExplore.playing = false


func test_layout() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(2400, 1080), Vector2i(1024, 768)]:
		await _open_menu(size)
		var screen := menu.get_viewport().get_visible_rect()
		var bad := []
		for page: String in ["portada", "home", "maps", "stats"]:
			if page != "portada":
				menu.show_screen("zombies")
				zombies.show_page(page)
			await _frames(4)
			var root: Control = menu.screens[menu.current]
			var buttons := root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
			for c: Control in buttons + root.find_children("*", "PanelContainer", true, false).filter(func(p: Control) -> bool: return p.is_visible_in_tree()):
				if not screen.grow(1.0).encloses(c.get_global_rect()):
					bad.append("%s/%s fuera" % [page, c.name])
			for b: Button in buttons:
				if b.get_global_rect().size.y < menu.u * 0.08:
					bad.append("%s/%s pequeño" % [page, b.name])
				var room := b.size.x - 36.0
				if b.text != "" and b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x > room + 1.0:
					bad.append("%s/%s no cabe el texto" % [page, b.name])
				for l: Label in b.find_children("*", "Label", true, false):
					if not b.get_global_rect().grow(1.0).encloses(l.get_global_rect()):
						bad.append("%s/%s texto fuera" % [page, b.name])
		check(bad.is_empty(), "Pantalla %dx%d: todo cabe y se puede pulsar" % [size.x, size.y], ", ".join(bad))


func test_campaign_untouched() -> void:
	await _open_menu()
	Progression.add_mana(500)
	Progression.buy_upgrade("health")
	Settings.values["campaign_progress"] = {Campaign.LEVEL_ORDER[0]: {"done": true, "best_time": 80.0}}
	Settings.save_settings()
	var file := FileAccess.get_md5(Settings.SAVE_PATH)
	menu.show_screen("zombies")
	zombies.show_page("stats")
	ZombieSave.record(_finished("rescued", 10, 700.0))
	menu.show_screen("home")
	await _frames(5)
	Settings.save_settings()
	check(FileAccess.get_md5(Settings.SAVE_PATH) == file, "Campaña: entrar en Zombis y guardar una partida no cambia su guardado")
	Progression.new_game()
	Settings.reset_config()
	ZombieSave.reload()
	check(ZombieSave.stats()["wins"] == 1, "Zombis: una partida nueva de la campaña no borra sus estadísticas")
	Settings.values["campaign_progress"] = {Campaign.LEVEL_ORDER[0]: {"done": true}}
	last_scene = ""
	await _tap(_button("CONTINUAR", menu.screens["home"]))
	await _frames(40)
	check(last_scene == MainMenu.GAME_SCENE and MainScript.level_kind == Campaign.LEVEL_ORDER[1], "Campaña: CONTINUAR entra en el nivel que toca", last_scene)
	menu.queue_free()
	menu = null
	MainScript.keyboard_debug = false
	var game: Node = load(MainMenu.GAME_SCENE).instantiate()
	get_tree().root.add_child(game)
	await _frames(30)
	check(game.campaign != null and game.player.is_inside_tree() and game.player.weapons.weapons.size() > 0, "Campaña: el nivel carga con el jugador y sus armas")
	game.queue_free()
	await _frames()
