class_name RescueHud
extends Control
## La zona de extracción: rombo verde con la distancia, o una flecha en el borde si queda fuera de la pantalla. Solo dibuja.

var rescue: Rescue
var _u := 720.0
var _t := 0.0


func setup(r: Rescue) -> void:
	rescue = r
	name = "rescue_hud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Texto de la línea de arriba, para MatchHud.
func status() -> Array[String]:
	match rescue.stage:
		Rescue.RADIO, Rescue.APPROACH:
			var left := RescueConfig.FLIGHT + RescueConfig.RADIO - rescue.time if rescue.stage == Rescue.RADIO else RescueConfig.FLIGHT - rescue.time
			return ["RESCATE EN CAMINO", "Aterriza en %s" % MatchHud.clock(maxf(left, 0.0))]
		Rescue.BOARD:
			var n := rescue.count()
			return ["AL HELICÓPTERO", "Civiles %d/%d   Equipo %d/%d" % [n[0], n[1], n[2], n[3]]]
		Rescue.CLOSE: return ["TODOS DENTRO", "Despegando"]
	return ["", ""]


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	_u = minf(size.x, size.y)
	var cam := get_viewport().get_camera_3d()
	if _u < 50.0 or cam == null or rescue.stage < Rescue.RADIO or rescue.stage > Rescue.BOARD or rescue.riding(rescue.x.player):
		return
	var p := rescue.zone() + Vector3(0, 7.0, 0)
	var d := Vector2(rescue.zone().x - cam.global_position.x, rescue.zone().z - cam.global_position.z).length()
	var at := cam.unproject_position(p)
	var s := _u * (0.017 + 0.002 * sin(_t * 4.0))
	if not cam.is_position_behind(p) and Rect2(Vector2.ZERO, size).grow(-_u * 0.06).has_point(at):
		if d > 9.0:
			draw_colored_polygon([at - Vector2(0, s), at + Vector2(s, 0), at + Vector2(0, s), at - Vector2(s, 0)], ZombieMenu.GREEN)
			_text("EXTRACCIÓN  %d m" % roundi(d), at - Vector2(0, _u * 0.042), 0.03)
		return
	var l := cam.to_local(p)
	var dir := Vector2(l.x, -l.y)
	if l.z > 0.0:
		dir.y = absf(dir.y) + 0.3 * absf(l.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	at = size * 0.5 + dir * Vector2(size.x * 0.40, size.y * 0.33)
	var side := dir.orthogonal() * _u * 0.024
	draw_colored_polygon([at + dir * _u * 0.038, at + side, at - side], ZombieMenu.GREEN)
	_text("EXTRACCIÓN  %d m" % roundi(d), at - dir * _u * 0.035, 0.027)


func _text(t: String, at: Vector2, k: float) -> void:
	var f := UiTheme.bold_font()
	var fs := int(_u * k)
	var o := at + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.34)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.75))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ZombieMenu.GREEN)
