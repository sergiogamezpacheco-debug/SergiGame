class_name ConfirmDialog
extends ColorRect
## Ventana de confirmación de los menús: título, filas de datos, un texto y dos botones. No cambia nada
## hasta confirmar. Se cierra con CANCELAR, tocando fuera no hace nada y Atrás la cierra (close_in).

const GROUP := "menu_overlay"   # nodo del menú encima del que se abre


## Abre la ventana sobre `host`. rows: [[texto, valor, color], ...]. Con `yes` vacío es un aviso con un solo botón.
static func open(host: Control, u: float, title: String, rows: Array, text: String, yes: String, on_yes: Callable) -> ConfirmDialog:
	close_in(host)
	var d := ConfirmDialog.new()
	d.name = "confirm_dialog"
	d.color = Color(0, 0, 0, 0.75)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(d)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = minf(u * 1.15, d.get_viewport_rect().size.x * 0.92)
	center.add_child(box)
	var solid := box.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if solid:
		solid.bg_color.a = 1.0
		box.add_theme_stylebox_override("panel", solid)
	var v := VBoxContainer.new()
	box.add_child(v)
	var t := UiTheme.title(title, int(u * 0.045), UiTheme.ORANGE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	for r: Array in rows:
		var h := HBoxContainer.new()
		v.add_child(h)
		var a := _label(r[0], u * 0.036, UiTheme.DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		var b := _label(r[1], u * 0.036, r[2])
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(b)
	if text != "":
		v.add_child(_label(text, u * 0.034, UiTheme.TEXT))
	var h := HBoxContainer.new()
	v.add_child(h)
	for def: Array in [["CANCELAR" if yes != "" else "ENTENDIDO", "confirm_no", d.close], [yes, "confirm_yes", func() -> void:
			d.close()
			on_yes.call()]]:
		if def[0] == "":
			continue
		var b := UiTheme.button(def[0], def[2], Vector2(0, u * 0.12))
		b.name = def[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	UiTheme.fade_in(d, 0.12)
	return d


## Cierra la que hubiera. Devuelve si estaba abierta.
static func close_in(host: Node) -> bool:
	for c in host.get_children():
		if c is ConfirmDialog:
			(c as ConfirmDialog).close()
			return true
	return false


## Compra una mejora (general o, con `weapon`, de esa arma). Las caras piden confirmación.
static func buy(from: Control, u: float, id: String, weapon := "") -> void:
	var def := ProgressionCatalog.upgrade(id) if weapon == "" else ProgressionCatalog.weapon_upgrade(weapon, id)
	var level := Progression.upgrade_level(id) if weapon == "" else Progression.weapon_upgrade_level(weapon, id)
	var price := ProgressionCatalog.price(def, level)
	var pay := func() -> void:
		if weapon == "":
			Progression.buy_upgrade(id)
		else:
			Progression.buy_weapon_upgrade(weapon, id)
	var host := from.get_tree().get_first_node_in_group(GROUP) as Control
	if price < UpgradeConfig.CONFIRM_FROM or host == null:
		pay.call()
		return
	open(host, u, "¿COMPRAR ESTA MEJORA?", [
		[UpgradeText.name_of(id, weapon), "%d Maná" % price, UiTheme.AMBER],
		["Maná que te queda", str(Progression.mana() - price), UiTheme.TEXT]], "", "COMPRAR", pay)


func close() -> void:
	if get_parent():
		get_parent().remove_child(self)
	queue_free()


static func _label(text: String, size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
