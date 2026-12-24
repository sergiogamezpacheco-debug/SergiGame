class_name RewardNotice
extends PanelContainer
## Aviso de recompensas: qué se ha vencido o descubierto y qué se ha ganado. No detiene el juego ni
## recoge toques. Si llegan varios seguidos, se enseñan uno detrás de otro.

const SHOW_TIME := 3.5
const TOP := 0.17          # bajo la barra de vida del jefe (parte del alto de la pantalla)

var _queue: Array = []
var _title: Label
var _name: Label
var _lines: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override("panel", UiTheme._box(UiTheme.PANEL, UiTheme.ORANGE, 2))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_title = _label(box, UiTheme.ORANGE, UiTheme.bold_font())
	_name = _label(box, UiTheme.TEXT, UiTheme.title_font())
	_lines = _label(box, UiTheme.AMBER, UiTheme.bold_font())
	Progression.reward_granted.connect(_on_granted)


func _label(box: Control, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


func set_unit(u: float) -> void:
	_title.add_theme_font_size_override("font_size", int(u * 0.032))
	_name.add_theme_font_size_override("font_size", int(u * 0.05))
	_lines.add_theme_font_size_override("font_size", int(u * 0.036))


func _on_granted(title: String, subject: String, lines: PackedStringArray) -> void:
	_queue.append([title, subject, lines])
	if not visible:
		_next()


func _next() -> void:
	if _queue.is_empty():
		visible = false
		return
	var info: Array = _queue.pop_front()
	_title.text = info[0]
	_name.text = info[1]
	_lines.text = "\n".join(info[2])
	_lines.visible = not (info[2] as PackedStringArray).is_empty()
	visible = true
	reset_size()
	var s := get_viewport_rect().size
	position = Vector2((s.x - size.x) * 0.5, s.y * TOP)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.2)
	tw.tween_interval(SHOW_TIME)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_next)
