class_name PushButton
extends HoldButton
## Empujar a quien se tiene pegado delante. Solo aparece cuando hay alguien; el resto del tiempo no ocupa pantalla ni toques.

var gear: Gear


func _init() -> void:
	super()
	control_id = "push"
	label = "EMPUJAR"
	tint = Color(1.0, 0.78, 0.4)
	frac = 0.058


func shown() -> bool:
	return gear.can_push()


func press(_pos: Vector2) -> void:
	gear.push()


## Una palma y dos rayas.
func icon(c: Vector2, r: float, col: Color, w: float) -> void:
	draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.1), Vector2(r * 0.8, r * 0.85)), col)
	for i in 4:
		draw_line(c + Vector2(-r * 0.6 + i * r * 0.2, 0), c + Vector2(-r * 0.6 + i * r * 0.2, -r * (0.75 if i in [1, 2] else 0.6)), col, w)
	for y: float in [-0.35, 0.1, 0.55]:
		draw_line(c + Vector2(r * 0.4, r * y), c + Vector2(r * 1.0, r * y), col, w)
