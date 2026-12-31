extends Node3D
## Escena principal: nivel + jugador + controles táctiles + tutorial + oleadas.

var level: Node3D
var player: Player
var hud: Hud
var tutorial: Tutorial
var fx: Fx
var projectiles: EnemyProjectiles
var arena: Arena
## Solo en los niveles de campaña (Despertar, Fundición, Ciudad condenada).
var campaign: Campaign
var mana_drops: ManaDrops
## Secretos sin descubrir. Solo en los niveles de campaña.
var secrets: SecretSpots
var abilities: AbilityRunner
## Objetos médicos, dos armas en el suelo y sus gestos (null en las salas de pruebas).
var gear: Gear
var pickups: Array[MapPickup] = []


func _ready() -> void:
	print("[juego] entrando en partida, nivel: ", level_kind)
	# Nivel: la Fundición Ceniza-4 (Fase 6). Las pruebas automáticas usan la sala de pruebas.
	Enemy.nav_map = RID()
	Enemy.bounds = AABB()
	Enemy.hazard_boxes = []
	Arena.wave_list = Arena.WAVES
	if level_kind == "test" or level_kind == "bestias":
		level = TestLevel.new()
		Arena.spawn_list = Arena.SPAWN_POINTS
		Enemy.doorways = []
		Arena.wave_list = Arena.TRIAL_WAVES
		if level_kind == "bestias":
			Arena.wave_list = Arena.BEAST_WAVES
	elif is_campaign() or level_kind in ["samurai", "guardian", "grandullon", "ronin"]:
		level = create_campaign_level(level_kind)
		Arena.spawn_list = []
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
	elif level is LevelBase:
		player.spawn_point = (level as LevelBase).player_start
		player.spawn_yaw = (level as LevelBase).player_yaw
	add_child(player)
	player.respawn()
	print("[juego] jugador listo, armas: ", player.weapons.weapons.map(func(w): return w.id))

	arena = Arena.new()
	arena.player = player
	add_child(arena)
	# Al morir: reaparición instantánea (en player.respawn) y la oleada vuelve a empezar.
	player.died.connect(arena.restart_wave)

	abilities = AbilityRunner.new()
	add_child(abilities)
	abilities.setup(player, arena)

	hud = Hud.new()
	hud.abilities = abilities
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
	if level is LevelBase:
		campaign = Campaign.new()
		campaign.name = "Campaign"
		add_child(campaign)
		campaign.setup(level, player, arena, hud)
		hud.combat.show_banner((level as LevelBase).title)
	mana_drops = ManaDrops.new()
	add_child(mana_drops)
	mana_drops.setup(player, arena, level_kind, campaign)
	if campaign:
		secrets = SecretSpots.new()
		add_child(secrets)
		secrets.setup(level_kind)

	if campaign or level is FoundryLevel:
		_setup_gear()

	if edit_layout_on_start:
		# Se viene de Configuración > Editar distribución táctil: sin tutorial ni enemigos.
		hud.open_editor.call_deferred()
	elif campaign:
		pass   # en la campaña no hay oleadas: los enemigos aparecen al entrar en cada zona
	elif not bool(Settings.get_value("tutorial_done")):
		tutorial.start()
	elif auto_start_combat:
		_start_combat_soon()
	_finish_loading()
	print("[juego] partida en marcha")
	_log_first_frames()


## Las pruebas automáticas lo desactivan para controlar cuándo aparecen enemigos.
static var auto_start_combat := true
## "foundry" (mapa de la Fase 6), "test" (sala de pruebas, la usan las pruebas automáticas),
## "bestias" (sala de pruebas con oleadas de Loupoli, Depredador óseo y Juggernaut),
## "samurai" (zona de pruebas del jefe: la sala del trono del nivel 5), "guardian" (zona de pruebas del
## Guardián Serpentino: la caverna de México 3), "grandullon" (la nave de montaje de la fábrica),
## "ronin" (la sala del trono del nivel 5 con el Samurái a punto de caer)
## o un nivel de campaña: "nivel1" Despertar, "nivel2" Fundición, "nivel3" La fábrica de guerra,
## "nivel4" El camino de los mil ninjas, "japon2" La capital caída, "nivel5" El templo
## del Samurái, "nivel6" La jungla maldita, "nivel7" La ciudadela de obsidiana, "mexico3" El templo
## de la serpiente. El orden de juego está en Campaign.LEVEL_ORDER.
static var level_kind := "foundry"
## Se abre directamente el editor de controles y al terminar se vuelve al menú.
static var edit_layout_on_start := false
## Teclado WASD de depuración en ordenador. Las pruebas que mueven al jugador directamente lo apagan.
static var keyboard_debug := true


## Lo mismo que en Zombis, con lo de siempre: munición sin contar y sin repartir nada más por el nivel.
func _setup_gear() -> void:
	gear = Gear.for_campaign(self, player, hud)
	_restock()


func _restock() -> void:
	if gear == null:
		return
	gear.reset()
	gear.kit.reset()
	for p in pickups:
		if is_instance_valid(p):
			p.queue_free()
	pickups.clear()
	await get_tree().physics_frame        # el suelo tiene que existir para apoyarlas
	if not campaign or not pickups.is_empty() or not is_inside_tree():
		return
	var worn: Array = player.weapons.weapons.map(func(w: Weapon) -> String: return w.id)
	pickups = WeaponPickup.lay_out(level, (level as LevelBase).player_start, (level as LevelBase).player_yaw, worn, [], false)
	for p in pickups:
		gear.watch(p)


static func is_campaign() -> bool:
	return level_kind in Campaign.LEVEL_ORDER


static func create_campaign_level(id: String) -> LevelBase:
	match id:
		"nivel2": return LevelFundicion.new()
		"nivel3": return LevelFabrica.new()
		"nivel4": return LevelNinjas.new()
		"nivel5": return LevelFortaleza.new()
		"japon2": return LevelCapital.new()
		"mexico3": return LevelSerpiente.new()
		"nivel6": return LevelJungla.new()
		"nivel7": return LevelCiudadela.new()
		"samurai":
			# Zona de pruebas del jefe: solo la sala del trono (no desbloquea la Katana).
			var lv := LevelFortaleza.new()
			lv.arena_only = true
			return lv
		"ronin":
			# Zona de pruebas del Ronin carmesí: la sala del trono, con el Samurái casi vencido.
			var lv := LevelFortaleza.new()
			lv.arena_only = true
			lv.duel = true
			return lv
		"guardian":
			# Zona de pruebas del Guardián Serpentino: solo el corazón del templo.
			var lv := LevelSerpiente.new()
			lv.arena_only = true
			return lv
		"grandullon":
			# Zona de pruebas del Grandullón: solo la nave de montaje de la fábrica.
			var lv := LevelFabrica.new()
			lv.arena_only = true
			return lv
	return LevelDespertar.new()


func _start_combat_soon() -> void:
	if not auto_start_combat or campaign:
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
	Gore.instance.clear()
	Dismember.instance.clear()
	Wounds.instance.clear()
	if campaign:
		campaign.reset()
	_restock()
	player.respawn()
	abilities.restart()
	if campaign:
		return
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


## Con la pantalla de carga puesta se preparan los sombreadores, y luego se desvanece.
func _finish_loading() -> void:
	var screen := LoadingScreen.instance
	if not is_instance_valid(screen):
		screen = LoadingScreen.new()   # se ha entrado sin pasar por el menú
		add_child(screen)
	var t0 := Time.get_ticks_msec()
	var warm := ShaderWarmup.new()
	add_child(warm)
	await warm.run(self, screen.progress)
	print("[juego] %d materiales preparados en %d ms" % [warm.materials, Time.get_ticks_msec() - t0])
	warm.queue_free()
	screen.finish()


## Teclado y ratón solo para probar en ordenador; en Android se usan los controles táctiles.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if not player.request_double_jump():
					player.request_jump()
			KEY_Q:
				player.dodge(-1)
			KEY_E:
				player.dodge(1)
			KEY_C:
				player.toggle_crouch()
			KEY_F when gear != null:
				gear.interaction.key(0)


func _physics_process(_delta: float) -> void:
	if keyboard_debug and not OS.has_feature("mobile") and not hud.move_stick.is_active():
		var k := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if k != Vector2.ZERO or player.move_input != Vector2.ZERO:
			player.move_input = k.limit_length(1.0)
