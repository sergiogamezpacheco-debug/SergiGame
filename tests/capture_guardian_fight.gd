extends Node
## Capturas de la cinemática y de los ataques del Guardián Serpentino en su caverna.
## Uso: xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --resolution 960x540 --path . res://tests/capture_guardian_fight.tscn
## ONLY=cine | ataques | planta. Con PERF=1 no guarda imágenes: mide dibujos y tiempo de física de cada ataque.

var main: Node
var player: Player
var perf := OS.has_environment("PERF")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens"))
	var st = get_node("/root/Settings")
	st.reset_all()
	st.values["tutorial_done"] = true
	st.values["equipped_weapons"] = ["minigun", "matadora", "katana", "voltaico"]
	var M = load("res://scripts/main.gd")
	M.level_kind = "guardian"
	var only := OS.get_environment("ONLY")
	GuardianSerpentino.default_skip_intro = only != "cine"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	player.invulnerable = true
	while GuardianSerpentino.current == null:
		await get_tree().physics_frame
	var e := GuardianSerpentino.current
	if only == "planta":
		var c := Camera3D.new()
		add_child(c)
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = 76.0
		c.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3(0, 0, -1)), Vector3(117, -8.0, 0))
		c.make_current()
		await _shot("planta")
	elif only == "cine":
		await _cinematic(e)
	else:
		await _attacks(e)
	st.reset_all()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	if perf:
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/screens/guard_%s.png" % name)


func _look(at: Vector3) -> void:
	var d := at + Vector3(0, 1.6, 0) - player.camera.global_position
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player._apply_rotation()


func _cinematic(e: GuardianSerpentino) -> void:
	while e.intro == null:
		await get_tree().physics_frame
	var n := 0
	var i := 0
	while e.intro:
		if i % 42 == 20:
			await _shot("cine_%02d_%s" % [n, GuardianIntro.Step.keys()[e.intro.step].to_lower()])
			n += 1
		i += 1
		await get_tree().physics_frame
	await _frames(20)
	await _shot("cine_%02d_fin" % n)


func _attacks(e: GuardianSerpentino) -> void:
	await _frames(20)
	e.force_attack = "ninguno"
	# ataque: [fase, distancia, momentos de la captura en fotogramas]
	var list := {"erupcion": [1, 14, [70, 118]], "minas": [1, 14, [110]], "cazador": [2, 15, [40]], "perseguidor": [2, 15, [40, 75]], "salto": [2, 15, [70, 92]],
		"grietas": [2, 13, [80, 150]], "charcos": [2, 14, [90, 300]], "zona": [2, 16, [110, 200]], "rio": [3, 15, [90, 170]], "anillo": [3, 15, [80, 180]], "oleada": [3, 18, [100, 150]]}
	for kind: String in list:
		var only := OS.get_environment("ATTACK")
		if only != "" and not kind in only.split(","):
			continue
		e.venom.clear()
		e.phase = list[kind][0]
		e.state = GuardianSerpentino.State.STALK
		player.global_position = Vector3(104, -19.9, 2)
		player.velocity = Vector3.ZERO
		e.global_position = Vector3(104 + list[kind][1], -19.9, 8 if list[kind][1] < 15 else -9)
		_look(e.global_position)
		e.rotation.y = player.yaw + PI
		await _frames(6)
		e.force_attack = kind
		e.cooldown = 0.0
		var worst := 0.0
		var sum := 0.0
		var draws := 0
		for i in 360:
			await get_tree().physics_frame
			if e.attacks_started > 0 and e.last_attack == kind:
				e.force_attack = "ninguno"
			if i in list[kind][2]:
				_look(e.global_position if not kind in ["minas", "charcos", "zona"] else e.global_position.lerp(player.global_position, 0.4) - Vector3(0, 1.8, 0))
				await _shot("%s_%d" % [kind, i])
			var ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			worst = maxf(worst, ms)
			sum += ms
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		print("RENDIMIENTO %s: %d dibujos como mucho, física %.2f ms de media" % [kind, draws, sum / 360.0])
