extends Node
## Pruebas del helipuerto jugando solo: recorrerlo a pie, subir, bajar, despegar, saltar el viaje y llegar a la partida.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/heliport_test.tscn     (en sala: tests/coop_test)

var passed := 0
var failed := 0
var last := ""
var g: Node3D


func check(ok: bool, what: String, extra: Variant = "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print(("OK    " if ok else "FALLO ") + what + ("" if ok else "  -> " + str(extra)))


func _ready() -> void:
	_run.call_deferred()


func _until(f: Callable, seconds: float) -> float:
	for i in int(seconds * 60):
		if f.call():
			return i / 60.0
		await get_tree().physics_frame
	return -1.0


## Anda hasta un punto con el joystick, como un jugador. Segundos que tarda, o -1.
func _walk(to: Vector3, limit := 12.0) -> float:
	var p: Player = g.player
	var t := await _until(func() -> bool:
		var d := to - p.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.add_look(0.0, 0.0)
		p.move_input = Vector2(0, 0.6)
		return Vector2(d.x, d.z).length() < 0.6, limit)
	p.move_input = Vector2.ZERO
	return t


func _open() -> void:
	g = (load("res://zombie_lobby.tscn") as PackedScene).instantiate()
	g.keyboard_debug = false
	get_tree().root.add_child(g)
	await _until(func() -> bool: return g._black.color.a < 0.01, 20.0)


func _run() -> void:
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	CrashReport.previous_unclean = false
	MainMenu.scene_changer = func(p: String) -> void: last = p
	ZombieMaps.current = "granja"
	await _open()
	var p: Player = g.player
	check(g.net == null and g.panel.hint()[0] == "SUBE AL HELICÓPTERO", "Solo: sin sala, y dice qué hay que hacer")
	for w: Array in [["la puerta del barracón", Vector3(-10.4, 0, 2)], ["dentro del barracón", Vector3(-15.5, 0, 2)], ["la mesa de mapas", Vector3(-18.8, 0, 3.4)], ["fuera otra vez", Vector3(-10.4, 0, 2)], ["la entrada", Vector3(-4.8, 0, 13)], ["la garita", Vector3(3, 0, 13)], ["la torre", Vector3(20.5, 0, 7)], ["detrás de la pista", Vector3(18, 0, -16)], ["el otro lado de la pista", Vector3(18.6, 0, 3)], ["junto al helicóptero", Vector3(9.05, 0, -1.9)]]:
		check(await _walk(w[1]) >= 0.0, "A pie: se llega a %s" % w[0], p.global_position)
	p.weapons.trigger_down()
	check(p.weapons.shots_fired == 0, "En la base no se dispara")
	p.yaw = atan2(-(g.heli.global_position.x - p.global_position.x), -(g.heli.global_position.z - p.global_position.z))
	p.pitch = 0.0
	p.add_look(0.0, 0.0)
	await _until(func() -> bool: return not g.interaction.pills().is_empty(), 1.0)
	check(not g.interaction.pills().is_empty() and g.interaction.pills()[0][0]["text"] == "SUBIR", "Junto al portón sale SUBIR", p.global_position)
	g.interaction.key(0)
	check(await _until(func() -> bool: return g.heli.is_seated(p), 3.0) >= 0.0, "Sube andando y se sienta")
	await _until(func() -> bool: return g.pills.pills.size() == 2, 1.0)
	check(g.pills.pills.size() == 2 and g.pills.pills[1]["text"] == "DESPEGAR", "Sentado: BAJAR y DESPEGAR", g.pills.pills)
	g.pills.press(0)
	await _until(func() -> bool: return false, 0.3)
	check(not g.heli.riders.has(p) and p.is_physics_processing() and p.collision_layer != 0, "BAJAR lo deja en el suelo y puede moverse")
	check(await _walk(p.global_position + Vector3(4, 0, 6)) >= 0.0, "...y sigue andando")
	g._board("yo")
	await _until(func() -> bool: return g.heli.is_seated(p), 3.0)
	await _until(func() -> bool: return g.pills.pills.size() == 2, 1.0)
	g.pills.press(1)
	check(g.stage == 2, "DESPEGAR con todos dentro: se cierran los portones")
	check(await _until(func() -> bool: return g.stage == 3, 4.0) >= 0.0 and g._cam.current and not hud_shows(), "Cinemática: cámara propia y sin interfaz")
	await _until(func() -> bool: return false, 7.5)
	check(g.heli.height() > 15.0, "El helicóptero despega", g.heli.height())
	g.skip()
	check(await _until(func() -> bool: return last == MainMenu.ZOMBIE_EXPLORE_SCENE, 2.0) >= 0.0, "SALTAR lleva a la granja", last)
	var ex: GDScript = MainMenu.ZombieExplore
	check(ex.get("playing") and ex.get("arriving"), "...a una partida de verdad")
	g.queue_free()
	await get_tree().process_frame
	(load("res://scripts/main.gd") as GDScript).set("level_kind", "zombis")
	var e: Node3D = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(e)
	await _until(func() -> bool: return e.waves.game != null, 20.0)
	check(e.has_node("transporte"), "Llegada: el helicóptero se marcha por encima de la granja")
	check(e.player.weapons.locked == false and e.player.arms.visible, "...y el jugador tiene ya sus armas")
	print("Pasadas: %d  Fallidas: %d" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func hud_shows() -> bool:
	return g.hud.move_stick.visible or g.hud.menu_button.is_visible_in_tree()
