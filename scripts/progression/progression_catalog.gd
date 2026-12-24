class_name ProgressionCatalog
## Qué mejoras existen y qué hacen. Solo definiciones: lo que tiene el jugador está en Progression.
##
## Vacío a propósito: el árbol se rellena en la fase 3 y las armas en la fase 5. Cada mejora es
## una línea; no hay que tocar nada más para que se guarde y modifique su estadística:
##   "identificador": {"max_level": ..., "stat": "health_max", "add": ..., "mult": ...}
## Por nivel, "add" se suma al valor de base y "mult" lo aumenta en esa proporción (0.1 = +10 %).
## "add" y "mult" son opcionales. Una mejora sin "stat" solo guarda su nivel (efectos especiales).
## Los identificadores no se cambian una vez publicados: están en las partidas guardadas.

## Estadísticas mejorables (documento maestro, punto 4).
const STATS := ["health_max", "armor", "move_speed", "slide_speed", "wallrun_speed", "melee_damage",
	"energy_max", "energy_regen", "ability_power"]

## Árbol general: {mejora: definición}.
static var upgrades := {}
## Mejoras de cada arma: {arma (id de WeaponRegistry): {mejora: definición}}.
static var weapon_upgrades := {}


static func upgrade(id: String) -> Dictionary:
	return upgrades.get(id, {})


static func weapon_upgrade(weapon: String, id: String) -> Dictionary:
	return weapon_upgrades.get(weapon, {}).get(id, {})


## Valor de una estadística con los niveles comprados aplicados sobre su valor de base.
static func apply(defs: Dictionary, levels: Dictionary, stat: String, base: float) -> float:
	var add := 0.0
	var mult := 1.0
	for id in levels:
		var def: Dictionary = defs.get(id, {})
		if def.get("stat", "") == stat:
			var level := mini(int(levels[id]), int(def["max_level"]))
			add += float(def.get("add", 0.0)) * level
			mult += float(def.get("mult", 0.0)) * level
	return (base + add) * mult
