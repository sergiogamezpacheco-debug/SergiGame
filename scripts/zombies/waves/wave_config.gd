class_name WaveConfig
## Las oleadas del modo Zombis: cuántos zombis, de qué tipo, por dónde y cuánto se descansa. Para equilibrar solo hay
## que tocar este archivo. Los descansos (de 30 a 20 s) los fijó Sergio; el resto de números son PROVISIONALES (propuestos por Claude).
##
## La dificultad sube con más zombis, peores mezclas, más a la vez y más lados de ataque. Su vida y su daño no cambian
## nunca: son los de ZombieTypes.

const PREPARE := 40.0        # segundos antes de la primera oleada
const WARNING := 5           # últimos segundos del descanso, contados con sonido

## zombies  cuántos de cada tipo
## alive    máximo a la vez
## fronts   por cuántos lados de la granja llegan
## rest     segundos de descanso al terminarla (en la última no hay)
const WAVES: Array[Dictionary] = [
	{"zombies": {"normal": 5, "granjero": 3}, "alive": 6, "fronts": 1, "rest": 30.0},
	{"zombies": {"normal": 6, "granjero": 4, "perro": 2}, "alive": 8, "fronts": 1, "rest": 29.0},
	{"zombies": {"normal": 7, "granjero": 4, "perro": 3, "quimico": 1}, "alive": 9, "fronts": 2, "rest": 28.0},
	{"zombies": {"normal": 8, "granjero": 5, "perro": 3, "quimico": 2, "acorazado": 1}, "alive": 10, "fronts": 2, "rest": 26.0},
	{"zombies": {"normal": 8, "granjero": 5, "perro": 6, "quimico": 2, "acorazado": 2}, "alive": 11, "fronts": 2, "rest": 25.0},
	{"zombies": {"normal": 9, "granjero": 6, "perro": 4, "quimico": 3, "acorazado": 3}, "alive": 12, "fronts": 3, "rest": 24.0},
	{"zombies": {"normal": 9, "granjero": 6, "perro": 6, "quimico": 3, "acorazado": 4, "panzer": 1}, "alive": 13, "fronts": 3, "rest": 22.0},
	{"zombies": {"normal": 10, "granjero": 7, "perro": 8, "quimico": 4, "acorazado": 4, "panzer": 1}, "alive": 14, "fronts": 4, "rest": 21.0},
	{"zombies": {"normal": 10, "granjero": 8, "perro": 8, "quimico": 5, "acorazado": 5, "panzer": 2}, "alive": 15, "fronts": 4, "rest": 20.0},
	{"zombies": {"normal": 12, "granjero": 8, "perro": 10, "quimico": 5, "acorazado": 6, "panzer": 3}, "alive": 16, "fronts": 4, "rest": 0.0},
]

## Infectado explosivo: aparte de la tabla, para poder subirlo, bajarlo o quitarlo sin tocar lo demás.
const EXPLOSIVE := true                                  # false = no sale en las oleadas
const EXPLOSIVES := [0, 0, 0, 0, 1, 1, 1, 2, 2, 3]       # cuántos en cada oleada, además de los de WAVES
const EXPLOSIVES_AT_ONCE := 1                            # nunca más de estos vivos a la vez

## Lo que aprieta cada tipo respecto a un zombi normal. Solo sirve para comparar oleadas (pruebas e informe).
const WEIGHT := {"normal": 1.0, "granjero": 1.1, "perro": 1.2, "quimico": 1.8, "acorazado": 2.6, "panzer": 6.0, "explosivo": 2.4}

const NUDGE_EVERY := 5.0     # cada cuánto se orienta hacia la casa a los zombis que han perdido el rastro
const STUCK_TIME := 25.0     # segundos sin avanzar, lejos y sin ser visto, antes de recolocarlo en otro punto
const SPAWN_PATIENCE := 6.0  # si el jugador tapa los puntos elegidos este tiempo, valen todos


static func count() -> int:
	return WAVES.size()


static func wave(n: int) -> Dictionary:
	return WAVES[clampi(n, 1, WAVES.size()) - 1]


## Todos los de una oleada, con los explosivos.
static func zombies(n: int) -> Dictionary:
	var out: Dictionary = (wave(n)["zombies"] as Dictionary).duplicate()
	var extra: int = EXPLOSIVES[clampi(n, 1, WAVES.size()) - 1] if EXPLOSIVE else 0
	if extra > 0:
		out["explosivo"] = extra
	return out


static func total(n: int) -> int:
	var t := 0
	for k: String in zombies(n):
		t += zombies(n)[k]
	return t


static func rest(n: int) -> float:
	return wave(n)["rest"]


static func pressure(n: int) -> float:
	var p := 0.0
	for k: String in zombies(n):
		p += zombies(n)[k] * WEIGHT[k]
	return p


## Orden de salida: mezclados, pero los más duros no llegan en el primer tercio.
static func order(n: int, map: String) -> Array[String]:
	var light: Array[String] = []
	var heavy: Array[String] = []
	for k: String in zombies(n):
		if ZombieTypes.allowed(k, map):
			for i in int(zombies(n)[k]):
				(heavy if WEIGHT[k] > 2.0 else light).append(k)
	light.shuffle()
	for k in heavy:
		light.insert(randi_range(light.size() / 3, light.size()), k)
	return light
