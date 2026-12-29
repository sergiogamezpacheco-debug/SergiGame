extends "res://tests/zombie_refuge_test.gd"
## Pruebas de las cajas del ejército: dónde caen, a quién atraen, qué dan y si da tiempo a ir y volver.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_supplies_test.tscn   (ONLY=spots,noise... para algunas)

const SUPPLY_TESTS := ["spots", "drop", "noise", "lured", "open", "lost", "trip", "panel_button", "match"]

var supplies: SupplyDrops


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	await _open(false)
	var only := OS.get_environment("ONLY")
	for t: String in SUPPLY_TESTS:
		if only == "" or t in only.split(","):
			if t != "match":
				await _clean()
				supplies.clear()
			await call("test_" + t)
	Explore.with_zombies = false
	Explore.playing = false
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _open(playing: bool) -> void:
	if game:
		game.queue_free()
		await _frames(3)
	Explore.with_zombies = not playing
	Explore.playing = playing
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	director = game.director
	refuge = game.refuge
	supplies = game.supplies
	await _frames(40)


## La pone ya en el suelo.
func _crate(at := Vector3.INF) -> SupplyCrate:
	var c := supplies.drop(at)
	c.position.y = c.ground.y + 0.3
	await _frames(8)
	return c


func test_spots() -> void:
	var all := supplies.spots()
	var sides := {}
	var bad := []
	var far := 0.0
	for p in all:
		sides[ZombieWaves.side_of(p)] = int(sides.get(ZombieWaves.side_of(p), 0)) + 1
		var d := supplies.from_house(p)
		var best := INF
		for q in ZombiePortal.all:
			if not q.is_window and q.is_outer() and ZombiePortal.house.has_point(q.center()):
				best = minf(best, SupplyDrops.walk(q.b if absf(q.b.x) > 12.0 or absf(q.b.z) > 8.0 else q.a, NavigationServer3D.map_get_closest_point(Enemy.nav_map, p)))
		far = maxf(far, best)
		if d < SupplyConfig.MIN_FROM_HOUSE or d > SupplyConfig.MAX_FROM_HOUSE or best > SupplyConfig.MAX_WALK:
			bad.append("%s %.0f %.0f" % [p, d, best])
	check(all.size() >= 20 and bad.is_empty(), "hay muchos sitios y todos en la calle, al alcance", "%d %s" % [all.size(), bad])
	check(sides.size() == 4, "por los cuatro lados de la casa", str(sides))
	print("    %d sitios %s; el más lejano, a %.0f m andando: %.1f s ida y vuelta al paso" % [all.size(), sides, far, far * 2.0 / 14.0])
	var got := {}
	for i in 12:
		var p := supplies.pick()
		if i < 3:
			check(supplies._recent.all(func(o: Vector3) -> bool: return o.distance_to(p) > SupplyConfig.APART), "la caja %d cae lejos de las anteriores" % i)
		supplies._recent.append(p)
		if supplies._recent.size() > 4:
			supplies._recent.pop_front()
		got[p] = true
	check(got.size() >= 8, "y el sitio va cambiando", str(got.size()))


func test_drop() -> void:
	var c := supplies.drop()
	check(c != null and c.global_position.y > 40.0 and not c.on_ground, "sale del cielo, en paracaídas")
	await _frames(3)
	var marks: SupplyMarkers = null
	for n in game.hud.root.get_children():
		if n is SupplyMarkers:
			marks = n
	check(marks != null and marks.visible, "un marcador dice dónde cae")
	check(c.interact_options(player).is_empty(), "en el aire no se puede abrir")
	var t := await _until(func() -> bool: return c.on_ground, 14.0)
	check(t > 6.0 and t < 12.0, "tarda lo justo para verla venir", str(t))
	await _frames(10)
	var hit := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position + Vector3(0, 3, 0), c.global_position + Vector3(0, 0.1, 0), WeaponController.LAYER_WORLD))
	check(hit.get("collider") == c._body, "y queda en el suelo, sólida")


func test_noise() -> void:
	_hide_player()
	refuge.start(0)
	var at := supplies.pick()
	var near: Array[Zombie] = []
	var far: Array[Zombie] = []
	for i in 4:
		var a := TAU * i / 4.0
		near.append(_spawn("normal", NavigationServer3D.map_get_closest_point(Enemy.nav_map, at + Vector3(cos(a), 0, sin(a)) * 14.0)))
	for p: Vector3 in level.zombie_spawns:
		if p.distance_to(at) > 45.0 and far.size() < 4:
			far.append(_spawn("normal", p))
	await _frames(10)
	var before := director.alive()
	var heard := [-1]
	supplies.landed.connect(func(_c: SupplyCrate, n: int) -> void: heard[0] = n, CONNECT_ONE_SHOT)
	var c := await _crate(at)
	check(heard[0] == 4, "la oyen los cuatro que están cerca", str(heard[0]))
	check(near.all(func(z: Zombie) -> bool: return z.state == Zombie.State.INVESTIGATE), "y van a mirar")
	check(far.all(func(z: Zombie) -> bool: return z.state == Zombie.State.IDLE), "los lejanos ni se enteran")
	check(director.alive() == before and director.queue.is_empty(), "el ruido no crea zombis nuevos")
	var came := {}
	await _until(func() -> bool:
		for z in near:
			if z.global_position.distance_to(c.global_position) < 4.0:
				came[z] = true
		return came.size() == 4, 12.0)
	check(came.size() >= 3, "llegan hasta la caja", str(came.size()))


## El que ya persigue a alguien no se distrae.
func test_lured() -> void:
	refuge.start(0)
	_put_player(Vector3(0, 0, 30))
	var z := _spawn("normal", Vector3(0, 0, 18), player.global_position)
	await _until(func() -> bool: return z.state == Zombie.State.CHASE, 4.0)
	check(not z.lure(Vector3(20, 0, 20), 5.0) and z.target == player, "el que te persigue no hace caso al ruido")


func test_open() -> void:
	refuge.start(0)
	var c := await _crate()
	player.health = 35.0
	var w := player.weapons.weapon()
	for x in player.weapons.weapons:
		if x.mag_size > 0:
			x.mag = 0
	var stand := NavigationServer3D.map_get_closest_point(Enemy.nav_map, c.global_position + Vector3(1.9, 0, 0))
	_put_player(stand, c.interact_point())
	await _frames(12)
	var pills := refuge.interaction.pills()
	check(pills.size() == 1 and pills[0][0]["sub"] == "ABRIR CAJA", "al acercarte sale INTERACTUAR, ABRIR CAJA", str(pills))
	var got := [{}]
	supplies.opened.connect(func(_c: SupplyCrate, g: Dictionary) -> void: got[0] = g, CONNECT_ONE_SHOT)
	check(_touch("open"), "se abre con el botón")
	check(absf(player.health - 75.0) < 0.6 and absf(float(got[0]["health"]) - 40.0) < 0.1, "da 40 de vida", str(player.health))
	check(player.weapons.weapons.all(func(x: Weapon) -> bool: return x.mag == x.mag_size), "y llena los cargadores", w.id)
	check(c.taken and c.interact_options(player).is_empty() and supplies.waiting().is_empty(), "solo se abre una vez")
	var limited := Weapon.new()
	limited.mag_size = 10
	limited.reserve_max = 40
	limited.reserve = 5
	limited.mag = 2
	player.weapons.weapons.append(limited)
	SupplyDrops.give(player, {"id": "ammo", "amount": 0.5})
	check(limited.mag == 7 and limited.reserve == 25, "preparada para la munición limitada: repone la reserva", "%d %d" % [limited.mag, limited.reserve])
	player.weapons.weapons.erase(limited)
	player.health = 90.0
	SupplyDrops.give(player, {"id": "health", "amount": 40.0})
	check(player.health == player.health_max, "nunca pasa del máximo")
	var id := c.get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(id), 9.0)
	check(not is_instance_id_valid(id), "la caja vacía desaparece")


func test_lost() -> void:
	var c := await _crate()
	var gone := [false]
	supplies.lost.connect(func(_c: SupplyCrate) -> void: gone[0] = true, CONNECT_ONE_SHOT)
	c.left = 0.5
	await _frames(45)
	check(gone[0] and supplies.waiting().is_empty(), "si nadie va, se pierde")


## Una salida de verdad: de la puerta a la caja y vuelta, al paso, con diez zombis buscando la casa y sin disparar.
func test_trip() -> void:
	refuge.start(0)
	var back := 0
	var log := []
	for i in 5:
		director.clear_all()
		supplies.clear()
		await _frames(3)
		var c := await _crate()
		var home := Vector3(0, 0.4, 9.2)
		var out := supplies.from_house(c.ground)      # al volver, la caja vacía ya puede haber desaparecido
		_put_player(home)
		player.invulnerable = false
		player.health = player.health_max
		var ids := ["normal", "normal", "granjero", "normal", "perro", "normal", "granjero", "quimico", "perro", "acorazado"]
		for k in 10:
			_spawn(ids[k], level.zombie_spawns[k] * 0.62, home)
		var t := await _go_to(c.global_position, 2.0)
		var opened := false
		if t >= 0.0 and not c.taken:
			c.interact("open", player)
			opened = true
		var low := player.health
		var t2 := await _go_to(home, 1.5)
		player.move_input = Vector2.ZERO
		var ok := opened and t2 >= 0.0 and player.health > 0.0
		back += int(ok)
		log.append("%.0f m: %.1f + %.1f s, vida %.0f y %.0f" % [out, t, t2, low, player.health])
		player.invulnerable = true
	print("    ", log)
	check(back >= 4, "se puede ir y volver con diez zombis alrededor y sin disparar", "%d de 5" % back)


## El jugador anda por el camino más corto. Segundos, o -1 si no llega.
func _go_to(p: Vector3, near: float) -> float:
	var path := NavigationServer3D.map_get_path(Enemy.nav_map, player.global_position, NavigationServer3D.map_get_closest_point(Enemy.nav_map, p), true, ZombiePortal.BASE_LAYER)
	var i := 1
	for f in 60 * 20:
		if player.health <= 0.0:
			return -1.0
		if Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length() < near:
			return f / 60.0
		while i < path.size() - 1 and Vector2(player.global_position.x - path[i].x, player.global_position.z - path[i].z).length() < 0.9:
			i += 1
		if i < path.size():
			var d := path[i] - player.global_position
			player.yaw = atan2(-d.x, -d.z)
			player.move_input = Vector2(0, 1)
		await get_tree().physics_frame
	return -1.0


func test_panel_button() -> void:
	var b := game.panel.panel.find_child("drop", true, false) as Button
	b.pressed.emit()
	check(b != null and supplies.waiting().size() == 1, "PROBAR ZOMBIS tiene un botón para lanzar una caja")


## En una partida: cada oleada trae las suyas, con sus avisos, y al reiniciar no queda ninguna.
func test_match() -> void:
	await _open(true)
	player.invulnerable = true
	refuge.protect(true)
	var waves: ZombieWaves = game.waves
	check(supplies.waiting().is_empty() and supplies._pending.is_empty(), "durante la preparación no cae nada")
	waves.left = 0.05
	await _frames(10)
	check(supplies._pending.size() == SupplyConfig.PER_WAVE[0], "la oleada 1 trae la suya", str(supplies._pending))
	var said := []
	var t := await _until(func() -> bool:
		if game.match_hud.notice.begins_with("SUMINISTROS"):
			said.append(game.match_hud.notice)
		return supplies.waiting().size() == 1 and said.size() > 0, 30.0)
	check(t >= 0.0, "y avisa de por dónde cae", str(said.slice(0, 1)))
	var total := 0
	for n in SupplyConfig.PER_WAVE:
		total += n
	check(SupplyConfig.PER_WAVE.size() == WaveConfig.count() and total >= 10, "todas las oleadas traen alguna", str(total))
	game.restart()
	await _frames(5)
	check(supplies.waiting().is_empty() and supplies._pending.is_empty(), "al reiniciar se limpian")
