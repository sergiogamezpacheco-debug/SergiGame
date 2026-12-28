class_name ZombieRules
## Reglas del modo Zombis, todas en un solo sitio. Cada sistema del modo lee de aquí lo que necesita;
## ninguno guarda su propia copia. La campaña no usa este archivo.
##
## Las reglas las fijó Sergio. Los números marcados PROVISIONAL son una propuesta por confirmar.

# Partida
const WAVES := 10                       # oleadas hasta el rescate (aproximadas: se ajustarán probando)
const REST_TIME := 30.0                 # PROVISIONAL: segundos de descanso entre oleadas
const DIFFICULTY_STEP := 0.15           # PROVISIONAL: lo que sube la dificultad en cada oleada
const MAX_PLAYERS := 4                  # PROVISIONAL: jugadores por partida

# Zombis
const ZOMBIES_ATTACK_PLAYERS := true
const ZOMBIES_ATTACK_CIVILIANS := true

# Civiles
const CIVILIANS_CAN_FIGHT := false
const CIVILIANS_HIDE := true            # buscan escondite ellos solos
const CIVILIAN_DEATHS_TO_FAIL := 1      # con una sola muerte la misión fracasa

# Jugadores y recursos
const PLAYER_HEALTH_REGEN := false      # en la campaña la vida sí se recupera sola; aquí no
const MAP_AMMO := true                  # munición repartida por el mapa
const MAP_MEDKITS := true               # botiquines repartidos por el mapa

# Ejército
const ARMY_DROPS := true                # cajas de suministros lanzadas desde helicópteros
const CRATE_NOISE_ATTRACTS := true      # el ruido de las cajas atrae a los zombis cercanos
const CRATE_NOISE_RADIUS := 25.0        # PROVISIONAL: metros a los que se oye una caja
const RESCUE_AFTER_WAVES := true        # al completar las oleadas llega el helicóptero de rescate


## Dificultad de una oleada: 1.0 en la primera y sube un paso en cada una.
static func difficulty(wave: int) -> float:
	return 1.0 + DIFFICULTY_STEP * maxi(wave - 1, 0)


## Resumen de la misión para el menú. Sale de las reglas: si cambian, cambia el texto.
static func briefing() -> Array[String]:
	var out: Array[String] = ["Protege a los civiles refugiados en la casa durante unas %d oleadas, con descansos entre ellas." % WAVES]
	if CIVILIAN_DEATHS_TO_FAIL == 1:
		out.append("Si muere un solo civil, la misión fracasa.")
	else:
		out.append("Si mueren %d civiles, la misión fracasa." % CIVILIAN_DEATHS_TO_FAIL)
	if not PLAYER_HEALTH_REGEN:
		out.append("Tu vida no se recupera sola: busca botiquines.")
	if ARMY_DROPS and CRATE_NOISE_ATTRACTS:
		out.append("El ejército lanzará suministros, pero el ruido de las cajas atrae a los zombis.")
	if RESCUE_AFTER_WAVES:
		out.append("Aguanta hasta que llegue el helicóptero de rescate.")
	return out
