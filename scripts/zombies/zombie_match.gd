class_name ZombieMatch
extends RefCounted
## Datos de una partida del modo Zombis. Solo guarda el estado y avisa cuando cambia: las mecánicas
## (zombis, civiles, oleadas...) irán cada una en su archivo, leerán esta partida y la modificarán.
## Así ningún sistema necesita conocer a los demás.
##
## to_dict() solo usa tipos sencillos, para poder guardarla y, más adelante, enviarla a otros jugadores.

signal state_changed(state: String)
signal wave_changed(wave: int)
signal finished(result: String)

## Preparación, oleada en curso, descanso, helicóptero de rescate y partida terminada.
const STATES := ["preparing", "wave", "rest", "rescue", "finished"]
const RESULTS := ["", "rescued", "civilian_died", "players_died", "abandoned", "survived"]   # "" = sin terminar
## rescued = oleadas completadas y todos en el helicóptero. survived = solo las oleadas (mapas sin zona de rescate).
const PLAYER := {"health": 100.0, "alive": true, "down": false, "medkits": 0.0, "plates": 0.0}
const CIVILIAN := {"health": 100.0, "alive": true, "hidden": false}

var map := ""
var players := {}     # {identificador: estado, con la forma de PLAYER}
var civilians := {}   # {identificador: estado, con la forma de CIVILIAN}
var wave := 0         # 0 = todavía no ha empezado la primera
var state := "preparing"
var time := 0.0       # segundos de supervivencia
var result := ""


static func create(map_id: String, player_count: int, civilian_count: int) -> ZombieMatch:
	var m := ZombieMatch.new()
	m.map = map_id
	for i in clampi(player_count, 1, ZombieRules.MAX_PLAYERS):
		m.players["player%d" % (i + 1)] = PLAYER.duplicate()
	for i in maxi(civilian_count, 0):
		m.civilians["civilian%d" % (i + 1)] = CIVILIAN.duplicate()
	return m


func set_state(s: String) -> void:
	if s in STATES and s != state and state != "finished":
		state = s
		state_changed.emit(s)


func set_wave(n: int) -> void:
	if n != wave and state != "finished":
		wave = maxi(n, 0)
		wave_changed.emit(wave)


## Cierra la partida. Solo cuenta la primera vez.
func finish(how: String) -> void:
	if state == "finished" or how == "" or not how in RESULTS:
		return
	result = how
	set_state("finished")
	finished.emit(how)


func won() -> bool:
	return result == "rescued"


func to_dict() -> Dictionary:
	return {"map": map, "players": players.duplicate(true), "civilians": civilians.duplicate(true),
		"wave": wave, "state": state, "time": time, "result": result}


## Partida a partir de unos datos guardados. Lo que falte o tenga un tipo equivocado queda vacío.
static func from_dict(d: Dictionary) -> ZombieMatch:
	var m := ZombieMatch.new()
	m.map = d["map"] if d.get("map") is String else ""
	m.players = _group(d.get("players"), PLAYER)
	m.civilians = _group(d.get("civilians"), CIVILIAN)
	m.wave = int(number(d.get("wave")))
	m.time = number(d.get("time"))
	m.state = d["state"] if d.get("state") in STATES else "preparing"
	m.result = d["result"] if d.get("result") in RESULTS else ""
	return m


## Número guardado, nunca negativo. 0 si no es un número válido.
static func number(v: Variant) -> float:
	return maxf(float(v), 0.0) if (v is int or v is float) and is_finite(v) else 0.0


static func _group(v: Variant, form: Dictionary) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for id in v:
			if v[id] is Dictionary:
				var one := form.duplicate()
				for key: String in form:
					if form[key] is bool and v[id].get(key) is bool:
						one[key] = v[id][key]
					elif form[key] is float and v[id].has(key):
						one[key] = number(v[id][key])
				out[str(id)] = one
	return out
