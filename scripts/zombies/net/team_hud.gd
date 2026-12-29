class_name TeamHud
extends Control
## Los compañeros en una partida en grupo: lista con su vida y su estado, y sobre cada uno su nombre y a cuántos metros
## está (o una flecha en el borde). Un abatido se ve en rojo con los segundos que le quedan. También avisa de los cortes.
## Solo dibuja, y deja libre el centro de la pantalla.

const SHOWN := 0.30               # ancho de la lista, en partes del lado corto

var coop: CoopMatch
var x: Node
var _u := 720.0
var _t := 0.0


func setup(c: CoopMatch) -> void:
	coop = c
	x = c.x
	name = "team_hud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	coop.connection_back.connect(func() -> void: x.match_hud.say("CONEXIÓN RECUPERADA", "", ZombieMenu.GREEN, 2.2, 0.044))
	coop.net.promoted.connect(func() -> void: x.match_hud.say("AHORA ERES EL ANFITRIÓN", "El anterior ha perdido la conexión", UiTheme.AMBER, 3.0, 0.044))
	coop.net.dropped.connect(func(uid: String) -> void: _notice(uid, "HA PERDIDO LA CONEXIÓN", "Si vuelve a tiempo, sigue en la partida"))
	coop.net.returned.connect(func(uid: String) -> void: _notice(uid, "HA VUELTO", ""))
	coop.net.left.connect(func(uid: String) -> void: _notice(uid, "HA DEJADO LA PARTIDA", ""))


func _notice(uid: String, what: String, sub: String) -> void:
	var r: RemotePlayer = coop.remotes.get(uid)
	if r:
		_names[uid] = r.title
	if _names.has(uid):
		x.match_hud.say("%s %s" % [String(_names[uid]).to_upper(), what], sub, UiTheme.AMBER, 2.8, 0.042)


var _names := {}


## [texto, color] de lo que le pasa a un compañero.
func state_of(uid: String) -> Array:
	var d: PlayerDown = coop.downs[uid]
	if d.away:
		return ["SIN CONEXIÓN", Color(0.65, 0.65, 0.65)]
	if d.dead:
		return ["MUERTO", Color(0.75, 0.4, 0.4)]
	if d.down:
		return ["ABATIDO %d s" % ceili(d.left), Color(1.0, 0.35, 0.25)]
	if x.rescue and x.rescue.riding(d.player):
		return ["A BORDO", ZombieMenu.GREEN]
	return ["%d" % ceili(d.player.health), Color.WHITE]


func _process(delta: float) -> void:
	_t += delta
	for uid: String in coop.remotes:
		_names[uid] = coop.remotes[uid].title
	queue_redraw()


func _draw() -> void:
	_u = minf(size.x, size.y)
	if _u < 50.0:
		return
	if coop.missing:
		_text("SIN CONEXIÓN: intentando volver%s" % ".".repeat(1 + int(_t * 2.0) % 3), Vector2(size.x * 0.5, size.y * 0.80), 0.036, UiTheme.AMBER)
	_list()
	var cam := get_viewport().get_camera_3d()
	if cam:
		for uid: String in coop.remotes:
			_mark(cam, uid)


func _list() -> void:
	var w := _u * SHOWN
	var h := _u * 0.052
	var at := Vector2(size.x * 0.98 - w, size.y * TOP)
	for uid: String in coop.remotes:
		var d: PlayerDown = coop.downs[uid]
		var st := state_of(uid)
		var pulse := 0.5 + 0.5 * sin(_t * 8.0) if d.down else 0.0
		draw_rect(Rect2(at, Vector2(w, h)), Color(0.05 + 0.4 * pulse, 0.03, 0.03, 0.55))
		var host: bool = coop.net.member(uid).get("host", false)
		_put(String(d.title).left(11) + ("  ★" if host else ""), at + Vector2(_u * 0.012, _u * 0.027), 0.026, Color.WHITE if not d.away else Color(0.65, 0.65, 0.65))
		var fs := int(_u * 0.024)
		_put(st[0], at + Vector2(w - _u * 0.012 - UiTheme.bold_font().get_string_size(st[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, _u * 0.027), 0.024, st[1])
		var k := clampf(d.player.health / d.player.health_max, 0.0, 1.0) if d.standing() else (d.left / ZombieRules.DOWN_TIME if d.down else 0.0)
		var bar := Rect2(at + Vector2(_u * 0.012, _u * 0.037), Vector2(w - _u * 0.024, _u * 0.007))
		draw_rect(bar, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(1.0, 0.3, 0.2) if d.down or k < 0.3 else (Color(0.4, 0.9, 0.45) if k > 0.6 else UiTheme.AMBER))
		at.y += h + _u * 0.008


const TOP := 0.27                  # bajo el botón del arma, a la derecha


func _mark(cam: Camera3D, uid: String) -> void:
	var d: PlayerDown = coop.downs[uid]
	var r: RemotePlayer = coop.remotes[uid]
	if d.away or d.dead or r.riding or (x.spectator.active() and x.spectator.watched == d):
		return
	var p := r.global_position + Vector3(0, 0.9 if d.down else 2.05, 0)
	var dist := cam.global_position.distance_to(p)
	var col := Color(1.0, 0.35, 0.25) if d.down else Color(0.55, 0.85, 1.0)
	var at := cam.unproject_position(p)
	if not cam.is_position_behind(p) and Rect2(Vector2.ZERO, size).grow(-_u * 0.05).has_point(at):
		var t := r.title if dist < 6.0 else "%s  %d m" % [r.title, roundi(dist)]
		_text(t, at - Vector2(0, _u * 0.018), 0.027, col)
		if d.down:
			draw_arc(at + Vector2(0, _u * 0.024), _u * 0.02, -PI * 0.5, -PI * 0.5 + TAU * d.left / ZombieRules.DOWN_TIME, 24, col, _u * 0.006)
			_text("+", at + Vector2(0, _u * 0.024), 0.034, Color.WHITE)
		else:
			draw_colored_polygon([at + Vector2(-_u * 0.008, 0), at + Vector2(_u * 0.008, 0), at + Vector2(0, _u * 0.01)], col)
		return
	var l := cam.to_local(p)
	var dir := Vector2(l.x, -l.y)
	if l.z > 0.0:
		dir.y = absf(dir.y) + 0.3 * absf(l.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	at = size * 0.5 + dir * Vector2(size.x * 0.43, size.y * 0.36)
	var s := (1.0 + 0.25 * sin(_t * 8.0)) if d.down else 0.75
	var side := dir.orthogonal() * _u * 0.02 * s
	draw_colored_polygon([at + dir * _u * 0.03 * s, at + side, at - side], col)
	_text("%s %d m" % [r.title, roundi(dist)], at - dir * _u * 0.03, 0.023, col)


func _text(t: String, at: Vector2, s: float, col: Color) -> void:
	var fs := int(_u * s)
	_put(t, at + Vector2(-UiTheme.bold_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.34), s, col)


func _put(t: String, at: Vector2, s: float, col: Color) -> void:
	var fs := int(_u * s)
	draw_string_outline(UiTheme.bold_font(), at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.75))
	draw_string(UiTheme.bold_font(), at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
