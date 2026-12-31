class_name KitHud
extends Control
## Avisos del equipo del jugador: poca munición, sin munición, vida recuperada y lo que se acaba de recoger. Solo dibuja.

var player: Player
var kit: FieldKit
var gesture: GestureHand
var _heal := 0.0
var _heal_left := 0.0
var _got := ""
var _got_left := 0.0
var _t := 0.0


func setup(p: Player, p_kit: FieldKit, hands: MedkitHands) -> void:
	player = p
	kit = p_kit
	name = "kit_hud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hands.healed.connect(func(n: float) -> void:
		_heal = n
		_heal_left = 1.8)


func picked(got: Array) -> void:
	note("+ " + SharedLoot.text(got))


func note(text: String) -> void:
	_got = text
	_got_left = 2.6


## "" si no hace falta avisar de nada.
func warning() -> String:
	var w := player.weapons.weapon()
	if not w.is_limited() or player.health <= 0.0:
		return ""
	if w.rounds_left() <= 0:
		return "SIN MUNICIÓN · CAMBIA DE ARMA"
	return "POCA MUNICIÓN" if FieldKit.is_low(w) else ""


func _process(delta: float) -> void:
	_t += delta
	_heal_left -= delta
	_got_left -= delta
	queue_redraw()


func _draw() -> void:
	var u := minf(size.x, size.y)
	if u < 50.0:
		return
	if _heal_left > 0.0:
		var a := minf(_heal_left * 2.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.9, 0.45, 0.13 * clampf(_heal_left - 0.8, 0.0, 1.0)))
		_text("+%d DE VIDA" % roundi(_heal), Vector2(size.x * 0.5, size.y * 0.46 - u * 0.03 * (1.8 - _heal_left)), u, 0.05, Color(0.5, 1.0, 0.6, a))
	if _got_left > 0.0:
		_text(_got, Vector2(size.x * 0.5, size.y * 0.715), u, 0.032, Color(SupplyMarkers.GREEN, minf(_got_left * 2.0, 1.0)))
	if gesture and gesture.is_reviving():
		var c := Vector2(size.x * 0.5, size.y * 0.36)
		draw_arc(c, u * 0.045, 0, TAU, 40, Color(0, 0, 0, 0.55), u * 0.014)
		draw_arc(c, u * 0.045, -PI * 0.5, -PI * 0.5 + TAU * gesture.progress(), 40, Color(0.45, 1.0, 0.55), u * 0.011)
		_text("REANIMANDO", c + Vector2(0, u * 0.075), u, 0.03, Color.WHITE)
	var w := warning()
	if w != "":
		var empty := not w.begins_with("POCA")
		_text(w, Vector2(size.x * 0.5, size.y * 0.385), u, 0.032, Color(1.0, 0.32, 0.22, 0.65 + 0.35 * sin(_t * 8.0)) if empty else Color(UiTheme.AMBER, 0.85))


func _text(t: String, at: Vector2, u: float, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(u * s)
	var o := at + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.34)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.75 * col.a))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
