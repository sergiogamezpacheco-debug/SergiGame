extends Node
## Pruebas de los cinco enemigos del infierno tecnológico (Prompt 8), en la sala de pruebas.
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


# ------------------------------------------------------------------ Condenado mecánico

func test_condenado() -> void:
	var L := "Condenado"
	await _test_detection("condenado", L, Vector3(0, 0.1, -6), Vector3(0, 0.1, 8))
	# Ataca y hace daño a un jugador quieto.
	await _place_player(Vector3(0, 0.1, 8))
	var e := _spawn("condenado", Vector3(0, 0.1, -4)) as Condenado
	var h0 := player.health
	var hits0 := EnemyProjectiles.instance.hits_on_player
	await _sec(3.0)
	var bursts := e.attacks_started
	var hits := EnemyProjectiles.instance.hits_on_player - hits0
	check(player.health < h0 and hits >= 2, "%s: dispara ráfagas que hacen daño (%d impactos, vida %.0f)" % [L, hits, player.health], "ráfagas=%d" % bursts)
	# Distancia: se queda entre 8 y 16 m.
	var d := e.global_position.distance_to(player.global_position)
	check(d > 7.0 and d < 17.0, "%s: se coloca a media distancia (%.1f m)" % [L, d])
	await _free(e)
	# Esquivable: corriendo de lado no le alcanza la ráfaga.
	await _place_player(Vector3(-25, 0.1, 10))
	e = _spawn("condenado", Vector3(-25, 0.1, -3)) as Condenado
	e.cooldown = 0.0
	player.move_input = Vector2(1, 0)
	hits0 = EnemyProjectiles.instance.hits_on_player
	var started := 0
	for i in 150:
		await get_tree().physics_frame
		started = e.attacks_started
	player.move_input = Vector2.ZERO
	hits = EnemyProjectiles.instance.hits_on_player - hits0
	check(started >= 1 and hits <= 1, "%s: corriendo de lado se esquiva la ráfaga (%d impactos de %d disparos)" % [L, hits, started * Condenado.SHOTS])
	await _free(e)
	await _test_damage_and_death("condenado", L, Vector3(0, 0.1, 0), Vector3(0, 1.0, 0), Vector3(0, 1.72, 0))


# ------------------------------------------------------------------ Desgarrador

func _desg_attack(kind: String, dodge: String) -> Array:
	await _place_player(Vector3(0, 0.1, 10))
	var e := _spawn("desgarrador", Vector3(0, 0.1, 1)) as Desgarrador
	e.force_attack = kind
	e.cooldown = 0.0
	var h0 := player.health
	var dodged := false
	var attack_state := Desgarrador.State.CHARGE if kind == "embestida" else Desgarrador.State.POUNCE
	for i in 150:
		await get_tree().physics_frame
		if not dodged and e.state == attack_state:
			dodged = true
			if dodge == "saltar":
				player.request_jump()
			elif dodge == "deslizar":
				player.move_input = Vector2(0, 1)
				await _frames(1)
				player.start_slide()
		if e.misses + e.hits > 0 and e.state != attack_state:
			break
	player.move_input = Vector2.ZERO
	player.stop_slide()
	var res := [e.hits, e.misses, h0 - player.health, e.last_attack]
	await _free(e)
	return res


func test_desgarrador() -> void:
	var L := "Desgarrador"
	await _test_detection("desgarrador", L, Vector3(0, 0.1, -8), Vector3(0, 0.1, 8))
	# Persecución: alcanza a un jugador lejano y lo sigue aunque se mueva.
	await _place_player(Vector3(-20, 0.1, 25), true)
	var e := _spawn("desgarrador", Vector3(20, 0.1, -25)) as Desgarrador
	e.aware = true
	e.last_seen_pos = player.global_position
	var t_reach := -1.0
	for i in 600:
		await get_tree().physics_frame
		if i == 120:
			player.move_input = Vector2(0.45, 0)  # andando de lado (~7 m/s)
		if e.distance_to_player() < 3.0:
			t_reach = i / 60.0
			break
	player.move_input = Vector2.ZERO
	var spd := Desgarrador.SPEED
	check(t_reach > 0.0, "%s: persigue y alcanza al jugador desde 64 m (%.1f s, corre a %.0f m/s; tú a 20)" % [L, t_reach, spd])
	await _free(e)
	# Ataques: alcanzan si te quedas quieto; se esquivan con salto o deslizamiento.
	var r := await _desg_attack("embestida", "")
	check(r[0] >= 1 and r[2] > 0.0, "%s: la embestida golpea si te quedas quieto (%.0f de daño)" % [L, r[2]], str(r))
	r = await _desg_attack("embestida", "saltar")
	check(r[0] == 0 and r[1] >= 1 and r[2] == 0.0, "%s: la embestida se esquiva saltando y él queda aturdido" % L, str(r))
	r = await _desg_attack("salto", "")
	check(r[0] >= 1 and r[2] > 0.0, "%s: el salto golpea si te quedas de pie (%.0f de daño)" % [L, r[2]], str(r))
	r = await _desg_attack("salto", "deslizar")
	check(r[0] == 0 and r[1] >= 1 and r[2] == 0.0, "%s: el salto se esquiva deslizándose por debajo" % L, str(r))
	# Zarpazo cuerpo a cuerpo.
	await _place_player(Vector3(0, 0.1, 10))
	e = _spawn("desgarrador", Vector3(0, 0.1, 8.5)) as Desgarrador
	e.cooldown = 0.0
	var h0 := player.health
	await _sec(1.0)
	check(e.last_attack == "zarpazo" and player.health < h0, "%s: pegado a ti da zarpazos (%.0f de daño)" % [L, h0 - player.health], e.last_attack)
	await _free(e)
	await _test_damage_and_death("desgarrador", L, Vector3(0, 0.1, 0), Vector3(0, 0.6, -0.4), Vector3(0, 1.15, 0.15))


# ------------------------------------------------------------------ Calavera voladora

func test_calavera() -> void:
	var L := "Calavera"
	await _test_detection("calavera", L, Vector3(0, 4, -8), Vector3(0, 0.1, 8))
	# Vuelo: rodea al jugador, mantiene la distancia y cambia de altura.
	await _place_player(Vector3(0, 0.1, 5), true)
	var e := _spawn("calavera", Vector3(0, 5, -8)) as Calavera
	e.cooldown = 99.0
	e.aware = true
	var y_min := 99.0
	var y_max := -99.0
	var d_min := 99.0
	var d_max := 0.0
	var a0 := 0.0
	var turned := 0.0
	var prev_a := 0.0
	for i in 600:
		await get_tree().physics_frame
		var rel := e.global_position - player.global_position
		var a := atan2(rel.x, rel.z)
		if i == 120:
			prev_a = a
		if i > 120:
			turned += absf(wrapf(a - prev_a, -PI, PI))
			prev_a = a
			y_min = minf(y_min, e.global_position.y)
			y_max = maxf(y_max, e.global_position.y)
			var d := Vector2(rel.x, rel.z).length()
			d_min = minf(d_min, d)
			d_max = maxf(d_max, d)
	check(turned > deg_to_rad(90.0), "%s: vuela en círculos alrededor del jugador (%.0f° en 8 s)" % [L, rad_to_deg(turned)])
	check(d_min > 7.0 and d_max < 18.0, "%s: mantiene la distancia (entre %.1f y %.1f m)" % [L, d_min, d_max])
	check(y_max - y_min > 1.5, "%s: cambia de altura (%.1f a %.1f m)" % [L, y_min, y_max])
	await _free(e)
	# Bola de fuego: alcanza a un jugador quieto.
	await _place_player(Vector3(0, 0.1, 5))
	e = _spawn("calavera", Vector3(0, 5, -7)) as Calavera
	e.cooldown = 0.3
	var h0 := player.health
	await _sec(2.5)
	check(e.fireballs >= 1 and player.health < h0, "%s: lanza bolas de fuego que hacen daño (%.0f de daño)" % [L, h0 - player.health], "bolas=%d" % e.fireballs)
	await _free(e)
	# Esquivable: al ver el aviso (mandíbula abierta), apartarse corriendo.
	await _place_player(Vector3(-20, 0.1, 5))
	e = _spawn("calavera", Vector3(-20, 5, -8)) as Calavera
	e.cooldown = 0.3
	h0 = player.health
	var moved := false
	for i in 200:
		await get_tree().physics_frame
		if not moved and e.state == Calavera.State.CHARGE:
			moved = true
			player.move_input = Vector2(1, 0)
		if moved and i > 150:
			break
	player.move_input = Vector2.ZERO
	await _sec(0.5)
	check(e.fireballs >= 1 and player.health == h0, "%s: la bola de fuego se esquiva apartándose al ver el aviso" % L, "bolas=%d vida=%.0f" % [e.fireballs, player.health])
	await _free(e)
	await _test_damage_and_death("calavera", L, Vector3(0, 1.4, 0), Vector3(0, 0.35, 0), Vector3(0, -0.22, -0.38))


# ------------------------------------------------------------------ Verdugo blindado

func test_verdugo() -> void:
	var L := "Verdugo"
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
	check(e.max_health >= 400.0, "%s: mucha vida (%.0f; el Condenado tiene 55)" % [L, e.max_health])
	await _free(e)
	# Lento.
	await _place_player(Vector3(0, 0.1, 25), true)
	e = _spawn("verdugo", Vector3(0, 0.1, -20)) as Verdugo
	e.burst_cooldown = 99.0
	e.aware = true
	e.last_seen_pos = player.global_position
	var p0 := e.global_position
	await _sec(2.0)
	var v := e.global_position.distance_to(p0) / 2.0
	check(v > 1.5 and v < 3.5, "%s: se mueve despacio (%.1f m/s)" % [L, v])
	await _free(e)
	# Ráfaga pesada: alcanza a un jugador quieto; corriendo de lado se esquiva.
	await _place_player(Vector3(0, 0.1, 10))
	e = _spawn("verdugo", Vector3(0, 0.1, -6)) as Verdugo
	e.slam_cooldown = 99.0
	e.burst_cooldown = 0.2
	var h0 := player.health
	await _sec(3.0)
	check(e.shells >= 3 and player.health < h0, "%s: la ráfaga pesada hace daño (%d proyectiles, %.0f de daño)" % [L, e.shells, h0 - player.health])
	await _free(e)
	await _place_player(Vector3(-25, 0.1, 10))
	e = _spawn("verdugo", Vector3(-25, 0.1, -8)) as Verdugo
	e.slam_cooldown = 99.0
	e.burst_cooldown = 0.2
	h0 = player.health
	var moving := false
	for i in 200:
		await get_tree().physics_frame
		if not moving and e.state == Verdugo.State.BURST_WINDUP:
			moving = true
			player.move_input = Vector2(1, 0)
	player.move_input = Vector2.ZERO
	await _sec(0.5)
	check(e.shells >= 3 and h0 - player.health <= Verdugo.SHELL_DAMAGE * 0.6 + 0.1, "%s: la ráfaga se esquiva corriendo (%.0f de daño de %d proyectiles)" % [L, h0 - player.health, e.shells])
	await _free(e)
	# Golpe de área: con el anillo de aviso; alcanza en el suelo y se esquiva saltando.
	for dodge in [false, true]:
		await _place_player(Vector3(0, 0.1, 5))
		e = _spawn("verdugo", Vector3(0, 0.1, 0)) as Verdugo
		e.burst_cooldown = 99.0
		e.slam_cooldown = 0.0
		h0 = player.health
		var ring_seen := false
		var jumped := false
		for i in 150:
			await get_tree().physics_frame
			if e._warn_ring.visible:
				ring_seen = true
			if dodge and not jumped and e.state == Verdugo.State.SLAM_WINDUP and e.timer < 0.12:
				jumped = true
				player.request_jump()
			if e.slams > 0 and e.wave_radius < 0.0:
				break
		if dodge:
			check(e.slams == 1 and player.health == h0, "%s: el golpe de área se esquiva saltando" % L, "golpes=%d vida=%.0f" % [e.slams, player.health])
		else:
			check(ring_seen and e.slams == 1 and player.health < h0, "%s: golpe de área con anillo rojo de aviso (%.0f de daño en el suelo)" % [L, h0 - player.health], "anillo=%s golpes=%d" % [ring_seen, e.slams])
		await _free(e)
	await _test_damage_and_death("verdugo", L, Vector3(0, 0.1, 0), Vector3(0.55, 0.9, 0), Vector3(0, 1.85, -0.55))


# ------------------------------------------------------------------ Ejecutor infernal

func test_ejecutor() -> void:
	var L := "Ejecutor"
	await _test_detection("ejecutor", L, Vector3(0, 0.1, -10), Vector3(0, 0.1, 8), 4.0)
	# Busca posición a distancia y apunta con un láser visible antes de disparar.
	# Elige el sitio al azar. Si no puede llegar a él (1 de cada 16 veces), va a buscarte y dispara
	# desde donde te ve: es a propósito, pero no es lo que se prueba aquí, así que se repite.
	var e: Ejecutor
	var aim_at := -1.0
	var laser_seen := false
	var aim_dist := 0.0
	var lock_seen := false
	var h0 := player.health
	for attempt in 5:
		await _place_player(Vector3(0, 0.1, 5))
		e = _spawn("ejecutor", Vector3(4, 0.1, 0)) as Ejecutor
		e.aware = true
		e.last_seen_pos = player.global_position
		aim_at = -1.0
		laser_seen = false
		lock_seen = false
		h0 = player.health
		var hunting := false
		for i in 1200:
			await get_tree().physics_frame
			if e.state == Ejecutor.State.AIM and aim_at < 0.0:
				aim_at = i / 60.0
				aim_dist = e.distance_to_player()
			hunting = hunting or e._hunt_left > 0.0
			if e._laser.visible:
				laser_seen = true
			if e.state == Ejecutor.State.LOCK:
				lock_seen = true
			if e.shots > 0 or hunting:
				break
		if not hunting or attempt == 4:
			break
		await _free(e)
	await _sec(0.3)
	check(aim_at > 0.0 and aim_dist > 13.0, "%s: busca una posición a distancia antes de apuntar (%.1f m)" % [L, aim_dist], "apunta a los %.1f s" % aim_at)
	check(laser_seen and lock_seen, "%s: apunta con un láser rojo visible y lo fija antes de disparar" % L)
	check(e.shots == 1 and player.health <= h0 - Ejecutor.SHOT_DAMAGE + 0.1, "%s: el disparo es muy potente (%.0f de daño)" % [L, h0 - player.health])
	# Cambia de posición después de disparar.
	var p_shot := e.global_position
	var moved := 0.0
	for i in 240:
		await get_tree().physics_frame
		moved = maxf(moved, e.global_position.distance_to(p_shot))
	check(e.relocations_done >= 1 and moved > 4.0, "%s: cambia de posición tras disparar (se mueve %.1f m)" % [L, moved])
	await _free(e)
	# Esquivable: corriendo, el láser se queda atrás y falla; quieto, acierta (comprobado arriba).
	await _place_player(Vector3(-32, 0.1, 32))
	e = _spawn("ejecutor", Vector3(-8, 0.1, 14)) as Ejecutor
	e.aware = true
	e.spot = e.global_position
	h0 = player.health
	var running := false
	for i in 400:
		await get_tree().physics_frame
		if not running and e.state == Ejecutor.State.AIM:
			running = true
			player.move_input = Vector2(1, 0)  # corre hacia +x, cruzando por delante del Ejecutor
			player.yaw = 0.0
			player.add_look(0, 0)
		if e.shots > 0:
			break
	await _sec(0.3)
	player.move_input = Vector2.ZERO
	check(e.shots == 1 and player.health == h0, "%s: corriendo, el láser se queda atrás y el disparo falla" % L, "disparos=%d vida=%.0f" % [e.shots, player.health])
	await _free(e)
	await _test_damage_and_death("ejecutor", L, Vector3(0, 0.1, 0), Vector3(0, 1.2, 0), Vector3(0, 1.95, 0))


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
			var attacking: bool = e.burst_last or (e is Desgarrador and (e as Desgarrador).state in [Desgarrador.State.CHARGE, Desgarrador.State.POUNCE, Desgarrador.State.STUNNED])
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
	check(Desgarrador.SPEED < 14.0 and Condenado.SPEED < 14.0 and Ejecutor.SPEED < 14.0 and Calavera.SPEED < 14.0,
		"Equilibrio: correr (14-20 m/s) es más rápido que cualquier enemigo persiguiendo")
