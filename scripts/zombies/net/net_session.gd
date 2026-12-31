class_name NetSession
extends Node
## La sala: quién está, quién manda, y mantener la conexión. Vive fuera de las escenas, así que se conserva al pasar del
## menú al helipuerto y de ahí a la granja. No sabe nada de zombis: el juego manda y recibe mensajes por aquí.
##
## MANDA UNO: el anfitrión lleva la partida de verdad y los demás la reciben. Los invitados solo hablan con él.
## IDENTIDAD: cada móvil tiene una clave secreta; a los demás solo les llega su huella (uid). Con ella se vuelve a entrar en
## la partida después de un corte, y nadie puede hacerse pasar por otro.
## CORTES: el invitado intenta volver. Si quien no está es el anfitrión, el primero de la lista (successor) ocupa su puesto.

signal opened
signal failed(reason: String)
signal changed                                      # la lista de jugadores
signal message(from: String, kind: String, args: Array)
signal lost                                         # sin conexión, intentando volver
signal recovered
signal ended(reason: String)                        # se acabó la sala para este móvil
signal promoted                                     # este móvil pasa a ser el anfitrión
signal dropped(uid: String)
signal returned(uid: String)
signal left(uid: String)

enum { OFF, OPENING, ROOM, RECONNECTING }

const PROTOCOL := 2
const SILENCE := 6.0                                # segundos sin noticias para dar a alguien por perdido
const TRY_EVERY := 2.0
const OLD_HOST_CHANCE := 4.5                        # lo que se espera al anfitrión antes de sustituirlo
const GIVE_UP := 30.0
const OPEN_TIME := 8.0
const ROOM_GRACE := 10.0                            # en el helipuerto, lo que se guarda el sitio de quien se cae

static var instance: NetSession

## Lo que se espera ahora mismo. Al cargar un mapa el juego se queda parado unos segundos y no puede contestar.
var silence := SILENCE
## Para volver a entrar después de cerrar la partida: {code}. Vacío si no hay ninguna a medias.
static var pending := {}

var state := OFF
var is_host := false
var code := ""
var phase := "room"                                 # "room" (helipuerto) o "match"
var members: Array[Dictionary] = []                 # {uid, name, host, ready, online, ip, profile}; el orden no cambia
var me := ""
var ping := {}                                      # uid -> ida y vuelta en ms
var _key := PackedByteArray()
var _profile := {}
var _link: NetLink
var _ids := {}                                      # número en la conexión -> uid (solo el anfitrión)
var _heard := {}                                    # uid -> segundos desde lo último que se supo de él
var _away := {}                                     # uid -> segundos desconectado
var _t := 0.0
var _beat := 0.0
var _down_t := 0.0
var _try_t := 0.0
var _tries := 0
var _goodbye := false                               # el anfitrión se ha ido queriendo: no hace falta esperarlo
var _tick_ms := 0
var _gap := false
var _dialed := []                                   # [dirección, puerto] del último intento en la misma wifi
var _kicks: Array = []                              # [número, segundos que faltan]
var _parting: Array = []                            # conexiones que se están despidiendo: [conexión, segundos que faltan]
var _host_port := 0
var sent_bytes := 0
var received_bytes := 0


static func open(tree: SceneTree) -> NetSession:
	if not is_instance_valid(instance):
		instance = NetSession.new()
		instance.name = "Sala"
		tree.root.add_child(instance)
	return instance


## ¿Hay una sala con más gente? Jugando solo no hay sesión.
static func online() -> bool:
	return is_instance_valid(instance) and instance.state >= ROOM


## Este móvil lleva la partida (también jugando solo).
static func authority() -> bool:
	return not online() or instance.is_host


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	_key = Crypto.new().generate_random_bytes(16)
	me = _print_of(_key)
	_tick_ms = Time.get_ticks_msec()


static func _print_of(key: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(key)
	return h.finish().hex_encode().left(12)


# ------------------------------------------------------------------ crear, entrar y salir

func create(profile: Dictionary, by_net: bool) -> void:
	leave()
	pending = {}
	_profile = _tidy(profile)
	is_host = true
	state = OPENING
	_t = 0.0
	phase = "room"
	members = [_member(me, _profile, true)]
	if by_net:
		code = RoomCode.random()
		var link := RelayLink.new()
		_use(link)
		if not link.open(code, true):
			_fail("No se puede conectar con el servidor de salas")
		return
	var ip := LanLink.my_address()
	var link := LanLink.new()
	if ip == "" or not link.host():
		_fail("Conéctate a una wifi o comparte la conexión de tu móvil para crear la sala")
		return
	code = RoomCode.for_address(ip, link.port)
	_host_port = link.port
	_use(link)


func join(p_code: String, profile: Dictionary) -> void:
	leave()
	pending = {}
	_profile = _tidy(profile)
	is_host = false
	code = RoomCode.clean(p_code)
	state = OPENING
	_t = 0.0
	if not _dial():
		_fail("Ese código no es válido" if RoomCode.kind(code) == "" else "No se puede conectar")


func _dial() -> bool:
	match RoomCode.kind(code):
		"lan":
			var at := RoomCode.address(code)
			return _dial_lan(at[0], at[1])
		"net":
			if not RelayConfig.available():
				return false
			var link := RelayLink.new()
			_use(link)
			return link.open(code, false)
	return false


func _dial_lan(ip: String, port: int) -> bool:
	var link := LanLink.new()
	_use(link)
	_host_port = port
	_dialed = [ip, port]
	return link.join(ip, port)


func _use(link: NetLink) -> void:
	_unlink()
	_link = link
	link.opened.connect(_on_open)
	link.peer_left.connect(_on_peer_left)
	link.received.connect(_on_data)
	link.closed.connect(_on_closed)
	if link is RelayLink:
		(link as RelayLink).host_changed.connect(_on_host_changed)


## `slowly`: deja que salga la despedida antes de cerrar del todo.
func _unlink(slowly := false) -> void:
	if _link == null:
		return
	for s: Signal in [_link.opened, _link.peer_left, _link.received, _link.closed]:
		for c: Dictionary in s.get_connections():
			s.disconnect(c["callable"])
	if slowly:
		_parting.append([_link, 0.4])
	else:
		_link.stop()
	_link = null


## Salir queriendo. Si es el anfitrión, los demás siguen con otro.
func leave() -> void:
	if state == ROOM and _link:
		_send_raw(0 if is_host else _link.host_id, ["adios"], true)
		_link.poll()
		_clear(true)
		return
	_clear()


func _exit_tree() -> void:
	_clear()
	for p: Array in _parting:
		(p[0] as NetLink).stop()


func _clear(slowly := false) -> void:
	_unlink(slowly)
	state = OFF
	is_host = false
	members.clear()
	_ids.clear()
	_heard.clear()
	_away.clear()
	_kicks.clear()
	ping.clear()
	_goodbye = false
	silence = SILENCE
	phase = "room"
	code = ""


func _fail(why: String) -> void:
	_clear()
	failed.emit(why)


func _end(why: String, can_return := false) -> void:
	pending = {"code": code} if can_return else {}
	_clear()
	ended.emit(why)


# ------------------------------------------------------------------ jugadores

func _member(uid: String, profile: Dictionary, host := false) -> Dictionary:
	return {"uid": uid, "name": profile["name"], "host": host, "ready": false, "online": true, "ip": "", "profile": profile}


## Lo que manda otro móvil se recorta a lo que se espera: nada de textos enormes ni tipos raros.
static func _tidy(p: Dictionary) -> Dictionary:
	var name := str(p.get("name", "")).strip_edges().left(12)
	var out := {"name": name if name != "" else "Jugador", "weapons": [], "parts": {}, "wskins": {}, "skin": str(p.get("skin", "")).left(24), "health_max": clampf(ZombieMatch.number(p.get("health_max", 100.0)), 1.0, 400.0)}
	for id: Variant in p.get("weapons") if p.get("weapons") is Array else []:
		if WeaponRegistry.ALL.has(str(id)) and out["weapons"].size() < WeaponRegistry.MAX_EQUIPPED:
			out["weapons"].append(str(id))
	for key: String in ["parts", "wskins"]:
		if p.get(key) is Dictionary:
			for id in out["weapons"]:
				if p[key].has(id):
					out[key][id] = p[key][id]
	if out["weapons"].is_empty():
		out["weapons"].append("pistola")
	return out


func member(uid: String) -> Dictionary:
	for m in members:
		if m["uid"] == uid:
			return m
	return {}


func slot(uid: String) -> int:
	for i in members.size():
		if members[i]["uid"] == uid:
			return i
	return -1


func others() -> Array[Dictionary]:
	return members.filter(func(m: Dictionary) -> bool: return m["uid"] != me)


func online_count() -> int:
	return members.filter(func(m: Dictionary) -> bool: return m["online"]).size()


## Quién sustituye al anfitrión si no vuelve.
func successor() -> Dictionary:
	for m in members:
		if m["online"] and not m["host"]:
			return m
	return {}


func set_ready(on: bool) -> void:
	if is_host:
		member(me)["ready"] = on
		_share()
	else:
		send("listo", [on])


## Empieza la partida: ya no entra nadie nuevo, pero quien se caiga puede volver.
func set_phase(p: String) -> void:
	phase = p
	if is_host:
		if p == "match":
			for m in members.duplicate():
				if not m["online"]:
					members.erase(m)
		_share()


func set_patience(seconds: float) -> void:
	silence = seconds
	if _link is LanLink:
		(_link as LanLink).set_patience(seconds)


func _share() -> void:
	changed.emit()
	if is_host:
		_send_raw(0, ["sala", members, phase], true)


# ------------------------------------------------------------------ mensajes del juego

## El anfitrión escribe a todos (o a uno); los invitados, siempre al anfitrión.
func send(kind: String, args: Array = [], reliable := true, to := "") -> void:
	if state != ROOM or _link == null:
		return
	var who := 0
	if not is_host:
		who = _link.host_id
	elif to != "":
		who = _id_of(to)
		if who == 0:
			return
	elif _ids.is_empty():
		return
	_send_raw(who, [kind] + args, reliable)


func _send_raw(to: int, what: Array, reliable: bool) -> void:
	if _link:
		var data := var_to_bytes(what)
		sent_bytes += data.size()
		_link.send(to, data, reliable)


func _id_of(uid: String) -> int:
	for id: int in _ids:
		if _ids[id] == uid:
			return id
	return 0


func _on_data(from: int, data: PackedByteArray) -> void:
	received_bytes += data.size()
	var v: Variant = bytes_to_var(data) if data.size() < 65536 else null
	if not v is Array or (v as Array).is_empty() or not v[0] is String:
		return
	var kind: String = v[0]
	var args: Array = v.slice(1)
	if is_host:
		if kind == "hola":
			_welcome(from, args)
		elif _ids.has(from):
			var uid: String = _ids[from]
			_heard[uid] = 0.0
			_from_guest(from, uid, kind, args)
	elif from == _link.host_id:
		_heard["host"] = 0.0
		_from_host(kind, args)


# ------------------------------------------------------------------ anfitrión

func _on_open(_id: int) -> void:
	if is_host:
		if state == RECONNECTING and _link.host_id != _link.id:
			_end("La partida sigue con otro anfitrión", true)      # mientras no estábamos, otro ha ocupado el puesto
			return
		var was := state
		state = ROOM
		if was == RECONNECTING:
			recovered.emit()
		else:
			opened.emit()
		changed.emit()
	else:
		_send_raw(_link.host_id, ["hola", PROTOCOL, _key, _profile], true)


func _welcome(from: int, args: Array) -> void:
	if args.size() < 3 or not args[1] is PackedByteArray or args[1].size() != 16 or not args[2] is Dictionary:
		_link.kick(from)
		return
	var uid := _print_of(args[1])
	var m := member(uid)
	var why := ""
	if int(args[0]) != PROTOCOL if args[0] is int else true:
		why = "Los dos móviles tienen que llevar la misma versión del juego"
	elif m.is_empty() and phase == "match":
		why = "Esa partida ya ha empezado"
	elif m.is_empty() and members.size() >= ZombieRules.MAX_PLAYERS:
		why = "La sala está llena"
	if why != "":
		_send_raw(from, ["no", why], true)
		_kicks.append([from, 0.5])            # que le dé tiempo a leerlo
		return
	var old := _id_of(uid)
	if old != 0 and old != from:
		_ids.erase(old)
		_link.kick(old)
	_ids[from] = uid
	_heard[uid] = 0.0
	_away.erase(uid)
	var back := not m.is_empty()
	if back:
		m["online"] = true
	else:
		m = _member(uid, _tidy(args[2]))
		m["name"] = _free_name(m["name"])
		members.append(m)
	m["ip"] = _link.address_of(from)
	_share()
	if back:
		returned.emit(uid)


func _free_name(wanted: String) -> String:
	var name := wanted
	var n := 2
	while members.any(func(m: Dictionary) -> bool: return m["name"] == name):
		name = "%s %d" % [wanted.left(10), n]
		n += 1
	return name


func _from_guest(from: int, uid: String, kind: String, args: Array) -> void:
	match kind:
		"ping": _send_raw(from, ["pong", args[0] if not args.is_empty() else 0], false)
		"pong": _measure(uid, args)
		"listo":
			member(uid)["ready"] = not args.is_empty() and args[0] == true
			_share()
		"adios":
			_ids.erase(from)
			_remove(uid)
		_: message.emit(uid, kind, args)


func _remove(uid: String) -> void:
	var m := member(uid)
	if m.is_empty():
		return
	members.erase(m)
	_away.erase(uid)
	_heard.erase(uid)
	left.emit(uid)
	_share()


func _on_peer_left(id: int) -> void:
	if is_host and _ids.has(id):
		var uid: String = _ids[id]
		_ids.erase(id)
		_drop(uid)


func _drop(uid: String) -> void:
	var m := member(uid)
	if m.is_empty() or not m["online"]:
		return
	m["online"] = false
	m["ready"] = false
	_away[uid] = 0.0
	dropped.emit(uid)
	_share()


# ------------------------------------------------------------------ invitado

func _from_host(kind: String, args: Array) -> void:
	match kind:
		"ping": _send_raw(_link.host_id, ["pong", args[0] if not args.is_empty() else 0], false)
		"pong": _measure("host", args)
		"no":
			var why := str(args[0]) if not args.is_empty() else "No se ha podido entrar"
			if state == OPENING:
				_fail(why)
			else:
				_end(why)
		"adios":
			_goodbye = true
			_lose()
		"sala":
			if args.size() < 2 or not args[0] is Array:
				return
			members.assign(args[0])
			phase = str(args[1])
			if member(me).is_empty():
				return
			var was := state
			state = ROOM
			_goodbye = false
			if _link is LanLink:
				code = RoomCode.for_address(_dialed[0], _dialed[1])      # tras un relevo, la sala está en otra dirección
			if was == OPENING:
				opened.emit()
			elif was == RECONNECTING:
				recovered.emit()
			changed.emit()
		_:
			if state == ROOM:
				message.emit("host", kind, args)


func _measure(uid: String, args: Array) -> void:
	if not args.is_empty() and args[0] is int:
		ping[uid] = lerpf(ping.get(uid, 60.0), Time.get_ticks_msec() - int(args[0]), 0.3)


func ping_ms() -> int:
	if is_host:
		var top := 0.0
		for uid: String in ping:
			top = maxf(top, ping[uid]) if _id_of(uid) != 0 else top
		return roundi(top)
	return roundi(ping.get("host", 0.0))


# ------------------------------------------------------------------ cortes

func _on_closed(why: String) -> void:
	if state == OPENING:
		if why == "sin respuesta":
			why = "No se encuentra la sala. Comprueba el código" + (" y que estáis en la misma wifi" if RoomCode.kind(code) == "lan" else "")
		_fail(why if why != "perdida" else "Se ha cortado la conexión")
	elif state == ROOM:
		_lose()
	elif state == RECONNECTING:
		_unlink_later()


## Durante un intento: se deja caer y se probará otra vez.
func _unlink_later() -> void:
	_try_t = minf(_try_t, 0.4)


func _lose() -> void:
	if state != ROOM:
		return
	state = RECONNECTING
	_down_t = OLD_HOST_CHANCE if _goodbye else 0.0
	_try_t = 0.0
	_tries = 0
	if not is_host:
		for m in members:
			if m["host"] and _goodbye:
				members.erase(m)
				break
	lost.emit()


func _reconnect(delta: float) -> void:
	_down_t += delta
	_try_t -= delta
	if _down_t > GIVE_UP:
		_end("No se ha podido recuperar la conexión", true)
		return
	if _try_t > 0.0:
		return
	_try_t = TRY_EVERY
	_tries += 1
	var heir := successor()
	var mine: bool = not is_host and heir.get("uid", "") == me
	if RoomCode.kind(code) == "net":
		var link := RelayLink.new()
		_use(link)
		# Si se ha caído la sala entera, la vuelve a abrir el anfitrión o quien lo sustituye.
		var make := _tries % 2 == 0 and (is_host or mine and _down_t > OLD_HOST_CHANCE)
		if make and mine:
			_take_over(false)
		link.open(code, make)
		return
	if _down_t < OLD_HOST_CHANCE or heir.is_empty():
		_dial()
	elif mine:
		var link := LanLink.new()
		if link.host(_host_port - LanLink.PORT + 1):
			_host_port = link.port
			var ip := LanLink.my_address() if not RoomCode.address(code)[0].begins_with("127.") else "127.0.0.1"
			_use(link)
			code = RoomCode.for_address(ip if ip != "" else "127.0.0.1", link.port)
			_take_over(true)
	elif _tries % 2 == 0:
		_dial()
	else:
		_dial_lan(str(heir["ip"]), LanLink.PORT + (RoomCode.address(code)[1] - LanLink.PORT + 1) % LanLink.PORTS)


## Este móvil pasa a llevar la partida. Los demás irán entrando con su clave de siempre.
func _take_over(now: bool) -> void:
	is_host = true
	_ids.clear()
	for m in members:
		m["host"] = m["uid"] == me
		if m["uid"] != me and m["online"]:
			m["online"] = false
			_away[m["uid"]] = 0.0
	if now:
		state = ROOM
		_goodbye = false
		promoted.emit()
		recovered.emit()
		changed.emit()


## Por internet el servidor nombra al nuevo anfitrión en el momento, sin que nadie se desconecte.
func _on_host_changed(id: int) -> void:
	if state == OPENING or _link == null:
		return
	if id == _link.id and not is_host:
		_take_over(true)
	elif not is_host:
		_heard["host"] = 0.0
		_send_raw(id, ["hola", PROTOCOL, _key, _profile], true)


func _process(real: float) -> void:
	for i in range(_parting.size() - 1, -1, -1):
		_parting[i][1] -= real
		(_parting[i][0] as NetLink).poll()
		if _parting[i][1] <= 0.0:
			(_parting[i][0] as NetLink).stop()
			_parting.remove_at(i)
	if state == OFF:
		_tick_ms = Time.get_ticks_msec()
		return
	# Tiempo real, no el del juego: con la partida en pausa o el móvil bloqueado la conexión sigue contando.
	var now := Time.get_ticks_msec()
	var delta := (now - _tick_ms) / 1000.0
	_tick_ms = now
	if delta > silence * 0.8 and is_host and members.size() > 1:
		_gap = true
		_down_t = 0.0
	if delta > 0.5:
		delta = 0.5                       # al volver de un parón, primero se lee lo que haya llegado
	if _link:
		_link.poll()
	match state:
		OPENING:
			_t += delta
			if _t > OPEN_TIME:
				_fail("La sala no responde")
		ROOM:
			_beat -= delta
			if _beat <= 0.0:
				_beat = 1.0
				_send_raw(0 if is_host else _link.host_id, ["ping", now], false)
			_watch(delta)
		RECONNECTING: _reconnect(delta)


func _watch(delta: float) -> void:
	for i in range(_kicks.size() - 1, -1, -1):
		_kicks[i][1] -= delta
		if _kicks[i][1] <= 0.0:
			_link.kick(_kicks[i][0])
			_kicks.remove_at(i)
	if not is_host:
		_heard["host"] = float(_heard.get("host", 0.0)) + delta
		if _heard["host"] > silence:
			_lose()
		return
	for id: int in _ids.keys():
		var uid: String = _ids[id]
		_heard[uid] = float(_heard.get(uid, 0.0)) + delta
		if _heard[uid] > silence:
			_ids.erase(id)
			_link.kick(id)
			_drop(uid)
	for uid: String in _away.keys():
		_away[uid] += delta
		if phase == "room" and _away[uid] > ROOM_GRACE:
			_remove(uid)
	if _gap:
		# El móvil del anfitrión ha estado parado. Si no queda nadie, es que han seguido sin él.
		_down_t += delta
		if _link is LanLink and _down_t > 2.0:
			_gap = false
			var heir := members.filter(func(m: Dictionary) -> bool: return m["uid"] != me)
			if _ids.is_empty() and not heir.is_empty() and str(heir[0]["ip"]) != "":
				code = RoomCode.for_address(heir[0]["ip"], LanLink.PORT + (_host_port - LanLink.PORT + 1) % LanLink.PORTS)
				_end("Has estado fuera demasiado tiempo y la partida sigue con otro anfitrión", true)


## Pruebas: corta la conexión sin avisar, como si se fuera la wifi.
func cut() -> void:
	_unlink()
	if state == ROOM and not is_host:
		_lose()
