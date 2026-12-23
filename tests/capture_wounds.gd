extends Node
## Capturas de heridas y deterioro: cada enemigo en sus tres estados, cada arma y tras perder partes.
## Necesita Xvfb: xvfb-run godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tests/capture_wounds.tscn
## ONLY=estados,armas,cortes y KIND=verdugo limitan lo que se dibuja.

const OUT := "res://build/wounds/"
const KINDS := {"condenado": [3.4, 0.95], "desgarrador": [3.0, 0.65], "verdugo": [5.4, 1.4], "ejecutor": [3.6, 0.95], "calavera": [2.6, 1.6]}
## arma -> [daño por golpe, golpes, ¿cuerpo a cuerpo?]
const WEAPONS := {"minigun": [3.0, 12], "voltaico": [20.0, 1], "misiles": [25.0, 1], "matadora": [3.0, 9], "sierra": [6.0, 4], "katana": [12.0, 2],
	"hojas": [7.0, 3], "infierno": [12.0, 1], "brazales": [8.0, 2], "cola": [3.0, 6], "reventon": [20.0, 1]}

var main: Node
var player: Player
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _spawn(kind: String, turn := 0.35) -> Enemy:
	main.arena.stop()
	Gore.instance.clear()
	Dismember.instance.clear()
	Wounds.instance.clear()
	await _frames(2)
	var d: float = KINDS[kind][0]
	var e: Enemy = main.arena.spawn(kind, Vector3.ZERO)
	e.global_position = Vector3(0, 0.05 if kind != "calavera" else 1.5, -d)
	e.rotation.y = PI + turn
	e.set_physics_process(false)
	var mid := Vector3(0, KINDS[kind][1], -d)
	cam.global_position = mid + Vector3(0.5, 0.35, d)
	cam.look_at(mid)
	cam.make_current()
	await _frames(3)
	return e


## Golpe de verdad: daño, sangre, herida y corte, desde la cámara y con algo de dispersión.
func _shoot(e: Enemy, fx: String, dmg: float, spread: float) -> void:
	var from := cam.global_position
	var mid := Vector3(0, float(KINDS[_kind][1]), e.global_position.z)
	var to := mid + Vector3(randf_range(-spread, spread) * 0.7, randf_range(-spread, spread), 0)
	var dir := (to - from).normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 30.0, WeaponController.LAYER_ENEMY)
	var hit := e.get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = hit.get("position", mid)
	var before := e.health
	e.health -= dmg
	var res := {"dealt": before - e.health, "killed": false, "crit": false}
	Gore.instance.hit(e, at, from, fx, res)
	Wounds.instance.hit(e, at, from, dir, fx, res)


func _shot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


var _kind := ""


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	seed(5)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	settings.values["show_fps"] = false
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(30)
	player = main.player
	player.invulnerable = true
	main.arena.stop()
	main.hud.visible = false
	player.global_position = Vector3(0, 0.05, 6)
	player.camera.get_children().map(func(c): if c is Node3D: c.visible = false)
	cam = Camera3D.new()
	cam.fov = 38.0
	get_tree().root.add_child(cam)
	var only := OS.get_environment("ONLY")
	var one := OS.get_environment("KIND")
	for kind: String in KINDS:
		if one != "" and not kind in one.split(","):
			continue
		_kind = kind
		var wide := 0.75 if kind in ["condenado", "ejecutor"] else (1.0 if kind == "verdugo" else 0.35)
		if only == "" or "estados" in only:
			var e: Enemy = await _spawn(kind)
			var n := 0
			for goal: float in [1.0, 0.72, 0.45, 0.12]:
				while e.health / e.max_health > goal:
					_shoot(e, "minigun" if n % 5 < 3 else ["matadora", "hojas"][n % 2], e.max_health * 0.03, wide)
					n += 1
					await _frames(3)
				await _frames(40)
				await _shot("estado_%s_%d" % [kind, int(goal * 100)])
		if only == "" or "armas" in only:
			for w: String in WEAPONS:
				var e: Enemy = await _spawn(kind)
				for i in int(WEAPONS[w][1]):
					_shoot(e, w, e.max_health * float(WEAPONS[w][0]) / 100.0, wide * (0.35 if WEAPONS[w][1] > 1 else 0.05))
					await _frames(4)
				await _frames(26)
				await _shot("arma_%s_%s" % [kind, w])
		if only == "" or "cortes" in only:
			var e: Enemy = await _spawn(kind)
			for i in 26:
				_shoot(e, ["minigun", "katana", "matadora"][i % 3], e.max_health * 0.03, wide)
				await _frames(2)
			await _frames(20)
			await _shot("corte_%s_a" % kind)
			var ids: Array = {"condenado": ["arm_l", "shin_r"], "ejecutor": ["arm_l", "leg_r"], "verdugo": ["forearm_l", "shield_r", "leg_l"], "desgarrador": ["leg_fl", "plate_f"], "calavera": ["horn_l", "jaw"]}[kind]
			for id: String in ids:
				Dismember.instance.sever(e, id, Vector3(-0.5, 0.2, 0.5), 0.1)
			await _frames(100)
			await _shot("corte_%s_b" % kind)
	get_tree().quit()
