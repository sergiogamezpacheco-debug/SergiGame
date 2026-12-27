class_name CollectionScreen
extends VBoxContainer
## Pantalla COLECCIÓN: lo que se ha conseguido y lo que falta. Solo lee Progression.collection() y
## RewardConfig; lo único que cambia algo es equipar una modificación visual (Progression.equip_visual).
## Lo que no se ha descubierto sale como desconocido, con el nivel donde está.

## La pestaña del robot deja sitio para verlo al lado.
signal tab_changed(id: String)

const TABS := [["weapons", "ARMAS"], ["bosses", "JEFES"], ["collectibles", "COLECCIONABLES"], ["secrets", "SECRETOS"], ["visuals", "ROBOT"]]
const NARROW := 0.6

var u := 720.0
var panel: Control
var tab := "weapons"
var _tabs := {}
var _total: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _queued := false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_total = _label("", 0.032, UiTheme.AMBER)
	_total.name = "total"
	add_child(_total)
	var row := HFlowContainer.new()
	add_child(row)
	for t: Array in TABS:
		var b := UiTheme.button(t[1], show_tab.bind(t[0]), Vector2(0, u * 0.09))
		b.name = "tab_" + t[0]
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", int(u * 0.032))
		row.add_child(b)
		_tabs[t[0]] = b
	_scroll = ScrollContainer.new()
	_scroll.name = "scroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = int(u * 0.02)
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	Progression.unlocked.connect(func(_k: String, _id: String) -> void: _queue_refresh())
	Progression.visuals_changed.connect(_queue_refresh)
	Progression.game_reset.connect(_queue_refresh)


func _queue_refresh() -> void:
	if not _queued and is_visible_in_tree():
		_queued = true
		refresh.call_deferred()


func show_tab(id: String) -> void:
	tab = id
	_scroll.scroll_vertical = 0
	refresh()
	tab_changed.emit(id)


func refresh() -> void:
	_queued = false
	var c := Progression.collection()
	_total.text = "Armas %s   ·   Jefes %s   ·   Coleccionables %s   ·   Secretos %s" % [
		_count(c["weapons"]), _count(c["bosses"]), _count(c["collectibles"]), _count(c["secrets"])]
	for id: String in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == tab)
	if panel:
		panel.anchor_right = NARROW if tab == "visuals" else 0.97
	for n in _list.get_children():
		_list.remove_child(n)
		n.queue_free()
	match tab:
		"weapons": _weapons(c["weapons"])
		"bosses": _bosses(c["bosses"])
		"collectibles": _collectibles(c)
		"secrets": _secrets(c["secrets"])
		"visuals": _visuals(c["visuals"])


static func _count(d: Dictionary) -> String:
	return "%d/%d" % [d.values().count(true), d.size()]


# ------------------------------------------------------------------ apartados

func _weapons(have: Dictionary) -> void:
	var grid := _grid()
	for id: String in have:
		var w := WeaponRegistry.create(id)
		var boss := RewardConfig.boss_of_weapon(id)
		var from := "Disponible desde el principio."
		if boss != "":
			from = "Recompensa de %s." % RewardConfig.bosses[boss]["name"]
		if ShopConfig.price("weapons", id) >= 0:
			from = "A la venta en la tienda." if boss == "" else from.trim_suffix(".") + " o en la tienda."
		var icon := MainMenu.WeaponIcon.new()
		icon.weapon = w
		icon.custom_minimum_size = Vector2(u * 0.16, u * 0.08)
		icon.modulate = Color.WHITE if have[id] else Color(0.35, 0.3, 0.3)
		var level := "Nivel %d de %d" % [Progression.weapon_level(id), Progression.weapon_max_level(id)]
		if id in WeaponRegistry.CONVENTIONAL:
			level = "Convencional"
		_card(grid, "weapon_" + id, have[id], w.display_name, level if have[id] else ("BLOQUEADA · EN LA TIENDA" if WeaponRegistry.unbought(id) else "BLOQUEADA EN CAMPAÑA"), from, icon)


func _bosses(have: Dictionary) -> void:
	var grid := _grid()
	for id: String in have:
		var def: Dictionary = RewardConfig.bosses[id]
		var gives := PackedStringArray()
		if def.get("weapon", "") != "":
			gives.append(WeaponRegistry.create(def["weapon"]).display_name)
		if ManaConfig.enemy(id) > 0:
			gives.append("%d de Maná" % ManaConfig.enemy(id))
		gives.append_array(RewardConfig.describe(def.get("reward", {})))
		var text := "Recompensa: %s." % ", ".join(gives) if not gives.is_empty() else "Sin recompensa propia."
		_card(grid, "boss_" + id, have[id], def["name"], "VENCIDO" if have[id] else "SIN VENCER", "%s\n%s" % [_place(def.get("level", "")), text])


func _collectibles(c: Dictionary) -> void:
	var grid := _grid()
	for id: String in c["collectibles"]:
		var got: bool = c["collectibles"][id]
		_card(grid, "collectible_" + id, got, RewardConfig.COLLECTIBLES[id] if got else "Desconocido", "ENCONTRADO" if got else "SIN ENCONTRAR", _origin("collectibles", id, got))
	_list.add_child(_label("OBJETOS ESPECIALES", 0.034, UiTheme.ORANGE))
	if c["items"].is_empty():
		_list.add_child(_label("Todavía no hay objetos especiales en el juego.", 0.03, UiTheme.DIM))
		return
	grid = _grid()
	for id: String in c["items"]:
		var got: bool = c["items"][id]
		_card(grid, "item_" + id, got, RewardConfig.ITEMS[id] if got else "Desconocido", "CONSEGUIDO" if got else "SIN CONSEGUIR", _origin("items", id, got))


func _secrets(have: Dictionary) -> void:
	var done := Campaign.LEVEL_ORDER.filter(Progression.level_done).size()
	_list.add_child(_label("Exploración: %s secretos  ·  %d de %d niveles completados" % [_count(have), done, Campaign.LEVEL_ORDER.size()], 0.034, UiTheme.TEXT))
	_bar(float(have.values().count(true)) / maxi(have.size(), 1))
	for level: String in RewardConfig.secrets:
		var defs: Array = RewardConfig.secrets[level]
		var found := defs.filter(func(d: Dictionary) -> bool: return have[d["id"]]).size()
		_list.add_child(_label("%s   %d/%d" % [_place(level), found, defs.size()], 0.032, UiTheme.ORANGE))
		var grid := _grid()
		for def: Dictionary in defs:
			var got: bool = have[def["id"]]
			var name: String = def["name"]
			_card(grid, "secret_" + def["id"], got, name.left(1).to_upper() + name.substr(1) if got else "Desconocido",
				"DESCUBIERTO" if got else "SIN DESCUBRIR", "Recompensa: %s." % ", ".join(RewardConfig.describe(def["reward"])) if got else "")


func _visuals(have: Dictionary) -> void:
	_list.add_child(_label("Tu robot, tal como está ahora, se ve al lado. Arrástralo para girarlo.", 0.03, UiTheme.DIM))
	for part: String in UpgradeConfig.VISUAL_PARTS:
		var head := _label(UpgradeConfig.PART_NAMES[part].to_upper(), 0.034, UiTheme.ORANGE)
		head.name = "part_" + part
		_list.add_child(head)
		var ids := have.keys().filter(func(id: String) -> bool: return RewardConfig.VISUALS[id]["part"] == part)
		if ids.is_empty():
			_list.add_child(_label("Todavía no hay modificaciones para esta parte.", 0.03, UiTheme.DIM))
		for id: String in ids:
			var got: bool = have[id]
			var on := Progression.equipped_visual(part) == id
			var b := UiTheme.button("QUITAR" if on else ("EQUIPAR" if got else "BLOQUEADA"), Progression.equip_visual.bind(part, "" if on else id), Vector2(u * 0.28, u * 0.11))
			b.name = "visual_" + id
			b.disabled = not got
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_card(_list, "card_" + id, got, RewardConfig.VISUALS[id]["name"] if got else "Desconocida", "EQUIPADA" if on else ("DESBLOQUEADA" if got else "SIN DESBLOQUEAR"), _origin("visuals", id, got), null, b)


# ------------------------------------------------------------------ piezas

static func _place(level: String) -> String:
	return MainMenu.level_name(level)


## De dónde sale algo: del secreto o del jefe que lo da. Sin descubrir, solo el nivel.
static func _origin(kind: String, id: String, got: bool) -> String:
	for level: String in RewardConfig.secrets:
		for def: Dictionary in RewardConfig.secrets[level]:
			if id in def["reward"].get(kind, []):
				return "%s, en %s." % [_place(level), def["name"]] if got else _place(level)
	for boss: String in RewardConfig.bosses:
		if id in RewardConfig.bosses[boss].get("reward", {}).get(kind, []):
			return "Recompensa de %s." % RewardConfig.bosses[boss]["name"]
	return ""


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", int(u * 0.02))
	g.add_theme_constant_override("v_separation", int(u * 0.015))
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(g)
	return g


func _card(box: Control, id: String, got: bool, title: String, state: String, text: String, icon: Control = null, action: Control = null) -> void:
	var p := PanelContainer.new()
	p.name = id
	p.mouse_filter = Control.MOUSE_FILTER_PASS   # deja arrastrar la lista desde la ficha
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UiTheme._box(UiTheme.PANEL_2 if got else Color(0.06, 0.035, 0.035), UiTheme.ORANGE if got else Color(0.3, 0.24, 0.23), maxi(3, int(u * 0.006))))
	box.add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if icon:
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(icon)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(_label(title, 0.036, UiTheme.TEXT if got else UiTheme.DIM))
	v.add_child(_label(state, 0.028, UiTheme.AMBER if got else UiTheme.DIM))
	if text != "":
		v.add_child(_label(text, 0.028, UiTheme.DIM))
	if action:
		h.add_child(action)


func _bar(value: float) -> void:
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size.y = u * 0.018
	_list.add_child(bar)


func _label(text: String, size: float, color: Color) -> Label:
	return ConfirmDialog._label(text, u * size, color)
