class_name DepredadorOseo
extends Enemy
## DEPREDADOR ÓSEO. Criatura cazadora rápida.
## Cuerpo negro alargado con una armadura de huesos blancos, costillas que brillan en rojo,
## cuatro patas con garras, cabeza baja con un cuerno de hueso y una cola larga de espinas.
## Más ágil que el Loupoli y con menos vida. Te rodea buscando ángulos y alterna:
##  - LATIGAZO ÓSEO (cerca): levanta la cola, la punta brilla en rojo y barre a ras de suelo
##    a su alrededor. Se esquiva SALTANDO o alejándose.
##  - MORDISCO SALVAJE (a media distancia): abre la mandíbula, se agacha y salta a por ti.
##    Se esquiva apartándose a un lado.
##  - EMBESTIDA PERFORANTE: baja la cabeza, el cuerno se pone al rojo y carga en línea recta.
##    Se esquiva apartándose o saltando por encima; si falla, queda aturdido.
##  - LLUVIA DE ESPINAS (lejos): las púas del lomo se levantan y brillan, y dispara un abanico
##    de púas óseas. Se esquiva moviéndose de lado.
##  - SALTO LATERAL: al recibir disparos brinca a un lado para esquivar (con un descanso).
## Punto débil: la cabeza.

enum State { STALK, TAIL_WINDUP, TAIL, BITE_WINDUP, BITE, CHARGE_WINDUP, CHARGE, SPINE_WINDUP, DODGE, STUNNED }

# ------------------------------------------------------------------ valores ajustables
var health_value := 75.0
var run_speed := 10.0
var accel_value := 50.0
var turn_speed := 7.0
var keep_distance := 8.0         # distancia a la que te rodea
var rest_time := 1.4             # descanso entre ataques (+ hasta 0,5 s al azar)
var tail_range := 3.8
var tail_windup := 0.5
var tail_damage := 14.0
var tail_height := 1.0           # el barrido pasa por debajo de esto (saltando te libras)
var bite_min := 2.5
var bite_max := 6.5
var bite_windup := 0.45
var bite_speed := 14.0
var bite_damage := 16.0
var charge_min := 7.0
var charge_max := 18.0
var charge_windup := 0.7
var charge_speed := 20.0
var charge_time := 0.8
var charge_damage := 20.0
var spine_min := 9.0
var spine_max := 26.0
var spine_windup := 0.6
var spine_count := 5
var spine_spread := 16.0         # grados entre púas
var spine_speed := 26.0
var spine_damage := 6.0
var dodge_cooldown_time := 2.2
var dodge_speed := 11.0
var stun_time := 0.7

var state := State.STALK
var timer := 0.0
var cooldown := 1.0
var dodge_cooldown := 0.0
var last_attack := ""
var force_attack := ""
var hits := 0
var misses := 0
var spines_fired := 0
var dodges := 0
var attack_hit := false
var _dir := Vector3.FORWARD
var _travelled := 0.0
var _lunge_len := 5.0
var _orbit_side := 1.0
var _orbit_timer := 2.0
var _tail_sweep := 0.0

var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _spikes: Array[Node3D] = []
var _rib_mat: StandardMaterial3D
var _horn_mat: StandardMaterial3D
var _tip_mat: StandardMaterial3D


func _build() -> void:
	enemy_name = "Depredador óseo"
	max_health = health_value
	accel = accel_value
	color = Color(1, 0.1, 0.1)
	radius = 0.6
	crit_multiplier = 2.2
	death_sound = "creature_death"
	death_time = 0.9
	var b := BoxShape3D.new()
	b.size = Vector3(0.75, 0.85, 1.9)
	add_shape(b, Vector3(0, 0.62, 0.15))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.5, 0.45, 0.6)
	weak_shape = add_shape(hb, Vector3(0, 0.78, -1.05))

	var black := make_mat(Color(0.05, 0.05, 0.055), 0.02, 0.3, 0.6)
	var bone := make_mat(Color(0.85, 0.82, 0.78), 0.04, 0.0, 0.8)
	_rib_mat = glow_mat(Color(0.9, 0.04, 0.04), 1.6)
	_horn_mat = make_mat(Color(0.85, 0.82, 0.78), 0.04, 0.0, 0.8)
	_tip_mat = make_mat(Color(0.85, 0.82, 0.78), 0.04, 0.0, 0.8)
	var LP := LowPoly

	_body = add_pivot(Vector3.ZERO)
	# Cuerpo alargado y bajo, facetado: más alto en los hombros y afinado hacia la cola.
	var torso := add_mesh(LP.loft([[-0.95, 0.2, 0.18], [-0.45, 0.3, 0.26], [0.25, 0.27, 0.24], [0.85, 0.16, 0.15]], 0.1, 0.03, 21), Vector3(0, 0.84, 0.0), black, _body)
	torso.rotation.x = PI / 2.0
	# Costillas rojas en franjas inclinadas.
	for sx in [-1.0, 1.0]:
		for z in [-0.3, 0.0, 0.3]:
			var rib := add_mesh(box(Vector3(0.03, 0.34, 0.05)), Vector3(sx * 0.27, 0.8, z), _rib_mat, _body)
			rib.rotation.x = 0.35
	# Fragmentos de hueso en hombros y caderas.
	for sx in [-1.0, 1.0]:
		var sh := add_mesh(LP.spike(0.1, 0.42, 3, 0.1), Vector3(sx * 0.26, 1.02, -0.5), bone, _body)
		sh.rotation = Vector3(0.9, 0, -sx * 0.5)
		var hp := add_mesh(LP.spike(0.08, 0.32, 3, 0.1), Vector3(sx * 0.2, 0.98, 0.5), bone, _body)
		hp.rotation = Vector3(1.0, 0, -sx * 0.45)
	# Púas de hueso del lomo, afiladas e inclinadas hacia atrás (se levantan para la lluvia de espinas).
	for i in 3:
		var sp := add_pivot(Vector3(0, 1.08, -0.35 + i * 0.38), _body)
		add_mesh(LP.spike(0.11, 0.62 - i * 0.08, 3, 0.15), Vector3.ZERO, bone, sp).rotation.x = 0.75
		_spikes.append(sp)
	# Cabeza baja: cráneo blanco en cuña, cuerno largo hacia arriba y atrás, mandíbula con líneas rojas.
	_head = add_pivot(Vector3(0, 0.82, -0.75), _body)
	var skull := add_mesh(LP.loft([[0.0, 0.17, 0.15], [0.3, 0.15, 0.13], [0.62, 0.05, 0.06]], 0.07, 0.015, 22), Vector3(0, 0.02, -0.05), bone, _head)
	skull.rotation.x = -PI / 2.0
	add_mesh(LP.block(Vector3(0.32, 0.16, 0.45), 0.05, 0.75, 0.01, 23), Vector3(0, -0.1, -0.22), black, _head)
	var horn := add_mesh(LP.spike(0.08, 0.85, 4, -0.25), Vector3(0, 0.12, -0.15), _horn_mat, _head)
	horn.rotation.x = -0.6
	for sx in [-1.0, 1.0]:
		var eye := add_mesh(box(Vector3(0.04, 0.03, 0.14)), Vector3(sx * 0.1, 0.05, -0.38), _rib_mat, _head)
		eye.rotation.y = sx * 0.25
	_jaw = add_pivot(Vector3(0, -0.12, -0.08), _head)
	add_mesh(LP.block(Vector3(0.24, 0.07, 0.52), 0.03, 0.5, 0.0), Vector3(0, -0.04, -0.26), bone, _jaw)
	for sx in [-1.0, 1.0]:
		add_mesh(box(Vector3(0.03, 0.03, 0.4)), Vector3(sx * 0.1, 0.0, -0.26), _rib_mat, _jaw)
	# Cuatro patas delgadas: muslo negro con astilla de hueso, espinilla y garras curvas blancas.
	for p in [Vector3(-0.3, 0.8, -0.45), Vector3(0.3, 0.8, -0.45), Vector3(-0.28, 0.8, 0.55), Vector3(0.28, 0.8, 0.55)]:
		var leg := add_pivot(p, _body)
		var up := add_mesh(LP.loft([[-0.42, 0.06, 0.08], [0.0, 0.1, 0.13]], 0.04, 0.01), Vector3(0, -0.02, -0.04), black, leg)
		up.rotation.x = 0.3
		add_mesh(LP.spike(0.05, 0.25, 3, 0.05), Vector3(signf(p.x) * 0.06, -0.15, 0.02), bone, leg).rotation = Vector3(1.2, 0, 0)
		add_mesh(LP.loft([[-0.8, 0.04, 0.05], [-0.4, 0.06, 0.07]], 0.03), Vector3(0, 0, 0.04), black, leg)
		for cx in [-0.05, 0.05]:
			var claw := add_mesh(LP.spike(0.035, 0.2, 3, 0.08), Vector3(cx, -0.78, -0.02), bone, leg)
			claw.rotation.x = -PI / 2.0 + 0.3
		_legs.append(leg)
	# Cola larga y segmentada, con púas blancas en punta de flecha (cada segmento cuelga del anterior).
	var parent := _body
	var pos := Vector3(0, 0.95, 0.85)
	for i in 7:
		var seg := add_pivot(pos, parent)
		var sz := 0.11 - i * 0.01
		var piece := add_mesh(LP.loft([[0.0, sz, sz], [0.36, sz * 0.8, sz * 0.8]], sz * 0.35), Vector3.ZERO, black, seg)
		piece.rotation.x = PI / 2.0
		var tip := add_mesh(LP.spike(0.08 + (0.05 if i == 6 else 0.0), 0.22 + (0.15 if i == 6 else 0.0), 3), Vector3(0, sz * 0.7, 0.18), _tip_mat if i >= 5 else bone, seg)
		tip.rotation.x = 0.55
		seg.rotation.x = -0.35 * (0.2 + i * 0.12)   # la cola se curva hacia arriba
		_tail.append(seg)
		parent = seg
		pos = Vector3(0, 0, 0.34)
	# Punta de la cola: flecha blanca grande.
	add_mesh(LP.spike(0.12, 0.42, 4), Vector3(0, 0, 0.34), _tip_mat, parent).rotation.x = PI / 2.0


func vulnerable_multiplier() -> float:
	return 1.5 if state == State.STUNNED else 1.0


func is_attacking() -> bool:
	return state != State.STALK and state != State.STUNNED and state != State.DODGE


func _on_damaged(_dmg: float) -> void:
	# Salto lateral para esquivar los siguientes disparos (no mientras ataca).
	if state == State.STALK and dodge_cooldown <= 0.0 and alive and is_on_floor():
		_start_dodge()


func _start_dodge() -> void:
	dodges += 1
	dodge_cooldown = dodge_cooldown_time
	state = State.DODGE
	timer = 0.35
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z).normalized()
	var side := flat.cross(Vector3.UP) * (_orbit_side if randf() < 0.7 else -_orbit_side)
	if _pushes_into_wall(side) or _wall_ahead(side):
		side = -side
	_dir = side
	velocity.y = 5.0
	Sfx.play("bone_rattle", 1.2, -4.0)


func _ai(delta: float) -> void:
	cooldown -= delta
	dodge_cooldown -= delta
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	var sees := can_see_player()
	match state:
		State.STALK:
			uses_gravity = true
			blocks_player = true
			var go := _stalk_dir(delta, dir, dist, sees)
			face(dir if sees and dist < 16.0 else go, delta * turn_speed)
			velocity.x = go.x * run_speed
			velocity.z = go.z * run_speed
			set_glow(_rib_mat, Color(0.9, 0.04, 0.04) * 1.6)
			if sees and cooldown <= 0.0 and absf(to_p.y) < 2.5:
				_pick_attack(dist)
		State.TAIL_WINDUP:
			velocity.x = 0
			velocity.z = 0
			face(dir, delta * turn_speed)
			set_glow(_tip_mat, Color(1, 0.1, 0.05) * (1.0 + 4.0 * absf(sin(anim_time * 25.0))))
			timer -= delta
			if timer <= 0.0:
				state = State.TAIL
				timer = 0.3
				_tail_sweep = 0.0
				Sfx.play("bone_rattle", 0.8, -2.0)
				var above := to_p.y
				if dist < tail_range and above < tail_height and above > -1.0:
					attack_hit = true
					hits += 1
					player.take_damage(tail_damage, global_position)
		State.TAIL:
			velocity.x = 0
			velocity.z = 0
			_tail_sweep += delta / 0.3
			timer -= delta
			if timer <= 0.0:
				set_glow(_tip_mat, Color(0.85, 0.82, 0.78) * 0.04)
				_finish()
		State.BITE_WINDUP:
			face(dir, delta * turn_speed * 1.5)
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				state = State.BITE
				_dir = dir
				_travelled = 0.0
				_lunge_len = clampf(dist + 1.5, 3.0, 8.0)
				velocity.y = 4.5
				burst_move = true
				Sfx.play("growl", 1.5, -3.0)
		State.BITE:
			burst_move = true
			blocks_player = false
			velocity.x = _dir.x * bite_speed
			velocity.z = _dir.z * bite_speed
			face(_dir, 1.0)
			_travelled += bite_speed * delta
			var above := to_p.y
			if not attack_hit and dist < 1.4 and above > -0.6 and above < 1.6:
				attack_hit = true
				hits += 1
				player.take_damage(bite_damage, global_position)
				Sfx.play("claw", 1.3, -2.0)
			if _travelled >= _lunge_len or (is_on_wall() and _travelled > 0.5):
				blocks_player = true
				_finish()
		State.CHARGE_WINDUP:
			face(dir, delta * turn_speed)
			velocity.x = 0
			velocity.z = 0
			set_glow(_horn_mat, Color(1, 0.08, 0.03) * (1.0 + 4.0 * absf(sin(anim_time * 25.0))))
			timer -= delta
			if timer <= 0.0:
				state = State.CHARGE
				timer = charge_time
				_dir = dir
				burst_move = true
		State.CHARGE:
			burst_move = true
			velocity.x = _dir.x * charge_speed
			velocity.z = _dir.z * charge_speed
			face(_dir, 1.0)
			var above := to_p.y
			if not attack_hit and dist < 2.1 and above < 1.2 and above > -1.0:   # la cabeza va delante
				attack_hit = true
				hits += 1
				player.take_damage(charge_damage, global_position)
			timer -= delta
			if timer <= 0.0 or (is_on_wall() and timer < charge_time - 0.05):
				set_glow(_horn_mat, Color(0.85, 0.82, 0.78) * 0.04)
				_finish()
		State.SPINE_WINDUP:
			face(dir, delta * turn_speed)
			velocity.x = 0
			velocity.z = 0
			set_glow(_rib_mat, Color(1, 0.08, 0.04) * (1.6 + 4.0 * (1.0 - timer / spine_windup)))
			timer -= delta
			if timer <= 0.0:
				_fire_spines()
				attack_hit = true  # ataque a distancia: no queda aturdido
				_finish()
		State.DODGE:
			burst_move = true
			velocity.x = _dir.x * dodge_speed
			velocity.z = _dir.z * dodge_speed
			face(dir, delta * turn_speed)
			timer -= delta
			if timer <= 0.0 and is_on_floor():
				state = State.STALK
				cooldown = maxf(cooldown, 0.4)
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0, delta * 40.0)
			velocity.z = move_toward(velocity.z, 0, delta * 40.0)
			visual.rotation.z = sin(anim_time * 30.0) * 0.1
			timer -= delta
			if timer <= 0.0:
				visual.rotation.z = 0
				state = State.STALK
				cooldown = rest_time
	_animate(delta)


## Te rodea a cierta distancia (busca ángulos); si no te ve, te busca.
func _stalk_dir(delta: float, dir: Vector3, dist: float, sees: bool) -> Vector3:
	if not sees or dist > 16.0:
		return hunt_dir(delta)
	_orbit_timer -= delta
	if _orbit_timer <= 0.0:
		_orbit_side = -_orbit_side
		_orbit_timer = randf_range(1.8, 3.2)
	var tangent := dir.cross(Vector3.UP) * _orbit_side
	var radial := clampf((dist - keep_distance) / 4.0, -1.0, 1.0)
	var want := (tangent * 0.85 + dir * radial).normalized()
	if _pushes_into_wall(want) or _wall_ahead(want):
		_orbit_side = -_orbit_side
		_orbit_timer = randf_range(1.8, 3.2)
		want = (dir.cross(Vector3.UP) * _orbit_side * 0.85 + dir * radial).normalized()
	return nav_dir(want, delta)


func _pick_attack(dist: float) -> void:
	var pick := force_attack
	if pick == "":
		if dist < tail_range - 0.4:
			pick = "latigazo"
		elif dist > bite_min and dist < bite_max:
			pick = "mordisco"
		elif dist > spine_min and dist < spine_max and (dist > 12.0 or randf() < 0.5):
			pick = "espinas"
		elif dist > charge_min and dist < charge_max:
			pick = "embestida"
		else:
			return
	else:
		var ok := {"latigazo": dist < tail_range, "mordisco": dist > bite_min and dist < bite_max,
			"espinas": dist > spine_min and dist < spine_max, "embestida": dist > charge_min and dist < charge_max}
		if not ok.get(pick, false):
			return
	last_attack = pick
	attacks_started += 1
	attack_hit = false
	match pick:
		"latigazo":
			state = State.TAIL_WINDUP
			timer = tail_windup
			Sfx.play("bone_rattle", 0.7, -3.0)
		"mordisco":
			state = State.BITE_WINDUP
			timer = bite_windup
			Sfx.play("growl", 1.4, -4.0)
		"embestida":
			state = State.CHARGE_WINDUP
			timer = charge_windup
			Sfx.play("growl", 1.0, -2.0)
		"espinas":
			state = State.SPINE_WINDUP
			timer = spine_windup
			Sfx.play("bone_rattle", 1.0, -3.0)


func _fire_spines() -> void:
	Sfx.play("bone_spit", 1.0, -2.0)
	if EnemyProjectiles.instance == null:
		return
	var from := global_position + Vector3(0, 1.4, 0)
	var aim := (player_target() - from).normalized()
	for i in spine_count:
		var a := deg_to_rad((i - (spine_count - 1) * 0.5) * spine_spread)
		var d := aim.rotated(Vector3.UP, a)
		EnemyProjectiles.instance.spawn(from, d * spine_speed, spine_damage, "spine")
		spines_fired += 1


func _finish() -> void:
	if attack_hit:
		state = State.STALK
		cooldown = rest_time + randf() * 0.5
	else:
		misses += 1
		state = State.STUNNED
		timer = stun_time


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / run_speed, 0.0, 1.0)
	var ph := anim_time * 14.0
	var f := clampf(delta * 16.0, 0.0, 1.0)
	for i in _legs.size():
		var off := 0.0 if i == 0 or i == 3 else PI
		_legs[i].rotation.x = sin(ph + off) * 0.75 * k
	bob.y = absf(sin(ph)) * 0.05 * k
	var head_x := 0.0
	var jaw := 0.1
	var crouch := 0.0
	var spike := 0.0
	var tail_lift := 0.35
	var tail_yaw := sin(anim_time * 3.0) * 0.25
	match state:
		State.TAIL_WINDUP:
			tail_lift = 0.9
			tail_yaw = 0.0
		State.TAIL:
			tail_lift = 0.05
			tail_yaw = sin(_tail_sweep * TAU) * 1.6   # barrido a su alrededor
		State.BITE_WINDUP:
			jaw = 0.8
			crouch = 0.8
		State.BITE:
			jaw = 0.9 - clampf(_travelled / _lunge_len, 0.0, 1.0) * 0.9
		State.CHARGE_WINDUP, State.CHARGE:
			head_x = 0.45      # cabeza baja, cuerno al frente
			crouch = 0.5
		State.SPINE_WINDUP:
			spike = 1.0
		State.STUNNED:
			jaw = 0.4
	_head.rotation.x = lerpf(_head.rotation.x, head_x, f)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, jaw, f)
	_body.position.y = lerpf(_body.position.y, -0.22 * crouch, f)
	for sp in _spikes:
		sp.rotation.x = lerpf(sp.rotation.x, -0.6 * spike, f)
		sp.scale = sp.scale.lerp(Vector3.ONE * (1.0 + 0.35 * spike), f)
	for i in _tail.size():
		var seg := _tail[i]
		seg.rotation.x = lerpf(seg.rotation.x, -tail_lift * (0.2 + i * 0.12), f)
		seg.rotation.y = lerpf(seg.rotation.y, tail_yaw * (0.35 if i == 0 else 0.12), f)


## Puño: cancela el ataque en preparación y queda aturdido.
func _on_interrupt() -> bool:
	var was := state in [State.TAIL_WINDUP, State.BITE_WINDUP, State.CHARGE_WINDUP, State.SPINE_WINDUP]
	if was:
		state = State.STUNNED
		timer = stun_time
	return was


func _death_anim(k: float) -> void:
	visual.rotation.z = -k * 1.4
	visual.position.y = -k * 0.3
	for i in _tail.size():
		_tail[i].rotation.x = lerpf(_tail[i].rotation.x, 0.25, 0.1)
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.15, 0.1) * sin(k * PI) * 0.5
