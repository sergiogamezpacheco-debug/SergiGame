class_name RifleConfig
## Armas convencionales (fusiles, subfusiles, escopetas y pistolas): todos sus números, juntos.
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
		"damage": 70.0,
		"fire_rate": 2.0,
		"mag_size": 7,
		"reload": 1.6,
		"reload_empty": 1.6,
		"spread": 0.12, "spread_shot": 0.35, "spread_max": 1.2, "spread_recover": 3.0,
		"range": 110.0, "falloff_from": 28.0, "falloff_to": 65.0, "falloff_min": 0.5,
		"recoil_up": 3.0, "recoil_side": 0.7, "recoil_max": 9.0, "recoil_return": 13.0,
		"kick": 0.10, "push": 0.045,
		"flash": 0.36,
		"modes": {"semi": {}},
	},
	"escopeta": {
		"slot": "principal",
		"damage": 12.5, "pellets": 8,
		"fire_rate": 1.0,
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
	# ------------------------------------------------------------ arsenal de la v0.56.0
	"usc": {
		"slot": "principal",
		"damage": 23.0,
		"fire_rate": 8.0,
		"mag_size": 25,
		"reload": 1.7,
		"reload_empty": 2.1,
		"spread": 0.18, "spread_shot": 0.10, "spread_max": 1.2, "spread_recover": 8.0,
		"range": 110.0, "falloff_from": 32.0, "falloff_to": 75.0, "falloff_min": 0.6,
		"recoil_up": 0.36, "recoil_side": 0.15, "recoil_max": 3.5, "recoil_return": 15.0,
		"kick": 0.022, "push": 0.016,
		"flash": 0.22,
		"modes": {"auto": {}},
	},
	"mp7": {
		"slot": "principal",
		"damage": 16.0,
		"fire_rate": 13.0,
		"mag_size": 40,
		"reload": 1.4,
		"reload_empty": 1.8,
		"spread": 0.35, "spread_shot": 0.08, "spread_max": 1.7, "spread_recover": 8.0,
		"range": 80.0, "falloff_from": 18.0, "falloff_to": 45.0, "falloff_min": 0.5,
		"recoil_up": 0.30, "recoil_side": 0.18, "recoil_max": 3.2, "recoil_return": 15.0,
		"kick": 0.018, "push": 0.012,
		"flash": 0.18,
		"move": 1.05,
		"modes": {"auto": {}},
	},
	# KRISS Vector: la que más dispara y la que menos sube. A cambio, gasta el cargador en dos segundos y de lejos no pega.
	"vector": {
		"slot": "principal",
		"damage": 13.0,
		"fire_rate": 16.0,
		"mag_size": 33,
		"reload": 1.5,
		"reload_empty": 1.95,
		"spread": 0.32, "spread_shot": 0.07, "spread_max": 1.8, "spread_recover": 8.0,
		"range": 75.0, "falloff_from": 15.0, "falloff_to": 40.0, "falloff_min": 0.45,
		"recoil_up": 0.20, "recoil_side": 0.16, "recoil_max": 2.6, "recoil_return": 15.0,
		"kick": 0.015, "push": 0.014,
		"flash": 0.20,
		"move": 1.03,
		"modes": {"auto": {}},
	},
	"hk416": {
		"slot": "principal",
		"damage": 25.0,
		"fire_rate": 9.0,
		"mag_size": 30,
		"reload": 1.6,
		"reload_empty": 2.0,
		"spread": 0.18, "spread_shot": 0.12, "spread_max": 1.4, "spread_recover": 8.0,
		"range": 160.0, "falloff_from": 55.0, "falloff_to": 115.0, "falloff_min": 0.7,
		"recoil_up": 0.50, "recoil_side": 0.24, "recoil_max": 4.5, "recoil_return": 15.0,
		"kick": 0.030, "push": 0.020,
		"flash": 0.27,
		"modes": {
			"semi": {"fire_rate": 7.0, "spread": 0.07, "spread_shot": 0.06, "spread_max": 0.45, "recoil_up": 0.42},
			"auto": {},
		},
	},
	"scar": {
		"slot": "principal",
		"damage": 38.0,
		"fire_rate": 6.0,
		"mag_size": 20,
		"reload": 1.9,
		"reload_empty": 2.5,
		"spread": 0.14, "spread_shot": 0.26, "spread_max": 2.1, "spread_recover": 5.5,
		"range": 220.0, "falloff_from": 80.0, "falloff_to": 150.0, "falloff_min": 0.8,
		"recoil_up": 1.30, "recoil_side": 0.55, "recoil_max": 9.0, "recoil_return": 13.0,
		"kick": 0.065, "push": 0.038,
		"flash": 0.40,
		"modes": {
			"semi": {"fire_rate": 5.0, "spread": 0.05, "spread_shot": 0.10, "spread_max": 0.6, "recoil_up": 1.10},
			"auto": {},
		},
	},
	"ksg": {
		"slot": "principal",
		"damage": 11.25, "pellets": 8,
		"fire_rate": 1.0,
		"mag_size": 12,
		"shell_time": 0.5,
		"pump_delay": 0.22, "pump_time": 0.44,
		"spread": 3.9, "spread_shot": 0.5, "spread_max": 4.9, "spread_recover": 1.0,
		"range": 40.0, "falloff_from": 12.0, "falloff_to": 40.0, "falloff_min": 1.0,
		"recoil_up": 4.3, "recoil_side": 0.8, "recoil_max": 10.0, "recoil_return": 13.0,
		"kick": 0.16, "push": 0.065,
		"flash": 0.50,
		"modes": {"semi": {}},
	},
	"kral": {
		"slot": "principal",
		"damage": 11.875, "pellets": 8,
		"fire_rate": 1.0,
		"mag_size": 7,
		"shell_time": 0.45,
		"pump_delay": 0.2, "pump_time": 0.42,
		"spread": 3.5, "spread_max": 3.5,
		"range": 42.0, "falloff_from": 14.0, "falloff_to": 42.0, "falloff_min": 1.0,
		"recoil_up": 4.8, "recoil_side": 0.9, "recoil_max": 10.0, "recoil_return": 13.0,
		"kick": 0.18, "push": 0.080,
		"flash": 0.54,
		"modes": {"semi": {}},
	},
	"m4": {
		"slot": "principal",
		"damage": 10.625, "pellets": 8,
		"fire_rate": 2.0,
		"mag_size": 7,
		"shell_time": 0.5,
		"pump_delay": 0.0, "pump_time": 0.0,
		"spread": 3.6, "spread_shot": 0.4, "spread_max": 4.8, "spread_recover": 3.0,
		"range": 45.0, "falloff_from": 15.0, "falloff_to": 45.0, "falloff_min": 1.0,
		"recoil_up": 3.2, "recoil_side": 0.8, "recoil_max": 9.0, "recoil_return": 14.0,
		"kick": 0.13, "push": 0.055,
		"flash": 0.48,
		"modes": {"semi": {}},
	},
	"recortada": {
		"slot": "principal",
		"damage": 13.0, "pellets": 10,
		"fire_rate": 4.0,
		"mag_size": 2,
		"reload": 1.9,
		"reload_empty": 1.9,
		"spread": 7.5, "spread_max": 7.5,
		"range": 25.0, "falloff_from": 7.0, "falloff_to": 25.0, "falloff_min": 0.6,
		"recoil_up": 7.0, "recoil_side": 1.6, "recoil_max": 15.0, "recoil_return": 15.0,
		"kick": 0.24, "push": 0.10,
		"flash": 0.68,
		"modes": {"semi": {}},
	},
	"echelon": {
		"slot": "secundaria",
		"damage": 32.0,
		"fire_rate": 5.0,
		"mag_size": 17,
		"reload": 1.25,
		"reload_empty": 1.45,
		"spread": 0.16, "spread_shot": 0.16, "spread_max": 1.3, "spread_recover": 5.0,
		"range": 90.0, "falloff_from": 22.0, "falloff_to": 52.0, "falloff_min": 0.55,
		"recoil_up": 0.95, "recoil_side": 0.35, "recoil_max": 5.0, "recoil_return": 14.0,
		"kick": 0.045, "push": 0.026,
		"flash": 0.24,
		"move": 1.03,
		"modes": {"semi": {}},
	},
	"staccato": {
		"slot": "secundaria",
		"damage": 38.0,
		"fire_rate": 5.0,
		"mag_size": 17,
		"reload": 1.45,
		"reload_empty": 1.65,
		"spread": 0.07, "spread_shot": 0.12, "spread_max": 0.9, "spread_recover": 6.0,
		"range": 110.0, "falloff_from": 30.0, "falloff_to": 70.0, "falloff_min": 0.6,
		"recoil_up": 0.75, "recoil_side": 0.25, "recoil_max": 4.5, "recoil_return": 15.0,
		"kick": 0.040, "push": 0.024,
		"flash": 0.25,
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

## Categorías de accesorios.
const SLOTS := {
	"mira": "Mira",
	"canon": "Cañón",
	"culata": "Culata",
	"cargador": "Cargador",
	"empunadura": "Empuñadura",
	"otros": "Especial",
}


## Valor de un fusil en un modo de tiro, con sus accesorios puestos ({hueco: accesorio}).
static func value(rifle: String, key: String, mode := "", attached := {}) -> float:
	var def: Dictionary = RIFLES[rifle]
	var v := float((def["modes"] as Dictionary).get(mode, {}).get(key, def.get(key, DEFAULTS.get(key, 0.0))))
	v = AccessoryConfig.apply(key, v, attached)
	return roundf(v) if key == "mag_size" else v


## ¿Tiene sentido ese valor en esta arma? Una escopeta no tiene cargador que cambiar, por ejemplo.
static func uses(rifle: String, key: String) -> bool:
	var def: Dictionary = RIFLES[rifle]
	return def.has(key) or DEFAULTS.has(key)
