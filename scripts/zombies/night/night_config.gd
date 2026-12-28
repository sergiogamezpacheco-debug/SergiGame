class_name NightConfig
## El paso del día a la noche y las luces del mapa, con todos sus números. PROVISIONALES (propuestos por Claude).
##
## `dusk` va de 0 (el día del mapa) a 1 (noche cerrada). Cada oleada tiene su valor y se llega a él poco a poco.

const DUSK_BY_WAVE: Array[float] = [0.0, 0.0, 0.25, 0.45, 0.62, 0.80, 1.0, 1.0, 1.0, 1.0]
const SPEED := 0.006          # lo que avanza `dusk` por segundo: de una oleada a otra, unos 30-40 segundos
const STEP := 0.1             # segundos entre un retoque de la luz y el siguiente

const LAMPS_AT := 0.55        # a partir de aquí se encienden las farolas...
const SPOTS_AT := 0.60        # ...los focos de la casa...
const TORCH_AT := 0.62        # ...y las linternas

## Luz en varios momentos. rot = de dónde viene (grados). Entre uno y otro se mezcla. El primero es el día del mapa y lo
## rellena FarmNight con lo que tenga el nivel. La luz principal es el sol hasta que se apaga (SWAP) y luego la luna.
const KEYS := [
	{"at": 0.5, "top": Color(0.15, 0.13, 0.27), "horizon": Color(0.80, 0.37, 0.18), "ground": Color(0.12, 0.08, 0.07),
		"ambient": Color(0.56, 0.44, 0.46), "ambient_energy": 0.50, "fog": Color(0.42, 0.23, 0.15), "sun": Color(1.0, 0.48, 0.20), "energy": 0.95, "rot": Vector3(-10, 58, 0)},
	{"at": 0.72, "top": Color(0.045, 0.055, 0.14), "horizon": Color(0.26, 0.14, 0.18), "ground": Color(0.04, 0.035, 0.05),
		"ambient": Color(0.38, 0.38, 0.56), "ambient_energy": 0.40, "fog": Color(0.12, 0.09, 0.13), "sun": Color(1.0, 0.36, 0.18), "energy": 0.0, "rot": Vector3(-3, 60, 0)},
	{"at": 1.0, "top": Color(0.010, 0.018, 0.048), "horizon": Color(0.045, 0.070, 0.13), "ground": Color(0.012, 0.016, 0.028),
		"ambient": Color(0.34, 0.46, 0.80), "ambient_energy": 0.34, "fog": Color(0.030, 0.045, 0.080), "sun": Color(1.0, 0.36, 0.18), "energy": 0.0, "rot": Vector3(-3, 60, 0)},
]
const SWAP := 0.72
const MOON_COLOR := Color(0.55, 0.70, 1.0)
const MOON_ENERGY := 0.55
const MOON_ROT := Vector3(-36, -128, 0)

# Farolas y focos: color, alcance, fuerza y apertura (coseno del borde del cono)
const LAMP := {"color": Color(1.0, 0.70, 0.36), "reach": 14.0, "energy": 3.2, "cone": 0.30}
const SPOT := {"color": Color(0.90, 0.95, 1.0), "reach": 24.0, "energy": 7.0, "cone": 0.62}
const PER_CHUNK := 5          # farolas y focos que llegan como mucho a un trozo del mapa

# Linterna del jugador y farolillo de los civiles
const TORCH := {"color": Color(1.0, 0.96, 0.86), "reach": 30.0, "energy": 16.0, "angle": 27.0}
const CIVIL := {"color": Color(1.0, 0.72, 0.40), "reach": 4.5, "energy": 1.1}


## Valor al que tiende la luz en una oleada (0 = aún no ha empezado ninguna).
static func dusk_for(wave: int) -> float:
	return DUSK_BY_WAVE[clampi(wave, 1, DUSK_BY_WAVE.size()) - 1]
