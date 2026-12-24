class_name ProgressionData
## Forma de los datos guardados de la progresión y su limpieza al cargar.
##
## AÑADIR UN DATO NUEVO: ponlo en blank() y en clean(). Las partidas antiguas lo reciben vacío.
## CAMBIAR LA FORMA DE UNO QUE YA EXISTE: sube FORMAT y convierte el dato antiguo en _migrate().
##
## La campaña (campaign_progress) y los jefes vencidos (armas desbloqueadas) NO están aquí:
## ya los guarda Settings, y Progression los lee de allí para no tener el mismo dato dos veces.

const FORMAT := 1
const ACTIVE_SLOTS := 2   # espacios de habilidades activas (documento maestro, punto 5)


static func blank() -> Dictionary:
	return {
		"format": FORMAT,
		"game_id": "%d-%d" % [int(Time.get_unix_time_from_system()), randi()],  # distinto en cada partida
		"mana": 0,
		"energy": 0.0,             # energía actual
		"energy_max": 0.0,         # máximo de base, sin mejoras. 0 = sin definir todavía (fase 4)
		"upgrades": {},            # árbol general: {mejora: nivel}
		"upgrade_spent": {},       # Maná pagado por cada mejora general, para devolver una parte
		"weapon_upgrades": {},     # {arma: {mejora: nivel}}
		"abilities": {},           # desbloqueadas: {habilidad: true}
		"active_slots": ["", ""],  # habilidades activas equipadas
		"passives": {},            # pasivas equipadas: {habilidad: true}
		"rewards": {},             # recompensas ya entregadas: {recompensa: true}
		"collectibles": {},
		"secrets": {},
		"visuals": {},             # modificaciones visuales desbloqueadas
	}


## Devuelve unos datos completos y válidos a partir de lo que hubiera guardado. Lo que falta o
## tiene un tipo equivocado vuelve a su valor vacío; las claves desconocidas se conservan (pueden
## ser de una versión más nueva del juego).
static func clean(raw: Dictionary) -> Dictionary:
	var out := blank()
	if raw.is_empty():
		return out
	raw = _migrate(raw.duplicate(true))
	for key in raw:
		if not out.has(key):
			out[key] = raw[key]
	out["format"] = maxi(_int(raw.get("format")), FORMAT)
	if raw.get("game_id") is String and raw["game_id"] != "":
		out["game_id"] = raw["game_id"]
	out["mana"] = _int(raw.get("mana"))
	out["energy"] = _float(raw.get("energy"))
	out["energy_max"] = _float(raw.get("energy_max"))
	out["upgrades"] = _levels(raw.get("upgrades"))
	out["upgrade_spent"] = _levels(raw.get("upgrade_spent"))
	if raw.get("weapon_upgrades") is Dictionary:
		for weapon in raw["weapon_upgrades"]:
			out["weapon_upgrades"][weapon] = _levels(raw["weapon_upgrades"][weapon])
	for key in ["abilities", "passives", "rewards", "collectibles", "secrets", "visuals"]:
		if raw.get(key) is Dictionary:
			for id in raw[key]:
				out[key][id] = true
	if raw.get("active_slots") is Array:
		for i in mini(ACTIVE_SLOTS, raw["active_slots"].size()):
			var id = raw["active_slots"][i]
			if id is String and out["abilities"].has(id) and not id in out["active_slots"]:
				out["active_slots"][i] = id
	for id in out["passives"].keys():
		if not out["abilities"].has(id):
			out["passives"].erase(id)
	return out


## Conversión de formatos antiguos, un paso por versión:
##   if int(d.get("format", 1)) < 2: (convertir)
static func _migrate(d: Dictionary) -> Dictionary:
	return d


static func _int(v) -> int:
	return maxi(int(v), 0) if v is int or v is float else 0


static func _float(v) -> float:
	return maxf(float(v), 0.0) if (v is int or v is float) and is_finite(v) else 0.0


static func _levels(v) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for id in v:
			if _int(v[id]) > 0:
				out[id] = _int(v[id])
	return out
