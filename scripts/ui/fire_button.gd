class_name FireButton
extends HoldButton
## Botón de disparo, opcional (Configuración > Controles). Hace lo mismo que el dedo quieto en la zona de cámara, que sigue
## funcionando: las automáticas disparan mientras se mantiene; semiautomáticas y de ráfaga, una vez por pulsación. Arrastrando
## sin soltar se apunta.

var other: LookFireZone          # si también se dispara con el gesto, soltar uno no corta al otro
var _last := Vector2.ZERO


func _init() -> void:
	super()
	control_id = "fire"
	label = "DISPARAR"
	tint = Color(1.0, 0.45, 0.3)
	frac = 0.07


func shown() -> bool:
	return bool(Settings.get_value("fire_button"))


func press(pos: Vector2) -> void:
	_last = pos
	player.weapons.trigger_down()


func release() -> void:
	if not other.is_firing():
		player.weapons.trigger_up()


func touch_drag(index: int, pos: Vector2, _relative: Vector2) -> void:
	if index == finger:
		LookFireZone.drag_look(player, pos - _last, screen.y, true)
		_last = pos


func icon(c: Vector2, r: float, col: Color, _w: float) -> void:
	# Una bala.
	draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 0.2), Vector2(r * 0.6, r * 0.95)), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.28), c + Vector2(-r * 0.2, -r * 0.75), c + Vector2(0, -r * 1.05), c + Vector2(r * 0.2, -r * 0.75), c + Vector2(r * 0.3, -r * 0.28)]), col)
	draw_rect(Rect2(c + Vector2(-r * 0.38, r * 0.8), Vector2(r * 0.76, r * 0.14)), col)
