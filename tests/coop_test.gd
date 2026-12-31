extends Node
## Pruebas del cooperativo: abre varios juegos (procesos distintos, coop_agent), los conecta por la red del ordenador y compara
## lo que ve cada uno. Es una prueba automática con juegos conectados de verdad; NO sustituye a probarlo con teléfonos.
## Ejecutar:  godot --headless --path . res://tests/coop_test.tscn      ONLY=mueve,...  JUGADORES=4

var tests := ["carga", "mueve", "zombis", "disparo", "armas", "casa", "civiles", "tablones", "cosas", "lanzar", "equipo", "abatido", "muerto", "oleadas", "corte", "anfitrion", "rescate", "final", "relevo"]
var passed := 0
var failed := 0
var server := TCPServer.new()
var peers: Array[PacketPeerStream] = []
var pids: Array[int] = []
var uid: Array = []
var n := 2


func check(ok: bool, what: String, extra: Variant = "") -> bool:
	passed += int(ok)
	failed += int(not ok)
	print(("OK    " if ok else "FALLO ") + what + ("" if ok else "  -> " + str(extra)))
	return ok


func _ready() -> void:
	if OS.has_environment("JUGADORES"):
		n = int(OS.get_environment("JUGADORES"))
	server.listen(0, "127.0.0.1")
	for i in n:
		await _launch()
	await _start()
	var only := OS.get_environment("ONLY")
	for t: String in ["capturas", "diez", "coste"]:          # solo si se piden
		if t in only.split(","):
			tests.append(t)
	for t: String in tests:
		if only == "" or t in only.split(","):
			await call("test_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failed])
	for i in peers.size():
		tell(i, "quit()")
	await wait(0.5)
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	get_tree().quit(1 if failed else 0)


func _launch() -> void:
	var args := ["--headless", "--path", ".", "--log-file", "/tmp/coop_%d_%d.log" % [server.get_local_port(), pids.size()], "res://tests/coop_agent.tscn", "--", "--mando=%d" % server.get_local_port()]
	for a in OS.get_cmdline_user_args():
		args.append(a)
	if OS.has_environment("PANTALLA") and pids.is_empty():       # el primero, con imagen (capturas)
		args[0] = "--resolution"
		args.insert(1, OS.get_environment("PANTALLA"))
	pids.append(OS.create_process(OS.get_executable_path(), args))
	var from := Time.get_ticks_msec()
	while not server.is_connection_available():
		if Time.get_ticks_msec() - from > 20000:
			print("FALLO no arranca el juego %d" % pids.size())
			get_tree().quit(1)
			return
		await get_tree().process_frame
	var s := PacketPeerStream.new()
	s.input_buffer_max_size = 1 << 20
	s.stream_peer = server.take_connection()
	peers.append(s)


func tell(i: int, what: String) -> void:
	peers[i].put_var([what])


func ask(i: int, what: String) -> Variant:
	tell(i, what)
	var from := Time.get_ticks_msec()
	while peers[i].get_available_packet_count() == 0:
		if Time.get_ticks_msec() - from > 30000:
			print("SIN RESPUESTA de %d: %s" % [i, what])
			return null
		await get_tree().process_frame
	return peers[i].get_var()


func all(what: String) -> Array:
	var out := []
	for i in n:
		out.append(await ask(i, what))
	return out


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Espera a que `what` sea cierto en el juego i. Segundos que ha tardado, o -1.
func until(i: int, what: String, limit := 6.0) -> float:
	var from := Time.get_ticks_msec()
	while not await ask(i, what) == true:
		if Time.get_ticks_msec() - from > limit * 1000.0:
			return -1.0
		await wait(0.05)
	return (Time.get_ticks_msec() - from) / 1000.0


const ARMS := [["ak47", "escopeta", "pistola"], ["m16", "minigun", "katana"], ["escopeta", "misiles"], ["voltaico", "pistola"]]


func _start() -> void:
	await ask(0, "create('Ana', %s)" % str(ARMS[0]))
	await until(0, "net.state == 2", 15.0)
	var code: String = await ask(0, "net.code")
	for i in range(1, n):
		await ask(i, "join('%s', 'J%d', %s)" % [code, i + 1, str(ARMS[i])])
		check(await until(i, "net.state == 2", 15.0) >= 0.0, "El juego %d entra en la sala" % (i + 1))
	uid = await all("net.me")
	if not OS.get_environment("SALTAR") == "1":
		await _heliport()
	for i in n if OS.get_environment("SALTAR") == "1" else 0:
		tell(i, "play()")
	for i in n if OS.get_environment("SALTAR") == "1" else 0:
		while peers[i].get_available_packet_count() == 0:
			await get_tree().process_frame
		peers[i].get_var()
	for i in n:
		if not check(await until(i, "coop.playing", 30.0) >= 0.0, "La partida empieza en el juego %d" % (i + 1)):
			tests.clear()                 # sin partida no hay nada que probar
	await ask(0, "set_on(x.waves, 'process_mode', 4)")
	await wait(0.5)


## El helipuerto entero: llegar, verse, subir, bajar, la orden del anfitrión, el que se queda fuera y el viaje.
func _heliport() -> void:
	for i in n:
		tell(i, "heliport()")
	for i in n:
		while peers[i].get_available_packet_count() == 0:
			await get_tree().process_frame
		peers[i].get_var()
	for i in n:
		await until(i, "x != null and x._black.color.a < 0.05", 15.0)
	check((await all("x.remotes.size()")).all(func(v: Variant) -> bool: return v == n - 1), "Helipuerto: cada uno ve a sus compañeros")
	await ask(1, "put(Vector3(-4, 0, 6))")
	await wait(0.6)
	check(near(await ask(1, "p.global_position"), await ask(0, "x.remotes['%s'].global_position" % uid[1]), 0.3), "Helipuerto: se ven moverse")
	await ask(1, "net.send('subir')")
	await wait(0.4)
	check((await ask(0, "x._seats.size()")) == 0, "Helipuerto: desde lejos no se puede subir")
	await ask(1, "put(x.heli.door_point(1.0))")
	await wait(0.5)
	await ask(1, "net.send('subir')")
	check(await until(1, "x.heli.is_seated(p)", 5.0) >= 0.0, "Embarque: el invitado sube y se sienta")
	check(await ask(0, "x.heli.riders.has(x.remotes['%s'])" % uid[1]) == true and near(await ask(0, "x.remotes['%s'].global_position" % uid[1]), await ask(1, "p.global_position"), 0.3), "Embarque: los demás lo ven sentado en el mismo sitio")
	await ask(1, "net.send('bajar')")
	check(await until(1, "not x.heli.riders.has(p) and p.is_physics_processing()", 3.0) >= 0.0, "Embarque: puede bajar")
	await ask(1, "x.take_off()")
	check((await ask(1, "x.stage")) == 0, "Solo el anfitrión da la salida")
	await ask(0, "put(x.heli.door_point(-1.0))")
	await ask(0, "x._board(net.me)")
	await until(0, "x.heli.is_seated(p)", 4.0)
	await ask(0, "x.take_off()")
	check(await until(1, "x.stage == 1", 2.0) >= 0.0, "Falta uno por subir: cuenta atrás para todos")
	var t := await until(1, "x.heli.is_seated(p)", 14.0)
	check(t > 6.0, "Nadie se queda fuera: al acabar la cuenta va a su asiento", t)
	check(await until(0, "x.stage == 3", 6.0) >= 0.0 and await until(1, "x.stage == 3", 2.0) >= 0.0, "Despegue: portones cerrados y cinemática para todos")
	await wait(6.0)
	var h := await all("x.heli.height()")
	check(h[0] > 8.0 and absf(h[0] - h[1]) < 2.5, "Despegue: todos lo ven a la misma altura", h)
	for i in n:
		check(await until(i, "coop != null", 25.0) >= 0.0, "Viaje: el juego %d llega a la granja" % (i + 1))


func near(a: Variant, b: Variant, d: float) -> bool:
	return a is Vector3 and b is Vector3 and (a as Vector3).distance_to(b) < d


# ------------------------------------------------------------------ pruebas

func test_carga() -> void:
	check((await all("coop.remotes.size()")).all(func(v: Variant) -> bool: return v == n - 1), "Cada uno ve a sus compañeros")
	var pk := await all("coop._pickups().map(coop.target_id)")
	check(pk.all(func(v: Variant) -> bool: return v == pk[0]) and not (pk[0] as Array).is_empty(), "Los mismos botiquines y latas para todos", pk)
	check((await ask(0, "remote('%s').weapons.weapons.size()" % uid[1])) == 2, "El anfitrión sabe qué armas lleva el otro")


func test_mueve() -> void:
	await ask(1, "put(Vector3(0, 0, 22), Vector3(10, 1.6, 22))")
	await wait(0.6)
	await ask(1, "set_on(self, 'walk', Vector3(8, 0, 22))")
	var top := 0.0
	var worst := 0.0
	for i in 30:
		var a: Vector3 = await ask(1, "p.global_position")
		var b: Vector3 = await ask(0, "remote('%s').global_position" % uid[1])
		worst = maxf(worst, a.distance_to(b))
		top = maxf(top, await ask(0, "remote('%s').move.speed" % uid[1]))
		await wait(0.05)
	await ask(1, "halt()")
	await wait(0.5)
	var at := [await ask(1, "p.global_position"), await ask(0, "remote('%s').global_position" % uid[1])]
	check(near(at[0], at[1], 0.15), "Movimiento: al parar, el anfitrión lo ve en el mismo sitio", at)
	check(worst < 2.5 and top > 3.0, "Movimiento: mientras corre lo ve a menos de 2,5 m", [worst, top])
	print("      retraso máximo corriendo: %.2f m" % worst)
	if n > 2:
		check(near(at[0], await ask(2, "remote('%s').global_position" % uid[1]), 0.15), "Movimiento: un invitado ve a otro invitado")


func test_zombis() -> void:
	await ask(0, "clear()")
	var ids := []
	for t: String in ["normal", "perro", "granjero", "quimico", "panzer", "explosivo"]:
		var id: Variant = await ask(0, "spawn('%s', Vector3(%d, 0, 30))" % [t, ids.size() * 3 - 6])
		ids.append(id)
	await wait(2.5)
	for i in range(1, n):
		var a: Dictionary = await ask(0, "zombies()")
		var b: Dictionary = await ask(i, "zombies()")
		var worst := 0.0
		for id: Variant in a:
			worst = maxf(worst, (a[id][0] as Vector3).distance_to(b[id][0]) if b.has(id) else 99.0)
		check(a.size() == b.size() and a.size() == 6 and worst < 1.6, "Zombis: el juego %d ve los mismos seis, en su sitio" % (i + 1), [a, b])
		check(a.keys().all(func(k: Variant) -> bool: return b.has(k) and a[k][2] == b[k][2]), "Zombis: y de la misma clase")
	await ask(0, "clear()")
	await wait(1.8)
	check((await ask(1, "zombies()")).is_empty(), "Zombis: si desaparecen, desaparecen para todos")


func test_disparo() -> void:
	await ask(0, "clear()")
	await ask(0, "put(Vector3(-20, 0, 20))")
	var id: int = await ask(0, "spawn('normal', Vector3(0, 0, 30))")
	await ask(0, "freeze(%d)" % id)
	await until(1, "zombie(%d) != null" % id)
	await ask(1, "put(Vector3(0, 0, 22))")
	await wait(0.5)
	var hp: float = await ask(0, "zombie(%d).health" % id)
	await ask(1, "set_on(self, 'aim', true)")
	await wait(0.2)
	await ask(1, "set_on(self, 'fire', true)")
	var t := await until(0, "zombie(%d) == null or zombie(%d).health < %f" % [id, id, hp])
	check(t >= 0.0, "Disparo de un invitado: hiere al zombi del anfitrión")
	check(await until(0, "zombie(%d) == null or not zombie(%d).alive" % [id, id], 12.0) >= 0.0, "...y lo mata")
	check(await until(1, "zombie(%d) == null or not zombie(%d).alive" % [id, id], 3.0) >= 0.0, "...también en su pantalla")
	await ask(1, "set_on(self, 'fire', false)")
	await ask(1, "set_on(self, 'aim', false)")
	var s: Dictionary = await ask(0, "coop.stats.row('%s')" % uid[1])
	check(s["kills"] == 1 and s["dealt"] >= hp * 0.9 and s["dealt"] <= hp * 1.6, "...y se le apunta a él", s)
	id = await ask(0, "spawn('normal', Vector3(-20, 0, 28))")
	await ask(0, "freeze(%d)" % id)
	await until(1, "zombie(%d) != null" % id)
	await ask(0, "set_on(self, 'aim', true)")
	await ask(0, "set_on(self, 'fire', true)")
	var seen := false
	for i in 20:
		seen = seen or await ask(1, "remote('%s').remote_weapons.held" % uid[0]) == true
		await wait(0.04)
	check(seen, "Los demás ven disparar al anfitrión")
	check(await until(1, "zombie(%d) == null or not zombie(%d).alive" % [id, id], 12.0) >= 0.0, "Un zombi del anfitrión muere también en el otro juego")
	await ask(0, "set_on(self, 'fire', false)")
	await ask(0, "set_on(self, 'aim', false)")
	# trampas sencillas
	id = await ask(0, "spawn('panzer', Vector3(0, 0, 34))")
	await ask(0, "freeze(%d)" % id)
	await wait(0.3)
	hp = await ask(0, "zombie(%d).health" % id)
	await ask(1, "net.send('golpes', [[[%d, 999999.0, true, Vector3(0, 1, 34), 'bala', Vector3()]]])" % id)
	await ask(1, "net.send('golpes', ['basura'])")
	await ask(1, "net.send('usa', [3, null])")
	await ask(1, "net.send('tabla', [])")
	await wait(0.6)
	var h2: Variant = await ask(0, "zombie(%d).health" % id)
	check(h2 is float and hp - h2 <= 700.5, "Un golpe imposible se recorta y la basura se ignora", [hp, h2])
	await ask(0, "clear()")


func test_armas() -> void:
	var ids := []
	for i in 2:
		await ask(1, "p.weapons.select(%d)" % (1 - i))
		await wait(0.9)
		var a: Variant = await ask(1, "p.weapons.weapon().id")
		var b: Variant = await ask(0, "remote('%s').weapons.weapon().id" % uid[1])
		ids.append(a)
		check(a == b, "Arma en la mano: los demás ven la que lleva (%s)" % a, [a, b])
	check(ids[0] != ids[1], "...y el cambio de arma", ids)


func test_casa() -> void:
	# la puerta la abre quien se acerca, y la ven todos
	var i: int = await ask(0, "door_index()")
	var at: Vector3 = await ask(0, "coop._movables()[%d].global_position" % i)
	await ask(0, "put(Vector3(-20, 0, 20))")
	await ask(1, "put(Vector3(-20, 0, 24))")
	await wait(1.5)
	await ask(1, "put(Vector3(%f, %f, %f))" % [at.x, at.y, at.z + 1.2])
	await wait(1.4)
	var s := await all("coop.house_state()['d'][%d]" % i)
	check(s.all(func(v: Variant) -> bool: return str(v) == str(s[0])), "Puerta: igual en todos", s)
	var w: int = await ask(0, "window_index()")
	await ask(1, "coop._movables()[%d].smash()" % w)
	await wait(0.8)
	var b := await all("coop._movables()[%d].broken" % w)
	check(b.all(func(v: Variant) -> bool: return v == true), "Ventana: rota por un invitado, rota para todos", b)


func test_civiles() -> void:
	await ask(0, "clear()")
	var c: Vector3 = await ask(0, "x.refuge.civilians[0].global_position")
	await ask(1, "put(Vector3(%f, %f, %f))" % [c.x + 1.0, c.y, c.z])
	await wait(0.6)
	await ask(1, "use('c0', 'follow')")
	check(await until(0, "x.refuge.civilians[0].order == 'follow'") >= 0.0, "Civil: un invitado le ordena seguirle")
	check(await ask(0, "x.refuge.civilians[0].leader == remote('%s')" % uid[1]) == true, "...y sigue a él, no al anfitrión")
	check(await until(1, "x.refuge.civilians[0].leader == p") >= 0.0, "...y él lo sabe")
	await wait(0.5)
	var at := [await ask(0, "x.refuge.civilians[0].global_position"), await ask(1, "x.refuge.civilians[0].global_position")]
	check(near(at[0], at[1], 0.6), "Civil: en el mismo sitio para todos", at)
	await ask(0, "x.refuge.civilians[1].take_damage(30.0, Vector3())")
	await wait(0.5)
	var h := await all("x.refuge.civilians[1].health")
	check(absf(h[0] - h[1]) < 0.3 and h[0] < 99.0, "Civil: la misma vida para todos", h)
	await ask(1, "use('c0', 'stay')")


func test_tablones() -> void:
	await ask(0, "x.refuge.protect(true)")
	var i := 0
	var at: Vector3 = await ask(1, "x.refuge.barricades[0].interact_point()")
	await ask(1, "put_near_board(0)")
	await wait(0.5)
	await ask(1, "x.refuge.hands.start(x.refuge.barricades[0])")
	check(await until(0, "x.refuge.barricades[0].count() > 0", 9.0) >= 0.0, "Tablón de un invitado: lo pone el anfitrión", at)
	check(await until(1, "x.refuge.barricades[0].count() > 0", 3.0) >= 0.0, "...y lo ve quien lo clavó")
	await wait(0.4)
	var c := await all("x.refuge.barricades[%d].count()" % i)
	check(c.all(func(v: Variant) -> bool: return v == c[0]), "...ni uno más ni uno menos", c)


func test_cosas() -> void:
	var name_: String = await ask(0, "medkit_pickup()")
	await ask(0, "set_on(x.kit, 'medkits', 0)")
	await ask(0, "set_on(coop.kits['%s'], 'medkits', 0)" % uid[1])
	await ask(0, "coop._send_kit('%s')" % uid[1])
	var at: Vector3 = await ask(0, "coop.target_of('%s').global_position" % name_)
	await ask(0, "put(Vector3(%f, %f, %f))" % [at.x + 0.6, at.y, at.z])
	await ask(1, "put(Vector3(%f, %f, %f))" % [at.x - 0.6, at.y, at.z])
	await wait(0.6)
	var before := await all("x.kit.medkits")
	# los dos a la vez
	tell(1, "use('%s', 'take')" % name_)
	tell(0, "use('%s', 'take')" % name_)
	for i in 2:
		while peers[i].get_available_packet_count() == 0:
			await get_tree().process_frame
		peers[i].get_var()
	await wait(0.8)
	var after := await all("x.kit.medkits")
	check(after[0] + after[1] == before[0] + before[1] + 1, "Botiquín cogido por dos a la vez: solo se lo lleva uno", [before, after])
	check(await ask(1, "coop.target_of('%s') == null" % name_) == true and await ask(0, "coop.target_of('%s') == null" % name_) == true, "...y desaparece para todos")
	# caja del helicóptero
	await ask(0, "drop_here(Vector3(4, 0, 24))")
	check(await until(1, "x.supplies.crates.size() > 0", 25.0) >= 0.0, "Suministros: la caja aparece en todos")
	check(await until(0, "x.supplies.crates[0].on_ground", 30.0) >= 0.0, "Suministros: llega al suelo")
	check(await until(1, "x.supplies.crates[0].on_ground", 5.0) >= 0.0, "...también en el otro")
	var ca := await all("x.supplies.crates[0].global_position")
	check(near(ca[0], ca[1], 0.8), "Suministros: en el mismo sitio", ca)
	await ask(1, "put(Vector3(%f, 0, %f))" % [ca[0].x + 1.4, ca[0].z])
	await wait(0.5)
	await ask(1, "use('k%d', 'open')" % (await ask(0, "x.supplies.crates[0].id")))
	check(await until(0, "x.supplies.crates[0].is_open") >= 0.0 and await until(1, "x.supplies.crates[0].is_open") >= 0.0, "Suministros: la abre el invitado y se abre en los dos")


## Dar un botiquín en mano: lo atrapa al vuelo, cambia de dueño una sola vez y lo saben los dos.
func test_lanzar() -> void:
	await ask(0, "clear()")
	for i in 2:
		await ask(i, "put(Vector3(%d, 0, 24), Vector3(%d, 1.1, 24))" % [i * 5, 5 - i * 5])
	for way: Array in [[0, 1], [1, 0]]:
		var a: int = way[0]
		var b: int = way[1]
		var L := "Lanzar del %s: " % ("anfitrión al invitado" if a == 0 else "invitado al anfitrión")
		await _medkits(1, 0) if a == 0 else await _medkits(0, 1)
		await wait(0.7)
		check(await until(a, "coop.hand_over.target == '%s' and coop.hand_over.can_throw()" % uid[b], 2.0) >= 0.0, L + "apuntando sale el botón", await ask(a, "[coop.hand_over.target, coop.hand_over.blocked]"))
		var before: int = await ask(b, "coop.hand_over.hand.catches")
		await ask(a, "tap_throw()")
		check(await until(b, "coop.hand_over.hand.visible and not p.arms.left.visible and p.arms.right.visible", 1.5) >= 0.0, L + "el otro saca la mano sin soltar el arma")
		check(await until(b, "coop.hand_over.hand.catches == %d" % (before + 1), 1.5) >= 0.0, L + "lo atrapa")
		check(await until(b, "x.kit.medkits == 1", 0.4) >= 0.0, L + "lo tiene en el inventario al atraparlo")
		check(await until(a, "x.kit.medkits == 0", 0.6) >= 0.0, L + "y a quien lo lanza se le descuenta")
		await wait(0.7)
		check(await ask(b, "p.arms.left.visible and not coop.hand_over.hand.visible") == true, L + "la mano vuelve al arma")
		check((await ask(0, "x.kit.medkits + coop.kits['%s'].medkits" % uid[1])) == 1, L + "ni se duplica ni se pierde")
	# lleno
	await _medkits(1, 1)
	await wait(0.7)
	check(await until(1, "coop.hand_over.blocked == 'LLENO'", 2.0) >= 0.0, "Lanzar: con el inventario lleno, el botón lo dice")
	await ask(1, "net.send('lanza', ['%s', 'medkit'])" % uid[0])
	await ask(1, "net.send('lanza', ['%s', 'cosa'])" % uid[0])
	await ask(1, "net.send('lanza', [3])")
	await wait(0.8)
	check((await ask(0, "[x.kit.medkits, coop.kits['%s'].medkits]" % uid[1])) == [1, 1], "...y aunque se pida, no se entrega")
	# dos avisos seguidos con uno solo, y mal apuntado
	await _medkits(0, 1)
	await wait(0.7)
	for i in 2:
		await ask(1, "net.send('lanza', ['%s', 'medkit'])" % uid[0])
	await wait(0.9)
	check((await ask(0, "[x.kit.medkits, coop.kits['%s'].medkits]" % uid[1])) == [1, 0], "Lanzar: pedirlo dos veces entrega uno", await ask(0, "[x.kit.medkits, coop.kits['%s'].medkits]" % uid[1]))
	await _medkits(0, 1)
	await ask(1, "face(Vector3(20, 1, 24))")
	await wait(0.7)
	await ask(1, "net.send('lanza', ['%s', 'medkit'])" % uid[0])
	await wait(0.8)
	check((await ask(0, "[x.kit.medkits, coop.kits['%s'].medkits]" % uid[1])) == [0, 1] and (await ask(1, "coop.hand_over.target")) == "", "Lanzar: sin apuntarle no sale")
	# el que recibe cae con el botiquín en el aire
	await ask(1, "face(Vector3(0, 1.1, 24))")
	await wait(0.6)
	await ask(1, "tap_throw()")
	await until(0, "not coop.hand_over._pending.is_empty()", 1.0)
	await ask(0, "x.down.fall()")
	await wait(0.8)
	check((await ask(0, "[x.kit.medkits, coop.kits['%s'].medkits]" % uid[1])) == [0, 1] and (await ask(1, "x.kit.medkits")) == 1, "Lanzar: si el otro cae antes de cogerlo, se conserva")
	await ask(0, "x.down.interact('revive', coop.remotes['%s'])" % uid[1])
	await wait(0.5)


## Soltar, coger, cambiar de arma, vendar y empujar entre dos: todo cambia una vez y lo ven igual los dos.
func test_equipo() -> void:
	await ask(0, "clear()")
	await ask(0, "put(Vector3(0, 0, 24), Vector3(2, 1.1, 24))")
	await ask(1, "put(Vector3(1.8, 0, 24), Vector3(0, 1.1, 24))")
	for k: Array in [["pills", 1, 3], ["adrenaline", 0, 2]]:
		await ask(0, "set_on(x.kit, '%s', %d)" % [k[0], k[1]])
		await ask(0, "set_on(coop.kits['%s'], '%s', %d)" % [uid[1], k[0], k[2]])
	await ask(0, "coop._send_kit('%s')" % uid[1])
	await wait(0.6)
	# soltar y coger
	var n: Array = await all("coop._pickups().size()")
	await ask(1, "x.gear.drop_item('pills')")
	check(await until(0, "coop._pickups().size() == %d" % (n[0] + 1)) >= 0.0 and await until(1, "coop._pickups().size() == %d" % (n[0] + 1)) >= 0.0, "Soltar: lo que deja el invitado aparece en los dos", n)
	check((await ask(0, "coop.kits['%s'].pills" % uid[1])) == 2 and (await ask(1, "x.kit.pills")) == 2, "...y se le descuenta en los dos")
	var name_: String = await ask(0, "coop.target_id(coop._pickups()[-1])")
	var at: Array = [await ask(0, "coop.target_of('%s').global_position" % name_), await ask(1, "coop.target_of('%s').global_position" % name_)]
	check(near(at[0], at[1], 0.1), "...en el mismo sitio", at)
	tell(1, "use('%s', 'take')" % name_)
	tell(0, "use('%s', 'take')" % name_)
	for i in 2:
		while peers[i].get_available_packet_count() == 0:
			await get_tree().process_frame
		peers[i].get_var()
	await wait(0.8)
	check((await ask(0, "x.kit.pills + coop.kits['%s'].pills" % uid[1])) == 4 and (await ask(1, "coop.target_of('%s') == null" % name_)) == true, "Coger: los dos a la vez y se lo lleva uno solo", [await ask(0, "x.kit.pills"), await ask(1, "x.kit.pills")])
	# adrenalina en mano y lanzada
	await ask(1, "x.medkit.equip('adrenaline')")
	check(await until(0, "coop.remotes['%s'].item == 3" % uid[1], 2.0) >= 0.0, "En la mano: el otro ve que lleva la adrenalina")
	await until(1, "coop.hand_over.can_throw()", 2.0)
	await ask(1, "tap_throw()")
	check(await until(0, "x.kit.adrenaline == 1", 2.0) >= 0.0 and await until(1, "x.kit.adrenaline == 1", 2.0) >= 0.0, "Lanzar: también la adrenalina que se lleva en la mano")
	await ask(1, "x.medkit.stow()")
	# cambiar de arma
	var had: String = await ask(1, "p.weapons.weapons[0].id")
	await ask(1, "set_on(p.weapons.weapons[0], 'stock', 123)")
	name_ = await ask(0, "gun_here(Vector3(1.0, 0, 24.4), 'scar', 4, 9)")
	check(await until(1, "coop.target_of('%s') != null" % name_) >= 0.0, "Arma en el suelo: la ven los dos")
	await ask(1, "use('%s', 'take')" % name_)
	check(await until(1, "p.weapons.weapons[0].id == 'scar' and p.weapons.weapons[0].mag == 4 and p.weapons.weapons[0].reserve == 9") >= 0.0, "Cambiar de arma: el invitado la tiene con su munición")
	check(await until(0, "coop.remotes['%s'].weapons.weapons[0].id == 'scar'" % uid[1]) >= 0.0, "...el anfitrión se la ve en las manos")
	await wait(0.7)
	var left := await all("[coop.target_of('%s').weapon['id'], coop.target_of('%s').weapon['stock']]" % [name_, name_])
	check(left[0] == [had, 123] and left[1] == [had, 123], "...y la suya queda en el suelo con las balas que tenía, en los dos", left)
	await ask(0, "use('%s', 'take')" % name_)
	check((await ask(0, "[p.weapons.weapons[0].id, p.weapons.weapons[0].stock]")) == [had, 123], "Y el compañero se la puede quedar")
	check(await until(1, "coop.remotes['%s'].weapons.weapons[0].id == '%s'" % [uid[0], had]) >= 0.0, "...y se le ve")
	# vendar
	await _medkits(1, 1)
	await ask(0, "set_on(p, 'health', 30.0)")
	await wait(0.5)
	await ask(1, "x.gear._start(coop.downs['%s'], 'heal')" % uid[0])
	check(await until(0, "p.health >= 80.0", 6.0) >= 0.0, "Curar: el invitado venda al anfitrión", await ask(0, "p.health"))
	check(await until(1, "x.kit.medkits == 0", 2.0) >= 0.0 and (await ask(0, "coop.kits['%s'].medkits" % uid[1])) == 0, "...y gasta su botiquín")
	await ask(1, "set_on(p, 'health', 30.0)")
	await wait(0.5)
	await ask(0, "x.gear._start(coop.downs['%s'], 'heal')" % uid[1])
	check(await until(1, "p.health >= 80.0", 6.0) >= 0.0 and await until(0, "coop.remotes['%s'].health >= 79.0" % uid[1], 2.0) >= 0.0, "Curar: y el anfitrión al invitado", await ask(1, "p.health"))
	await _medkits(0, 1)
	await ask(0, "hurt_civilian(0, Vector3(1.8, 0, 22.8), 20.0)")
	await wait(1.0)
	await ask(1, "x.gear._start(x.refuge.civilians[0], 'heal')")
	check(await until(0, "x.refuge.civilians[0].health >= 69.0", 6.0) >= 0.0, "Curar: el invitado venda a un civil", await ask(0, "x.refuge.civilians[0].health"))
	check(await until(1, "x.refuge.civilians[0].health >= 69.0", 2.0) >= 0.0, "...y lo ven los dos")
	await ask(0, "x.refuge.civilians[0].set_process_mode(0)")
	# pastillas del invitado
	await until(1, "not x.medkit.is_working()", 3.0)
	await ask(1, "set_on(p, 'health', 40.0)")
	await wait(0.5)
	await ask(1, "x.medkit.start('pills')")
	check(await until(0, "coop.remotes['%s'].health >= 88.0" % uid[1], 5.0) >= 0.0, "Pastillas de un invitado: el anfitrión lo acepta")
	# empujar
	var was: Vector3 = await ask(1, "p.global_position")
	await ask(0, "put(Vector3(%f, 0, %f), Vector3(%f, 1.1, %f))" % [was.x - 1.2, was.z, was.x, was.z])
	await wait(0.5)
	check(await ask(0, "x.gear.push()") == true, "Empujar: se puede con un compañero pegado")
	await wait(0.6)
	var now: Vector3 = await ask(1, "p.global_position")
	check(now.x > was.x + 0.3, "...y se aparta en su móvil", [was, now])


## Botiquines del anfitrión y del primer invitado.
func _medkits(host: int, guest: int) -> void:
	await ask(0, "set_on(x.kit, 'medkits', %d)" % host)
	await ask(0, "set_on(coop.kits['%s'], 'medkits', %d)" % [uid[1], guest])
	await ask(0, "coop._send_kit('%s')" % uid[1])


func test_abatido() -> void:
	await ask(0, "clear()")
	await ask(0, "put(Vector3(0, 0, 24))")
	await ask(1, "put(Vector3(1.2, 0, 24))")
	await ask(1, "set_on(self, 'god', false)")
	await ask(1, "set_on(p, 'invulnerable', false)")
	await wait(0.4)
	var hp: float = await ask(1, "p.health")
	await ask(0, "remote('%s').take_damage(20.0, Vector3())" % uid[1])
	await wait(0.5)
	var h: Array = [await ask(1, "p.health"), await ask(0, "remote('%s').health" % uid[1])]
	check(h[0] < hp - 5.0 and absf(h[0] - h[1]) < 1.0, "Un zombi del anfitrión hiere al invitado", [hp, h])
	await ask(0, "remote('%s').take_damage(500.0, Vector3())" % uid[1])
	check(await until(0, "coop.downs['%s'].down" % uid[1]) >= 0.0, "Abatido: lo saben los dos")
	check(await ask(1, "x.down.down and p.weapons.locked") == true, "...y no puede disparar")
	await wait(0.3)
	await ask(0, "revive('%s')" % uid[1])
	check(await until(1, "x.down.helpers.size() == 1 and x.down.down", 2.0) >= 0.0, "Reanimar: el caído sabe que le están ayudando y aún no está en pie")
	check(await until(1, "not x.down.down and p.health > 39.0", 7.0) >= 0.0, "Reanimado por su compañero con el 40 %", await ask(1, "p.health"))
	await wait(0.4)
	check(absf((await ask(0, "remote('%s').health" % uid[1])) - 40.0) < 1.0, "...y el anfitrión lo ve igual", await ask(0, "remote('%s').health" % uid[1]))
	# y al revés: cae el anfitrión y lo levanta el invitado
	await ask(0, "x.down.fall()")
	check(await until(1, "coop.downs['%s'].down" % uid[0]) >= 0.0, "Cae el anfitrión: el otro lo ve")
	await ask(1, "net.send('usa', ['j%s', 'revive'])" % uid[0])
	await wait(0.6)
	check(await ask(0, "x.down.down") == true, "Reanimar: pedirlo sin haber dado la mano no vale")
	await ask(1, "revive('%s')" % uid[0])
	check(await until(0, "coop.remotes['%s'].reviving" % uid[1], 2.0) >= 0.0, "Reanimar: los demás ven el gesto")
	await ask(1, "p.damaged.emit(1.0, Vector3())")
	await wait(0.5)
	check(await ask(0, "x.down.down and x.down.helpers.is_empty()") == true, "Reanimar: un golpe lo corta también en el anfitrión")
	await ask(1, "revive('%s')" % uid[0])
	check(await until(0, "not x.down.down", 7.0) >= 0.0, "...y el invitado lo reanima")
	check((await ask(0, "coop.stats.row('%s')['revives']" % uid[1])) >= 1, "...y se le apunta")
	await ask(1, "x.kit.receive({'id': 'medkit', 'amount': 1})")
	await ask(0, "set_on(coop.kits['%s'], 'medkits', 1)" % uid[1])
	await ask(1, "set_on(p, 'health', 30.0)")
	await wait(0.4)
	await ask(1, "x.medkit.start()")
	check(await until(0, "remote('%s').health > 60.0" % uid[1], 8.0) >= 0.0, "Botiquín de un invitado: el anfitrión lo acepta", await ask(0, "remote('%s').health" % uid[1]))
	await ask(1, "set_on(p, 'health', 100.0)")
	await wait(0.4)
	check((await ask(0, "remote('%s').health" % uid[1])) < 95.0, "Curarse sin botiquín: el anfitrión no se lo cree", await ask(0, "remote('%s').health" % uid[1]))
	await ask(1, "set_on(self, 'god', true)")


func test_muerto() -> void:
	await ask(0, "clear()")
	await ask(1, "x.down.fall()")
	await until(0, "coop.downs['%s'].down" % uid[1])
	await ask(0, "set_on(coop.downs['%s'], 'left', 0.3)" % uid[1])
	check(await until(1, "x.down.dead") >= 0.0, "Muerte definitiva: cuando se acaba el tiempo del anfitrión")
	check(await until(1, "x.spectator.visible", 4.0) >= 0.0, "...y pasa a espectador")
	await ask(0, "x.squad.on_wave_started(2)")
	check(await until(1, "not x.down.dead and p.health > 39.0") >= 0.0, "Oleada siguiente: reaparece con el 40 %")
	await wait(0.4)
	var at := [await ask(1, "p.global_position"), await ask(0, "remote('%s').global_position" % uid[1])]
	check(near(at[0], at[1], 0.5), "...en el refugio, y lo ven ahí", at)


func test_oleadas() -> void:
	await ask(0, "clear()")
	await ask(0, "x.refuge.protect(true)")
	await ask(0, "set_on(x.waves, 'process_mode', 0)")
	await ask(0, "wave(3)")
	check(await until(1, "x.refuge.game.wave == 3 and x.refuge.game.state == 'wave'") >= 0.0, "Oleada 3 en los dos")
	await wait(4.0)
	var r := await all("x.waves.remaining()")
	check(absi(r[0] - r[1]) <= 1 and r[0] > 0, "Los mismos zombis por delante", r)
	var d := await all("x.night.goal")
	check(is_equal_approx(d[0], d[1]), "La misma luz", d)


func test_corte() -> void:
	await wait(1.0)
	await ask(1, "boom()")
	check(await until(0, "remote('%s').away" % uid[1]) >= 0.0, "Corte: el anfitrión lo aparta")
	var t := await until(1, "net.state == 2 and not coop.missing", 15.0)
	check(t >= 0.0, "...y vuelve solo")
	print("      vuelve en %.1f s" % t)
	check(await until(0, "not remote('%s').away" % uid[1]) >= 0.0, "...a su sitio")
	await wait(1.5)
	var a: Dictionary = await ask(0, "zombies()")
	var b: Dictionary = await ask(1, "zombies()")
	check(absi(a.size() - b.size()) <= 1, "...con los mismos zombis", [a.size(), b.size()])


func test_anfitrion() -> void:
	if n < 3:
		print("      (con dos jugadores se prueba en «final»)")
		return
	var before: Dictionary = await ask(1, "zombies()")
	var w: int = await ask(1, "x.refuge.game.wave")
	await ask(0, "quit()")
	var t := await until(1, "net.is_host", 20.0)
	check(t >= 0.0, "Se cae el anfitrión: el siguiente ocupa su puesto")
	print("      tarda %.1f s" % t)
	check(await until(2, "net.state == 2 and not coop.missing", 15.0) >= 0.0, "...y los demás siguen con él")
	await wait(1.5)
	check((await ask(1, "x.refuge.game.wave")) == w and (await ask(1, "x.refuge.game.state")) != "finished", "...en la misma oleada")
	var a: Dictionary = await ask(1, "zombies()")
	var b: Dictionary = await ask(2, "zombies()")
	check(a.size() > 0 and absi(a.size() - b.size()) <= 1, "...con los zombis que había", [before.size(), a.size(), b.size()])
	var p0: Dictionary = a
	await wait(1.5)
	var p1: Dictionary = await ask(1, "zombies()")
	check(p0.keys().any(func(k: Variant) -> bool: return p1.has(k) and (p1[k][0] as Vector3).distance_to(p0[k][0]) > 0.3), "...que siguen moviéndose", [p0, p1])
	peers.remove_at(0)
	pids.remove_at(0)
	uid.remove_at(0)
	n -= 1


## Última oleada superada y el helicóptero en tierra, en todos los juegos.
func _rescue() -> void:
	for i in n:
		await ask(i, "p.set('invulnerable', true)")
	await ask(0, "set_on(x.waves, 'process_mode', 0)")
	await ask(0, "x.refuge.protect(true)")
	await ask(0, "x.waves.begin(10)")
	await ask(0, "x.director.queue.clear()")
	await ask(0, "clear()")
	for i in n:
		check(await until(i, "x.rescue.stage >= 1", 6.0) >= 0.0, "Rescate: el juego %d recibe el aviso" % (i + 1))
	await ask(0, "x.director.queue.clear()")
	await ask(0, "set_on(x.rescue, '_flow', -9999.0)")
	await ask(0, "set_on(x.rescue, 'time', 6.0)")
	for i in n:
		await until(i, "x.rescue.heli != null", 4.0)
	await wait(3.0)
	var at := await all("x.rescue.heli.global_position")
	check(at.all(func(v: Variant) -> bool: return near(v, at[0], 16.0)), "Rescate: todos ven venir al helicóptero por el mismo sitio", at)
	await ask(0, "set_on(x.rescue.heli, 'time', 33.0)")
	await ask(0, "set_on(x.rescue, 'time', 33.0)")
	for i in n:
		check(await until(i, "x.rescue.stage == 3 and x.rescue.heli.on_ground()", 12.0) >= 0.0, "Rescate: en tierra en el juego %d" % (i + 1))
	for i in 4:
		await ask(0, "set_on(x.refuge.civilians[%d], 'global_position', x.rescue.heli.door_point(1.0) + Vector3(%d, 0, -6))" % [i, i + 4])


func _all_aboard(from := 0) -> void:
	for i in range(from, n):
		await ask(i, "put(x.rescue.heli.door_point(%d))" % (1 if i % 2 else -1))
	await wait(0.5)
	for i in range(from, n):
		await ask(i, "use('oporton%d', 'board')" % (1 if i % 2 else -1) if i > 0 else "x.rescue._ask_board(p)")


func _victory() -> void:
	for i in n:
		check(await until(i, "x.rescue.stage == 5 and x.rescue._cam != null", 12.0) >= 0.0, "Rescate: despega en el juego %d" % (i + 1))
	for i in n:
		check(await until(i, "x.refuge.defeat_screen.visible and x.refuge.game.won()", 20.0) >= 0.0, "Rescate: victoria en el juego %d" % (i + 1))
	var s := await all("[x.stats.rescued, x.stats.survivors]")
	check(s.all(func(v: Variant) -> bool: return v == [4, n]), "Rescate: el mismo resultado para todos", s)


func test_rescate() -> void:
	await _rescue()
	await ask(1, "put(x.rescue.heli.door_point(1.0))")
	await wait(0.5)
	await ask(1, "use('oporton1', 'board')")
	check(await until(1, "x.rescue.heli.is_seated(p)", 4.0) >= 0.0, "Rescate: un invitado sube")
	check(await until(0, "x.rescue.heli.is_seated(remote('%s'))" % uid[1], 3.0) >= 0.0, "...y los demás lo ven dentro")
	for i in n:
		check(await until(i, "all_seated()", 15.0) >= 0.0, "Rescate: los cuatro civiles dentro en el juego %d" % (i + 1))
	await ask(1, "net.send('bajar')")
	check(await until(1, "not x.rescue.riding(p) and p.is_physics_processing()", 3.0) >= 0.0, "Rescate: puede volver a bajar")
	await ask(1, "boom()")
	check(await until(1, "net.state == 2 and not coop.missing and x.rescue.stage == 3", 15.0) >= 0.0, "Rescate: quien se corta vuelve con el rescate a medias")
	check(await until(1, "all_seated()", 4.0) >= 0.0, "...y ve a los civiles sentados")
	await _all_aboard()
	await _victory()
	await ask(0, "x.retry()")
	for i in n:
		check(await until(i, "coop.playing and x.refuge.game.state == 'preparing' and x.rescue.stage == 0 and x.rescue._cam == null", 15.0) >= 0.0, "Otra partida tras el rescate: empieza limpia en el juego %d" % (i + 1))


## Se cae el anfitrión con el helicóptero en tierra. Deja la prueba con uno menos.
func test_relevo() -> void:
	if n < 3:
		return
	await _rescue()
	await ask(0, "quit()")
	check(await until(1, "net.is_host", 20.0) >= 0.0, "Relevo durante el rescate: otro lleva la partida")
	await until(2, "net.state == 2 and not coop.missing", 15.0)
	for a: Array in [peers, pids, uid]:
		a.remove_at(0)
	n -= 1
	await ask(0, "x.refuge.protect(true)")
	check((await all("x.rescue.stage")).all(func(v: Variant) -> bool: return v == 3), "...con el helicóptero esperando")
	await _all_aboard()
	await wait(4.0)
	print("      estado ", await all("[x.rescue.stage, x.rescue.missing(), x.rescue.seats, x.rescue.time]"))
	await _victory()


## Capturas de la interfaz (con PANTALLA=1600x720 y xvfb). No comprueba nada.
func test_capturas() -> void:
	await ask(0, "x.refuge.protect(true)")
	await ask(0, "x.night.jump_to(0.5)")
	await ask(1, "put(Vector3(4, 0, 24), Vector3(-6, 1, 40))")
	await ask(2, "put(Vector3(-3, 0, 27), Vector3(0, 1, 40))")
	await ask(0, "put(Vector3(1, 0, 17), Vector3(0, 1.2, 40))")
	for i in 4:
		await ask(0, "freeze(spawn('%s', Vector3(%d, 0, 38)))" % [["normal", "granjero", "perro", "acorazado"][i], i * 4 - 6])
	await ask(1, "set_on(self, 'god', false)")
	await ask(1, "p.set('invulnerable', false)")
	await ask(1, "p.take_damage(45.0, Vector3(0, 0, 40))")
	await wait(1.5)
	await ask(0, "shot('coop_combate')")
	await ask(2, "set_on(self, 'god', false)")
	await ask(2, "p.set('invulnerable', false)")
	await ask(2, "p.take_damage(9999.0, Vector3(0, 0, 40))")
	await ask(1, "put(Vector3(-20, 0, 5))")
	await wait(1.5)
	await ask(0, "shot('coop_abatido')")
	await ask(0, "put(Vector3(-3, 0, 25.5), Vector3(-3, 0.5, 27))")
	await wait(0.5)
	await ask(0, "x.gear._on_revived(coop.downs['%s'])" % uid[2])
	await ask(2, "p.set('invulnerable', true)")
	await _rescue()
	await ask(0, "put(Vector3(-18, 0, 22), Vector3(-38, 2, 36))")
	await wait(0.8)
	await ask(0, "shot('rescate_zona')")
	await ask(0, "put(x.rescue.heli.door_point(1.0) + Vector3(3.4, 0, -3.4), x.rescue.heli.global_position + Vector3(0, 1.5, 0))")
	await wait(4.5)
	await ask(0, "shot('rescate_embarque')")
	await _all_aboard()
	await until(0, "x.rescue.stage == 5", 10.0)
	for t in [2.0, 6.5, 11.0]:
		await until(0, "x.rescue.time > %f" % t, 8.0)
		await ask(0, "shot('rescate_final%d')" % int(t))
	await until(0, "x.refuge.defeat_screen.visible", 10.0)
	await wait(1.2)
	await ask(0, "shot('rescate_resultados')")


## Las diez oleadas seguidas y el rescate, sin tocar la lista de zombis de ninguna. Los descansos, de un segundo.
func test_diez() -> void:
	for i in n:
		await ask(i, "speed(2.0)")
		await ask(i, "put(Vector3(%d, 0, 16), Vector3(0, 1, 40))" % (i * 3 - 5))
		await ask(i, "set_on(self, 'aim', true)")
		await ask(i, "set_on(self, 'fire', true)")
	await ask(0, "x.refuge.protect(true)")
	await ask(0, "set_on(self, 'rushing', true)")
	await ask(0, "set_on(x.waves, 'process_mode', 0)")
	var bad := []
	for w in range(1, 11):
		for i in n:
			if await until(i, "x.refuge.game.wave == %d" % w, 45.0) < 0.0:
				bad.append("juego %d, oleada %d" % [i + 1, w])
		await until(0, "x.director.alive() > 4", 10.0)
		await wait(0.6)
		var c := await all("zombies().size()")
		if (c.max() as int) - (c.min() as int) > 3:
			bad.append("oleada %d, zombis %s" % [w, c])
	check(bad.is_empty(), "Diez oleadas seguidas: los %d juegos van a la vez y ven los mismos zombis" % n, bad)
	for i in n:
		check(await until(i, "x.rescue.stage >= 1", 45.0) >= 0.0, "Tras la décima empieza el rescate en el juego %d" % (i + 1))
	await wait(0.5)
	var s := await all("x.stats.state()['rows']")
	check(s.all(func(v: Variant) -> bool: return str(v) == str(s[0])), "Las mismas estadísticas en todos")
	for id: String in s[0]:
		print("      cuenta ", s[0][id])
	for i in n:
		await ask(i, "set_on(self, 'fire', false)")
		await ask(i, "set_on(self, 'aim', false)")
	await ask(0, "set_on(self, 'rushing', false)")


## Lo que cuesta en este ordenador (sin dibujar) y los datos que gasta, con 8, 16 y 24 zombis.
func test_coste() -> void:
	await ask(0, "x.refuge.protect(true)")
	for i in n:
		await ask(i, "put(Vector3(%d, 0, 16), Vector3(0, 1, 40))" % (i * 3 - 5))
	for z in [0, 8, 16, 24]:
		await ask(0, "clear()")
		for k in z:
			await ask(0, "spawn('%s', Vector3(%d, 0, %d))" % [["normal", "granjero", "perro", "quimico"][k % 4], k % 8 * 5 - 18, 36 + k / 8 * 5])
		await wait(1.0)
		for i in n:
			await ask(i, "measure_from()")
		await wait(5.0)
		print("      zombis %d  [ms, peor, KB/s sube, KB/s baja, MB]  anfitrión %s  invitado %s" % [z, await ask(0, "measured()"), await ask(1, "measured()")])


func test_final() -> void:
	await ask(0, "x.refuge.protect(false)")
	await ask(0, "x.refuge.civilians[2].take_damage(9999.0, Vector3())")
	for i in n:
		check(await until(i, "x.refuge.defeat_screen.visible", 6.0) >= 0.0, "Muere un civil: el juego %d enseña la derrota" % (i + 1))
	var s := await all("x.stats.state()")
	check(s.all(func(v: Variant) -> bool: return str(v) == str(s[0])), "El mismo resumen en todos", s)
	await ask(0, "x.retry()")
	for i in n:
		check(await until(i, "coop.playing and x.refuge.game.state != 'finished' and not x.refuge.defeat_screen.visible", 15.0) >= 0.0, "Otra partida: empieza en el juego %d" % (i + 1))
	check((await ask(1, "coop._pickups().size()")) == (await ask(0, "coop._pickups().size()")), "...con sus botiquines y latas")
	await ask(n - 1, "x.back_to_menu()")
	check(await until(0, "remote('%s') == null" % uid[n - 1]) >= 0.0, "Un jugador se va: deja de estar en la partida")
	check((await ask(0, "x.refuge.game.state")) != "finished", "...y los demás siguen")
