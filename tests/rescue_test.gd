extends "res://tests/zombie_waves_test.gd"
## Pruebas del rescate: llegada, zona, zombis, civiles, embarque, final y resultados. Un solo juego, sin red.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/rescue_test.tscn   (ONLY=arrive,walk...)

var rescue: Rescue


func _init() -> void:
	tests = ["arrive", "flow", "walk", "boarded_up", "stay", "seated", "mate", "civil_dies", "falls", "again"]


func _clean() -> void:
	rescue = game.rescue
	get_tree().paused = false
	await super()
	player.invulnerable = true


## La última oleada, y el helicóptero ya en el suelo si se pide.
func _to(stage: int, zombies := false) -> void:
	waves.begin(10)
	director.queue.clear()
	_kill_all()
	await _until(func() -> bool: return rescue.stage == Rescue.RADIO, 5.0)
	if not zombies:
		director.queue.clear()
		rescue._flow = -9999.0
	if stage >= Rescue.APPROACH:
		rescue.time = RescueConfig.RADIO
		await _until(func() -> bool: return rescue.stage == Rescue.APPROACH, 2.0)
	if stage >= Rescue.BOARD:
		rescue.heli.time = RescueConfig.FLIGHT - 7.0
		await _until(func() -> bool: return rescue.stage == Rescue.BOARD, 9.0)


func _walk(to: Vector3, limit := 40.0) -> bool:
	var way := NavigationServer3D.map_get_path(Enemy.nav_map, player.global_position + Vector3(0, 0.3, 0), to, true, ZombiePortal.civilian_mask())
	var i := 1
	for f in int(limit * 60):
		if i >= way.size():
			break
		var d := way[i] - player.global_position
		d.y = 0.0
		if d.length() < 0.5:
			i += 1
			continue
		player.yaw = atan2(-d.x, -d.z)
		player.add_look(0.0, 0.0)
		player.move_input = Vector2(0, 0.55)
		await get_tree().physics_frame
	player.move_input = Vector2.ZERO
	return Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() < 1.5


func _in() -> int:
	return refuge.civilians.filter(func(c: Civilian) -> bool: return rescue.riding(c)).size()


func test_arrive() -> void:
	await _to(Rescue.RADIO)
	check(waves.game.state == "rescue" and rescue.heli == null and rescue._flare != null, "Llegada: primero el aviso y el humo, todavía sin helicóptero")
	rescue.time = RescueConfig.RADIO
	await _until(func() -> bool: return rescue.heli != null, 2.0)
	await _frames(2)
	var h := rescue.heli
	var far := h.global_position.distance_to(player.global_position)
	check(far > 300.0 and far < h._sound.max_distance, "Llegada: se oye desde muy lejos, antes de verlo", str(far))
	var low := INF
	var roof := INF
	var space := level.get_world_3d().direct_space_state
	var hit := ""
	while h.mode == TransportHeli.LANDING:
		await get_tree().physics_frame
		var p := h.global_position
		roof = minf(roof, Vector2(p.x, p.z).length())
		if h.time < h.land_time - TransportHeli.LAND_DOWN:
			low = minf(low, p.y)
		if Engine.get_physics_frames() % 6 == 0 and h.height() > 1.5:
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(15, 3.5, 15)
			q.shape = b
			q.transform = Transform3D(Basis(), p + Vector3(0, 2.6, 0))
			q.collision_mask = WeaponController.LAYER_WORLD
			for r in space.intersect_shape(q, 2):
				hit = str(r["collider"]) + str(p)
	check(low > 13.0 and roof < 20.0 and hit == "", "Llegada: sobrevuela la granja sin tocar nada", "%.1f %.1f %s" % [low, roof, hit])
	await _frames(3)
	check(rescue.stage == Rescue.BOARD and h.global_position.distance_to(rescue.zone()) < 0.1 and h.power > 0.95 and h._dust.emitting, "Llegada: se posa en el prado, con las palas girando y levantando polvo")
	var ok := true
	for s: float in [-1.0, 1.0]:
		var way := NavigationServer3D.map_get_path(Enemy.nav_map, level.rooms["salón"] + Vector3(0, 0.3, 0), h.door_point(s), true, ZombiePortal.civilian_mask())
		ok = ok and way.size() > 1 and way[-1].distance_to(h.door_point(s)) < 1.0
	check(ok, "Llegada: desde la casa se llega andando a los dos portones")


func test_flow() -> void:
	await _to(Rescue.RADIO, true)
	var types := {}
	var note := func(z: Zombie) -> void: types[z.type] = true
	director.spawned.connect(note)
	var most := 0
	for i in 60 * 50:
		await get_tree().physics_frame
		most = maxi(most, director.alive())
	check(most >= 5 and most <= RescueConfig.ALIVE_MAX, "Zombis: siguen llegando durante el rescate, con un máximo", str(most))
	check(not types.has("panzer") and not types.has("explosivo"), "Zombis: ni Panzer ni explosivos en el recorrido", str(types.keys()))
	check(waves.game.wave == 10 and waves.game.state == "rescue", "Zombis: no cuentan como otra oleada")
	director.spawned.disconnect(note)


func test_walk() -> void:
	await _to(Rescue.BOARD)
	check(refuge.civilians.all(func(c: Civilian) -> bool: return c.order == "follow" and c.leader == player), "Recorrido: al aterrizar, los civiles siguen al jugador")
	_put_player(level.rooms["salón"], Vector3.ZERO)
	var from := refuge.civilians.map(func(c: Civilian) -> Vector3: return c.global_position)
	check(await _walk(rescue.heli.door_point(1.0)), "Recorrido: el jugador llega al helicóptero", str(player.global_position))
	check(_in() < 4 and refuge.civilians.all(func(c: Civilian) -> bool: return c.global_position.distance_to(from[c.index]) > 5.0), "Recorrido: los civiles vienen andando, no aparecen allí")
	var t := await _until(func() -> bool: return _in() == 4, 40.0)
	check(t >= 0.0, "Embarque: suben los cuatro civiles", str(rescue.missing()))
	await _until(func() -> bool: return refuge.civilians.all(func(c: Civilian) -> bool: return rescue.heli.is_seated(c)), 3.0)
	await _frames(120)
	check(rescue.stage == Rescue.BOARD and waves.game.result == "", "Embarque: sin el jugador no despega")
	_put_player(rescue.heli.door_point(1.0), rescue.heli.global_position + Vector3(0, 1.5, 0))
	await _frames(5)
	var door: HeliDoor = rescue.heli.get_children().filter(func(n: Node) -> bool: return n is HeliDoor and n.side > 0.0)[0]
	check(door.interact_options(player).size() == 1, "Embarque: botón SUBIR junto al portón")
	door.interact("board", player)
	check(await _until(func() -> bool: return rescue.stage == Rescue.CLOSE, 4.0) >= 0.0, "Embarque: con todos dentro se cierran los portones")
	check(await _until(func() -> bool: return rescue.stage == Rescue.FLY, 4.0) >= 0.0 and rescue.heli.doors < 0.05 and rescue._cam.current, "Final: despega y empieza la cinemática")
	await _frames(60 * 7)
	check(rescue.heli.height() > 12.0 and refuge.civilians.all(func(c: Civilian) -> bool: return c.global_position.distance_to(rescue.heli.global_position) < 5.0), "Final: van dentro mientras vuela")
	check(await _until(func() -> bool: return get_tree().paused, 12.0) >= 0.0 and waves.game.won() and refuge.defeat_screen.title.text == "MISIÓN CUMPLIDA", "Final: victoria", waves.game.result)
	check(game.stats.rescued == 4 and game.stats.survivors == 1, "Resultados: cuatro civiles rescatados y un superviviente", str([game.stats.rescued, game.stats.survivors]))
	ZombieSave.reload()
	check(ZombieSave.stats()["wins"] >= 1, "Resultados: la victoria queda guardada")
	check(MatchRewards.mana(waves.game, 10) == 0, "Recompensas: el Maná sigue apagado")


func test_boarded_up() -> void:
	for b in refuge.barricades:
		for i in RefugeConfig.PLANKS:
			b.put(i, false)
	await _to(Rescue.BOARD)
	_put_player(rescue.heli.door_point(1.0) + Vector3(2, 0, 0), Vector3.ZERO)
	await _frames(60 * 12)
	check(_in() == 0, "Casa tapiada: los civiles no atraviesan los tablones", str(_in()))
	for b in refuge.barricades:
		b.clear()
	check(await _until(func() -> bool: return _in() == 4, 45.0) >= 0.0, "Casa tapiada: al quitarlos salen y llegan", str(rescue.missing()))


func test_stay() -> void:
	await _to(Rescue.BOARD)
	for c in refuge.civilians:
		c.global_position = rescue.heli.door_point(1.0) + Vector3(5 + c.index, 0, -5)
	refuge.civilians[0].give_order("stay", player)
	_put_player(rescue.heli.door_point(1.0) + Vector3(3, 0, 0), Vector3.ZERO)
	await _until(func() -> bool: return _in() == 3, 12.0)
	rescue._ask_board(player)
	await _until(func() -> bool: return rescue.heli.is_seated(player), 3.0)
	await _frames(60)
	check(_in() == 3 and rescue.stage == Rescue.BOARD and rescue.missing() == (["c0"] as Array[String]), "Que nadie quede atrás: con un civil fuera no despega", str(rescue.missing()))
	check(rescue.pills.pills.size() == 1 and rescue.pills.pills[0]["text"] == "BAJAR", "Que nadie quede atrás: se puede bajar a por él")
	rescue.pills.press(0)
	await _frames(20)
	check(not rescue.riding(player) and player.is_physics_processing() and not player.weapons.locked, "Al bajar vuelve a moverse y a disparar")
	refuge.civilians[0].give_order("follow", player)
	check(await _until(func() -> bool: return _in() == 4, 12.0) >= 0.0, "...y el civil sube")


func test_seated() -> void:
	await _to(Rescue.BOARD)
	refuge.protect(false)
	refuge.civilians[0].global_position = rescue.heli.door_point(1.0)
	refuge.civilians[1].give_order("stay", player)
	player.invulnerable = false
	_put_player(rescue.heli.door_point(-1.0), rescue.zone())
	await _frames(30)
	rescue._ask_board(player)
	await _until(func() -> bool: return rescue.heli.is_seated(player) and rescue.riding(refuge.civilians[0]), 4.0)
	var prey := Zombie.targets_in(get_tree())
	check(not player in prey and not refuge.civilians[0] in prey and refuge.civilians[1] in prey, "Dentro del helicóptero los zombis no los persiguen")
	var h := player.health
	player.take_damage(50.0, Vector3.ZERO)
	refuge.civilians[0].take_damage(50.0, Vector3.ZERO)
	check(player.health == h and refuge.civilians[0].health == RefugeConfig.HEALTH, "...ni reciben daño")
	rescue.unboard("yo")
	await _frames(3)
	player.take_damage(5.0, Vector3.ZERO)
	check(player.health < h and player in Zombie.targets_in(get_tree()), "Al bajar vuelve el peligro")
	player.invulnerable = true


## Un compañero abatido retiene el despegue; si muere, se van sin él y no cuenta como superviviente.
func test_mate() -> void:
	await _to(Rescue.BOARD)
	var p := Player.new()
	add_child(p)
	p.global_position = rescue.zone() + Vector3(12, 0.1, 4)
	p.set_physics_process(false)
	var m: PlayerDown = game.squad.add(p)
	for c in refuge.civilians:
		c.global_position = rescue.heli.door_point(1.0) + Vector3(1 + c.index, 0, 0)
	m.fall()
	_put_player(rescue.heli.door_point(-1.0), rescue.zone())
	rescue._ask_board(player)
	await _until(func() -> bool: return _in() == 4 and rescue.heli.is_seated(player), 12.0)
	await _frames(90)
	check(rescue.stage == Rescue.BOARD and rescue.missing().size() == 1, "Compañero abatido: no se despega dejándolo en el suelo", str(rescue.missing()))
	m.left = 0.05
	check(await _until(func() -> bool: return rescue.stage == Rescue.CLOSE, 4.0) >= 0.0, "Compañero muerto: los demás pueden irse")
	await _until(func() -> bool: return rescue.stage == Rescue.FLY, 5.0)
	rescue.time = RescueConfig.CINEMATIC - 0.2
	await _until(func() -> bool: return get_tree().paused, 3.0)
	check(waves.game.won() and game.stats.survivors == 1 and m.dead, "...y no cuenta como superviviente", str(game.stats.survivors))
	get_tree().paused = false
	game.squad.remove(m)
	p.queue_free()


func test_civil_dies() -> void:
	await _to(Rescue.BOARD)
	refuge.protect(false)
	refuge.civilians[2].take_damage(999.0, Vector3.ZERO)
	check(await _until(func() -> bool: return get_tree().paused, 5.0) >= 0.0 and waves.game.result == "civilian_died" and not waves.game.won(), "Si muere un civil durante la extracción, la misión fracasa", waves.game.result)


func test_falls() -> void:
	await _to(Rescue.BOARD)
	player.invulnerable = false
	player.take_damage(9999.0, Vector3.ZERO)
	check(await _until(func() -> bool: return get_tree().paused, 5.0) >= 0.0 and waves.game.result == "players_died", "Si no queda nadie en pie, no hay extracción", waves.game.result)


func test_again() -> void:
	await _to(Rescue.BOARD)
	_put_player(rescue.heli.door_point(1.0), rescue.zone())
	rescue._ask_board(player)
	await _until(func() -> bool: return rescue.heli.is_seated(player), 3.0)
	waves.game.finish("abandoned")
	game.restart()
	await _frames(5)
	check(rescue.stage == Rescue.OFF and rescue.heli == null and waves.game.state == "preparing" and player.is_physics_processing() and not player.has_meta("riding")
		and refuge.civilians.all(func(c: Civilian) -> bool: return not c.riding), "Reintentar: empieza de cero, sin helicóptero")
