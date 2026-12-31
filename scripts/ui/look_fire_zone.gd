class_name LookFireZone
extends TouchControl
## Zona combinada de cámara y disparo (parte derecha de la pantalla, fuera de otros controles).
##
## Reconoce dos gestos y nunca cambia de uno a otro sin levantar el dedo:
##   MODO A (disparar y apuntar): el dedo se apoya y se queda QUIETO durante fire_hold_ms
##          (120 ms por defecto). Empieza el disparo y, a partir de ahí, arrastrar gira la
##          cámara sin dejar de disparar. Al levantar el dedo se deja de disparar.
##   MODO B (solo cámara): el dedo se apoya y se MUEVE más que look_slop (2 % del alto)
##          antes de que pase ese tiempo. El gesto queda bloqueado en "solo cámara" hasta
##          levantar el dedo: aunque luego se quede quieto, no dispara.
##
## La cámara gira desde el primer píxel en los dos modos (también mientras se decide),
## así que el modo B no tiene ningún retraso. El único retraso es el inicio del disparo
## en el modo A, que es justo lo que permite distinguir los dos gestos.

enum Gesture { NONE, PENDING, FIRE, LOOK }

const ZONE_START := 0.42      # fracción del ancho a partir de la que empieza la zona
const STICK_RADIUS_FRAC := 0.12
const STICK_MAX_RATE := deg_to_rad(300.0)

var player: Player
var button: FireButton
var gesture := Gesture.NONE
var origin := Vector2.ZERO
var current := Vector2.ZERO
var down_ms := 0
var max_travel := 0.0

# Contadores para depurar y para las pruebas.
var look_gestures := 0
var fire_gestures := 0


func hit_test(pos: Vector2) -> bool:
	return pos.x >= screen.x * ZONE_START


func editor_hit_test(_pos: Vector2) -> bool:
	return false


func _now() -> int:
	return Time.get_ticks_msec()


func _slop_px() -> float:
	return float(Settings.get_value("look_slop")) * screen.y


func _hold_ms() -> int:
	return int(Settings.get_value("fire_hold_ms"))


func _sensitivity_per_px() -> float:
	# 1.0 de sensibilidad = arrastrar la altura de la pantalla gira 180 grados.
	# "Sensibilidad de apuntado": se aplica mientras disparas (modo A).
	var aim := float(Settings.get_value("aim_sensitivity")) if gesture == Gesture.FIRE else 1.0
	return float(Settings.get_value("look_sensitivity")) * aim * PI / maxf(screen.y, 1.0)


## Gira la cámara con el dedo que mantiene un botón (apuntar, disparar), con las mismas opciones que la zona.
static func drag_look(p: Player, delta: Vector2, height: float, aimed: bool) -> void:
	var k := float(Settings.get_value("look_sensitivity")) * (float(Settings.get_value("aim_sensitivity")) if aimed else 1.0) * PI / maxf(height, 1.0)
	p.add_look(delta.x * k, delta.y * k * (-1.0 if Settings.get_value("invert_y") else 1.0))


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	origin = pos
	current = pos
	down_ms = _now()
	max_travel = 0.0
	gesture = Gesture.PENDING
	if _hold_ms() <= 0:
		_start_fire()
	queue_redraw()


func touch_drag(index: int, pos: Vector2, _relative: Vector2) -> void:
	if index != finger:
		return
	# Si el tiempo de mantener ya se cumplió con el dedo quieto, se decide ANTES de moverse.
	_check_hold()
	var delta := pos - current
	current = pos
	max_travel = maxf(max_travel, pos.distance_to(origin))
	if gesture == Gesture.PENDING and max_travel > _slop_px():
		gesture = Gesture.LOOK
		look_gestures += 1
	if Settings.get_value("look_mode") == "drag" and player:
		var k := _sensitivity_per_px()
		var inv := -1.0 if Settings.get_value("invert_y") else 1.0
		player.add_look(delta.x * k, delta.y * k * inv)
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	# Pulsación mantenida que termina antes del siguiente fotograma: no se pierde.
	_check_hold()
	if gesture == Gesture.FIRE:
		if player and not (button and button.is_active()):
			player.weapons.trigger_up()
	elif gesture == Gesture.PENDING and bool(Settings.get_value("tap_fires")) and player \
			and (player.weapons.item != null or not player.weapons.weapon().automatic):
		# Decidido por Sergio: un toque rápido dispara un tiro, solo con armas semiautomáticas.
		player.weapons.trigger_down()
		player.weapons.trigger_up()
	finger = -1
	gesture = Gesture.NONE
	queue_redraw()


func cancel() -> void:
	if finger != -1 and gesture == Gesture.FIRE and player:
		player.weapons.trigger_up()
	finger = -1
	gesture = Gesture.NONE
	queue_redraw()


func _check_hold() -> void:
	if gesture == Gesture.PENDING and _now() - down_ms >= _hold_ms() and max_travel <= _slop_px():
		_start_fire()


func _start_fire() -> void:
	gesture = Gesture.FIRE
	fire_gestures += 1
	if player:
		player.weapons.trigger_down()
	queue_redraw()


func is_firing() -> bool:
	return gesture == Gesture.FIRE


func _process(delta: float) -> void:
	if not is_active():
		return
	_check_hold()
	if player == null or Settings.get_value("look_mode") != "stick":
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
	var col := Color(1, 1, 1, 0.5)
	match gesture:
		Gesture.FIRE: col = Color(1, 0.3, 0.2, 0.85)
		Gesture.LOOK: col = Color(0.3, 0.7, 1.0, 0.75)
	var stick: bool = Settings.get_value("look_mode") == "stick"
	draw_arc(origin if stick else current, r, 0, TAU, 32, col, maxf(2.0, unit * 0.005), true)
	if stick:
		draw_arc(origin, unit * STICK_RADIUS_FRAC, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0, true)
		draw_circle(current, r * 0.4, col)
