class_name WeaponPriceConfig
## Economía de las mejoras de armas: cuánto Maná cuesta cada nivel.
## TODOS LOS NÚMEROS SON PROVISIONALES: se equilibran aquí. Los precios se calculan solos:
##
##   precio = BASE de la categoría x potencia x IMPACT de lo que mejora x WEAPONS del arma x GROWTH ^ nivel
##
##   potencia   lo que gana un nivel respecto al valor original del arma, comparado con REFERENCE_GAIN.
##              Sale de WeaponUpgradeConfig: si una mejora se hace más fuerte, sube de precio.
##   nivel      0 al comprar el primero: cada nivel cuesta GROWTH veces el anterior
##
## Lo ya comprado no se recalcula: la partida guarda el nivel y el Maná que se pagó (weapon_spent).

## Precio base de cada categoría de WeaponUpgradeConfig.
const BASE := {
	"damage": 100,
	"speed": 120,
	"reload": 100,
	"effect": 180,
	"special": 300,
	"visual": 80,   # sin uso: el aspecto cambia solo con el nivel del arma y no se cobra
}

## Encarecimiento de cada nivel respecto al anterior.
const GROWTH := 1.25

## Mejora por nivel que vale el precio base: un 6 %. La potencia es la raíz de la proporción, para que
## una mejora el doble de fuerte cueste más, pero no el doble.
const REFERENCE_GAIN := 0.06
## Límites de potencia x impacto: ninguna mejora se sale de un precio razonable.
const MIN_POWER := 0.5
const MAX_POWER := 2.0
const ROUND_TO := 5

## Cuánto se nota en combate mejorar cada variable. 1 = tanto como el daño del ataque principal.
## Salen de medir cada mejora sola y con las demás; zona, alcance y defensa están valoradas con criterio.
## Cuentas y tabla aprobada: docs/precios-armas.md.
const IMPACT := {
	"damage": [1.0, "sube todo el daño del ataque principal"],
	"pellet_damage": [1.0, "sube todo el daño de la escopeta"],
	"initial_damage": [0.55, "sube la llamarada, no la quemadura"],
	"saw_damage": [1.0, "solo la motosierra"],
	"spike_damage": [0.45, "solo las púas, que tienen espera"],
	"swing_gap": [0.55, "acelera los golpes, pero manda la estamina"],
	"max_rate": [0.8, "más balas, pero se calienta igual"],
	"fire_rate": [0.8, "más bolas, pero vacía antes el depósito"],
	"shotgun_rate": [0.9, "acelera la escopeta"],
	"slash_rate": [0.6, "acelera todos los tajos"],
	"bite_rate": [0.65, "más daño y más vida robada"],
	"recharge_time": [1.75, "decide cada cuánto se dispara"],
	"reload_secs": [1.7, "decide cada cuánto se dispara"],
	"recharge_secs": [1.2, "decide cada cuánto se dispara"],
	"refill_secs": [0.75, "solo cuenta al vaciar el depósito"],
	"cool_time": [0.45, "solo cuenta al dejar de disparar"],
	"pull_time": [0.35, "ahorra décimas al arrancar la sierra"],
	"tajo_cooldown": [0.4, "solo el ataque especial"],
	"spike_cooldown": [0.4, "solo las púas"],
	"stamina_cost": [0.9, "más golpes seguidos: en peleas largas suma como el daño"],
	"trail_burn": [0.25, "añade muy poco daño por golpe"],
	"chain_range": [0.35, "solo cuenta con varios enemigos separados"],
	"radius": [0.6, "alcanza a más enemigos"],
	"knock_stun": [0.25, "da tiempo, no daño"],
	"heat_time": [0.4, "alarga la ráfaga"],
	"tank_shots": [0.65, "alarga la ráfaga"],
	"pop_radius": [0.45, "la espuma alcanza a más enemigos"],
	"saw_reach": [0.5, "algo más de margen con la sierra"],
	"burn_time": [0.3, "añade un poco de quemadura"],
	"flame_range": [0.7, "alcanza a más enemigos"],
	"spike_range": [0.4, "solo las púas"],
	"steal": [0.8, "más supervivencia, con el mismo tope"],
	"poison_dps": [0.35, "añade un poco de daño con el tiempo"],
	"chain_falloff": [0.5, "mucho más daño a los grupos"],
	"tajo_damage": [0.4, "gran golpe, pero con espera"],
	"steer_rate": [0.35, "ayuda a acertar, no sube el daño"],
	"spread": [0.4, "más balas aciertan de lejos"],
	"pop_pressure": [0.45, "más presión a los vecinos; se nota poco"],
	"saw_rate": [0.9, "mucho más daño, solo con la sierra"],
	"armored_mult": [0.45, "solo contra blindados"],
	"arc_deg": [0.5, "golpea a más enemigos a la vez"],
	"poison_time": [0.25, "un 50 % más de veneno"],
}

## Cuánto rinde la misma mejora según el arma, por su daño y a cuántos alcanza.
const WEAPONS := {
	"voltaico": [1.1, "un disparo alcanza a todo un grupo"],
	"katana": [1.15, "el mayor daño contra grupos, de cerca"],
	"misiles": [1.1, "daño muy alto en área"],
	"minigun": [1.1, "mucho daño continuo a distancia"],
	"cola": [0.95, "daño directo bajo"],
	"matadora": [1.05, "dos armas en una"],
	"infierno": [0.9, "corto alcance y floja contra blindados"],
	"hojas": [1.0, "daño medio de cerca"],
	"brazales": [1.15, "su daño y su velocidad también curan"],
}


## Las mejoras con sus precios calculados ("prices"), en el formato que usa el resto del juego.
static func priced(all: Dictionary) -> Dictionary:
	var out := {}
	for weapon: String in all:
		var original: Weapon = (WeaponRegistry.ALL[weapon] as GDScript).new()
		out[weapon] = {}
		for id: String in all[weapon]:
			var def: Dictionary = (all[weapon][id] as Dictionary).duplicate(true)
			var value: Variant = original.get(def["stat"])
			var first := first_price(weapon, def, float(value[0] if value is Array else value))
			var prices := []
			for level in int(def["levels"]):
				prices.append(int(snappedf(first * pow(GROWTH, level), ROUND_TO)))
			def["prices"] = prices
			out[weapon][id] = def
	return out


## Precio del primer nivel, sin redondear.
static func first_price(weapon: String, def: Dictionary, base: float) -> float:
	var worth := clampf(potency(def, base) * float(IMPACT[def["stat"]][0]), MIN_POWER, MAX_POWER)
	return float(BASE[def["category"]]) * worth * float(WEAPONS[weapon][0])


## 1 = mejora un REFERENCE_GAIN por nivel. En lo que baja (esperas, costes) cuenta lo que se gana en
## frecuencia: un 7 % menos de espera es un 7,5 % más de disparos.
static func potency(def: Dictionary, base: float) -> float:
	var change := float(def.get("mult", 0.0)) + float(def.get("add", 0.0)) / base
	var gain := change if change > 0.0 else 1.0 / (1.0 + change) - 1.0
	return sqrt(gain / REFERENCE_GAIN)


## Por qué cuesta lo que cuesta, para la tabla de precios.
static func reason(weapon: String, def: Dictionary) -> String:
	return "%s; %s" % [IMPACT[def["stat"]][1], WEAPONS[weapon][1]]
