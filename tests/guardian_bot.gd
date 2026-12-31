extends "res://tests/beasts_test.gd"
## Jugador automático para las pruebas del Guardián Serpentino. Solo reacciona a lo que ya se ve marcado
## en el suelo y tarda REACT segundos en darse cuenta: lo que él esquiva, se puede esquivar en el móvil.

const S := GuardianSerpentino.State
var REACT := float(OS.get_environment("REACT")) if OS.has_environment("REACT") else 0.27

var _seen := {}
var _clock := 0.0
var _goal := Vector3.INF
var _still := 0.0
var _blocked := Vector3.ZERO
var _armed := false
var _held := false
var _hold_t := 0.0
var _switch_t := 0.0
## Suelo de la pelea (x, z): el jugador automático no se sale de ahí.
var area := Rect2()


func _new_bot() -> void:
	_seen.clear()
	_goal = Vector3.INF
	_blocked = Vector3.ZERO
	_held = false
	_switch_t = 0.0


func _noticed(key: String) -> bool:
	if not _seen.has(key):
		_seen[key] = _clock
	return _clock - float(_seen[key]) >= REACT


## Peligros a la vista: {"shape": "circle"/"strip"/"ring", ..., "low": se puede saltar}.
func _threats(e: GuardianSerpentino) -> Array:
	var out: Array = []
	var n := e.attacks_started
	if e._fan.visible and _noticed("fan%d" % n):
		out.append({"shape": "circle", "c": e.global_position, "r": e.zar_reach + 0.4})
	var dash := e.state in [S.EMB_DASH, S.CAZ_DASH]
	if (e._line.visible or dash) and _noticed("line%d.%d" % [n, e.dash_count - int(e.state == S.CAZ_DASH)]):
		var from := e.global_position
		var dir := e._dir if dash else -e._line.global_basis.z.normalized()
		var w := e.emb_width + 0.7 if dash or e.state in [S.EMB_WIND, S.CAZ_WIND] else e.mord_radius + 0.8
		out.append({"shape": "strip", "a": from, "b": from + dir * 26.0, "half": w})
	for b: Dictionary in e._balls:
		var m := (b["mark"] as Node3D).global_position
		if _noticed("ball%s" % str(m)):
			out.append({"shape": "circle", "c": m, "r": e.llu_radius + 0.6})
	for q: Dictionary in e._pools:
		if _noticed("pool%s" % str(q["p"])):
			out.append({"shape": "circle", "c": q["p"], "r": e.pool_radius + 0.4})
	if e.state == S.PERS_OUT and _noticed("arm%d" % n):
		# el brazo ya vuela: apartarse de por donde va
		out.append({"shape": "strip", "a": e._bite, "b": e._bite + e._dir * 9.0, "half": e.mord_radius + 1.0})
	for t: Dictionary in e.venom.threats():
		if _noticed("v%d" % t["id"]):
			out.append(t)
	return out


func _inside(t: Dictionary, p: Vector3) -> bool:
	match t["shape"]:
		"circle":
			return Vector2(p.x - t["c"].x, p.z - t["c"].z).length() < float(t["r"])
		"strip":
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(t["a"].x, t["a"].z), Vector2(t["b"].x, t["b"].z))
			return q.distance_to(Vector2(p.x, p.z)) < float(t["half"])
		"ring", "shock":
			return t["shape"] == "ring" and GuardianHazards.inside(t, p)
	return false


func _danger(p: Vector3, list: Array) -> bool:
	for t: Dictionary in list:
		if _inside(t, p):
			return true
	return false


func _clear_way(p: Vector3, q: Vector3) -> bool:
	var up := Vector3(0, 0.8, 0)
	return player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + up, q + up, WeaponController.LAYER_WORLD | WeaponController.LAYER_ENEMY)).is_empty()


func _dodge(e: GuardianSerpentino, delta := 1.0 / 60.0) -> void:
	_clock += delta
	var p := player.global_position
	var list := _threats(e)
	var jump := false
	# La cola se salta al empezar a girar.
	if e._ring.visible:
		_noticed("tail%d" % e.attacks_started)
	if e.state == S.COLA and _noticed("tail%d" % e.attacks_started) and p.distance_to(e.global_position) < e.cola_reach + 1.0:
		jump = true
	jump = _venom_moves(e, p, list) or jump
	if jump and player.is_on_floor():
		player.request_jump()
	if _goal != Vector3.INF:
		var g := _goal - p
		g.y = 0.0
		_still = _still + delta if player.velocity.length() < 3.0 else 0.0
		if _still > 0.12:
			_blocked = g.normalized()
			_still = 0.0
			_goal = Vector3.INF
		elif g.length() < 0.8 or _danger(_goal, list):
			_goal = Vector3.INF
	if area.size != Vector2.ZERO and not area.has_point(Vector2(p.x, p.z)):
		var c := area.get_center()
		_goal = p + (Vector3(c.x, p.y, c.y) - p).limit_length(6.0)
	elif _goal == Vector3.INF and _danger(p, list):
		var best := INF
		var v := Vector3(player.velocity.x, 0, player.velocity.z) / 20.0
		for r: float in [2.5, 4.0, 6.0, 9.0, 12.0]:
			for i in 16:
				var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
				var q := p + d * r
				if area.size != Vector2.ZERO and not area.has_point(Vector2(q.x, q.z)) or _danger(q, list):
					continue
				var c := r - 3.0 * v.dot(d) + (20.0 if _blocked.dot(d) > 0.5 else 0.0) + (4.0 if q.distance_to(e.global_position) < 3.5 else 0.0)
				if r > 3.0 and _danger(p + d * r * 0.5, list):
					c += 1.5
				if c < best and _clear_way(p, q):
					best = c
					_goal = q
			if best < INF:
				break
		if best == INF:
			# en un rincón: no hay sitio limpio en línea recta, hay que rodear
			var route := _way_out(p, list)
			for q in route:
				if Vector2(q.x - p.x, q.z - p.z).length() > 1.2:
					_goal = Vector3(q.x, p.y, q.z)
					break
	var go := Vector3.ZERO
	if _goal != Vector3.INF:
		go = _goal - p
		go.y = 0.0
		go = go.normalized()
	if not _armed:
		player.yaw = 0.0
		player.move_input = Vector2(go.x, -go.z)
		player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
		return
	_shoot(e, delta, p, go, list)


## Camino a pie más corto hasta un sitio limpio, rodeando paredes. Vacío = no lo hay.
func _way_out(p: Vector3, list: Array) -> PackedVector3Array:
	var best := PackedVector3Array()
	var least := INF
	for r: float in [4.0, 7.0, 10.0, 14.0, 19.0]:
		for i in 12:
			var q := p + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0) * r
			if area.size != Vector2.ZERO and not area.has_point(Vector2(q.x, q.z)) or _danger(q, list):
				continue
			var path := NavigationServer3D.map_get_path(Enemy.nav_map, p, q, true)
			if path.is_empty() or Vector2(path[-1].x - q.x, path[-1].z - q.z).length() > 1.0 or absf(path[-1].y - p.y) > 1.5:
				continue
			var l := 0.0
			for k in path.size() - 1:
				l += path[k].distance_to(path[k + 1])
			if l < least:
				least = l
				best = path
		if least < INF:
			break
	return best


## Lo que se salta (la onda del salto y la oleada) y la salida del anillo. Devuelve true si toca saltar.
func _venom_moves(e: GuardianSerpentino, p: Vector3, list: Array) -> bool:
	var jump := false
	for t: Dictionary in list:
		match t.get("kind", ""):
			"onda":
				var gap := Vector2(p.x - t["c"].x, p.z - t["c"].z).length() - float(t["r"])
				jump = jump or gap > 0.0 and gap / e.onda_speed < 0.2
			"oleada":
				if _inside(t, p):
					var gap: float = (p - (t["front"] as Vector3)).dot(t["dir"])
					jump = jump or gap > 0.0 and gap / maxf(e.wave_speed - player.velocity.dot(t["dir"]), 5.0) < 0.22
			"anillo":
				if _inside(t, p):
					_goal = (t["c"] as Vector3) + (t["gap"] as Vector3) * (float(t["r"]) + 3.0)
					_goal.y = p.y
	return jump


func _spent(w: Weapon) -> bool:
	if w is MinigunDoble:
		return (w as MinigunDoble).overheated
	return not w.can_fire() and not w.is_melee()


func _shoot(e: GuardianSerpentino, delta: float, p: Vector3, go: Vector3, list: Array) -> void:
	var ctrl := player.weapons
	# Con varias armas: usa la primera que esté lista, como quien cambia mientras otra recarga.
	_switch_t -= delta
	if ctrl.weapons.size() > 1 and _switch_t <= 0.0:
		for i in ctrl.weapons.size():
			var w := ctrl.weapons[i]
			if _spent(w) or w.is_melee() and p.distance_to(e.global_position) > 7.0 and i < ctrl.weapons.size() - 1:
				continue
			if i != ctrl.current:
				if _held:
					ctrl.trigger_up()
					_held = false
				ctrl.select(i)
				_switch_t = 0.35
			break
	var wp := ctrl.weapon()
	var to := e.global_position + Vector3(0, 2.0, 0) - player.camera.global_position
	var flat := Vector3(to.x, 0, to.z)
	var melee := wp.is_melee()
	if go == Vector3.ZERO:
		var want := 2.6 if melee else 6.0 if wp.id == "infierno" else 5.0 if wp.id in ["matadora", "escopeta"] else 11.0
		var n := flat.normalized()
		go = n * clampf((flat.length() - want) / 2.0, -1.0, 1.0) + (Vector3.ZERO if melee else n.cross(Vector3.UP) * 0.5 * signf(sin(_clock * 0.7)))
		if _danger(p + go.limit_length(1.0) * 1.5, list):
			go = Vector3.ZERO
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z) + 0.035 * sin(_clock * 5.0), 1.0 - exp(-25.0 * delta))
	player.pitch = lerpf(player.pitch, atan2(to.y, flat.length()), 1.0 - exp(-25.0 * delta))
	player._apply_rotation()
	var aimed := absf(angle_difference(player.yaw, atan2(-to.x, -to.z))) < 0.15 and (not melee or flat.length() < 5.5)
	if aimed and not _held:
		ctrl.trigger_down()
		_held = true
		_hold_t = 0.0
	elif _held:
		_hold_t += delta
		if not aimed or not wp.automatic and _hold_t > 0.2:
			ctrl.trigger_up()
			_held = false
	var local := Basis(Vector3.UP, -player.yaw) * go.limit_length(1.0)
	player.move_input = Vector2(local.x, -local.z)
	player.set_sprint(true)      # se esquiva corriendo, como haría el jugador


func _open(kind: String) -> void:
	main.queue_free()
	await _frames(5)
	load("res://scripts/main.gd").level_kind = kind
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(8)
	player = main.player
	player.invulnerable = true


func _until(cond: Callable, secs := 20.0) -> bool:
	for i in int(secs * 60.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false
