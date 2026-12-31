extends Node
## Pruebas de los niveles de campaña (Despertar, Fundición, Ciudad condenada):
##   - el jugador aparece sobre suelo firme
##   - recorrido completo de principio a fin con piloto automático (sin enemigos):
##     llega a la salida con la compuerta abierta, sin caídas ni bloqueos
##   - rutas alternativas (pasarelas, salas laterales, tejados) son recorribles
##   - las paredes marcadas permiten correr por ellas
##   - la lava hace daño y te expulsa hacia arriba
##   - cada encuentro: los enemigos aparecen sobre suelo, tienen camino hasta el jugador
##     por el mapa de navegación, no se caen del mapa y no se quedan clavados
##   - reiniciar el nivel deja todo como al principio
##   - tiempo de construcción y tamaño de la geometría
## Ejecutar:  godot --headless --path . res://tests/levels_test.tscn   (LEVELS=nivel1,nivel2 para elegir)

const MainScript := preload("res://scripts/main.gd")

var main: Node
var player: Player
var level: LevelBase
var campaign: Campaign
var failures := 0
var passed := 0
var results: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		results.append("OK    " + name + ("  (" + detail + ")" if detail != "" else ""))
	else:
		failures += 1
		results.append("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _place(pos: Vector3, yaw: float) -> void:
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.global_position = pos
	player.yaw = yaw
	player.pitch = 0
	player.add_look(0, 0)
	player.velocity = Vector3.ZERO
	await _frames(2)
	for i in 120:
		if player.is_on_floor():
			break
		await get_tree().physics_frame


var _debug_drive := OS.get_environment("DEBUG_DRIVE") != ""


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	Progression.new_game()
	settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	var ids: Array = Campaign.LEVEL_ORDER.duplicate()
	var env := OS.get_environment("LEVELS")
	if env != "":
		ids = Array(env.split(","))
	for id in ids:
		await _test_level(id)
	print("\n==== RESULTADOS NIVELES ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _test_level(id: String) -> void:
	results.append("---- " + id)
	MainScript.level_kind = id
	Campaign.enemies_enabled = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	level = main.level
	campaign = main.campaign
	player.invulnerable = true
	check(campaign != null and level is LevelBase, id + ": se carga como nivel de campaña")
	check(level.build_ms < 4000, id + ": se construye rápido", "%d ms + navegación %d ms; %s" % [level.build_ms, level.nav_ms, level.stats])
	# ONLY=route,alt,wall,lava,enc,restart limita las pruebas (para depurar).
	var only := OS.get_environment("ONLY")
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	await test_spawn(id)
	if want.call("route"):
		await test_route(id)
	if want.call("alt"):
		await test_alt_routes(id)
	if want.call("wall"):
		await test_wallruns(id)
	if want.call("lava"):
		await test_lava(id)
	if want.call("move"):
		await test_movers(id)
	if want.call("bounds"):
		await test_bounds(id)
	if want.call("enc"):
		await test_encounters(id)
	if want.call("restart"):
		await test_restart(id)
	main.queue_free()
	await _frames(5)


## Plataformas móviles: subido encima, el jugador se mueve con ellas y no se cae.
func test_movers(id: String) -> void:
	if not (level is LevelAztec) or (level as LevelAztec).movers.is_empty():
		return
	for i in (level as LevelAztec).movers.size():
		var m: AnimatableBody3D = (level as LevelAztec).movers[i]
		player.global_position = m.global_position + Vector3(0, 0.6, 0)
		player.velocity = Vector3.ZERO
		await _frames(10)
		var p0 := player.global_position
		var m0 := m.global_position
		await _frames(90)
		var moved := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
		var plat := Vector2(m.global_position.x - m0.x, m.global_position.z - m0.z).length()
		var on := absf(player.global_position.y - (m.global_position.y + 0.3)) < 0.4
		check(on and plat > 1.0 and absf(moved - plat) < 1.0, id + ": la plataforma móvil %d lleva al jugador" % (i + 1),
			"plataforma %.1f m, jugador %.1f m, altura %.2f" % [plat, moved, player.global_position.y])
	player.global_position = level.player_start
	player.velocity = Vector3.ZERO
	await _frames(10)


## Nadie se va del mapa: un volador y una bestia puestos fuera vuelven dentro de los límites.
func test_bounds(id: String) -> void:
	var b: AABB = Enemy.bounds
	check(b.size != Vector3.ZERO, id + ": el nivel marca los límites del mapa para los enemigos")
	for kind in ["calavera", "loupoli"]:
		var e: Enemy = Arena.create_enemy(kind)
		main.level.add_child(e)
		e.player = player
		e.global_position = b.end + Vector3(25, 20, 25)
		await _frames(6)
		var p := e.global_position
		var inside := p.x <= b.end.x and p.z <= b.end.z and p.x >= b.position.x and p.z >= b.position.z and p.y <= b.end.y
		check(inside, id + ": %s no sale de los límites del mapa" % kind, "en %s" % p)
		e.queue_free()
	await _frames(2)


func test_spawn(id: String) -> void:
	await _frames(40)
	var d := player.global_position.distance_to(level.player_start)
	check(player.is_on_floor() and d < 1.5, id + ": aparece sobre suelo firme en el inicio", "a %.2f m" % d)


## Piloto automático: mira hacia cada punto y corre; salto o doble salto donde se indica.
func _drive(points: Array, timeout := 14.0) -> Dictionary:
	var falls0 := campaign.falls
	var reached := 0
	var max_stall := 0.0
	var jumped := false
	for wp: Dictionary in points:
		var target: Vector3 = wp["p"]
		var t := 0.0
		var best := INF
		var since_best := 0.0
		while true:
			if campaign.finished:
				# llegó a la salida antes del último punto: recorrido completo
				player.move_input = Vector2.ZERO
				return {"ok": campaign.falls == falls0, "reached": points.size(), "at": player.global_position, "fell": campaign.falls > falls0}
			var d := Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
			# "land": la plataforma cuenta como alcanzada al aterrizar en ella.
			if d.length() < (2.5 if wp.get("land", false) else 1.3) and (not wp.get("land", false) or player.is_on_floor()):
				break
			player.yaw = atan2(-d.x, -d.y)
			player.add_look(0, 0)
			player.move_input = Vector2(0, 1)
			_sprint_if(jumped or wp.get("jump", 0) > 0)
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if _debug_drive and int(t * 60.0) % 6 == 0:
				print("DRIVE ", reached, " ", player.global_position, " v=", Vector2(player.velocity.x, player.velocity.z).length(), " -> ", target)
			if d.length() < best - 0.05:
				best = d.length()
				since_best = 0.0
			else:
				since_best += 1.0 / 60.0
			max_stall = maxf(max_stall, since_best)
			if t > timeout or since_best > 4.0 or campaign.falls > falls0:
				player.move_input = Vector2.ZERO
				return {"ok": false, "reached": reached, "at": player.global_position, "target": target,
					"fell": campaign.falls > falls0}
		reached += 1
		if wp.get("land", false) and player.stamina < 60.0:      # recupera el aliento en la plataforma
			player.move_input = Vector2.ZERO
			player.set_sprint(false)
			while player.stamina < 100.0:
				await get_tree().physics_frame
		var j: int = wp.get("jump", 0)
		jumped = j > 0
		if j >= 1:
			player.request_jump()
		if j >= 2:
			for k in 18:
				await get_tree().physics_frame
			player.request_double_jump()
		var w: float = wp.get("wait", 0.0)
		if w > 0.0:
			player.move_input = Vector2.ZERO
			for k in int(w * 60.0):
				await get_tree().physics_frame
	player.move_input = Vector2.ZERO
	return {"ok": campaign.falls == falls0, "reached": reached, "at": player.global_position, "fell": campaign.falls > falls0}


## Como un jugador: mantiene el sprint para coger carrerilla y saltar, con la estamina de verdad, y lo suelta al agotarse.
func _sprint_if(on: bool) -> void:
	if player.sprint_held and (not on or player.stamina <= 0.0):
		player.set_sprint(false)
	elif on and not player.sprint_held and player.stamina > 30.0:
		player.set_sprint(true)


func test_route(id: String) -> void:
	campaign.reset()
	await _place(level.player_start, level.player_yaw)
	var t0 := campaign.time
	var r := await _drive(level.route)
	# tras el último punto, unos pasos más hacia la salida
	for k in 120:
		if campaign.finished:
			break
		await get_tree().physics_frame
	check(r["ok"] and r["reached"] == level.route.size(), id + ": recorrido principal de principio a fin sin caídas ni bloqueos",
		"%d/%d puntos, parado en %s%s" % [r["reached"], level.route.size(), str(r["at"]).substr(0, 40), " (CAÍDA)" if r["fell"] else ""])
	check(campaign.finished, id + ": la compuerta se abre y se llega a la salida", "tiempo %.1f s" % (campaign.time - t0))
	if campaign.finished:
		get_tree().paused = false
		if campaign._panel:
			campaign._panel.queue_free()
			campaign._panel = null
		campaign.finished = false


func test_alt_routes(id: String) -> void:
	var easy: Array = RewardConfig.secrets.get(id, []).filter(func(d: Dictionary) -> bool: return Progression.has("secrets", d["id"]))
	check(easy.is_empty(), id + ": el recorrido principal no pasa por encima de ningún secreto", str(easy.map(func(d: Dictionary) -> String: return d["id"])))
	for i in level.alt_routes.size():
		var ar: Dictionary = level.alt_routes[i]
		campaign.reset()
		await _place(ar["start"], ar.get("yaw", 0.0))
		var r := await _drive(ar["points"])
		var y_ok := player.global_position.y >= float(ar.get("min_y", -100.0))
		check(r["ok"] and r["reached"] == (ar["points"] as Array).size() and y_ok, id + ": ruta alternativa: " + ar["name"],
			"%d/%d puntos, final en %s" % [r["reached"], (ar["points"] as Array).size(), str(player.global_position).substr(0, 40)])
		await _check_secrets(id, i, ar)


## Los secretos de esta ruta se alcanzan: los de zona ya se han descubierto al recorrerla y los
## destructibles se ven desde el punto más cercano de la ruta.
func _check_secrets(id: String, route: int, ar: Dictionary) -> void:
	for def: Dictionary in RewardConfig.secrets.get(id, []):
		if def["route"] != route:
			continue
		var name: String = id + ": secreto al alcance: " + def["name"]
		if def["kind"] != "destructible":
			check(Progression.has("secrets", def["id"]), name)
			continue
		var pos: Vector3 = def["pos"]
		var from := Vector3.INF
		for wp: Dictionary in ar["points"]:
			var p := Vector3(wp["p"].x, pos.y + 1.5, wp["p"].z)
			if p.distance_to(pos) < from.distance_to(pos):
				from = p
		await _frames(1)
		var q := PhysicsRayQueryParameters3D.create(from, pos + Vector3(0, 0.8, 0), 1)
		var hit := level.get_world_3d().direct_space_state.intersect_ray(q)
		check(from.distance_to(pos) < 5.0 and hit.get("collider") is ManaContainer, name, "a %.1f m" % from.distance_to(pos))


func test_wallruns(id: String) -> void:
	for wc: Dictionary in level.wallrun_checks:
		var dir: Vector3 = (wc["dir"] as Vector3).normalized()
		await _place(wc["p"], atan2(-dir.x, -dir.z))
		player.set_sprint(true)
		player.move_input = Vector2(0, 1)
		var ran := false
		for k in 20:
			await get_tree().physics_frame
		player.request_jump()
		for k in 90:
			await get_tree().physics_frame
			if player.is_wall_running:
				ran = true
				break
		player.move_input = Vector2.ZERO
		player.set_sprint(false)
		check(ran, id + ": se puede correr por la pared: " + wc["name"])


func test_lava(id: String) -> void:
	if level.hazards.is_empty():
		return
	# Busca un punto de lava abierta (sin puente ni pasarela encima).
	var space := level.get_world_3d().direct_space_state
	var area := AABB()
	var spot := Vector3.INF
	for hz in level.hazards:
		area = hz["area"]
		var top := area.position.y + area.size.y
		for i in range(1, 8):
			for j in range(1, 8):
				var x := area.position.x + area.size.x * i / 8.0
				var z := area.position.z + area.size.z * j / 8.0
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, top + 4.0, z), Vector3(x, top - 0.8, z), 1)
				if space.intersect_ray(q).is_empty():
					spot = Vector3(x, top + 0.5, z)
					break
			if spot != Vector3.INF:
				break
		if spot != Vector3.INF:
			break
	if spot == Vector3.INF:
		check(false, id + ": la lava hace daño", "no hay lava abierta donde probar")
		return
	player.invulnerable = false
	player.health = Player.HEALTH_MAX
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.velocity = Vector3.ZERO
	player.global_position = spot
	var h0 := player.health
	var h_min := h0
	var entered := false
	var rose := false
	var top_y := area.position.y + area.size.y
	for k in 120:
		await get_tree().physics_frame
		var p := player.global_position
		h_min = minf(h_min, player.health)
		if area.has_point(p):
			entered = true
		elif entered and p.y > top_y + 0.5:
			rose = true
	check(entered and h_min < h0, id + ": la lava hace daño", "%.0f → %.0f en (%.1f, %.1f)" % [h0, h_min, spot.x, spot.z])
	check(rose, id + ": la lava te lanza hacia arriba para salir")
	player.invulnerable = true
	player.health = Player.HEALTH_MAX


func test_encounters(id: String) -> void:
	Campaign.enemies_enabled = true
	# El Grandullón espera sentado hasta que te acercas al trono (eso lo prueba grandullon_test). Aquí se
	# comprueba que sabe llegar hasta el jugador, así que sale con la presentación ya vista.
	Grandullon.default_skip_intro = true
	var map := Enemy.nav_map
	check(map.is_valid(), id + ": hay mapa de navegación para los enemigos")
	for i in level.encounters.size():
		var enc: Dictionary = level.encounters[i]
		if (enc["waves"] as Array).all(func(w: Array) -> bool: return w.is_empty()):
			continue   # mapa sin enemigos todavía
		main.arena._clear()
		campaign.reset()
		var area: AABB = enc["trigger"]
		var spot := area.get_center()
		spot.y = area.position.y + 2.5
		await _place(spot, 0.0)
		var bad_floor: Array[String] = []
		var no_path: Array[String] = []
		for wave in enc["waves"]:
			for s in wave:
				var pos: Vector3 = s[1]
				if s[0] == "calavera":
					continue
				var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.5, 0), pos + Vector3(0, -1.5, 0), 1)
				if level.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					bad_floor.append("%s %s" % [s[0], pos])
				var a := NavigationServer3D.map_get_closest_point(map, pos)
				var b := NavigationServer3D.map_get_closest_point(map, player.global_position)
				var path := NavigationServer3D.map_get_path(map, a, b, true)
				if a.distance_to(pos) > 1.6 or path.is_empty() or path[path.size() - 1].distance_to(b) > 1.0:
					no_path.append("%s %s" % [s[0], pos])
		check(bad_floor.is_empty(), id + ": " + enc["name"] + ": los enemigos aparecen sobre suelo", ", ".join(bad_floor))
		check(no_path.is_empty(), id + ": " + enc["name"] + ": todos tienen camino hasta el jugador", ", ".join(no_path))
		# Se lanzan todas las tandas a la vez y se dejan 10 s con el jugador quieto.
		for wave in enc["waves"]:
			for s in wave:
				main.arena.spawn(s[0], s[1])
		var start := {}
		var moved := {}
		for e: Enemy in main.arena.alive_enemies:
			start[e.get_instance_id()] = e.global_position
		var fell := 0
		var fell_names: Array[String] = []
		for k in 600:
			await get_tree().physics_frame
			player.global_position = spot
			player.velocity = Vector3.ZERO
			if k % 30 == 0:
				# Clavado = en los 10 s ni se aleja de su sitio ni llega a ver al jugador. Mirar solo el
				# último instante fallaba por azar con el Ejecutor, que se tapa un momento entre disparos.
				for e: Enemy in main.arena.alive_enemies:
					if is_instance_valid(e) and (e.can_see_player() or e.global_position.distance_to(start.get(e.get_instance_id(), e.global_position)) >= 2.0):
						moved[e.get_instance_id()] = true
			for e: Enemy in main.arena.alive_enemies:
				if is_instance_valid(e) and e.global_position.y < level.kill_y:
					fell += 1
					var nm := "%s desde %s" % [e.get_script().get_global_name(), str(start.get(e.get_instance_id(), Vector3.ZERO)).substr(0, 26)]
					if not nm in fell_names:
						fell_names.append(nm)
		var near := 0
		var stuck: Array[String] = []
		for e: Enemy in main.arena.alive_enemies:
			if not is_instance_valid(e):
				continue
			var s0: Vector3 = start.get(e.get_instance_id(), e.global_position)
			var d_player := e.global_position.distance_to(player.global_position)
			if d_player < 30.0 or e.can_see_player():
				near += 1
			elif not moved.has(e.get_instance_id()) and e.global_position.distance_to(s0) < 2.0:
				stuck.append("%s en %s" % [e.get_class() if e.get_script() == null else e.get_script().get_global_name(), str(e.global_position).substr(0, 30)])
		var total: int = main.arena.alive_enemies.size()
		check(fell == 0 and total > 0, id + ": " + enc["name"] + ": ningún enemigo se cae del mapa", "%d enemigos %s" % [total, ", ".join(fell_names)])
		check(stuck.is_empty(), id + ": " + enc["name"] + ": ninguno se queda clavado lejos del jugador", ", ".join(stuck))
	main.arena._clear()
	Grandullon.default_skip_intro = false
	Campaign.enemies_enabled = false


func test_restart(id: String) -> void:
	await _place(level.player_start + Vector3(10, 0, 0), 0.0)
	level.open_gate()
	main.restart_level()
	await _frames(5)
	check(player.global_position.distance_to(level.player_start) < 1.5 and not level.gate_open and campaign.remaining_encounters() == level.encounters.size(),
		id + ": reiniciar el nivel vuelve al inicio con la compuerta cerrada y los encuentros pendientes")
