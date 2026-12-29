class_name DefeatScreen
extends Control
## Pantalla de final: por qué se ha acabado (normalmente, qué civil ha muerto) y qué hacer ahora.

signal retry
signal leave

var title: Label
var _reason: Label
var _back: ColorRect
var _box: VBoxContainer
var _u := 0.0
var _board: Control


func setup(u: float) -> void:
	name = "defeat"
	_u = u
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.make(u)
	visible = false
	_back = ColorRect.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_back)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", int(u * 0.03))
	add_child(v)
	_box = v
	title = UiTheme.title("", int(u * 0.09))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_reason = Label.new()
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason.add_theme_font_size_override("font_size", int(u * 0.045))
	v.add_child(_reason)
	for b: Array in [["REINTENTAR", retry, "retry"], ["VOLVER AL MENÚ", leave, "leave"]]:
		var btn := UiTheme.button(b[0], (b[1] as Signal).emit, Vector2(u * 0.75, u * 0.12))
		btn.name = b[2]
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(btn)


## El resumen: lo del equipo en una línea y una fila por jugador. En grupo, solo el anfitrión puede repetir.
func board(stats: MatchStats, game: ZombieMatch, coop: CoopMatch = null) -> void:
	if is_instance_valid(_board):
		_board.free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(_u * 0.012))
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_board = v
	_box.add_child(v)
	_box.move_child(v, 2)
	var saved := stats.rescued
	_line(v, "OLEADAS %d / %d    TIEMPO %s    ZOMBIS %d    CIVILES RESCATADOS %d / %d%s" % [game.wave if game.result in ["survived", "rescued"] else maxi(game.wave - 1, 0),
		WaveConfig.count(), Campaign.format_time(game.time), int(stats.total("kills")), saved, game.civilians.size(),
		"    SUPERVIVIENTES %d" % stats.survivors if game.result == "rescued" else ""], 0.034, Color(0.85, 0.9, 0.85))
	var g := GridContainer.new()
	g.columns = 7
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", int(_u * 0.05))
	g.add_theme_constant_override("v_separation", int(_u * 0.006))
	v.add_child(g)
	for t: String in ["", "ZOMBIS", "DAÑO", "RECIBIDO", "REANIMACIONES", "RECURSOS", "TABLONES"]:
		_line(g, t, 0.027, Color(0.6, 0.65, 0.6))
	for id: String in stats.rows:
		var r: Dictionary = stats.rows[id]
		for t: String in [String(r["name"]).left(14), str(r["kills"]), str(roundi(r["dealt"])), str(roundi(r["taken"])), str(r["revives"]), str(r["loot"]), str(r["planks"])]:
			_line(g, t, 0.034, Color.WHITE)
	var again: Button = _box.get_node("retry")
	again.disabled = coop != null and not coop.net.is_host
	again.text = "REINTENTAR" if not again.disabled else "EL ANFITRIÓN DECIDE SI SE REPITE"
	(_box.get_node("leave") as Button).text = "VOLVER AL MENÚ" if coop == null else "SALIR DE LA SALA"


func _line(to: Control, t: String, size: float, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(_u * size))
	l.add_theme_color_override("font_color", col)
	to.add_child(l)


func show_for(who: String) -> void:
	show_end("MISIÓN FRACASADA", "%s ha muerto. Los civiles no pueden defenderse: protégelos a todos." % who)


func show_end(big: String, reason: String, good := false) -> void:
	title.text = big
	title.add_theme_color_override("font_color", ZombieMenu.GREEN if good else Color(1.0, 0.25, 0.15))
	_back.color = Color(0.0, 0.05, 0.01, 0.80) if good else Color(0.10, 0.0, 0.0, 0.80)
	_reason.text = reason
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
