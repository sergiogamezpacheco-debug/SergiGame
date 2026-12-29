class_name RefugeConfig
## Números de los civiles y de las barricadas, juntos. Para equilibrar solo hay que tocar este archivo.
## Son PROVISIONALES (propuestos por Claude, por confirmar). Las reglas de la misión están en ZombieRules.

# Civiles
const CIVILIANS := [
	{"id": "marta", "name": "Marta", "voice": "f", "pitch": 1.0},
	{"id": "nadia", "name": "Nadia", "voice": "f", "pitch": 1.14},
	{"id": "julian", "name": "Julián", "voice": "m", "pitch": 0.84},
	{"id": "tomas", "name": "Tomás", "voice": "m", "pitch": 0.94},
]
const HEALTH := 100.0
const WALK := 3.0                  # m/s con calma
const RUN := 7.0                   # corriendo: más que un zombi normal, menos que un perro
const BREATH := 5.0                # segundos que aguanta corriendo asustado; luego se cansa y un zombi normal lo alcanza
const TIRED := 3.4                 # m/s cansado
const FOLLOW_NEAR := 2.3           # metros a los que se para detrás del jugador; cada uno, un poco más atrás que el anterior
const FOLLOW_GAP := 0.75
const FOLLOW_SLACK := 1.3          # metros que se tiene que alejar el jugador para que vuelva a andar
const DANGER := 7.5                # metros a los que un zombi a la vista le asusta
const PANIC := 3.4                 # a esta distancia sale corriendo aunque tenga que cambiar de sitio
const CALM_AFTER := 3.0            # segundos sin peligro para volver a su puesto
const STAY_RADIUS := 4.0           # metros alrededor de donde le dejas en los que busca sitio
const FLEE_RADIUS := 16.0          # hasta dónde huye si lo tienen encima

# Interacción
const TALK_RANGE := 2.8            # metros a los que se puede hablar con un civil
const BOARD_RANGE := 2.6           # y poner tablones

# Puertas. Un zombi normal quita 40 por patada (ZombieTypes, "kick")
const DOOR_OUTER := 150.0          # las de la calle: resistentes, cuatro patadas
const DOOR_BARN := 110.0           # granero y cobertizo
const DOOR_INNER := 75.0           # las de dentro: dos patadas

# Barricadas
const PLANKS := 4                  # tablones por acceso
const PLANK_HEALTH := 60.0         # un zombi normal quita 14 por golpe
const PLANK_REINFORCED := 130.0   # con una chapa de las cajas del ejército
const PLACE_TIME := 2.3            # segundos en clavar un tablón
const REMOVE_TIME := 0.7
const BREAK_OFF := 4.0             # daño de un golpe que te hace soltar el martillo
const REPAIR_BELOW := 0.67         # con todos puestos, se puede cambiar el que esté por debajo de esta parte de su vida
const PATH_COST := 10.0            # metros de rodeo que un zombi prefiere andar antes que romper una barricada...
const PATH_COST_PLANK := 14.0      # ...y los que suma cada tablón (más o menos, lo que andaría en el tiempo de romperlo)
const MAX_BASHERS := 3             # zombis golpeando a la vez el mismo acceso
const BASH_BLIND := 20.0           # segundos que insiste si ya no nota a nadie al otro lado
