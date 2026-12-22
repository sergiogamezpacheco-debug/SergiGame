extends Node
## Capturas de sangre e impactos: cada arma contra un enemigo de carne y uno mecánico.
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_gore.tscn
## LEVEL=nivel5 para otro nivel, ONLY=katana,cola para algunas armas.

## arma -> [fotogramas con el gatillo apoyado, fotogramas de espera, distancia]
const SHOTS := {"voltaico": [1, 4, 6.0], "minigun": [75, 0, 6.0], "misiles": [1, 14, 9.0], "matadora": [1, 3, 5.0], "sierra": [30, 0, 2.2],
	"katana": [2, 4, 2.6], "infierno": [1, 8, 4.5], "brazales": [3, 2, 2.4], "cola": [70, 0, 6.0], "hojas": [3, 2, 2.4]}


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var settings := get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["effects_level"] = 1
	var lv := OS.get_environment("LEVEL")
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = lv if lv != "" else "test"
	var main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(40)
	var player: Player = main.player
	player.invulnerable = true
	main.arena.stop()
	var home := player.global_position if lv != "" else Vector3(0, 0.05, 0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/gore/"))
	var ctrl := player.weapons
	var only := OS.get_environment("ONLY")
	if only == "combate":
		await _combat(main, player, home)
		get_tree().quit()
		return
	for id: String in SHOTS:
		if only != "" and not id in only.split(","):
			continue
		for kind: String in ["ninja", "condenado"]:
			Gore.instance.clear()
			var s: Array = SHOTS[id]
			player.global_position = home
			player.velocity = Vector3.ZERO
			player.pitch = -0.1
			player.add_look(0, 0)
			var fwd := -player.global_transform.basis.z
			fwd = Vector3(-sin(player.yaw), 0, -cos(player.yaw))
			var e: Enemy = main.arena.spawn(kind, home + fwd * float(s[2]))
			e.global_position = home + fwd * float(s[2])
			e.max_health = 99999.0
			e.health = 99999.0
			e.set_physics_process(false)
			if "deflect_chance" in e:
				e.set("deflect_chance", 0.0)
			var w := WeaponRegistry.create("matadora" if id == "sierra" else id)
			w.refill()
			ctrl.weapons = [w]
			ctrl.current = 0
			ctrl.cooldown = 0.0
			ctrl.weapon_changed.emit(0)
			await _frames(25)
			if id == "sierra":
				ctrl.special()
				await _frames(50)
			ctrl.trigger_down()
			await _frames(s[0])
			if int(s[1]) > 0:
				ctrl.trigger_up()
			await _frames(s[1])
			await _shot("%s_%s_1" % [id, kind])
			ctrl.trigger_up()
			await _frames(50)
			await _shot("%s_%s_2" % [id, kind])
			e.queue_free()
			await _frames(5)
		print("CAPTURA ", id)
	get_tree().quit()


## Un grupo pegado a una pared, eliminado con la Matadora: destello, manchas en suelo y pared.
func _combat(main: Node, player: Player, home: Vector3) -> void:
	var ctrl := player.weapons
	var wall := Gore.instance._ray(home + Vector3(0, 1.5, 0), home + Vector3(-80, 1.5, 0))
	var at: Vector3 = wall["position"]
	player.global_position = Vector3(at.x + 6.0, home.y, at.z)
	player.yaw = PI * 0.5
	player.pitch = -0.16
	player.add_look(0, 0)
	var w := WeaponRegistry.create("matadora")
	w.refill()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	var n := 0
	for kind: String in ["depredador", "ninja", "condenado"]:
		var e: Enemy = main.arena.spawn(kind, Vector3(at.x + 1.8, home.y, at.z + (n - 1) * 1.6))
		e.global_position = Vector3(at.x + 1.8, home.y, at.z + (n - 1) * 1.6)
		n += 1
		e.health = 60.0
		if "deflect_chance" in e:
			e.set("deflect_chance", 0.0)
		e.set_physics_process(false)
		await _frames(20)
		var d := e.global_position + Vector3(0, 0.9, 0) - player.camera.global_position
		player.yaw = atan2(-d.x, -d.z)
		player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		player.add_look(0, 0)
		await _frames(2)
		ctrl.cooldown = 0.0
		ctrl.trigger_down()
		ctrl.trigger_up()
		await _frames(5)
		await _shot("combate_%s_1" % kind)
		await _frames(40)
	player.yaw = PI * 0.5
	player.pitch = -0.2
	player.add_look(0, 0)
	await _frames(30)
	await _shot("combate_final")


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/gore/%s.png" % name))
