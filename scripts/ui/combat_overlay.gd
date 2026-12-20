class_name CombatOverlay
extends Control
## Capa de combate del HUD: barra de vida, borde rojo y flecha de dirección al recibir daño,
## medidor del arma (calor de la Cadena) y aviso de oleada.
## Todo es fino y en los bordes para no tapar la mira.

var player: Player
var anchor_control: JumpSlideButton
var arena: Arena
var _hurt := 0.0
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
	Settings.vibrate(clampi(int(amount * 4.0), 30, 120))
	if not bool(Settings.get_value("show_damage_dirs")):
		return
	_hurt_dirs.append([ang, 1.0])
	if _hurt_dirs.size() > 4:
		_hurt_dirs.pop_front()


func _process(delta: float) -> void:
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
	# Borde rojo al recibir daño (solo los bordes, el centro queda limpio).
	if _hurt > 0.0:
		var a := _hurt * 0.45
		var w := u * 0.06
		var c := Color(1, 0, 0, a)
		draw_rect(Rect2(0, 0, s.x, w), c)
		draw_rect(Rect2(0, s.y - w, s.x, w), c)
		draw_rect(Rect2(0, 0, w, s.y), c)
		draw_rect(Rect2(s.x - w, 0, w, s.y), c)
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
		var atext := aw.ammo_text()
		if atext != "":
			var alow := (aw.mag_size > 0 and aw.mag <= maxi(1, aw.mag_size / 4)) or (aw.uses_energy and (aw.energy < 0.25 or aw.energy_locked))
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
		var r := player.health / Player.HEALTH_MAX
		var col := Color(0.3, 1.0, 0.45).lerp(Color(1, 0.2, 0.2), 1.0 - r)
		draw_rect(Rect2(top_left, Vector2(bw, bh)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(top_left, Vector2(bw * r, bh)), col)
		draw_rect(Rect2(top_left, Vector2(bw, bh)), Color(1, 1, 1, 0.5), false, 1.5)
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
