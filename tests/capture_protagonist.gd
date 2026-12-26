extends Node3D
## Capturas del protagonista: vistas del modelo y todas sus poses. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_protagonist.tscn

const OUT := "res://build/screens/"
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("CAPTURA ", name)


func _figure(x: float, yaw: float, pose: String, seconds: float, phase := 0.0) -> ProtagonistModel:
	var m := ProtagonistModel.new()
	add_child(m)
	m.position.x = x
	m.rotation.y = yaw
	m.set_process(false)
	m.set_pose(pose, phase)
	for i in int(seconds * 60.0):
		m.advance(1.0 / 60.0)
	return m


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.5, 0.52)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	for d: Array in [[Vector3(-0.6, 2.75, 0), 1.7], [Vector3(-0.3, -0.7, 0), 0.7]]:
		var l := DirectionalLight3D.new()
		l.rotation = d[0]
		l.light_energy = d[1]
		add_child(l)
	Art.box(self, Vector3(12, 0.02, 4), Vector3(0, -0.01, 0), Art.plate(Color(0.35, 0.35, 0.37), 0.0, 0.9))
	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	# Vistas: frente, tres cuartos, lado, espalda.
	var figs: Array[Node3D] = []
	for i in 4:
		figs.append(_figure(1.35 - i * 0.9, [0.0, -0.6, -1.57, 2.7][i], "idle", 1.0))
	cam.look_at_from_position(Vector3(0, 1.0, -4.1), Vector3(0, 0.93, 0))
	await _shot("prota_01_vistas")
	cam.look_at_from_position(Vector3(0.95, 1.55, -1.7), Vector3(0.95, 1.42, 0))
	await _shot("prota_02_torso")
	cam.look_at_from_position(Vector3(-1.35, 1.5, -1.9), Vector3(-1.35, 1.3, 0))
	await _shot("prota_03_espalda")
	for f in figs:
		f.queue_free()
	var x := 3.15
	for p: Array in [["run", 1.0, 0.0], ["jump", 0.5, 0.0], ["double_jump", 0.14, 0.0], ["fall", 0.7, 0.0], ["land", 0.3, 0.0], ["slide", 0.6, 0.0], ["wallrun", 0.8, 0.3], ["hurt", 0.2, 0.0]]:
		_figure(x, -1.1, p[0], p[1], p[2])
		x -= 0.9
	cam.look_at_from_position(Vector3(0, 1.1, -8.2), Vector3(0, 0.85, 0))
	await _shot("prota_04_poses")
	print("TRIANGULOS ", _triangles())
	get_tree().quit()


func _triangles() -> int:
	var n := 0
	for name: String in ["head", "torso", "antenna", "hips", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r"]:
		n += ProtagonistMesh.part(name).get_faces().size() / 3
	return n
