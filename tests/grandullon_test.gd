extends "res://tests/beasts_test.gd"
## Pruebas del jefe Grandullón.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/grandullon_test.tscn
## Variable ONLY=modelo,ataques,escudo,fases,ia,muerte,arena para probar solo algunas partes.

const S := Grandullon.State
const L := "Grandullón"


func _run() -> void:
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
		await test_model()
	Grandullon.default_skip_intro = true
	if only == "" or "ataques" in only:
		await test_attacks()
	if only == "" or "escudo" in only:
		await test_shield()
	if only == "" or "fases" in only:
		await test_phases()
	if only == "" or "ia" in only:
		await test_ai()
	if only == "" or "muerte" in only:
		await test_death()
	Grandullon.default_skip_intro = false
	if only == "" or "arena" in only:
		await test_arena()
	settings.reset_all()
	print("\n==== RESULTADOS GRANDULLÓN ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _boss(pos: Vector3, attack := "ninguno") -> Grandullon:
	var e := _spawn("grandullon", pos) as Grandullon
	e.aware = true
	e.last_seen_pos = player.global_position
	e.force_attack = attack
	e.rotation.y = PI        # de cara al jugador (que está hacia +Z)
	return e


# ------------------------------------------------------------------ modelo y sujeción de las armas

func test_model() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(20)
	var parts := 0
	var tris := 0
	for n in e.visual.find_children("*", "MeshInstance3D", true, false):
		parts += 1
		tris += ((n as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	check(parts <= 45 and tris <= 14000 and e.is_on_floor(), "%s: modelo optimizado (%d mallas, %d triángulos) sobre el suelo" % [L, parts, tris])
	check(e.state == S.INTRO and e.apply_damage(50.0, e.global_position + Vector3(0, 1.5, 0), 0).get("blocked", false), "%s: presentación sin recibir daño" % L)
	check(Grandullon.current == e, "%s: aparece su barra de vida" % L)
	await _sec(e.intro_time + 0.3)
	check(e.state != S.INTRO, "%s: después empieza a combatir" % L)
	# Colocación en todas las poses: su derecha es +X.
	var m := e.model
	e.set_physics_process(false)
	var ok := true
	var held := true
	for pose: String in GrandullonModel.POSES:
		m.pose = pose
		m.update(0.0, true)
		var gun := e.to_local(m.gun.global_position)
		var rack := e.to_local(m.rack.global_position)
		var sh := e.to_local(m.hand_l.global_position)
		if gun.x < 0.8 or rack.x > -0.6 or m.rack.position.z < 0.25 or sh.x > -0.4:
			ok = false
			print("  colocación: ", pose, gun, rack, sh)
		# la muñeca llega a la mano: el arma no flota
		var wrist: Vector3 = m._fore[0].transform * Vector3(0, -GrandullonModel.FORE, 0)
		var gap := wrist.distance_to(m.hand_r.position + m.hand_r.basis.y * 0.12)
		if gap > 0.08:
			held = false
			print("  hueco en la mano: ", pose, " ", gap)
	check(ok, "%s: minigun a la derecha, lanzamisiles a la izquierda de la espalda y escudo en la izquierda en todas las poses" % L)
	check(held and m.gun.get_parent() == m.hand_r and m.shield.get_parent() == m.hand_l, "%s: la mano sujeta siempre la minigun" % L)
	check(m.missiles.size() == 5, "%s: cinco misiles" % L)
	await _free(e)
	check(Grandullon.current == null, "%s: la barra desaparece al irse" % L)


# ------------------------------------------------------------------ ataques

## Lanza un ataque. dodge: "" (quieto), "lado", "atras" o "saltar" en el estado dodge_state cuando
## le quedan menos de `at` segundos.
func _attack(kind: String, dist: float, ph := 1, dodge := "", dodge_state := -1, at := 9.0) -> Dictionary:
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, 12 - dist))
	await _frames(3)
	e.phase = ph
	e.force_attack = kind
	e.cooldown = 0.0
	player.invulnerable = false
	player.health = player.health_max
	var hp := player.health
	var info := {"wind": 0.0, "warn": false, "left": 5, "low": 9.0}
	var moved := false
	for i in 700:
		await get_tree().physics_frame
		player.health = maxf(player.health, 1.0)
		if e.attacks_started > 0:
			e.force_attack = "ninguno"
		if e.state in [S.RAF_WIND, S.BAR_WIND, S.MIS_WIND, S.PIS_WIND]:
			info["wind"] += 1.0 / 60.0
		if e._fan.visible or e._stomp_ring.visible or e._laser.visible or e.missiles_flying() > 0:
			info["warn"] = true
		if not moved and dodge != "" and e.state == dodge_state and e.timer < at:
			moved = true
			if dodge == "saltar":
				player.request_jump()
			else:
				player.move_input = Vector2(1, 0) if dodge == "lado" else Vector2(0, -1)
		if e.attacks_started > 0 and e.state == S.STALK and e.missiles_flying() == 0:
			break
	await _sec(0.4)
	player.move_input = Vector2.ZERO
	info["lost"] = hp - player.health
	player.invulnerable = true
	info["left"] = e.model.missiles_left
	info["e"] = e
	return info


func test_attacks() -> void:
	# [ataque, distancia, esquiva, estado, segundos que faltan, nombre]
	for t: Array in [
			["rafaga", 14.0, "lado", S.RAF_WIND, 0.5, "ráfaga (corriendo de lado)"],
			["barrido", 11.0, "saltar", S.BARRIDO, 0.88, "barrido (saltando)"],
			["misiles", 16.0, "lado", S.MISILES, 9.0, "misil (saliendo del círculo)"],
			["pisoton", 4.0, "saltar", S.PIS_WIND, 0.2, "pisotón (saltando)"]]:
		var r := await _attack(t[0], t[1])
		check(r["lost"] > 5.0 and r["warn"] and r["wind"] >= 0.75, "%s · %s: avisa %.2f s y te alcanza si te quedas quieto (%.0f de vida)" % [L, t[0], r["wind"], r["lost"]])
		check(r["lost"] <= 50.0, "%s · %s: no te mata de una vez" % [L, t[0]], str(r["lost"]))
		if t[0] == "misiles":
			check(r["left"] == 4, "%s · misiles: gasta uno en la fase 1 y desaparece de su hueco" % L, str(r["left"]))
		await _free(r["e"])
		r = await _attack(t[0], t[1], 1, t[2], t[3], t[4])
		check(r["lost"] <= 3.1, "%s · %s: se esquiva" % [L, t[5]], "pierde %.0f" % r["lost"])
		await _free(r["e"])
	# Los cinco misiles, uno a uno, y la recarga.
	var f := await _attack("misiles", 16.0, 3, "atras", S.MISILES)
	var e: Grandullon = f["e"]
	check(f["left"] == 0 and e.model.missiles.all(func(n: Node3D) -> bool: return not n.visible), "%s: los cinco misiles se gastan y los cinco huecos quedan vacíos" % L)
	check(f["lost"] <= 25.0, "%s · cinco misiles: se puede salir corriendo" % L, "pierde %.0f" % f["lost"])
	e.force_attack = ""
	e.cooldown = 0.0
	check(await _wait_state(e, S.RELOAD, 200) and not e.shield_up(), "%s: sin misiles se para a recargar, sin escudo" % L)
	check(e.vulnerable_multiplier() > 1.2, "%s: recargando recibe más daño" % L)
	e.force_attack = "ninguno"
	await _sec(e.reload_time + 0.2)
	check(e.model.missiles_left == 5 and e.model.missiles.all(func(n: Node3D) -> bool: return n.visible), "%s: vuelve a tener los cinco" % L)
	await _free(e)
	# Persecución rodeando una pared.
	var from := Vector3(0, 0.1, -20)
	await _place_player(Vector3(0, 0.1, 14), true)
	_wall_between(player.global_position, from)
	await _frames(2)
	e = _boss(from)
	var t := -1.0
	for i in 1500:
		await get_tree().physics_frame
		if e.distance_to_player() < 10.0:
			t = i / 60.0
			break
	_remove_wall()
	check(t > 0.0, "%s: te persigue rodeando una pared (%.1f s)" % [L, t], str(e.global_position))
	await _free(e)


# ------------------------------------------------------------------ escudo

func test_shield() -> void:
	await _place_player(Vector3(0, 0.1, 13), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(10)
	await _frames(10)
	var space := e.get_world_3d().direct_space_state
	var shot := func(from: Vector3) -> Dictionary:
		var q := PhysicsRayQueryParameters3D.create(from, e.global_position + Vector3(-0.3, 2.3, 0), WeaponController.LAYER_ENEMY)
		var h := space.intersect_ray(q)
		return {} if h.is_empty() else e.apply_damage(50.0, h["position"], h["shape"])
	var front := Vector3(0, 1.6, 13)
	check(shot.call(front).get("dealt", 0.0) > 0.0, "%s · escudo apagado: los disparos le hacen daño" % L)
	e._start_guard()
	await _frames(20)
	var hp := e.health
	check(shot.call(front).get("blocked", false) and e.apply_area_damage(80.0, e.global_position + Vector3(0, 1.8, 6)).get("blocked", false) and e.health == hp and e.shield_hp < e.shield_max[0],
		"%s · escudo encendido: bloquea disparos y explosiones de frente, y se desgasta" % L)
	check(shot.call(e.global_position + Vector3(0, 2.0, -8)).get("dealt", 0.0) > 0.0 and e.apply_area_damage(20.0, e.global_position + Vector3(0, 1, -2)).get("dealt", 0.0) > 0.0,
		"%s · escudo encendido: por la espalda recibe daño" % L)
	var b0 := e.bullets
	await _sec(e.guard_time[0] + 0.3)
	check(not e.shield_up() and e.bullets == b0 and e.shield_shape.disabled, "%s · escudo: se apaga solo y no dispara la minigun mientras está encendido" % L)
	e._start_guard()
	await _frames(20)
	e.apply_area_damage(9999.0, e.global_position + Vector3(0, 1.8, 6))
	check(e.state == S.STUNNED and not e.shield_up() and e.health < e.max_health and e.vulnerable_multiplier() > 1.0, "%s · escudo roto: aturdido y expuesto" % L)
	await _free(e)


# ------------------------------------------------------------------ fases

func test_phases() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(5)
	e.apply_area_damage(5000.0, e.global_position)
	check(e.phase == 2 and absf(e.health - e.max_health * 0.65) < 0.5 and e.state == S.PHASE, "%s: al 65 %% empieza Asedio (un golpe enorme no se la salta)" % L)
	check(e.model.cables[2].visible and not e.model.cables[0].visible, "%s · Asedio: pierde la hombrera y asoman los cables" % L)
	check((e.apply_area_damage(50.0, e.global_position) as Dictionary).is_empty(), "%s: no recibe daño en el cambio de fase" % L)
	await _sec(e.phase_time[0] + 0.2)
	e.force_attack = "ninguno"
	e._start_guard()
	var left := e.model.missiles_left
	await _sec(e.guard_time[1] - 0.5)
	check(e.shield_up() and e.model.missiles_left == left - 2, "%s · Asedio: con el escudo encendido lanza misiles por encima" % L, str(e.model.missiles_left))
	await _sec(1.0)
	e.apply_area_damage(9000.0, e.global_position)
	check(e.phase == 3 and e.alive and absf(e.health - e.max_health * 0.3) < 0.5, "%s: al 30 %% entra en Sobrecarga" % L)
	await _sec(e.phase_time[1] + 0.2)
	e.force_attack = "barrido"
	e.cooldown = 0.0
	check(await _wait_state(e, S.BARRIDO, 300), "%s · Sobrecarga: barrido" % L)
	e.force_attack = "ninguno"
	check(e.timer > e.bar_time * 1.8, "%s · Sobrecarga: el barrido va y vuelve" % L)
	check(await _wait_state(e, S.OVERHEAT, 300) and e.timer > 2.8 and e.vulnerable_multiplier() > 1.0, "%s · Sobrecarga: la minigun se recalienta y queda %.0f s expuesto" % [L, e.overheat_time])
	await _free(e)


# ------------------------------------------------------------------ IA

func test_ai() -> void:
	for ph: int in [1, 2, 3]:
		await _place_player(Vector3(0, 0.1, 12), true)
		var e := _boss(Vector3(0, 0.1, -2), "")
		e.phase = ph
		var seq: Array[String] = []
		var n := 0
		var busy := 0
		var turn := 0.0
		var yaw := e.rotation.y
		var both := false
		for i in 60 * 90:
			await get_tree().physics_frame
			player.health = 100.0
			# da vueltas alrededor, como un jugador que se mueve
			var a := i * 0.006
			if i % 300 == 0:
				player.global_position = Vector3(sin(a) * 12.0, 0.1, cos(a) * 12.0 - 1.0)
			if e.attacks_started > n:
				n = e.attacks_started
				seq.append(e.last_attack)
			busy += int(e.state not in [S.STALK, S.RECOVER, S.GUARD, S.RELOAD, S.OVERHEAT])
			both = both or e.shield_up() and e.state in [S.RAF_WIND, S.RAFAGA, S.BAR_WIND, S.BARRIDO]
			turn = maxf(turn, absf(angle_difference(yaw, e.rotation.y)) * 60.0)
			yaw = e.rotation.y
		var rep := 0
		for i in range(1, seq.size()):
			rep += int(seq[i] == seq[i - 1])
		check(seq.size() >= 12 and rep <= 2 and e.used.size() >= 3, "%s · fase %d: %d ataques en 90 s, variados (%s)" % [L, ph, seq.size(), str(e.used)], "repetidos %d" % rep)
		check(not both and turn < 3.5, "%s · fase %d: gira sin brusquedad y nunca dispara con el escudo" % [L, ph], "%.1f rad/s" % turn)
		check(busy < 60 * 90 * 0.72, "%s · fase %d: deja respirar (%d %% del tiempo atacando)" % [L, ph, busy * 100 / 5400])
		check((e.combos == 0) == (ph == 1) and (e.overheats > 0) == (ph == 3), "%s · fase %d: combinaciones %d, recalentones %d" % [L, ph, e.combos, e.overheats])
		await _free(e)


# ------------------------------------------------------------------ muerte

func test_death() -> void:
	await _place_player(Vector3(0, 0.1, 12), true)
	var st = get_node("/root/Settings")
	var e := _boss(Vector3(0, 0.1, 0))
	e.phase = 3
	await _frames(10)
	e._plan_missiles(5)
	for i in 5:
		e._launch(e._shots.pop_front())
	await _frames(5)
	e.apply_area_damage(99999.0, e.global_position)
	check(not e.alive and e.missiles_flying() == 0 and not e._fan.visible, "%s: al morir desaparecen misiles y avisos" % L)
	check(not bool(st.get_value("grandullon_defeated")), "%s: no da recompensas ni desbloqueos" % L)
	await _sec(e.death_time + 0.3)
	check(not is_instance_valid(e), "%s: la animación de muerte termina" % L)


# ------------------------------------------------------------------ combate en su zona

func test_arena() -> void:
	var M = load("res://scripts/main.gd")
	main.queue_free()
	await _frames(5)
	M.level_kind = "grandullon"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	for i in 120:
		await get_tree().physics_frame
		if Grandullon.current:
			break
	var boss := Grandullon.current
	check(boss != null and boss.state == S.INTRO, "Zona de pruebas: al entrar aparece el Grandullón con su presentación")
	if boss == null:
		return
	await _sec(boss.intro_time + 0.5)
	var pts := [Vector3(118, 0, 20), Vector3(136, 0, 34), Vector3(166, 0, 32), Vector3(168, 0, 8), Vector3(150, 0, -6), Vector3(166, 0, -30), Vector3(132, 0, -30), Vector3(116, 0, -30), Vector3(118, 0, 0)]
	var pi := 0
	var spent := 0
	var held := 0.0
	var worst := 0.0
	var worst_at := Vector3.ZERO
	var last := boss.global_position
	var out := false
	for i in 60 * 100:
		await get_tree().physics_frame
		if i == 60 * 35 or i == 60 * 65:
			while boss.invulnerable() or boss.shield_up():
				await get_tree().physics_frame
			boss.apply_area_damage(9999.0, boss.global_position)
		var to: Vector3 = pts[pi] - player.global_position
		to.y = 0.0
		spent += 1
		if to.length() < 2.0 or spent > 300:
			pi = (pi + 1) % pts.size()
			spent = 0
		if (i / 240) % 3 == 2:
			to = boss.global_position - player.global_position
		player.yaw = atan2(-to.x, -to.z)
		player.move_input = Vector2(0, 1) if to.length() > 4.0 else Vector2.ZERO
		if boss.state == S.STALK and boss._no_progress > 0.0 and boss.global_position.distance_to(last) < 0.02:
			held += 1.0 / 60.0
			if held > worst:
				worst = held
				worst_at = boss.global_position
		else:
			held = 0.0
		last = boss.global_position
		out = out or absf(last.y) > 1.6 or last.x < 109.0 or last.x > 177.0
	player.move_input = Vector2.ZERO
	check(boss.used.size() == 4 and boss.phase == 3, "Combate: usa los 4 ataques en las 3 fases (%s)" % str(boss.used), "fase %d" % boss.phase)
	check(worst < 1.5 and boss.relocations == 0, "Combate: no se queda bloqueado (máximo %.1f s)" % worst, "en %s, recolocado %d" % [worst_at, boss.relocations])
	check(not out, "Combate: no se sale de la nave ni se sube a la cuna")
	for i in 300:
		if not boss.invulnerable() and not boss.shield_up():
			break
		await get_tree().physics_frame
	boss.apply_area_damage(99999.0, boss.global_position)
	await _sec(1.0)
	check(not boss.alive and main.level.gate_open, "Zona de pruebas: al vencerlo se abre la puerta")
	M.level_kind = "test"
