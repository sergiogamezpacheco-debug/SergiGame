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


## Fija el nivel de una mejora del catálogo (0 = quitarla). No cobra: la compra es de la fase 3.
func set_upgrade_level(id: String, level: int) -> bool:
	return _set_level(_d()["upgrades"], ProgressionCatalog.upgrade(id), id, level)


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
	if def.is_empty() or level < 0 or level > int(def["max_level"]):
		return false
	if level == 0:
		levels.erase(id)
	else:
		levels[id] = level
	upgrades_changed.emit()
	_save_now()
	return true


## Estadística del jugador con sus mejoras. "base" es el valor actual del juego, así que sin
## mejoras devuelve lo mismo. Consúltala al empezar y con upgrades_changed, no cada fotograma.
func stat(id: String, base: float) -> float:
	return ProgressionCatalog.apply(ProgressionCatalog.upgrades, _d()["upgrades"], id, base)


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


func campaign_done() -> bool:
	return Campaign.LEVEL_ORDER.all(level_done)


## ¿Está ganada el arma en la campaña? Las que no dependen de un jefe lo están siempre.
func weapon_unlocked(id: String) -> bool:
	return WeaponRegistry.ALL.has(id) and not WeaponRegistry.locked(id)
