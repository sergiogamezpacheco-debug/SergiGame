class_name Campaign
extends Node
## Lógica de los niveles de campaña: encuentros por zonas (los enemigos aparecen al
## entrar en cada zona, en una o varias tandas), puntos de control, lava y prensas,
## cintas transportadoras, caídas al vacío, puerta final y pantalla de nivel completado.

signal level_completed(time: float)
signal encounter_started(index: int)
signal encounter_cleared(index: int)

## Las pruebas del recorrido lo desactivan para recorrer el mapa sin combate.
static var enemies_enabled := true
const LEVEL_ORDER := ["nivel1", "nivel2", "nivel3", "nivel4", "japon2", "nivel5", "nivel6", "nivel7", "mexico3"]

var level: LevelBase
var player: Player
var arena: Arena
var hud: Hud
var time := 0.0
var deaths := 0
var falls := 0
var finished := false
var active := -1
var _wave := 0
var _done: Array[bool] = []
var _reached: Array[bool] = []
var _resume := {}      # encuentro -> tanda desde la que se reintenta ("retry_wave")
var _hazard_tick := 0.0
var _lava_cd := 0.0
var _last_safe := Vector3.ZERO
var _panel: CanvasLayer


func setup(l: LevelBase, p: Player, a: Arena, h: Hud) -> void:
	level = l
	player = p
	arena = a
	hud = h
	player.set_collision_mask_value(5, true)   # suelo bajo la lava (capa 16)
	player.died.connect(_on_player_died)
	reset()


func reset() -> void:
	time = 0.0
	finished = false
	active = -1
	_wave = 0
	_done.clear()
	_reached.clear()
	_resume.clear()
	for e in level.encounters:
		_done.append(false)
	for c in level.checkpoints:
		_reached.append(false)
	level.close_gate()
	player.spawn_point = level.player_start
	player.spawn_yaw = level.player_yaw
	_last_safe = level.player_start
	if _panel:
		_panel.queue_free()
		_panel = null


func _banner(text: String) -> void:
	if hud and hud.combat:
		hud.combat.show_banner(text)


const WAVE_MAX := 40.0
var _wave_time := 0.0


func _physics_process(delta: float) -> void:
	if finished or level == null:
		return
	time += delta
	var p := player.global_position
	if player.is_on_floor():
		_last_safe = p
	# puntos de control
	for i in level.checkpoints.size():
		var cp: Dictionary = level.checkpoints[i]
		if not _reached[i] and (cp["area"] as AABB).has_point(p):
			_reached[i] = true
			player.spawn_point = cp["pos"]
			player.spawn_yaw = cp.get("yaw", 0.0)
			_banner("Punto de control")
	# encuentros
	if active < 0:
		for i in level.encounters.size():
			if not _done[i] and (level.encounters[i]["trigger"] as AABB).has_point(p):
				_start(i)
				break
	else:
		var enc: Dictionary = level.encounters[active]
		var waves: Array = enc["waves"]
		# Un enemigo que cae al vacío muere (si no, el combate se quedaba esperándolo).
		for e in arena.alive_enemies.duplicate():
			if is_instance_valid(e) and e.alive and e.global_position.y < level.kill_y:
				e.apply_damage(99999.0, e.global_position, -1)
		var alive := arena.alive_enemies.size()
		_wave_time += delta
		# La siguiente oleada llega al quedar pocos enemigos o, como mucho, a los WAVE_MAX s
		# (por si alguno se queda atascado donde no lo encuentras).
		if _wave + 1 < waves.size() and (alive <= int(enc.get("overlap", 1)) or _wave_time > WAVE_MAX):
			_wave += 1
			_wave_time = 0.0
			_spawn_wave(waves[_wave])
		elif _wave + 1 >= waves.size() and alive > 0 and alive <= 2 and _wave_time > 90.0 and not enc.get("boss", false):
			# los últimos llevan mucho sin caer: se dan por atascados y el combate termina
			for e in arena.alive_enemies.duplicate():
				if is_instance_valid(e) and e.alive:
					e.apply_damage(99999.0, e.global_position, -1)
		elif _wave + 1 >= waves.size() and alive == 0:
			_finish(active)
	_hazards(delta, p)
	# caída al vacío: vuelve al último punto seguro con daño
	if p.y < level.kill_y:
		falls += 1
		player.velocity = Vector3.ZERO
		player.cancel_dodge()
		player.global_position = player.spawn_point if active < 0 else _safe_respawn_point()
		player.take_damage(25.0, player.global_position + Vector3(0, -2, 0))
		_banner("Has caído al vacío")
	# salida
	if level.gate_open and level.exit_area.has_point(p):
		_complete()


func _safe_respawn_point() -> Vector3:
	return player.spawn_point


func _hazards(delta: float, p: Vector3) -> void:
	_hazard_tick -= delta
	var tick := _hazard_tick <= 0.0
	if tick:
		_hazard_tick = 0.25
	_lava_cd -= delta
	for hz in level.hazards:
		var area: AABB = hz["area"]
		if area.has_point(p):
			# El rebote te saca en uno o dos fotogramas: el daño se aplica al
			# tocar, y como mucho cada 0,25 s mientras sigas dentro.
			if _lava_cd <= 0.0:
				_lava_cd = 0.25
				player.take_damage(float(hz["dps"]) * 0.25, p + Vector3(0, -1, 0))
			if player.velocity.y < float(hz["lift"]):
				player.velocity.y = float(hz["lift"])
		if tick:
			for e in arena.alive_enemies.duplicate():
				if is_instance_valid(e) and area.has_point(e.global_position) and e.uses_gravity:
					e.apply_damage(9999.0, e.global_position, -1)
	for th in level.timed_hazards:
		if (th["area"] as AABB).has_point(p) and (th["active"] as Callable).call():
			var c: Vector3 = (th["area"] as AABB).get_center()
			var out := Vector3(p.x - c.x, 0, p.z - c.z)
			if out.length() < 0.1:
				out = Vector3.RIGHT
			player.take_damage(float(th["damage"]), c + Vector3(0, 2, 0))
			player.apply_impulse(out.normalized() * float(th["push"]) + Vector3(0, 6, 0))
	if player.is_on_floor():
		for pu in level.pushers:
			if (pu["area"] as AABB).has_point(p):
				player.global_position += (pu["vel"] as Vector3) * delta


func _start(i: int) -> void:
	active = i
	_wave = int(_resume.get(i, 0))
	_wave_time = 0.0
	encounter_started.emit(i)
	if not enemies_enabled:
		_finish(i)
		return
	var enc: Dictionary = level.encounters[i]
	# "quiet": el jefe tiene presentación y su nombre sale cuando empieza el combate.
	if not enc.get("quiet", false) and _wave == 0:
		_banner(enc.get("name", "¡Enemigos!"))
	_spawn_wave(enc["waves"][_wave])


func _spawn_wave(wave: Array) -> void:
	for s in wave:
		var e := arena.spawn(s[0], s[1])
		if e:
			e.aware = true
			e.last_seen_pos = player.global_position
			if e is Grandullon and level.encounters[active].get("quiet", false):
				(e as Grandullon).fight_started.connect(_banner.bind(level.encounters[active]["name"]))


func _finish(i: int) -> void:
	_done[i] = true
	active = -1
	encounter_cleared.emit(i)
	var enc: Dictionary = level.encounters[i]
	if enc.get("final", false):
		level.open_gate()
		var kinds: Array = []
		for w: Array in enc["waves"]:
			for s: Array in w:
				kinds.append(s[0])
		# En la campaña, las recompensas del jefe las enseña RewardNotice.
		if "guardian" in kinds and not WeaponRegistry.in_campaign():
			_banner("Guardián vencido: en la campaña ganarías los Brazales Serpiente")
		else:
			_banner("La compuerta se abre")
	elif enemies_enabled:
		_banner("Zona despejada")


func _on_player_died() -> void:
	deaths += 1
	# El encuentro en curso vuelve a empezar al volver a entrar en su zona.
	arena._clear()
	if active >= 0:
		# "retry_wave": a quien ya ha llegado a esa tanda no se le hace repetir las anteriores.
		var from := int(level.encounters[active].get("retry_wave", 0))
		if from > 0 and _wave >= from:
			_resume[active] = from
		active = -1
	_banner("Has caído: vuelves al último punto de control")


func remaining_encounters() -> int:
	var n := 0
	for d in _done:
		if not d:
			n += 1
	return n


# ------------------------------------------------------------------ nivel completado

func _complete() -> void:
	finished = true
	level_completed.emit(time)
	_save_progress()
	_show_panel()


func _save_progress() -> void:
	var prog: Dictionary = Settings.get_value("campaign_progress").duplicate()
	var entry: Dictionary = prog.get(level.level_id, {})
	entry["done"] = true
	var best := float(entry.get("best_time", 0.0))
	if best <= 0.0 or time < best:
		entry["best_time"] = time
	prog[level.level_id] = entry
	Settings.set_value("campaign_progress", prog)
	Settings.save_settings()


static func format_time(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


static func next_level(id: String) -> String:
	var i := LEVEL_ORDER.find(id)
	return LEVEL_ORDER[i + 1] if i >= 0 and i + 1 < LEVEL_ORDER.size() else ""


func _show_panel() -> void:
	get_tree().paused = true
	_panel = CanvasLayer.new()
	_panel.layer = 20
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_panel)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.0, 0.0, 0.78)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(bg)
	var u := minf(get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", int(u * 0.025))
	bg.add_child(box)
	var t := Label.new()
	t.text = "NIVEL COMPLETADO"
	t.add_theme_font_size_override("font_size", int(u * 0.08))
	t.add_theme_color_override("font_color", Color(1.0, 0.45, 0.12))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var sub := Label.new()
	sub.text = "%s\nTiempo %s · Enemigos eliminados %d · Caídas %d" % [level.title, format_time(time), arena.kills, deaths]
	sub.add_theme_font_size_override("font_size", int(u * 0.04))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(u * 0.03))
	box.add_child(row)
	var nxt := next_level(level.level_id)
	if nxt != "":
		row.add_child(_button("SIGUIENTE NIVEL", u, func(): _go(nxt)))
	row.add_child(_button("REPETIR", u, func(): _go(level.level_id)))
	row.add_child(_button("MENÚ", u, func(): _go("")))
	box.position = -box.get_combined_minimum_size() * 0.5
	box.reset_size()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _button(text: String, u: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.name = "btn_" + text.to_lower().replace(" ", "_")
	b.custom_minimum_size = Vector2(u * 0.42, u * 0.13)
	b.add_theme_font_size_override("font_size", int(u * 0.045))
	b.pressed.connect(cb)
	return b


func _go(id: String) -> void:
	get_tree().paused = false
	var main := get_parent()
	if id == "":
		main.back_to_menu("levels")
	else:
		main.get_script().set("level_kind", id)
		Settings.set_value("last_level", id)
		MainMenu.change_scene(get_tree(), "res://main.tscn")
