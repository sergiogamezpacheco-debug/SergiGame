extends Node
## Pruebas de los enemigos del modo Zombis en GRANJA: tipos, detección, persecución, puertas, ventanas, plantas,
## escaleras, ataques, daño y muerte, gas, aparición y controles del jugador.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_ai_test.tscn   (ONLY=types,doors... para algunas)

const MainScript := preload("res://scripts/main.gd")
const Explore := preload("res://scripts/zombies/zombie_explore.gd")
const TESTS := ["types", "reserved", "detect", "lose", "hear", "chase", "doors", "windows", "entries", "blocked", "floors", "crowd",
	"attack", "pounce", "stomp", "shots", "weapons", "panel", "armor", "limbs", "stun", "gas", "gas_walls", "targets", "spawn", "limit", "player"]

var failures := 0
var passed := 0
var game: Node3D
var level: LevelGranja
var player: Player
var director: ZombieDirector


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
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	Explore.with_zombies = true
	ZombieRefuge.wanted = 0          # los civiles y las barricadas tienen su propia prueba (zombie_refuge_test)
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	director = game.director
	await _frames(20)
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
	director.clear_all()
	director.points.clear()
	director.max_alive = ZombieTypes.MAX_ALIVE
	director.hunt = false
	Zombie.climb_share = 0.0          # trepar tiene su propia prueba (zombie_house_test)
	level.reset_movables()
	player.invulnerable = true
	player.health = player.health_max
	_put_player(Vector3(0, 0, 25))
	await _frames(4)


func _put_player(p: Vector3) -> void:
	player.move_input = Vector2.ZERO
	player.global_position = p + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO


func _spawn(id: String, at: Vector3, look := Vector3.ZERO) -> Zombie:
	var z := director.spawn(id, at)
	if look != Vector3.ZERO:
		z.rotation.y = atan2(-look.x, -look.z)
	return z


## Espera hasta que se cumpla algo. Devuelve los segundos, o -1 si no pasa.
func _until(cond: Callable, seconds: float) -> float:
	for i in int(seconds * 60):
		if cond.call():
			return i / 60.0
		await get_tree().physics_frame
	return -1.0


func _dist(z: Zombie) -> float:
	return z.global_position.distance_to(player.global_position)


func _hits_player() -> Array:
	var got: Array = []
	player.damaged.connect(func(a: float, _f: Vector3) -> void: got.append(a))
	return got


func _door() -> FarmDoor:
	for p in ZombiePortal.all:
		if not p.is_window:
			return p.node
	return null


## Un zombi no puede estar dentro de una pared ni haber cruzado algo cerrado.
class Watch:
	extends Node
	var bad: Array[String] = []
	var last: Dictionary = {}

	func _physics_process(_d: float) -> void:
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			var id := z.get_instance_id()
			var now := z.global_position + Vector3(0, 0.95, 0)
			if last.has(id) and (last[id] as Vector3).distance_to(now) > 0.002:
				var q := PhysicsRayQueryParameters3D.create(last[id], now, WeaponController.LAYER_WORLD)
				var hit := z.get_world_3d().direct_space_state.intersect_ray(q)
				if not hit.is_empty():
					bad.append("%s cruza %s en %s (%s)" % [z.type, hit["collider"].name, hit["position"], z.state_name()])
				if (last[id] as Vector3).distance_to(now) > 0.9:
					bad.append("%s salta de %s a %s" % [z.type, last[id], now])
			last[id] = now


func _watch() -> Watch:
	var w := Watch.new()
	add_child(w)
	return w


# ------------------------------------------------------------------ pruebas

func test_types() -> void:
	var ids := ZombieTypes.ids("granja")
	check(ids.size() == 7, "Tipos: hay siete que pueden salir en la granja", str(ids))
	for i in ids.size():
		_spawn(ids[i], Vector3(-6 + i * 3.0, 0, 38), Vector3.BACK)
	await _frames(30)
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var floor_ok := z.is_on_floor() and absf(z.global_position.y) < 0.3
		check(z.alive and floor_ok and z.health == float(ZombieTypes.TYPES[z.type]["health"]) and z.visual.find_children("*", "MeshInstance3D", true, false).size() >= 11,
			"Tipos: aparece %s, con su modelo por partes y su vida" % z.enemy_name, "%s %s" % [z.global_position, z.health])
	var meshes := {}
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		meshes[(z.visual.find_children("*", "MeshInstance3D", true, false)[1] as MeshInstance3D).mesh] = true
	check(meshes.size() == 7, "Tipos: cada uno tiene su propia malla", str(meshes.size()))


func test_reserved() -> void:
	check(ZombieTypes.allowed("explosivo") and director.request("explosivo", 1) == 1, "Tipos: el explosivo ya se puede generar (sus pruebas, en zombie_blast_test)")
	director.queue.clear()
	check(ZombieTypes.allowed("granjero", "granja") and not ZombieTypes.allowed("granjero", "otro_mapa") and ZombieTypes.allowed("normal", "otro_mapa"), "Tipos: el granjero solo sale en GRANJA")


func test_detect() -> void:
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("normal", Vector3(0, 0, 45), Vector3.FORWARD)
	var t := await _until(func() -> bool: return z.state == Zombie.State.CHASE, 2.0)
	check(t >= 0.0, "Detección: ve al jugador delante a 20 m y lo persigue", z.state_name())
	z.queue_free()
	z = _spawn("normal", Vector3(0, 0, 45), Vector3.BACK)
	await _frames(60)
	check(z.state != Zombie.State.CHASE, "Detección: de espaldas y lejos no lo ve")
	_put_player(z.global_position + Vector3(0, 0, -4.5))
	t = await _until(func() -> bool: return z.state == Zombie.State.CHASE, 1.0)
	check(t >= 0.0, "Detección: de espaldas pero a 4,5 m lo nota")
	z.queue_free()
	# A través de la fachada, lejos: no.
	_put_player(level.rooms["cocina"])
	z = _spawn("normal", Vector3(5, 0, 25), Vector3.FORWARD)
	z.global_position = Vector3(20, 0, -3)
	z.rotation.y = PI * 0.5
	_put_player(level.rooms["dormitorio de abajo"])
	await _frames(40)
	check(z.state != Zombie.State.CHASE, "Detección: no ve a través de las paredes", z.state_name())


func test_lose() -> void:
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("normal", Vector3(0, 0, 40), Vector3.FORWARD)
	await _until(func() -> bool: return z.state == Zombie.State.CHASE, 2.0)
	_put_player(level.rooms["trastero"])
	var t := await _until(func() -> bool: return z.state == Zombie.State.INVESTIGATE, 8.0)
	check(t > 2.0, "Detección: si desaparece, tarda en darlo por perdido y va a buscarlo", "%.1f s, %s" % [t, z.state_name()])
	var there := z.goal
	t = await _until(func() -> bool: return z._phase == "look", 12.0)
	check(t >= 0.0 and there.distance_to(Vector3(0, 0, 25)) < 2.0, "Detección: registra el último sitio donde lo vio", str(there))
	t = await _until(func() -> bool: return z.state == Zombie.State.IDLE, 90.0)
	check(t >= 0.0, "Detección: si no lo encuentra, vuelve al reposo", z.state_name())


func test_hear() -> void:
	_put_player(level.rooms["trastero"])
	var z := _spawn("normal", Vector3(-30, 0, 30), Vector3.BACK)
	await _frames(5)
	z.hear(Vector3(-10, 0, 30))
	var t := await _until(func() -> bool: return z.global_position.distance_to(Vector3(-10, 0, 30)) < 1.5, 15.0)
	check(t > 0.0, "Investigación: un ruido lo lleva hasta el sitio", str(z.global_position))


func test_chase() -> void:
	var w := _watch()
	for id in ZombieTypes.ids("granja"):
		_put_player(level.landing["pos"])
		var z := _spawn(id, Vector3(56, 0, -30))
		var from := _dist(z)
		var t0 := NavigationServer3D.map_get_path(Enemy.nav_map, z.global_position, player.global_position, true)
		var length := 0.0
		for i in range(1, t0.size()):
			length += t0[i].distance_to(t0[i - 1])
		z.hear(player.global_position)
		var limit := length / float(z.def["run"]) * 1.7 + 6.0
		var t := await _until(func() -> bool:
			z.time_since_seen = minf(z.time_since_seen, 1.0)
			return _dist(z) < 2.5, limit)
		check(t > 0.0, "Persecución: %s cruza la finca (%d m) rodeando los obstáculos" % [z.enemy_name, length], "se queda a %.1f de %.1f m en %s, %s, recolocado %d" % [_dist(z), from, z.global_position, z.state_name(), z.relocations])
		z.queue_free()
	check(w.bad.is_empty(), "Persecución: ninguno atraviesa nada", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_doors() -> void:
	var w := _watch()
	for id: String in ["normal", "perro", "panzer"]:
		level.reset_movables()
		await _frames(3)
		_put_player(level.rooms["despensa"])
		var d := _door()
		var out := d.global_basis.z.normalized()
		if level.rooms["pasillo"].distance_to(d.global_position + out * 3.0) < level.rooms["pasillo"].distance_to(d.global_position - out * 3.0):
			out = -out
		var z := _spawn(id, d.global_position + out * 4.0)
		z._windows = 0.0
		var goal := d.global_position - out * 3.0
		z.hear(goal)
		var waited := await _until(func() -> bool: return z.state == Zombie.State.CROSS, 6.0)
		var shut := not d.is_open
		var t := await _until(func() -> bool: return d.is_open, 9.0)
		var t2 := await _until(func() -> bool: return z.global_position.distance_to(goal) < 1.2, 8.0)
		check(waited >= 0.0 and shut and t > 0.45 and t2 >= 0.0, "Puertas: %s la echa abajo a golpes y entra" % z.enemy_name, "%s %s %s %s %s" % [waited, shut, t, t2, z.global_position])
		z.queue_free()
	check(w.bad.is_empty(), "Puertas: nadie cruza una puerta cerrada", str(w.bad.slice(0, 4)))
	w.queue_free()


func _windows() -> Array[ZombiePortal]:
	return ZombiePortal.all.filter(func(p: ZombiePortal) -> bool: return p.is_window)


func test_windows() -> void:
	var w := _watch()
	for id in ZombieTypes.ids("granja"):
		level.reset_movables()
		await _frames(3)
		_put_player(level.rooms["trastero"])
		var p: ZombiePortal = _windows()[0]
		var inside := p.a if p.a.y > p.b.y else p.b
		var outside := p.far_end(inside)
		var z := _spawn(id, outside)
		z._banned = ((1 << 20) - 1) & ~(ZombiePortal.BASE_LAYER | p.layer)
		z._ban_t = 60.0
		z._windows = 1.0
		await _frames(3)
		z.hear(inside)
		var t := await _until(func() -> bool: return z.state == Zombie.State.CROSS, 6.0)
		var whole := not p.is_clear()
		var t1 := await _until(func() -> bool: return p.is_clear(), 3.0)
		var t2 := await _until(func() -> bool: return z.crossed["window"] == 1, 5.0)
		await _frames(20)
		check(t >= 0.0 and whole and t1 > 0.3 and t2 > 0.3 and z.global_position.distance_to(inside) < 2.5 and z.is_on_floor(), "Ventanas: %s rompe el cristal y se cuela" % z.enemy_name,
			"%s %s %s %s en %s, dentro %s" % [t, whole, t1, t2, z.global_position, inside])
		z.queue_free()
	check(w.bad.is_empty(), "Ventanas: nadie pasa por un cristal entero ni por la pared", str(w.bad.slice(0, 4)))
	w.queue_free()


## Los quince accesos de la Fase 2: cada uno, por separado, deja entrar.
func test_entries() -> void:
	var w := _watch()
	var failed := []
	var done := 0
	for e: Dictionary in level.entries:
		level.reset_movables()
		await _frames(3)
		_put_player(level.rooms["trastero"])
		var pos: Vector3 = e["pos"]
		var p: ZombiePortal = null
		for q in ZombiePortal.all:
			if Vector2(q.center().x - pos.x, q.center().z - pos.z).length() < 1.6 and absf(q.center().y - pos.y) < 2.0:
				p = q
		if p == null:
			failed.append("%s sin enlace en %s" % [e["kind"], pos])
			continue
		var n: Vector3 = e["normal"]
		var out := p.a if (p.a - p.center()).dot(n) > 0.0 else p.b
		var into := p.far_end(out)
		var z := _spawn("normal", NavigationServer3D.map_get_closest_point(Enemy.nav_map, out + n * 1.0))
		z._banned = ((1 << 20) - 1) & ~(ZombiePortal.BASE_LAYER | p.layer)
		z._ban_t = 60.0
		z._windows = 1.0
		await _frames(2)
		z.hear(into)
		var t := await _until(func() -> bool: return z.state != Zombie.State.CROSS and z.global_position.distance_to(into) < 0.8, 12.0)
		if t < 0.0 or z.crossed["window" if p.is_window else "door"] != 1:
			failed.append("%s en %s: %s, %s, %s" % [e["kind"], pos, z.global_position, z.state_name(), z.crossed])
		else:
			done += 1
		z.queue_free()
	check(done == 15, "Accesos: entran por los quince", "%d de 15: %s" % [done, failed])
	check(w.bad.is_empty(), "Accesos: sin atravesar nada", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_blocked() -> void:
	_put_player(level.rooms["salón"])
	var d := _door()
	var p := ZombiePortal.all[0]
	d.blocked = true
	await _frames(3)
	var side := p.a if absf(p.a.z) > absf(p.b.z) else p.b
	var z := _spawn("normal", side)
	z._windows = 0.0
	z.hear(level.rooms["salón"])
	z.last_seen_pos = level.rooms["salón"]
	var t := await _until(func() -> bool:
		z.time_since_seen = minf(z.time_since_seen, 1.0)
		return _dist(z) < 3.0, 40.0)
	check(t > 0.0 and not d.is_open and z.crossed["door"] + z.crossed["window"] >= 1, "Bloqueo: con la puerta atrancada busca otra entrada", "%s %s %s" % [t, z.crossed, z.global_position])
	# Se atranca justo cuando la está empujando.
	z.queue_free()
	level.reset_movables()
	await _frames(3)
	z = _spawn("normal", side)
	z._windows = 0.0
	z.hear(level.rooms["salón"])
	await _until(func() -> bool: return z.state == Zombie.State.CROSS, 5.0)
	d.blocked = true
	t = await _until(func() -> bool:
		z.time_since_seen = minf(z.time_since_seen, 1.0)
		return _dist(z) < 3.0, 40.0)
	check(t > 0.0 and not d.is_open, "Bloqueo: si se atranca mientras empuja, recalcula la ruta", "%s %s" % [t, z.global_position])


func test_floors() -> void:
	var w := _watch()
	for id in ZombieTypes.ids("granja"):
		level.reset_movables()
		await _frames(3)
		_put_player(level.rooms["cuarto de los niños"])
		var z := _spawn(id, Vector3(-30, 0, 30))
		z.hear(player.global_position)
		var t := await _until(func() -> bool:
			z.time_since_seen = minf(z.time_since_seen, 1.0)
			return _dist(z) < 2.6, 60.0)
		check(t > 0.0 and z.global_position.y > 3.5, "Plantas: %s entra, sube la escalera y llega arriba" % z.enemy_name, "%s %s %s recolocado %d" % [t, z.global_position, z.state_name(), z.relocations])
		if id == "explosivo":                 # arriba se activa y estalla: no hay vuelta que probar
			t = await _until(func() -> bool: return not is_instance_valid(z), 8.0)
			check(t > 0.0, "Plantas: %s estalla al llegar" % ZombieTypes.TYPES[id]["name"])
			continue
		_put_player(level.rooms["cocina"])
		z.hear(player.global_position)
		z.last_seen_pos = player.global_position
		t = await _until(func() -> bool:
			if z.state != Zombie.State.CHASE and z.state != Zombie.State.CROSS and z.state != Zombie.State.ATTACK:
				z.hear(player.global_position)
			return _dist(z) < 2.6, 45.0)
		check(t > 0.0, "Plantas: %s vuelve a bajar" % z.enemy_name, "%s %s" % [z.global_position, z.state_name()])
		z.queue_free()
	check(w.bad.is_empty(), "Plantas: sin atravesar suelos ni paredes", str(w.bad.slice(0, 4)))
	w.queue_free()


## Doce a la vez contra la casa: llegan todos, por varios sitios y sin apilarse.
func test_crowd() -> void:
	_put_player(level.rooms["salón"])
	var w := _watch()
	var ids := ZombieTypes.ids("granja")
	for i in 12:
		_spawn(ids[i % ids.size()], level.zombie_spawns[i % 11] + Vector3(randf(), 0, randf())).hear(player.global_position)
	var arrived := {}
	var used := {}
	var piled := 0
	var samples := 0
	for i in 60 * 60:
		await get_tree().physics_frame
		var zs := get_tree().get_nodes_in_group("zombies")
		for z: Zombie in zs:
			if z.state != Zombie.State.CHASE and z.state != Zombie.State.ATTACK and z.state != Zombie.State.CROSS and i % 60 == 0:
				z.hear(player.global_position)
			if z.portal:
				used[z.portal] = true
			if _dist(z) < 4.5:
				arrived[z] = true
		if i % 30 == 0 and arrived.size() >= 6:
			for a in zs.size():
				for b in range(a + 1, zs.size()):
					if _dist(zs[a]) < 5.0:
						samples += 1
						if zs[a].global_position.distance_to(zs[b].global_position) < 0.3:
							piled += 1
		if arrived.size() == 12 and i > 600:
			break
	var where := []
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if not arrived.has(z):
			where.append("%s %s %s" % [z.type, z.global_position, z.state_name()])
	check(arrived.size() == 12, "Grupo: los doce llegan hasta el jugador", str(where))
	check(used.size() >= 3, "Grupo: entran por varios sitios a la vez", str(used.size()))
	check(piled < maxi(samples / 25, 2), "Grupo: no se amontonan en el mismo punto", "%d de %d" % [piled, samples])
	check(w.bad.is_empty(), "Grupo: nadie atraviesa nada", str(w.bad.slice(0, 4)))
	w.queue_free()


func test_attack() -> void:
	player.invulnerable = false
	var got := _hits_player()
	for id in ZombieTypes.ids("granja"):
		if id == "explosivo":                 # no pega: su explosión se prueba en zombie_blast_test
			continue
		got.clear()
		player.health = player.health_max
		_put_player(Vector3(0, 0, 25))
		var z := _spawn(id, Vector3(0, 0, 26.4), Vector3.FORWARD)
		z._cool["pounce"] = 99.0
		z._cool["stomp"] = 99.0
		var t := await _until(func() -> bool: return z.state == Zombie.State.ATTACK, 2.0)
		var warned := await _until(func() -> bool: return not got.is_empty(), 3.0)
		var a: Dictionary = z.attack
		check(t >= 0.0 and warned >= float(a["windup"]) - 0.05 and not got.is_empty() and got[0] <= float(a["damage"]) + 0.1 and got[0] > 0.0, "Ataque: %s avisa %.2f s y quita vida" % [z.enemy_name, a["windup"]], "%s %s %s" % [t, warned, got])
		check(float(a["damage"]) < 100.0 * 0.5, "Ataque: %s no mata de un golpe" % z.enemy_name)
		# Apartarse durante el aviso lo evita.
		await _until(func() -> bool: return z.state == Zombie.State.CHASE, 3.0)
		await _until(func() -> bool: return z.state == Zombie.State.ATTACK and z._phase == "windup", 3.0)
		got.clear()
		_put_player(z.global_position + z.global_basis.z * 3.5 + Vector3(2, 0, 0))
		await _until(func() -> bool: return z._phase == "recover", 2.0)
		check(got.is_empty(), "Ataque: %s falla si te apartas a tiempo" % z.enemy_name, str(got))
		z.queue_free()
		await _frames(2)


func test_pounce() -> void:
	player.invulnerable = false
	var got := _hits_player()
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("perro", Vector3(0, 0, 31), Vector3.FORWARD)
	var t := await _until(func() -> bool: return z.state == Zombie.State.ATTACK and z.attack["id"] == "pounce", 2.0)
	var t2 := await _until(func() -> bool: return not got.is_empty(), 2.0)
	check(t >= 0.0 and t2 >= 0.45, "Perro: se agacha, avisa y se abalanza", "%s %s %s" % [t, t2, z.state_name()])
	z.queue_free()
	got.clear()
	_put_player(Vector3(0, 0, 25))
	z = _spawn("perro", Vector3(0, 0, 31), Vector3.FORWARD)
	await _until(func() -> bool: return z._phase == "strike", 3.0)
	_put_player(Vector3(3, 0, 25))
	await _until(func() -> bool: return z._phase == "recover", 2.0)
	check(got.is_empty(), "Perro: el salto va recto y se esquiva con un paso de lado", str(got))
	# Movimiento previsible: en campo abierto no da bandazos.
	z.queue_free()
	_put_player(Vector3(0, 0, 25))
	z = _spawn("perro", Vector3(4, 0, 52), Vector3.FORWARD)
	var turns := 0
	var last := 0.0
	await _frames(30)
	for i in 90:
		await get_tree().physics_frame
		var yaw := z.rotation.y
		if absf(angle_difference(last, yaw)) > 0.12 and i > 0:
			turns += 1
		last = yaw
	check(turns <= 3, "Perro: corre derecho, sin cambios bruscos de dirección", str(turns))


func test_stomp() -> void:
	player.invulnerable = false
	var got := _hits_player()
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("panzer", Vector3(0, 0, 27.4), Vector3.FORWARD)
	z._cool["hammer"] = 99.0
	await _until(func() -> bool: return z.state == Zombie.State.ATTACK, 3.0)
	var ring: bool = z._ring.visible
	await _until(func() -> bool: return z._phase == "recover", 3.0)
	check(ring and got.size() == 1, "Panzer: el pisotón marca el suelo y golpea alrededor", "%s %s" % [ring, got])
	got.clear()
	z._cool["stomp"] = 0.0
	await _until(func() -> bool: return z.state == Zombie.State.CHASE, 3.0)
	z._cool["stomp"] = 0.0
	await _until(func() -> bool: return z.state == Zombie.State.ATTACK and z._t > 0.95, 4.0)
	player.request_jump()
	await _until(func() -> bool: return z._phase == "recover", 3.0)
	check(got.is_empty(), "Panzer: el pisotón se evita saltando", str(got))


## Un disparo real de un arma: rayo desde la cámara al punto indicado.
func _shoot(z: Zombie, at: Vector3, damage: float) -> Dictionary:
	var from := player.global_position + Vector3(0, 1.5, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + (at - from) * 1.3, WeaponController.LAYER_ENEMY)
	var hit := z.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit["collider"] != z:
		return {}
	return z.apply_damage(damage, hit["position"], hit["shape"])


func test_shots() -> void:
	for id in ZombieTypes.ids("granja"):
		_put_player(Vector3(0, 0, 25))
		var z := _spawn(id, Vector3(0, 0, 31), Vector3.FORWARD)
		z.process_mode = Node.PROCESS_MODE_INHERIT
		await _frames(4)
		var head := _shoot(z, z.weak_shape.global_position, 10.0)
		check(head.get("crit", false), "Disparos: %s, la cabeza cuenta doble" % z.enemy_name, str(head))
		var killed := {}
		z.killed.connect(func(_e: Enemy) -> void: killed["yes"] = true)
		var n := 0
		while z.alive and n < 400:
			n += 1
			if _shoot(z, z.global_position + Vector3(0, 0.5 if id == "perro" else 1.25, 0), 20.0).is_empty():
				await _frames(1)
		check(killed.has("yes") and not z.is_in_group("zombies"), "Disparos: %s muere a tiros (%d balas de 20 al pecho)" % [z.enemy_name, n])
		await _frames(100)
		var lying: float = absf(z.visual.rotation.x) + absf(z.visual.rotation.z)
		check(is_instance_valid(z) and lying > 1.2, "Muerte: %s se desploma y se queda en el suelo" % z.enemy_name, str(lying))
		var body: WeakRef = weakref(z)
		z = null
		var t := await _until(func() -> bool: return body.get_ref() == null, 8.0)
		check(t > 0.0, "Muerte: el cuerpo de %s desaparece después" % ZombieTypes.TYPES[id]["name"])


## Las armas del jugador, disparadas de verdad con su gatillo.
func test_weapons() -> void:
	var ctrl := player.weapons
	for i in ctrl.weapons.size():
		_put_player(Vector3(0, 0, 25))
		player.yaw = PI
		player.pitch = 0.0
		var z := _spawn("normal", Vector3(0, 0, 28.0), Vector3.FORWARD)
		z.set_physics_process(false)
		ctrl.select(i)
		ctrl.refill_all()
		await _frames(30)
		for k in 240:
			if not is_instance_valid(z) or z.damage_taken > 0.0:
				break
			player.pitch = -0.12
			ctrl.trigger_down()
			await get_tree().physics_frame
			if k % 40 == 39:
				ctrl.trigger_up()
		ctrl.trigger_up()
		check(not is_instance_valid(z) or z.damage_taken > 0.0, "Armas: %s hiere a los zombis" % ctrl.weapons[i].display_name)
		if is_instance_valid(z):
			z.queue_free()
		await _frames(3)


func test_panel() -> void:
	_put_player(level.rooms["pasillo"])
	var panel: ZombiePanel = game.panel
	var press := func(n: String, row := "") -> void:
		var root: Node = panel.find_child("row_" + row, true, false) if row != "" else panel
		(root.find_child(n, true, false) as Button).pressed.emit()
	press.call("open")
	check(panel.panel.visible, "Herramienta: el botón la abre")
	await _frames(3)
	var screen := game.get_viewport().get_visible_rect() as Rect2
	check(screen.encloses(panel.panel.get_global_rect()), "Herramienta: cabe en la pantalla", str(panel.panel.get_global_rect()))
	check(panel.hud.router.blocked_rects.any(func(f: Callable) -> bool: return (f.call() as Rect2).encloses(panel.panel.get_global_rect())), "Herramienta: tocarla no mueve la cámara ni dispara")
	for id: String in panel.counts:
		while panel.counts[id] > 0:
			press.call("less", id)
	press.call("more", "perro")
	press.call("more", "perro")
	press.call("more", "granjero")
	press.call("spawn")
	await _until(func() -> bool: return director.queue.is_empty(), 10.0)
	var kinds := get_tree().get_nodes_in_group("zombies").map(func(z: Zombie) -> String: return z.type)
	check(kinds.size() == 3 and kinds.count("perro") == 2 and kinds.count("granjero") == 1 and not panel.panel.visible, "Herramienta: genera justo lo pedido", str(kinds))
	press.call("clear")
	await _frames(3)
	check(director.alive() == 0, "Herramienta: QUITAR TODOS los quita")
	var before := player.invulnerable
	press.call("safe")
	check(player.invulnerable != before, "Herramienta: se puede apagar el daño")
	player.invulnerable = before


func test_armor() -> void:
	for id: String in ["acorazado", "panzer"]:
		_put_player(Vector3(0, 0, 25))
		var z := _spawn(id, Vector3(0, 0, 30), Vector3.FORWARD)
		z.set_physics_process(false)
		await _frames(3)
		var part: float = ZombieTypes.TYPES[id]["armor"]
		var chest := _shoot(z, z.global_position + Vector3(0, 1.25, 0), 20.0)
		check(absf(float(chest.get("dealt", 0)) - 20.0 * part) < 0.1, "Blindaje: %s para parte del daño en el pecho" % z.enemy_name, str(chest))
		var thigh: Vector3 = (z.parts["leg_l"] as Node3D).global_transform * Vector3(0, -0.22, 0)
		var leg := _shoot(z, thigh, 20.0)
		check(absf(float(leg.get("dealt", 0)) - 20.0) < 0.1, "Blindaje: %s recibe el daño entero en los muslos" % z.enemy_name, str(leg))
		var face := _shoot(z, z.weak_shape.global_position, 20.0)
		check(face.get("crit", false), "Blindaje: la cara de %s está desprotegida" % z.enemy_name, str(face))
		z.rotation.y += PI
		await _frames(2)
		z._place_head()
		await _frames(2)
		var back := _shoot(z, z.weak_shape.global_position, 20.0)
		check(not back.get("crit", true), "Blindaje: por detrás, el casco de %s protege la cabeza" % z.enemy_name, str(back))
		z.queue_free()


func test_limbs() -> void:
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("normal", Vector3(0, 0, 38), Vector3.FORWARD)
	await _frames(20)
	Dismember.instance.sever(z, "shin_l", Vector3.BACK, 0.5)
	await _frames(40)
	var from := _dist(z)
	check(z.alive and z.crawling and z.parts["head"].global_position.y < 0.9, "Desmembrar: sin una pierna cae y se arrastra", str(z.parts["head"].global_position.y))
	await _frames(180)
	check(_dist(z) < from - 1.5, "Desmembrar: arrastrándose sigue persiguiendo", "%.1f -> %.1f" % [from, _dist(z)])
	Dismember.instance.sever(z, "arm_r", Vector3.RIGHT, 0.5)
	check(z._arm_power() < 1.0, "Desmembrar: con un brazo menos pega más flojo")
	var d := _spawn("perro", Vector3(5, 0, 38), Vector3.FORWARD)
	await _frames(5)
	Dismember.instance.sever(d, "shin_fl", Vector3.BACK, 0.5)
	await _frames(5)
	check(d.mobility < 1.0 and d.alive, "Desmembrar: el perro con tres patas va más lento")


func test_stun() -> void:
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("normal", Vector3(0, 0, 26.5), Vector3.FORWARD)
	await _until(func() -> bool: return z.state == Zombie.State.ATTACK, 2.0)
	z.apply_damage(z.max_health * 0.4, z.global_position + Vector3(0, 1.2, -0.3), 0)
	check(z.state == Zombie.State.STUNNED and z.is_staggered(), "Aturdimiento: un golpe fuerte le corta el ataque", z.state_name())
	var t := await _until(func() -> bool: return z.state == Zombie.State.CHASE or z.state == Zombie.State.ATTACK, 2.0)
	check(t > 0.2, "Aturdimiento: se recupera y sigue", "%s" % t)


func test_gas() -> void:
	player.invulnerable = false
	var got := _hits_player()
	_put_player(Vector3(0, 0, 25))
	var z := _spawn("quimico", Vector3(0, 0, 32), Vector3.FORWARD)
	await _frames(20)
	check(z.leak == 0.0 and ToxicGas.get_for(z).puffs.is_empty(), "Gas: con el traje entero no hay fuga")
	z.apply_damage(10.0, z.global_position + Vector3(0, 1.2, -0.3), 0)
	var small: float = z.leak
	await _frames(5)
	var gas := ToxicGas.get_for(z)
	check(small > 0.0 and not gas.puffs.is_empty() and gas._multi.visible_instance_count > 0, "Gas: al perforarlo empieza a salir, y se ve")
	z.apply_damage(60.0, z.global_position + Vector3(0, 1.2, -0.3), 0)
	check(z.leak > small and ToxicGas.radius_for(z.leak) > ToxicGas.radius_for(small) and ToxicGas.dps_for(z.leak) > ToxicGas.dps_for(small), "Gas: cuanto más roto el traje, más fuga")
	await _frames(40)
	var cloud: Vector3 = gas.puffs.filter(func(p: Dictionary) -> bool: return p["owner"] == z.get_instance_id())[0]["pos"]
	check(Vector2(cloud.x - z.global_position.x, cloud.z - z.global_position.z).length() < 0.2, "Gas: la nube acompaña al zombi")
	var left := gas.puffs.filter(func(p: Dictionary) -> bool: return p["owner"] == 0).size()
	check(left > 0, "Gas: deja gas por donde ha pasado", str(left))
	# Quedarse dentro duele poco a poco.
	z.set_physics_process(false)
	z.leak = 1.0
	got.clear()
	player.health = player.health_max
	for i in 60:
		gas.follow(z, z.global_position + Vector3(0, 1, 0), 1.0)
		_put_player(z.global_position + Vector3(0.9, 0, 0))
		await get_tree().physics_frame
	var worst: float = got.max() if not got.is_empty() else 0.0
	check(got.size() >= 2 and worst < 5.0 and player.health > 85.0, "Gas: quita vida poco a poco y nunca de golpe", "%s vida %.0f" % [got, player.health])
	gas.leave(z.global_position + Vector3(0, 1, 0), 1.0)
	gas.leave(z.global_position + Vector3(0, 1, 0), 1.0)
	check(gas.dps_at(z.global_position + Vector3(0.5, 1, 0)) <= ZombieTypes.GAS_DPS_MAX, "Gas: varias nubes juntas no suman")
	z.queue_free()
	var t := await _until(func() -> bool: return gas.puffs.is_empty(), ZombieTypes.GAS_LIFE + 2.0)
	check(t > 2.0, "Gas: lo que queda atrás se va solo", str(t))


func test_gas_walls() -> void:
	var gas := ToxicGas.get_for(level.get_child(0))
	var p := ZombiePortal.all[0]
	var at := p.a + Vector3(0, 1.0, 0)
	var other := p.b + Vector3(0, 1.0, 0)
	_put_player(level.rooms["trastero"])
	await _frames(3)
	gas.leave(at, 1.0)
	check(gas.dps_at(at) > 0.0 and gas.dps_at(other) == 0.0, "Gas: una puerta cerrada lo para")
	(p.node as FarmDoor).force_open(p.a)
	await _frames(5)
	check((gas.dps_at(other) > 0.0) == ZombieTypes.GAS_THROUGH_OPENINGS, "Gas: por los huecos abiertos, decidido por Sergio")
	var w: ZombiePortal = _windows()[0]
	gas.clear()
	gas.leave(w.a + Vector3(0, 1.4, 0), 1.0)
	check(gas.dps_at(w.b + Vector3(0, 1.4, 0)) == 0.0, "Gas: un cristal entero lo para")


## Un civil de mentira: solo lo que la inteligencia necesita.
class Dummy:
	extends Node3D
	var health := 60.0
	var hidden := false

	func can_be_targeted() -> bool:
		return not hidden

	func take_damage(a: float, _from: Vector3) -> void:
		health -= a


func test_targets() -> void:
	_put_player(Vector3(0, 0, 25))
	var c := Dummy.new()
	c.add_to_group(Zombie.TARGET_GROUP)
	level.add_child(c)
	c.global_position = Vector3(6, 0, 38)
	var z := _spawn("normal", Vector3(2, 0, 44), Vector3.FORWARD)
	var t := await _until(func() -> bool: return z.target == c, 2.0)
	check(t >= 0.0, "Objetivos: entre dos, va a por el más cercano", str(z.target))
	t = await _until(func() -> bool: return c.health < 60.0, 8.0)
	check(t > 0.0, "Objetivos: puede atacar a alguien que no es el jugador")
	c.hidden = true
	t = await _until(func() -> bool: return z.target == player, 3.0)
	check(t >= 0.0, "Objetivos: si se esconde, cambia al jugador", str(z.target))
	c.hidden = false
	c.global_position = z.global_position + Vector3(1.5, 0, 1)
	await _until(func() -> bool: return z.target == c, 3.0)
	c.queue_free()
	t = await _until(func() -> bool: return z.target == player, 3.0)
	check(t >= 0.0, "Objetivos: si desaparece, busca otro", str(z.target))


func test_spawn() -> void:
	check(level.zombie_spawns.size() == 11, "Aparición: once puntos")
	var ok := 0
	_put_player(level.rooms["pasillo"])
	await _frames(20)
	for p in level.zombie_spawns:
		var why := director.problem(p)
		if why == "" or why == "a la vista":
			ok += 1
	check(ok == 11, "Aparición: los once están libres y a cielo abierto", str(ok))
	check(director.problem(level.rooms["salón"]) != "" and director.problem(level.rooms["despacho"]) != "" and director.problem(Vector3(-38, 0.1, -18.5)) != "", "Aparición: nunca dentro de la casa ni del granero")
	_put_player(Vector3(level.zombie_spawns[1]) + Vector3(6, 0, 0))
	await _frames(3)
	check(director.problem(level.zombie_spawns[1]) == "cerca", "Aparición: nunca al lado del jugador")
	# Mirando a un punto despejado.
	var p: Vector3 = level.zombie_spawns[1]
	_put_player(p + Vector3(0, 0, -24))
	player.yaw = PI
	player.pitch = 0.0
	await _frames(20)
	check(director.in_view(p), "Aparición: descarta los puntos que tienes a la vista")
	player.yaw = 0.0
	await _frames(20)
	check(not director.in_view(p), "Aparición: de espaldas sí vale")
	director.points = [3, 5]
	director.request("normal", 6)
	var bad := []
	director.spawned.connect(func(z: Zombie) -> void:
		var near := INF
		for i: int in [3, 5]:
			near = minf(near, z.position.distance_to(level.zombie_spawns[i]))
		if near > 1.0:
			bad.append(z.position), CONNECT_REFERENCE_COUNTED)
	await _until(func() -> bool: return director.queue.is_empty(), 20.0)
	check(director.alive() == 6 and bad.is_empty(), "Aparición: se pueden elegir los puntos", "%d %s" % [director.alive(), bad])


func test_limit() -> void:
	_put_player(level.rooms["trastero"])
	await _frames(5)
	director.max_alive = 5
	director.request("normal", 9)
	await _frames(60 * 8)
	check(director.alive() == 5 and director.queue.size() == 4, "Aparición: respeta el máximo a la vez", "%d vivos, %d en espera" % [director.alive(), director.queue.size()])
	get_tree().get_first_node_in_group("zombies").die()
	await _frames(60 * 2)
	check(director.alive() == 5 and director.queue.size() == 3, "Aparición: al morir uno entra el siguiente", "%d %d" % [director.alive(), director.queue.size()])
	director.clear_all()
	await _frames(3)
	check(director.alive() == 0 and director.queue.is_empty(), "Aparición: se pueden quitar todos")


## El jugador se mueve igual con zombis alrededor que sin ellos.
func test_player() -> void:
	var runs := []
	for with: bool in [false, true]:
		_put_player(Vector3(-20, 0, 45))
		player.yaw = -PI * 0.5
		if with:
			for i in 6:
				_spawn("normal", Vector3(-26, 0, 38 + i * 2.0))
		await _frames(20)
		var from := player.global_position
		player.move_input = Vector2(0, 1)
		await _frames(45)
		player.request_jump()
		var top := 0.0
		for i in 40:
			await get_tree().physics_frame
			top = maxf(top, player.global_position.y)
		player.move_input = Vector2.ZERO
		runs.append([player.global_position.distance_to(from), top])
		await _frames(20)
	check(absf(runs[0][0] - runs[1][0]) < 0.5 and absf(runs[0][1] - runs[1][1]) < 0.1, "Jugador: corre y salta igual con zombis que sin ellos", str(runs))
	var stamina_ok := player.dodge(1)
	check(stamina_ok != false, "Jugador: la esquiva funciona con zombis cerca")
	check(game.hud.move_stick != null and player.weapons.weapons.size() > 0, "Jugador: conserva sus controles y sus armas")
