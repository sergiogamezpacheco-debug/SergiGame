class_name FieldKit
extends RefCounted
## Lo que lleva encima UN jugador en el modo Zombis: la munición de cada arma, los botiquines y las chapas de refuerzo.
## Cada jugador tiene el suyo y no se comparte. Nada de esto se guarda ni toca la campaña: vive lo que dura la partida.

signal changed

const META := "field_kit"
## Objetos médicos: {id: [variable, máximo]}. Un hueco del HUD para cada uno.
const MEDICAL := {"medkit": ["medkits", SupplyConfig.MEDKITS_MAX], "pills": ["pills", SupplyConfig.PILLS_MAX], "adrenaline": ["adrenaline", SupplyConfig.ADRENALINE_MAX]}

var key := "player1"
var weapons: Array[Weapon] = []
var medkits := 0
var pills := 0
var adrenaline := 0
var plates := 0


## El de un jugador (null si no está en el modo Zombis).
static func of(player: Node) -> FieldKit:
	return player.get_meta(META) if player and player.has_meta(META) else null


## `limited`: con la munición contada del modo Zombis. En la campaña solo se llevan los objetos médicos.
func setup(p_key: String, p_weapons: Array[Weapon], player: Node = null, p_limited := true) -> void:
	limited = p_limited
	key = p_key
	weapons = p_weapons
	if player:
		player.set_meta(META, self)
	if limited:
		for w in weapons:
			AmmoConfig.limit(w)


var limited := true


## Lo del principio de la partida, o todo lleno (herramienta de pruebas).
func reset(full := false) -> void:
	medkits = SupplyConfig.MEDKITS_MAX if full else SupplyConfig.MEDKITS_START
	pills = SupplyConfig.PILLS_MAX if full else SupplyConfig.PILLS_START
	adrenaline = SupplyConfig.ADRENALINE_MAX if full else SupplyConfig.ADRENALINE_START
	plates = SupplyConfig.PLATES_MAX if full else SupplyConfig.PLATES_START
	if not limited:
		changed.emit()
		return
	for w in weapons:
		w.refill()
		var c := AmmoConfig.of(w.id)
		if not full and not c.is_empty():
			if w.mag_size > 0:
				w.reserve = int(c["start"])
			else:
				w.stock = int(c["start"])
	changed.emit()


# ------------------------------------------------------------------ munición

static func spare(w: Weapon) -> int:
	return w.stock if w.stock_max >= 0 else w.reserve


static func spare_max(w: Weapon) -> int:
	return w.stock_max if w.stock_max >= 0 else w.reserve_max


## La que más necesita un paquete de ese tipo ("" = cualquiera): la que tiene menos en proporción. null si no cabe en ninguna.
func neediest(type: String) -> Weapon:
	var best: Weapon = null
	var least := 1.0
	for w in weapons:
		var t := AmmoConfig.type_of(w.id)
		if t == "" or (type != "" and t != type):
			continue
		var k := float(spare(w)) / maxi(spare_max(w), 1)
		if k < least:
			least = k
			best = w
	return best


## Tipos que le sirven, el más escaso primero.
func types() -> Array[String]:
	var need := {}
	for w in weapons:
		var t := AmmoConfig.type_of(w.id)
		if t != "":
			need[t] = minf(need.get(t, 1.0), float(spare(w)) / maxi(spare_max(w), 1))
	var out: Array[String] = []
	out.assign(need.keys())
	out.sort_custom(func(a: String, b: String) -> bool: return need[a] < need[b])
	return out


## Queda poca: menos de AmmoConfig.LOW de lo que llevaba al empezar.
static func is_low(w: Weapon) -> bool:
	var c := AmmoConfig.of(w.id)
	return not c.is_empty() and w.is_limited() and w.rounds_left() < (int(c["start"]) + w.mag_size) * AmmoConfig.LOW


# ------------------------------------------------------------------ recoger y gastar

## Unidades de ese lote que le caben (de la munición basta saber si cabe alguna).
func room(lot: Dictionary) -> int:
	if MEDICAL.has(lot["id"]):
		return maxi(int(MEDICAL[lot["id"]][1]) - carried(lot["id"]), 0)
	match String(lot["id"]):
		"ammo": return 99 if neediest(lot["type"]) else 0
		"plates": return SupplyConfig.PLATES_MAX - plates
	return 0


## Recibe UNA unidad. Solo lo llama SharedLoot.take().
func receive(lot: Dictionary) -> void:
	if MEDICAL.has(lot["id"]):
		_add(lot["id"], 1)
	match String(lot["id"]):
		"ammo":
			var w := neediest(lot["type"])
			var n := int(AmmoConfig.of(w.id)["pack"])
			if w.stock_max >= 0:
				w.stock = mini(w.stock + n, w.stock_max)
			else:
				w.reserve = mini(w.reserve + n, w.reserve_max)
		"plates": plates += 1
	changed.emit()


## Cuántos lleva de un objeto médico.
func carried(id: String) -> int:
	return int(get(MEDICAL[id][0])) if MEDICAL.has(id) else 0


func _add(id: String, n: int) -> void:
	set(MEDICAL[id][0], maxi(carried(id) + n, 0))


func take_out(id: String) -> void:
	spend(id)


## Gasta uno. Falso si no lo llevaba.
func spend(id: String) -> bool:
	if carried(id) <= 0:
		return false
	_add(id, -1)
	changed.emit()
	return true


## Las cantidades, para mandarlas a los demás móviles.
func counts() -> Array:
	return [medkits, plates, pills, adrenaline]


func set_counts(c: Array) -> void:
	medkits = int(c[0])
	plates = int(c[1])
	pills = int(c[2])
	adrenaline = int(c[3])
	changed.emit()


## Pasa una unidad de uno a otro, o no toca nada: si no la lleva o al otro no le cabe, se queda donde estaba.
static func hand_over(from: FieldKit, to: FieldKit, id: String) -> bool:
	var lot := {"id": id, "type": ""}
	if from == null or to == null or from == to or from.carried(id) <= 0 or to.room(lot) <= 0:
		return false
	from.take_out(id)
	to.receive(lot)
	return true


func spend_medkit() -> bool:
	return spend("medkit")


func spend_plate() -> bool:
	if plates <= 0:
		return false
	plates -= 1
	changed.emit()
	return true


## Para apuntarlo en la partida y, más adelante, enviarlo a los demás.
func state() -> Dictionary:
	var ammo := {}
	for w in weapons:
		if w.is_limited():
			ammo[w.id] = {"mag": w.mag, "spare": spare(w)}
	return {"key": key, "medkits": medkits, "plates": plates, "counts": counts(), "ammo": ammo}
