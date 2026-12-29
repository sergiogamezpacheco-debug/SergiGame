class_name SupplyConfig
## Las cajas del ejército: cuántas, cuándo, dónde y qué llevan. Para equilibrar solo hay que tocar este archivo. Los números
## son PROVISIONALES (propuestos por Claude, por confirmar). El radio del ruido está en ZombieRules.CRATE_NOISE_RADIUS.
##
## FASE 6: aquí irá la munición limitada. Una caja lleva una lista de lotes {id, amount}; para añadir uno nuevo basta con
## ponerlo en CONTENTS y decir qué hace en SupplyDrops.give().

# Cuándo: cajas por oleada y segundos desde que empieza hasta que se ven en el cielo
const PER_WAVE := [1, 1, 1, 1, 1, 2, 2, 2, 2, 2]
const DELAY := [6.0, 24.0]
const MAX_AT_ONCE := 3

# Caída
const HEIGHT := 46.0
const FALL := 5.2                   # m/s: unos nueve segundos a la vista antes de tocar suelo
const STAYS := 100.0                # segundos que dura en el suelo antes de darse por perdida
const LAST_CALL := 20.0             # los últimos, el aviso parpadea

# Dónde: siempre al raso, lejos de la casa pero con tiempo de ir y volver
const MIN_FROM_HOUSE := 17.0        # metros desde la fachada
const MAX_FROM_HOUSE := 36.0
const MAX_WALK := 62.0              # metros andando desde la puerta más cercana
const APART := 14.0                 # entre una caja y las últimas

# Qué llevan
const CONTENTS := [
	{"id": "health", "amount": 40.0},       # vida: en este modo no se recupera sola
	{"id": "ammo", "amount": 1.0},          # parte del cargador y de la reserva de cada arma que se repone
]
const OPEN_RANGE := 2.6
const LURE_TIME := 11.0             # segundos que un zombi atraído por el ruido se dedica a buscarla
