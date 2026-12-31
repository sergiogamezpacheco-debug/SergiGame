class_name PlayerDown
extends Node3D
## Un jugador de la partida: en pie, abatido o muerto.
##   ABATIDO  cae al suelo, solo puede mirar y tiene ZombieRules.DOWN_TIME segundos para que otro lo reanime (botón
##            INTERACTUAR, igual que con los civiles). Los zombis lo dejan y van a por los demás.
##   MUERTO   se acabó el tiempo: mira a sus compañeros (SpectatorView) y vuelve al empezar la oleada siguiente.
## Quién vuelve, cuándo y si la partida se pierde lo decide ZombieSquad, que lleva a todos los jugadores.
##
## Funciona sin interfaz (hud = null): así son los jugadores que no son el de este móvil.

signal downed
signal revived
signal died
signal respawned
signal rescued(who: Player)

const EYE := 0.42

var player: Player
var hud: Hud
var down := false
var dead := false
var left := 0.0
var title := ""                 # su nombre en las partidas en grupo
var away := false                # se ha quedado sin conexión: no cuenta hasta que vuelva
var helpers := {}                # quién lo está reanimando ahora: {jugador o uid: true}
var _controls: Array = []


func setup(p: Player, p_hud: Hud = null) -> void:
	player = p
	hud = p_hud
	p.add_child(self)
	p.down_handler = fall
	add_to_group("refuge_interact")
	process_physics_priority = -10      # antes que el jugador: anula lo que pidan los controles


func standing() -> bool:
	return not down and not dead and not away and player.health > 0.0


func fall() -> void:
	if down or dead:
		return
	down = true
	left = ZombieRules.DOWN_TIME
	player.health = 0.0
	player.stop_slide()
	player.adrenaline = 0.0
	player.temp_health = 0.0
	if player.is_crouching:
		player.is_crouching = false
		player._set_height(Player.STAND_HEIGHT, player.camera.position.y)
	player.weapons.locked = true
	player.arms.visible = false
	player.body.visible = false
	if hud:
		hud.crosshair.visible = false
		hud.combat.visible = false
		# Queda solo la cámara: mirar alrededor sí se puede.
		hud.router.release_all()
		_controls = hud.router.controls.duplicate()
		for c: Control in _controls:
			c.visible = c == hud.look_zone
		hud.router.controls = hud.router.controls.filter(func(c: Control) -> bool: return c == hud.look_zone)
	_lie(true)
	Sfx.play("hurt", 0.6)
	downed.emit()


func _lie(on: bool) -> void:
	if player is RemotePlayer:
		(player as RemotePlayer).lie(on)


## Se acabó el tiempo: su cuerpo deja de estorbar, de abrir puertas y de contar para los zombis.
func _die() -> void:
	if dead:
		return
	if not down:
		fall()
	down = false
	dead = true
	left = 0.0
	helpers.clear()
	remove_from_group("refuge_interact")
	player.remove_from_group("player")
	player.collision_layer = 0
	died.emit()


## Vuelve a estar de pie (reanimado, reaparecido o partida nueva). No toca su munición.
func reset() -> void:
	if not down and not dead:
		return
	down = false
	dead = false
	left = 0.0
	helpers.clear()
	add_to_group("refuge_interact")
	_lie(false)
	player.add_to_group("player")
	player.collision_layer = WeaponController.LAYER_PLAYER
	player.weapons.locked = false
	player.arms.visible = true
	player.body.visible = true
	player.camera.position.y = Player.EYE_STAND
	if hud:
		hud.crosshair.visible = true
		hud.combat.visible = true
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


## Empieza otra oleada y seguía muerto: aparece en `at` con parte de la vida y la munición que le quedaba.
func respawn_at(at: Vector3) -> void:
	if not dead:
		return
	reset()
	player.global_position = at + Vector3(0, 0.1, 0)
	if player is RemotePlayer:
		(player as RemotePlayer).move.push(player.global_position, player.yaw)
	player.velocity = Vector3.ZERO
	player.pitch = 0.0
	player.add_look(0.0, 0.0)
	player.health = player.health_max * ZombieRules.RESPAWN_HEALTH
	respawned.emit()


func _physics_process(delta: float) -> void:
	if not down and not dead:
		return
	player.move_input = Vector2.ZERO
	player.jump_buffer = 0.0
	player.camera.position.y = move_toward(player.camera.position.y, EYE, delta * 3.0)
	if down and helpers.is_empty():      # mientras le dan la mano no se desangra
		left = maxf(left - delta, 0.0)
		if left <= 0.0 and NetSession.authority():
			_die()


# ------------------------------------------------------------------ que otro lo reanime (ver RefugeInteraction)

func interact_point() -> Vector3:
	return player.global_position + Vector3(0, 0.5 if down else 1.1, 0)


func interact_range() -> float:
	return ZombieRules.REVIVE_RANGE


func interact_options(who: Player) -> Array:
	if away or who == player or who.health <= 0.0:
		return []
	if standing():
		var kit := FieldKit.of(who)
		if kit and kit.medkits > 0 and MedkitHands.needs_care(player):
			return [{"id": "heal", "text": "CURAR A " + title.to_upper().left(11), "sub": "%d DE VIDA" % ceili(player.health), "direct": true}]
	if not down:
		return []
	return [{"id": "revive", "text": "REANIMAR", "sub": "%d s" % ceili(left), "direct": true}]


func interact(id: String, who: Player) -> void:
	if id == "revive" and down and who != player and who.health > 0.0:
		revive()
		rescued.emit(who)
