extends Node
## Progresión del jugador (autoload "Progression"). Único punto de entrada para los demás sistemas:
## enemigos, jefes, mapas, armas e interfaz la llaman; ella solo depende de Settings (guardado),
## ProgressionData (forma de los datos) y ProgressionCatalog (definiciones).
##
## Guardado: los datos viven en Settings.values["progression"], en el mismo archivo que la campaña.
## Los cambios importantes se escriben al final del fotograma. El Maná cambia muchas veces en
## combate y se agrupa: como mucho una escritura cada SAVE_DELAY segundos.
## No hay _process: nada se calcula por fotograma.

signal mana_changed(total: int, delta: int)
signal energy_changed(current: float, maximum: float)
signal upgrades_changed
signal abilities_changed
## Se ha equipado o quitado una modificación visual del robot.
signal visuals_changed
## Recompensa, secreto, coleccionable o modificación visual nuevos. kind: una de las claves de FOUND.
signal unlocked(kind: String, id: String)
## Para avisar al jugador: jefe vencido por primera vez o secreto descubierto, y qué ha ganado.
signal reward_granted(title: String, subject: String, lines: PackedStringArray)
## Se ha comprado algo en la tienda o se ha puesto o quitado un cosmético.
signal shop_changed
## Se ha empezado una partida nueva: hay que volver a leerlo todo.
signal game_reset

const SAVE_DELAY := 2.0
const FOUND := ["rewards", "collectibles", "items", "secrets", "visuals"]
## Progreso que guarda Settings y que también se borra al empezar una partida nueva.
const CAMPAIGN_KEYS := ["campaign_progress", "samurai_defeated", "guardian_defeated", "grandullon_defeated", "ronin_defeated", "kept_weapons", "boss_fights", "last_level",
	"best_wave_foundry", "best_wave_test", "best_wave_bestias"]

## Parte del Maná que se recupera al reiniciar (UpgradeConfig.REFUND_SHARE; las pruebas la cambian).
var refund_share := UpgradeConfig.REFUND_SHARE
## Tope de pasivas equipadas (las pruebas lo cambian).
var passive_limit := AbilityConfig.PASSIVE_LIMIT
## Con una partida en marcha no se cambia el equipamiento de habilidades. Lo pone AbilityRunner.
var loadout_locked := false
var _data := {}
var _energy := 0.0
var _energy_max := -1.0    # -1 = hay que volver a calcularla
var _boosts := {}          # efectos temporales: {habilidad: {"stat", "mode", "power"}}
var _save_pending := false


func _ready() -> void:
	# La primera conexión: quien escuche después ya encuentra el máximo al día.
	for s: Signal in [upgrades_changed, abilities_changed, game_reset]:
		s.connect(_forget_energy_max)


## Los datos actuales. Si Settings ha cargado otros (al abrir el juego), se validan una vez.
func _d() -> Dictionary:
	var stored = Settings.values.get("progression")
	if not is_same(stored, _data):
		_data = ProgressionData.clean(stored if stored is Dictionary else {})
		Settings.values["progression"] = _data
		_forget_energy_max()
	return _data


func _save_now() -> void:
	Settings.request_save()


func _save_soon() -> void:
	if _save_pending:
		return
	_save_pending = true
	await get_tree().create_timer(SAVE_DELAY).timeout
	_save_pending = false
	Settings.request_save()


## Borra todo el progreso (también campaña y jefes) y conserva la configuración, los controles, el
## equipamiento y las compras de la tienda. Va en una sola escritura: no puede quedar mezclado con la partida anterior.
func new_game() -> void:
	var bought := {}
	for key: String in ProgressionData.SHOP_KEYS:
		bought[key] = _d()[key]
	_data = ProgressionData.blank().merged(bought, true)
	Settings.values["progression"] = _data
	for key in CAMPAIGN_KEYS:
		var value = Settings.DEFAULTS[key]
		Settings.values[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	Settings.save_settings()
	game_reset.emit()


## ¿Hay algo que se perdería con new_game()?
func has_progress() -> bool:
	var blank := ProgressionData.blank()
	for key: String in blank:
		if not key in ["format", "game_id"] + ProgressionData.SHOP_KEYS and _d()[key] != blank[key]:
			return true
	for key in CAMPAIGN_KEYS:
		if key != "last_level" and Settings.get_value(key) != Settings.DEFAULTS[key]:
			return true
	return false


func game_id() -> String:
	return _d()["game_id"]


# ------------------------------------------------------------------ Maná

func mana() -> int:
	return _d()["mana"]


func add_mana(amount: int) -> void:
	if amount <= 0:
		return
	_d()["mana"] += amount
	mana_changed.emit(mana(), amount)
	_save_soon()


## Gasta Maná si hay suficiente. Devuelve false, sin tocar nada, si no llega.
func spend_mana(amount: int) -> bool:
	if amount < 0 or mana() < amount:
		return false
	_d()["mana"] -= amount
	mana_changed.emit(mana(), -amount)
	_save_now()
	return true


# ------------------------------------------------------------------ energía de combate

func energy() -> float:
	return minf(_energy, energy_max())


## Se calcula solo cuando cambian las mejoras o las habilidades: se consulta en cada fotograma.
func energy_max() -> float:
	_d()
	if _energy_max < 0.0:
		_energy_max = stat("energy_max", AbilityConfig.ENERGY_MAX)
	return _energy_max


func _forget_energy_max() -> void:
	_energy_max = -1.0


## Energía con la que se empieza un nivel.
func refill_energy() -> void:
	_set_energy(energy_max() * AbilityConfig.ENERGY_START)


func add_energy(amount: float) -> void:
	if amount > 0.0 and energy() < energy_max():
		_set_energy(energy() + amount)


## Consume energía si hay suficiente. Devuelve false, sin tocar nada, si no llega.
func use_energy(amount: float) -> bool:
	if amount < 0.0 or energy() < amount:
		return false
	_set_energy(energy() - amount)
	return true


func _set_energy(value: float) -> void:
	_energy = clampf(value, 0.0, energy_max())
	energy_changed.emit(_energy, energy_max())


# ------------------------------------------------------------------ mejoras y estadísticas

## Niveles comprados del árbol general (copia).
func upgrade_levels() -> Dictionary:
	return (_d()["upgrades"] as Dictionary).duplicate()


func upgrade_level(id: String) -> int:
	return _d()["upgrades"].get(id, 0)


## Fija el nivel de una mejora del catálogo (0 = quitarla), sin cobrar ni mirar requisitos.
## Para el jugador está buy_upgrade().
func set_upgrade_level(id: String, level: int) -> bool:
	return _set_level(_d()["upgrades"], ProgressionCatalog.upgrade(id), id, level)


## Lo que falta para desbloquear una mejora: lista vacía si se puede. Cada elemento es
## {"upgrades": {...}}, {"any": [...]}, {"boss": id} o {"secret": id}, para que la interfaz lo explique.
func missing_requirements(id: String) -> Array:
	return _missing(ProgressionCatalog.upgrade(id), _d()["upgrades"])


## `levels`: niveles de las mejoras del mismo árbol (el general o el de un arma).
func _missing(def: Dictionary, levels: Dictionary) -> Array:
	var req: Dictionary = def.get("requires", {})
	var out := []
	if req.has("upgrades") and not _has_levels(req["upgrades"], levels):
		out.append({"upgrades": req["upgrades"]})
	if req.has("any") and not (req["any"] as Array).any(_has_levels.bind(levels)):
		out.append({"any": req["any"]})
	if req.has("weapon_level") and _total(levels) + 1 < int(req["weapon_level"]):
		out.append({"weapon_level": req["weapon_level"]})
	if req.has("boss") and not boss_defeated(req["boss"]):
		out.append({"boss": req["boss"]})
	if req.has("secret") and not has("secrets", req["secret"]):
		out.append({"secret": req["secret"]})
	return out


func _has_levels(need: Dictionary, levels: Dictionary) -> bool:
	for id in need:
		if int(levels.get(id, 0)) < int(need[id]):
			return false
	return true


func _total(levels: Dictionary) -> int:
	var sum := 0
	for id in levels:
		sum += int(levels[id])
	return sum


## Estado de una mejora: "available", "no_mana", "locked" (faltan requisitos), "max" (al máximo),
## "not_ready" (preparada para otra fase) o "unknown".
func upgrade_state(id: String) -> String:
	return _state(ProgressionCatalog.upgrade(id), id, _d()["upgrades"])


func _state(def: Dictionary, id: String, levels: Dictionary) -> String:
	if def.is_empty():
		return "unknown"
	if not def.get("ready", true):
		return "not_ready"
	var price := ProgressionCatalog.price(def, levels.get(id, 0))
	if price < 0:
		return "max"
	if not _missing(def, levels).is_empty():
		return "locked"
	return "available" if mana() >= price else "no_mana"


## Compra el siguiente nivel. Devuelve false, sin tocar nada, si no se puede. El Maná y el nivel
## cambian en el mismo fotograma y se guardan juntos: un cierre no puede cobrar sin dar la mejora.
func buy_upgrade(id: String) -> bool:
	return _buy(ProgressionCatalog.upgrade(id), id, _d()["upgrades"], _d()["upgrade_spent"])


func _buy(def: Dictionary, id: String, levels: Dictionary, spent: Dictionary) -> bool:
	if _state(def, id, levels) != "available":
		return false
	var level := int(levels.get(id, 0))
	var price := ProgressionCatalog.price(def, level)
	spent[id] = int(spent.get(id, 0)) + price
	levels[id] = level + 1
	spend_mana(price)
	upgrades_changed.emit()
	return true


## Maná pagado por las mejoras que se tienen (lo que costaron, aunque luego cambien los precios).
func spent_on_upgrades() -> int:
	return _total(_d()["upgrade_spent"])


## Maná que devolvería reset_upgrades().
func upgrades_refund() -> int:
	return int(spent_on_upgrades() * clampf(refund_share, 0.0, 1.0))


## Lo que pasaría al reiniciar ahora, para explicarlo antes de confirmar: mejoras, niveles y habilidades que se
## quitan, Maná gastado, recuperado y perdido, y estadísticas que cambian ({"stat", "now", "base"}).
func reset_summary() -> Dictionary:
	var out := {"upgrades": 0, "levels": 0, "abilities": _tree_abilities().size(), "spent": spent_on_upgrades(), "refund": upgrades_refund(), "stats": []}
	out["lost"] = out["spent"] - out["refund"]
	for id in _d()["upgrades"]:
		out["upgrades"] += 1
		out["levels"] += upgrade_level(id)
	for id: String in UpgradeConfig.STAT_INFO:
		var base: float = UpgradeConfig.STAT_INFO[id]["base"]
		var now := stat(id, base)
		if not is_equal_approx(now, base):
			out["stats"].append({"stat": id, "now": now, "base": base})
	return out


## Habilidades que se tienen solo por una mejora del árbol: se pierden al reiniciarlo.
func _tree_abilities() -> Array:
	return ProgressionCatalog.abilities.keys().filter(func(id: String) -> bool:
		return has_ability(id) and not _d()["abilities"].has(id))


## Quita todas las mejoras generales y devuelve solo la parte configurada del Maná.
func reset_upgrades() -> int:
	var refund := upgrades_refund()
	for id in _tree_abilities():
		_d()["passives"].erase(id)
		var slot := (_d()["active_slots"] as Array).find(id)
		if slot >= 0:
			_d()["active_slots"][slot] = ""
	_d()["upgrades"].clear()
	_d()["upgrade_spent"].clear()
	_d()["mana"] += refund
	if refund > 0:
		mana_changed.emit(mana(), refund)
	upgrades_changed.emit()
	abilities_changed.emit()
	_save_now()
	return refund


## Cuánto han avanzado las mejoras de una parte del robot (UpgradeConfig.VISUAL_PARTS), de 0 a 1.
## Lo usará la personalización visual, junto con upgrades_changed, para elegir el aspecto.
func visual_progress(part: String) -> float:
	var got := 0
	var most := 0
	for id in ProgressionCatalog.upgrades:
		var def := ProgressionCatalog.upgrade(id)
		if def.get("visual", "") == part and def.get("ready", true):
			got += upgrade_level(id)
			most += ProgressionCatalog.max_level(def)
	return float(got) / most if most > 0 else 0.0


## Mejoras que se reflejan en una parte del robot, con su nivel: {id: nivel}. Para que un cambio visual
## concreto pueda depender de una mejora concreta, y no solo del avance total de la parte.
func visual_levels(part: String) -> Dictionary:
	var out := {}
	for id: String in ProgressionCatalog.upgrades:
		if ProgressionCatalog.upgrade(id).get("visual", "") == part:
			out[id] = upgrade_level(id)
	return out


func weapon_upgrade_level(weapon: String, id: String) -> int:
	return weapon_levels(weapon).get(id, 0)


func weapon_levels(weapon: String) -> Dictionary:
	return _d()["weapon_upgrades"].get(weapon, {})


func set_weapon_upgrade_level(weapon: String, id: String, level: int) -> bool:
	var def := ProgressionCatalog.weapon_upgrade(weapon, id)
	if def.is_empty():
		return false
	return _set_level(_of_weapon("weapon_upgrades", weapon), def, id, level)


## Los datos guardados de un arma, creados si aún no los tenía.
func _of_weapon(key: String, weapon: String) -> Dictionary:
	var all: Dictionary = _d()[key]
	if not all.has(weapon):
		all[weapon] = {}
	return all[weapon]


## Igual que missing_requirements(), con las mejoras de un arma. Añade {"weapon_level": nivel}.
func missing_weapon_requirements(weapon: String, id: String) -> Array:
	return _missing(ProgressionCatalog.weapon_upgrade(weapon, id), weapon_levels(weapon))


## Igual que upgrade_state(), con las mejoras de un arma.
func weapon_upgrade_state(weapon: String, id: String) -> String:
	return _state(ProgressionCatalog.weapon_upgrade(weapon, id), id, weapon_levels(weapon))


func buy_weapon_upgrade(weapon: String, id: String) -> bool:
	if ProgressionCatalog.weapon_upgrade(weapon, id).is_empty():
		return false
	return _buy(ProgressionCatalog.weapon_upgrade(weapon, id), id, _of_weapon("weapon_upgrades", weapon), _of_weapon("weapon_spent", weapon))


## Nivel de un arma: 1 sin mejoras, más uno por cada nivel comprado.
func weapon_level(weapon: String) -> int:
	return 1 + _total(weapon_levels(weapon))


func weapon_max_level(weapon: String) -> int:
	var level := 1
	for def: Dictionary in ProgressionCatalog.weapon_upgrades.get(weapon, {}).values():
		level += ProgressionCatalog.max_level(def)
	return level


## Parte de las mejoras de un arma que se tiene, de 0 a 1. De aquí sale su aspecto.
func weapon_progress(weapon: String) -> float:
	var most := weapon_max_level(weapon) - 1
	return clampf(float(weapon_level(weapon) - 1) / most, 0.0, 1.0) if most > 0 else 0.0


## Maná pagado por las mejoras de un arma.
func spent_on_weapon(weapon: String) -> int:
	return _total(_d()["weapon_spent"].get(weapon, {}))


func _set_level(levels: Dictionary, def: Dictionary, id: String, level: int) -> bool:
	if def.is_empty() or level < 0 or level > ProgressionCatalog.max_level(def):
		return false
	if level == 0:
		levels.erase(id)
	else:
		levels[id] = level
	upgrades_changed.emit()
	_save_now()
	return true


## Estadística del jugador con sus mejoras, sus pasivas y su tope (UpgradeConfig.LIMITS). "base" es el valor actual del juego, así que sin
## mejoras devuelve lo mismo. Consúltala al empezar y con upgrades_changed, no cada fotograma.
## Con `levels` se consulta cómo quedaría con otros niveles, para comparar antes de comprar.
func stat(id: String, base: float, levels: Dictionary = _d()["upgrades"]) -> float:
	var value := ProgressionCatalog.apply(ProgressionCatalog.upgrades, levels, id, base)
	for p: String in ProgressionCatalog.abilities:
		var def := ProgressionCatalog.ability(p)
		if def.get("stat", "") == id and passive_working(p):
			value += ability_value(p, "power") * (base if def.get("mode", "add") == "mult" else 1.0)
	value = ProgressionCatalog.limit(id, base, value)
	for b: Dictionary in _boosts.values():
		if b["stat"] == id:
			value += b["power"] * (base if b["mode"] == "mult" else 1.0)
	return value


## Lo mismo para una variable de un arma (daño, cadencia, recarga...). Con `levels` se consulta cómo
## quedaría con otros niveles, para comparar antes de comprar.
func weapon_stat(weapon: String, id: String, base: float, levels := weapon_levels(weapon)) -> float:
	return WeaponUpgradeConfig.bound(base, ProgressionCatalog.apply(ProgressionCatalog.weapon_upgrades.get(weapon, {}), levels, id, base))


# ------------------------------------------------------------------ habilidades

## Se tiene si la desbloquea una mejora comprada o si se ha conseguido de otra forma (unlock_ability).
func has_ability(id: String) -> bool:
	if _d()["abilities"].has(id):
		return true
	var up := ProgressionCatalog.unlocker(id)
	return up != "" and upgrade_level(up) > 0


## Para las que no vienen del árbol (recompensas).
func unlock_ability(id: String) -> bool:
	if id == "" or has_ability(id):
		return false
	_d()["abilities"][id] = true
	_abilities_changed()
	return true


## Nivel de una habilidad: 1 al tenerla, más uno por cada nivel de sus mejoras. 0 = bloqueada.
func ability_level(id: String) -> int:
	if not has_ability(id):
		return 0
	var level := 1
	for up in ProgressionCatalog.ability_upgrades(id):
		level += upgrade_level(up)
	return level


func ability_max_level(id: String) -> int:
	var level := 1
	var ups := ProgressionCatalog.ability_upgrades(id)
	for up in ups:
		level += ProgressionCatalog.max_level(ups[up])
	return level


## Valor de un campo de una habilidad ("power", "cost", "cooldown", "duration", "radius") con sus mejoras,
## sin pasar de AbilityConfig.BOUNDS. Potencia, ahorro y espera generales (rama Energía) cuentan en las activas.
func ability_value(id: String, field: String, levels: Dictionary = _d()["upgrades"]) -> float:
	var base := float(ProgressionCatalog.ability(id).get(field, 0.0))
	var value := ProgressionCatalog.apply(ProgressionCatalog.ability_upgrades(id), levels, field, base)
	if ProgressionCatalog.is_active(id):
		match field:
			"power": value *= stat("ability_power", 1.0, levels)
			"cost": value *= 1.0 - stat("ability_saving", 0.0, levels)
			"cooldown": value *= 1.0 - stat("ability_haste", 0.0, levels)
	return AbilityConfig.bound(field, base, value)


## Las habilidades activas equipadas ("" = espacio libre).
func active_abilities() -> Array:
	return (_d()["active_slots"] as Array).map(func(id: String) -> String:
		return id if ProgressionCatalog.is_active(id) and has_ability(id) else "")


## Equipa una activa en un espacio ("" lo vacía). Si ya estaba en el otro, se mueve.
## Durante una partida no se puede cambiar (loadout_locked).
func equip_active(slot: int, id: String) -> bool:
	var slots := active_abilities()
	if loadout_locked or slot < 0 or slot >= slots.size():
		return false
	if id != "" and not (ProgressionCatalog.is_active(id) and has_ability(id)):
		return false
	var other := slots.find(id)
	if id != "" and other >= 0:
		slots[other] = ""
	slots[slot] = id
	_d()["active_slots"] = slots
	_abilities_changed()
	return true


func passive_equipped(id: String) -> bool:
	return _d()["passives"].has(id) and has_ability(id)


func equip_passive(id: String, on: bool) -> bool:
	if loadout_locked or not ProgressionCatalog.is_passive(id) or not has_ability(id):
		return false
	if on and not passive_equipped(id) and passives_full():
		return false
	if on:
		_d()["passives"][id] = true
	else:
		_d()["passives"].erase(id)
	_abilities_changed()
	return true


## ¿Se ha llegado al tope de pasivas equipadas? (AbilityConfig.PASSIVE_LIMIT, 0 = sin tope)
func passives_full() -> bool:
	return passive_limit > 0 and _d()["passives"].keys().filter(passive_equipped).size() >= passive_limit


## ¿Está haciendo efecto? Las permanentes, desde que se tienen; las demás, si están equipadas.
func passive_working(id: String) -> bool:
	if not ProgressionCatalog.is_passive(id):
		return false
	return has_ability(id) if ProgressionCatalog.ability(id).get("permanent", false) else passive_equipped(id)


## Efecto temporal de una habilidad sobre una estadística. Va por encima del tope de las mejoras, para
## que se note siempre; lo limita su propia potencia.
func set_boost(id: String, stat_id: String, mode: String, power: float) -> void:
	_boosts[id] = {"stat": stat_id, "mode": mode, "power": power}
	upgrades_changed.emit()


func clear_boost(id: String) -> void:
	if _boosts.erase(id):
		upgrades_changed.emit()


func _abilities_changed() -> void:
	abilities_changed.emit()
	_save_now()


# ------------------------------------------------------------------ recompensas y exploración

## ¿Se tiene ya? kind: una de las claves de FOUND.
func has(kind: String, id: String) -> bool:
	return kind in FOUND and _d()[kind].has(id)


## Todo lo conseguido de un tipo, para la interfaz.
func list(kind: String) -> Array:
	return _d()[kind].keys() if kind in FOUND else []


## Registra algo por primera vez. Devuelve false si ya se tenía.
func unlock(kind: String, id: String) -> bool:
	if not kind in FOUND or id == "" or has(kind, id):
		return false
	_d()[kind][id] = true
	unlocked.emit(kind, id)
	_save_now()
	return true


## Modificación visual equipada en una parte del robot (UpgradeConfig.VISUAL_PARTS), "" si ninguna.
func equipped_visual(part: String) -> String:
	var id: String = _d()["visuals_on"].get(part, "")
	return id if has("visuals", id) and RewardConfig.VISUALS.get(id, {}).get("part", "") == part else ""


## Equipa una modificación desbloqueada en su parte ("" la quita). Solo guarda la elección.
func equip_visual(part: String, id: String) -> bool:
	if not part in UpgradeConfig.VISUAL_PARTS:
		return false
	if id == "":
		_d()["visuals_on"].erase(part)
	elif has("visuals", id) and RewardConfig.VISUALS.get(id, {}).get("part", "") == part:
		_d()["visuals_on"][part] = id
	else:
		return false
	visuals_changed.emit()
	_save_now()
	return true


# ------------------------------------------------------------------ tienda

## ¿Se ha comprado? kind: "weapons" o "cosmetics".
func bought(kind: String, id: String) -> bool:
	return kind in ["weapons", "cosmetics"] and _d()[kind].has(id)


## Maná que se pagó por un artículo (0 si no se compró o ya se tenía antes de existir la tienda).
func paid(kind: String, id: String) -> int:
	return int(_d()[kind].get(id, 0)) if bought(kind, id) else 0


## ¿Se tiene ya, comprado o no? (un arma puede ser de serie o haberse ganado a un jefe)
func item_owned(kind: String, id: String) -> bool:
	return weapon_unlocked(id) if kind == "weapons" else bought(kind, id)


## Estado de un artículo: "owned", "available", "no_mana" o "not_sold".
func item_state(kind: String, id: String) -> String:
	if item_owned(kind, id):
		return "owned"
	var price := ShopConfig.price(kind, id)
	if price < 0:
		return "not_sold"
	return "available" if mana() >= price else "no_mana"


## Compra un artículo. Devuelve false, sin tocar nada, si ya se tiene, no se vende o no llega el Maná. El
## cobro y el artículo van en la misma escritura, que se hace ya: un cierre no cobra sin darlo.
func buy_item(kind: String, id: String) -> bool:
	if item_state(kind, id) != "available":
		return false
	var price := ShopConfig.price(kind, id)
	_d()[kind][id] = price
	spend_mana(price)
	Settings.save_settings()
	shop_changed.emit()
	return true


## Maná gastado en la tienda.
func spent_in_shop() -> int:
	return _total(_d()["weapons"]) + _total(_d()["cosmetics"])


## Cosmético puesto en un arma ("" si ninguno).
func cosmetic_on(target: String) -> String:
	var id: String = _d()["cosmetics_on"].get(target, "")
	return id if bought("cosmetics", id) and ShopConfig.cosmetic(id).get("target", "") == target else ""


## Pone un cosmético comprado en su arma ("" lo quita).
func equip_cosmetic(target: String, id: String) -> bool:
	if id == "":
		_d()["cosmetics_on"].erase(target)
	elif bought("cosmetics", id) and ShopConfig.cosmetic(id).get("target", "") == target:
		_d()["cosmetics_on"][target] = id
	else:
		return false
	_save_now()
	shop_changed.emit()
	return true


# ------------------------------------------------------------------ jefes y secretos

## Entrega una recompensa una sola vez por partida (jefe, secreto, encuentro...). contents:
## {"mana": cantidad, "collectibles": [ids], "items": [ids], "visuals": [ids]}, todo opcional. La marca de
## "ya entregada" y el contenido se guardan juntos, así que un cierre no la duplica ni la pierde.
func claim_reward(id: String, contents := {}) -> bool:
	if not unlock("rewards", id):
		return false
	add_mana(int(contents.get("mana", 0)))
	for kind in ["collectibles", "items", "visuals"]:
		for item in contents.get(kind, []):
			unlock(kind, item)
	return true


## Descubre un secreto de RewardConfig y entrega lo que da. Solo la primera vez por partida.
func discover_secret(id: String) -> bool:
	var def := RewardConfig.secret(id)
	if def.is_empty() or not unlock("secrets", id):
		return false
	claim_reward("secreto/" + id, def["reward"])
	reward_granted.emit("SECRETO DESCUBIERTO", _capital(def["name"]), RewardConfig.describe(def["reward"]))
	return true


## Un jefe ha muerto. Solo cuenta en la campaña: las zonas de pruebas no dan nada. La primera vez
## registra la derrota (que desbloquea su arma) y entrega lo demás, todo en la misma escritura,
## que se hace ya. Devuelve true si acaba de desbloquear su arma.
func defeat_boss(boss: String) -> bool:
	if not RewardConfig.bosses.has(boss) or not WeaponRegistry.in_campaign():
		return false
	var def: Dictionary = RewardConfig.bosses[boss]
	var reward: Dictionary = def.get("reward", {})
	var weapon: String = def.get("weapon", "")
	var new_weapon := weapon != "" and not weapon_unlocked(weapon)
	Settings.set_value(boss + "_defeated", true)
	# La marca es aparte de la derrota: quien lo venció antes de existir estas recompensas las gana al repetirlo.
	var claimed := claim_reward("jefe/" + boss, reward)
	Settings.save_settings()
	var lines := RewardConfig.describe(reward) if claimed else PackedStringArray()
	if new_weapon:
		lines.insert(0, "Arma desbloqueada: %s" % WeaponRegistry.create(weapon).display_name)
	if not lines.is_empty():
		reward_granted.emit("JEFE DERROTADO", def["name"], lines)
	return new_weapon


func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## Todo lo que se puede conseguir y lo que ya se tiene, para el menú de colección (fase 7):
## {"bosses" | "weapons" | "collectibles" | "items" | "secrets" | "visuals": {id: ¿se tiene?}}.
func collection() -> Dictionary:
	var out := {"bosses": {}, "weapons": {}, "collectibles": {}, "items": {}, "secrets": {}, "visuals": {}}
	for id: String in RewardConfig.bosses:
		if not RewardConfig.bosses[id].get("pending", false):
			out["bosses"][id] = boss_defeated(id)
	for id: String in WeaponRegistry.ids():
		out["weapons"][id] = weapon_unlocked(id)
	for level: String in RewardConfig.secrets:
		for def: Dictionary in RewardConfig.secrets[level]:
			out["secrets"][def["id"]] = has("secrets", def["id"])
	var names := {"collectibles": RewardConfig.COLLECTIBLES, "items": RewardConfig.ITEMS, "visuals": RewardConfig.VISUALS}
	for kind: String in names:
		for id: String in names[kind]:
			out[kind][id] = has(kind, id)
	return out


# ------------------------------------------------------------------ campaña (la guarda Settings)

func level_done(level_id: String) -> bool:
	return bool(Settings.get_value("campaign_progress").get(level_id, {}).get("done", false))


## Jefe vencido en la campaña: un id de RewardConfig.bosses.
func boss_defeated(boss: String) -> bool:
	return bool(Settings.get_value(boss + "_defeated"))


func campaign_done() -> bool:
	return Campaign.LEVEL_ORDER.all(level_done)


## ¿Se tiene el arma? De serie, ganada a su jefe o comprada en la tienda.
func weapon_unlocked(id: String) -> bool:
	return WeaponRegistry.ALL.has(id) and not WeaponRegistry.locked(id) and not WeaponRegistry.unbought(id)
