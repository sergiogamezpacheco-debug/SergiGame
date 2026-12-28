class_name PlayerDown
extends Node3D
## Jugador abatido: cae al suelo, no puede combatir ni moverse y tiene ZombieRules.DOWN_TIME segundos para que otro jugador
## se acerque y lo reanime (botón INTERACTUAR, igual que con los civiles). Los zombis lo dejan y van a por los demás.
##
## Qué pasa con la partida cuando muere del todo NO está decidido: aquí solo se avisa con `died`.

signal downed
signal revived
signal died

const EYE := 0.42

var player: Player
var hud: Hud
var down := false
var dead := false
var left := 0.0
var _controls: Array = []


func setup(p: Player, p_hud: Hud) -> void:
	player = p
	hud = p_hud
	p.add_child(self)
	p.down_handler = fall
	process_physics_priority = -10      # antes que el jugador: anula lo que pidan los controles


func fall() -> void:
	if down or dead:
		return
	down = true
	left = ZombieRules.DOWN_TIME
	player.health = 0.0
	player.stop_slide()
	player.weapons.locked = true
	player.arms.visible = false
	player.body.visible = false
	hud.crosshair.visible = false
	hud.combat.visible = false
	# Queda solo la cámara: mirar alrededor sí se puede.
	hud.router.release_all()
	_controls = hud.router.controls.duplicate()
	for c: Control in _controls:
		c.visible = c == hud.look_zone
	hud.router.controls = hud.router.controls.filter(func(c: Control) -> bool: return c == hud.look_zone)
	add_to_group("refuge_interact")
	Sfx.play("hurt", 0.6)
	downed.emit()


## Vuelve a estar de pie (reanimado o partida nueva).
func reset() -> void:
	if not down and not dead:
		return
	down = false
	dead = false
	remove_from_group("refuge_interact")
	player.weapons.locked = false
	player.arms.visible = true
	player.body.visible = true
	hud.crosshair.visible = true
	hud.combat.visible = true
	player.camera.position.y = Player.EYE_STAND
	hud.router.release_all()
	hud.router.controls.assign(_controls)
	for c: Control in _controls:
		c.visible = true


func revive() -> void:
	if not down:
		return
	reset()
	player.health = player.health_max * ZombieRules.REVIVE_HEALTH
	revived.emit()


func _physics_process(delta: float) -> void:
	if not down and not dead:
		return
	player.move_input = Vector2.ZERO
	player.jump_buffer = 0.0
	player.camera.position.y = move_toward(player.camera.position.y, EYE, delta * 3.0)
	if down:
		left = maxf(left - delta, 0.0)
		if left <= 0.0:
			down = false
			dead = true
			remove_from_group("refuge_interact")
			died.emit()


# ------------------------------------------------------------------ que otro lo reanime (ver RefugeInteraction)

func interact_point() -> Vector3:
	return player.global_position + Vector3(0, 0.5, 0)


func interact_range() -> float:
	return ZombieRules.REVIVE_RANGE


func interact_options(who: Player) -> Array:
	if not down or who == player:
		return []
	return [{"id": "revive", "text": "REANIMAR", "sub": "%d s" % ceili(left), "direct": true}]


func interact(id: String, who: Player) -> void:
	if id == "revive" and who != player and who.health > 0.0:
		revive()
