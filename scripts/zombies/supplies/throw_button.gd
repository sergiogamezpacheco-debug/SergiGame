class_name ThrowButton
extends TouchControl
## Botón LANZAR, al lado del de botiquín. Solo aparece al apuntar de cerca a un compañero llevando algo que darle; el resto del
## tiempo no ocupa pantalla ni toques. Gris, con el motivo, si el otro no puede recibirlo. No entra en el editor de controles.

var over: HandOver
var _shown := []


func setup(h: HandOver) -> void:
	over = h
	name = "throw"


func apply_layout(s: Vector2) -> void:
	super(s)
	center = clamp_center(MedkitButton.PLACE * s + Vector2(unit * 0.138, 0))


func half_extent() -> Vector2:
	return Vector2.ONE * unit * 0.056


func hit_test(pos: Vector2) -> bool:
	return over.can_throw() and pos.distance_to(center) < unit * 0.066


func editor_hit_test(_pos: Vector2) -> bool:
	return false


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	over.throw_it()


func touch_up(_index: int, _pos: Vector2) -> void:
	finger = -1


func _process(_delta: float) -> void:
	var now := [over.target, over.blocked, over.can_throw()]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if editing or over.target == "":
		return
	var r := half_extent().x
	var a := 1.0 if over.can_throw() else 0.45
	draw_circle(center, r, Color(0.05, 0.03, 0.03, 0.62 * a + 0.1))
	draw_arc(center, r, 0, TAU, 36, Color(SupplyMarkers.GREEN, a), maxf(2.0, unit * 0.004))
	# Una cruz que sale volando.
	var c := center + Vector2(r * 0.2, -r * 0.3)
	var k := r * 0.26
	for s: Vector2 in [Vector2(k, k * 0.34), Vector2(k * 0.34, k)]:
		draw_rect(Rect2(c - s, s * 2.0), Color(0.95, 0.22, 0.18, a))
	for i in 3:
		var y := c.y - k * 0.6 + i * k * 0.6
		draw_line(Vector2(center.x - r * 0.62, y), Vector2(center.x - r * 0.24, y), Color(1, 1, 1, a * 0.8), maxf(2.0, unit * 0.003))
	_label("LANZAR" if over.blocked == "" else over.blocked, center + Vector2(0, r * 0.36), 0.021, Color(1, 1, 1, maxf(a, 0.7)))
	if over.coop.downs.has(over.target):
		_label(String(over.coop.downs[over.target].title).left(11), center + Vector2(0, r * 1.35), 0.026, Color(0.55, 0.85, 1.0))


func _label(t: String, at: Vector2, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(unit * s)
	var o := at + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.35)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
