extends Node
## Capturas de los cinco enemigos en la nave de la Fundición. Necesita Xvfb:
## xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_enemies.tscn

const OUT := "res://build/screens/"
var main: Node
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("CAPTURA ", name)


func _view(pos: Vector3, yaw_deg: float, pitch_deg: float, frames := 10) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw = deg_to_rad(yaw_deg)
	player.pitch = deg_to_rad(pitch_deg)
	player.add_look(0, 0)
	for i in frames:
		await get_tree().physics_frame
		player.global_position = pos
		player.velocity = Vector3.ZERO


func _frozen(kind: String, pos: Vector3, yaw := 0.0) -> Enemy:
	var e: Enemy = main.arena.spawn(kind, pos)
	e.global_position = pos
	e.rotation.y = yaw
	e.set_physics_process(false)
	return e


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["show_fps"] = false
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	player.invulnerable = true
	for i in 30:
		await get_tree().physics_frame
	# Fila con los cinco, de cara al jugador (que mira hacia -z).
	var row := [["condenado", Vector3(-5.5, 0.1, -10)], ["desgarrador", Vector3(-2.7, 0.1, -10)], ["verdugo", Vector3(0.6, 0.1, -11)],
		["ejecutor", Vector3(3.8, 0.1, -10)], ["calavera", Vector3(6.4, 2.2, -10)]]
	var enemies: Array[Enemy] = []
	for r in row:
		var e: Enemy = _frozen(r[0], r[1], PI)
		if e is Calavera:
			e.global_position = r[1]
		enemies.append(e)
	await _view(Vector3(0.4, 0.1, -1.5), 0, 4)
	await _shot("e8_00_los_cinco")
	for e in enemies:
		e.queue_free()
	await get_tree().physics_frame
	# Primeros planos, cada uno con su aviso de ataque.
	var cases := [["condenado", Vector3(0, 0.1, -5), 2.0, "e8_01_condenado"], ["desgarrador", Vector3(0, 0.1, -4.5), 0.0, "e8_02_desgarrador"],
		["calavera", Vector3(0, 1.6, -4.5), -6.0, "e8_03_calavera"], ["verdugo", Vector3(0, 0.1, -7), 8.0, "e8_04_verdugo"],
		["ejecutor", Vector3(0, 0.1, -5), 6.0, "e8_05_ejecutor"]]
	for c in cases:
		var e: Enemy = _frozen(c[0], c[1], PI)
		e.global_position = c[1]
		await _view(Vector3(0, 0.1, 0), 0, c[2])
		await _shot(c[3])
		e.queue_free()
		await get_tree().physics_frame
	# En acción: el Ejecutor apuntando con el láser y el Verdugo con el anillo de aviso.
	var ej := main.arena.spawn("ejecutor", Vector3(-8, 0.1, -20)) as Ejecutor
	ej.global_position = Vector3(-8, 0.1, -20)
	ej.spot = ej.global_position
	var vd := main.arena.spawn("verdugo", Vector3(4, 0.1, -6)) as Verdugo
	vd.global_position = Vector3(4, 0.1, -6)
	vd.burst_cooldown = 99.0
	vd.slam_cooldown = 0.0
	for i in 120:
		await get_tree().physics_frame
		player.global_position = Vector3(0, 0.1, 0)
		player.velocity = Vector3.ZERO
		if ej.state == Ejecutor.State.AIM and ej.timer < 0.9 and vd.state == Verdugo.State.SLAM_WINDUP:
			break
	player.yaw = deg_to_rad(10)
	player.pitch = deg_to_rad(-4)
	player.add_look(0, 0)
	ej.set_physics_process(false)
	vd.set_physics_process(false)
	await _shot("e8_06_avisos_laser_y_anillo")
	get_tree().quit()
