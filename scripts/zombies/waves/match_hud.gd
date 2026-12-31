class_name MatchHud
extends Control
## Lo que hay que saber durante una partida: oleada, enemigos que quedan o tiempo hasta la siguiente, estado de los cuatro
## civiles, avisos grandes y la pantalla de abatido. Todo es dibujo: no ocupa toques.

const DANGER_EVERY := 6.0

var waves: ZombieWaves
var rescue: Rescue
var refuge: ZombieRefuge
var down: PlayerDown
var squad: ZombieSquad
var spectator: SpectatorView
var notice := ""
var notice_sub := ""
var _notice_left := 0.0
var _notice_size := 0.075
var _notice_color := Color.WHITE
var _danger_wait := {}        # civil -> segundos hasta poder repetir su aviso
var _climb_wait := 0.0
var _t := 0.0
var _u := 720.0


func setup(p_waves: ZombieWaves, p_refuge: ZombieRefuge, p_down: PlayerDown, p_squad: ZombieSquad, p_spectator: SpectatorView) -> void:
	waves = p_waves
	refuge = p_refuge
	down = p_down
	squad = p_squad
	spectator = p_spectator
	squad.member_downed.connect(func(m: PlayerDown) -> void:
		if m != down:
			say("%s ABATIDO" % squad.name_of(m), "Acércate y reanímalo: tiene %d segundos" % int(ZombieRules.DOWN_TIME), Color(1.0, 0.35, 0.25), 2.6, 0.055))
	squad.member_died.connect(func(m: PlayerDown) -> void:
		if m != down:
			say("%s HA MUERTO" % squad.name_of(m), "El rescate sigue sin él" if waves.game.state == "rescue" else "Volverá en la próxima oleada", Color(1.0, 0.35, 0.25), 2.6, 0.055))
	name = "match_hud"
	add_to_group("climb_watch")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	waves.wave_started.connect(func(n: int) -> void:
		say("OLEADA %d" % n, "Última oleada" if n == WaveConfig.count() else "%d zombis" % WaveConfig.total(n), Color(1.0, 0.35, 0.2), 3.2)
		Sfx.play("zombi_alerta1", 0.7, 2.0))
	waves.wave_cleared.connect(func(n: int) -> void:
		if n < WaveConfig.count():
			say("OLEADA %d SUPERADA" % n, "Descanso: repara los tablones y mira cómo están los civiles", ZombieMenu.GREEN, 3.6))
	waves.countdown.connect(func(s: int) -> void:
		say(str(s), "Llega la oleada %d" % (waves.game.wave + 1), UiTheme.AMBER, 0.95)
		Sfx.play("empty", 1.3, -4.0))


## Cajas del ejército.
func watch_supplies(s: SupplyDrops) -> void:
	s.flight.connect(func(spots: Array) -> void:
		say("HELICÓPTERO EN CAMINO", "Suministros %s" % SupplyDrops.side_name(spots[0]).to_lower() if spots.size() == 1 else "Trae %d cajas" % spots.size(), SupplyMarkers.GREEN, 3.0, 0.055)
		Sfx.play("warn", 0.7, 0.0))
	s.incoming.connect(func(c: SupplyCrate) -> void:
		say("CAJA %s" % SupplyDrops.side_name(c.ground), "Cae a %d m de la casa" % roundi(s.from_house(c.ground)), SupplyMarkers.GREEN, 3.0, 0.05))
	s.landed.connect(func(_c: SupplyCrate, heard: int) -> void:
		say("CAJA EN EL SUELO", "El golpe ha atraído zombis" if heard > 0 else "", Color(1.0, 0.45, 0.25) if heard > 0 else SupplyMarkers.GREEN, 2.2, 0.044))
	s.opened.connect(func(c: SupplyCrate) -> void: say("CAJA %s" % c.kind, SharedLoot.text(c.loot.lots), SupplyMarkers.GREEN, 2.2, 0.044))
	s.lost.connect(func(_c: SupplyCrate) -> void: say("CAJA PERDIDA", "Nadie la ha recogido a tiempo", Color(0.8, 0.8, 0.8), 2.2, 0.044))


## Uno ha empezado a trepar por la casa (lo llama cada zombi, por el grupo "climb_watch").
func on_climb(z: Zombie) -> void:
	if _climb_wait > 0.0 or down.down:
		return
	_climb_wait = 9.0
	if _notice_left <= 0.6:
		say("¡TREPAN POR LA CASA!", "Vigila arriba, %s" % SupplyDrops.side_name(z.global_position).to_lower(), Color(1.0, 0.4, 0.22), 2.2, 0.05)


func reset() -> void:
	_climb_wait = 0.0
	_notice_left = 0.0
	_danger_wait.clear()


func say(big: String, small := "", col := Color.WHITE, time := 2.5, big_size := 0.075) -> void:
	_notice_size = big_size
	notice = big
	notice_sub = small
	_notice_color = col
	_notice_left = time


func _process(delta: float) -> void:
	_notice_left -= delta
	_climb_wait -= delta
	_t += delta
	for c in refuge.civilians:
		var wait := float(_danger_wait.get(c, 0.0)) - delta
		if c.alive and not c.threats.is_empty() and wait <= 0.0:
			if _notice_left <= 0.0:
				say("¡%s EN PELIGRO!" % String(c.who["name"]).to_upper(), "", Color(1.0, 0.3, 0.22), 1.6, 0.046)
			wait = DANGER_EVERY
		_danger_wait[c] = wait
	queue_redraw()


## Texto de la línea de arriba: [grande, pequeño].
func status() -> Array[String]:
	var g := waves.game
	if g == null:
		return ["", ""]
	match g.state:
		"preparing": return ["PREPÁRATE", "Oleada 1 en %s" % clock(waves.left)]
		"rest": return ["DESCANSO", "Oleada %d en %s" % [g.wave + 1, clock(waves.left)]]
		"rescue": return rescue.hud.status() if rescue else (["", ""] as Array[String])
		"wave":
			var n := waves.remaining()
			return ["OLEADA %d/%d" % [g.wave, WaveConfig.count()], "Queda 1 zombi" if n == 1 else "Quedan %d zombis" % n]
	return ["", ""]


static func clock(s: float) -> String:
	return "%d:%02d" % [ceili(s) / 60, ceili(s) % 60]


func _draw() -> void:
	_u = minf(size.x, size.y)
	if _u < 50.0:
		return
	_status()
	_civilians()
	if _notice_left > 0.0 and not down.down:
		var a := minf(_notice_left * 2.0, 1.0)
		_text(notice, Vector2(size.x * 0.5, size.y * 0.27), _notice_size, Color(_notice_color, a))
		if notice_sub != "":
			_text(notice_sub, Vector2(size.x * 0.5, size.y * 0.335), 0.034, Color(1, 1, 1, a))
	_climbers()
	_bombs()
	if down.down:
		_downed()
	elif spectator.active() and is_instance_valid(spectator.watched):
		_watching()


## Un aviso rojo sobre cada uno que esté en la pared, si se ve.
func _climbers() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var p := z.global_position + Vector3(0, 2.2, 0)
		if not z.scaling or cam.is_position_behind(p) or cam.global_position.distance_to(p) > 45.0:
			continue
		var at := cam.unproject_position(p)
		var s := _u * (0.016 + 0.003 * sin(_t * 10.0))
		draw_colored_polygon([at + Vector2(0, -s), at + Vector2(s, s * 0.6), at + Vector2(0, s * 0.15), at + Vector2(-s, s * 0.6)], Color(1.0, 0.25, 0.15, 0.9))


func _status() -> void:
	var s := status()
	if s[0] == "":
		return
	var w := _u * 0.42
	var r := Rect2(size.x * 0.5 - w * 0.5, _u * 0.018, w, _u * 0.098)
	_box(r, Color(0.05, 0.03, 0.03, 0.62), Color(0, 0, 0, 0))
	var calm := waves.resting() or waves.game.state == "rescue"
	_text(s[0], Vector2(size.x * 0.5, r.position.y + _u * 0.03), 0.038, ZombieMenu.GREEN if calm else Color(1.0, 0.45, 0.25))
	_text(s[1], Vector2(size.x * 0.5, r.position.y + _u * 0.07), 0.031, Color.WHITE)


## Los cuatro civiles, en fila bajo la línea de la oleada: nombre y vida.
func _civilians() -> void:
	var n := refuge.civilians.size()
	var w := _u * 0.135
	var gap := _u * 0.012
	var x := size.x * 0.5 - (n * w + (n - 1) * gap) * 0.5
	for c in refuge.civilians:
		var r := Rect2(x, _u * 0.125, w, _u * 0.05)
		var danger := c.alive and not c.threats.is_empty()
		var pulse := 0.5 + 0.5 * sin(_t * 9.0)
		_box(r, Color(0.55, 0.05, 0.03, 0.45 + 0.4 * pulse) if danger else Color(0.05, 0.03, 0.03, 0.55), Color(1, 0.3, 0.2, pulse) if danger else Color(0, 0, 0, 0))
		_text(String(c.who["name"]), r.position + Vector2(w * 0.5, _u * 0.018), 0.025, Color.WHITE if c.alive else Color(0.6, 0.6, 0.6))
		var k := clampf(c.health / RefugeConfig.HEALTH, 0.0, 1.0)
		var bar := Rect2(r.position + Vector2(_u * 0.012, _u * 0.036), Vector2(w - _u * 0.024, _u * 0.007))
		draw_rect(bar, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(0.4, 0.9, 0.45) if k > 0.6 else (UiTheme.AMBER if k > 0.3 else Color(1, 0.25, 0.2)))
		x += w + gap


func _downed() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.0, 0.0, 0.28 + 0.06 * sin(_t * 3.0)))
	var c := Vector2(size.x * 0.5, size.y * 0.46)
	_text("ABATIDO", c - Vector2(0, _u * 0.13), 0.075, Color(1.0, 0.35, 0.25))
	var k := down.left / ZombieRules.DOWN_TIME
	draw_arc(c + Vector2(0, _u * 0.02), _u * 0.075, 0, TAU, 40, Color(0, 0, 0, 0.6), _u * 0.016)
	draw_arc(c + Vector2(0, _u * 0.02), _u * 0.075, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Color(1.0, 0.4, 0.25), _u * 0.012)
	_text(str(ceili(down.left)), c + Vector2(0, _u * 0.02), 0.06, Color.WHITE)
	_text(_help(), c + Vector2(0, _u * 0.14), 0.034, Color.WHITE)


## Quién está más cerca para levantarte.
func _help() -> String:
	if not down.helpers.is_empty():
		return "TE ESTÁN REANIMANDO"
	var best: PlayerDown = null
	var d := INF
	for m in squad.standing():
		if m != down and m.player.global_position.distance_to(down.player.global_position) < d:
			best = m
			d = m.player.global_position.distance_to(down.player.global_position)
	return "No queda nadie para reanimarte" if best == null else "%s puede reanimarte: está a %d m" % [squad.name_of(best), roundi(d)]


## Muerto del todo: a quién se mira y cuándo se vuelve.
func _watching() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.70)
	_text("OBSERVAS A %s" % squad.name_of(spectator.watched), c, 0.045, Color.WHITE)
	_text("Has muerto. Tu equipo puede completar el rescate" if waves.game.state == "rescue" else "Has muerto. Vuelves al empezar la próxima oleada", c + Vector2(0, _u * 0.05), 0.032, UiTheme.AMBER)


## Segundos que le quedan a cada infectado explosivo ya activado.
func _bombs() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for g: String in ["zombies", "dying_enemies"]:
		for z: Node3D in get_tree().get_nodes_in_group(g):
			if not "fuse" in z or float(z.get("fuse")) < 0.0:
				continue
			var p := z.global_position + Vector3(0, 2.25, 0)
			if cam.is_position_behind(p) or cam.global_position.distance_to(p) > 40.0:
				continue
			_text("%.1f" % float(z.get("fuse")), cam.unproject_position(p), 0.05, Color(1.0, 0.25, 0.15))


func _box(r: Rect2, col: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(_u * 0.012))
	if border.a > 0.0:
		sb.set_border_width_all(int(maxf(2.0, _u * 0.003)))
		sb.border_color = border
	draw_style_box(sb, r)


func _text(t: String, at: Vector2, s: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(_u * s)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := at + Vector2(-w * 0.5, fs * 0.34)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.75 * col.a))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
