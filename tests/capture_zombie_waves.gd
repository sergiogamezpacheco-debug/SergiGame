extends Node
## Capturas de una partida del modo Zombis en GRANJA: día, atardecer, noche, luces, alambrada, interfaz y abatido.
## Uso: OUT=/tmp/w ONLY=noche,... xvfb-run godot --rendering-driver opengl3 ... res://tests/capture_zombie_waves.tscn
## PERF=1 godot --headless ... : solo mide el tiempo de cálculo de cada oleada con todos sus zombis a la vez.

const MainScript := preload("res://scripts/main.gd")
const Explore := preload("res://scripts/zombies/zombie_explore.gd")
## Vistas sueltas: [desde, hacia, momento del día]
const VIEWS := {
	"dia": [Vector3(20, 5, 34), Vector3(0, 3, 4), 0.0],
	"atardecer": [Vector3(20, 5, 34), Vector3(0, 3, 4), 0.45],
	"anochecer": [Vector3(20, 5, 34), Vector3(0, 3, 4), 0.7],
	"noche": [Vector3(20, 5, 34), Vector3(0, 3, 4), 1.0],
	"noche_aerea": [Vector3(38, 34, 52), Vector3(-4, 0, 0), 1.0],
	"luna": [Vector3(20, 1.7, -20), Vector3(-8, 14, -45), 1.0],
	"farola": [Vector3(3.5, 1.7, 36), Vector3(10, 3.2, 28), 1.0],
	"foco": [Vector3(-15.6, 3.2, -5.0), Vector3(-12, 3.9, -2.0), 1.0],
	"focos_atras": [Vector3(14, 2.2, -21), Vector3(0, 2.5, -8), 1.0],
	"alambrada": [Vector3(16, 1.7, -40.5), Vector3(24, 0.4, -47), 0.0],
	"alambrada_cerca": [Vector3(48.0, 1.3, -31), Vector3(51, 0.4, -25), 0.3],
	"alambrada_noche": [Vector3(-9, 1.7, 45), Vector3(-5, 0.7, 50), 1.0],
	"interruptor": [Vector3(1.4, 1.7, 5.9), Vector3(1.75, 1.6, 7.7), 1.0],
	"salon_noche": [Vector3(-4, 1.9, 6.5), Vector3(-9, 1.1, 1.5), 1.0],
}

var game: Node3D
var player: Player
var cam: Camera3D
var out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_environment("OUT")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	if OS.has_environment("SKIN"):
		Progression.add_mana(9000)
		Progression.buy_item("cosmetics", OS.get_environment("SKIN"))
		Progression.equip_cosmetic("personaje", OS.get_environment("SKIN"))
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	Explore.playing = true
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	player = game.player
	player.invulnerable = true
	game.refuge.protect(true)
	while game.waves.game == null:
		await get_tree().process_frame
	await _wait(30)
	if OS.get_environment("PERF") != "":
		await _perf()
		get_tree().quit()
		return
	cam = Camera3D.new()
	cam.fov = 65.0
	cam.near = 0.05
	add_child(cam)
	RenderingServer.render_loop_enabled = false
	var only := OS.get_environment("ONLY").split(",", false)
	for v: String in VIEWS:
		if only.is_empty() or v in only:
			game.night.jump_to(VIEWS[v][2])
			await _wait(20)
			await _shot(v, VIEWS[v][0], VIEWS[v][1])
	for s: String in ["linterna", "oleada", "descanso", "aviso", "abatido", "final"]:
		if only.is_empty() or s in only:
			await call("_" + s)
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name: String, from := Vector3.INF, to := Vector3.ZERO) -> void:
	var eyes := from == Vector3.INF
	if eyes:
		player.camera.current = true
	else:
		cam.current = true
		cam.look_at_from_position(from, to)
	game.hud.visible = eyes
	player.visible = eyes
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
	RenderingServer.render_loop_enabled = false
	player.camera.current = true


func _stand(p: Vector3, look: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	var d := look - (p + Vector3(0, 1.6, 0))
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0.0, 0.0)


func _some(ids: Array, at: Vector3, gap := 1.7) -> void:
	for i in ids.size():
		var z: Zombie = game.director.spawn(ids[i], at + Vector3((i - ids.size() * 0.5) * gap, 0, (i % 2) * 1.6))
		z.face(player.global_position - z.global_position, TAU)


func _linterna() -> void:
	game.night.jump_to(1.0)
	_stand(Vector3(17, 0.1, -30), Vector3(22, 1, -44))
	game.director.hunt = false
	_some(["normal", "granjero", "acorazado", "perro"], Vector3(20.5, 0, -39))
	await _wait(25)
	await _shot("linterna")
	game.director.clear_all()


func _oleada() -> void:
	game.waves.begin(8)
	game.night.jump_to(1.0)
	game.director.queue.resize(20)
	_stand(Vector3(3, 0.1, 13.5), Vector3(4, 1.0, 28))
	_some(["normal", "granjero", "quimico", "normal", "panzer", "perro", "normal"], Vector3(5, 0, 25))
	await _wait(45)
	await _shot("oleada")
	game.director.clear_all()


func _descanso() -> void:
	game.waves.game.set_wave(2)
	game.night.jump_to(0.12)
	game.waves._end_wave()
	_stand(Vector3(6, 0.1, 24), Vector3(0, 2.5, 8))
	await _wait(20)
	await _shot("descanso")


func _aviso() -> void:
	game.waves.begin(4)
	game.night.jump_to(0.45)
	game.director.queue.clear()
	var c: Civilian = game.refuge.civilians[1]
	_stand(c.global_position + Vector3(-1.0, 0, 3.2), c.global_position + Vector3(0, 1, 0))
	game.match_hud.reset()
	_some(["normal", "granjero"], c.global_position + Vector3(2.5, 0, -0.6))
	await _wait(25)
	await _shot("aviso")
	game.director.clear_all()


func _abatido() -> void:
	game.waves.begin(6)
	game.night.jump_to(0.9)
	game.director.queue.clear()
	_stand(Vector3(3, 0.1, 15), Vector3(-2, 1.0, 26))
	_some(["normal", "granjero", "perro"], Vector3(0, 0, 22))
	player.invulnerable = false
	player.take_damage(9999.0, Vector3(0, 1, 20))
	await _wait(70)
	await _shot("abatido")
	game.down.reset()
	player.respawn()
	player.invulnerable = true
	game.director.clear_all()


func _final() -> void:
	game.waves.game.set_wave(10)
	game.waves.game.time = 912.0
	game._on_completed()
	for i in 40:
		await get_tree().process_frame
	await _shot("final")


class Clock:
	extends Node
	static var from := 0
	static var times: PackedFloat32Array = []
	var last := false

	func _physics_process(_d: float) -> void:
		if last:
			times.append((Time.get_ticks_usec() - from) / 1000.0)
		else:
			from = Time.get_ticks_usec()


## Tiempo de lógica por paso con cada oleada al máximo (como en capture_zombie_refuge). Sin dibujo: no es una cifra de FPS.
func _perf() -> void:
	for last: bool in [false, true]:
		var c := Clock.new()
		c.last = last
		c.process_physics_priority = 10000 if last else -10000
		add_child(c)
	for c: Civilian in game.refuge.civilians:
		c.protected = true
	for n: int in [0, 1, 4, 7, 10]:
		game.director.clear_all()
		if n > 0:
			game.waves.begin(n)
			game.night.jump_to(NightConfig.dusk_for(n))
			for k in 40 * 20:
				if game.director.alive() >= WaveConfig.wave(n)["alive"]:
					break
				await get_tree().physics_frame
		await _wait(60)
		Clock.times.clear()
		await _wait(400)
		var all := Clock.times.duplicate()
		all.sort()
		var sum := 0.0
		for v in all:
			sum += v
		print("PERF oleada %d: %d zombis, %.2f ms de media, %.2f ms en el 1 %% peor, memoria %.0f MB" % [n, game.director.alive(), sum / all.size(), all[int(all.size() * 0.99)],
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
