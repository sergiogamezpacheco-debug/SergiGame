class_name SharedLoot
extends RefCounted
## Lo que hay dentro de una caja o en un punto del mapa. Es UNO para todos los jugadores: lo que coge uno ya no está para los
## demás, y lo que no le cabe se queda. Coger pasa siempre por take(), que resta antes de dar: así nada se duplica.
##
## Un lote es {id, type, amount}: id "ammo" (paquetes de munición; type "" = de cualquier arma), "medkit" o "plates".
## state() y apply_state() usan tipos sencillos, para poder mandarlos a los demás jugadores cuando haya red.

signal changed

var lots: Array[Dictionary] = []
var version := 0                    # sube con cada cambio: un estado más viejo que el que ya se tiene se descarta


static func of(what: Array) -> SharedLoot:
	var l := SharedLoot.new()
	for lot: Dictionary in what:
		if int(lot.get("amount", 0)) > 0:
			l.lots.append({"id": String(lot["id"]), "type": String(lot.get("type", "")), "amount": int(lot["amount"])})
	return l


func amount(id: String) -> int:
	var n := 0
	for lot in lots:
		if lot["id"] == id:
			n += int(lot["amount"])
	return n


func is_empty() -> bool:
	return lots.all(func(lot: Dictionary) -> bool: return int(lot["amount"]) <= 0)


## Lo que ese jugador podría llevarse ahora, sin tocar nada.
func fits(kit: FieldKit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lot in lots:
		var n := mini(int(lot["amount"]), kit.room(lot))
		if n > 0:
			out.append({"id": lot["id"], "type": lot["type"], "amount": n})
	return out


## Se lleva todo lo que le cabe. Devuelve lo que ha cogido de verdad.
func take(kit: FieldKit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lot in lots:
		var got := 0
		while int(lot["amount"]) > 0 and kit.room(lot) > 0:      # de uno en uno: cada paquete va al arma que más lo necesita
			lot["amount"] = int(lot["amount"]) - 1
			kit.receive(lot)
			got += 1
		if got > 0:
			out.append({"id": lot["id"], "type": lot["type"], "amount": got})
	if not out.is_empty():
		version += 1
		changed.emit()
	return out


func state() -> Dictionary:
	return {"lots": lots.duplicate(true), "version": version}


func apply_state(s: Dictionary) -> void:
	if int(s.get("version", -1)) <= version or not s.get("lots") is Array:
		return
	version = int(s["version"])
	lots.assign((s["lots"] as Array).duplicate(true))
	changed.emit()


static func text(what: Array) -> String:
	var out: Array[String] = []
	for lot: Dictionary in what:
		var n := int(lot["amount"])
		match String(lot["id"]):
			"ammo": out.append(("munición %s" % AmmoConfig.TYPES[lot["type"]]["name"] if lot["type"] != "" else "munición") + (" ×%d" % n if n > 1 else ""))
			"weapon": out.append(str((WeaponRegistry.create(lot["type"]) as Weapon).display_name))
			"medkit": out.append("botiquín" if n == 1 else "%d botiquines" % n)
			"pills": out.append("pastillas" + (" ×%d" % n if n > 1 else ""))
			"adrenaline": out.append("adrenalina" + (" ×%d" % n if n > 1 else ""))
			"plates": out.append("%d chapa%s" % [n, "" if n == 1 else "s"])
	return ", ".join(out)
