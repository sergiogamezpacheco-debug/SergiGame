extends Node
## Pruebas del arsenal oficial (8 armas), en la sala de pruebas.
## Ejecutar:  godot --headless --path . res://tests/weapons_test.tscn   (ONLY=katana,cola... para algunas)
##
## Cada arma se dispara de verdad con el WeaponController (el mismo camino que el gesto
## táctil) contra enemigos reales. Se comprueba daño, recarga, botones especiales y lo propio de cada una.

var main: Node
var player: Player
var ctrl: WeaponController
var failures := 0
var passed := 0
var results: Array[String] = []


func _ready() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		results.append("OK    " + name)
	else:
		failures += 1
		results.append("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sec(t: float) -> void:
	await _frames(int(t * 60.0))


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons

	var only := OS.get_environment("ONLY")
	for t in ["registry", "voltaico", "katana", "misiles", "minigun", "cola", "matadora", "infierno", "hojas", "switching", "combined", "balance", "performance"]:
		if only == "" or t in only.split(","):
			await call("test_" + t)

	print("\n==== RESULTADOS ARMAS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ utilidades

func _place_player(pos := Vector3(0, 0.05, 6)) -> void:
	main.arena.stop()
	player.stop_slide()
	player.move_input = Vector2.ZERO
	player.respawn()
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.invulnerable = false
	player.health = Player.HEALTH_MAX
	if EnemyProjectiles.instance:
		EnemyProjectiles.instance.clear()
	await _frames(3)


## Pone en la mano solo el arma indicada (como si fuera la única equipada).
func _equip(id: String) -> Weapon:
	if ctrl.trigger_held:
		ctrl.trigger_up()
	var w := WeaponRegistry.create(id)
	w.refill()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.cooldown = 0.0
	ctrl.buffered_press = 0.0  # como hace select() al cambiar de arma
	ctrl.weapon_changed.emit(0)
	await _frames(12)  # deja terminar la animación de cambio
	return w


func _aim_at(point: Vector3) -> void:
	var d := point - player.camera.global_position
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.add_look(0, 0)


## Enemigo inmóvil (sin IA) con mucha vida, para medir daño sin que se mueva.
func _dummy(kind: String, pos: Vector3, hp := 5000.0, frozen := true) -> Enemy:
	var e := Arena.create_enemy(kind)
	e.player = player
	main.arena.add_child(e)
	e.global_position = pos
	main.arena.alive_enemies.append(e)
	e.killed.connect(func(en: Enemy) -> void: main.arena.alive_enemies.erase(en))
	e.max_health = hp
	e.health = hp
	if frozen:
		e.set_physics_process(false)
	return e


func _free(e) -> void:
	if is_instance_valid(e):
		main.arena.alive_enemies.erase(e)
		e.queue_free()


func _center(e: Enemy) -> Vector3:
	return e.global_position + Vector3(0, 0.9, 0)


func _tap() -> void:
	ctrl.trigger_down()
	await _frames(2)
	ctrl.trigger_up()


func _hold(t: float) -> void:
	ctrl.trigger_down()
	await _sec(t)
	ctrl.trigger_up()


# ------------------------------------------------------------------ pruebas


func _hp_lost(e: Enemy, before: float) -> float:
	return before - e.health if is_instance_valid(e) else before


# ------------------------------------------------------------------ pruebas

func test_registry() -> void:
	var ids := WeaponRegistry.ids()
	check(ids == ["voltaico", "katana", "misiles", "minigun", "cola", "matadora", "infierno", "hojas", "brazales", "ak47", "m16", "pistola", "escopeta", "usc", "mp7", "hk416", "scar", "ksg", "kral", "m4", "recortada", "echelon", "staccato", "vector"], "Registro: las 8 armas oficiales, los Brazales Serpiente y las quince armas convencionales", str(ids))
	var bad := []
	var boxy := []
	var melee := 0
	for id in ids:
		var w := WeaponRegistry.create(id)
		var root := Node3D.new()
		add_child(root)
		root.set_meta("left", Node3D.new())
		root.add_child(root.get_meta("left"))
		w.vm = root
		w.build_view_model(root)
		var parts := root.find_children("*", "MeshInstance3D", true, false)
		var boxes := 0
		for m in parts:
			if (m as MeshInstance3D).mesh is BoxMesh:
				boxes += 1
		if parts.size() < 8 or w.shape.size() < 3 or w.stats().is_empty() or w.description == "" or w.sound == "" and id != "matadora":
			bad.append(id)
		# "Que no sean cuadrados": la mayoría de piezas son facetadas, tubos o anillos, no cajas.
		if float(boxes) / parts.size() > 0.5:
			boxy.append("%s %d/%d" % [id, boxes, parts.size()])
		if w.is_melee():
			melee += 1
		root.queue_free()
	check(bad.is_empty(), "Cada arma tiene modelo propio (8+ piezas), silueta, ficha, descripción y sonido", str(bad))
	check(boxy.is_empty(), "Modelos no cuadrados: menos de la mitad de las piezas son cajas", str(boxy))
	check(melee == 3, "3 armas cuerpo a cuerpo (katana, hojas gemelas y brazales)", str(melee))
	var s = get_node("/root/Settings")
	s.values["equipped_weapons"] = ["voltaico", "katana", "misiles", "minigun", "cola", "matadora"]
	s.values["favorite_weapons"] = []
	WeaponRegistry.free_slots = false
	check(WeaponRegistry.create_equipped().size() == 2, "Nunca se llevan más de 2 armas equipadas")
	WeaponRegistry.free_slots = true
	s.reset_all()
	s.values["tutorial_done"] = true


func test_voltaico() -> void:
	await _place_player()
	var w := await _equip("voltaico") as CanonVoltaico
	var a := _dummy("condenado", Vector3(0, 0, -5))
	var b := _dummy("condenado", Vector3(5, 0, -8))
	var c := _dummy("condenado", Vector3(9, 0, -12))
	var d := _dummy("condenado", Vector3(13, 0, -16))
	var far := _dummy("condenado", Vector3(-30, 0, -40))
	await _frames(2)
	_aim_at(_center(a))
	var hp := [a.health, b.health, c.health, d.health, far.health]
	var shots := ctrl.shots_fired
	await _tap()
	await _frames(2)
	check(ctrl.shots_fired == shots + 1, "Voltaico: dispara al instante con un toque")
	var lost := [_hp_lost(a, hp[0]), _hp_lost(b, hp[1]), _hp_lost(c, hp[2]), _hp_lost(d, hp[3])]
	check(absf(lost[0] - w.damage) < 1.0 and absf(lost[1] - w.damage * 0.5) < 1.0 and absf(lost[2] - w.damage * 0.25) < 1.0 and absf(lost[3] - w.damage * 0.125) < 1.0,
		"Voltaico: el rayo se encadena 100 % / 50 % / 25 % / 12,5 %", "%.1f / %.1f / %.1f / %.1f" % lost)
	check(w.chain_hits.size() == 4 and far.health == hp[4], "Voltaico: sigue saltando mientras haya enemigos al alcance (y no al lejano)", "%d" % w.chain_hits.size())
	check(not w.has_ammo(), "Voltaico: cada disparo vacía la batería")
	await _sec(2.4)
	await _tap()
	check(ctrl.shots_fired == shots + 1 and not w.has_ammo(), "Voltaico: no dispara antes de 3 s", "%.2f" % w.energy)
	await _sec(0.8)
	check(w.has_ammo(), "Voltaico: recargado a los 3 s", "%.2f" % w.energy)
	for e in [a, b, c, d, far]:
		_free(e)


func test_katana() -> void:
	await _place_player()
	var w := await _equip("katana") as KatanaInfernal
	var a := _dummy("condenado", Vector3(0, 0, 3.8))
	await _frames(2)
	_aim_at(_center(a))
	player.stamina = Player.STAMINA_MAX
	var hp := a.health
	var steps: Array = []
	ctrl.trigger_down()
	for i in 70:
		await get_tree().physics_frame
		if steps.is_empty() or steps.back() != w.last_step or w.swings > steps.size():
			if w.swings > steps.size():
				steps.append(w.last_step)
	ctrl.trigger_up()
	check(steps.slice(0, 4) == [0, 1, 2, 3], "Katana: combo fijo de 4 golpes en orden al mantener", str(steps))
	check(_hp_lost(a, hp) >= w.damage[0] + w.damage[1] + w.damage[2] + w.damage[3], "Katana: los 4 golpes hacen daño", "%.0f" % _hp_lost(a, hp))
	# Parar el combo tras el primer golpe.
	await _sec(1.0)
	await _place_player(Vector3(0, 0.05, 6))
	player.stamina = Player.STAMINA_MAX
	var sw := w.swings
	await _tap()
	check(player.stamina <= Player.STAMINA_MAX - w.stamina_cost + 1.5, "Katana: cada golpe gasta estamina", "%.1f" % player.stamina)
	await _sec(0.6)
	check(w.swings == sw + 1, "Katana: soltar tras el 1.er golpe detiene el combo", "%d" % (w.swings - sw))
	# Impulso hacia delante.
	await _place_player(Vector3(0, 0.05, 6))
	player.stamina = Player.STAMINA_MAX
	_aim_at(Vector3(0, 1.5, -10))
	await _frames(25)
	var z0 := player.global_position.z
	await _tap()
	await _sec(0.3)
	check(player.global_position.z < z0 - 0.6, "Katana: cada golpe impulsa hacia delante", "%.2f m" % (z0 - player.global_position.z))
	# Sin estamina no golpea.
	await _sec(0.7)
	player.stamina = 2.0
	sw = w.swings
	await _tap()
	await _frames(3)
	check(w.swings == sw, "Katana: sin estamina no hay golpe")
	check(w.mag_size == 0 and not w.uses_energy, "Katana: sin munición ni recarga")
	if is_instance_valid(a):
		_free(a)


func test_misiles() -> void:
	await _place_player()
	var w := await _equip("misiles") as Lanzamisiles
	var a := _dummy("condenado", Vector3(0, 0, -14))
	await _frames(2)
	_aim_at(_center(a))
	var hp := a.health
	await _tap()
	await _sec(1.0)
	check(w.explosions == 1 and _hp_lost(a, hp) >= w.damage * 0.9, "Misiles: explosión con muchísimo daño", "%.0f, explosiones %d, jugador %s, enemigo %s" % [_hp_lost(a, hp), w.explosions, player.global_position, a.global_position])
	check(a.is_staggered() or a._knock.length() > 1.0, "Misiles: la explosión derriba al enemigo")
	await _sec(2.5)
	var shots := ctrl.shots_fired
	await _tap()
	check(ctrl.shots_fired == shots, "Misiles: no dispara antes de 4 s")
	await _sec(0.8)
	check(w.has_ammo(), "Misiles: recarga de 4 s", "%.2f" % w.energy)
	_free(a)
	# Corrección ligera: un enemigo algo apartado del camino recibe el misil.
	var b := _dummy("condenado", Vector3(2.2, 0, -16))
	await _frames(2)
	_aim_at(Vector3(0, 1.5, -40))
	hp = b.health
	w.steer_total = 0.0
	await _tap()
	await _sec(1.0)
	check(w.steer_total > 0.5 and _hp_lost(b, hp) > w.damage * 0.5, "Misiles: corrige un poco hacia un enemigo cerca de su recorrido", "giro %.1f°" % w.steer_total)
	_free(b)
	# Pero no persigue: un enemigo muy a un lado no desvía el misil.
	await _sec(4.2)
	var c := _dummy("condenado", Vector3(12, 0, -8))
	await _frames(2)
	_aim_at(Vector3(0, 1.5, -40))
	hp = c.health
	w.steer_total = 0.0
	await _tap()
	await _sec(1.4)
	check(w.steer_total < 0.01 and c.health == hp, "Misiles: no persiguen a enemigos fuera de su camino")
	_free(c)


func test_minigun() -> void:
	await _place_player()
	var other := WeaponRegistry.create("voltaico")
	var base_speed := player.move_speed()
	var w := await _equip("minigun") as MinigunDoble
	var a := _dummy("condenado", Vector3(0, 0, -8))
	await _frames(2)
	_aim_at(_center(a))
	var shots := ctrl.shots_fired
	ctrl.trigger_down()
	await _frames(3)
	var early := ctrl.shots_fired - shots
	await _sec(1.0)
	var one := ctrl.shots_fired - shots
	check(early == 0 and one >= 10, "Minigun: arranca girando y luego dispara muchísimo", "%d al inicio, %d en 1 s" % [early, one])
	await _sec(4.6)
	check(w.overheated, "Minigun: se sobrecalienta tras ~5 s de fuego", "calor %.2f" % w.heat)
	shots = ctrl.shots_fired
	await _sec(0.5)
	check(ctrl.shots_fired == shots, "Minigun: sobrecalentada no dispara")
	ctrl.trigger_up()
	await _sec(1.9)
	check(w.overheated, "Minigun: sigue bloqueada mientras se enfría")
	await _sec(0.9)
	check(not w.overheated, "Minigun: enfriada a los ~3 s")
	check(w.mag_size == 0 and w.ammo_text() == "∞", "Minigun: munición ilimitada")
	check(player.move_speed() < base_speed * 0.9 and player.move_speed() > base_speed * 0.7, "Minigun: reduce un poco la velocidad", "%.1f -> %.1f" % [base_speed, player.move_speed()])
	check(not player.weapon_allows_wallrun(), "Minigun: no se puede correr por las paredes")
	# Deslizamiento mucho más lento que con otra arma.
	player.move_input = Vector2(0, -1)
	await _sec(0.5)
	player.start_slide()
	var slow := player.slide_peak
	player.stop_slide()
	ctrl.weapons = [other]
	ctrl.current = 0
	await _sec(0.6)
	player.start_slide()
	var fast := player.slide_peak
	player.stop_slide()
	player.move_input = Vector2.ZERO
	check(slow < fast - 5.0, "Minigun: el deslizamiento es mucho más lento", "%.1f vs %.1f" % [slow, fast])
	_free(a)


func test_cola() -> void:
	await _place_player()
	var w := await _equip("cola") as BurstCola
	var a := _dummy("condenado", Vector3(0, 0, -7), 80.0)
	var near := _dummy("desgarrador", Vector3(2.2, 0, -7), 2000.0)
	await _frames(2)
	_aim_at(_center(a))
	ctrl.trigger_down()
	var swelled := false
	for i in 120:
		await get_tree().physics_frame
		if is_instance_valid(a) and a.alive and is_instance_valid(a.visual) and a.visual.scale.x > 1.05:
			swelled = true
		if w.pops > 0:
			break
	ctrl.trigger_up()
	await _sec(0.5)
	check(swelled, "Burst Cola: los impactos hinchan al enemigo (presión)")
	check(w.pops >= 1 and (not is_instance_valid(a) or not a.alive), "Burst Cola: al llegar al límite revienta (el pequeño muere)", "reventones %d" % w.pops)
	check(near.health < near.max_health, "Burst Cola: la explosión daña a los de alrededor")
	# Reacción en cadena.
	var b := _dummy("condenado", Vector3(-1, 0, -9), 80.0)
	var c := _dummy("condenado", Vector3(1, 0, -9), 80.0)
	await _frames(2)
	w.add_pressure(ctrl, c, w.threshold(c) - 2.0)
	var pops := w.pops
	w.add_pressure(ctrl, b, w.threshold(b))
	await _sec(1.0)
	check(w.pops >= pops + 2 and w.chain_pops >= 1, "Burst Cola: puede provocar reacciones en cadena", "%d reventones, cadena %d" % [w.pops - pops, w.chain_pops])
	# Grandes: daño y empuje, no mueren de golpe.
	var big := _dummy("juggernaut", Vector3(0, 0, -9), 650.0)
	await _frames(2)
	w.add_pressure(ctrl, big, w.threshold(big))
	await _sec(0.8)
	check(is_instance_valid(big) and big.alive and big.health < 650.0, "Burst Cola: los grandes reciben daño pero aguantan", "%.0f" % big.health)
	# Depósito: al vaciarse tarda 3 s en rellenarse.
	w.refill()
	_aim_at(Vector3(0, 1, -30))
	ctrl.trigger_down()
	await _sec(4.2)
	ctrl.trigger_up()
	check(not w.has_ammo(), "Burst Cola: el depósito se vacía y bloquea el disparo")
	await _sec(2.0)
	check(not w.has_ammo(), "Burst Cola: no dispara a medio rellenar")
	await _sec(1.4)
	check(w.has_ammo(), "Burst Cola: depósito lleno de nuevo a los ~3 s", "%.2f" % w.energy)
	for e in [near, big]:
		_free(e)


func test_matadora() -> void:
	await _place_player()
	var w := await _equip("matadora") as Matadora
	var a := _dummy("condenado", Vector3(0, 0, -4))
	await _frames(2)
	_aim_at(_center(a))
	var hp := a.health
	await _tap()
	await _frames(2)
	check(w.last_pellet_hits == 8 and absf(_hp_lost(a, hp) - 8.0 * w.pellet_damage * w.falloff(9.7)) < 1.5, "Matadora: 8 proyectiles grandes por disparo", "%d impactos, %.0f" % [w.last_pellet_hits, _hp_lost(a, hp)])
	_free(a)
	var far := _dummy("verdugo", Vector3(0, 0, -30))
	await _frames(2)
	_aim_at(_center(far))
	await _sec(1.0)
	await _tap()
	await _frames(2)
	check(w.last_pellet_hits == 8, "Matadora: sin dispersión, los 8 siguen juntos a 30 m", "%d" % w.last_pellet_hits)
	_free(far)
	# Motosierra con el botón especial.
	var hud: Hud = main.hud
	var sb := hud.special_button
	check(sb.shown(), "Matadora: aparece el botón especial")
	var c := _dummy("condenado", Vector3(0, 0, 4.0))
	await _frames(2)
	_aim_at(_center(c))
	sb.touch_down(7, sb.center)
	sb.touch_up(7, sb.center)
	check(w.mode == Matadora.Mode.PULLING, "Matadora: el especial tira de la cuerda de arranque")
	var shots := ctrl.shots_fired
	await _tap()
	check(ctrl.shots_fired == shots, "Matadora: mientras arranca no dispara")
	await _sec(0.5)
	check(w.is_saw(), "Matadora: la motosierra se pone en marcha")
	hp = c.health
	await _sec(0.5)
	check(c.health == hp, "Matadora: en marcha sin atacar no corta")
	ctrl.trigger_down()
	await _sec(1.0)
	check(w.revving and _hp_lost(c, hp) > 60.0, "Matadora: al atacar la cadena acelera y corta", "%.0f" % _hp_lost(c, hp))
	ctrl.trigger_up()
	ctrl.special()
	await _sec(0.35)
	check(w.mode == Matadora.Mode.SHOTGUN and not w.automatic, "Matadora: el especial de nuevo suelta el mango y vuelve a la escopeta")
	_free(c)


func test_infierno() -> void:
	await _place_player()
	var w := await _equip("infierno") as InfiernoLiquido
	var a := _dummy("condenado", Vector3(-2.5, 0, -1))
	var b := _dummy("condenado", Vector3(0, 0, -2), 5000.0, false)
	var c := _dummy("condenado", Vector3(2.5, 0, -1))
	var armored := _dummy("verdugo", Vector3(0, 0, -5))
	var out := _dummy("condenado", Vector3(0, 0, -20))
	await _frames(2)
	_aim_at(Vector3(0, 1.2, -3))
	var hp := [a.health, b.health, c.health, armored.health, out.health]
	var b_pos := b.global_position
	await _tap()
	await _frames(2)
	var hits := 0
	for e in [a, b, c]:
		if e.health < 5000.0:
			hits += 1
	check(hits == 3 and armored.health < hp[3], "Infierno: la llamarada alcanza a varios a la vez", "%d" % hits)
	check(out.health == hp[4], "Infierno: alcance corto-medio (no llega a 20 m)")
	check(_hp_lost(a, hp[0]) >= w.initial_damage * 0.95, "Infierno: daño inicial elevado", "%.0f" % _hp_lost(a, hp[0]))
	check(_hp_lost(armored, hp[3]) < _hp_lost(a, hp[0]) * 0.6, "Infierno: menos eficaz contra blindados", "%.0f vs %.0f" % [_hp_lost(armored, hp[3]), _hp_lost(a, hp[0])])
	check(b.is_staggered(), "Infierno: deja inmovilizados a los alcanzados")
	var mid := a.health
	await _sec(1.2)
	check(b.global_position.distance_to(b_pos) < 0.3, "Infierno: no los empuja ni se mueven mientras arden", "%.2f m" % b.global_position.distance_to(b_pos))
	check(a.health < mid - w.burn_dps * 0.8, "Infierno: siguen quemándose después", "%.0f" % (mid - a.health))
	await _sec(2.4)
	var after := a.health
	await _sec(0.6)
	check(a.health == after, "Infierno: la quemadura dura unos 3 s")
	var shots := ctrl.shots_fired
	await _tap()
	check(ctrl.shots_fired == shots, "Infierno: la presión tarda en volver (no dispara antes de 5 s)")
	await _sec(1.3)
	check(w.has_ammo(), "Infierno: presión recuperada a los ~5 s", "%.2f" % w.energy)
	for e in [a, b, c, armored, out]:
		_free(e)
	# Reiniciar el nivel borra a los enemigos sin matarlos: el arma tiene que seguir funcionando.
	var d := _dummy("condenado", Vector3(0, 0, -2))
	w._ignite(d)
	_free(d)
	await _frames(3)
	check(w.burning.is_empty(), "Infierno: borrar a un enemigo en llamas (reiniciar) no rompe el arma", "%d" % w.burning.size())
	var cola := await _equip("cola") as BurstCola
	d = _dummy("condenado", Vector3(0, 0, -2))
	cola.add_pressure(ctrl, d, 100.0)
	_free(d)
	await _frames(3)
	check(cola._inflating.is_empty(), "Burst Cola: borrar a un enemigo hinchado (reiniciar) no rompe el arma", "%d" % cola._inflating.size())


func test_hojas() -> void:
	await _place_player()
	var w := await _equip("hojas") as HojasGemelas
	var a := _dummy("condenado", Vector3(0, 0, 3.6))
	await _frames(2)
	_aim_at(_center(a))
	var hp := a.health
	var sw := w.slashes
	ctrl.trigger_down()
	await _sec(1.0)
	ctrl.trigger_up()
	check(w.slashes - sw >= 6 and _hp_lost(a, hp) >= w.damage * 6.0, "Hojas: tajos rapidísimos encadenados", "%d tajos" % (w.slashes - sw))
	_free(a)
	var hud: Hud = main.hud
	check(hud.special_button.shown(), "Hojas: aparece el botón especial")
	var t := _dummy("condenado", Vector3(0, 0, -10))
	await _frames(2)
	_aim_at(_center(t))
	hp = t.health
	ctrl.special()
	check(w.state == HojasGemelas.Spikes.OUT, "Hojas: el especial lanza las cuatro púas")
	await _sec(0.8)
	var out_dmg := _hp_lost(t, hp)
	check(w.spike_hits == 4 and out_dmg >= w.spike_damage * 3.9, "Hojas: las púas hieren a lo que atraviesan", "%d impactos" % w.spike_hits)
	ctrl.special()
	check(w.state == HojasGemelas.Spikes.RETURNING, "Hojas: el especial otra vez las hace volver")
	await _sec(1.0)
	check(w.return_hits >= 4, "Hojas: también hieren al volver", "%d" % w.return_hits)
	check(w.state == HojasGemelas.Spikes.COOLDOWN, "Hojas: al volver todas entra en recarga")
	ctrl.special()
	check(w.state == HojasGemelas.Spikes.COOLDOWN, "Hojas: durante la recarga el especial no hace nada")
	await _sec(5.0)
	check(w.state == HojasGemelas.Spikes.COOLDOWN, "Hojas: la recarga dura unos 6 s")
	await _sec(1.2)
	check(w.state == HojasGemelas.Spikes.READY, "Hojas: lista de nuevo")
	_free(t)


func test_switching() -> void:
	await _place_player()
	var ws: Array[Weapon] = [WeaponRegistry.create("voltaico"), WeaponRegistry.create("katana"), WeaponRegistry.create("cola"), WeaponRegistry.create("matadora")]
	for w in ws:
		w.refill()
	ctrl.weapons = ws
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	await _frames(12)
	player.move_input = Vector2(0, -1)
	await _sec(0.5)
	var v0 := Vector2(player.velocity.x, player.velocity.z).length()
	for i in 12:
		ctrl.select(i % 4)
		await _frames(3)
	var v1 := Vector2(player.velocity.x, player.velocity.z).length()
	player.move_input = Vector2.ZERO
	check(v1 >= v0 * 0.9, "Cambio de arma: fluido, no frena el movimiento", "%.1f -> %.1f" % [v0, v1])
	ctrl.select(0)
	ctrl.cooldown = 0.0
	var shots := ctrl.shots_fired
	ctrl.trigger_down()
	ctrl.trigger_up()
	check(ctrl.shots_fired == shots + 1, "Cambio de arma: se puede disparar al instante")
	# La Matadora en modo sierra vuelve a escopeta al guardarla; el botón especial se oculta.
	ctrl.select(3)
	ctrl.special()
	await _sec(0.6)
	var m := ws[3] as Matadora
	ctrl.select(2)
	check(m.mode == Matadora.Mode.SHOTGUN, "Cambio de arma: guardar la Matadora para la motosierra")
	check(not main.hud.special_button.shown() and not main.hud.special_button.hit_test(main.hud.special_button.center), "Cambio de arma: el botón especial solo aparece con las armas que lo usan")


func test_combined() -> void:
	# Disparar/atacar con cada arma mientras saltas y deslizas: nada se bloquea.
	var bad := []
	for id in WeaponRegistry.ids():
		await _place_player()
		var w := await _equip(id)
		player.move_input = Vector2(0, -1)
		await _sec(0.3)
		player.stamina = Player.STAMINA_MAX
		ctrl.trigger_down()
		player.request_jump()
		await _sec(0.15)
		var jumped := player.velocity.y > 0.0 or not player.is_on_floor()
		await _sec(0.6)
		var slid := player.start_slide()
		await _sec(0.2)
		var still := Vector2(player.velocity.x, player.velocity.z).length() > 3.0
		ctrl.trigger_up()
		player.stop_slide()
		player.move_input = Vector2.ZERO
		if not (jumped and slid and still):
			bad.append("%s salto=%s desliza=%s=%s" % [id, jumped, slid, still])
	check(bad.is_empty(), "Combinado: con las 8 armas se puede saltar y deslizar atacando", str(bad))
	check(WeaponRegistry.create("katana").allow_wallrun and WeaponRegistry.create("hojas").allow_wallrun and not WeaponRegistry.create("minigun").allow_wallrun,
		"Combinado: solo la Minigun impide correr por las paredes")


## Lo que se corrigió al equilibrar el arsenal (v0.53.0; medidas en tests/arsenal_audit.tscn).
func test_balance() -> void:
	await _place_player()
	var w := await _equip("matadora") as Matadora
	var dealt := []
	for z: float in [1.0, -18.0]:
		var e := _dummy("condenado", Vector3(0, 0, z))
		await _frames(2)
		_aim_at(_center(e))
		await _sec(1.0)
		var hp := e.health
		await _tap()
		await _frames(2)
		dealt.append(_hp_lost(e, hp))
		_free(e)
		await _frames(2)
	check(absf(dealt[0] - 8.0 * w.pellet_damage) < 1.0 and dealt[1] > 0.0 and dealt[1] < dealt[0] * 0.65, "Equilibrio: la Matadora pega entera de cerca y pierde fuerza de lejos", str(dealt))
	var saw := w.saw_damage * Weapon.real_rate(w.saw_rate)
	check(saw > 8.0 * w.pellet_damage * w.shotgun_rate, "Equilibrio: pegado al enemigo, la motosierra gana a los disparos", "%.0f" % saw)
	# El misil corregía hacia 0,9 m por encima de la calavera y no le daba nunca.
	var m := await _equip("misiles")
	var skull := _dummy("calavera", Vector3(0, 1.4, -8))
	await _frames(2)
	_aim_at(skull.global_position)
	var before := skull.health
	await _tap()
	await _sec(0.8)
	check(_hp_lost(skull, before) > 100.0, "Lanzamisiles: acierta a una calavera a la que se apunta", "%.0f, %d explosiones" % [_hp_lost(skull, before), (m as Lanzamisiles).explosions])
	_free(skull)
	# Las fichas enseñan la cadencia que sale de verdad.
	for def: Array in [["cola", "bolas/s"], ["hojas", "tajos/s"], ["brazales", "mordiscos/s"]]:
		var g := await _equip(def[0])
		var shots := ctrl.shots_fired
		ctrl.trigger_down()
		await _sec(3.0)
		ctrl.trigger_up()
		var real := (ctrl.shots_fired - shots) / 3.0
		var text: String = g.stats()[1][2]
		check(def[1] in text and absf(text.to_float() - real) < 0.4, "Ficha: la cadencia de %s es la real" % g.display_name, "%s, medida %.1f" % [text, real])
		await _frames(30)


func test_performance() -> void:
	await _place_player()
	var es: Array = []
	for i in 6:
		es.append(_dummy("condenado", Vector3(-6 + i * 2.4, 0, -10)))
	await _frames(2)
	var worst := {}
	for id in ["minigun", "cola", "infierno", "voltaico"]:
		await _equip(id)
		_aim_at(Vector3(0, 0.9, -10))
		ctrl.trigger_down()
		# Godot da aquí el pico de cada segundo, no la media. Se descarta el primero, que aún incluye crear
		# los enemigos o cambiar de arma, y se usa la mediana: un tirón suelto del ordenador no cuenta.
		var samples: Array[float] = []
		for i in 270:
			player.add_look(sin(i * 0.2) * 0.02, 0)
			await get_tree().physics_frame
			if i >= 70:
				samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		ctrl.trigger_up()
		samples.sort()
		worst[id] = samples[samples.size() / 2]
	var mx := 0.0
	for v in worst.values():
		mx = maxf(mx, v)
	check(mx < 4.0, "Rendimiento: física por debajo de 4 ms/fotograma con las armas más cargadas contra 6 enemigos (PC, sin gráficos)", str(worst))
	print("[rendimiento] ", worst)
	for e in es:
		_free(e)
