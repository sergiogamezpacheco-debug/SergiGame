class_name ZombieSquad
extends Node
## Todos los jugadores de la partida (hasta ZombieRules.MAX_PLAYERS). Aplica las reglas del equipo:
##   - quien muere del todo vuelve al empezar la oleada siguiente, con ZombieRules.RESPAWN_HEALTH de su vida;
##   - si no queda nadie en pie que pueda reanimar a los demás, la partida se pierde.
## El primero es el de este móvil; los demás los añade CoopMatch. En grupo, las reglas las aplica el anfitrión.

signal member_downed(m: PlayerDown)
signal member_died(m: PlayerDown)
signal member_back(m: PlayerDown)
signal lost
## `who` ha reanimado a `m`.
signal rescued(m: PlayerDown, who: Player)

var members: Array[PlayerDown] = []
var home := Vector3.ZERO           # donde se reaparece: dentro del refugio
var _over := false


func add(p: Player, hud: Hud = null) -> PlayerDown:
	if members.size() >= ZombieRules.MAX_PLAYERS:
		return null
	var m := PlayerDown.new()
	m.setup(p, hud)
	members.append(m)
	m.downed.connect(func() -> void:
		member_downed.emit(m)
		_check())
	m.died.connect(func() -> void:
		member_died.emit(m)
		_check())
	m.revived.connect(func() -> void: member_back.emit(m))
	m.rescued.connect(func(who: Player) -> void: rescued.emit(m, who))
	m.respawned.connect(func() -> void: member_back.emit(m))
	return m


## Un jugador que se va de la partida.
func remove(m: PlayerDown) -> void:
	members.erase(m)
	_check()


## Alguien se ha quedado sin conexión, o ha vuelto.
func set_away(m: PlayerDown, on: bool) -> void:
	m.away = on
	_check()


func standing() -> Array[PlayerDown]:
	return members.filter(func(m: PlayerDown) -> bool: return m.standing())


func name_of(m: PlayerDown) -> String:
	if m.title != "":
		return m.title.to_upper()
	return "JUGADOR %d" % (members.find(m) + 1)


## Partida nueva.
func reset() -> void:
	_over = false
	for m in members:
		m.reset()


## Empieza una oleada: vuelven los muertos. Los abatidos siguen esperando a que los reanimen.
func on_wave_started(_n: int) -> void:
	if not NetSession.authority():
		return
	var i := 0
	for m in members:
		if m.dead:
			m.respawn_at(home + Vector3(cos(i * 1.6), 0, sin(i * 1.6)) * (0.9 if i > 0 else 0.0))
			i += 1


## Vuelve a mirar si queda alguien en pie (al cambiar de anfitrión).
func recheck() -> void:
	_check()


func _check() -> void:
	if NetSession.authority() and not _over and standing().is_empty() and not members.is_empty():
		_over = true
		lost.emit()


## Estado de todos, para la partida guardada y para enviarlo más adelante a los demás.
func sync(game: ZombieMatch) -> void:
	game.players.clear()
	for i in members.size():
		var m := members[i]
		game.players["player%d" % (i + 1)] = {"health": m.player.health, "alive": not m.dead, "down": m.down}
