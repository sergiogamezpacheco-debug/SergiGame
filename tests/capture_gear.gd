extends Node
## Capturas de las dos armas, los botones nuevos, el inventario médico y sus animaciones.
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --resolution 1600x720 --path . res://tests/capture_gear.tscn     ONLY=hud,...

var x: Node
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Solo se dibuja para la foto (necesita --fixed-fps 60).
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/screens")
	get_viewport().get_texture().get_image().save_png("res://build/screens/%s.png" % n)
	RenderingServer.render_loop_enabled = false


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.values["fire_button"] = true
	Progression.add_mana(50000)
	for id in ["ak47", "pistola", "scar"]:
		Progression.buy_item("weapons", id)
	Settings.values["equipped_weapons"] = ["ak47", "pistola"]
	var explore := load("res://scripts/zombies/zombie_explore.gd")
	explore.playing = true
	explore.keyboard_debug = false
	ZombieMaps.current = "granja"
	x = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(x)
	while not (x.kit and x.kit.medkits > 0):
		await get_tree().physics_frame
	x.waves.process_mode = Node.PROCESS_MODE_DISABLED
	p = x.player
	p.invulnerable = true
	x.kit.reset(true)
	RenderingServer.render_loop_enabled = false
	var hud: Hud = x.hud
	await _frames(20)
	await _shot("g_hud")
	hud.router.handle_touch(4, hud.aim_button.center, true)
	await _frames(20)
	await _shot("g_apuntar")
	hud.router.handle_touch(4, hud.aim_button.center, false)
	p.toggle_crouch()
	p.pitch = -0.5
	await _frames(20)
	await _shot("g_agachado")
	p.toggle_crouch()
	p.pitch = 0.0
	p.health = 40.0
	for id: String in FieldKit.MEDICAL:
		x.medkit.equip(id)
		await _frames(20)
		await _shot("g_mano_" + id)
		x.medkit.use()
		await _frames(int(x.medkit.duration() * 60 * (0.5 if id != "adrenaline" else 0.62)))
		await _shot("g_usa_" + id)
		while x.medkit.is_working():
			await _frames(1)
		x.medkit.stow()
		await _frames(20)
	x.gear.gesture.play("push")
	await _frames(9)
	await _shot("g_empujar")
	await _frames(30)
	x.gear.gesture.play("drop", LootMesh.mesh("pills"), 0.6)
	await _frames(6)
	await _shot("g_soltar")
	await _frames(30)
	var r := RemotePlayer.new()
	r.setup_remote({"uid": "aa", "name": "Ana", "profile": {"weapons": ["scar", "katana"], "health_max": 100.0}})
	x.add_child(r)
	var at := p.global_position + p.global_basis * Vector3(0.2, 0, -2.3)
	r.move.push(at, p.yaw + PI)
	r.global_position = at
	await _frames(20)
	x.medkit.patient = r
	r.health = 40.0
	x.kit.medkits = 1
	x.medkit.start("medkit", r)
	await _frames(70)
	await _shot("g_vendar")
	x.medkit.stop()
	r.item = 3
	await _frames(10)
	await _shot("g_companero")
	r.item = 0
	r.is_crouching = true
	await _frames(20)
	await _shot("g_companero_agachado")
	var d := PlayerDown.new()
	d.title = "Ana"
	d.setup(r)
	d.fall()
	at = p.global_position + p.global_basis * Vector3(0.0, 0, -1.5)
	r.move.push(at, p.yaw + PI)
	p.pitch = -0.45
	await _frames(40)
	await _shot("g_caido")
	x.gear.gesture.start_revive(d)
	await _frames(100)
	await _shot("g_reanimar")
	x.gear.gesture.stop_revive()
	r.queue_free()
	var w: WeaponPickup = null
	for q in x.pickups:
		if q is WeaponPickup:
			w = q
			break
	if w:
		p.global_position = w.global_position + Vector3(0, 0.05, 1.7)
		p.yaw = 0.0
		p.pitch = -0.6
		p.add_look(0, 0)
		await _frames(20)
		await _shot("g_arma_suelo")
	get_tree().quit()
