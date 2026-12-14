class_name MoveStick
extends TouchControl
## Joystick de movimiento (abajo a la izquierda).
## - Respuesta inmediata: el valor se escribe en el jugador en el mismo evento táctil.
## - Sin aceleración artificial ni suavizado.
## - Valor limitado a un círculo: la diagonal a fondo tiene la misma velocidad que recto.

const RADIUS_FRAC := 0.15     # radio de la base respecto al lado corto de la pantalla
const ACTIVATION := 1.7       # el área que acepta el toque es mayor que el dibujo
const DEADZONE := 0.08

var player: Player
var value := Vector2.ZERO     # x lateral, y adelante
var base := Vector2.ZERO      # centro actual (se mueve en modo flotante)
var knob := Vector2.ZERO


func _init() -> void:
	super()
	control_id = "move"


func radius() -> float:
	return unit * RADIUS_FRAC * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * radius()


func apply_layout(screen_size: Vector2) -> void:
	super(screen_size)
	if not is_active():
		base = center
		knob = center


func floating() -> bool:
	return bool(Settings.get_value("floating_move_stick"))


func hit_test(pos: Vector2) -> bool:
	if pos.distance_to(center) <= radius() * ACTIVATION:
		return true
	# Modo flotante: cualquier toque en la mitad inferior izquierda.
	return floating() and pos.x < screen.x * 0.42 and pos.y > screen.y * 0.3


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	base = center
	if floating() and pos.distance_to(center) > radius():
		base = Vector2(clampf(pos.x, radius(), screen.x - radius()), clampf(pos.y, radius(), screen.y - radius()))
	_update(pos)


func touch_drag(index: int, pos: Vector2, _relative: Vector2) -> void:
	if index == finger:
		_update(pos)


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	value = Vector2.ZERO
	base = center
	knob = center
	if player:
		player.move_input = Vector2.ZERO
	queue_redraw()


func _update(pos: Vector2) -> void:
	var r := radius()
	var off := (pos - base) / r
	if off.length() > 1.0:
		off = off.normalized()
	knob = base + off * r
	var mag := off.length()
	if mag < DEADZONE:
		value = Vector2.ZERO
	else:
		# Reescala para que fuera de la zona muerta el valor vaya de 0 a 1 sin saltos.
		value = off.normalized() * ((mag - DEADZONE) / (1.0 - DEADZONE))
		value.y = -value.y
	if player:
		player.move_input = value
	queue_redraw()


func _draw() -> void:
	var r := radius()
	var b := base if is_active() else center
	var k := knob if is_active() else center
	draw_circle(b, r, Color(0, 0, 0, 0.30))
	draw_arc(b, r, 0, TAU, 48, Color(1, 1, 1, 0.55), maxf(2.0, unit * 0.005), true)
	draw_circle(k, r * 0.42, Color(1, 1, 1, 0.55 if is_active() else 0.35))
	draw_editor_frame()
