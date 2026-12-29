extends "res://tests/zombie_waves_test.gd"
## Pruebas del infectado explosivo. Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_blast_test.tscn


func _init() -> void:
	tests = ["looks", "chase", "fuse", "early", "late", "falloff", "civil", "walls", "zombies", "planks", "doors", "limit", "bash"]


## Una zona abierta y vacía, lejos de todo.
const FIELD := Vector3(0, 0, 30)


func _bomb(at: Vector3) -> Zombie:
	director.queue.clear()
	waves.set_physics_process(false)
	return director.spawn("explosivo", at)


func _clean() -> void:
	await super()
	Zombie.climb_share = 0.0
	refuge.start(0)
	await _frames(3)


func test_looks() -> void:
	var z := _bomb(FIELD)
	check(z.parts.has("torso") and z._lamp.get_parent() == z.parts["torso"] and not z.is_armed(), "Aspecto: persona con la carga y el piloto en el pecho")
	var tris := 0
	for m in z.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh is ArrayMesh:
			tris += (m as MeshInstance3D).mesh.get_faces().size() / 3
	check(tris > 1000 and tris < 9000, "Aspecto: dentro del presupuesto de triángulos", str(tris))


func test_chase() -> void:
	_put_player(FIELD, FIELD + Vector3(0, 1, 10))
	var z := _bomb(FIELD + Vector3(0, 0, 16))
	z.face(Vector3.FORWARD, TAU)
	var t := await _until(func() -> bool: return z.is_armed(), 12.0)
	var d := z.global_position.distance_to(player.global_position)
	check(t > 1.0 and d <= ZombieTypes.BLAST_TRIGGER + 0.2, "Persecución: corre hacia el jugador y se activa cerca", "%.1f s, %.1f m" % [t, d])
	z.queue_free()
	refuge.start(1)
	var c: Civilian = refuge.civilians[0]
	c.reset(FIELD + Vector3(0, 0, 6))
	_put_player(Vector3(0, 0, -60), Vector3.ZERO)
	z = _bomb(FIELD + Vector3(0, 0, 14))
	z.face(Vector3.FORWARD, TAU)
	t = await _until(func() -> bool: return z.is_armed(), 14.0)
	check(t >= 0.0 and z.target == c, "Persecución: también va a por los civiles")


func test_fuse() -> void:
	_put_player(FIELD, FIELD + Vector3(0, 1, 10))
	var z := _bomb(FIELD + Vector3(0, 0, 2.5))
	z.face(Vector3.FORWARD, TAU)
	await _until(func() -> bool: return z.is_armed(), 3.0)
	var at := []
	z.connect("exploded", func(p: Vector3) -> void: at.append(p))
	player.invulnerable = false
	var hits := []
	player.damaged.connect(func(a: float, _f: Vector3) -> void: hits.append(a))
	# Escapa andando hacia atrás, sin esquivas ni saltos.
	player.yaw = PI
	player.add_look(0, 0)
	player.move_input = Vector2(0, -1)
	var t := await _until(func() -> bool: return not at.is_empty(), 4.0)
	player.move_input = Vector2.ZERO
	check(absf(t - 2.5) < 0.1, "Detonación: unos 2,5 segundos de aviso", str(t))
	check(hits.is_empty(), "Detonación: alejándose sin más da tiempo a escapar", "%s a %.1f m" % [hits, player.global_position.distance_to(at[0]) if at else -1.0])
	await _frames(20)
	check(not is_instance_valid(z) and director.alive() == 0, "Detonación: del infectado no queda nada en la partida")


func test_early() -> void:
	_put_player(FIELD, FIELD + Vector3(0, 1, 10))
	var z := _bomb(FIELD + Vector3(0, 0, 12))
	var boom := [false]
	z.connect("exploded", func(_p: Vector3) -> void: boom[0] = true)
	z.apply_damage(9999.0, z.global_position + Vector3(0, 1.2, -0.2), 0)
	await _frames(240)
	check(not boom[0], "Muerto antes de activarse: no explota")


func test_late() -> void:
	_put_player(FIELD, FIELD + Vector3(0, 1, 10))
	var z := _bomb(FIELD + Vector3(0, 0, 2.5))
	z.face(Vector3.FORWARD, TAU)
	await _until(func() -> bool: return z.is_armed(), 3.0)
	var boom := [false]
	z.connect("exploded", func(_p: Vector3) -> void: boom[0] = true)
	z.apply_damage(9999.0, z.global_position + Vector3(0, 1.2, -0.2), 0)
	var t := await _until(func() -> bool: return boom[0], 4.0)
	check(t > 2.0 and t < 2.7, "Muerto ya activado: la cuenta sigue y explota", str(t))


func test_falloff() -> void:
	var got := []
	for d: float in [0.8, 2.0, 3.6, 4.6]:
		player.health = player.health_max
		player.invulnerable = false
		var z := _bomb(FIELD)
		z.set_physics_process(false)
		_put_player(FIELD + Vector3(0, 0, d), FIELD)
		await _frames(3)
		_put_player(FIELD + Vector3(0, 0, d), FIELD)
		var was := player.health
		z.call("_explode")
		got.append(was - player.health)
		await _frames(12)
	print("      daño al jugador a 0,8 / 2 / 3,6 / 4,6 m: ", got)
	check(got[0] > got[1] and got[1] > got[2] and got[2] > 0.0 and got[3] == 0.0, "Daño: baja con la distancia y fuera de 4 m no llega", str(got))
	check(got[0] < 100.0, "Daño: un jugador sano sobrevive a una explosión", str(got[0]))


func test_civil() -> void:
	refuge.start(1)
	refuge.protect(false)
	var c: Civilian = refuge.civilians[0]
	c.reset(FIELD + Vector3(0.6, 0, 0))
	c.set_physics_process(false)
	var z := _bomb(FIELD)
	z.set_physics_process(false)
	await _frames(3)
	z.call("_explode")
	check(c.alive and c.health < 70.0, "Civil: uno sano queda malherido, pero vivo", str(c.health))
	await _frames(12)
	z = _bomb(FIELD)
	z.set_physics_process(false)
	await _frames(3)
	z.call("_explode")
	check(not c.alive, "Civil: ya herido, otra explosión sí lo mata")
	await _until(func() -> bool: return get_tree().paused, 6.0)
	get_tree().paused = false


func _outer(window: bool) -> ZombiePortal:
	for p in ZombiePortal.all:
		if p.is_window == window and p.is_outer() and p.barricade and absf(p.a.y) < 0.6 and absf(p.b.y) < 0.8:
			return p
	return null


## Los dos lados del acceso: [fuera, dentro].
func _sides(p: ZombiePortal) -> Array:
	var n := p.barricade.global_basis.z
	var c := p.center()
	c.y = 0.4
	return [c - n * 1.3, c + n * 1.3]


func test_walls() -> void:
	var p := _outer(true)
	var side := (p.barricade.global_basis.x).normalized() * 2.2
	var s := _sides(p)
	var z := _bomb(s[0] + side)
	z.set_physics_process(false)
	await _frames(2)
	z.global_position = s[0] + side
	var at: Vector3 = z.global_position + Vector3(0, 1, 0)
	check(ZombieBlast.cover(z, at, at + p.barricade.global_basis.z * 2.6) == 0.0, "Paredes: paran la explosión")
	z.queue_free()


func test_zombies() -> void:
	_put_player(Vector3(0, 0, -60), Vector3.ZERO)
	var near: Zombie = director.spawn("normal", FIELD + Vector3(1.2, 0, 0))
	var far := director.spawn("panzer", FIELD + Vector3(-2.5, 0, 0))
	var out := director.spawn("normal", FIELD + Vector3(0, 0, 7))
	var z := _bomb(FIELD)
	for o: Zombie in [near, far, out, z]:
		o.set_physics_process(false)
	await _frames(3)
	z.call("_explode")
	await _frames(3)
	check(not near.alive and far.alive and far.health < far.max_health and out.health == out.max_health, "Zombis: mata a los de al lado, hiere a los grandes y no toca a los lejanos")
	await _frames(20)


func test_planks() -> void:
	var p := _outer(true)
	for i in RefugeConfig.PLANKS:
		p.barricade.begin(i)
		p.barricade.finish(i)
	var had := p.barricade.count()
	var s := _sides(p)
	var z := _bomb(s[0])
	z.set_physics_process(false)
	await _frames(2)
	z.global_position = s[0]
	z.call("_explode")
	var hurt := p.barricade.planks.filter(func(k: BarricadePlank) -> bool: return k != null and k.fraction() < 1.0).size()
	check(had == RefugeConfig.PLANKS and (p.barricade.count() < had or hurt > 0), "Barricadas: la explosión las rompe o las deteriora", "%d de %d, %d dañados" % [p.barricade.count(), had, hurt])
	check((p.node as FarmWindow).broken, "Barricadas: y revienta el cristal")
	await _frames(12)


func test_doors() -> void:
	var p := _outer(false)
	var door := p.node as FarmDoor
	var was: float = door.get("health")
	var s := _sides(p)
	var z := _bomb(s[0])
	z.set_physics_process(false)
	await _frames(2)
	z.global_position = s[0]
	z.call("_explode")
	check(float(door.get("health")) < was, "Puertas: les hace daño", "%s -> %s" % [was, door.get("health")])
	await _frames(12)


func test_limit() -> void:
	_put_player(Vector3(0, 0, -60), Vector3.ZERO)
	director.limits = {"explosivo": 1}
	director.max_alive = 10
	director.queue.append_array(["explosivo", "explosivo", "normal", "explosivo", "normal"] as Array[String])
	var most := 0
	for i in 600:
		await get_tree().physics_frame
		get_tree().call_group("zombies", "set_physics_process", false)      # quietos: que ninguno llegue a estallar
		most = maxi(most, director.count_of("explosivo"))
	check(most == 1 and director.count_of("normal") == 2 and director.queue.size() == 2, "Aparición: nunca más de uno a la vez, y los demás no se quedan esperando", "%d, cola %s" % [most, director.queue])
	director.clear_all()


## Con todo tapiado golpea los tablones como los demás hasta tener a alguien cerca.
func test_bash() -> void:
	refuge.start(1)
	var c: Civilian = refuge.civilians[0]
	c.reset(level.rooms["salón"])
	for p in ZombiePortal.all:
		if p.barricade and p.is_outer():
			for i in RefugeConfig.PLANKS:
				p.barricade.begin(i)
				p.barricade.finish(i)
	_put_player(Vector3(0, 0, -70), Vector3.ZERO)
	var z := _bomb(_sides(_outer(false))[0] + _outer(false).barricade.global_basis.z * -6.0)
	z.target = c
	z.hear(c.global_position)
	director.hunt = true
	var boom := [false]
	z.connect("exploded", func(_p: Vector3) -> void: boom[0] = true)
	var hurt := func() -> bool:
		return boom[0] or ZombiePortal.all.any(func(p: ZombiePortal) -> bool: return p.barricade != null and p.barricade.planks.any(func(k: BarricadePlank) -> bool: return k != null and k.fraction() < 1.0))
	var t := await _until(hurt, 40.0)
	director.hunt = false
	check(t >= 0.0, "Barricadas: con la casa tapiada también la ataca", str(t))
