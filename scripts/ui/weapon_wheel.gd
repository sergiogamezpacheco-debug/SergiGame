class_name WeaponWheelControl
extends TouchControl
## Rueda de armas (arriba a la derecha).
## Mantener pulsado el botón abre la rueda al instante, arrastrar hacia un arma la resalta
## y soltar la selecciona. Soltar sin arrastrar cierra la rueda sin cambiar de arma.
## Mientras la rueda está abierta el resto de controles siguen funcionando con los otros dedos.

const BUTTON_FRAC := 0.075
const WHEEL_FRAC := 0.24
const SELECT_DEADZONE := 0.28   # fracción del radio de la rueda que hay que arrastrar

var weapons: WeaponController
var open := false
var wheel_center := Vector2.ZERO
var start_pos := Vector2.ZERO
var finger_pos := Vector2.ZERO
var highlighted := -1


func _init() -> void:
	super()
	control_id = "wheel"


func button_radius() -> float:
	return unit * BUTTON_FRAC * user_scale


func wheel_radius() -> float:
	return unit * WHEEL_FRAC * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * button_radius()


func hit_test(pos: Vector2) -> bool:
	return pos.distance_to(center) <= button_radius() * 1.35


func slot_position(i: int) -> Vector2:
	var n := weapons.count() if weapons else 4
	var ang := -PI / 2.0 + TAU * float(i) / float(n)
	return wheel_center + Vector2(cos(ang), sin(ang)) * wheel_radius() * 0.66


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	open = true
	start_pos = pos
	finger_pos = pos
	highlighted = -1
	var r := wheel_radius()
	wheel_center = Vector2(clampf(center.x, r, screen.x - r), clampf(center.y, r, screen.y - r))
	queue_redraw()


func touch_drag(index: int, pos: Vector2, _relative: Vector2) -> void:
	if index != finger:
		return
	finger_pos = pos
	highlighted = -1
	if pos.distance_to(start_pos) >= wheel_radius() * SELECT_DEADZONE:
		# El arma más cercana al dedo; dirección desde el punto donde se apoyó.
		var dir := (pos - start_pos).normalized()
		var best := -2.0
		for i in weapons.count():
			var to_slot := (slot_position(i) - wheel_center).normalized()
			var d := dir.dot(to_slot)
			if d > best:
				best = d
				highlighted = i
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	if highlighted >= 0 and weapons:
		weapons.select(highlighted)
	open = false
	highlighted = -1
	queue_redraw()


func cancel() -> void:
	highlighted = -1
	super()


static func draw_silhouette(ci: CanvasItem, shape: Array, color: Color, at: Vector2, half_size: float) -> void:
	if shape.size() < 3:
		ci.draw_circle(at, half_size * 0.5, color)
		return
	var pts := PackedVector2Array()
	for p in shape:
		pts.append(at + Vector2(p) * half_size)
	ci.draw_colored_polygon(pts, color)
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, color.darkened(0.6), maxf(1.5, half_size * 0.06), true)


func _draw() -> void:
	var br := button_radius()
	if weapons == null:
		return
	var cur := weapons.current
	var w := weapons.get_weapon(cur)
	if not open:
		draw_circle(center, br, Color(0, 0, 0, 0.35))
		draw_arc(center, br, 0, TAU, 40, Color(1, 1, 1, 0.6), maxf(2.0, unit * 0.004), true)
		draw_silhouette(self, w.shape, w.color, center, br * 0.7)
	else:
		var wr := wheel_radius()
		draw_circle(wheel_center, wr, Color(0, 0, 0, 0.55))
		draw_arc(wheel_center, wr, 0, TAU, 64, Color(1, 1, 1, 0.5), 2.0, true)
		for i in weapons.count():
			var slot := slot_position(i)
			var wd := weapons.get_weapon(i)
			var sr := wr * 0.27
			var bg := Color(1, 1, 1, 0.35) if i == highlighted else Color(0, 0, 0, 0.4)
			draw_circle(slot, sr, bg)
			if i == cur:
				draw_arc(slot, sr, 0, TAU, 32, Color(1, 1, 1, 0.8), 2.0, true)
			if i == highlighted:
				draw_arc(slot, sr * 1.08, 0, TAU, 32, wd.color, maxf(3.0, unit * 0.007), true)
			draw_silhouette(self, wd.shape, wd.color, slot, sr * 0.8)
		var font := get_theme_default_font()
		var fs := int(unit * 0.035)
		var label: String = weapons.get_weapon(highlighted).display_name if highlighted >= 0 else "Arrastra y suelta"
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(font, wheel_center + Vector2(-tw * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_editor_frame()
