extends Node
## Pruebas de los cinco enemigos (Soldado, Cazador, Blindado, Francotirador y Dron), en la sala de pruebas.
## Ejecutar:  godot --headless --path . res://tests/enemies_test.tscn
##
## Cada enemigo se prueba por separado: detección (y que no ve a través de paredes),
## ataque que hace daño, ataque esquivable, daño recibido y punto débil, y muerte.

var main: Node
var player: Player
var failures := 0
var passed := 0
var results: Array[String] = []
var _wall: StaticBody3D


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		results.append("OK    " + name)
	else:
		failures += 1
		results.append("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sec(t: float) -> void:
	await _frames(int(t * 60.0))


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

	await test_condenado()
	await test_desgarrador()
	await test_calavera()
	await test_verdugo()
	await test_ejecutor()
	await test_balance()
	await test_group()
	await test_parts()

	print("\n==== RESULTADOS ENEMIGOS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ utilidades

## Jugador quieto en un punto, mirando a -z, con la vida llena y sin invulnerabilidad.
func _place_player(pos: Vector3, invulnerable := false) -> void:
	main.arena.stop()
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.respawn()
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = 0.0
	player.add_look(0, 0)
	player.invulnerable = invulnerable
	player.health = Player.HEALTH_MAX
	if EnemyProjectiles.instance:
		EnemyProjectiles.instance.clear()
	await _frames(3)
	for i in 120:
		if player.is_on_floor():
			break
		await get_tree().physics_frame


## Enemigo creado a mano (sin la arena): empieza sin haber detectado al jugador.
func _spawn(kind: String, pos: Vector3) -> Enemy:
	var e := Arena.create_enemy(kind)
	e.player = player
	main.arena.add_child(e)
	e.global_position = pos
	main.arena.alive_enemies.append(e)
	e.killed.connect(func(en: Enemy) -> void: main.arena.alive_enemies.erase(en))
	return e


func _free(e: Enemy) -> void:
	if is_instance_valid(e):
		main.arena.alive_enemies.erase(e)
		e.queue_free()
	await _frames(2)


func _wall_between(a: Vector3, b: Vector3) -> void:
	_remove_wall()
	var mid := (a + b) * 0.5
	var d := b - a
	d.y = 0
	_wall = StaticBody3D.new()
	_wall.collision_layer = WeaponController.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8, 12, 0.6)
	cs.shape = bs
	_wall.add_child(cs)
	main.add_child(_wall)
	_wall.global_position = Vector3(mid.x, 6, mid.z)
	_wall.look_at(_wall.global_position + d.normalized(), Vector3.UP)


func _remove_wall() -> void:
	if is_instance_valid(_wall):
		_wall.queue_free()
		_wall = null


## Disparo real del jugador (rayo desde la cámara) contra un punto, por la misma ruta que las armas.
func _shoot_at(point: Vector3, amount: float) -> Dictionary:
	var cam := player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(cam, cam + (point - cam).normalized() * 80.0, WeaponController.HIT_MASK)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not (hit["collider"] is Enemy):
		return {}
	var e := hit["collider"] as Enemy
	return e.apply_damage(amount, hit["position"], int(hit.get("shape", 0)))


## Comprueba detección: con una pared delante no detecta ni ataca; sin ella, sí.
func _test_detection(kind: String, label: String, e_pos: Vector3, p_pos: Vector3, wait := 3.0) -> void:
	await _place_player(p_pos, true)
	_wall_between(p_pos, e_pos)
	await _frames(2)
	var e := _spawn(kind, e_pos)
	await _sec(wait)
	var blind_ok := not e.aware and e.attacks_started == 0
	_remove_wall()
	await _frames(2)
	var t := 0
	for i in 120:
		await get_tree().physics_frame
		if e.aware:
			t = i + 1
			break
	var attacked := false
	for i in int(wait * 60.0):
		await get_tree().physics_frame
		if e.attacks_started > 0:
			attacked = true
			break
	check(blind_ok, "%s: no detecta al jugador a través de una pared (%.0f s)" % [label, wait], "aware=%s ataques=%d" % [e.aware, e.attacks_started])
	check(t > 0 and attacked, "%s: sin la pared lo detecta (%.2f s) y ataca" % [label, t / 60.0], "detecta=%d ataca=%s" % [t, attacked])
	await _free(e)


## Recibe daño, el punto débil hace más daño y muere (animación y luego desaparece).
func _test_damage_and_death(kind: String, label: String, e_pos: Vector3, body_offset: Vector3, weak_offset: Vector3) -> Enemy:
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn(kind, e_pos)
	e.set_physics_process(false)
	var to_p := player.global_position - e.global_position
	e.rotation.y = atan2(-to_p.x, -to_p.z)  # de cara al jugador
	await _frames(3)
	var body := _shoot_at(e.global_transform * body_offset, 10.0)
	var weak := _shoot_at(e.global_transform * weak_offset, 10.0)
	var body_dmg: float = body.get("dealt", 0.0)
	var weak_dmg: float = weak.get("dealt", 0.0)
	check(body_dmg > 0.0, "%s: recibe daño (10 al cuerpo = %.1f)" % [label, body_dmg], str(body))
	check(weak.get("crit", false) and weak_dmg > body_dmg, "%s: el punto débil hace más daño (%.1f frente a %.1f)" % [label, weak_dmg, body_dmg], str(weak))
	e.set_physics_process(true)
	var killed := [false]
	e.killed.connect(func(_en: Enemy) -> void: killed[0] = true)
	var shots := 0
	while e.alive and shots < 200:
		_shoot_at(e.global_transform * weak_offset, 25.0)
		shots += 1
	var no_collision := e.collision_layer == 0
	var dt := e.death_time
	await _frames(int(dt * 30.0))
	var still_there := is_instance_valid(e)
	await _sec(dt * 0.5 + 0.3)
	check(killed[0] and no_collision and still_there and not is_instance_valid(e), "%s: muere, deja de colisionar, hace su animación (%.1f s) y desaparece" % [label, dt], "killed=%s nocol=%s anim=%s" % [killed[0], no_collision, still_there])
	return null


# ------------------------------------------------------------------ Soldado humanoide

func test_condenado() -> void:
	var L := "Soldado"
	await _test_detection("condenado", L, Vector3(0, 0.1, -6), Vector3(0, 0.1, 8))
	# Ráfagas de 5, con 1,5 s entre ráfagas, disparando mientras se desplaza.
	await _place_player(Vector3(0, 0.1, 8))
	player.invulnerable = true
	var e := _spawn("condenado", Vector3(0, 0.1, -4)) as Condenado
	var hits0 := EnemyProjectiles.instance.hits_on_player
	var last_left := 0
	var shot_times: Array[float] = []
	var moving_shots := 0
	for i in 420:
		await get_tree().physics_frame
		if e.shots_left < last_left:
			shot_times.append(i / 60.0)
			if Vector2(e.velocity.x, e.velocity.z).length() > 1.0:
				moving_shots += 1
		last_left = e.shots_left
	var pause := 0.0
	if shot_times.size() > 5:
		pause = shot_times[5] - shot_times[4]
	var hits := EnemyProjectiles.instance.hits_on_player - hits0
	check(shot_times.size() >= 10 and shot_times[4] - shot_times[0] < 0.6 and absf(pause - 1.5) < 0.1, "%s: ráfagas de 5 con %.2f s de pausa" % [L, pause], str(shot_times))
	check(moving_shots >= shot_times.size() * 0.6, "%s: dispara mientras se desplaza (%d de %d)" % [L, moving_shots, shot_times.size()])
	check(hits >= 4, "%s: acierta a un jugador quieto (%d impactos)" % [L, hits])
	var d := e.global_position.distance_to(player.global_position)
	check(d > 6.0 and d < 16.0, "%s: se coloca a media distancia (%.1f m)" % [L, d])
	await _free(e)
	# Esquivable: corriendo de lado no le alcanza la ráfaga.
	await _place_player(Vector3(-25, 0.1, 10))
	e = _spawn("condenado", Vector3(-25, 0.1, -3)) as Condenado
	e.cooldown = 0.0
	player.move_input = Vector2(1, 0)
	hits0 = EnemyProjectiles.instance.hits_on_player
	await _frames(150)
	player.move_input = Vector2.ZERO
	hits = EnemyProjectiles.instance.hits_on_player - hits0
	check(e.attacks_started >= 1 and hits <= 1, "%s: corriendo de lado se esquiva la ráfaga (%d impactos)" % [L, hits])
	await _free(e)
	await _test_damage_and_death("condenado", L, Vector3(0, 0.1, 0), Vector3(0, 1.0, 0), Vector3(0, 1.72, 0))


# ------------------------------------------------------------------ Cazador infernal

## Un salto contra el jugador. dodge: "" quieto, "correr" siempre igual, "girar" cambia al saltar, "deslizar".
func _hunter_leap(dodge: String) -> Dictionary:
	await _place_player(Vector3(0, 0.1, 10))
	var e := _spawn("desgarrador", Vector3(0, 0.1, 1)) as Desgarrador
	e.cooldown = 0.0
	var h0 := player.health
	var windup := 0
	var leapt := false
	var dir := Vector3.ZERO
	var straight := true
	var stun := 0
	if dodge == "correr" or dodge == "girar":
		player.move_input = Vector2(0.5, 0)
	for i in 300:
		await get_tree().physics_frame
		if e.state == Desgarrador.State.POUNCE_WINDUP:
			windup += 1
		elif e.state == Desgarrador.State.POUNCE:
			if not leapt:
				leapt = true
				dir = e.attack_dir
				if dodge == "girar":
					player.move_input = Vector2(-1, 0)
				elif dodge == "deslizar":
					player.move_input = Vector2(0, 1)
					await _frames(1)
					player.start_slide()
			straight = straight and e.attack_dir.is_equal_approx(dir)
		elif e.state == Desgarrador.State.STUNNED:
			stun += 1
		elif leapt:
			break
	player.move_input = Vector2.ZERO
	player.stop_slide()
	var res := {"hits": e.hits, "misses": e.misses, "dmg": h0 - player.health, "windup": windup / 60.0, "stun": stun / 60.0, "straight": straight}
	await _free(e)
	return res


func test_desgarrador() -> void:
	var L := "Cazador"
	await _test_detection("desgarrador", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	# Persecución desde lejos.
	await _place_player(Vector3(-20, 0.1, 25), true)
	var e := _spawn("desgarrador", Vector3(20, 0.1, -25)) as Desgarrador
	e.aware = true
	e.last_seen_pos = player.global_position
	var t_reach := -1.0
	for i in 900:
		await get_tree().physics_frame
		if e.distance_to_player() < 3.0:
			t_reach = i / 60.0
			break
	check(t_reach > 0.0, "%s: persigue y alcanza al jugador desde 64 m (%.1f s)" % [L, t_reach])
	await _free(e)
	var r := await _hunter_leap("")
	check(r["hits"] == 1 and is_equal_approx(r["dmg"], 20.0) and absf(r["windup"] - 0.7) < 0.05, "%s: se agacha %.2f s y el salto quita %.0f" % [L, r["windup"], r["dmg"]], str(r))
	# Varias veces: el salto sale a distancias distintas y a la máxima se quedaba corto.
	var caught := 0
	for i in 12:
		r = await _hunter_leap("correr")
		caught += 1 if r["hits"] == 1 and r["straight"] else 0
	check(caught == 12, "%s: salta a la posición prevista: alcanza a quien sigue recto (%d de 12)" % [L, caught], str(r))
	r = await _hunter_leap("girar")
	check(r["hits"] == 0 and r["straight"] and absf(r["stun"] - 1.2) < 0.05, "%s: cambiando de dirección falla y queda vulnerable %.2f s" % [L, r["stun"]], str(r))
	r = await _hunter_leap("deslizar")
	check(r["hits"] == 0 and r["dmg"] == 0.0, "%s: el salto se esquiva deslizándose por debajo" % L, str(r))
	await _test_damage_and_death("desgarrador", L, Vector3(0, 0.1, 0), Vector3(0, 0.6, -0.4), Vector3(0, 1.15, 0.15))


# ------------------------------------------------------------------ Dron de apoyo

func test_calavera() -> void:
	var L := "Dron"
	await _test_detection("calavera", L, Vector3(0, 4, -8), Vector3(0, 0.1, 8))
	# Vuelo: flota, mantiene la distancia y no pasa de 4 m/s.
	await _place_player(Vector3(0, 0.1, 5), true)
	var e := _spawn("calavera", Vector3(0, 5, -8)) as Calavera
	e.cooldown = 99.0
	e.aware = true
	var y_min := 99.0
	var d_min := 99.0
	var d_max := 0.0
	var v_max := 0.0
	for i in 600:
		await get_tree().physics_frame
		var rel := e.global_position - player.global_position
		y_min = minf(y_min, rel.y)
		d_min = minf(d_min, Vector2(rel.x, rel.z).length())
		d_max = maxf(d_max, Vector2(rel.x, rel.z).length())
		v_max = maxf(v_max, e.velocity.length())
	check(y_min > 1.5 and d_min > 7.0 and d_max < 18.0 and v_max < 4.2, "%s: flota a distancia (%.1f a %.1f m, máx. %.1f m/s)" % [L, d_min, d_max, v_max], "y=%.1f" % y_min)
	await _free(e)
	# Ráfaga de 3 proyectiles de 5.
	await _place_player(Vector3(0, 0.1, 5))
	e = _spawn("calavera", Vector3(0, 4, -7)) as Calavera
	e.cooldown = 0.3
	var h0 := player.health
	for i in 240:
		await get_tree().physics_frame
		if e.shots == 3:
			break
	await _sec(0.8)
	var dmg := h0 - player.health
	check(e.shots == 3 and dmg >= 5.0 and dmg <= 15.0, "%s: ráfaga de 3 proyectiles (%.0f de daño)" % [L, dmg], "disparos=%d" % e.shots)
	await _free(e)
	# Apoyo: uno solo, el más importante, +20 %, y se corta al morir el Dron.
	await _place_player(Vector3(0, 0.1, 14), true)
	var s := _spawn("condenado", Vector3(-3, 0.1, -4))
	var v := _spawn("verdugo", Vector3(3, 0.1, -4))
	var far := _spawn("ejecutor", Vector3(30, 0.1, -30))
	e = _spawn("calavera", Vector3(0, 4, -5)) as Calavera
	var e2 := _spawn("calavera", Vector3(2, 4, -7)) as Calavera
	await _sec(1.0)
	check(e.ally != null and e2.ally != null and e.ally != e2.ally and is_equal_approx(v.boost, 1.2) and is_equal_approx(s.boost, 1.2) and far.boost == 1.0,
		"%s: cada uno potencia a un solo aliado a menos de 12 m (+20 %%), sin repetir" % L, "%s %s %.1f" % [e.ally, e2.ally, far.boost])
	check(e._beam.visible and e._ring.visible, "%s: el enlace se ve (rayo y anillo)" % L)
	e2.die()
	e.die()
	await _frames(2)
	check(v.boost == 1.0 and s.boost == 1.0, "%s: al destruirlo, el aliado pierde la mejora" % L)
	for x in [s, v, far]:
		await _free(x)
	await _test_damage_and_death("calavera", L, Vector3(0, 1.4, 0), Vector3(0, 0.35, 0), Vector3(0, -0.22, -0.38))


# ------------------------------------------------------------------ Blindado pesado

func test_verdugo() -> void:
	var L := "Blindado"
	await _test_detection("verdugo", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	# Blindaje: el cuerpo recibe menos daño; el núcleo del pecho, mucho más.
	await _place_player(Vector3(0, 0.1, 10), true)
	var e := _spawn("verdugo", Vector3(0, 0.1, 0)) as Verdugo
	e.set_physics_process(false)
	e.rotation.y = PI
	await _frames(3)
	var body := _shoot_at(e.global_transform * Vector3(0.55, 0.9, 0), 10.0)
	var core := _shoot_at(e.global_transform * Vector3(0, 1.85, -0.55), 10.0)
	check(body.get("armored", false) and absf(float(body.get("dealt", 0.0)) - 3.5) < 0.01, "%s: el blindaje reduce el daño (10 al cuerpo = %.1f)" % [L, body.get("dealt", 0.0)], str(body))
	check(core.get("crit", false) and float(core.get("dealt", 0.0)) >= 25.0, "%s: el núcleo del pecho es su punto débil (10 = %.1f)" % [L, core.get("dealt", 0.0)], str(core))
	await _free(e)
	# Avanza despacio.
	await _place_player(Vector3(0, 0.1, 25), true)
	e = _spawn("verdugo", Vector3(0, 0.1, -14)) as Verdugo
	e.cooldown = 99.0
	e.aware = true
	e.last_seen_pos = player.global_position
	var p0 := e.global_position
	await _sec(2.0)
	var v := e.global_position.distance_to(p0) / 2.0
	check(v > 1.5 and v < 2.2, "%s: avanza despacio (%.1f m/s)" % [L, v])
	await _free(e)
	# Minigun: preparación, 3 s a 8 disparos por segundo casi sin moverse y 2 s de recuperación.
	await _place_player(Vector3(0, 0.1, 10), true)
	e = _spawn("verdugo", Vector3(0, 0.1, -6)) as Verdugo
	e.cooldown = 0.2
	var hits0 := EnemyProjectiles.instance.hits_on_player
	var t := {Verdugo.State.WINDUP: 0, Verdugo.State.BURST: 0, Verdugo.State.RECOVER: 0}
	var vmax := 0.0
	for i in 600:
		await get_tree().physics_frame
		if t.has(e.state):
			t[e.state] += 1
		if e.state == Verdugo.State.BURST and t[Verdugo.State.BURST] > 20:
			vmax = maxf(vmax, Vector2(e.velocity.x, e.velocity.z).length())
		if t[Verdugo.State.RECOVER] > 0 and e.state != Verdugo.State.RECOVER:
			break
	var hits := EnemyProjectiles.instance.hits_on_player - hits0
	check(absf(e.bullets - 24) <= 1 and absf(t[Verdugo.State.BURST] / 60.0 - 3.0) < 0.1 and absf(t[Verdugo.State.RECOVER] / 60.0 - 2.0) < 0.1 and vmax < 0.6,
		"%s: minigun de %d balas en %.1f s y %.1f s de recuperación" % [L, e.bullets, t[Verdugo.State.BURST] / 60.0, t[Verdugo.State.RECOVER] / 60.0], "v=%.2f" % vmax)
	check(t[Verdugo.State.WINDUP] >= 50 and hits >= 10, "%s: avisa antes y acierta a un jugador quieto (%d impactos)" % [L, hits])
	await _free(e)
	# De cerca tiene que inclinar el arma: apunta a donde van las balas y luego la endereza.
	await _place_player(Vector3(0, 0.1, 0), true)
	e = _spawn("verdugo", Vector3(0, 0.1, -5)) as Verdugo
	e.cooldown = 0.2
	var gun: Node3D = e.parts["weapon"]
	var tilt := 0.0
	var tilt_err := 0.0
	var burst_frames := 0
	for i in 600:
		await get_tree().physics_frame
		if e.state == Verdugo.State.BURST:
			burst_frames += 1
			tilt = minf(tilt, gun.rotation.x)
			var to := e.aim_point - gun.global_position
			tilt_err = maxf(tilt_err, absf(gun.rotation.x - atan2(to.y, Vector2(to.x, to.z).length())))
		elif burst_frames > 0 and e.timer < 0.5:
			break
	check(burst_frames > 100 and tilt < -0.08 and tilt_err < 0.05 and absf(gun.rotation.x) < 0.02,
		"%s: inclina el arma hacia donde dispara y la endereza al enfriarse" % L, "giro=%.2f error=%.3f final=%.3f" % [tilt, tilt_err, gun.rotation.x])
	await _free(e)
	await _place_player(Vector3(-36, 0.1, 20))
	e = _spawn("verdugo", Vector3(-4, 0.1, 4)) as Verdugo
	e.cooldown = 0.2
	var h0 := player.health
	var moving := false
	for i in 300:
		await get_tree().physics_frame
		if not moving and e.state == Verdugo.State.WINDUP:
			moving = true
			player.move_input = Vector2(1, 0)
		if e.state == Verdugo.State.RECOVER:
			break
	player.move_input = Vector2.ZERO
	check(e.bullets >= 20 and h0 - player.health <= 20.0, "%s: corriendo de lado se esquiva (%.0f de daño de %d balas)" % [L, h0 - player.health, e.bullets])
	await _free(e)
	await _test_damage_and_death("verdugo", L, Vector3(0, 0.1, 0), Vector3(0.55, 0.9, 0), Vector3(0, 1.85, -0.55))


# ------------------------------------------------------------------ Francotirador infernal

func test_ejecutor() -> void:
	var L := "Francotirador"
	await _test_detection("ejecutor", L, Vector3(0, 0.1, -10), Vector3(0, 0.1, 8), 4.0)
	# Línea roja 1,2 s, disparo de 35 y 2,5 s de recarga.
	await _place_player(Vector3(0, 0.1, 15))
	var e := _spawn("ejecutor", Vector3(0, 0.1, -17)) as Ejecutor
	var h0 := player.health
	var h_min := h0
	var laser := 0
	var lock_seen := false
	var reload := 0
	var vmax := 0.0
	for i in 600:
		await get_tree().physics_frame
		vmax = maxf(vmax, Vector2(e.velocity.x, e.velocity.z).length())
		h_min = minf(h_min, player.health)
		if e.shots == 0 and e.state != Ejecutor.State.MOVE:
			laser += 1
		lock_seen = lock_seen or e.state == Ejecutor.State.LOCK
		if e.shots == 1:
			# Al cambiar de sitio puede pasar tras una diana o un pilar y, ya recargado, esperar a
			# verte: se mide la recarga (y que no apunte antes), no esa espera.
			if e.state != Ejecutor.State.MOVE or e.reload <= 0.0:
				break
			reload += 1
	check(lock_seen and absf(laser / 60.0 - 1.2) < 0.06 and absf(reload / 60.0 - 2.5) < 0.06, "%s: línea roja %.2f s y recarga de %.2f s" % [L, laser / 60.0, reload / 60.0])
	check(e.shots == 1 and is_equal_approx(h0 - h_min, 35.0), "%s: el disparo quita %.0f a 32 m" % [L, h0 - h_min])
	check(vmax > 1.0 and vmax < 1.6, "%s: cambia de sitio despacio (%.1f m/s)" % [L, vmax])
	await _free(e)
	# Si te acercas, retrocede.
	await _place_player(Vector3(0, 0.1, 10), true)
	e = _spawn("ejecutor", Vector3(0, 0.1, 3)) as Ejecutor
	e.reload = 99.0
	var d0 := e.distance_to_player()
	await _sec(2.0)
	check(e.distance_to_player() > d0 + 2.0, "%s: retrocede si te acercas (de %.1f a %.1f m)" % [L, d0, e.distance_to_player()])
	await _free(e)
	# Esquivable corriendo.
	await _place_player(Vector3(-32, 0.1, 32))
	e = _spawn("ejecutor", Vector3(-8, 0.1, 14)) as Ejecutor
	e.aware = true
	h0 = player.health
	for i in 400:
		await get_tree().physics_frame
		if e.state == Ejecutor.State.AIM:
			player.move_input = Vector2(1, 0)
		if e.shots > 0:
			break
	await _sec(0.3)
	player.move_input = Vector2.ZERO
	check(e.shots == 1 and player.health == h0, "%s: corriendo, el láser se queda atrás y el disparo falla" % L, "disparos=%d vida=%.0f" % [e.shots, player.health])
	await _free(e)
	await _test_damage_and_death("ejecutor", L, Vector3(0, 0.1, 0), Vector3(0, 1.2, 0), Vector3(0, 1.95, 0))


# ------------------------------------------------------------------ combate en grupo

## Los tres modelos por piezas: partes completas, cerradas y orientadas hacia fuera, y dentro de su tamaño.
func test_parts() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	for k: String in ["condenado", "verdugo", "ejecutor"]:
		var e := _spawn(k, Vector3(0, 0.1, -8))
		e.set_physics_process(false)
		var missing: Array[String] = []
		for p in ["torso", "head", "arm_l", "arm_r", "forearm_l", "forearm_r", "leg_l", "leg_r", "shin_l", "shin_r", "weapon"]:
			if not e.parts.has(p) or (e.parts[p] as Node3D).find_children("*", "MeshInstance3D", true, false).is_empty():
				missing.append(p)
		check(missing.is_empty(), "Piezas: %s tiene todas las partes separables" % e.enemy_name, str(missing))
		var inside_out := 0
		var meshes := 0
		for mi: MeshInstance3D in e.visual.find_children("*", "MeshInstance3D", true, false):
			meshes += 1
			# Volumen con signo: negativo en Godot (caras en sentido horario) si miran hacia fuera.
			var f := mi.mesh.get_faces()
			var vol := 0.0
			for i in range(0, f.size(), 3):
				vol += f[i].dot(f[i + 1].cross(f[i + 2]))
			if vol >= 0.0:
				inside_out += 1
		check(inside_out == 0 and meshes <= 45, "Piezas: %s se dibuja con %d mallas, ninguna del revés" % [e.enemy_name, meshes], str(inside_out))
		await _free(e)


func test_group() -> void:
	# Estadísticas pedidas por Sergio.
	var want := {"condenado": [100.0, 4.0], "desgarrador": [40.0, 8.0], "verdugo": [500.0, 2.0], "ejecutor": [100.0, 1.5], "calavera": [40.0, 4.0]}
	await _place_player(Vector3(0, 0.1, 14), true)
	var group: Array[Enemy] = []
	var bad: Array[String] = []
	var i := 0
	for k: String in ["condenado", "condenado", "desgarrador", "desgarrador", "verdugo", "ejecutor", "calavera"]:
		# Salen todos casi del mismo punto: tienen que separarse solos.
		var e := _spawn(k, Vector3(-0.3 + 0.1 * i, 0.1 if k != "calavera" else 4.0, -12))
		if not is_equal_approx(e.health, want[k][0]) or not is_equal_approx(e.get_script().get_script_constant_map()["SPEED"], want[k][1]):
			bad.append(k)
		group.append(e)
		i += 1
	check(bad.is_empty(), "Grupo: vida y velocidad de los cinco como se pidió", str(bad))
	var boosted := 0
	var too_many := 0
	var together := {}   # fotogramas que cada pareja pasa pegada en los dos últimos segundos
	for t in 60 * 12:
		await get_tree().physics_frame
		if t >= 60 * 10:
			for a in group.size():
				for b in range(a + 1, group.size()):
					if group[a].global_position.distance_to(group[b].global_position) < 0.6:
						together[[a, b]] = together.get([a, b], 0) + 1
		var n := 0
		for e in group:
			if e.boost > 1.0:
				n += 1
		boosted = maxi(boosted, n)
		too_many += 1 if n > 1 else 0
	# Cruzarse un momento es normal; amontonarse es seguir pegados más de medio segundo.
	var overlaps: int = together.values().filter(func(frames: int) -> bool: return frames > 30).size()
	var idle: Array[String] = []
	for a in group.size():
		if group[a].attacks_started == 0:
			idle.append(group[a].enemy_name)
	check(idle.is_empty(), "Grupo: los siete atacan durante el combate", str(idle))
	check(overlaps == 0, "Grupo: no se amontonan en el mismo sitio", str(together))
	check(boosted == 1 and too_many == 0, "Grupo: el Dron potencia a uno solo a la vez")
	for e in group:
		await _free(e)


# ------------------------------------------------------------------ equilibrio (velocidad y movimiento)

var _free_prev := false


func test_balance() -> void:
	# 1) Ninguno atraviesa al jugador: un Desgarrador persiguiendo se queda pegado, no pasa a través.
	await _place_player(Vector3(0, 0.1, 0))
	var d := _spawn("desgarrador", Vector3(0, 0.1, -6))
	d.aware = true
	d.last_seen_pos = player.global_position
	d.cooldown = 99.0  # solo persigue
	var min_d := 99.0
	var passed_through := false
	for i in 120:
		await get_tree().physics_frame
		var rel := d.global_position - player.global_position
		min_d = minf(min_d, Vector2(rel.x, rel.z).length())
		if rel.z > 0.5:
			passed_through = true
	check(not passed_through and min_d > 0.5, "Equilibrio: los enemigos no atraviesan al jugador (mín. %.2f m)" % min_d)
	await _free(d)
	# 2) Cambios de dirección fluidos: la velocidad no salta de golpe entre fotogramas.
	for kind in ["condenado", "desgarrador", "calavera", "verdugo", "ejecutor"]:
		await _place_player(Vector3(0, 0.1, 6))
		var e := _spawn(kind, Vector3(6, 0.1 if kind != "calavera" else 4.0, -8))
		e.aware = true
		e.last_seen_pos = player.global_position
		var max_jump := 0.0
		var prev := Vector2.ZERO
		var top := 0.0
		for i in 240:
			await get_tree().physics_frame
			# El jugador se mueve de lado a lado para forzar cambios de dirección.
			player.global_position.x = sin(i * 0.05) * 6.0
			var v := Vector2(e.velocity.x, e.velocity.z)
			var attacking: bool = e.burst_last or (e is Desgarrador and (e as Desgarrador).state in [Desgarrador.State.POUNCE, Desgarrador.State.STUNNED])
			# Solo cuenta lo que decide el enemigo (no los choques, que paran en seco).
			# (Rodeando una pared giran más rápido a propósito, para no atascarse.)
			var free_move := (e.get_slide_collision_count() == 0 or (e.get_slide_collision_count() == 1 and e.is_on_floor() and not e.is_on_wall())) \
				and e._detour_time <= 0.0 and e.stuck_time <= 0.3
			if i > 0 and not attacking and not e.is_staggered() and free_move and _free_prev:
				max_jump = maxf(max_jump, (v - prev).length())
			_free_prev = free_move
			prev = v
			if not attacking:
				top = maxf(top, v.length())
		check(max_jump <= e.accel / 60.0 + 0.05, "Equilibrio: %s cambia de dirección sin quiebros en campo abierto (máx. %.2f m/s por fotograma)" % [kind, max_jump])
		print("[equilibrio] ", kind, ": velocidad máx. ", snappedf(top, 0.1), " m/s, aceleración ", e.accel, " m/s²")
		await _free(e)
	# 3) El jugador corriendo (más rápido que todos ellos) puede dejarlos atrás.
	var run := player.move_speed()
	check(Desgarrador.SPEED < run and Condenado.SPEED < run and Ejecutor.SPEED < run and Calavera.SPEED < run,
		"Equilibrio: correr (15 m/s) es más rápido que cualquier enemigo persiguiendo")
