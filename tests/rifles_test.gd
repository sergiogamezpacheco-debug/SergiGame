extends Node
## Pruebas de los fusiles convencionales (AK-47 y M16), en la sala de pruebas y con el HUD de verdad.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/rifles_test.tscn   (ONLY=ak,burst... para algunas)
##
## Se dispara con el WeaponController, el mismo camino que el gesto táctil, y los botones se pulsan con
## toques simulados.

const PARTS := ["cajon", "canon", "guardamanos", "culata", "empunadura", "mira", "cargador", "cierre", "gatillo"]

var main: Node
var player: Player
var ctrl: WeaponController
var failures := 0
var passed := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, what: String, detail := "") -> void:
	if cond:
		passed += 1
		print("OK    " + what)
	else:
		failures += 1
		print("FALLO " + what + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons
	var only := OS.get_environment("ONLY")
	for t in ["registry", "models", "ak", "semi", "burst", "auto", "mode_button", "reload", "switching", "damage", "recoil", "spread", "identity", "attachments", "movement", "animation", "sounds", "casings", "performance"]:
		if only == "" or t in only.split(","):
			await call("test_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ utilidades

func _equip(ids: Array, mode := "") -> Rifle:
	if ctrl.trigger_held:
		ctrl.trigger_up()
	main.arena.stop()
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.respawn()
	player.invulnerable = true
	player.global_position = Vector3(0, 0.05, 6)
	player.velocity = Vector3.ZERO
	var list: Array[Weapon] = []
	for id: String in ids:
		var w := WeaponRegistry.create(id)
		w.refill()
		w.prepare(ctrl)
		list.append(w)
	ctrl.weapons = list
	ctrl.current = 0
	ctrl.cooldown = 0.0
	ctrl.buffered_press = 0.0
	if mode != "":
		(list[0] as Rifle).set_mode(mode)
	ctrl.weapon_changed.emit(0)
	_aim_at(Vector3(0, 1.5, -30))
	await _frames(14)
	return list[0] as Rifle


func _aim_at(point: Vector3) -> void:
	var d := point - player.camera.global_position
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0, 0)


func _dummy(kind: String, pos: Vector3, hp := 50000.0) -> Enemy:
	var e := Arena.create_enemy(kind)
	e.player = player
	main.arena.add_child(e)
	e.global_position = pos
	main.arena.alive_enemies.append(e)
	e.max_health = hp
	e.health = hp
	e.set_physics_process(false)
	return e


func _free(e: Enemy) -> void:
	if is_instance_valid(e):
		main.arena.alive_enemies.erase(e)
		e.queue_free()


## Dispara manteniendo el gatillo n fotogramas y devuelve cuántos tiros han salido.
func _hold(n: int) -> int:
	var before := ctrl.shots_fired
	ctrl.trigger_down()
	await _frames(n)
	ctrl.trigger_up()
	return ctrl.shots_fired - before


func _touch(pos: Vector2, down: bool, index := 5) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


# ------------------------------------------------------------------ pruebas

func test_registry() -> void:
	var ids := WeaponRegistry.ids()
	check(ids.slice(-2) == ["ak47", "m16"] and ids.size() == 11, "Registro: los dos fusiles se añaden detrás de las armas que ya había", str(ids))
	check(not WeaponRegistry.locked("ak47") and not WeaponRegistry.locked("m16"), "Registro: disponibles sin desbloqueo")
	check(not ProgressionCatalog.weapon_upgrades.has("ak47") and not ProgressionCatalog.weapon_upgrades.has("m16"), "Registro: sin precios ni mejoras inventadas")
	Settings.values["equipped_weapons"] = ["ak47", "m16", "katana", "voltaico"]
	check(WeaponRegistry.create_equipped().map(func(w: Weapon) -> String: return w.id) == ["voltaico", "katana", "ak47", "m16"], "Registro: se equipan junto a las legendarias")
	Settings.values["equipped_weapons"] = Settings.DEFAULTS["equipped_weapons"].duplicate()
	check(not "ak47" in Settings.DEFAULTS["equipped_weapons"], "Registro: no cambian el equipamiento de serie")


func test_models() -> void:
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id])
		var tris := 0
		for p: MeshInstance3D in w.model.parts.values():
			for s in p.mesh.get_surface_count():
				tris += p.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
		check(PARTS.all(func(n: String) -> bool: return w.model.parts.has(n)), "%s: cada pieza en su nodo" % w.display_name, str(w.model.parts.keys()))
		check(RifleConfig.SLOTS.keys().all(func(n: String) -> bool: return w.model.anchors.has(n)) and w.model.anchors.has("boca") and w.model.anchors.has("expulsion"), "%s: puntos de anclaje para todos los accesorios" % w.display_name)
		check(tris > 4000 and tris < 13000, "%s: modelo detallado y apto para móvil" % w.display_name, "%d triángulos" % tris)
		check(w.shape.size() > 10 and Geometry2D.triangulate_polygon(PackedVector2Array(w.shape)).size() > 0, "%s: silueta propia para la rueda" % w.display_name)


func test_ak() -> void:
	var w := await _equip(["ak47"])
	check(w.automatic and w.modes == ["auto"] and not w.has_special, "AK-47: solo automático, sin botón de modo")
	var n := await _hold(120)
	check(absi(n - 18) <= 1, "AK-47: 9 disparos por segundo al mantener", "%d en 2 s" % n)
	var before := ctrl.shots_fired
	await _frames(20)
	check(ctrl.shots_fired == before, "AK-47: al soltar deja de disparar")
	check(w.mag == 30 - n, "AK-47: gasta una bala por disparo", "%d" % w.mag)


func test_semi() -> void:
	var w := await _equip(["m16"], "semi")
	var n := await _hold(60)
	check(n == 1 and w.mag == 29, "M16 semi: un disparo por pulsación aunque se mantenga", str(n))
	n = 0
	for i in 5:
		n += await _hold(3)
		await _frames(6)
	check(n == 5, "M16 semi: cinco toques, cinco disparos", str(n))
	# Toque rápido en la pantalla: el gesto de siempre para armas semiautomáticas.
	var before := ctrl.shots_fired
	await _frames(20)
	_touch(Vector2(800, 200), true)
	_touch(Vector2(800, 200), false)
	await _frames(3)
	check(ctrl.shots_fired == before + 1, "M16 semi: un toque rápido en la pantalla dispara una vez", str(ctrl.shots_fired - before))


func test_burst() -> void:
	var w := await _equip(["m16"], "rafaga")
	var n := await _hold(60)
	check(n == 3 and w.mag == 27, "M16 ráfaga: tres disparos por pulsación aunque se mantenga", str(n))
	var before := ctrl.shots_fired
	ctrl.trigger_down()
	ctrl.trigger_up()
	check(ctrl.shots_fired == before + 1, "M16 ráfaga: la primera bala sale al instante")
	await _frames(30)
	check(ctrl.shots_fired == before + 3, "M16 ráfaga: se completa aunque se suelte enseguida", str(ctrl.shots_fired - before))
	before = ctrl.shots_fired
	for i in 4:      # toques más rápidos que la ráfaga
		ctrl.trigger_down()
		ctrl.trigger_up()
		await _frames(3)
	await _frames(60)
	check((ctrl.shots_fired - before) % 3 == 0 and ctrl.shots_fired - before <= 6, "M16 ráfaga: pulsar muy rápido no la rompe ni la alarga", str(ctrl.shots_fired - before))
	w.mag = 2
	before = ctrl.shots_fired
	await _hold(2)
	await _frames(20)
	check(ctrl.shots_fired == before + 2 and w.reload_left > 0.0 and w.burst_left == 0, "M16 ráfaga: con dos balas dispara dos y recarga", "%d" % (ctrl.shots_fired - before))
	await _frames(130)
	check(w.mag == 30 and ctrl.shots_fired == before + 2, "M16 ráfaga: tras recargar no dispara sola")
	# Cambiar de modo con la ráfaga en marcha.
	before = ctrl.shots_fired
	ctrl.trigger_down()
	ctrl.trigger_up()
	w.set_mode("semi")
	await _frames(30)
	check(ctrl.shots_fired == before + 3, "M16 ráfaga: cambiar de modo a mitad no la corta", str(ctrl.shots_fired - before))


func test_auto() -> void:
	var w := await _equip(["m16"], "auto")
	var n := await _hold(120)
	check(absi(n - 24) <= 1, "M16 auto: 12 disparos por segundo al mantener", "%d en 2 s" % n)
	check(w.mag == 30 - n, "M16 auto: gasta una bala por disparo")
	var before := ctrl.shots_fired
	await _frames(20)
	check(ctrl.shots_fired == before, "M16 auto: al soltar deja de disparar")


func test_mode_button() -> void:
	var w := await _equip(["m16", "ak47"], "auto")
	var b: SpecialButton = main.hud.special_button
	check(b.shown() and w.special_label() == "AUTO", "Modo: el botón se ve con el M16 y dice el modo actual")
	var seen := []
	for i in 3:
		_touch(b.center, true)
		await _frames(2)
		_touch(b.center, false)
		await _frames(2)
		seen.append(w.mode)
		check((main.hud.weapon_label.text as String).contains(w.mode_text()), "Modo: el HUD enseña %s" % w.special_label(), main.hud.weapon_label.text)
	check(seen == ["semi", "rafaga", "auto"], "Modo: cada toque pasa al siguiente", str(seen))
	# Cambiar de modo con otro dedo mientras se dispara.
	ctrl.trigger_down()
	_touch(b.center, true)
	await _frames(20)
	_touch(b.center, false)
	var after := ctrl.shots_fired
	await _frames(20)
	check(w.mode == "semi" and ctrl.shots_fired == after, "Modo: al pasar a semi con el dedo puesto deja de disparar seguido")
	ctrl.trigger_up()
	ctrl.select(1)
	await _frames(12)
	check(not b.shown(), "Modo: con el AK-47 el botón no aparece")
	check((WeaponRegistry.create("m16") as Rifle).mode == "semi", "Modo: se recuerda el último elegido")
	w.set_mode("auto")


func test_reload() -> void:
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id], "auto")
		check(not ctrl.reload(), "%s: con el cargador lleno no recarga" % w.display_name)
		w.mag = 12
		ctrl.trigger_down()
		await _frames(2)
		ctrl.trigger_up()
		var mag := w.mag
		(main.hud.reload_button as Button).pressed.emit()
		var t := 0
		while w.reload_left > 0.0 and t < 300:
			await _frames(1)
			t += 1
		check(mag < 12 and w.mag == 30 and absf(t / 60.0 - w.stat("reload")) < 0.05, "%s: el botón del HUD recarga en %.1f s" % [w.display_name, w.stat("reload")], "%.2f s, %d balas" % [t / 60.0, w.mag])
		w.mag = 1
		var before := ctrl.shots_fired
		ctrl.trigger_down()
		await _frames(1)
		check(w.reload_left > 0.0 and w.empty_reload, "%s: al vaciarse recarga sola" % w.display_name)
		t = 0
		var fired := 0
		while w.reload_left > 0.0 and t < 300:
			fired = ctrl.shots_fired - before
			await _frames(1)
			t += 1
		check(fired == 1 and absf(t / 60.0 - w.stat("reload_empty")) < 0.05, "%s: vacía tarda %.1f s y no dispara mientras" % [w.display_name, w.stat("reload_empty")], "%.2f s" % (t / 60.0))
		await _frames(10)
		check(ctrl.shots_fired > before + 1, "%s: con el dedo puesto sigue disparando al terminar" % w.display_name)
		ctrl.trigger_up()
		check(w.ammo_text() == "%d / 30" % w.mag and main.hud.reload_button.visible and main.hud.reload_button.text.begins_with(w.ammo_text()), "%s: el HUD enseña las balas" % w.display_name, main.hud.reload_button.text)


func test_switching() -> void:
	var ak := await _equip(["ak47", "m16", "voltaico"])
	var m := ctrl.weapons[1] as Rifle
	m.set_mode("rafaga")
	ak.mag = 5
	ctrl.reload()
	await _frames(20)
	ctrl.select(1)
	await _frames(2)
	check(ak.reload_left <= 0.0 and ak.mag == 5, "Cambio: cancela la recarga y conserva las balas", str(ak.mag))
	ctrl.trigger_down()
	ctrl.trigger_up()
	var before := ctrl.shots_fired
	ctrl.select(2)
	await _frames(30)
	check(ctrl.shots_fired == before and m.burst_left == 0, "Cambio: la ráfaga no sigue con otra arma")
	ctrl.select(0)
	before = ctrl.shots_fired
	ctrl.trigger_down()
	check(ctrl.shots_fired == before + 1, "Cambio: se dispara en cuanto se cambia, sin esperar a la animación")
	ctrl.trigger_up()
	await _frames(20)
	check(player.weapons.weapon() == ak and is_instance_valid(ak.model.body) and ak.model.in_view(), "Cambio: el modelo del arma está en la mano")
	for i in 40:
		ctrl.select(i % 3)
		await _frames(2)
	await _frames(20)
	check(main.find_children("casquillos", "", true, false).size() == 1, "Cambio: cambiar muchas veces no acumula nada")
	m.set_mode("auto")


func test_damage() -> void:
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id], "auto")
		var e := _dummy("condenado", Vector3(0, 0, -4))
		await _frames(2)
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		var hp := e.health
		await _hold(1)
		await _frames(2)
		check(absf(hp - e.health - w.stat("damage")) < 0.1, "%s: %d de daño a un enemigo cercano" % [w.display_name, int(w.stat("damage"))], "%.1f" % (hp - e.health))
		_free(e)
		await _frames(2)
		check(w.falloff(10.0) == 1.0 and is_equal_approx(w.falloff(300.0), w.stat("falloff_min")) and w.falloff(50.0) >= w.falloff(65.0), "%s: el daño baja con la distancia hasta su mínimo" % w.display_name)
	for kind: String in ["condenado", "desgarrador", "verdugo", "ejecutor", "calavera", "loupoli", "depredador", "juggernaut", "ninja"]:
		var hits := []
		for id: String in ["ak47", "m16"]:
			await _equip([id], "auto")
			var e := _dummy(kind, Vector3(0, 0, 0), 300.0)
			await _frames(2)
			var body: Node3D = e.find_children("*", "CollisionShape3D", true, false)[0]
			_aim_at(body.global_position)
			for i in 150:
				if not is_instance_valid(e) or not e.alive:
					break
				if not ctrl.trigger_held:
					ctrl.trigger_down()
				_aim_at(body.global_position)
				await _frames(1)
			ctrl.trigger_up()
			hits.append(not is_instance_valid(e) or e.health < 300.0)
			_free(e)
		check(hits == [true, true], "Enemigos: los dos fusiles hieren a %s" % kind, str(hits))


func test_recoil() -> void:
	var up := {}
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id], "auto")
		var p0 := player.pitch
		var top := p0
		ctrl.trigger_down()
		for i in 40:
			await _frames(1)
			top = maxf(top, player.pitch)
		ctrl.trigger_up()
		up[id] = rad_to_deg(top - p0)
		check(up[id] > 0.8 and up[id] <= w.stat("recoil_max") + 0.1, "%s: la mira sube al disparar, sin descontrolarse" % w.display_name, "%.2f°" % up[id])
		await _frames(70)
		check(absf(rad_to_deg(player.pitch - p0)) < 0.15, "%s: al soltar, la mira vuelve a su altura" % w.display_name, "%.2f°" % rad_to_deg(player.pitch - p0))
		# Si el jugador la baja con el dedo, al soltar no se hunde.
		ctrl.trigger_down()
		for i in 40:
			player.pitch = p0
			await _frames(1)
		ctrl.trigger_up()
		await _frames(60)
		check(absf(rad_to_deg(player.pitch - p0)) < 1.0, "%s: compensar con el dedo no hunde la mira después" % w.display_name, "%.2f°" % rad_to_deg(player.pitch - p0))
	check(up["ak47"] > up["m16"] * 1.7, "Retroceso: el AK-47 sube mucho más que el M16", "%.2f° y %.2f°" % [up["ak47"], up["m16"]])


func test_spread() -> void:
	var worst := {}
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id], "auto")
		var first := w.spread_now()
		await _hold(90)
		worst[id] = w.spread_now()
		check(is_equal_approx(first, w.stat("spread")) and worst[id] > first and worst[id] <= w.stat("spread_max") + 0.001, "%s: se abre al disparar seguido, con tope" % w.display_name, "%.2f -> %.2f" % [first, worst[id]])
		await _frames(60)
		check(is_equal_approx(w.spread_now(), first), "%s: recupera la precisión al parar" % w.display_name)
	check(worst["m16"] < worst["ak47"] * 0.6, "Precisión: el M16 es bastante más preciso", str(worst))


func test_identity() -> void:
	var v := func(id: String, key: String) -> float: return RifleConfig.value(id, key, "auto")
	check(v.call("ak47", "damage") > v.call("m16", "damage") and v.call("ak47", "fire_rate") < v.call("m16", "fire_rate"), "Identidad: el AK-47 pega más y el M16 dispara más rápido")
	check(v.call("m16", "falloff_from") > v.call("ak47", "falloff_from") * 1.5, "Identidad: el M16 llega más lejos con todo su daño")
	check(RifleConfig.value("m16", "spread", "semi") < RifleConfig.value("m16", "spread", "rafaga") and RifleConfig.value("m16", "spread", "rafaga") < v.call("m16", "spread"), "Identidad: cada modo del M16 tiene su precisión")


func test_attachments() -> void:
	check(RifleConfig.ATTACHMENTS.is_empty(), "Accesorios: todavía no hay ninguno")
	var w := WeaponRegistry.create("ak47") as Rifle
	var before := w.stat("recoil_up")
	RifleConfig.ATTACHMENTS["prueba"] = {"slot": "canon", "rifles": ["ak47"], "mult": {"recoil_up": -0.5}}
	check(RifleConfig.fits("prueba", "ak47", "canon") and not RifleConfig.fits("prueba", "m16", "canon") and not RifleConfig.fits("prueba", "ak47", "mira"), "Accesorios: la compatibilidad se define por arma y hueco")
	w.attachments["canon"] = "prueba"
	check(is_equal_approx(w.stat("recoil_up"), before * 0.5), "Accesorios: uno de prueba cambia el valor sin tocar el código")
	RifleConfig.ATTACHMENTS.clear()
	check(is_equal_approx(w.stat("recoil_up"), before), "Accesorios: al quitarlo todo queda igual")


func test_movement() -> void:
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id], "auto")
		check(w.move_mult == 1.0 and w.slide_mult == 1.0 and w.allow_wallrun, "%s: no cambia el movimiento" % w.display_name)
		var before := ctrl.shots_fired
		player.move_input = Vector2(0, 1)
		ctrl.trigger_down()
		await _frames(10)
		player.request_jump()
		await _frames(12)
		var jumped := not player.is_on_floor()
		await _frames(45)
		player.stamina = Player.STAMINA_MAX
		var slid := player.start_slide()
		await _frames(10)
		player.stop_slide()
		player.stamina = Player.STAMINA_MAX
		var dodged := player.dodge(1)
		await _frames(15)
		ctrl.trigger_up()
		player.move_input = Vector2.ZERO
		check(jumped and slid and dodged and ctrl.shots_fired - before >= 12, "%s: dispara mientras corre, salta, se desliza y esquiva" % w.display_name, "%s %s %s %d" % [jumped, slid, dodged, ctrl.shots_fired - before])
		w.mag = 3
		ctrl.reload()
		await _frames(5)
		player.stamina = Player.STAMINA_MAX
		dodged = player.dodge(-1)
		await _frames(15)
		player.request_jump()
		await _frames(int(w.stat("reload") * 60.0))
		check(dodged and w.mag == 30, "%s: recarga mientras esquiva y salta" % w.display_name)


func test_animation() -> void:
	for id: String in ["ak47", "m16"]:
		var w := await _equip([id], "auto")
		await _frames(30)
		var m := w.model
		var rest := m.body.transform
		var bolt: Node3D = m.parts["cierre"]
		var home := bolt.position
		ctrl.trigger_down()
		var flashed := false
		var moved := 0.0
		var back := 0.0
		for i in 12:
			await _frames(1)
			flashed = flashed or m._flash.visible
			moved = maxf(moved, m.body.transform.origin.distance_to(rest.origin))
			back = maxf(back, bolt.position.z - home.z)
		ctrl.trigger_up()
		check(flashed and moved > 0.005 and back > 0.02, "%s: fogonazo, golpe hacia atrás y cierre que se mueve" % w.display_name, "%s %.3f %.3f" % [flashed, moved, back])
		await _frames(30)
		check(not m._flash.visible, "%s: el fogonazo se apaga" % w.display_name)
		w.mag = 0
		w.start_reload()
		var mag: Node3D = m.parts["cargador"]
		var gone := false
		var far := 0.0
		while w.reload_left > 0.0:
			await _frames(1)
			gone = gone or not mag.visible
			far = maxf(far, (m.left_hand.origin - (m._poses[0] as Transform3D).origin).length())
		await _frames(3)
		check(gone and far > 0.15 and mag.visible and mag.transform.is_equal_approx(Transform3D(Basis(), m._home["cargador"])), "%s: la recarga saca el cargador, mete otro y todo vuelve a su sitio" % w.display_name, "%s %.2f" % [gone, far])


func test_sounds() -> void:
	var bad := ["ak47_shot", "m16_shot", "rifle_mag_out", "rifle_mag_in", "rifle_bolt", "rifle_selector", "casing"].filter(func(n: String) -> bool: return Sfx._streams.get(n) == null)
	check(bad.is_empty(), "Sonidos: disparos, recarga, selector y casquillos cargados", str(bad))
	for id: String in ["ak47", "m16"]:
		var rate := RifleConfig.value(id, "fire_rate", "rafaga")
		var voices: float = (Sfx._streams[id + "_shot"] as AudioStream).get_length() * rate
		check(voices < Sfx.VOICES * 0.5, "Sonidos: %s en fuego seguido usa menos de la mitad de las voces" % id, "%.1f" % voices)


func test_casings() -> void:
	var w := await _equip(["ak47"])
	var c := w.casings
	var before := c.ejected
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var n := await _hold(150)
	check(c.ejected - before == n and c.visible, "Casquillos: sale uno por disparo", "%d de %d" % [c.ejected - before, n])
	check(c.multimesh.instance_count == ShellCasings.COUNT[2], "Casquillos: reserva fija")
	check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 2, "Casquillos: disparar no crea nodos", "%d -> %d" % [nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	await _frames(120)
	check(not c.visible and c._alive == 0, "Casquillos: desaparecen y dejan de costar")


## Coste en la CPU de este ordenador, comparado con la Minigun: no dice los FPS del móvil.
func test_performance() -> void:
	var cost := {}
	for id: String in ["minigun", "ak47", "m16"]:
		await _equip(["ak47"])
		var w := WeaponRegistry.create(id)
		w.refill()
		w.prepare(ctrl)
		ctrl.weapons = [w]
		ctrl.weapon_changed.emit(0)
		var e := _dummy("condenado", Vector3(0, 0, -4))
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		await _frames(20)
		var shots := ctrl.shots_fired
		var us := 0
		ctrl.set_physics_process(false)
		ctrl.trigger_down()
		for i in 120:
			var t := Time.get_ticks_usec()
			ctrl.tick(1.0 / 60.0)
			us += Time.get_ticks_usec() - t
			await _frames(1)
		ctrl.trigger_up()
		ctrl.set_physics_process(true)
		cost[id] = us / 120.0
		print("      %s: %.0f us por fotograma, %d disparos en 2 s" % [id, cost[id], ctrl.shots_fired - shots])
		_free(e)
	check(cost["ak47"] < 2000.0 and cost["m16"] < 2000.0, "Rendimiento: disparar cuesta menos de 2 ms por fotograma", str(cost))
	check(cost["ak47"] < cost["minigun"] * 1.5 and cost["m16"] < cost["minigun"] * 1.5, "Rendimiento: no cuestan más que la Minigun", str(cost))
