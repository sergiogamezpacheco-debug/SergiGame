extends Node3D
## Capturas de los enemigos principales sobre fondo gris, desde tres ángulos (revisión visual).
## Uso: KINDS=loupoli,depredador xvfb-run godot --rendering-driver opengl3 res://tests/capture_beasts.tscn


func _ready() -> void:
	var kinds := OS.get_environment("KINDS")
	if kinds == "":
		kinds = "loupoli,depredador,juggernaut"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.2, 0.21)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.65)
	e.ambient_light_energy = 0.7
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.16, 0.16, 0.17)
	floor_mi.material_override = fm
	add_child(floor_mi)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens"))
	for kind in kinds.split(","):
		var en := Arena.create_enemy(kind)
		add_child(en)
		en.global_position = Vector3.ZERO
		var h := 1.2 if kind != "juggernaut" else 1.8
		var dist := 5.5 if kind != "juggernaut" else 8.0
		if kind == "samurai":
			h = 2.4
			dist = 10.5
			(en as SamuraiInfernal).state = SamuraiInfernal.State.STALK
			for i in 10:
				en._animate(0.05)
		var views := [Vector3(0.0, 0.25, -1.0), Vector3(-1.0, 0.2, -0.15), Vector3(0.75, 0.45, -0.65)]
		for i in views.size():
			var v: Vector3 = views[i].normalized()
			cam.global_position = Vector3(0, h, 0) + v * dist
			cam.look_at(Vector3(0, h * 0.8, 0), Vector3.UP)
			for f in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://build/screens/bestia_%s_%d.png" % [kind, i])
		if en is NinjaInfernal:
			await _ninja_poses(en as NinjaInfernal, cam)
		if en is SamuraiInfernal:
			await _samurai_poses(en as SamuraiInfernal, cam)
		en.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## Poses del Ninja (lanzar, katana alzada, tajo, caída) para revisar sus animaciones.
func _ninja_poses(en: NinjaInfernal, cam: Camera3D) -> void:
	var S := NinjaInfernal.State
	var poses := [[S.THROW_WINDUP, "lanzar"], [S.SLASH_WINDUP, "alzar"], [S.SLASH, "tajo"], [S.LEAP, "caida"]]
	var v := Vector3(0.8, 0.3, -0.6).normalized()
	cam.global_position = Vector3(0, 1.2, 0) + v * 5.0
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	for p: Array in poses:
		en.state = p[0]
		en._hand_star.visible = p[0] == S.THROW_WINDUP
		en.timer = en.slash_gap * 0.5
		en._slash_i = 1
		for i in 40:
			en._animate(0.05)
		for f in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/screens/ninja_pose_%s.png" % p[1])


## Poses del Samurái (guardia, katana alzada, espada clavada, Rey de las llamas) para revisar sus animaciones.
func _samurai_poses(en: SamuraiInfernal, cam: Camera3D) -> void:
	var S := SamuraiInfernal.State
	var poses := [[S.GUARD, "guardia"], [S.DANZA_SLAM, "alzada"], [S.ARD_PLANT, "clavada"], [S.DIM_WIND, "barrido"], [S.STALK, "rey_llamas"]]
	var v := Vector3(0.8, 0.3, -0.6).normalized()
	cam.global_position = Vector3(0, 2.4, 0) + v * 10.0
	cam.look_at(Vector3(0, 2.0, 0), Vector3.UP)
	for p: Array in poses:
		en.state = p[0]
		if p[1] == "rey_llamas":
			en.phase = 2
			en.set_glow(en._crack_mat, Color(1, 0.12, 0.04) * 4.2)
			en.set_glow(en._blade_mat, Color(1, 0.4, 0.06) * 4.0)
			en._blade.scale = Vector3.ONE * 1.45
			en._flames.emitting = true
		for i in 40:
			en.anim_time += 0.05
			en._animate(0.05)
		for f in 12:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/screens/samurai_pose_%s.png" % p[1])
