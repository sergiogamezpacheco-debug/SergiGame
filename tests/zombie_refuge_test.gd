extends Node
## Pruebas del refugio del modo Zombis en GRANJA: civiles, órdenes, derrota, barricadas, zombis ante los tablones, gas
## entre habitaciones y botón de interactuar.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_refuge_test.tscn   (ONLY=orders,gas... para algunas)

const MainScript := preload("res://scripts/main.gd")
const Explore := preload("res://scripts/zombies/zombie_explore.gd")
const TESTS := ["setup", "button", "orders", "follow", "stay", "rooms", "player_free", "fear", "hunted", "defeat", "boards", "hammer", "interrupt",
	"resist", "bash", "bash_types", "detour", "give_up", "window", "board_doors", "sealed", "gas", "gas_civil", "panel", "campaign"]

var failures := 0
var passed := 0
var game: Node3D
var level: LevelGranja
var player: Player
var director: ZombieDirector
var refuge: ZombieRefuge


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
	for t: String in TESTS:
		if only == "" or t in only.split(","):
			await _clean()
			await call("test_" + t)
	Explore.with_zombies = false
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ ayudas

func _clean() -> void:
	get_tree().paused = false
	director.clear_all()
	director.points.clear()
	director.max_alive = ZombieTypes.MAX_ALIVE
	director.hunt = false
	level.reset_movables()
	ZombieRefuge.wanted = 4
	Zombie.climb_share = 0.0          # trepar tiene su propia prueba (zombie_house_test)
	player.invulnerable = true
	refuge.start(4)
	game.kit.plates = 0               # con chapas, los tablones salen reforzados (zombie_supplies_test)
	refuge.protect(false)
	player.health = player.health_max
	_put_player(level.player_start)
	await _frames(4)


func _put_player(p: Vector3, look := Vector3.ZERO) -> void:
	player.move_input = Vector2.ZERO
	player.global_position = p + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	if look != Vector3.ZERO:
		_look_at(look)


func _look_at(p: Vector3) -> void:
	var d := p - (player.global_position + Vector3(0, player.camera.position.y, 0))
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0.0, 0.0)


func _spawn(id: String, at: Vector3, prey: Vector3 = Vector3.INF) -> Zombie:
	var z := director.spawn(id, at)
	if prey != Vector3.INF:
		z.face(prey - at, TAU)
		z.hear(prey)
	return z


func _until(cond: Callable, seconds: float) -> float:
	for i in int(seconds * 60):
		if cond.call():
			return i / 60.0
		await get_tree().physics_frame
	return -1.0


## Deja solo a un civil en un sitio.
func _only(i: int, at: Vector3) -> Civilian:
	for k in 4:
		if k != i:
			refuge.civilians[k].reset(Vector3(0, 0, 25) + Vector3(k * 2.0, 0, 0))
			refuge.civilians[k].protected = true
	refuge.civilians[i].reset(at)
	return refuge.civilians[i]


## Los de fuera no cuentan como presa: así cada prueba tiene un solo objetivo.
func _alone(i: int, at: Vector3) -> Civilian:
	var c := _only(i, at)
	for k in 4:
		if k != i:
			refuge.civilians[k].remove_from_group(Zombie.TARGET_GROUP)
	return c


## El jugador, en el trastero de arriba con la puerta cerrada: donde no lo ven ni lo oyen.
func _hide_player() -> void:
	_put_player(level.rooms["trastero"])


func _back_to_targets() -> void:
	for c in refuge.civilians:
		if not c.is_in_group(Zombie.TARGET_GROUP):
			c.add_to_group(Zombie.TARGET_GROUP)


func _entry(kind: String, i := 0) -> Barricade:
	var found: Array = refuge.barricades.filter(func(b: Barricade) -> bool: return b.portal.is_window == (kind == "window"))
	return found[i]


func _board(b: Barricade, n := 4) -> void:
	for i in n:
		var s := b.next_slot()
		b.begin(s)
		b.finish(s)


func _inside(b: Barricade, d := 1.3) -> Vector3:
	return b.global_position + b.global_basis.z * d


func _outside(b: Barricade, d := 3.0) -> Vector3:
	var p := b.global_position - b.global_basis.z * d
	return NavigationServer3D.map_get_closest_point(Enemy.nav_map, p)


func _touch(o: String) -> bool:
	refuge.interaction.refresh()
	for p: Array in refuge.interaction.pills():
		if p[0]["id"] == o:
			var at: Vector2 = (p[1] as Rect2).get_center()
			game.hud.router.handle_touch(9, at, true)
			game.hud.router.handle_touch(9, at, false)
			return true
	return false


## Un civil no puede atravesar paredes ni dar saltos.
class Watch:
	extends Node
	var bad: Array[String] = []
	var last: Dictionary = {}

	func _physics_process(_d: float) -> void:
		for c: Civilian in get_tree().get_nodes_in_group("civilians"):
			var now := c.global_position + Vector3(0, 1.0, 0)
			if last.has(c) and (last[c] as Vector3).distance_to(now) > 0.002:
				var hit := c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(last[c], now, WeaponController.LAYER_WORLD))
				if not hit.is_empty() and not hit["collider"] is FarmDoor:
					bad.append("%s cruza %s en %s" % [c.id, hit["collider"].name, hit["position"]])
				if (last[c] as Vector3).distance_to(now) > 0.7:
					bad.append("%s salta de %s a %s" % [c.id, last[c], now])
			last[c] = now


func _watch() -> Watch:
	var w := Watch.new()
	add_child(w)
	return w


# ------------------------------------------------------------------ civiles y órdenes

func test_setup() -> void:
	check(refuge.civilians.size() == 4, "hay cuatro civiles")
	check(refuge.barricades.size() == 36, "los 36 accesos de la casa se pueden tapiar", str(refuge.barricades.size()))
	var names := {}
	for c in refuge.civilians:
		names[c.id] = true
		check(c.body.parts.size() == 11 and c.health == RefugeConfig.HEALTH, "%s tiene su modelo y su vida" % c.id, str(c.body.parts.size()))
		check(c.global_position.distance_to(NavigationServer3D.map_get_closest_point(Enemy.nav_map, c.global_position)) < 0.5, "%s empieza en suelo por el que se puede andar" % c.id)
		check(not c.has_method("fire") and c.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s no puede atacar ni estorbar" % c.id)
	check(names.size() == 4, "los cuatro son distintos")
	check(refuge.game.civilians.size() == 4 and refuge.game.civilians["civilian1"]["alive"], "la partida lleva la cuenta de los civiles")


func test_button() -> void:
	var c := _only(0, level.rooms["salón"])
	_put_player(Vector3(0, 0, 25), Vector3(0, 1, 40))
	await _frames(20)
	check(refuge.interaction.pills().is_empty(), "lejos de todo no hay botón")
	check(not refuge.interaction.hit_test(Vector2(800, 470)), "y no ocupa toques")
	_put_player(c.global_position + Vector3(1.8, 0, 0), c.global_position + Vector3(0, 1.3, 0))
	await _frames(20)
	var all := refuge.interaction.pills()
	check(all.size() == 1 and all[0][0]["text"] == "INTERACTUAR", "junto a un civil sale INTERACTUAR", str(all))
	check(_touch(""), "se puede pulsar")
	all = refuge.interaction.pills()
	check(all.size() == 2 and all[0][0]["text"] == "SÍGUEME" and all[1][0]["text"] == "QUÉDATE AQUÍ", "y abre las dos órdenes", str(all))
	var shots := [0]
	var count := func(_i: int) -> void: shots[0] += 1
	player.weapons.fired.connect(count)
	check(_touch("follow") and c.order == "follow" and c.leader == player, "SÍGUEME hace que siga al jugador")
	await _frames(5)
	check(shots[0] == 0, "pulsar el botón no dispara")
	player.weapons.fired.disconnect(count)
	var screen := Rect2(Vector2.ZERO, Vector2(1600, 720))
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(2400, 1080)]:
		get_tree().root.size = size
		await _frames(3)
		game.hud.router.relayout()
		_put_player(c.global_position + Vector3(1.6, 0, 0), c.global_position + Vector3(0, 1.3, 0))
		await _frames(12)
		refuge.interaction.refresh()
		screen.size = game.get_viewport().get_visible_rect().size
		var clean := not refuge.interaction.pills().is_empty()
		for menu: bool in [false, true]:
			refuge.interaction.open = menu
			for p: Array in refuge.interaction.pills():
				var r: Rect2 = p[1]
				clean = clean and screen.encloses(r)
				for other: TouchControl in game.hud.router.controls:
					if other != refuge.interaction and other != game.hud.look_zone and other.control_id != "" and other != game.hud.move_stick and not (other is HoldButton and not (other as HoldButton).shown()):
						clean = clean and not r.intersects(Rect2(other.center - other.half_extent(), other.half_extent() * 2.0))
		refuge.interaction.open = false
		check(clean, "el botón cabe y no tapa a ningún otro en %s" % size)
	get_tree().root.size = Vector2i(1600, 720)
	await _frames(3)


func test_orders() -> void:
	var c := _only(1, level.rooms["cocina"])
	_put_player(c.global_position + Vector3(0, 0, 1.8), c.global_position + Vector3(0, 1.3, 0))
	var seen: Array = []
	c.order_changed.connect(func(o: String) -> void: seen.append(o))
	var ok := true
	for i in 6:
		await _frames(12)
		_look_at(c.global_position + Vector3(0, 1.2, 0))
		await _frames(8)
		var o := "follow" if i % 2 == 0 else "stay"
		ok = ok and _touch("") and _touch(o) and c.order == o
	check(ok and seen.size() == 6, "se puede cambiar de orden seis veces seguidas", str(seen))
	check(c.order_text() == "SE QUEDA AQUÍ", "el indicador dice la orden actual")


func test_follow() -> void:
	var w := _watch()
	for c in refuge.civilians:
		c.give_order("follow", player)
	var ok := true
	for room: String in ["salón", "cocina", "distribuidor", "cuarto de los niños", "despensa", "pasillo"]:
		_put_player(level.rooms[room])
		var t: float = await _until(func() -> bool:
			return refuge.civilians.all(func(c: Civilian) -> bool: return c.global_position.distance_to(player.global_position) < 6.5 and absf(c.global_position.y - player.global_position.y) < 1.0), 20.0)
		if t < 0.0:
			ok = false
			print("    %s: %s" % [room, refuge.civilians.map(func(c: Civilian) -> String: return "%s %s" % [c.id, c.global_position])])
	check(ok, "los cuatro le siguen por seis habitaciones y las dos plantas")
	await _frames(90)
	var near := INF
	for c in refuge.civilians:
		near = minf(near, c.global_position.distance_to(player.global_position))
	check(near > 0.9, "guardan una distancia", "%.2f" % near)
	_put_player(Vector3(6, 0, 20))
	var t := await _until(func() -> bool: return refuge.civilians.all(func(c: Civilian) -> bool: return c.global_position.distance_to(player.global_position) < 7.0), 25.0)
	check(t >= 0.0, "y salen de la casa con él")
	check(w.bad.is_empty(), "sin atravesar paredes ni dar saltos", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_stay() -> void:
	var c := _only(2, level.rooms["pasillo"])
	c.give_order("follow", player)
	_put_player(level.rooms["pasillo"] + Vector3(0, 0, 1.0))
	await _frames(60)
	c.give_order("stay", player)
	await _frames(150)
	var at := c.global_position
	check(at.distance_to(c.post) < 0.6, "va a su sitio", "%.2f" % at.distance_to(c.post))
	_put_player(Vector3(0, 0, 25))
	await _frames(300)
	check(c.global_position.distance_to(at) < 0.4, "y allí se queda aunque el jugador se vaya", "%.2f" % c.global_position.distance_to(at))
	var free := INF
	for p in ZombiePortal.all:
		if not p.is_window:
			free = minf(free, p.center().distance_to(at))
	check(free > 0.9, "sin ponerse en medio de una puerta", "%.2f" % free)


func test_rooms() -> void:
	# Cada civil, a cada habitación, por su pie.
	var w := _watch()
	var fails: Array[String] = []
	var names: Array = level.rooms.keys()
	for i in names.size():
		var c := refuge.civilians[i % 4]
		c.order = "stay"
		c.post = NavigationServer3D.map_get_closest_point(Enemy.nav_map, level.rooms[names[(i * 5 + 3) % names.size()]])
		var t: float = await _until(func() -> bool: return c.global_position.distance_to(c.post) < 0.6, 22.0)
		if t < 0.0:
			fails.append("%s no llega a %s (en %s)" % [c.id, names[(i * 5 + 3) % names.size()], c.global_position])
	check(fails.is_empty(), "llegan andando a las %d habitaciones" % names.size(), str(fails))
	check(w.bad.is_empty(), "sin atravesar paredes ni dar saltos", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_player_free() -> void:
	# Con los cuatro en el pasillo, el jugador lo cruza corriendo como si no estuvieran.
	for i in 4:
		refuge.civilians[i].reset(level.rooms["pasillo"] + Vector3(0, 0, 1.5 - i))
	_put_player(level.rooms["pasillo"] + Vector3(0, 0, 3.4))
	await _frames(10)
	player.yaw = 0.0
	player.pitch = 0.0
	player.add_look(0, 0)
	var from := player.global_position
	player.move_input = Vector2(0, 1)
	var t := await _until(func() -> bool: return from.z - player.global_position.z > 5.0, 2.0)
	player.move_input = Vector2.ZERO
	check(t >= 0.0, "los civiles no cortan el paso al jugador", str(player.global_position))
	await _frames(60)
	_put_player(refuge.civilians[1].global_position + Vector3(0.1, 0, 0))
	await _frames(60)
	check(refuge.civilians[1].global_position.distance_to(player.global_position) > 0.7, "y se apartan si se les echa encima")


# ------------------------------------------------------------------ peligro

func test_fear() -> void:
	var c := _alone(0, level.rooms["salón"])
	var home := c.global_position
	var z := _spawn("normal", home + Vector3(4.5, 0, 0), home)
	z.damage_scale = 0.0
	var t := await _until(func() -> bool: return c.fear > 0.0, 2.0)
	check(t >= 0.0, "un zombi a la vista le asusta")
	var moved := await _until(func() -> bool: return c.global_position.distance_to(home) > 0.8, 3.0)
	check(moved >= 0.0, "y se aparta")
	check(c.order == "stay", "sin olvidar la orden")
	z.queue_free()
	t = await _until(func() -> bool: return c.fear <= 0.0 and c.global_position.distance_to(c.post) < 0.6, 15.0)
	check(t >= 0.0, "cuando pasa el peligro vuelve a su sitio")
	# A cubierto y agachado: el zombi está fuera, quieto.
	var far := _spawn("normal", c.post + Vector3(5.5, 0, 0))
	far.set_physics_process(false)
	t = await _until(func() -> bool: return c.hidden and c.body.cower > 0.9, 8.0)
	check(t >= 0.0, "se esconde y se agacha")
	check(c.global_position.distance_to(c.post) < RefugeConfig.STAY_RADIUS + 1.5, "sin salir de su zona", "%.1f" % c.global_position.distance_to(c.post))
	_back_to_targets()


func test_hunted() -> void:
	# Los seis tipos persiguen y hieren a un civil. Se queda quieto para medir solo el ataque.
	for id: String in ZombieTypes.ids("granja"):
		var c := _alone(0, level.rooms["cocina"])
		c.health = 100.0
		_hide_player()
		var z := _spawn(id, level.rooms["pasillo"], c.global_position)
		c.set_physics_process(false)
		var t: float = await _until(func() -> bool: return c.health < 100.0, 25.0)
		c.set_physics_process(true)
		check(t >= 0.0 and z.target == c, "%s persigue y hiere a un civil" % id, "vida %.0f" % c.health)
		check(c.health > 0.0, "%s no lo mata de un golpe" % id, "%.0f" % c.health)
		z.queue_free()
		await _frames(3)
	_back_to_targets()


func test_defeat() -> void:
	var lost: Array = []
	refuge.defeat.connect(func(who: String) -> void: lost.append(who))
	var c := refuge.civilians[3]
	c.take_damage(40.0, c.global_position + Vector3(1, 0, 0))
	check(c.alive and is_equal_approx(c.health, 60.0), "un golpe le quita vida")
	await _frames(20)
	check(is_equal_approx(refuge.game.civilians["civilian4"]["health"], 60.0), "y se apunta en la partida")
	check(lost.is_empty() and refuge.game.state != "finished", "herido, la partida sigue")
	c.take_damage(80.0, c.global_position + Vector3(1, 0, 0))
	check(not c.alive and lost == ["Tomás"], "muere uno solo y se pierde", str(lost))
	check(refuge.game.result == "civilian_died" and not refuge.game.won(), "la partida acaba en derrota")
	var t := await _until(func() -> bool: return refuge.defeat_screen.visible, 4.0)
	check(t > 0.5 and get_tree().paused, "sale MISIÓN FRACASADA y el juego se para")
	var retry := refuge.defeat_screen.find_child("retry", true, false) as Button
	check(absf(retry.get_global_rect().get_center().x - refuge.defeat_screen.get_viewport_rect().size.x * 0.5) < 5.0, "centrada en la pantalla", str(retry.get_global_rect()))
	check(not Zombie.valid_target(c), "los zombis dejan de ir a por él")
	(refuge.defeat_screen.find_child("retry", true, false) as Button).pressed.emit()
	await _frames(5)
	check(not get_tree().paused and not refuge.defeat_screen.visible and refuge.civilians.all(func(x: Civilian) -> bool: return x.alive and x.health == 100.0), "REINTENTAR empieza de nuevo con todos vivos")
	check(game.hud.router.enabled and refuge.game.state == "preparing", "y los controles vuelven")


# ------------------------------------------------------------------ barricadas

func test_boards() -> void:
	for kind: String in ["door", "window"]:
		var b := _entry(kind)
		check(b.count() == 0 and not b.portal.is_barred(), "%s: empieza sin tablones" % kind)
		_board(b, 1)
		check(b.count() == 1 and b.portal.is_barred(), "%s: con uno ya está tapiada" % kind)
		_board(b, 3)
		check(b.count() == 4 and b.next_slot() == -1, "%s: caben cuatro" % kind)
		await _frames(4)
		var ray := PhysicsRayQueryParameters3D.create(_inside(b) + Vector3(0, b.plank_transform(1).origin.y, 0), b.global_position - b.global_basis.z * 0.1 + Vector3(0, b.plank_transform(1).origin.y, 0), WeaponController.LAYER_WORLD)
		check(level.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") is BarricadePlank, "%s: los tablones son sólidos" % kind)
		check(b.interact_options(player).is_empty(), "%s: desde fuera no se puede tocar" % kind)
		b.clear()
	# En los 36 accesos los tablones quedan dentro de la casa y a la altura del hueco.
	var ok := true
	for b in refuge.barricades:
		var ins := NavigationServer3D.map_get_closest_point(Enemy.nav_map, _inside(b, 1.4))
		var top := b.plank_transform(3).origin.y
		if absf(ins.x) > 12.0 or absf(ins.z) > 8.0 or top > 2.6 or top < 0.8:
			ok = false
			print("    ", b.global_position, " ", ins, " ", top)
	check(ok, "en los 36 accesos van por dentro y a su altura")


func test_hammer() -> void:
	for kind: String in ["door", "window"]:
		var b := _entry(kind)
		for c in refuge.civilians:
			c.reset(level.rooms["distribuidor"])
		_put_player(NavigationServer3D.map_get_closest_point(Enemy.nav_map, _inside(b, 1.5)), b.interact_point())
		await _frames(20)
		var all := refuge.interaction.pills()
		check(all.size() == 1 and all[0][0]["text"] == "INTERACTUAR" and (all[0][0]["sub"] as String).begins_with("COLOCAR TABLÓN"), "%s: sale INTERACTUAR, COLOCAR TABLÓN" % kind, str(all))
		var heard := [0]
		check(_touch("place") and refuge.hands.is_working(), "%s: empieza a clavar" % kind)
		check(refuge.hands.visible and not player.arms.visible, "%s: se ven las manos con el martillo" % kind)
		check(refuge.interaction.find() == null, "%s: mientras clava no hay botón" % kind)
		await _frames(20)
		check(b.count() == 0, "%s: el tablón aún no cuenta" % kind)
		var t := await _until(func() -> bool:
			heard[0] = maxi(heard[0], refuge.hands.blows)
			return not refuge.hands.is_working(), 4.0)
		check(t >= 0.0 and b.count() == 1, "%s: queda clavado" % kind)
		check(heard[0] == HammerHands.BLOWS, "%s: con seis martillazos" % kind, str(heard[0]))
		check(player.arms.visible and not refuge.hands.visible, "%s: y vuelve el arma" % kind)
		await _frames(12)
		check(_touch("remove") and b.count() == 0, "%s: QUITAR lo retira" % kind)


func test_interrupt() -> void:
	var b := _entry("window")
	var at := NavigationServer3D.map_get_closest_point(Enemy.nav_map, _inside(b, 1.5))
	for why: String in ["golpe", "disparo", "lejos", "arma"]:
		b.clear()
		player.invulnerable = why != "golpe"
		player.health = player.health_max
		_put_player(at, b.interact_point())
		await _frames(15)
		check(refuge.hands.start(b), "%s: empieza" % why)
		await _frames(30)
		match why:
			"golpe": player.take_damage(14.0, player.global_position + Vector3(1, 0, 0))
			"disparo": player.weapons.fired.emit(0)
			"lejos": _put_player(level.rooms["cocina"])
			"arma": player.weapons.weapon_changed.emit(0)
		await _frames(3)
		check(not refuge.hands.is_working() and b.count() == 0 and player.arms.visible, "%s: lo interrumpe y no queda tablón" % why)
	player.invulnerable = true


func test_resist() -> void:
	var b := _entry("door")
	_board(b)
	b.hit(9999.0, Vector3.ZERO)
	check(b.count() == 3, "ni el golpe más fuerte rompe más de un tablón", str(b.count()))
	var p: BarricadePlank = b.planks.filter(func(x: Variant) -> bool: return x != null)[0]
	var stages := {p.stage: true}
	var hits := 0
	while b.count() == 3 and hits < 40:
		b.hit(14.0, Vector3.ZERO)
		hits += 1
		if is_instance_valid(p):
			stages[p.stage] = true
	check(hits == ceili(RefugeConfig.PLANK_HEALTH / 14.0), "un zombi normal necesita varios golpes por tablón", str(hits))
	check(stages.size() == 3, "y la madera pasa por tres aspectos", str(stages.keys()))
	b.hit(30.0, Vector3.ZERO)
	_board(b, 2)
	check(b.count() == 4, "se puede volver a llenar")
	var worst := b.next_slot()
	check(worst >= 0 and (b.planks[worst] as BarricadePlank).fraction() < 0.6, "y cambiar el tablón estropeado")
	_board(b, 1)
	check(b.count() == 4 and b.next_slot() == -1, "por uno nuevo")
	while b.count() > 0:
		b.hit(60.0, Vector3.ZERO)
	check(not b.portal.is_barred() and not (b.portal.node as FarmDoor).barred, "sin tablones, la puerta vuelve a ser una puerta")


## Todo lo que da a la calle tapiado, en las dos plantas, menos lo que se diga.
func _seal(open: Array = [], planks := 4) -> void:
	for b in refuge.barricades:
		if not b in open and not b.two_sided:
			_board(b, planks)
	await _frames(4)      # la navegación tarda un instante en enterarse


func test_bash() -> void:
	_hide_player()
	await _seal([], 1)
	var c := _alone(0, level.rooms["salón"])
	c.protected = true
	var b := _entry("door")
	var z := _spawn("normal", _outside(b, 5.0), c.global_position)
	var t := await _until(func() -> bool: return z.planks_hit > 0, 25.0)
	check(t >= 0.0, "sin otra entrada, golpea los tablones")
	t = await _until(func() -> bool: return absf(z.global_position.x) < 11.5 and absf(z.global_position.z) < 7.5, 30.0)
	check(t >= 0.0, "los rompe y entra", "%s %s" % [z.global_position, z.state_name()])
	c.set_physics_process(false)      # que no huya: aquí se mide si el zombi sigue a lo suyo
	t = await _until(func() -> bool: return z.hits > 0, 25.0)
	c.set_physics_process(true)
	check(t >= 0.0 and z.target == c, "y sigue detrás de su presa")
	_back_to_targets()


func test_bash_types() -> void:
	for id: String in ZombieTypes.ids("granja"):
		await _clean()
		_hide_player()
		await _seal([], 1)
		var c := _alone(0, level.rooms["pasillo"])
		c.protected = true
		var b := _entry("door")
		var z := _spawn(id, _outside(b, 4.0), c.global_position)
		var t := await _until(func() -> bool: return absf(z.global_position.x) < 11.5 and absf(z.global_position.z) < 7.5, 45.0)
		check(z.planks_hit > 0 and t >= 0.0, "%s rompe la barricada y entra" % id, "%d golpes, %s %s" % [z.planks_hit, z.state_name(), z.global_position])
	_back_to_targets()


func test_detour() -> void:
	_hide_player()
	# La puerta principal tapiada y la de atrás abierta: rodea la casa en vez de romper.
	var front := _entry("door", 0)
	var back := _entry("door", 1)
	await _seal([back])
	var c := _alone(0, level.rooms["pasillo"])
	c.protected = true
	var z := _spawn("normal", _outside(front, 4.0), c.global_position)
	var t := await _until(func() -> bool: return absf(z.global_position.x) < 11.5 and absf(z.global_position.z) < 7.5, 40.0)
	check(t >= 0.0 and z.planks_hit == 0, "con otra entrada libre, la usa sin romper nada", "%d golpes, %s" % [z.planks_hit, z.global_position])
	check(front.count() == 4, "la barricada sigue entera")
	_back_to_targets()


func test_give_up() -> void:
	_hide_player()
	await _seal()
	var c := _alone(0, level.rooms["pasillo"])
	c.protected = true
	var b := _entry("door")
	var z := _spawn("normal", _outside(b, 4.0), c.global_position)
	await _until(func() -> bool: return z.planks_hit > 0, 25.0)
	# La presa desaparece: ni la ve ni la oye.
	c.remove_from_group(Zombie.TARGET_GROUP)
	var t := await _until(func() -> bool: return z.state != Zombie.State.CROSS, RefugeConfig.BASH_BLIND + 15.0)
	check(t >= 0.0 and b.count() > 0, "deja la barricada si ya no hay nadie detrás", "%.1f s, %s" % [t, z.state_name()])
	var hits := z.planks_hit
	await _frames(300)
	check(z.planks_hit <= hits + 2, "y no vuelve a golpearla sin motivo", str(z.planks_hit - hits))
	_back_to_targets()


func test_window() -> void:
	_hide_player()
	var b := _entry("window")
	await _seal([], 1)
	var c := _alone(0, NavigationServer3D.map_get_closest_point(Enemy.nav_map, _inside(b, 2.5)))
	c.protected = true
	var z := _spawn("normal", _outside(b, 3.0), c.global_position)
	# Entra por la que le toque. Se mira en todo momento: si ya está dentro y el civil huye a la calle, sale detrás de él.
	var t := await _until(func() -> bool: return absf(z.global_position.x) < 11.5 and absf(z.global_position.z) < 7.5, 75.0)
	check(t >= 0.0 and z.planks_hit > 0, "rompe primero el cristal, luego los tablones, y entra", "%s %d" % [z.global_position, z.planks_hit])
	_back_to_targets()
	await _clean()
	_board(b, 2)
	(b.portal.node as FarmWindow).smash()
	await _frames(3)
	check(not b.portal.is_clear(), "una ventana rota con tablones no deja pasar")


func test_board_doors() -> void:
	var b := _entry("door")
	var d := b.portal.node as FarmDoor
	_put_player(_inside(b, 1.6))
	await _frames(20)
	check(d.is_open, "sin tablones la puerta se abre sola")
	_board(b, 1)
	await _frames(30)
	check(not d.is_open, "con tablones se queda cerrada")
	d.force_open(player.global_position)
	check(not d.is_open, "y nadie la abre")
	check(not (ZombiePortal.civilian_mask() & b.portal.layer), "los civiles no la cuentan como salida")
	b.remove_one()
	await _frames(20)
	check(d.is_open, "al quitarlos vuelve a abrirse")


func test_sealed() -> void:
	# Casa cerrada del todo: los civiles siguen moviéndose dentro y nadie se queda bloqueado.
	await _seal()
	for c in refuge.civilians:
		c.give_order("follow", player)
	var ok := true
	for room: String in ["cocina", "dormitorio principal", "salón"]:
		_put_player(level.rooms[room])
		var t := await _until(func() -> bool:
			return refuge.civilians.all(func(c: Civilian) -> bool: return c.global_position.distance_to(player.global_position) < 6.5), 20.0)
		ok = ok and t >= 0.0
	check(ok, "con todo tapiado, los civiles se mueven por la casa")
	# El líder sale por donde ellos no pueden: esperan dentro sin volverse locos, y al abrir le siguen.
	_put_player(Vector3(0, 0, 14))
	await _frames(300)
	check(refuge.civilians.all(func(c: Civilian) -> bool: return absf(c.global_position.z) < 8.2 and absf(c.global_position.x) < 12.2), "si no hay salida, esperan dentro")
	_entry("door").clear()
	var t := await _until(func() -> bool:
		return refuge.civilians.all(func(c: Civilian) -> bool: return c.global_position.distance_to(player.global_position) < 7.0), 20.0)
	check(t >= 0.0, "y al abrirse un camino lo encuentran")


# ------------------------------------------------------------------ gas

func test_gas() -> void:
	var gas := ToxicGas.get_for(level)
	for kind: String in ["door", "window"]:
		var b := _entry(kind)
		var out := b.global_position - b.global_basis.z * 1.4
		var inn := b.global_position + b.global_basis.z * 1.6 + Vector3(0, 1.0, 0)
		out.y = _outside(b, 1.4).y + 1.1
		_put_player(Vector3(0, 0, 40))
		for c in refuge.civilians:
			c.reset(level.rooms["distribuidor"])
		gas.clear()
		await _frames(4)
		for i in 60:
			if i % 20 == 0:
				gas.leave(out, 1.0)
			await get_tree().physics_frame
		check(gas.dps_at(out) > 0.0, "%s: hay gas fuera" % kind)
		check(gas.dps_at(inn) == 0.0, "%s: cerrada, no entra nada" % kind, "%.2f" % gas.dps_at(inn))
		if kind == "door":
			(b.portal.node as FarmDoor).force_open(out, 30.0)
		else:
			(b.portal.node as FarmWindow).smash()
		var top := 0.0
		for i in 120:
			if i % 20 == 0:
				gas.leave(out, 1.0)
			await get_tree().physics_frame
			top = maxf(top, gas.dps_at(inn))
		check(top > 0.0, "%s: abierta o rota, pasa" % kind)
		check(top < gas.dps_at(out), "%s: y dentro es más débil" % kind, "%.2f contra %.2f" % [top, gas.dps_at(out)])
	# Los tablones en una ventana rota lo frenan, pero no lo paran.
	var w := _entry("window")
	(w.portal.node as FarmWindow).smash()
	var there := w.global_position - w.global_basis.z * 1.4
	there.y = _outside(w, 1.4).y + 1.1
	var here := w.global_position + w.global_basis.z * 1.6 + Vector3(0, 1.0, 0)
	_put_player(Vector3(0, 0, 40))
	var tops := []
	for planks: int in [0, 4]:
		_board(w, planks)
		gas.clear()
		await _frames(4)
		var top := 0.0
		for i in 120:
			if i % 20 == 0:
				gas.leave(there, 1.0)
			await get_tree().physics_frame
			top = maxf(top, gas.dps_at(here))
		tops.append(top)
	check(w.count() == 4 and tops[1] > 0.0 and tops[1] < tops[0], "ventana rota y tapiada: el gas entra, pero menos", str(tops))
	# De habitación en habitación se apaga: nunca llega a la otra punta de la casa.
	check(ZombieTypes.GAS_ROOM_FACTOR < 1.0 and gas.puffs.size() < 60, "la nube no crece sin límite", str(gas.puffs.size()))
	gas.clear()


func test_gas_civil() -> void:
	var c := _alone(0, level.rooms["salón"])
	c.set_physics_process(false)
	var gas := ToxicGas.get_for(level)
	gas.clear()
	var worst := 0.0
	for i in 180:
		if i % 20 == 0:
			gas.leave(c.global_position + Vector3(0, 1.0, 0), 1.0)
		var was := c.health
		await get_tree().physics_frame
		worst = maxf(worst, was - c.health)
	check(c.health < 100.0, "el gas daña a un civil", "%.0f" % c.health)
	check(c.alive and worst < 20.0, "poco a poco, nunca de golpe", "%.1f" % worst)
	c.set_physics_process(true)
	c.reset(level.rooms["salón"])
	gas.clear()
	gas.leave(c.global_position + Vector3(0, 1.0, 0), 1.0)
	var from := c.global_position
	var t := await _until(func() -> bool: return c.global_position.distance_to(from) > 1.5, 4.0)
	check(t >= 0.0, "y se aparta de la nube")
	gas.clear()
	_back_to_targets()


# ------------------------------------------------------------------ panel y campaña

func test_panel() -> void:
	var p: ZombiePanel = game.panel
	p.toggle()
	await _frames(3)
	var r := p.panel.get_global_rect()
	check(p.get_viewport_rect().encloses(r), "el panel de pruebas cabe en la pantalla", str(r))
	p._change("civilians", -1)
	check(refuge.civilians.size() == 3, "se puede jugar con menos civiles")
	player.invulnerable = false
	p._toggle_safe()
	refuge.civilians[0].take_damage(30.0, Vector3.ZERO)
	check(refuge.civilians[0].health == 100.0, "DAÑO: NO también los protege")
	p.toggle()
	game.restart()
	await _frames(3)
	check(refuge.civilians.size() == 3 and refuge.barricades.all(func(b: Barricade) -> bool: return b.count() == 0), "REINICIAR lo deja todo como al principio")


func test_campaign() -> void:
	for f: String in ["res://scripts/main.gd", "res://scripts/game/player.gd", "res://scripts/game/arena.gd", "res://scripts/ui/hud.gd"]:
		var s := FileAccess.get_file_as_string(f)
		check(not s.contains("Refuge") and not s.contains("Civilian") and not s.contains("Barricade"), "%s no conoce el refugio" % f.get_file())
	check(not ZombieRules.CIVILIANS_CAN_FIGHT and ZombieRules.CIVILIAN_DEATHS_TO_FAIL == 1, "las reglas del modo no han cambiado")
