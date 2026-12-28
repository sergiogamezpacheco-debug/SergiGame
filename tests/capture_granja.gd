extends Node3D
## Capturas del mapa GRANJA desde puntos fijos. Uso: SHOTS=0,3 OUT=/tmp/g xvfb-run godot ... res://tests/capture_granja.tscn

const SHOTS := [
	["vista_general", Vector3(26, 22, 62), Vector3(-6, 0, -4)],
	["fachada", Vector3(8, 2.0, 29), Vector3(-1, 3.6, 5)],
	["trasera", Vector3(-12, 3.0, -30), Vector3(3, 3, -6)],
	["pasillo", Vector3(1.4, 1.95, 7.0), Vector3(-0.6, 1.9, -5)],
	["salon", Vector3(-3.9, 2.0, 7.0), Vector3(-10, 1.0, 1.0)],
	["cocina", Vector3(10.9, 2.0, 7.0), Vector3(4.6, 1.0, 0.5)],
	["bano", Vector3(3.7, 2.0, -6.4), Vector3(6.6, 0.7, -1.0)],
	["dormitorio", Vector3(-3.9, 2.0, -1.7), Vector3(-10, 0.8, -7)],
	["despensa", Vector3(10.8, 2.0, -7.2), Vector3(8.4, 1.1, -1)],
	["principal", Vector3(-3.9, 5.7, 7.0), Vector3(-9.5, 4.6, 0)],
	["ninos", Vector3(-3.9, 5.7, -7.0), Vector3(-10, 4.6, -2.5)],
	["despacho", Vector3(4.0, 5.7, 7.0), Vector3(9.6, 4.7, 0.5)],
	["trastero", Vector3(3.9, 5.7, -6.0), Vector3(10.5, 4.6, -1.5)],
	["distribuidor", Vector3(1.8, 5.7, 7.0), Vector3(-0.6, 4.6, -4)],
	["granero", Vector3(-19, 1.8, -10), Vector3(-34, 4.2, -20)],
	["granero_dentro", Vector3(-28.5, 1.8, -17), Vector3(-46, 2.6, -19)],
	["carretera", Vector3(-10, 1.8, 50.5), Vector3(20, 1.0, 56)],
	["maizal", Vector3(27, 1.8, 19), Vector3(52, 1.4, 17.5)],
	["prado", Vector3(-22, 3.4, 23), Vector3(-42, 0, 38)],
	["cobertizo", Vector3(24, 1.8, -14), Vector3(36, 1.6, -22)],
	["huerto", Vector3(-1.5, 1.8, -10.5), Vector3(-9, 0.8, -20)],
	["aerea", Vector3(0, 95, 60), Vector3(0, 0, -2)],
]


func _ready() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var lv := LevelGranja.new()
	add_child(lv)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.08
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	var only := OS.get_environment("SHOTS").split(",", false)
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		if not only.is_empty() and not (str(i) in only):
			continue
		cam.look_at_from_position(s[1], s[2])
		# Solo se dibujan los últimos fotogramas (requiere --fixed-fps; las partículas son de CPU).
		RenderingServer.render_loop_enabled = false
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var vp := get_viewport()
		print("%s: %d llamadas, %d triángulos" % [s[0],
			RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		vp.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, i, s[0]], 0.9)
	get_tree().quit()
