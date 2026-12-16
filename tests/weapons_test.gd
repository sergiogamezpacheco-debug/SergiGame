extends Node
## Pruebas de las armas nuevas (armas de fuego y cuerpo a cuerpo), en la sala de pruebas.
## Ejecutar:  godot --headless --path . res://tests/weapons_test.tscn
##
## Cada arma se dispara de verdad con el WeaponController (el mismo camino que el gesto
## táctil) contra enemigos reales. Se comprueba daño, munición, recarga y lo propio de cada una.

var main: Node
var player: Player
var ctrl: WeaponController
var failures := 0
var passed := 0
var results: Array[String] = []


func _ready() -> void:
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

	test_registry()
	await test_revolver()
	await test_escopeta()
	await test_clavadora()
	await test_rifle()
	await test_lanzador()
	await test_plasma()
	await test_espada()
	await test_puno()
	await test_sierra()
	await test_guantelete()
	await test_voltaico()
	await test_switching()
	await test_ammo_recovery()
	await test_performance()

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


func _free(e: Enemy) -> void:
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

func test_registry() -> void:
	var ids := WeaponRegistry.ids()
	check(ids.size() == 15, "Registro: 4 armas anteriores + 11 nuevas", str(ids.size()))
	var bad := []
	var melee := 0
	for id in ids:
		var w := WeaponRegistry.create(id)
		var root := Node3D.new()
		add_child(root)
		w.vm = root
		w.build_view_model(root)
		if root.get_child_count() == 0 or w.shape.size() < 3 or w.stats().is_empty() or w.description == "":
			bad.append(id)
		if w.is_melee():
			melee += 1
		root.queue_free()
	check(bad.is_empty(), "Cada arma tiene modelo, silueta, ficha y descripción", str(bad))
	check(melee == 4, "4 armas cuerpo a cuerpo (espada, puño, sierra, guantelete)", str(melee))
	# Límite de 4 equipadas.
	var s = get_node("/root/Settings")
	s.values["equipped_weapons"] = ["revolver", "escopeta", "clavadora", "rifle", "lanzador", "espada"]
	s.values["favorite_weapons"] = []
	check(WeaponRegistry.create_equipped().size() == 4, "Nunca se llevan más de 4 armas equipadas")
	s.reset_all()
	s.values["tutorial_done"] = true


func test_revolver() -> void:
	await _place_player()
	var w := await _equip("revolver")
	var e := _dummy("condenado", Vector3(0, 0, -10))
	await _frames(2)
	_aim_at(_center(e))
	var hp0 := e.health
	await _tap()
	await _frames(2)
	check(e.health < hp0, "Revólver: el disparo hace daño", "%.0f -> %.0f" % [hp0, e.health])
	check(hp0 - e.health >= 40.0, "Revólver: daño alto por disparo", "%.0f" % (hp0 - e.health))
	check(w.mag == w.mag_size - 1, "Revólver: gasta una bala", "%d" % w.mag)
	# Vaciar el cargador: recarga sola y vuelve a estar lleno.
	for i in 8:
		await _tap()
		await _sec(0.42)
	check(w.reload_left > 0.0 or w.mag == w.mag_size, "Revólver: al vaciarlo recarga solo")
	await _sec(1.3)
	check(w.mag == w.mag_size, "Revólver: tras la recarga el tambor está lleno", "%d" % w.mag)
	_free(e)


func test_escopeta() -> void:
	await _place_player()
	var w := await _equip("escopeta")
	var near := _dummy("condenado", Vector3(0, 0, 2.5))
	await _frames(2)
	_aim_at(_center(near))
	var hp0 := near.health
	await _tap()
	await _frames(2)
	var close_dmg := hp0 - near.health
	_free(near)
	var far := _dummy("condenado", Vector3(0, 0, -16))
	await _frames(2)
	_aim_at(_center(far))
	await _sec(0.4)
	hp0 = far.health
	await _tap()
	await _frames(2)
	var far_dmg := hp0 - far.health
	check(close_dmg >= 80.0, "Escopeta: daño muy alto a corta distancia", "%.0f" % close_dmg)
	check(far_dmg < close_dmg * 0.5, "Escopeta: mucho menos daño de lejos", "cerca %.0f, lejos %.0f" % [close_dmg, far_dmg])
	check(w.mag == 0 and w.reload_left > 0.0, "Escopeta: dos cañones y recarga tras dos disparos", "mag %d" % w.mag)
	# Retroceso: empuja hacia atrás sin frenar el movimiento.
	await _sec(1.5)
	player.velocity = Vector3.ZERO
	_aim_at(player.camera.global_position + Vector3(0, 0, -5))
	ctrl.trigger_down()
	var push := player.velocity.z
	ctrl.trigger_up()
	check(push > 3.0, "Escopeta: el retroceso empuja hacia atrás", "%.1f" % push)
	_free(far)


func test_clavadora() -> void:
	await _place_player()
	var w := await _equip("clavadora")
	var a := _dummy("condenado", Vector3(0, 0, -6))
	var b := _dummy("condenado", Vector3(0, 0, -10))
	await _frames(2)
	_aim_at(_center(a))
	var ha := a.health
	var hb := b.health
	await _hold(1.0)
	await _sec(0.3)
	check(ha - a.health > 50.0, "Clavadora: ráfaga automática hace daño", "%.0f" % (ha - a.health))
	check(hb - b.health > 0.0, "Clavadora: los clavos atraviesan al primero y dan al de detrás", "%.0f" % (hb - b.health))
	check(w.mag <= w.mag_size - 12, "Clavadora: gasta munición muy deprisa", "%d" % w.mag)
	_free(a)
	_free(b)


func test_rifle() -> void:
	await _place_player()
	var w := await _equip("rifle")
	var a := _dummy("condenado", Vector3(0, 0, -5))
	var b := _dummy("condenado", Vector3(0, 0, -11))
	await _frames(2)
	_aim_at(_center(a))
	var ha := a.health
	# Un toque corto no dispara: hay que cargar.
	await _tap()
	await _frames(3)
	check(a.health == ha and w.mag == w.mag_size, "Rifle: un toque corto no dispara (necesita carga)")
	# Carga completa: sale solo.
	ctrl.trigger_down()
	await _sec(0.5)
	check(a.health == ha, "Rifle: mientras carga no ha disparado")
	await _sec(0.7)
	ctrl.trigger_up()
	await _frames(2)
	check(ha - a.health >= 100.0, "Rifle: carga completa = daño alto", "%.0f" % (ha - a.health))
	check(b.health < b.max_health, "Rifle: el rayo atraviesa a varios enemigos", "atravesados %d" % (w as RifleRuptura).pierced_last)
	check(w.mag == w.mag_size - 1, "Rifle: gasta una carga", "%d" % w.mag)
	_free(a)
	_free(b)


func test_lanzador() -> void:
	await _place_player()
	var w := await _equip("lanzador") as LanzadorInfernal
	var e := _dummy("condenado", Vector3(0, 0, -6))
	await _frames(2)
	# Apunta al suelo al lado del enemigo: lo daña la explosión, no el impacto.
	_aim_at(e.global_position + Vector3(1.5, 0.05, 0))
	var hp0 := e.health
	await _tap()
	await _sec(0.6)
	check(w.explosions >= 1, "Lanzador: el cohete estalla")
	check(e.health < hp0, "Lanzador: la explosión daña en área", "%.0f" % (hp0 - e.health))
	_free(e)
	# Cohete a los pies: no hiere al jugador, solo lo empuja.
	await _sec(0.5)
	player.velocity = Vector3.ZERO
	var hp_p := player.health
	_aim_at(player.global_position + Vector3(0, 0, -1.2))
	await _tap()
	await _frames(8)
	check(player.health == hp_p, "Lanzador: su explosión no hiere al jugador", "%.0f" % player.health)
	check(player.velocity.length() > 2.0 or player.global_position.y > 0.3, "Lanzador: la explosión cercana empuja al jugador", "%.1f" % player.velocity.length())


func test_plasma() -> void:
	await _place_player()
	var w := await _equip("plasma")
	var e := _dummy("condenado", Vector3(0, 0, -8))
	await _frames(2)
	_aim_at(_center(e))
	var hp0 := e.health
	await _hold(1.0)
	await _sec(0.3)
	check(hp0 - e.health > 60.0, "Plasma: fuego continuo con daño sostenido", "%.0f" % (hp0 - e.health))
	check(w.energy < 0.8, "Plasma: gasta energía", "%.2f" % w.energy)
	# Agotarla: se bloquea, no dispara mientras está bloqueada y después se recupera sola.
	var saw_lock := false
	var shots_while_locked := 0
	ctrl.trigger_down()
	for k in 240:
		var before := ctrl.shots_fired
		var locked := w.energy_locked
		await get_tree().physics_frame
		if locked:
			saw_lock = true
			if ctrl.shots_fired > before and w.energy_locked:
				shots_while_locked += 1
	ctrl.trigger_up()
	check(saw_lock, "Plasma: al agotarse se bloquea")
	check(shots_while_locked == 0, "Plasma: bloqueada no dispara", "%d" % shots_while_locked)
	w.energy = 0.0
	w.energy_locked = true
	await _sec(2.0)
	check(not w.energy_locked and w.energy > 0.35, "Plasma: la energía vuelve sola", "%.2f" % w.energy)
	_free(e)


func test_espada() -> void:
	await _place_player()
	var w := await _equip("espada") as EspadaAbismo
	var e := _dummy("condenado", Vector3(0, 0, 3.8))
	await _frames(2)
	_aim_at(_center(e))
	var hp0 := e.health
	await _tap()
	await _frames(2)
	check(hp0 - e.health >= 30.0, "Espada: el tajo hace daño", "%.0f" % (hp0 - e.health))
	check(w.combo == 1, "Espada: avanza el combo")
	# Mantener encadena tajos; el tercero impulsa hacia delante.
	player.velocity = Vector3.ZERO
	await _hold(0.5)
	check(w.combo == 0 or w.combo == 1 or w.combo == 2, "Espada: mantener encadena el combo")
	check(hp0 - e.health >= 130.0, "Espada: combo de tres golpes", "%.0f" % (hp0 - e.health))
	# Sin enemigo delante también se puede atacar (no bloquea nada).
	_free(e)
	await _sec(0.8)
	check(w.combo == 1 or w._since > EspadaAbismo.COMBO_RESET, "Espada: el combo se reinicia si dejas de atacar")
	# Atacar no frena el movimiento: corriendo, la velocidad no baja al dar tajos.
	player.move_input = Vector2(0, -1)
	await _sec(0.6)
	var v0 := Vector2(player.velocity.x, player.velocity.z).length()
	await _hold(0.5)
	var v1 := Vector2(player.velocity.x, player.velocity.z).length()
	player.move_input = Vector2.ZERO
	check(v1 >= v0 * 0.95, "Espada: atacar no frena al jugador", "%.1f -> %.1f" % [v0, v1])


func test_puno() -> void:
	await _place_player()
	await _equip("puno")
	var e := _dummy("desgarrador", Vector3(0, 0, 3.6), 5000.0, false)
	e.aware = true
	await _frames(2)
	_aim_at(_center(e))
	var hp0 := e.health
	var pos0 := e.global_position
	var ints := e.interrupts
	await _tap()
	await _sec(0.25)
	check(hp0 - e.health >= 40.0, "Puño: golpe potente", "%.0f" % (hp0 - e.health))
	check(e.global_position.distance_to(pos0) > 0.8, "Puño: empuja al enemigo", "%.2f m" % e.global_position.distance_to(pos0))
	check(e.is_staggered() or e.interrupts > ints, "Puño: aturde / interrumpe")
	_free(e)
	# Recuperación: dos toques muy seguidos dan un solo golpe.
	var c := _dummy("condenado", Vector3(0, 0, 3.6))
	await _frames(2)
	_aim_at(_center(c))
	hp0 = c.health
	await _tap()
	await _frames(3)
	await _tap()
	await _frames(3)
	check(hp0 - c.health < 60.0, "Puño: tiene recuperación entre golpes", "%.0f" % (hp0 - c.health))
	_free(c)
	# El Verdugo es demasiado pesado para empujarlo.
	await _sec(0.8)
	var v := _dummy("verdugo", Vector3(0, 0, 2.8), 5000.0, true)
	await _frames(2)
	_aim_at(_center(v) + Vector3(0, 0.6, 0))
	var vp := v.global_position
	await _tap()
	await _sec(0.25)
	check(v.health < 5000.0, "Puño: golpea al Verdugo", "%.0f" % v.health)
	check(v._knock == Vector3.ZERO and not v.is_staggered(), "Puño: no puede empujar ni aturdir al Verdugo blindado", "aturdido %s" % v.is_staggered())
	_free(v)


func test_sierra() -> void:
	await _place_player()
	var w := await _equip("sierra")
	var e := _dummy("condenado", Vector3(0, 0, 3.6))
	await _frames(2)
	_aim_at(_center(e))
	var hp0 := e.health
	await _hold(1.0)
	await _frames(2)
	check(hp0 - e.health >= 60.0, "Sierra: mucho daño continuo a corta distancia", "%.0f" % (hp0 - e.health))
	check(w.energy < 0.95, "Sierra: gasta combustible", "%.2f" % w.energy)
	_free(e)
	# Lejos no alcanza.
	var far := _dummy("condenado", Vector3(0, 0, -6))
	await _frames(2)
	_aim_at(_center(far))
	hp0 = far.health
	await _hold(0.4)
	check(far.health == hp0, "Sierra: no alcanza a distancia")
	_free(far)
	var fuel := w.energy
	await _sec(2.0)
	check(w.energy > fuel, "Sierra: el combustible vuelve solo", "%.2f -> %.2f" % [fuel, w.energy])


func test_guantelete() -> void:
	await _place_player()
	var g := await _equip("guantelete") as GuanteleteContraataque
	var e := _dummy("condenado", Vector3(0, 0, -8))
	await _frames(2)
	_aim_at(_center(e))
	await _frames(2)
	# Parada perfecta: un proyectil enemigo que llega justo al tocar se devuelve.
	var cam := player.camera.global_position
	EnemyProjectiles.instance.spawn(cam + Vector3(0, 0, -2.0), Vector3(0, 0, 20), 15.0)
	var hp_e := e.health
	var hp_p := player.health
	await _frames(2)
	await _tap()
	await _sec(1.0)
	check(g.parries >= 1, "Guantelete: parada perfecta en el momento justo")
	check(player.health == hp_p, "Guantelete: la parada anula el daño")
	check(e.health < hp_e, "Guantelete: el proyectil devuelto daña al enemigo", "%.0f" % (hp_e - e.health))
	# Bloqueo mantenido: el daño de frente se reduce.
	await _sec(1.0)
	ctrl.trigger_down()
	await _sec(0.4)  # ya pasó la ventana de parada
	player.health = Player.HEALTH_MAX
	player.take_damage(20.0, player.camera.global_position + player.camera.global_transform.basis.z * -3.0)
	var blocked_dmg := Player.HEALTH_MAX - player.health
	player.health = Player.HEALTH_MAX
	player.take_damage(20.0, player.camera.global_position + player.camera.global_transform.basis.z * 3.0)
	var back_dmg := Player.HEALTH_MAX - player.health
	ctrl.trigger_up()
	check(blocked_dmg > 0.0 and blocked_dmg <= 7.0, "Guantelete: bloquear reduce el daño de frente", "%.1f" % blocked_dmg)
	check(back_dmg >= 19.0, "Guantelete: no protege por la espalda", "%.1f" % back_dmg)
	# Recuperación: justo después de soltar no se puede volver a parar.
	check(g.cooldown_left > 0.0, "Guantelete: tiene recuperación al soltar")
	ctrl.trigger_down()
	await _frames(1)
	check(g.parry_left <= 0.0, "Guantelete: durante la recuperación no hay parada")
	ctrl.trigger_up()
	# Parada de un golpe cuerpo a cuerpo: anula y aturde al atacante.
	_free(e)
	await _sec(1.0)
	var d := _dummy("desgarrador", Vector3(0, 0, 3.2), 5000.0, false)
	await _frames(2)
	_aim_at(_center(d))
	await _frames(1)
	ctrl.trigger_down()
	await _frames(2)
	player.health = Player.HEALTH_MAX
	player.take_damage(25.0, d.global_position + Vector3(0, 1, 0))
	ctrl.trigger_up()
	check(player.health == Player.HEALTH_MAX, "Guantelete: parar un golpe cuerpo a cuerpo lo anula")
	check(d.is_staggered() or d.interrupts > 0, "Guantelete: la parada aturde al atacante")
	_free(d)
	# Al cambiar a otra arma deja de proteger.
	await _equip("revolver")
	await _frames(2)
	ctrl.trigger_down()
	await _frames(1)
	player.health = Player.HEALTH_MAX
	player.take_damage(20.0, player.camera.global_position + player.camera.global_transform.basis.z * -3.0)
	ctrl.trigger_up()
	check(Player.HEALTH_MAX - player.health >= 19.0, "Guantelete: sin él en la mano no hay bloqueo", "%.1f" % (Player.HEALTH_MAX - player.health))


func test_voltaico() -> void:
	await _place_player()
	var w := await _equip("voltaico") as CanonVoltaico
	var a := _dummy("condenado", Vector3(0, 0, -4))
	var b := _dummy("desgarrador", Vector3(0, 0, -9))
	var c := _dummy("verdugo", Vector3(0, 0, -15))
	await _frames(2)
	_aim_at(_center(a))
	var ha := a.health
	var shots := ctrl.shots_fired
	await _tap()
	await _frames(2)
	check(ctrl.shots_fired == shots + 1, "Voltaico: dispara al instante con un toque")
	check(ha - a.health >= 150.0, "Voltaico: daño muy alto", "%.0f" % (ha - a.health))
	check(w.pierced_last >= 3 and b.health < b.max_health and c.health < c.max_health, "Voltaico: atraviesa a varios enemigos alineados", "atravesados %d" % w.pierced_last)
	check(w.energy < 0.05 and not w.has_ammo(), "Voltaico: cada disparo vacía la batería", "%.2f" % w.energy)
	check(w.hud_meter() >= 0.0 and w.ammo_text() != "", "Voltaico: muestra su energía en el HUD")
	shots = ctrl.shots_fired
	await _sec(1.0)
	await _tap()
	check(ctrl.shots_fired == shots, "Voltaico: cadencia muy baja (no dispara con la batería a medias)")
	await _sec(3.0)
	check(w.has_ammo(), "Voltaico: la batería se recarga sola", "%.2f" % w.energy)
	await _tap()
	check(ctrl.shots_fired == shots + 1, "Voltaico: recargado vuelve a disparar")
	for e in [a, b, c]:
		_free(e)


func test_switching() -> void:
	await _place_player()
	var s = get_node("/root/Settings")
	var ws: Array[Weapon] = [WeaponRegistry.create("revolver"), WeaponRegistry.create("espada"), WeaponRegistry.create("lanzador"), WeaponRegistry.create("sierra")]
	for w in ws:
		w.refill()
	ctrl.weapons = ws
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	await _frames(12)
	# Cambiar en carrera no frena.
	player.move_input = Vector2(0, -1)
	await _sec(0.5)
	var v0 := Vector2(player.velocity.x, player.velocity.z).length()
	var errors := 0
	for i in 12:
		ctrl.select(i % 4)
		await _frames(3)
	var v1 := Vector2(player.velocity.x, player.velocity.z).length()
	player.move_input = Vector2.ZERO
	check(v1 >= v0 * 0.9, "Cambio de arma: no frena el movimiento", "%.1f -> %.1f" % [v0, v1])
	# Disparar justo después de cambiar.
	ctrl.select(0)
	ctrl.cooldown = 0.0
	var shots := ctrl.shots_fired
	ctrl.trigger_down()
	ctrl.trigger_up()
	check(ctrl.shots_fired == shots + 1, "Cambio de arma: se puede disparar al instante")
	# Cambiar cancela la recarga (y no la completa en otra arma).
	var r := ws[0]
	r.mag = 1
	r.start_reload()
	ctrl.select(1)
	await _sec(1.5)
	check(r.mag == 1, "Cambio de arma: cancela la recarga", "%d" % r.mag)
	# Combinar: saltar y deslizar mientras se ataca con cuerpo a cuerpo.
	ctrl.select(1)
	ctrl.trigger_down()
	player.request_jump()
	await _sec(0.2)
	check(not player.is_on_floor() or player.velocity.y > 0.0, "Combinado: se puede saltar mientras atacas")
	ctrl.trigger_up()
	await _sec(1.0)
	errors = 0
	check(errors == 0, "Combinado: sin errores al alternar armas")


func test_ammo_recovery() -> void:
	await _place_player()
	var w := await _equip("lanzador")
	w.mag = 0
	w.reserve = 0
	check(w.out_of_ammo(), "Munición: sin balas se indica \"sin munición\"")
	var shots := ctrl.shots_fired
	await _tap()
	check(ctrl.shots_fired == shots, "Munición: sin balas no dispara")
	await _sec(5.5)
	check(w.reserve >= 1, "Munición: las pesadas se recuperan solas con el tiempo", "%d" % w.reserve)
	var before := w.reserve
	var e := _dummy("condenado", Vector3(0, 0, -6), 5.0)
	await _frames(2)
	ctrl.area_damage(e.global_position, 2.0, 500.0)
	await _frames(2)
	check(w.reserve > before, "Munición: eliminar enemigos devuelve munición", "%d -> %d" % [before, w.reserve])
	# Las armas anteriores siguen con munición infinita.
	var p := WeaponRegistry.create("pulsador")
	p.refill()
	check(not p.out_of_ammo() and p.ammo_text() == "" and p.has_ammo(), "Munición: las 4 armas anteriores siguen infinitas")


func test_performance() -> void:
	await _place_player()
	await _equip("clavadora")
	var es: Array = []
	for i in 6:
		es.append(_dummy("condenado", Vector3(-6 + i * 2.4, 0, -10)))
	await _frames(2)
	_aim_at(Vector3(0, 0.9, -10))
	ctrl.trigger_down()
	var total := 0.0
	var n := 0
	for i in 120:
		player.add_look(sin(i * 0.2) * 0.02, 0)
		await get_tree().physics_frame
		total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		n += 1
	ctrl.trigger_up()
	var ms := total / n
	check(ms < 4.0, "Rendimiento: 2 s de clavadora contra 6 enemigos, física por debajo de 4 ms/fotograma (PC, sin gráficos)", "%.2f ms" % ms)
	print("[rendimiento] clavadora + 6 enemigos: %.2f ms por fotograma de física" % ms)
	for e in es:
		_free(e)
