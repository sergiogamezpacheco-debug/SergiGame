extends Zombie
## Perro infectado: cuatro patas, muy rápido y frágil. Muerde de cerca y, a media distancia, se agacha, avisa y se
## abalanza en línea recta hacia donde estaba su presa: un paso de lado lo evita.

const JOINTS := ["body", "head", "jaw", "tail", "leg_fl", "leg_fr", "leg_bl", "leg_br", "shin_fl", "shin_fr", "shin_bl", "shin_br"]

var gait := 0.0
var _pose: Dictionary = {}
var _rate := 14.0
var _lean := Vector3.ZERO
var _shift := Vector3.ZERO
var _leap := Vector3.ZERO
var _fall_side := 1.0


func _init() -> void:
	super("perro")


func _make_body() -> void:
	load_model("perro")
	for j: String in JOINTS:
		_pose[j] = Vector3.ZERO
	accel = 38.0
	radius = 0.4
	# Un cuerpo bajo: una bola delante, otra detrás y la cabeza.
	var front := SphereShape3D.new()
	front.radius = 0.32
	add_shape(front, Vector3(0, 0.36, -0.12))
	var back := SphereShape3D.new()
	back.radius = 0.3
	add_shape(back, Vector3(0, 0.38, 0.28))
	var hs := SphereShape3D.new()
	hs.radius = 0.17
	weak_shape = add_shape(hs, Vector3(0, 0.76, -0.52))
	_fall_side = 1.0 if randf() < 0.5 else -1.0
	body_zone = {"node": parts["body"], "a": Vector3(0, 0, -0.25), "b": Vector3(0, 0, 0.25), "r": 0.19}
	add_cut("head", parts["head"], Vector3(0, 0.02, -0.06), Vector3(0, 0.0, -0.24), 0.13, 0.4,
		{"stump": Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), "stump_r": 0.075, "mass": 3.0})
	for s: String in ["fl", "fr", "bl", "br"]:
		add_cut("shin_" + s, parts["shin_" + s], Vector3(0, -0.03, 0), Vector3(0, -0.3, 0), 0.07, 0.6,
			{"stump": Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), "stump_r": 0.038, "mass": 1.0})


func head_center() -> Vector3:
	return Vector3(0, 0.03, -0.14)


func eye_position() -> Vector3:
	return global_position + Vector3(0, 0.75, 0)


## Con una pata menos va algo más lento; con dos, a rastras.
func _on_limb_lost(_id: String) -> void:
	var n := 0
	for s: String in ["fl", "fr", "bl", "br"]:
		n += int(has_limb("shin_" + s))
	mobility = [0.12, 0.2, 0.35, 0.65, 1.0][n]


func _arm_power() -> float:
	return 1.0


# ------------------------------------------------------------------ salto

func _can_use(a: Dictionary) -> bool:
	return a["id"] != "pounce" or (mobility > 0.9 and is_on_floor() and target.global_position.distance_to(global_position) < 7.0)


func _attack_begin() -> void:
	if attack["id"] == "pounce":
		Sfx.play("perro_grunido", 1.1, _volume(0.0))


## El salto se decide al despegar y ya no corrige: por eso se puede esquivar.
func _strike_begin() -> void:
	if attack["id"] != "pounce":
		Sfx.play("claw", 1.3, _volume(-6.0))
		return
	if puppet:
		Sfx.play("dodge", 1.1, _volume(-3.0))
		return
	var to := (target.global_position - global_position).slide(Vector3.UP)
	face(to, 0.6)
	_leap = -global_basis.z * clampf(to.length() / float(attack["strike"]) * 1.1, 7.0, 13.5)
	velocity.y = GRAVITY * float(attack["strike"]) * 0.45
	Sfx.play("dodge", 1.1, _volume(-3.0))


func _strike_end() -> void:
	_leap = Vector3.ZERO


func _attack_move(_delta: float) -> void:
	if attack["id"] == "pounce":
		burst_move = true
		if not _landed:
			velocity.x = _leap.x
			velocity.z = _leap.z
	else:
		velocity.x = -global_basis.z.x * 2.5
		velocity.z = -global_basis.z.z * 2.5


func _connects() -> bool:
	if attack["id"] == "pounce":
		return in_reach(target, 1.15, 0.2)
	return super()


# ------------------------------------------------------------------ animación

func _animate(delta: float) -> void:
	gait += _stride * (4.2 if _speed < 3.5 else 1.9)
	_stride = 0.0
	_flinch_t -= delta
	_rate = 14.0
	_lean = Vector3.ZERO
	_shift = Vector3.ZERO
	var run := smoothstep(3.0, 6.0, _speed)
	var move := smoothstep(0.1, 1.0, _speed)
	for i in 4:
		var s: String = ["fl", "fr", "bl", "br"][i]
		var front := i < 2
		# Andando, patas en diagonal; al galope, delanteras y traseras por parejas.
		var walk_ph := gait + (PI if i == 1 or i == 2 else 0.0)
		var run_ph := gait + (0.0 if front else PI * 0.9) + (0.35 if i % 2 == 1 else 0.0)
		var sw := lerpf(sin(walk_ph) * 0.42, sin(run_ph) * 0.95, run) * move
		var lift := lerpf(maxf(cos(walk_ph), 0.0) * 0.6, maxf(cos(run_ph), 0.0) * 1.2, run) * move
		_pose["leg_" + s] = Vector3(sw, 0, 0)
		_pose["shin_" + s] = Vector3(-lift if front else lift * 0.7, 0, 0)
	var g := sin(gait + 0.6) * run
	_shift.y = absf(cos(gait)) * 0.03 * move + maxf(g, 0.0) * 0.1
	_pose["body"] = Vector3(g * 0.13 + sin(anim_time * 2.2) * 0.012, sin(gait) * 0.06 * move, 0)
	_pose["head"] = Vector3(-0.12 - g * 0.16 - run * 0.1 + sin(anim_time * 1.3) * 0.05, sin(anim_time * 0.7) * 0.4 * (1.0 - move), 0)
	_pose["jaw"] = Vector3(-0.22 - absf(sin(anim_time * 7.0)) * 0.12, 0, 0)
	_pose["tail"] = Vector3(-0.2 + run * 0.6, sin(anim_time * 3.0) * 0.2, 0)
	match state:
		State.ATTACK: _pose_attack()
		State.CROSS: _pose_cross()
	if is_staggered():
		_pose["body"] = Vector3(0.1, 0, sin(anim_time * 10.0) * 0.18)
		_pose["head"] = Vector3(-0.5, 0, 0.3)
	elif _flinch_t > 0.0:
		_pose["body"].z += 0.22
		_pose["head"].x += 0.35
	_apply(delta)


func _apply(delta: float) -> void:
	var k := 1.0 - exp(-_rate * delta)
	for j: String in JOINTS:
		var n: Node3D = parts[j]
		n.rotation = n.rotation.lerp(_pose[j], k)
	visual.rotation = visual.rotation.lerp(_lean, k)
	bob = bob.lerp(_shift, k)


func _all_legs(front: float, back: float, bend_f: float, bend_b: float) -> void:
	for s: String in ["fl", "fr"]:
		_pose["leg_" + s] = Vector3(front, 0, 0)
		_pose["shin_" + s] = Vector3(-bend_f, 0, 0)
	for s: String in ["bl", "br"]:
		_pose["leg_" + s] = Vector3(back, 0, 0)
		_pose["shin_" + s] = Vector3(bend_b, 0, 0)


func _pose_attack() -> void:
	var leap: bool = attack["id"] == "pounce"
	match _phase:
		"windup":
			_rate = 12.0
			_pose["jaw"].x = -0.55
			if leap:
				# Agachado, con el lomo atrás: se ve venir.
				_all_legs(0.75, 0.55, 1.1, 1.0)
				_shift.y = -0.16
				_pose["body"].x = 0.08
				_pose["head"].x = 0.12
			else:
				_pose["head"].x = 0.35
				_shift.z = 0.08
		"strike":
			_rate = 32.0
			if leap:
				_all_legs(1.25, -1.0, 0.2, 0.2)
				_lean.x = 0.22
				_pose["jaw"].x = -0.7 if not _landed else -0.05
				_pose["head"].x = 0.1
			else:
				_pose["head"].x = -0.3
				_pose["jaw"].x = -0.02
				_shift.z = -0.22
		"recover":
			_rate = 8.0


func _pose_cross() -> void:
	if _phase == "climb":
		_all_legs(1.1, -0.9, 0.5, 0.4)
		_lean.x = lerpf(0.45, -0.35, clampf(_t / float(def["climb"]), 0.0, 1.0))
	else:
		# Se levanta y empuja con las patas delanteras.
		_lean.x = 0.6
		_shift.y = 0.1
		var hit := sin(_t * 14.0) * 0.4
		_all_legs(0.9 + hit, -0.5, 0.4, 0.1)


# ------------------------------------------------------------------ muerte y voz

func _collapse(k: float) -> void:
	_rate = 16.0
	_all_legs(0.35, -0.3, 0.3, 0.25)
	_pose["body"] = Vector3.ZERO
	_pose["head"] = Vector3(0.1, 0, 0.2 * _fall_side)
	_pose["jaw"] = Vector3(-0.4, 0, 0)
	var g := 1.0 - exp(-14.0 * get_physics_process_delta_time())
	for j: String in JOINTS:
		(parts[j] as Node3D).rotation = (parts[j] as Node3D).rotation.lerp(_pose[j], g)
	visual.rotation = Vector3(0, 0, PI * 0.5 * _fall_side * k * k)
	visual.position = Vector3(-0.35 * _fall_side * k, 0.13 * k, 0)


const DOG_VOICE := {"zombi_gemido": "perro_jadeo", "zombi_alerta": "perro_ladrido", "zombi_ataque": "perro_ladrido", "zombi_dolor": "perro_quejido", "zombi_muerte": "perro_quejido"}


func _voice_name(sound: String) -> String:
	return DOG_VOICE[sound]
