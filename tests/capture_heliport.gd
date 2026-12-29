extends Node
## Capturas del helipuerto y del helicóptero de transporte (Xvfb, opengl3). SHOT=nombre para una sola.

const OUT := "res://build/screens/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var lv := LevelHelipuerto.new()
	add_child(lv)
	var h := TransportHeli.new()
	add_child(h)
	h.setup(lv.pad)
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	cam.current = true
	for s: Array in [["heli_inicio", lv.player_start + Vector3(0, 1.6, 0), Vector3(6, 1.6, -4)], ["heli_puerta", Vector3(8.6, 1.6, 1.6), Vector3(9, 1.6, -5)], ["heli_dentro", lv.pad * (TransportHeli.seat(6).origin + Vector3(0, 1.2, 0)), lv.pad * (TransportHeli.seat(1).origin + Vector3(0, 0.8, 0))],
			["heli_aire", Vector3(-22, 14, 26), Vector3(4, 0, -4)], ["heli_barracon", Vector3(-12.6, 1.7, 3.4), Vector3(-21, 1.2, 0.5)], ["heli_entrada", Vector3(-4, 1.7, 8), Vector3(6, 1.6, 22)], ["heli_atras", Vector3(20, 3, -14), Vector3(-10, 1, 2)]]:
		if OS.has_environment("SHOT") and OS.get_environment("SHOT") != s[0]:
			continue
		cam.look_at_from_position(s[1], s[2])
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + s[0] + ".png"))
	get_tree().quit()
