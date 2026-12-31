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
## Viene del helipuerto: se ve marcharse al helicóptero que los ha traído.
static var arriving := false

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
var rescue: Rescue                      # null si el mapa no tiene dónde aterrizar
var coop: CoopMatch                     # solo en las partidas en grupo
var stats := MatchStats.new()
var _ending := 0                        # partida cuyo final ya se está enseñando
var kit: FieldKit                       # munición, botiquines y chapas del jugador (null en EXPLORAR)
var medkit: MedkitHands
var gear: Gear                          # objetos médicos, soltar, vendar, reanimar y empujar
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
	hud.restart_requested.connect(retry)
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
		refuge.defeat_screen.retry.connect(retry)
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
	gear = Gear.new()
	add_child(gear)
	gear.setup(self, player, hud, kit, refuge.interaction, true)
	medkit = gear.medkit
	_kit_hud = gear.notes
	supplies.collected.connect(func(_c: SupplyCrate, who: Node, got: Array) -> void:
		if who == player:
			gear.on_got(got))
	if playing and not NetSession.online():
		_count_stats()


## Jugando solo, el resumen se cuenta aquí. En grupo lo lleva el anfitrión (CoopMatch).
func _count_stats() -> void:
	player.weapons.relay = func(_c: Object, res: Dictionary, _at: Vector3, _fx: String, _from: Vector3) -> void:
		stats.add(ME, "dealt", res["dealt"])
		if res.get("killed", false):
			stats.add(ME, "kills", 1)
	player.damaged.connect(func(amount: float, _from: Vector3) -> void: stats.add(ME, "taken", amount))
	refuge.hands.worked.connect(func(what: String, _b: Barricade, _s: int, _p: bool) -> void:
		if what == "clavado":
			stats.add(ME, "planks", 1))
	supplies.collected.connect(func(_c: SupplyCrate, _who: Node, got: Array) -> void: _count_loot(got))


func _count_loot(got: Array) -> void:
	for lot: Dictionary in got:
		stats.add(ME, "loot", int(lot["amount"]))


## Equipo de partida (lleno en la herramienta de pruebas) y botiquines y munición repartidos otra vez por el mapa.
func _restock() -> void:
	gear.reset()
	if coop:
		for uid: String in coop.remotes:
			(coop.remotes[uid] as RemotePlayer).weapons.restore()
	kit.reset(not playing)
	for p in pickups:
		if is_instance_valid(p):
			p.queue_free()
	if coop and not coop.net.is_host:
		pickups.clear()                 # llegan con la partida del anfitrión
		return
	pickups = MapPickup.scatter(level, ZombieMaps.current)
	if ZombieRules.MAP_AMMO:
		var worn: Array = player.weapons.weapons.map(func(w: Weapon) -> String: return w.id)
		pickups.append_array(WeaponPickup.lay_out(level, level.player_start, level.player_yaw, worn, pickups, true))
	for p in pickups:
		gear.watch(p)
		p.collected.connect(func(who: Node, got: Array) -> void:
			if who == player and playing and coop == null and got[0]["id"] != "weapon":
				_count_loot(got))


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
	waves.completed.connect(_on_waves_done)
	if Rescue.possible(level):
		waves.rescue = true
		rescue = Rescue.new()
		add_child(rescue)
		rescue.setup(self)
		rescue.completed.connect(_on_rescued)
		match_hud.rescue = rescue
	refuge.ends_here = false
	refuge.defeat.connect(_on_defeat)
	waves.wave_started.connect(squad.on_wave_started)
	for s: Signal in [squad.member_downed, squad.member_died, squad.member_back]:
		s.connect(func(_m: PlayerDown) -> void: _sync_player())
	squad.lost.connect(_on_squad_lost)
	if NetSession.online():
		coop = CoopMatch.new()
		coop.name = "coop"
		coop.x = self
		add_child(coop)
		coop.setup(self)
		gear.coop = coop
		hud.pauses = false
		var team := TeamHud.new()
		hud.root.add_child(team)
		hud.root.move_child(team, 0)
		team.setup(coop)
		player.global_position = coop.start_point(coop.net.slot(coop.net.me))
		coop.ready_to_play.connect(_begin)
		coop.restart_requested.connect(restart)
		coop.room_ended.connect(func(why: String) -> void:
			ZombieMenu.notice = why
			back_to_menu())
		coop.finished.connect(func(result: String, _s: Dictionary) -> void: _on_remote_end(result))


func _sync_player() -> void:
	squad.sync(refuge.game)
	refuge.game.players["player1"].merge({"medkits": float(kit.medkits), "plates": float(kit.plates)})


const ME := "yo"


func _on_defeat(who: String) -> void:
	ZombieSave.record(refuge.game)
	_end("MISIÓN FRACASADA", "%s ha muerto. Los civiles no pueden defenderse: protégelos a todos." % who, false, 1.6)


## Enseña el final una sola vez por partida, con un momento para ver qué ha pasado.
func _end(big: String, text: String, good := false, delay := 0.0) -> void:
	if _ending == refuge.game.get_instance_id():
		return
	_ending = refuge.game.get_instance_id()
	var game := refuge.game
	refuge.hands.stop()
	gear.hands_off()
	if coop:
		player.invulnerable = true      # detrás del resumen la partida no se para
		coop.finish(game.result)
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if is_inside_tree() and refuge.game == game:
		_show_end(big, text, good)


## El anfitrión da la partida por terminada.
func _on_remote_end(result: String) -> void:
	if refuge.game.state != "finished":
		_sync_player()
		refuge.game.finish(result)
		ZombieSave.record(refuge.game)
	match result:
		"players_died": _end("MISIÓN FRACASADA", "Ha caído todo el equipo: no queda nadie que pueda reanimar a los demás.", false, 1.6)
		"survived": _on_completed()
		"rescued": _on_rescued()
		"civilian_died": _end("MISIÓN FRACASADA", "Ha muerto un civil.", false, 1.6)
		_: _end("PARTIDA TERMINADA", "")


func _on_waves_done() -> void:
	if rescue:
		rescue.start()
	else:
		_on_completed()


## El helicóptero se va con todos dentro.
func _on_rescued() -> void:
	if refuge.game.state != "finished":
		_sync_player()
		refuge.game.finish("rescued")
		ZombieSave.record(refuge.game)
	rescue._black.color.a = 1.0
	_end("MISIÓN CUMPLIDA", "Los %d civiles están a salvo." % stats.rescued, true)


## Las oleadas completadas en un mapa sin zona de rescate.
func _on_completed() -> void:
	ZombieSave.record(refuge.game)
	_end("OLEADAS COMPLETADAS", "Los %d civiles siguen vivos tras %d oleadas, en %s." % [
		refuge.civilians.size(), refuge.game.wave, Campaign.format_time(refuge.game.time)], true)


## No queda ningún jugador en pie: nadie puede reanimar a los demás y se acaba la partida.
func _on_squad_lost() -> void:
	if refuge.game.state == "finished":
		return
	_sync_player()
	refuge.game.finish("players_died")
	ZombieSave.record(refuge.game)
	_end("MISIÓN FRACASADA", "Has caído y no queda nadie para reanimarte." if squad.members.size() == 1 else "Ha caído todo el equipo: no queda nadie que pueda reanimar a los demás.", false, 1.6)


func _show_end(big: String, text: String, good := false) -> void:
	hud.router.set_enabled(false)
	hud.close_menus()
	refuge.defeat_screen.show_end(big, text, good)
	refuge.defeat_screen.board(stats, refuge.game, coop)
	get_tree().paused = coop == null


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
	if coop:
		coop.loaded()
	elif playing:
		_begin()


func _begin() -> void:
	night.reset()
	match_hud.reset()
	if coop == null:
		stats.reset()
		stats.row(ME)["name"] = "Tú"
	_sync_player()
	waves.start(refuge.game)
	if arriving:
		arriving = false
		_show_arrival()


## El helicóptero que los ha dejado allí se va por encima de la granja.
func _show_arrival() -> void:
	var h := TransportHeli.new()
	add_child(h)
	h.setup(Transform3D(Basis(Vector3.UP, 0.12), level.player_start + Vector3(9, 0, 9)))
	h.dusk = night.dusk
	h.doors = 0.0
	h.doors_goal = 0.0
	h.power = 1.0
	h.leave()
	h.time = 4.6
	await get_tree().create_timer(12.0, false).timeout
	if is_instance_valid(h):
		h.queue_free()


## Otra partida desde el resumen. En grupo la pide el anfitrión y empieza para todos.
func retry() -> void:
	if coop:
		if not coop.net.is_host:
			return
		coop.again()
	restart()


## REINICIAR NIVEL: el jugador vuelve a la entrada, con las puertas cerradas y los cristales enteros.
func restart() -> void:
	get_tree().paused = false
	if playing:
		_close_match()
		if rescue:
			rescue.reset()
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
	if coop:
		player.invulnerable = false
		player.global_position = coop.start_point(coop.net.slot(coop.net.me))
	abilities.restart()
	hud.router.set_enabled(true)
	if refuge:
		refuge.start(RefugeConfig.CIVILIANS.size() if playing else ZombieRefuge.wanted)
	if kit:
		_restock()
	if coop:
		coop.loaded()
	elif playing:
		_begin()


func back_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	_close_match()
	Settings.save_settings()
	if coop:
		coop.net.leave()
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
			KEY_C: player.toggle_crouch()
			KEY_V when gear != null: gear.push()
