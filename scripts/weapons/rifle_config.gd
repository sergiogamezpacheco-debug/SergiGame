class_name RifleConfig
## Fusiles de asalto convencionales (AK-47 y M16): todos sus números, juntos.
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
##   modes          modos de tiro. Cada uno puede cambiar cualquier valor de los de arriba
const RIFLES := {
	"ak47": {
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
		"damage": 14.0,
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
			"semi": {"fire_rate": 8.0, "spread": 0.05, "spread_shot": 0.05, "recoil_up": 0.30},
			"rafaga": {"fire_rate": 15.0, "burst": 3, "burst_pause": 0.2, "spread": 0.10, "spread_shot": 0.07, "recoil_up": 0.28},
			"auto": {},
		},
	},
}

const MODE_NAMES := {"semi": "SEMI", "rafaga": "RÁFAGA", "auto": "AUTO"}

## Huecos para accesorios (FASE FUTURA: todavía no hay ninguno). Cada modelo tiene un punto de anclaje
## "ancla_<hueco>" y, salvo "otros", una pieza suelta que el accesorio podrá sustituir.
const SLOTS := {
	"mira": {"name": "Mira", "part": "mira"},
	"canon": {"name": "Cañón", "part": "canon"},
	"culata": {"name": "Culata", "part": "culata"},
	"cargador": {"name": "Cargador", "part": "cargador"},
	"empunadura": {"name": "Empuñadura", "part": "empunadura"},
	"guardamanos": {"name": "Otros", "part": ""},
}

## {accesorio: {"slot": hueco, "rifles": [ids], "add": {valor: suma}, "mult": {valor: proporción}}}.
## Rifle.stat() ya aplica lo que haya aquí; vacío, no cambia nada.
static var ATTACHMENTS := {}


## Valor de un fusil en un modo de tiro, con sus accesorios puestos ({hueco: accesorio}).
static func value(rifle: String, key: String, mode := "", attached := {}) -> float:
	var def: Dictionary = RIFLES[rifle]
	var v := float((def["modes"] as Dictionary).get(mode, {}).get(key, def.get(key, 0.0)))
	var mult := 1.0
	for slot: String in attached:
		var a: Dictionary = ATTACHMENTS.get(attached[slot], {})
		v += float(a.get("add", {}).get(key, 0.0))
		mult += float(a.get("mult", {}).get(key, 0.0))
	return v * mult


static func fits(attachment: String, rifle: String, slot: String) -> bool:
	var a: Dictionary = ATTACHMENTS.get(attachment, {})
	return a.get("slot", "") == slot and rifle in a.get("rifles", [])
