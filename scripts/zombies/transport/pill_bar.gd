class_name PillBar
extends TouchControl
## Botones que aparecen abajo, en el centro, cuando hacen falta (BAJAR, DESPEGAR...). Sin botones no ocupa toques.

var pills: Array = []              # {text, sub, action: Callable, main: bool}
var _down := -1


func set_pills(p: Array) -> void:
	var same := p.size() == pills.size()
	for i in p.size():
		same = same and p[i]["text"] == pills[i]["text"] and p[i].get("sub", "") == pills[i].get("sub", "")
	pills = p
	if not same:
		queue_redraw()


func rect(i: int) -> Rect2:
	var w := unit * 0.46
	var h := unit * 0.115
	var gap := unit * 0.03
	return Rect2(screen.x * 0.5 + (i - pills.size() * 0.5) * (w + gap) + gap * 0.5, screen.y * 0.70, w, h)


func hit_test(pos: Vector2) -> bool:
	for i in pills.size():
		if rect(i).grow(unit * 0.01).has_point(pos):
			return true
	return false


func editor_hit_test(_pos: Vector2) -> bool:
	return false


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	for i in pills.size():
		if rect(i).grow(unit * 0.01).has_point(pos):
			_down = i
			Sfx.play("rifle_selector", 0.9, -6.0)
			(pills[i]["action"] as Callable).call()
			break
	queue_redraw()


func touch_up(_index: int, _pos: Vector2) -> void:
	finger = -1
	_down = -1
	queue_redraw()


func press(i: int) -> void:
	if i < pills.size():
		(pills[i]["action"] as Callable).call()


func _draw() -> void:
	for i in pills.size():
		var r := rect(i)
		var main: bool = pills[i].get("main", false)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.45, 0.13, 0.04, 0.95) if _down == i else (Color(0.16, 0.24, 0.07, 0.9) if main else Color(0.07, 0.03, 0.025, 0.82))
		sb.set_corner_radius_all(int(r.size.y * 0.22))
		sb.set_border_width_all(int(maxf(2.0, unit * 0.005)))
		sb.border_color = ZombieMenu.GREEN if main else UiTheme.ORANGE
		draw_style_box(sb, r)
		var sub: String = pills[i].get("sub", "")
		_text(pills[i]["text"], r.get_center() - Vector2(0, unit * 0.017 if sub != "" else 0.0), 0.042, Color.WHITE)
		if sub != "":
			_text(sub, r.get_center() + Vector2(0, unit * 0.027), 0.028, UiTheme.AMBER)


func _text(t: String, at: Vector2, size_: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(unit * size_)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, at + Vector2(-w * 0.5, fs * 0.34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
