class_name MatchStats
extends RefCounted
## Lo que ha hecho cada jugador en una partida del modo Zombis. En grupo lo cuenta el anfitrión y se lo manda a los demás.
## Solo son números: no da Maná ni toca el guardado de la campaña.

const ROW := {"name": "", "kills": 0, "dealt": 0.0, "taken": 0.0, "revives": 0, "loot": 0, "planks": 0}

var rows := {}                     # jugador -> ROW
var rescued := 0                   # civiles evacuados
var survivors := 0                 # jugadores que se fueron en el helicóptero


func reset() -> void:
	rows.clear()
	rescued = 0
	survivors = 0


func row(id: String) -> Dictionary:
	if not rows.has(id):
		rows[id] = ROW.duplicate()
	return rows[id]


func add(id: String, what: String, amount: float) -> void:
	var r := row(id)
	r[what] = r[what] + (amount if r[what] is float else int(amount))


func total(what: String) -> float:
	var t := 0.0
	for id: String in rows:
		t += float(rows[id][what])
	return t


func state() -> Dictionary:
	return {"rows": rows.duplicate(true), "rescued": rescued, "survivors": survivors}


func apply_state(s: Dictionary) -> void:
	rescued = int(s.get("rescued", 0))
	survivors = int(s.get("survivors", 0))
	rows.clear()
	for id: Variant in s.get("rows", {}):
		var r := row(str(id))
		for k: String in ROW:
			var v: Variant = s["rows"][id].get(k)
			if v != null and typeof(v) == typeof(ROW[k]):
				r[k] = v
