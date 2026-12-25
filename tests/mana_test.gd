extends Node
## Pruebas del Maná: enemigos, contenedores, encuentros, partículas, contador, guardado y rendimiento.
## Ejecutar:  godot --headless --path . res://tests/mana_test.tscn

const MainScript := preload("res://scripts/main.gd")

var failures := 0
var passed := 0
var main: Node
var orbs: ManaOrbs


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("" if cond or detail == "" else "  -> " + detail))


func _ready() -> void:
	_run.call_deferred()


func _open(level: String) -> void:
	if main:
		main.queue_free()
		await get_tree().process_frame
	MainScript.level_kind = level
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	main.player.invulnerable = true
	orbs = main.mana_drops.orbs
	for i in 5:
		await get_tree().physics_frame


## Espera a que lleguen todas, con un tope de segundos.
func _arrive(limit := 3.0) -> float:
	var t := 0.0
	while orbs.count > 0 and t < limit:
		await get_tree().process_frame
		t += get_process_delta_time()
	return t


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.new_game()
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	await test_training()
	ManaDrops.training_gives = true
	await _open("test")
	await test_enemies()
	await test_orbs()
	await test_full_pool()
	await test_performance()
	await _open("foundry")
	await test_containers()
	await test_leaving()
	await _open("nivel1")
	await test_encounter()
	main.queue_free()
	await get_tree().process_frame
	Settings.reset_all()
	Progression.new_game()
	print("\n==== MANÁ: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Fuera de la campaña no se gana Maná.
func test_training() -> void:
	for zone: String in ["test", "foundry", "ronin"]:
		await _open(zone)
		var boxes := get_tree().get_nodes_in_group("targets").filter(func(t: Node) -> bool: return t is ManaContainer)
		var e: Enemy = main.arena.spawn("condenado", Vector3(0, 0.5, -8))
		e.apply_damage(99999.0, e.global_position, -1)
		await get_tree().physics_frame
		check(not e.alive and orbs.count == 0 and Progression.mana() == 0 and boxes.is_empty(), "%s: los entrenamientos no dan Maná ni tienen contenedores" % zone, str([e.alive, orbs.count, Progression.mana(), boxes.size()]))


func test_enemies() -> void:
	var known := true
	for kind in ["condenado", "desgarrador", "calavera", "verdugo", "ejecutor", "loupoli", "depredador", "juggernaut", "ninja", "guardian", "grandullon", "ronin"]:
		known = known and ManaConfig.enemy(kind) > 0
	check(known, "Todos los enemigos y jefes tienen su cantidad configurada")
	for kind in ["condenado", "verdugo"]:
		var before := Progression.mana()
		var e: Enemy = main.arena.spawn(kind, Vector3(0, 0.5, -12))
		e.apply_damage(99999.0, e.global_position, -1)
		e.die()
		e.killed.emit(e)   # un segundo aviso de la misma muerte
		check(orbs.pending() == ManaConfig.enemy(kind) and Progression.mana() == before, "%s: suelta su Maná una sola vez y no se suma hasta llegar" % kind)
		await _arrive()
		check(Progression.mana() == before + ManaConfig.enemy(kind), "%s: el Maná llega completo" % kind)
	main.arena.spawn("condenado", Vector3(0, 0.5, -12))
	main.arena.stop()
	check(orbs.count == 0, "Retirar enemigos al reiniciar no da Maná")


func test_orbs() -> void:
	var before := Progression.mana()
	var seen := {}
	orbs.burst(Vector3(0, 1, -30), 9)
	for i in orbs.count:
		seen[orbs._color[i]] = orbs._value[i]
	check(seen == {0: 1, 1: 1, 2: 1}, "Los tres colores aparecen y valen lo mismo", str(seen))
	# El jugador se aleja a toda velocidad y atraviesa el mapa: tienen que alcanzarlo.
	var side := 0.0
	var t := 0.0
	while orbs.count > 0 and t < 3.0:
		main.player.global_position = Vector3(sin(t * 3.0) * 25.0, 1, 25)
		await get_tree().process_frame
		t += get_process_delta_time()
		for i in orbs.count:
			if orbs._age[i] > 0.0:
				var mid := orbs._from[i].lerp(orbs._target(), 0.5)
				side = maxf(side, orbs._pos[i].distance_to(Geometry3D.get_closest_point_to_segment(orbs._pos[i], orbs._from[i], orbs._target())))
	check(orbs.count == 0 and Progression.mana() == before + 9, "Alcanzan al jugador en movimiento y suman a un único contador")
	check(side > 0.5, "La trayectoria es curva (se separa %.1f m de la recta)" % side)
	check(t < 1.8, "Llegan rápido (%.2f s)" % t)
	check(main.hud.mana_counter.is_visible_in_tree() and not orbs.is_processing(), "Contador visible en partida y sin coste cuando no hay partículas")


func test_full_pool() -> void:
	for level in 3:
		Settings.values["effects_level"] = level
		var before := Progression.mana()
		var most := 0
		for i in 40:
			orbs.burst(Vector3(i - 20, 1, -10), 37, i % 10 == 0)
			most = maxi(most, orbs.count)
		check(most <= ManaOrbs.MAX_ORBS[level] and orbs.pending() == 40 * 37, "Efectos %d: tope de %d partículas sin perder Maná" % [level, most])
		await _arrive()
		check(Progression.mana() == before + 40 * 37, "Efectos %d: llega todo" % level)


func test_performance() -> void:
	Settings.values["effects_level"] = 2
	# Solo el cálculo de las partículas, con la reserva llena.
	var total := 0
	var frames := 0
	for r in 5:
		for i in 12:
			orbs.burst(Vector3(i * 3 - 18, 1, -30), 60, true)
		for f in 30:
			var t0 := Time.get_ticks_usec()
			orbs._process(1.0 / 60.0)
			total += Time.get_ticks_usec() - t0
			frames += 1
		orbs.collect_all()
	var ms := total / 1000.0 / frames
	check(ms < 1.0, "Rendimiento: %.3f ms por fotograma con la reserva llena" % ms)
	var t1 := Time.get_ticks_usec()
	for i in 20:
		Settings.save_settings()
	print("[rendimiento] guardar la partida: %.2f ms" % ((Time.get_ticks_usec() - t1) / 20000.0))
	# Diez enemigos que mueren a la vez.
	var before := Progression.mana()
	var expected := 0
	var list: Array[Enemy] = []
	for i in 10:
		var kind: String = ["condenado", "desgarrador", "calavera", "verdugo", "ejecutor"][i % 5]
		expected += ManaConfig.enemy(kind)
		list.append(main.arena.spawn(kind, Vector3(i * 3 - 15, 0.5, -20)))
	for e in list:
		e.apply_damage(99999.0, e.global_position, -1)
	await _arrive()
	check(Progression.mana() == before + expected, "Diez muertes a la vez: llega todo el Maná")


func _containers() -> Array:
	return main.mana_drops.get_children().filter(func(n: Node) -> bool: return n is ManaContainer and not n.is_queued_for_deletion())


func test_containers() -> void:
	var boxes := _containers()
	check(boxes.size() == ManaConfig.CONTAINERS["foundry"].size(), "Contenedores colocados en la Fundición")
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state if main is Node3D else null
	for b: ManaContainer in boxes:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = (b.get_child(b.get_child_count() - 1) as CollisionShape3D).shape
		q.transform = Transform3D(Basis(), b.global_position + Vector3(0, 0.7 if b.kind == "contenedor" else 0.98, 0))
		q.exclude = [b.get_rid()]
		q.collision_mask = 1
		var ray := PhysicsRayQueryParameters3D.create(b.global_position + Vector3(0, 0.3, 0), b.global_position - Vector3(0, 0.3, 0), 1, [b.get_rid()])
		check(space.intersect_shape(q).is_empty() and not space.intersect_ray(ray).is_empty(), "Contenedor en %s: apoyado y sin chocar con el mapa" % b.position)
	var ctrl: WeaponController = main.player.weapons
	# Disparo.
	var before := Progression.mana()
	var box: ManaContainer = boxes[0]
	var amount := ManaConfig.object(box.kind)
	ctrl.damage_hit({"collider": box, "position": box.global_position, "normal": Vector3.UP}, 1.0)
	check(not box.on_hit() and orbs.pending() == amount, "Contenedor: se rompe de un disparo y no da dos veces")
	await _arrive()
	check(Progression.mana() == before + amount, "Contenedor: su Maná llega al contador")
	# Cuerpo a cuerpo.
	box = boxes[3]
	main.player.global_position = box.global_position + Vector3(-1.8, 0, 0)
	main.player.yaw = -PI / 2.0
	main.player.pitch = -0.4
	main.player.add_look(0, 0)
	await get_tree().physics_frame
	ctrl.melee_sweep(3.0, 120.0, 10.0)
	check(not box in _containers(), "Contenedor: se rompe cuerpo a cuerpo")
	# Explosión.
	box = boxes[5]
	ctrl.area_damage(box.global_position + Vector3(0, 0, 2), 4.0, 10.0)
	check(not box in _containers(), "Contenedor: se rompe con una explosión")
	await _arrive()


func test_leaving() -> void:
	var before := Progression.mana()
	orbs.burst(Vector3(0, 1, -20), 50)
	await get_tree().process_frame
	main.queue_free()
	await get_tree().process_frame
	main = null
	Settings.load_settings()
	check(Progression.mana() == before + 50, "Salir con partículas en el aire: se cobran y se guardan")


func test_encounter() -> void:
	var c: Campaign = main.campaign
	var last: int = c.level.encounters.size() - 1
	var before := Progression.mana()
	c.encounter_cleared.emit(0)
	check(Progression.mana() == before, "Encuentro sin recompensa configurada: no da nada")
	c.encounter_cleared.emit(last)
	c.encounter_cleared.emit(last)
	check(Progression.mana() == before + ManaConfig.encounter("nivel1", last, last + 1), "Encuentro final: recompensa adicional una sola vez")
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.load_settings()
	c.encounter_cleared.emit(last)
	check(Progression.mana() == before + ManaConfig.ENCOUNTERS["nivel1"][ManaConfig.FINAL], "Encuentro final: al reabrir el juego sigue cobrada")
