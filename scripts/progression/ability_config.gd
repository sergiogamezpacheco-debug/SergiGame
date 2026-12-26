class_name AbilityConfig
## Energía de combate y habilidades: qué son, cuánto gastan y qué hacen.
## TODOS LOS NÚMEROS SON PROVISIONALES: se equilibran aquí, sin tocar nada más.
##
## Cada habilidad:
##   name, text   lo que lee el jugador; "label" es el texto corto del botón (activas)
##   kind         "active" (se pulsa) o "passive" (funciona sola)
##   permanent    solo pasivas: true = siempre activa al desbloquearla; false = hay que equiparla
##   effect       qué hace. Las activas, uno de los de AbilityRunner:
##                  "heal"         cura `power` puntos de vida
##                  "area_damage"  hace `power` de daño alrededor, hasta `radius` metros
##                  "boost"        cambia `stat` durante `duration` segundos
##                Las pasivas siempre cambian `stat`.
##   stat, mode   estadística (ProgressionCatalog.STATS) y cómo cambia: "add" suma `power`; "mult"
##                la aumenta en esa proporción (0.1 = +10 %)
##   power, duration, radius   potencia y duración
##   cost         energía que gasta cada uso
##   cooldown     segundos de reutilización (0 = solo la limita la energía)
##   charges      usos guardados (1 si falta). Con más de uno se puede repetir sin esperar a que
##                termine la reutilización, mientras quede energía
##
## CÓMO SE DESBLOQUEA Y MEJORA: con mejoras del árbol general (UpgradeConfig), que ya tienen precio,
## niveles y requisitos (mejoras, jefes y secretos). "unlocks": id la desbloquea; "ability": id con
## "stat": "power", "cost", "cooldown", "duration" o "radius" la mejora.

## Energía máxima sin mejoras y con la que se empieza cada nivel (parte del máximo).
const ENERGY_MAX := 100.0
const ENERGY_START := 1.0
## Energía por segundo que vuelve sola, y segundos sin gastar hasta que empieza.
const ENERGY_REGEN := 4.0
const ENERGY_REGEN_DELAY := 1.0
## La barra se divide en cargas de este tamaño.
const ENERGY_CHARGE := 25.0

## Energía en partículas que suelta cada enemigo (los que no estén, DROP_DEFAULT). 0 = nada.
const DROPS := {"verdugo": 10, "juggernaut": 20, "samurai": 50, "guardian": 50, "grandullon": 50, "ronin": 50}
const DROP_DEFAULT := 5

## --- Rama Energía del árbol: los frenos que evitan usar habilidades sin parar. PROVISIONALES.
## Reserva de emergencia: nunca más de esta parte de la habilidad equipada más barata, y una vez cada tantos segundos.
const RESERVE_SHARE := 0.5
const RESERVE_WAIT := 20.0
## Reciclaje: bajas seguidas que hacen falta y segundos como mucho entre una y otra.
const RECYCLE_KILLS := 3
const RECYCLE_WINDOW := 4.0
## Conversión y Reciclaje juntos: tope de energía por bajas, que se rellena poco a poco en KILL_WINDOW segundos.
const KILL_ENERGY_CAP := 8.0
const KILL_WINDOW := 10.0
## Sobrecarga: parte de la barra que hace falta, cuánto más gasta y segundos hasta la siguiente.
const OVERLOAD_FROM := 0.95
const OVERLOAD_COST := 1.5
const OVERLOAD_WAIT := 20.0

## Pasivas equipables a la vez. 0 = sin tope. SIN DECIDIR.
const PASSIVE_LIMIT := 0

## Hasta dónde pueden llegar las mejoras de una habilidad, en veces su valor de base.
const BOUNDS := {"power": 2.0, "duration": 2.0, "radius": 1.5, "cost": 0.5, "cooldown": 0.5}

## Las habilidades del juego. VACÍA A PROPÓSITO: las decide Sergio.
const ABILITIES := {}

## Habilidades de prueba, para comprobar el sistema en el móvil. Como el botón de Maná, solo existen en
## compilaciones de depuración: en una versión normal (release) no aparecen.
const TEST_ABILITIES := {
	"test_heal": {
		"name": "Curación (prueba)", "label": "CURAR", "text": "Recuperas vida al momento.",
		"kind": "active", "effect": "heal", "power": 40.0, "cost": 50.0, "cooldown": 12.0,
	},
	"test_pulse": {
		"name": "Onda de daño (prueba)", "label": "ONDA", "text": "Daña a los enemigos que tengas alrededor. Guarda dos usos.",
		"kind": "active", "effect": "area_damage", "power": 60.0, "radius": 8.0, "cost": 25.0, "cooldown": 6.0, "charges": 2,
	},
	"test_boost": {
		"name": "Aceleración (prueba)", "label": "ACELERAR", "text": "Corres más rápido durante unos segundos.",
		"kind": "active", "effect": "boost", "stat": "move_speed", "mode": "mult", "power": 0.25, "duration": 5.0, "cost": 30.0, "cooldown": 10.0,
	},
	"test_passive": {
		"name": "Recuperación constante (prueba)", "text": "La energía vuelve antes. Siempre activa.",
		"kind": "passive", "permanent": true, "stat": "energy_regen", "mode": "mult", "power": 0.1,
	},
	"test_guard": {
		"name": "Blindaje ligero (prueba)", "text": "Resta daño a cada golpe mientras la lleves equipada.",
		"kind": "passive", "permanent": false, "stat": "armor", "mode": "add", "power": 1.0,
	},
}
const TEST_UPGRADES := {
	"test_unlock_heal": {
		"name": "Curación (prueba)", "text": "Desbloquea una habilidad activa.", "category": "abilities", "unlocks": "test_heal",
		"prices": [100],
	},
	"test_heal_cooldown": {
		"name": "Curación: reutilización", "text": "Puedes volver a usarla antes.", "category": "abilities", "ability": "test_heal",
		"stat": "cooldown", "mult": -0.1, "prices": [80, 140], "requires": {"upgrades": {"test_unlock_heal": 1}},
	},
	"test_unlock_pulse": {
		"name": "Onda de daño (prueba)", "text": "Desbloquea una habilidad activa.", "category": "abilities", "unlocks": "test_pulse",
		"prices": [100], "row": 1,
	},
	"test_pulse_power": {
		"name": "Onda: potencia", "text": "Hace más daño.", "category": "abilities", "ability": "test_pulse",
		"stat": "power", "mult": 0.15, "prices": [80, 140, 220], "row": 1, "requires": {"upgrades": {"test_unlock_pulse": 1}},
	},
	"test_pulse_cost": {
		"name": "Onda: consumo", "text": "Gasta menos energía.", "category": "abilities", "ability": "test_pulse",
		"stat": "cost", "mult": -0.1, "prices": [120, 200], "row": 2, "requires": {"upgrades": {"test_unlock_pulse": 1}},
	},
	"test_unlock_boost": {
		"name": "Aceleración (prueba)", "text": "Desbloquea una habilidad activa.", "category": "abilities", "unlocks": "test_boost",
		"prices": [200], "row": 3, "requires": {"any": [{"test_unlock_heal": 1}, {"test_unlock_pulse": 1}]},
	},
	"test_boost_duration": {
		"name": "Aceleración: duración", "text": "Dura más.", "category": "abilities", "ability": "test_boost",
		"stat": "duration", "mult": 0.2, "prices": [120, 200], "row": 3, "requires": {"upgrades": {"test_unlock_boost": 1}},
	},
	"test_unlock_passive": {
		"name": "Recuperación constante (prueba)", "text": "Desbloquea una pasiva permanente.", "category": "abilities", "unlocks": "test_passive",
		"prices": [150], "row": 4,
	},
	"test_unlock_guard": {
		"name": "Blindaje ligero (prueba)", "text": "Desbloquea una pasiva equipable.", "category": "abilities", "unlocks": "test_guard",
		"prices": [150], "row": 5,
	},
}


static func abilities(debug := OS.is_debug_build()) -> Dictionary:
	return ABILITIES.merged(TEST_ABILITIES) if debug else ABILITIES


## Mejoras de prueba que se añaden al árbol general.
static func test_upgrades(debug := OS.is_debug_build()) -> Dictionary:
	return TEST_UPGRADES if debug else {}


static func drop(kind: String) -> int:
	return int(DROPS.get(kind, DROP_DEFAULT))


## Deja un valor mejorado dentro de lo permitido (BOUNDS).
static func bound(field: String, base: float, value: float) -> float:
	var k: float = BOUNDS.get(field, 1.0)
	return clampf(value, base * minf(k, 1.0), base * maxf(k, 1.0))
