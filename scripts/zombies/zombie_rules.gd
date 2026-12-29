class_name ZombieRules
## Reglas del modo Zombis, todas en un solo sitio. Cada sistema del modo lee de aquí lo que necesita;
## ninguno guarda su propia copia. La campaña no usa este archivo.
##
## Las reglas las fijó Sergio. Las oleadas y los descansos están en WaveConfig. Los números marcados PROVISIONAL son una propuesta por confirmar.

# Partida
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
const DOWN_TIME := 60.0                 # segundos abatido, esperando a que otro jugador lo reanime
const REVIVE_HEALTH := 0.4              # PROVISIONAL: parte de la vida con la que se levanta
const REVIVE_RANGE := 2.4               # PROVISIONAL: metros a los que se puede reanimar
const MAP_AMMO := true                  # munición repartida por el mapa
const MAP_MEDKITS := true               # botiquines repartidos por el mapa

# Ejército
const ARMY_DROPS := true                # cajas de suministros (SupplyDrops); el helicóptero que las suelta llegará en otra fase
const CRATE_NOISE_ATTRACTS := true      # el ruido de las cajas atrae a los zombis cercanos
const CRATE_NOISE_RADIUS := 25.0        # PROVISIONAL: metros a los que se oye una caja
const RESCUE_AFTER_WAVES := true        # al completar las oleadas llega el helicóptero de rescate


## Resumen de la misión para el menú. Sale de las reglas: si cambian, cambia el texto.
static func briefing() -> Array[String]:
	var out: Array[String] = ["Protege a los civiles refugiados en la casa durante %d oleadas, con descansos entre ellas." % WaveConfig.count()]
	if CIVILIAN_DEATHS_TO_FAIL == 1:
		out.append("Si muere un solo civil, la misión fracasa.")
	else:
		out.append("Si mueren %d civiles, la misión fracasa." % CIVILIAN_DEATHS_TO_FAIL)
	if not PLAYER_HEALTH_REGEN:
		out.append("Tu vida no se recupera sola. Si la pierdes, quedas abatido %d segundos." % int(DOWN_TIME))
	if ARMY_DROPS:
		out.append("El ejército lanza cajas de suministros fuera de la casa: hay que salir a por ellas, y el golpe atrae a los zombis cercanos.")
	if RESCUE_AFTER_WAVES:
		out.append("Próximamente: rescate en helicóptero. De momento se acaba tras la última oleada.")
	return out
