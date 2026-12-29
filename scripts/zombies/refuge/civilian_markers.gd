class_name CivilianMarkers
extends Control
## Sobre cada civil: su nombre, la orden que tiene y su vida. Si está en peligro fuera de la pantalla, una flecha roja en
## el borde dice hacia dónde.

const NEAR := 9.0                  # metros a los que se lee el nombre; más lejos solo queda un punto

var refuge: ZombieRefuge
var _cam: Camera3D
var _u := 720.0
var _used: Array[Vector2] = []     # rótulos ya escritos en este fotograma


func setup(r: ZombieRefuge) -> void:
	refuge = r
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = not refuge.civilians.is_empty()
	if visible:
		queue_redraw()


func _draw() -> void:
	_cam = get_viewport().get_camera_3d()
	if _cam == null:
		return
	_u = minf(size.x, size.y)
	if _u < 50.0:
		return      # todavía sin colocar en la pantalla
	_used.clear()
	for c in refuge.civilians:
		if c.alive and not c.riding:
			_mark(c)


func _mark(c: Civilian) -> void:
	var head := c.global_position + Vector3(0, 2.0 - 0.6 * c.body.cower, 0)
	var dist := _cam.global_position.distance_to(head)
	var danger := not c.threats.is_empty()
	var at := _cam.unproject_position(head)
	var inside := not _cam.is_position_behind(head) and Rect2(Vector2.ZERO, size).grow(-_u * 0.04).has_point(at)
	if not inside:
		if danger:
			_arrow(c, head)
		return
	var col := Color(1.0, 0.32, 0.25) if danger else (Color(0.55, 0.95, 0.6) if c.order == "follow" else UiTheme.AMBER)
	if dist > NEAR:
		draw_circle(at, _u * 0.008, Color(0, 0, 0, 0.5))
		draw_circle(at, _u * 0.0055, col)
		if danger or c.health < RefugeConfig.HEALTH:
			_bar(at + Vector2(0, _u * 0.018), c, 0.06)
		return
	# Si dos coinciden, el segundo sube para que se lean los dos.
	for i in 4:
		for o in _used:
			if absf(o.x - at.x) < _u * 0.16 and absf(o.y - at.y) < _u * 0.075:
				at.y = o.y - _u * 0.08
	_used.append(at)
	_text(String(c.who["name"]), at - Vector2(0, _u * 0.05), 0.031, Color.WHITE)
	_text("¡EN PELIGRO!" if danger else c.order_text(), at - Vector2(0, _u * 0.021), 0.025, col)
	_bar(at, c, 0.11)


func _bar(at: Vector2, c: Civilian, w: float) -> void:
	var full := Vector2(w * _u, _u * 0.009)
	var o := at - Vector2(full.x * 0.5, 0)
	var k := c.health / RefugeConfig.HEALTH
	draw_rect(Rect2(o, full).grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(o, Vector2(full.x * k, full.y)), Color(0.4, 0.9, 0.45) if k > 0.6 else (UiTheme.AMBER if k > 0.3 else Color(1, 0.25, 0.2)))


func _arrow(c: Civilian, head: Vector3) -> void:
	var l := _cam.to_local(head)
	var dir := Vector2(l.x, -l.y)
	if l.z > 0.0:
		dir.y = absf(dir.y) + 0.3 * absf(l.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	var mid := size * 0.5
	var at := mid + dir * Vector2(size.x * 0.40, size.y * 0.33)
	var side := dir.orthogonal() * _u * 0.022
	draw_colored_polygon([at + dir * _u * 0.035, at + side, at - side], Color(1.0, 0.25, 0.18, 0.92))
	_text(String(c.who["name"]), at - dir * _u * 0.03, 0.027, Color(1.0, 0.6, 0.5))


func _text(t: String, at: Vector2, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(_u * s)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := at + Vector2(-w * 0.5, fs * 0.34)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.75))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
