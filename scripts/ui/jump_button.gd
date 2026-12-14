class_name JumpSlideButton
extends TouchControl
## Botón rectangular de salto y deslizamiento (abajo en el centro).
##
## Cómo distingue las pulsaciones sin añadir retrasos:
## - En el aire, una pulsación dentro de la ventana de doble toque hace el doble salto
##   en el MISMO instante de apoyar el dedo.
## - En el suelo, el salto sale al levantar el dedo si la pulsación fue corta. El único
##   "retraso" es lo que el dedo tarda en levantarse (un toque normal dura 50-120 ms);
##   no hay ningún temporizador de espera añadido.
## - Si el dedo sigue apoyado al cumplirse el umbral (170 ms por defecto, ajustable),
##   empieza el deslizamiento, que dura mientras se mantenga pulsado.

const W_FRAC := 0.46
const H_FRAC := 0.12

var player: Player
var press_ms := 0
var last_press_ms := -100000
var consumed := false
var sliding_from_button := false


func _init() -> void:
	super()
	control_id = "jump"


func size_px() -> Vector2:
	return Vector2(unit * W_FRAC, unit * H_FRAC) * user_scale


func half_extent() -> Vector2:
	return size_px() * 0.5


func hit_test(pos: Vector2) -> bool:
	var h := half_extent()
	# Margen extra para no perder toques que caen justo en el borde.
	return Rect2(center - h, h * 2).grow(unit * 0.03).has_point(pos)


func _now() -> int:
	return Time.get_ticks_msec()


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	var now := _now()
	press_ms = now
	consumed = false
	sliding_from_button = false
	if player and not player.can_ground_jump():
		var window := int(Settings.get_value("double_tap_window_ms"))
		if now - last_press_ms <= window:
			consumed = player.request_double_jump()
	last_press_ms = now
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_active() or consumed or player == null:
		return
	if _now() - press_ms >= int(Settings.get_value("slide_hold_ms")) and player.is_on_floor():
		if player.start_slide():
			consumed = true
			sliding_from_button = true
			queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	if player:
		if sliding_from_button:
			player.stop_slide()
		elif not consumed and _now() - press_ms < int(Settings.get_value("slide_hold_ms")):
			player.request_jump()
	sliding_from_button = false
	consumed = false
	queue_redraw()


func _draw() -> void:
	var h := half_extent()
	var rect := Rect2(center - h, h * 2)
	var fill := Color(1, 1, 1, 0.35) if is_active() else Color(0, 0, 0, 0.30)
	draw_rect(rect, fill, true)
	draw_rect(rect, Color(1, 1, 1, 0.6), false, maxf(2.0, unit * 0.005))
	# Icono: flecha arriba (salto) a la izquierda y flecha horizontal baja (deslizar) a la derecha.
	var s := h.y * 0.55
	var a := center + Vector2(-h.x * 0.35, 0)
	draw_colored_polygon(PackedVector2Array([a + Vector2(0, -s), a + Vector2(s * 0.8, s * 0.4), a + Vector2(-s * 0.8, s * 0.4)]), Color(1, 1, 1, 0.8))
	var b := center + Vector2(h.x * 0.35, s * 0.3)
	draw_line(b + Vector2(-s, 0), b + Vector2(s * 0.6, 0), Color(1, 1, 1, 0.8), maxf(2.0, s * 0.25))
	draw_colored_polygon(PackedVector2Array([b + Vector2(s, 0), b + Vector2(s * 0.4, -s * 0.4), b + Vector2(s * 0.4, s * 0.4)]), Color(1, 1, 1, 0.8))
	draw_editor_frame()
