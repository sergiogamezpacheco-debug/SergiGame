class_name ZombieTypes
## Todos los números de los zombis, juntos. Para equilibrar solo hay que tocar este archivo.
##
## Los porcentajes y cifras son PROVISIONALES (propuestos por Claude, por confirmar). Ten en cuenta que el jugador
## camina a 8,5 m/s y corre a 12, así que ninguno lo alcanza en campo abierto: el peligro es el grupo y la casa.
##
## AÑADIR UN TIPO: una entrada aquí, un guion que herede de Zombie (o ZombieHuman) y su modelo en
## assets/models/zombies/. El generador y la herramienta de pruebas lo enseñan solos.

## name            nombre en pantalla
## script          comportamiento
## maps            solo sale en estos mapas ([] = en todos)
## enabled         false = reservado: no se puede generar
## health, crit    vida y lo que multiplica un disparo a la cabeza
## walk, run       m/s buscando y persiguiendo
## sight, hear     metros a los que ve y a los que nota a alguien cerca aunque no lo vea
## armor           parte del daño que pasa en las zonas protegidas; armored = qué zonas ("" = torso)
## blast           parte del daño que pasa en las explosiones
## climb           segundos que tarda en entrar por una ventana
## kick            daño de cada patada a una puerta (RefugeConfig.DOOR_*)
## climber         parte de los de este tipo que sabe trepar por las paredes (sin ponerlo, ninguno)
## flinch          parte de la vida que tiene que quitarle un golpe para aturdirlo (0 = nunca)
## attacks         daño, alcance (m), y segundos de aviso, golpe y recuperación
const TYPES := {
	"normal": {
		"name": "Zombi normal", "script": "res://scripts/zombies/enemies/zombi_normal.gd", "maps": [], "enabled": true,
		"health": 90.0, "crit": 2.0, "walk": 1.7, "run": 5.0, "sight": 32.0, "hear": 6.0, "climb": 1.5, "flinch": 0.35, "kick": 40.0, "climber": 0.25,
		"attacks": [{"id": "claw", "damage": 14.0, "range": 1.7, "windup": 0.5, "strike": 0.16, "recover": 0.55}],
	},
	"acorazado": {
		"name": "Zombi acorazado", "script": "res://scripts/zombies/enemies/zombi_acorazado.gd", "maps": [], "enabled": true,
		"health": 300.0, "crit": 2.0, "walk": 1.4, "run": 3.0, "sight": 32.0, "hear": 6.0, "climb": 2.1, "flinch": 0.0, "kick": 75.0,
		"armor": 0.35, "armored": ["", "head_back", "arm_l", "arm_r", "shin_l", "shin_r"], "blast": 0.6,
		"attacks": [{"id": "slam", "damage": 24.0, "range": 1.8, "windup": 0.75, "strike": 0.18, "recover": 0.8},
			{"id": "claw", "damage": 17.0, "range": 1.7, "windup": 0.55, "strike": 0.16, "recover": 0.6}],
	},
	"perro": {
		"name": "Perro infectado", "script": "res://scripts/zombies/enemies/zombi_perro.gd", "maps": [], "enabled": true,
		"health": 45.0, "crit": 2.0, "walk": 2.4, "run": 10.5, "sight": 38.0, "hear": 10.0, "climb": 0.75, "flinch": 0.5, "kick": 25.0,
		"attacks": [{"id": "bite", "damage": 9.0, "range": 1.6, "windup": 0.32, "strike": 0.14, "recover": 0.5},
			{"id": "pounce", "damage": 15.0, "range": 7.0, "min_range": 3.4, "windup": 0.5, "strike": 0.55, "recover": 0.75, "cooldown": 3.0}],
	},
	"panzer": {
		"name": "Panzer Soldat", "script": "res://scripts/zombies/enemies/zombi_panzer.gd", "maps": [], "enabled": true,
		"health": 850.0, "crit": 2.0, "walk": 1.5, "run": 2.6, "sight": 36.0, "hear": 7.0, "climb": 2.8, "flinch": 0.0, "kick": 110.0,
		"armor": 0.4, "armored": ["", "head_back", "arm_l", "arm_r", "forearm_l", "forearm_r", "shin_l", "shin_r"], "blast": 0.5,
		"attacks": [{"id": "hammer", "damage": 34.0, "range": 2.2, "windup": 0.9, "strike": 0.18, "recover": 1.0},
			{"id": "stomp", "damage": 22.0, "range": 2.9, "radius": 3.2, "windup": 1.1, "strike": 0.15, "recover": 1.1, "cooldown": 6.0}],
	},
	"quimico": {
		"name": "Zombi con traje químico", "script": "res://scripts/zombies/enemies/zombi_quimico.gd", "maps": [], "enabled": true,
		"health": 130.0, "crit": 1.6, "walk": 1.5, "run": 3.9, "sight": 28.0, "hear": 6.0, "climb": 1.8, "flinch": 0.4, "kick": 35.0,
		"attacks": [{"id": "claw", "damage": 12.0, "range": 1.7, "windup": 0.55, "strike": 0.16, "recover": 0.6}],
	},
	"granjero": {
		"name": "Zombi granjero", "script": "res://scripts/zombies/enemies/zombi_granjero.gd", "maps": ["granja"], "enabled": true,
		"health": 105.0, "crit": 2.0, "walk": 1.6, "run": 4.7, "sight": 32.0, "hear": 6.0, "climb": 1.6, "flinch": 0.35, "kick": 45.0, "climber": 1.0,
		"attacks": [{"id": "claw", "damage": 15.0, "range": 1.7, "windup": 0.52, "strike": 0.16, "recover": 0.58}],
	},
	"explosivo": {
		"name": "Infectado explosivo", "script": "res://scripts/zombies/enemies/zombi_explosivo.gd", "maps": [], "enabled": true,
		"health": 110.0, "crit": 2.0, "walk": 1.6, "run": 4.4, "sight": 32.0, "hear": 6.0, "climb": 1.7, "flinch": 0.4, "kick": 35.0,
		# Solo lo usa contra los tablones: a la gente no le pega, le estalla (BLAST_*).
		"attacks": [{"id": "claw", "damage": 12.0, "range": 1.7, "windup": 0.55, "strike": 0.16, "recover": 0.6}],
	},
}

# Inteligencia común
const SIGHT_ANGLE := 75.0          # grados a cada lado de donde mira, si está tranquilo; alerta ve alrededor
const LOSE_AFTER := 4.0            # segundos sin ver ni notar a su objetivo antes de darlo por perdido
const SEARCH_POINTS := 3           # sitios que registra antes de rendirse
const KICK_TIME := 1.05            # segundos entre una patada a una puerta y la siguiente
const KICK_HIT := 0.55             # en qué momento da
const CLIMB_UP := 1.7              # m/s trepando por una pared
const CLIMB_DOWN := 3.6
const CLIMB_HIGH := 0.6            # parte de los trepadores que prefiere entrar por arriba
const CLIMB_SHAKE_OFF := 0.3       # parte de su vida que hay que quitarle mientras trepa para que se caiga
const GLASS_HITS := 2              # golpes para romper un cristal
const GLASS_TIME := 0.45           # segundos por golpe
const CORPSE_TIME := 4.0           # segundos que se queda el cuerpo en el suelo
const MAX_CORPSES := 8

# Gas del traje químico
const GAS_DPS_MIN := 3.0           # daño por segundo con el traje recién perforado...
const GAS_DPS_MAX := 9.0           # ...y destrozado. Nunca mata de golpe ni se suma entre nubes
const GAS_LIFE := 6.0              # segundos que tarda en irse el gas que deja atrás
const GAS_RADIUS_MIN := 1.3
const GAS_RADIUS_MAX := 2.6
const GAS_DROP_EVERY := 1.1        # metros que anda entre una nube y la siguiente
const GAS_MAX_PUFFS := 36          # nubes a la vez en todo el mapa
## Decidido por Sergio (Fase 4): el gas pasa por puertas abiertas y ventanas rotas y al otro lado llega más débil. Las
## paredes, las puertas cerradas y los cristales enteros lo paran siempre.
const GAS_THROUGH_OPENINGS := true
const GAS_ROOM_FACTOR := 0.6       # fuerza que le queda al pasar a otra habitación
const GAS_ROOM_MIN := 0.25         # por debajo de esta fuerza ya no sigue extendiéndose
const GAS_PLANK_FACTOR := 0.7      # y la que pasa si el hueco está tapiado con todos los tablones: lo frenan, no lo cierran
const GAS_SEEP_EVERY := 1.1        # segundos entre una bocanada y otra por el mismo hueco

# Infectado explosivo. Decidido por Sergio: unos 2,5 s de aviso, 4 m de radio, menos daño cuanto más lejos y nunca mata de una
# vez a un civil sano. Los daños son PROVISIONALES
const BLAST_TRIGGER := 2.8         # metros a los que activa el detonador
const BLAST_FUSE := 2.5            # segundos desde que se activa
const BLAST_ARMED_SPEED := 1.5     # m/s mientras cuenta: se le deja atrás andando
const BLAST_RADIUS := 4.0
const BLAST_EDGE := 0.15           # parte del daño que llega al borde del radio; en el centro, entero
const BLAST_COVER := 0.4           # parte que pasa a través de una puerta cerrada o unos tablones; una pared lo para
const BLAST_PLAYER := 70.0         # daño en el centro a cada uno
const BLAST_CIVILIAN := 60.0
const BLAST_ZOMBIE := 160.0
const BLAST_PLANK := 75.0          # a cada tablón
const BLAST_DOOR := 130.0
const BLAST_PER_STEP := 3          # zombis heridos en cada paso de física (reparte el trabajo)
const BLAST_DEATH_CANCELS := 0.0   # probabilidad (0 a 1) de que matarlo ya activado corte la cuenta

# Aparición
const MAX_ALIVE := 16              # zombis a la vez
const MAX_ALIVE_LIMIT := 40        # tope de la herramienta de pruebas
const SPAWN_EVERY := 0.5           # segundos entre uno y otro
const SPAWN_MIN_DISTANCE := 16.0   # metros a cualquier jugador


static func ids(map := "") -> Array[String]:
	var out: Array[String] = []
	for id: String in TYPES:
		if allowed(id, map):
			out.append(id)
	return out


## Se puede generar: existe, está aprobado y es de este mapa.
static func allowed(id: String, map := "") -> bool:
	if not TYPES.has(id) or not TYPES[id]["enabled"]:
		return false
	var maps: Array = TYPES[id]["maps"]
	return maps.is_empty() or map == "" or map in maps


static func create(id: String) -> Zombie:
	if not allowed(id):
		return null
	return (load(TYPES[id]["script"]) as GDScript).new()
