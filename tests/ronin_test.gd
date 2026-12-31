extends "res://tests/beasts_test.gd"
## Pruebas del Ronin carmesí, verdadero jefe final de Japón.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/ronin_test.tscn
## Variable ONLY=modelo,ataques,espectros,rio,fases,ia,muerte,cinematica,campana,arena,armas para probar solo algunas partes.
##
## Cada ataque se prueba quieto (te alcanza) y con un jugador automático que solo reacciona a lo que ya
## está marcado y tarda REACT segundos en darse cuenta: lo que él esquiva, se puede esquivar en el móvil.

const S := RoninCarmesi.State
const R := RoninHazards.River
const L := "Ronin"
var REACT := float(OS.get_environment("REACT")) if OS.has_environment("REACT") else 0.27
const ROOM := {"floor": 0.0, "rect": Rect2(-21, -21, 42, 42)}

var _seen := {}          # peligro -> cuándo lo vio el jugador automático
var _clock := 0.0
var _goal := Vector3.INF
var _still := 0.0
var _armed := false
var _held := false
var _hold_t := 0.0
var _blocked := Vector3.ZERO
var _round := 0          # fotogramas que le quedan rodeando un obstáculo
var _turn := 1.0


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	var M = load("res://scripts/main.gd")
	M.auto_start_combat = false
	M.level_kind = "test"
	M.keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	RoninCarmesi.default_skip_intro = true
	RoninCarmesi.stage = ROOM
	for t: Array in [["modelo", test_model], ["ataques", test_attacks], ["espectros", test_ghosts], ["rio", test_river],
			["fases", test_phases], ["ia", test_ai], ["muerte", test_death], ["cinematica", test_cinematic], ["campana", test_campaign], ["arena", test_arena], ["armas", test_weapons]]:
		var only := OS.get_environment("ONLY")
		if only == "" or t[0] in only:
			await (t[1] as Callable).call()
	settings.reset_all()
	print("\n==== RESULTADOS RONIN ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _boss(pos: Vector3, attack := "ninguno", ph := 1) -> RoninCarmesi:
	var e := _spawn("ronin", pos) as RoninCarmesi
	e.aware = true
	e.last_seen_pos = player.global_position
	e.force_attack = attack
	e.rotation.y = PI
	await _frames(2)
	e.phase = ph
	return e


# ------------------------------------------------------------------ jugador automático

func _new_bot() -> void:
	_seen.clear()
	_goal = Vector3.INF
	_blocked = Vector3.ZERO
	_round = 0


func _noticed(key: String) -> bool:
	if not _seen.has(key):
		_seen[key] = _clock
	return _clock - float(_seen[key]) >= REACT


func _in_strip(p: Vector3, a: Vector3, b: Vector3, half: float) -> bool:
	var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return q.distance_to(Vector2(p.x, p.z)) < half


## Zonas del suelo que el jugador automático ya ha visto: [a, b, medio ancho].
func _marked(e: RoninCarmesi) -> Array:
	var h := e.hazards
	var out: Array = []
	for l in h._lines:
		if l["on"] and not l["burst_on"] and _noticed("l%d%s" % [l["group"], str(l["a"])]):
			out.append([l["a"], l["b"], float(l["w"]) * 0.5 + 0.6])
	for r in h._rows:
		if _noticed("r%d%s" % [r["group"], str(r["dir"])]):
			out.append([r["a"], (r["a"] as Vector3) + (r["dir"] as Vector3) * float(r["len"]), float(r["w"]) * 0.5 + 0.55])
	if h._judge["on"] and not h._judge["done"] and _noticed("j%d" % h.stats["judgements"]):
		out.append([h._judge["a"], h._judge["b"], float(h._judge["w"]) * 0.5 + 0.8])
	if e.state == S.INST_TELL and _noticed("i%d.%d" % [e.attacks_started, e._count]):
		out.append([e.global_position, e._to, e.inst_width * 0.5 + 0.7])
	for m in h._moons:
		if m["on"] and absf(sin(m["roll"])) > 0.2:
			var half := RoninHazards.MOON_LENGTH * 0.5 * absf(cos(m["roll"])) + 0.9
			out.append([m["pos"], (m["pos"] as Vector3) + (m["dir"] as Vector3) * 30.0, half])
	# La postura dice qué luna viene: de las que no se saltan, uno se aparta mientras carga.
	if e.state == S.LUNA and e._stage == 0 and e._luna_kind() != "h" and _noticed("p%d.%d" % [e.attacks_started, e._count]):
		out.append([e.global_position, player.global_position, 2.6])
	for f in e._figures:
		if f["real"] and int(f["stage"]) in [1, 2] and _noticed("d%d" % e.attacks_started):
			var to := player.global_position - (f["pos"] as Vector3) if int(f["stage"]) == 1 else (f["dir"] as Vector3) * 14.0
			out.append([f["pos"], (f["pos"] as Vector3) + to.normalized() * 15.0, 4.0])
	return out


func _danger(e: RoninCarmesi, p: Vector3, marks: Array) -> bool:
	for m: Array in marks:
		if _in_strip(p, m[0], m[1], m[2]):
			return true
	return e.hazards.river_dangerous() and e.hazards.in_river(p, 0.9)


func _dodge(e: RoninCarmesi, delta := 1.0 / 60.0) -> void:
	_clock += delta
	var p := player.global_position
	var marks := _marked(e)
	var jump := false
	# Quien ha visto la postura ya espera la luna: no vuelve a tardar en reaccionar.
	if e.state == S.LUNA:
		var key := "p%d.%d" % [e.attacks_started, e._count]
		if e._stage == 0:
			_noticed(key)
		for m in e.hazards._moons:
			if m["on"] and not _seen.has("m%d" % m["group"]):
				_seen["m%d" % m["group"]] = float(_seen.get(key, _clock))
	for m in e.hazards._moons:
		if m["on"] and absf(sin(m["roll"])) <= 0.2 and _noticed("m%d" % m["group"]):
			var to: Vector3 = p - (m["pos"] as Vector3)
			var ahead := to.dot(m["dir"])
			var side := absf(to.dot((m["dir"] as Vector3).cross(Vector3.UP)))
			if ahead > 0.0 and ahead / maxf(float(m["speed"]) - player.velocity.dot(m["dir"]), 6.0) < 0.24 and side < 3.0:
				jump = true
	for c in e.hazards._circles:
		if not c["on"] or not _noticed("c%d" % c["group"]):
			continue
		var from: Vector3 = p - (c["c"] as Vector3)
		from.y = 0.0
		var out := float(c["r"]) + 0.8 - from.length()
		if out <= 0.0:
			continue
		if float(c["t"]) > 0.0 and out / 10.2 < float(c["t"]) + 0.05:
			if _goal == Vector3.INF:
				_goal = p + (from.normalized() if from.length() > 0.3 else Vector3.RIGHT) * (out + 1.5)
		elif float(c["t"]) <= 0.0:
			var gap: float = from.dot(c["dir"]) - float(c["d"])
			if gap > 0.0 and gap / float(c["speed"]) < 0.2:
				jump = true
	if jump and player.is_on_floor():
		player.request_jump()
	if _goal != Vector3.INF:
		var g := _goal - p
		g.y = 0.0
		_still = _still + delta if player.velocity.length() < 3.0 else 0.0
		if _still > 0.12:                 # contra una pared: por otro lado
			_blocked = g.normalized()
			_still = 0.0
			_goal = Vector3.INF
			_round = 24
			_turn = -_turn
		elif g.length() < 0.8 or _danger(e, _goal, marks):
			_goal = Vector3.INF
	var area: Rect2 = e.hazards.rect
	if area.size != Vector2.ZERO and not area.grow(-1.0).has_point(Vector2(p.x, p.z)):
		# La pelea es dentro. Si un obstáculo le cierra el paso lo rodea: empujando sin más se quedaba ahí toda la pelea.
		_goal = Vector3(area.get_center().x, p.y, area.get_center().y)
		if _round > 0:
			_goal = p + (_goal - p).rotated(Vector3.UP, 1.9 * _turn)
	elif _goal == Vector3.INF and _danger(e, p, marks):
		var best := INF
		var v := Vector3(player.velocity.x, 0, player.velocity.z) / 20.0      # no cambia de idea a cada paso
		for r: float in [2.5, 4.0, 6.0, 9.0, 12.0]:
			for i in 16:
				var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
				var q := p + d * r
				var rect: Rect2 = e.hazards.rect
				if rect.size != Vector2.ZERO and not rect.grow(-1.0).has_point(Vector2(q.x, q.z)) or _danger(e, q, marks):
					continue
				var c := r + (3.0 if _danger(e, p + d * r * 0.5, marks) and r > 4.0 else 0.0) + (2.0 if q.distance_to(e.global_position) < 3.0 else 0.0) - 3.0 * v.dot(d) + (20.0 if _blocked.dot(d) > 0.5 else 0.0)
				if c < best:
					best = c
					_goal = q
			if best < INF:
				break
	_round = maxi(_round - 1, 0)
	var go := Vector3.ZERO
	if _goal != Vector3.INF:
		go = _goal - p
		go.y = 0.0
		go = go.normalized()
		# cruza el río saltando
		if e.hazards.river == R.FLOW and player.is_on_floor() and e.hazards.in_river(p + go * 1.5, 0.3):
			player.request_jump()
	if not _armed:
		player.yaw = 0.0
		player.move_input = Vector2(go.x, -go.z)
		player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
		return
	# Con un arma en la mano: apunta al jefe con retraso y algo de error, y si no hay peligro busca su distancia.
	var to := e.global_position + Vector3(0, 1.4, 0) - player.camera.global_position
	var flat := Vector3(to.x, 0, to.z)
	var melee := player.weapons.weapon().is_melee()
	if go == Vector3.ZERO and not e.vanished:
		var want := 2.2 if melee else 5.0 if player.weapons.weapon().id == "infierno" else 9.0
		var n := flat.normalized()
		go = n * clampf((flat.length() - want) / 2.0, -1.0, 1.0) + (Vector3.ZERO if melee else n.cross(Vector3.UP) * 0.4 * signf(sin(_clock * 0.7)))
		if _danger(e, p + go.limit_length(1.0) * 1.5, marks):
			go = Vector3.ZERO
	if not e.vanished:
		player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z) + 0.035 * sin(_clock * 5.0), 1.0 - exp(-25.0 * delta))
		player.pitch = lerpf(player.pitch, atan2(to.y, flat.length()), 1.0 - exp(-25.0 * delta))
		player._apply_rotation()
	var aimed := absf(angle_difference(player.yaw, atan2(-to.x, -to.z))) < 0.15 and not e.vanished and (not melee or flat.length() < 5.0)
	if aimed and not _held:
		player.weapons.trigger_down()
		_held = true
		_hold_t = 0.0
	elif _held:
		_hold_t += delta
		if not aimed or not player.weapons.weapon().automatic and _hold_t > 0.2:
			player.weapons.trigger_up()
			_held = false
	var local := Basis(Vector3.UP, -player.yaw) * go.limit_length(1.0)
	player.move_input = Vector2(local.x, -local.z)
	player.set_sprint(true)      # se esquiva corriendo, como haría el jugador


# ------------------------------------------------------------------ modelo

func test_model() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := await _boss(Vector3(0, 0.1, 0))
	await _sec(1.5)
	var parts := 0
	var tris := 0
	var box := AABB()
	for mi: MeshInstance3D in e.visual.find_children("*", "MeshInstance3D", true, false):
		parts += 1
		tris += mi.mesh.get_faces().size() / 3
		var ab := mi.global_transform * mi.get_aabb()
		box = ab if box.size == Vector3.ZERO else box.merge(ab)
	check(parts <= 20 and tris <= 5000 and e.is_on_floor(), "%s: modelo ligero (%d mallas, %d triángulos) sobre el suelo" % [L, parts, tris])
	check(box.size.y > 2.7 and box.size.y < 3.6 and absf(box.position.y) < 0.15, "%s: %.1f m de alto, con los pies en el suelo" % [L, box.size.y], str(box))
	# En todas las poses la mano derecha está en la espada y los pies en el suelo.
	var m := e.model
	e.set_physics_process(false)
	var bad := ""
	for pose: String in RoninModel.POSES:
		m.pose = pose
		m.update(0.0, true)
		var wrist: Vector3 = m._fore[0].transform * Vector3(0, -RoninModel.FORE, 0)
		if wrist.distance_to(m.sword.position) > 0.07:
			bad += " %s %.2f" % [pose, wrist.distance_to(m.sword.position)]
	check(bad == "", "%s: la mano no suelta la espada en ninguna de las %d poses" % [L, RoninModel.POSES.size()], bad)
	check(m.head.global_position.y < m.hat.global_position.y and m.hat.get_parent() == m.head, "%s: lleva el sombrero sobre la cabeza" % L)
	check(e._ghosts.size() == 4 and e.ghosts_up() == 0 and e._ghosts[0].blade_mat != m.blade_mat and e._ghosts[0].eye_mat == null, "%s: espectros preparados de antemano, sin ojo y con la espada apagada" % L)
	await _free(e)
	check(RoninCarmesi.current == null, "%s: la barra desaparece al irse" % L)


# ------------------------------------------------------------------ los ocho ataques

## Un ataque. Devuelve daño recibido, si hubo aviso y cuánto duró hasta el primer golpe.
func _try(kind: String, ph: int, dist: float, dodging: bool) -> Dictionary:
	await _place_player(Vector3(0, 0.1, dist * 0.5), true)
	var e := await _boss(Vector3(0, 0.1, -dist * 0.5), "ninguno", ph)
	await _sec(0.5)
	_new_bot()
	e.force_attack = kind
	e.cooldown = 0.0
	if kind == "rio":
		e.hazards.river = R.NONE       # un río nuevo, no el charco del principio
	player.invulnerable = false
	var hp := [0.0]
	var first := [-1.0]
	var trace: Array[String] = []
	var t := [0.0]
	var track := func(a: float, _from: Vector3) -> void:
		hp[0] += a
		if first[0] < 0.0:
			first[0] = t[0]
		trace.append("%.2fs golpe %d, suelo %s, y %.2f, v %.0f, a %.1f m, fuera %s, %s" % [t[0], e._count, player.is_on_floor(), player.global_position.y, player.velocity.length(), e.global_position.distance_to(player.global_position), str(_goal != Vector3.INF), (e.hazards._moons.filter(func(m: Dictionary) -> bool: return m["on"]).map(func(m: Dictionary) -> String: return "%.1f" % m["roll"]))])
	player.damaged.connect(track)
	var ended := false
	var exposed := 0.0
	for i in 60 * 14:
		await get_tree().physics_frame
		player.health = player.health_max
		if e.attacks_started > 0:
			e.force_attack = "ninguno"
			t[0] += 1.0 / 60.0
		if dodging:
			_dodge(e)
		if e.state == S.RECOVER:
			ended = true
			exposed = maxf(exposed, e.vulnerable_multiplier())
		if ended and e.state == S.STALK and e.hazards.active() == 0 and not e.hazards.river_dangerous():
			break
	player.damaged.disconnect(track)
	if dodging and hp[0] > 0.0 and OS.has_environment("TRACE"):
		print("  -- %s fase %d dist %.0f: %s" % [kind, ph, dist, trace])
	player.move_input = Vector2.ZERO
	var out := {"dmg": hp[0], "first": first[0], "secs": t[0], "ended": ended, "exposed": exposed, "used": e.used.has(kind), "left": e.hazards.active() + e.ghosts_up()}
	await _free(e)
	return out


func test_attacks() -> void:
	for a: String in RoninCarmesi.ATTACKS:
		var from: int = RoninCarmesi.ATTACKS[a]
		var hit := 0
		var first := 99.0
		var clean := true
		var tries := 10 if a == "rio" else 8 if a == "mil" else 3
		for i in tries:
			var r := await _try(a, from, 11.0, false)
			hit += int(r["dmg"] > 0.0)
			if r["first"] >= 0.0:
				first = minf(first, r["first"])
			clean = clean and r["ended"] and r["used"] and r["left"] == 0 and r["exposed"] > 1.0
		check(hit >= (1 if a == "rio" else 2 if a == "mil" else 3), "%s · %s: quieto te alcanza (%d de %d)" % [L, a, hit, tries])
		check(first >= 0.7, "%s · %s: el primer golpe tarda %.2f s desde que empieza el aviso" % [L, a, first])
		check(clean, "%s · %s: termina, descansa recibiendo más daño y no deja nada en la arena" % [L, a])
		for ph in range(from, 4):
			var total := 0.0
			var untouched := 0
			var n := 12
			for i in n:
				var r := await _try(a, ph, [7.0, 11.0, 15.0][i % 3], true)
				total += r["dmg"]
				untouched += int(r["dmg"] <= 0.0)
			check(untouched >= n - 3, "%s · %s, fase %d: se esquiva (%d de %d sin un rasguño, %.0f de daño medio)" % [L, a, ph, untouched, n, total / n])


# ------------------------------------------------------------------ espectros

func test_ghosts() -> void:
	for ph in [1, 2, 3]:
		await _place_player(Vector3(0, 0.1, 5), true)
		var e := await _boss(Vector3(0, 0.1, -5), "danza", ph)
		e.cooldown = 0.0
		var up := 0
		var real := 0
		var ghosts_hit := false
		for i in 400:
			await get_tree().physics_frame
			up = maxi(up, e.ghosts_up())
			if e._figures.size() > 0:
				real = e._figures.filter(func(f: Dictionary) -> bool: return f["real"]).size()
				for f in e._figures:
					if not f["real"] and int(f["stage"]) == 3 and float(f["t"]) > 0.35 and e.hits_by.has("danza") and _real_stage(e) < 3:
						ghosts_hit = true
			if e.state == S.RECOVER:
				break
		check(up == int(e.danza_copies[ph - 1]) and real == 1 and e.ghosts_up() == 0, "%s · espectros, fase %d: %d copias, un solo verdadero, y se deshacen al acabar" % [L, ph, up], str(real))
		check(not ghosts_hit, "%s · espectros, fase %d: las copias no hacen daño" % [L, ph])
		await _free(e)
	# Castigar al verdadero la deshace antes y lo deja vendido.
	await _place_player(Vector3(0, 0.1, 5), true)
	var e := await _boss(Vector3(0, 0.1, -5), "danza")
	e.cooldown = 0.0
	while e._figures.is_empty():
		await get_tree().physics_frame
	await _frames(5)
	check(e.model.blade_mat.albedo_color.r > 0.6 and e._ghosts[0].blade_mat.albedo_color.r < 0.3 and e._ghosts[0].global_position.y > 0.1, "%s · espectros: solo la espada del verdadero es roja, y las copias flotan" % L)
	e.apply_area_damage(e.danza_break + 5.0, e.global_position)
	await _frames(3)
	check(e.breaks == 1 and e.state == S.RECOVER and e.ghosts_up() == 0 and e.vulnerable_multiplier() > 1.4, "%s · espectros: dañar al verdadero deshace la danza y lo deja vendido" % L)
	await _free(e)


func _real_stage(e: RoninCarmesi) -> int:
	for f in e._figures:
		if f["real"]:
			return f["stage"]
	return 4


# ------------------------------------------------------------------ río de sangre

func test_river() -> void:
	await _place_player(Vector3(0, 0.1, 6), true)
	var e := await _boss(Vector3(0, 0.1, -6), "ninguno", 3)
	var h := e.hazards
	check(h.river == R.REST and not h.river_dangerous(), "%s · río: la sangre está en el suelo desde el principio, quieta" % L)
	player.global_position = h._r_pts[h._r_pts.size() / 2] + Vector3(0, 0.05, 0)
	player.invulnerable = false
	await _sec(1.0)
	check(player.health == player.health_max, "%s · río: quieta no hace daño" % L)
	player.invulnerable = true
	var worst := 0.0
	var split := 0
	var warned := 99.0
	for i in 12:
		h.surge(e.river_warn, 1.8, e.river_speed, e.river_size, player.global_position)
		var warn := 0.0
		var n := 0
		var wet := 0
		while h.river == R.WARN:
			await get_tree().physics_frame
			warn += 1.0 / 60.0
		warned = minf(warned, warn)
		await _sec(1.7)
		for x in range(-20, 21, 2):
			for z in range(-20, 21, 2):
				n += 1
				wet += int(h.in_river(Vector3(x, 0, z), 0.4))
		worst = maxf(worst, float(wet) / n)
		split += int(h.river_len > 30.0)
		while h.river != R.NONE:
			await get_tree().physics_frame
	check(worst < 0.3, "%s · río: como mucho ocupa el %.0f %% de la arena" % [L, worst * 100.0])
	check(split >= 10 and warned > 1.4, "%s · río: cruza la arena de lado a lado y avisa %.1f s antes" % [L, warned], str(split))
	# Cruzarlo corriendo y saltando.
	h.river = R.NONE
	h.stats["rivers"] = 0
	h.surge(0.1, 60.0, 80.0, e.river_size, Vector3.ZERO)
	await _sec(1.5)
	var mid := h._r_pts[h._r_pts.size() / 2]
	var d := (h._r_pts[h._r_pts.size() / 2 + 1] - mid).normalized().cross(Vector3.UP)
	player.invulnerable = false
	player.health = player.health_max
	player.global_position = mid - d * 8.0
	player.global_position.y = 0.05
	await _frames(3)
	player.move_input = Vector2(d.x, -d.z)
	player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
	var jumped := false
	for i in 100:
		await get_tree().physics_frame
		if not jumped and (player.global_position - mid).dot(d) > -4.5:
			jumped = true
			player.request_jump()
		if (player.global_position - mid).dot(d) > 6.0:
			break
	player.move_input = Vector2.ZERO
	check(player.health == player.health_max and (player.global_position - mid).dot(d) > 5.0, "%s · río: se cruza de un salto sin daño" % L, "%.0f" % player.health)
	player.global_position = mid + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	await _sec(1.0)
	check(player.health < player.health_max - 10.0 and player.health > 50.0, "%s · río: quedarse dentro sí hace daño (%.0f en 1 s)" % [L, player.health_max - player.health])
	await _free(e)


# ------------------------------------------------------------------ fases

func test_phases() -> void:
	await _place_player(Vector3(0, 0.1, 8), true)
	var e := await _boss(Vector3(0, 0.1, -4))
	e.force_attack = ""
	await _frames(2)
	e.apply_area_damage(99999.0, e.global_position)
	check(e.phase == 2 and absf(e.health - e.max_health * 0.65) < 1.0 and e.invulnerable(), "%s: un golpe enorme no se salta la fase 2" % L)
	await _sec(2.2)
	check(e.state == S.SEPULTURA and e.used.has("sepultura"), "%s: La pesadilla empieza con la Sepultura roja" % L, str(e.state))
	while e.invulnerable():
		await get_tree().physics_frame
	e.apply_area_damage(99999.0, e.global_position)
	check(e.phase == 3 and absf(e.health - e.max_health * 0.3) < 1.0 and e.hazards._rows.is_empty(), "%s: tampoco la fase 3, y lo que hubiera en la arena se limpia" % L)
	await _sec(2.6)
	check(e.hazards.river_dangerous() and e.used.has("rio"), "%s: El infierno empieza moviendo la sangre" % L)
	while e.invulnerable():
		await get_tree().physics_frame
	e.apply_area_damage(99999.0, e.global_position)
	check(not e.alive, "%s: en la fase 3 sí se le puede rematar" % L)
	await _free(e)
	# En mitad de Mil cortes (desaparecido) no se queda invisible.
	e = await _boss(Vector3(0, 0.1, -4), "mil", 2)
	e.cooldown = 0.0
	while not e.vanished:
		await get_tree().physics_frame
	check(e.apply_area_damage(500.0, e.global_position).is_empty(), "%s: mientras no se le ve, no recibe daño" % L)
	await _sec(5.0)
	check(not e.vanished and e.visual.visible and e.collision_layer != 0, "%s: tras Mil cortes vuelve a estar a la vista" % L)
	await _free(e)


# ------------------------------------------------------------------ comportamiento

func test_ai() -> void:
	var per := {1: {}, 2: {}, 3: {}}
	var orders := {}
	var rests := 0.0
	var secs := 0.0
	var illegal := ""
	var dealt := {1: 0.0, 2: 0.0, 3: 0.0}
	var time := {1: 0.0, 2: 0.0, 3: 0.0}
	var overlap := 0
	for ph in [1, 2, 3]:
		await _place_player(Vector3(0, 0.1, 6), true)
		var e := await _boss(Vector3(0, 0.1, -6), "", ph)
		_new_bot()
		player.invulnerable = false
		var hurt := func(a: float, _f: Vector3) -> void:
			dealt[ph] += a
			if OS.has_environment("TRACE"):
				print("  -- ia %d %s golpe %d etapa %d, a %.1f m, y %.2f, v %.0f, fuera %s, en %s, lunas %s" % [ph, e.last_attack, e._count, e._stage, e.global_position.distance_to(player.global_position), player.global_position.y, player.velocity.length(), _goal != Vector3.INF, str(player.global_position.round()), e.hazards._moons.filter(func(m: Dictionary) -> bool: return m["on"]).map(func(m: Dictionary) -> String: return "%.1f a %.1f" % [m["roll"], (m["pos"] as Vector3).distance_to(player.global_position)])])
		player.damaged.connect(hurt)
		var last := 0
		var seq := ""
		var until := 60 * 180
		for i in 60 * 300:
			# 100 s; si el azar aún no ha sacado alguno de los que le quedan, un poco más. En 100 s caben pocos
			# golpes y una mala racha engaña: si se pasa del límite, se mide la media de 300 s enteros.
			if i == 60 * 100 and dealt[ph] / time[ph] * 60.0 >= 100.0:
				until = 60 * 300
			if i >= until or until < 60 * 300 and i > 60 * 100 and e.used.size() == [3, 6, 8][ph - 1]:
				break
			await get_tree().physics_frame
			player.health = player.health_max
			_dodge(e)
			time[ph] += 1.0 / 60.0
			if e.attacks_started != last:
				last = e.attacks_started
				seq += e.last_attack.left(2)
			if e.state in [S.STALK, S.RECOVER]:
				rests += 1.0 / 60.0
			secs += 1.0 / 60.0
			if e.hazards.river_dangerous() and e.state in [S.JUICIO, S.CIRCULO, S.MIL, S.SEPULTURA, S.DANZA]:
				overlap += 1
		player.damaged.disconnect(hurt)
		player.move_input = Vector2.ZERO
		print("  golpes fase %d: %s" % [ph, e.hits_by])
		per[ph] = e.used.duplicate()
		for a: String in e.used:
			if RoninCarmesi.ATTACKS[a] > ph:
				illegal += " %s en %d" % [a, ph]
		for c in e.chains:
			var p := c.split(">")
			if int(RoninCarmesi.FOLLOW[p[0]][p[1]]) > ph:
				illegal += " " + c
		orders[ph] = [seq, e.chains]
		await _free(e)
	print("  uso por fase: ", per)
	print("  cadenas: ", orders)
	print("  daño/min al jugador automático: ", dealt.keys().map(func(k: int) -> String: return "%d: %.0f" % [k, dealt[k] / time[k] * 60.0]))
	check(per[1].size() == 3 and per[2].size() == 6 and per[3].size() == 8, "%s: usa 3, 6 y 8 ataques según la fase (los anteriores siguen)" % L, str(per))
	check(illegal == "", "%s: nada fuera de su fase ni combinaciones prohibidas" % L, illegal)
	check((orders[2][1] as Array).size() > 0 and (orders[3][1] as Array).size() > (orders[1][1] as Array).size(), "%s: combina ataques, más cuanto más avanza (%d, %d y %d en 100 s)" % [L, orders[1][1].size(), orders[2][1].size(), orders[3][1].size()])
	check(rests / secs > 0.2, "%s: deja respirar (%.0f %% del tiempo sin atacar)" % [L, rests / secs * 100.0])
	check(overlap == 0, "%s: con el río en marcha no usa ataques que cierren la salida" % L, str(overlap))
	for ph in [1, 2, 3]:
		check(dealt[ph] / time[ph] * 60.0 < 100.0, "%s, fase %d: el combate completo se aguanta esquivando (%.0f de daño por minuto)" % [L, ph, dealt[ph] / time[ph] * 60.0])
	# Escondido tras un muro, te busca él.
	await _place_player(Vector3(0, 0.1, 10), true)
	_wall_between(Vector3(0, 0, 10), Vector3(0, 0, -4))
	var e := await _boss(Vector3(0, 0.1, -4), "")
	e.cooldown = 0.0
	var found := false
	for i in 60 * 12:
		await get_tree().physics_frame
		if e.can_see_player():
			found = true
			break
	_remove_wall()
	check(found, "%s: si te escondes, te encuentra" % L)
	await _free(e)


# ------------------------------------------------------------------ muerte

func test_death() -> void:
	await _place_player(Vector3(0, 0.1, 8), true)
	var e := await _boss(Vector3(0, 0.1, 0), "ninguno", 3)
	Dismember.instance.clear()
	e.apply_area_damage(99999.0, e.global_position)
	check(not e.alive and e.collision_layer == 0, "%s: muere" % L)
	await _sec(2.9)
	check(e.lost_limbs.has("head") and Dismember.instance.active_pieces() == 1, "%s: su cabeza cae con el sombrero (sistema de desmembramientos)" % L)
	await _sec(2.5)
	check(not is_instance_valid(e), "%s: y desaparece" % L)
	check((get_node("/root/Settings").get_value("boss_fights") as Dictionary).is_empty(), "%s: en una zona de pruebas no se guarda nada" % L)
	await _frames(3)


# ------------------------------------------------------------------ cinemática y campaña

func _open(kind: String) -> void:
	var M = load("res://scripts/main.gd")
	main.queue_free()
	await _frames(5)
	M.level_kind = kind
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(8)
	player = main.player
	player.invulnerable = true


func _until(cond: Callable, secs := 20.0) -> bool:
	for i in int(secs * 60.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func _samurai_dies(at := Vector3.INF) -> void:
	await _until(func() -> bool: return SamuraiInfernal.current != null and SamuraiInfernal.current.phase == 2 and not SamuraiInfernal.current.invulnerable())
	var s := SamuraiInfernal.current
	if at != Vector3.INF:
		s.global_position = at
	await _frames(2)
	s.apply_area_damage(99999.0, s.global_position)


func test_cinematic() -> void:
	RoninCarmesi.default_skip_intro = false
	await _open("ronin")
	player.global_position = Vector3(128, 12.1, 0)
	await _until(func() -> bool: return SamuraiInfernal.current != null)
	await _sec(0.2)
	check(SamuraiInfernal.current.health < 400.0, "Zona de pruebas: el Samurái sale casi vencido")
	# Deja un dedo en el joystick: al volver la cámara no puede quedarse pegado.
	await _samurai_dies()
	var stick: Vector2 = main.hud.move_stick.center
	main.hud.router.handle_touch(3, stick, true)
	main.hud.router.handle_drag(3, stick + Vector2(0, -200), Vector2(0, -200))
	await _until(func() -> bool: return RoninCarmesi.current != null and RoninCarmesi.current.intro != null)
	var e := RoninCarmesi.current
	check(e != null and e.intro.full and e.vanished and not main.level.gate_open, "Cinemática: al caer el Samurái empieza, y la puerta sigue cerrada")
	if e == null:
		return
	var i := e.intro
	var victim := i.victim
	var steps: Array[int] = []
	var control := 0.0
	var flash_at := -1.0
	var seen_whole := false
	var secs := 0.0
	while e.intro != null and secs < 20.0:
		await get_tree().physics_frame
		secs += 1.0 / 60.0
		if steps.is_empty() or steps[-1] != i.step:
			steps.append(i.step)
		if not i.filming:
			control += 1.0 / 60.0
		else:
			check_cam(get_viewport().get_camera_3d() == i._cam)
		if i.step == RoninIntro.Step.DYING and e.vanished:
			seen_whole = is_instance_valid(victim) and victim.visual.visible
		if i.step == RoninIntro.Step.STILL and flash_at < 0.0:
			flash_at = secs
			check(not e.vanished and is_instance_valid(victim) and e.global_position.distance_to(victim.global_position) < 5.0, "Cinemática: tras el destello el Ronin ya está delante del Samurái")
	check(steps == [RoninIntro.Step.KNEEL, RoninIntro.Step.DYING, RoninIntro.Step.STILL, RoninIntro.Step.SPLIT, RoninIntro.Step.PORTRAIT, RoninIntro.Step.DONE] or steps == [0, 1, 2, 3, 4], "Cinemática: rodillas, destello, silencio, corte y retrato, en ese orden", str(steps))
	check(seen_whole and i.halves.size() == 2 and not is_instance_valid(victim), "Cinemática: el Samurái se parte en dos mitades")
	check(e.hazards.river == R.REST and e.hazards.river_len > 10.0, "Cinemática: su sangre forma un río de %.0f m" % e.hazards.river_len)
	check(i.camera_time > 3.0 and i.camera_time < 5.6 and _cam_ok, "Cinemática: la cámara se va del jugador solo %.1f s" % i.camera_time)
	check(player.process_mode == Node.PROCESS_MODE_INHERIT and player.visible and get_viewport().get_camera_3d() == player.camera and main.hud.router.visible and main.hud.router.enabled, "Cinemática: devuelve cámara, mandos e interfaz")
	check(player.move_input == Vector2.ZERO and not main.hud.move_stick.is_active(), "Cinemática: el joystick no se queda pegado", str(player.move_input))
	var d := e.global_position - player.global_position
	check(absf(angle_difference(player.yaw, atan2(-d.x, -d.z))) < 0.3, "Cinemática: te deja mirando al Ronin")
	main.hud.router.handle_touch(3, stick, false)
	main.hud.router.handle_touch(4, stick, true)
	main.hud.router.handle_drag(4, stick + Vector2(0, -200), Vector2(0, -200))
	var was := player.global_position
	await _sec(0.4)
	main.hud.router.handle_touch(4, stick, false)
	check(player.global_position.distance_to(was) > 2.0, "Controles táctiles: el joystick responde nada más empezar el combate")
	# Reintento: directo contra el Ronin y sin cinemática.
	player.invulnerable = false
	player.take_damage(9999.0, e.global_position)
	player.invulnerable = true
	await _frames(10)
	player.global_position = Vector3(122, 12.1, 0)
	await _until(func() -> bool: return RoninCarmesi.current != null and is_instance_valid(RoninCarmesi.current) and RoninCarmesi.current != e, 5.0)
	e = RoninCarmesi.current
	check(e != null and SamuraiInfernal.current == null, "Reintento: no hay que repetir al Samurái")
	var t := 0.0
	var filmed := false
	while e and e.presenting() and t < 9.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		filmed = filmed or (e.intro != null and e.intro.filming)
	check(not filmed and t < 1.6 and e.health == e.max_health, "Reintento: sin cinemática, combate en %.1f s" % t)
	# Reiniciar el nivel a media cinemática lo devuelve todo.
	RoninCarmesi.intro_seen_here = false
	main.restart_level()
	await _frames(10)
	player.global_position = Vector3(128, 12.1, 0)
	await _until(func() -> bool: return SamuraiInfernal.current != null)
	await _samurai_dies()
	await _until(func() -> bool: return RoninCarmesi.current != null and RoninCarmesi.current.intro != null and RoninCarmesi.current.intro.filming)
	await _sec(1.4)
	main.restart_level()
	await _frames(5)
	check(player.process_mode == Node.PROCESS_MODE_INHERIT and player.visible and get_viewport().get_camera_3d() == player.camera and main.hud.router.enabled and RoninCarmesi.current == null, "Reiniciar a media cinemática devuelve cámara y mandos")
	# El Samurái cae en sitios difíciles: esquina, junto a una columna, pegado al jugador.
	for at: Vector3 in [Vector3(119, 12.1, -20), Vector3(141, 12.1, 13), Vector3(158, 12.1, 0), Vector3(130, 12.1, 1)]:
		RoninCarmesi.intro_seen_here = false
		main.restart_level()
		await _frames(10)
		player.global_position = Vector3(128, 12.1, 0)
		await _until(func() -> bool: return SamuraiInfernal.current != null)
		await _samurai_dies(at)
		await _until(func() -> bool: return RoninCarmesi.current != null)
		e = RoninCarmesi.current
		var ok := await _until(func() -> bool: return not is_instance_valid(e) or not e.presenting(), 12.0)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = e._probe
		q.transform = Transform3D(Basis(), e.global_position + Vector3(0, 1.35, 0))
		q.collision_mask = WeaponController.LAYER_WORLD
		check(ok and e.get_world_3d().direct_space_state.intersect_shape(q).is_empty() and absf(e.global_position.y - 12.0) < 0.4, "Cinemática con el Samurái en %s: el Ronin queda en sitio libre" % str(at), str(e.global_position))


var _cam_ok := true


func check_cam(ok: bool) -> void:
	_cam_ok = _cam_ok and ok


func test_campaign() -> void:
	RoninCarmesi.default_skip_intro = false
	var st = get_node("/root/Settings")
	st.values["boss_fights"] = {}
	st.values["samurai_defeated"] = false
	SamuraiInfernal.default_skip_intro = true
	await _open("nivel5")
	player.global_position = Vector3(122, 12.1, 0)
	await _until(func() -> bool: return SamuraiInfernal.current != null)
	var last: int = main.level.encounters.size() - 1
	check(main.campaign.active == last, "Nivel 5: el combate final empieza con el Samurái")
	await _sec(1.0)
	SamuraiInfernal.current.apply_area_damage(99999.0, SamuraiInfernal.current.global_position)
	await _samurai_dies()
	check(bool(st.get_value("samurai_defeated")) and WeaponRegistry.locked("katana"), "Nivel 5: vencer al Samurái no da la Katana")
	var e: RoninCarmesi = null
	await _until(func() -> bool: return RoninCarmesi.current != null and RoninCarmesi.current.intro != null)
	e = RoninCarmesi.current
	check(e != null and e.intro != null and e.intro.full and not RoninCarmesi.intro_seen(), "Nivel 5: después llega el Ronin con su cinemática")
	await _until(func() -> bool: return not e.presenting(), 12.0)
	var log: Dictionary = st.get_value("boss_fights").get("ronin", {})
	check(log.get("intro", false) and int(log["attempts"]) == 1 and not log.has("defeated") and not main.level.gate_open, "Nivel 5: se guarda la cinemática vista y el intento; la salida sigue cerrada", str(log))
	var mana: int = Progression.mana()
	for i in 3:
		await _until(func() -> bool: return not e.invulnerable())
		e.apply_area_damage(99999.0, e.global_position)
	await _sec(1.0)
	check(not e.alive and RoninCarmesi.defeated() and main.level.gate_open and not WeaponRegistry.locked("katana"), "Nivel 5: al vencerlo se abre la salida y da la Katana")
	# Repetir el nivel: la entrada se ve en el sitio, sin quitarte la cámara.
	await _sec(5.0)
	check(Progression.mana() == mana + ManaConfig.enemy("ronin"), "Nivel 5: y suelta su Maná (%d)" % ManaConfig.enemy("ronin"), str(Progression.mana() - mana))
	main.restart_level()
	await _frames(10)
	player.global_position = Vector3(122, 12.1, 0)
	await _until(func() -> bool: return SamuraiInfernal.current != null)
	await _sec(1.0)
	SamuraiInfernal.current.apply_area_damage(99999.0, SamuraiInfernal.current.global_position)
	await _samurai_dies()
	await _until(func() -> bool: return RoninCarmesi.current != null)
	e = RoninCarmesi.current
	var filmed := false
	var t := 0.0
	while e.presenting() and t < 12.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		filmed = filmed or (e.intro != null and e.intro.filming)
	check(not filmed and t < 5.0, "Nivel 5: al repetirlo la cinemática no se reproduce (entrada corta, %.1f s)" % t)
	SamuraiInfernal.default_skip_intro = false
	st.values["boss_fights"] = {}
	st.values["samurai_defeated"] = false
	st.values["ronin_defeated"] = false


# ------------------------------------------------------------------ combate completo en su sala

func test_arena() -> void:
	RoninCarmesi.default_skip_intro = true
	await _open("ronin")
	player.global_position = Vector3(128, 12.1, 0)
	await _until(func() -> bool: return SamuraiInfernal.current != null)
	await _samurai_dies()
	await _until(func() -> bool: return RoninCarmesi.current != null)
	var e := RoninCarmesi.current
	await _frames(5)
	_new_bot()
	player.invulnerable = false
	var dealt := [0.0]
	player.damaged.connect(func(a: float, _f: Vector3) -> void: dealt[0] += a)
	var nodes := e.find_children("*", "", true, false).size()
	var out := ""
	var worst := 0.0
	var busy := 0
	var held := 0.0
	var last := Vector3.ZERO
	var secs := 0.0
	# Reloj real entre paso y paso: TIME_PHYSICS_PROCESS da el pico del último segundo real (con --fixed-fps,
	# el de cargar el nivel), no lo que cuesta la pelea.
	var cost: Array[float] = []
	var clock := Time.get_ticks_usec()
	for i in 60 * 120:
		await get_tree().physics_frame
		cost.append((Time.get_ticks_usec() - clock) / 1000.0)
		clock = Time.get_ticks_usec()
		secs += 1.0 / 60.0
		player.health = player.health_max
		_dodge(e)
		if i % (60 * 40) == 60 * 39:
			while e.invulnerable():
				await get_tree().physics_frame
			if e.phase < 3:
				e.apply_area_damage(99999.0, e.global_position)
		busy = maxi(busy, e.hazards.active())
		var p := e.global_position
		if absf(p.y - 12.0) > 1.2 or p.x < 112.0 or p.x > 178.0 or absf(p.z) > 26.0:
			out = str(p)
		held = held + 1.0 / 60.0 if e.state == S.STALK and e.stuck_time > 0.0 and p.distance_to(last) < 0.02 else 0.0
		worst = maxf(worst, held)
		last = p
	player.move_input = Vector2.ZERO
	cost.sort()
	print("  tiempo por paso con la pelea en marcha: mediana %.2f ms, peor 1 %% %.2f ms" % [cost[cost.size() / 2], cost[int(cost.size() * 0.99)]])
	check(cost[cost.size() / 2] < 16.0, "Rendimiento: la pelea cabe de sobra en un paso (%.1f ms de mediana)" % cost[cost.size() / 2])
	check(e.phase == 3 and e.used.size() == 8, "Combate en la sala: tres fases y los ocho ataques en 120 s", str(e.used))
	check(out == "" and worst < 1.5 and e.relocations == 0, "Combate en la sala: no se sale ni se atasca", "%s %.1f %d" % [out, worst, e.relocations])
	check(e.find_children("*", "", true, false).size() <= nodes + 2, "Combate en la sala: no crea nodos mientras lucha (%d)" % nodes, str(e.find_children("*", "", true, false).size()))
	check(busy <= 16, "Combate en la sala: como mucho %d peligros a la vez" % busy)
	check(dealt[0] / secs * 60.0 < 110.0, "Combate en la sala: esquivando, %.0f de daño por minuto" % (dealt[0] / secs * 60.0))
	await _until(func() -> bool: return not e.invulnerable())
	e.apply_area_damage(99999.0, e.global_position)
	await _sec(1.0)
	check(main.level.gate_open, "Combate en la sala: al vencerlo se abre la puerta")
	load("res://scripts/main.gd").level_kind = "test"


# ------------------------------------------------------------------ todo el arsenal

## Combate entero con una sola arma sin mejorar, con munición y recargas de verdad. WEAPON limita a unas pocas.
func test_weapons() -> void:
	RoninCarmesi.default_skip_intro = true
	var st = get_node("/root/Settings")
	var times: Array[float] = []
	for id: String in WeaponRegistry.ALL:
		var only := OS.get_environment("WEAPON")
		if only != "" and not id in only.split(","):
			continue
		st.values["equipped_weapons"] = [id]
		st.values["favorite_weapons"] = [id]
		await _open("ronin")
		player.global_position = Vector3(128, 12.1, 0)
		await _until(func() -> bool: return SamuraiInfernal.current != null)
		await _samurai_dies()
		await _until(func() -> bool: return RoninCarmesi.current != null)
		var e := RoninCarmesi.current
		await _until(func() -> bool: return not e.presenting(), 5.0)
		_new_bot()
		_armed = true
		if OS.has_environment("IDLE"):
			e.force_attack = "ninguno"      # para medir solo el arma
		_held = false
		player.invulnerable = false
		var dealt := [0.0]
		player.damaged.connect(func(a: float, _f: Vector3) -> void: dealt[0] += a)
		var secs := 0.0
		var marks := []
		var ph := 1
		while e.alive and secs < 330.0:
			await get_tree().physics_frame
			if not is_instance_valid(e) or not e.alive:
				break
			secs += 1.0 / 60.0
			player.health = player.health_max
			_dodge(e)
			if e.phase != ph:
				ph = e.phase
				marks.append("%.0f" % secs)
		player.weapons.trigger_up()
		player.move_input = Vector2.ZERO
		_armed = false
		times.append(secs)
		print("  arma %s: %.0f s (fases a los %s), %.0f de daño recibido, golpes %s" % [id, secs, marks, dealt[0], e.hits_by if is_instance_valid(e) else {}])
		# El Infierno líquido es para grupos (y flojo contra jefes): se le pide que haga mella, no que baste.
		var left := e.health / e.max_health if is_instance_valid(e) and e.alive else 0.0
		check(left < (0.8 if id == "infierno" else 0.001), "Arsenal · %s: le hace daño y sirve en este combate (%.0f s, le queda el %.0f %%)" % [id, secs, left * 100.0])
	load("res://scripts/main.gd").level_kind = "test"
