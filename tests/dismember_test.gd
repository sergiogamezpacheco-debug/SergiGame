extends Node
## Pruebas de desmembramientos (scripts/game/dismember.gd), en la sala de pruebas.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/dismember_test.tscn

const KINDS := ["condenado", "desgarrador", "verdugo", "ejecutor", "calavera"]

var main: Node
var player: Player
var ctrl: WeaponController
var dis: Dismember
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
	seed(7)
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
	ctrl = player.weapons
	dis = Dismember.instance
	main.arena.stop()

	await _test_pieces()
	await _test_soldier()
	await _test_hunter()
	await _test_heavy()
	await _test_sniper()
	await _test_drone()
	await _test_zones()
	await _test_weapons()
	await _test_physics()
	await _test_pool()
	await _test_together()

	print("\n==== RESULTADOS DESMEMBRAMIENTOS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ utilidades

func _spawn(kind: String, pos: Vector3, p_pos := Vector3(0, 0.05, 8), live := true) -> Enemy:
	main.arena.stop()
	dis.clear()
	player.respawn()
	player.global_position = p_pos
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = 0.0
	player.add_look(0, 0)
	player.invulnerable = true
	await _frames(2)
	var e: Enemy = main.arena.spawn(kind, pos)
	e.global_position = pos
	e.set_physics_process(live)
	await _frames(20 if live else 3)
	return e


func _cut(e: Enemy, ids: Array) -> void:
	for id: String in ids:
		dis.sever(e, id, Vector3(0, 0, -1), 0.4)


func _shots_in(frames: int) -> int:
	var n := 0
	var ep := EnemyProjectiles.instance
	var last := ep._next
	for i in frames:
		await get_tree().physics_frame
		n += posmod(ep._next - last, EnemyProjectiles.POOL)
		last = ep._next
	return n


func _walked(e: Enemy, frames: int) -> float:
	var d := 0.0
	for i in frames:
		var a := e.global_position
		await get_tree().physics_frame
		d += Vector2(e.global_position.x - a.x, e.global_position.z - a.z).length()
	return d


## Volumen y agujeros: en una malla cerrada cada arista la comparten dos caras.
func _open_edges(m: Mesh) -> int:
	var edges := {}
	var f := m.get_faces()
	for i in range(0, f.size(), 3):
		for j in 3:
			var a := str(f[i + j].snapped(Vector3.ONE * 0.0005))
			var b := str(f[i + (j + 1) % 3].snapped(Vector3.ONE * 0.0005))
			if f[i + j].distance_to(f[i + (j + 1) % 3]) < 0.001:
				continue   # astillas de menos de 1 mm: no se ven
			var k := a + b if a < b else b + a
			edges[k] = int(edges.get(k, 0)) + 1
	return edges.values().filter(func(n: int) -> bool: return n % 2 == 1).size()


# ------------------------------------------------------------------ piezas

func _test_pieces() -> void:
	for kind: String in KINDS:
		var e: Enemy = await _spawn(kind, Vector3(0, 0.1, -6), Vector3(0, 0.05, 8), false)
		var empty: Array[String] = []
		var holes: Array[String] = []
		for id: String in e.limbs:
			var m := Dismember._piece_mesh(e, id)
			if m.get_surface_count() == 0 or m.get_aabb().size.length() < 0.1:
				empty.append(id)
			if e.limbs[id]["slice"]:
				var s := Dismember._split_of(e, id)
				for side: String in ["up", "down"]:
					var all := ArrayMesh.new()
					var st := SurfaceTool.new()
					for part: Array in s[side]:
						st.append_from(part[0], 0, Transform3D.IDENTITY)
					st.commit(all)
					if _open_edges(all) > 0:
						holes.append("%s/%s %d" % [id, side, _open_edges(all)])
		check(empty.is_empty() and e.limbs.size() >= 7, "%s: %d partes separables con malla" % [e.enemy_name, e.limbs.size()], str(empty))
		check(holes.is_empty(), "%s: los cortes quedan cerrados, sin huecos" % e.enemy_name, str(holes))
		# Al perderlo todo no queda ninguna malla flotando fuera del cuerpo.
		var ids := e.limbs.keys().filter(func(l: String) -> bool: return l != "head")
		_cut(e, ids)
		var floating: Array[String] = []
		for id: String in ids:
			for mi: MeshInstance3D in (e.limbs[id]["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
				if mi.visible and mi.position.length() > 0.8:
					floating.append(id)
		check(floating.is_empty(), "%s: sin partes, nada queda flotando" % e.enemy_name, str(floating))


# ------------------------------------------------------------------ comportamiento

func _test_soldier() -> void:
	var e: Condenado = await _spawn("condenado", Vector3(0, 0.1, -2))
	var normal := await _walked(e, 120)
	_cut(e, ["leg_l"])
	var limp := await _walked(e, 120)
	check(limp > 0.2 and limp < normal * 0.5, "Soldado sin una pierna: mucho más lento (%.1f m frente a %.1f)" % [limp, normal])
	var n := await _shots_in(200)
	check(n >= 5, "Soldado sin una pierna: sigue disparando (%d)" % n)
	_cut(e, ["leg_r"])
	await _frames(60)
	var still := await _walked(e, 120)
	var weak_y := e.weak_shape.global_position.y
	var head_y := (e.parts["head"] as Node3D).global_position.y
	check(still < 0.05, "Soldado sin piernas: no se desplaza", "%.2f" % still)
	check(absf(weak_y - head_y) < 0.12, "Soldado sin piernas: la cabeza se golpea donde se ve", "%.2f %.2f" % [weak_y, head_y])
	n = await _shots_in(200)
	check(n >= 5, "Soldado sin piernas: dispara desde el suelo (%d)" % n)
	_cut(e, ["forearm_r"])
	await _frames(5)
	n = await _shots_in(240)
	check(n == 0 and e.alive, "Soldado sin el brazo del fusil: deja de disparar", str(n))
	var fus := (e.parts["weapon"] as Node3D).find_children("*", "MeshInstance3D", true, false).any(func(m): return m.visible)
	check(not fus, "Soldado: el fusil se va con el brazo")


func _test_hunter() -> void:
	var e: Desgarrador = await _spawn("desgarrador", Vector3(0, 0.1, -2), Vector3(0, 0.05, 6), false)
	_cut(e, ["leg_fl"])
	check(e.can_leap() and e.mobility < 1.0, "Cazador sin una pata delantera: más lento, aún salta")
	_cut(e, ["leg_br"])
	e.set_physics_process(true)
	var high := 0.0
	var leaps := 0
	var y0 := e.global_position.y
	var was := e.state
	for i in 700:
		await get_tree().physics_frame
		if e.state == Desgarrador.State.POUNCE:
			high = maxf(high, e.global_position.y - y0)
			if was != e.state:
				leaps += 1
		was = e.state
	check(not e.can_leap() and leaps > 0 and high < 0.4, "Cazador sin una pata trasera: no salta, arremete a ras de suelo (%d, %.2f m)" % [leaps, high])
	_cut(e, ["leg_fr"])
	await _frames(90)
	var n0 := e.attacks_started
	var d := await _walked(e, 200)
	check(d < 0.1 and e.attacks_started == n0, "Cazador con una sola pata: ni persigue ni ataca", "%.2f" % d)


func _test_heavy() -> void:
	var e: Verdugo = await _spawn("verdugo", Vector3(0, 0.1, -4))
	_cut(e, ["shield_l", "hip_plate"])
	check(is_equal_approx(e.armor_multiplier, 0.35) and is_equal_approx(e.health, 500.0), "Blindado sin placas: mismas estadísticas")
	_cut(e, ["barrel_0"])
	var n := await _shots_in(330)
	check(n >= 6 and n <= 14, "Blindado con un cañón: dispara a la mitad (%d balas)" % n)
	_cut(e, ["weapon"])
	await _frames(3)
	n = await _shots_in(330)
	check(n == 0 and e.alive, "Blindado sin minigun: deja de disparar", str(n))
	_cut(e, ["leg_l"])
	check(e.mobility < 0.5, "Blindado sin una pierna: mucho más lento")
	_cut(e, ["leg_r"])
	await _frames(60)
	var core := e.weak_shape.global_position.y
	var seen := (e.parts["torso"] as Node3D).global_position.y + 0.7
	check(absf(core - seen) < 0.12, "Blindado sin piernas: el núcleo se golpea donde se ve", "%.2f %.2f" % [core, seen])


func _test_sniper() -> void:
	var e: Ejecutor = await _spawn("ejecutor", Vector3(0, 0.1, -14))
	_cut(e, ["forearm_l"])
	e.reload = 0.0
	var s0 := e.shots
	await _frames(170)
	check(e.shots > s0 and e.aim_time() > Ejecutor.AIM_TIME * 1.4, "Francotirador sin el brazo izquierdo: dispara a una mano, apuntando más lento")
	_cut(e, ["leg_l", "leg_r"])
	await _frames(40)
	s0 = e.shots
	var d := await _walked(e, 320)
	check(d < 0.05 and e.shots > s0, "Francotirador sin piernas: quieto y sigue disparando", "%.2f %d" % [d, e.shots - s0])
	e.reload = 0.0
	for i in 200:
		await get_tree().physics_frame
		if e.state == Ejecutor.State.AIM:
			break
	_cut(e, ["arm_r"])
	check(e.state == Ejecutor.State.MOVE and not e._laser.visible, "Francotirador: perder el brazo del rifle corta el apuntado")
	s0 = e.shots
	await _frames(300)
	check(e.shots == s0, "Francotirador sin el brazo del rifle: deja de disparar")


func _test_drone() -> void:
	var e: Calavera = await _spawn("calavera", Vector3(0, 4, -4))
	var pal: Enemy = main.arena.spawn("condenado", Vector3(3, 0.1, -4))
	pal.set_physics_process(false)
	await _frames(60)
	check(e.ally == pal and pal.boost > 1.0, "Dron: potencia al aliado")
	_cut(e, ["horn_l"])
	await _frames(40)
	check(pal.boost > 1.0, "Dron con un cuerno: mantiene el enlace")
	_cut(e, ["horn_r"])
	await _frames(60)
	check(e.ally == null and is_equal_approx(pal.boost, 1.0) and not e._beam.visible, "Dron sin cuernos: deja de potenciar")
	_cut(e, ["thruster_0"])
	await _frames(60)
	check(not e.is_on_floor(), "Dron con dos propulsores: sigue en el aire")
	_cut(e, ["thruster_1"])
	await _frames(120)
	check(e.is_on_floor() and e.alive, "Dron con un propulsor: cae al suelo")
	var n := await _shots_in(300)
	check(n >= 3, "Dron en el suelo: aún dispara (%d)" % n)
	_cut(e, ["jaw"])
	await _frames(3)
	n = await _shots_in(300)
	check(n == 0, "Dron sin mandíbula: deja de disparar", str(n))


# ------------------------------------------------------------------ zonas y armas

func _test_zones() -> void:
	for c: Array in [["condenado", {"arm_l": "forearm_l", "leg_l": "leg_l", "shin_r": "shin_r", "head": "head"}], ["ejecutor", {"leg_r": "leg_r", "head": "head"}],
			["verdugo", {"leg_l": "leg_l", "shin_r": "shin_r"}], ["desgarrador", {"leg_fl": "leg_fl", "head": "head"}], ["calavera", {"horn_l": "horn_l", "jaw": "jaw"}]]:
		var e: Enemy = await _spawn(c[0], Vector3(0, 0.1, -4), Vector3(0, 0.05, 4), false)
		e.rotation.y = PI
		var eye := player.camera.global_position
		var bad: Array[String] = []
		for id: String in c[1]:
			var p := Dismember.limb_center(e, id)
			var dir := (p - eye).normalized()
			var z := dis.zone(e, p - dir * 0.4, dir)
			if z != id and z != c[1][id]:
				bad.append("%s->%s" % [id, z])
		var body: Vector3 = (e.body_zone["node"] as Node3D).global_transform * (((e.body_zone["a"] as Vector3) + (e.body_zone["b"] as Vector3)) * 0.5)
		var bd := (body - eye).normalized()
		var tz := dis.zone(e, body - bd * 0.5, bd)
		if tz != "" and not c[0] in ["desgarrador", "ejecutor"]:   # de frente se lo tapan la cabeza y el brazo
			bad.append("torso->" + tz)
		check(bad.is_empty(), "%s: cada disparo cuenta en la parte que toca" % e.enemy_name, str(bad))


func _hit(e: Enemy, id: String, amount: float, fx: String) -> void:
	var p := Dismember.limb_center(e, id)
	var from := p + Vector3(0, 0.2, 6)
	var res := {"dealt": amount, "killed": false, "crit": false}
	dis.hit(e, p - (p - from).normalized() * 0.3, from, (p - from).normalized(), fx, res)


func _test_weapons() -> void:
	var cut_by := {}
	for fx: String in ["minigun", "cola", "infierno", "veneno", "quemadura", "matadora", "sierra", "katana", "hojas", "voltaico", "misiles"]:
		var per_hit: float = {"minigun": 9.0, "cola": 6.0, "infierno": 48.0, "veneno": 7.0, "quemadura": 3.0, "matadora": 14.0, "sierra": 9.0, "katana": 42.0, "hojas": 21.0, "voltaico": 60.0, "misiles": 60.0}[fx]
		var limbs := 0
		for r in 8:
			main.arena.stop()
			await get_tree().process_frame
			var e: Enemy = main.arena.spawn("condenado", Vector3(0, 0.1, -4))
			e.set_physics_process(false)
			var dealt := 0.0
			while dealt < 60.0:      # menos daño del que lo mata
				_hit(e, "arm_l", per_hit, fx)
				dealt += per_hit
			limbs += e.lost_limbs.size()
		cut_by[fx] = limbs / 8.0
	print("[armas] partes perdidas por soldado con 60 de daño: ", cut_by)
	check(cut_by["minigun"] == 0.0 and cut_by["cola"] == 0.0 and cut_by["infierno"] == 0.0 and cut_by["veneno"] == 0.0 and cut_by["quemadura"] == 0.0, "Los disparos normales y el daño con el tiempo no arrancan extremidades a un enemigo sano", str(cut_by))
	for fx: String in ["matadora", "sierra", "katana", "voltaico", "misiles"]:
		check(cut_by[fx] > 0.4, "%s: arranca extremidades" % fx, str(cut_by[fx]))
	# Dirección: la pieza sale hacia donde iba el golpe.
	var e: Enemy = await _spawn("condenado", Vector3(0, 0.1, -4), Vector3(0, 0.05, 8), false)
	dis.sever(e, "arm_l", Vector3(0, 0, -1), 0.9)
	check((dis._pieces[0]["body"] as RigidBody3D).linear_velocity.z < -3.0, "La pieza sale en la dirección del impacto")
	# Armas de verdad: el daño es el de siempre, con o sin cortes.
	for id: String in ["voltaico", "misiles", "katana", "matadora", "minigun", "infierno", "cola", "hojas", "brazales"]:
		var v: Enemy = await _spawn("verdugo", Vector3(0, 0.1, -2.2), Vector3(0, 0.05, 0.6), false)
		var w := WeaponRegistry.create(id)
		w.refill()
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.cooldown = 0.0
		ctrl.weapon_changed.emit(0)
		var d0 := ctrl.damage_dealt
		ctrl.trigger_down()
		await _frames(40)
		ctrl.trigger_up()
		check(ctrl.damage_dealt > d0 and is_equal_approx(v.max_health - v.health, v.damage_taken), "%s contra el Blindado: daña igual con el sistema activo" % id)
	# Golpe de gracia en la cabeza.
	var heads := 0
	for i in 6:
		var h: Enemy = await _spawn("condenado", Vector3(0, 0.1, -4), Vector3(0, 0.05, 4), false)
		h.rotation.y = PI
		var p := Dismember.limb_center(h, "head")
		dis.hit(h, p + Vector3(0, 0, 0.2), player.camera.global_position, Vector3.FORWARD, "voltaico", {"dealt": 40.0, "killed": false})
		heads += 100 * int(h.lost_limbs.has("head"))
		h.die()
		dis.hit(h, p + Vector3(0, 0, 0.2), player.camera.global_position, Vector3.FORWARD, "voltaico", {"dealt": 200.0, "killed": true})
		heads += int(h.lost_limbs.has("head"))
	check(heads == 6, "La cabeza solo se separa con el golpe que mata", str(heads))


# ------------------------------------------------------------------ físicas

func _test_physics() -> void:
	# Pegados a una pared fina y lanzados contra ella y contra el suelo, con la máxima fuerza.
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(20, 8, 0.2)
	cs.shape = bs
	wall.add_child(cs)
	main.add_child(wall)
	wall.global_position = Vector3(0, 4, -9)
	var through := 0
	var under := 0
	var far := 0.0
	var total := 0
	get_node("/root/Settings").values["effects_level"] = 2
	for r in 6:
		for kind: String in KINDS:
			var e: Enemy = await _spawn(kind, Vector3(0, 0.1 if kind != "calavera" else 1.5, -8.2), Vector3(0, 0.05, 4), false)
			e.rotation.y = randf() * TAU
			var from: Array[Vector3] = []
			for id: String in e.limbs:
				from.append(Dismember.limb_center(e, id))
				dis.sever(e, id, Vector3(randf_range(-0.5, 0.5), randf_range(-0.8, 0.5), -1).normalized(), 1.0)
			await _frames(110)
			for p: Dictionary in dis._pieces:
				if p["age"] == INF:
					continue
				total += 1
				var at := (p["body"] as RigidBody3D).global_position
				through += int(at.z < -9.0 and at.y < 8.0)
				under += int(at.y < -0.02)
				far = maxf(far, Vector2(at.x, at.z + 8.2).length())
	check(through == 0, "Ninguna pieza atraviesa la pared (%d lanzadas)" % total, str(through))
	check(under == 0, "Ninguna pieza atraviesa el suelo", str(under))
	check(far < 12.0, "Ninguna sale a distancias absurdas (máximo %.1f m)" % far)
	wall.queue_free()
	await _frames(240)
	check(dis.active_pieces() > 0 and dis.moving_pieces() == 0, "Al pararse, las piezas dejan de simular (%d quietas)" % dis.active_pieces(), str(dis.moving_pieces()))
	await _frames(int((Dismember.LIFE + Dismember.FADE) * 60.0))
	check(dis.active_pieces() == 0, "Desaparecen con el tiempo", str(dis.active_pieces()))
	var e: Enemy = await _spawn("condenado", Vector3(0, 0.1, -32), Vector3(0, 0.05, 30), false)
	_cut(e, ["arm_l", "leg_l"])
	await _frames(3)
	check(dis.moving_pieces() == 0 and dis.active_pieces() == 2, "Lejos del jugador no simulan")


func _test_pool() -> void:
	var st := get_node("/root/Settings")
	var kids := dis.get_child_count()
	for lv in 3:
		st.values["effects_level"] = lv
		dis.clear()
		var most := 0
		for r in 5:
			var e: Enemy = main.arena.spawn("verdugo", Vector3(r * 3.0 - 6.0, 0.1, -10))
			e.set_physics_process(false)
			_cut(e, ["arm_l", "arm_r", "leg_l", "leg_r", "weapon"])
			most = maxi(most, dis.active_pieces())
		check(most == Dismember.MAX_PIECES[lv], "Efectos %d: tope de %d piezas" % [lv, Dismember.MAX_PIECES[lv]], str(most))
		main.arena.stop()
		await _frames(3)
	st.values["effects_level"] = 1
	check(dis.get_child_count() == kids, "Las piezas salen de una reserva fija")
	main.restart_level()
	check(dis.active_pieces() == 0, "Reiniciar el nivel las retira")


# ------------------------------------------------------------------ los cinco juntos

func _test_together() -> void:
	main.arena.stop()
	player.global_position = Vector3(0, 0.05, 6)
	player.invulnerable = true
	for id: String in ["misiles", "matadora", "katana"]:
		dis.stats["severed"] = 0
		for i in KINDS.size():
			main.arena.spawn(KINDS[i], Vector3(-6 + i * 3.0, 0.1, -6))
		var w := WeaponRegistry.create(id)
		w.refill()
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.weapon_changed.emit(0)
		var k0: int = main.arena.kills
		var worst := 0
		var sum := 0
		var frames := 0
		for f in 900:
			var near: Enemy = null
			for e: Enemy in main.arena.alive_enemies:
				if near == null or e.distance_to_player() < near.distance_to_player():
					near = e
			if near == null:
				break
			if id == "katana":
				var away := near.global_position - player.global_position
				away.y = 0.0
				if away.length() > 2.2:
					player.global_position = near.global_position - away.normalized() * 2.0
					player.velocity = Vector3.ZERO
			var d := near.global_position + Vector3(0, 0.0 if near is Calavera else 0.9, 0) - player.camera.global_position
			player.yaw = atan2(-d.x, -d.z)
			player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			player.add_look(0, 0)
			w.refill()
			ctrl.trigger_down()
			var t := Time.get_ticks_usec()
			dis._physics_process(0.0)
			dis._process(0.0)
			t = Time.get_ticks_usec() - t
			worst = maxi(worst, t)
			sum += t
			frames += 1
			await get_tree().physics_frame
			ctrl.trigger_up()
		print("[combate] %s: %d s, %d bajas, %d partes arrancadas; sistema %.3f ms de media, %.2f ms el peor" % [id, frames / 60, main.arena.kills - k0, dis.stats["severed"], sum / 1000.0 / maxf(frames, 1), worst / 1000.0])
		check(dis.stats["severed"] > 0, "Los cinco juntos con %s: hay desmembramientos (%d)" % [id, dis.stats["severed"]])
		check(sum / 1000.0 / maxf(frames, 1) < 0.5, "Los cinco juntos con %s: menos de 0,5 ms por fotograma (PC)" % id)
		main.arena.stop()
		await _frames(60)
	# Coste de cortar en caliente y de preparar un enemigo.
	Dismember._meshes.clear()
	Dismember._splits.clear()
	Dismember._dead_mats.clear()
	for kind: String in KINDS:
		var t := Time.get_ticks_usec()
		var e: Enemy = main.arena.spawn(kind, Vector3(0, 0.1, -10))
		var t_first := Time.get_ticks_usec() - t
		e.set_physics_process(false)
		t = Time.get_ticks_usec()
		_cut(e, [e.limbs.keys()[1]])
		print("[coste] %s: aparecer la primera vez %.1f ms, un corte %.2f ms" % [kind, t_first / 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
	main.arena.stop()
