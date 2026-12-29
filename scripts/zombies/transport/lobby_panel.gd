class_name LobbyPanel
extends Control
## Lo que hay que saber en el helipuerto: el código de la sala, quién está y si ya ha subido, qué hacer ahora y los nombres
## sobre los compañeros. Es solo dibujo.

var lobby: Node
var _u := 720.0
var _note := ""
var _note_col := Color.WHITE
var _note_left := 0.0


func setup(l: Node) -> void:
	lobby = l
	name = "lobby_panel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(t: String, col: Color, time := 3.0) -> void:
	_note = t
	_note_col = col
	_note_left = time


func refresh() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_note_left = maxf(_note_left - delta, 0.0)
	queue_redraw()


## Qué toca hacer.
func hint() -> Array:
	var gone: Array = lobby.missing()
	var seated: bool = lobby.heli.riders.has(lobby.player)
	match int(lobby.stage):
		0:
			if not seated:
				return ["SUBE AL HELICÓPTERO", "Acércate a un portón y pulsa SUBIR"]
			if lobby.authority():
				return ["TODO LISTO" if gone.is_empty() else "A BORDO", "Pulsa DESPEGAR cuando quieras salir"]
			return ["A BORDO", "El anfitrión decide cuándo se despega"]
		1: return ["SALIDA EN %d" % ceili(maxf(lobby.left, 0.0)), "¡Sube ya! Quien no llegue irá solo a su asiento" if not seated else "Esperando a que suban todos"]
		2: return ["DESPEGANDO", ""]
	return ["", ""]


func _draw() -> void:
	_u = minf(size.x, size.y)
	if _u < 50.0 or lobby == null:
		return
	var h := hint()
	_text(h[0], Vector2(size.x * 0.5, size.y * 0.10), 0.055, UiTheme.AMBER)
	_text(h[1], Vector2(size.x * 0.5, size.y * 0.10 + _u * 0.05), 0.032, Color.WHITE)
	if _note_left > 0.0:
		_text(_note, Vector2(size.x * 0.5, size.y * 0.27), 0.038, Color(_note_col, minf(_note_left * 2.0, 1.0)))
	var net: NetSession = lobby.net
	if net == null:
		return
	var x := size.x * 0.03
	var y := size.y * 0.05
	var w := _u * 0.56
	var rows := net.members.size()
	var box := Rect2(x, y, w, _u * (0.135 + 0.052 * rows))
	draw_rect(box, Color(0.03, 0.05, 0.03, 0.72))
	draw_rect(box, Color(ZombieMenu.GREEN, 0.5), false, maxf(1.0, _u * 0.003))
	_left("CÓDIGO DE LA SALA", Vector2(x + _u * 0.02, y + _u * 0.035), 0.026, Color(0.75, 0.8, 0.72))
	_left(RoomCode.pretty(net.code), Vector2(x + _u * 0.02, y + _u * 0.085), 0.056, Color.WHITE)
	for i in rows:
		var m: Dictionary = net.members[i]
		var at := Vector2(x + _u * 0.02, y + _u * (0.15 + 0.052 * i))
		var on: bool = m["online"]
		draw_circle(at + Vector2(_u * 0.008, -_u * 0.011), _u * 0.008, ZombieMenu.GREEN if on else Color(0.8, 0.25, 0.2))
		_left("%s%s" % [m["name"], "  ★" if m["host"] else ""], at + Vector2(_u * 0.03, 0), 0.034, Color.WHITE if m["uid"] == net.me else Color(0.86, 0.88, 0.84))
		var st := "A BORDO" if lobby._seats.has(m["uid"]) else "EN LA BASE"
		if not on:
			st = "SIN CONEXIÓN"
		var ms := int(net.ping.get(m["uid"], -1)) if on and m["uid"] != net.me else -1
		_right(st + ("  %d ms" % ms if ms > 0 else ""), Vector2(x + w - _u * 0.02, at.y), 0.026, UiTheme.AMBER if st == "A BORDO" else Color(0.7, 0.72, 0.68))
	var cam := get_viewport().get_camera_3d()
	if cam == null or lobby.stage >= 3:
		return
	for uid: String in lobby.remotes:
		var r: RemotePlayer = lobby.remotes[uid]
		var p := r.global_position + Vector3(0, 2.05 if not r.riding else 1.55, 0)
		if not r.away and not cam.is_position_behind(p):
			_text(r.title, cam.unproject_position(p), 0.03, Color.WHITE)


func _text(t: String, at: Vector2, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(_u * s)
	_put(t, at - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, -fs * 0.34), fs, col)


func _left(t: String, at: Vector2, s: float, col: Color) -> void:
	_put(t, at, int(_u * s), col)


func _right(t: String, at: Vector2, s: float, col: Color) -> void:
	var fs := int(_u * s)
	_put(t, at - Vector2(UiTheme.bold_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 0), fs, col)


func _put(t: String, at: Vector2, fs: int, col: Color) -> void:
	if t == "":
		return
	var f := UiTheme.bold_font()
	draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.75 * col.a))
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
