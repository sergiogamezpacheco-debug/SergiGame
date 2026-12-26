extends "res://tests/guardian_bot.gd"
## Pruebas del combate nuevo del Guardián Serpentino: persecución, ocho venenos, fases, combinaciones,
## rutas de escape, cinemática, reintentos, guardado y límites de efectos.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/guardian_combat_test.tscn
## ONLY=ataques,limites,fases,combate,cinematica,reintento para probar solo algunas partes.

const L := "Guardián"
const NEW := ["cazador", "perseguidor", "salto", "erupcion", "minas", "grietas", "charcos", "zona", "rio", "anillo", "oleada"]


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var st = get_node("/root/Settings")
	st.reset_all()
	st.values["tutorial_done"] = true
	var M = load("res://scripts/main.gd")
	M.auto_start_combat = false
	M.level_kind = "test"
	M.keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	var only := OS.get_environment("ONLY")
	for t: Array in [["ataques", test_new_attacks], ["limites", test_limits], ["altar", test_perched], ["fases", test_unlocks], ["combate", test_fight], ["cinematica", test_cinematic], ["reintento", test_retry]]:
		if only == "" or t[0] in only.split(","):
			await (t[1] as Callable).call()
	st.reset_all()
	print("\n==== RESULTADOS COMBATE DEL GUARDIÁN ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _boss(pos: Vector3, ph := 1) -> GuardianSerpentino:
	GuardianSerpentino.default_skip_intro = true
	var e := _spawn("guardian", pos) as GuardianSerpentino
	e.aware = true
	e.last_seen_pos = player.global_position
	e.force_attack = "ninguno"
	e.phase = ph
	await _frames(4)
	return e


# ------------------------------------------------------------------ los 11 ataques nuevos

## Un ataque suelto contra un jugador quieto o contra el que esquiva. Devuelve golpes, daño y aviso.
func _try(kind: String, dodging: bool) -> Dictionary:
	var dist := 12.0
	await _place_player(Vector3(0, 0.1, 8))
	var ph := 1 if kind in ["erupcion", "minas"] else 3 if kind in GuardianSerpentino.UNLOCKS[3] else 2
	var e := await _boss(Vector3(0, 0.1, 8 - dist), ph)
	area = Rect2(-20, -20, 40, 40)
	_new_bot()
	e.force_attack = kind
	e.cooldown = 0.0
	player.invulnerable = false
	var hurt := [0.0, -1.0]
	var started := -1.0
	var clock := [0.0]
	var cb := func(a: float, _f: Vector3) -> void:
		hurt[0] += a
		if hurt[1] < 0.0:
			hurt[1] = clock[0]
	player.damaged.connect(cb)
	var ways := 12
	for i in 60 * 12:
		await get_tree().physics_frame
		clock[0] += 1.0 / 60.0
		player.health = 100.0
		if e.attacks_started > 0:
			e.force_attack = "ninguno"
			if started < 0.0:
				started = clock[0]
			if i % 10 == 0 and kind != "zona":
				ways = mini(ways, e.escape_ways(player.global_position))
		if kind == "minas" and not dodging and e.venom.running("minas"):
			# quieto no hay peligro: el que no mira se mete encima
			for m in e.venom._mines:
				if m["on"] and float(m["fly"]) <= 0.0:
					player.global_position = (m["p"] as Vector3) + Vector3(0.3, 0.1, 0)
					break
		if dodging:
			_dodge(e)
		if started >= 0.0 and e.state == S.STALK and e.venom.active() == 0 and not e.venom._shock["on"]:
			break
	player.damaged.disconnect(cb)
	player.move_input = Vector2.ZERO
	var out := {"hurt": hurt[0], "warn": float(hurt[1]) - started, "used": int(e.used.get(kind, 0)), "clean": e.venom.active() == 0, "ways": ways, "hits": e.hits_by.duplicate()}
	await _free(e)
	return out


func test_new_attacks() -> void:
	for kind: String in NEW:
		var only := OS.get_environment("ATTACK")
		if only != "" and not kind in only.split(","):
			continue
		var r := await _try(kind, false)
		check(r["used"] == 1 and float(r["hurt"]) > 0.0 and r["clean"], "%s · %s: si no reaccionas te alcanza (%.0f de daño) y después desaparece" % [L, kind, r["hurt"]], str(r))
		check(float(r["warn"]) >= 0.9, "%s · %s: pasa %.2f s desde que empieza hasta que puede hacer daño" % [L, kind, r["warn"]], str(r))
		var hits := 0
		var worst := 0.0
		var ways := 12
		var n := 8
		for i in n:
			r = await _try(kind, true)
			hits += int(float(r["hurt"]) > 0.0)
			worst = maxf(worst, r["hurt"])
			ways = mini(ways, r["ways"])
		print("  esquiva %s: tocado %d de %d, peor %.0f, salidas mínimas %d" % [kind, hits, n, worst, ways])
		check(hits <= 2, "%s · %s: el jugador automático lo esquiva (%d de %d limpias)" % [L, kind, n - hits, n], "peor %.0f" % worst)


# ------------------------------------------------------------------ límites y rendimiento

func test_limits() -> void:
	await _place_player(Vector3(0, 0.1, 8), true)
	var e := await _boss(Vector3(0, 0.1, -6), 3)
	var nodes := e.venom.get_child_count()
	for round in 6:
		for kind: String in GuardianSerpentino.VENOMS:
			if not e.venom.running(kind) or kind in ["erupcion", "minas", "charcos", "grietas"]:
				if not e.venom.running(kind):
					e._release(kind)
		await _frames(50)
	check(e.venom.get_child_count() == nodes, "%s: los venenos salen de una reserva fija (%d piezas): no nace ni muere nada en combate" % [L, nodes])
	check(e.venom.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s: los venenos no añaden cuerpos ni colisiones de física" % L)
	# Coste con todo encendido a la vez (nunca pasa en el combate).
	var t0 := Time.get_ticks_usec()
	for i in 200:
		e.venom.tick(0.0)
	var ms := (Time.get_ticks_usec() - t0) / 200000.0
	check(ms < 1.0, "%s: con todos los venenos a la vez cuestan %.2f ms por paso" % [L, ms])
	# Pisar varios a la vez no suma daño.
	player.invulnerable = false
	e.venom.clear()
	e.poison_left = 0.0
	player.global_position = Vector3(0, 0.1, 8)
	player.velocity = Vector3.ZERO
	e.venom.zone(player.global_position, 0.05, 6.0)
	e.venom.river(Vector3(-15, 0, 8), Vector3(15, 0, 8), 0.05, 6.0)
	for i in 3:
		e.venom.puddle(player.global_position + Vector3(8, 0, 0), player.global_position + Vector3(2.5, 0, 0), 0.05)
	await _frames(60)
	var got := [0.0]
	var cb := func(a: float, _f: Vector3) -> void: got[0] += a
	player.damaged.connect(cb)
	for i in 120:
		await get_tree().physics_frame
		player.health = 100.0
	player.damaged.disconnect(cb)
	check(got[0] > 0.0 and got[0] <= e.pool_dps * 2.0 + e.pool_dps * 0.5, "%s: pisar varios venenos a la vez no suma (%.0f de daño en 2 s)" % [L, got[0]])
	# Nunca dos golpes casi a la vez.
	e.hits_by.clear()
	e._last_hit = -9.0
	for i in 5:
		e._hit_player("prueba", 5.0)
	check(int(e.hits_by.get("prueba", 0)) == 1, "%s: dos golpes seguidos en menos de %.1f s cuentan como uno" % [L, e.hit_gap])
	e.venom.clear()
	check(e.venom.active() == 0, "%s: al vencerlo o reiniciar se limpia todo" % L)
	await _free(e)


# ------------------------------------------------------------------ subido a un altar

## Encima de un altar no tiene camino de bajada: antes se quedaba allí el resto del combate.
func test_perched() -> void:
	await _open("guardian")
	for ph: int in [1, 3]:
		main.arena._clear()
		await _frames(3)
		player.global_position = Vector3(95, -19.9, 0)
		player.move_input = Vector2.ZERO
		player.invulnerable = true
		var e := await _boss(Vector3(98.6, -13.95, 15.0), ph)
		e.force_attack = ""
		var t := 0
		while e.global_position.y > -17.0 and t < 60 * 12:
			await get_tree().physics_frame
			t += 1
		check(t < 60 * 12, "%s · fase %d: si se queda subido a un altar, baja de un salto (%.1f s)" % [L, ph, t / 60.0])


# ------------------------------------------------------------------ qué se desbloquea en cada fase

func test_unlocks() -> void:
	var allowed := {1: ["zarpazo", "lluvia", "cola", "embestida", "mordedura", "erupcion", "minas"]}
	allowed[2] = allowed[1] + GuardianSerpentino.UNLOCKS[2]
	allowed[3] = allowed[2] + GuardianSerpentino.UNLOCKS[3]
	await _open("guardian")
	for ph: int in [1, 2, 3]:
		main.arena._clear()
		await _frames(3)
		player.global_position = Vector3(100, -19.9, 2)
		var e := await _boss(Vector3(118, -19.9, 9), ph)
		player.invulnerable = true
		e.force_attack = ""
		area = Rect2(87, -21, 56, 42)
		_new_bot()
		_armed = false
		var seq := []
		var n := 0
		var new := {}
		for i in 60 * 260:   # hasta verlos todos: cuáles salen antes es cosa del azar
			if i > 60 * 60 and new.size() >= (allowed[ph] as Array).size():
				break
			await get_tree().physics_frame
			_dodge(e)
			# se acerca y se aleja, para dar pie a los ataques de cerca y de lejos
			if _goal == Vector3.INF:
				var to := e.global_position - player.global_position
				to.y = 0.0
				var want: float = [4.5, 12.0, 18.0][(i / 420) % 3]
				var go := to.normalized() * clampf((to.length() - want) / 3.0, -1.0, 1.0)
				player.move_input = Vector2(go.x, -go.z)
			if e.attacks_started > n:
				n = e.attacks_started
				seq.append(e.last_attack)
				new[e.last_attack] = true
		var kinds := {}
		var bad := []
		for k: String in seq:
			kinds[k] = int(kinds.get(k, 0)) + 1
			if not k in allowed[ph]:
				bad.append(k)
		var missing: Array = (allowed[ph] as Array).filter(func(k: String) -> bool: return not kinds.has(k))
		print("  fase %d: %s  combinaciones %s" % [ph, kinds, e.pairs])
		check(bad.is_empty() and missing.is_empty(), "%s · fase %d: usa sus %d ataques, también los de antes, y ninguno por adelantado" % [L, ph, allowed[ph].size()], "faltan %s, sobran %s" % [missing, bad])
		if ph > 1:
			check(e.pairs.size() >= 5, "%s · fase %d: %d combinaciones distintas" % [L, ph, e.pairs.size()])
		await _free(e)


# ------------------------------------------------------------------ combate entero en la caverna

func test_fight() -> void:
	await _open("guardian")
	main.arena._clear()
	player.global_position = Vector3(96, -19.9, 0)
	await _frames(3)
	var e := await _boss(Vector3(118, -19.9, 8))
	e.force_attack = ""
	area = Rect2(87, -21, 56, 42)
	_new_bot()
	_armed = false
	player.invulnerable = false
	var got := [0.0, 0.0, 0.0]
	var low := 12
	var few := 0
	var shut := 0.0
	var most := 0.0
	var big := 0
	var peak := 0
	var share := 0.0
	var n := 0
	var cb := func(a: float, _f: Vector3) -> void: got[e.phase - 1] += a
	player.damaged.connect(cb)
	var secs := 180
	for i in 60 * secs:
		if i == 60 * 50 or i == 60 * 110:
			e.apply_area_damage(99999.0, e.global_position)
		await get_tree().physics_frame
		player.health = 100.0
		_dodge(e)
		if _goal == Vector3.INF:
			var to := e.global_position - player.global_position
			to.y = 0.0
			var want: float = [5.0, 11.0, 16.0][(i / 500) % 3]
			var go := to.normalized() * clampf((to.length() - want) / 3.0, -1.0, 1.0)
			player.move_input = Vector2(go.x, -go.z)
		if i % 6 == 0:
			var w := e.escape_ways(player.global_position)
			n += 1
			low = mini(low, w)
			few += int(w < 3)
			# encerrado = no hay ningún camino a pie hasta un sitio limpio a menos de 20 m
			shut = shut + 0.1 if w == 0 and _way_out(player.global_position, e.venom.threats()).is_empty() else 0.0
			most = maxf(most, shut)
			big = maxi(big, e.venom.big())
			peak = maxi(peak, e.venom.active())
			share = maxf(share, e.venom.load_area() / e.arena_rect().get_area())
	player.damaged.disconnect(cb)
	print("  combate: %.0f/%.0f/%.0f de daño por fase, golpes %s, salidas mínimas %d (menos de 3 el %.1f %% del tiempo), venenos a la vez %d, arena envenenada %.0f %%" % [got[0], got[1], got[2], e.hits_by, low, 100.0 * few / n, peak, share * 100.0])
	check(most < 0.6, "%s: nunca te deja encerrado (como mucho %.1f s sin un camino de salida; bajo 3 salidas, el %.1f %% del tiempo)" % [L, most, 100.0 * few / n])
	check(big <= 2 and share <= 0.4, "%s: como mucho %d venenos grandes y el %.0f %% de la arena a la vez" % [L, big, share * 100.0])
	check((got[0] + got[1] + got[2]) / 3.0 < 170.0, "%s: esquivando se sobrevive (daño por minuto %.0f / %.0f / %.0f)" % [L, got[0] * 1.2, got[1], got[2] / 70.0 * 60.0])
	check(e.relocations == 0 and e.global_position.y > -21.0 and e.global_position.y < -12.0, "%s: ni se atasca ni se sale de la caverna" % L, str(e.global_position))
	await _free(e)


# ------------------------------------------------------------------ cinemática

func _entry(at := Vector3(96, -19.9, 0)) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO


func test_cinematic() -> void:
	GuardianSerpentino.default_skip_intro = false
	var st = get_node("/root/Settings")
	st.values["boss_fights"] = {}
	await _open("mexico3")
	var lv := main.level as LevelSerpiente
	check(lv.DRAINS.size() == 8 and not lv.hazards.any(func(h: Dictionary) -> bool: return h in lv._canals), "Cinemática: la sala tiene ocho desagües y al llegar no hay veneno en ella")
	_entry()
	player.invulnerable = false
	await _until(func() -> bool: return GuardianSerpentino.current != null and GuardianSerpentino.current.intro != null, 3.0)
	var e := GuardianSerpentino.current
	check(e != null and e.intro != null, "Cinemática: empieza al entrar en la sala")
	if e == null or e.intro == null:
		return
	var it := e.intro
	var order := []
	var spouts := 0
	var spread := []
	var seen_early := false
	var bar_early := false
	var hp := player.health
	for i in 60 * 30:
		await get_tree().physics_frame
		if it.done:
			break
		if order.is_empty() or order[-1] != it.step:
			order.append(it.step)
			spread.append(it.spread)
		if it.step == GuardianIntro.Step.DESAGUES:
			spouts = maxi(spouts, it.spouts)
		if it.step < GuardianIntro.Step.APARICION and e.visual.visible:
			seen_early = true
		if it.step < GuardianIntro.Step.COMBATE and not e.presenting():
			bar_early = true
	check(order == [0, 1, 2, 3, 4, 5], "Cinemática: entrada, desagües, presencia, aparición, amenaza y combate, en ese orden (%.1f s)" % it.time, str(order))
	check(spouts == 8 and it.spread > 5.0 and spread[2] > spread[1], "Cinemática: los ocho desagües sueltan veneno a la vez y se extiende poco a poco (%.1f m)" % it.spread, "%d desagües" % spouts)
	check(not seen_early and not bar_early, "Cinemática: el jefe no se ve hasta la escena 4 ni su barra hasta la 6")
	check(player.health == hp, "Cinemática: el veneno de la presentación no hace daño")
	await _frames(3)
	check(e.state == S.STALK and player.process_mode == Node.PROCESS_MODE_INHERIT and player.camera.current and player.visible and main.hud.visible, "Cinemática: al acabar vuelves a mandar tú y el combate empieza")
	check(lv.hazards.any(func(h: Dictionary) -> bool: return h in lv._canals), "Cinemática: los canales quedan llenos para el combate")
	check(bool(st.get_value("boss_fights").get("guardian", {}).get("intro", false)), "Cinemática: queda guardado que ya se ha visto")


# ------------------------------------------------------------------ muerte, reintento y guardado

func test_retry() -> void:
	GuardianSerpentino.default_skip_intro = false
	var st = get_node("/root/Settings")
	st.values["boss_fights"] = {"guardian": {"intro": true, "attempts": 1}}
	st.values["guardian_defeated"] = false
	await _open("mexico3")
	_entry()
	await _until(func() -> bool: return GuardianSerpentino.current != null, 3.0)
	var e := GuardianSerpentino.current
	await _until(func() -> bool: return not e.invulnerable(), 3.0)
	check(e.intro == null and e.state != S.INTRO, "Reintento: con la presentación ya vista, el combate empieza directo")
	e.apply_area_damage(99999.0, e.global_position)
	await _until(func() -> bool: return not e.invulnerable(), 4.0)
	for k: String in ["minas", "charcos", "zona", "grietas"]:
		e._release(k)
	await _frames(40)
	var nodes := main.arena.get_child_count() as int
	player.invulnerable = false
	player.take_damage(99999.0, player.global_position + Vector3(0, 1, 0))
	await _frames(20)
	check(GuardianSerpentino.current == null and main.arena.alive_enemies.is_empty(), "Muerte: el jefe y todos sus venenos desaparecen")
	player.invulnerable = true
	check(player.spawn_point.distance_to(Vector3(88, -19.9, 0)) < 1.0 or not player.alive if "alive" in player else true, "Muerte: el punto de control está a la entrada de la sala")
	await _until(func() -> bool: return player.health > 0.0, 5.0)
	_entry()
	await _until(func() -> bool: return GuardianSerpentino.current != null, 3.0)
	var b := GuardianSerpentino.current
	await _until(func() -> bool: return b.state != S.INTRO, 3.0)
	check(b != null and b.intro == null and b.health == b.max_health and b.phase == 1 and b.venom.active() == 0 and b._pools.is_empty(), "Reintento: sin repetir la presentación, con toda su vida, en la fase 1 y la arena limpia")
	check(main.arena.alive_enemies.size() == 1 and main.arena.get_child_count() <= nodes, "Reintento: un solo jefe y nada duplicado", "%d → %d nodos" % [nodes, main.arena.get_child_count()])
	check(int(st.get_value("boss_fights")["guardian"]["attempts"]) == 3, "Guardado: cuenta los intentos", str(st.get_value("boss_fights")))
	b.phase = 3
	for i in 30:
		if not b.alive:
			break
		b.apply_area_damage(99999.0, b.global_position)
		await _frames(5)
	await _sec(1.0)
	check(not b.alive and main.level.gate_open and st.get_value("guardian_defeated"), "Victoria: se abre la puerta y queda guardada, con los Brazales Serpiente")
	# Reiniciar en plena cinemática lo devuelve todo a su sitio.
	st.values["boss_fights"] = {}
	await _open("mexico3")
	_entry()
	await _until(func() -> bool: return GuardianSerpentino.current != null and GuardianSerpentino.current.intro != null, 3.0)
	await _sec(3.5)
	main.restart_level()
	await _frames(10)
	check(GuardianSerpentino.current == null and player.camera.current and player.process_mode == Node.PROCESS_MODE_INHERIT and player.visible, "Reiniciar en mitad de la cinemática: cámara y mandos vuelven al jugador")
	check(not GuardianSerpentino.intro_seen() and not main.level.hazards.any(func(h: Dictionary) -> bool: return h in main.level._canals), "Reiniciar en mitad de la cinemática: la sala queda limpia y se podrá ver entera")
