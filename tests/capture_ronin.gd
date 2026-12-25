extends Node3D
## Capturas del Ronin carmesí sobre fondo gris: vistas del modelo y sus poses.
## Uso: xvfb-run godot --rendering-driver opengl3 --resolution 700x900 res://tests/capture_ronin.tscn


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.42, 0.44)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens"))
	var m := RoninModel.new(false, null)
	m.blade_mat.albedo_color = Color(0.75, 0.02, 0.03)
	m.blade_mat.emission_enabled = true
	m.blade_mat.emission = Color(0.7, 0.02, 0.03)
	m.eye_mat.emission_enabled = true
	m.eye_mat.emission = Color(1, 0.02, 0.02)
	m.eye_mat.albedo_color = Color(1, 0.04, 0.03)
	add_child(m)
	var shots: Array = [["frente", "calma", Vector3(-0.15, 0.08, -1)], ["lado", "calma", Vector3(-0.8, 0.1, -0.7)], ["espalda", "calma", Vector3(0.4, 0.25, 1)]]
	for p: String in RoninModel.POSES:
		if p != "calma":
			shots.append([p, p, Vector3(0.45, 0.1, -1)])
	for s: Array in shots:
		m.pose = s[1]
		m.update(0.0, true)
		cam.global_position = Vector3(0, 1.05, 0) + (s[2] as Vector3).normalized() * 5.2
		cam.look_at(Vector3(0, 1.05, 0))
		for f in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/screens/ronin_%s.png" % s[0])
	print("mallas=", m.find_children("*", "MeshInstance3D", true, false).size(), " triangulos=", m.triangles())
	get_tree().quit()
