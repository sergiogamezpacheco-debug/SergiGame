extends Node
## Progresión del jugador (autoload "Progression"). Único punto de entrada para los demás sistemas:
## enemigos, jefes, mapas, armas e interfaz la llaman; ella solo depende de Settings (guardado),
## ProgressionData (forma de los datos) y ProgressionCatalog (definiciones).
##
## Guardado: los datos viven en Settings.values["progression"], en el mismo archivo que la campaña.
## Los cambios importantes se escriben al final del fotograma. El Maná y la energía cambian muchas
## veces en combate y se agrupan: como mucho una escritura cada SAVE_DELAY segundos.
## No hay _process: nada se calcula por fotograma.

signal mana_changed(total: int, delta: int)
signal energy_changed(current: float, maximum: float)
signal upgrades_changed
signal abilities_changed
## Recompensa, secreto, coleccionable o modificación visual nuevos. kind: una de las claves de FOUND.
signal unlocked(kind: String, id: String)
## Se ha empezado una partida nueva: hay que volver a leerlo todo.
signal game_reset

const SAVE_DELAY := 2.0
const FOUND := ["rewards", "collectibles", "secrets", "visuals"]
## Progreso que guarda Settings y que también se borra al empezar una partida nueva.
const CAMPAIGN_KEYS := ["campaign_progress", "samurai_defeated", "guardian_defeated", "last_level",
	"best_wave_foundry", "best_wave_test", "best_wave_bestias"]

## Parte del Maná que se recupera al reiniciar (UpgradeConfig.REFUND_SHARE; las pruebas la cambian).
var refund_share := UpgradeConfig.REFUND_SHARE
var _data := {}
var _save_pending := false


## Los datos actuales. Si Settings ha cargado otros (al abrir el juego), se validan una vez.
func _d() -> Dictionary:
	var stored = Settings.values.get("progression")
	if not is_same(stored, _data):
		_data = ProgressionData.clean(stored if stored is Dictionary else {})
		Settings.values["progression"] = _data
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


## Borra todo el progreso (también campaña y jefes) y conserva la configuración, los controles y
## el equipamiento. Va en una sola escritura: no puede quedar mezclado con la partida anterior.
func new_game() -> void:
	_data = ProgressionData.blank()
	Settings.values["progression"] = _data
	for key in CAMPAIGN_KEYS:
		var value = Settings.DEFAULTS[key]
		Settings.values[key] = value.duplicate(true) if value is Dictionary else value
	Settings.save_settings()
	game_reset.emit()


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
	return minf(_d()["energy"], energy_max())


func energy_max() -> float:
	return stat("energy_max", _d()["energy_max"])


## Máximo de base, sin mejoras. Lo fijará la fase 4.
func set_energy_base(value: float) -> void:
	_d()["energy_max"] = maxf(value, 0.0)
	_set_energy(energy())


func add_energy(amount: float) -> void:
	if amount > 0.0:
		_set_energy(energy() + amount)


## Consume energía si hay suficiente. Devuelve false, sin tocar nada, si no llega.
func use_energy(amount: float) -> bool:
	if amount < 0.0 or energy() < amount:
		return false
	_set_energy(energy() - amount)
	return true


func _set_energy(value: float) -> void:
	_d()["energy"] = clampf(value, 0.0, energy_max())
	energy_changed.emit(energy(), energy_max())
	_save_soon()


# ------------------------------------------------------------------ mejoras y estadísticas

func upgrade_level(id: String) -> int:
	return _d()["upgrades"].get(id, 0)


## Fija el nivel de una mejora del catálogo (0 = quitarla), sin cobrar ni mirar requisitos.
## Para el jugador está buy_upgrade().
func set_upgrade_level(id: String, level: int) -> bool:
	return _set_level(_d()["upgrades"], ProgressionCatalog.upgrade(id), id, level)


## Lo que falta para desbloquear una mejora: lista vacía si se puede. Cada elemento es
## {"upgrades": {...}}, {"any": [...]}, {"boss": id} o {"secret": id}, para que la interfaz lo explique.
func missing_requirements(id: String) -> Array:
	var req: Dictionary = ProgressionCatalog.upgrade(id).get("requires", {})
	var out := []
	if req.has("upgrades") and not _has_levels(req["upgrades"]):
		out.append({"upgrades": req["upgrades"]})
	if req.has("any") and not (req["any"] as Array).any(_has_levels):
		out.append({"any": req["any"]})
	if req.has("boss") and not boss_defeated(req["boss"]):
		out.append({"boss": req["boss"]})
	if req.has("secret") and not has("secrets", req["secret"]):
		out.append({"secret": req["secret"]})
	return out


func _has_levels(levels: Dictionary) -> bool:
	for id in levels:
		if upgrade_level(id) < int(levels[id]):
			return false
	return true


## Estado de una mejora: "available", "no_mana", "locked" (faltan requisitos), "max" (al máximo),
## "not_ready" (preparada para otra fase) o "unknown".
func upgrade_state(id: String) -> String:
	var def := ProgressionCatalog.upgrade(id)
	if def.is_empty():
		return "unknown"
	if not def.get("ready", true):
		return "not_ready"
	var price := ProgressionCatalog.price(def, upgrade_level(id))
	if price < 0:
		return "max"
	if not missing_requirements(id).is_empty():
		return "locked"
	return "available" if mana() >= price else "no_mana"


## Compra el siguiente nivel. Devuelve false, sin tocar nada, si no se puede. El Maná y el nivel
## cambian en el mismo fotograma y se guardan juntos: un cierre no puede cobrar sin dar la mejora.
func buy_upgrade(id: String) -> bool:
	if upgrade_state(id) != "available":
		return false
	var price := ProgressionCatalog.price(ProgressionCatalog.upgrade(id), upgrade_level(id))
	var spent: Dictionary = _d()["upgrade_spent"]
	spent[id] = int(spent.get(id, 0)) + price
	_d()["upgrades"][id] = upgrade_level(id) + 1
	spend_mana(price)
	upgrades_changed.emit()
	return true


## Maná pagado por las mejoras que se tienen (lo que costaron, aunque luego cambien los precios).
func spent_on_upgrades() -> int:
	var total := 0
	for id in _d()["upgrade_spent"]:
		total += int(_d()["upgrade_spent"][id])
	return total


## Maná que devolvería reset_upgrades().
func upgrades_refund() -> int:
	return int(spent_on_upgrades() * clampf(refund_share, 0.0, 1.0))


## Lo que pasaría al reiniciar ahora, para explicarlo antes de confirmar: mejoras y niveles que se
## quitan, Maná gastado, recuperado y perdido, y estadísticas que cambian ({"stat", "now", "base"}).
func reset_summary() -> Dictionary:
	var out := {"upgrades": 0, "levels": 0, "spent": spent_on_upgrades(), "refund": upgrades_refund(), "stats": []}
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


## Quita todas las mejoras generales y devuelve solo la parte configurada del Maná.
func reset_upgrades() -> int:
	var refund := upgrades_refund()
	_d()["upgrades"].clear()
	_d()["upgrade_spent"].clear()
	_d()["mana"] += refund
	if refund > 0:
		mana_changed.emit(mana(), refund)
	upgrades_changed.emit()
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
	var all: Dictionary = _d()["weapon_upgrades"]
	if not all.has(weapon):
		all[weapon] = {}
	return _set_level(all[weapon], def, id, level)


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


## Estadística del jugador con sus mejoras y su tope (UpgradeConfig.LIMITS). "base" es el valor actual del juego, así que sin
## mejoras devuelve lo mismo. Consúltala al empezar y con upgrades_changed, no cada fotograma.
func stat(id: String, base: float) -> float:
	return ProgressionCatalog.limit(id, base, ProgressionCatalog.apply(ProgressionCatalog.upgrades, _d()["upgrades"], id, base))


## Lo mismo para una variable de un arma (daño, cadencia, recarga...).
func weapon_stat(weapon: String, id: String, base: float) -> float:
	return ProgressionCatalog.apply(ProgressionCatalog.weapon_upgrades.get(weapon, {}), weapon_levels(weapon), id, base)


# ------------------------------------------------------------------ habilidades

func has_ability(id: String) -> bool:
	return _d()["abilities"].has(id)


func unlock_ability(id: String) -> bool:
	if id == "" or has_ability(id):
		return false
	_d()["abilities"][id] = true
	abilities_changed.emit()
	_save_now()
	return true


## Las habilidades activas equipadas ("" = espacio libre).
func active_abilities() -> Array:
	return _d()["active_slots"].duplicate()


## Equipa una activa en un espacio ("" lo vacía). Si ya estaba en el otro, se mueve.
func equip_active(slot: int, id: String) -> bool:
	var slots: Array = _d()["active_slots"]
	if slot < 0 or slot >= slots.size() or (id != "" and not has_ability(id)):
		return false
	var other := slots.find(id)
	if id != "" and other >= 0:
		slots[other] = ""
	slots[slot] = id
	abilities_changed.emit()
	_save_now()
	return true


func passive_equipped(id: String) -> bool:
	return _d()["passives"].has(id)


func equip_passive(id: String, on: bool) -> bool:
	if not has_ability(id):
		return false
	if on:
		_d()["passives"][id] = true
	else:
		_d()["passives"].erase(id)
	abilities_changed.emit()
	_save_now()
	return true


# ------------------------------------------------------------------ recompensas y exploración

## ¿Se tiene ya? kind: "rewards", "collectibles", "secrets" o "visuals".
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


## Entrega una recompensa una sola vez por partida (jefe, secreto, encuentro...). contents:
## {"mana": cantidad, "collectibles": [ids], "visuals": [ids]}, todo opcional. La marca de
## "ya entregada" y el contenido se guardan juntos, así que un cierre no la duplica ni la pierde.
func claim_reward(id: String, contents := {}) -> bool:
	if not unlock("rewards", id):
		return false
	add_mana(int(contents.get("mana", 0)))
	for kind in ["collectibles", "visuals"]:
		for item in contents.get(kind, []):
			unlock(kind, item)
	return true


# ------------------------------------------------------------------ campaña (la guarda Settings)

func level_done(level_id: String) -> bool:
	return bool(Settings.get_value("campaign_progress").get(level_id, {}).get("done", false))


## Jefe vencido en la campaña: "samurai" o "guardian".
func boss_defeated(boss: String) -> bool:
	return bool(Settings.get_value(boss + "_defeated"))


func campaign_done() -> bool:
	return Campaign.LEVEL_ORDER.all(level_done)


## ¿Está ganada el arma en la campaña? Las que no dependen de un jefe lo están siempre.
func weapon_unlocked(id: String) -> bool:
	return WeaponRegistry.ALL.has(id) and not WeaponRegistry.locked(id)
