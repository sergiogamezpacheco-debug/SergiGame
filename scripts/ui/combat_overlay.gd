class_name CombatOverlay
extends Control
## Capa de combate del HUD: barra de vida, borde rojo y flecha de dirección al recibir daño,
## medidor del arma (calor de la Cadena) y aviso de oleada.
## Todo es fino y en los bordes para no tapar la mira.

var player: Player
var anchor_control: JumpSlideButton
var arena: Arena
## Barras que hay justo encima de la de vida (la de energía, si se llevan habilidades).
var rows_above := 0
var _hurt := 0.0
## Salpicaduras de tu aceite en la visera: [posición (0..1), tamaño, giro, celda, vida, caída].
const OIL_LIFE := 2.4
const OIL_MAX := [2, 4, 6]       # según "Efectos visuales"
var _oil: Array = []
var _oil_tex: Texture2D
var _hurt_dirs: Array = []      # [ángulo, vida]
var _banner := ""
var _banner_time := 0.0
var _kill_flash := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func setup(p: Player, jump: JumpSlideButton) -> void:
	player = p
	anchor_control = jump
	player.damaged.connect(_on_damaged)
	player.died.connect(func(): show_banner("Has caído: la oleada vuelve a empezar"))
	player.weapons.enemy_killed.connect(func(_e): _kill_flash = 0.2)


func attach_arena(a: Arena) -> void:
	arena = a
	arena.wave_started.connect(func(n): show_banner("Oleada %d" % n))
	arena.wave_cleared.connect(func(n): show_banner("Oleada %d superada" % n))


func show_banner(text: String) -> void:
	_banner = text
	_banner_time = 2.0


func _on_damaged(amount: float, from_pos: Vector3) -> void:
	_hurt = clampf(_hurt + amount / 40.0, 0.0, 1.0)
	# Ángulo en pantalla de la fuente del daño respecto a hacia dónde mira el jugador.
	var to := from_pos - player.global_position
	var local := player.global_transform.basis.inverse() * to
	var ang := atan2(local.x, -local.z)
	print("[juego] daño recibido: ", amount)
	_splash_oil(amount)
	Settings.vibrate(clampi(int(amount * 4.0), 30, 120))
	if not bool(Settings.get_value("show_damage_dirs")):
		return
	_hurt_dirs.append([ang, 1.0])
	if _hurt_dirs.size() > 4:
		_hurt_dirs.pop_front()


## Aceite en la visera: siempre en los bordes, nunca en el centro.
func _splash_oil(amount: float) -> void:
	if amount < 4.0:
		return   # el daño continuo (veneno, lava) no ensucia la pantalla
	if _oil_tex == null:
		_oil_tex = load(Gore.ATLAS)
	for i in clampi(int(amount / 9.0), 1, 3):
		if _oil.size() >= OIL_MAX[clampi(int(Settings.get_value("effects_level")), 0, 2)]:
			_oil.pop_front()
		var x := randf_range(0.02, 0.98)
		var at := Vector2(x, randf_range(0.0, 0.08))
		if randf() < 0.6:
			at = Vector2(randf_range(0.0, 0.09) if randf() < 0.5 else randf_range(0.91, 1.0), randf_range(0.05, 0.6))
		_oil.append([at, randf_range(0.13, 0.22) * clampf(0.75 + amount / 50.0, 0.8, 1.3), randf() * TAU, Gore.SPLATS.pick_random(), OIL_LIFE, randf_range(0.01, 0.035)])


func _draw_oil(s: Vector2, u: float) -> void:
	for o: Array in _oil:
		var size: float = o[1] * u
		var cell: int = o[3]
		var k := clampf(float(o[4]) / 0.8, 0.0, 1.0)
		draw_set_transform((o[0] as Vector2) * s, o[2], Vector2.ONE)
		draw_texture_rect_region(_oil_tex, Rect2(-size * 0.5, -size * 0.5, size, size), Rect2(Vector2(cell % 4, cell / 4) * _oil_tex.get_size() * 0.25, _oil_tex.get_size() * 0.25), Color(0.035, 0.028, 0.035, 0.88 * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _process(delta: float) -> void:
	for o: Array in _oil:
		o[4] -= delta
		o[0] += Vector2(0, o[5] * delta)    # escurre despacio
	_oil = _oil.filter(func(o: Array) -> bool: return o[4] > 0.0)
	_hurt = maxf(_hurt - delta * 1.5, 0.0)
	for d in _hurt_dirs:
		d[1] -= delta * 1.2
	_hurt_dirs = _hurt_dirs.filter(func(d): return d[1] > 0.0)
	_banner_time = maxf(_banner_time - delta, 0.0)
	_kill_flash = maxf(_kill_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var s := get_viewport_rect().size
	var u := minf(s.x, s.y)
	if not _oil.is_empty():
		_draw_oil(s, u)
	# Borde rojo al recibir daño (solo los bordes, el centro queda limpio).
	if _hurt > 0.0:
		var a := _hurt * 0.45
		var w := u * 0.06
		var c := Color(1, 0, 0, a)
		draw_rect(Rect2(0, 0, s.x, w), c)
		draw_rect(Rect2(0, s.y - w, s.x, w), c)
		draw_rect(Rect2(0, 0, w, s.y), c)
		draw_rect(Rect2(s.x - w, 0, w, s.y), c)
	# Borde verde mientras dura el veneno del Guardián.
	var gs := GuardianSerpentino.current
	if gs and is_instance_valid(gs) and gs.poison_left > 0.0:
		var pc := Color(0.4, 0.9, 0.05, 0.22 * minf(gs.poison_left, 1.0))
		var pw := u * 0.035
		draw_rect(Rect2(0, 0, s.x, pw), pc)
		draw_rect(Rect2(0, s.y - pw, s.x, pw), pc)
		draw_rect(Rect2(0, 0, pw, s.y), pc)
		draw_rect(Rect2(s.x - pw, 0, pw, s.y), pc)
	# Flechas de dirección del daño alrededor de la mira.
	var center := s * 0.5
	for d in _hurt_dirs:
		var ang: float = d[0]
		var r := u * 0.14
		draw_arc(center, r, ang - PI / 2.0 - 0.35, ang - PI / 2.0 + 0.35, 12, Color(1, 0.15, 0.1, d[1] * 0.9), maxf(3.0, u * 0.012), true)
	# Medidor del arma (p. ej. calor) junto a la mira.
	var m := player.weapons.weapon().hud_meter()
	if m >= 0.0:
		var r2 := u * 0.06
		draw_arc(center, r2, PI * 0.25, PI * 0.25 - PI * 0.5, 16, Color(0, 0, 0, 0.35), maxf(3.0, u * 0.008), true)
		if m > 0.0:
			draw_arc(center, r2, PI * 0.25, PI * 0.25 - PI * 0.5 * m, 16, player.weapons.weapon().hud_meter_color(), maxf(3.0, u * 0.008), true)
	# Munición junto a la mira (pequeña, abajo a la derecha) y anillo de recarga.
	var aw := player.weapons.weapon()
	var afont := get_theme_default_font()
	var ammo_at := center + Vector2(u * 0.075, u * 0.085)
	var afs := int(u * 0.03)
	var arp := aw.reload_progress()
	if arp >= 0.0:
		var ar3 := u * 0.045
		draw_arc(center, ar3, -PI * 0.5, -PI * 0.5 + TAU * arp, 24, Color(1, 0.75, 0.3, 0.85), maxf(2.0, u * 0.006), true)
		draw_string_outline(afont, ammo_at, "RECARGANDO", HORIZONTAL_ALIGNMENT_LEFT, -1, afs, 4, Color(0, 0, 0, 0.7))
		draw_string(afont, ammo_at, "RECARGANDO", HORIZONTAL_ALIGNMENT_LEFT, -1, afs, Color(1, 0.75, 0.3))
	elif aw.out_of_ammo():
		draw_string_outline(afont, ammo_at, "SIN MUNICIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, afs, 4, Color(0, 0, 0, 0.7))
		draw_string(afont, ammo_at, "SIN MUNICIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, afs, Color(1, 0.25, 0.2))
	else:
		var atext := aw.ammo_label()
		if atext != "":
			var alow := (aw.mag_size > 0 and aw.mag <= maxi(1, aw.mag_size / 4)) or (aw.uses_energy and (aw.energy < 0.25 or aw.energy_locked)) or (aw.stock_max >= 0 and aw.stock <= aw.stock_max / 5)
			draw_string_outline(afont, ammo_at, atext, HORIZONTAL_ALIGNMENT_LEFT, -1, afs, 4, Color(0, 0, 0, 0.7))
			draw_string(afont, ammo_at, atext, HORIZONTAL_ALIGNMENT_LEFT, -1, afs, Color(1, 0.35, 0.25) if alow else Color(1, 1, 1, 0.85))
	# Marca de eliminación.
	if _kill_flash > 0.0:
		var k := _kill_flash / 0.2
		draw_arc(center, u * 0.035, 0, TAU, 24, Color(1, 0.3, 0.2, k), maxf(2.0, u * 0.006), true)
	# Barra de vida encima de la de estamina.
	if anchor_control:
		var h := anchor_control.half_extent()
		var bw := h.x * 2.0
		var bh := maxf(6.0, u * 0.018)
		var gap := u * 0.02
		var top_left := anchor_control.center + Vector2(-h.x, -h.y - bh * 2.0 - gap - u * 0.012)
		var r := player.health / player.health_max
		var col := Color(0.3, 1.0, 0.45).lerp(Color(1, 0.2, 0.2), 1.0 - r)
		draw_rect(Rect2(top_left, Vector2(bw, bh)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(top_left, Vector2(bw * r, bh)), col)
		if player.temp_health > 0.0:      # la de las pastillas, que se va gastando
			var t := player.temp_health / player.health_max
			draw_rect(Rect2(top_left + Vector2(bw * (r - t), 0), Vector2(bw * t, bh)), Color(0.75, 0.95, 1.0, 0.85))
		draw_rect(Rect2(top_left, Vector2(bw, bh)), Color(1, 1, 1, 0.5), false, 1.5)
		_draw_bonus_health(top_left, bw, bh, s, u)
	# Barra de vida del jefe (arriba, ancha).
	var boss := SamuraiInfernal.current
	if boss and is_instance_valid(boss) and boss.alive:
		var bfont := get_theme_default_font()
		var bw2 := minf(s.x * 0.6, u * 1.3)
		var bh2 := maxf(8.0, u * 0.022)
		var bx := (s.x - bw2) * 0.5
		var by := u * 0.1
		var br := clampf(boss.health / boss.max_health, 0.0, 1.0)
		draw_rect(Rect2(bx, by, bw2, bh2), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(bx, by, bw2 * br, bh2), Color(0.9, 0.12, 0.06) if boss.phase == 1 else Color(1, 0.45, 0.08))
		draw_line(Vector2(bx + bw2 * boss.phase2_at, by), Vector2(bx + bw2 * boss.phase2_at, by + bh2), Color(1, 0.85, 0.4, 0.8), 2.0)
		draw_rect(Rect2(bx, by, bw2, bh2), Color(1, 0.8, 0.4, 0.6), false, 1.5)
		var bfs := int(u * 0.032)
		var bname := "SAMURÁI INFERNAL" + ("  ·  REY DE LAS LLAMAS" if boss.phase == 2 else "")
		var bt := bfont.get_string_size(bname, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs).x
		draw_string_outline(bfont, Vector2((s.x - bt) * 0.5, by - u * 0.012), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, 4, Color(0, 0, 0, 0.7))
		draw_string(bfont, Vector2((s.x - bt) * 0.5, by - u * 0.012), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, Color(1, 0.85, 0.6))
		if boss.phase_flash > 0.0:
			var pfs := int(u * 0.07)
			var pt := "REY DE LAS LLAMAS"
			var ptw := bfont.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs).x
			var pa := minf(boss.phase_flash, 1.0)
			draw_string_outline(bfont, Vector2((s.x - ptw) * 0.5, s.y * 0.42), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, 6, Color(0, 0, 0, 0.7 * pa))
			draw_string(bfont, Vector2((s.x - ptw) * 0.5, s.y * 0.42), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, Color(1, 0.4, 0.1, pa))
	_draw_guardian(s, u)
	_draw_grandullon(s, u)
	_draw_ronin(s, u)
	# Aviso de oleada y enemigos restantes (arriba, pequeño).
	var font := get_theme_default_font()
	var fs := int(u * 0.04)
	if _banner_time > 0.0:
		var tw := font.get_string_size(_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((s.x - tw) * 0.5, s.y * 0.3), _banner, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, minf(_banner_time, 1.0)))
	if arena and arena.active and bool(Settings.get_value("show_wave_info")):
		var t := "Oleada %d · %d enemigos" % [arena.wave, arena.remaining()]
		var fs2 := int(u * 0.03)
		var tw2 := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		draw_string(font, Vector2((s.x - tw2) * 0.5, u * 0.05), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(1, 1, 1, 0.8))


## Vida adicional (Brazales Serpiente): barra verde a continuación de la normal. Si no cabe a la
## derecha, va justo encima. Solo aparece cuando hay vida robada o llevas los brazales en la mano.
func _draw_bonus_health(at: Vector2, bw: float, bh: float, s: Vector2, u: float) -> void:
	if player.bonus_health <= 0.0 and not player.weapons.weapon() is BrazalesSerpiente:
		return
	var w := bw * Player.BONUS_HEALTH_MAX / player.health_max
	var p := at + Vector2(bw + u * 0.008, 0)
	if p.x + w > s.x - u * 0.01:
		p = at - Vector2(0, (bh + u * 0.012) * (rows_above + 1))
	var k := clampf(player.bonus_health / Player.BONUS_HEALTH_MAX, 0.0, 1.0)
	draw_rect(Rect2(p, Vector2(w, bh)), Color(0.02, 0.1, 0.0, 0.6))
	draw_rect(Rect2(p, Vector2(w * k, bh)), Color(0.35, 0.9, 0.0))
	draw_rect(Rect2(p, Vector2(w, bh)), Color(0.7, 1.0, 0.3, 0.8), false, 1.5)


## Barra del Guardián Serpentino, con las marcas de sus tres fases.
func _draw_guardian(s: Vector2, u: float) -> void:
	var boss := GuardianSerpentino.current
	if boss == null or not is_instance_valid(boss) or not boss.alive or boss.presenting():
		return
	var font := get_theme_default_font()
	var w := minf(s.x * 0.6, u * 1.3)
	var h := maxf(8.0, u * 0.022)
	var at := Vector2((s.x - w) * 0.5, u * 0.1)
	var fill: Color = [Color(0.35, 0.7, 0.1), Color(0.75, 0.75, 0.08), Color(0.45, 1.0, 0.1)][boss.phase - 1]
	draw_rect(Rect2(at, Vector2(w, h)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(w * clampf(boss.health / boss.max_health, 0.0, 1.0), h)), fill)
	for m: float in boss.phase_at:
		draw_line(at + Vector2(w * m, 0), at + Vector2(w * m, h), Color(1, 0.9, 0.5, 0.85), 2.0)
	draw_rect(Rect2(at, Vector2(w, h)), Color(0.9, 0.8, 0.4, 0.6), false, 1.5)
	var title := "GUARDIÁN SERPENTINO" + ("  ·  FURIA VENENOSA" if boss.phase == 3 else "")
	_centered(font, title, at.y - u * 0.012, int(u * 0.032), Color(0.9, 1.0, 0.6), 4, s)
	if boss.phase_flash > 0.0:
		_centered(font, "FURIA VENENOSA", s.y * 0.42, int(u * 0.07), Color(0.5, 1.0, 0.1, minf(boss.phase_flash, 1.0)), 6, s)


## Barra del Grandullón: vida con las marcas de fase y, debajo, lo que aguanta el escudo encendido.
func _draw_grandullon(s: Vector2, u: float) -> void:
	var boss := Grandullon.current
	if boss == null or not is_instance_valid(boss) or not boss.alive or boss.presenting():
		return
	var font := get_theme_default_font()
	var w := minf(s.x * 0.6, u * 1.3)
	var h := maxf(8.0, u * 0.022)
	var at := Vector2((s.x - w) * 0.5, u * 0.1)
	var fill: Color = [Color(0.25, 0.6, 0.65), Color(0.85, 0.6, 0.15), Color(1.0, 0.3, 0.08)][boss.phase - 1]
	draw_rect(Rect2(at, Vector2(w, h)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(w * clampf(boss.health / boss.max_health, 0.0, 1.0), h)), fill)
	for m: float in boss.phase_at:
		draw_line(at + Vector2(w * m, 0), at + Vector2(w * m, h), Color(1, 1, 1, 0.85), 2.0)
	draw_rect(Rect2(at, Vector2(w, h)), Color(0.75, 0.85, 0.85, 0.6), false, 1.5)
	if boss.shield_up():
		var k := clampf(boss.shield_hp / float(boss.shield_max[boss.phase - 1]), 0.0, 1.0)
		draw_rect(Rect2(at + Vector2(0, h * 1.25), Vector2(w * k, h * 0.4)), Color(0.3, 0.85, 1.0, 0.9))
	var name: String = ["CONTENCIÓN", "ASEDIO", "SOBRECARGA"][boss.phase - 1]
	_centered(font, "GRANDULLÓN  ·  " + name, at.y - u * 0.012, int(u * 0.032), Color(0.85, 0.95, 0.95), 4, s)
	if boss.phase_flash > 0.0:
		_centered(font, name, s.y * 0.42, int(u * 0.07), Color(1.0, 0.6, 0.2, minf(boss.phase_flash, 1.0)), 6, s)


## Barra del Ronin carmesí, blanca como su túnica, con las marcas de sus fases.
func _draw_ronin(s: Vector2, u: float) -> void:
	var boss := RoninCarmesi.current
	if boss == null or not is_instance_valid(boss) or not boss.alive or boss.presenting():
		return
	var font := get_theme_default_font()
	var w := minf(s.x * 0.6, u * 1.3)
	var h := maxf(8.0, u * 0.022)
	var at := Vector2((s.x - w) * 0.5, u * 0.1)
	var fill: Color = [Color(0.88, 0.86, 0.9), Color(0.9, 0.45, 0.45), Color(0.85, 0.03, 0.06)][boss.phase - 1]
	draw_rect(Rect2(at, Vector2(w, h)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(w * clampf(boss.health / boss.max_health, 0.0, 1.0), h)), fill)
	for m: float in boss.phase_at:
		draw_line(at + Vector2(w * m, 0), at + Vector2(w * m, h), Color(1, 0.2, 0.2, 0.9), 2.0)
	draw_rect(Rect2(at, Vector2(w, h)), Color(0.8, 0.1, 0.12, 0.7), false, 1.5)
	var name: String = RoninCarmesi.PHASES[boss.phase - 1]
	_centered(font, RoninCarmesi.TITLE + "  ·  " + name, at.y - u * 0.012, int(u * 0.032), Color(0.95, 0.92, 0.95), 4, s)
	if boss.phase_flash > 0.0:
		_centered(font, name, s.y * 0.42, int(u * 0.07), Color(0.95, 0.1, 0.12, minf(boss.phase_flash, 1.0)), 6, s)


func _centered(font: Font, text: String, y: float, size: int, c: Color, outline: int, s: Vector2) -> void:
	var x := (s.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5
	draw_string_outline(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0, 0, 0, 0.7 * c.a))
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
