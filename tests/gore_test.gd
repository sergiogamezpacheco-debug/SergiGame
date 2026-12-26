extends Node
## Pruebas de sangre, impactos y manchas (scripts/game/gore.gd), en la sala de pruebas.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/gore_test.tscn

var main: Node
var player: Player
var ctrl: WeaponController
var gore: Gore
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


func _run() -> void:
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	ctrl = player.weapons
	gore = Gore.instance
	main.arena.stop()

	_test_types()
	await _test_weapons()
	await _test_blocked()
	await _test_stains()
	await _test_limits()
	_test_restart()
	await _test_player_oil()

	print("\n==== RESULTADOS SANGRE E IMPACTOS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _enemy(kind: String, pos: Vector3, hp := 99999.0) -> Enemy:
	var e: Enemy = main.arena.spawn(kind, pos)
	e.global_position = pos
	e.max_health = hp
	e.health = hp
	e.set_physics_process(false)
	return e


func _equip(id: String) -> Weapon:
	var w := WeaponRegistry.create(id)
	w.refill()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.cooldown = 0.0
	ctrl.buffered_press = 0.0
	ctrl.weapon_changed.emit(0)
	return w


func _reset() -> void:
	gore.clear()
	gore.stats = {"blood": 0, "mech": 0, "stains": 0, "player_oil": 0}


func _kinds() -> Dictionary:
	var out := {}
	for i in Gore.FLASHES:
		if gore._f_age[i] != INF:
			out[gore._f_kind[i]] = true
	return out


func _test_types() -> void:
	var bio := {"ninja": true, "depredador": true, "desgarrador": true, "juggernaut": true,
		"condenado": true, "ejecutor": true, "verdugo": false, "calavera": false, "loupoli": false}
	var bad := []
	for k: String in bio:
		var e := _enemy(k, Vector3(0, 0, -20))
		if e.biological != bio[k]:
			bad.append(k)
		main.arena.stop()
		if is_instance_valid(e):
			e.queue_free()
	check(bad.is_empty(), "Cada enemigo sabe si es de carne o mecánico", str(bad))


## Se dispara cada arma de verdad y se mira qué materias aparecen.
func _test_weapons() -> void:
	# arma -> [distancia, fotogramas, propio del arma, ¿sangre como destello?]
	var cases := {"voltaico": [6.0, 2, "volt", true], "minigun": [6.0, 70, "", true], "misiles": [8.0, 30, "fire", true],
		"matadora": [5.0, 2, "", true], "katana": [2.6, 2, "", true], "infierno": [4.0, 2, "fire", false],
		"brazales": [2.4, 2, "venom", true], "cola": [6.0, 40, "foam", false], "hojas": [2.4, 2, "", true]}
	for id: String in cases:
		var c: Array = cases[id]
		for kind: String in ["depredador", "verdugo"]:
			player.global_position = Vector3(0, 0.05, 0)
			player.velocity = Vector3.ZERO
			player.yaw = 0.0
			player.pitch = -0.12 if kind == "depredador" else -0.08
			player.add_look(0, 0)
			var e := _enemy(kind, Vector3(0, 0, -float(c[0])))
			_equip(id)
			await _frames(4)
			_reset()
			var seen := {}
			ctrl.trigger_down()
			for i in int(c[1]):
				seen.merge(_kinds())
				await get_tree().physics_frame
			seen.merge(_kinds())
			ctrl.trigger_up()
			var bio := kind == "depredador"
			check(int(gore.stats["blood" if bio else "mech"]) > 0 and int(gore.stats["mech" if bio else "blood"]) == 0, "%s contra %s: impacto del tipo correcto" % [id, kind], str(gore.stats))
			check(seen.has("blood") == (bio and bool(c[3])), "%s contra %s: %s" % [id, kind, "sangra" if bio and c[3] else "sin destello de sangre"], str(seen))
			if String(c[2]) != "":
				check(seen.has(c[2]), "%s contra %s: efecto propio (%s)" % [id, kind, c[2]], str(seen))
			await _frames(6)
			# Quemaduras y veneno siguen un rato: se vacían antes de quitar al enemigo.
			e.die()
			await _frames(3)
			e.queue_free()
			await _frames(3)


func _test_blocked() -> void:
	var e := _enemy("depredador", Vector3(0, 0, -5))
	_reset()
	ctrl._report(e, {"blocked": true}, e.global_position, "minigun")
	check(int(gore.stats["blood"]) == 0, "Un golpe bloqueado no sangra")
	# Dirección: la nube de gotas se mueve hacia quien dispara, no hacia delante.
	_reset()
	var at := Vector3(0, 1, -5)
	for i in 12:
		gore.hit(e, at, Vector3(0, 1, 0), "minigun", {})
	var sum := Vector3.ZERO
	for i in gore._n[0]:
		sum += gore._p_vel[0][i]
	check(sum.z > 0.0, "La sangre sale en dirección contraria al disparo", str(sum))
	var sizes := {}
	for i in Gore.FLASHES:
		if gore._f_age[i] != INF:
			sizes[snappedf(gore._f_size[i], 0.001)] = true
	check(sizes.size() > 6, "Los impactos no son idénticos", str(sizes.size()))
	e.queue_free()
	await _frames(2)


func _test_stains() -> void:
	_reset()
	await _frames(1)
	gore.fling("blood", Vector3(0, 1.2, -4), Vector3.DOWN, 1.0)
	await _frames(30)
	var on: Array = gore._stains.filter(func(s): return s.visible)
	check(on.size() == 1, "La sangre mancha el suelo", str(on.size()))
	if on.size() == 1:
		check(on[0].global_transform.basis.z.normalized().dot(Vector3.UP) > 0.99, "La mancha queda pegada al suelo")
	# Pared más cercana hacia -z
	var hit := gore._ray(Vector3(0, 1.5, -4), Vector3(0, 1.5, -80))
	if not hit.is_empty():
		gore.fling("blood", hit["position"] + hit["normal"] * 1.5, -hit["normal"], 0.6)
		await _frames(30)
		on = gore._stains.filter(func(s): return s.visible and absf(s.global_transform.basis.z.normalized().y) < 0.1)
		check(on.size() == 1, "La sangre mancha las paredes", str(on.size()))
	else:
		check(false, "La sangre mancha las paredes", "no hay pared")
	gore._process(Gore.STAIN_LIFE + Gore.STAIN_FADE * 0.5)
	check(gore._stains.any(func(s): return s.visible and s.material_override.alpha_scissor_threshold > 0.4), "Las manchas se deshacen poco a poco")
	gore._process(Gore.STAIN_FADE)
	check(gore.active_stains() == 0, "Las manchas desaparecen con el tiempo", str(gore.active_stains()))


func _test_limits() -> void:
	var kids := gore.get_child_count()
	var es := []
	for i in 6:
		es.append(_enemy("depredador" if i % 2 else "verdugo", Vector3(-5 + i * 2.0, 0, -8)))
	var st := get_node("/root/Settings")
	for lv in 3:
		st.values["effects_level"] = lv
		_reset()
		var mx_s := 0
		var mx_d := 0
		var t := 0
		for f in 90:
			for e: Enemy in es:
				gore.hit(e, e.global_position + Vector3(0, 1, 0), Vector3(0, 1.5, 0), "misiles", {})
			mx_s = maxi(mx_s, gore.active_stains())
			mx_d = maxi(mx_d, gore.active_drops())
			var t0 := Time.get_ticks_usec()
			gore._process(1.0 / 60.0)
			t += Time.get_ticks_usec() - t0
			await get_tree().physics_frame
		check(mx_s <= Gore.MAX_STAINS[lv] and mx_s > 5, "Efectos %d: tope de manchas (%d de %d)" % [lv, mx_s, Gore.MAX_STAINS[lv]])
		check(mx_d <= Gore.MAX_DROPS[lv] * 2, "Efectos %d: tope de gotas (%d de %d)" % [lv, mx_d, Gore.MAX_DROPS[lv] * 2])
		print("[rendimiento] efectos %d, todo lleno: %.3f ms por fotograma" % [lv, t / 90000.0])
		check(t / 90000.0 < 1.5, "Efectos %d: menos de 1,5 ms por fotograma con todo lleno (PC)" % lv, "%.3f" % (t / 90000.0))
	st.values["effects_level"] = 1
	check(gore.get_child_count() == kids, "No se crean ni destruyen nodos en combate", "%d -> %d" % [kids, gore.get_child_count()])
	for e: Enemy in es:
		e.queue_free()
	await _frames(2)


func _test_restart() -> void:
	main.restart_level()
	check(gore.active_stains() == 0 and gore.active_drops() == 0, "Reiniciar el nivel limpia la sangre")


## El protagonista es un robot: pierde aceite, no sangre.
func _test_player_oil() -> void:
	gore.clear()
	player.invulnerable = false
	player.respawn()
	await _frames(10)
	var blood: int = gore.stats["blood"]
	var oil: int = gore.stats["player_oil"]
	player.take_damage(25.0, player.global_position + Vector3(2, 0, -2))
	check(gore.stats["player_oil"] == oil + 1 and gore.active_drops() > 0 and gore.stats["blood"] == blood, "Jugador: un golpe suelta aceite y nada de sangre")
	check(player.oil_stage() == 0, "Jugador: con el 75 % de la vida todavía no gotea")
	oil = gore.stats["player_oil"]
	for i in 6:
		player.take_damage(0.5, player.global_position)
	check(gore.stats["player_oil"] <= oil + 1, "Jugador: el daño continuo se junta en un solo chorro")
	player.health = player.health_max * 0.15
	oil = gore.stats["player_oil"]
	await _frames(45)
	check(player.oil_stage() == 3 and gore.stats["player_oil"] >= oil + 3, "Jugador: malherido va goteando")
	await get_tree().process_frame
	check(player.arms.oil_marks.all(func(m: MeshInstance3D) -> bool: return m.visible), "Jugador: malherido tiene los antebrazos manchados")
	player.health = player.health_max
	await _frames(20)
	oil = gore.stats["player_oil"]
	await _frames(60)
	check(gore.stats["player_oil"] == oil, "Jugador: recuperado deja de gotear")
	gore.clear()
	player.take_damage(9999.0, player.global_position + Vector3(2, 0, 0))
	check(gore.active_drops() > 10 and player.health == player.health_max, "Jugador: al caer revienta en aceite y reaparece")
	player.invulnerable = true
