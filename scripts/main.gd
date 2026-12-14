extends Node3D
## Demo de la Fase 2: sala de pruebas + jugador provisional + controles táctiles + tutorial.

var level: TestLevel
var player: Player
var hud: Hud
var tutorial: Tutorial


func _ready() -> void:
	level = TestLevel.new()
	add_child(level)

	player = Player.new()
	add_child(player)
	player.respawn()

	hud = Hud.new()
	add_child(hud)
	hud.setup(player)

	tutorial = Tutorial.new()
	tutorial.player = player
	tutorial.hud = hud
	tutorial.level = level
	add_child(tutorial)
	hud.replay_tutorial_requested.connect(func(): player.respawn(); tutorial.start())

	if not bool(Settings.get_value("tutorial_done")):
		tutorial.start()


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
	if not OS.has_feature("mobile") and not hud.move_stick.is_active():
		var k := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if k != Vector2.ZERO or player.move_input != Vector2.ZERO:
			player.move_input = k.limit_length(1.0)
