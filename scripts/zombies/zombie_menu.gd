class_name ZombieMenu
extends Control
## Menú del modo Zombis: portada, mapas y estadísticas. Va aparte de los menús de la campaña;
## MainMenu solo lo abre y lo cierra.

signal back_requested
signal explore_requested(map: String, zombies: bool)
signal play_requested(map: String)
## La sala está abierta: hay que ir al helipuerto.
signal room_ready

const GREEN := Color(0.62, 0.86, 0.32)
const RESULT_NAMES := {"rescued": "Rescatados", "civilian_died": "Murió un civil",
	"players_died": "Cayeron todos los jugadores", "abandoned": "Partida abandonada", "survived": "Oleadas completadas"}

var u := 720.0
var page := ""
var _pages := {}
## Por qué se ha acabado una sala; se enseña al volver.
static var notice := ""
var _status := {}                      # página -> línea de estado
var _name_edit := {}
var _code_edit: LineEdit
var _busy := false


func setup(unit: float) -> void:
	u = unit
	name = "zombie_menu"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_build_home()
	_build_page("create", "CREAR SALA")
	_build_page("join", "UNIRSE A UNA SALA")
	_build_page("maps", "MAPAS")
	_build_page("stats", "ESTADÍSTICAS")


## La última partida se cortó y puede que siga: se ofrece volver.
func _offer_return() -> void:
	var b: Button = find_child("VOLVER_A_LA_PARTIDA", true, false)
	if b:
		b.visible = not NetSession.pending.is_empty()


func _return() -> void:
	show_page("join")
	_code_edit.text = str(NetSession.pending.get("code", ""))
	_join()


func open() -> void:
	_offer_return()
	show_page("home")
	if notice != "":
		show_page("join")
		_say(notice, true)
		notice = ""


func show_page(id: String) -> void:
	page = id
	for k: String in _pages:
		(_pages[k]["root"] as Control).visible = k == id
	match id:
		"maps": _fill_maps()
		"stats": _fill_stats()
		"create": _fill_create()
		"join": _fill_join()
	UiTheme.fade_in(_pages[id]["root"])


## Vuelve de una página a la portada del modo. Devuelve false si ya estaba en ella.
func back() -> bool:
	if page == "home":
		return false
	if _busy:
		_stop()
	show_page("home")
	return true


func _on_back() -> void:
	if not back():
		back_requested.emit()


# ------------------------------------------------------------------ portada del modo

func _build_home() -> void:
	var v := _panel("home", 0.04, 0.05, 0.52, 0.95)
	v.add_child(UiTheme.title("MODO ZOMBIS", int(u * 0.062), GREEN))
	# Una opción sin acción se ve apagada y dice qué le falta.
	for def: Array in [
			["JUGAR", func() -> void: play_requested.emit(ZombieMaps.selected()), ""],
			["VOLVER A LA PARTIDA", _return, ""],
			["CREAR SALA", show_page.bind("create"), ""],
			["UNIRSE A UNA SALA", show_page.bind("join"), ""],
			["MAPAS", show_page.bind("maps"), ""],
			["ESTADÍSTICAS", show_page.bind("stats"), ""],
			["VOLVER", _on_back, ""]]:
		v.add_child(_option(def[0], def[1], def[2]))
	var info := _panel("home", 0.55, 0.05, 0.96, 0.95)
	info.add_child(UiTheme.title("LA MISIÓN", int(u * 0.045), UiTheme.ORANGE))
	for line in ZombieRules.briefing():
		info.add_child(_label("·  " + line, 0.036))


func _option(text: String, action: Callable, note: String) -> Button:
	var ready := action.is_valid()
	var b := UiTheme.button(text if ready else "", action if ready else func() -> void: pass, Vector2(0, u * 0.105))
	b.name = text.replace(" ", "_")
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", int(u * 0.046))
	b.disabled = not ready
	if not ready:
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 0)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part: Array in [[text, 0.04, UiTheme.DIM], [note, 0.03, UiTheme.AMBER]]:
			var l := _label(part[0], part[1], part[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(l)
		b.add_child(box)
	return b


# ------------------------------------------------------------------ salas

func _fill_create() -> void:
	var list := _emptied("create")
	list.add_child(_name_row("create"))
	list.add_child(_label("Crea una sala privada y pasa el código a tus amigos. Hasta %d jugadores." % ZombieRules.MAX_PLAYERS, 0.036, UiTheme.DIM))
	list.add_child(_action("MISMA WIFI", func() -> void: _create(false), "same_wifi"))
	list.add_child(_label("Todos conectados a la misma wifi, o a la zona wifi que comparta uno de los móviles.", 0.031, UiTheme.DIM))
	# Solo se ofrece lo que funciona: sin servidor de salas no hay botón de internet.
	if RelayConfig.available():
		list.add_child(_action("POR INTERNET", func() -> void: _create(true), "internet"))
		list.add_child(_label("Cada uno desde su casa. Hace falta conexión a internet.", 0.031, UiTheme.DIM))
	else:
		list.add_child(_label("Jugar por internet todavía no está disponible.", 0.031, UiTheme.AMBER))
	_status["create"] = _label("", 0.036, UiTheme.AMBER)
	list.add_child(_status["create"])


func _fill_join() -> void:
	var list := _emptied("join")
	list.add_child(_name_row("join"))
	list.add_child(_label("Escribe el código que ve el anfitrión en su helipuerto.", 0.036, UiTheme.DIM))
	_code_edit = _edit("", 9, "CÓDIGO")
	_code_edit.name = "code"
	_code_edit.add_theme_font_size_override("font_size", int(u * 0.075))
	_code_edit.custom_minimum_size = Vector2(0, u * 0.13)
	_code_edit.text_changed.connect(func(t: String) -> void:
		var at := _code_edit.caret_column
		_code_edit.text = t.to_upper()
		_code_edit.caret_column = at)
	_code_edit.text_submitted.connect(func(_t: String) -> void: _join())
	list.add_child(_code_edit)
	list.add_child(_action("ENTRAR", _join, "enter"))
	_status["join"] = _label("", 0.036, UiTheme.AMBER)
	list.add_child(_status["join"])


func _name_row(page_id: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(u * 0.03))
	h.add_child(UiTheme.title("TU NOMBRE", int(u * 0.036)))
	var own := ZombieSave.player_name()
	var e := _edit("" if own == "Jugador" else own, 12, "Jugador")
	e.name = "player_name"
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_changed.connect(func(t: String) -> void: ZombieSave.set_player_name(t))
	_name_edit[page_id] = e
	h.add_child(e)
	return h


func _edit(text: String, top: int, hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.max_length = top
	e.placeholder_text = hint
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.context_menu_enabled = false
	e.add_theme_font_size_override("font_size", int(u * 0.045))
	e.custom_minimum_size = Vector2(0, u * 0.095)
	return e


func _action(text: String, f: Callable, id: String) -> Button:
	var b := UiTheme.button(text, f, Vector2(0, u * 0.115))
	b.name = id
	return b


func _say(t: String, bad := false) -> void:
	if _status.has(page):
		(_status[page] as Label).text = t
		(_status[page] as Label).add_theme_color_override("font_color", Color(1.0, 0.42, 0.32) if bad else UiTheme.AMBER)


func _create(by_net: bool) -> void:
	if not _busy:
		_say("Abriendo la sala...")
		_wire().create(CoopProfile.mine(), by_net)


func _join() -> void:
	if _busy:
		return
	var code := RoomCode.clean(_code_edit.text)
	if code == "":
		_say("Escribe el código", true)
		return
	_code_edit.release_focus()
	_say("Entrando en la sala...")
	_wire().join(code, CoopProfile.mine())


func _wire() -> NetSession:
	_busy = true
	var s := NetSession.open(get_tree())
	if not s.opened.is_connected(_on_opened):
		s.opened.connect(_on_opened)
		s.failed.connect(_on_failed)
	return s


func _unwire() -> void:
	_busy = false
	var s := NetSession.instance
	if is_instance_valid(s) and s.opened.is_connected(_on_opened):
		s.opened.disconnect(_on_opened)
		s.failed.disconnect(_on_failed)


func _stop() -> void:
	_unwire()
	if is_instance_valid(NetSession.instance):
		NetSession.instance.leave()


func _on_opened() -> void:
	_unwire()
	room_ready.emit()


func _on_failed(why: String) -> void:
	_unwire()
	_say(why, true)


# ------------------------------------------------------------------ mapas y estadísticas

func _build_page(id: String, title: String) -> void:
	var v := _panel(id, 0.12, 0.08, 0.88, 0.92)
	var h := HBoxContainer.new()
	v.add_child(h)
	var b := UiTheme.button("‹ VOLVER", _on_back, Vector2(u * 0.26, u * 0.1))
	b.name = "back"
	h.add_child(b)
	var t := UiTheme.title(title, int(u * 0.05), GREEN)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(t)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "list"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_pages[id]["list"] = list


func _fill_maps() -> void:
	var list := _emptied("maps")
	for id: String in ZombieMaps.MAPS:
		list.add_child(_map_card(id))


## Tarjeta de un mapa: imagen, texto, elegirlo para las partidas y visitarlo.
func _map_card(id: String) -> Control:
	var def: Dictionary = ZombieMaps.MAPS[id]
	var chosen := ZombieMaps.selected() == id
	var card := HBoxContainer.new()
	card.name = "map_" + id
	card.add_theme_constant_override("separation", int(u * 0.03))
	var pic := TextureRect.new()
	pic.texture = load(def["image"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(u * 0.62, u * 0.5)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(v)
	v.add_child(UiTheme.title(def["name"], int(u * 0.05)))
	v.add_child(_label(def["text"], 0.033, UiTheme.DIM))
	var pick := UiTheme.button("MAPA ELEGIDO" if chosen else "ELEGIR", _choose.bind(id), Vector2(0, u * 0.1))
	pick.name = "choose"
	pick.disabled = chosen
	v.add_child(pick)
	var go := UiTheme.button("EXPLORAR", _explore.bind(id), Vector2(0, u * 0.1))
	go.name = "explore"
	v.add_child(go)
	var trial := UiTheme.button("PROBAR ZOMBIS", _explore.bind(id, true), Vector2(0, u * 0.1))
	trial.name = "trial"
	v.add_child(trial)
	v.add_child(_label("Explorar es un paseo sin nadie más. Probar zombis añade a los civiles y los tablones, y te deja generar los zombis que quieras: es una prueba, sin oleadas, sin Maná y sin estadísticas.", 0.03, UiTheme.AMBER))
	return card


func _choose(id: String) -> void:
	ZombieSave.select_map(id)
	_fill_maps()


func _explore(id: String, zombies := false) -> void:
	ZombieSave.select_map(id)
	explore_requested.emit(id, zombies)


func _fill_stats() -> void:
	var list := _emptied("stats")
	var s := ZombieSave.stats()
	for row: Array in [
			["Partidas jugadas", str(s["games"])],
			["Rescates conseguidos", str(s["wins"])],
			["Mejor oleada", "%d de %d" % [s["best_wave"], WaveConfig.count()]],
			["Mejor tiempo de supervivencia", Campaign.format_time(s["best_time"])],
			["Tiempo total", Campaign.format_time(s["total_time"])]]:
		var h := HBoxContainer.new()
		var l := _label(row[0], 0.042)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(UiTheme.title(row[1], int(u * 0.042), UiTheme.AMBER))
		list.add_child(h)
	var last := ZombieSave.last_match()
	if last == null:
		list.add_child(_label("Aún no has jugado ninguna partida de este modo.", 0.036, UiTheme.DIM))
	else:
		list.add_child(_label("Última partida: %s, oleada %d, %s." % [RESULT_NAMES.get(last.result, "sin terminar"),
			last.wave, Campaign.format_time(last.time)], 0.036, UiTheme.DIM))


# ------------------------------------------------------------------ piezas

func _panel(id: String, left: float, top: float, right: float, bottom: float) -> VBoxContainer:
	if not _pages.has(id):
		var root := Control.new()
		root.name = "page_" + id
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.visible = false
		add_child(root)
		_pages[id] = {"root": root}
	var p := PanelContainer.new()
	p.anchor_left = left
	p.anchor_top = top
	p.anchor_right = right
	p.anchor_bottom = bottom
	(_pages[id]["root"] as Control).add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	return v


func _emptied(id: String) -> VBoxContainer:
	var list: VBoxContainer = _pages[id]["list"]
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	return list


func _label(text: String, size: float, color := UiTheme.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(u * size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
