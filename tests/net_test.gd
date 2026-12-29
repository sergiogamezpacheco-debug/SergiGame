extends Node
## Pruebas de las salas: varias sesiones de verdad, conectadas entre sí por la red del propio ordenador (sockets reales, no
## llamadas directas). Con `-- --salas=ws://127.0.0.1:8787` prueba también el servidor de salas de servidor/.
## Ejecutar:  godot --headless --path . res://tests/net_test.tscn

var passed := 0
var failed := 0
var all: Array[NetSession] = []
var log := {}
var by_net := false


func check(ok: bool, what: String, extra := "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print(("  ok   " if ok else "  FALLO ") + what + ("" if ok or extra == "" else "  [%s]" % extra))


func _ready() -> void:
	if not RelayConfig.available():
		_codes()
		await _suite("misma red")
	else:
		by_net = true
		await _suite("servidor de salas")
	print("Pasadas: %d  Fallos: %d" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _codes() -> void:
	for ip: String in ["192.168.1.37", "192.168.43.1", "10.0.0.5", "10.255.254.253", "172.16.0.9", "172.31.255.1"]:
		var c := RoomCode.for_address(ip, LanLink.PORT + 5)
		check(c.length() == 7 and RoomCode.address(c) == [ip, LanLink.PORT + 5], "Código: %s ida y vuelta" % ip, c)
	check(RoomCode.for_address("8.8.8.8", LanLink.PORT) == "", "Código: solo direcciones privadas")
	var good := RoomCode.for_address("192.168.1.37", LanLink.PORT)
	var caught := 0
	for i in 7:
		for c in RoomCode.ABC:
			if c != good[i]:
				caught += int(RoomCode.address(good.substr(0, i) + c + good.substr(i + 1)).is_empty())
	check(caught > 7 * 31 * 0.9, "Código: una letra mal escrita casi siempre se detecta", "%d de 217" % caught)
	check(RoomCode.clean(" abc-d ef2") == "ABCDEF2", "Código: da igual en minúsculas y con guiones")


func _profile(n: String) -> Dictionary:
	return {"name": n, "weapons": ["ak47", "pistola"], "skin": "unicornio"}


func _new() -> NetSession:
	var s := NetSession.new()
	add_child(s)
	all.append(s)
	log[s] = []
	s.message.connect(func(from: String, kind: String, args: Array) -> void: log[s].append([from, kind, args]))
	for what: String in ["lost", "recovered", "promoted", "opened"]:
		s.connect(what, func() -> void: log[s].append([what]))
	s.failed.connect(func(why: String) -> void: log[s].append(["failed", why]))
	s.ended.connect(func(why: String) -> void: log[s].append(["ended", why]))
	return s


func saw(s: NetSession, what: String) -> Array:
	for e: Array in log[s]:
		if e[0] == what:
			return e
	return []


func until(f: Callable, limit := 10.0) -> float:
	var from := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - from > limit * 1000.0:
			return -1.0
		await get_tree().process_frame
	return (Time.get_ticks_msec() - from) / 1000.0


func _clear() -> void:
	for s in all:
		s.leave()
		s.queue_free()
	all.clear()
	log.clear()
	await get_tree().create_timer(0.3).timeout


func _room(n: int) -> Array[NetSession]:
	var out: Array[NetSession] = [_new()]
	out[0].create(_profile("Ana"), by_net)
	await until(func() -> bool: return out[0].state == NetSession.ROOM)
	for i in n - 1:
		var g := _new()
		out.append(g)
		g.join(out[0].code, _profile("Ana" if i == 0 else "J%d" % i))
		await until(func() -> bool: return g.state == NetSession.ROOM)
	await until(func() -> bool: return out.all(func(s: NetSession) -> bool: return s.members.size() == n))
	return out


func _suite(where: String) -> void:
	print("== ", where)
	var r := await _room(4)
	check(r.all(func(s: NetSession) -> bool: return s.state == NetSession.ROOM and s.members.size() == 4), "Cuatro jugadores en la sala", str(log[r[0]]))
	check(r[1].members[0]["host"] and r[1].members[0]["name"] == "Ana" and r[1].members[1]["name"] == "Ana 2", "Todos ven los nombres y quién es el anfitrión")
	check(r[3].members[2]["profile"]["weapons"] == ["ak47", "pistola"], "Llegan las armas de cada uno")
	var fifth := _new()
	fifth.join(r[0].code, _profile("Quinto"))
	await until(func() -> bool: return saw(fifth, "failed") != [])
	check(saw(fifth, "failed") != [] and "llena" in saw(fifth, "failed")[1], "El quinto no entra: sala llena", str(log[fifth]))
	r[2].set_ready(true)
	await until(func() -> bool: return r[1].member(r[2].me).get("ready", false))
	check(r[1].member(r[2].me)["ready"], "PREPARADO lo ven los demás")
	r[0].send("aviso", [1, "a"])
	r[0].send("solo", [2], true, r[2].me)
	r[1].send("pide", [Vector3(1, 2, 3)])
	await until(func() -> bool: return r.slice(1).all(func(s: NetSession) -> bool: return log[s].any(func(e: Array) -> bool: return e.size() > 1 and str(e[1]) == "aviso")) and log[r[0]].any(func(e: Array) -> bool: return e.size() > 1 and str(e[1]) == "pide"))
	await get_tree().create_timer(0.2).timeout
	check(log[r[0]].any(func(e: Array) -> bool: return e == [r[1].me, "pide", [Vector3(1, 2, 3)]]), "El anfitrión sabe quién le escribe")
	check(log[r[2]].any(func(e: Array) -> bool: return e.size() > 1 and str(e[1]) == "solo") and not log[r[1]].any(func(e: Array) -> bool: return e.size() > 1 and str(e[1]) == "solo"), "Un mensaje para uno solo le llega a él")
	r[3].leave()
	await until(func() -> bool: return r[0].members.size() == 3 and r[1].members.size() == 3)
	check(r[1].members.size() == 3, "Salir de la sala: los demás lo ven irse")
	await get_tree().create_timer(0.8).timeout
	# corte de un invitado con la partida empezada
	r[0].set_phase("match")
	await until(func() -> bool: return r[2].phase == "match")
	var late := _new()
	late.join(r[0].code, _profile("Tarde"))
	await until(func() -> bool: return saw(late, "failed") != [])
	check(saw(late, "failed") != [] and "empezado" in saw(late, "failed")[1], "Con la partida empezada no entra nadie nuevo", str(log[late]))
	r[1].cut()
	var t := await until(func() -> bool: return not r[0].member(r[1].me)["online"])
	check(t >= 0.0 and saw(r[1], "lost") != [], "Corte de un invitado: el anfitrión lo nota")
	t = await until(func() -> bool: return r[1].state == NetSession.ROOM and r[0].member(r[1].me)["online"], 12.0)
	check(t >= 0.0 and r[0].members.size() == 3 and saw(r[1], "recovered") != [], "...y vuelve solo a su sitio", str(log[r[1]]))
	print("       vuelve en %.1f s" % t)
	# se cae el anfitrión
	var old := r[0]
	old.cut()
	old.set_process(false)
	t = await until(func() -> bool: return (r[1].is_host and r[2].state == NetSession.ROOM and r[1].online_count() == 2) or (r[2].is_host and r[1].state == NetSession.ROOM and r[2].online_count() == 2), 25.0)
	if r[2].is_host:                      # por internet lo elige el servidor
		r = [r[0], r[2], r[1]]
	await until(func() -> bool: return r[2].member(r[1].me)["host"], 4.0)
	check(t >= 0.0 and saw(r[1], "promoted") != [] and not r[2].is_host and r[2].members.filter(func(m: Dictionary) -> bool: return m["host"])[0]["uid"] == r[1].me, "Se cae el anfitrión: el siguiente ocupa su puesto y el otro lo sigue", "%s | %s" % [log[r[1]], log[r[2]]])
	print("       relevo en %.1f s" % t)
	log[r[1]].clear()
	r[2].send("pide", [7])
	await until(func() -> bool: return log[r[1]].any(func(e: Array) -> bool: return e.size() > 1 and str(e[1]) == "pide"))
	check(log[r[1]].any(func(e: Array) -> bool: return e == [r[2].me, "pide", [7]]), "...y se siguen entendiendo")
	# el anfitrión antiguo vuelve como un jugador más
	old.set_process(true)
	old._clear()
	old.join(r[1].code, _profile("Ana"))
	await until(func() -> bool: return old.state == NetSession.ROOM)
	check(old.state == NetSession.ROOM and not old.is_host and r[1].members.size() == 3, "El anfitrión que se cayó puede volver, ya como invitado", str(log[old]))
	# el anfitrión se va queriendo
	r[1].leave()
	t = await until(func() -> bool: return r[2].state == NetSession.ROOM and old.state == NetSession.ROOM and r[2].is_host != old.is_host and r[2].online_count() == 2 and old.online_count() == 2, 20.0)
	check(t >= 0.0, "El anfitrión se va: la partida sigue con otro", "%s | %s" % [log[r[2]], log[old]])
	print("       relevo en %.1f s" % t)
	await _clear()
	# basura
	r = await _room(2)
	r[1]._link.send(r[1]._link.host_id, PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9]), true)
	r[1]._send_raw(r[1]._link.host_id, [5, {}], true)
	r[1]._send_raw(r[1]._link.host_id, ["hola", "x"], true)
	await get_tree().create_timer(0.5).timeout
	check(r[0].state == NetSession.ROOM, "Un mensaje mal formado no rompe la sala")
	await _clear()
	var none := _new()
	none.join("22222" if by_net else RoomCode.for_address("127.0.0.1", LanLink.PORT + 7), _profile("Nadie"))
	t = await until(func() -> bool: return saw(none, "failed") != [], 12.0)
	check(t >= 0.0, "Un código sin sala avisa y no se queda esperando", str(log[none]))
	await _clear()
