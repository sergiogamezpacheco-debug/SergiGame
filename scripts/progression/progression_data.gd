class_name ProgressionData
## Forma de los datos guardados de la progresión y su limpieza al cargar.
##
## AÑADIR UN DATO NUEVO: ponlo en blank() y en clean(). Las partidas antiguas lo reciben vacío.
## CAMBIAR LA FORMA DE UNO QUE YA EXISTE: sube FORMAT y convierte el dato antiguo en _migrate().
##
## La campaña (campaign_progress) y los jefes vencidos (armas desbloqueadas) NO están aquí:
## ya los guarda Settings, y Progression los lee de allí para no tener el mismo dato dos veces.
## La energía tampoco: es de la partida en curso y cada nivel se empieza con ella llena.

const FORMAT := 2
## Parte del Maná gastado en las antiguas mejoras de armas (hasta la v0.51.0) que se devuelve al abrir la partida.
const WEAPON_REFUND := 1.0
const ACTIVE_SLOTS := 2   # espacios de habilidades activas (documento maestro, punto 5)


static func blank() -> Dictionary:
	return {
		"format": FORMAT,
		"game_id": "%d-%d" % [int(Time.get_unix_time_from_system()), randi()],  # distinto en cada partida
		"mana": 0,
		"upgrades": {},            # árbol general: {mejora: nivel}
		"upgrade_spent": {},       # Maná pagado por cada mejora general, para devolver una parte
		"abilities": {},           # conseguidas sin el árbol: {habilidad: true}. Las del árbol salen de "upgrades"
		"active_slots": ["", ""],  # habilidades activas equipadas
		"passives": {},            # pasivas equipadas: {habilidad: true}
		"rewards": {},             # recompensas ya entregadas: {recompensa: true}
		"collectibles": {},
		"items": {},               # objetos especiales
		"secrets": {},
		"visuals": {},             # modificaciones visuales desbloqueadas
		"visuals_on": {},          # modificación visual equipada en cada parte: {parte: id}
		"weapons": {},             # armas compradas en la tienda: {arma: Maná pagado}. 0 = ya se tenía antes de la tienda
		"accessories": {},         # accesorios comprados: {accesorio: Maná pagado}. 0 = ya se tenía antes de venderse
		"cosmetics": {},           # cosméticos comprados: {cosmético: Maná pagado}
		"cosmetics_on": {},        # cosmético puesto en cada arma: {arma: cosmético}
	}


## Lo de la tienda, que una partida nueva no borra.
const SHOP_KEYS := ["weapons", "accessories", "cosmetics", "cosmetics_on"]
## Armas que se podían usar sin comprarlas hasta la v0.49.0.
const BEFORE_SHOP := ["ak47", "m16"]
## Accesorios que se podían usar sin comprarlos hasta la v0.55.0.
const BEFORE_ACCESSORIES := ["punto_rojo", "holografica", "telescopica", "compensador", "silenciador", "canon_precision",
	"culata_ligera", "culata_tactica", "culata_pesada", "cargador_ampliado", "cargador_rapido", "vertical", "angular", "precision"]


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
	out["upgrades"] = _levels(raw.get("upgrades"))
	out["upgrade_spent"] = _levels(raw.get("upgrade_spent"))
	for key in ["abilities", "passives", "rewards", "collectibles", "items", "secrets", "visuals"]:
		if raw.get(key) is Dictionary:
			for id in raw[key]:
				out[key][id] = true
	if raw.get("visuals_on") is Dictionary:
		for part in raw["visuals_on"]:
			if raw["visuals_on"][part] is String:
				out["visuals_on"][part] = raw["visuals_on"][part]
	for key in ["weapons", "cosmetics", "accessories"]:
		if raw.get(key) is Dictionary:
			for id in raw[key]:
				out[key][str(id)] = _int(raw[key][id])
	if not raw.has("weapons"):   # partida anterior a la tienda: conserva lo que ya tenía
		for id: String in BEFORE_SHOP:
			out["weapons"][id] = 0
	if not raw.has("accessories"):   # anterior a la venta de accesorios: conserva los que ya podía poner
		for id: String in BEFORE_ACCESSORIES:
			out["accessories"][id] = 0
	if raw.get("cosmetics_on") is Dictionary:
		for target in raw["cosmetics_on"]:
			if raw["cosmetics_on"][target] is String:
				out["cosmetics_on"][str(target)] = raw["cosmetics_on"][target]
	if raw.get("active_slots") is Array:
		for i in mini(ACTIVE_SLOTS, raw["active_slots"].size()):
			var id = raw["active_slots"][i]
			if id is String and not id in out["active_slots"]:
				out["active_slots"][i] = id
	return out


## Conversión de formatos antiguos. Se puede repetir sin riesgo: lo convertido ya no está en los datos.
static func _migrate(d: Dictionary) -> Dictionary:
	# Formato 1: las armas tenían mejoras propias. Se quitan y su Maná vuelve al saldo, en la misma escritura.
	if d.get("weapon_spent") is Dictionary:
		var spent := 0
		for weapon in d["weapon_spent"]:
			for paid: int in _levels(d["weapon_spent"][weapon]).values():
				spent += paid
		d["mana"] = _int(d.get("mana")) + int(spent * WEAPON_REFUND)
	d.erase("weapon_spent")
	d.erase("weapon_upgrades")
	return d


static func _int(v) -> int:
	return maxi(int(v), 0) if v is int or v is float else 0


static func _levels(v) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for id in v:
			if _int(v[id]) > 0:
				out[id] = _int(v[id])
	return out
