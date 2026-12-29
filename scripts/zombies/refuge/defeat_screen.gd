class_name DefeatScreen
extends Control
## Pantalla de final: por qué se ha acabado (normalmente, qué civil ha muerto) y qué hacer ahora.

signal retry
signal leave

var title: Label
var _reason: Label
var _back: ColorRect


func setup(u: float) -> void:
	name = "defeat"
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
