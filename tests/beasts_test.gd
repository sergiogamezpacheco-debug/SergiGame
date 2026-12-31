extends "res://tests/enemies_test.gd"
## Pruebas de los tres enemigos principales: Loupoli, Depredador óseo y Juggernaut del infierno.
## Ejecutar:  godot --headless --path . res://tests/beasts_test.tscn
## Variable ONLY=loupoli,depredador,juggernaut,ninja,zona para probar solo algunos.
##
## Para cada uno: modelo, detección (no ve a través de paredes), persecución sin atascarse,
## cada ataque (golpea si no haces nada y se esquiva con movimiento), descanso entre ataques,
## daño recibido, punto débil y muerte.


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	var only := OS.get_environment("ONLY")
	if only == "" or "loupoli" in only:
		await test_loupoli()
	if (only == "" or "depredador" in only) and has_method("test_depredador"):
		await call("test_depredador")
	if (only == "" or "juggernaut" in only) and has_method("test_juggernaut"):
		await call("test_juggernaut")
	if only == "" or "ninja" in only:
		await test_ninja()
	if only == "" or "zona" in only:
		await test_zone()
	print("\n==== RESULTADOS BESTIAS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ comunes

## Modelo: aparece, tiene una silueta con pocas piezas y no demasiados triángulos.
func _test_model(kind: String, label: String, max_parts: int, max_tris: int) -> void:
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn(kind, Vector3(0, 0.1, 0))
	await _frames(40)
	var parts := 0
	var tris := 0
	for n in e.visual.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.visible:
			continue
		parts += 1
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			var n_idx: int = (idx as PackedInt32Array).size() if idx != null else 0
			tris += (n_idx if n_idx > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	var on_floor := e.is_on_floor()
	check(parts >= 10 and parts <= max_parts and tris <= max_tris and on_floor,
		"%s: el modelo aparece sobre el suelo, low-poly (%d piezas, %d triángulos)" % [label, parts, tris], "suelo=%s" % on_floor)
	await _free(e)


## Persigue rodeando una pared hasta llegar al jugador, sin quedarse atascado.
func _test_chase(kind: String, label: String, max_speed: float, from: Vector3, reach := 3.5, p_pos := Vector3(0, 0.1, 14)) -> float:
	await _place_player(p_pos, true)
	_wall_between(p_pos, from)
	await _frames(2)
	var e := _spawn(kind, from)
	e.aware = true
	e.last_seen_pos = player.global_position
	for prop in ["cooldown", "fire_cooldown", "barrage_cooldown", "charge_cooldown", "stomp_cooldown"]:
		if e.get(prop) != null:
			e.set(prop, 99.0)
	var top := 0.0
	var t := -1.0
	var stuck := 0.0
	for i in 1800:
		await get_tree().physics_frame
		top = maxf(top, Vector2(e.velocity.x, e.velocity.z).length())
		stuck = maxf(stuck, e.stuck_time)
		if e.distance_to_player() < reach:
			t = i / 60.0
			break
	_remove_wall()
	check(t > 0.0 and top <= max_speed + 0.1, "%s: persigue rodeando una pared y llega hasta ti (%.1f s, máx. %.1f m/s)" % [label, t, top], "atasco máx. %.1f s" % stuck)
	await _free(e)
	return top


## Espera hasta que el enemigo esté en el estado `st` (o se acabe el tiempo).
func _wait_state(e: Enemy, st: int, frames := 240) -> bool:
	for i in frames:
		if int(e.get("state")) == st:
			return true
		await get_tree().physics_frame
	return false


## Tiempo entre el comienzo de dos ataques seguidos con el jugador al alcance.
func _test_rest(kind: String, label: String, pos: Vector3, min_gap: float) -> void:
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn(kind, pos)
	e.aware = true
	e.set("cooldown", 0.0)
	var starts: Array[float] = []
	var last := 0
	for i in 600:
		await get_tree().physics_frame
		if e.attacks_started != last:
			last = e.attacks_started
			starts.append(i / 60.0)
		if starts.size() >= 3:
			break
	var gap := 99.0
	for i in range(1, starts.size()):
		gap = minf(gap, starts[i] - starts[i - 1])
	check(starts.size() >= 2 and gap >= min_gap, "%s: descansa entre ataques (mín. %.1f s entre uno y otro)" % [label, gap], str(starts))
	await _free(e)


# ------------------------------------------------------------------ Loupoli

## Lanza un ataque concreto del Loupoli. dodge: "" (quieto), "atras", "lado".
func _loupoli_attack(kind: String, dist: float, dodge: String, dodge_state: int) -> Array:
	await _place_player(Vector3(0, 0.1, 10))
	var e := _spawn("loupoli", Vector3(0, 0.1, 10 - dist)) as Loupoli
	e.aware = true
	e.force_attack = kind
	e.cooldown = 0.0
	var h0 := player.health
	var ring := false
	var moved := false
	for i in 300:
		await get_tree().physics_frame
		if e._ring.visible:
			ring = true
		if not moved and dodge != "" and e.state == dodge_state:
			moved = true
			player.move_input = Vector2(0, -1) if dodge == "atras" else Vector2(1, 0)
			player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
		if e.attacks_started > 0 and (e.state == Loupoli.State.CHASE or e.state == Loupoli.State.RECOVER):
			break
	player.move_input = Vector2.ZERO
	var res := [e.hits, e.misses, h0 - player.health, e.last_attack, ring, e.swipes]
	await _free(e)
	return res


func test_loupoli() -> void:
	var L := "Loupoli"
	await _test_model("loupoli", L, 45, 2500)
	await _test_detection("loupoli", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	var top := await _test_chase("loupoli", L, 9.0, Vector3(0, 0.1, -20))
	check(top < 14.0, "%s: no es absurdamente rápido (%.1f m/s; tú corres a 14-20)" % [L, top])
	var r := await _loupoli_attack("zarpazo", 2.8, "", -1)
	check(r[3] == "zarpazo" and r[0] >= 1 and r[2] > 0.0, "%s: el zarpazo triple golpea si te quedas quieto (%.0f de daño)" % [L, r[2]], str(r))
	r = await _loupoli_attack("zarpazo", 2.8, "atras", Loupoli.State.SWIPE_WINDUP)
	check(r[3] == "zarpazo" and r[0] == 0 and r[2] == 0.0, "%s: el zarpazo se esquiva retrocediendo al ver las garras encendidas" % L, str(r))
	r = await _loupoli_attack("desgarro", 1.8, "", -1)
	check(r[3] == "desgarro" and r[5] == 2 and r[0] == 2 and r[2] > 0.0, "%s: pegado a ti, desgarro de dos zarpazos (%.0f de daño)" % [L, r[2]], str(r))
	r = await _loupoli_attack("salto", 10.0, "", -1)
	check(r[3] == "salto" and r[4] and r[0] >= 1 and r[2] > 0.0, "%s: salto depredador con anillo rojo donde cae (%.0f de daño)" % [L, r[2]], str(r))
	r = await _loupoli_attack("salto", 10.0, "lado", Loupoli.State.LEAP)
	check(r[3] == "salto" and r[0] == 0 and r[1] >= 1 and r[2] == 0.0, "%s: el salto se esquiva saliendo del anillo y queda expuesto" % L, str(r))
	r = await _loupoli_attack("emboscada", 5.0, "", -1)
	check(r[3] == "emboscada" and r[0] >= 1 and r[2] > 0.0, "%s: emboscada: retrocede y se lanza (%.0f de daño)" % [L, r[2]], str(r))
	r = await _loupoli_attack("emboscada", 5.0, "lado", Loupoli.State.AMBUSH_WINDUP)
	check(r[3] == "emboscada" and r[0] == 0 and r[2] == 0.0, "%s: la emboscada se esquiva apartándose" % L, str(r))
	await _test_rest("loupoli", L, Vector3(0, 0.1, 8), 1.7)
	await _test_damage_and_death("loupoli", L, Vector3(0, 0.1, 0), Vector3(0, 0.8, -0.7), Vector3(0, 1.6, 0.15))


# ------------------------------------------------------------------ Depredador óseo

## dodge: "" (quieto), "saltar" (cuando queden `at` s de preparación), "lado".
func _dep_attack(kind: String, dist: float, dodge: String, dodge_state: int, at := 0.2) -> Array:
	await _place_player(Vector3(0, 0.1, 10))
	var e := _spawn("depredador", Vector3(0, 0.1, 10 - dist)) as DepredadorOseo
	e.aware = true
	e.force_attack = kind
	e.cooldown = 0.0
	e.dodge_cooldown = 99.0
	var h0 := player.health
	var moved := false
	var done := 0
	for i in 300:
		await get_tree().physics_frame
		if not moved and dodge != "" and e.state == dodge_state and (dodge != "saltar" or e.timer < at):
			moved = true
			if dodge == "saltar":
				player.request_jump()
			else:
				player.move_input = Vector2(1, 0)
		if e.attacks_started > 0 and (e.state == DepredadorOseo.State.STALK or e.state == DepredadorOseo.State.STUNNED):
			done += 1
			if kind != "espinas" or done > 60:   # las púas tardan en llegar
				break
	player.move_input = Vector2.ZERO
	var res := [e.hits, e.misses, h0 - player.health, e.last_attack, e.spines_fired]
	await _free(e)
	return res


func test_depredador() -> void:
	var L := "Depredador óseo"
	await _test_model("depredador", L, 60, 2500)
	await _test_detection("depredador", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	# Te busca rodeando la pared y, al verte, te rodea a unos 8 m buscando un ángulo.
	var top := await _test_chase("depredador", L, 10.5, Vector3(0, 0.1, -20), 10.5)
	check(top < 14.0 and top > Loupoli.new().run_speed, "%s: más ágil que el Loupoli pero sin velocidades imposibles (%.1f m/s)" % [L, top])
	var S := DepredadorOseo.State
	var r := await _dep_attack("latigazo", 2.6, "", -1)
	check(r[3] == "latigazo" and r[0] >= 1 and r[2] > 0.0, "%s: el latigazo de cola golpea si te quedas quieto (%.0f de daño)" % [L, r[2]], str(r))
	r = await _dep_attack("latigazo", 2.6, "saltar", S.TAIL_WINDUP, 0.2)
	check(r[3] == "latigazo" and r[0] == 0 and r[2] == 0.0, "%s: el latigazo se esquiva saltando al ver la cola levantada" % L, str(r))
	r = await _dep_attack("mordisco", 4.5, "", -1)
	check(r[3] == "mordisco" and r[0] >= 1 and r[2] > 0.0, "%s: el mordisco salvaje alcanza si no te mueves (%.0f de daño)" % [L, r[2]], str(r))
	r = await _dep_attack("mordisco", 4.5, "lado", S.BITE_WINDUP)
	check(r[3] == "mordisco" and r[0] == 0 and r[1] >= 1 and r[2] == 0.0, "%s: el mordisco se esquiva apartándose y queda aturdido" % L, str(r))
	r = await _dep_attack("embestida", 12.0, "", -1)
	check(r[3] == "embestida" and r[0] >= 1 and r[2] > 0.0, "%s: la embestida perforante golpea si te quedas quieto (%.0f de daño)" % [L, r[2]], str(r))
	r = await _dep_attack("embestida", 12.0, "lado", S.CHARGE_WINDUP)
	check(r[3] == "embestida" and r[0] == 0 and r[1] >= 1 and r[2] == 0.0, "%s: la embestida (cuerno al rojo) se esquiva apartándose" % L, str(r))
	r = await _dep_attack("espinas", 14.0, "", -1)
	check(r[3] == "espinas" and r[4] == 5 and r[2] > 0.0, "%s: lluvia de espinas: 5 púas, te alcanzan si no te mueves (%.0f de daño)" % [L, r[2]], str(r))
	r = await _dep_attack("espinas", 14.0, "lado", S.SPINE_WINDUP)
	var e_tmp := DepredadorOseo.new()
	check(r[3] == "espinas" and r[2] <= e_tmp.spine_damage + 0.1, "%s: las espinas se esquivan corriendo de lado (%.0f de daño)" % [L, r[2]], str(r))
	e_tmp.free()
	# Salto lateral al recibir disparos.
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn("depredador", Vector3(0, 0.1, 0)) as DepredadorOseo
	e.aware = true
	e.cooldown = 99.0
	await _sec(0.5)
	var p0 := e.global_position
	_shoot_at(e.global_position + Vector3(0, 0.8, 0), 5.0)
	await _sec(0.6)
	var side := absf(e.global_position.x - p0.x)
	check(e.dodges == 1 and side > 2.0, "%s: al recibir un disparo da un salto lateral (%.1f m)" % [L, side], "saltos=%d" % e.dodges)
	_shoot_at(e.global_position + Vector3(0, 0.8, 0), 5.0)
	await _sec(0.3)
	check(e.dodges == 1, "%s: el salto lateral tiene descanso (no esquiva todo)" % L, "saltos=%d" % e.dodges)
	await _free(e)
	await _test_rest("depredador", L, Vector3(0, 0.1, 7.6), 1.3)
	await _test_damage_and_death("depredador", L, Vector3(0, 0.1, 0), Vector3(0, 1.05, 0.4), Vector3(0, 0.78, -1.05))


# ------------------------------------------------------------------ Juggernaut del infierno

func _jugg(pos: Vector3, attack: String) -> Juggernaut:
	var e := _spawn("juggernaut", pos) as Juggernaut
	e.aware = true
	e.rotation.y = 0.0 if pos.z < player.global_position.z else PI
	e.rotation.y = PI if pos.z < player.global_position.z else 0.0
	for prop in ["fire_cooldown", "barrage_cooldown", "charge_cooldown", "stomp_cooldown"]:
		e.set(prop, 99.0)
	e.force_attack = attack
	return e


func test_juggernaut() -> void:
	var L := "Juggernaut"
	await _test_model("juggernaut", L, 70, 3000)
	await _test_detection("juggernaut", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	var top := await _test_chase("juggernaut", L, 2.8, Vector3(20, 0.1, 25), 12.5, Vector3(-18, 0.1, 25))
	check(top < 3.0, "%s: se mueve despacio (%.1f m/s)" % [L, top])
	# Gira despacio: tarda en encararte si te pones detrás.
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _jugg(Vector3(0, 0.1, 0), "")
	e.rotation.y = 0.0   # mirando a -z: el jugador queda a su espalda
	await _frames(2)
	var y0 := e.rotation.y
	await _sec(1.0)
	var turned := absf(angle_difference(y0, e.rotation.y))
	check(turned > 0.5 and turned < 1.15, "%s: necesita tiempo para girarse (%.0f° en 1 s)" % [L, rad_to_deg(turned)])
	await _free(e)
	# Blindaje y punto débil.
	await _place_player(Vector3(0, 0.1, 10), true)
	e = _jugg(Vector3(0, 0.1, 0), "")
	e.set_physics_process(false)
	await _frames(3)
	var body := _shoot_at(e.global_transform * Vector3(0.55, 1.0, 0), 10.0)
	var head := _shoot_at(e.global_transform * Vector3(0, 2.78, -0.08), 10.0)
	check(body.get("armored", false) and float(body.get("dealt", 0.0)) < 6.0, "%s: el blindaje reduce el daño (10 al cuerpo = %.1f)" % [L, body.get("dealt", 0.0)], str(body))
	check(head.get("crit", false) and float(head.get("dealt", 0.0)) >= 20.0, "%s: la visera del casco es su punto débil (10 = %.1f)" % [L, head.get("dealt", 0.0)], str(head))
	check(e.max_health >= 500.0, "%s: mucha resistencia (%.0f de vida; el Loupoli 180, el Depredador 75)" % [L, e.max_health])
	await _free(e)
	# Fuego devastador: quieto te alcanza; en zigzag casi no.
	var dmg := [0.0, 0.0]
	var shots := [0, 0]
	for run in 2:
		await _place_player(Vector3(0, 0.1, 12))
		e = _jugg(Vector3(0, 0.1, -2), "fuego")
		var h0 := player.health
		var spun := false
		for i in 330:
			await get_tree().physics_frame
			if e.state == Juggernaut.State.SPIN_UP:
				spun = true
			if run == 1 and e.state != Juggernaut.State.WALK:
				player.move_input = Vector2(1 if (i / 50) % 2 == 0 else -1, 0)
			if e.bullets > 0 and e.state == Juggernaut.State.WALK:
				break
		player.move_input = Vector2.ZERO
		await _sec(0.5)
		dmg[run] = h0 - player.health
		shots[run] = e.bullets
		if run == 0:
			check(spun and e.bullets >= 25 and dmg[0] > 0.0, "%s: fuego devastador tras arrancar la minigun (%d balas, %.0f de daño quieto)" % [L, e.bullets, dmg[0]])
		await _free(e)
	check(dmg[1] < dmg[0] * 0.4, "%s: el fuego devastador se esquiva moviéndose en zigzag (%.0f de daño frente a %.0f)" % [L, dmg[1], dmg[0]], str(shots))
	# Lluvia de balas sobre tu zona. Las balas caen al azar dentro del anillo: quieto, alguna
	# lluvia suelta puede no tocarte, así que se dan hasta 3 intentos.
	var tries := 0
	var rained := false
	for dodge in [false, false, false, true]:
		if not dodge:
			tries += 1
			if tries > 1 and rained:
				continue
		await _place_player(Vector3(0, 0.1, 12))
		e = _jugg(Vector3(0, 0.1, -2), "lluvia")
		var h0 := player.health
		var ring := false
		var moved := 0
		for i in 360:
			await get_tree().physics_frame
			if e._ring.visible:
				ring = true
			if dodge and e.state == Juggernaut.State.BARRAGE_WINDUP and moved < 30:
				moved += 1
				player.move_input = Vector2(1, 0)
				player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
			else:
				player.move_input = Vector2.ZERO
			if e.bullets > 0 and e.state == Juggernaut.State.WALK:
				break
		await _sec(0.6)
		var d := h0 - player.health
		if dodge:
			check(d == 0.0, "%s: la lluvia de balas se esquiva saliendo del anillo" % L, "daño=%.0f" % d)
		else:
			rained = ring and d > 0.0
			if rained or tries == 3:
				check(rained, "%s: lluvia de balas: marca tu zona con un anillo rojo y la barre (%.0f de daño)" % [L, d])
		await _free(e)
	# Embestida blindada.
	for dodge in [false, true]:
		await _place_player(Vector3(0, 0.1, 10))
		if dodge:
			_wall_between(Vector3(0, 0, 18), Vector3(0, 0, 14))
		e = _jugg(Vector3(0, 0.1, 0), "embestida")
		var h0 := player.health
		var stunned := false
		var moved := false
		for i in 300:
			await get_tree().physics_frame
			if dodge and not moved and e.state == Juggernaut.State.CHARGE:
				moved = true
				player.move_input = Vector2(1, 0)
			if moved and i % 20 == 0:
				player.move_input = Vector2.ZERO if player.global_position.x > 5.0 else Vector2(1, 0)
			if e.state == Juggernaut.State.STUNNED:
				stunned = true
			if e.charges > 0 and e.state == Juggernaut.State.WALK:
				break
		player.move_input = Vector2.ZERO
		_remove_wall()
		if dodge:
			check(e.hits == 0 and player.health == h0 and stunned, "%s: la embestida se esquiva apartándose y, si choca con una pared, queda aturdido" % L, "golpes=%d aturdido=%s" % [e.hits, stunned])
		else:
			check(e.hits == 1 and player.health < h0, "%s: embestida blindada con aviso (%.0f de daño)" % [L, h0 - player.health])
		await _free(e)
	# Pisotón infernal.
	for dodge in [false, true]:
		await _place_player(Vector3(0, 0.1, 5))
		e = _jugg(Vector3(0, 0.1, 0), "pisoton")
		var h0 := player.health
		var ring := false
		var jumped := false
		for i in 200:
			await get_tree().physics_frame
			if e._stomp_ring.visible:
				ring = true
			if dodge and not jumped and e.state == Juggernaut.State.STOMP_WINDUP and e.timer < 0.12:
				jumped = true
				player.request_jump()
			if e.stomps > 0 and e.wave_radius < 0.0:
				break
		if dodge:
			check(e.stomps == 1 and player.health == h0, "%s: el pisotón se esquiva saltando la onda" % L, "vida=%.0f" % player.health)
		else:
			check(ring and e.stomps == 1 and player.health < h0, "%s: pisotón infernal con anillo de aviso (%.0f de daño)" % [L, h0 - player.health])
		await _free(e)
	# Último asalto con poca vida.
	await _place_player(Vector3(0, 0.1, 14), true)
	e = _jugg(Vector3(0, 0.1, 0), "fuego")
	await _frames(2)
	var calm_rest: float = e._rest(e.fire_cooldown_time)
	e.health = e.max_health * 0.36
	_shoot_at(e.global_transform * Vector3(0.55, 1.0, 0), 60.0)
	await _frames(2)
	check(e.enraged and e._rest(e.fire_cooldown_time) < calm_rest, "%s: con poca vida entra en el último asalto (descansa %.1f s en vez de %.1f y dispara x%.1f)" % [L, e._rest(e.fire_cooldown_time), calm_rest, e.rage_fire], "vida=%.0f" % e.health)
	var b0 := e.bullets
	for i in 300:
		await get_tree().physics_frame
		if e.state == Juggernaut.State.FIRE and e.timer < e.fire_time - 1.0:
			break
	var b1 := e.bullets
	await _sec(1.0)
	var rate := e.bullets - b1
	check(rate >= int(e.fire_rate * e.rage_fire) - 2, "%s: en el último asalto dispara más rápido (%d balas/s, normal %d)" % [L, rate, int(e.fire_rate)], "b0=%d" % b0)
	await _free(e)
	await _test_rest("juggernaut", L, Vector3(0, 0.1, -4), 2.0)
	await _test_damage_and_death("juggernaut", L, Vector3(0, 0.1, 0), Vector3(0.55, 1.0, 0), Vector3(0, 2.78, -0.08))


# ------------------------------------------------------------------ zona de pruebas

func test_zone() -> void:
	main.queue_free()
	await _frames(3)
	load("res://scripts/main.gd").level_kind = "bestias"
	load("res://scripts/main.gd").auto_start_combat = true
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	player.invulnerable = true
	await _sec(3.5)
	var kinds: Array[String] = []
	for e in main.arena.alive_enemies:
		kinds.append(e.enemy_name)
	check(main.arena.active and main.arena.wave == 1 and kinds == ["Loupoli"], "Zona de pruebas: empieza con un Loupoli", str(kinds))
	# Última oleada: los tres juntos peleando contra el jugador.
	main.arena.start(5)
	var seen := {}
	var attacks := 0
	var fell := 0
	var phys: Array[float] = []
	for i in 900:
		await get_tree().physics_frame
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		player.global_position.x = sin(i * 0.02) * 8.0   # el jugador se mueve por la sala
		for e in main.arena.alive_enemies:
			seen[e.enemy_name] = true
			if e.global_position.y < -2.0:
				fell += 1
	for e in main.arena.alive_enemies:
		attacks += e.attacks_started
	# Godot da aquí el pico de cada segundo, no la media: un solo tirón del ordenador cuenta como un
	# segundo entero lento. Con la mediana solo falla si la lentitud se mantiene.
	phys.sort()
	var ms := phys[phys.size() / 2]
	check(seen.size() == 3 and attacks >= 4 and fell == 0, "Zona de pruebas: los tres juntos atacan sin caerse del mapa (%d ataques en 15 s)" % attacks, str(seen.keys()))
	print("[rendimiento] zona de pruebas con los tres: %.2f ms de física por fotograma (pico %.2f)" % [ms, phys[-1]])
	check(ms < 4.0, "Zona de pruebas: física e IA de los cuatro enemigos y el jugador, %.2f ms por fotograma en este ordenador" % ms)
	# Oleadas del Ninja: primero solo y luego con dos bestias.
	main.arena.start(6)
	for i in 300:
		await get_tree().physics_frame
		if not main.arena.alive_enemies.is_empty():
			break
	await _frames(30)
	var first: Array[String] = []
	for e in main.arena.alive_enemies:
		first.append(e.enemy_name)
	main.arena.start(7)
	seen = {}
	attacks = 0
	fell = 0
	for i in 600:
		await get_tree().physics_frame
		player.global_position.x = sin(i * 0.02) * 8.0
		for e in main.arena.alive_enemies:
			seen[e.enemy_name] = true
			if e.global_position.y < -2.0:
				fell += 1
	for e in main.arena.alive_enemies:
		attacks += e.attacks_started
	check(first == ["Ninja infernal"] and seen.has("Ninja infernal") and seen.size() == 3 and attacks >= 3 and fell == 0,
		"Zona de pruebas: el Ninja sale primero solo y luego con el Loupoli y el Depredador, sin caerse (%d ataques)" % attacks, "%s %s" % [first, seen.keys()])
	main.arena.stop()


# ------------------------------------------------------------------ Ninja infernal

## Lanza una habilidad concreta del Ninja. dodge: "" (quieto), "atras", "lado".
func _ninja_attack(kind: String, dist: float, dodge: String, dodge_state: int) -> Array:
	await _place_player(Vector3(0, 0.1, 10))
	var e := _spawn("ninja", Vector3(0, 0.1, 10 - dist)) as NinjaInfernal
	e.aware = true
	e.force_attack = kind
	e.cooldown = 0.0
	e.leap_cooldown = 0.0
	e.dash_chance = 0.0
	var h0 := player.health
	var ring := false
	var moved := false
	var started := false
	for i in 420:
		await get_tree().physics_frame
		if e._ring.visible:
			ring = true
		if not moved and dodge != "" and e.state == dodge_state:
			moved = true
			player.move_input = Vector2(0, -1) if dodge == "atras" else Vector2(1, 0)
			player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
		if e.attacks_started > 0 and not started:
			started = true
			e.force_attack = "ninguno"   # una sola habilidad por prueba
		if started and e.state == NinjaInfernal.State.STALK and kind != "shurikens":
			break
		if started and kind == "shurikens" and e.shurikens_thrown > 0 and i > 150:
			break
	player.move_input = Vector2.ZERO
	var res := [e.hits, e.misses, h0 - player.health, e.last_attack, ring, e.slashes, e.shurikens_thrown, e.state]
	await _free(e)
	return res


func test_ninja() -> void:
	var L := "Ninja infernal"
	var S := NinjaInfernal.State
	await _test_model("ninja", L, 60, 2500)
	await _test_detection("ninja", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	var top := await _test_chase("ninja", L, 9.5, Vector3(0, 0.1, -20), 12.5)
	check(top < 14.0, "%s: rápido pero alcanzable (%.1f m/s; tú corres a 14-20)" % [L, top])

	# Shurikens: 2-3 estrellas que alcanzan si te quedas quieto y se esquivan corriendo de lado.
	var r := await _ninja_attack("shurikens", 12.0, "", -1)
	check(r[3] == "shurikens" and r[6] >= 2 and r[6] <= 3 and r[2] > 0.0, "%s: lanza %d shurikens y te alcanzan si te quedas quieto (%.0f de daño)" % [L, r[6], r[2]], str(r))
	var dmg1 := NinjaInfernal.new().shuriken_damage
	r = await _ninja_attack("shurikens", 12.0, "lado", S.THROW_WINDUP)
	check(r[3] == "shurikens" and r[2] <= dmg1 + 0.1, "%s: los shurikens se esquivan corriendo de lado (%.0f de daño)" % [L, r[2]], str(r))
	await _test_shuriken_steer(L)

	# Corte rápido: se acerca, dos tajos seguidos; retrocediendo al ver la katana alzada se esquiva.
	r = await _ninja_attack("corte", 6.0, "", -1)
	check(r[3] == "corte" and r[5] == 2 and r[0] >= 1 and r[2] > 0.0, "%s: se acerca rápido y da dos cortes seguidos (%d golpes, %.0f de daño)" % [L, r[0], r[2]], str(r))
	r = await _ninja_attack("corte", 6.0, "atras", S.SLASH_WINDUP)
	check(r[3] == "corte" and r[0] == 0 and r[1] >= 1 and r[2] == 0.0, "%s: el corte se esquiva retrocediendo al ver la katana alzada y se queda recuperándose" % L, str(r))

	# Ataque descendente con aviso.
	r = await _ninja_attack("salto", 11.0, "", -1)
	check(r[3] == "salto" and r[4] and r[0] >= 1 and r[2] > 0.0, "%s: ataque descendente con anillo rojo donde cae y onda de choque (%.0f de daño)" % [L, r[2]], str(r))
	r = await _ninja_attack("salto", 11.0, "lado", S.LEAP)
	check(r[3] == "salto" and r[0] == 0 and r[2] == 0.0, "%s: el ataque descendente se esquiva saliendo del anillo" % L, str(r))

	await _test_ninja_deflect(L)
	await _test_ninja_dash(L)
	await _test_ninja_last(L)
	await _test_rest("ninja", L, Vector3(0, 0.1, -2), 1.2)
	await _test_ninja_damage(L)
	_test_ninja_campaign(L)


## Las estrellas corrigen un poco el rumbo (un tiro algo desviado acaba dando), pero no persiguen.
func _test_shuriken_steer(L: String) -> void:
	await _place_player(Vector3(0, 0.1, 10), false)
	var ep: EnemyProjectiles = EnemyProjectiles.instance
	var from := Vector3(0, 1.1, -2)
	var target := player.global_position + Vector3(0, 1.0, 0)
	var off := (target - from).normalized().rotated(Vector3.UP, deg_to_rad(6.0))
	var n := NinjaInfernal.new()
	var h0 := ep.hits_on_player
	ep.spawn(from, off * n.shuriken_speed, 5.0, "shuriken", n.shuriken_steer, n.shuriken_turn)
	await _sec(1.0)
	var steered := ep.hits_on_player - h0
	h0 = ep.hits_on_player
	ep.spawn(from, off * n.shuriken_speed, 5.0, "shuriken", 0.0, 0.0)
	await _sec(1.0)
	var straight := ep.hits_on_player - h0
	# Muy desviado (35°): no da la vuelta para perseguirte.
	h0 = ep.hits_on_player
	var wide := (target - from).normalized().rotated(Vector3.UP, deg_to_rad(35.0))
	ep.spawn(from, wide * n.shuriken_speed, 5.0, "shuriken", n.shuriken_steer, n.shuriken_turn)
	await _sec(1.2)
	var wide_dmg := ep.hits_on_player - h0
	check(steered > 0.0 and straight == 0.0 and wide_dmg == 0.0,
		"%s: los shurikens corrigen un poco el rumbo (6° desviado acierta) pero no persiguen (35° falla; máx. %.0f° de giro)" % [L, n.shuriken_steer * n.shuriken_turn],
		"corrigiendo=%d recto=%d abierto=%d" % [steered, straight, wide_dmg])
	n.free()


## Desvía algunos disparos frontales, nunca explosiones, golpes fuertes ni por la espalda, y su guardia se rompe.
func _test_ninja_deflect(L: String) -> void:
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn("ninja", Vector3(0, 0.1, 0)) as NinjaInfernal
	e.set_physics_process(false)
	e.rotation.y = 0.0   # mira hacia -z... y el jugador está en +z: lo giramos de cara
	var to_p := player.global_position - e.global_position
	e.rotation.y = atan2(-to_p.x, -to_p.z)
	e.deflect_chance = 1.0
	e.dash_chance = 0.0
	await _frames(3)
	var body := e.global_transform * Vector3(0, 0.9, -0.2)
	var hp := e.health
	var blocked := 0
	for i in e.guard_max:
		if _shoot_at(body, 10.0).get("deflected", false):
			blocked += 1
	var broke := e.guard_broken > 0.0
	var hp_after := e.health
	var after := _shoot_at(body, 10.0)
	check(blocked == e.guard_max and hp_after == hp, "%s: desvía con la katana disparos frontales (%d seguidos sin daño)" % [L, blocked], "vida %.0f→%.0f" % [hp, hp_after])
	check(broke and after.get("dealt", 0.0) > 0.0, "%s: tras %d desvíos se le rompe la guardia y recibe daño (%.1f)" % [L, e.guard_max, after.get("dealt", 0.0)], str(after))
	e.guard_broken = 0.0
	e.guard = e.guard_max
	var strong := e.apply_damage(60.0, body, 0)
	var area := e.apply_area_damage(10.0, body)
	check(not strong.get("blocked", false) and strong.get("dealt", 0.0) > 0.0 and area.get("dealt", 0.0) > 0.0,
		"%s: no desvía explosiones ni impactos muy fuertes (60 → %.0f, explosión 10 → %.0f)" % [L, strong.get("dealt", 0.0), area.get("dealt", 0.0)])
	e.rotation.y += PI   # de espaldas al jugador
	await _frames(2)
	var back := _shoot_at(e.global_transform * Vector3(0, 0.9, 0.2), 10.0)
	check(back.get("dealt", 0.0) > 0.0, "%s: por la espalda no puede desviar" % L, str(back))
	e.rotation.y -= PI
	e.state = NinjaInfernal.State.RECOVER
	await _frames(2)
	var open := _shoot_at(body, 10.0)
	check(open.get("dealt", 0.0) > 10.0, "%s: mientras se recupera no desvía y recibe más daño (10 → %.1f)" % [L, open.get("dealt", 0.0)], str(open))
	await _free(e)
	# En combate normal (probabilidad por defecto) desvía solo una parte de una ráfaga.
	await _place_player(Vector3(0, 0.1, 10), true)
	e = _spawn("ninja", Vector3(0, 0.1, 0)) as NinjaInfernal
	e.set_physics_process(false)
	e.rotation.y = atan2(-to_p.x, -to_p.z)
	e.dash_chance = 0.0
	e.health = 9999.0
	await _frames(3)
	var d := 0
	for i in 20:
		if _shoot_at(e.global_transform * Vector3(0, 0.9, -0.2), 5.0).get("deflected", false):
			d += 1
	check(d >= 1 and d <= e.guard_max, "%s: de una ráfaga de 20 disparos solo desvía %d" % [L, d])
	await _free(e)


## Desplazamiento sombrío al recibir un disparo, con descanso.
func _test_ninja_dash(L: String) -> void:
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn("ninja", Vector3(0, 0.1, 0)) as NinjaInfernal
	e.aware = true
	e.cooldown = 99.0
	e.dash_chance = 1.0
	e.deflect_chance = 0.0
	await _sec(0.5)
	var p0 := e.global_position
	_shoot_at(e.global_position + Vector3(0, 0.9, 0), 5.0)
	var max_speed := 0.0
	for i in 30:
		await get_tree().physics_frame
		max_speed = maxf(max_speed, Vector2(e.velocity.x, e.velocity.z).length())
	var moved := Vector2(e.global_position.x - p0.x, e.global_position.z - p0.z).length()
	check(e.dashes == 1 and moved > 2.5 and max_speed <= e.dash_speed + 0.1, "%s: al recibir un disparo se aparta de un salto (%.1f m a %.0f m/s)" % [L, moved, max_speed], "desplazamientos=%d" % e.dashes)
	_shoot_at(e.global_position + Vector3(0, 0.9, 0), 5.0)
	await _sec(0.3)
	check(e.dashes == 1, "%s: el desplazamiento tiene descanso (no se teletransporta sin parar)" % L, "desplazamientos=%d" % e.dashes)
	await _free(e)


## Último ataque: con muy poca vida se lanza y corta una vez; después muere normalmente.
func _test_ninja_last(L: String) -> void:
	await _place_player(Vector3(0, 0.1, 10), false)
	player.health = player.HEALTH_MAX
	var e := _spawn("ninja", Vector3(0, 0.1, 4)) as NinjaInfernal
	e.aware = true
	e.cooldown = 99.0
	e.deflect_chance = 0.0
	e.dash_chance = 0.0
	await _sec(0.3)
	e.health = 20.0
	var h0 := player.health
	var res := e.apply_area_damage(25.0, e.global_position + Vector3(0, 1, 0))   # golpe que lo mataría
	var survived := e.alive and e.health >= 1.0 and e.state == NinjaInfernal.State.LAST_DASH
	await _sec(1.5)
	var cut := e.last_attacks == 1 and e.slashes >= 1 and h0 - player.health > 0.0
	var max_hp_ok := e.health <= 20.0
	check(survived and cut and max_hp_ok, "%s: a punto de morir se lanza a por ti y da un último corte (%.0f de daño), sin curarse" % [L, h0 - player.health],
		"vivo=%s vida=%.1f estado=%d cortes=%d" % [e.alive, e.health, e.state, e.slashes])
	e.apply_area_damage(5.0, e.global_position + Vector3(0, 1, 0))
	await _frames(2)
	check(not e.alive and e.last_attacks == 1, "%s: después del último ataque muere con el siguiente golpe (no hay segunda fase)" % L)
	await _sec(1.2)
	# Un golpe enorme lo mata directamente, sin último ataque.
	var e2 := _spawn("ninja", Vector3(0, 0.1, 0)) as NinjaInfernal
	await _frames(3)
	e2.apply_area_damage(400.0, e2.global_position + Vector3(0, 1, 0))
	check(not e2.alive and e2.last_attacks == 0, "%s: un golpe brutal lo mata sin último ataque" % L)
	await _sec(1.2)
	if is_instance_valid(e):
		await _free(e)


## Daño, punto débil (cabeza) y muerte, con el desvío desactivado.
func _test_ninja_damage(L: String) -> void:
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn("ninja", Vector3(0, 0.1, 0)) as NinjaInfernal
	e.set_physics_process(false)
	var to_p := player.global_position - e.global_position
	e.rotation.y = atan2(-to_p.x, -to_p.z)
	e.deflect_chance = 0.0
	await _frames(3)
	var body := _shoot_at(e.global_transform * Vector3(0, 0.9, -0.2), 10.0)
	var weak := _shoot_at(e.global_transform * Vector3(0, 1.66, 0), 10.0)
	check(body.get("dealt", 0.0) > 0.0 and weak.get("crit", false) and weak.get("dealt", 0.0) > body.get("dealt", 0.0),
		"%s: recibe daño y la cabeza es su punto débil (%.1f frente a %.1f)" % [L, weak.get("dealt", 0.0), body.get("dealt", 0.0)], "%s %s" % [body, weak])
	var hp := e.max_health
	check(hp > 55.0 and hp < 300.0, "%s: más resistente que un enemigo básico, lejos de un jefe (%.0f de vida)" % [L, hp])
	e.set_physics_process(true)
	var killed := [false]
	e.killed.connect(func(_en: Enemy) -> void: killed[0] = true)
	var shots := 0
	while e.alive and shots < 60:
		_shoot_at(e.global_transform * Vector3(0, 1.66, 0), 25.0)
		shots += 1
		await get_tree().physics_frame
	await _sec(e.death_time + 0.6)
	check(killed[0] and not is_instance_valid(e), "%s: muere, hace su animación y desaparece (%d disparos)" % [L, shots])


## Solo en el nivel 3 (combate controlado, solo); nunca en los niveles 1 y 2.
func _test_ninja_campaign(L: String) -> void:
	var count := func(path: String) -> int: return FileAccess.get_file_as_string(path).count("[\"ninja\"")
	var n3: int = count.call("res://scripts/levels/level_fabrica.gd")
	var n1: int = count.call("res://scripts/levels/level_despertar.gd")
	var n2: int = count.call("res://scripts/levels/level_fundicion.gd")
	var solo := FileAccess.get_file_as_string("res://scripts/levels/level_fabrica.gd").contains("[[\"ninja\", Vector3(20, 0.1, -28)]]")
	check(n3 >= 1 and solo and n1 == 0 and n2 == 0, "%s: aparece en el nivel 3 (primero solo) y no en los niveles 1 y 2" % L, "n1=%d n2=%d n3=%d" % [n1, n2, n3])
