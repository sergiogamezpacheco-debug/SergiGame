class_name TouchControl
extends Control
## Base de los controles táctiles. Cada control es dueño de UN dedo a la vez
## (el que lo tocó primero); el TouchRouter reparte los dedos y nunca entrega
## el mismo dedo a dos controles, así se pueden combinar sin bloqueos.

var control_id := ""
var finger := -1
var center := Vector2.ZERO
var unit := 720.0          # min(ancho, alto) de la pantalla en píxeles
var screen := Vector2(1280, 720)
var user_scale := 1.0
var user_opacity := 1.0
var editing := false
var selected_in_editor := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func is_active() -> bool:
	return finger != -1


## Recalcula posición y tamaño a partir de los ajustes (fracciones de pantalla).
func apply_layout(screen_size: Vector2) -> void:
	screen = screen_size
	unit = minf(screen_size.x, screen_size.y)
	if control_id != "":
		var cfg: Dictionary = Settings.control_cfg(control_id)
		user_scale = float(cfg["scale"]) * float(Settings.get_value("controls_scale"))
		user_opacity = float(cfg["opacity"])
		center = clamp_center(Vector2(cfg["pos"]) * screen_size)
	modulate.a = clampf(user_opacity * float(Settings.get_value("global_opacity")), 0.05, 1.0)
	queue_redraw()


## Mantiene el control entero dentro de la pantalla.
func clamp_center(p: Vector2) -> Vector2:
	var half := half_extent()
	return Vector2(clampf(p.x, half.x, screen.x - half.x), clampf(p.y, half.y, screen.y - half.y))


func half_extent() -> Vector2:
	return Vector2.ONE * 40.0


func hit_test(_pos: Vector2) -> bool:
	return false


## En el editor de disposición se acepta el toque sobre la forma visible.
func editor_hit_test(pos: Vector2) -> bool:
	var h := half_extent()
	return Rect2(center - h, h * 2).grow(unit * 0.02).has_point(pos)


func touch_down(_index: int, _pos: Vector2) -> void:
	pass


func touch_drag(_index: int, _pos: Vector2, _relative: Vector2) -> void:
	pass


func touch_up(_index: int, _pos: Vector2) -> void:
	pass


## Se llama si la app pierde el foco o se abre un menú: suelta todo sin dejar acciones colgadas.
func cancel() -> void:
	if finger != -1:
		touch_up(finger, center)
	finger = -1


func draw_editor_frame() -> void:
	if not editing:
		return
	var h := half_extent()
	var col := Color(1, 1, 0.2, 0.9) if selected_in_editor else Color(1, 1, 1, 0.6)
	draw_rect(Rect2(center - h, h * 2), col, false, maxf(2.0, unit * 0.004))
