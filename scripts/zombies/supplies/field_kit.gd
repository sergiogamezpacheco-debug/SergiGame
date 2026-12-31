class_name FieldKit
extends RefCounted
## Lo que lleva encima UN jugador en el modo Zombis: la munición de cada arma, los botiquines y las chapas de refuerzo.
## Cada jugador tiene el suyo y no se comparte. Nada de esto se guarda ni toca la campaña: vive lo que dura la partida.

signal changed

const META := "field_kit"

var key := "player1"
var weapons: Array[Weapon] = []
var medkits := 0
var plates := 0


## El de un jugador (null si no está en el modo Zombis).
static func of(player: Node) -> FieldKit:
	return player.get_meta(META) if player and player.has_meta(META) else null


func setup(p_key: String, p_weapons: Array[Weapon], player: Node = null) -> void:
	key = p_key
	weapons = p_weapons
	if player:
		player.set_meta(META, self)
	for w in weapons:
		var c := AmmoConfig.of(w.id)
		if c.is_empty():
			continue
		if w.mag_size > 0:
			w.reserve_max = int(c["max"])
		else:
			w.stock_max = int(c["max"])


## Lo del principio de la partida, o todo lleno (herramienta de pruebas).
func reset(full := false) -> void:
	medkits = SupplyConfig.MEDKITS_MAX if full else SupplyConfig.MEDKITS_START
	plates = SupplyConfig.PLATES_MAX if full else SupplyConfig.PLATES_START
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
	match String(lot["id"]):
		"ammo": return 99 if neediest(lot["type"]) else 0
		"medkit": return SupplyConfig.MEDKITS_MAX - medkits
		"plates": return SupplyConfig.PLATES_MAX - plates
	return 0


## Recibe UNA unidad. Solo lo llama SharedLoot.take().
func receive(lot: Dictionary) -> void:
	match String(lot["id"]):
		"ammo":
			var w := neediest(lot["type"])
			var n := int(AmmoConfig.of(w.id)["pack"])
			if w.stock_max >= 0:
				w.stock = mini(w.stock + n, w.stock_max)
			else:
				w.reserve = mini(w.reserve + n, w.reserve_max)
		"medkit": medkits += 1
		"plates": plates += 1
	changed.emit()


## Cuántos lleva de algo que se puede lanzar (HandOver.ITEMS).
func carried(id: String) -> int:
	return medkits if id == "medkit" else 0


func take_out(id: String) -> void:
	match id:
		"medkit": medkits -= 1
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
	if medkits <= 0:
		return false
	medkits -= 1
	changed.emit()
	return true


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
	return {"key": key, "medkits": medkits, "plates": plates, "ammo": ammo}
