extends Node3D
## Escena principal: nivel + jugador + controles táctiles + tutorial + oleadas.

var level: Node3D
var player: Player
var hud: Hud
var tutorial: Tutorial
var fx: Fx
var projectiles: EnemyProjectiles
var arena: Arena


func _ready() -> void:
	print("[juego] entrando en partida, nivel: ", level_kind)
	# Nivel: la Fundición Ceniza-4 (Fase 6). Las pruebas automáticas usan la sala de pruebas.
	if level_kind == "test":
		level = TestLevel.new()
		Arena.spawn_list = Arena.SPAWN_POINTS
		Enemy.doorways = []
	else:
		level = FoundryLevel.new()
		Arena.spawn_list = FoundryLevel.SPAWN_POINTS
		Enemy.doorways = FoundryLevel.DOORWAYS
	add_child(level)
	print("[juego] nivel creado")

	fx = Fx.new()
	add_child(fx)
	projectiles = EnemyProjectiles.new()
	add_child(projectiles)

	player = Player.new()
	if level is FoundryLevel:
		player.spawn_point = FoundryLevel.PLAYER_START
		player.spawn_yaw = FoundryLevel.PLAYER_YAW
	add_child(player)
	player.respawn()
	print("[juego] jugador listo, armas: ", player.weapons.weapons.map(func(w): return w.id))

	arena = Arena.new()
	arena.player = player
	add_child(arena)
	# Al morir: reaparición instantánea (en player.respawn) y la oleada vuelve a empezar.
	player.died.connect(arena.restart_wave)

	hud = Hud.new()
	add_child(hud)
	hud.setup(player)
	hud.attach_arena(arena)
	print("[juego] HUD listo")

	print("[juego] creando tutorial")
	tutorial = Tutorial.new()
	tutorial.player = player
	tutorial.hud = hud
	tutorial.level = level
	add_child(tutorial)
	hud.replay_tutorial_requested.connect(func(): arena.stop(); player.respawn(); tutorial.start())
	hud.restart_requested.connect(restart_level)
	hud.menu_requested.connect(back_to_menu)
	hud.editor_closed.connect(_on_editor_closed)
	tutorial.finished.connect(func(): _start_combat_soon())
	arena.wave_started.connect(func(n: int) -> void: Settings.record_wave(level_kind, n))

	if edit_layout_on_start:
		# Se viene de Configuración > Editar distribución táctil: sin tutorial ni enemigos.
		hud.open_editor.call_deferred()
	elif not bool(Settings.get_value("tutorial_done")):
		tutorial.start()
	elif auto_start_combat:
		_start_combat_soon()
	_fade_from_black()
	print("[juego] partida en marcha")
	_log_first_frames()


## Las pruebas automáticas lo desactivan para controlar cuándo aparecen enemigos.
static var auto_start_combat := true
## "foundry" (mapa de la Fase 6) o "test" (sala de pruebas, la usan las pruebas automáticas).
static var level_kind := "foundry"
## Se abre directamente el editor de controles y al terminar se vuelve al menú.
static var edit_layout_on_start := false
## Teclado WASD de depuración en ordenador. Las pruebas que mueven al jugador directamente lo apagan.
static var keyboard_debug := true


func _start_combat_soon() -> void:
	if not auto_start_combat:
		return
	var gen := _combat_gen
	# Temporizadores de partida: se detienen con la pausa (process_always = false).
	await get_tree().create_timer(3.0, false).timeout
	# En la Fundición los enemigos esperan a que entres en la nave (el muelle es para aprender).
	while level is FoundryLevel and player.global_position.z > 0.0:
		await get_tree().create_timer(0.5, false).timeout
		if gen != _combat_gen:
			return
		if tutorial.is_running():
			return
	if gen == _combat_gen and not arena.active and not tutorial.is_running():
		arena.start(1)


var _combat_gen := 0


## REINICIAR NIVEL: fuera enemigos y proyectiles, el jugador vuelve al inicio y las
## oleadas empiezan de nuevo desde la primera.
func restart_level() -> void:
	get_tree().paused = false
	_combat_gen += 1
	arena.stop()
	projectiles.clear()
	player.respawn()
	if tutorial.is_running():
		tutorial.start()
	else:
		_start_combat_soon()


## VOLVER AL MENÚ PRINCIPAL: se guarda todo y se cambia de escena (la partida se descarta).
func back_to_menu(screen := "") -> void:
	Settings.save_settings()
	_combat_gen += 1
	MainMenu.open_screen = screen
	var fader := _fader()
	fader.color.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fader, "color:a", 1.0, 0.3)
	tw.tween_callback(func() -> void:
		get_tree().paused = false
		MainMenu.change_scene(get_tree(), "res://menu.tscn"))


func _on_editor_closed() -> void:
	if edit_layout_on_start:
		edit_layout_on_start = false
		back_to_menu("settings")


## Marcas en el registro para saber si llega a dibujar la partida.
func _log_first_frames() -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	print("[juego] primeros fotogramas dibujados")
	await get_tree().create_timer(5.0).timeout
	print("[juego] 5 s jugando sin problemas, FPS ", Engine.get_frames_per_second())


func _fader() -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	return r


func _fade_from_black() -> void:
	var r := _fader()
	var tw := create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.5)
	tw.tween_callback(r.get_parent().queue_free)


## Teclado y ratón solo para probar en ordenador; en Android se usan los controles táctiles.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if not player.request_double_jump():
					player.request_jump()


func _physics_process(_delta: float) -> void:
	if keyboard_debug and not OS.has_feature("mobile") and not hud.move_stick.is_active():
		var k := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if k != Vector2.ZERO or player.move_input != Vector2.ZERO:
			player.move_input = k.limit_length(1.0)
