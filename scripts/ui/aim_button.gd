class_name AimButton
extends HoldButton
## Un toque para apuntar y otro para dejarlo, sin mantener. Arrastrando desde él se gira la cámara. No frena.
## Cambiar de arma, sacar un objeto médico, caer abatido o reaparecer también dejan de apuntar (WeaponController).

var _last := Vector2.ZERO


func _init() -> void:
	super()
	control_id = "aim"
	label = "APUNTAR"
	tint = Color(0.62, 0.86, 1.0)


func press(pos: Vector2) -> void:
	_last = pos
	player.weapons.aiming = not player.weapons.aiming


func lit() -> bool:
	return player.weapons.aiming


func touch_drag(index: int, pos: Vector2, _relative: Vector2) -> void:
	if index == finger:
		LookFireZone.drag_look(player, pos - _last, screen.y, true)
		_last = pos


func icon(c: Vector2, r: float, col: Color, w: float) -> void:
	draw_arc(c, r * 0.8, 0, TAU, 24, col, w)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * r * 0.5, c + d * r * 1.15, col, w)
