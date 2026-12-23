class_name Desgarrador
extends Enemy
## CAZADOR INFERNAL. Depredador cuerpo a cuerpo.
## Bestia infernal de cuatro patas mecánicas con garras de metal y un núcleo rojo en el lomo.
## Te persigue y tiene un único ataque, el SALTO:
##  1. Se agacha 0,7 s con el núcleo destellando en naranja (aviso).
##  2. Salta hacia donde vas a estar si sigues igual. En el aire ya no corrige el rumbo: cambia
##     de dirección, apártate o deslízate por debajo.
##  3. Si falla, queda aturdido 1,2 s y recibe más daño.
## Poca vida. Punto débil: el núcleo del lomo.

enum State { CHASE, POUNCE_WINDUP, POUNCE, STUNNED }

const SPEED := 8.0
const ATTACK_MAX := 11.0
const WINDUP := 0.7
const POUNCE_SPEED := 18.0
const POUNCE_HEIGHT := 1.35     # altura del cuerpo durante el salto
const POUNCE_DAMAGE := 20.0
const POUNCE_MIN := 5.0
const POUNCE_MAX := 16.0
const OVERSHOOT := 3.0          # cae un poco más allá del punto previsto
const LEAD := 0.95              # parte del movimiento del jugador que anticipa
const LEAD_MAX := 8.0          # con menos, a distancia máxima se quedaba corto ante quien sigue recto
const STUN_TIME := 1.2
const COOLDOWN_HIT := 1.4
const COOLDOWN_MISS := 0.6

var state := State.CHASE
var timer := 0.0
var cooldown := 0.8
var attack_dir := Vector3.FORWARD
var attack_hit := false
var predicted := Vector3.ZERO    # adonde cree que estarás al caer
var _ground_y := 0.0
var _pounce_dist := 0.0
var _travelled := 0.0
var misses := 0
var hits := 0

var _legs: Array[Node3D] = []
var _core_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _body: Node3D


func _build() -> void:
	accel = 60.0  # ágil, pero sin quiebros instantáneos
	plated = true
	enemy_name = "Cazador infernal"
	max_health = 40.0
	boost_priority = 1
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
	# Placas del lomo: partes sueltas, con sus espinas.
	var plate_f := add_part("plate_f", Vector3(0, 0.98, -0.3), _body)
	add_mesh(box(Vector3(0.74, 0.18, 0.55)), Vector3.ZERO, armor, plate_f)
	var plate_b := add_part("plate_b", Vector3(0, 0.95, 0.5), _body)
	add_mesh(box(Vector3(0.7, 0.16, 0.45)), Vector3.ZERO, armor, plate_b)
	add_mesh(sphere(0.22), Vector3(0, 1.03, 0.15), _core_mat, _body)
	for z in [-0.55, -0.15, 0.85]:
		var plate := plate_f if z < 0.0 else plate_b
		add_mesh(prism(Vector3(0.1, 0.22, 0.12)), Vector3(0, 1.14, z) - plate.position, armor, plate)
	# Cabeza baja con mandíbula y ojos rojos.
	var head := add_part("head", Vector3(0, 0.72, -0.6), _body)
	add_mesh(box(Vector3(0.42, 0.32, 0.46)), Vector3(0, 0, -0.22), armor, head)
	add_mesh(box(Vector3(0.36, 0.1, 0.36)), Vector3(0, -0.2, -0.26), flesh, head)
	add_mesh(box(Vector3(0.07, 0.05, 0.03)), Vector3(-0.12, 0.06, -0.46), _eye_mat, head)
	add_mesh(box(Vector3(0.07, 0.05, 0.03)), Vector3(0.12, 0.06, -0.46), _eye_mat, head)
	add_mesh(prism(Vector3(0.06, 0.2, 0.06)), Vector3(-0.17, 0.23, -0.1), claw_mat, head)
	add_mesh(prism(Vector3(0.06, 0.2, 0.06)), Vector3(0.17, 0.23, -0.1), claw_mat, head)
	# Cuatro patas mecánicas (pivote en el hombro/cadera) con garras.
	for p in [Vector3(-0.38, 0.75, -0.5), Vector3(0.38, 0.75, -0.5), Vector3(-0.38, 0.75, 0.55), Vector3(0.38, 0.75, 0.55)]:
		var leg := add_pivot(p, _body)
		add_mesh(box(Vector3(0.14, 0.42, 0.16)), Vector3(0, -0.2, 0.06), armor, leg)
		add_mesh(box(Vector3(0.1, 0.38, 0.1)), Vector3(0, -0.52, -0.06), claw_mat, leg)
		add_mesh(prism(Vector3(0.16, 0.16, 0.06)), Vector3(0, -0.72, -0.14), claw_mat, leg).rotation.x = -PI / 2.0
		parts[LEGS[_legs.size()]] = leg
		_legs.append(leg)
	_declare_cuts()


## Orden de las patas: delante izquierda y derecha, detrás izquierda y derecha.
const LEGS := ["leg_fl", "leg_fr", "leg_bl", "leg_br"]
const LUNGE_RANGE := 4.0        # arremetida a ras de suelo cuando ya no puede saltar
const LUNGE_SPEED := 9.0
var _low := false               # el ataque en curso es una arremetida, no un salto


func _declare_cuts() -> void:
	body_zone = {"node": _body, "a": Vector3(0, 0.78, -0.4), "b": Vector3(0, 0.78, 0.5), "r": 0.27}
	add_cut("head", parts["head"], Vector3(0, 0, -0.1), Vector3(0, 0, -0.35), 0.24, 0.3,
		{"stump": Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), "stump_r": 0.17})
	for i in 4:
		add_cut(LEGS[i], _legs[i], Vector3(0, -0.12, 0.04), Vector3(0, -0.7, -0.06), 0.13, 0.45, {"slice": _legs[i], "cut": 0.14, "stump_r": 0.065})
	for id: String in ["plate_f", "plate_b"]:
		add_cut(id, parts[id], Vector3(-0.25, 0.03, 0), Vector3(0.25, 0.03, 0), 0.14, 0.4, {"mass": 5.0})


func _leg_count() -> int:
	var n := 0
	for l: String in LEGS:
		n += int(has_limb(l))
	return n


## Salta con las dos patas traseras y al menos una delantera.
func can_leap() -> bool:
	return has_limb("leg_bl") and has_limb("leg_br") and _leg_count() >= 3


## Con dos patas o sin una trasera solo le queda una arremetida corta a ras de suelo.
func can_lunge() -> bool:
	return _leg_count() >= 2


func _on_limb_lost(_id: String) -> void:
	mobility = [0.0, 0.0, 0.35, 0.6, 1.0][_leg_count()]
	if _leg_count() < 2:
		sink(0.28)
	# Si estaba preparando el salto, lo pierde. En el aire, cae donde iba.
	if state == State.POUNCE_WINDUP and not (can_lunge() if _low else can_leap()):
		state = State.CHASE
		cooldown = COOLDOWN_MISS


func vulnerable_multiplier() -> float:
	return 1.5 if state == State.STUNNED else 1.0


func _ai(delta: float) -> void:
	cooldown -= delta * boost
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	match state:
		State.CHASE:
			uses_gravity = true
			var go := hunt_dir(delta)
			face(go, delta * 10.0)
			go = spread_out(go, delta)
			velocity.x = go.x * SPEED
			velocity.z = go.z * SPEED
			_set_pose(0.0, 0.0)
			set_glow(_core_mat, Color(1, 0.08, 0.02) * 2.0)
			_low = not can_leap()
			if (can_lunge() or not _low) and can_see_player() and cooldown <= 0.0 and dist < (LUNGE_RANGE if _low else ATTACK_MAX) and absf(to_p.y) < 2.5 and is_on_floor():
				state = State.POUNCE_WINDUP
				timer = WINDUP
				attacks_started += 1
				Sfx.play("growl", 1.3, -2.0)
		State.POUNCE_WINDUP:
			# Aviso: se agacha pegado al suelo y el núcleo destella en naranja.
			face(dir, delta * 10.0)
			velocity.x = 0
			velocity.z = 0
			_set_pose(1.0, 0.0)
			set_glow(_core_mat, Color(1, 0.45, 0.05) * (2.0 + 3.0 * absf(sin(anim_time * 25.0))))
			timer -= delta
			if timer <= 0.0:
				_leap(dist)
		State.POUNCE:
			burst_move = true
			blocks_player = false  # pasa por encima: si te deslizas, te esquiva
			_set_pose(0.0, 0.3)
			var t := clampf(_travelled / _pounce_dist, 0.0, 1.0)
			var speed := LUNGE_SPEED if _low else POUNCE_SPEED
			var lift := (0.12 if _low else POUNCE_HEIGHT) * clampf(minf(t, 1.0 - t) * 5.0, 0.0, 1.0)
			velocity.x = attack_dir.x * speed
			velocity.z = attack_dir.z * speed
			velocity.y = (_ground_y + lift - global_position.y) * 15.0
			_travelled += speed * delta
			face(attack_dir, 1.0)
			# El cuerpo pasa a la altura del pecho: si estás de pie te alcanza; deslizándote, no.
			var body_y := global_position.y + 0.6
			var player_top := player.global_position.y + player._capsule.height
			if not attack_hit and dist < 1.3 and player_top > body_y and player.global_position.y < body_y + 0.6:
				attack_hit = true
				hits += 1
				player.take_damage(POUNCE_DAMAGE, global_position)
			if _travelled >= _pounce_dist or (is_on_wall() and _travelled > 1.0):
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
				cooldown = COOLDOWN_MISS
	_animate(delta)


## Fija el salto hacia la posición prevista del jugador. A partir de aquí no se corrige.
func _leap(dist: float) -> void:
	# Tres pasadas: cuánto tardará en llegar allí y dónde estarás entonces.
	var run := Vector3(player.velocity.x, 0, player.velocity.z) * minf(LEAD * boost, 1.0)
	predicted = player.global_position
	for i in 3:
		var t := maxf(dist, Vector3(predicted.x - global_position.x, 0, predicted.z - global_position.z).length()) / POUNCE_SPEED
		predicted = player.global_position + (run * t).limit_length(LEAD_MAX)
	var d := predicted - global_position
	d.y = 0.0
	attack_dir = d.normalized() if d.length() > 0.05 else -global_transform.basis.z
	attack_hit = false
	_ground_y = global_position.y
	_pounce_dist = clampf(d.length() + OVERSHOOT, POUNCE_MIN, POUNCE_MAX) if not _low else LUNGE_RANGE + 0.5
	_travelled = 0.0
	uses_gravity = false
	state = State.POUNCE
	Sfx.play("claw", 0.7, -4.0)


func _end_attack() -> void:
	uses_gravity = true
	blocks_player = true
	if attack_hit:
		state = State.CHASE
		cooldown = COOLDOWN_HIT
	else:
		misses += 1
		state = State.STUNNED
		timer = STUN_TIME


func is_attacking() -> bool:
	return state == State.POUNCE_WINDUP or state == State.POUNCE


## crouch: 1 = agachado (aviso del salto). rear: levantado de delante (en el aire).
func _set_pose(crouch: float, rear: float) -> void:
	_body.position.y = lerpf(_body.position.y, -0.3 * crouch + 0.15 * rear, 0.3)
	_body.rotation.x = lerpf(_body.rotation.x, 0.55 * rear, 0.3)


func _animate(_delta: float) -> void:
	if state == State.POUNCE:
		# En el aire: patas delanteras estiradas hacia la presa y traseras hacia atrás.
		for i in _legs.size():
			if has_limb(LEGS[i]):
				_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 1.1 if i < 2 else -0.9, 0.35)
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / SPEED, 0.0, 1.0)
	var ph := anim_time * 14.0
	for i in _legs.size():
		var off := 0.0 if i == 0 or i == 3 else PI  # patas en diagonal a la vez
		if not has_limb(LEGS[i]):
			_legs[i].rotation.x = sin(anim_time * 9.0 + i) * 0.12  # el muñón solo tiembla
		elif mobility <= 0.0:
			_legs[i].rotation.x = 0.9 + sin(anim_time * 5.0) * 0.35  # la última pata araña el suelo
		else:
			_legs[i].rotation.x = sin(ph + off) * 0.7 * k
	bob.y = absf(sin(ph)) * 0.06 * k
	_tilt()


## El cuerpo se vence hacia las patas que le faltan.
func _tilt() -> void:
	if _leg_count() == 4:
		return
	var side := 0.0
	var front := 0.0
	for i in 4:
		if not has_limb(LEGS[i]):
			side += 1.0 if i % 2 == 0 else -1.0
			front += -1.0 if i < 2 else 1.0
	var low := 0.4 if mobility <= 0.0 else 1.0
	_body.rotation.z = lerpf(_body.rotation.z, clampf(side, -1.5, 1.5) * 0.13 * low, 0.15)
	_body.rotation.x = lerpf(_body.rotation.x, clampf(front, -1.5, 1.5) * 0.1 * low, 0.15)
	bob.y -= 0.05 * (4 - _leg_count()) if mobility > 0.0 else 0.0


## Golpe cuerpo a cuerpo: cancela el salto y queda aturdido.
func _on_interrupt() -> bool:
	var was := is_attacking()
	uses_gravity = true
	blocks_player = true
	state = State.STUNNED
	timer = STUN_TIME
	return was
