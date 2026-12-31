extends "res://tests/zombie_refuge_test.gd"
## Pruebas de los suministros: munición limitada, helicóptero, cajas (dónde caen, a quién atraen, qué llevan y si da tiempo a
## ir y volver), botiquines, chapas de refuerzo y reparto entre cuatro jugadores simulados.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_supplies_test.tscn   (ONLY=spots,noise... para algunas)

const SUPPLY_TESTS := ["spots", "drop", "noise", "lured", "open", "lost", "trip", "panel_button", "ammo", "campaign", "contents", "medkit", "plates", "map", "heli", "four", "match", "perf"]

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
	check(c != null and c.global_position.y > 30.0 and not c.on_ground, "sale del cielo, en paracaídas")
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


## El que ya persigue a alguien: si le toca dejarlo, va a mirar y luego vuelve a buscar; si lo tiene encima, no.
func test_lured() -> void:
	refuge.start(0)
	_put_player(Vector3(0, 0, 30))
	var z := _spawn("normal", Vector3(0, 0, 14), player.global_position)
	await _until(func() -> bool: return z.state == Zombie.State.CHASE, 4.0)
	check(not z.lure(Vector3(20, 0, 20), 5.0) and z.target == player, "el que te persigue no siempre hace caso al ruido")
	check(z.lure(Vector3(-14, 0, 14), 5.0, true) and z.target != player, "pero puede dejarte un rato para ir a mirar")
	var t := await _until(func() -> bool: return z.target == player, 12.0)
	check(t > 2.0, "y después vuelve a por ti", str(t))
	z.global_position = player.global_position + Vector3(0, 0, -3)
	z.target = player
	await _frames(4)
	check(not z.lure(Vector3(-14, 0, 14), 5.0, true), "si te tiene encima no te suelta")


## Se abre una vez, enseña lo que lleva y cada cosa se coge una vez.
func test_open() -> void:
	refuge.start(0)
	var kit: FieldKit = game.kit
	kit.reset()
	kit.medkits = 0
	var c := await _crate()
	c.loot = SharedLoot.of([{"id": "ammo", "type": kit.types()[0], "amount": 1}, {"id": "medkit", "amount": 2}, {"id": "plates", "amount": 2}])
	var stand := NavigationServer3D.map_get_closest_point(Enemy.nav_map, c.global_position + Vector3(1.9, 0, 0))
	_put_player(stand, c.interact_point())
	await _frames(12)
	var pills := refuge.interaction.pills()
	check(pills.size() == 1 and pills[0][0]["sub"] == "ABRIR CAJA", "al acercarte sale INTERACTUAR, ABRIR CAJA", str(pills))
	check(_touch("open"), "se abre con el botón")
	await _frames(12)
	check(c.is_open and c._inside.get_child_count() == 5, "dentro se ve lo que lleva", str(c._inside.get_child_count()))
	var before := _spare_total(kit)
	check(_touch("take"), "y se coge con el mismo botón", str(refuge.interaction.pills()))
	check(kit.medkits == 1 and kit.plates == 2 and _spare_total(kit) > before, "da munición, botiquines y chapas", "%d %d" % [kit.medkits, kit.plates])
	check(c.loot.amount("medkit") == 1 and not c.taken, "lo que no cabe se queda en la caja", str(c.loot.lots))
	await _frames(12)
	check(refuge.interaction.pills().is_empty(), "y si no te cabe nada, no sale el botón")
	c.interact("open", player)
	c.interact("take", player)
	check(c.loot.amount("medkit") == 1 and c.loot.amount("ammo") == 0, "no se puede abrir ni vaciar dos veces")
	kit.medkits = 0
	c.interact("take", player)
	check(kit.medkits == 1 and c.taken and supplies.waiting().is_empty(), "vacía, deja de contar")
	var id := c.get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(id), 9.0)
	check(not is_instance_id_valid(id), "la caja vacía desaparece")


func _spare_total(kit: FieldKit) -> int:
	var n := 0
	for w in kit.weapons:
		n += FieldKit.spare(w)
	return n


## Las veinte armas de fuego: gastan de su reserva, se quedan secas y un paquete las repone. Las de cuerpo a cuerpo, no.
func test_ammo() -> void:
	refuge.start(0)
	_put_player(Vector3(0, 0, 30), Vector3(0, 9, 60))
	var ctl := player.weapons
	var before := ctl.weapons.duplicate()
	var bad := []
	var free := []
	for id: String in WeaponRegistry.ids():
		var w := WeaponRegistry.create(id)
		var c := AmmoConfig.of(id)
		var one: Array[Weapon] = [w]
		var kit := FieldKit.new()
		kit.setup("x", one)
		kit.reset()
		if c.is_empty():
			free.append(id)
			if w.is_limited() or kit.neediest("") != null:
				bad.append(id + ": debería ser libre")
			continue
		if FieldKit.spare(w) != int(c["start"]) or not w.is_limited():
			bad.append("%s: empieza con %d" % [id, FieldKit.spare(w)])
		var all := w.rounds_left()
		# Todo lo que lleva, recargando.
		var spent := 0
		for i in 4000:
			if w.mag_size > 0 and w.mag <= 0:
				if w.reserve <= 0:
					break
				var need := mini(w.mag_size, w.reserve)
				w.mag = need
				w.reserve -= need
			if w.is_dry():
				break
			w.consume()
			spent += 1
		if w.rounds_left() > 0 or spent < 5 or spent > all:
			bad.append("%s: gastó %d de %d" % [id, spent, all])
		kit.receive({"id": "ammo", "type": c["type"], "amount": 1})
		if FieldKit.spare(w) != int(c["pack"]):
			bad.append("%s: un paquete da %d" % [id, FieldKit.spare(w)])
		for i in 40:
			if kit.room({"id": "ammo", "type": c["type"]}) > 0:
				kit.receive({"id": "ammo", "type": c["type"], "amount": 1})
		if FieldKit.spare(w) != int(c["max"]):
			bad.append("%s: el tope es %d" % [id, FieldKit.spare(w)])
	check(bad.is_empty(), "las armas de fuego gastan, se secan y se reponen", str(bad))
	print("    sin gasto: ", free)
	check(ctl.weapons == before, "sin tocar las que llevas")
	# De verdad, con el gatillo: una con cargador hasta quedarse sin nada, y su recarga.
	for id: String in ["ak47", "escopeta", "minigun", "misiles", "voltaico"]:
		var w := WeaponRegistry.create(id)
		var only: Array[Weapon] = [w]
		ctl.weapons = only
		ctl.current = 0
		var kit := FieldKit.new()
		kit.setup("x", only)
		kit.reset()
		w.prepare(ctl)
		if w.mag_size > 0:
			w.reserve = 5
			w.mag = 2
		else:
			w.stock = 3
		var total := w.rounds_left()
		var shots := [0]
		var count := func(_i: int) -> void: shots[0] += 1
		ctl.fired.connect(count)
		for f in 60 * 14:
			if f % 40 == 0:
				ctl.trigger_down()
			elif f % 40 == 34:
				ctl.trigger_up()
			await get_tree().physics_frame
			if w.rounds_left() == 0:
				break
		var n: int = shots[0]
		for f in 90:
			if f % 40 == 0:
				ctl.trigger_down()
			elif f % 40 == 34:
				ctl.trigger_up()
			await get_tree().physics_frame
		ctl.trigger_up()
		ctl.fired.disconnect(count)
		check(w.out_of_ammo() and w.rounds_left() == 0 and n > 0 and shots[0] == n, "%s: dispara lo que tiene y ni una más" % id, "%d disparos de %d, quedan %d" % [shots[0], total, w.rounds_left()])
		check(game._kit_hud.warning().begins_with("SIN MUNICIÓN"), "%s: avisa de que no queda" % id)
	var keep: Array[Weapon] = []
	keep.assign(before)
	ctl.weapons = keep
	ctl.current = 0


## En la campaña y en EXPLORAR las armas siguen como siempre.
func test_campaign() -> void:
	var bad := []
	for id: String in WeaponRegistry.ids():
		var w := WeaponRegistry.create(id)
		w.refill()
		if w.is_limited() and w.mag_size == 0:
			bad.append(id)
		var top := w.reserve_max
		var kit := FieldKit.new()
		var one: Array[Weapon] = [w]
		kit.setup("x", one)
		var other := WeaponRegistry.create(id)
		if other.reserve_max != top or other.stock_max != -1:
			bad.append(id + " cambia fuera del modo")
	check(bad.is_empty(), "la munición de la campaña no cambia", str(bad))


func test_contents() -> void:
	var kit: FieldKit = game.kit
	var names := {}
	var dry := 0
	var longest := 0
	var bad := []
	for i in 400:
		var k := supplies.pick_kind()
		names[k["name"]] = int(names.get(k["name"], 0)) + 1
		dry = 0 if int(k["medkit"]) > 0 else dry + 1
		longest = maxi(longest, dry)
		for lot: Dictionary in supplies.contents(k):
			if lot["id"] == "ammo" and not lot["type"] in kit.types():
				bad.append(lot)
	check(names.size() == SupplyConfig.KINDS.size(), "salen las cuatro clases de caja", str(names))
	check(longest <= 2, "nunca tres seguidas sin botiquín", str(longest))
	check(bad.is_empty(), "la munición siempre sirve para lo que llevas", str(bad))


func test_medkit() -> void:
	refuge.start(0)
	_put_player(Vector3(0, 0, 30))
	var kit: FieldKit = game.kit
	var hands: MedkitHands = game.medkit
	var button: ItemSlot = game.gear.slots[0]
	kit.reset()
	check(kit.medkits == SupplyConfig.MEDKITS_START, "se empieza con uno")
	player.health = player.health_max
	check(not hands.start(), "con la vida llena no se gasta")
	player.health = 30.0
	game.hud.router.handle_touch(5, button.center, true)
	game.hud.router.handle_touch(5, button.center, false)
	await _frames(20)
	check(hands.held == "medkit" and player.weapons.item == hands and not hands.is_working(), "un toque en su hueco lo saca, sin gastarlo")
	player.weapons.trigger_down()
	player.weapons.trigger_up()
	await _frames(20)
	check(hands.is_working() and hands.visible and not player.arms.visible and kit.medkits == 1, "el disparo lo usa y se ven las manos")
	check(refuge.interaction.find() == null, "y mientras tanto no se puede hacer otra cosa con ellas")
	hands.stop()
	check(kit.medkits == 1 and is_equal_approx(player.health, 30.0) and hands.held == "medkit", "si se corta antes, no se gasta")
	hands.start()
	await _until(func() -> bool: return not hands.is_working(), 4.0)
	check(kit.medkits == 0 and is_equal_approx(player.health, 80.0), "cura 50 y gasta uno", str(player.health))
	check(not hands.start(), "sin botiquines no hace nada")
	kit.medkits = 1
	player.health = player.health_max - 8.0
	hands.start()
	await _until(func() -> bool: return not hands.is_working(), 4.0)
	check(is_equal_approx(player.health, player.health_max), "nunca pasa del máximo", str(player.health))
	await _frames(200)
	player.health = 50.0
	await _frames(400)
	check(is_equal_approx(player.health, 50.0), "y la vida no se recupera sola", str(player.health))
	kit.medkits = 1
	player.health = 0.0
	check(not hands.start(), "abatido no se puede usar: no reanima")
	player.health = player.health_max


func test_plates() -> void:
	refuge.start(0)
	var kit: FieldKit = game.kit
	kit.reset()
	var b: Barricade = null
	for n: Barricade in refuge.barricades:
		if n.count() == 0:
			b = n
			break
	kit.plates = 1
	var slot := b.next_slot(true)
	b.begin(slot, true)
	b.finish(slot)
	var strong: BarricadePlank = b.planks[slot]
	slot = b.next_slot(false)
	b.begin(slot, false)
	b.finish(slot)
	var plain: BarricadePlank = b.planks[slot]
	check(is_equal_approx(strong.health, RefugeConfig.PLANK_REINFORCED) and strong.health > plain.health, "un tablón con chapa aguanta más", "%.0f y %.0f" % [strong.health, plain.health])
	check(b.next_slot(false) != b.planks.size(), "y los normales siguen sin gastar nada")


## Botiquines y munición repartidos por la granja: alcanzables, casi todos fuera y uno para todos.
func test_map() -> void:
	refuge.start(0)
	var seen := {}
	var bad := []
	var inside := 0
	for round in 6:
		game._restock()
		await _frames(3)
		inside = 0
		for p: MapPickup in game.pickups:
			seen[p.global_position.snapped(Vector3.ONE * 0.5)] = true
			inside += int(ZombiePortal.house.has_point(p.global_position + Vector3(0, 0.5, 0)))
			var near := NavigationServer3D.map_get_closest_point(Enemy.nav_map, p.global_position)
			if near.distance_to(p.global_position) > MapPickup.RANGE - 0.4 or not _reached(near):
				bad.append(p.global_position)
	check(bad.is_empty() and game.pickups.size() == SupplyConfig.MAP_MEDKITS + SupplyConfig.MAP_AMMO + SupplyConfig.MAP_PILLS + SupplyConfig.MAP_ADRENALINE + SupplyConfig.MAP_WEAPONS, "todos están y se llega andando", str(bad))
	check(inside <= 2 and game.pickups.size() - inside >= 5, "casi todo está fuera de la casa", str(inside))
	check(seen.size() > 8, "y cambian de una partida a otra", str(seen.size()))
	var m: MapPickup = game.pickups[0]
	var kit: FieldKit = game.kit
	kit.reset()
	kit.medkits = 0
	_put_player(NavigationServer3D.map_get_closest_point(Enemy.nav_map, m.global_position), m.interact_point())
	m.interact("take", player)
	check(kit.medkits == 1 and m.is_queued_for_deletion(), "se coge una vez")
	m.interact("take", player)
	check(kit.medkits == 1, "y no dos")


## Andando desde el patio, abriendo puertas si hace falta.
func _reached(p: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(Enemy.nav_map, NavigationServer3D.map_get_closest_point(Enemy.nav_map, Vector3(0, 0.3, 20)), p, true, 0x7fffffff)
	return not path.is_empty() and path[-1].distance_to(p) < 0.6


## Llega de lejos, suelta cada caja en su sitio, no baja ni se deja tocar y se va.
func test_heli() -> void:
	refuge.start(0)
	var from := {}
	var low := INF
	for round in 3:
		supplies.clear()
		await _frames(2)
		var spots := [[]]
		supplies.flight.connect(func(s: Array) -> void: spots[0] = s, CONNECT_ONE_SHOT)
		check(supplies.fly(2), "viene un helicóptero con dos cajas") if round == 0 else supplies.fly(2)
		var h: SupplyHelicopter = supplies.helis[-1]
		var id := h.get_instance_id()
		from[ZombieWaves.side_of(h.global_position)] = true
		if round == 0:
			check(h.global_position.length() > 120.0 and h.find_children("*", "CollisionObject3D", true, false).is_empty(), "aparece lejos y no se le puede dar")
		var t := 0.0
		while is_instance_id_valid(id) and t < 60.0:
			low = minf(low, h.global_position.y)
			await _frames(1)
			t += 1.0 / 60.0
		check(not is_instance_id_valid(id) and t < 45.0, "suelta las cajas y se va", "%.0f s" % t)
		var at := supplies.crates.filter(func(c: SupplyCrate) -> bool: return is_instance_valid(c)).map(func(c: SupplyCrate) -> Vector3: return c.ground)
		check(at.size() == 2 and at[0] == spots[0][0] and at[1] == spots[0][1], "cada una donde se avisó", str(at))
	check(low > 25.0, "nunca baja hasta la casa", "%.0f m" % low)
	print("    lados por los que ha llegado: ", from.keys())


## Cuatro equipos sobre las mismas cajas: nadie coge lo que ya ha cogido otro, y el reparto cuadra siempre.
func test_four() -> void:
	refuge.start(0)
	var one := supplies.kits.duplicate()
	var team: Array[FieldKit] = []
	var who: Array[Node3D] = []
	for i in 4:
		var n := Node3D.new()
		add_child(n)
		var w: Array[Weapon] = []
		for id: String in [["ak47", "pistola"], ["escopeta", "minigun"], ["m16", "voltaico"], ["scar", "katana"]][i]:
			w.append(WeaponRegistry.create(id))
		var k := FieldKit.new()
		k.setup("player%d" % (i + 1), w, n)
		k.reset()
		team.append(k)
		who.append(n)
	supplies.kits = team
	var given := {"medkit": 0, "plates": 0}
	var taken := {"medkit": 0, "plates": 0}
	var opened := [0]
	var count := func(_c: SupplyCrate) -> void: opened[0] += 1
	supplies.opened.connect(count)
	var get_all := func(_c: SupplyCrate, _w: Node, got: Array) -> void:
		for lot: Dictionary in got:
			if taken.has(lot["id"]):
				taken[lot["id"]] += int(lot["amount"])
	supplies.collected.connect(get_all)
	var crates := 0
	var held := 0
	for round in 12:
		var c := await _crate()
		crates += 1
		for id: String in given:
			given[id] += c.loot.amount(id)
		for k in 3:
			for n in who:           # todos a la vez, varias veces
				c.interact("open", n)
				c.interact("take", n)
		for id: String in given:
			held += c.loot.amount(id)
		for k in team:
			k.spend_medkit()
			k.spend_plate()
		supplies.clear()
	check(opened[0] == crates, "cada caja se abre una sola vez aunque insistan los cuatro", "%d de %d" % [opened[0], crates])
	check(taken["medkit"] + taken["plates"] + held == given["medkit"] + given["plates"], "lo cogido más lo que queda es lo que había", "%s de %s, quedan %d" % [taken, given, held])
	check(team.all(func(k: FieldKit) -> bool: return k.medkits <= SupplyConfig.MEDKITS_MAX and k.plates <= SupplyConfig.PLATES_MAX), "y nadie pasa de su tope")
	check(game.kit.medkits == FieldKit.of(player).medkits and not game.kit in team, "el equipo de cada uno es suyo")
	# Estado compartido: una copia que recibe los datos queda igual, y los datos viejos se descartan.
	var a := SharedLoot.of([{"id": "medkit", "amount": 3}])
	var old := a.state()
	team[0].medkits = 0
	a.take(team[0])
	var copy := SharedLoot.of([{"id": "medkit", "amount": 3}])
	copy.apply_state(JSON.parse_string(JSON.stringify(a.state())))
	copy.apply_state(old)
	check(copy.amount("medkit") == a.amount("medkit"), "el estado se puede mandar a otro jugador", str(copy.lots))
	supplies.kits.assign(one)
	supplies.opened.disconnect(count)
	supplies.collected.disconnect(get_all)
	for n in who:
		n.queue_free()


## Tiempo de cálculo con dos helicópteros, tres cajas y dieciséis zombis (en PC y sin dibujar).
func test_perf() -> void:
	await _open(false)
	refuge.start(4)
	refuge.protect(true)
	player.invulnerable = true
	var base := await _cost()
	for i in 16:
		_spawn("normal", level.zombie_spawns[i % level.zombie_spawns.size()], Vector3.ZERO)
	var crowd := await _cost()
	supplies.fly(2)
	supplies.fly(1)
	var all := await _cost()
	print("    ms por fotograma: vacío %.2f, 16 zombis %.2f, con helicópteros y cajas %.2f" % [base, crowd, all])
	check(all - crowd < 2.0, "los suministros apenas cuestan", "%.2f" % (all - crowd))


func _cost() -> float:
	await _frames(60)
	var from := Time.get_ticks_usec()
	await _frames(240)
	return (Time.get_ticks_usec() - from) / 240000.0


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
	# Sin disparar, de vez en cuando lo acorralan (medido: el 7 % de las salidas a 12 m/s, el 2 % a 20). Con cinco salidas el
	# resultado bailaba de una pasada a otra: se piden las mismas cuatro de cada cinco, pero sobre treinta.
	for i in 30:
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
		var ok := opened and t >= 0.0 and t2 >= 0.0 and player.health > 0.0
		back += int(ok)
		log.append("%.0f m: %.1f + %.1f s, vida %.0f y %.0f" % [out, t, t2, low, player.health])
		player.invulnerable = true
	print("    ", log)
	check(back >= 24, "se puede ir y volver con diez zombis alrededor y sin disparar", "%d de 30" % back)


## El jugador anda por el camino más corto. Segundos, o -1 si no llega.
func _go_to(p: Vector3, near: float) -> float:
	var path := NavigationServer3D.map_get_path(Enemy.nav_map, player.global_position, NavigationServer3D.map_get_closest_point(Enemy.nav_map, p), true, ZombiePortal.BASE_LAYER)
	var i := 1
	var last := player.global_position
	for f in 60 * 20:
		# Al morir reaparece en el mismo fotograma con la vida llena: se nota en que ha cambiado de sitio de golpe.
		if player.health <= 0.0 or last.distance_to(player.global_position) > 5.0:
			return -1.0
		last = player.global_position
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
	check(b != null and supplies.helis.size() == 1, "PROBAR ZOMBIS tiene un botón para llamar al helicóptero")


## En una partida: cada oleada trae las suyas, con sus avisos, y al reiniciar no queda ninguna.
func test_match() -> void:
	await _open(true)
	player.invulnerable = true
	refuge.protect(true)
	var waves: ZombieWaves = game.waves
	check(supplies.waiting().is_empty() and supplies._pending.is_empty(), "durante la preparación no cae nada")
	waves.left = 0.05
	await _frames(10)
	check(supplies._pending.size() == 1 and int(supplies._pending[0].y) == SupplyConfig.PER_WAVE[0], "la oleada 1 trae la suya", str(supplies._pending))
	var said := []
	var t := await _until(func() -> bool:
		if not game.match_hud.notice in said:
			said.append(game.match_hud.notice)
		return supplies.waiting().size() == 1 and supplies.waiting()[0].on_ground, 60.0)
	await _frames(2)
	said.append(game.match_hud.notice)
	check(t >= 0.0 and "HELICÓPTERO EN CAMINO" in said and said[-1] == "CAJA EN EL SUELO", "avisa del helicóptero, de por dónde cae y de que ha llegado", str(said))
	var kit: FieldKit = game.kit
	kit.medkits = 1
	await _frames(20)
	check(refuge.game.players["player1"]["medkits"] == 1.0, "la partida apunta el equipo del jugador")
	var gun := kit.neediest("")
	gun.refill()
	var total := 0
	for n in SupplyConfig.PER_WAVE:
		total += n
	check(SupplyConfig.PER_WAVE.size() == WaveConfig.count() and total >= 10, "todas las oleadas traen alguna", str(total))
	game.restart()
	await _frames(5)
	check(supplies.waiting().is_empty() and supplies._pending.is_empty(), "al reiniciar se limpian")
	check(kit.medkits == SupplyConfig.MEDKITS_START and FieldKit.spare(gun) == int(AmmoConfig.of(gun.id)["start"]), "y se vuelve al equipo del principio")
