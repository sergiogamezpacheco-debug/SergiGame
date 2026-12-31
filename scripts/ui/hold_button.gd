class_name HoldButton
extends TouchControl
## Botón redondo con dibujo y nombre: la base de APUNTAR, AGACHARSE, DISPARAR y EMPUJAR.

var player: Player
var label := ""
var tint := Color(0.92, 0.92, 0.95)
var frac := 0.068
var _shown := []


func radius_px() -> float:
	return unit * frac * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * radius_px()


func shown() -> bool:
	return true


## Encendido: apuntando, agachado...
func lit() -> bool:
	return is_active()


func hit_test(pos: Vector2) -> bool:
	return shown() and pos.distance_to(center) <= radius_px() * 1.15


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	press(pos)
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	release()
	queue_redraw()


func press(_pos: Vector2) -> void:
	pass


func release() -> void:
	pass


func icon(_c: Vector2, _r: float, _col: Color, _w: float) -> void:
	pass


func _process(_delta: float) -> void:
	var now := [shown(), lit()]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if not shown() and not editing:
		return
	var r := radius_px()
	draw_circle(center, r, Color(tint, 0.35) if lit() else Color(0, 0, 0, 0.35))
	draw_arc(center, r, 0, TAU, 32, Color(tint, 0.95), maxf(2.0, unit * 0.005))
	icon(center - Vector2(0, r * 0.2), r * 0.42, Color(tint, 0.95), maxf(3.0, r * 0.08))
	var f := UiTheme.bold_font()
	var fs := int(r * 0.32)
	draw_string(f, center + Vector2(-f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, r * 0.62), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_editor_frame()
