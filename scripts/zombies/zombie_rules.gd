class_name ZombieRules
## Reglas del modo Zombis, todas en un solo sitio. Cada sistema del modo lee de aquí lo que necesita;
## ninguno guarda su propia copia. La campaña no usa este archivo.
##
## Las reglas las fijó Sergio. Las oleadas y los descansos están en WaveConfig. Los números marcados PROVISIONAL son una propuesta por confirmar.

# Partida
const MAX_PLAYERS := 4                  # jugadores por partida

# Zombis
const ZOMBIES_ATTACK_PLAYERS := true
const ZOMBIES_ATTACK_CIVILIANS := true

# Civiles
const CIVILIANS_CAN_FIGHT := false
const CIVILIANS_HIDE := true            # buscan escondite ellos solos
const CIVILIAN_DEATHS_TO_FAIL := 1      # con una sola muerte la misión fracasa

# Jugadores y recursos
const PLAYER_HEALTH_REGEN := false      # en la campaña la vida sí se recupera sola; aquí no
const DOWN_TIME := 60.0                 # segundos abatido, esperando a que otro jugador lo reanime
const REVIVE_HEALTH := 0.4              # parte de la vida con la que se levanta
const RESPAWN_HEALTH := 0.4             # y con la que vuelve, en la oleada siguiente, quien murió del todo
const REVIVE_TIME := 4.0                 # segundos dándole la mano. Decidido por Sergio
const PUSH_RANGE := 2.1                 # PROVISIONAL: empujón sin daño, para quitarse a alguien de encima
const PUSH_SPEED := 7.0                 # PROVISIONAL
const PUSH_STAGGER := 0.45              # PROVISIONAL
const PUSH_WAIT := 0.9                  # PROVISIONAL: segundos entre empujones
const REVIVE_RANGE := 2.4               # PROVISIONAL: metros a los que se puede reanimar
const MAP_AMMO := true                  # munición repartida por el mapa
const MAP_MEDKITS := true               # botiquines repartidos por el mapa

# Ejército
const ARMY_DROPS := true                # cajas de suministros que suelta un helicóptero (SupplyDrops, SupplyConfig)
const CRATE_NOISE_ATTRACTS := true      # el ruido de las cajas atrae a los zombis cercanos
const CRATE_NOISE_RADIUS := 25.0        # metros a los que se oye una caja
const RESCUE_AFTER_WAVES := true        # al completar las oleadas llega el helicóptero de rescate


## Resumen de la misión para el menú. Sale de las reglas: si cambian, cambia el texto.
static func briefing() -> Array[String]:
	var out: Array[String] = ["Protege a los civiles refugiados en la casa durante %d oleadas, con descansos entre ellas." % WaveConfig.count()]
	if CIVILIAN_DEATHS_TO_FAIL == 1:
		out.append("Si muere un solo civil, la misión fracasa.")
	else:
		out.append("Si mueren %d civiles, la misión fracasa." % CIVILIAN_DEATHS_TO_FAIL)
	if not PLAYER_HEALTH_REGEN:
		out.append("Tu vida no se recupera sola. Si caes y no queda nadie en pie para reanimarte, se pierde.")
	if ARMY_DROPS:
		out.append("Munición limitada: sal a por las cajas del ejército. Hacen ruido.")
	if RESCUE_AFTER_WAVES:
		out.append("Tras la última oleada llega el helicóptero: lleva hasta él a todos los civiles y sube.")
	return out
