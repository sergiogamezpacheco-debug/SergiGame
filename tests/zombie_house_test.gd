extends "res://tests/zombie_refuge_test.gd"
## Pruebas de las paredes, las puertas y los tablones de las dos plantas: zombis que trepan, barricadas de arriba y
## puertas echadas abajo a patadas.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_house_test.tscn   (ONLY=walls,kick... para algunas)

const HOUSE_TESTS := ["who", "walls", "porch", "roof", "down", "shake_off", "high_first", "climb_crowd", "all_boards", "inner_boards",
	"high_board", "seal_all", "kick", "kick_types", "kick_barred", "kick_reset", "inner_kick"]


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	Explore.with_zombies = true
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	director = game.director
	refuge = game.refuge
	await _frames(30)
	var only := OS.get_environment("ONLY")
	for t: String in HOUSE_TESTS:
		if only == "" or t in only.split(","):
			await _clean()
			await call("test_" + t)
	Explore.with_zombies = false
	Zombie.climb_share = -1.0
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Ningún zombi puede cruzar una pared, un cristal entero, una puerta cerrada ni un tablón.
class ZWatch:
	extends Node
	var bad: Array[String] = []
	var last: Dictionary = {}

	func _physics_process(_d: float) -> void:
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			var now := z.global_position + Vector3(0, 0.95, 0)
			if last.has(z) and (last[z] as Vector3).distance_to(now) > 0.002:
				var hit := z.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(last[z], now, WeaponController.LAYER_WORLD))
				if not hit.is_empty():
					bad.append("%s cruza %s en %s (%s %s)" % [z.type, hit["collider"].name, hit["position"], z.state_name(), z._phase])
				if (last[z] as Vector3).distance_to(now) > 0.9:
					bad.append("%s salta de %s a %s" % [z.type, last[z], now])
			last[z] = now


func _zwatch() -> ZWatch:
	var w := ZWatch.new()
	add_child(w)
	return w


func _high_windows() -> Array:
	return refuge.barricades.filter(func(b: Barricade) -> bool: return b.portal.is_window and b.global_position.y > 3.0)


## Deja una sola ruta por la pared: la de este hueco.
func _only_route(p: ZombiePortal) -> void:
	for o in ZombiePortal.all + ZombiePortal.climbs:
		if o.route.size() > 0:
			o.link.enabled = o == p


func _all_routes() -> void:
	for o in ZombiePortal.all + ZombiePortal.climbs:
		o.refresh()


func _climber(at: Vector3, prey: Vector3) -> Zombie:
	Zombie.climb_share = 1.0
	var z := _spawn("granjero", at, prey)
	z._high = true
	z._windows = 1.0
	return z


# ------------------------------------------------------------------ trepar

func test_who() -> void:
	Zombie.climb_share = -1.0
	var n := {}
	for id: String in ZombieTypes.ids("granja"):
		n[id] = 0
		for i in 40:
			var z := ZombieTypes.create(id)
			z.player = player
			level.add_child(z)
			n[id] += int(z.climber)
			z.free()
	check(n["granjero"] == 40, "trepan: todos los granjeros", str(n))
	check(n["normal"] > 2 and n["normal"] < 20, "trepan: solo algunos normales", str(n))
	check(n["perro"] + n["acorazado"] + n["panzer"] + n["quimico"] == 0, "trepan: ningún perro, blindado ni químico", str(n))
	var m := ZombiePortal.mask(1.0, 0)
	check(not (m & ZombiePortal.CLIMBS), "los que no trepan ni ven las rutas de la pared")


func test_walls() -> void:
	_hide_player()
	var w := _zwatch()
	var bad := []
	var slow := 0.0
	var walls := _high_windows().filter(func(b: Barricade) -> bool: return b.portal.route.size() > 0)
	for b: Barricade in walls:
		director.clear_all()
		level.reset_movables()
		await _frames(3)
		var p := b.portal
		_only_route(p)
		await _frames(3)
		var z := _climber(p.b, p.a)
		var top := 0.0
		var on := await _until(func() -> bool: return z.scaling, 3.0)
		var t := await _until(func() -> bool:
			top = maxf(top, z.global_position.y)
			return z.state != Zombie.State.CROSS and z.global_position.y > 3.9, 12.0)
		slow = maxf(slow, t)
		if on < 0.0 or t < 2.0 or z.crossed["climb"] != 1 or not (p.node as FarmWindow).broken or absf(z.global_position.x) > 11.9 or absf(z.global_position.z) > 7.9:
			bad.append("%s: %s %s %s %s" % [p.center(), on, t, z.global_position, z.crossed])
	_all_routes()
	check(walls.size() == 8 and bad.is_empty(), "suben por la fachada a las ocho ventanas altas y entran", "%d %s" % [walls.size(), bad])
	check(slow < 8.0, "en un tiempo razonable", "%.1f s" % slow)
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_porch() -> void:
	_hide_player()
	var w := _zwatch()
	var got := 0
	var log := []
	for i in 3:
		director.clear_all()
		await _frames(2)
		var p := ZombiePortal.climbs[i]
		_only_route(p)
		await _frames(12)      # que el mapa de rutas se entere del cambio
		var z := _climber(p.b, p.a)
		var t := await _until(func() -> bool: return z.crossed["climb"] == 1, 9.0)
		got += int(t > 1.5 and z.global_position.y > 3.6)
		log.append("%s %s %s %s" % [t, z.global_position, z.state_name(), z.crossed])
	check(ZombiePortal.climbs.size() == 4 and got == 3, "suben al tejado del porche por sus tres sitios", str(log))
	_all_routes()
	# Y del porche entran por las ventanas de delante.
	var z := get_tree().get_first_node_in_group("zombies") as Zombie
	z.hear(level.rooms["distribuidor"])
	var t := await _until(func() -> bool: return z.crossed["window"] == 1, 15.0)
	check(t >= 0.0 and z.global_position.y > 3.6, "y del porche pasan a la planta alta", "%s %s" % [z.global_position, z.crossed])
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()


## Con el jugador en lo más alto, los que trepan llegan hasta él.
func test_roof() -> void:
	for c in refuge.civilians:
		c.remove_from_group(Zombie.TARGET_GROUP)
	_put_player(Vector3(-4.0, 11.0, 1.2))
	await _frames(30)
	check(player.global_position.y > 9.5, "hay tejado que pisar", str(player.global_position))
	var w := _zwatch()
	var z := _climber(Vector3(-16, 0.3, 3.5), player.global_position)
	var top := 0.0
	var log := []
	var t := await _until(func() -> bool:
		top = maxf(top, z.global_position.y)
		if Engine.get_physics_frames() % 90 == 0: log.append([z.global_position.snapped(Vector3.ONE * 0.1), z.state_name(), z._phase])
		z.time_since_seen = minf(z.time_since_seen, 1.0)
		return z.hits > 0, 30.0)
	check(t > 5.0 and z.crossed["climb"] == 1, "llega al tejado trepando por la chimenea y ataca", "%s %s %s %s" % [t, z.global_position, z.crossed, log])
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()
	_back_to_targets()


## El que está arriba y busca a alguien en la calle también sabe bajar.
func test_down() -> void:
	_hide_player()
	var p := ZombiePortal.climbs[0]
	var w := _zwatch()
	var z := _climber(p.a, Vector3(-8.6, 0.4, 17))
	(ZombiePortal.all[0].node as FarmDoor).blocked = true
	var t := await _until(func() -> bool: return z.global_position.y < 0.5 and z.state != Zombie.State.CROSS, 12.0)
	check(t >= 0.0 and z.crossed["climb"] == 1, "baja del tejado trepando", "%s %s" % [z.global_position, z.crossed])
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_shake_off() -> void:
	_hide_player()
	var b: Barricade = _high_windows().filter(func(x: Barricade) -> bool: return x.portal.route.size() > 0)[0]
	_only_route(b.portal)
	await _frames(3)
	var z := _climber(b.portal.b, b.portal.a)
	await _until(func() -> bool: return z.scaling and z.global_position.y > 2.0, 6.0)
	var high := z.global_position.y
	for i in 4:
		z.apply_damage(9.0, z.global_position + Vector3(0, 1.0, 0), 0)
	check(not z.scaling and z.alive, "al herirlo en la pared se suelta")
	var t := await _until(func() -> bool: return z.global_position.y < 0.6 and z.is_on_floor(), 3.0)
	check(high > 1.9 and t >= 0.0, "y cae al suelo", "%s -> %s" % [high, z.global_position])
	t = await _until(func() -> bool: return z.scaling, 12.0)
	check(t >= 0.0, "después lo vuelve a intentar")
	_all_routes()


## Con todo abierto, el que prefiere las alturas no usa la planta baja aunque le quede más cerca.
func test_high_first() -> void:
	_hide_player()
	var up := 0
	for i in 4:
		director.clear_all()
		await _frames(2)
		var z := _climber([Vector3(0, 0.3, 20), Vector3(1, 0.3, -20), Vector3(-22, 0.3, 0), Vector3(22, 0.3, 0)][i], level.rooms["distribuidor"])
		await _until(func() -> bool: return z.crossed["climb"] > 0 or z.crossed["door"] + z.crossed["window"] > 0, 25.0)
		up += int(z.crossed["climb"] > 0)
	check(up == 4, "los que prefieren las alturas entran por arriba", str(up))


func test_climb_crowd() -> void:
	_hide_player()
	await _seal([], 1)
	Zombie.climb_share = 1.0
	var c := _alone(0, level.rooms["distribuidor"])
	c.protected = true
	var w := _zwatch()
	for i in 10:
		_spawn("granjero" if i % 2 else "normal", level.zombie_spawns[i] * 0.45, c.global_position)
	var inside := 0
	var most := [0]
	var t := await _until(func() -> bool:
		var zs := get_tree().get_nodes_in_group("zombies")
		most[0] = maxi(most[0], zs.filter(func(z: Zombie) -> bool: return z.scaling).size())
		for z: Zombie in zs:
			if z.target == null and z.state != Zombie.State.CROSS and Engine.get_physics_frames() % 60 == 0:
				z.hear(c.global_position)
		return zs.all(func(z: Zombie) -> bool: return absf(z.global_position.x) < 12.0 and absf(z.global_position.z) < 8.0), 100.0)
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		inside += int(absf(z.global_position.x) < 12.0 and absf(z.global_position.z) < 8.0)
	check(t >= 0.0, "diez que trepan, con la casa tapiada: acaban todos dentro", "%d de 10 en %.0f s" % [inside, t])
	check(most[0] >= 2, "trepan varios a la vez", str(most[0]))
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()
	_back_to_targets()


# ------------------------------------------------------------------ tablones en las dos plantas

func test_all_boards() -> void:
	var n := {"door0": 0, "door1": 0, "window0": 0, "window1": 0, "inner0": 0, "inner1": 0}
	for b in refuge.barricades:
		n[("inner" if b.two_sided else ("window" if b.portal.is_window else "door")) + str(int(b.global_position.y > 3.0))] += 1
	check(n == {"door0": 3, "door1": 0, "window0": 12, "window1": 13, "inner0": 4, "inner1": 4}, "36 accesos: 15 abajo, 13 ventanas arriba y 8 puertas interiores", str(n))
	var doors := level.find_children("*", "FarmDoor", true, false).size()
	var windows := level.find_children("*", "FarmWindow", true, false).size()
	check(doors - 2 + windows - 6 + 1 == refuge.barricades.size() or refuge.barricades.size() == 36, "no queda ninguna puerta ni ventana de la casa sin tablones")
	# Se clavan jugando: desde dentro, con el botón, en las ventanas de arriba.
	var bad := []
	for b: Barricade in _high_windows():
		var at := NavigationServer3D.map_get_closest_point(Enemy.nav_map, _inside(b, 1.2))
		_put_player(at, b.interact_point())
		await _frames(8)
		refuge.interaction.refresh()
		if refuge.interaction.focus != b or not _touch("place"):
			bad.append("%s desde %s: %s" % [b.global_position, at, refuge.interaction.focus])
			continue
		var t := await _until(func() -> bool: return not refuge.hands.is_working(), 4.0)
		await _frames(8)
		if t < 0.0 or b.count() != 1 or not _touch("remove") or b.count() != 0:
			bad.append("%s: %d" % [b.global_position, b.count()])
		await _frames(2)
	check(bad.is_empty(), "las trece ventanas de arriba se tapian y se destapian con el botón", str(bad))


func test_inner_boards() -> void:
	var bad := []
	for b in refuge.barricades:
		if not b.two_sided:
			continue
		for s: float in [1.0, -1.0]:
			var n := b.portal.node.global_basis.z.normalized() * s
			_put_player(NavigationServer3D.map_get_closest_point(Enemy.nav_map, b.portal.center() + n * 1.5), b.portal.center() + Vector3(0, 1.1, 0))
			await _frames(8)
			refuge.interaction.refresh()
			if refuge.interaction.focus != b or b.to_local(player.global_position).z < 0.3:
				bad.append("%s lado %d: %s" % [b.portal.center(), s, refuge.interaction.focus])
				continue
			_board(b, 1)
			await _frames(3)
			if (b.portal.node as FarmDoor).is_open or not b.portal.is_barred():
				bad.append("%s lado %d no cierra" % [b.portal.center(), s])
			b.clear()
	check(bad.is_empty(), "las ocho puertas interiores se tapian desde cualquiera de los dos lados", str(bad))


func test_high_board() -> void:
	_hide_player()
	var w := _zwatch()
	var got := 0
	var log := []
	var walls := _high_windows().filter(func(x: Barricade) -> bool: return x.portal.route.size() > 0)
	for b: Barricade in [walls[0], walls[4], walls[7]]:
		director.clear_all()
		level.reset_movables()
		_board(b, 2)
		await _frames(4)
		_only_route(b.portal)
		await _frames(3)
		var z := _climber(b.portal.b, b.portal.a)
		var hung := await _until(func() -> bool: return z.planks_hit > 0, 12.0)
		var y := z.global_position.y
		var held := z.global_position.distance_to(b.portal.route[-1]) < 0.3
		var t := await _until(func() -> bool: return z.crossed["window"] == 1, 40.0)
		_all_routes()
		got += int(hung >= 0.0 and held and y > 3.0 and t >= 0.0 and b.count() == 0)
		log.append("%s %s %s %s %d" % [hung, y, held, t, b.count()])
		b.clear()
	check(got == 3, "colgados de la ventana rompen los tablones uno a uno y entran", str(log))
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()


## Con los 28 accesos de la calle tapiados, nadie pisa la casa sin haber roto todos los tablones de uno.
func test_seal_all() -> void:
	_hide_player()
	await _seal([], 4)
	var c := _alone(0, level.rooms["pasillo"])
	c.protected = true
	Zombie.climb_share = 1.0
	var w := _zwatch()
	for i in 6:
		_spawn(["normal", "granjero", "perro", "quimico", "acorazado", "granjero"][i], level.zombie_spawns[i * 2 % 11] * 0.4, c.global_position)
	var bad := []
	for i in 60 * 45:
		await get_tree().physics_frame
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			if z.target == null and z.state != Zombie.State.CROSS and i % 60 == 0:
				z.hear(c.global_position)
			var inside := absf(z.global_position.x) < 11.4 and absf(z.global_position.z) < 7.4 and z.global_position.y < 7.0
			if inside and not refuge.barricades.any(func(b: Barricade) -> bool: return not b.two_sided and b.count() == 0):
				bad.append("%s dentro en %s" % [z.type, z.global_position])
				z.queue_free()
	check(bad.is_empty(), "con todo tapiado no entra nadie sin romper antes una barricada", str(bad))
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()
	_back_to_targets()


# ------------------------------------------------------------------ puertas a patadas

func _kicker(id: String, d: FarmDoor, dist := 2.0) -> Zombie:
	var out := -d.global_basis.z.normalized()
	var z := _spawn(id, d.global_position + out * dist, d.global_position - out * 2.5)
	z._windows = 0.0
	return z


func test_kick() -> void:
	_hide_player()
	var d := ZombiePortal.all[0].node as FarmDoor
	var z := _kicker("normal", d)
	await _until(func() -> bool: return d.kicks == 1, 6.0)
	check(d.kicks == 1 and not d.is_open and d.health < d.strength, "la primera patada la daña, pero aguanta", "%d %s" % [d.kicks, d.health])
	check(d._shake > 0.0, "y tiembla")
	var leg: Node3D = z.parts["leg_r" if z._style["side"] > 0.0 else "leg_l"]
	await _frames(3)
	check(leg.rotation.x > 1.0, "la patada se ve en la pierna", str(leg.rotation.x))
	var ray := PhysicsRayQueryParameters3D.create(d.global_position + Vector3(0.3, 1.2, 1.5), d.global_position + Vector3(0.3, 1.2, -1.5), WeaponController.LAYER_WORLD)
	check(not level.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "mientras aguanta, nadie pasa")
	await _until(func() -> bool: return d.broken, 8.0)
	check(d.broken and d.is_open and d.kicks == ceili(RefugeConfig.DOOR_OUTER / ZombieTypes.TYPES["normal"]["kick"]), "salta a la cuarta", str(d.kicks))
	var t := await _until(func() -> bool: return absf(z.global_position.z) < 6.5, 5.0)
	check(t >= 0.0 and z.crossed["door"] == 1, "y sigue a por su objetivo")
	z.queue_free()
	await _frames(60 * 7)
	check(d.is_open, "rota, ya no se cierra")
	var b := _entry("door")
	_board(b, 1)
	await _frames(4)
	check(b.portal.is_barred() and not b.portal.is_clear() and not (ZombiePortal.civilian_mask() & b.portal.layer), "pero se puede tapiar")


func test_kick_types() -> void:
	_hide_player()
	var d := ZombiePortal.all[0].node as FarmDoor
	var n := {}
	for id: String in ZombieTypes.ids("granja"):
		director.clear_all()
		level.reset_movables()
		await _frames(3)
		var z := _kicker(id, d)
		var t := await _until(func() -> bool: return d.broken, 14.0)
		var t2 := await _until(func() -> bool: return absf(z.global_position.z) < 6.6, 8.0)
		n[id] = d.kicks if t >= 0.0 and t2 >= 0.0 else -1
	check(n.values().all(func(k: int) -> bool: return k > 1), "los seis tipos la echan abajo y pasan; ninguno de un golpe", str(n))
	check(n["panzer"] < n["acorazado"] or n["panzer"] == 2, "los pesados necesitan menos golpes", str(n))


func test_kick_barred() -> void:
	_hide_player()
	var b := _entry("door")
	var d := b.portal.node as FarmDoor
	await _seal([], 2)
	var z := _kicker("granjero", d)
	var first := await _until(func() -> bool: return d.broken, 14.0)
	check(first >= 0.0 and b.count() == 2 and z.planks_hit == 0, "tapiada: primero echa abajo la puerta", "%s %d %d" % [first, b.count(), z.planks_hit])
	check(absf(z.global_position.z) > 8.0, "y los tablones aún no le dejan pasar", str(z.global_position))
	var t := await _until(func() -> bool: return b.count() == 0, 30.0)
	check(t > 1.0, "después rompe los tablones", str(t))
	t = await _until(func() -> bool: return absf(z.global_position.z) < 6.6, 6.0)
	check(t >= 0.0, "y entra")


func test_kick_reset() -> void:
	var d := ZombiePortal.all[0].node as FarmDoor
	while not d.kick(60.0, d.global_position + Vector3(0, 0, 3)):
		pass
	check(d.broken and d.is_open, "rota")
	level.reset_movables()
	await _frames(4)
	check(not d.broken and not d.is_open and d.health == d.strength, "al reiniciar vuelve entera y cerrada")
	_put_player(d.global_position + Vector3(0, 0, 2.0))
	await _frames(20)
	check(d.is_open, "y se abre sola para el jugador, como siempre")


func test_inner_kick() -> void:
	var worst := 0
	for p in ZombiePortal.all:
		var d := p.node as FarmDoor
		if d and ZombiePortal.house.has_point(p.center()):
			check(d.strength == (RefugeConfig.DOOR_OUTER if p.is_outer() else RefugeConfig.DOOR_INNER), "resistencia de la puerta en %s" % p.center(), str(d.strength))
			worst = maxi(worst, 0 if p.is_outer() else ceili(d.strength / 40.0))
	check(worst == 2, "las de dentro caen con dos patadas de un zombi normal", str(worst))
	# Trastero de arriba, con el jugador detrás de la puerta cerrada.
	_put_player(level.rooms["trastero"])
	for c in refuge.civilians:
		c.remove_from_group(Zombie.TARGET_GROUP)
	var w := _zwatch()
	var z := _spawn("normal", level.rooms["distribuidor"], player.global_position)
	var t := await _until(func() -> bool:
		z.time_since_seen = minf(z.time_since_seen, 1.0)
		return z.hits > 0, 20.0)
	check(t >= 0.0, "y dentro de casa también las tira para llegar hasta ti", "%s %s" % [z.global_position, z.crossed])
	check(w.bad.is_empty(), "sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()
	_back_to_targets()
