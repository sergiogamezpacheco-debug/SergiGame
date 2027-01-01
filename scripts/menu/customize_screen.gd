class_name CustomizeScreen
extends Control
## Personalización de las armas convencionales: el arma en 3D en el centro (MenuBackground, modo "customize"), sus
## valores a la izquierda, las categorías debajo y los accesorios de la elegida a la derecha.
##
## Se monta sobre las mismas armas que enseña Armamento, con Rifle.attach() y detach(). Lo que se cambia
## queda pendiente hasta GUARDAR, y se guarda solo al cambiar de arma, salir de la pantalla o dejar la
## aplicación. DESHACER vuelve a lo último guardado.
##
## Los accesorios que aún no se tienen se compran aquí con Maná, una sola vez para todas las armas que los admitan
## (precios en ShopConfig.ACCESSORIES).

const GOOD := Color(0.45, 0.9, 0.4)
const BAD := Color(1.0, 0.36, 0.28)
const ICON := "res://assets/ui/accesorios/%s_%s.png"
const SPLIT := 0.655          # donde acaba la zona del arma y empieza el panel de la derecha
const VIEW_LEFT := 0.275
const VIEW := Rect2(VIEW_LEFT, 0.14, SPLIT - VIEW_LEFT, 0.57)
const ZOOM_STEP := 0.2

signal back_requested

var u := 720.0
var bg: MenuBackground
var rifles: Array[Rifle] = []
var rifle: Rifle
var slot := "mira"
var accessory := ""           # el que se está mirando (puede no estar puesto)

var _title: Label
var _gun_name: Button
var _banner: Label
var _slot_buttons := {}
var _save: Button
var _undo: Button
var _clear_all: Button
var _summary: VBoxContainer
var _summary_note: Label
var _cards: HBoxContainer
var _heading: Label
var _detail: VBoxContainer
var _detail_scroll: ScrollContainer
var _equip: Button
var _rows := {}               # filas del resumen: valor -> StatRow
var _cards_of := ""           # arma y categoría de las fichas a la vista, para no rehacerlas en cada cambio
var _gestures: WeaponGestures


## weapons: las armas del menú. Se queda con las que admiten accesorios.
func setup(p_u: float, p_bg: MenuBackground, weapons: Array[Weapon]) -> void:
	# En una tableta 4:3 los huecos son más estrechos: todo un poco más pequeño para que quepa.
	u = minf(p_u, p_bg.get_viewport().get_visible_rect().size.x * 0.5625)
	bg = p_bg
	for w in weapons:
		if w is Rifle and (w as Rifle).customizable():
			rifles.append(w)
	rifle = rifles[0]
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gestures = WeaponGestures.new(bg, VIEW)
	add_child(_gestures)
	_build_top()
	_build_summary()
	_build_view_buttons()
	_build_slots()
	_build_parts()


func _place(c: Control, left: float, top: float, right: float, bottom: float) -> void:
	c.anchor_left = left
	c.anchor_top = top
	c.anchor_right = right
	c.anchor_bottom = bottom
	add_child(c)


func _label(text: String, size := 0.032, color := UiTheme.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(u * size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, id: String, on_press: Callable, height: float, font := 0.034) -> Button:
	var b := UiTheme.button(text, on_press, Vector2(0, u * height))
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", int(u * font))
	return b


func _build_top() -> void:
	var h := HBoxContainer.new()
	_place(h, 0.03, 0.03, SPLIT, 0.13)
	h.add_child(_button("‹ VOLVER", "back", func() -> void: back_requested.emit(), 0.1))
	for def: Array in [["‹", "gun_prev", -1], ["", "gun_name", 1], ["›", "gun_next", 1]]:
		var b := _button(def[0], def[1], step_rifle.bind(def[2]), 0.1, 0.034 if def[0] == "" else 0.055)
		b.size_flags_stretch_ratio = 2.6 if def[0] == "" else 0.5
		b.clip_text = def[0] == ""
		h.add_child(b)
		if def[0] == "":
			_gun_name = b
	_save = _button("GUARDAR", "save", save, 0.1)
	_save.size_flags_stretch_ratio = 1.25
	h.add_child(_save)


func _build_summary() -> void:
	var p := PanelContainer.new()
	_place(p, 0.03, 0.155, VIEW_LEFT, 0.8)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = int(u * 0.02)
	p.add_child(sc)
	var v := _padded(sc)
	v.add_theme_constant_override("separation", int(u * 0.004))
	_title = UiTheme.title("", int(u * 0.042), UiTheme.ORANGE)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # un nombre largo no ensancha el panel
	v.add_child(_title)
	_summary = VBoxContainer.new()
	_summary.add_theme_constant_override("separation", int(u * 0.004))
	v.add_child(_summary)
	_summary_note = _label("", 0.024, UiTheme.DIM)
	_summary.add_child(_summary_note)
	for k: String in RifleStatText.SUMMARY + RifleStatText.SIGHT_SUMMARY:
		_rows[k] = StatRow.new(k, u)
		_summary.add_child(_rows[k])


## Columna dentro de un desplazable, sin que la barra toque los números.
func _padded(scroll: ScrollContainer) -> VBoxContainer:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", int(u * 0.015))
	scroll.add_child(m)
	var v := VBoxContainer.new()
	m.add_child(v)
	return v


func _build_view_buttons() -> void:
	var hint := _label("Arrastra para girar. Pellizca para acercar.", 0.026, UiTheme.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(hint, VIEW_LEFT, 0.155, SPLIT, 0.2)
	var h := HBoxContainer.new()
	_place(h, VIEW_LEFT + 0.01, 0.72, SPLIT - 0.01, 0.8)
	for def: Array in [["−", "zoom_out", -ZOOM_STEP], ["+", "zoom_in", ZOOM_STEP]]:
		var b := _button(def[0], def[1], _zoom_by.bind(def[2]), 0.08, 0.045)
		b.size_flags_stretch_ratio = 0.4
		b.clip_text = false
		h.add_child(b)
	_undo = _button("DESHACER", "undo", undo, 0.08, 0.028)
	_undo.clip_text = false
	h.add_child(_undo)
	_clear_all = _button("QUITAR TODO", "clear_all", remove_all, 0.08, 0.028)
	_clear_all.size_flags_stretch_ratio = 1.2
	h.add_child(_clear_all)
	_banner = UiTheme.title("", int(u * 0.045), GOOD)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", int(u * 0.012))
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_place(_banner, VIEW_LEFT, 0.63, SPLIT, 0.7)


func _build_slots() -> void:
	var h := HBoxContainer.new()
	_place(h, 0.03, 0.825, SPLIT, 0.97)
	for s: String in RifleConfig.SLOTS:
		if rifles.all(func(r: Rifle) -> bool: return AccessoryConfig.options(r.rifle, s).is_empty()):
			continue
		var b := _button("", "slot_" + s, select_slot.bind(s), 0.14)
		b.toggle_mode = true
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		for def: Array in [["slot_name", 0.031, UiTheme.TEXT], ["slot_piece", 0.025, UiTheme.DIM]]:
			var l := _label((RifleConfig.SLOTS[s] as String).to_upper(), def[1], def[2])
			l.name = def[0]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			v.add_child(l)
		_slot_buttons[s] = b
		h.add_child(b)


func _build_parts() -> void:
	var p := PanelContainer.new()
	_place(p, SPLIT + 0.01, 0.03, 0.97, 0.97)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(u * 0.012))
	p.add_child(v)
	_heading = UiTheme.title("", int(u * 0.038), UiTheme.ORANGE)
	v.add_child(_heading)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", int(u * 0.012))
	v.add_child(_cards)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.scroll_deadzone = int(u * 0.02)
	v.add_child(_detail_scroll)
	_detail = _padded(_detail_scroll)
	_detail.add_theme_constant_override("separation", int(u * 0.01))
	_equip = _button("", "equip", toggle_equipped, 0.1, 0.04)
	v.add_child(_equip)


# ------------------------------------------------------------------ abrir, elegir y montar

func open(r: Rifle) -> void:
	rifle = r
	_gestures.reset()
	bg.reset_view()
	_show_rifle()


## Al salir se guarda lo pendiente.
func close() -> void:
	save()
	_gestures.reset()


func select_rifle(r: Rifle) -> void:
	if r != rifle:
		save()
		rifle = r
	_show_rifle()


## Pasa al arma siguiente (1) o a la anterior (-1).
func step_rifle(by: int) -> void:
	select_rifle(rifles[posmod(rifles.find(rifle) + by, rifles.size())])


func _show_rifle() -> void:
	RifleModel.prepare_accessories(rifle.rifle)   # se carga una vez: después cambiar piezas no da tirones
	bg.show_weapon(rifle)
	_title.text = rifle.display_name.to_upper()
	_gun_name.text = "%s  ·  %d/%d" % [rifle.display_name.to_upper(), rifles.find(rifle) + 1, rifles.size()]
	_summary_note.text = "De fábrica  ›  ahora" + (" (en automático)" if "auto" in rifle.modes else "")
	var first := ""
	for s: String in _slot_buttons:
		var fits := not AccessoryConfig.options(rifle.rifle, s).is_empty()
		(_slot_buttons[s] as Button).visible = fits
		if fits and first == "":
			first = s
	select_slot(slot if (_slot_buttons[slot] as Button).visible else first)


func select_slot(s: String) -> void:
	slot = s
	var options := AccessoryConfig.options(rifle.rifle, slot)
	accessory = rifle.attachments.get(slot, options[0] if not options.is_empty() else "")
	_detail_scroll.scroll_vertical = 0
	refresh()


func select_accessory(id: String) -> void:
	accessory = id
	_detail_scroll.scroll_vertical = 0
	refresh()


## El botón grande: comprar el accesorio, ponerlo o quitarlo.
func toggle_equipped() -> void:
	if not Progression.item_owned("accessories", accessory):
		_ask()
		return
	var alone: bool = rifle.attachments.get(slot, accessory) == accessory
	if rifle.attachments.get(slot, "") == accessory:
		rifle.detach(slot)
	else:
		rifle.attach(accessory)
	if alone and slot != "mira":
		# La ficha de la pieza dice lo mismo que antes: solo cambia el botón.
		_refresh_fit()
		_refresh_equip()
	else:
		refresh()


func _ask() -> void:
	var cost := ShopConfig.price("accessories", accessory)
	var title: String = AccessoryConfig.LIST[accessory]["name"]
	var host := get_tree().get_first_node_in_group(ConfirmDialog.GROUP) as Control
	if Progression.mana() < cost:
		ConfirmDialog.open(host, u, "NO TIENES SUFICIENTE MANÁ", [
			[title, "%d Maná" % cost, UiTheme.AMBER],
			["Tienes", str(Progression.mana()), UiTheme.TEXT],
			["Te faltan", str(cost - Progression.mana()), BAD]],
			"Consigue más venciendo enemigos y jefes, y explorando los niveles.", "", Callable())
		return
	ConfirmDialog.open(host, u, "¿COMPRAR ESTE ACCESORIO?", [
		[title, "%d Maná" % cost, UiTheme.AMBER],
		["Maná que te queda", str(Progression.mana() - cost), UiTheme.TEXT]],
		"Vale para todas las armas que lo admiten." + (" El precio es provisional." if ShopConfig.PROVISIONAL else ""), "COMPRAR", _pay.bind(accessory))


## Lo recién comprado se pone en el arma.
func _pay(id: String) -> void:
	if not Progression.buy_item("accessories", id):
		return
	Sfx.play("parry", 0.8, -4.0)
	if AccessoryConfig.fits(id, rifle.rifle):
		rifle.attach(id)
	refresh()
	_banner.text = "¡COMPRADO!"
	_banner.modulate.a = 1.0
	_banner.visible = true
	var tw := _banner.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)


func remove_all() -> void:
	rifle.detach_all()
	refresh()


# ------------------------------------------------------------------ guardado

func pending() -> bool:
	return rifle.attachments != Settings.loadout(rifle.id)


func save() -> void:
	if pending():
		Settings.set_loadout(rifle.id, rifle.attachments)
	_refresh_buttons()


func undo() -> void:
	rifle.set_attachments(Settings.loadout(rifle.id))
	select_slot(slot)


## Android puede cerrar la aplicación en segundo plano sin avisar más: se escribe en el momento.
func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and is_visible_in_tree() and rifle and pending():
		save()
		Settings.save_settings()


# ------------------------------------------------------------------ dibujar

func refresh() -> void:
	_refresh_fit()
	_refresh_equip()
	_refresh_detail()


## Lo que depende de las piezas puestas.
func _refresh_fit() -> void:
	bg.fit_weapon()
	_refresh_buttons()
	_refresh_summary()
	_refresh_cards()


func _refresh_equip() -> void:
	_equip.visible = accessory != ""
	if accessory != "" and not Progression.item_owned("accessories", accessory):
		_equip.text = "COMPRAR · %d MANÁ" % ShopConfig.price("accessories", accessory)
	else:
		_equip.text = "RETIRAR" if rifle.attachments.get(slot, "") == accessory else "EQUIPAR"


func _refresh_buttons() -> void:
	var p := pending()
	_save.disabled = not p
	_save.text = "GUARDAR" if p else "GUARDADO"
	_undo.disabled = not p
	_clear_all.disabled = rifle.attachments.is_empty()
	for s: String in _slot_buttons:
		var b: Button = _slot_buttons[s]
		b.set_pressed_no_signal(s == slot)
		var piece: Label = b.find_child("slot_piece", true, false)
		var on: bool = rifle.attachments.has(s)
		piece.text = AccessoryConfig.LIST[rifle.attachments[s]]["name"] if on else "De fábrica"
		piece.add_theme_color_override("font_color", UiTheme.AMBER if on else UiTheme.DIM)


func _refresh_summary() -> void:
	for k: String in _rows:
		var row: StatRow = _rows[k]
		row.visible = RifleConfig.uses(rifle.rifle, k) and (k in RifleStatText.SUMMARY or rifle.attachments.has("mira"))
		row.gun = rifle.rifle
		row.show_change(RifleConfig.value(rifle.rifle, k, "auto"), RifleConfig.value(rifle.rifle, k, "auto", rifle.attachments))


func _refresh_cards() -> void:
	if _cards_of != rifle.id + slot:
		_cards_of = rifle.id + slot
		_heading.text = (RifleConfig.SLOTS[slot] as String).to_upper()
		_empty(_cards)
		for id: String in AccessoryConfig.options(rifle.rifle, slot):
			_cards.add_child(_card(id))
	for b: Button in _cards.get_children():
		var id: String = b.get_meta("accessory")
		b.set_pressed_no_signal(id == accessory)
		(b.find_child("state", true, false) as Label).text = _card_state(id)
		(b.find_child("picture", true, false) as Control).modulate = Color.WHITE if Progression.item_owned("accessories", id) or id == accessory else Color(0.62, 0.58, 0.58)


func _card_state(id: String) -> String:
	if rifle.attachments.get(slot, "") == id:
		return "PUESTO"
	return "" if Progression.item_owned("accessories", id) else "%d Maná" % ShopConfig.price("accessories", id)


func _card(id: String) -> Button:
	var b := _button("", "part_" + id, select_accessory.bind(id), 0.2)
	b.set_meta("accessory", id)
	b.toggle_mode = true
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(u * 0.008))
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := TextureRect.new()
	pic.name = "picture"
	pic.texture = _icon(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	for def: Array in [["short_name", _short_name(id), UiTheme.TEXT], ["state", "", UiTheme.AMBER]]:
		var l := _label(def[1], 0.025, def[2])
		l.name = def[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	return b


## En la ficha pequeña sobra repetir la categoría: "Culata ligera" es "Ligera".
func _short_name(id: String) -> String:
	var n := (AccessoryConfig.LIST[id]["name"] as String).trim_prefix(str(RifleConfig.SLOTS[slot]) + " ")
	return n.left(1).to_upper() + n.substr(1)


func _icon(id: String) -> Texture2D:
	for of: String in [rifle.rifle, RifleModel.library(rifle.rifle), "comun"]:
		var path := ICON % [of, id]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _refresh_detail() -> void:
	_empty(_detail)
	if accessory == "":
		_detail.add_child(_label("Esta arma no admite accesorios aquí.", 0.03, UiTheme.DIM))
		return
	var a: Dictionary = AccessoryConfig.LIST[accessory]
	var now: String = rifle.attachments.get(slot, "")
	_detail.add_child(_wrapped((a["name"] as String), 0.044, UiTheme.TEXT))
	_detail.add_child(_wrapped(a["text"], 0.031, UiTheme.DIM))
	if not Progression.item_owned("accessories", accessory):
		_detail.add_child(_wrapped("Tienes %d Maná. Se compra una vez y vale para todas las armas que lo admiten." % Progression.mana(), 0.028, UiTheme.AMBER))
	if now != "" and now != accessory:
		_detail.add_child(_wrapped("Sustituye a: " + str(AccessoryConfig.LIST[now]["name"]), 0.028, UiTheme.AMBER))
	for t: String in a["pros"]:
		_detail.add_child(_wrapped("+  " + t, 0.031, GOOD))
	for t: String in a["cons"]:
		_detail.add_child(_wrapped("−  " + t, 0.031, BAD))
	var keys := RifleStatText.changed_by(accessory, rifle.rifle)
	_detail.add_child(_label("ESTADÍSTICAS QUE MODIFICA", 0.028, UiTheme.ORANGE))
	if keys.is_empty():
		_detail.add_child(_wrapped("Ninguna: solo cambia el aspecto." if a.get("cosmetic", false) else "Ninguna: es la pieza de fábrica.", 0.03, UiTheme.DIM))
		return
	var sight_only := false
	for k: String in keys:
		var row := StatRow.new(k, u)
		row.gun = rifle.rifle
		row.show_change(RifleConfig.value(rifle.rifle, k, "auto"), RifleConfig.value(rifle.rifle, k, "auto", {slot: accessory}))
		_detail.add_child(row)
		sight_only = sight_only or RifleStatText.DEFS[k].get("sight", false)
	if sight_only and slot != "mira" and not rifle.attachments.has("mira"):
		_detail.add_child(_wrapped("Lo de subir el arma al ojo solo cuenta con una mira puesta.", 0.027, UiTheme.DIM))


func _wrapped(text: String, size: float, color: Color) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _zoom_by(step: float) -> void:
	bg.zoom_weapon(bg.weapon_zoom + step)


## Un valor: nombre, "antes › ahora" en verde o rojo, y su barra.
class StatRow extends VBoxContainer:
	var key := ""
	var gun := "":
		set(v):
			gun = v
			_name.text = RifleStatText.title(key, gun)
	var _name: Label
	var _value: Label
	var _bar := CompareBar.new()

	func _init(p_key: String, u: float) -> void:
		key = p_key
		name = "stat_" + key
		add_theme_constant_override("separation", 0)
		var h := HBoxContainer.new()
		add_child(h)
		var n := Label.new()
		_name = n
		n.text = RifleStatText.DEFS[key]["name"]
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_value = Label.new()
		_value.name = "value"
		for l: Label in [n, _value]:
			l.add_theme_font_size_override("font_size", int(u * 0.026))
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(l)
		_bar.custom_minimum_size.y = u * 0.012
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bar)

	func show_change(before: float, after: float) -> void:
		var text := RifleStatText.change(key, before, after)
		_value.text = text
		_value.add_theme_color_override("font_color", [UiTheme.DIM, GOOD, BAD][RifleStatText.verdict(key, before, after)])
		_bar.before = RifleStatText.bar(key, before, gun)
		_bar.after = RifleStatText.bar(key, after, gun)
		_bar.queue_redraw()


## Barra que compara: el valor de fábrica con una marca blanca y lo ganado o perdido en color.
class CompareBar extends Control:
	var before := 0.5
	var after := 0.5

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.07, 0.05))
		draw_rect(Rect2(0, 0, size.x * minf(before, after), size.y), UiTheme.ORANGE)
		if not is_equal_approx(before, after):
			draw_rect(Rect2(size.x * minf(before, after), 0, size.x * absf(after - before), size.y), GOOD if after > before else BAD)
			draw_rect(Rect2(size.x * before - 1.0, 0, 2.0, size.y), Color.WHITE)
