class_name SupplyMarkers
extends Control
## Dónde está cada caja: un paracaídas con la distancia, pegado al borde si queda fuera de la pantalla. Parpadea cuando
## está a punto de perderse.

const GREEN := Color(0.72, 0.86, 0.42)

var drops: SupplyDrops
var _u := 720.0


func setup(d: SupplyDrops) -> void:
	drops = d
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = not drops.waiting().is_empty()
	if visible:
		queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	_u = minf(size.x, size.y)
	if cam == null or _u < 50.0:
		return
	for c in drops.waiting():
		if c.on_ground and c.left < SupplyConfig.LAST_CALL and fposmod(c.left, 0.7) < 0.25:
			continue
		var p := c.global_position + Vector3(0, 1.5, 0)
		var at := place(cam, p)
		var far := cam.global_position.distance_to(p)
		if far < 3.0:
			continue
		_icon(at, UiTheme.AMBER if not c.on_ground else GREEN)
		_text("%d m" % roundi(far), at + Vector2(0, _u * 0.038))


## Punto de la pantalla, recogido hacia dentro si se sale.
func place(cam: Camera3D, p: Vector3) -> Vector2:
	var room := Rect2(Vector2(size.x * 0.12, size.y * 0.24), Vector2(size.x * 0.76, size.y * 0.42))
	var at := cam.unproject_position(p)
	if cam.is_position_behind(p):
		at = size - at
		at.y = room.end.y
	if not room.has_point(at):
		at = at.clamp(room.position, room.end)
	return at


func _icon(at: Vector2, col: Color) -> void:
	var r := _u * 0.02
	draw_circle(at, r * 1.75, Color(0.03, 0.04, 0.03, 0.55))
	var dome := PackedVector2Array()
	for i in 11:
		var a := PI + PI * i / 10.0
		dome.append(at + Vector2(cos(a), sin(a)) * r + Vector2(0, -r * 0.05))
	draw_colored_polygon(dome, col)
	for x: float in [-1.0, -0.35, 0.35, 1.0]:
		draw_line(at + Vector2(x * r, 0), at + Vector2(x * r * 0.3, r * 0.75), col, maxf(1.0, _u * 0.0018))
	draw_rect(Rect2(at + Vector2(-r * 0.42, r * 0.7), Vector2(r * 0.84, r * 0.55)), col)


func _text(t: String, at: Vector2) -> void:
	var f := UiTheme.bold_font()
	var fs := int(_u * 0.027)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := at + Vector2(-w * 0.5, fs * 0.6)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.75))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
