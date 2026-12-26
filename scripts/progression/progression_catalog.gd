class_name ProgressionCatalog
## Qué mejoras existen y qué hacen. Solo definiciones: lo que tiene el jugador está en Progression.
##
## Las del árbol general están en UpgradeConfig (ahí se explica cada campo). Las de cada arma, en
## WeaponUpgradeConfig, con el mismo formato, y sus precios los calcula WeaponPriceConfig. Por nivel, "add" se suma al valor de base y "mult" lo aumenta en esa
## proporción. Una mejora sin "stat" solo guarda su nivel (efectos especiales).
## Los identificadores no se cambian una vez publicados: están en las partidas guardadas.

## Estadísticas mejorables (documento maestro, punto 4).
const STATS := ["health_max", "armor", "damage_reduction", "move_speed", "slide_speed", "wallrun_speed", "melee_damage",
	"energy_max", "energy_regen", "ability_power",
	"ability_charges", "energy_reserve", "energy_pickup", "energy_on_kill", "energy_recycle", "ability_saving", "ability_haste", "ability_overload"]

## Árbol general: {mejora: definición}.
static var upgrades: Dictionary = UpgradeConfig.UPGRADES.merged(AbilityConfig.test_upgrades())
## Habilidades: {habilidad: definición}. Se explican en AbilityConfig.
static var abilities: Dictionary = AbilityConfig.abilities()
## Mejoras de cada arma: {arma (id de WeaponRegistry): {mejora: definición}}.
## Se prepara la primera vez que se pide: los precios necesitan las armas ya cargadas.
static var weapon_upgrades := {}:
	get:
		if weapon_upgrades.is_empty():
			weapon_upgrades = WeaponPriceConfig.priced(WeaponUpgradeConfig.UPGRADES)
		return weapon_upgrades


static func upgrade(id: String) -> Dictionary:
	return upgrades.get(id, {})


static func ability(id: String) -> Dictionary:
	return abilities.get(id, {})


static func is_active(id: String) -> bool:
	return ability(id).get("kind", "") == "active"


static func is_passive(id: String) -> bool:
	return ability(id).get("kind", "") == "passive"


## Mejoras del árbol que mejoran una habilidad.
static func ability_upgrades(id: String) -> Dictionary:
	var out := {}
	for up in upgrades:
		if upgrades[up].get("ability", "") == id:
			out[up] = upgrades[up]
	return out


## Mejora del árbol que desbloquea una habilidad ("" si ninguna).
static func unlocker(id: String) -> String:
	for up in upgrades:
		if upgrades[up].get("unlocks", "") == id:
			return up
	return ""


static func weapon_upgrade(weapon: String, id: String) -> Dictionary:
	return weapon_upgrades.get(weapon, {}).get(id, {})


## Variables de un arma que cambian sus mejoras.
static func weapon_stats(weapon: String) -> Array:
	var out := []
	for def: Dictionary in weapon_upgrades.get(weapon, {}).values():
		if def.has("stat") and not def["stat"] in out:
			out.append(def["stat"])
	return out


## Nivel máximo: el que se indique o, si no, tantos como precios tenga.
static func max_level(def: Dictionary) -> int:
	return int(def.get("max_level", (def.get("prices", []) as Array).size()))


## Precio de pasar de `level` al siguiente. -1 si no hay siguiente.
static func price(def: Dictionary, level: int) -> int:
	var prices: Array = def.get("prices", [])
	return int(prices[level]) if level >= 0 and level < prices.size() else -1


## Requisitos de otras mejoras, como conexiones del árbol: [{"from": id, "level": nivel, "any": si basta
## con ella o con otra alternativa}, ...]. Salen de "requires", lo mismo que decide si se puede comprar.
static func links(id: String) -> Array:
	var req: Dictionary = upgrade(id).get("requires", {})
	var out := []
	for from: String in req.get("upgrades", {}):
		out.append({"from": from, "level": int(req["upgrades"][from]), "any": false})
	for option: Dictionary in req.get("any", []):
		for from: String in option:
			out.append({"from": from, "level": int(option[from]), "any": true})
	return out


## Aplica el tope de la estadística, sin dejarla nunca por debajo de su base.
static func limit(stat: String, base: float, value: float) -> float:
	var top: Dictionary = UpgradeConfig.LIMITS.get(stat, {})
	if top.has("max"):
		value = minf(value, float(top["max"]))
	if top.has("ratio"):
		value = minf(value, base * float(top["ratio"]))
	return maxf(value, base)


## Valor de una estadística con los niveles comprados aplicados sobre su valor de base.
static func apply(defs: Dictionary, levels: Dictionary, stat: String, base: float) -> float:
	var add := 0.0
	var mult := 1.0
	for id in levels:
		var def: Dictionary = defs.get(id, {})
		if def.get("stat", "") == stat:
			var level := mini(int(levels[id]), max_level(def))
			add += float(def.get("add", 0.0)) * level
			mult += float(def.get("mult", 0.0)) * level
	return (base + add) * mult
