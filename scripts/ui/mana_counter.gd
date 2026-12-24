class_name ManaCounter
extends Control
## Contador de Maná. Se actualiza solo con Progression, así que sirve igual en la partida que en los
## menús: basta con crearlo, darle un tamaño con set_unit() y añadirlo. Solo se redibuja al cambiar.

const PULSE_TIME := 0.25
const GAIN_TIME := 1.2      # cuánto se ve el "+N" que agrupa lo recogido seguido

var u := 720.0
var _pulse := 0.0
var _gain := 0
var _gain_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Progression.mana_changed.connect(_on_changed)
	Progression.game_reset.connect(queue_redraw)
	set_process(false)


## Lado corto de la pantalla: de él sale el tamaño, como en el resto del HUD.
func set_unit(unit: float) -> void:
	u = unit
	custom_minimum_size = Vector2(u * 0.3, u * 0.055)
	queue_redraw()


func _on_changed(_total: int, delta: int) -> void:
	if delta > 0:
		_gain += delta
		_gain_left = GAIN_TIME
		_pulse = PULSE_TIME
		set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_pulse = maxf(_pulse - delta, 0.0)
	_gain_left -= delta
	if _gain_left <= 0.0:
		_gain = 0
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var k := _pulse / PULSE_TIME
	var h := u * 0.055
	var c := Vector2(h * 0.45, h * 0.5)
	var r := h * (0.4 + 0.1 * k)
	if k > 0.0:
		draw_circle(c, r * (1.0 + 0.6 * (1.0 - k)), Color(ManaOrbs.last_color, 0.45 * k))
	# Cristal con los tres colores: es una sola moneda.
	var top := c + Vector2(0, -r)
	var low := c + Vector2(0, r)
	var left := c + Vector2(-r * 0.7, 0)
	var right := c + Vector2(r * 0.7, 0)
	draw_colored_polygon(PackedVector2Array([top, c, left]), ManaOrbs.COLORS[0])
	draw_colored_polygon(PackedVector2Array([top, right, c]), ManaOrbs.COLORS[1])
	draw_colored_polygon(PackedVector2Array([left, right, low]), ManaOrbs.COLORS[2])
	var font := UiTheme.bold_font()
	var fs := int(u * 0.045)
	var at := Vector2(h * 0.95, h * 0.5 + fs * 0.35)
	var text := str(Progression.mana())
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE.lerp(ManaOrbs.last_color, k * 0.7))
	if _gain > 0:
		at.x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * 0.25
		var a := minf(_gain_left / 0.4, 1.0)
		var small := int(fs * 0.75)
		draw_string_outline(font, at, "+%d" % _gain, HORIZONTAL_ALIGNMENT_LEFT, -1, small, 4, Color(0, 0, 0, 0.6 * a))
		draw_string(font, at, "+%d" % _gain, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(UiTheme.AMBER, a))
