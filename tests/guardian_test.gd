extends "res://tests/beasts_test.gd"
## Pruebas del Guardián Serpentino, de los Brazales Serpiente y de la vida adicional.
## Ejecutar:  godot --headless --path . res://tests/guardian_test.tscn
## Variable ONLY=modelo,ataques,fases,muerte,brazales,arena para probar solo algunas partes.
##
## Cada ataque se prueba dos veces: quieto (te alcanza) y esquivando como haría un jugador.

const S := GuardianSerpentino.State
const L := "Guardián"


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["equipped_weapons"] = ["matadora", "minigun", "brazales", "voltaico"]
	var M = load("res://scripts/main.gd")
	M.auto_start_combat = false
	M.level_kind = "test"
	M.keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	var only := OS.get_environment("ONLY")
	if only == "" or "modelo" in only:
		await test_model_and_intro()
	GuardianSerpentino.default_skip_intro = true
	if only == "" or "ataques" in only:
		await test_attacks()
	if only == "" or "fases" in only:
		await test_phases()
	if only == "" or "muerte" in only:
		await test_death_and_reward()
	if only == "" or "brazales" in only:
		await test_brazales()
	GuardianSerpentino.default_skip_intro = false
	if only == "" or "campaña" in only:
		await test_campaign()
	if only == "" or "estructuras" in only:
		await test_structures()
	if only == "" or "arena" in only:
		await test_arena()
	settings.reset_all()
	print("\n==== RESULTADOS GUARDIÁN ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _boss(pos: Vector3) -> GuardianSerpentino:
	var e := _spawn("guardian", pos) as GuardianSerpentino
	e.aware = true
	e.last_seen_pos = player.global_position
	return e


# ------------------------------------------------------------------ modelo y presentación

func test_model_and_intro() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(20)
	var parts := 0
	var tris := 0
	var top := 0.0
	for n in e.visual.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		parts += 1
		tris += (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	check(parts <= 70 and tris <= 14000 and e.is_on_floor(), "%s: modelo optimizado (%d mallas, %d triángulos) sobre el suelo" % [L, parts, tris])
	var blocked: bool = (e.apply_damage(50.0, e.global_position + Vector3(0, 1.5, 0), 0) as Dictionary).get("blocked", false)
	check(e.state == S.INTRO and blocked and e.health == e.max_health, "%s: presentación propia sin recibir daño" % L)
	check(GuardianSerpentino.current == e, "%s: aparece su barra de vida" % L)
	await _sec(e.intro_time + 0.3)
	check(e.state != S.INTRO, "%s: tras la presentación (%.1f s) empieza a combatir" % [L, e.intro_time])
	top = (e._head.global_position.y - e.global_position.y)
	check(top > 3.6, "%s: cabeza a %.1f m de altura" % [L, top])
	await _free(e)
	check(GuardianSerpentino.current == null, "%s: la barra desaparece al irse" % L)


# ------------------------------------------------------------------ ataques

## Lanza un ataque con el jugador a `dist` metros. dodge: "" (quieto), "atras", "lado" o
## "saltar" cuando llega a dodge_state (y le queda menos de `at` segundos).
func _attack(kind: String, dist: float, dodge := "", dodge_state := -1, at := 9.0) -> Dictionary:
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, 12 - dist))
	await _frames(3)
	e.force_attack = kind
	e.cooldown = 0.0
	var info := {"warn": false, "wind": 0.0, "pools": 0, "states": {}}
	var moved := false
	var started := false
	for i in 700:
		await get_tree().physics_frame
		(info["states"] as Dictionary)[e.state] = true
		if e.attacks_started > 0 and not started:
			started = true
			e.force_attack = "ninguno"
		if e.state in [S.ZARPAZO_WIND, S.LLUVIA_WIND, S.COLA_WIND, S.EMB_WIND, S.MORD_WIND]:
			info["wind"] = float(info["wind"]) + 1.0 / 60.0
		if e._fan.visible or e._ring.visible or e._line.visible or not e._balls.is_empty():
			info["warn"] = true
		info["pools"] = maxi(info["pools"], e._pools.size())
		if not moved and dodge != "" and e.state == dodge_state and e.timer < at:
			moved = true
			match dodge:
				"atras":
					player.move_input = Vector2(0, -1)
				"lado":
					player.move_input = Vector2(1, 0)
				"saltar":
					player.request_jump()
		if started and e.state == S.STALK and e._balls.is_empty():
			break
	player.move_input = Vector2.ZERO
	info["hits"] = e.hits_by.duplicate()
	info["used"] = e.used.duplicate()
	info["poison"] = e.poison_ticks
	info["e"] = e
	return info


func _h(r: Dictionary, k: String) -> int:
	return int((r["hits"] as Dictionary).get(k, 0))


func test_attacks() -> void:
	var r: Dictionary
	# [ataque, distancia, esquiva, estado en el que se esquiva, segundos que faltan, nombre]
	for t: Array in [
			["zarpazo", 5.0, "atras", S.ZARPAZO_WIND, 0.6, "zarpazo venenoso (retrocediendo)"],
			["cola", 5.0, "saltar", S.COLA, 0.5, "latigazo de cola (saltando)"],
			["embestida", 14.0, "lado", S.EMB_WIND, 0.3, "embestida de serpiente (de lado)"],
			["mordedura", 11.0, "lado", S.MORD_WIND, 0.25, "mordedura infernal (de lado)"],
			["lluvia", 14.0, "atras", S.LLUVIA, 9.0, "lluvia tóxica (saliendo de los círculos)"]]:
		r = await _attack(t[0], t[1])
		var e: GuardianSerpentino = r["e"]
		check(int(r["used"].get(t[0], 0)) == 1 and _h(r, t[0]) >= 1 and r["warn"], "%s · %s: avisa y te alcanza si te quedas quieto" % [L, t[5]], str(r["hits"]))
		check(float(r["wind"]) >= 0.7, "%s · %s: preparación visible de %.2f s" % [L, t[0], r["wind"]])
		if t[0] in ["zarpazo", "mordedura"]:
			check(e.poison_left > 0.0 or int(r["poison"]) > 0, "%s · %s: deja envenenado unos segundos" % [L, t[0]])
		if t[0] == "lluvia":
			check(int(r["pools"]) >= 3, "%s · lluvia: deja charcos (%d)" % [L, r["pools"]])
			var ticks := e.poison_ticks
			await _sec(1.2)
			check(e.poison_ticks > ticks, "%s · lluvia: quedarse en el charco hace daño" % L)
			await _sec(float(e.pool_time[0]) + 0.5)
			check(e._pools.is_empty(), "%s · lluvia: los charcos desaparecen solos" % L)
		await _free(e)
		r = await _attack(t[0], t[1], t[2], t[3], t[4])
		e = r["e"]
		check(int(r["used"].get(t[0], 0)) == 1 and _h(r, t[0]) == 0, "%s · %s: se esquiva" % [L, t[5]], str(r["hits"]))
		await _free(e)
	# El veneno se acaba y hace el daño previsto.
	await _place_player(Vector3(0, 0.1, 12))
	var b := _boss(Vector3(0, 0.1, -10))
	b.force_attack = "ninguno"
	b._hit_player("zarpazo", 1.0, true)
	var hp := player.health
	await _sec(b.poison_time + 0.4)
	var lost := hp - player.health
	check(b.poison_left <= 0.0 and lost > b.poison_dps * b.poison_time * 0.6 and lost <= b.poison_dps * b.poison_time + 1.0, "%s · veneno: dura %.0f s y quita %.0f de vida" % [L, b.poison_time, lost])
	await _free(b)
	# Embestida contra una pared: queda aturdido y recibe más daño.
	await _place_player(Vector3(0, 0.1, 0), true)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(12, 6, 1)
	cs.shape = bx
	wall.add_child(cs)
	main.add_child(wall)
	wall.global_position = Vector3(0, 3, 3.5)
	b = _boss(Vector3(0, 0.1, -13))
	await _frames(3)
	b.force_attack = "embestida"
	b.cooldown = 0.0
	var stunned := await _wait_state(b, S.STUNNED, 300)
	b.force_attack = "ninguno"
	var res := b.apply_area_damage(20.0, b.global_position)
	check(stunned and b.wall_hits == 1 and absf(float(res.get("dealt", 0.0)) - 20.0 * b.stun_mult) < 0.1, "%s · embestida: choca con la pared, queda aturdido y recibe más daño (%.0f de 20)" % [L, float(res.get("dealt", 0.0))])
	check(b.global_position.z < 3.0, "%s · embestida: no atraviesa la pared" % L, str(b.global_position))
	wall.queue_free()
	await _free(b)
	await _test_chase("guardian", L, 7.0, Vector3(0, 0.1, -20), 6.5)


# ------------------------------------------------------------------ fases

func test_phases() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	e.force_attack = "ninguno"
	await _frames(5)
	e.apply_area_damage(3000.0, e.global_position)
	check(e.phase == 2 and absf(e.health - e.max_health * 0.6) < 0.5 and e.state == S.PHASE, "%s: al 60 %% empieza la fase 2 (un golpe enorme no se la salta)" % L)
	check((e.apply_area_damage(50.0, e.global_position) as Dictionary).is_empty(), "%s: no recibe daño mientras ruge" % L)
	await _sec(e.phase_time[0] + 0.2)
	var g2: Color = e._glow[e._cracks]
	e.apply_area_damage(9000.0, e.global_position)
	check(e.phase == 3 and e.alive and absf(e.health - e.max_health * 0.25) < 0.5, "%s: al 25 %% entra en Furia venenosa" % L)
	await _sec(e.phase_time[1] + 0.2)
	var g3: Color = e._glow[e._cracks]
	check(g3.g > g2.g * 2.0, "%s · Furia: las grietas verdes se encienden (%.1f → %.1f)" % [L, g2.g, g3.g])
	check(e.walk_speed[2] <= e.walk_speed[0] * 1.35 and e.windup_scale[2] >= 0.75, "%s · Furia: ni la velocidad ni los avisos cambian demasiado" % L)
	await _free(e)
	# Ritmo por fase: ataques, cadenas y variedad. Las pausas son al azar: con 40 s las fases 2 y 3
	# empataban a veces por suerte, así que se miden 120 s.
	var secs := 120
	var rate := []
	for ph: int in [1, 2, 3]:
		await _place_player(Vector3(0, 0.1, 12), true)
		e = _boss(Vector3(0, 0.1, 3))
		e.phase = ph
		var seq := []
		var n := 0
		var free_t := 0
		for i in 60 * secs:
			await get_tree().physics_frame
			if e.attacks_started > n:
				n = e.attacks_started
				seq.append(e.last_attack)
			if e.state in [S.STALK, S.RECOVER, S.STUNNED]:
				free_t += 1
		rate.append(n)
		var rep := 0
		var kinds := {}
		for i in seq.size():
			kinds[seq[i]] = true
			if i > 0 and seq[i] == seq[i - 1]:
				rep += 1
		check(rep == 0 and kinds.size() >= 3, "%s · fase %d: %d ataques en %d s, %d tipos y ninguno repetido seguido" % [L, ph, n, secs, kinds.size()], str(seq))
		check((e.combos > 0) == (ph > 1), "%s · fase %d: %s" % [L, ph, "encadena ataques" if ph > 1 else "ataques de uno en uno"], str(e.combos))
		check(free_t / (60.0 * secs) > 0.25, "%s · fase %d: deja huecos para contraatacar (%.0f %% del tiempo)" % [L, ph, 100.0 * free_t / (60.0 * secs)])
		await _free(e)
	# La fase 3 no va más deprisa que la 2: sus venenos son más grandes y encadena más.
	check(rate[1] > rate[0] * 1.2 and rate[2] > rate[0] * 1.2, "%s: las fases 2 y 3 atacan más a menudo que la 1" % L, str(rate))


# ------------------------------------------------------------------ muerte y recompensa

func test_death_and_reward() -> void:
	var M = load("res://scripts/main.gd")
	var st = get_node("/root/Settings")
	st.values["guardian_defeated"] = false
	for camp: bool in [false, true]:
		M.level_kind = "mexico3" if camp else "guardian"
		await _place_player(Vector3(0, 0.1, 14), true)
		var e := _boss(Vector3(0, 0.1, 0))
		e.force_attack = "ninguno"
		e.phase = 3
		await _frames(5)
		if camp:
			check(WeaponRegistry.locked("brazales") and not WeaponRegistry.usable_here("brazales"), "Brazales: bloqueados en la campaña antes de vencerlo")
		else:
			check(WeaponRegistry.usable_here("brazales"), "Brazales: se pueden usar en la zona de pruebas")
		e.apply_area_damage(e.health + 10.0, e.global_position)
		check(not e.alive and e.unlocked_brazales == camp and bool(st.get_value("guardian_defeated")) == camp,
			"%s: vencerlo en %s" % [L, "la campaña desbloquea los Brazales (guardado)" if camp else "la zona de pruebas no los desbloquea"])
		var frames := 0
		while is_instance_valid(e) and frames < 400:
			await get_tree().physics_frame
			frames += 1
		check(frames / 60.0 >= 3.0 and frames < 400, "%s: animación de muerte (%.1f s)" % [L, frames / 60.0])
	check(not WeaponRegistry.locked("brazales") and WeaponRegistry.usable_here("brazales") and WeaponRegistry.locked("katana"), "Brazales: desbloqueados en la campaña; la Katana sigue con su propio bloqueo")
	st.values["guardian_defeated"] = false
	st.save_settings()
	M.level_kind = "test"


# ------------------------------------------------------------------ Brazales Serpiente

func test_brazales() -> void:
	var ctrl: WeaponController = player.weapons
	for i in ctrl.weapons.size():
		if ctrl.weapons[i].id == "brazales":
			ctrl.select(i)
	await _place_player(Vector3(0, 0.1, 14))
	var w := ctrl.weapon() as BrazalesSerpiente
	check(w != null, "Brazales: se equipan como las demás armas")
	if w == null:
		return
	await _frames(20)
	var e := _spawn("verdugo", Vector3(0, 0.1, 11.8))
	e.set_physics_process(false)
	await _frames(3)
	var hp := e.health
	ctrl.damage_dealt = 0.0
	w.fire(ctrl)
	var dealt := ctrl.damage_dealt
	check(w.last_hits == 1 and dealt > 0.0 and absf(player.bonus_health - dealt * w.steal) < 0.01 and player.health == Player.HEALTH_MAX,
		"Brazales: el golpe (%.0f) roba %.1f de vida adicional y no toca la normal" % [dealt, player.bonus_health])
	var h1 := e.health
	var b1 := player.bonus_health
	await _sec(w.poison_time + 0.7)
	check(e.health < h1 and absf(w.poison_dealt - (h1 - e.health)) < 0.5 and player.bonus_health == b1, "Brazales: envenena (%.0f de daño en %.0f s) y el veneno no roba vida" % [h1 - e.health, w.poison_time], "vida %.0f→%.0f" % [hp, e.health])
	var b0 := w.bites
	e.max_health = 99999.0
	e.health = 99999.0
	ctrl.press_trigger() if ctrl.has_method("press_trigger") else ctrl.set("trigger_held", true)
	await _sec(1.0)
	ctrl.release_trigger() if ctrl.has_method("release_trigger") else ctrl.set("trigger_held", false)
	check(w.bites - b0 >= 6, "Brazales: ataques muy rápidos (%d en 1 s manteniendo)" % (w.bites - b0))
	for i in 240:   # con el 5 % de robo hacen falta más mordiscos para llegar al tope
		w.fire(ctrl)
	check(player.bonus_health == Player.BONUS_HEALTH_MAX, "Vida adicional: tiene un tope (%.0f)" % player.bonus_health)
	await _free(e)
	await _sec(1.0)
	check(player.bonus_health == Player.BONUS_HEALTH_MAX, "Vida adicional: no baja ni se regenera sola")
	player.take_damage(20.0, Vector3.ZERO)
	check(player.bonus_health == Player.BONUS_HEALTH_MAX - 20.0 and player.health == Player.HEALTH_MAX, "Vida adicional: se gasta antes que la normal")
	player.take_damage(45.0, Vector3.ZERO)
	check(player.bonus_health == 0.0 and absf(player.health - 85.0) < 0.01, "Vida adicional: al agotarse, el resto va a la vida normal")
	await _sec(8.0)
	check(player.bonus_health == 0.0 and player.health > 85.0, "Vida adicional: solo se regenera la normal")
	player.add_bonus_health(30.0)
	player.respawn()
	check(player.bonus_health == 0.0, "Vida adicional: al reaparecer empieza a cero")


# ------------------------------------------------------------------ combate en la caverna

func test_arena() -> void:
	var M = load("res://scripts/main.gd")
	var st = get_node("/root/Settings")
	main.queue_free()
	await _frames(5)
	M.level_kind = "guardian"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	var lv: LevelBase = main.level
	check(lv is LevelSerpiente and (lv as LevelSerpiente).arena_only, "Zona de pruebas: carga solo la caverna del templo")
	for i in 120:
		await get_tree().physics_frame
		if GuardianSerpentino.current:
			break
	var boss := GuardianSerpentino.current
	check(boss != null and boss.state == S.INTRO, "Zona de pruebas: al entrar aparece el Guardián con su presentación")
	if boss == null:
		return
	await _sec(boss.intro_time + 0.5)
	# Combate largo: el jugador corre por toda la caverna mientras el jefe pasa por sus fases.
	var pts := [Vector3(96, 0, 6), Vector3(108, 0, -10), Vector3(128, 0, -18), Vector3(142, 0, -8), Vector3(138, 0, 16), Vector3(112, 0, 14), Vector3(96, 0, -12), Vector3(122, 0, 32), Vector3(90, 0, 20)]
	var pi := 0
	var worst := 0.0
	var worst_at := Vector3.ZERO
	var held := 0.0
	var last := boss.global_position
	var out := false
	var spent := 0
	for i in 60 * 100:
		await get_tree().physics_frame
		if not boss.alive:
			break
		if i == 60 * 35 or i == 60 * 65:
			boss.apply_area_damage(9999.0, boss.global_position)
		var to: Vector3 = pts[pi] - player.global_position
		to.y = 0.0
		spent += 1
		if to.length() < 2.0 or spent > 300:
			pi = (pi + 1) % pts.size()
			spent = 0
		var d := to.normalized()
		player.yaw = atan2(-d.x, -d.z)
		player.move_input = Vector2(0, 1)
		# La mitad del tiempo se acerca a pelear: el zarpazo y la cola solo salen de cerca.
		if (i / 240) % 2 == 1:
			var near := boss.global_position - player.global_position
			near.y = 0.0
			player.yaw = atan2(-near.x, -near.z)
			if near.length() < 5.0:
				player.move_input = Vector2.ZERO
		# Tiempo seguido queriendo andar sin moverse del sitio.
		if boss.state == S.STALK and boss._no_progress > 0.0 and boss.global_position.distance_to(last) < 0.02:
			held += 1.0 / 60.0
			if held > worst:
				worst = held
				worst_at = boss.global_position
		else:
			held = 0.0
		last = boss.global_position
		if boss.global_position.y < -21.0 or boss.global_position.y > -9.0:
			out = true
	player.move_input = Vector2.ZERO
	check(boss.used.size() >= 12 and boss.phase == 3, "Combate: usa %d de sus 16 ataques en las 3 fases" % boss.used.size(), "fase %d, %s" % [boss.phase, boss.used])
	check(worst < 1.5 and boss.relocations == 0, "Combate: no se queda bloqueado (máximo %.1f s seguidos parado contra algo)" % worst, "en %s, recolocado %d" % [worst_at, boss.relocations])
	check(not out, "Combate: no se sale de la caverna")
	check(boss.get_child_count() < 50, "Combate: bolas y charcos se borran solos (%d nodos)" % boss.get_child_count())
	boss._rec_mult = 1.0
	for i in 200:
		if not boss.invulnerable():
			break
		await get_tree().physics_frame
	boss.apply_area_damage(boss.health + 10.0, boss.global_position)
	await _sec(1.0)
	check(not boss.alive and lv.gate_open and not bool(st.get_value("guardian_defeated")), "Zona de pruebas: al vencerlo se abre la puerta y no desbloquea nada en la campaña")
	M.level_kind = "test"


# ------------------------------------------------------------------ rodear las estructuras

## Lo suelta junto a cada estructura de la caverna con el jugador al otro lado o subido encima,
## sin atacar, y mide los segundos que pasa queriendo andar sin avanzar.
func test_structures() -> void:
	var M = load("res://scripts/main.gd")
	main.queue_free()
	await _frames(5)
	M.level_kind = "guardian"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	for i in 120:
		await get_tree().physics_frame
		if GuardianSerpentino.current:
			break
	var boss := GuardianSerpentino.current
	boss.skip_intro = true
	boss.force_attack = "ninguno"
	await _sec(boss.intro_time + 0.3)
	var lo := -19.8
	var hi := -13.8
	var things := {
		"pilar norte": Vector3(100, lo, -16), "pilar sur": Vector3(100, lo, 16), "altar": Vector3(122, lo, 0),
		"escalera norte": Vector3(139.5, lo, -23), "escalera sur": Vector3(109, lo, 16),
		"brasero 1": Vector3(106, lo, -14), "brasero 2": Vector3(132, lo, -14), "brasero 3": Vector3(132, lo, 14),
		"columnas": Vector3(109, lo, -29.9), "serpiente norte": Vector3(146, lo, -14), "serpiente sur": Vector3(146, lo, 14),
	}
	var cases := []
	for id: String in things:
		var c: Vector3 = things[id]
		for k in 8:
			var a := TAU * k / 8.0
			var off := Vector3(cos(a), 0, sin(a)) * 8.5
			var from := c + off
			var to := c - off
			from = Vector3(clampf(from.x, 87, 144), lo, clampf(from.z, -27, 33))
			to = Vector3(clampf(to.x, 87, 146), lo, clampf(to.z, -33, 33))
			# a sitios donde cada uno cabe de verdad
			from = NavigationServer3D.map_get_closest_point(GuardianSerpentino.own_map, from)
			to = NavigationServer3D.map_get_closest_point(Enemy.nav_map, to)
			var route := NavigationServer3D.map_get_path(GuardianSerpentino.own_map, Vector3(90, lo, 0), from, true)
			if route.is_empty() or route[-1].distance_to(from) > 1.0:
				continue   # dentro de la piedra: ahí no puede estar
			cases.append([id, from + Vector3(0, 0.1, 0), to + Vector3(0, 0.1, 0)])
	for top: Array in [["sobre el pilar norte", Vector3(100, hi, -16)], ["sobre el pilar sur", Vector3(100, hi, 16)], ["en la galería", Vector3(118, hi, -33)], ["sobre el puente", Vector3(100, hi, 0)]]:
		for from: Vector3 in [Vector3(90, lo, 0), Vector3(116, lo, 8), Vector3(136, lo, 4), Vector3(116, lo, -14)]:
			cases.append([top[0], from, top[1]])
	var stuck := {}
	var total := 0.0
	for c: Array in cases:
		boss.global_position = c[1]
		boss.velocity = Vector3.ZERO
		boss.stuck_time = 0.0
		boss._path_timer = 0.0
		boss.state = S.STALK
		var t := 0.0
		var mark := boss.global_position
		for i in 60 * 7:
			player.global_position = c[2]
			player.velocity = Vector3.ZERO
			await get_tree().physics_frame
			if i % 30 == 29:
				if i > 60 and boss.wants_to_walk and boss.global_position.distance_to(mark) < 0.5:
					t += 0.5
				mark = boss.global_position
		if t >= 1.0:
			stuck[c[0]] = maxf(stuck.get(c[0], 0.0), t)
			total += t
			if OS.get_environment("DEBUG") != "":
				print("ATASCO %s desde %s a %s: %.1f s en %s" % [c[0], c[1], c[2], t, boss.global_position])
	check(stuck.is_empty(), "Caverna: rodea todas las estructuras sin atascarse (%d recorridos)" % cases.size(), "%.0f s en total: %s" % [total, str(stuck)])

	# Ahora atacando de verdad: las embestidas lo meten en cualquier rincón y tiene que salir.
	boss.force_attack = ""
	boss.relocations = 0
	var before := boss.attacks_started
	var held := 0.0
	var worst := 0.0
	var mark := boss.global_position
	for i in 60 * 120:
		var c: Array = cases[(i / 240) * 7 % cases.size()]
		player.global_position = c[2]
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if i % 30 == 29:
			held = held + 0.5 if boss.state == S.STALK and boss.wants_to_walk and boss.global_position.distance_to(mark) < 0.5 else 0.0
			worst = maxf(worst, held)
			mark = boss.global_position
	check(worst < 2.0 and boss.relocations == 0, "Caverna: tampoco se atasca peleando 2 minutos (%d ataques, máximo %.1f s parado)" % [boss.attacks_started - before, worst], "recolocado %d veces" % boss.relocations)

	# En lo alto de un pilar no puede subir, pero no estás a salvo.
	boss.hits_by.clear()
	before = boss.attacks_started
	player.invulnerable = false
	for i in 60 * 25:
		player.global_position = Vector3(100, hi, 16)
		player.velocity = Vector3.ZERO
		player.health = Player.HEALTH_MAX
		await get_tree().physics_frame
	player.invulnerable = true
	check(boss.attacks_started - before >= 6 and not boss.hits_by.is_empty(), "Caverna: subido a un pilar también te alcanza", "%d ataques, %s" % [boss.attacks_started - before, str(boss.hits_by)])


# ------------------------------------------------------------------ en la campaña (México 3)

func test_campaign() -> void:
	var M = load("res://scripts/main.gd")
	var st = get_node("/root/Settings")
	main.queue_free()
	await _frames(5)
	st.values["guardian_defeated"] = false
	M.level_kind = "mexico3"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	var lv: LevelBase = main.level
	check(WeaponRegistry.locked("brazales"), "México 3: los Brazales empiezan bloqueados")
	await _sec(1.0)
	check(GuardianSerpentino.current == null, "México 3: el Guardián no aparece hasta llegar a la caverna")
	player.global_position = Vector3(97, -19.8, 0)
	player.velocity = Vector3.ZERO
	await _sec(1.5)
	var boss := GuardianSerpentino.current
	check(boss != null and main.arena.alive_enemies.size() == 1, "México 3: al entrar en la caverna aparece un solo jefe", "%d enemigos" % main.arena.alive_enemies.size())
	if boss == null:
		return
	check(not lv.gate_open, "México 3: la puerta está cerrada durante el combate")
	await _sec(boss.intro_time + 0.5)
	for i in 60 * 20:
		await get_tree().physics_frame
		if not boss.alive:
			break
		if i % 60 == 0:
			boss.apply_area_damage(9999.0, boss.global_position)
	check(not boss.alive, "México 3: se le puede vencer")
	await _sec(5.0)
	check(lv.gate_open, "México 3: al vencerlo se abre la puerta")
	check(st.get_value("guardian_defeated") and not WeaponRegistry.locked("brazales"), "México 3: al vencerlo se desbloquean los Brazales Serpiente")
	st.values["guardian_defeated"] = false   # no ensucia las pruebas siguientes
