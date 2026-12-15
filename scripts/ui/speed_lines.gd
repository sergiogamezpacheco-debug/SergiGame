class_name SpeedLines
extends Control
## Líneas de velocidad en los bordes de la pantalla cuando vas más rápido que corriendo.
## Solo en los bordes: el centro queda limpio para apuntar. Desactivable en ajustes.

const LINES := 22
const START_OVER_RUN := 3.0   # empiezan 3 m/s por encima de correr
const FULL_OVER_RUN := 18.0   # y están completas 18 m/s por encima

var player: Player
var strength := 0.0
var _seeds: Array[Vector2] = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in LINES:
		_seeds.append(Vector2(rng.randf() * TAU, rng.randf()))


func _process(delta: float) -> void:
	if player == null:
		return
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	var on := bool(Settings.get_value("speed_effects"))
	var run := player.move_speed()
	var target := clampf((hs - run - START_OVER_RUN) / (FULL_OVER_RUN - START_OVER_RUN), 0.0, 1.0) if on else 0.0
	strength = lerpf(strength, target, minf(delta * 8.0, 1.0))
	_t += delta * (1.0 + strength * 3.0)
	if strength > 0.01 or visible:
		queue_redraw()


func _draw() -> void:
	if strength <= 0.01:
		return
	var s := get_viewport_rect().size
	var c := s * 0.5
	var r_max := s.length() * 0.5
	for sd in _seeds:
		var phase := fmod(sd.y + _t * 1.7, 1.0)
		var dir := Vector2(cos(sd.x), sin(sd.x))
		var r0 := r_max * (0.62 + phase * 0.3)
		var r1 := r0 + r_max * 0.12 * strength
		var a := strength * 0.35 * sin(phase * PI)
		draw_line(c + dir * r0, c + dir * r1, Color(0.85, 0.9, 1.0, a), 2.0)
