class_name LookFireZone
extends TouchControl
## Control combinado de cámara y disparo (todo lo que no sea otro control en la parte derecha).
## - Al apoyar el dedo se dispara en ese mismo evento (sin esperar al siguiente fotograma).
## - Arrastrar mueve la cámara al instante, sin suavizado ni aceleración.
## - Al levantar el dedo se deja de disparar.
## Modo "drag": la cámara sigue al dedo (como un touchpad); es el modo por defecto.
## Modo "stick": la distancia al punto de apoyo marca la velocidad de giro (como un joystick).

const ZONE_START := 0.42      # fracción del ancho a partir de la que empieza la zona
const STICK_RADIUS_FRAC := 0.12
const STICK_MAX_RATE := deg_to_rad(300.0)

var player: Player
var origin := Vector2.ZERO
var current := Vector2.ZERO


func hit_test(pos: Vector2) -> bool:
	return pos.x >= screen.x * ZONE_START


func editor_hit_test(_pos: Vector2) -> bool:
	return false


func _sensitivity_per_px() -> float:
	# 1.0 de sensibilidad = arrastrar la altura de la pantalla gira 180 grados.
	return float(Settings.get_value("look_sensitivity")) * PI / maxf(screen.y, 1.0)


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	origin = pos
	current = pos
	if player:
		player.weapons.trigger_down()
	queue_redraw()


func touch_drag(index: int, pos: Vector2, _relative: Vector2) -> void:
	if index != finger:
		return
	var delta := pos - current
	current = pos
	if Settings.get_value("look_mode") == "drag" and player:
		var k := _sensitivity_per_px()
		var inv := -1.0 if Settings.get_value("invert_y") else 1.0
		player.add_look(delta.x * k, delta.y * k * inv)
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	if player:
		player.weapons.trigger_up()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_active() or player == null or Settings.get_value("look_mode") != "stick":
		return
	var r := unit * STICK_RADIUS_FRAC
	var off := (current - origin) / r
	if off.length() > 1.0:
		off = off.normalized()
	var rate := STICK_MAX_RATE * float(Settings.get_value("look_sensitivity"))
	var inv := -1.0 if Settings.get_value("invert_y") else 1.0
	player.add_look(off.x * rate * delta, off.y * rate * delta * inv)


func _draw() -> void:
	if not is_active():
		return
	var r := unit * 0.05
	draw_arc(origin if Settings.get_value("look_mode") == "stick" else current, r, 0, TAU, 32,
		Color(1, 0.35, 0.25, 0.7), maxf(2.0, unit * 0.004), true)
	if Settings.get_value("look_mode") == "stick":
		draw_arc(origin, unit * STICK_RADIUS_FRAC, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0, true)
		draw_circle(current, r * 0.4, Color(1, 0.35, 0.25, 0.6))
