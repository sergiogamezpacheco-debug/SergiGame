class_name ItemSlot
extends TouchControl
## Uno de los tres rectángulos del inventario médico, arriba a la izquierda: botiquín, pastillas o adrenalina. Un toque lo saca
## y otro lo guarda; manteniéndolo pulsado se suelta una unidad al suelo. No entra en el editor de controles.

const W := 0.15
const H := 0.082
const TOP := 0.295

var gear: Gear
var id := ""
var row := 0
var _held := -1.0                 # segundos pulsado
var _shown := []


func setup(g: Gear, p_id: String, p_row: int) -> void:
	gear = g
	id = p_id
	row = p_row
	name = "hueco_" + id


func apply_layout(s: Vector2) -> void:
	super(s)
	center = Vector2(unit * (0.018 + W * 0.5), s.y * TOP + unit * (H * 0.5 + row * (H + 0.01)))


func half_extent() -> Vector2:
	return Vector2(W, H) * unit * 0.5


func rect() -> Rect2:
	return Rect2(center - half_extent(), half_extent() * 2.0)


func hit_test(pos: Vector2) -> bool:
	return rect().grow(unit * 0.005).has_point(pos)


func editor_hit_test(_pos: Vector2) -> bool:
	return false


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	_held = 0.0


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	if _held >= 0.0:
		gear.medkit.toggle(id)
	_held = -1.0


func cancel() -> void:
	finger = -1
	_held = -1.0


func _process(delta: float) -> void:
	if _held >= 0.0:
		_held += delta
		if _held >= SupplyConfig.HOLD_TO_DROP:
			_held = -1.0
			gear.drop_item(id)
	var hands := gear.medkit
	var now := [gear.kit.carried(id), hands.held == id, snappedf(hands.time, 0.03) if hands.is_working() and hands.using == id else -1.0,
		snappedf(_held, 0.03), ceili(gear.player.adrenaline) if id == "adrenaline" else 0, gear.kit.plates if row == 0 else 0]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if editing:
		return
	var n := gear.kit.carried(id)
	var top: int = FieldKit.MEDICAL[id][1]
	var hands := gear.medkit
	var on := hands.held == id
	var r := rect()
	var a := 1.0 if n > 0 else 0.35
	draw_rect(r, Color(0.16, 0.10, 0.06, 0.78) if on else Color(0.03, 0.03, 0.04, 0.5))
	if _held > 0.12:
		draw_rect(Rect2(r.position, Vector2(r.size.x * _held / SupplyConfig.HOLD_TO_DROP, r.size.y)), Color(1.0, 0.5, 0.2, 0.35))
	if hands.is_working() and hands.using == id:
		draw_rect(Rect2(r.position, Vector2(r.size.x * hands.time / hands.duration(), r.size.y)), Color(0.4, 1.0, 0.5, 0.3))
	draw_rect(r, Color(UiTheme.AMBER, 0.95) if on else Color(1, 1, 1, 0.35), false, maxf(2.0, unit * (0.005 if on else 0.003)))
	_icon(r.position + Vector2(r.size.x * 0.3, r.size.y * 0.5), r.size.y * 0.33, a)
	# Un punto por cada uno que cabe, lleno si se lleva.
	for i in top:
		var c := Vector2(r.position.x + r.size.x * 0.76, r.get_center().y + (i - (top - 1) * 0.5) * r.size.y * 0.26)
		draw_circle(c, r.size.y * 0.09, Color.WHITE if i < n else Color(1, 1, 1, 0.18))
	if id == "adrenaline" and gear.player.adrenaline > 0.0:
		_text("%d s" % ceili(gear.player.adrenaline), Vector2(r.end.x + unit * 0.012, r.get_center().y), 0.032, Color(1.0, 0.8, 0.3))
	if row == 0 and gear.kit.plates > 0:
		var p := Vector2(r.end.x + unit * 0.03, r.position.y + unit * 0.02)
		draw_rect(Rect2(p - Vector2(unit * 0.018, unit * 0.012), Vector2(unit * 0.036, unit * 0.024)), Color(0.62, 0.65, 0.68))
		_text("×%d" % gear.kit.plates, p + Vector2(unit * 0.026, 0), 0.03, Color.WHITE)


func _icon(c: Vector2, k: float, a: float) -> void:
	match id:
		"medkit":
			draw_rect(Rect2(c - Vector2(k * 1.15, k * 0.8), Vector2(k * 2.3, k * 1.7)), Color(1, 1, 1, a))
			draw_rect(Rect2(c - Vector2(k * 0.4, k * 1.1), Vector2(k * 0.8, k * 0.34)), Color(1, 1, 1, a), false, maxf(2.0, k * 0.14))
			for s: Vector2 in [Vector2(k * 0.55, k * 0.18), Vector2(k * 0.18, k * 0.55)]:
				draw_rect(Rect2(c + Vector2(0, k * 0.05) - s, s * 2.0), Color(0.88, 0.12, 0.10, a))
		"pills":
			draw_rect(Rect2(c + Vector2(-k * 0.62, -k * 0.55), Vector2(k * 1.24, k * 1.6)), Color(0.95, 0.5, 0.15, a))
			draw_rect(Rect2(c + Vector2(-k * 0.75, -k * 1.05), Vector2(k * 1.5, k * 0.45)), Color(1, 1, 1, a))
			draw_rect(Rect2(c + Vector2(-k * 0.62, -k * 0.15), Vector2(k * 1.24, k * 0.75)), Color(1, 1, 1, a))
			for s: Vector2 in [Vector2(k * 0.27, k * 0.09), Vector2(k * 0.09, k * 0.27)]:
				draw_rect(Rect2(c + Vector2(0, k * 0.22) - s, s * 2.0), Color(0.88, 0.12, 0.10, a))
		_:
			draw_set_transform(c, -0.6)
			draw_rect(Rect2(-k * 0.75, -k * 0.3, k * 1.35, k * 0.6), Color(1.0, 0.82, 0.15, a))
			draw_rect(Rect2(-k * 0.2, -k * 0.3, k * 0.45, k * 0.6), Color(1.0, 0.45, 0.15, a))
			draw_rect(Rect2(-k * 1.15, -k * 0.42, k * 0.2, k * 0.84), Color(1, 1, 1, a))
			draw_line(Vector2(-k, 0), Vector2(-k * 0.7, 0), Color(1, 1, 1, a), k * 0.16)
			draw_line(Vector2(k * 0.6, 0), Vector2(k * 1.35, 0), Color(1, 1, 1, a), k * 0.1)
			draw_set_transform(Vector2.ZERO)


func _text(t: String, at: Vector2, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(unit * s)
	var o := at + Vector2(0, fs * 0.35)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
