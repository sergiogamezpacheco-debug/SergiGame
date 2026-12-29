class_name MedkitButton
extends TouchControl
## Botón de botiquín, a la izquierda, solo en el modo Zombis: la cruz, cuántos quedan y las chapas de refuerzo debajo. Se
## enciende cuando sirve de algo; si no, ni responde ni quita sitio a la cámara. No entra en el editor de controles.

const PLACE := Vector2(0.062, 0.40)

var kit: FieldKit
var hands: MedkitHands
var _shown := []


func setup(p_kit: FieldKit, p_hands: MedkitHands) -> void:
	kit = p_kit
	hands = p_hands
	name = "medkit"


func apply_layout(s: Vector2) -> void:
	super(s)
	center = clamp_center(PLACE * s)


func half_extent() -> Vector2:
	return Vector2.ONE * unit * 0.062


func hit_test(pos: Vector2) -> bool:
	return hands.can_use() and pos.distance_to(center) < unit * 0.075


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	hands.start()


func touch_up(_index: int, _pos: Vector2) -> void:
	finger = -1


func _process(_delta: float) -> void:
	var now := [kit.medkits, kit.plates, hands.can_use(), snappedf(hands.time, 0.02)]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if editing:
		return
	var r := half_extent().x
	var on := hands.can_use() or hands.is_working()
	var a := 1.0 if on else (0.55 if kit.medkits > 0 else 0.3)
	draw_circle(center, r, Color(0.05, 0.03, 0.03, 0.62 * a + 0.1))
	draw_arc(center, r, 0, TAU, 40, Color(0.95, 0.3, 0.25, a) if on else Color(0.8, 0.8, 0.8, a * 0.7), maxf(2.0, unit * 0.004))
	var k := r * 0.42
	for s: Vector2 in [Vector2(k, k * 0.34), Vector2(k * 0.34, k)]:
		draw_rect(Rect2(center - s, s * 2.0), Color(0.95, 0.22, 0.18, a))
	if hands.is_working():
		draw_arc(center, r * 0.86, -PI * 0.5, -PI * 0.5 + TAU * hands.time / SupplyConfig.MEDKIT_TIME, 32, Color.WHITE, unit * 0.008)
	_label(str(kit.medkits), center + Vector2(r * 0.72, r * 0.72), 0.036, Color(1, 1, 1, maxf(a, 0.6)))
	if kit.plates > 0:
		var p := center + Vector2(-r * 0.35, r * 1.42)
		draw_rect(Rect2(p - Vector2(r * 0.3, r * 0.2), Vector2(r * 0.6, r * 0.4)), Color(0.62, 0.65, 0.68))
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			draw_circle(p + c * Vector2(r * 0.21, r * 0.12), r * 0.035, Color(0.2, 0.2, 0.22))
		_label("×%d" % kit.plates, p + Vector2(r * 0.68, 0), 0.03, Color.WHITE)


func _label(t: String, at: Vector2, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(unit * s)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := at + Vector2(-w * 0.5, fs * 0.35)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
