class_name UpgradesScreen
extends VBoxContainer
## Pantalla PROVISIONAL del árbol general, para comprar y probar las mejoras. El diseño definitivo es
## de la fase 7. Solo muestra lo que dice Progression: ninguna regla de compra está aquí.

const BOSSES := {"samurai": "vence al Samurái infernal", "guardian": "vence al Guardián Serpentino"}

var u := 720.0
var category := "survival"
var _tabs := {}
var _list: VBoxContainer
var _reset: Button
var _confirming := false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	add_child(top)
	var counter := ManaCounter.new()
	counter.set_unit(u)
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(counter)
	if UpgradeConfig.TEST_MANA > 0:
		var test := UiTheme.button("+%d (PRUEBA)" % UpgradeConfig.TEST_MANA, func() -> void: Progression.add_mana(UpgradeConfig.TEST_MANA), Vector2(0, u * 0.075))
		test.name = "test_mana"
		top.add_child(test)
	_reset = UiTheme.button("", _on_reset, Vector2(0, u * 0.075))
	_reset.name = "reset"
	top.add_child(_reset)
	var row := HFlowContainer.new()
	add_child(row)
	for id: String in UpgradeConfig.CATEGORIES:
		var b := UiTheme.button(UpgradeConfig.CATEGORIES[id], show_category.bind(id), Vector2(0, u * 0.07))
		b.add_theme_font_size_override("font_size", int(u * 0.03))
		b.name = "cat_" + id
		b.toggle_mode = true
		row.add_child(b)
		_tabs[id] = b
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	# Una compra cambia el Maná y el nivel: se redibuja una sola vez, al final del fotograma.
	Progression.mana_changed.connect(func(_t: int, _d: int) -> void: _queue_refresh())
	Progression.upgrades_changed.connect(_queue_refresh)


var _queued := false


func _queue_refresh() -> void:
	if not _queued and is_visible_in_tree():
		_queued = true
		refresh.call_deferred()


func show_category(id: String) -> void:
	category = id
	refresh()


func refresh() -> void:
	_queued = false
	_confirming = false
	for id in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == category)
	_reset.text = "REINICIAR"
	_reset.disabled = Progression.spent_on_upgrades() == 0
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for id: String in ProgressionCatalog.upgrades:
		if ProgressionCatalog.upgrade(id).get("category", "") == category:
			_list.add_child(_card(id))
	if _list.get_child_count() == 0:
		_list.add_child(_label("Reservado para mejoras futuras.", 0.034, UiTheme.DIM))


## Reiniciar pide confirmar: el segundo toque lo hace.
func _on_reset() -> void:
	if _confirming:
		Progression.reset_upgrades()
		return
	_confirming = true
	_reset.text = "¿SEGURO? RECUPERAS %d" % Progression.upgrades_refund()


func _card(id: String) -> Control:
	var def := ProgressionCatalog.upgrade(id)
	var level := Progression.upgrade_level(id)
	var most := ProgressionCatalog.max_level(def)
	var state := Progression.upgrade_state(id)
	var row := HBoxContainer.new()
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var title: String = def["name"]
	if most == 1:
		title += "  ·  única"
	elif most > 1:
		title += "  ·  nivel %d de %d" % [level, most]
	info.add_child(_label(title, 0.038, UiTheme.TEXT if state in ["available", "no_mana", "max"] else UiTheme.DIM))
	info.add_child(_label(def["text"] + ("  " + _step(def) if most > 0 else ""), 0.03, UiTheme.DIM))
	if state == "locked":
		info.add_child(_label("Necesitas: " + _requirements(id), 0.03, UiTheme.AMBER))
	var text := ""
	match state:
		"max": text = "COMPRADA" if most == 1 else "MÁXIMO"
		"not_ready": text = "PRÓXIMAMENTE"
		"locked": text = "BLOQUEADA"
		_: text = "%d MANÁ" % ProgressionCatalog.price(def, level)
	var buy := UiTheme.button(text, func() -> void: Progression.buy_upgrade(id), Vector2(u * 0.3, u * 0.1))
	buy.name = "buy_" + id
	buy.disabled = state != "available"
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buy)
	return row


## Lo que sube cada nivel: "+10", "+3 %", "+1,5 m/s".
func _step(def: Dictionary) -> String:
	if def.has("mult"):
		return "+%d %%" % roundi(float(def["mult"]) * 100.0)
	match def["stat"]:
		"damage_reduction": return "-%d %%" % roundi(float(def["add"]) * 100.0)
		"slide_speed", "wallrun_speed": return "+%s m/s" % str(def["add"]).replace(".", ",")
		"armor": return "-%d por golpe" % roundi(def["add"])
	return "+%d" % roundi(def["add"])


func _requirements(id: String) -> String:
	var parts: Array[String] = []
	for r: Dictionary in Progression.missing_requirements(id):
		if r.has("upgrades"):
			parts.append(_levels(r["upgrades"]))
		elif r.has("any"):
			parts.append(" o ".join((r["any"] as Array).map(_levels)))
		elif r.has("boss"):
			parts.append(BOSSES.get(r["boss"], "vence a un jefe"))
		elif r.has("secret"):
			parts.append("descubre un secreto")
	return "; ".join(parts)


func _levels(levels: Dictionary) -> String:
	var out: Array[String] = []
	for id in levels:
		out.append("%s nivel %d" % [ProgressionCatalog.upgrade(id).get("name", id), levels[id]])
	return " y ".join(out)


func _label(text: String, size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(u * size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
