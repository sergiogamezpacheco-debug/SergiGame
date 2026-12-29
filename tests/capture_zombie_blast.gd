extends "res://tests/capture_zombie_upgrade.gd"
## Capturas del infectado explosivo y del modo espectador (v0.61.0), y tiempo de cálculo con PERF=1.
## OUT=/tmp/z xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/capture_zombie_blast.tscn


func _run() -> void:
	Explore.playing = true
	await super()


## Se aprovecha el guion de las capturas anteriores: aquí solo hay una.
func _climb() -> void:
	game.waves.set_physics_process(false)
	director.hunt = false
	var at := Vector3(0, 0, 30)
	_put(at + Vector3(0, 0, 12))
	var z := director.spawn("explosivo", at)
	z.face(Vector3.BACK, TAU)
	z.set_physics_process(false)
	await _wait(20)
	z._lamp.visible = true
	await _shot("1_frente", at + Vector3(0.5, 1.45, 1.9), at + Vector3(0, 1.05, 0))
	await _shot("2_espalda", at + Vector3(-0.9, 1.5, -1.9), at + Vector3(0, 1.05, 0))
	var others: Array = []
	for d: Array in [["normal", -1.6], ["quimico", 1.6], ["granjero", 3.2]]:
		var o := director.spawn(d[0], at + Vector3(d[1], 0, 0))
		o.face(Vector3.BACK, TAU)
		o.set_physics_process(false)
		others.append(o)
	await _wait(10)
	await _shot("3_lejos", at + Vector3(0.8, 1.7, 13), at + Vector3(0.8, 1.0, 0))
	z.set_physics_process(true)
	_put(at + Vector3(0, 0, 2.4))
	for i in 180:
		if z.is_armed():
			break
		await get_tree().physics_frame
	await _wait(55)
	z._lamp.visible = true
	z._ring_mat.albedo_color.a = 0.85
	await _shot("4_activado", z.global_position + Vector3(2.6, 2.6, 5.4), z.global_position + Vector3(0, 0.7, 0))
	while is_instance_valid(z) and z.is_armed():
		await get_tree().physics_frame
	await _wait(3)
	await _shot("5_explosion", at + Vector3(4, 2.6, 8.5), at + Vector3(0, 0.9, 1.0))
	director.clear_all()
	# Espectador, con la interfaz de verdad.
	game.hud.visible = true
	player.visible = true
	var a := _mate(level.rooms["salón"])
	var b := _mate(level.rooms["salón"] + Vector3(1.4, 0, 0.6))
	await _wait(3)
	player.invulnerable = false
	player.take_damage(9999.0, Vector3.ZERO)
	game.down.left = 0.02
	player.yaw = 0.6
	player.pitch = -0.15
	player.add_look(0, 0)
	await _wait(10)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/6_espectador.jpg", 0.9)
	RenderingServer.render_loop_enabled = false
	print(a.standing(), b.standing())


func _mate(at: Vector3) -> PlayerDown:
	var p := Player.new()
	add_child(p)
	p.global_position = at + Vector3(0, 0.05, 0)
	p.invulnerable = true
	return game.squad.add(p)


## Lo que cuesta una explosión con 16 zombis alrededor.
func _perf() -> void:
	game.waves.set_physics_process(false)
	var worst := 0
	for k in 5:
		director.clear_all()
		await _wait(3)
		var at := Vector3(0, 0, 30)
		for i in 15:
			var o := director.spawn("normal", at + Vector3(cos(i * 0.42), 0, sin(i * 0.42)) * 3.0)
			o.set_physics_process(false)
		var z := director.spawn("explosivo", at)
		z.set_physics_process(false)
		await _wait(3)
		var t := Time.get_ticks_usec()
		z.call("_explode")
		worst = maxi(worst, Time.get_ticks_usec() - t)
		await _wait(10)
	print("MEDIDA explosión con 15 zombis alrededor: %.2f ms (peor de 5)" % (worst / 1000.0))
	for id: String in ["normal", "explosivo"]:
		director.clear_all()
		await _wait(5)
		director.max_alive = 16
		for i in 12:
			director.spawn(id, Vector3(-6 + i, 0, 34))
		await _wait(5)
		var sum := 0.0
		for i in 60:
			for z: Zombie in get_tree().get_nodes_in_group("zombies"):
				var t := Time.get_ticks_usec()
				z._physics_process(1.0 / 60.0)
				sum += Time.get_ticks_usec() - t
			await get_tree().physics_frame
		print("MEDIDA 12 de tipo %s: %.2f ms por paso" % [id, sum / 60000.0])
