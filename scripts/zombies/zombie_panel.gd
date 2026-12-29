class_name ZombiePanel
extends Control
## Herramienta de PRUEBAS: genera la cantidad de zombis que se elija, de cada tipo. No es una partida: no hay oleadas,
## ni Maná, ni estadísticas. Se abre con el botón ZOMBIS de arriba.

var director: ZombieDirector
var hud: Hud
var refuge: ZombieRefuge
var night: FarmNight
var supplies: SupplyDrops
var counts := {}
var open_button: Button
var panel: PanelContainer
var _labels := {}
var _info: Label
var _max_label: Label
var _t := 0.0
var _u := 720.0


func setup(p_director: ZombieDirector, p_hud: Hud, p_refuge: ZombieRefuge, p_night: FarmNight, p_supplies: SupplyDrops) -> void:
	director = p_director
	refuge = p_refuge
	night = p_night
	supplies = p_supplies
	hud = p_hud
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u = get_viewport_rect().size.y
	for id in ZombieTypes.ids(director.map_id):
		counts[id] = 0
	counts["normal"] = 4
	open_button = UiTheme.button("ZOMBIS (PRUEBA)", toggle, Vector2(_u * 0.34, _u * 0.085))
	open_button.name = "open"
	open_button.add_theme_font_size_override("font_size", int(_u * 0.032))
	add_child(open_button)
	open_button.position = Vector2(get_viewport_rect().size.x * 0.5 - _u * 0.52, _u * 0.02)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", int(_u * 0.03))
	_info.add_theme_constant_override("outline_size", 6)
	_info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_info.position = open_button.position + Vector2(_u * 0.36, _u * 0.02)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	_build_panel()
	hud.router.blocked_rects.append(func() -> Rect2: return open_button.get_global_rect().grow(8))
	hud.router.blocked_rects.append(func() -> Rect2: return panel.get_global_rect() if panel.visible else Rect2())


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.06, 0.93)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(_u * 0.022)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(_u * 0.008))
	panel.add_child(v)
	v.add_child(UiTheme.title("GENERAR ZOMBIS", int(_u * 0.04)))
	for id: String in counts:
		v.add_child(_row(ZombieTypes.TYPES[id]["name"], id))
	v.add_child(_row("Máximo a la vez", "max"))
	v.add_child(_row("Civiles (al cambiar, se empieza de nuevo)", "civilians"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(_u * 0.012))
	v.add_child(h)
	for b: Array in [["GENERAR", _spawn, "spawn"], ["QUITAR TODOS", director.clear_all, "clear"], ["", _toggle_safe, "safe"], ["", _next_hour, "hour"], ["HELICÓPTERO", _drop, "drop"]]:
		var btn := UiTheme.button(b[0], b[1], Vector2(_u * 0.27, _u * 0.09))
		btn.name = b[2]
		btn.add_theme_font_size_override("font_size", int(_u * 0.03))
		h.add_child(btn)
	_refresh()


func _row(text: String, id: String) -> Control:
	var h := HBoxContainer.new()
	h.name = "row_" + id
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(_u * 0.034))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for s: int in [-1, 1]:
		var b := UiTheme.button("−" if s < 0 else "+", _change.bind(id, s), Vector2(_u * 0.12, _u * 0.066))
		b.name = "less" if s < 0 else "more"
		h.add_child(b)
		if s < 0:
			var n := Label.new()
			n.custom_minimum_size.x = _u * 0.09
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.add_theme_font_size_override("font_size", int(_u * 0.038))
			h.add_child(n)
			_labels[id] = n
	return h


func _change(id: String, step: int) -> void:
	if id == "max":
		director.max_alive = clampi(director.max_alive + step * 2, 2, ZombieTypes.MAX_ALIVE_LIMIT)
	elif id == "civilians":
		var n := clampi(refuge.civilians.size() + step, 0, RefugeConfig.CIVILIANS.size())
		if n != refuge.civilians.size():
			ZombieRefuge.wanted = n
			refuge.start(n)
	else:
		counts[id] = clampi(counts[id] + step, 0, ZombieTypes.MAX_ALIVE_LIMIT)
	_refresh()


func _refresh() -> void:
	for id: String in counts:
		(_labels[id] as Label).text = str(counts[id])
	(_labels["max"] as Label).text = str(director.max_alive)
	(_labels["civilians"] as Label).text = str(refuge.civilians.size())
	var safe := panel.find_child("safe", true, false) as Button
	safe.text = "DAÑO: NO" if hud.player.invulnerable else "DAÑO: SÍ"
	(panel.find_child("hour", true, false) as Button).text = FarmNight.title_for(night.dusk).to_upper()


## Día, atardecer y noche, al momento (en la partida lo marcan las oleadas).
func _next_hour() -> void:
	night.jump_to(0.5 if night.dusk < 0.4 else (1.0 if night.dusk < 0.9 else 0.0))
	_refresh()


## Un helicóptero con una caja, a un sitio al azar.
func _drop() -> void:
	supplies.fly(1)
	panel.visible = false


func toggle() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		_refresh()
		panel.reset_size()
		panel.position = Vector2((get_viewport_rect().size.x - panel.get_combined_minimum_size().x) * 0.5, _u * 0.115)


func _spawn() -> void:
	for id: String in counts:
		director.request(id, counts[id])
	panel.visible = false


func _toggle_safe() -> void:
	hud.player.invulnerable = not hud.player.invulnerable
	refuge.protect(hud.player.invulnerable)
	_refresh()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	_info.text = "Vivos %d · En espera %d · Abatidos %d · %d FPS" % [director.alive(), director.queue.size(), director.kills, Engine.get_frames_per_second()]
