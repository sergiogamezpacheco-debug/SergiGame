extends Node3D
## Visita a un mapa del modo Zombis: el escenario y el jugador con sus armas y sus controles de siempre. No es una
## partida: no hay oleadas, no da Maná y no guarda estadísticas. Con `with_zombies` añade el refugio (civiles y
## barricadas) y la herramienta de pruebas que genera zombis (botón PROBAR ZOMBIS del menú); sin ella, no hay nadie más.
## La campaña tiene su propia escena (main.gd); esta solo reutiliza sus piezas.

const MENU := "res://menu.tscn"

## Lo pone el menú antes de abrir la escena.
static var with_zombies := false

var level: LevelBase
var director: ZombieDirector
var panel: ZombiePanel
var refuge: ZombieRefuge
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
	add_child(Fx.new())
	projectiles = EnemyProjectiles.new()
	add_child(projectiles)
	player = Player.new()
	player.spawn_point = level.player_start
	player.spawn_yaw = level.player_yaw
	add_child(player)
	player.respawn()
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
	hud.combat.show_banner(level.title)
	if with_zombies:
		director = ZombieDirector.new()
		add_child(director)
		director.setup(level, id)
		refuge = ZombieRefuge.new()
		add_child(refuge)
		refuge.setup(level, player, hud)
		refuge.start(ZombieRefuge.wanted)
		refuge.defeat_screen.retry.connect(restart)
		refuge.defeat_screen.leave.connect(back_to_menu)
		panel = ZombiePanel.new()
		hud.add_child(panel)
		panel.setup(director, hud, refuge)
	_finish_loading()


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


## REINICIAR NIVEL: el jugador vuelve a la entrada, con las puertas cerradas y los cristales enteros.
func restart() -> void:
	get_tree().paused = false
	projectiles.clear()
	Gore.instance.clear()
	if director:
		director.clear_all()
	if level.has_method("reset_movables"):
		level.call("reset_movables")
	player.respawn()
	abilities.restart()
	hud.router.set_enabled(true)
	if refuge:
		refuge.start(ZombieRefuge.wanted)


func back_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	Settings.save_settings()
	MainMenu.open_screen = "zombies"
	get_tree().paused = false
	MainMenu.change_scene(get_tree(), MENU)


## Caerse fuera del mapa no debería pasar; si pasa, se vuelve a la entrada.
func _physics_process(_delta: float) -> void:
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
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if not player.request_double_jump():
					player.request_jump()
			KEY_Q: player.dodge(-1)
			KEY_E: player.dodge(1)
			KEY_F when refuge != null: refuge.interaction.key(0)
			KEY_G when refuge != null: refuge.interaction.key(1)
