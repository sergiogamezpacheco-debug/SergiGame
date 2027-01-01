class_name ShopScreen
extends Control
## TIENDA: armas normales, armas legendarias y cosméticos, con una sola moneda (el Maná). El artículo elegido se ve
## en 3D (MenuBackground, modo "shop"), sus compañeros de sección debajo y su ficha a la derecha.
## Qué se vende y a cuánto está en ShopConfig; comprar y guardar, en Progression (buy_item).

signal back_requested
## Ir a la ficha de un arma en Armamento.
signal weapon_requested(id: String)

const TABS := [["normal", "ARMAS NORMALES"], ["legendary", "ARMAS LEGENDARIAS"], ["cosmetics", "COSMÉTICOS"]]
const HINTS := {
	"normal": "Armas convencionales. Admiten accesorios: se compran y se ponen en PERSONALIZAR.",
	"legendary": "Armas únicas, con ataques propios.",
	"cosmetics": "Solo cambian el aspecto. No dan ventaja en combate.",
}
const VIEW := Rect2(0.03, 0.27, 0.575, 0.42)
const OWNED := Color(0.45, 0.9, 0.4)
const LOCKED := Color(1.0, 0.4, 0.3)

var u := 720.0
var bg: MenuBackground
var weapons: Array[Weapon] = []
var tab := "normal"
var item := ""                # arma o cosmético elegido

var _chosen := {}             # último elegido de cada sección
var _tabs := {}
var _title: Label
var _hint: Label
var _row: HBoxContainer
var _row_scroll: ScrollContainer
var _name: Label
var _state: Label
var _detail: VBoxContainer
var _scroll: ScrollContainer
var _price: Label
var _action: Button
var _second: Button
var _gestures: WeaponGestures
var _banner: Label


func setup(p_u: float, p_bg: MenuBackground, p_weapons: Array[Weapon]) -> void:
	u = minf(p_u, p_bg.get_viewport().get_visible_rect().size.x * 0.5625)
	bg = p_bg
	weapons = p_weapons
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gestures = WeaponGestures.new(bg, VIEW)
	add_child(_gestures)
	_build_top(p_u)
	_build_row()
	_build_card()
	Progression.shop_changed.connect(_on_changed)
	Progression.mana_changed.connect(func(_t: int, _d: int) -> void: _on_changed())


func _place(c: Control, left: float, top: float, right: float, bottom: float) -> void:
	c.anchor_left = left
	c.anchor_top = top
	c.anchor_right = right
	c.anchor_bottom = bottom
	add_child(c)


func _label(text: String, size: float, color := UiTheme.TEXT) -> Label:
	var l := ConfirmDialog._label(text, u * size, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, id: String, on_press: Callable, height: float, font: float) -> Button:
	var b := UiTheme.button(text, on_press, Vector2(0, u * height))
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", int(u * font))
	return b


func _build_top(p_u: float) -> void:
	var h := HBoxContainer.new()
	_place(h, 0.03, 0.03, 0.97, 0.13)
	h.offset_right = -p_u * 0.32      # el contador de Maná, siempre a la vista
	var back := _button("‹ VOLVER", "back", func() -> void: back_requested.emit(), 0.1, 0.034)
	back.size_flags_stretch_ratio = 0.6
	h.add_child(back)
	for t: Array in TABS:
		var b := _button(t[1], "tab_" + t[0], show_tab.bind(t[0]), 0.1, 0.029)
		b.toggle_mode = true
		_tabs[t[0]] = b
		h.add_child(b)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(v, 0.03, 0.155, 0.6, 0.26)
	_title = UiTheme.title("", int(u * 0.044), UiTheme.ORANGE)
	v.add_child(_title)
	_hint = _label("", 0.029, UiTheme.DIM)
	v.add_child(_hint)
	_banner = UiTheme.title("", int(u * 0.05), OWNED)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", int(u * 0.012))
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_place(_banner, VIEW.position.x, 0.6, VIEW.end.x, 0.68)


func _build_row() -> void:
	_row_scroll = ScrollContainer.new()
	_row_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_row_scroll.scroll_deadzone = int(u * 0.02)
	_place(_row_scroll, 0.03, 0.735, 0.605, 0.97)
	_row = HBoxContainer.new()
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row_scroll.add_child(_row)


func _build_card() -> void:
	var p := PanelContainer.new()
	_place(p, 0.62, 0.155, 0.97, 0.97)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(u * 0.012))
	p.add_child(v)
	_name = UiTheme.title("", int(u * 0.044))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_name)
	_state = _label("", 0.03)
	_state.name = "state"
	v.add_child(_state)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = int(u * 0.02)
	v.add_child(_scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", int(u * 0.015))
	_scroll.add_child(m)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", int(u * 0.012))
	m.add_child(_detail)
	_price = _label("", 0.03, UiTheme.AMBER)
	_price.name = "price"
	v.add_child(_price)
	_action = _button("", "action", act, 0.11, 0.04)
	v.add_child(_action)
	_second = _button("VER EN ARMAMENTO", "to_arsenal", func() -> void: weapon_requested.emit(_weapon_id()), 0.085, 0.032)
	v.add_child(_second)


# ------------------------------------------------------------------ abrir y elegir

func open() -> void:
	_gestures.reset()
	show_tab(tab)


## Al salir, los fusiles vuelven a llevar lo que tienen puesto de verdad.
func close() -> void:
	_gestures.reset()
	_wear_real()


## Abre la tienda en un artículo concreto.
func focus(id: String) -> void:
	tab = "cosmetics" if ShopConfig.cosmetics().has(id) else _tab_of(id)
	_chosen[tab] = id


static func _tab_of(weapon: String) -> String:
	return "normal" if weapon in WeaponRegistry.CONVENTIONAL else "legendary"


func items(of: String) -> Array:
	if of == "cosmetics":
		return ShopConfig.cosmetics().keys()
	return WeaponRegistry.ids().filter(func(id: String) -> bool: return _tab_of(id) == of)


func show_tab(id: String) -> void:
	tab = id
	for t: String in _tabs:
		(_tabs[t] as Button).set_pressed_no_signal(t == tab)
	_title.text = TABS.filter(func(t: Array) -> bool: return t[0] == tab)[0][1]
	_hint.text = HINTS[tab]
	var ids := items(tab)
	_empty(_row)
	for i: String in ids:
		_row.add_child(_tile(i))
	_row_scroll.scroll_horizontal = 0
	UiTheme.fade_in(_row_scroll, 0.18)
	select(_chosen.get(tab, ids[0] if not ids.is_empty() else ""))


func select(id: String) -> void:
	item = id
	_chosen[tab] = id
	_scroll.scroll_vertical = 0
	_banner.visible = false
	_wear_real()
	var w := _weapon()
	if w is Rifle and tab == "cosmetics":
		(w as Rifle).set_skin(id)      # se prueba a la vista, aunque no se tenga
	if _weapon_id() == "personaje":
		bg.show_character(ProtagonistMesh.look_of(id))
	elif bg.shown() != w or w == null:
		bg.show_weapon(w)
	if not _gestures.used:
		bg.reset_view()
	bg.accent = w.color if w else UiTheme.ORANGE
	refresh()
	_reveal.call_deferred(id)


func _reveal(id: String) -> void:
	# La fila acaba de llenarse: hasta que no se coloca, no sabe dónde queda cada ficha.
	await get_tree().process_frame
	if item != id:
		return
	var tile := _row.find_child("item_" + id, false, false) as Control
	if tile:
		_row_scroll.ensure_control_visible(tile)


func _wear_real() -> void:
	for w in weapons:
		if w is Rifle and (w as Rifle).skin != Progression.cosmetic_on(w.id):
			(w as Rifle).set_skin(Progression.cosmetic_on(w.id))


func _kind() -> String:
	return "cosmetics" if tab == "cosmetics" else "weapons"


func _weapon_id() -> String:
	return ShopConfig.cosmetic(item).get("target", "") if tab == "cosmetics" else item


func _weapon() -> Weapon:
	for w in weapons:
		if w.id == _weapon_id():
			return w
	return null


# ------------------------------------------------------------------ comprar y equipar

## El botón grande: comprar o, con un cosmético comprado, ponerlo y quitarlo.
func act() -> void:
	match Progression.item_state(_kind(), item):
		"available":
			_ask()
		"no_mana":
			var cost := ShopConfig.price(_kind(), item)
			ConfirmDialog.open(_host(), u, "NO TIENES SUFICIENTE MANÁ", [
				[_item_name(), "%d Maná" % cost, UiTheme.AMBER],
				["Tienes", str(Progression.mana()), UiTheme.TEXT],
				["Te faltan", str(cost - Progression.mana()), LOCKED]],
				"Consigue más venciendo enemigos y jefes, y explorando los niveles.", "", Callable())
		"owned":
			if tab == "cosmetics":
				var target := _weapon_id()
				Progression.equip_cosmetic(target, "" if Progression.cosmetic_on(target) == item else item)


func _ask() -> void:
	var cost := ShopConfig.price(_kind(), item)
	ConfirmDialog.open(_host(), u, "¿COMPRAR ESTE COSMÉTICO?" if tab == "cosmetics" else "¿COMPRAR ESTA ARMA?", [
		[_item_name(), "%d Maná" % cost, UiTheme.AMBER],
		["Maná que te queda", str(Progression.mana() - cost), UiTheme.TEXT]],
		"El precio es provisional. La compra se conserva aunque empieces otra partida." if ShopConfig.PROVISIONAL else "", "COMPRAR", _pay.bind(_kind(), item))


func _pay(kind: String, id: String) -> void:
	if not Progression.buy_item(kind, id):
		return
	Sfx.play("parry", 0.8, -4.0)
	_banner.text = "¡COMPRADO!" if kind == "cosmetics" else "¡ARMA DESBLOQUEADA!"
	_banner.modulate.a = 1.0
	_banner.visible = true
	var tw := _banner.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)


func _host() -> Control:
	return get_tree().get_first_node_in_group(ConfirmDialog.GROUP) as Control


func _item_name() -> String:
	if tab == "cosmetics":
		return ShopConfig.cosmetic(item).get("name", "")
	var w := _weapon()
	return w.display_name if w else ""


# ------------------------------------------------------------------ dibujar

func _on_changed() -> void:
	if is_visible_in_tree():
		refresh()


func refresh() -> void:
	for t: Control in _row.get_children():
		_paint_tile(t)
	_empty(_detail)
	var w := _weapon()
	var state := Progression.item_state(_kind(), item)
	_action.visible = false
	_second.visible = false
	_price.visible = false
	_state.visible = item != ""
	if item == "":
		_name.text = "PRÓXIMAMENTE"
		_detail.add_child(_label("Todavía no hay artículos en esta sección.", 0.032, UiTheme.DIM))
		return
	_name.text = _item_name().to_upper()
	_name.add_theme_color_override("font_color", w.color if w else UiTheme.TEXT)
	var status := _status(item)
	_state.text = status[0]
	_state.add_theme_color_override("font_color", status[1])
	if tab == "cosmetics":
		_cosmetic_detail(w, state)
	else:
		_weapon_detail(w, state)
	var cost := ShopConfig.price(_kind(), item)
	if state in ["available", "no_mana"]:
		_price.visible = true
		_price.text = "Precio: %d Maná%s" % [cost, " (provisional)" if ShopConfig.PROVISIONAL else ""]
		if state == "no_mana":
			_price.text += "\nTe faltan %d" % (cost - Progression.mana())
		_price.add_theme_color_override("font_color", UiTheme.AMBER if state == "available" else LOCKED)
		_action.visible = true
		_action.text = "COMPRAR"


func _weapon_detail(w: Weapon, state: String) -> void:
	if w.slot != "":
		var l := _label("ARMA " + w.slot.to_upper(), 0.031, UiTheme.AMBER)
		l.name = "slot"
		_detail.add_child(l)
	_detail.add_child(_label(w.description, 0.032, UiTheme.DIM))
	var boss := RewardConfig.boss_of_weapon(w.id)
	if boss != "" and state != "owned":
		var how := "Se gana al vencer a un jefe de la campaña (%s)" % RewardConfig.bosses[boss]["name"]
		var l := _label(how + (", o se compra aquí con Maná." if state != "not_sold" else "."), 0.031, UiTheme.AMBER)
		l.name = "condition"
		_detail.add_child(l)
	_detail.add_child(_label("CARACTERÍSTICAS ESPECIALES" if tab == "legendary" else "ESTADÍSTICAS", 0.029, UiTheme.ORANGE))
	for st: Array in w.stats():
		_detail.add_child(MainMenu.stat_row(st, u * 0.9))
	_second.visible = state == "owned"


func _cosmetic_detail(w: Weapon, state: String) -> void:
	var def := ShopConfig.cosmetic(item)
	_detail.add_child(_label("%s  ·  %s" % [ShopConfig.KINDS.get(def["kind"], ""), w.display_name if w else "Esquirla"], 0.031, UiTheme.AMBER))
	_detail.add_child(_label(def["text"], 0.032, UiTheme.DIM))
	_detail.add_child(_label("Solo cambia el aspecto %s." % ("del arma" if w else "del personaje"), 0.03, UiTheme.DIM))
	if w and not Progression.weapon_unlocked(w.id):
		_detail.add_child(_label("Todavía no tienes esta arma. Puedes comprarlo ya: se verá cuando la consigas.", 0.03, UiTheme.AMBER))
	if state == "owned":
		_action.visible = true
		_action.text = "RETIRAR" if Progression.cosmetic_on(_weapon_id()) == item else "EQUIPAR"


## Estado de un artículo para el jugador: [texto, color].
func _status(id: String) -> Array:
	if tab == "cosmetics":
		if not Progression.bought("cosmetics", id):
			return ["DISPONIBLE", UiTheme.AMBER]
		return ["PUESTO", OWNED] if Progression.cosmetic_on(ShopConfig.cosmetic(id)["target"]) == id else ["COMPRADO", OWNED]
	if Progression.weapon_unlocked(id):
		if Progression.bought("weapons", id):
			return ["COMPRADA" if Progression.paid("weapons", id) > 0 else "YA ERA TUYA", OWNED]
		return ["GANADA" if RewardConfig.boss_of_weapon(id) != "" else "DE SERIE", OWNED]
	return ["BLOQUEADA", LOCKED] if RewardConfig.boss_of_weapon(id) != "" else ["DISPONIBLE", UiTheme.AMBER]


func _tile(id: String) -> Button:
	var b := _button("", "item_" + id, select.bind(id), 0.19, 0.03)
	b.set_meta("item", id)
	b.toggle_mode = true
	b.custom_minimum_size.x = u * 0.3
	b.size_flags_horizontal = Control.SIZE_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS      # deja arrastrar la fila desde la ficha
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(u * 0.01))
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var def := ShopConfig.cosmetic(id)
	var title: String = def.get("name", id)
	var icon: Control
	if def.has("icon"):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(def["icon"][0])
		atlas.region = def["icon"][1]
		var pic := TextureRect.new()
		pic.texture = atlas
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon = pic
	else:
		var shape := MainMenu.WeaponIcon.new()
		shape.fill = 0.3
		for w in weapons:
			if w.id == def.get("target", id):
				shape.weapon = w
				title = def.get("name", w.display_name)
		icon = shape
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)
	for l: Label in [_label(title, 0.028), _label("", 0.025)]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	(v.get_child(2) as Label).name = "tile_state"
	return b


func _paint_tile(b: Button) -> void:
	var id: String = b.get_meta("item")
	b.set_pressed_no_signal(id == item)
	var status := _status(id)
	var l := b.find_child("tile_state", true, false) as Label
	var owned := Progression.item_owned(_kind(), id)
	var cost := ShopConfig.price(_kind(), id)
	l.text = status[0] if owned or cost < 0 else "%d Maná" % cost
	l.add_theme_color_override("font_color", status[1] if owned or cost < 0 else (UiTheme.AMBER if Progression.mana() >= cost else LOCKED))
	(l.get_parent().get_child(0) as Control).modulate = Color.WHITE if owned or id == item else Color(0.6, 0.55, 0.55)


func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
