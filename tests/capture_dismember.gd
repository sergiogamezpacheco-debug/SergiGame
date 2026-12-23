extends Node
## Capturas de desmembramientos: cada enemigo sin cada parte, y una hoja con todos. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_dismember.tscn

const OUT := "res://build/dismember/"
## enemigo -> [distancia, altura de la mira en grados, [[partes que pierde], ...]]
const CASES := {
	"condenado": [3.4, -4.0, [["arm_l"], ["arm_r"], ["forearm_l", "leg_r"], ["leg_l", "leg_r"], ["head"]]],
	"ejecutor": [3.6, -3.0, [["arm_l"], ["arm_r"], ["shin_l", "forearm_l"], ["leg_l", "leg_r"], ["head"]]],
	"verdugo": [5.4, -1.0, [["shield_l", "hip_plate"], ["weapon", "forearm_l"], ["barrel_0", "arm_r", "leg_l"], ["leg_l", "leg_r"], ["head"]]],
	"desgarrador": [3.4, -14.0, [["leg_fl"], ["leg_fr", "leg_br"], ["leg_fl", "leg_bl", "leg_br"], ["plate_f", "plate_b"], ["head"]]],
	"calavera": [3.2, 2.0, [["horn_l"], ["jaw", "plate"], ["thruster_0"], ["thruster_0", "thruster_1", "horn_r"], ["horn_l", "horn_r", "jaw"]]],
}


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["show_fps"] = false
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(40)
	var player: Player = main.player
	player.invulnerable = true
	main.arena.stop()
	main.hud.visible = false
	player.camera.get_children().map(func(c): if c is Node3D: c.visible = false)
	# Cámara propia, con más aumento que la del juego, para ver los cortes de cerca.
	var cam := Camera3D.new()
	cam.fov = 38.0
	get_tree().root.add_child(cam)
	var only := OS.get_environment("ONLY")
	for kind: String in CASES:
		if only != "" and not kind in only.split(","):
			continue
		var c: Array = CASES[kind]
		for i in (c[2] as Array).size():
			Gore.instance.clear()
			Dismember.instance.clear()
			player.global_position = Vector3(0, 0.05, 0)
			player.velocity = Vector3.ZERO
			player.yaw = 0.0
			player.pitch = deg_to_rad(float(c[1]))
			player.add_look(0, 0)
			var e: Enemy = main.arena.spawn(kind, Vector3(0, 0.1, -float(c[0])))
			e.global_position = Vector3(0, 0.1 if kind != "calavera" else 1.5, -float(c[0]))
			if "cooldown" in e:
				e.set("cooldown", 99.0)
			if "reload" in e:
				e.set("reload", 99.0)
			e.rotation.y = PI + 0.35
			await _frames(2)
			for limb: String in c[2][i]:
				if limb == "head":
					e.die()
				Dismember.instance.sever(e, limb, Vector3(randf_range(-0.6, 0.6), 0, -0.6), 0.25)
			for f in (75 if not "head" in c[2][i] else 14):
				await get_tree().physics_frame
				if is_instance_valid(e) and e.alive:
					e.global_position.x = 0.0
					e.global_position.z = -float(c[0])
					e.rotation.y = PI + 0.35
			var mid := Vector3(0, 1.4 if kind == "verdugo" else 0.95, -float(c[0]))
			if kind == "calavera":
				mid.y = 0.6 if e.uses_gravity else e.global_position.y
			cam.global_position = mid + Vector3(0.9, 0.7, float(c[0]) * 1.05)
			cam.look_at(mid)
			cam.make_current()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "%s_%d.png" % [kind, i]))
			player.camera.make_current()
			main.arena.stop()
			await _frames(3)
	get_tree().quit()
