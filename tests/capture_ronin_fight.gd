extends Node
## Capturas del combate contra el Ronin carmesí en su sala: cinemática y los ocho ataques.
## Uso: xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --resolution 960x540 --path . res://tests/capture_ronin_fight.tscn
## ONLY=cine | ataques. Con PERF=1 no guarda imágenes: mide dibujos, nodos y tiempo de física de cada ataque.

var main: Node
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens"))
	var st = get_node("/root/Settings")
	st.reset_all()
	st.values["tutorial_done"] = true
	st.values["equipped_weapons"] = ["matadora", "minigun", "katana", "voltaico"]
	var M = load("res://scripts/main.gd")
	M.level_kind = "ronin"
	var only := OS.get_environment("ONLY")
	RoninCarmesi.default_skip_intro = only == "ataques"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	player.invulnerable = true
	player.global_position = Vector3(126, 12.1, 3)
	while SamuraiInfernal.current == null:
		await get_tree().physics_frame
	var s := SamuraiInfernal.current
	await _frames(5)
	while s.phase < 2 or s.invulnerable():
		await get_tree().physics_frame
	s.global_position = Vector3(140, 12.1, 0)
	_look(s.global_position)
	s.apply_area_damage(99999.0, s.global_position)
	while RoninCarmesi.current == null:
		await get_tree().physics_frame
	var e := RoninCarmesi.current
	if only != "ataques":
		await _cinematic(e)
	if only != "cine":
		await _attacks(e)
	st.reset_all()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _look(at: Vector3) -> void:
	var d := at + Vector3(0, 1.3, 0) - player.camera.global_position
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player._apply_rotation()


func _shot(name: String) -> void:
	if OS.has_environment("PERF"):
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/screens/pelea_%s.png" % name)


func _cinematic(e: RoninCarmesi) -> void:
	while e.intro == null:
		await get_tree().physics_frame
	var last := -1
	var n := 0
	var f := 0
	while e.intro != null and e.presenting():
		await get_tree().physics_frame
		var i := e.intro
		if i == null:
			break
		if i.step != last:
			last = i.step
			f = 0
		if f in ([3, 40] if i.step < 2 else [2, 12, 40, 70, 95]):
			await _shot("cine_%02d_paso%d" % [n, last])
			n += 1
		f += 1
	await _frames(20)
	await _shot("cine_%02d_fin" % n)


func _attacks(e: RoninCarmesi) -> void:
	e.force_attack = "ninguno"
	while e.presenting():
		await get_tree().physics_frame
	var marks := {"instante": [0.5, 0.95, 1.36], "luna": [0.5, 0.8, 1.4, 1.75], "danza": [0.9, 1.7, 2.4], "sepultura": [0.8, 1.4, 1.7], "circulo": [0.7, 1.25, 1.45],
		"mil": [0.8, 1.3, 1.75], "rio": [1.0, 2.2, 3.2], "juicio": [0.8, 1.5, 1.76, 1.95]}
	for a: String in RoninCarmesi.ATTACKS:
		if OS.has_environment("ATTACK") and OS.get_environment("ATTACK") != a:
			continue
		e.phase = maxi(RoninCarmesi.ATTACKS[a], 1)
		e._tint(1.0)
		e.hazards.clear()
		player.global_position = Vector3(127, 12.1, 2)
		e.global_position = Vector3(139, 12.1, -1)
		await _frames(30)
		var was: int = e.attacks_started
		e.force_attack = a
		e.cooldown = 0.0
		while e.attacks_started == was:
			await get_tree().physics_frame
		e.force_attack = "ninguno"
		var t := 0.0
		var i := 0
		var draws := 0
		while t < 4.5 and (i < marks[a].size() or OS.has_environment("PERF")):
			if not e.vanished:
				_look(e.global_position)
			player.velocity = Vector3.ZERO
			await get_tree().physics_frame
			draws = maxi(draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
			t += 1.0 / 60.0
			if i < marks[a].size() and t >= marks[a][i]:
				await _shot("%s_%d" % [a, i])
				if a in ["danza", "rio"]:      # también desde arriba
					var c := Camera3D.new()
					add_child(c)
					c.global_position = Vector3(120, 18.5, 14) if a == "rio" else player.global_position + Vector3(-4, 7, 11)
					c.look_at(Vector3(138, 12, -2) if a == "rio" else player.global_position)
					c.make_current()
					await _shot("%s_arriba_%d" % [a, i])
					player.camera.make_current()
					c.queue_free()
				i += 1
		print("%s: %d dibujos como mucho, %d nodos" % [a, draws, get_tree().get_node_count()])
		await _frames(120)
