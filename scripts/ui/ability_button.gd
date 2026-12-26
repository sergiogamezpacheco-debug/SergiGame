class_name AbilityButton
extends TouchControl
## Botón de una de las dos habilidades activas. Actúa al apoyar el dedo. Muestra lo que falta para poder
## repetirla, los usos guardados y si no llega la energía. Sin habilidad en su espacio no ocupa pantalla
## ni toques, salvo un aro tenue si el otro espacio sí se usa.

const FLASH_TIME := 0.35

var abilities: AbilityRunner
var slot := 0
var _flash := 0.0
var _flash_text := ""
var _shown := []   # lo último dibujado: solo se redibuja si cambia


func _ready() -> void:
	abilities.denied.connect(_on_denied)


func radius_px() -> float:
	return unit * 0.068 * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * radius_px()


func filled() -> bool:
	return abilities.slots[slot] != ""


func hit_test(pos: Vector2) -> bool:
	return filled() and pos.distance_to(center) <= radius_px() * 1.15


func editor_hit_test(pos: Vector2) -> bool:
	return pos.distance_to(center) <= radius_px() * 1.15


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	abilities.use(slot)
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index == finger:
		finger = -1
	queue_redraw()


func _on_denied(s: int, reason: String) -> void:
	if s == slot:
		_flash = FLASH_TIME
		_flash_text = {"energy": "SIN ENERGÍA", "useless": "VIDA LLENA"}.get(reason, "")


func _process(delta: float) -> void:
	if not filled():
		return
	_flash = maxf(_flash - delta, 0.0)
	var now := [abilities.uses(slot), snappedf(abilities.wait_left(slot), 0.05), abilities.has_energy(slot), _flash > 0.0, abilities.overloaded(slot)]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var r := radius_px()
	var line := maxf(3.0, unit * 0.006)
	if not filled():
		if editing or abilities.any_equipped():
			draw_circle(center, r, Color(0.06, 0.03, 0.03, 0.25))
			draw_arc(center, r, 0, TAU, 32, Color(0.6, 0.5, 0.45, 0.35), line)
			if editing:
				_text("HABILIDAD %d" % (slot + 1), 0.0, 0.02, Color(1, 1, 1, 0.9))
		draw_editor_frame()
		return
	var uses := abilities.uses(slot)
	var energy := abilities.has_energy(slot)
	var ready := uses > 0 and energy
	draw_circle(center, r, Color(0.06, 0.03, 0.03, 0.8 if is_active() else 0.6))
	draw_arc(center, r, 0, TAU, 32, Color(1, 0.2, 0.15) if _flash > 0.0 else (UiTheme.ORANGE if ready else Color(0.4, 0.4, 0.4)), line)
	if ready and abilities.overloaded(slot):
		draw_arc(center, r * 1.12, 0, TAU, 32, EnergyOrbs.ENERGY_COLOR, line)   # saldrá sobrecargada
	if abilities.wait_left(slot) > 0.0:
		draw_arc(center, r * 0.86, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - abilities.wait_ratio(slot)), 32, UiTheme.ORANGE, line)
	_text(abilities.definition(slot).get("label", abilities.definition(slot)["name"]), -0.12, 0.024, Color(1, 1, 1, 0.95 if ready else 0.5))
	if uses == 0:
		_text("%d s" % ceili(abilities.wait_left(slot)), 0.45, 0.03, UiTheme.AMBER)
	else:
		_text(str(roundi(abilities.cost(slot))), 0.45, 0.028, EnergyOrbs.ENERGY_COLOR if energy else Color(1, 0.3, 0.25))
	# Usos guardados, si puede tener más de uno.
	var most := abilities.max_uses(slot)
	for i in most if most > 1 else 0:
		draw_circle(center + Vector2((i - (most - 1) * 0.5) * r * 0.3, -r * 0.52), r * 0.09, UiTheme.AMBER if i < uses else Color(0.4, 0.35, 0.3))
	if _flash > 0.0 and _flash_text != "":
		_text(_flash_text, -1.25, 0.026, Color(1, 0.45, 0.35))
	draw_editor_frame()


## Texto centrado; y en radios desde el centro y tamaño en partes de la pantalla.
func _text(text: String, y: float, size: float, color: Color) -> void:
	var font := get_theme_default_font()
	var fs := int(unit * size * user_scale)
	var at := center + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, y * radius_px() + fs * 0.35)
	at.x = minf(at.x, screen.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - unit * 0.01)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.7 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
