extends "res://tests/beasts_test.gd"
## Pruebas del jefe Grandullón.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/grandullon_test.tscn
## Variable ONLY=modelo,ataques,nuevos,doce,esquiva,escudo,fases,impulsos,ia,muerte,trono,campana,arena para probar solo algunas partes.

const S := Grandullon.State
const L := "Grandullón"


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	var M = load("res://scripts/main.gd")
	M.auto_start_combat = false
	M.level_kind = "test"
	M.keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	var only := OS.get_environment("ONLY")
	if only == "" or "modelo" in only:
		await test_model()
	Grandullon.default_skip_intro = true
	if only == "" or "ataques" in only:
		await test_attacks()
	if only == "" or "nuevos" in only:
		await test_new_attacks()
	if only == "" or "doce" in only:
		await test_moves()
	if only == "" or "esquiva" in only:
		await test_dodging()
	if only == "" or "escudo" in only:
		await test_shield()
	if only == "" or "fases" in only:
		await test_phases()
	if only == "" or "impulsos" in only:
		await test_thrust()
	if only == "" or "ia" in only:
		await test_ai()
	if only == "" or "muerte" in only:
		await test_death()
	Grandullon.default_skip_intro = false
	if only == "" or "trono" in only:
		await test_intro()
	if only == "" or "campana" in only:
		await test_campaign()
	if only == "" or "arena" in only:
		await test_arena()
	settings.reset_all()
	print("\n==== RESULTADOS GRANDULLÓN ====")
	for r in results:
		print(r)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _boss(pos: Vector3, attack := "ninguno") -> Grandullon:
	var e := _spawn("grandullon", pos) as Grandullon
	e.aware = true
	e.last_seen_pos = player.global_position
	e.force_attack = attack
	e.rotation.y = PI        # de cara al jugador (que está hacia +Z)
	return e


# ------------------------------------------------------------------ modelo y sujeción de las armas

func test_model() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(20)
	var parts := 0
	var tris := 0
	for n in e.visual.find_children("*", "MeshInstance3D", true, false):
		parts += 1
		tris += ((n as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	check(parts <= 56 and tris <= 14000 and e.is_on_floor(), "%s: modelo optimizado (%d mallas, %d triángulos) sobre el suelo" % [L, parts, tris])
	check(e.state == S.INTRO and e.apply_damage(50.0, e.global_position + Vector3(0, 1.5, 0), 0).get("blocked", false), "%s: presentación sin recibir daño" % L)
	check(Grandullon.current == e, "%s: aparece su barra de vida" % L)
	await _sec(e.intro_time + 0.3)
	check(e.state != S.INTRO, "%s: después empieza a combatir" % L)
	# Colocación en todas las poses: su derecha es +X.
	var m := e.model
	e.set_physics_process(false)
	var ok := true
	var held := true
	for pose: String in GrandullonModel.POSES:
		m.pose = pose
		m.update(0.0, true)
		var gun := e.to_local(m.gun.global_position)
		var rack := e.to_local(m.rack.global_position)
		var sh := e.to_local(m.hand_l.global_position)
		if gun.x < 0.8 or rack.x > -0.6 or m.rack.position.z < 0.25 or sh.x > -0.4:
			ok = false
			print("  colocación: ", pose, gun, rack, sh)
		# la muñeca llega a la mano: el arma no flota
		var wrist: Vector3 = m._fore[0].transform * Vector3(0, -GrandullonModel.FORE, 0)
		var gap := wrist.distance_to(m.hand_r.position + m.hand_r.basis.y * 0.12)
		if gap > 0.08:
			held = false
			print("  hueco en la mano: ", pose, " ", gap)
	check(ok, "%s: minigun a la derecha, lanzamisiles a la izquierda de la espalda y escudo en la izquierda en todas las poses" % L)
	check(held and m.gun.get_parent() == m.hand_r and m.shield.get_parent() == m.hand_l, "%s: la mano sujeta siempre la minigun" % L)
	check(m.missiles.size() == 5, "%s: cinco misiles" % L)
	await _free(e)
	check(Grandullon.current == null, "%s: la barra desaparece al irse" % L)


# ------------------------------------------------------------------ ataques

var quiet_ok := true


func check_quiet(ok: bool) -> void:
	quiet_ok = quiet_ok and ok


## Lanza un ataque. dodge: "" (quieto), "lado", "atras" o "saltar" en el estado dodge_state cuando
## le quedan menos de `at` segundos.
func _attack(kind: String, dist: float, ph := 1, dodge := "", dodge_state := -1, at := 9.0) -> Dictionary:
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, 12 - dist))
	await _frames(3)
	e.phase = ph
	e.force_attack = kind
	e.cooldown = 0.0
	player.invulnerable = false
	player.health = player.health_max
	var hp := player.health
	var info := {"wind": 0.0, "warn": false, "left": 5, "empty": false}
	var moved := false
	for i in 700:
		await get_tree().physics_frame
		player.health = maxf(player.health, 1.0)
		if e.attacks_started > 0:
			e.force_attack = "ninguno"
		if e.state in [S.RAF_WIND, S.BAR_WIND, S.MIS_WIND, S.PIS_WIND, S.CORT_WIND, S.EMP_WIND, S.DESC_WIND]:
			info["wind"] += 1.0 / 60.0
		if e._fan.visible or e._stomp_ring.visible or e._laser.visible or e._strip.visible or e._wave.visible or e.missiles_flying() > 0:
			info["warn"] = true
		info["empty"] = info["empty"] or e.model.missiles_left == 0 and e.model.missiles.all(func(n: Node3D) -> bool: return not n.visible)
		if not moved and dodge != "" and e.state == dodge_state and e.timer < at:
			moved = true
			if dodge == "saltar":
				player.request_jump()
			else:
				player.move_input = Vector2(1, 0) if dodge == "lado" else Vector2(0, -1)
				player.set_sprint(true)      # se esquiva corriendo, como haría el jugador
		if e.attacks_started > 0 and e.state == S.STALK and e.missiles_flying() == 0:
			break
	await _sec(0.4)
	player.move_input = Vector2.ZERO
	player.set_sprint(false)
	info["lost"] = hp - player.health
	player.invulnerable = true
	info["left"] = e.model.missiles_left
	info["e"] = e
	return info


## Vueltas a la sala a 15 m del centro, sin parar. Si choca, da la vuelta.
var _way := 1.0


func _circle() -> Vector2:
	if player.move_input != Vector2.ZERO and player.is_on_wall():
		_way = -_way
	var p := player.global_position
	p.y = 0.0
	var t := Vector3(-p.z, 0, p.x).normalized() * _way + p.normalized() * clampf((15.0 - p.length()) * 0.3, -1.0, 1.0)
	return Vector2(t.x, -t.z).limit_length(1.0)


## Vida que quita una ráfaga entera (o un misil) según cómo se mueva el jugador (a 16 m).
func _burst_run(how: String, kind := "rafaga") -> float:
	await _place_player(Vector3(11, 0.1, 10), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(3)
	player.invulnerable = false
	player.health = player.health_max
	player.yaw = 0.0
	e.force_attack = kind
	e.cooldown = 0.0
	var side := 1.0
	var tanda := 0
	for i in 260:
		await get_tree().physics_frame
		if e.attacks_started > 0:
			e.force_attack = "ninguno"
		if how == "cambiando" and e.state == S.RAFAGA and e._gap <= 0.0 and e._tanda != tanda:
			tanda = e._tanda         # cambia de rumbo cuando empieza cada tanda
			side = -side
		# recto: siempre hacia el mismo lado, rodeándolo
		player.move_input = _circle() * side if how != "quieto" and (e.state in [S.RAFAGA, S.MISILES] or e.missiles_flying() > 0 or e.state == S.MIS_WIND or e.state == S.RAF_WIND and e.timer < 0.45) else Vector2.ZERO
		if e.attacks_started > 0 and e.state == S.STALK and e.missiles_flying() == 0:
			break
	player.move_input = Vector2.ZERO
	await _frames(20)
	player.invulnerable = true
	var lost := player.health_max - player.health
	await _free(e)
	return lost


func test_attacks() -> void:
	# [ataque, distancia, esquiva, estado, segundos que faltan, nombre]
	for t: Array in [
			["barrido", 11.0, "saltar", S.BARRIDO, 0.88, "barrido (saltando)"],
			["misiles", 16.0, "lado", S.MISILES, 9.0, "misil (saliendo del círculo)"],
			["pisoton", 4.0, "saltar", S.PIS_WIND, 0.2, "pisotón (saltando)"]]:
		var r := await _attack(t[0], t[1])
		check(r["lost"] > 5.0 and r["warn"] and r["wind"] >= 0.75, "%s · %s: avisa %.2f s y te alcanza si te quedas quieto (%.0f de vida)" % [L, t[0], r["wind"], r["lost"]])
		check(r["lost"] <= 50.0, "%s · %s: no te mata de una vez" % [L, t[0]], str(r["lost"]))
		if t[0] == "misiles":
			check(r["left"] == 4, "%s · misiles: gasta uno en la fase 1 y desaparece de su hueco" % L, str(r["left"]))
		await _free(r["e"])
		r = await _attack(t[0], t[1], 1, t[2], t[3], t[4])
		check(r["lost"] <= 3.1, "%s · %s: se esquiva" % [L, t[5]], "pierde %.0f" % r["lost"])
		await _free(r["e"])
	# Ráfaga: quieto o en línea recta te alcanza; cambiando de rumbo, casi nada.
	var got := {}
	for how: String in ["quieto", "recto", "cambiando"]:
		var sum := 0.0
		for n in 4:
			sum += await _burst_run(how)
		got[how] = sum / 4.0
	check(got["quieto"] > 20.0 and got["quieto"] <= 55.0, "%s · ráfaga: quieto pierdes %.0f de vida" % [L, got["quieto"]])
	check(got["recto"] >= 6.0, "%s · ráfaga: corriendo siempre recto ya no te libras (%.0f)" % [L, got["recto"]])
	check(got["cambiando"] <= got["recto"] * 0.6 and got["cambiando"] <= 9.0, "%s · ráfaga: cambiando de dirección se esquiva (%.0f)" % [L, got["cambiando"]])
	var fly := 0.0
	for n in 4:
		fly += await _burst_run("recto", "misiles") / 4.0
	check(fly >= 8.0, "%s · misil: cae donde vas a estar si no cambias de rumbo (%.0f)" % [L, fly])
	# Los cinco misiles, uno a uno, y la recarga.
	var f := await _attack("cerco", 16.0, 3)
	var e: Grandullon = f["e"]
	while e.model.missiles_left > 0:
		e.model.launch()
	check(f["empty"], "%s: los cinco misiles se gastan y los cinco huecos quedan vacíos" % L)
	# Se reponen solos mientras sigue peleando.
	e.force_attack = "rafaga"
	e.phase = 1
	e.cooldown = 0.0
	var seen := {}
	var most := 0
	var jumps := 0
	for i in 60 * 18:
		await get_tree().physics_frame
		if i == 300:
			e.force_attack = "ninguno"
		if i == 600 and e.state == S.STALK:
			e._start_guard()
		var now := e.model.missiles.filter(func(n: Node3D) -> bool: return n.visible).size()
		check_quiet(now == e.model.missiles_left)
		if now > most:
			jumps = maxi(jumps, now - most)
			most = now
			seen[e.state] = true
	check(e.model.missiles_left == 5 and jumps == 1 and quiet_ok, "%s: repone los cinco misiles uno a uno, y lo que se ve coincide con lo que tiene" % L)
	check(seen.size() >= 2 and e.bullets > 0, "%s: recarga mientras camina, dispara o usa el escudo" % L, str(seen))
	await _free(e)
	# Persecución rodeando una pared.
	var from := Vector3(0, 0.1, -20)
	await _place_player(Vector3(0, 0.1, 14), true)
	_wall_between(player.global_position, from)
	await _frames(2)
	e = _boss(from)
	var t := -1.0
	for i in 3000:                    # anda a 1,3 m/s: tarda, pero llega
		await get_tree().physics_frame
		if e.distance_to_player() < 10.0:
			t = i / 60.0
			break
	_remove_wall()
	check(t > 0.0, "%s: te persigue rodeando una pared (%.1f s)" % [L, t], str(e.global_position))
	await _free(e)


# ------------------------------------------------------------------ ataques nuevos de las fases 2 y 3

## Juega como alguien que lee los avisos: salta lo bajo, se desliza bajo lo alto y sale de los círculos.
func _dodge(e: Grandullon) -> void:
	var to := player.global_position - e.global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var go := Vector3.ZERO
	var right := Vector3(-flat.z, 0, flat.x).normalized()
	_dodge_moves(e, flat, dist, right)
	go += _bot_go
	# círculos de los misiles
	for m: Dictionary in e._missiles:
		if not m["on"]:
			continue
		var d: Vector3 = player.global_position - (m["to"] as Vector3)
		d.y = 0.0
		if d.length() < e.mis_radius + 1.2:
			go += d.normalized() if d.length() > 0.1 else right
	if e._cerco:
		go = e._exit
	match e.state:
		S.RAF_WIND, S.RAFAGA:
			# cambia de rumbo cuando empieza cada tanda
			if e.state == S.RAFAGA and e._gap <= 0.0 and e._tanda != _bot_tanda:
				_bot_tanda = e._tanda
				_bot_side = -_bot_side
			go += right * _bot_side
		S.BARRIDO:
			var ray := e._fwd().rotated(Vector3.UP, deg_to_rad(e.bar_arc * 0.5) * e._swing)
			var gap := rad_to_deg(ray.signed_angle_to(flat, Vector3.UP)) * e._from_side
			var secs: float = gap / e.bar_arc * float(e._ph(e.bar_time)) + maxf(e.timer - float(e._ph(e.bar_time)), 0.0)
			# Huyendo de un misil sale por el lado contrario al barrido: a 12 m/s, corriendo en su mismo sentido, cae del salto en las balas.
			var with := -right * e._from_side
			if go.dot(with) > 0.0:
				go = -with
			if not e._high and secs > 0.0 and secs < 0.24 and player.is_on_floor():
				player.stop_slide()
				player.request_jump()
			elif e._high and secs > -0.1 and secs < 0.3 and not player.is_sliding:
				player.start_slide()
			elif player.is_sliding and (not e._high or secs < -0.15):
				player.stop_slide()
		S.CORT_WIND, S.CORTINA:
			# no se mete en la línea de fuego
			var line := e._aim - e.global_position
			line = Vector3(line.x, 0, line.z).normalized()
			var off := flat - line * flat.dot(line)
			if off.length() < 2.5 and off.length() > 0.05:
				var away := off.normalized()
				go = go - away * minf(go.dot(away), 0.0) + away * 0.6
		S.EMP_WIND, S.EMPUJON:
			go += right * _bot_side
		S.PIS_WIND:
			if e.timer < 0.2 and player.is_on_floor():
				player.request_jump()
	if e.state != S.BARRIDO and player.is_sliding:
		player.stop_slide()
	if e._wave_r > 0.0 and dist - e._wave_r < (e._wave_speed + 6.0) * 0.17 and dist > e._wave_r and player.is_on_floor():
		player.request_jump()
	if go == Vector3.ZERO and dist < 9.0 and e.state not in [S.BARRIDO, S.VENT]:
		go = flat.normalized()
	go = go.limit_length(1.0)
	# En el borde de la sala sigue por él. Tirar hacia el centro lo dejaba temblando dentro de la franja de disparo.
	var out := Vector3(player.global_position.x, 0, player.global_position.z)
	if out.length() > 24.0 and go != Vector3.ZERO:
		out = out.normalized()
		var along := go - out * go.dot(out)
		go = ((along.normalized() if along.length() > 0.1 else out.cross(Vector3.UP) * _bot_side) - out * 0.3).normalized()
	# Atascado contra una pared o un obstáculo: lo rodea, como haría cualquiera.
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_bot_stuck = _bot_stuck + 1 if go != Vector3.ZERO and speed < 3.0 else 0
	if _bot_stuck > 8:
		_bot_stuck = 0
		_bot_round = 24
		_bot_turn = -_bot_turn
	if _bot_round > 0:
		_bot_round -= 1
		go = go.rotated(Vector3.UP, 1.9 * _bot_turn) if go != Vector3.ZERO else go
	player.yaw = 0.0
	player.move_input = Vector2(go.x, -go.z)
	player.set_sprint(true)      # se esquiva corriendo, como haría el jugador


var _bot_go := Vector3.ZERO
var _bot_lock := 0.0


## Los ataques de GrandullonMoves: solo mira lo que se ve (franja, círculo, láser) y tarda en reaccionar.
func _dodge_moves(e: Grandullon, flat: Vector3, dist: float, right: Vector3) -> void:
	_bot_go = Vector3.ZERO
	if e.state != S.MOVE:
		_bot_lock = 0.0
		return
	var m := e.moves
	var p := player.global_position
	if e._strip.visible:
		var d := -e._strip.global_basis.z.normalized()
		var rel := p - e._strip.global_position
		rel.y = 0.0
		var off := rel - d * rel.dot(d)
		var wide := e._strip.global_basis.x.length() * 0.5 + (2.2 if m.kind in ["plomo", "cruzado"] else 1.4)
		if off.length() < wide:
			_bot_go += (off.normalized() if off.length() > 0.15 else d.cross(Vector3.UP) * _bot_side)
	if m.disc.visible and m.step != "baja":
		var c := p - m.disc.global_position
		c.y = 0.0
		if c.length() < m.disc.global_basis.x.length() + 1.2:
			_bot_go += c.normalized() if c.length() > 0.3 else right * _bot_side
	if m.laser.visible:
		# corre de lado y, cuando el láser se queda fijo, cambia de sentido
		_bot_lock = _bot_lock + 1.0 / 60.0 if m._locked else 0.0
		if _bot_lock > 0.1 and _bot_lock < 0.118:
			_bot_side = -_bot_side
		if m.kind in ["precision", "bombardeo"]:
			_bot_go += right * _bot_side
		elif m._locked and _bot_lock > 0.1:
			# por el lado que deja libre la minigun
			var line := m._spot - p
			line.y = 0.0
			_bot_go = -line.normalized()
	elif m.kind == "retro" and dist > 6.0:
		_bot_go += right * (1.0 if int(m.t * 3.0) % 2 == 0 else -1.0)


## Fotogramas de retraso con que se mueve el jugador automático (LAG=15: un cuarto de segundo).
var LAG := int(OS.get_environment("LAG"))
var _bot_tanda := 0
var _bot_side := 1.0
var _bot_stuck := 0        # fotogramas empujando sin avanzar
var _bot_round := 0        # fotogramas que le quedan rodeando
var _bot_turn := 1.0


## Un solo ataque, quieto o esquivando. Devuelve la vida que quita.
func _try(kind: String, ph: int, dist: float, dodging: bool) -> Dictionary:
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, 12 - dist))
	await _frames(3)
	e.phase = ph
	e.force_attack = kind
	e.cooldown = 0.0
	player.invulnerable = false
	var lost := 0.0
	var wind := 0.0
	var passes := 0
	var high := 0
	var was := false
	var seen := {"cue": false, "air": 0.0}
	for i in 1500:
		await get_tree().physics_frame
		lost += player.health_max - player.health
		player.health = player.health_max
		if e.attacks_started > 0:
			e.force_attack = "ninguno"
		wind += float(e.state in [S.BAR_WIND, S.MIS_WIND, S.CORT_WIND, S.EMP_WIND, S.DESC_WIND] \
			or e.state == S.MOVE and e.moves.step in ["aviso", "apunta", "arranque", "marca", "busca", "fija"]) / 60.0
		seen["cue"] = seen["cue"] or e.state == S.MOVE and (e._strip.visible or e.moves.disc.visible or e.moves.laser.visible or e._wave.visible or e.missiles_flying() > 0)
		seen["air"] = maxf(seen["air"], e.global_position.y)
		var on := e.state == S.BARRIDO and e.timer <= float(e._ph(e.bar_time))
		if on and not was:
			passes += 1
			high += int(e._high)
		was = on
		if dodging:
			_dodge(e)
		if e.attacks_started > 0 and e.state in [S.STALK, S.OVERHEAT, S.VENT] and e.missiles_flying() == 0 and e._wave_r < 0.0:
			break
	player.move_input = Vector2.ZERO
	player.stop_slide()
	player.invulnerable = true
	var hits := e.hits_by.duplicate()
	var end := e.state
	await _free(e)
	return {"lost": lost, "wind": wind, "passes": passes, "high": high, "cue": seen["cue"], "air": seen["air"], "hits": hits, "end": end}


func test_new_attacks() -> void:
	# [ataque, fase, distancia, quieto te quita al menos, avisa al menos]
	for t: Array in [["barrido", 2, 11.0, 15.0, 0.95], ["barrido", 3, 11.0, 25.0, 0.95], ["cortina", 2, 14.0, 15.0, 0.95], ["empujon", 2, 5.5, 15.0, 0.6],
			["cerco", 3, 14.0, 0.0, 0.75], ["descarga", 3, 14.0, 15.0, 2.0]]:
		var still := await _try(t[0], t[1], t[2], false)
		var sum := 0.0
		var top := 0.0
		var tries := 12 if t[0] == "lluvia" else 4      # por lo mismo: con cuatro, la media baila de 0 a 8
		for n in tries:
			var d: float = (await _try(t[0], t[1], t[2], true))["lost"]
			sum += d * 4.0 / tries
			top = maxf(top, d)
		var tag := "%s · %s (fase %d)" % [L, t[0], t[1]]
		check(still["lost"] >= t[3] and still["wind"] >= t[4], "%s: avisa %.1f s y quieto pierdes %.0f" % [tag, still["wind"], still["lost"]])
		check(sum / 4.0 <= 6.0, "%s: leyendo el aviso se esquiva (%.0f de media)" % [tag, sum / 4.0], "máximo %.0f" % top)
		if t[0] == "barrido":
			check(still["passes"] == t[1] and still["high"] == 1, "%s: %d pasadas, una alta" % [tag, t[1]], str(still))
	# Cerco: cinco misiles y un hueco.
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, -2))
	await _frames(3)
	e.phase = 3
	e._plan_ring()
	var c := player.global_position
	var near := e._shots.map(func(p: Vector3) -> float: return rad_to_deg((p - c).angle_to(e._exit)))
	check(e._shots.size() == 5 and near.min() > 55.0, "%s · cerco: cinco misiles y una sola salida" % L, str(near))
	e._cerco = false
	# Romper el escudo durante la descarga la corta.
	e.force_attack = "descarga"
	e.cooldown = 0.0
	check(await _wait_state(e, S.DESC_WIND, 200) and e.shield_up(), "%s · descarga: carga con el escudo encendido" % L)
	await _frames(40)
	e.apply_area_damage(9999.0, e.global_position + Vector3(0, 1.8, 6))
	check(e.state == S.STUNNED and e._wave_r < 0.0 and not e._wave.visible, "%s · descarga: si rompes el escudo queda aturdido y no hay onda" % L)
	await _free(e)


## Los doce de GrandullonMoves: avisan, alcanzan a quien se queda quieto y se esquivan.
func test_moves() -> void:
	# [ataque, fase, distancia, quieto te quita al menos, avisa al menos]
	for t: Array in [["plomo", 1, 13.0, 15.0, 0.95], ["salva", 1, 15.0, 12.0, 0.9], ["sismico", 1, 11.0, 15.0, 1.0], ["blindada", 1, 15.0, 20.0, 1.0],
			["precision", 2, 18.0, 45.0, 2.0], ["retro", 2, 5.0, 12.0, 0.5], ["carga", 2, 17.0, 20.0, 0.85], ["cruzado", 2, 15.0, 20.0, 0.9],
			["bombardeo", 3, 15.0, 10.0, 0.55], ["lluvia", 3, 13.0, 20.0, 1.3], ["descenso", 3, 15.0, 25.0, 1.4], ["caza", 3, 15.0, 30.0, 1.4]]:
		if OS.get_environment("MOVE") != "" and t[0] != OS.get_environment("MOVE"):
			continue
		var still := await _try(t[0], t[1], t[2], false)
		if t[0] == "lluvia":
			# Sus balas caen al azar dentro del círculo (de 14 a 49 de vida por intento): cuenta la media.
			for n in 7:
				still["lost"] += (await _try(t[0], t[1], t[2], false))["lost"]
			still["lost"] /= 8.0
		var sum := 0.0
		var top := 0.0
		for n in 4:
			var d: float = (await _try(t[0], t[1], t[2], true))["lost"]
			sum += d
			top = maxf(top, d)
		var tag := "%s · %s (fase %d)" % [L, t[0], t[1]]
		check(still["lost"] >= t[3] and still["wind"] >= t[4] and still["cue"], "%s: avisa %.1f s y quieto pierdes %.0f" % [tag, still["wind"], still["lost"]], str(still))
		check(sum / 4.0 <= 6.0, "%s: leyendo el aviso se esquiva (%.0f de media)" % [tag, sum / 4.0], "máximo %.0f" % top)
		check(still["lost"] <= 80.0, "%s: no te mata de una vez" % tag, str(still["lost"]))
		if t[0] in GrandullonMoves.AIR:
			check(still["air"] > 5.0 and still["end"] == S.VENT, "%s: vuela a %.0f m, aterriza y queda expuesto" % [tag, still["air"]], str(still))


## Dos minutos de combate por fase: quien lee los avisos aguanta; quien corre siempre igual, no.
func test_dodging() -> void:
	for ph: int in ([1, 2, 3] if OS.get_environment("PHASE") == "" else [int(OS.get_environment("PHASE"))]):
		var got := []
		for how: String in ["esquivando", "corriendo", "esquivando", "corriendo"]:
			await _place_player(Vector3(0, 0.1, 12), true)
			var e := _boss(Vector3(0, 0.1, -2), "")
			e.phase = ph
			player.invulnerable = false
			var lost := 0.0
			var by := {}
			var late: Array[Vector2] = []
			for i in 60 * 60:
				await get_tree().physics_frame
				if player.health < player.health_max:
					lost += player.health_max - player.health
					by[e.state] = by.get(e.state, 0.0) + player.health_max - player.health
				player.health = player.health_max
				if how == "esquivando":
					_dodge(e)
					if LAG > 0:
						late.append(player.move_input)
						player.move_input = late.pop_front() if late.size() > LAG else Vector2.ZERO
				else:
					# vueltas a la sala sin parar ni leer nada
					player.move_input = _circle()
			print("  fase %d %s: %.0f por minuto %s %s" % [ph, how, lost, str(by), str(e.used)])
			got.append(lost)
			player.move_input = Vector2.ZERO
			player.stop_slide()
			player.invulnerable = true
			await _free(e)
		# dos minutos de cada: uno solo depende demasiado de qué ataques le toquen
		got = [(got[0] + got[2]) * 0.5, (got[1] + got[3]) * 0.5]
		check(got[0] < got[1] * 0.75, "%s · fase %d: esquivando pierdes %.0f de vida por minuto; corriendo sin mirar, %.0f" % [L, ph, got[0], got[1]])


# ------------------------------------------------------------------ escudo

func test_shield() -> void:
	await _place_player(Vector3(0, 0.1, 13), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(10)
	await _frames(10)
	var space := e.get_world_3d().direct_space_state
	var shot := func(from: Vector3) -> Dictionary:
		var q := PhysicsRayQueryParameters3D.create(from, e.global_position + Vector3(-0.3, 2.3, 0), WeaponController.LAYER_ENEMY)
		var h := space.intersect_ray(q)
		return {} if h.is_empty() else e.apply_damage(50.0, h["position"], h["shape"])
	var front := Vector3(0, 1.6, 13)
	check(shot.call(front).get("dealt", 0.0) > 0.0, "%s · escudo apagado: los disparos le hacen daño" % L)
	e._start_guard()
	await _frames(20)
	var hp := e.health
	check(shot.call(front).get("blocked", false) and e.apply_area_damage(80.0, e.global_position + Vector3(0, 1.8, 6)).get("blocked", false) and e.health == hp and e.shield_hp < e.shield_max[0],
		"%s · escudo encendido: bloquea disparos y explosiones de frente, y se desgasta" % L)
	check(shot.call(e.global_position + Vector3(0, 2.0, -8)).get("dealt", 0.0) > 0.0 and e.apply_area_damage(20.0, e.global_position + Vector3(0, 1, -2)).get("dealt", 0.0) > 0.0,
		"%s · escudo encendido: por la espalda recibe daño" % L)
	var b0 := e.bullets
	await _sec(e.guard_time[0] + 0.3)
	check(not e.shield_up() and e.bullets == b0 and e.shield_shape.disabled, "%s · escudo: se apaga solo y no dispara la minigun mientras está encendido" % L)
	e._start_guard()
	await _frames(20)
	e.apply_area_damage(9999.0, e.global_position + Vector3(0, 1.8, 6))
	check(e.state == S.STUNNED and not e.shield_up() and e.health < e.max_health and e.vulnerable_multiplier() > 1.0, "%s · escudo roto: aturdido y expuesto" % L)
	await _free(e)


# ------------------------------------------------------------------ fases

func test_phases() -> void:
	await _place_player(Vector3(0, 0.1, 14), true)
	var e := _boss(Vector3(0, 0.1, 0))
	await _frames(5)
	var gear := e.model.gear
	check(gear.deploy == 0.0 and not gear.mast.visible and gear.flames.all(func(n: Node3D) -> bool: return not n.visible), "%s · Contención: francotirador plegado y oculto, propulsores apagados" % L)
	e.apply_area_damage(5000.0, e.global_position)
	check(e.phase == 2 and absf(e.health - e.max_health * 0.65) < 0.5 and e.state == S.PHASE, "%s: al 65 %% empieza Asedio (un golpe enorme no se la salta)" % L)
	check(e.model.cables[2].visible and not e.model.cables[0].visible, "%s · Asedio: pierde la hombrera y asoman los cables" % L)
	check((e.apply_area_damage(50.0, e.global_position) as Dictionary).is_empty(), "%s: no recibe daño en el cambio de fase" % L)
	var steps := 0
	var was := 0.0
	while e.state == S.PHASE:
		await get_tree().physics_frame
		steps += int(gear.deploy > was)
		was = gear.deploy
	check(steps > 60 and gear.ready_to_fire() and gear.mast.visible and gear.tip.global_position.y > 5.0, "%s · Asedio: el francotirador se despliega poco a poco (%.1f s) y queda listo" % [L, steps / 60.0])
	await _frames(12)
	e.force_attack = "ninguno"
	e._start_guard()
	var left := e.model.missiles_left
	await _sec(e.guard_time[1] - 0.5)
	check(e.shield_up() and e.model.missiles_left == left - 2, "%s · Asedio: con el escudo encendido lanza misiles por encima" % L, str(e.model.missiles_left))
	await _sec(1.0)
	e.apply_area_damage(9000.0, e.global_position)
	check(e.phase == 3 and e.alive and absf(e.health - e.max_health * 0.3) < 0.5, "%s: al 30 %% entra en Sobrecarga" % L)
	await _sec(e.phase_time[1] - 0.2)
	check(gear.flames.all(func(n: Node3D) -> bool: return n.visible) and gear.thrust > 0.9, "%s · Sobrecarga: se encienden los propulsores de la espalda y las piernas" % L)
	await _sec(0.4)
	e.force_attack = "barrido"
	e.cooldown = 0.0
	check(await _wait_state(e, S.BARRIDO, 300), "%s · Sobrecarga: barrido" % L)
	e.force_attack = "ninguno"
	check(e._passes.size() == 2, "%s · Sobrecarga: el barrido son tres pasadas" % L)
	check(await _wait_state(e, S.OVERHEAT, 500) and e.timer > 2.8 and e.vulnerable_multiplier() > 1.0, "%s · Sobrecarga: la minigun se recalienta y queda %.0f s expuesto" % [L, e.overheat_time])
	await _free(e)


# ------------------------------------------------------------------ propulsores, choques y rendimiento

func test_thrust() -> void:
	# Impulsos: hacia atrás y hacia delante.
	for t: Array in [["retro", 6.0, -7.0], ["carga", 22.0, 10.0]]:
		await _place_player(Vector3(0, 0.1, 14), true)
		var e := _boss(Vector3(0, 0.1, 14 - t[1]))
		await _frames(3)
		e.phase = 2
		e.model.gear.deploy = 1.0
		var z := e.global_position.z
		e.force_attack = t[0]
		e.cooldown = 0.0
		var top := 0.0
		var lit := false
		for i in 200:
			await get_tree().physics_frame
			if e.attacks_started > 0:
				e.force_attack = "ninguno"
			top = maxf(top, Vector2(e.velocity.x, e.velocity.z).length())
			lit = lit or e.model.gear.thrust > 0.8
		var moved := e.global_position.z - z
		check(moved * signf(t[2]) >= absf(t[2]) and top > 11.0 and top < 20.0 and lit, "%s · %s: impulso de %.0f m a %.0f m/s con los propulsores encendidos" % [L, t[0], moved, top])
		await _free(e)
	# Cargar contra una pared lo deja aturdido.
	await _place_player(Vector3(0, 0.1, 12), true)
	var e := _boss(Vector3(0, 0.1, -4))
	await _frames(3)
	e.force_attack = "blindada"
	e.cooldown = 0.0
	await _wait_state(e, S.MOVE, 200)
	e.force_attack = "ninguno"
	await _sec(e.moves.bli_wind - 0.2)
	_wall_between(player.global_position, e.global_position)
	check(await _wait_state(e, S.VENT, 200) and e.moves.crashes == 1 and e.vulnerable_multiplier() > 1.0 and not e.shield_up(), "%s · blindada: si choca contra una cobertura queda expuesto" % L)
	_remove_wall()
	await _free(e)
	# En el aire no se queda: despega, ataca, aterriza y no puede volver a volar enseguida.
	await _place_player(Vector3(0, 0.1, 12), true)
	e = _boss(Vector3(0, 0.1, -4))
	await _frames(3)
	e.phase = 3
	e._queue.assign(["descenso"])
	e._begin("bombardeo")
	e.force_attack = "ninguno"
	var air := 0.0
	for i in 60 * 25:
		await get_tree().physics_frame
		air += float(e.moves.flying) / 60.0
		if e.state == S.STALK:
			break
	check(e.moves.flights == 1 and e.moves.landings == 1 and e.used.get("descenso", 0) == 1 and air < e.moves.fly_max + 3.0 and e.is_on_floor(), "%s · vuelo: bombardeo y descenso seguidos, %.1f s en el aire, y aterriza" % [L, air])
	check(not e.moves.can_fly() and e.moves.fly_ready > 2.0 and e.uses_gravity, "%s · vuelo: necesita descansar antes de otro" % L)
	# Muere volando: cae y no deja nada encendido.
	e.moves.fly_ready = 0.0
	e._begin("lluvia")
	while not e.moves.flying or e.moves.step != "fuego":
		await get_tree().physics_frame
	e.apply_area_damage(99999.0, e.global_position)
	await _sec(2.0)
	check(not e.alive and e.is_on_floor() and not e.moves.disc.visible and not e.moves.laser.visible and e.model.gear.thrust == 0.0, "%s · vuelo: si muere en el aire, cae y se apaga todo" % L)
	await _sec(e.death_time)


# ------------------------------------------------------------------ IA

func test_ai() -> void:
	for ph: int in [1, 2, 3]:
		await _place_player(Vector3(0, 0.1, 12), true)
		var e := _boss(Vector3(0, 0.1, -2), "")
		e.phase = ph
		var seq: Array[String] = []
		var n := 0
		var busy := 0
		var open := 0
		var turn := 0.0
		var yaw := e.rotation.y
		var both := false
		for i in 60 * 90:
			await get_tree().physics_frame
			player.health = 100.0
			# da vueltas alrededor, como un jugador que se mueve
			var a := i * 0.006
			if i % 300 == 0:
				player.global_position = Vector3(sin(a) * 12.0, 0.1, cos(a) * 12.0 - 1.0)
			if e.attacks_started > n:
				n = e.attacks_started
				seq.append(e.last_attack)
			busy += int(e.state not in [S.STALK, S.RECOVER, S.GUARD, S.OVERHEAT, S.VENT])
			open += int(e.exposed())
			both = both or e.shield_up() and e.state in [S.RAF_WIND, S.RAFAGA, S.BAR_WIND, S.BARRIDO, S.CORT_WIND, S.CORTINA]
			turn = maxf(turn, absf(angle_difference(yaw, e.rotation.y)) * 60.0)
			yaw = e.rotation.y
		var rep := 0
		for i in range(1, seq.size()):
			rep += int(seq[i] == seq[i - 1])
		check(seq.size() >= 12 and rep <= 2 and e.used.size() >= 3, "%s · fase %d: %d ataques en 90 s, variados (%s)" % [L, ph, seq.size(), str(e.used)], "repetidos %d" % rep)
		check(not both and turn < 3.5, "%s · fase %d: gira sin brusquedad y nunca dispara con el escudo" % [L, ph], "%.1f rad/s" % turn)
		check(busy < 60 * 90 * (0.78 if ph < 3 else 0.85) and (ph < 3 or open > 60 * 6), "%s · fase %d: deja respirar (%d %% del tiempo atacando y %.0f s expuesto)" % [L, ph, busy * 100 / 5400, open / 60.0])
		# cada fase conserva lo anterior y estrena lo suyo
		var own: Dictionary = {1: ["rafaga", "barrido", "misiles", "pisoton", "plomo", "salva", "sismico", "blindada"],
			2: ["precision", "retro", "carga", "cruzado", "cortina", "empujon"], 3: ["cerco", "descarga", "bombardeo", "lluvia", "descenso", "caza"]}
		var early := []
		for k: String in e.used:
			for p: int in own:
				if p > ph and k in own[p]:
					early.append(k)
		check(own[ph].any(func(k: String) -> bool: return e.used.has(k)) and early.is_empty(), "%s · fase %d: estrena sus ataques y ninguno sale antes de tiempo" % [L, ph], str(e.used))
		check((e.combos == 0) == (ph == 1) and (ph == 3 or e.overheats == 0) and (e.moves.flights > 0) == (ph == 3), "%s · fase %d: combinaciones %d, recalentones %d, vuelos %d" % [L, ph, e.combos, e.overheats, e.moves.flights])
		await _free(e)


# ------------------------------------------------------------------ muerte

func test_death() -> void:
	await _place_player(Vector3(0, 0.1, 12), true)
	var st = get_node("/root/Settings")
	var e := _boss(Vector3(0, 0.1, 0))
	e.phase = 3
	await _frames(10)
	e._plan_missiles(5)
	for i in 5:
		e._launch(e._shots.pop_front())
	await _frames(5)
	e.apply_area_damage(99999.0, e.global_position)
	check(not e.alive and e.missiles_flying() == 0 and not e._fan.visible, "%s: al morir desaparecen misiles y avisos" % L)
	check(not bool(st.get_value("grandullon_defeated")), "%s: en pruebas no da recompensas ni desbloqueos" % L)
	await _sec(e.death_time + 0.3)
	check(not is_instance_valid(e), "%s: la animación de muerte termina" % L)


# ------------------------------------------------------------------ presentación en el trono

func _open(kind: String) -> void:
	var M = load("res://scripts/main.gd")
	main.queue_free()
	await _frames(5)
	M.level_kind = kind
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(8)
	player = main.player
	player.invulnerable = true


func _boss_here() -> Grandullon:
	for i in 240:
		if Grandullon.current and Grandullon.current._presented:
			return Grandullon.current
		await get_tree().physics_frame
	return null


func test_intro() -> void:
	const I := GrandullonIntro.Step
	await _open("grandullon")
	var room := AABB(Vector3(110, -2, -40), Vector3(66, 30, 80))      # desde cualquier sitio, para probar el escondite
	var floor_y: float = Grandullon.stage["seat"].y
	# Fuera de la sala no empieza.
	Grandullon.stage["room"] = AABB(Vector3(500, 0, 0), Vector3.ONE)
	var e := await _boss_here()
	check(e != null and e.intro != null and e.model.seat_down == 1.0, "Presentación: el jefe está sentado al llegar")
	if e == null or e.intro == null:
		return
	e.intro._stage = Grandullon.stage
	e.intro._waiting = true
	var seat := e.global_position
	await _sec(6.0)
	check(e.intro.step == I.SEATED and e.global_position == seat and e.presenting(), "Presentación: espera sentado e inmóvil hasta que entras en la sala")
	check(e.apply_damage(500.0, e.global_position + Vector3(0, 2, 0), 0).get("blocked", false) and e.apply_area_damage(500.0, e.global_position).is_empty() and e.health == e.max_health,
		"Presentación: no recibe daño")
	Grandullon.stage["room"] = room
	e.intro._stage = Grandullon.stage
	# Escondido detrás de una cobertura, no te encuentra.
	player.global_position = Vector3(128.4, 0.1, 24)
	var order: Array[int] = []
	var times := {}
	var low := 9.0
	var low_at := -1
	var feet := 0.0
	var on := 0
	var lit := false
	var sides := [0.0, 0.0]
	var early := false
	var ctrl := true
	var jump := 0.0
	var pos := e.global_position
	var started := [0]
	e.fight_started.connect(func() -> void: started[0] += 1)
	for i in 60 * 40:
		await get_tree().physics_frame
		if e.intro == null:
			break
		var st: int = e.intro.step
		if order.is_empty() or order[-1] != st:
			order.append(st)
		times[st] = float(times.get(st, 0.0)) + 1.0 / 60.0
		var now := e.model.eyes.albedo_color.r > 0.5
		if now and not lit:
			on += 1
		lit = now
		sides[0] = minf(sides[0], e.model.look.y)
		sides[1] = maxf(sides[1], e.model.look.y)
		early = early or e.attacks_started > 0 or e.bullets > 0 or e.state != S.INTRO or started[0] > 0
		# nada bajo el suelo: arma y pies
		for q: Vector3 in [e.model.muzzle.global_position - Vector3(0, 0.37, 0), e.model.gun.to_global(Vector3(0, -0.61, -0.1))]:
			if q.y - floor_y < low:
				low = q.y - floor_y
				low_at = st
		for f: Node3D in e.model._feet:
			feet = maxf(feet, floor_y - (f.global_position.y - 0.105 * e.model_scale))
		jump = maxf(jump, e.global_position.distance_to(pos))
		pos = e.global_position
		if st == I.SEARCH and times[st] > 6.0:
			if e.intro.found:
				ctrl = false
			player.global_position = Vector3(140, 0.1, 14)     # sales de la cobertura
	check(order == [I.SEATED, I.RISE, I.WALK, I.EYES, I.SEARCH, I.LOCK, I.ROAR], "Presentación: sentado, se levanta, ojos, busca, te mira y ruge, en ese orden", str(order))
	check(on == 2, "Presentación: los ojos se encienden, se apagan una vez y se quedan encendidos", str(on))
	check(sides[0] < -0.8 and sides[1] > 0.8, "Presentación: mira hacia los dos lados", str(sides))
	check(ctrl and times[I.SEARCH] >= 6.0 and times[I.SEARCH] < GrandullonIntro.SEARCH_MAX, "Presentación: detrás de una cobertura no te detecta; al salir, sí", str(times))
	check(low > -0.05 and feet < 0.06 and jump < 0.06, "Presentación: ni el arma ni los pies atraviesan el suelo y no da saltos", "%.2f (paso %d) %.2f %.2f" % [low, low_at, feet, jump])
	check(not early and started[0] == 1 and e.state == S.STALK and not e.presenting(), "Presentación: no ataca hasta acabar el rugido y entonces empieza el combate")
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = (e.shape_owner_get_owner(e.shape_find_owner(0)) as CollisionShape3D).shape
	body.transform = e.global_transform * Transform3D(Basis(), Vector3(0, e.body_size.y * 0.5 + 0.1, 0))
	body.collision_mask = 1
	check(e.get_world_3d().direct_space_state.intersect_shape(body).is_empty(), "Presentación: al empezar está fuera del trono")
	var wait := 0.0
	while e.attacks_started == 0 and wait < 6.0:
		await get_tree().physics_frame
		wait += 1.0 / 60.0
	check(e.attacks_started > 0 and e.apply_area_damage(50.0, e.global_position + Vector3(0, 1, -3)).size() > 0, "Presentación: después ataca (a los %.1f s) y recibe daño" % wait)
	# Morir y volver: ya preparado, sin repetirla.
	player.invulnerable = false
	player.take_damage(9999.0, e.global_position)
	player.invulnerable = true
	await _frames(20)
	e = await _boss_here()
	check(e != null and e.intro == null and not e.presenting() and e.model.seat_down == 0.0 and e.health == e.max_health, "Reintento: aparece de pie, listo y con toda la vida, sin repetir la presentación")
	# Reintento a media presentación (reiniciar el nivel) y tiempo límite si nadie aparece.
	Grandullon.intro_seen_here = false
	Grandullon.stage["room"] = room
	main.restart_level()
	await _frames(10)
	e = await _boss_here()
	check(e.intro != null, "Reiniciar sin haberla visto entera: se reproduce")
	player.global_position = Vector3(128.4, 0.1, 24)
	var total := 0.0
	while e.intro != null and total < 40.0:
		await get_tree().physics_frame
		total += 1.0 / 60.0
	check(e.intro == null and e.state != S.INTRO, "Si no te encuentra, el combate empieza igual (%.0f s)" % total)


# ------------------------------------------------------------------ final del nivel 3 de la campaña

## Lleva al jugador a la nave y vence a la guardia. Devuelve cuántos enemigos han caído.
func _beat_guard() -> int:
	player.global_position = Vector3(116, 0.1, 0)
	var fallen := 0
	for i in 600:
		await get_tree().physics_frame
		for g: Enemy in main.arena.alive_enemies.duplicate():
			if g is Grandullon:
				return fallen
			if g.alive:
				g.apply_damage(99999.0, g.global_position, -1)
				fallen += 1
	return fallen


func test_campaign() -> void:
	var st = get_node("/root/Settings")
	st.values["boss_fights"] = {}
	st.values["grandullon_defeated"] = false
	await _open("nivel3")
	var doll: Node3D = main.level._sleeper
	check(is_instance_valid(doll) and doll.global_position.distance_to(LevelFabrica.THRONE) < 0.01 and Grandullon.current == null, "Nivel 3: se le ve sentado en el trono desde antes de llegar")
	var fallen := await _beat_guard()
	check(fallen >= 15, "Nivel 3: primero hay que vencer a su guardia", str(fallen))
	var e := await _boss_here()
	check(e != null and not is_instance_valid(doll) and e.global_position.distance_to(LevelFabrica.THRONE) < 0.01, "Nivel 3: el jefe ocupa el sitio exacto de la figura")
	player.global_position = Vector3(116, 0.1, 10)
	check(e != null and e.intro != null and e.intro.step == GrandullonIntro.Step.SEATED, "Nivel 3: el jefe espera sentado hasta que te acercas")
	if e == null or e.intro == null:
		return
	check(not main.level.gate_open and main.campaign.active == main.level.encounters.size() - 1, "Nivel 3: la salida está cerrada")
	# Se acerca andando desde la entrada de la nave.
	player.yaw = -PI / 2.0
	player.move_input = Vector2(0, 1)
	var seated := true
	for i in 60 * 8:
		await get_tree().physics_frame
		if player.global_position.x < 139.0:
			seated = seated and e.intro.step == GrandullonIntro.Step.SEATED
		if player.global_position.x > 142.0:
			break
	player.move_input = Vector2.ZERO
	check(seated and player.global_position.x > 141.0, "Nivel 3: se llega andando hasta el trono y hasta entonces no se mueve", str(player.global_position))
	check(not Grandullon.intro_seen() and st.get_value("boss_fights").is_empty(), "Nivel 3: la presentación no cuenta como vista hasta que acaba")
	var secs := 0.0
	while e.intro != null and secs < 40.0:
		await get_tree().physics_frame
		secs += 1.0 / 60.0
	var log: Dictionary = st.get_value("boss_fights").get("grandullon", {})
	check(log.get("intro", false) and int(log.get("attempts", 0)) == 1 and not st.get_value("grandullon_defeated"), "Nivel 3: al empezar el combate (%.0f s) se guarda la presentación vista y el intento, sin darlo por vencido" % secs, str(log))
	# Muere, vuelve al punto de control y el jefe ya está listo.
	player.invulnerable = false
	player.take_damage(9999.0, e.global_position)
	player.invulnerable = true
	await _frames(20)
	e = await _boss_here()
	check(e != null and e.intro == null and player.global_position.x > 110.0 and int(st.get_value("boss_fights")["grandullon"]["attempts"]) == 2 and not st.get_value("grandullon_defeated"),
		"Nivel 3: al morir vuelves a la entrada de la sala y peleas sin repetir la presentación", str(player.global_position))
	# Guardar, cerrar y volver a abrir.
	st.save_settings()
	st.values["boss_fights"] = {}
	st.load_settings()
	await _open("nivel3")
	doll = main.level._sleeper
	check(is_instance_valid(doll) and doll.global_position.distance_to(Grandullon.stage["stand"]) < 0.01, "Nivel 3: con la presentación ya vista, espera de pie")
	await _beat_guard()
	e = await _boss_here()
	check(e != null and e.intro == null and e.health == e.max_health, "Nivel 3: al cargar la partida guardada tampoco se repite")
	for i in 3:
		while e.invulnerable() or e.shield_up():
			await get_tree().physics_frame
		e.apply_area_damage(99999.0, e.global_position)
		if e.phase < 3 or e.alive:
			check(not st.get_value("grandullon_defeated"), "Nivel 3: en la fase %d aún no consta como vencido" % e.phase)
	await _frames(60)
	check(not e.alive and bool(st.get_value("grandullon_defeated")) and main.level.gate_open and not WeaponRegistry.locked("minigun"), "Nivel 3: al quedarse sin vida consta como vencido, da la Minigun y se abre la salida")
	await _sec(5.0)
	check(not is_instance_valid(main.level._sleeper), "Nivel 3: vencido, no vuelve a aparecer en la nave")
	main.restart_level()
	await _sec(1.0)
	check(is_instance_valid(main.level._sleeper) and Grandullon.current == null and not main.level.gate_open, "Nivel 3: al reiniciar el nivel vuelve a su sitio")
	st.values["grandullon_defeated"] = false
	st.values["boss_fights"] = {}


# ------------------------------------------------------------------ combate en su zona

func test_arena() -> void:
	var M = load("res://scripts/main.gd")
	main.queue_free()
	await _frames(5)
	M.level_kind = "grandullon"
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	player = main.player
	player.invulnerable = true
	for i in 120:
		await get_tree().physics_frame
		if Grandullon.current:
			break
	var boss := Grandullon.current
	check(boss != null and boss.state == S.INTRO, "Zona de pruebas: al entrar aparece el Grandullón con su presentación")
	if boss == null:
		return
	player.global_position = Vector3(142, 0.1, 12)
	for i in 60 * 40:
		if boss.state != S.INTRO:
			break
		await get_tree().physics_frame
	# Subido a la pasarela, baja volando por su cuenta.
	while boss.state != S.STALK:
		await get_tree().physics_frame
	boss.force_attack = "ninguno"
	boss.global_position = Vector3(145, 8.1, -8)
	var low := 99.0
	for i in 60 * 10:
		await get_tree().physics_frame
		if boss.is_on_floor():
			low = minf(low, boss.global_position.y)
	check(low < 0.5 and boss.global_position.y < 1.0 and not boss.moves.flying, "Combate: si acaba subido a la pasarela, baja solo", "%s mínimo %.2f volando %s %s/%s estado %d" % [boss.global_position, low, boss.moves.flying, boss.moves.kind, boss.moves.step, boss.state])
	boss.force_attack = ""
	var pts := [Vector3(118, 0, 20), Vector3(136, 0, 34), Vector3(166, 0, 32), Vector3(168, 0, 8), Vector3(150, 0, -6), Vector3(166, 0, -30), Vector3(132, 0, -30), Vector3(116, 0, -30), Vector3(118, 0, 0)]
	var pi := 0
	var spent := 0
	var held := 0.0
	var worst := 0.0
	var worst_at := Vector3.ZERO
	var last := boss.global_position
	var out := false
	var nodes := boss.find_children("*", "", true, false).size()
	var cost: Array[float] = []
	for i in 60 * 100:
		var clock := Time.get_ticks_usec()
		await get_tree().physics_frame
		cost.append((Time.get_ticks_usec() - clock) / 1000.0)
		if i == 60 * 35 or i == 60 * 65:
			while boss.invulnerable() or boss.shield_up():
				await get_tree().physics_frame
			boss.apply_area_damage(9999.0, boss.global_position)
		var to: Vector3 = pts[pi] - player.global_position
		to.y = 0.0
		spent += 1
		if to.length() < 2.0 or spent > 300:
			pi = (pi + 1) % pts.size()
			spent = 0
		if (i / 240) % 3 == 2:
			to = boss.global_position - player.global_position
		player.yaw = atan2(-to.x, -to.z)
		player.move_input = Vector2(0, 1) if to.length() > 4.0 else Vector2.ZERO
		if boss.state == S.STALK and boss._no_progress > 0.0 and boss.global_position.distance_to(last) < 0.02:
			held += 1.0 / 60.0
			if held > worst:
				worst = held
				worst_at = boss.global_position
		else:
			held = 0.0
		last = boss.global_position
		if absf(last.y) > 1.6 and boss.is_on_floor() and not boss.moves.flying or last.x < 109.0 or last.x > 177.0:
			if not out:
				print("  fuera: ", last, " ", boss.moves.kind, "/", boss.moves.step, " ", boss.last_attack, " en el suelo ", boss.is_on_floor())
			out = true
	player.move_input = Vector2.ZERO
	cost.sort()
	print("  tiempo por paso con la pelea en marcha: mediana %.2f ms, peor 1 %% %.2f ms" % [cost[cost.size() / 2], cost[int(cost.size() * 0.99)]])
	check(cost[cost.size() / 2] < 16.0, "Rendimiento: la pelea cabe de sobra en un paso (%.1f ms de mediana)" % cost[cost.size() / 2])
	check(boss.find_children("*", "", true, false).size() <= nodes, "Rendimiento: no crea nodos mientras lucha (%d)" % nodes)
	# (el repertorio de cada fase lo comprueba test_ai, con más tiempo)
	check(boss.used.size() >= 5 and boss.phase == 3, "Combate: usa sus ataques en las 3 fases (%s)" % str(boss.used), "fase %d" % boss.phase)
	check(worst < 1.5 and boss.relocations == 0, "Combate: no se queda bloqueado (máximo %.1f s)" % worst, "en %s, recolocado %d" % [worst_at, boss.relocations])
	check(not out, "Combate: no se sale de la nave ni se sube a la cuna")
	for i in 300:
		if not boss.invulnerable() and not boss.shield_up():
			break
		await get_tree().physics_frame
	boss.apply_area_damage(99999.0, boss.global_position)
	await _sec(1.0)
	check(not boss.alive and main.level.gate_open, "Zona de pruebas: al vencerlo se abre la puerta")
	M.level_kind = "test"
