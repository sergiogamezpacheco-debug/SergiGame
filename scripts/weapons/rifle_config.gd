class_name RifleConfig
## Armas convencionales (AK-47, M16, pistola pesada y escopeta de corredera): todos sus números, juntos.
## VALORES PROVISIONALES: se equilibran aquí, sin tocar nada más.
##
##   damage         daño por bala a corta distancia
##   fire_rate      disparos por segundo
##   mag_size       balas por cargador (la reserva es infinita, como en el resto del juego)
##   reload         segundos de recarga con balas dentro; reload_empty, con el cargador vacío (hay que montar)
##   spread         dispersión del primer disparo, en grados; cada disparo seguido suma spread_shot hasta
##                  spread_max, y al parar se pierden spread_recover grados por segundo
##   range          alcance máximo (m). Entre falloff_from y falloff_to el daño baja hasta falloff_min
##   recoil_up      grados que sube la mira por disparo; recoil_side, los que se va a un lado como mucho
##   recoil_max     tope de lo que puede subir la mira sin que el jugador la baje
##   recoil_return  grados por segundo que vuelve sola al soltar
##   kick           sacudida de cámara y de los brazos;  push  golpe del modelo hacia atrás (m)
##   shell_time     escopeta: segundos por cartucho al recargar (entran de uno en uno)
##   pellets        escopeta: perdigones por disparo; damage es el de cada uno y spread, el radio del cono
##   pump_delay, pump_time   escopeta: espera tras el disparo y duración del movimiento de la corredera
##   slot           "principal" o "secundaria". De momento solo es una etiqueta en Armamento y en la tienda
##   modes          modos de tiro. Cada uno puede cambiar cualquier valor de los de arriba
const RIFLES := {
	"ak47": {
		"slot": "principal",
		"damage": 20.0,
		"fire_rate": 9.0,
		"mag_size": 30,
		"reload": 1.7,
		"reload_empty": 2.2,
		"spread": 0.45, "spread_shot": 0.22, "spread_max": 2.4, "spread_recover": 7.0,
		"range": 110.0, "falloff_from": 28.0, "falloff_to": 70.0, "falloff_min": 0.55,
		"recoil_up": 0.80, "recoil_side": 0.42, "recoil_max": 7.0, "recoil_return": 16.0,
		"kick": 0.045, "push": 0.030,
		"flash": 0.34,
		"modes": {"auto": {}},
	},
	"m16": {
		"slot": "principal",
		"damage": 15.0,
		"fire_rate": 12.0,
		"mag_size": 30,
		"reload": 1.5,
		"reload_empty": 1.9,
		"spread": 0.16, "spread_shot": 0.09, "spread_max": 1.1, "spread_recover": 8.0,
		"range": 170.0, "falloff_from": 60.0, "falloff_to": 120.0, "falloff_min": 0.75,
		"recoil_up": 0.34, "recoil_side": 0.15, "recoil_max": 3.5, "recoil_return": 14.0,
		"kick": 0.022, "push": 0.016,
		"flash": 0.24,
		## burst: balas por pulsación; burst_pause: espera entre una ráfaga y la siguiente.
		"modes": {
			"semi": {"fire_rate": 8.0, "spread": 0.05, "spread_shot": 0.05, "spread_max": 0.35, "recoil_up": 0.30},
			"rafaga": {"fire_rate": 15.0, "burst": 3, "burst_pause": 0.2, "spread": 0.10, "spread_shot": 0.07, "recoil_up": 0.28},
			"auto": {},
		},
	},
	"pistola": {
		"slot": "secundaria",
		"damage": 65.0,
		"fire_rate": 2.0,
		"mag_size": 7,
		"reload": 1.6,
		"reload_empty": 1.6,
		"spread": 0.12, "spread_shot": 0.35, "spread_max": 1.2, "spread_recover": 3.0,
		"range": 90.0, "falloff_from": 24.0, "falloff_to": 55.0, "falloff_min": 0.5,
		"recoil_up": 2.6, "recoil_side": 0.7, "recoil_max": 9.0, "recoil_return": 13.0,
		"kick": 0.10, "push": 0.045,
		"flash": 0.36,
		"modes": {"semi": {}},
	},
	"escopeta": {
		"slot": "principal",
		"damage": 15.0, "pellets": 8,
		"fire_rate": 1.2,
		"mag_size": 6,
		"shell_time": 0.5,
		"pump_delay": 0.2, "pump_time": 0.42,
		"spread": 4.2, "spread_max": 4.2,
		"range": 40.0, "falloff_from": 12.0, "falloff_to": 40.0, "falloff_min": 1.0,
		"recoil_up": 4.6, "recoil_side": 0.9, "recoil_max": 10.0, "recoil_return": 13.0,
		"kick": 0.17, "push": 0.075,
		"flash": 0.52,
		"modes": {"semi": {}},
	},
}

const MODE_NAMES := {"semi": "SEMI", "rafaga": "RÁFAGA", "auto": "AUTO"}

## Valores que solo cambian los accesorios (AccessoryConfig). Sin ninguno, el arma se queda con estos.
##   move, aim_move   velocidad al andar con el arma y, además, mientras se apunta por la mira
##   zoom, aim_time   lo que acerca la mira y segundos que tarda el arma en subir al ojo
##   hip_spread       dispersión extra (grados) mientras el arma aún no está en el ojo
##   volume           decibelios de más o de menos en el disparo
const DEFAULTS := {"move": 1.0, "aim_move": 1.0, "zoom": 1.0, "aim_time": 0.16, "hip_spread": 0.0, "volume": 0.0}

## Categorías de accesorios. "otros" sigue vacía.
const SLOTS := {
	"mira": "Mira",
	"canon": "Cañón",
	"culata": "Culata",
	"cargador": "Cargador",
	"empunadura": "Empuñadura",
	"otros": "Otros",
}


## Valor de un fusil en un modo de tiro, con sus accesorios puestos ({hueco: accesorio}).
static func value(rifle: String, key: String, mode := "", attached := {}) -> float:
	var def: Dictionary = RIFLES[rifle]
	var v := float((def["modes"] as Dictionary).get(mode, {}).get(key, def.get(key, DEFAULTS.get(key, 0.0))))
	return AccessoryConfig.apply(key, v, attached)
