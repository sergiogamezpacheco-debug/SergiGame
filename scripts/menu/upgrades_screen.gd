class_name UpgradesScreen
extends VBoxContainer
## Pantalla del árbol general de mejoras. Dos vistas de los mismos datos: la lista, para leer los
## detalles y comprar, y el árbol dibujado, para ver los caminos. La pantalla de progresión completa es
## de la fase 7. Solo muestra lo que dice Progression: ninguna regla de compra está aquí.

const NARROW := 0.72   # ancho del panel con la lista: deja ver el fondo
const WIDE := 0.97     # con el árbol, o en pantallas poco alargadas

var u := 720.0
var panel: Control     # panel que contiene la pantalla: se ensancha con el árbol
var overlay: Control   # dónde se abre la confirmación, por encima de todo
var category := "survival"
var tree_view := false
var tree: UpgradeTree
var _tabs := {}
var _tab_row: Control
var _scroll: ScrollContainer
var _list: VBoxContainer
var _tree_row: HBoxContainer
var _detail: VBoxContainer
var _reset: Button
var _view: Button
var _dialog: Control
var _queued := false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	add_child(top)
	var gap := Control.new()   # el Maná está siempre arriba a la derecha (MainMenu)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	if UpgradeConfig.test_mana() > 0:
		var test := UiTheme.button("+%d (PRUEBA)" % UpgradeConfig.test_mana(), func() -> void: Progression.add_mana(UpgradeConfig.test_mana()), Vector2(0, u * 0.09))
		test.name = "test_mana"
		top.add_child(test)
	_reset = UiTheme.button("REINICIAR", _open_reset, Vector2(0, u * 0.09))
	_reset.name = "reset"
	top.add_child(_reset)
	_view = UiTheme.button("", func() -> void: show_tree(not tree_view), Vector2(u * 0.24, u * 0.09))
	_view.name = "view"
	top.add_child(_view)
	_tab_row = HFlowContainer.new()
	add_child(_tab_row)
	for id: String in UpgradeConfig.CATEGORIES:
		var b := UiTheme.button(UpgradeConfig.CATEGORIES[id], show_category.bind(id), Vector2(0, u * 0.085))
		b.add_theme_font_size_override("font_size", int(u * 0.03))
		b.name = "cat_" + id
		b.toggle_mode = true
		_tab_row.add_child(b)
		_tabs[id] = b
	_scroll = _make_scroll(self)
	_scroll.name = "list_scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_build_tree()
	# Una compra cambia el Maná y el nivel: se redibuja una sola vez, al final del fotograma.
	Progression.mana_changed.connect(func(_t: int, _d: int) -> void: _queue_refresh())
	Progression.upgrades_changed.connect(_queue_refresh)


func _make_scroll(parent: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.scroll_deadzone = int(u * 0.02)   # un toque con el dedo algo movido sigue siendo un toque
	parent.add_child(s)
	return s


func _build_tree() -> void:
	_tree_row = HBoxContainer.new()
	_tree_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_tree_row)
	tree = UpgradeTree.new()
	tree.u = u
	var scroll := _make_scroll(_tree_row)
	scroll.name = "tree_scroll"
	scroll.add_child(tree)
	for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
		scroll.get_h_scroll_bar().add_theme_stylebox_override(s, get_theme_stylebox("grabber", "VScrollBar"))
	tree.build()
	tree.picked.connect(pick)
	var side := _make_scroll(_tree_row)
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.size_flags_horizontal = Control.SIZE_FILL
	side.custom_minimum_size.x = u * 0.44
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(_detail)


func _queue_refresh() -> void:
	if not _queued and is_visible_in_tree():
		_queued = true
		refresh.call_deferred()


func show_category(id: String) -> void:
	category = id
	_scroll.scroll_vertical = 0
	refresh()


## Cambia entre la lista y el árbol.
func show_tree(on: bool) -> void:
	tree_view = on
	refresh()


## Toque en un nodo: explica la mejora al lado, sin salir del árbol.
func pick(id: String) -> void:
	tree.selected = id
	refresh()


## Del árbol a la lista, con la mejora elegida a la vista.
func show_in_list(id: String) -> void:
	tree_view = false
	show_category(ProgressionCatalog.upgrade(id)["category"])
	await get_tree().process_frame
	await get_tree().process_frame
	var card := _list.find_child("card_" + id, false, false) as Control
	if card:
		_scroll.ensure_control_visible(card)


func refresh() -> void:
	_queued = false
	close_dialog()
	_view.text = "VER LISTA" if tree_view else "VER ÁRBOL"
	_reset.disabled = Progression.reset_summary()["upgrades"] == 0
	_tab_row.visible = not tree_view
	_scroll.visible = not tree_view
	_tree_row.visible = tree_view
	if panel:
		var size := get_viewport().get_visible_rect().size
		panel.anchor_right = WIDE if tree_view or size.x / size.y < 1.95 else NARROW
	if tree_view:
		tree.refresh()
		_refresh_detail()
		return
	for id in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == category)
	_clear(_list)
	var group := ""
	for id: String in ProgressionCatalog.upgrades:
		var def := ProgressionCatalog.upgrade(id)
		if def.get("category", "") != category:
			continue
		if def.get("group", "") != group:
			group = def.get("group", "")
			_list.add_child(_label(UpgradeConfig.GROUPS[group][0].to_upper(), 0.032, UiTheme.ORANGE))
		_list.add_child(_card(id))
	if _list.get_child_count() == 0:
		_list.add_child(_label("Reservado para mejoras futuras.", 0.034, UiTheme.DIM))


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _card(id: String) -> Control:
	var state := Progression.upgrade_state(id)
	var row := HBoxContainer.new()
	row.name = "card_" + id
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var level := UpgradeText.level(id)
	info.add_child(_label(UpgradeText.name_of(id) + ("  ·  " + level if level != "" else ""), 0.038,
		UiTheme.TEXT if state in ["available", "no_mana", "max"] else UiTheme.DIM))
	info.add_child(_label(UpgradeText.effect(id), 0.03, UiTheme.DIM))
	if state != "not_ready":
		_add_change(info, id)
	if state == "locked":
		for text in UpgradeText.missing(id):
			info.add_child(_label(text, 0.03, UiTheme.AMBER))
	var buy := UiTheme.button(UpgradeText.status(id), ConfirmDialog.buy.bind(self, u, id), Vector2(u * 0.3, u * 0.115))
	buy.name = "buy_" + id
	buy.disabled = state != "available"
	buy.mouse_filter = Control.MOUSE_FILTER_PASS   # deja arrastrar la lista desde el botón
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buy)
	return row


func _refresh_detail() -> void:
	_clear(_detail)
	var id := tree.selected
	if id == "":
		_detail.add_child(_label("Toca una mejora para ver qué hace y qué necesita.", 0.034, UiTheme.TEXT))
		_detail.add_child(_label("Línea continua: requisito obligatorio.", 0.03, UiTheme.DIM))
		_detail.add_child(_label("Línea discontinua: basta con una de ellas.", 0.03, UiTheme.DIM))
		_detail.add_child(_label("Rombo: mejora única. Barras: niveles.", 0.03, UiTheme.DIM))
		return
	_detail.add_child(_label(UpgradeText.name_of(id), 0.04, UiTheme.ORANGE))
	var level := UpgradeText.level(id)
	_detail.add_child(_label(UpgradeText.status(id) + ("  ·  " + level if level != "" else ""), 0.032, UiTheme.TEXT))
	if Progression.upgrade_state(id) in ["available", "no_mana"]:
		var buy := UiTheme.button("COMPRAR", ConfirmDialog.buy.bind(self, u, id), Vector2(0, u * 0.115))
		buy.name = "tree_buy"
		buy.disabled = Progression.upgrade_state(id) != "available"
		buy.mouse_filter = Control.MOUSE_FILTER_PASS
		_detail.add_child(buy)
		if buy.disabled:
			_detail.add_child(_label("Te faltan %d de Maná." % (ProgressionCatalog.price(ProgressionCatalog.upgrade(id), Progression.upgrade_level(id)) - Progression.mana()), 0.03, UiTheme.ORANGE))
	for text in UpgradeText.missing(id):
		_detail.add_child(_label(text, 0.03, UiTheme.AMBER))
	_detail.add_child(_label(UpgradeText.effect(id), 0.03, UiTheme.DIM))
	if Progression.upgrade_state(id) != "not_ready":
		_add_change(_detail, id)
	var go := UiTheme.button("VER EN LA LISTA", show_in_list.bind(id), Vector2(0, u * 0.1))
	go.name = "to_list"
	go.mouse_filter = Control.MOUSE_FILTER_PASS
	_detail.add_child(go)


func _add_change(box: Control, id: String) -> void:
	var text := UpgradeText.change(id)
	if text != "":
		box.add_child(_label(text, 0.03, UiTheme.TEXT))


# ------------------------------------------------------------------ reinicio

## Ventana que explica el reinicio. No cambia nada hasta confirmar.
func _open_reset() -> void:
	close_dialog()
	var r := Progression.reset_summary()
	_dialog = ColorRect.new()
	(_dialog as ColorRect).color = Color(0, 0, 0, 0.75)
	_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	(overlay if overlay else self as Control).add_child(_dialog)
	var box := PanelContainer.new()
	box.name = "box"
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.06
	box.anchor_bottom = 0.94
	var half := minf(u * 0.62, get_viewport().get_visible_rect().size.x * 0.47)
	box.offset_left = -half
	box.offset_right = half
	_dialog.add_child(box)
	var solid := box.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	solid.bg_color.a = 1.0
	box.add_theme_stylebox_override("panel", solid)
	var v := VBoxContainer.new()
	box.add_child(v)
	var title := UiTheme.title("¿REINICIAR LAS MEJORAS?", int(u * 0.045), UiTheme.ORANGE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var s := _make_scroll(v)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", int(u * 0.006))
	s.add_child(rows)
	_line(rows, "Mejoras que se reinician", "%d (%d %s)" % [r["upgrades"], r["levels"], "nivel" if r["levels"] == 1 else "niveles"], UiTheme.TEXT)
	_line(rows, "Maná gastado", str(r["spent"]), UiTheme.TEXT)
	_line(rows, "Maná que recuperas (%d %%)" % roundi(Progression.refund_share * 100.0), str(r["refund"]), UiTheme.AMBER)
	_line(rows, "Maná que pierdes", str(r["lost"]), UiTheme.ORANGE)
	if r["abilities"] > 0:
		_line(rows, "Habilidades que pierdes", str(r["abilities"]), UiTheme.ORANGE)
	rows.add_child(_label("Vuelven a su valor original:", 0.034, UiTheme.DIM))
	for st: Dictionary in r["stats"]:
		_line(rows, UpgradeConfig.STAT_INFO[st["stat"]]["name"], "%s  a  %s" % [UpgradeText.stat_value(st["stat"], st["now"]), UpgradeText.stat_value(st["stat"], st["base"])], UiTheme.TEXT)
	var h := HBoxContainer.new()
	v.add_child(h)
	var no := UiTheme.button("CANCELAR", close_dialog, Vector2(0, u * 0.115))
	no.name = "cancel_reset"
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(no)
	var yes := UiTheme.button("REINICIAR", _confirm_reset, Vector2(0, u * 0.115))
	yes.name = "confirm_reset"
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(yes)


func _line(box: Control, left: String, right: String, color: Color) -> void:
	var h := HBoxContainer.new()
	box.add_child(h)
	var a := _label(left, 0.036, UiTheme.DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := Label.new()
	b.text = right
	b.add_theme_font_size_override("font_size", int(u * 0.036))
	b.add_theme_color_override("font_color", color)
	h.add_child(b)


func _confirm_reset() -> void:
	close_dialog()
	Progression.reset_upgrades()


## Cierra la confirmación sin reiniciar. Devuelve si estaba abierta (para el botón Atrás del móvil).
func close_dialog() -> bool:
	if _dialog == null:
		return false
	_dialog.queue_free()
	_dialog = null
	return true


func _label(text: String, size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(u * size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
