class_name RescueConfig
## Números del rescate final. Son PROVISIONALES (propuestos por Claude, por confirmar). No cambian las diez oleadas: los
## zombis de aquí llegan después de la última.

const RADIO := 6.0                 # segundos desde la última oleada hasta que se oye el helicóptero
const FLIGHT := 38.0               # lo que tarda en llegar y posarse desde que se empieza a oír
const FROM := Vector3(330, 74, -210)   # por dónde aparece, muy lejos y al otro lado de la granja
const OVER := Vector3(12, 36, -6)      # pasa por encima de la casa
const YAW := PI * 0.25             # posado, con un portón hacia la casa

const FLOW_START := 3              # zombis que salen al avisar por radio
const FLOW_EVERY := 5.0            # luego, uno cada tantos segundos...
const FLOW_FASTEST := 2.6          # ...y cada vez más seguidos, hasta esto
const FLOW_RAMP := 120.0           # segundos en llegar a lo más seguido
const ALIVE_START := 7             # máximo a la vez al empezar...
const ALIVE_MAX := 14              # ...y al final (la última oleada llega a 16)
## Qué sale y con qué frecuencia. Ni Panzer ni explosivos: el recorrido es a campo abierto y con civiles.
const MIX := {"normal": 10, "granjero": 6, "perro": 3, "quimico": 1, "acorazado": 2}

const CALL_RANGE := 17.0           # a esta distancia los civiles van solos hasta el helicóptero
const BOARD_RANGE := 1.5           # y suben al llegar a esta del portón
const CLOSE_TIME := 2.4            # portones y motores, con todos dentro
const CINEMATIC := 14.0
const WIND := 5.5                  # metros por segundo con que aparta a quien esté debajo al posarse
