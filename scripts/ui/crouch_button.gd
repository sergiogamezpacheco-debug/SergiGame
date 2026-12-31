class_name CrouchButton
extends HoldButton
## Un toque para agacharse y otro para levantarse. Saltar, correr o deslizarse también levantan.


func _init() -> void:
	super()
	control_id = "crouch"
	label = "AGACHAR"
	frac = 0.062


func press(_pos: Vector2) -> void:
	player.toggle_crouch()


func lit() -> bool:
	return player.is_crouching


## Una figura en cuclillas.
func icon(c: Vector2, r: float, col: Color, w: float) -> void:
	draw_circle(c + Vector2(r * 0.1, -r * 0.75), r * 0.28, col)
	draw_polyline(PackedVector2Array([c + Vector2(0, -r * 0.35), c + Vector2(-r * 0.45, r * 0.35), c + Vector2(r * 0.35, r * 0.2), c + Vector2(r * 0.1, r * 0.95), c + Vector2(r * 0.5, r * 0.95)]), col, w * 1.6)
	draw_line(c + Vector2(-r * 0.05, -r * 0.2), c + Vector2(r * 0.65, -r * 0.1), col, w * 1.3)
