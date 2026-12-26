extends Node
## Pruebas del mapa Fundición Ceniza-4 y de los brazos en primera persona (Fase 6).
## Ejecutar:  godot --headless --path . res://tests/foundry_test.tscn

var main: Node
var player: Player
var level: FoundryLevel
var failures := 0
var passed := 0
var results: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		results.append("OK    " + name)
	else:
		failures += 1
		results.append("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _reset(pos: Vector3, yaw: float) -> void:
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.respawn()
	player.global_position = pos
	player.yaw = yaw
	player.pitch = 0
	player.add_look(0, 0)
	player.velocity = Vector3.ZERO
	await _frames(2)
	for i in 120:
		if player.is_on_floor():
			break
		await get_tree().physics_frame


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "foundry"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	level = main.level
	player.invulnerable = true

	await test_spawn()
	await test_floor_has_no_holes()
	await test_wallrun_walls()
	await test_shutters_need_slide()
	await test_ledge_needs_double_jump()
	await test_trench_escape()
	await test_arms_react()
	await test_protagonist()
	await test_body_reacts()
	await test_enemies_not_stuck()
	await test_performance()

	print("\n==== RESULTADOS FUNDICIÓN ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func test_spawn() -> void:
	await _frames(30)
	var p := player.global_position
	check(player.is_on_floor() and absf(p.y) < 0.2 and p.distance_to(FoundryLevel.PLAYER_START) < 1.0,
		"F: la partida empieza en el muelle, de pie sobre el suelo (%s)" % str(p.snapped(Vector3.ONE * 0.1)))


## Rayos hacia abajo cada 2 m por todo el mapa: siempre hay suelo (o fondo de foso).
func test_floor_has_no_holes() -> void:
	var space := level.get_world_3d().direct_space_state
	var holes: Array[String] = []
	var x := -55.0
	while x <= 55.0:
		var z := -47.0
		while z <= 15.0:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, -20, z), WeaponController.LAYER_WORLD)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit["position"].y < -3.2:
				holes.append("(%d, %d)" % [x, z])
			z += 2.0
		x += 2.0
	check(holes.is_empty(), "F: el suelo no tiene agujeros (rejilla de 2 m, %s puntos con hueco)" % holes.size(), str(holes.slice(0, 8)))


## Cada pared ámbar admite wall-run: correr junto a ella, saltar y engancharse.
func test_wallrun_walls() -> void:
	var ok_count := 0
	var bad: Array[String] = []
	for wall in level.wallrun_walls:
		var shape := _box_of(wall)
		var size := shape.size
		var c := wall.global_position
		var along_x := size.x >= size.z
		var worked := false
		for side in [1.0, -1.0]:
			for end in [-1.0, 1.0]:
				if worked:
					break
				var normal: Vector3 = Vector3(0, 0, side) if along_x else Vector3(side, 0, 0)
				var axis: Vector3 = Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
				var half_len: float = (size.x if along_x else size.z) * 0.5
				var half_t: float = (size.z if along_x else size.x) * 0.5
				var start: Vector3 = c + axis * end * (half_len + 1.5) + normal * (half_t + 1.6)
				start.y = 0.1
				if not await _try_wallrun(start, -axis * end, normal):
					continue
				worked = true
		if worked:
			ok_count += 1
		else:
			bad.append(str(c.snapped(Vector3.ONE)))
	check(bad.is_empty(), "F: las %d paredes ámbar admiten wall-run (%d funcionan)" % [level.wallrun_walls.size(), ok_count], str(bad))


func _box_of(body: StaticBody3D) -> BoxShape3D:
	for ch in body.get_children():
		if ch is CollisionShape3D:
			return ch.shape
	return null


func _try_wallrun(start: Vector3, run_dir: Vector3, wall_out: Vector3) -> bool:
	# Debe haber suelo firme donde empieza (no un foso).
	var space := level.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(start + Vector3(0, 5, 0), start + Vector3(0, -10, 0), WeaponController.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	if hit.is_empty() or absf(hit["position"].y) > 0.3:
		return false
	await _reset(start, atan2(-run_dir.x, -run_dir.z))
	# Corre a lo largo y hacia la pared (que está en -wall_out).
	var basis := player.global_transform.basis
	var want := (run_dir - wall_out * 0.45).normalized()
	var local := basis.inverse() * want
	player.move_input = Vector2(local.x, -local.z).normalized()
	await _frames(6)
	player.request_jump()
	for i in 70:
		await get_tree().physics_frame
		if player.is_wall_running:
			player.move_input = Vector2.ZERO
			return true
	player.move_input = Vector2.ZERO
	return false


func test_shutters_need_slide() -> void:
	# Andando contra la primera persiana (x = -14) no se pasa.
	await _reset(Vector3(-17, 0.1, 9), -PI / 2.0)
	player.move_input = Vector2(0, 1)
	await _frames(60)
	var blocked := player.global_position.x < -14.2
	# Deslizando sí se pasa.
	await _reset(Vector3(-18, 0.1, 9), -PI / 2.0)
	player.move_input = Vector2(0, 1)
	await _frames(4)
	player.start_slide()
	await _frames(30)
	var passed_under := player.global_position.x > -13.8
	player.stop_slide()
	player.move_input = Vector2.ZERO
	check(blocked and passed_under, "F: las persianas solo se cruzan deslizándose (de pie x=%.1f)" % player.global_position.x, "blocked=%s passed=%s" % [blocked, passed_under])


## Como haría un jugador: una vez encima de la repisa, tira del joystick hacia atrás para frenar.
func _brake_over_ledge() -> void:
	if player.global_position.x > -24.5:
		player.move_input = Vector2(0, -1)


func test_ledge_needs_double_jump() -> void:
	# Un salto no basta para subir a la repisa de 2,6 m; el doble salto sí.
	await _reset(Vector3(-28.0, 0.1, 9), -PI / 2.0)
	player.move_input = Vector2(0, 1)
	await _frames(2)
	player.request_jump()
	var max_single := 0.0
	var single_on_top := false
	for i in 60:
		await get_tree().physics_frame
		_brake_over_ledge()
		max_single = maxf(max_single, player.global_position.y)
		if player.is_on_floor() and player.global_position.y > 2.5:
			single_on_top = true
	await _reset(Vector3(-28.0, 0.1, 9), -PI / 2.0)
	player.move_input = Vector2(0, 1)
	await _frames(2)
	player.request_jump()
	await _frames(14)
	player.request_double_jump()
	var double_on_top := false
	for i in 60:
		await get_tree().physics_frame
		_brake_over_ledge()
		if player.is_on_floor() and player.global_position.y > 2.5:
			double_on_top = true
			break
	player.move_input = Vector2.ZERO
	check(not single_on_top and double_on_top, "F: la repisa de 2,6 m pide doble salto (un salto llega a %.1f m)" % max_single, "single=%s double=%s" % [single_on_top, double_on_top])


func test_trench_escape() -> void:
	await _reset(Vector3(-31, -1.4, 9), -PI / 2.0)
	player.move_input = Vector2(0, 1)
	await _frames(3)
	player.request_jump()
	await _frames(50)
	player.move_input = Vector2.ZERO
	check(player.global_position.y > -0.2, "F: si caes a la zanja de 1,5 m puedes salir saltando")


func test_protagonist() -> void:
	var r: ProtagonistModel = main.level.robot
	r.showcase = false
	r.set_process(false)
	for p: String in ProtagonistModel.POSES:
		r.set_pose(p, 0.0)
		for i in 20:
			r.advance(1.0 / 60.0)
		var low := r._lowest_sole()
		if p in ["jump", "double_jump", "fall"]:
			check(low > 0.05, "Protagonista: en la pose %s los pies están en el aire (%.2f m)" % [p, low])
		else:
			check(low > -0.02 and low < 0.08, "Protagonista: en la pose %s la suela toca el suelo (%.2f m)" % [p, low])
	r.set_process(true)
	r.showcase = true


func test_body_reacts() -> void:
	var m := player.body.model
	check(m.find_child("head", true, false) == null and m.find_child("fore_l", true, false) == null, "Cuerpo: en primera persona no hay cabeza ni brazos que tapen la vista")
	await _reset(Vector3(-50, 0.1, 6), -PI / 2.0)
	await _frames(20)
	check(m.pose == "idle", "Cuerpo: quieto, en reposo", m.pose)
	player.move_input = Vector2(0, 1)
	await _frames(20)
	var a := m.phase
	await _frames(4)
	check(m.pose == "run" and m.phase != a, "Cuerpo: las piernas corren", m.pose)
	player.start_slide()
	await _frames(15)
	var foot := m.joints["foot_r"] as Node3D
	var ahead := -(player.global_transform.affine_inverse() * foot.global_position).z
	check(m.pose == "slide" and ahead > 0.5, "Cuerpo: al deslizar la pierna va por delante (%.2f m)" % ahead, m.pose)
	player.stop_slide()
	player.move_input = Vector2.ZERO
	await _reset(Vector3(-50, 0.1, 6), -PI / 2.0)
	await _frames(20)
	player.request_jump()
	await _frames(6)
	var up := m.pose
	var down := ""
	for i in 60:
		await get_tree().physics_frame
		if player.velocity.y < -3.0:
			down = m.pose
	check(up == "jump" and down == "fall", "Cuerpo: salta y cae", "%s, %s" % [up, down])
	await _frames(40)
	player.global_position.y += 5.0
	var landed := false
	for i in 90:
		await get_tree().physics_frame
		landed = landed or m.pose == "land"
	check(landed, "Cuerpo: encaja la caída desde 5 m")


func test_arms_react() -> void:
	var arms := player.arms
	await _reset(Vector3(-50, 0.1, 6), -PI / 2.0)
	await _frames(20)
	var rest_l := arms.left.position
	var rest_r := arms.right.position
	# Correr: balanceo.
	player.move_input = Vector2(0, 1)
	var min_y := 9.0
	var max_y := -9.0
	for i in 40:
		await get_tree().physics_frame
		min_y = minf(min_y, arms.right.position.y)
		max_y = maxf(max_y, arms.right.position.y)
	check(max_y - min_y > 0.005, "Brazos: se balancean al correr (%.3f m)" % (max_y - min_y))
	# Deslizar: la mano izquierda baja al suelo y saca chispas.
	var sparks0 := arms.sparks_emitted
	player.start_slide()
	await _frames(20)
	check(arms.left.position.y < rest_l.y - 0.12 and arms.sparks_emitted > sparks0, "Brazos: al deslizar la mano izquierda baja al suelo y saca chispas (%.2f m, %d chispas)" % [arms.left.position.y - rest_l.y, arms.sparks_emitted - sparks0])
	check(arms.heat > 0.3, "Brazos: las placas del antebrazo se calientan al deslizar (%.2f)" % arms.heat)
	player.stop_slide()
	player.move_input = Vector2.ZERO
	# Saltar: los brazos suben.
	await _reset(Vector3(-50, 0.1, 6), -PI / 2.0)
	await _frames(20)
	var y0 := arms.right.position.y
	player.request_jump()
	var top := -9.0
	for i in 8:
		await get_tree().physics_frame
		await get_tree().process_frame
		top = maxf(top, arms.right.position.y)
	check(top > y0 + 0.01, "Brazos: suben al saltar (+%.3f m)" % (top - y0))
	await _frames(60)
	# Disparar: retroceso.
	player.weapons.select(0)
	await get_tree().process_frame
	player.weapons.cooldown = 0.0
	player.weapons.trigger_down()
	player.weapons.trigger_up()
	await get_tree().process_frame
	check(arms.recoil > 0.05, "Brazos: retroceso al disparar (%.2f)" % arms.recoil)
	# Cambiar de arma: bajada rápida y modelo nuevo, sin bloquear el disparo.
	var before := arms.weapon_root.get_child(0)
	player.weapons.select(2)
	var dipping := arms.swap_timer > 0.0
	var t := 0
	while arms.swap_timer > 0.0 and t < 60:
		await get_tree().process_frame
		t += 1
	await get_tree().process_frame
	var after: Node = arms.weapon_root.get_child(arms.weapon_root.get_child_count() - 1)
	check(dipping and after != before and t < 30, "Brazos: cambiar de arma baja y sube el arma en ~0,14 s con el modelo nuevo")
	# Estamina en la muñeca.
	player.stamina = 20.0
	await get_tree().process_frame
	var lit := 0
	for l in arms.stamina_lights:
		if l.material_override is StandardMaterial3D and (l.material_override as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			lit += 1
	check(lit == 1, "Brazos: la muñeca muestra la estamina (20 %% = %d de 3 luces)" % lit)
	player.stamina = Player.STAMINA_MAX
	# Wall-run con la pared a la izquierda: la mano izquierda se apoya en ella.
	player.weapons.select(0)  # con la Minigun no se puede correr por la pared
	var wall: StaticBody3D = level.wallrun_walls[1]  # paralela oeste (x -27.6)
	var ok := await _try_wallrun(Vector3(-25.6, 0.1, -14.5), Vector3(0, 0, -1), Vector3(1, 0, 0))
	await _frames(10)
	var lx := arms.left.position.x - rest_l.x
	check(ok and player.is_wall_running and lx < -0.15, "Brazos: en el wall-run la mano apoya en la pared (%.2f m hacia ella)" % lx, "ok=%s wr=%s wall=%s" % [ok, player.is_wall_running, str(wall.global_position)])
	await _frames(60)


func test_enemies_not_stuck() -> void:
	var spots := {"muelle junto a la puerta": Vector3(48, 0.1, 9), "centro de la nave": Vector3(0, 0.1, -10.0 + 8.0),
		"torre grúa": Vector3(2, 6.1, -24), "cinta": Vector3(49, 0.1, -30)}
	for spot in spots:
		main.arena.stop()
		await _frames(2)
		player.global_position = spots[spot]
		player.velocity = Vector3.ZERO
		var i := 0
		for k in ["desgarrador", "desgarrador", "verdugo", "condenado", "condenado", "calavera", "ejecutor"]:
			var pnt: Vector3 = Arena.spawn_list[i % Arena.spawn_list.size()]
			i += 3
			main.arena.spawn(k, pnt).global_position = pnt
		var last := {}
		var path := {}  # recorrido acumulado (no desplazamiento: los que disparan van y vienen de lado)
		var prev := {}
		var stuck: Array[String] = []
		for t in 12 * 60:
			await get_tree().physics_frame
			player.global_position = spots[spot]
			player.velocity = Vector3.ZERO
			for e: Enemy in main.arena.alive_enemies:
				var eid: int = e.get_instance_id()
				if prev.has(eid):
					path[eid] = float(path.get(eid, 0.0)) + e.global_position.distance_to(prev[eid])
				prev[eid] = e.global_position
			if t % 180 == 179 and t > 200:
				for e: Enemy in main.arena.alive_enemies:
					var id: int = e.get_instance_id()
					var d: float = Vector2(e.global_position.x - player.global_position.x, e.global_position.z - player.global_position.z).length()
					var ranged_ok := not (e is Desgarrador) and e.can_see_player()
					var waiting_below := player.global_position.y - e.global_position.y > 2.0 and d < 12.0
					if last.has(id) and (float(path.get(id, 0.0)) < 0.5 or (e is Desgarrador and e.global_position.distance_to(last[id]) < 0.5)) and d > 4.0 and not ranged_ok and not waiting_below:
						stuck.append("%s en %s" % [e.enemy_name, str(e.global_position.snapped(Vector3.ONE))])
					last[id] = e.global_position
					path[id] = 0.0
		var out := 0
		for e: Enemy in main.arena.alive_enemies:
			if e.global_position.y < -3.5 or absf(e.global_position.x) > 56.0 or e.global_position.z < -48.0 or e.global_position.z > 16.0:
				out += 1
		check(stuck.is_empty() and out == 0, "F: ningún enemigo se atasca ni se sale del mapa (jugador en %s)" % spot, str(stuck) + " fuera=%d" % out)
	main.arena.stop()


func test_performance() -> void:
	player.global_position = Vector3(0, 0.1, -2)
	var meshes := 0
	var lights := 0
	for n in level.find_children("*", "", true, false):
		if n is MeshInstance3D:
			meshes += 1
		elif n is Light3D:
			lights += 1
	for k in 10:
		var p: Vector3 = Arena.spawn_list[k % Arena.spawn_list.size()]
		main.arena.spawn(["condenado", "desgarrador", "calavera", "verdugo", "ejecutor"][k % 5], p).global_position = p
	var sum := 0.0
	for i in 120:
		await get_tree().physics_frame
		sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	print("FUNDICIÓN: %d mallas, %d luces, física %.2f ms con 10 enemigos" % [meshes, lights, sum / 120.0])
	check(sum / 120.0 < 8.0 and lights <= 10, "F: rendimiento de la lógica en el mapa con 10 enemigos: %.2f ms por paso en esta CPU (%d mallas, %d luces)" % [sum / 120.0, meshes, lights])
	main.arena.stop()
