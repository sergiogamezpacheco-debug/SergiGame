class_name Loupoli
extends Enemy
## LOUPOLI. Bestia mecánica de combate cercano.
## Cuadrúpedo oscuro y compacto con depósitos y conductos verdes en el lomo, máscara roja en
## forma de V y dos brazos delanteros enormes acabados en tres dedos largos y afilados.
## Corre apoyándose en los brazos. Es peligroso por su fuerza, no por su velocidad.
##  - ZARPAZO TRIPLE: echa un brazo hacia atrás (las garras se encienden) y barre en horizontal.
##  - DESGARRO: si estás pegado a él, dos zarpazos seguidos (uno con cada brazo).
##  - SALTO DEPREDADOR: se agacha con los brazos en alto; un anillo rojo marca dónde caerá.
##    Cae sobre esa zona golpeando el suelo. Se esquiva saliendo del anillo.
##  - EMBOSCADA: retrocede de un brinco, la máscara destella y se lanza en un salto bajo y
##    rápido. Se esquiva apartándose o saltando por encima.
## Tras cada ataque descansa un momento. Si falla un salto queda expuesto (más daño).
## Punto débil: los depósitos verdes del lomo (desde arriba o por detrás).

enum State { CHASE, SWIPE_WINDUP, SWIPE, REND, LEAP_WINDUP, LEAP, LAND, RETREAT, AMBUSH_WINDUP, AMBUSH, RECOVER }

# ------------------------------------------------------------------ valores ajustables
var health_value := 180.0
var run_speed := 7.5             # persiguiendo (el jugador corre a 12 m/s, camina a 8,5)
var turn_speed := 5.0            # rad/s
var accel_value := 30.0
var rest_time := 1.8             # descanso mínimo entre ataques (+ hasta 0,6 s al azar)
var swipe_range := 3.4
var swipe_windup := 0.55
var swipe_damage := 16.0
var swipe_arc := 75.0            # grados a cada lado del frente
var rend_range := 2.2
var rend_windup := 0.4
var rend_gap := 0.35
var rend_damage := 11.0          # por zarpazo
var leap_min := 6.0
var leap_max := 15.0
var leap_windup := 0.75
var leap_radius := 2.8           # alcance del golpe al caer (anillo rojo)
var leap_damage := 22.0
var ambush_min := 3.5
var ambush_max := 7.0
var ambush_windup := 0.35
var ambush_speed := 17.0
var ambush_damage := 18.0
var recover_time := 0.9          # tras fallar un salto: expuesto (x1,5 de daño)

var state := State.CHASE
var timer := 0.0
var cooldown := 1.0
var last_attack := ""            # "zarpazo" / "desgarro" / "salto" / "emboscada" (pruebas)
var force_attack := ""           # pruebas: fuerza el siguiente ataque
var hits := 0
var misses := 0
var swipes := 0
var attack_hit := false
var _target := Vector3.ZERO
var _dir := Vector3.FORWARD
var _travelled := 0.0
var _arm_i := 0                  # brazo que golpea (0 izquierdo, 1 derecho)
var _rend_left := 0
var _windup_total := 0.5
var _lunge_len := 6.0

var _body: Node3D
var _arms: Array[Node3D] = []
var _forearms: Array[Node3D] = []
var _hind: Array[Node3D] = []
var _claw_mat: StandardMaterial3D
var _tank_mat: StandardMaterial3D
var _mask_mat: StandardMaterial3D
var _ring: MeshInstance3D


func _build() -> void:
	biological = false
	enemy_name = "Loupoli"
	max_health = health_value
	accel = accel_value
	color = Color(0.4, 1, 0.2)
	radius = 0.9
	crit_multiplier = 2.0
	death_sound = "creature_death"
	death_time = 1.0
	var b := BoxShape3D.new()
	b.size = Vector3(1.4, 1.3, 1.7)
	add_shape(b, Vector3(0, 0.75, 0))
	var tanks := BoxShape3D.new()
	tanks.size = Vector3(0.75, 0.4, 0.45)
	weak_shape = add_shape(tanks, Vector3(0, 1.6, 0.15))

	var shell := make_mat(Color(0.11, 0.115, 0.11), 0.02, 0.6, 0.5)
	var dark := make_mat(Color(0.2, 0.21, 0.2), 0.02, 0.5, 0.6)
	_claw_mat = glow_mat(Color(0.35, 1, 0.12), 1.2)
	_tank_mat = glow_mat(Color(0.4, 1, 0.15), 1.8)
	_mask_mat = glow_mat(Color(0.75, 0.04, 0.06), 1.2)
	var LP := LowPoly

	_body = add_pivot(Vector3.ZERO)
	# Torso facetado y encorvado: ancho en los hombros, más estrecho hacia la cadera.
	var torso := add_mesh(LP.loft([[-0.75, 0.3, 0.3], [-0.2, 0.45, 0.38], [0.35, 0.55, 0.42], [0.7, 0.42, 0.34]], 0.14, 0.04, 31), Vector3(0, 1.05, 0.15), shell, _body)
	torso.rotation.x = PI / 2.0 + 0.25
	# Cabeza en punta con la máscara roja en V.
	var head := add_mesh(LP.loft([[0.0, 0.25, 0.22], [0.28, 0.22, 0.2], [0.5, 0.06, 0.08]], 0.08, 0.02, 32), Vector3(0, 1.02, -0.5), shell, _body)
	head.rotation.x = -PI / 2.0 - 0.15
	for sx in [-1.0, 1.0]:
		var v := add_mesh(box(Vector3(0.08, 0.4, 0.05)), Vector3(sx * 0.09, 1.05, -0.86), _mask_mat, _body)
		v.rotation.z = -sx * 0.5   # las dos barras forman una V roja
	# Depósitos verdes en el lomo, con tapas facetadas, y conductos en arco hacia los hombros.
	for sx in [-1.0, 1.0]:
		add_mesh(LP.loft([[0.0, 0.14, 0.14], [0.42, 0.14, 0.14]], 0.06), Vector3(sx * 0.2, 1.42, 0.2), _tank_mat, _body)
		add_mesh(LP.block(Vector3(0.34, 0.08, 0.34), 0.1, 0.8), Vector3(sx * 0.2, 1.87, 0.2), dark, _body)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.26
		tm.outer_radius = 0.32
		tm.rings = 8
		tm.ring_segments = 4
		var arc := add_mesh(tm, Vector3(sx * 0.5, 1.4, 0.15), _tank_mat, _body)
		arc.rotation.z = PI / 2.0
	# Patas traseras pequeñas y dobladas.
	for sx in [-1.0, 1.0]:
		var leg := add_pivot(Vector3(sx * 0.35, 0.8, 0.75), _body)
		add_mesh(LP.loft([[-0.42, 0.09, 0.11], [0.0, 0.12, 0.15]], 0.05, 0.02), Vector3(0, 0, 0), shell, leg)
		add_mesh(LP.loft([[-0.75, 0.07, 0.08], [-0.38, 0.09, 0.1]], 0.04), Vector3(0, 0, 0.08), dark, leg)
		add_mesh(LP.block(Vector3(0.22, 0.1, 0.32), 0.04, 0.7), Vector3(0, -0.76, -0.02), shell, leg)
		_hind.append(leg)
	# Brazos enormes: hombro masivo, brazo, antebrazo gordo con banda verde y tres garras
	# largas y curvas que brillan en verde.
	for sx in [-1.0, 1.0]:
		var arm := add_pivot(Vector3(sx * 0.62, 1.35, -0.35), _body)
		add_mesh(LP.loft([[-0.3, 0.26, 0.26], [0.05, 0.32, 0.32], [0.3, 0.2, 0.22]], 0.12, 0.04, 33), Vector3(0, 0, 0), shell, arm)
		add_mesh(LP.loft([[-0.72, 0.15, 0.17], [-0.25, 0.19, 0.2]], 0.07, 0.02, 34), Vector3(sx * 0.05, 0, 0), dark, arm)
		var fore := add_pivot(Vector3(sx * 0.05, -0.7, 0), arm)
		add_mesh(LP.loft([[-0.55, 0.22, 0.25], [-0.2, 0.3, 0.3], [0.05, 0.24, 0.25]], 0.1, 0.035, 35), Vector3(0, 0, 0), shell, fore)
		add_mesh(LP.loft([[-0.05, 0.3, 0.3], [0.0, 0.3, 0.3]], 0.1), Vector3(0, -0.2, 0), _claw_mat, fore)
		for f in 3:
			var x := (f - 1) * 0.16
			var claw := add_mesh(LP.spike(0.07, 1.15, 4, 0.35), Vector3(x, -0.48, -0.2), _claw_mat, fore)
			claw.rotation = Vector3(-PI / 2.0 - 0.35, -x * 0.6, 0)
		_arms.append(arm)
		_forearms.append(fore)
	_ring = make_ground_warning(leap_radius)


func vulnerable_multiplier() -> float:
	return 1.5 if state == State.RECOVER else 1.0


func is_attacking() -> bool:
	return state != State.CHASE and state != State.RECOVER


func _ai(delta: float) -> void:
	cooldown -= delta
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	var sees := can_see_player()
	match state:
		State.CHASE:
			uses_gravity = true
			blocks_player = true
			var go := hunt_dir(delta)
			face(go, delta * turn_speed)
			velocity.x = go.x * run_speed
			velocity.z = go.z * run_speed
			set_glow(_claw_mat, Color(0.35, 1, 0.12) * 1.2)
			set_glow(_mask_mat, Color(0.75, 0.04, 0.06) * 1.2)
			if sees and cooldown <= 0.0 and absf(to_p.y) < 2.5:
				_pick_attack(dist)
		State.SWIPE_WINDUP:
			face(dir, delta * turn_speed)
			velocity.x = dir.x * 1.5
			velocity.z = dir.z * 1.5
			timer -= delta
			var k := 1.0 - clampf(timer / _windup_total, 0.0, 1.0)
			set_glow(_claw_mat, Color(0.5, 1, 0.2) * (1.2 + 4.0 * k))  # aviso: garras encendidas
			if timer <= 0.0:
				_strike(swipe_damage if last_attack == "zarpazo" else rend_damage, swipe_range + 0.3)
				state = State.SWIPE
				timer = 0.18
		State.SWIPE:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				if _rend_left > 0:
					_rend_left -= 1
					_arm_i = 1 - _arm_i
					state = State.SWIPE_WINDUP
					timer = rend_gap
					_windup_total = rend_gap
					Sfx.play("claw", 0.8, -6.0)
				else:
					_rest()
		State.LEAP_WINDUP:
			face(dir, delta * turn_speed)
			velocity.x = 0
			velocity.z = 0
			_target = player.global_position
			_show_ring(_target, 1.0 - timer / leap_windup)
			set_glow(_tank_mat, Color(0.4, 1, 0.15) * (1.8 + 3.0 * absf(sin(anim_time * 20.0))))
			timer -= delta
			if timer <= 0.0:
				_launch_leap()
		State.LEAP:
			burst_move = true
			blocks_player = false
			_show_ring(_target, 1.0)
			timer += delta
			if timer > 0.15 and is_on_floor():
				_land()
			elif timer > 2.5:
				_land()
		State.LAND:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				if attack_hit:
					_rest()
				else:
					misses += 1
					state = State.RECOVER
					timer = recover_time
		State.RETREAT:
			burst_move = true
			velocity.x = -dir.x * 7.0
			velocity.z = -dir.z * 7.0
			face(dir, delta * turn_speed)
			timer -= delta
			if timer <= 0.0:
				state = State.AMBUSH_WINDUP
				timer = ambush_windup
				Sfx.play("beast_screech", 1.0, -3.0)
		State.AMBUSH_WINDUP:
			face(dir, delta * turn_speed * 2.0)
			velocity.x = 0
			velocity.z = 0
			set_glow(_mask_mat, Color(1, 0.1, 0.05) * (2.0 + 4.0 * absf(sin(anim_time * 30.0))))
			timer -= delta
			if timer <= 0.0:
				state = State.AMBUSH
				_dir = dir
				_travelled = 0.0
				attack_hit = false
				velocity.y = 4.0
				burst_move = true
				_lunge_len = clampf(dist + 2.5, 4.0, 10.0)
		State.AMBUSH:
			burst_move = true
			velocity.x = _dir.x * ambush_speed
			velocity.z = _dir.z * ambush_speed
			face(_dir, 1.0)
			_travelled += ambush_speed * delta
			var above := player.global_position.y - global_position.y
			if not attack_hit and dist < 1.7 and above < 1.3 and above > -1.0:
				attack_hit = true
				hits += 1
				player.take_damage(ambush_damage, global_position)
				Sfx.play("claw", 0.7, -2.0)
			if _travelled >= _lunge_len or (is_on_wall() and _travelled > 0.6):
				_end_lunge()
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0, delta * 40.0)
			velocity.z = move_toward(velocity.z, 0, delta * 40.0)
			visual.rotation.z = sin(anim_time * 25.0) * 0.08
			timer -= delta
			if timer <= 0.0:
				visual.rotation.z = 0
				_rest()
	_animate(delta)


func _pick_attack(dist: float) -> void:
	var pick := force_attack
	if pick == "":
		if dist < rend_range:
			pick = "desgarro"
		elif dist < swipe_range:
			pick = "zarpazo"
		elif dist > ambush_min and dist < ambush_max and randf() < 0.5:
			pick = "emboscada"
		elif dist > leap_min and dist < leap_max and is_on_floor():
			pick = "salto"
		else:
			return
	else:
		# Pruebas: solo dentro de su alcance.
		var ok := {"desgarro": dist < rend_range, "zarpazo": dist < swipe_range,
			"emboscada": dist > ambush_min and dist < ambush_max, "salto": dist > leap_min and dist < leap_max}
		if not ok.get(pick, false):
			return
	last_attack = pick
	attacks_started += 1
	attack_hit = false
	match pick:
		"zarpazo":
			state = State.SWIPE_WINDUP
			timer = swipe_windup
			_windup_total = swipe_windup
			_rend_left = 0
			_arm_i = randi() % 2
			Sfx.play("growl", 0.7, -4.0)
		"desgarro":
			state = State.SWIPE_WINDUP
			timer = rend_windup
			_windup_total = rend_windup
			_rend_left = 1
			_arm_i = 0
			Sfx.play("growl", 0.8, -4.0)
		"salto":
			state = State.LEAP_WINDUP
			timer = leap_windup
			Sfx.play("beast_screech", 0.75, -2.0)
		"emboscada":
			state = State.RETREAT
			timer = 0.35


## Barrido horizontal delante de él: alcanza si estás cerca, de frente y no muy por encima.
func _strike(dmg: float, reach: float) -> void:
	swipes += 1
	Sfx.play("claw", 0.85, -2.0)
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var fwd := -global_transform.basis.z
	var ang := rad_to_deg(fwd.angle_to(flat.normalized())) if flat.length() > 0.05 else 0.0
	if flat.length() < reach and ang < swipe_arc and to_p.y < 1.4 and to_p.y > -1.2:
		attack_hit = true
		hits += 1
		player.take_damage(dmg, global_position)
		if Fx.instance:
			Fx.instance.spark(player.global_position + Vector3(0, 1, 0), Color(0.4, 1, 0.2), 1.5)


func _launch_leap() -> void:
	state = State.LEAP
	timer = 0.0
	attack_hit = false
	var d := _target - global_position
	var flat := Vector3(d.x, 0, d.z)
	var t := clampf(flat.length() / 13.0, 0.55, 1.05)
	velocity.x = flat.x / t
	velocity.z = flat.z / t
	velocity.y = GRAVITY * t * 0.5 + d.y / t
	uses_gravity = true
	burst_move = true  # sale disparado (ya avisado con el anillo)
	Sfx.play("growl", 1.2, -2.0)


func _land() -> void:
	_ring.visible = false
	state = State.LAND
	timer = 0.45
	blocks_player = true
	velocity.x = 0
	velocity.z = 0
	Sfx.play("explosion", 0.7, -5.0)
	player.add_shake(0.15)
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.2, 0), Color(0.4, 1, 0.2), 8, 5.0)
	var to_p := player.global_position - global_position
	if Vector2(to_p.x, to_p.z).length() < leap_radius + 0.5 and to_p.y < 1.4 and to_p.y > -1.2:
		attack_hit = true
		hits += 1
		player.take_damage(leap_damage, global_position)


func _end_lunge() -> void:
	if attack_hit:
		_rest()
	else:
		misses += 1
		state = State.RECOVER
		timer = recover_time * 0.7


func _rest() -> void:
	state = State.CHASE
	cooldown = rest_time + randf() * 0.6
	_ring.visible = false


func _show_ring(at: Vector3, k: float) -> void:
	_ring.visible = true
	_ring.global_position = Vector3(at.x, at.y + 0.06, at.z)
	var s := 0.6 + 0.4 * clampf(k, 0.0, 1.0)
	_ring.scale = Vector3(s, 0.05, s)


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / run_speed, 0.0, 1.0)
	var ph := anim_time * 9.0
	var crouch := 0.0
	var arm_x := [sin(ph) * 0.55 * k, sin(ph) * 0.55 * k]   # galope: los dos brazos a la vez
	var arm_y := [0.0, 0.0]
	var arm_z := [0.0, 0.0]
	match state:
		State.SWIPE_WINDUP:
			var s := -1.0 if _arm_i == 0 else 1.0
			arm_x[_arm_i] = 0.9
			arm_y[_arm_i] = -s * 1.1          # brazo echado hacia atrás y afuera
			arm_z[_arm_i] = -s * 0.5
		State.SWIPE:
			var s := -1.0 if _arm_i == 0 else 1.0
			arm_x[_arm_i] = 1.2
			arm_y[_arm_i] = s * 1.0           # barre por delante hacia el otro lado
		State.LEAP_WINDUP:
			crouch = 1.0
			arm_x = [2.5, 2.5]                # brazos en alto
		State.LEAP:
			arm_x = [1.6, 1.6]
		State.LAND:
			arm_x = [0.4, 0.4]
			crouch = 0.6
		State.AMBUSH_WINDUP, State.RETREAT:
			crouch = 0.8
			arm_x = [-0.4, -0.4]
		State.AMBUSH:
			arm_x = [1.4, 1.4]
		State.RECOVER:
			crouch = 0.5
	var f := clampf(delta * 18.0, 0.0, 1.0)
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm_x[i], f)
		_arms[i].rotation.y = lerpf(_arms[i].rotation.y, arm_y[i], f)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, arm_z[i], f)
		_hind[i].rotation.x = -sin(ph) * 0.6 * k
	_body.position.y = lerpf(_body.position.y, -0.28 * crouch, f)
	_body.rotation.x = lerpf(_body.rotation.x, 0.12 * crouch + sin(ph) * 0.06 * k, f)
	bob.y = absf(sin(ph)) * 0.08 * k


## Puño: cancela el ataque que esté preparando y queda expuesto.
func _on_interrupt() -> bool:
	var was := is_attacking() and state != State.LEAP
	if was:
		_ring.visible = false
		blocks_player = true
		uses_gravity = true
		state = State.RECOVER
		timer = recover_time
	return was


func _on_death() -> void:
	_ring.visible = false


func _death_anim(k: float) -> void:
	# Se desploma de lado con los brazos extendidos y se apaga el verde.
	visual.rotation.z = k * 1.3
	visual.position.y = -k * 0.35
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, 1.4, 0.1)
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(0.4, 1, 0.2) * sin(k * PI) * 0.5
