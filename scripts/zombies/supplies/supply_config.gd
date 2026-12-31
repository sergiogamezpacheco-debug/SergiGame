class_name SupplyConfig
## Las cajas del ejército: cuántas, cuándo, dónde y qué llevan. Para equilibrar solo hay que tocar este archivo. Los números
## son PROVISIONALES (propuestos por Claude, por confirmar). El radio del ruido está en ZombieRules.CRATE_NOISE_RADIUS.

# Cuándo: cajas por oleada y segundos desde que empieza hasta que se ven en el cielo
const PER_WAVE := [1, 1, 1, 1, 1, 2, 2, 2, 2, 2]
const DELAY := [6.0, 24.0]
const MAX_AT_ONCE := 3

# Caída
const HEIGHT := 34.0
const FALL := 5.2                   # m/s: unos seis segundos a la vista antes de tocar suelo
const STAYS := 100.0                # segundos que dura en el suelo antes de darse por perdida
const LAST_CALL := 20.0             # los últimos, el aviso parpadea

# Dónde: siempre al raso, lejos de la casa pero con tiempo de ir y volver
const MIN_FROM_HOUSE := 17.0        # metros desde la fachada
const MAX_FROM_HOUSE := 36.0
const MAX_WALK := 62.0              # metros andando desde la puerta más cercana
const APART := 14.0                 # entre una caja y las últimas

# Qué llevan. `ammo` son paquetes (AmmoConfig), repartidos entre los tipos que usa el equipo; `weight`, lo que se repite cada caja
const KINDS: Array[Dictionary] = [
	{"name": "DE MUNICIÓN", "weight": 4, "ammo": 5, "medkit": 0, "pills": 1, "adrenaline": 0, "plates": 1},
	{"name": "MÉDICA", "weight": 3, "ammo": 2, "medkit": 2, "pills": 3, "adrenaline": 1, "plates": 0},
	{"name": "DE INGENIEROS", "weight": 2, "ammo": 3, "medkit": 0, "pills": 0, "adrenaline": 1, "plates": 4},
	{"name": "VARIADA", "weight": 4, "ammo": 3, "medkit": 1, "pills": 1, "adrenaline": 1, "plates": 2},
]
const PER_EXTRA_PLAYER := 0.6       # lo que crece cada caja por cada jugador de más
const OPEN_RANGE := 2.6
const OPEN_STAYS := 45.0            # segundos que sigue ahí, ya abierta, si queda algo dentro
const LURE_TIME := 11.0             # segundos que un zombi atraído por el ruido se dedica a buscarla
const LURE_CHASING := 0.5           # parte de los que ya persiguen a alguien que lo dejan para ir a mirar...
const LURE_KEEP := 9.0              # ...salvo que lo tengan a menos de estos metros

# Botiquines
const MEDKITS_START := 1
const MEDKITS_MAX := 1             # los tres topes, decididos por Sergio
const PILLS_START := 1
const PILLS_MAX := 3
const ADRENALINE_START := 1
const ADRENALINE_MAX := 3
const MEDKIT_HEAL := 50.0
const MEDKIT_TIME := 1.7            # segundos de la animación completa
const MEDKIT_AT := 0.62             # en qué parte de ella hace efecto (antes de eso, si se corta, no se gasta)

# Lanzarlos a un compañero
const THROW_RANGE := 12.0           # metros
const HEAL_OTHER_TIME := 2.4       # segundos que se tarda en vendar a otro
const HEAL_RANGE := 2.3
const PILL_HEAL := 50.0             # vida TEMPORAL, como en Left 4 Dead (pedido por Sergio): se gasta antes que la otra...
const PILL_FADE := 0.27             # ...y se va sola a este ritmo por segundo
const PILL_TIME := 1.1
const ADRENALINE_SECONDS := 8.0     # la estamina se llena y no baja en este tiempo
const ADRENALINE_TIME := 1.0
const HOLD_TO_DROP := 0.5           # segundos pulsando un hueco para soltar una unidad
const THROW_AIM := 0.9              # metros a los que puede pasar la mira de su pecho
const THROW_TIME := 0.45            # segundos de vuelo

# Chapas: con una encima, el siguiente tablón que se clava sale reforzado (RefugeConfig.PLANK_REINFORCED)
const PLATES_START := 0
const PLATES_MAX := 8

# Helicóptero
const HELI_SPEED := 30.0            # m/s
const HELI_FROM := 170.0            # metros desde los que llega (y a los que se pierde de vista)
const HELI_HOVER := 1.6             # segundos parado sobre cada sitio
const HELI_HEIGHT := 6.5            # metros por encima de donde suelta la caja

# Puntos fijos del mapa. En cada partida salen unos cuantos al azar; dentro de la casa, como mucho uno de cada.
const MAP_MEDKITS := 3
const MAP_PILLS := 2
const MAP_ADRENALINE := 1
const MAP_WEAPONS := 2             # una principal y una secundaria, de las que ya tiene el jugador
const MAP_AMMO := 4
const MAP_AMMO_PACKS := 2
const MAP_SPOTS := {
	"granja": {
		"inside": [Vector3(9.6, 0.4, 6.6), Vector3(-10.6, 0.4, 7.0), Vector3(-10.9, 0.4, -1.7)],
		"outside": [Vector3(-40.0, 0.1, -20.5), Vector3(-45.0, 3.5, -19.5), Vector3(36.5, 0.12, -23.0), Vector3(-7.0, 0, -20.5), Vector3(9.0, 0, -14.0),
			Vector3(39.5, 0, 28.5), Vector3(-20.5, 0, -7.5), Vector3(6.0, 0, 55.5), Vector3(-33.0, 0.1, -16.0)],
	},
}
