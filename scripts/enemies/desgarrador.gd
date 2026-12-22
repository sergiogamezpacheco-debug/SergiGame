class_name Desgarrador
extends Enemy
## DESGARRADOR. Presión constante.
## Bestia infernal de cuatro patas mecánicas con garras de metal y un núcleo rojo en el lomo.
## Te persigue sin parar, casi tan rápido como corres. Tiene dos ataques con avisos distintos:
##  - EMBESTIDA (se agacha pegado al suelo y el núcleo destella en rojo): carga en línea recta
##    a ras de suelo. Se esquiva SALTANDO por encima (o apartándose).
##  - SALTO (se levanta sobre las patas traseras y el núcleo brilla en naranja): salta hacia ti
##    a la altura del pecho. Se esquiva DESLIZÁNDOSE por debajo (o apartándose).
##  - ZARPAZO: si estás pegado a él, levanta una garra y golpea.
## Si falla una embestida o un salto queda aturdido un momento (recibe más daño).
## Poca vida. Punto débil: el núcleo del lomo.

enum State { CHASE, CLAW_WINDUP, CHARGE_WINDUP, CHARGE, POUNCE_WINDUP, POUNCE, STUNNED }

const SPEED := 11.0
const CLAW_RANGE := 2.3
const CLAW_WINDUP := 0.4
const CLAW_DAMAGE := 10.0
const ATTACK_MIN := 5.0
const ATTACK_MAX := 13.0
const WINDUP := 0.65
const CHARGE_SPEED := 25.0
const CHARGE_TIME := 0.55
const CHARGE_DAMAGE := 18.0
const CHARGE_HEIGHT := 1.2      # por encima de esto (saltando) la embestida no te alcanza
const POUNCE_SPEED := 20.0
const POUNCE_HEIGHT := 1.35     # altura del cuerpo durante el salto
const POUNCE_DAMAGE := 18.0
const STUN_TIME := 0.8
const COOLDOWN := 1.9

var state := State.CHASE
var timer := 0.0
var cooldown := 0.8
var attack_dir := Vector3.FORWARD
var attack_hit := false
var _ground_y := 0.0
var _pounce_dist := 0.0
var _travelled := 0.0
var last_attack := ""            # "embestida" / "salto" / "zarpazo" (para pruebas)
var force_attack := ""          # pruebas: "embestida" o "salto" para elegir el ataque
var misses := 0
var hits := 0

var _legs: Array[Node3D] = []
var _core_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _body: Node3D
var _claw: Node3D


func _build() -> void:
	accel = 60.0  # ágil, pero sin quiebros instantáneos
	plated = true
	enemy_name = "Desgarrador"
	max_health = 45.0
	color = Color(1, 0.15, 0.05)
	radius = 0.55
	death_sound = "creature_death"
	death_time = 0.7
	var b := BoxShape3D.new()
	b.size = Vector3(0.8, 0.75, 1.6)
	add_shape(b, Vector3(0, 0.62, 0))
	var core := SphereShape3D.new()
	core.radius = 0.24
	weak_shape = add_shape(core, Vector3(0, 1.05, 0.15))

	var armor := make_mat(Color(0.1, 0.09, 0.09), 0.05, 0.7, 0.55)
	var flesh := make_mat(Color(0.35, 0.03, 0.03), 0.3)
	var claw_mat := make_mat(Color(0.55, 0.55, 0.58), 0.05, 0.9, 0.3)
	_core_mat = glow_mat(Color(1, 0.08, 0.02), 2.0)
	_eye_mat = glow_mat(Color(1, 0.1, 0.02), 2.5)

	_body = add_pivot(Vector3(0, 0.0, 0))
	# Torso: carne demoníaca bajo placas de blindaje, con espinas en el lomo.
	add_mesh(box(Vector3(0.62, 0.42, 1.3)), Vector3(0, 0.75, 0.05), flesh, _body)
	add_mesh(box(Vector3(0.74, 0.18, 0.55)), Vector3(0, 0.98, -0.3), armor, _body)
	add_mesh(box(Vector3(0.7, 0.16, 0.45)), Vector3(0, 0.95, 0.5), armor, _body)
	add_mesh(sphere(0.22), Vector3(0, 1.03, 0.15), _core_mat, _body)
	for z in [-0.55, -0.15, 0.85]:
		add_mesh(prism(Vector3(0.1, 0.22, 0.12)), Vector3(0, 1.14, z), armor, _body)
	# Cabeza baja con mandíbula y ojos rojos.
	add_mesh(box(Vector3(0.42, 0.32, 0.46)), Vector3(0, 0.72, -0.82), armor, _body)
	add_mesh(box(Vector3(0.36, 0.1, 0.36)), Vector3(0, 0.52, -0.86), flesh, _body)
	add_mesh(box(Vector3(0.07, 0.05, 0.03)), Vector3(-0.12, 0.78, -1.06), _eye_mat, _body)
	add_mesh(box(Vector3(0.07, 0.05, 0.03)), Vector3(0.12, 0.78, -1.06), _eye_mat, _body)
	add_mesh(prism(Vector3(0.06, 0.2, 0.06)), Vector3(-0.17, 0.95, -0.7), claw_mat, _body)
	add_mesh(prism(Vector3(0.06, 0.2, 0.06)), Vector3(0.17, 0.95, -0.7), claw_mat, _body)
	# Cuatro patas mecánicas (pivote en el hombro/cadera) con garras.
	for p in [Vector3(-0.38, 0.75, -0.5), Vector3(0.38, 0.75, -0.5), Vector3(-0.38, 0.75, 0.55), Vector3(0.38, 0.75, 0.55)]:
		var leg := add_pivot(p, _body)
		add_mesh(box(Vector3(0.14, 0.42, 0.16)), Vector3(0, -0.2, 0.06), armor, leg)
		add_mesh(box(Vector3(0.1, 0.38, 0.1)), Vector3(0, -0.52, -0.06), claw_mat, leg)
		add_mesh(prism(Vector3(0.16, 0.16, 0.06)), Vector3(0, -0.72, -0.14), claw_mat, leg).rotation.x = -PI / 2.0
		_legs.append(leg)
	_claw = _legs[1]


func vulnerable_multiplier() -> float:
	return 1.5 if state == State.STUNNED else 1.0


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
			var go := hunt_dir(delta)
			face(go, delta * 10.0)
			velocity.x = go.x * SPEED
			velocity.z = go.z * SPEED
			_set_pose(0.0, 0.0)
			set_glow(_core_mat, Color(1, 0.08, 0.02) * 2.0)
			if sees and dist < CLAW_RANGE and cooldown <= 0.3:
				_begin(State.CLAW_WINDUP, CLAW_WINDUP, "zarpazo")
				Sfx.play("claw", 0.7, -6.0)
			elif sees and cooldown <= 0.0 and dist > ATTACK_MIN and dist < ATTACK_MAX and is_on_floor():
				var pick := force_attack if force_attack != "" else ("embestida" if randf() < 0.5 else "salto")
				if pick == "embestida":
					_begin(State.CHARGE_WINDUP, WINDUP, "embestida")
				else:
					_begin(State.POUNCE_WINDUP, WINDUP, "salto")
				Sfx.play("growl", 1.0 if state == State.CHARGE_WINDUP else 1.3, -2.0)
		State.CLAW_WINDUP:
			face(dir, delta * 12.0)
			velocity.x = dir.x * 3.0
			velocity.z = dir.z * 3.0
			_claw.rotation.x = lerpf(_claw.rotation.x, 1.3, delta * 15.0)  # aviso: levanta la garra
			timer -= delta
			if timer <= 0.0:
				_claw.rotation.x = -0.6
				Sfx.play("claw", 1.0, -3.0)
				if dist < CLAW_RANGE + 0.4 and absf(to_p.y) < 1.5:
					player.take_damage(CLAW_DAMAGE, global_position)
					hits += 1
				state = State.CHASE
				cooldown = 1.0  # pausa tras el zarpazo para poder reaccionar
		State.CHARGE_WINDUP:
			# Aviso: se pega al suelo y el núcleo destella en rojo.
			face(dir, delta * 10.0)
			velocity.x = 0
			velocity.z = 0
			_set_pose(1.0, 0.0)
			set_glow(_core_mat, Color(1, 0.05, 0.02) * (2.0 + 3.0 * absf(sin(anim_time * 25.0))))
			timer -= delta
			if timer <= 0.0:
				state = State.CHARGE
				timer = CHARGE_TIME
				attack_dir = dir
				attack_hit = false
		State.CHARGE:
			burst_move = true
			_set_pose(0.6, 0.0)
			velocity.x = attack_dir.x * CHARGE_SPEED
			velocity.z = attack_dir.z * CHARGE_SPEED
			face(attack_dir, 1.0)
			var above := player.global_position.y - global_position.y
			if not attack_hit and dist < 1.4 and above < CHARGE_HEIGHT and above > -1.0:
				attack_hit = true
				hits += 1
				player.take_damage(CHARGE_DAMAGE, global_position)
			timer -= delta
			if timer <= 0.0 or (is_on_wall() and timer < CHARGE_TIME - 0.05):
				_end_attack()
		State.POUNCE_WINDUP:
			# Aviso: se levanta sobre las patas traseras y el núcleo brilla en naranja.
			face(dir, delta * 10.0)
			velocity.x = 0
			velocity.z = 0
			_set_pose(0.0, 1.0)
			set_glow(_core_mat, Color(1, 0.45, 0.05) * (2.0 + 3.0 * absf(sin(anim_time * 25.0))))
			timer -= delta
			if timer <= 0.0:
				state = State.POUNCE
				attack_dir = dir
				attack_hit = false
				_ground_y = global_position.y
				_pounce_dist = clampf(dist + 4.0, 6.0, 16.0)  # pasa por encima de donde estabas
				_travelled = 0.0
				uses_gravity = false
		State.POUNCE:
			burst_move = true
			blocks_player = false  # pasa por encima: si te deslizas, te esquiva
			_set_pose(0.0, 0.3)
			var t := clampf(_travelled / _pounce_dist, 0.0, 1.0)
			var lift := POUNCE_HEIGHT * clampf(minf(t, 1.0 - t) * 5.0, 0.0, 1.0)
			velocity.x = attack_dir.x * POUNCE_SPEED
			velocity.z = attack_dir.z * POUNCE_SPEED
			velocity.y = (_ground_y + lift - global_position.y) * 15.0
			_travelled += POUNCE_SPEED * delta
			face(attack_dir, 1.0)
			# El cuerpo pasa a la altura del pecho: si estás de pie te alcanza; deslizándote, no.
			var body_y := global_position.y + 0.6
			var player_top := player.global_position.y + player._capsule.height
			if not attack_hit and dist < 1.3 and lift > 0.8 and player_top > body_y and player.global_position.y < body_y + 0.6:
				attack_hit = true
				hits += 1
				player.take_damage(POUNCE_DAMAGE, global_position)
			if _travelled >= _pounce_dist or (is_on_wall() and _travelled > 1.0):
				uses_gravity = true
				blocks_player = true
				_end_attack()
		State.STUNNED:
			uses_gravity = true
			velocity.x = move_toward(velocity.x, 0, delta * 50.0)
			velocity.z = move_toward(velocity.z, 0, delta * 50.0)
			_set_pose(0.3, 0.0)
			visual.rotation.z = sin(anim_time * 30.0) * 0.12
			timer -= delta
			if timer <= 0.0:
				visual.rotation.z = 0
				state = State.CHASE
				cooldown = COOLDOWN
	_animate(delta)


func _begin(s: State, t: float, name: String) -> void:
	state = s
	timer = t
	last_attack = name
	attacks_started += 1


func _end_attack() -> void:
	if attack_hit:
		state = State.CHASE
		cooldown = COOLDOWN
	else:
		misses += 1
		state = State.STUNNED
		timer = STUN_TIME


func is_attacking() -> bool:
	return state != State.CHASE and state != State.STUNNED


## crouch: 1 = pegado al suelo (aviso de embestida). rear: 1 = levantado (aviso de salto).
func _set_pose(crouch: float, rear: float) -> void:
	_body.position.y = lerpf(_body.position.y, -0.3 * crouch + 0.15 * rear, 0.3)
	_body.rotation.x = lerpf(_body.rotation.x, 0.55 * rear, 0.3)


func _animate(_delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 16.0
	for i in _legs.size():
		if _legs[i] == _claw and state == State.CLAW_WINDUP:
			continue
		var off := 0.0 if i == 0 or i == 3 else PI  # patas en diagonal a la vez
		_legs[i].rotation.x = sin(ph + off) * 0.7 * k
	bob.y = absf(sin(ph)) * 0.06 * k


## Puño: cancela zarpazo, embestida o salto y queda aturdido.
func _on_interrupt() -> bool:
	var was := state != State.CHASE and state != State.STUNNED
	state = State.STUNNED
	timer = STUN_TIME
	return was
