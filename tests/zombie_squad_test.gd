extends "res://tests/zombie_waves_test.gd"
## Pruebas del equipo del modo Zombis: muerte definitiva, espectador, reaparición y derrota, con compañeros de mentira.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_squad_test.tscn


func _init() -> void:
	tests = ["bleed", "spectator", "comeback", "lost", "mate_revived", "four", "last_wave"]


func _start_wave(n := 1) -> void:
	waves.begin(n)
	director.queue.clear()
	director.spawn("normal", Vector3(-57, 0, 8))
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		z.set_physics_process(false)


func _drop(m: PlayerDown) -> void:
	m.player.invulnerable = false
	m.player.take_damage(9999.0, m.player.global_position + Vector3(1, 0, 0))


## Lo mata del todo sin esperar el minuto entero.
func _kill(m: PlayerDown) -> void:
	_drop(m)
	m.left = 0.05
	await _frames(8)


func test_bleed() -> void:
	_start_wave()
	var mate := _friend(level.rooms["salón"])
	var d: PlayerDown = game.down
	_drop(d)
	var t := await _until(func() -> bool: return d.dead, 65.0)
	check(absf(t - 60.0) < 0.5, "Muerte definitiva: sin ayuda, a los 60 segundos", str(t))
	check(waves.game.state == "wave" and not get_tree().paused and not waves.game.players["player1"]["alive"], "Muerte definitiva: con un compañero en pie, la partida sigue")
	var ammo := player.weapons.shots_fired
	var at := player.global_position
	player.weapons.trigger_down()
	player.weapons.trigger_up()
	player.move_input = Vector2(0, 1)
	await _frames(20)
	check(player.weapons.shots_fired == ammo and player.global_position.distance_to(at) < 0.3, "Muerto: ni dispara ni se mueve")
	check(not d.is_in_group("refuge_interact") and d.interact_options(mate.player).is_empty() and refuge.interaction.find() == null, "Muerto: ya no lo pueden reanimar, ni él interactuar")
	check(not player.is_in_group("player") and not Zombie.targets_in(get_tree()).has(player), "Muerto: los zombis no van a por él ni abre puertas")
	_drop(mate)
	await _frames(3)
	check(mate.interact_options(player).is_empty(), "Muerto: no puede ayudar a un compañero")
	_bye(mate)


func test_spectator() -> void:
	_start_wave()
	var a := _friend(level.rooms["salón"])
	var b := _friend(level.rooms["cocina"])
	var view: SpectatorView = game.spectator
	var d: PlayerDown = game.down
	check(not view.active(), "Espectador: en vida no está")
	await _kill(d)
	check(view.active() and view.camera.current and view.watched in [a, b], "Espectador: la cámara pasa a un compañero")
	await _frames(3)
	check(view.camera.global_position.distance_to(view.watched.player.global_position) < 5.0, "Espectador: lo sigue de cerca")
	var first := view.watched
	var c := view._button().get_center()
	game.hud.router.handle_touch(5, c, true)
	game.hud.router.handle_touch(5, c, false)
	check(view.watched != first and view.watched in [a, b], "Espectador: SIGUIENTE cambia de compañero")
	var yaw := player.yaw
	var s := Vector2(get_tree().root.size)
	game.hud.router.handle_touch(4, s * Vector2(0.7, 0.4), true)
	game.hud.router.handle_drag(4, s * Vector2(0.8, 0.4), Vector2(160, 0))
	game.hud.router.handle_touch(4, s * Vector2(0.8, 0.4), false)
	check(absf(player.yaw - yaw) > 0.05, "Espectador: puede girar la cámara")
	var now := view.watched
	_drop(now)
	await _frames(3)
	check(view.watched != now, "Espectador: si el observado cae, pasa a otro que siga en pie")
	_bye(a)
	_bye(b)


func test_comeback() -> void:
	_start_wave(2)
	var mate := _friend(level.rooms["cocina"])
	var d: PlayerDown = game.down
	await _kill(d)
	await _frames(120)
	check(d.dead, "Reaparición: no vuelve mientras sigue la oleada")
	var w := player.weapons
	var used := w.shots_fired
	game.kit.medkits = 2
	game.kit.plates = 3
	w.weapons[0].reserve = 7
	_kill_all()
	await _until(func() -> bool: return waves.game.state == "rest", 4.0)
	await _frames(60)
	check(waves.game.state == "rest" and d.dead, "Reaparición: en el descanso todavía no")
	waves.left = 0.05
	await _frames(8)
	check(waves.game.wave == 3 and not d.dead and is_equal_approx(player.health, player.health_max * 0.4), "Reaparición: al empezar la siguiente, con el 40 % de la vida", "%s" % player.health)
	check(player.global_position.distance_to(level.rooms["salón"]) < 1.0 and player.is_in_group("player") and player.collision_layer == WeaponController.LAYER_PLAYER, "Reaparición: dentro de la casa")
	check(not game.spectator.active() and player.camera.current and not w.locked and game.hud.router.controls.size() > 5 and game.hud.jump_button.visible, "Reaparición: recupera cámara, armas y controles")
	check(w.shots_fired == used and w.weapons[0].reserve == 7 and game.kit.medkits == 2 and game.kit.plates == 3, "Reaparición: ni recupera munición ni pierde botiquines y chapas", "%s %d %d" % [w.weapons[0].reserve, game.kit.medkits, game.kit.plates])
	_bye(mate)


func test_lost() -> void:
	_start_wave()
	var a := _friend(level.rooms["salón"])
	var d: PlayerDown = game.down
	await _kill(d)
	check(waves.game.result == "", "Derrota: con uno en pie, no")
	_drop(a)
	check(waves.game.result == "players_died", "Derrota: uno muerto y el otro abatido, sí")
	var t := await _until(func() -> bool: return get_tree().paused, 4.0)
	check(t > 0.0 and refuge.defeat_screen.title.text == "MISIÓN FRACASADA", "Derrota: sale la pantalla")
	get_tree().paused = false
	_bye(a)
	await _clean()
	_start_wave()
	var c := refuge.civilians[0]
	refuge.protect(false)
	c.take_damage(9999.0, c.global_position)
	check(waves.game.result != "" and waves.game.result != "players_died", "Derrota: la muerte de un civil sigue acabando la partida", waves.game.result)
	await _until(func() -> bool: return get_tree().paused, 6.0)
	get_tree().paused = false


func test_mate_revived() -> void:
	_start_wave()
	var a := _friend(level.rooms["salón"])
	_drop(a)
	check(waves.game.result == "" and a.interact_options(player).size() == 1, "Equipo: el jugador puede reanimar a un compañero")
	a.interact("revive", player)
	check(a.standing() and is_equal_approx(a.player.health, a.player.health_max * 0.4), "Equipo: se levanta con el 40 %")
	_bye(a)


func test_four() -> void:
	_start_wave()
	var team := [_friend(level.rooms["salón"]), _friend(level.rooms["cocina"]), _friend(level.rooms["pasillo"])]
	check(game.squad.members.size() == 4, "Equipo: caben cuatro")
	var extra := Player.new()
	add_child(extra)
	check(game.squad.add(extra) == null, "Equipo: un quinto no entra")
	extra.queue_free()
	await _frames(20)
	check(waves.game.players.size() == 4, "Equipo: la partida lleva el estado de los cuatro", str(waves.game.players))
	for m: PlayerDown in team:
		await _kill(m)
	check(waves.game.result == "" and game.down.standing(), "Equipo: con tres muertos, el cuarto sigue")
	waves.game.state = "rest"
	waves.begin(2)
	await _frames(4)
	var apart := true
	for m: PlayerDown in team:
		apart = apart and m.standing() and is_equal_approx(m.player.health, m.player.health_max * 0.4)
		for o: PlayerDown in team:
			apart = apart and (o == m or o.player.global_position.distance_to(m.player.global_position) > 0.7)
	check(apart, "Equipo: los tres vuelven a la vez, cada uno en su sitio")
	for m: PlayerDown in team:
		_bye(m)


func test_last_wave() -> void:
	_start_wave(10)
	var a := _friend(level.rooms["salón"])
	await _kill(game.down)
	_kill_all()
	await _until(func() -> bool: return waves.game.state == "rescue", 6.0)
	check(waves.game.state == "rescue" and game.down.dead, "Última oleada: si el equipo la completa empieza el rescate, y el muerto sigue como espectador", waves.game.state)
	get_tree().paused = false
	_bye(a)
