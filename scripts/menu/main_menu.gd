class_name MainMenu
extends Node3D
## Menú principal, sobre el fondo 3D: CONTINUAR, NUEVA PARTIDA, TIENDA, ARMAMENTO, MEJORAS, MODO ZOMBIS (con su propio menú, ZombieMenu), COLECCIÓN y OPCIONES.
## Debajo, más pequeños, elegir nivel (también las zonas de pruebas), el personaje y salir.
## Todo lo que se elige aquí se guarda solo (Settings) y se usa al entrar en la partida.

const MainScript := preload("res://scripts/main.gd")
const ZombieExplore := preload("res://scripts/zombies/zombie_explore.gd")
const GAME_SCENE := "res://main.tscn"
const ZOMBIE_EXPLORE_SCENE := "res://zombie_explore.tscn"
const ZOMBIE_LOBBY_SCENE := "res://zombie_lobby.tscn"
const LEVELS := [
	{"id": "nivel1", "name": "1 · DESPERTAR", "text": "Complejo industrial infernal abandonado: calderas, turbinas, pasarelas y la gran compuerta."},
	{"id": "nivel2", "name": "2 · FUNDICIÓN", "text": "Fábrica infernal en marcha: hornos, ríos de metal fundido, prensas y el abismo de colada."},
	{"id": "nivel3", "name": "3 · LA FÁBRICA DE GUERRA", "text": "La fábrica subterránea de los demonios: cadenas de montaje, fundición con plataformas móviles, hornos y, al fondo, el Grandullón en su trono."},
	{"id": "nivel4", "name": "4 · JAPÓN 1 · EL CAMINO DE LOS MIL NINJAS", "text": "Templos japoneses de la montaña tomados por los ninjas: jardines, pagodas, puentes sobre el precipicio y la puerta de la fortaleza."},
	{"id": "japon2", "name": "5 · JAPÓN 2 · LA CAPITAL CAÍDA", "text": "La gran capital japonesa conquistada por el infierno: calles, pagodas en ruinas, el canal de fuego, puentes y rutas por los tejados. Escenario para explorar, todavía sin enemigos."},
	{"id": "nivel5", "name": "6 · JAPÓN 3 · EL TEMPLO DEL SAMURÁI", "text": "El templo fortificado del señor de la primera capa: patio de armas, pasillos, salón ceremonial, puentes sobre la lava y la sala del trono del Samurái infernal."},
	{"id": "nivel6", "name": "7 · MÉXICO 1 · LA JUNGLA MALDITA", "text": "El infierno ha llegado a la superficie: jungla de árboles gigantes, ruinas aztecas cubiertas de raíces, cuevas, el barranco y la gran pirámide."},
	{"id": "nivel7", "name": "8 · MÉXICO 2 · LA CIUDADELA DE OBSIDIANA", "text": "Fortaleza azteca de piedra volcánica: foso de lava, patio de torres, la gran escalinata, trampas de púas y los puentes sobre la sima."},
	{"id": "mexico3", "name": "9 · MÉXICO 3 · EL TEMPLO DE LA SERPIENTE", "text": "Complejo ceremonial azteca: la gran plaza, pirámides unidas por puentes, el pozo de la serpiente y las cámaras que bajan hasta el corazón del templo. Al fondo espera el Guardián Serpentino."},
	{"id": "foundry", "name": "ENTRENAMIENTO · CENIZA-4", "text": "Mapa de entrenamiento: muelle de aprendizaje y nave de colada con oleadas sin fin."},
	{"id": "bestias", "name": "ZONA DE PRUEBAS · BESTIAS", "text": "Enfréntate al Loupoli, al Depredador óseo, al Juggernaut y al Ninja infernal: primero por separado y luego juntos."},
	{"id": "samurai", "name": "ZONA DE PRUEBAS · SAMURÁI", "text": "La sala del trono de Japón 3: combate directo contra el Samurái infernal."},
	{"id": "ronin", "name": "ZONA DE PRUEBAS · RONIN CARMESÍ", "text": "El verdadero jefe final de Japón: remata al Samurái, que ya está en las últimas, y enfréntate a quien viene detrás. Vencerlo aquí no desbloquea la Katana en la campaña."},
	{"id": "guardian", "name": "ZONA DE PRUEBAS · GUARDIÁN SERPENTINO", "text": "La caverna del Templo de la Serpiente: combate directo contra el Guardián Serpentino. Aquí ya puedes usar los Brazales Serpiente si los equipas."},
	{"id": "grandullon", "name": "ZONA DE PRUEBAS · GRANDULLÓN", "text": "La nave de montaje de la fábrica de guerra: combate directo contra el Grandullón. Vencerlo aquí no desbloquea la Minigun en la campaña."},
	{"id": "test", "name": "SALA DE PRUEBAS", "text": "Sala sencilla para practicar. Los cinco enemigos aparecen primero de uno en uno y luego juntos."},
]
const POSE_NAMES := {"idle": "Reposo", "run": "Carrera", "jump": "Salto", "double_jump": "Doble salto", "fall": "Caída",
	"land": "Aterrizaje", "slide": "Deslizar", "wallrun": "Pared", "hurt": "Impacto"}

## Pantalla que se abre al volver al menú (p. ej. "settings" tras editar los controles).
static var open_screen := ""
## Las pruebas automáticas los sustituyen para no cambiar de escena ni cerrar el juego.
static var scene_changer := Callable()
static var quit_handler := Callable()


static func change_scene(tree: SceneTree, path: String) -> void:
	if scene_changer.is_valid():
		scene_changer.call(path)
		return
	if path in [GAME_SCENE, ZOMBIE_EXPLORE_SCENE, ZOMBIE_LOBBY_SCENE]:
		var level_name := ""
		for l: Dictionary in LEVELS:
			if l["id"] == MainScript.level_kind:
				level_name = l["name"]
		if path == ZOMBIE_EXPLORE_SCENE:
			level_name = ZombieMaps.MAPS[ZombieMaps.current]["name"]
		elif path == ZOMBIE_LOBBY_SCENE:
			level_name = "HELIPUERTO"
		LoadingScreen.open(tree, level_name)
		# Hay que dibujarla antes: construir el nivel bloquea el dibujo.
		await tree.process_frame
		await tree.process_frame
	else:
		LoadingScreen.close()
	tree.change_scene_to_file(path)

var bg: MenuBackground
var ui: Control
var u := 720.0
var screens := {}
var current := ""
var fader: ColorRect
var settings_screen: SettingsScreen
var upgrades_screen: UpgradesScreen
var abilities_screen: AbilitiesScreen
var collection_screen: CollectionScreen
var customize_screen: CustomizeScreen
var shop_screen: ShopScreen
var zombie_menu: ZombieMenu
var mana_counter: ManaCounter
var _busy := false
var _next_label: Label
const MANA_WIDTH := 0.31   # sitio del contador de Maná, en partes del alto
# Personaje
var _zoom_slider: HSlider
var _equip_list: VBoxContainer
var _skin_list: VBoxContainer
var _touches := {}
var _pinch_start := 0.0
var _zoom_start := 0.0
# Arsenal
var _weapons: Array[Weapon] = []
var _selected := 0
var _cat := "fuego"
var _list_box: VBoxContainer
var _detail: VBoxContainer
var _cat_buttons := {}
var _detail_scroll: ScrollContainer
var _arsenal_queued := false


func _ready() -> void:
	print("[menu] abriendo menú")
	get_tree().paused = false
	bg = MenuBackground.new()
	add_child(bg)
	var layer := CanvasLayer.new()
	add_child(layer)
	var vs := get_viewport().get_visible_rect().size
	u = minf(vs.x, vs.y)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UiTheme.make(u)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	ui.add_to_group(ConfirmDialog.GROUP)
	_weapons = WeaponRegistry.create_all()
	Progression.game_reset.connect(_queue_arsenal)
	Progression.mana_changed.connect(func(_t: int, _d: int) -> void: _queue_arsenal())
	_build_home()
	_build_levels()
	_build_character()
	_build_arsenal()
	_build_customize()
	_build_shop()
	_build_zombies()
	_build_upgrades()
	_build_abilities()
	_build_collection()
	_build_settings()
	_build_quit()
	_build_report()
	_build_mana()
	fader = ColorRect.new()
	fader.color = Color.BLACK
	fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fader)
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 0.0, 0.6)
	var first := open_screen if open_screen != "" else "home"
	open_screen = ""
	show_screen(first)
	print("[menu] menú listo")
	_log_alive()
	if first == "settings":
		settings_screen.show_tab(1)
	elif CrashReport.previous_unclean:
		CrashReport.previous_unclean = false
		show_report(true)


# ------------------------------------------------------------------ navegación

func show_screen(name: String) -> void:
	if current == "shop":
		shop_screen.close()
	if current == "customize":
		customize_screen.close()
		_selected = _weapons.find(customize_screen.rifle)
	for k in screens:
		(screens[k] as Control).visible = false
	current = name
	ConfirmDialog.close_in(ui)
	mana_counter.visible = not name in ["settings", "quit", "report", "customize", "zombies"]
	mana_counter.offset_top = u * ({"home": 0.02, "shop": 0.05}.get(name, 0.095) as float)   # en la portada, por encima del título
	print("[menu] pantalla: ", name)
	var s: Control = screens[name]
	UiTheme.fade_in(s)
	match name:
		"character":
			bg.set_mode("character")
			_refresh_equipment()
			_refresh_skins()
		"arsenal":
			bg.set_mode("arsenal")
			_refresh_arsenal()
		"customize":
			bg.set_mode("customize")
			customize_screen.open(_weapons[_selected] as Rifle)
		"shop":
			bg.set_mode("shop")
			shop_screen.open()
		"zombies":
			bg.set_mode("home")
			zombie_menu.open()
		"upgrades":
			bg.set_mode("character")
			upgrades_screen.refresh()
		"abilities":
			bg.set_mode("character")
			abilities_screen.refresh()
		"collection":
			bg.set_mode("character")
			collection_screen.refresh()
		"settings":
			bg.set_mode("home")
			settings_screen.open()
		_:
			bg.set_mode("home")
	match name:
		"levels": _refresh_levels()
		"home": _refresh_home()


func go_back() -> void:
	if ConfirmDialog.close_in(ui) or current == "settings" and ConfirmDialog.close_in(settings_screen):
		return
	if current == "upgrades" and upgrades_screen.close_dialog():
		return
	if current == "zombies" and zombie_menu.back():
		return
	match current:
		"home":
			show_screen("quit")
		"customize":
			show_screen("arsenal")
		"character", "arsenal", "shop", "zombies", "upgrades", "abilities", "collection", "levels", "settings", "quit", "report":
			show_screen("home")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		go_back()
	if current == "character" or current == "collection" and collection_screen.tab == "visuals":
		_character_input(event)


## Marcas en el registro para saber cuánto aguanta abierto el menú.
func _log_alive() -> void:
	for t in [3, 3, 4, 5, 15]:
		await get_tree().create_timer(t).timeout
		if not is_inside_tree():
			return
		print("[menu] sigue abierto, %d s más, FPS %d" % [t, Engine.get_frames_per_second()])


## Empieza la partida en el nivel elegido (con fundido a negro).
func start_game(level_id: String) -> void:
	if _busy:
		return
	_busy = true
	print("[menu] nivel elegido: ", level_id)
	Settings.set_value("last_level", level_id)
	Settings.save_settings()
	MainScript.level_kind = level_id
	MainScript.auto_start_combat = true
	MainScript.edit_layout_on_start = false
	_fade_to(GAME_SCENE)


## Visita a un mapa del modo Zombis: no toca el nivel ni el progreso de la campaña.
func explore_zombie_map(map_id: String, zombies := false, play := false) -> void:
	if _busy:
		return
	_busy = true
	ZombieMaps.current = map_id
	ZombieExplore.with_zombies = zombies
	ZombieExplore.playing = play
	MainScript.level_kind = "zombis"
	_fade_to(ZOMBIE_EXPLORE_SCENE)


## Una partida, sola o en una sala, empieza en el helipuerto.
func go_to_heliport(map_id: String) -> void:
	if _busy:
		return
	if NetSession.online() and NetSession.instance.phase == "match":
		CoopMatch.rejoining = true      # vuelve a una partida que ya había empezado
		explore_zombie_map(map_id, false, true)
		return
	_busy = true
	ZombieMaps.current = map_id
	MainScript.level_kind = "zombis"
	_fade_to(ZOMBIE_LOBBY_SCENE)


func _fade_to(scene: String) -> void:
	print("[menu] cambiando a ", scene)
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 1.0, 0.35)
	tw.tween_callback(_leave.bind(scene))


## Con la pantalla ya en negro se quita el fondo 3D (luces, partículas, niebla) y se
## espera un par de fotogramas antes de cargar la partida, para no tener las dos
## escenas en la tarjeta gráfica a la vez.
func _leave(scene: String) -> void:
	bg.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("[menu] fondo liberado, cargando partida")
	MainMenu.change_scene(get_tree(), scene)


func _screen(name: String) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	ui.add_child(c)
	screens[name] = c
	return c


func _panel(parent: Control, left: float, top: float, right: float, bottom: float, scroll := false) -> VBoxContainer:
	var p := PanelContainer.new()
	p.anchor_left = left
	p.anchor_top = top
	p.anchor_right = right
	p.anchor_bottom = bottom
	parent.add_child(p)
	var v := VBoxContainer.new()
	if scroll:
		# En pantallas bajas el contenido se desplaza en vez de salirse.
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		p.add_child(sc)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(v)
	else:
		p.add_child(v)
	return v


func _header(v: VBoxContainer, text: String) -> void:
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(UiTheme.button("‹ VOLVER", go_back, Vector2(u * 0.26, u * 0.1)))
	var t := UiTheme.title(text, int(u * 0.05), UiTheme.ORANGE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(t)
	# El título deja libre lo que el panel ocupe por debajo del contador de Maná (depende de la pantalla).
	var room := Control.new()
	h.add_child(room)
	var p := v.get_parent() as Control
	while not p is PanelContainer:
		p = p.get_parent() as Control
	var fit := func() -> void:
		var over := p.get_global_rect().end.x - (get_viewport().get_visible_rect().size.x * 0.97 - u * MANA_WIDTH)
		room.visible = over > 0.0
		room.custom_minimum_size.x = maxf(over, 0.0)
	p.resized.connect(fit)
	fit.call()


func _dim(text: String, size := 0.034) -> Label:
	var l := Label.new()
	l.text = text
	l.modulate = UiTheme.DIM
	l.add_theme_font_size_override("font_size", int(u * size))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ------------------------------------------------------------------ portada

func _build_home() -> void:
	var s := _screen("home")
	# Oscurece la izquierda para que el texto se lea sobre el fondo.
	var shade := TextureRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.75))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0.6, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	s.add_child(shade)

	var logo := VBoxContainer.new()
	logo.anchor_left = 0.0
	logo.anchor_right = 1.0
	logo.offset_top = u * 0.05
	logo.add_theme_constant_override("separation", 0)
	s.add_child(logo)
	var t := UiTheme.title("SERGIGAME", int(u * 0.13), UiTheme.ORANGE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", int(u * 0.012))
	t.add_theme_color_override("font_outline_color", UiTheme.RED_DARK)
	logo.add_child(t)
	var sub := UiTheme.title("INFIERNO DE ACERO", int(u * 0.035), UiTheme.AMBER)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_constant_override("outline_size", int(u * 0.01))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	logo.add_child(sub)
	# Pulso lento del logo, como brasas.
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "modulate", Color(1.15, 1.0, 0.95), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "modulate", Color(0.85, 0.8, 0.8), 1.6).set_trans(Tween.TRANS_SINE)

	# Ocho botones grandes en tres filas: caben en un móvil apaisado sin encogerlos.
	var col := VBoxContainer.new()
	col.anchor_left = 0.05
	col.anchor_right = 0.05
	col.anchor_top = 0.31
	col.anchor_bottom = 0.94
	var width := minf(u * 1.26, get_viewport().get_visible_rect().size.x * 0.9)   # en una tableta 4:3 se estrechan
	col.offset_right = width
	col.add_theme_constant_override("separation", int(u * 0.025))
	s.add_child(col)
	for defs: Array in [[["CONTINUAR", continue_game], ["NUEVA PARTIDA", ask_new_game]],
			[["TIENDA", show_screen.bind("shop")], ["ARMAMENTO", show_screen.bind("arsenal")], ["MEJORAS", show_screen.bind("upgrades")]],
			[["MODO ZOMBIS", show_screen.bind("zombies")], ["COLECCIÓN", show_screen.bind("collection")], ["OPCIONES", show_screen.bind("settings")]]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", int(u * 0.03))
		col.add_child(line)
		for def: Array in defs:
			var b := UiTheme.button(def[0], def[1], Vector2(0, u * 0.13))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.name = (def[0] as String).replace(" ", "_")
			b.add_theme_font_size_override("font_size", int(u * 0.046))
			line.add_child(b)
	_next_label = _dim("", 0.032)
	_next_label.modulate = UiTheme.AMBER
	col.add_child(_next_label)
	var row := HBoxContainer.new()
	col.add_child(row)
	for def: Array in [["ELEGIR NIVEL", "levels"], ["PERSONAJE", "character"], ["SALIR", "quit"]]:
		var b := UiTheme.button(def[0], show_screen.bind(def[1]), Vector2(0, u * 0.095))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = (def[0] as String).replace(" ", "_")
		b.add_theme_font_size_override("font_size", int(u * 0.034))
		row.add_child(b)

	var ver := _dim("v" + str(ProjectSettings.get_setting("application/config/version")) + "  ·  demo", 0.028)
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -u * 0.45
	ver.offset_right = -u * 0.03
	ver.offset_top = -u * 0.05
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.add_child(ver)


## Contador de Maná de todas las pantallas, arriba a la derecha.
func _build_mana() -> void:
	mana_counter = ManaCounter.new()
	mana_counter.name = "mana_counter"
	mana_counter.set_unit(u)
	mana_counter.anchor_left = 0.97
	mana_counter.anchor_right = 0.97
	mana_counter.offset_left = -u * MANA_WIDTH
	mana_counter.offset_top = u * 0.095
	ui.add_child(mana_counter)


static func level_name(id: String) -> String:
	for lv: Dictionary in LEVELS:
		if lv["id"] == id:
			return lv["name"]
	return id


## Nivel por el que va la campaña: el primero sin completar. Con todos hechos, el último jugado.
static func next_level() -> String:
	for id: String in Campaign.LEVEL_ORDER:
		if not Progression.level_done(id):
			return id
	var last := str(Settings.get_value("last_level"))
	return last if last in Campaign.LEVEL_ORDER else Campaign.LEVEL_ORDER[-1]


func _refresh_home() -> void:
	_next_label.text = "Continuar en:  " + level_name(next_level())


func continue_game() -> void:
	start_game(next_level())


## Partida nueva: si hay algo que perder, se explica y se confirma antes.
func ask_new_game() -> void:
	if not Progression.has_progress():
		start_new_game()
		return
	var c := Progression.collection()
	ConfirmDialog.open(ui, u, "¿BORRAR LA PARTIDA Y EMPEZAR OTRA?", [
		["Niveles completados que pierdes", str(Campaign.LEVEL_ORDER.filter(Progression.level_done).size()), UiTheme.ORANGE],
		["Maná que pierdes", str(Progression.mana()), UiTheme.ORANGE],
		["Maná gastado en mejoras que pierdes", str(Progression.spent_on_upgrades()), UiTheme.ORANGE],
		["Secretos y jefes que pierdes", str(c["secrets"].values().count(true) + c["bosses"].values().count(true)), UiTheme.ORANGE]],
		"No se puede deshacer. Se conservan las opciones, los controles, las armas equipadas y las compras de la tienda.", "BORRAR Y EMPEZAR", start_new_game)


func start_new_game() -> void:
	if _busy:
		return
	Progression.new_game()
	start_game(Campaign.LEVEL_ORDER[0])


# ------------------------------------------------------------------ niveles

func _build_levels() -> void:
	var s := _screen("levels")
	var v0 := _panel(s, 0.05, 0.08, 0.6, 0.92)
	_header(v0, "ELIGE NIVEL")
	# Lista desplazable: con 5 niveles no caben todos en un móvil apaisado.
	var sc := ScrollContainer.new()
	sc.name = "level_scroll"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v0.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", int(u * 0.02))
	sc.add_child(v)
	for lv in LEVELS:
		var b := UiTheme.button("", start_game.bind(lv["id"]), Vector2(0, u * 0.2))
		b.name = "level_" + lv["id"]
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = u * 0.05
		box.offset_top = u * 0.02
		box.offset_right = -u * 0.03
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(UiTheme.title(lv["name"], int(u * 0.045), UiTheme.TEXT))
		var d := _dim(lv["text"])
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(d)
		var best := _dim("", 0.032)
		best.name = "best"
		best.modulate = UiTheme.AMBER
		best.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(best)
		for c in box.get_children():
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)
		v.add_child(b)


func _refresh_levels() -> void:
	for lv in LEVELS:
		var b: Button = screens["levels"].find_child("level_" + lv["id"], true, false)
		var best: Label = b.find_child("best", true, false)
		var last: bool = str(Settings.get_value("last_level")) == lv["id"]
		var rec := ""
		if lv["id"] in Campaign.LEVEL_ORDER:
			var prog: Dictionary = Settings.get_value("campaign_progress").get(lv["id"], {})
			rec = ("Completado · mejor tiempo %s" % Campaign.format_time(float(prog.get("best_time", 0.0)))) if prog.get("done", false) else "Sin completar"
		else:
			var bw: Variant = Settings.get_value("best_wave_" + lv["id"])
			var w := int(bw) if bw is int or bw is float else 0
			if lv["id"] == "samurai":
				rec = "Vencido en la campaña" if WeaponRegistry.samurai_defeated() else "Aún sin vencer en la campaña"
			elif lv["id"] == "ronin":
				rec = "Vencido en la campaña" if RoninCarmesi.defeated() else "Aún sin vencer en la campaña"
			elif lv["id"] == "guardian":
				rec = "Vencido en la campaña" if WeaponRegistry.guardian_defeated() else "En pruebas: todavía no está en la campaña"
			elif lv["id"] == "grandullon":
				rec = "Vencido en la campaña" if Progression.boss_defeated("grandullon") else "Aún sin vencer en la campaña"
			else:
				rec = "Mejor oleada: %d" % w if w > 0 else "Sin récord todavía"
		best.text = rec + ("   ·   último jugado" if last else "")


# ------------------------------------------------------------------ personaje

func _build_character() -> void:
	var s := _screen("character")
	var v := _panel(s, 0.03, 0.05, 0.47, 0.95, true)
	_header(v, "PERSONAJE")
	_tabs(v, "character")
	v.add_child(UiTheme.title("ESQUIRLA", int(u * 0.06), UiTheme.TEXT))
	v.add_child(_dim("Soldado robot de asalto. Blindaje de grafito, visera negra con sensor verde y luces que se encienden con los impulsos de velocidad. Si le dan, pierde aceite."))
	var poses := GridContainer.new()
	poses.columns = 3
	v.add_child(poses)
	for p in ProtagonistModel.POSES:
		var b := UiTheme.button(POSE_NAMES[p], _pose.bind(p), Vector2(u * 0.2, u * 0.08))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		poses.add_child(b)
	var zh := HBoxContainer.new()
	v.add_child(zh)
	var zl := Label.new()
	zl.text = "Zoom"
	zh.add_child(zl)
	_zoom_slider = HSlider.new()
	_zoom_slider.min_value = 0.0
	_zoom_slider.max_value = 1.0
	_zoom_slider.step = 0.01
	_zoom_slider.value = bg.zoom
	_zoom_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zoom_slider.focus_mode = Control.FOCUS_NONE
	_zoom_slider.value_changed.connect(func(x: float) -> void: bg.zoom = x)
	zh.add_child(_zoom_slider)
	v.add_child(UiTheme.title("EQUIPAMIENTO", int(u * 0.034), UiTheme.ORANGE))
	_equip_list = VBoxContainer.new()
	v.add_child(_equip_list)
	v.add_child(UiTheme.title("APARIENCIA", int(u * 0.034), UiTheme.ORANGE))
	_skin_list = VBoxContainer.new()
	v.add_child(_skin_list)
	Progression.shop_changed.connect(_refresh_skins)
	var hint := _dim("Arrastra sobre el personaje para girarlo. Pellizca o usa la rueda para acercar.", 0.03)
	hint.anchor_left = 0.5
	hint.anchor_right = 0.97
	hint.anchor_top = 0.9
	hint.anchor_bottom = 0.97
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_child(hint)


func _tabs(v: VBoxContainer, active: String) -> void:
	var h := HFlowContainer.new()   # en el panel estrecho del personaje ocupan dos filas
	v.add_child(h)
	for t in [["upgrades", "MEJORAS"], ["abilities", "HABILIDADES"], ["arsenal", "ARMAS"], ["collection", "COLECCIÓN"], ["character", "PERSONAJE"]]:
		var b := UiTheme.button(t[1], show_screen.bind(t[0]), Vector2(0, u * 0.085))
		b.toggle_mode = true
		b.set_pressed_no_signal(t[0] == active)
		b.add_theme_font_size_override("font_size", int(u * 0.032))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)


func _pose(p: String) -> void:
	bg.model.heat = 1.0 if p in ["slide", "wallrun"] else 0.0
	bg.model.set_pose(p, 0.0)


## Apariencias del personaje: las compradas se ponen aquí; las demás llevan a la tienda.
func _refresh_skins() -> void:
	_clear(_skin_list)
	var worn := Progression.cosmetic_on("personaje")
	var options := [["", "ESTÁNDAR"]]
	for id: String in ShopConfig.cosmetics():
		if ShopConfig.cosmetic(id)["target"] == "personaje":
			options.append([id, str(ShopConfig.cosmetic(id)["name"]).to_upper()])
	for o: Array in options:
		var id: String = o[0]
		var owned := id == "" or Progression.bought("cosmetics", id)
		var b := UiTheme.button("", func() -> void: pass, Vector2(0, u * 0.085))
		b.name = "skin_" + (id if id != "" else "estandar")
		if owned:
			b.text = o[1] + ("  ·  PUESTA" if id == worn else "")
			b.toggle_mode = true
			b.set_pressed_no_signal(id == worn)
			b.pressed.connect(func() -> void:
				if not Progression.equip_cosmetic("personaje", id):
					_refresh_skins())
		else:
			b.text = "%s  ·  EN LA TIENDA, %d" % [o[1], ShopConfig.price("cosmetics", id)]
			b.pressed.connect(open_shop.bind(id))
		_skin_list.add_child(b)


func _refresh_equipment() -> void:
	_clear(_equip_list)
	for w in WeaponRegistry.create_equipped():
		var h := HBoxContainer.new()
		var icon := WeaponIcon.new()
		icon.weapon = w
		icon.custom_minimum_size = Vector2(u * 0.12, u * 0.06)
		h.add_child(icon)
		var l := Label.new()
		var fav: bool = w.id in Settings.get_value("favorite_weapons")
		l.text = ("★ " if fav else "") + w.display_name
		h.add_child(l)
		_equip_list.add_child(h)


func _character_input(event: InputEvent) -> void:
	var vs := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > vs.x * 0.48:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() == 2:
			var p: Array = _touches.values()
			_pinch_start = (p[0] as Vector2).distance_to(p[1])
			_zoom_start = bg.zoom
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position
		if _touches.size() == 1:
			bg.model_yaw += event.relative.x * 0.01
		elif _touches.size() == 2 and _pinch_start > 1.0:
			var p: Array = _touches.values()
			var d := (p[0] as Vector2).distance_to(p[1])
			_set_zoom(_zoom_start + (d - _pinch_start) / (u * 0.6))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(bg.zoom + 0.08)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(bg.zoom - 0.08)


func _set_zoom(z: float) -> void:
	bg.zoom = clampf(z, 0.0, 1.0)
	_zoom_slider.set_value_no_signal(bg.zoom)


# ------------------------------------------------------------------ arsenal

func _build_arsenal() -> void:
	var s := _screen("arsenal")
	var v := _panel(s, 0.03, 0.05, 0.64, 0.95)
	_header(v, "ARMAMENTO")
	_tabs(v, "arsenal")
	var cats := HBoxContainer.new()
	v.add_child(cats)
	for c in [["fuego", "ARMAS DE FUEGO"], ["cuerpo", "CUERPO A CUERPO"]]:
		var b := UiTheme.button(c[1], _set_cat.bind(c[0]), Vector2(0, u * 0.075))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cats.add_child(b)
		_cat_buttons[c[0]] = b
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = u * 0.46
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list_box)
	var dscroll := ScrollContainer.new()
	dscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dscroll.scroll_deadzone = int(u * 0.02)
	body.add_child(dscroll)
	_detail_scroll = dscroll
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(_detail)


func _set_cat(c: String) -> void:
	_cat = c
	_selected = -1
	for k in _weapons.size():
		if _weapons[k].category == c:
			_selected = k
			break
	_refresh_arsenal()


func select_weapon(i: int) -> void:
	_selected = i
	_detail_scroll.scroll_vertical = 0
	_refresh_arsenal()


## Una compra cambia el Maná y lo que se tiene: se redibuja una sola vez, al final del fotograma.
func _queue_arsenal() -> void:
	if current == "arsenal" and not _arsenal_queued:
		_arsenal_queued = true
		_refresh_arsenal.call_deferred()


func _refresh_arsenal() -> void:
	_arsenal_queued = false
	for k in _cat_buttons:
		(_cat_buttons[k] as Button).set_pressed_no_signal(k == _cat)
	if _selected >= 0 and _weapons[_selected].category != _cat:
		_selected = -1
	if _selected < 0:
		for k in _weapons.size():
			if _weapons[k].category == _cat:
				_selected = k
				break
	_clear(_list_box)
	_clear(_detail)
	var eq: Array = Settings.get_value("equipped_weapons")
	var fav: Array = Settings.get_value("favorite_weapons")
	for k in _weapons.size():
		var w := _weapons[k]
		if w.category != _cat:
			continue
		var b := UiTheme.button("", select_weapon.bind(k), Vector2(u * 0.44, u * 0.12))
		b.name = "weapon_" + w.id
		b.toggle_mode = true
		b.set_pressed_no_signal(k == _selected)
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = u * 0.03
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := WeaponIcon.new()
		icon.weapon = w
		icon.custom_minimum_size = Vector2(u * 0.13, 0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(icon)
		var names := VBoxContainer.new()
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		names.add_theme_constant_override("separation", 0)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(names)
		var l := Label.new()
		l.text = ("★ " if w.id in fav else "") + w.display_name
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		names.add_child(l)
		var st := Label.new()
		st.text = "EQUIPADA" if w.id in eq else "sin equipar"
		st.modulate = UiTheme.AMBER if w.id in eq else UiTheme.DIM
		if WeaponRegistry.unbought(w.id):
			st.text = "EN LA TIENDA"
			st.modulate = Color(1, 0.3, 0.25)
		if WeaponRegistry.locked(w.id):
			st.text = "BLOQUEADA EN CAMPAÑA" + (" · equipada" if w.id in eq else "")
			st.modulate = Color(1, 0.3, 0.25)
		if w.slot != "":
			st.text += " · " + w.slot
		st.add_theme_font_size_override("font_size", int(u * 0.026))
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.add_child(st)
		b.add_child(h)
		_list_box.add_child(b)
	if _selected < 0:
		_list_box.add_child(_dim("Todavía no hay armas cuerpo a cuerpo implementadas. Aparecerán aquí cuando existan."))
		bg.show_weapon(null)
		return
	var w := _weapons[_selected]
	bg.show_weapon(w)
	_detail.add_child(UiTheme.title(w.display_name.to_upper(), int(u * 0.048), w.color))
	_detail.add_child(_dim(("Arma " + w.slot if w.slot != "" else ("Arma de fuego" if w.category == "fuego" else "Cuerpo a cuerpo")) + "  ·  " + w.description))
	if WeaponRegistry.locked(w.id):
		var how: String = {
			"katana": "vence al Ronin carmesí, tras el Samurái, en Japón 3 para usarla en la campaña, junto a su habilidad especial (Tajo infernal).",
			"minigun": "vence al Grandullón al final de la Fábrica de Guerra para usarla en la campaña.",
			"brazales": "vence al Guardián Serpentino en México 3 para usarla en la campaña.",
		}.get(w.id, "vence a su jefe para usarla en la campaña.")
		var lk := _dim("BLOQUEADA: " + how + " También se vende en la tienda. En los niveles de pruebas ya puedes usarla.", 0.03)
		lk.name = "locked_note"
		lk.modulate = Color(1, 0.4, 0.3)
		_detail.add_child(lk)
	if w is Rifle:
		_add_customize(w)
	# Se vende y aún no se tiene: directo a su ficha de la tienda.
	if Progression.item_state("weapons", w.id) in ["available", "no_mana"]:
		var sb := UiTheme.button("COMPRAR EN LA TIENDA · %d" % ShopConfig.price("weapons", w.id), open_shop.bind(w.id), Vector2(0, u * 0.09))
		sb.name = "to_shop"
		_detail.add_child(sb)
	for st in w.stats():
		_detail.add_child(stat_row(st, u))
	if WeaponRegistry.unbought(w.id):
		return
	var on := w.id in eq
	var eb := UiTheme.button("DESEQUIPAR" if on else "EQUIPAR", toggle_equipped.bind(w.id), Vector2(0, u * 0.09))
	eb.name = "equip"
	var full := not on and eq.size() >= WeaponRegistry.MAX_EQUIPPED
	eb.disabled = (on and eq.size() <= 1) or full
	_detail.add_child(eb)
	var fb := UiTheme.button("★ QUITAR DE FAVORITAS" if w.id in fav else "☆ MARCAR FAVORITA", toggle_favorite.bind(w.id), Vector2(0, u * 0.09))
	fb.name = "favorite"
	_detail.add_child(fb)
	if full:
		_detail.add_child(_dim("Ya llevas %d armas. Desequipa una para llevar esta." % WeaponRegistry.MAX_EQUIPPED, 0.028))
	elif eb.disabled:
		_detail.add_child(_dim("Necesitas llevar al menos un arma.", 0.028))
	_detail.add_child(_dim("Equipadas: %d de %d (de fuego o cuerpo a cuerpo). En partida la rueda muestra solo las equipadas; las favoritas van primero y la primera es la que llevas al empezar." % [eq.size(), WeaponRegistry.MAX_EQUIPPED], 0.028))


## Fila de la ficha de un arma: nombre, valor y barra. st: [nombre, parte de la barra (0 = sin barra), valor].
static func stat_row(st: Array, unit: float) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var top := HBoxContainer.new()
	row.add_child(top)
	var n := Label.new()
	n.text = st[0]
	n.add_theme_font_size_override("font_size", int(maxf(15.0, unit * 0.042)))
	top.add_child(n)
	var val := Label.new()
	val.text = st[2]
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # los textos largos (Tajo infernal) bajan de línea
	val.modulate = UiTheme.DIM
	val.add_theme_font_size_override("font_size", int(unit * 0.028))
	top.add_child(val)
	if float(st[1]) > 0.0:
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.value = clampf(float(st[1]), 0.0, 1.0)
		bar.show_percentage = false
		bar.custom_minimum_size.y = unit * 0.018
		row.add_child(bar)
	return row


## Accesorios que lleva el arma y la entrada a su personalización.
func _add_customize(w: Rifle) -> void:
	if w.skin != "":
		_detail.add_child(_dim("Cosmético: " + str(ShopConfig.cosmetic(w.skin)["name"]), 0.03))
	if not w.customizable():
		var none := _dim("Todavía no hay accesorios para esta arma.", 0.03)
		none.name = "no_accessories"
		_detail.add_child(none)
		return
	var names := w.attachments.values().map(func(id: String) -> String: return AccessoryConfig.LIST[id]["name"])
	var l := _dim("Accesorios: " + (", ".join(PackedStringArray(names)) if not names.is_empty() else "ninguno"), 0.03)
	l.name = "accessories"
	_detail.add_child(l)
	var b := UiTheme.button("PERSONALIZAR", show_screen.bind("customize"), Vector2(0, u * 0.09))
	b.name = "customize"
	_detail.add_child(b)


func _build_customize() -> void:
	customize_screen = CustomizeScreen.new()
	customize_screen.setup(u, bg, _weapons)
	_screen("customize").add_child(customize_screen)
	customize_screen.back_requested.connect(go_back)


func _build_shop() -> void:
	shop_screen = ShopScreen.new()
	shop_screen.setup(u, bg, _weapons)
	_screen("shop").add_child(shop_screen)
	shop_screen.back_requested.connect(go_back)
	shop_screen.weapon_requested.connect(func(id: String) -> void:
		for k in _weapons.size():
			if _weapons[k].id == id:
				_cat = _weapons[k].category
				_selected = k
		show_screen("arsenal"))


func _build_zombies() -> void:
	zombie_menu = ZombieMenu.new()
	zombie_menu.setup(u)
	_screen("zombies").add_child(zombie_menu)
	zombie_menu.back_requested.connect(show_screen.bind("home"))
	zombie_menu.explore_requested.connect(explore_zombie_map)
	zombie_menu.play_requested.connect(go_to_heliport)
	zombie_menu.room_ready.connect(func() -> void: go_to_heliport(ZombieMaps.selected()))


## Abre la tienda en un artículo.
func open_shop(id: String) -> void:
	shop_screen.focus(id)
	show_screen("shop")


func toggle_equipped(id: String) -> void:
	var eq: Array = (Settings.get_value("equipped_weapons") as Array).duplicate()
	if id in eq:
		if eq.size() <= 1:
			return
		eq.erase(id)
	else:
		if eq.size() >= WeaponRegistry.MAX_EQUIPPED or WeaponRegistry.unbought(id):
			return
		eq.append(id)
	Settings.set_value("equipped_weapons", eq)
	_refresh_arsenal()


func toggle_favorite(id: String) -> void:
	if WeaponRegistry.unbought(id):
		return
	var fav: Array = (Settings.get_value("favorite_weapons") as Array).duplicate()
	if id in fav:
		fav.erase(id)
	else:
		fav.append(id)
		var eq: Array = (Settings.get_value("equipped_weapons") as Array).duplicate()
		if not id in eq:
			if eq.size() >= WeaponRegistry.MAX_EQUIPPED:
				_refresh_arsenal()
				return  # no cabe: hay que desequipar otra antes
			eq.append(id)  # una favorita siempre va equipada
			Settings.set_value("equipped_weapons", eq)
	Settings.set_value("favorite_weapons", fav)
	_refresh_arsenal()


# ------------------------------------------------------------------ mejoras

func _build_upgrades() -> void:
	var s := _screen("upgrades")
	var v := _panel(s, 0.03, 0.05, 0.72, 0.95)
	_header(v, "MEJORAS")
	_tabs(v, "upgrades")
	upgrades_screen = UpgradesScreen.new()
	upgrades_screen.u = u
	upgrades_screen.panel = v.get_parent()
	upgrades_screen.overlay = s
	v.add_child(upgrades_screen)


func _build_abilities() -> void:
	var s := _screen("abilities")
	var v := _panel(s, 0.03, 0.05, 0.72, 0.95)
	_header(v, "HABILIDADES")
	_tabs(v, "abilities")
	abilities_screen = AbilitiesScreen.new()
	abilities_screen.u = u
	v.add_child(abilities_screen)
	abilities_screen.upgrade_requested.connect(func(id: String) -> void:
		show_screen("upgrades")
		upgrades_screen.show_in_list(id))
	var size := get_viewport().get_visible_rect().size
	if size.x / size.y < 1.95:
		(v.get_parent() as Control).anchor_right = 0.97


func _build_collection() -> void:
	var s := _screen("collection")
	var v := _panel(s, 0.03, 0.05, 0.97, 0.95)
	_header(v, "COLECCIÓN")
	_tabs(v, "collection")
	collection_screen = CollectionScreen.new()
	collection_screen.u = u
	collection_screen.panel = v.get_parent()
	v.add_child(collection_screen)


# ------------------------------------------------------------------ configuración y salir

func _build_settings() -> void:
	var s := _screen("settings")
	settings_screen = SettingsScreen.new(false)
	settings_screen.u = u
	settings_screen.anchor_left = 0.04
	settings_screen.anchor_right = 0.96
	settings_screen.anchor_top = 0.04
	settings_screen.anchor_bottom = 0.96
	s.add_child(settings_screen)
	settings_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_screen.offset_left = u * 0.04
	settings_screen.offset_right = -u * 0.04
	settings_screen.offset_top = u * 0.03
	settings_screen.offset_bottom = -u * 0.03
	settings_screen.closed.connect(func() -> void: show_screen("home"))
	settings_screen.edit_layout_requested.connect(_edit_layout)
	settings_screen.show_log_requested.connect(func() -> void: show_report(false))


## Editar la distribución táctil: se abre la partida en modo edición, sin enemigos,
## y al terminar se vuelve aquí.
func _edit_layout() -> void:
	if _busy:
		return
	_busy = true
	MainScript.level_kind = str(Settings.get_value("last_level"))
	MainScript.auto_start_combat = false
	MainScript.edit_layout_on_start = true
	_fade_to(GAME_SCENE)


func _build_quit() -> void:
	var s := _screen("quit")
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(dim)
	var v := _panel(s, 0.3, 0.3, 0.7, 0.7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := UiTheme.title("¿SALIR DEL JUEGO?", int(u * 0.05), UiTheme.ORANGE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(_dim("Tu configuración y tu equipamiento ya están guardados."))
	var h := HBoxContainer.new()
	v.add_child(h)
	var no := UiTheme.button("CANCELAR", func() -> void: show_screen("home"), Vector2(0, u * 0.1))
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(no)
	var yes := UiTheme.button("SALIR", quit_game, Vector2(0, u * 0.1))
	yes.name = "confirm_quit"
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(yes)


## Vacía un contenedor al momento (sin esperar al final del fotograma).
func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


var _report_label: TextEdit
var _report_title: Label


func _build_report() -> void:
	var s := _screen("report")
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(dim)
	var v := _panel(s, 0.06, 0.06, 0.94, 0.94)
	_report_title = UiTheme.title("", int(u * 0.045), UiTheme.ORANGE)
	_report_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_report_title)
	_report_label = TextEdit.new()
	_report_label.editable = false
	_report_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report_label.add_theme_font_size_override("font_size", int(u * 0.026))
	_report_label.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(_report_label)
	var h := HBoxContainer.new()
	v.add_child(h)
	var copy := UiTheme.button("COPIAR", func() -> void: DisplayServer.clipboard_set(_report_label.text), Vector2(0, u * 0.1))
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(copy)
	var close := UiTheme.button("CERRAR", func() -> void: show_screen("home"), Vector2(0, u * 0.1))
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(close)


## Muestra los errores del registro. Tras un cierre inesperado se abre sola al arrancar.
func show_report(after_crash: bool) -> void:
	_report_title.text = "El juego se cerró de forma inesperada la última vez. Pulsa COPIAR y pégalo en el chat para que se pueda arreglar." if after_crash else "Registro de errores de la última sesión"
	_report_label.text = CrashReport.errors_text(true)
	show_screen("report")


func quit_game() -> void:
	Settings.save_settings()
	if quit_handler.is_valid():
		quit_handler.call()
	else:
		get_tree().quit()


## Icono de arma: su silueta a color (la misma que en la rueda de armas).
class WeaponIcon extends Control:
	var weapon: Weapon
	var fill := 0.45

	func _draw() -> void:
		if weapon:
			var hs := minf(size.x, size.y * 2.0) * fill
			WeaponWheelControl.draw_silhouette(self, weapon.shape, weapon.color, size * 0.5, hs)
