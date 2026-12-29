extends Node
## Pruebas de la partida del modo Zombis en GRANJA: oleadas, descansos, noche, luces, alambrada, jugador abatido e interfaz.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_waves_test.tscn   (ONLY=start,down... para algunas)

const MainScript := preload("res://scripts/main.gd")
const Explore := preload("res://scripts/zombies/zombie_explore.gd")
var tests := ["config", "start", "rests", "all_waves", "spawns", "nudge", "defeat", "down", "revive", "bleed_out", "regen", "night", "moon",
	"lamps", "spots", "torch", "civil_light", "wire", "hud", "leave", "night_shader"]

var failures := 0
var passed := 0
var game: Node3D
var level: LevelGranja
var player: Player
var director: ZombieDirector
var refuge: ZombieRefuge
var waves: ZombieWaves
var night: FarmNight


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		print("OK    " + name)
	else:
		failures += 1
		print("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame


func _until(cond: Callable, seconds: float) -> float:
	for i in int(seconds * 60):
		if cond.call():
			return i / 60.0
		await get_tree().physics_frame
	return -1.0


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	Explore.with_zombies = false
	Explore.playing = true
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	director = game.director
	refuge = game.refuge
	waves = game.waves
	night = game.night
	check(await _until(func() -> bool: return waves.game != null, 20.0) >= 0.0, "Carga: la partida empieza sola al terminar de cargar")
	await _frames(30)
	var only := OS.get_environment("ONLY")
	for t: String in tests:
		if only == "" or t in only.split(","):
			await _clean()
			await call("test_" + t)
	Explore.playing = false
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Partida nueva, con el jugador a salvo salvo que la prueba diga otra cosa.
func _clean() -> void:
	waves.game.state = "finished"      # que reiniciar no apunte una partida abandonada
	game.restart()
	player.invulnerable = true
	refuge.protect(true)
	await _frames(4)


func _kill_all() -> void:
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		z.die()


func _put_player(p: Vector3, look: Vector3) -> void:
	player.move_input = Vector2.ZERO
	player.global_position = p + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	var d := look - (player.global_position + Vector3(0, player.camera.position.y, 0))
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0.0, 0.0)


# ------------------------------------------------------------------ oleadas

func test_config() -> void:
	check(WaveConfig.count() == 10, "Oleadas: son diez")
	var good := true
	var kinds := {}
	for n in range(1, 11):
		for k: String in WaveConfig.zombies(n):
			kinds[k] = true
			good = good and ZombieTypes.allowed(k, "granja")
		if n > 1:
			good = good and WaveConfig.total(n) > WaveConfig.total(n - 1) and WaveConfig.pressure(n) > WaveConfig.pressure(n - 1) \
				and WaveConfig.wave(n)["alive"] >= WaveConfig.wave(n - 1)["alive"] and WaveConfig.wave(n)["fronts"] >= WaveConfig.wave(n - 1)["fronts"]
		if n > 1 and n < 10:
			good = good and WaveConfig.rest(n) < WaveConfig.rest(n - 1) and WaveConfig.rest(n) >= 20.0
	check(good, "Oleadas: cada una trae más zombis, aprieta más y deja menos descanso, nunca por debajo de 20 s")
	check(kinds.size() == 7, "Oleadas: salen los seis tipos de siempre y el explosivo", str(kinds.keys()))
	var bombs := range(1, 11).map(func(n: int) -> int: return WaveConfig.zombies(n).get("explosivo", 0))
	check(bombs == WaveConfig.EXPLOSIVES and bombs.slice(0, 4).max() == 0 and bombs.max() <= 3, "Oleadas: los explosivos son pocos y no salen en las primeras", str(bombs))
	check(range(1, 10).map(func(n: int) -> float: return WaveConfig.rest(n)).max() == 30.0 and WaveConfig.rest(9) == 20.0, "Oleadas: el descanso va de 30 a 20 segundos")
	check(ZombieRules.MAX_PLAYERS == 4 and ZombieRules.CRATE_NOISE_RADIUS == 25.0, "Reglas: cuatro jugadores y 25 m de ruido de las cajas")
	var o := WaveConfig.order(10, "otro_mapa")
	check(not "granjero" in o and o.size() == WaveConfig.total(10) - 8, "Oleadas: fuera de la granja no saldría el granjero")
	o = WaveConfig.order(10, "granja")
	check(o.size() == WaveConfig.total(10) and not o.slice(0, 5).has("panzer"), "Oleadas: la última completa, sin Panzer entre los primeros")


func test_start() -> void:
	check(waves.game.state == "preparing" and waves.game.wave == 0 and absf(waves.left - WaveConfig.PREPARE) < 1.0, "Inicio: hay un tiempo de preparación")
	await _frames(60)
	check(director.alive() == 0 and director.queue.is_empty(), "Inicio: mientras tanto no aparece nadie")
	var heard := []
	var note := func(s: int) -> void: heard.append(s)
	waves.countdown.connect(note)
	waves.left = 5.5
	var t := await _until(func() -> bool: return waves.game.state == "wave", 8.0)
	waves.countdown.disconnect(note)
	check(absf(t - 5.5) < 0.2 and heard == [5, 4, 3, 2, 1], "Inicio: cuenta atrás de cinco segundos y empieza la oleada 1", "%s %s" % [t, heard])
	check(waves.game.wave == 1 and waves.remaining() == WaveConfig.total(1), "Inicio: la oleada 1 pide sus zombis")


func test_rests() -> void:
	waves.begin(2)
	await _until(func() -> bool: return director.alive() > 0, 12.0)
	director.queue.clear()
	_kill_all()
	var t := await _until(func() -> bool: return waves.game.state == "rest", 3.0)
	check(t >= 0.0 and absf(waves.left - WaveConfig.rest(2)) < 0.2, "Descanso: empieza al caer el último zombi y dura lo configurado", str(waves.left))
	var saw := 0
	for i in 300:
		await get_tree().physics_frame
		saw = maxi(saw, director.alive())
	check(saw == 0 and waves.game.wave == 2, "Descanso: no aparece ningún zombi")
	check(player.global_position.distance_to(level.player_start) < 3.0, "Descanso: el jugador sigue donde estaba")
	waves.left = 0.05
	await _frames(6)
	check(waves.game.state == "wave" and waves.game.wave == 3, "Descanso: al acabar llega la siguiente")


## Las diez seguidas: composición exacta, máximo a la vez, lados distintos y final.
func test_all_waves() -> void:
	var made := {}
	var most := [0]
	var where := {}
	var count := func(z: Zombie) -> void:
		var id := ""
		for k: String in ZombieTypes.TYPES:
			if ZombieTypes.TYPES[k]["script"] == z.get_script().resource_path:
				id = k
		made[id] = int(made.get(id, 0)) + 1
		where[ZombieWaves.side_of(z.global_position)] = true
	director.spawned.connect(count)
	var bad := []
	var fronts := []
	for n in range(1, 11):
		waves.left = 0.0
		await _until(func() -> bool: return waves.game.state == "wave", 1.0)
		made.clear()
		where.clear()
		most[0] = 0
		var limit := 0
		while waves.game.state == "wave" and limit < 9000:
			limit += 1
			await get_tree().physics_frame
			most[0] = maxi(most[0], director.alive())
			if limit % 45 == 0 and (director.alive() >= director.max_alive or director.queue.is_empty()):
				_kill_all()
		if made != WaveConfig.zombies(n):
			bad.append("oleada %d: %s" % [n, made])
		if most[0] > int(WaveConfig.wave(n)["alive"]):
			bad.append("oleada %d: %d a la vez" % [n, most[0]])
		if where.size() < mini(int(WaveConfig.wave(n)["fronts"]), 3) - (1 if n > 1 else 0):
			bad.append("oleada %d: solo %d lados" % [n, where.size()])
		fronts.append(where.size())
	director.spawned.disconnect(count)
	check(bad.is_empty(), "Diez oleadas: salen exactamente los zombis previstos, sin pasar del máximo a la vez", "; ".join(bad))
	print("      lados usados: ", fronts)
	check(fronts[0] == 1 and fronts[9] >= 3, "Diez oleadas: al final llegan por casi todos los lados", str(fronts))
	check(waves.game.state == "rescue" and waves.game.result == "" and game.rescue.stage == Rescue.RADIO and not get_tree().paused,
		"Diez oleadas: al terminar empieza el rescate, todavía sin victoria", waves.game.state)
	waves.game.finish("abandoned")
	ZombieSave.record(waves.game)
	ZombieSave.reload()
	check(ZombieSave.stats()["best_wave"] == 10 and ZombieSave.stats()["wins"] == 0, "Diez oleadas: se guardan en las estadísticas")


func test_spawns() -> void:
	waves.begin(1)
	check(waves.sides.size() == 1 and director.points == waves.points_of(waves.sides) and not director.points.is_empty(), "Apariciones: la primera llega por un lado", str(waves.sides))
	waves.begin(10)
	check(waves.sides.size() == 4 and director.points.size() == 11, "Apariciones: la última, por los cuatro", str(director.points))
	waves.begin(3)
	director.points = [99] as Array[int]      # como si el jugador los tapara todos
	var t := await _until(func() -> bool: return director.alive() > 0, 12.0)
	check(t > WaveConfig.SPAWN_PATIENCE - 0.5, "Apariciones: si los puntos elegidos no valen, al rato se usan los demás", str(t))


func test_nudge() -> void:
	waves.begin(1)
	director.queue.clear()
	director.hunt = false
	var z := director.spawn("normal", Vector3(-57, 0, 8))
	director.hunt = true
	z.target = null
	z.last_seen_pos = Vector3.ZERO
	z.state = Zombie.State.IDLE
	var from := z.global_position
	var t := await _until(func() -> bool: return z.global_position.distance_to(from) > 8.0, 25.0)
	check(t >= 0.0, "Presión: un zombi que ha perdido el rastro vuelve a ir hacia la casa", str(z.global_position))
	z.set_physics_process(false)
	z.target = null
	_put_player(Vector3(6, 0, 40), Vector3(6, 1, 80))
	z.global_position = Vector3(30, 0, -40)
	from = z.global_position
	t = await _until(func() -> bool: return z.global_position.distance_to(from) > 8.0, WaveConfig.STUCK_TIME + 12.0)
	check(t >= WaveConfig.STUCK_TIME - 6.0, "Presión: uno atascado lejos y sin ser visto se recoloca en otro punto", str(t))


# ------------------------------------------------------------------ derrota y jugador abatido

func test_defeat() -> void:
	waves.begin(4)
	refuge.protect(false)
	var before: int = ZombieSave.stats()["games"]
	refuge.civilians[2].take_damage(9999.0, Vector3.ZERO)
	await _frames(130)
	check(waves.game.result == "civilian_died" and get_tree().paused and refuge.defeat_screen.title.text == "MISIÓN FRACASADA", "Derrota: con un civil muerto se acaba la partida")
	check(ZombieSave.stats()["games"] == before + 1 and ZombieSave.last_match().result == "civilian_died" and ZombieSave.last_match().wave == 4, "Derrota: queda apuntada con su oleada")
	refuge.defeat_screen.retry.emit()
	await _frames(5)
	check(waves.game.state == "preparing" and refuge.civilians.all(func(c: Civilian) -> bool: return c.alive) and not get_tree().paused
		and ZombieSave.stats()["games"] == before + 1, "Derrota: REINTENTAR empieza de cero y no la cuenta dos veces")


## Un compañero de mentira, como el que añadirá el multijugador.
func _friend(at: Vector3) -> PlayerDown:
	var f := Player.new()
	add_child(f)
	f.global_position = at + Vector3(0, 0.05, 0)
	f.invulnerable = true
	return game.squad.add(f)


func _bye(m: PlayerDown) -> void:
	game.squad.members.erase(m)
	m.player.queue_free()


func _fall() -> void:
	player.invulnerable = false
	player.take_damage(9999.0, player.global_position + Vector3(1, 0, 0))


func test_down() -> void:
	waves.begin(1)
	director.queue.clear()
	var z := director.spawn("normal", player.global_position + Vector3(0, 0, -9))
	z.face(Vector3.BACK, TAU)
	z.hear(player.global_position)
	await _until(func() -> bool: return z.target == player, 4.0)
	check(z.target == player, "Abatido: antes de caer, el zombi va a por el jugador")
	var deaths := player.deaths
	var at := player.global_position
	var mate := _friend(level.rooms["salón"])
	_fall()
	await _frames(40)
	var d: PlayerDown = game.down
	check(d.down and player.health == 0.0 and player.deaths == deaths and player.global_position.distance_to(at) < 1.0, "Abatido: se queda en el suelo, sin reaparecer")
	check(player.camera.position.y < 0.6 and absf(d.left - 60.0) < 1.5, "Abatido: la cámara baja y corren 60 segundos", "%s %s" % [player.camera.position.y, d.left])
	var shots: int = player.weapons.shots_fired
	var gun: int = player.weapons.current
	player.weapons.trigger_down()
	player.weapons.trigger_up()
	player.weapons.select((gun + 1) % player.weapons.count())
	var s := Vector2(get_tree().root.size)
	game.hud.router.handle_touch(3, s * Vector2(0.16, 0.75), true)
	game.hud.router.handle_drag(3, s * Vector2(0.16, 0.55), Vector2(0, -100))
	await _frames(30)
	check(player.weapons.shots_fired == shots and player.weapons.current == gun, "Abatido: no puede disparar ni cambiar de arma")
	check(player.global_position.distance_to(at) < 1.0, "Abatido: el joystick no lo mueve")
	game.hud.router.handle_touch(3, s * Vector2(0.16, 0.55), false)
	var yaw := player.yaw
	game.hud.router.handle_touch(4, s * Vector2(0.7, 0.4), true)
	game.hud.router.handle_drag(4, s * Vector2(0.8, 0.4), Vector2(160, 0))
	game.hud.router.handle_touch(4, s * Vector2(0.8, 0.4), false)
	check(absf(player.yaw - yaw) > 0.05, "Abatido: sí puede mirar alrededor")
	check(await _until(func() -> bool: return z.target != player, 6.0) >= 0.0, "Abatido: los zombis lo dejan")
	_bye(mate)


func test_revive() -> void:
	waves.begin(1)
	director.queue.clear()
	director.spawn("normal", Vector3(-57, 0, 8))
	var mate := _friend(player.global_position + Vector3(0, 0, 1.6))
	var friend := mate.player
	_fall()
	await _frames(20)
	var d: PlayerDown = game.down
	check(d.is_in_group("refuge_interact") and d.interact_options(player).is_empty() and d.interact_options(friend).size() == 1, "Reanimar: solo se le ofrece a otro jugador")
	# El mismo botón INTERACTUAR, manejado por el compañero.
	var button := RefugeInteraction.new()
	var hands := HammerHands.new()
	friend.camera.add_child(hands)
	hands.setup(friend)
	button.setup(friend, hands)
	add_child(button)
	friend.yaw = 0.0
	friend.pitch = -0.6
	friend.add_look(0, 0)
	await _frames(3)
	button.refresh()
	check(button.focus == d, "Reanimar: al acercarse le sale el botón", str(button.focus))
	friend.global_position += Vector3(0, 0, 4)
	button.refresh()
	check(button.focus != d, "Reanimar: de lejos no")
	button.focus = d
	button.choose(d.interact_options(friend)[0])
	await _frames(2)
	check(not d.down and is_equal_approx(player.health, player.health_max * ZombieRules.REVIVE_HEALTH) and not player.weapons.locked and player.arms.visible, "Reanimar: vuelve a estar de pie con parte de la vida")
	check(is_equal_approx(player.camera.position.y, Player.EYE_STAND) and game.hud.router.controls.size() > 5 and game.hud.jump_button.visible, "Reanimar: recupera la cámara y todos los controles")
	player.weapons.trigger_down()
	player.weapons.trigger_up()
	check(player.weapons.shots_fired > 0, "Reanimar: puede volver a disparar")
	button.queue_free()
	_bye(mate)
	await _frames(3)


## Jugando solo no hay quien reanime: caer es perder.
func test_bleed_out() -> void:
	waves.begin(1)
	director.queue.clear()
	director.spawn("normal", Vector3(-57, 0, 8))
	var games: int = ZombieSave.stats()["games"]
	_fall()
	var d: PlayerDown = game.down
	check(waves.game.state == "finished" and waves.game.result == "players_died", "Solo: al caer no queda nadie que reanime y se pierde")
	var t := await _until(func() -> bool: return get_tree().paused, 4.0)
	check(t > 1.0 and t < 2.5 and refuge.defeat_screen.title.text == "MISIÓN FRACASADA", "Solo: tras un momento sale la pantalla de derrota", str(t))
	refuge.defeat_screen.retry.emit()
	await _frames(5)
	check(ZombieSave.stats()["games"] == games + 1 and ZombieSave.last_match().result == "players_died" and not d.down and not d.dead and player.health == player.health_max
		and not player.weapons.locked and waves.game.state == "preparing", "Solo: cuenta como una sola partida y se puede empezar otra")


func test_regen() -> void:
	waves.begin(1)
	director.queue.clear()
	director.spawn("normal", Vector3(-57, 0, 8))
	player.invulnerable = false
	player.take_damage(40.0, Vector3.ZERO)
	player.invulnerable = true
	var h := player.health
	await _frames(60 * 12)
	check(player.health == h and h < player.health_max, "Vida: en Zombis no se recupera sola", "%s -> %s" % [h, player.health])
	var other := Player.new()
	add_child(other)
	other.global_position = Vector3(6, 0.1, 44)
	other.take_damage(40.0, Vector3.ZERO)
	h = other.health
	await _frames(60 * 12)
	check(other.health > h and other.health_regen and not other.down_handler.is_valid(), "Vida: el jugador de la campaña la recupera como siempre", "%s -> %s" % [h, other.health])
	var deaths := other.deaths
	other.take_damage(9999.0, Vector3.ZERO)
	check(other.deaths == deaths + 1 and other.health == other.health_max, "Vida: y al morir reaparece como siempre")
	other.queue_free()
	await _frames(3)


# ------------------------------------------------------------------ noche y luces

func test_night() -> void:
	check(NightConfig.dusk_for(1) == 0.0 and NightConfig.dusk_for(2) == 0.0 and NightConfig.dusk_for(3) > 0.0 and NightConfig.dusk_for(10) == 1.0, "Noche: las dos primeras oleadas son de día y se llega a la noche cerrada")
	var day: float = night.env.ambient_light_energy
	var sun: float = night.sun.light_energy
	for n in [1, 2]:
		waves.begin(n)
		await _frames(60)
	check(night.dusk == 0.0 and night.env.ambient_light_energy == day and night.sun.light_energy == sun, "Noche: en la oleada 2 la luz no ha cambiado")
	waves.begin(3)
	check(night.goal == NightConfig.dusk_for(3), "Noche: la oleada 3 inicia el atardecer")
	var jump := 0.0
	var last := _brightness()
	var rot := night.sun.rotation_degrees
	night.goal = 1.0
	Engine.time_scale = 4.0
	while night.dusk < 1.0:
		await get_tree().process_frame
		var now := _brightness()
		jump = maxf(jump, absf(now - last))
		last = now
	Engine.time_scale = 1.0
	check(jump < 0.03, "Noche: la luz baja sin ningún salto", "%.4f" % jump)
	check(_brightness() < 0.45 * (day + sun * 0.5) and night.env.ambient_light_energy > 0.2, "Noche: queda oscuro, pero con luz suficiente para reconocer el sitio")
	check(1.0 / NightConfig.SPEED > 120.0, "Noche: del día a la noche cerrada pasan más de dos minutos aunque se fuerce")
	check(rot != NightConfig.MOON_ROT, "Noche: las sombras cambian de dirección")


func _brightness() -> float:
	return night.env.ambient_light_energy * night.env.ambient_light_color.get_luminance() + night.sun.light_energy * night.sun.light_color.get_luminance() * 0.5


func test_moon() -> void:
	night.jump_to(0.5)
	check(night.sun.rotation_degrees.x > -15.0 and night.sun.light_color.b < 0.3, "Atardecer: el sol está bajo y naranja")
	night.jump_to(1.0)
	var dir: Vector3 = night.sky.get_shader_parameter("moon_dir")
	check(dir.distance_to(night.sun.global_basis.z) < 0.001 and dir.y > 0.3, "Luna: está en el cielo justo de donde viene su luz")
	check(night.sun.light_color.b > night.sun.light_color.r and night.sun.light_energy > 0.2 and night.sun.light_energy < 0.8 and float(night.sky.get_shader_parameter("night")) == 1.0,
		"Luna: luz azulada y suave")
	check(level.get_children().filter(func(n: Node) -> bool: return n is DirectionalLight3D).size() == 1, "Luna: una sola luz con sombras, la misma que el sol")


func test_lamps() -> void:
	check(level.night_lights.filter(func(l: Dictionary) -> bool: return l["kind"] == 0).size() == 10 and level.night_level(0) == 0.0, "Farolas: hay diez y de día están apagadas")
	night.dusk = NightConfig.LAMPS_AT - 0.002
	night.goal = 1.0
	await _frames(12)
	check(level.night_level(0) == 0.0, "Farolas: siguen apagadas justo antes")
	var t := await _until(func() -> bool: return level.night_level(0) == 1.0, 12.0)
	check(t >= 0.0, "Farolas: se encienden solas al anochecer", str(t))
	var dark := 0
	var lit := 0
	for x in range(-60, 61, 6):
		for z in range(-60, 61, 6):
			var near := false
			for l: Dictionary in level.night_lights:
				var d: Vector3 = Vector3(x, 0, z) - l["pos"]
				near = near or (d.length() < float(NightLights._def(l)["reach"]) * 0.8 and d.normalized().dot(l["dir"]) > float(NightLights._def(l)["cone"]))
			if near:
				lit += 1
			else:
				dark += 1
	check(lit > 30 and dark > lit, "Farolas: hay zonas con luz y otras oscuras", "%d con luz, %d sin ella" % [lit, dark])


func test_spots() -> void:
	check(level.night_lights.filter(func(l: Dictionary) -> bool: return l["kind"] == 1).size() == 6 and level.night_level(1) == 0.0, "Focos: hay seis en la fachada, apagados de día")
	night.jump_to(1.0)
	await _frames(3)
	check(night.spots_on and level.night_level(1) == 1.0, "Focos: al caer la noche se encienden")
	for i in 2:
		var s := level.switches[i]
		var out := -s.global_basis.z
		_put_player(Vector3(s.global_position.x, 0.3 if i == 0 else 0.1, s.global_position.z) + out * 1.3, s.interact_point())
		await _frames(8)
		refuge.interaction.refresh()
		check(refuge.interaction.focus == s, "Interruptor %d: sale INTERACTUAR al acercarse" % (i + 1), str(refuge.interaction.focus))
		refuge.interaction.key(0)
		await _frames(12)
		check(not night.spots_on and level.night_level(1) == 0.0 and level.night_level(0) == 1.0, "Interruptor %d: apaga los focos y no las farolas" % (i + 1))
		refuge.interaction.key(0)
		var t := await _until(func() -> bool: return level.night_level(1) == 1.0, 15.0)      # el parpadeo al encenderse es al azar
		check(night.spots_on and t >= 0.0, "Interruptor %d: los vuelve a encender" % (i + 1))
	_put_player(level.player_start, Vector3(6, 1, 0))
	await _frames(8)
	refuge.interaction.refresh()
	check(refuge.interaction.focus == null and refuge.interaction.pills().is_empty(), "Interruptor: lejos no hay ningún botón en pantalla")


func test_torch() -> void:
	check(not night.torch.visible, "Linterna: de día está apagada")
	night.jump_to(1.0)
	check(night.torch.visible and night.torch.get_parent() == player.camera and not night.torch.shadow_enabled, "Linterna: de noche se enciende, sin sombras que cuesten dibujo")
	player.add_look(1.2, 0.3)
	await _frames(3)
	var aim := -player.camera.global_basis.z
	check((-night.torch.global_basis.z).dot(aim) > 0.999, "Linterna: apunta a donde mira la cámara")
	check(night.torch.spot_angle < 30.0 and night.torch.spot_range < 35.0, "Linterna: haz estrecho y alcance razonable")
	_fall()
	await _frames(12)
	check(not night.torch.visible, "Linterna: abatido se apaga")


func test_civil_light() -> void:
	night.jump_to(0.0)
	await _frames(3)
	check(night._lanterns.values().all(func(n: Node3D) -> bool: return not n.visible), "Civiles: de día llevan el farolillo apagado")
	night.jump_to(1.0)
	await _frames(3)
	var ok := night._lanterns.size() == 4
	for c: Civilian in refuge.civilians:
		var l: Node3D = night._lanterns[c]
		ok = ok and l.visible and l.global_position.distance_to(c.global_position) < 1.5
	check(ok, "Civiles: de noche los cuatro llevan luz")


## El sombreador de la campaña no lleva nada de la noche y el de la granja sí.
func test_night_shader() -> void:
	check(not "night_on" in RegionMats.SHADER and not "night" in LevelBase.SKY_SHADER, "Campaña: sus sombreadores no han cambiado")
	var code := NightLights.shader().code
	check("night_on" in code and code.count("uniform vec4 np[5]") == 1 and code.count("nc[i].rgb") == 1, "Noche: la granja usa su propia copia")
	check(level._mats.size() > 10, "Noche: los trozos cercanos a una luz la reciben", str(level._mats.size()))


# ------------------------------------------------------------------ alambrada

func test_wire() -> void:
	var map := Enemy.nav_map
	var goal := NavigationServer3D.map_get_closest_point(map, Vector3(0, 0.1, 14))
	var bad := []
	for p: Vector3 in level.zombie_spawns:
		var start := NavigationServer3D.map_get_closest_point(map, p)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		var l := 0.0
		for i in range(1, path.size()):
			l += path[i].distance_to(path[i - 1])
		if path.is_empty() or path[-1].distance_to(goal) > 1.0 or l > start.distance_to(goal) * 1.45 or start.distance_to(p) > 1.0:
			bad.append("%s: %.0f m de %.0f" % [p, l, start.distance_to(goal)])
	check(bad.is_empty(), "Alambrada: desde los once puntos se llega a la casa sin grandes rodeos", "; ".join(bad))
	# Un tramo entero no se atraviesa y uno roto sí.
	_put_player(Vector3(9.3, 0, -44.5), Vector3(9.3, 1, -60))
	player.move_input = Vector2(0, 1)
	await _frames(50)
	check(player.global_position.z > -47.5, "Alambrada: un tramo entero corta el paso andando", str(player.global_position))
	_put_player(Vector3(8 + 30.0 / 12 * 3.5, 0, -44.0), Vector3(8 + 30.0 / 12 * 3.5, 1, -60))
	player.move_input = Vector2(0, 1)
	await _frames(50)
	check(player.global_position.z < -49.0, "Alambrada: por un hueco se pasa", str(player.global_position))
	player.move_input = Vector2.ZERO
	_put_player(level.rooms["salón"], Vector3(0, 1, 0))      # si no, el zombi iría a por él
	await _frames(2)
	director.hunt = false
	var z := director.spawn("normal", Vector3(24, 0, -57))
	z.hear(Vector3(1, 0.1, -12))
	var t := await _until(func() -> bool: return z.global_position.z > -30.0, 30.0)
	check(t >= 0.0, "Alambrada: un zombi del norte la rodea y sigue", str(z.global_position))


# ------------------------------------------------------------------ interfaz y salida

func test_hud() -> void:
	var h: MatchHud = game.match_hud
	check(h.status()[0] == "PREPÁRATE" and "Oleada 1 en 0:" in h.status()[1], "Interfaz: preparación con cuenta atrás", str(h.status()))
	waves.begin(3)
	check(h.status()[0] == "OLEADA 3/10" and h.status()[1] == "Quedan %d zombis" % WaveConfig.total(3) and h.notice == "OLEADA 3", "Interfaz: oleada, enemigos y aviso de inicio", str(h.status()))
	director.queue.clear()
	director.spawn("normal", Vector3(-57, 0, 8))
	await _frames(2)
	check(h.status()[1] == "Queda 1 zombi", "Interfaz: cuenta los que quedan", str(h.status()))
	_kill_all()
	await _until(func() -> bool: return waves.game.state == "rest", 3.0)
	check(h.status()[0] == "DESCANSO" and "Oleada 4 en" in h.status()[1] and h.notice == "OLEADA 3 SUPERADA", "Interfaz: aviso de final y tiempo hasta la siguiente", str(h.status()))
	h.reset()
	director.hunt = false
	var c := refuge.civilians[0]
	director.spawn("normal", c.global_position + Vector3(0, 0, 3))
	var t := await _until(func() -> bool: return "EN PELIGRO" in h.notice, 4.0)
	check(t >= 0.0 and "MARTA" in h.notice, "Interfaz: avisa de qué civil está en peligro", h.notice)
	check(h.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Interfaz: no quita toques a los controles")


func test_leave() -> void:
	var games: int = ZombieSave.stats()["games"]
	game.restart()
	check(ZombieSave.stats()["games"] == games, "Salir: reiniciar durante la preparación no cuenta como partida")
	waves.begin(2)
	night.jump_to(1.0)
	await _frames(20)
	game.restart()
	await _frames(3)
	check(ZombieSave.stats()["games"] == games + 1 and ZombieSave.last_match().result == "abandoned", "Salir: dejarla a medias cuenta como abandonada")
	check(waves.game.wave == 0 and night.dusk == 0.0 and director.alive() == 0 and level.night_level(0) == 0.0, "Salir: la nueva empieza de día y sin zombis")
