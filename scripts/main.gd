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

	arena = Arena.new()
	arena.player = player
	add_child(arena)
	# Al morir: reaparición instantánea (en player.respawn) y la oleada vuelve a empezar.
	player.died.connect(arena.restart_wave)

	hud = Hud.new()
	add_child(hud)
	hud.setup(player)
	hud.attach_arena(arena)

	tutorial = Tutorial.new()
	tutorial.player = player
	tutorial.hud = hud
	tutorial.level = level
	add_child(tutorial)
	hud.replay_tutorial_requested.connect(func(): arena.stop(); player.respawn(); tutorial.start())
	tutorial.finished.connect(func(): _start_combat_soon())

	if not bool(Settings.get_value("tutorial_done")):
		tutorial.start()
	elif auto_start_combat:
		_start_combat_soon()


## Las pruebas automáticas lo desactivan para controlar cuándo aparecen enemigos.
static var auto_start_combat := true
## "foundry" (mapa de la Fase 6) o "test" (sala de pruebas, la usan las pruebas automáticas).
static var level_kind := "foundry"
## Teclado WASD de depuración en ordenador. Las pruebas que mueven al jugador directamente lo apagan.
static var keyboard_debug := true


func _start_combat_soon() -> void:
	if not auto_start_combat:
		return
	await get_tree().create_timer(3.0).timeout
	# En la Fundición los enemigos esperan a que entres en la nave (el muelle es para aprender).
	while level is FoundryLevel and player.global_position.z > 0.0:
		await get_tree().create_timer(0.5).timeout
		if tutorial.is_running():
			return
	if not arena.active and not tutorial.is_running():
		arena.start(1)


## Teclado y ratón solo para probar en ordenador; en Android se usan los controles táctiles.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if not player.request_double_jump():
					player.request_jump()
			KEY_ESCAPE:
				hud.open_settings()


func _physics_process(_delta: float) -> void:
	if keyboard_debug and not OS.has_feature("mobile") and not hud.move_stick.is_active():
		var k := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if k != Vector2.ZERO or player.move_input != Vector2.ZERO:
			player.move_input = k.limit_length(1.0)
