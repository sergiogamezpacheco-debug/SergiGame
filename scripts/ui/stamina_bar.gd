class_name StaminaBar
extends Control
## Barra de estamina, encima del botón de salto. Parpadea en rojo al agotarse.

var player: Player
var anchor_control: JumpSlideButton
var _empty_flash := 0.0
var _was_empty := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if player == null:
		return
	var empty := player.stamina <= 0.0
	if empty and not _was_empty:
		_empty_flash = 0.6
	_was_empty = empty
	_empty_flash = maxf(_empty_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if player == null or anchor_control == null:
		return
	var u := anchor_control.unit
	var h := anchor_control.half_extent()
	var w := h.x * 2.0
	var bh := maxf(6.0, u * 0.018)
	var top_left := anchor_control.center + Vector2(-h.x, -h.y - bh - u * 0.02)
	var rect := Rect2(top_left, Vector2(w, bh))
	var r := player.stamina_ratio()
	var col := Color(0.35, 0.9, 1.0, 0.9)
	if r < 0.25:
		col = Color(1.0, 0.6, 0.2, 0.95)
	if _empty_flash > 0.0 and int(_empty_flash * 12.0) % 2 == 0:
		col = Color(1, 0.2, 0.2, 1)
	draw_rect(rect, Color(0, 0, 0, 0.45), true)
	draw_rect(Rect2(rect.position, Vector2(w * r, bh)), col, true)
	draw_rect(rect, Color(1, 1, 1, 0.5), false, 1.5)
