class_name AbilitiesScreen
extends VBoxContainer
## Pantalla para equipar habilidades antes de una misión. Las reglas están en Progression; comprarlas y
## mejorarlas se hace en el árbol (pestaña MEJORAS), al que se llega desde cada habilidad.

## Pide ver una mejora del árbol en la pantalla de mejoras.
signal upgrade_requested(id: String)

var u := 720.0
var _slots: Array[Button] = []
var _list: VBoxContainer
var _queued := false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	add_child(row)
	for i in ProgressionData.ACTIVE_SLOTS:
		var b := UiTheme.button("", _clear_slot.bind(i), Vector2(0, u * 0.12))
		b.name = "slot_%d" % (i + 1)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.add_theme_font_size_override("font_size", int(u * 0.034))
		row.add_child(b)
		_slots.append(b)
	var scroll := ScrollContainer.new()
	scroll.name = "scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = int(u * 0.02)
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	Progression.abilities_changed.connect(_queue_refresh)
	Progression.upgrades_changed.connect(_queue_refresh)


func _queue_refresh() -> void:
	if not _queued and is_visible_in_tree():
		_queued = true
		refresh.call_deferred()


func refresh() -> void:
	_queued = false
	var active := Progression.active_abilities()
	for i in _slots.size():
		_slots[i].text = "%d · %s" % [i + 1, "ESPACIO LIBRE" if active[i] == "" else AbilityText.name_of(active[i])]
		_slots[i].disabled = active[i] == ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for kind in [["active", "ACTIVAS · dos como máximo, se usan con su botón"], ["permanent", "PASIVAS PERMANENTES · funcionan desde que las tienes"], ["passive", "PASIVAS EQUIPABLES · funcionan mientras las lleves"]]:
		_list.add_child(_label(kind[1], 0.032, UiTheme.ORANGE))
		var any := false
		for id: String in ProgressionCatalog.abilities:
			var def := ProgressionCatalog.ability(id)
			if ("permanent" if def.get("permanent", false) else def["kind"]) == kind[0]:
				_list.add_child(_card(id))
				any = true
		if not any:
			_list.add_child(_label("Todavía no hay ninguna.", 0.03, UiTheme.DIM))


func _card(id: String) -> Control:
	var have := Progression.has_ability(id)
	var row := HBoxContainer.new()
	row.name = "card_" + id
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var level := AbilityText.level(id)
	info.add_child(_label(AbilityText.name_of(id) + ("  ·  " + level if level != "" else ""), 0.038, UiTheme.TEXT if have else UiTheme.DIM))
	info.add_child(_label(ProgressionCatalog.ability(id).get("text", ""), 0.03, UiTheme.DIM))
	info.add_child(_label(AbilityText.numbers(id), 0.03, UiTheme.DIM))
	if not have:
		for text in AbilityText.missing(id):
			info.add_child(_label(text, 0.03, UiTheme.AMBER))
	var b := UiTheme.button("", _press.bind(id), Vector2(u * 0.3, u * 0.115))
	b.name = "ability_" + id
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # deja arrastrar la lista desde el botón
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", int(u * 0.034))
	b.text = AbilityText.action(id)
	b.disabled = b.text in AbilityText.NO_ACTION
	row.add_child(b)
	return row


func _press(id: String) -> void:
	if not Progression.has_ability(id):
		upgrade_requested.emit(ProgressionCatalog.unlocker(id))
	elif ProgressionCatalog.is_passive(id):
		Progression.equip_passive(id, not Progression.passive_equipped(id))
	else:
		var slots := Progression.active_abilities()
		if id in slots:
			_clear_slot(slots.find(id))
		else:
			Progression.equip_active(slots.find(""), id)


func _clear_slot(i: int) -> void:
	Progression.equip_active(i, "")


func _label(text: String, size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(u * size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
