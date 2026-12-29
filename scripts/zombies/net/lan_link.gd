class_name LanLink
extends NetLink
## Conexión directa por la red local (ENet, incluido en Godot). El anfitrión abre un puerto y los demás se conectan a su
## dirección, que va dentro del código de sala (RoomCode).

const PORTS := 8
const PORT := 24690
const TIMEOUT := 6000                               # ms sin noticias para dar a alguien por perdido

var port := 0
var _wait := TIMEOUT
var _peer: ENetMultiplayerPeer
var _server := false
var _alive := false


## Abre la sala. false si no hay ningún puerto libre.
func host(first := 0) -> bool:
	for i in PORTS:
		var n := PORT + (first + i) % PORTS
		_peer = ENetMultiplayerPeer.new()
		if _peer.create_server(n, ZombieRules.MAX_PLAYERS + 2) == OK:
			port = n
			_server = true
			id = HOST
			_wire()
			opened.emit.call_deferred(id)
			return true
	_peer = null
	return false


func join(ip: String, p_port: int) -> bool:
	port = p_port
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(ip, port) != OK:
		_peer = null
		return false
	_wire()
	return true


func _wire() -> void:
	_alive = true
	_peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	_peer.peer_connected.connect(_on_connected)
	_peer.peer_disconnected.connect(_on_disconnected)


func _on_connected(who: int) -> void:
	var p := _peer.get_peer(who)
	if p:
		p.set_timeout(32, _wait / 2, _wait)
	if _server:
		peer_joined.emit(who)
	elif who == HOST:
		id = _peer.get_unique_id()
		opened.emit(id)


func set_patience(seconds: float) -> void:
	_wait = int(seconds * 1000.0)
	if _peer and _alive:
		for p in _peer.host.get_peers():
			if p.is_active():
				p.set_timeout(32 if seconds < 10.0 else 4096, _wait / 2, _wait)


func _on_disconnected(who: int) -> void:
	if _server:
		peer_left.emit(who)
	elif who == HOST:
		_end("perdida")


func _end(why: String) -> void:
	if not _alive:
		return
	_alive = false
	closed.emit(why)


func poll() -> void:
	if _peer == null or not _alive:
		return
	_peer.poll()
	if _peer == null:
		return
	if not _server and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_end("perdida" if id != 0 else "sin respuesta")
		return
	while _peer and _alive and _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		received.emit(from, _peer.get_packet())


func send(to: int, data: PackedByteArray, reliable: bool) -> void:
	if _peer == null or not _alive or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if _server and to != 0 and _peer.get_peer(to) == null:
		return
	if _server and to == 0 and _peer.host.get_peers().is_empty():
		return
	_peer.set_target_peer(to)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_peer.put_packet(data)


func kick(who: int) -> void:
	if _server and _peer and _peer.get_peer(who):
		_peer.get_peer(who).peer_disconnect_later()


func stop() -> void:
	if _peer:
		_alive = false
		if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
			_peer.host.flush()
		_peer.close()
		_peer = null


func address_of(who: int) -> String:
	var p := _peer.get_peer(who) if _server and _peer else null
	return p.get_remote_address() if p else ""


## La dirección de este móvil en la wifi (o en la que él mismo comparte). "" si no está en ninguna.
static func my_address() -> String:
	var best := ""
	var top := 0
	for face: Dictionary in IP.get_local_interfaces():
		var card := String(face["name"]).to_lower()
		var friendly := String(face.get("friendly", "")).to_lower()
		for ip: String in face["addresses"]:
			if not RoomCode.is_private(ip):
				continue
			var score := 2
			for good: String in ["wlan", "swlan", "ap", "eth", "en", "wl"]:
				if card.begins_with(good) or friendly.begins_with(good):
					score = 4
			for bad: String in ["rmnet", "ccmni", "pdp", "tun", "docker", "br-", "veth", "dummy", "vbox", "virbr"]:
				if card.begins_with(bad):
					score = 1
			if ip.begins_with("192.168."):
				score += 1
			if score > top:
				top = score
				best = ip
	return best if top > 2 else ("" if OS.has_feature("mobile") else (best if best != "" else "127.0.0.1"))
