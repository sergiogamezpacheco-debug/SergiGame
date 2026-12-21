extends Node3D
## Capturas de los niveles de campaña desde puntos fijos (revisión visual y estadísticas
## de dibujo). Uso: LEVEL=nivel1 xvfb-run godot --rendering-driver opengl3 res://tests/capture_levels.tscn

const MainScript := preload("res://scripts/main.gd")
const SHOTS := {
	"nivel1": [
		[Vector3(-126, 1.7, 3), Vector3(-100, 4, -2)],
		[Vector3(-95, 7, 10), Vector3(-120, 3, -10)],
		[Vector3(-86, 1.7, -6), Vector3(-40, 2, 4)],
		[Vector3(-26, 8, -30), Vector3(30, 0, 10)],
		[Vector3(-20, 1.7, 14), Vector3(30, 2, -5)],
		[Vector3(55, 7.7, 40), Vector3(0, 0, -20)],
		[Vector3(30, 7.7, -50), Vector3(10, 4, -70)],
		[Vector3(20, 1.7, 47), Vector3(30, 2, 70)],
		[Vector3(63, 1.7, 0), Vector3(130, 4, 0)],
		[Vector3(72, 7.7, -30), Vector3(120, 2, 10)],
	],
	"nivel2": [
		[Vector3(-126, 9.8, 2), Vector3(-80, 4, -6)],
		[Vector3(-100, 1.7, 12), Vector3(-80, 6, -34)],
		[Vector3(-60, 6, 30), Vector3(-110, 6, 0)],
		[Vector3(-36, 1.7, -14), Vector3(30, 2, 4)],
		[Vector3(-30, 9.7, -12), Vector3(30, 4, 10)],
		[Vector3(46, 1.7, 0), Vector3(100, -2, 4)],
		[Vector3(74, 6.7, -32), Vector3(100, -4, 20)],
		[Vector3(92, 1.7, 14), Vector3(118, 0, -6)],
		[Vector3(122, 1.7, 2), Vector3(170, 8, -20)],
		[Vector3(176, 8.7, 20), Vector3(140, 6, -20)],
	],
	"nivel4": [
		[Vector3(-156, 1.8, 0), Vector3(-120, 4, 0)],
		[Vector3(-108, 1.8, 16), Vector3(-70, 2, -10)],
		[Vector3(-64, 1.8, 0), Vector3(-40, 9, 0)],
		[Vector3(-40, 9.8, 10), Vector3(10, 12, 0)],
		[Vector3(-30, 14.8, -24), Vector3(10, 10, 20)],
		[Vector3(44, 9.8, 6), Vector3(96, 8, -10)],
		[Vector3(100, 9.8, 20), Vector3(150, 13, 0)],
	],
	"nivel5": [
		[Vector3(-150, 1.8, 6), Vector3(-104, 4, 0)],
		[Vector3(-98, 1.8, 20), Vector3(-50, 3, -10)],
		[Vector3(-36, 5.8, 8), Vector3(10, 6, 0)],
		[Vector3(18, 5.8, 10), Vector3(44, 7, -4)],
		[Vector3(56, 13.8, 14), Vector3(104, 14, -6)],
		[Vector3(120, 13.8, 14), Vector3(166, 14, 0)],
		[Vector3(172, 15.8, -18), Vector3(140, 13, 8)],
	],
	"nivel6": [
		[Vector3(-150, 1.8, 0), Vector3(-110, 4, 0)],
		[Vector3(-60, 3.0, -4), Vector3(-24, 6, 20)],
		[Vector3(10, 4.0, -8), Vector3(42, 2, 0)],
		[Vector3(66, 4.0, 22), Vector3(105, 10, -14)],
	],
	"nivel7": [
		[Vector3(-150, 1.8, 6), Vector3(-104, 6, 0)],
		[Vector3(-70, 1.8, 8), Vector3(-40, 12, 0)],
		[Vector3(-36, 14.0, -20), Vector3(20, 16, 0)],
		[Vector3(108, 14.0, 20), Vector3(150, 18, -4)],
	],
	"nivel8": [
		[Vector3(-160, 9.8, 0), Vector3(-120, 4, 0)],
		[Vector3(-110, 4.0, 8), Vector3(-60, 2, -10)],
		[Vector3(-38, 3.0, -28), Vector3(20, 0, 8)],
		[Vector3(150, 6.0, 14), Vector3(150, 8, -24)],
	],
	"samurai": [
		[Vector3(128, 13.6, 4), Vector3(171.5, 15, 0)],
	],
	"nivel3": [
		[Vector3(-145, 9.8, 0), Vector3(-90, 4, 0)],
		[Vector3(-96, 1.7, -10), Vector3(-30, 8, 2)],
		[Vector3(-60, 1.7, 8), Vector3(-20, 10, -30)],
		[Vector3(-30, 6.7, 24), Vector3(-44, 6, 36)],
		[Vector3(-40, 16.7, 28), Vector3(30, 10, 30)],
		[Vector3(46, 1.7, -8), Vector3(110, 8, 0)],
		[Vector3(70, 10.7, 30), Vector3(120, 4, -20)],
		[Vector3(128, 1.7, 30), Vector3(80, 12, -20)],
		[Vector3(142, 1.7, -14), Vector3(180, 18, 4)],
		[Vector3(196, 1.7, -24), Vector3(150, 8, 10)],
	],
}


func _ready() -> void:
	var id := OS.get_environment("LEVEL")
	if id == "":
		id = "nivel1"
	var only := OS.get_environment("SHOT")
	var lv: LevelBase = MainScript.create_campaign_level(id)
	add_child(lv)
	var cam := Camera3D.new()
	cam.fov = 78.0
	cam.far = 400.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screens"))
	var shots: Array = SHOTS.get(id, [])
	# CAM="x,y,z>tx,ty,tz;..." sustituye las vistas por otras (para revisar un sitio concreto)
	var cams := OS.get_environment("CAM")
	if cams != "":
		shots = []
		for v in cams.split(";"):
			var pr := v.split(">")
			var a := pr[0].split_floats(",")
			var b := pr[1].split_floats(",")
			shots.append([Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2])])
	for i in shots.size():
		if only != "" and str(i) != only:
			continue
		var s: Array = shots[i]
		cam.global_position = s[0]
		cam.look_at(s[1], Vector3.UP)
		for f in 4:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://build/screens/%s_%02d.png" % [id, i])
		print("[captura] %s %d: llamadas de dibujo %d, primitivas %d" % [id, i,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
