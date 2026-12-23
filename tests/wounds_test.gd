extends Node
## Pruebas de heridas visibles y deterioro (scripts/game/wounds.gd), en la sala de pruebas.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/wounds_test.tscn

const KINDS := ["condenado", "desgarrador", "verdugo", "ejecutor", "calavera"]
const MECH := ["verdugo", "calavera"]
const WEAPONS := ["voltaico", "misiles", "katana", "matadora", "minigun", "infierno", "cola", "hojas", "brazales"]
const BLOODY := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]   # celdas de carne

var main: Node
var player: Player
var ctrl: WeaponController
var w: Wounds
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
	seed(11)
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
	w = Wounds.instance
	main.arena.stop()

	await _test_placement()
	await _test_states()
	await _test_weapons()
	await _test_sever()
	await _test_limits()
	await _test_together()
	main.restart_level()
	check(w.active_marks() == 0, "Reiniciar el nivel las quita")

	print("\n==== RESULTADOS HERIDAS ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _spawn(kind: String, pos := Vector3(0, 0.1, -4), clean := true) -> Enemy:
	if clean:
		main.arena.stop()
		w.clear()
		Dismember.instance.clear()
	player.global_position = Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = 0.0
	player.add_look(0, 0)
	var e: Enemy = main.arena.spawn(kind, pos)
	e.global_position = pos + (Vector3(0, 1.4, 0) if kind == "calavera" else Vector3.ZERO)
	e.rotation.y = PI
	e.set_physics_process(false)
	await _frames(3)
	return e


func _marks(e: Enemy) -> Array:
	var out := []
	for l in w._layers:
		if is_same(l["enemy"], e):
			for m in l["marks"]:
				out.append([l, m])
	return out


## Disparo recto a un punto del enemigo, sin tocar su vida.
func _poke(e: Enemy, to: Vector3, fx: String, dealt := 0.0) -> void:
	var from := Vector3(to.x, to.y, to.z + 3.0)
	w.hit(e, to + Vector3(0, 0, 0.4), from, Vector3.FORWARD, fx, {"dealt": dealt})


## Distancia de un punto a la superficie del modelo (en el espacio de la parte).
func _gap(e: Enemy, node: Node3D, p: Vector3) -> float:
	var best := INF
	for mi: MeshInstance3D in Wounds._targets(e):
		if mi.get_parent() != node:
			continue
		var q := mi.transform.affine_inverse() * p
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var n := (f[i + 1] - f[i]).cross(f[i + 2] - f[i])
			if n.length_squared() < 1e-14:
				continue
			n = n.normalized()
			if Geometry3D.ray_intersects_triangle(q + n * 0.1, -n, f[i], f[i + 1], f[i + 2]) != null:
				best = minf(best, absf((q - f[i]).dot(n)))
			for j in 3:
				best = minf(best, q.distance_to(Geometry3D.get_closest_point_to_segment(q, f[i + j], f[i + (j + 1) % 3])))
	return best


func _test_placement() -> void:
	for kind: String in KINDS:
		var e: Enemy = await _spawn(kind)
		var worst := 0.0
		var off := 0.0
		var n := 0
		var mid := (e.body_zone["node"] as Node3D).global_transform * (((e.body_zone["a"] as Vector3) + (e.body_zone["b"] as Vector3)) * 0.5)
		for i in 8:
			w.clear()
			await _frames(1)
			var to := mid + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), 0)
			_poke(e, to, "minigun" if i % 2 else "misiles")
			await _frames(3)
			for row: Array in _marks(e):
				var l: Dictionary = row[0]
				var m: Dictionary = row[1]
				if m["cell"] in Wounds.PROFILES["minigun"]["flesh"] + Wounds.PROFILES["minigun"]["metal"] and i % 2:
					var at: Vector3 = (l["node"] as Node3D).global_transform * (m["pos"] as Vector3)
					off = maxf(off, Vector2(at.x - to.x, at.y - to.y).length())
					n += 1
				var v: PackedVector3Array = m["v"]
				for k in range(0, v.size(), maxi(1, v.size() / 12)):
					worst = maxf(worst, _gap(e, l["node"], v[k]))
		check(n >= 3 and off < 0.01, "%s: la marca sale justo donde da la bala (%d)" % [e.enemy_name, n], "%.3f" % off)
		check(worst < 0.003, "%s: pegadas a la superficie, ni flotan ni la atraviesan" % e.enemy_name, "%.4f" % worst)
		# Cada parte lleva las suyas al moverse.
		var l: Dictionary = w._layers[0]
		var node: Node3D = l["node"]
		node.rotation.x += 0.4
		await get_tree().process_frame
		await get_tree().process_frame
		check((l["mi"] as MeshInstance3D).global_transform.is_equal_approx(node.global_transform), "%s: siguen a la animación" % e.enemy_name)


func _test_states() -> void:
	for kind: String in KINDS:
		var e: Enemy = await _spawn(kind)
		var seen: Array[int] = []
		var cells := {}
		var mid := (e.body_zone["node"] as Node3D).global_position + Vector3(0, 0.6 if kind != "calavera" else 0.1, 0)
		if kind == "desgarrador":
			mid.y = e.global_position.y + 0.7
		for goal: float in [0.9, 0.5, 0.15]:
			e.health = e.max_health * goal
			for i in 3:
				_poke(e, mid + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0), "minigun")
				await _frames(8)
			await _frames(20)
			seen.append(w.active_marks(e))
			for row: Array in _marks(e):
				cells[row[1]["cell"]] = true
		check(seen[0] <= 6 and seen[1] > seen[0] and seen[2] > seen[1], "%s: se deteriora por estados (%d, %d, %d marcas)" % [e.enemy_name, seen[0], seen[1], seen[2]])
		check(w.state_of(e) == 3 and is_equal_approx(e.health, e.max_health * 0.15), "%s: el deterioro no toca la vida" % e.enemy_name)
		if kind in MECH:
			check(not cells.keys().any(func(c: int) -> bool: return c in BLOODY), "%s: daño mecánico, sin sangre" % e.enemy_name, str(cells.keys()))
			check(cells.has(27) and (cells.has(21) or cells.has(22) or cells.has(31)), "%s: metal expuesto y placas abiertas" % e.enemy_name, str(cells.keys()))
		else:
			check(cells.has(13) or cells.has(14) or cells.has(15), "%s: sangre alrededor de las heridas" % e.enemy_name, str(cells.keys()))


## Armas de verdad, a corta distancia, contra uno de carne y uno mecánico.
func _test_weapons() -> void:
	var by := {}
	for kind: String in ["condenado", "verdugo"]:
		for id: String in WEAPONS:
			var e: Enemy = await _spawn(kind, Vector3(0, 0.1, -2.3))
			e.max_health = 9000.0
			e.health = 9000.0
			player.pitch = -0.12
			player.add_look(0, 0)
			var weapon := WeaponRegistry.create(id)
			weapon.refill()
			ctrl.weapons = [weapon]
			ctrl.current = 0
			ctrl.cooldown = 0.0
			ctrl.weapon_changed.emit(0)
			ctrl.trigger_down()
			await _frames(45)
			ctrl.trigger_up()
			var cells := {}
			for row: Array in _marks(e):
				cells[int(row[1]["cell"])] = true
			var p: Dictionary = Wounds.PROFILES[id]
			var mine: Array = p["metal"] if kind == "verdugo" else p["flesh"] + p["metal"]
			check(cells.keys().any(func(c: int) -> bool: return c in mine), "%s contra %s: deja su propia marca" % [id, e.enemy_name], str(cells.keys()))
			by[id] = p["flesh"]
			check(is_equal_approx(e.max_health - e.health, e.damage_taken), "%s contra %s: el daño no cambia" % [id, e.enemy_name])
			e.die()
			await _frames(2)
	check(by["voltaico"] != by["infierno"] and by["katana"] != by["minigun"] and by["brazales"] != by["cola"], "Cada tipo de arma tiene marcas distintas")


func _test_sever() -> void:
	for c: Array in [["condenado", "arm_l"], ["desgarrador", "leg_fl"], ["verdugo", "leg_l"], ["ejecutor", "leg_l"], ["calavera", "horn_l"], ["verdugo", "shield_l"]]:
		var e: Enemy = await _spawn(c[0])
		var d: Dictionary = e.limbs[c[1]]
		var p := Dismember.limb_center(e, c[1])
		_poke(e, p, "minigun")
		_poke(e, p + Vector3(0, 0.07, 0), "matadora")
		await _frames(4)
		var on := _marks(e).filter(func(r: Array) -> bool: return Wounds._inside(r[0]["node"], d)).size()
		Dismember.instance.sever(e, c[1], Vector3(0, 0.2, -1), 0.4)
		await _frames(12)
		var left := 0
		for r: Array in _marks(e):
			var n: Node3D = r[0]["node"]
			if is_same(n, d["slice"]):
				for v: Vector3 in r[1]["v"]:
					left += int(v.y < -float(d["cut"]) - 0.001)
			elif Wounds._inside(n, d):
				left += 1
		var gone := w._layers.filter(func(l: Dictionary) -> bool: return l["enemy"] == null)
		check(on > 0 and left == 0, "%s, %s: no queda ninguna herida flotando" % [e.enemy_name, c[1]], "%d %d" % [on, left])
		var ok: bool = not gone.is_empty()
		for l: Dictionary in gone:
			var box := (l["node"] as MeshInstance3D).get_aabb().grow(0.01)
			for m: Dictionary in l["marks"]:
				for v: Vector3 in m["v"]:
					ok = ok and box.has_point((l["rel"] as Transform3D) * v)
		check(ok, "%s, %s: las marcas se van con la pieza" % [e.enemy_name, c[1]], str(gone.size()))
	var e: Enemy = await _spawn("condenado")
	_poke(e, Dismember.limb_center(e, "arm_l"), "minigun")
	await _frames(3)
	Dismember.instance.sever(e, "arm_l", Vector3.FORWARD, 0.4)
	main.arena.stop()
	await _frames(int((Dismember.LIFE + Dismember.FADE) * 60.0) + 10)
	check(w.active_marks() == 0 and w._pool.size() == Wounds.MAX_LAYERS[2], "Al desaparecer la pieza y el enemigo, vuelven a la reserva", "%d %d" % [w.active_marks(), w._pool.size()])


func _test_limits() -> void:
	var st := get_node("/root/Settings")
	var kids := w.get_child_count()
	for lv in 3:
		st.values["effects_level"] = lv
		main.arena.stop()
		w.clear()
		var es: Array[Enemy] = []
		for i in 8:
			es.append(await _spawn(KINDS[i % 5], Vector3(-7.0 + i * 2.0, 0.1, -6), false))
		var most := 0
		var one := 0
		var layers := 0
		var worst := 0
		var sum := 0
		for f in 150:
			for e in es:
				e.health = e.max_health * (1.0 - f / 160.0)
				var p := e.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 1.6), 0)
				_poke(e, p, ["minigun", "misiles", "katana", "infierno"][f % 4], 10.0)
			await get_tree().physics_frame
			var t := Time.get_ticks_usec()
			w._physics_process(1.0 / 60.0)
			w._process(1.0 / 60.0)
			t = Time.get_ticks_usec() - t
			sum += t
			worst = maxi(worst, t)
			most = maxi(most, w.active_marks())
			layers = maxi(layers, w._layers.size())
			for e in es:
				one = maxi(one, w.active_marks(e))
		print("[rendimiento] efectos %d: %d marcas en %d mallas; %.2f ms de media, %.1f el peor (8 enemigos, 480 impactos/s)" % [lv, most, layers, sum / 150000.0, worst / 1000.0])
		check(most <= Wounds.MAX_MARKS[lv] and most > 30 and one <= Wounds.MAX_PER_ENEMY[lv] and layers <= Wounds.MAX_LAYERS[lv], "Efectos %d: respeta los topes (%d marcas, %d en uno, %d mallas)" % [lv, most, one, layers])
		check(w._marks == w.active_marks(), "Efectos %d: la cuenta de marcas cuadra" % lv, "%d %d" % [w._marks, w.active_marks()])
		for e in es:
			var n: int = w._enemies[e.get_instance_id()]["count"]
			if n != w.active_marks(e):
				check(false, "Cuenta por enemigo", "%d %d" % [n, w.active_marks(e)])
		check(sum / 150000.0 < 4.0, "Efectos %d: coste acotado con todo lleno (PC)" % lv, "%.2f" % (sum / 150000.0))
	st.values["effects_level"] = 1
	check(w.get_child_count() == kids, "Reserva fija: no se crean mallas en combate")


## Los cinco a la vez, vivos y moviéndose, con armas de verdad hasta que mueren.
func _test_together() -> void:
	main.arena.stop()
	w.clear()
	for id: String in ["minigun", "misiles", "katana"]:
		for i in KINDS.size():
			main.arena.spawn(KINDS[i], Vector3(-6 + i * 3.0, 0.1, -7))
		var weapon := WeaponRegistry.create(id)
		weapon.refill()
		ctrl.weapons = [weapon]
		ctrl.current = 0
		ctrl.weapon_changed.emit(0)
		w.stats["marks"] = 0
		w.stats["missed"] = 0
		var k0: int = main.arena.kills
		for f in 1200:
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
			weapon.refill()
			ctrl.trigger_down()
			await get_tree().physics_frame
			if id != "minigun":
				ctrl.trigger_up()
		ctrl.trigger_up()
		print("[combate] %s: %d bajas, %d marcas, %d sin sitio" % [id, main.arena.kills - k0, w.stats["marks"], w.stats["missed"]])
		check(w.stats["marks"] > 10 and main.arena.kills > k0, "Los cinco juntos con %s: heridas y bajas (%d, %d)" % [id, w.stats["marks"], main.arena.kills - k0])
		main.arena.stop()
		await _frames(20)
