class_name DefeatScreen
extends Control
## MISIÓN FRACASADA: quién ha muerto y qué hacer ahora.

signal retry
signal leave

var _reason: Label


func setup(u: float) -> void:
	name = "defeat"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.make(u)
	visible = false
	var back := ColorRect.new()
	back.color = Color(0.10, 0.0, 0.0, 0.80)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", int(u * 0.03))
	add_child(v)
	var t := UiTheme.title("MISIÓN FRACASADA", int(u * 0.09), Color(1.0, 0.25, 0.15))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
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
	_reason.text = "%s ha muerto. Los civiles no pueden defenderse: protégelos a todos." % who
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
