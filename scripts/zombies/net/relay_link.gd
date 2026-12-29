class_name RelayLink
extends NetLink
## Conexión por internet: todos hablan con el servidor de salas, que solo reenvía. Los datos van en paquetes binarios con un
## octeto delante (a quién al enviar, de quién al recibir); los avisos del servidor, en texto JSON.
## Si el anfitrión se va, el servidor nombra a otro sin que nadie tenga que volver a conectarse.

signal host_changed(id: int)

const ERRORS := {"llena": "La sala está llena", "no existe": "No hay ninguna sala con ese código", "ocupada": "Ese código ya se está usando"}

var _ws := WebSocketPeer.new()
var _alive := false


func open(code: String, create: bool) -> bool:
	_ws.inbound_buffer_size = 1 << 18
	_ws.outbound_buffer_size = 1 << 18
	_alive = _ws.connect_to_url("%s/sala/%s?rol=%s" % [RelayConfig.url(), code, "crear" if create else "entrar"]) == OK
	return _alive


func poll() -> void:
	if not _alive:
		return
	_ws.poll()
	while _alive and _ws.get_available_packet_count() > 0:
		var data := _ws.get_packet()
		if _ws.was_string_packet():
			_notice(data.get_string_from_utf8())
		elif data.size() > 1:
			received.emit(data[0], data.slice(1))
	if _alive and _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_alive = false
		var why := "perdida" if id != 0 else "sin respuesta"
		if _ws.get_close_code() == 4000:
			why = ERRORS.get(_ws.get_close_reason(), "El servidor de salas ha rechazado la conexión")
		closed.emit(why)


func _notice(text: String) -> void:
	var m: Variant = JSON.parse_string(text)
	if not m is Dictionary:
		return
	match str(m.get("t")):
		"hola":
			id = int(m["id"])
			host_id = int(m["anfitrion"])
			opened.emit(id)
		"entra": peer_joined.emit(int(m["id"]))
		"sale": peer_left.emit(int(m["id"]))
		"anfitrion":
			host_id = int(m["id"])
			host_changed.emit(host_id)


func send(to: int, data: PackedByteArray, _reliable: bool) -> void:
	if not _alive or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN or data.size() > 60000:
		return
	var out := PackedByteArray([to])
	out.append_array(data)
	_ws.send(out)


func kick(who: int) -> void:
	if _alive and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify({"t": "echar", "id": who}))


func stop() -> void:
	_alive = false
	_ws.close()
	_ws.poll()
