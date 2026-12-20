class_name SpecialButton
extends TouchControl
## Botón especial redondo (Matadora: escopeta/motosierra; Hojas gemelas: lanzar/recoger púas).
## Solo aparece y responde con un arma que lo usa. El gesto es instantáneo: actúa al apoyar
## el dedo, y como cualquier control táctil se puede pulsar a la vez que se mueve y dispara.

var weapons: WeaponController
var presses := 0


func _init() -> void:
	super()
	control_id = "special"


func radius_px() -> float:
	return unit * 0.075 * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * radius_px()


func shown() -> bool:
	return weapons != null and weapons.count() > 0 and weapons.weapon().has_special


func hit_test(pos: Vector2) -> bool:
	return shown() and pos.distance_to(center) <= radius_px() * 1.25


func editor_hit_test(pos: Vector2) -> bool:
	return pos.distance_to(center) <= radius_px() * 1.25


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	presses += 1
	weapons.special()
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index == finger:
		finger = -1
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not shown() and not editing:
		return
	var r := radius_px()
	var w: Weapon = weapons.weapon() if weapons and weapons.count() > 0 else null
	var ready := w == null or w.special_ready()
	var col: Color = w.color if w else Color(1, 0.5, 0.1)
	var fill := Color(0.06, 0.03, 0.03, 0.55 if not is_active() else 0.8)
	draw_circle(center, r, fill)
	draw_arc(center, r, 0, TAU, 32, col if ready else Color(0.4, 0.4, 0.4), maxf(3.0, unit * 0.006))
	if w and not ready:
		# Recarga: arco que se va llenando.
		var p := clampf(w.hud_meter(), 0.0, 1.0)
		draw_arc(center, r * 0.82, -PI / 2.0, -PI / 2.0 + TAU * p, 32, col, maxf(3.0, unit * 0.008))
	var text := w.special_label() if w else "ESPECIAL"
	var font := get_theme_default_font()
	var fs := int(unit * 0.026 * user_scale)
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(font, center + Vector2(-ts.x * 0.5, fs * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, Color(1, 1, 1, 0.95 if ready else 0.5))
	draw_editor_frame()
