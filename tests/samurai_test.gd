extends "res://tests/beasts_test.gd"
## Pruebas del jefe Samurái infernal, del bloqueo de la Katana y de su Tajo infernal.
## Ejecutar:  godot --headless --path . res://tests/samurai_test.tscn
## Variable ONLY=modelo,habilidades,fase2,muerte,katana,arena para probar solo algunas partes.
##
## Cada habilidad se prueba dos veces: quieto (te alcanza) y esquivando como haría un jugador
## (alejarse, apartarse o saltar al ver el aviso). También la segunda fase, la recompensa y la
## zona de pruebas del jefe (la sala del trono del nivel 5).

const S := SamuraiInfernal.State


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
	var only := OS.get_environment("ONLY")
	if only == "" or "modelo" in only:
		await test_model_and_intro()
	SamuraiInfernal.default_skip_intro = true
	if only == "" or "habilidades" in only:
		await test_abilities()
	if only == "" or "fase2" in only:
		await test_phase2()
	if only == "" or "muerte" in only:
		await test_death_and_reward()
	if only == "" or "katana" in only:
		await test_katana_lock()
	SamuraiInfernal.default_skip_intro = false
	if only == "" or "arena" in only:
		await test_boss_arena()
	print("\n==== RESULTADOS SAMURÁI ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _boss(pos: Vector3) -> SamuraiInfernal:
	var e := _spawn("samurai", pos) as SamuraiInfernal
	e.aware = true
	e.last_seen_pos = player.global_position
	return e


# ------------------------------------------------------------------ modelo y presentación

func test_model_and_intro() -> void:
	var L := "Samurái infernal"
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(20)
	var parts := 0
	var tris := 0
	var box := AABB()
	for n in e.visual.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		parts += 1
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			var n_idx: int = (idx as PackedInt32Array).size() if idx != null else 0
			tris += (n_idx if n_idx > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		var ab := mi.global_transform * mi.get_aabb()
		box = ab if box.size == Vector3.ZERO else box.merge(ab)
	check(parts >= 40 and tris <= 6000 and e.is_on_floor(), "%s: modelo facetado (%d piezas, %d triángulos) sobre el suelo" % [L, parts, tris])
	var ninja := NinjaInfernal.new()
	check(box.size.y > 3.2, "%s: mucho más grande que el Ninja (%.1f m de alto, el Ninja ~1,9 m)" % [L, box.size.y])
	ninja.free()
	check(e._crow != null and e._crow.get_parent() == e, "%s: lleva el cuervo volando encima" % L)
	# Presentación: invulnerable mientras se levanta del trono; después empieza el combate.
	var blocked: bool = (e.apply_damage(50.0, e.global_position + Vector3(0, 1.5, 0), 0) as Dictionary).get("blocked", false)
	check(e.state == S.INTRO and blocked and e.health == e.max_health, "%s: entrada propia (se levanta, ruge y alza la katana) sin recibir daño" % L)
	check(SamuraiInfernal.current == e, "%s: aparece la barra de vida del jefe" % L)
	await _sec(e.intro_time + 0.3)
	check(e.state != S.INTRO, "%s: tras la entrada (%.1f s) empieza a combatir" % [L, e.intro_time], str(e.state))
	await _free(e)
	check(SamuraiInfernal.current == null, "%s: la barra desaparece al irse" % L)


# ------------------------------------------------------------------ habilidades

## Lanza una habilidad con el jugador a `dist` metros. dodge: "" (quieto), "atras", "lado",
## "saltar" (al empezar el estado dodge_state) o "correr" (moverse de lado todo el rato).
func _attack(kind: String, dist: float, dodge := "", dodge_state := -1, phase := 1) -> Dictionary:
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, 12 - dist))
	if phase == 2:
		e.phase = 2
	e.force_attack = kind
	e.cooldown = 0.0
	var started := false
	var moved := false
	var info := {"positions": [], "dirs": [], "ring": false, "line": false, "states": []}
	var last_state := -1
	for i in 900:
		await get_tree().physics_frame
		if e.state != last_state:
			last_state = e.state
			(info["states"] as Array).append(e.state)
			if e.state == S.DANZA_WIND or e.state == S.DANZA_SLAM:
				var rel := e.global_position - player.global_position
				(info["positions"] as Array).append(rad_to_deg(atan2(rel.x, rel.z)))
			if e.state == S.PERS_DASH:
				(info["dirs"] as Array).append(e._dir)
		if e._ring_mil.visible or e._ring_dim.visible:
			info["ring"] = true
		if e._line.visible:
			info["line"] = true
		if dodge == "correr" and started:
			player.move_input = Vector2(1, 0)
		elif not moved and dodge != "" and e.state == dodge_state and (dodge != "saltar" or e.timer < 0.1):
			moved = true
			match dodge:
				"atras":
					player.move_input = Vector2(0, -1)
				"lado":
					player.move_input = Vector2(1, 0)
				"saltar":
					player._do_jump()
		if e.attacks_started > 0 and not started:
			started = true
			e.force_attack = "ninguno"
		if started and e.state == S.STALK and i > 30:
			break
	player.move_input = Vector2.ZERO
	info["hits"] = e.hits_by.duplicate()
	info["used"] = e.used.duplicate()
	info["e"] = e
	return info


func _h(r: Dictionary, k: String) -> int:
	return int((r["hits"] as Dictionary).get(k, 0))


## Lados distintos desde los que ataca: ángulos (grados) separados al menos 40 entre sí.
func _sides(angles: Array) -> int:
	var kept := []
	for a in angles:
		if kept.all(func(b): return absf(wrapf(float(a) - float(b), -180.0, 180.0)) >= 40.0):
			kept.append(a)
	return kept.size()


func test_abilities() -> void:
	var L := "Samurái infernal"
	# 1 Corte dimensional
	var r := await _attack("dimensional", 14.0)
	var e: SamuraiInfernal = r["e"]
	check(int(r["used"].get("dimensional", 0)) == 1 and r["ring"] and _h(r, "dimensional") == 1,
		"%s · corte dimensional: desaparece, reaparece delante de ti con anillo rojo y te alcanza si te quedas quieto" % L, str(r["hits"]))
	await _free(e)
	r = await _attack("dimensional", 14.0, "atras", S.DIM_WIND)
	e = r["e"]
	check(_h(r, "dimensional") == 0, "%s · corte dimensional: se esquiva retrocediendo al verle reaparecer" % L, str(r["hits"]))
	await _free(e)
	# Reaparece delante de ti (en tu campo de visión).
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, -4))
	e.force_attack = "dimensional"
	e.cooldown = 0.0
	var ok := await _wait_state(e, S.DIM_WIND, 240)
	var rel := e.global_position - player.global_position
	var fwd := -player.global_transform.basis.z
	check(ok and rel.dot(fwd) > 2.5 and rel.length() < 4.5, "%s · corte dimensional: reaparece a %.1f m delante de ti" % [L, rel.length()])
	await _free(e)

	# 2 Danza de las cuatro muertes
	r = await _attack("danza", 5.0)
	e = r["e"]
	var pos: Array = r["positions"]
	var sides := _sides(pos)
	check(pos.size() == 4 and sides >= 3 and _h(r, "danza") >= 2 and _h(r, "onda") == 1,
		"%s · danza: 4 cortes desde %d lados distintos y onda por el suelo al final (te alcanzan %d cortes y la onda)" % [L, sides, _h(r, "danza")], str(pos) + str(r["hits"]))
	await _free(e)
	# Si te tiene en medio, te rodea: nunca se queda pegado a ti repitiendo el mismo lado.
	var worst := 4
	var closest := 99.0
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, 7))
	e.force_attack = "ninguno"
	await get_tree().physics_frame
	for n in 12:
		var angles := []
		e.global_position = Vector3(0, 0.1, 7)
		e._danza_base = deg_to_rad(-30.0 + n * 5.0)   # el lado contrario a donde está
		for k in 4:
			e._sub = k
			e._danza_step()
			for f in 40:
				await get_tree().physics_frame
				var off := e.global_position - player.global_position
				off.y = 0.0
				closest = minf(closest, off.length())
				if e.state != S.DANZA_MOVE:
					break
			var at := e.global_position - player.global_position
			angles.append(rad_to_deg(atan2(at.x, at.z)))
		worst = mini(worst, _sides(angles))
	check(worst >= 3 and closest > 1.0, "%s · danza: te rodea sin chocar contigo (mínimo %d lados en 12 danzas, a %.1f m)" % [L, worst, closest])
	await _free(e)
	r = await _attack("danza", 5.0, "saltar", S.DANZA_SLAM)
	e = r["e"]
	# Saltar justo cuando baja la katana al suelo: la onda pasa por debajo.
	check(_h(r, "onda") == 0, "%s · danza: la onda del suelo se esquiva saltando" % L, str(r["hits"]))
	await _free(e)

	# 3 Espada ardiente
	r = await _attack("ardiente", 10.0)
	e = r["e"]
	check(r["line"] and _h(r, "ardiente") == 1 and e.fire_waves == 1, "%s · espada ardiente: franja roja de aviso y ola de fuego que te alcanza si te quedas en ella" % L, str(r["hits"]))
	await _free(e)
	r = await _attack("ardiente", 10.0, "lado", S.ARD_PLANT)
	e = r["e"]
	check(_h(r, "ardiente") == 0, "%s · espada ardiente: se esquiva apartándote de lado al verle clavar la katana" % L, str(r["hits"]))
	await _free(e)

	# 4 Persecución infernal
	r = await _attack("persecucion", 14.0)
	e = r["e"]
	var dirs: Array = r["dirs"]
	var max_turn := 0.0
	for i in range(1, dirs.size()):
		max_turn = maxf(max_turn, rad_to_deg((dirs[i - 1] as Vector3).angle_to(dirs[i])))
	check(dirs.size() == 3 and max_turn <= e.pers_turn + 1.0 and (_h(r, "persecucion") + _h(r, "embestida")) >= 1,
		"%s · persecución: %d embestidas (corrige como mucho %.0f°) y corte vertical que te alcanza quieto" % [L, dirs.size(), max_turn], str(r["hits"]))
	await _free(e)
	r = await _attack("persecucion", 14.0, "lado", S.PERS_CUT_WIND)
	e = r["e"]
	check(r["line"] and _h(r, "persecucion") == 0, "%s · persecución: el corte vertical (franja roja) se esquiva apartándote de lado" % L, str(r["hits"]))
	await _free(e)

	# 5 Mil hojas
	r = await _attack("mil_hojas", 3.0)
	e = r["e"]
	check(r["ring"] and _h(r, "mil_hojas") >= 5, "%s · mil hojas: anillo rojo y lluvia de cortes dentro (%d cortes te alcanzan quieto)" % [L, _h(r, "mil_hojas")], str(r["hits"]))
	await _free(e)
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, 9))
	e.force_attack = "mil_hojas"
	e.cooldown = 0.0
	var dodged := false
	for i in 600:
		await get_tree().physics_frame
		if e.state == S.MIL_WIND:
			player.move_input = Vector2(0, -1)
			dodged = true
		elif e.state == S.MIL_CUTS:
			player.move_input = Vector2.ZERO
		if e.state == S.RECOVER and dodged:
			break
	player.move_input = Vector2.ZERO
	check(int(e.hits_by.get("mil_hojas", 0)) == 0, "%s · mil hojas: se esquiva saliendo del anillo" % L, str(e.hits_by))
	var hp := e.health
	var res := _shoot_at(e.global_position + Vector3(0, 1.4, 0), 20.0)
	check(e.state == S.RECOVER and absf(float(res.get("dealt", 0.0)) - 20.0 * e.exposed_mult) < 0.5,
		"%s · mil hojas: al terminar se queda arrodillado y recibe más daño (%.0f de 20)" % [L, float(res.get("dealt", 0.0))], str(res) + " vida %.0f→%.0f" % [hp, e.health])
	await _free(e)

	# 6 Réplicas demoníacas
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, 2))
	e.force_attack = "replicas"
	e.cooldown = 0.0
	var ghost_ok := false
	var ghost_shot := {}
	var real_shot := {}
	var started := false
	for i in 900:
		await get_tree().physics_frame
		if e.attacks_started > 0 and not started:
			started = true
			e.force_attack = "ninguno"
		var ghosts: Array = e._attackers.filter(func(a: Dictionary) -> bool: return not a["real"] and is_instance_valid(a["node"]))
		if not ghost_ok and ghosts.size() == 3:
			ghost_ok = true
			var g: Node3D = ghosts[0]["node"]
			ghost_shot = _shoot_at(g.global_position + Vector3(0, 1.5, 0), 30.0)
			real_shot = _shoot_at(e.global_position + Vector3(0, 1.5, 0), 30.0)
		if started and e.state == S.STALK and i > 30:
			break
	check(ghost_ok and ghost_shot.is_empty() and float(real_shot.get("dealt", 0.0)) > 0.0,
		"%s · réplicas: 3 copias rojas; los disparos las atraviesan y solo el verdadero recibe daño" % L, "copia %s, verdadero %s" % [ghost_shot, real_shot])
	check(int(e.used.get("replicas", 0)) == 1 and int(e.hits_by.get("replicas", 0)) >= 2,
		"%s · réplicas: atacan desde distintos lados (%d golpes si te quedas quieto)" % [L, int(e.hits_by.get("replicas", 0))])
	var still_hits := int(e.hits_by.get("replicas", 0))
	await _free(e)
	r = await _attack("replicas", 10.0, "correr")
	e = r["e"]
	check(_h(r, "replicas") < still_hits, "%s · réplicas: moviéndote te alcanzan menos (%d de %d)" % [L, _h(r, "replicas"), still_hits])
	await _free(e)

	# 7 Contraataque perfecto
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, 0))
	e.force_attack = "guardia"
	e.cooldown = 0.0
	await _wait_state(e, S.GUARD, 240)
	e.force_attack = "ninguno"
	await _frames(20)
	var h0 := e.health
	var shot := _shoot_at(e.global_position + Vector3(0, 1.5, 0), 25.0)
	var blast := e.apply_area_damage(40.0, e.global_position + Vector3(0, 1, 1))
	check(shot.get("deflected", false) and float(blast.get("dealt", 0.0)) > 0.0 and e.deflects == 1,
		"%s · contraataque perfecto: desvía los disparos frontales pero no las explosiones" % L, "disparo %s, explosión %s" % [shot, blast])
	player.global_position = e.global_position + Vector3(0, 0, 3.0)
	await _frames(40)
	check(e.counters == 1 and int(e.hits_by.get("contraataque", 0)) == 1, "%s · contraataque perfecto: si te acercas en guardia, contraataca" % L, str(e.hits_by))
	await _free(e)
	await _place_player(Vector3(0, 0.1, 14), true)
	e = _boss(Vector3(0, 0.1, 0))
	e.force_attack = "guardia"
	e.cooldown = 0.0
	await _wait_state(e, S.GUARD, 240)
	e.force_attack = "ninguno"
	var t0 := 0
	for i in 400:
		await get_tree().physics_frame
		if e.state != S.GUARD:
			t0 = i
			break
	check(t0 > 0 and t0 / 60.0 <= e.guard_time[0] + 0.1 and e.state == S.RECOVER, "%s · contraataque perfecto: no aguanta la guardia (la baja a los %.1f s y queda vendido)" % [L, t0 / 60.0])
	await _free(e)

	# Persigue rodeando paredes sin atravesarlas y sin moverse a velocidades imposibles.
	await _test_chase("samurai", L, 7.0, Vector3(0, 0.1, -20), 6.0)
	await _test_rest("samurai", L, Vector3(0, 0.1, 4), 0.7)


# ------------------------------------------------------------------ segunda fase

func test_phase2() -> void:
	var L := "Samurái infernal"
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	e.force_attack = "ninguno"
	await _frames(10)
	var env: Environment = e._find_env()
	var dens0 := env.fog_density if env else 0.0
	e.health = e.max_health * 0.45
	var res := e.apply_area_damage(2000.0, e.global_position)
	check(e.phase == 2 and absf(e.health - e.max_health * e.phase2_at) < 0.5 and e.state == S.TRANSFORM,
		"%s: al 40 %% empieza la segunda fase (un golpe enorme no se la salta: vida %.0f)" % [L, e.health], str(res))
	var blocked: bool = (e.apply_damage(50.0, e.global_position + Vector3(0, 1.5, 0), 0) as Dictionary).get("blocked", false)
	check(blocked, "%s: no recibe daño durante la transformación" % L)
	await _sec(e.transform_time + 0.2)
	check(e.state != S.TRANSFORM and e._blade.scale.x > 1.3 and e._flames.emitting,
		"%s · Rey de las llamas: la katana crece y arde (×%.2f)" % [L, e._blade.scale.x])
	check(env != null and env.fog_density > dens0 + 0.003, "%s · Rey de las llamas: la sala cambia de luz (niebla %.3f → %.3f)" % [L, dens0, env.fog_density if env else 0.0])
	check(e._ph(e.walk_speed) > e.walk_speed[0] and e._w(1.0) < 1.0, "%s · Rey de las llamas: más rápido y con avisos más cortos" % L)
	await _free(e)
	# Combina habilidades: tras la danza encadena la espada ardiente, con tres olas de fuego.
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, 7))
	e.phase = 2
	e.force_attack = "danza"
	e.cooldown = 0.0
	var started := false
	var saw_ard := false
	var stalk_between := false
	var after_danza := false
	for i in 900:
		await get_tree().physics_frame
		if e.attacks_started > 0 and not started:
			started = true
			e.force_attack = ""
			e.cooldown = 99.0
		if int(e.used.get("danza", 0)) > 0:
			after_danza = true
		if after_danza and e.state == S.STALK and not saw_ard:
			stalk_between = true
		if e.state == S.ARD_PLANT:
			saw_ard = true
		if saw_ard and e.state == S.STALK:
			break
	check(saw_ard and not stalk_between and e.fire_waves == 3, "%s · Rey de las llamas: encadena la danza con la espada ardiente y lanza 3 olas de fuego" % L, "olas %d" % e.fire_waves)
	await _free(e)


# ------------------------------------------------------------------ muerte y recompensa

func test_death_and_reward() -> void:
	var L := "Samurái infernal"
	var M = load("res://scripts/main.gd")
	var st = get_node("/root/Settings")
	st.values["samurai_defeated"] = false
	# En una zona de pruebas no desbloquea nada.
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	e.force_attack = "ninguno"
	e.phase = 2
	await _frames(5)
	e.apply_area_damage(e.health + 10.0, e.global_position)
	check(not e.alive and not bool(st.get_value("samurai_defeated")), "%s: vencerlo en una zona de pruebas no cuenta en la campaña" % L)
	var frames := 0
	while is_instance_valid(e) and frames < 400:
		await get_tree().physics_frame
		frames += 1
	check(not is_instance_valid(e) and frames / 60.0 >= 3.0, "%s: animación de derrota (se arrodilla, clava la katana y estalla: %.1f s)" % [L, frames / 60.0])
	# En la campaña sí (se guarda).
	M.level_kind = "nivel5"
	await _place_player(Vector3(0, 0.1, 14), true)
	e = _boss(Vector3(0, 0.1, 0))
	e.force_attack = "ninguno"
	e.phase = 2
	await _frames(5)
	e.apply_area_damage(e.health + 10.0, e.global_position)
	check(bool(st.get_value("samurai_defeated")) and WeaponRegistry.locked("katana"), "%s: vencerlo en la campaña queda guardado y no da la Katana (es del Ronin)" % L)
	M.level_kind = "test"
	await _sec(4.0)
	# Sin fugas: las olas, ondas y estelas se borran solas.
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, 6))
	var base := e.get_child_count()
	for k in ["ardiente", "danza"]:
		e.force_attack = k
		e.cooldown = 0.0
		await _wait_state(e, S.RECOVER, 400)
		e.force_attack = "ninguno"
		await _sec(2.5)
	check(e.get_child_count() <= base + 1, "%s: los efectos (olas de fuego, ondas, estelas) se borran solos (%d → %d nodos)" % [L, base, e.get_child_count()])
	await _free(e)
	st.values["samurai_defeated"] = false


# ------------------------------------------------------------------ Katana bloqueada y Tajo infernal

func test_katana_lock() -> void:
	var M = load("res://scripts/main.gd")
	var st = get_node("/root/Settings")
	st.values["samurai_defeated"] = false
	st.values["equipped_weapons"] = ["matadora", "minigun", "katana", "voltaico"]
	st.values["favorite_weapons"] = []
	check(WeaponRegistry.locked("katana") and not WeaponRegistry.locked("matadora"), "Katana: bloqueada hasta vencer al Ronin (la Matadora no)")
	M.level_kind = "nivel4"
	WeaponRegistry.free_slots = false
	var ids: Array = WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id)
	check(not "katana" in ids and ids.size() == 2, "Katana: en la campaña no se puede usar todavía y se lleva otra arma en su lugar %s" % str(ids))
	WeaponRegistry.free_slots = true
	for k in ["test", "bestias", "foundry", "samurai"]:
		M.level_kind = k
		ids = WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id)
		check("katana" in ids, "Katana: se puede usar en el nivel de pruebas «%s»" % k)
	st.values["ronin_defeated"] = true
	M.level_kind = "nivel4"
	ids = WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id)
	check("katana" in ids and not WeaponRegistry.locked("katana"), "Katana: tras vencer al Ronin se usa también en la campaña")
	st.values["ronin_defeated"] = false
	M.level_kind = "test"

	# Tajo infernal con el botón especial: atraviesa enemigos y no lo desvían guardias ni katanas.
	await _place_player(Vector3(0, 0.1, 14), true)
	var ctrl: WeaponController = player.weapons
	var ki := -1
	for i in ctrl.weapons.size():
		if ctrl.weapons[i].id == "katana":
			ki = i
	if ki < 0:
		check(false, "Katana: está en el equipo de la sala de pruebas")
		return
	ctrl.select(ki)
	await _frames(30)
	var kat := ctrl.weapon() as KatanaInfernal
	check(kat.has_special and kat.special_label() == "TAJO", "Katana: tiene botón especial «TAJO»")
	var a := _spawn("condenado", Vector3(0, 0.1, 6))
	var b := _spawn("ninja", Vector3(0.5, 0.1, 0))
	(b as NinjaInfernal).deflect_chance = 1.0
	a.aware = false
	b.aware = false
	await _frames(5)
	var ha := a.health
	var hb := b.health
	ctrl.special()
	await _sec(1.2)
	var da := ha - (a.health if is_instance_valid(a) and a.alive else 0.0)
	var db := hb - (b.health if is_instance_valid(b) and b.alive else 0.0)
	check(kat.tajos == 1 and da > 0.0 and db > 0.0, "Katana · Tajo infernal: la media luna de fuego atraviesa a los dos enemigos en línea (%.0f y %.0f de daño)" % [da, db])
	check(not kat.special_ready() and kat.special_label().ends_with("s"), "Katana · Tajo infernal: después recarga (%s)" % kat.special_label())
	for x in [a, b]:
		if is_instance_valid(x):
			await _free(x)


# ------------------------------------------------------------------ zona de pruebas del jefe

func test_boss_arena() -> void:
	var M = load("res://scripts/main.gd")
	var st = get_node("/root/Settings")
	st.values["samurai_defeated"] = false
	main.queue_free()
	await _frames(5)
	M.level_kind = "samurai"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	var lv: LevelBase = main.level
	check(lv is LevelFortaleza and (lv as LevelFortaleza).arena_only, "Zona de pruebas del jefe: carga solo la sala del trono")
	# Al entrar en la sala empieza el combate (presentación incluida).
	var boss: SamuraiInfernal = null
	for i in 240:
		await get_tree().physics_frame
		if SamuraiInfernal.current:
			boss = SamuraiInfernal.current
			break
	check(boss != null and boss.state == S.INTRO, "Zona de pruebas del jefe: al entrar aparece el Samurái en su trono con su presentación")
	if boss == null:
		return
	var kat_ok := false
	for w in player.weapons.weapons:
		if w.id == "katana":
			kat_ok = true
	check(kat_ok, "Zona de pruebas del jefe: se puede usar la Katana")
	await _sec(boss.intro_time + 1.0)
	check(boss.alive and boss.state != S.INTRO and boss.global_position.y > 11.0, "Zona de pruebas del jefe: tras la entrada baja a combatir en la sala")
	boss.apply_area_damage(boss.health * 0.7, boss.global_position)
	await _sec(boss.transform_time + 0.5)
	boss.apply_area_damage(boss.health + 10.0, boss.global_position)
	await _sec(1.0)
	check(lv.gate_open and not bool(st.get_value("samurai_defeated")), "Zona de pruebas del jefe: al vencerlo se abre la puerta y no desbloquea la Katana de la campaña")
	M.level_kind = "test"
