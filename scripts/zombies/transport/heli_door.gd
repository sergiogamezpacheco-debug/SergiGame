class_name HeliDoor
extends Node3D
## Un portón del helicóptero: desde fuera, SUBIR. Quién puede y qué pasa lo decide quien lo crea (`allowed`, señal `asked`).

signal asked(who: Player)

var heli: TransportHeli
var side := 1.0
var allowed := Callable()


static func pair(h: TransportHeli, can: Callable, then: Callable) -> void:
	for s: float in [-1.0, 1.0]:
		var d := HeliDoor.new()
		d.heli = h
		d.side = s
		d.allowed = can
		d.set_meta("net_name", "porton%d" % int(s))
		h.add_child(d)
		d.position = Vector3(s * 1.55, TransportHeli.FLOOR + 0.45, 0.05)
		d.asked.connect(then)
		d.add_to_group("refuge_interact")


func interact_point() -> Vector3:
	return global_position


func interact_range() -> float:
	return 3.0


func interact_options(who: Node3D) -> Array:
	if heli.riders.has(who) or heli.doors < 0.9 or not heli.on_ground() or not allowed.call(who):
		return []
	return [{"id": "board", "text": "SUBIR", "sub": "AL HELICÓPTERO", "direct": true}]


func interact(id: String, who: Node3D) -> void:
	if id == "board" and who is Player and not interact_options(who).is_empty():
		asked.emit(who as Player)
