extends Node3D
## Capturas del Grandullón sobre fondo gris: vistas del modelo y sus poses.
## Uso: xvfb-run godot --rendering-driver opengl3 --resolution 900x900 res://tests/capture_grandullon.tscn


func _ready() -> void:
	var only := OS.get_environment("ONLY")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.3, 0.31)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.68, 0.72)
	e.ambient_light_energy = 0.8
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 145, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 36.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens"))
	var en := Grandullon.new()
	add_child(en)
	en.set_physics_process(false)
	var m := en.model
	# [archivo, pose, escudo, misiles gastados, desde dónde se mira]
	var front := Vector3(0.1, 0.05, -1)
	var side := Vector3(0.7, 0.2, -0.75)
	var left := Vector3(-0.7, 0.2, -0.75)
	var back := Vector3(0.6, 0.35, 1)
	for s: Array in [
		["frente", "calma", false, 0, front], ["derecha", "calma", false, 0, side], ["izquierda", "calma", false, 0, left],
		["espalda", "calma", false, 0, Vector3(-0.5, 0.35, 1)], ["apuntar", "apuntar", false, 0, side],
		["misiles", "misiles", false, 2, left], ["escudo", "escudo", true, 0, left], ["escudo_frente", "escudo", true, 0, front],
		["pisoton", "pisoton", false, 0, front], ["recalentada", "recalentada", false, 5, side], ["rugido", "rugido", false, 0, front],
		["rodillas", "rodillas", false, 5, left], ["danado", "barrido", false, 0, left],
		# equipo de las fases 2 y 3: [..., despliegue del francotirador, propulsores, en el aire]
		["franco_1", "rugido", false, 0, back, 0.35, 0.0, 0.0], ["franco_2", "rugido", false, 0, back, 0.65, 0.0, 0.0],
		["franco_3", "precision", false, 0, side, 1.0, 0.0, 0.0], ["franco_frente", "precision", false, 0, front, 1.0, 0.0, 0.0],
		["golpe_alto", "golpe_alto", false, 0, left, 0.0, 0.0, 0.0], ["golpe_bajo", "golpe_bajo", false, 0, left, 0.0, 0.0, 0.0],
		["carga", "carga", true, 0, side, 0.0, 0.0, 0.0], ["impulso", "impulso", false, 0, side, 1.0, 1.0, 0.0],
		["volar", "volar", false, 0, side, 1.0, 1.0, 1.0], ["bombardeo", "bombardeo", false, 2, left, 1.0, 1.0, 1.0],
		["picado", "picado", false, 0, front, 1.0, 1.0, 1.0], ["volar_espalda", "volar", false, 0, back, 1.0, 1.0, 1.0]]:
		if only != "" and only not in s[0]:
			continue
		m.pose = s[1]
		var gear: bool = s.size() > 5
		m.gear.deploy = s[5] if gear else 0.0
		m.gear.thrust = s[6] if gear else 0.0
		m.fly = s[7] if gear else 0.0
		m.pitch = 0.2 * m.fly
		m.set_shield(s[2])
		m.stomp = 1.0 if s[1] == "pisoton" else 0.0
		m.reload()
		for i in int(s[3]):
			m.launch()
		if s[0] == "danado":
			for i in 3:
				m.break_plate(i, Vector3(0, -100, 0))
			m._update_loose(3.0)
		m.set_heat(1.0 if s[1] == "recalentada" else 0.0)
		m.update(0.0, true)
		en._physics_process(0.0)
		if s[2]:
			m.shield_hit(m.shield.to_global(Vector3(0.2, 0.3, 0)))
			m._hit_t = 0.35
			m.update(0.0, true)
		cam.global_position = Vector3(0, 3.5, 0) + (s[4] as Vector3).normalized() * 14.5
		cam.look_at(Vector3(0, 3.5, 0))
		for f in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/screens/grandullon_%s.png" % s[0])
	var tris := 0
	var meshes := 0
	for mi: MeshInstance3D in en.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		tris += mi.mesh.get_faces().size() / 3
	print("mallas=", meshes, " triangulos=", tris)
	get_tree().quit()
