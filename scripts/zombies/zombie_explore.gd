extends Node3D
## Escena del modo Zombis: el escenario y el jugador con sus armas y sus controles de siempre. Tiene tres usos:
##   - EXPLORAR: un paseo sin nadie más.
##   - PROBAR ZOMBIS (`with_zombies`): el refugio y la herramienta que genera zombis. No es una partida.
##   - JUGAR (`playing`): la partida, con sus oleadas, la noche, el jugador abatido y sus estadísticas.
## Ninguno da Maná ni toca el progreso de la campaña.
## La campaña tiene su propia escena (main.gd); esta solo reutiliza sus piezas.

const MENU := "res://menu.tscn"

## Lo pone el menú antes de abrir la escena.
static var with_zombies := false
static var playing := false

var level: LevelBase
var director: ZombieDirector
var panel: ZombiePanel
var refuge: ZombieRefuge
var night: FarmNight
var supplies: SupplyDrops
var waves: ZombieWaves
var squad: ZombieSquad
var down: PlayerDown             # el jugador de este móvil
var spectator: SpectatorView
var match_hud: MatchHud
var kit: FieldKit                       # munición, botiquines y chapas del jugador (null en EXPLORAR)
var medkit: MedkitHands
var pickups: Array[MapPickup] = []
var _kit_hud: KitHud
var player: Player
var hud: Hud
var abilities: AbilityRunner
var projectiles: EnemyProjectiles
var _leaving := false


func _ready() -> void:
	var id := ZombieMaps.current if ZombieMaps.exists(ZombieMaps.current) else ZombieMaps.selected()
	print("[zombis] visitando el mapa: ", id)
	level = ZombieMaps.create(id)
	add_child(level)
	Gore.infected = true
	Gore.stain_life = GoreConfig.ZOMBIE_STAIN_LIFE
	Dismember.piece_life = GoreConfig.ZOMBIE_PIECE_LIFE
	add_child(Fx.new())
	projectiles = EnemyProjectiles.new()
	add_child(projectiles)
	player = Player.new()
	player.spawn_point = level.player_start
	player.spawn_yaw = level.player_yaw
	add_child(player)
	player.health_regen = ZombieRules.PLAYER_HEALTH_REGEN
	player.respawn()
	if level is LevelGranja:
		night = FarmNight.new()
		add_child(night)
		night.setup(level, player)
	# Las habilidades piden un gestor de combate: aquí está parado y no crea enemigos.
	var arena := Arena.new()
	arena.player = player
	add_child(arena)
	abilities = AbilityRunner.new()
	add_child(abilities)
	abilities.setup(player, arena)
	hud = Hud.new()
	hud.abilities = abilities
	add_child(hud)
	hud.setup(player)
	hud.mana_counter.visible = false
	hud.restart_requested.connect(restart)
	hud.menu_requested.connect(back_to_menu)
	hud.replay_tutorial_requested.connect(func() -> void: hud.combat.show_banner("El tutorial está en la campaña"))
	if not playing:
		hud.combat.show_banner(level.title)
	if with_zombies or playing:
		director = ZombieDirector.new()
		add_child(director)
		director.setup(level, id)
		refuge = ZombieRefuge.new()
		add_child(refuge)
		refuge.setup(level, player, hud)
		director.spawned.connect(NightLights.light_up)
		refuge.start(RefugeConfig.CIVILIANS.size() if playing else ZombieRefuge.wanted)
		supplies = SupplyDrops.new()
		add_child(supplies)
		supplies.setup(level, player)
		supplies.night = night
		_setup_kit()
		var marks := SupplyMarkers.new()
		hud.root.add_child(marks)
		hud.root.move_child(marks, 0)
		marks.setup(supplies)
		for c in refuge.civilians:
			NightLights.light_up(c)
		refuge.defeat_screen.retry.connect(restart)
		refuge.defeat_screen.leave.connect(back_to_menu)
	if playing:
		_setup_match()
	elif with_zombies:
		panel = ZombiePanel.new()
		hud.add_child(panel)
		panel.setup(director, hud, refuge, night, supplies)
	_finish_loading()


## Lo que lleva encima el jugador. Es suyo y de esta partida: la campaña ni lo lee ni lo guarda.
func _setup_kit() -> void:
	kit = FieldKit.new()
	kit.setup("player1", player.weapons.weapons, player)
	supplies.kits = [kit]
	medkit = MedkitHands.new()
	player.camera.add_child(medkit)
	medkit.setup(player)
	medkit.others.append(refuge.hands.is_working)
	refuge.interaction.busy.append(medkit.is_working)
	var button := MedkitButton.new()
	button.setup(kit, medkit)
	hud.router.add_touch_control(button)
	hud.router.controls.erase(button)       # por delante de la zona de cámara
	hud.router.controls.push_front(button)
	var notes := KitHud.new()
	hud.root.add_child(notes)
	hud.root.move_child(notes, 0)
	notes.setup(player, kit, medkit)
	supplies.collected.connect(func(_c: SupplyCrate, who: Node, got: Array) -> void:
		if who == player:
			notes.picked(got))
	_kit_hud = notes


## Equipo de partida (lleno en la herramienta de pruebas) y botiquines y munición repartidos otra vez por el mapa.
func _restock() -> void:
	medkit.stop()
	kit.reset(not playing)
	for p in pickups:
		if is_instance_valid(p):
			p.queue_free()
	pickups = MapPickup.scatter(level, ZombieMaps.current)
	for p in pickups:
		p.collected.connect(func(who: Node, got: Array) -> void:
			if who == player:
				_kit_hud.picked(got))


func _setup_match() -> void:
	waves = ZombieWaves.new()
	add_child(waves)
	waves.setup(director)
	squad = ZombieSquad.new()
	add_child(squad)
	squad.home = (level.get("rooms") as Dictionary).get("salón", level.player_start)
	down = squad.add(player, hud)
	spectator = SpectatorView.new()
	hud.root.add_child(spectator)
	spectator.apply_layout(get_viewport().get_visible_rect().size)
	spectator.setup(squad, down)
	match_hud = MatchHud.new()
	hud.root.add_child(match_hud)
	hud.root.move_child(match_hud, 0)
	match_hud.setup(waves, refuge, down, squad, spectator)
	match_hud.watch_supplies(supplies)
	supplies.follow(waves)
	waves.wave_started.connect(func(n: int) -> void: night.goal = NightConfig.dusk_for(n))
	# La luz ya va hacia la siguiente durante el descanso.
	waves.wave_cleared.connect(func(n: int) -> void: night.goal = NightConfig.dusk_for(n + 1))
	waves.completed.connect(_on_completed)
	refuge.defeat.connect(func(_who: String) -> void: ZombieSave.record(refuge.game))
	waves.wave_started.connect(squad.on_wave_started)
	for s: Signal in [squad.member_downed, squad.member_died, squad.member_back]:
		s.connect(func(_m: PlayerDown) -> void: _sync_player())
	squad.lost.connect(_on_squad_lost)


func _sync_player() -> void:
	squad.sync(refuge.game)
	refuge.game.players["player1"].merge({"medkits": float(kit.medkits), "plates": float(kit.plates)})


## Las diez oleadas completadas. El rescate en helicóptero llegará en otra fase: esto no cuenta como rescate.
func _on_completed() -> void:
	ZombieSave.record(refuge.game)
	_show_end("OLEADAS COMPLETADAS", "Los %d civiles siguen vivos tras %d oleadas, en %s. El rescate en helicóptero llegará más adelante." % [
		refuge.civilians.size(), refuge.game.wave, Campaign.format_time(refuge.game.time)], true)


## No queda ningún jugador en pie: nadie puede reanimar a los demás y se acaba la partida.
func _on_squad_lost() -> void:
	if refuge.game.state == "finished":
		return
	_sync_player()
	refuge.game.finish("players_died")
	ZombieSave.record(refuge.game)
	var game := refuge.game
	# Un momento para ver qué ha pasado, igual que con los civiles.
	await get_tree().create_timer(1.6, false).timeout
	if is_inside_tree() and refuge.game == game:
		_show_end("MISIÓN FRACASADA", "Has caído y no queda nadie para reanimarte." if squad.members.size() == 1 else "Ha caído todo el equipo: no queda nadie que pueda reanimar a los demás.")


func _show_end(big: String, text: String, good := false) -> void:
	hud.router.set_enabled(false)
	refuge.defeat_screen.show_end(big, text, good)
	get_tree().paused = true


## Una partida que se deja a medias cuenta como abandonada (si llegó a empezar alguna oleada).
func _close_match() -> void:
	if playing and refuge.game.state != "finished" and refuge.game.wave > 0:
		refuge.game.finish("abandoned")
		ZombieSave.record(refuge.game)


func _finish_loading() -> void:
	var screen := LoadingScreen.instance
	if not is_instance_valid(screen):
		screen = LoadingScreen.new()
		add_child(screen)
	var warm := ShaderWarmup.new()
	add_child(warm)
	if director:
		director.rehearse(level.player_start + Vector3(0, 0, -8))
	await warm.run(self, screen.progress)
	warm.queue_free()
	if director:
		director.clear_all()
	screen.finish()
	if kit:
		_restock()
	if playing:
		_begin()


func _begin() -> void:
	night.reset()
	match_hud.reset()
	_sync_player()
	waves.start(refuge.game)


## REINICIAR NIVEL: el jugador vuelve a la entrada, con las puertas cerradas y los cristales enteros.
func restart() -> void:
	get_tree().paused = false
	if playing:
		_close_match()
		spectator.stop()
		squad.reset()
	projectiles.clear()
	Gore.instance.clear()
	GoreBodies.instance.clear()
	Dismember.instance.clear()
	if director:
		director.clear_all()
		supplies.clear()
	if level.has_method("reset_movables"):
		level.call("reset_movables")
	player.respawn()
	abilities.restart()
	hud.router.set_enabled(true)
	if refuge:
		refuge.start(RefugeConfig.CIVILIANS.size() if playing else ZombieRefuge.wanted)
	if kit:
		_restock()
	if playing:
		_begin()


func back_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	_close_match()
	Settings.save_settings()
	MainMenu.open_screen = "zombies"
	get_tree().paused = false
	MainMenu.change_scene(get_tree(), MENU)


## La campaña conserva sus tiempos.
func _exit_tree() -> void:
	Gore.infected = false
	Gore.stain_life = GoreConfig.STAIN_LIFE
	Dismember.piece_life = GoreConfig.PIECE_LIFE


## Caerse fuera del mapa no debería pasar; si pasa, se vuelve a la entrada.
func _physics_process(_delta: float) -> void:
	if playing and refuge.game.state != "finished" and Engine.get_physics_frames() % 15 == 0:
		_sync_player()
	if player.global_position.y < level.kill_y:
		player.respawn()
	# Teclado solo para probar en ordenador, como en la campaña.
	if OS.has_feature("mobile") or hud.move_stick.is_active() or not keyboard_debug:
		return
	var k := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
	if k != Vector2.ZERO or player.move_input != Vector2.ZERO:
		player.move_input = k.limit_length(1.0)


## Las pruebas que mueven al jugador directamente lo apagan.
static var keyboard_debug := true


func _unhandled_input(event: InputEvent) -> void:
	if down and (down.down or down.dead):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if not player.request_double_jump():
					player.request_jump()
			KEY_Q: player.dodge(-1)
			KEY_E: player.dodge(1)
			KEY_F when refuge != null: refuge.interaction.key(0)
			KEY_G when refuge != null: refuge.interaction.key(1)
			KEY_H when medkit != null: medkit.start()
