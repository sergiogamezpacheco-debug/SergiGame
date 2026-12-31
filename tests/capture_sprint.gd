extends Node
## Capturas del HUD con sprint, recarga y munición, y de la mano que atrapa un botiquín.
## xvfb-run godot --resolution 1600x720 --path . res://tests/capture_sprint.tscn


func _ready() -> void:
	_run.call_deferred()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/screens")
	get_viewport().get_texture().get_image().save_png("res://build/screens/%s.png" % n)


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(5000)
	for id in ["ak47", "escopeta"]:
		Progression.buy_item("weapons", id)
	Settings.values["equipped_weapons"] = ["ak47", "escopeta", "minigun", "katana"]
	var explore := load("res://scripts/zombies/zombie_explore.gd")
	explore.playing = true
	explore.keyboard_debug = false
	ZombieMaps.current = "granja"
	var x: Node = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(x)
	while not (x.kit and x.kit.medkits > 0):
		await get_tree().physics_frame
	x.waves.process_mode = Node.PROCESS_MODE_DISABLED
	var p: Player = x.player
	p.weapons.select(p.weapons.weapons.find_custom(func(w: Weapon) -> bool: return w.id == "ak47"))
	p.weapons.weapon().mag = 12
	p.move_input = Vector2(0, 1)
	x.hud.router.handle_touch(1, x.hud.sprint_button.center, true)
	x.hud.router.handle_touch(2, x.hud.reload_button.center, true)
	for i in 40:
		await get_tree().physics_frame
	await _shot("sprint_hud")
	p.move_input = Vector2.ZERO
	x.hud.router.release_all()
	for i in 120:
		await get_tree().physics_frame
	var hand := CatchHand.new()
	p.camera.add_child(hand)
	hand.setup(p)
	hand.start("medkit")
	hand.set_process(false)
	for t: float in [0.38, 0.47, 0.6]:
		hand.time = t - 0.001
		hand._process(0.001)
		await get_tree().process_frame
		await _shot("atrapar_%d" % int(t * 100))
	get_tree().quit()
