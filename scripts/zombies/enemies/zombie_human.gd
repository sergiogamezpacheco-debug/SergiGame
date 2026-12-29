class_name ZombieHuman
extends Zombie
## Zombis de dos piernas: cuerpo, partes que se pueden arrancar y animaciones. Cada fotograma se calcula la postura
## que toca (una rotación por articulación) y el cuerpo va hacia ella poco a poco, así que pasar de una
## animación a otra nunca da un salto.

const JOINTS := ["hips", "torso", "head", "arm_l", "arm_r", "forearm_l", "forearm_r", "leg_l", "leg_r", "shin_l", "shin_r"]

var model_scale := 1.0
var gait := 0.0                   # avance del paso, en radianes
var _pose: Dictionary = {}
var _rate := 12.0                 # rapidez con la que llega a la postura
var _lean := Vector3.ZERO         # giro del cuerpo entero
var _shift := Vector3.ZERO        # desplazamiento del cuerpo entero
var _style := {}
var _fall := 0
var _skip := 0


func _make_body() -> void:
	load_model(type)
	for j: String in JOINTS:
		_pose[j] = Vector3.ZERO
	visual.scale = Vector3.ONE
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36 * model_scale
	cap.height = 1.62 * model_scale
	add_shape(cap, Vector3(0, 0.81 * model_scale, 0))
	var hs := SphereShape3D.new()
	hs.radius = 0.17 * model_scale
	weak_shape = add_shape(hs, Vector3(0, 1.68 * model_scale, 0))
	radius = 0.42 * model_scale
	# Cada uno anda a su manera: cojea más o menos, ladea la cabeza y adelanta un brazo.
	_style = {"limp": randf_range(0.55, 1.0), "tilt": randf_range(-0.3, 0.3), "arm": randf_range(0.0, 1.0),
		"side": 1.0 if randf() < 0.5 else -1.0, "hunch": randf_range(0.0, 0.2)}
	_fall = randi() % 3
	_cuts()


func _cuts() -> void:
	var k := model_scale
	body_zone = {"node": parts["torso"], "a": Vector3(0, -0.02, 0) * k, "b": Vector3(0, 0.36, 0) * k, "r": 0.19 * k}
	add_cut("head", parts["head"], Vector3(0, 0.08, 0) * k, Vector3(0, 0.24, -0.02) * k, 0.13 * k, 0.4,
		{"stump": Transform3D(Basis(), Vector3(0, 0.03, 0) * k), "stump_r": 0.06 * k, "mass": 4.0})
	for s: String in ["l", "r"]:
		var down := Basis(Vector3.RIGHT, PI)
		add_cut("arm_" + s, parts["arm_" + s], Vector3(0, -0.05, 0) * k, Vector3(0, -0.26, 0) * k, 0.075 * k, 0.45,
			{"stump": Transform3D(down, Vector3(0, 0.0, 0)), "stump_r": 0.062 * k})
		add_cut("forearm_" + s, parts["forearm_" + s], Vector3(0, -0.03, 0) * k, Vector3(0, -0.36, 0) * k, 0.07 * k, 0.35,
			{"stump": Transform3D(down, Vector3.ZERO), "stump_r": 0.045 * k, "parent": "arm_" + s, "mass": 2.0})
		add_cut("leg_" + s, parts["leg_" + s], Vector3(0, -0.1, 0) * k, Vector3(0, -0.4, 0) * k, 0.1 * k, 0.6,
			{"stump": Transform3D(down, Vector3(0, -0.04, 0) * k), "stump_r": 0.085 * k, "mass": 6.0})
		add_cut("shin_" + s, parts["shin_" + s], Vector3(0, -0.04, 0) * k, Vector3(0, -0.46, 0) * k, 0.085 * k, 0.45,
			{"stump": Transform3D(down, Vector3.ZERO), "stump_r": 0.058 * k, "parent": "leg_" + s, "mass": 3.0})


func head_center() -> Vector3:
	return Vector3(0, 0.17, -0.02) * model_scale


## Sin una pierna cae al suelo y sigue arrastrándose con los brazos.
func _on_limb_lost(_id: String) -> void:
	if crawling or (has_leg("l") and has_leg("r")):
		return
	crawling = true
	if state == State.CROSS or state == State.ATTACK:
		_strike_end()
		_enter(State.CHASE if target else State.INVESTIGATE)
	for cs in find_children("*", "CollisionShape3D", false, false):
		if cs != weak_shape and cs.shape is CapsuleShape3D:
			cs.shape.height = cs.shape.radius * 2.0
			cs.position.y = cs.shape.radius
	_repath = 0.0


# ------------------------------------------------------------------ animación

func _animate(delta: float) -> void:
	gait += _stride * (4.6 if _speed < 2.4 else 2.7) / model_scale
	_stride = 0.0
	_flinch_t -= delta
	# De lejos basta con la mitad de los fotogramas.
	_skip += 1
	var cam := get_viewport().get_camera_3d()
	if cam and _skip % 2 == 0 and cam.global_position.distance_squared_to(global_position) > 900.0:
		return
	_rate = 11.0
	_lean = Vector3.ZERO
	_shift = Vector3.ZERO
	if crawling:
		_pose_crawl()
	else:
		_pose_walk()
	match state:
		State.ATTACK: _pose_attack()
		State.CROSS: _pose_cross()
	if is_staggered():
		_pose_stun()
	elif _flinch_t > 0.0:
		_pose["torso"].x += 0.28
		_pose["torso"].y += 0.25 * _style["side"]
		_pose["head"].x += 0.2
		_rate = 20.0
	_apply_pose(delta)


func _apply_pose(delta: float) -> void:
	var k := 1.0 - exp(-_rate * delta * (2.0 if _skip % 2 == 0 else 1.0))
	for j: String in JOINTS:
		var n: Node3D = parts[j]
		n.rotation = n.rotation.lerp(_pose[j], k)
	visual.rotation = visual.rotation.lerp(_lean, k)
	bob = bob.lerp(_shift, k)


func _legs(l: float, r: float, knee_l: float, knee_r: float) -> void:
	_pose["leg_l"] = Vector3(l, 0, 0)
	_pose["leg_r"] = Vector3(r, 0, 0)
	_pose["shin_l"] = Vector3(-knee_l, 0, 0)
	_pose["shin_r"] = Vector3(-knee_r, 0, 0)


func _arms(l: Vector3, r: Vector3, fl: float, fr: float) -> void:
	_pose["arm_l"] = l
	_pose["arm_r"] = r
	_pose["forearm_l"] = Vector3(fl, 0, 0)
	_pose["forearm_r"] = Vector3(fr, 0, 0)


## Reposo, andar y correr son la misma postura con más o menos paso.
func _pose_walk() -> void:
	var run := smoothstep(1.8, 4.2, _speed)
	var move := smoothstep(0.1, 1.0, _speed)
	var s := sin(gait)
	var c := cos(gait)
	var limp: float = _style["limp"]
	var side: float = _style["side"]
	var breath := sin(anim_time * 1.7)
	var amp := move * lerpf(0.34, 0.72, run)
	var l := s * amp * (limp if side > 0.0 else 1.0)
	var r := -s * amp * (limp if side < 0.0 else 1.0)
	var knee := move * lerpf(0.55, 1.15, run)
	_legs(l + 0.04, r + 0.04, 0.1 + maxf(c, 0.0) * knee, 0.1 + maxf(-c, 0.0) * knee)
	_shift.y = -(1.0 - cos(amp * absf(s))) * 0.8 * model_scale + move * absf(c) * 0.03 - 0.012
	_pose["hips"] = Vector3(0, s * 0.1 * move, c * 0.05 * move)
	_pose["torso"] = Vector3(-0.1 - float(_style["hunch"]) - run * 0.3 + breath * 0.02, -s * 0.18 * move, sin(anim_time * 0.9) * 0.03 * (1.0 - move) - c * 0.07 * move)
	_pose["head"] = Vector3(0.05 + run * 0.28 + breath * 0.03, sin(anim_time * 0.6) * 0.3 * (1.0 - move), float(_style["tilt"]))
	# Parado los brazos cuelgan; persiguiendo los lleva por delante, uno más que otro.
	var reach := (1.0 if target else 0.0) * lerpf(0.55, 1.0, run)
	var ahead: float = _style["arm"]
	_arms(Vector3(0.08 - s * 0.35 * move + reach * lerpf(0.75, 1.25, ahead), 0, 0.1 - reach * 0.08),
		Vector3(0.08 + s * 0.35 * move + reach * lerpf(1.25, 0.6, ahead), 0, -0.1 + reach * 0.08),
		0.25 + breath * 0.04 + reach * 0.35, 0.3 - breath * 0.04 + reach * 0.4)
	if state == State.INVESTIGATE and _phase == "look":
		_pose["head"].y = sin(_t * 2.6) * 0.75


## A rastras: boca abajo, tira de los brazos por turnos.
func _pose_crawl() -> void:
	var s := sin(anim_time * 4.0) * smoothstep(0.05, 0.5, _speed)
	_lean = Vector3(-1.42, s * 0.05, 0)
	_shift = Vector3(0, 0.17, 0.62) * model_scale
	_legs(0.05 + s * 0.12, 0.05 - s * 0.12, 0.1, 0.1)
	_pose["hips"] = Vector3(0, 0, s * 0.08)
	_pose["torso"] = Vector3(0.28, 0, -s * 0.12)
	_pose["head"] = Vector3(0.75, 0, float(_style["tilt"]) * 0.5)
	_arms(Vector3(2.2 + s * 0.55, 0, 0.25), Vector3(2.2 - s * 0.55, 0, -0.25), 0.7 - s * 0.45, 0.7 + s * 0.45)


func _pose_attack() -> void:
	var side: float = _style["side"]
	match _phase:
		"windup":
			_rate = 9.0
			_strike_pose(false, side)
		"strike":
			_rate = 34.0
			_strike_pose(true, side)
		"recover":
			_rate = 7.0


## Postura del golpe: levantado (down = false) o descargado.
func _strike_pose(down: bool, side: float) -> void:
	var hit := "arm_r" if side > 0.0 else "arm_l"
	var fore := "forearm_r" if side > 0.0 else "forearm_l"
	if attack["id"] == "slam" or attack["id"] == "hammer":
		_arms(Vector3(1.0 if down else 2.85, 0, 0.12), Vector3(1.0 if down else 2.85, 0, -0.12), 0.25 if down else 0.8, 0.25 if down else 0.8)
		_pose["torso"].x = -0.62 if down else 0.22
		_pose["head"].x = 0.35 if down else -0.1
		_shift.y -= 0.1 if down else 0.0
		return
	_pose[hit] = Vector3(0.9, 0, side * 0.5) if down else Vector3(2.5, 0, -side * 0.35)
	_pose[fore] = Vector3(0.35 if down else 1.1, 0, 0)
	_pose["torso"] = Vector3(-0.42 if down else 0.1, (0.55 if down else -0.5) * side, 0)
	_pose["head"].x = 0.25


func _pose_cross() -> void:
	match _phase:
		"kick":
			_pose_kick()
		"scale":
			_pose_scale()
		"break":
			var u := fposmod(_t, ZombieTypes.GLASS_TIME) / ZombieTypes.GLASS_TIME
			var a := 2.7 if u < 0.6 else 1.3
			_arms(Vector3(a, 0, 0.1), Vector3(a - 0.3, 0, -0.1), 0.5, 0.5)
			_pose["torso"].x = 0.12 if u < 0.6 else -0.45
			_rate = 12.0 if u < 0.6 else 32.0
			if scaling:
				_hang("arm_r")
		"bash":
			var w := float(attack["windup"])
			if _t < w + float(attack["strike"]):
				_rate = 9.0 if _t < w else 34.0
				_strike_pose(_t >= w, _style["side"])
			if scaling:
				_hang("arm_l" if _style["side"] > 0.0 else "arm_r")
		"climb":
			# Se apoya en el alféizar, mete una pierna y cae dentro.
			var k := clampf(_t / float(def["climb"]), 0.0, 1.0)
			_rate = 13.0
			if k < 0.4:
				_arms(Vector3(1.5, 0, 0), Vector3(1.5, 0, 0), 0.3, 0.3)
				_legs(1.5, 0.2, 1.7, 0.5)
				_pose["torso"].x = -0.55
			elif k < 0.66:
				_arms(Vector3(1.0, 0, 0.5), Vector3(1.0, 0, -0.5), 0.6, 0.6)
				_legs(1.75, 1.2, 1.9, 2.0)
				_pose["torso"].x = -0.95
				_shift.y = -0.35
			else:
				_arms(Vector3(1.2, 0, 0.4), Vector3(0.9, 0, -0.4), 0.4, 0.5)
				_legs(0.5, -0.3, 0.7, 0.9)
				_pose["torso"].x = -0.45


## Sube la rodilla, echa el cuerpo atrás y suelta la pierna contra la puerta.
func _pose_kick() -> void:
	var leg := "r" if _style["side"] > 0.0 else "l"
	var other := "l" if leg == "r" else "r"
	var hit := ZombieTypes.KICK_HIT
	_pose["leg_" + other] = Vector3(-0.12, 0, 0)
	_pose["shin_" + other] = Vector3(-0.22, 0, 0)
	if _t < hit - 0.1:
		_rate = 11.0
		_pose["leg_" + leg] = Vector3(1.75, 0, 0)
		_pose["shin_" + leg] = Vector3(-2.0, 0, 0)
		_pose["torso"].x = 0.12
		_lean.x = 0.1
		_arms(Vector3(0.5, 0, -0.55), Vector3(0.4, 0, 0.55), 0.9, 0.9)
	elif _t < hit + 0.2:
		_rate = 40.0
		_pose["leg_" + leg] = Vector3(1.62, 0, 0)
		_pose["shin_" + leg] = Vector3(-0.1, 0, 0)
		_pose["torso"].x = 0.22
		_lean.x = 0.22
		_shift.z = -0.12
		_arms(Vector3(-0.3, 0, -0.8), Vector3(-0.4, 0, 0.8), 0.6, 0.6)
	else:
		_rate = 9.0


## Pegado a la pared: brazo y pierna contrarios por turnos.
func _pose_scale() -> void:
	_rate = 16.0
	var w := sin(_t * TAU * _climb_speed / 1.5)
	_lean.x = -0.12
	_pose["torso"] = Vector3(-0.12, w * 0.22, w * 0.1)
	_pose["head"] = Vector3(0.65, w * 0.25, float(_style["tilt"]) * 0.5)
	_arms(Vector3(2.55 + w * 0.42, 0, 0.18), Vector3(2.55 - w * 0.42, 0, -0.18), 0.55 - w * 0.4, 0.55 + w * 0.4)
	_pose["leg_l"] = Vector3(0.75 - w * 0.65, 0, 0.3)
	_pose["leg_r"] = Vector3(0.75 + w * 0.65, 0, -0.3)
	_pose["shin_l"] = Vector3(-1.15 + w * 0.6, 0, 0)
	_pose["shin_r"] = Vector3(-1.15 - w * 0.6, 0, 0)


## Colgado del alféizar con un brazo mientras golpea con el otro.
func _hang(arm: String) -> void:
	_pose[arm] = Vector3(2.9, 0, 0.1 if arm == "arm_l" else -0.1)
	_pose[arm.replace("arm", "forearm")] = Vector3(0.25, 0, 0)
	_pose["torso"].x = clampf(_pose["torso"].x, -0.2, 0.15)
	_pose["head"].x = 0.6
	_pose["leg_l"] = Vector3(0.9, 0, 0.25)
	_pose["leg_r"] = Vector3(0.3 + sin(anim_time * 3.0) * 0.12, 0, -0.2)
	_pose["shin_l"] = Vector3(-1.3, 0, 0)
	_pose["shin_r"] = Vector3(-0.7, 0, 0)


func _pose_stun() -> void:
	_rate = 14.0
	var w := sin(anim_time * 9.0)
	_pose["torso"] = Vector3(0.3, w * 0.12, w * 0.1)
	_pose["head"] = Vector3(0.45, 0, float(_style["tilt"]) + w * 0.12)
	_arms(Vector3(0.5, 0, -0.5), Vector3(0.4, 0, 0.5), 0.6, 0.5)


# ------------------------------------------------------------------ muerte

func _begin_death() -> void:
	if crawling:
		_fall = 3
	elif _jolt.length() > 0.05 and _fall != 2:
		_fall = 1 if _jolt.normalized().dot(-global_basis.z) < 0.0 else 0


## Según el arma: un tajo lo deja de rodillas antes de caer, una explosión lo voltea en el aire y un disparo fuerte lo
## tumba hacia donde iba la bala.
func react(kind: String, push: Vector3) -> void:
	super(kind, push)
	if crawling:
		return
	var ahead := push.dot(-global_basis.z)
	match kind:
		"corte", "fuego":
			_fall = 4
			fall_time = 1.25
		"explosion":
			_fall = 1 if heavy else 5
		"potente", "metralla":
			_fall = 0 if ahead > 0.0 else 1
			fall_time = 0.55 if not heavy else 0.9


## Seis maneras de caer: de bruces, de espaldas, de lado, a rastras, de rodillas y volteado. Con las rodillas cediendo antes.
func _collapse(k: float) -> void:
	var drop := k * k
	var buckle := sin(clampf(k * 1.4, 0.0, 1.0) * PI) * 0.6
	_rate = 14.0
	_legs(0.1 + buckle, 0.05 + buckle * 0.6, 0.15 + buckle * 1.7, 0.1 + buckle * 1.3)
	_pose["hips"] = Vector3.ZERO
	var y := 0.13 * drop - buckle * 0.25
	var lie := Vector3.ZERO
	match _fall:
		0:
			lie = Vector3(-PI * 0.5, 0, 0)
			_arms(Vector3(2.4, 0, 0.7), Vector3(0.6, 0, -0.5), 0.6, 0.4)
			_pose["torso"] = Vector3(0.05, 0.1, 0)
			_pose["head"] = Vector3(0.1, 0.7, 0)
		1:
			lie = Vector3(PI * 0.5, 0, 0)
			_arms(Vector3(-0.1, 0, -0.9), Vector3(-0.1, 0, 0.7), 0.5, 0.3)
			_pose["torso"] = Vector3(-0.03, -0.1, 0)
			_pose["head"] = Vector3(0.0, -0.6, 0)
		2:
			lie = Vector3(-0.35, 0.3, PI * 0.5 * float(_style["side"]))
			_arms(Vector3(0.9, 0, 0), Vector3(0.6, 0, 0), 1.0, 0.8)
			_legs(0.7, 0.4, 1.1, 0.9)
			_pose["torso"] = Vector3(-0.3, 0, 0)
			_pose["head"] = Vector3(-0.2, 0, 0)
			y += 0.05 * drop
		3:
			lie = Vector3(-PI * 0.5, 0, 0)
			_arms(Vector3(2.6, 0, 0.4), Vector3(2.2, 0, -0.4), 0.3, 0.6)
			_pose["torso"] = Vector3.ZERO
			_pose["head"] = Vector3(0.0, 0.6, 0)
		4:
			var kneel := smoothstep(0.0, 0.35, k)
			var over := smoothstep(0.55, 1.0, k)
			_legs(0.0, 0.05, 1.75 * kneel, 1.6 * kneel)
			_arms(Vector3(0.15, 0, -0.15), Vector3(0.1, 0, 0.15), 0.2, 0.1)
			_pose["torso"] = Vector3(-0.25 * kneel * (1.0 - over), 0, 0)
			_pose["head"] = Vector3(-0.4 * kneel, 0.4 * over, 0)
			lie = Vector3(-PI * 0.5, 0, 0)
			drop = over
			y = lerpf(-0.44 * kneel, 0.13, over)
		5:
			_arms(Vector3(1.2, 0, -1.3), Vector3(0.8, 0, 1.3), 0.4, 0.5)
			_legs(0.6, -0.3, 0.7, 0.4)
	# Últimos espasmos, ya en el suelo.
	var after := _dying - fall_time
	if after > 0.0 and after < 2.0 and not heavy:
		var jerk := sin(_dying * 31.0) * exp(-after * 2.2) * 0.35
		_pose["forearm_l"].x += jerk
		_pose["shin_r"].x -= jerk
	var g := 1.0 - exp(-14.0 * get_physics_process_delta_time())
	for j: String in JOINTS:
		(parts[j] as Node3D).rotation = (parts[j] as Node3D).rotation.lerp(_pose[j], g)
	if _fall == 5:
		# Voltereta alrededor de la cintura hasta quedar boca arriba.
		var turn := Basis(Vector3.RIGHT, -PI * 1.5 * (1.0 - (1.0 - k) * (1.0 - k)))
		visual.basis = turn
		visual.position = (Vector3(0, lerpf(0.9, 0.13, k * k), 0) - turn * Vector3(0, 0.9, 0)) * model_scale
	elif _fall == 3:
		visual.rotation = visual.rotation.lerp(lie, g)
		visual.position = visual.position.lerp(Vector3(0, 0.12, 0.62) * model_scale, g)
	else:
		visual.rotation = lie * drop
		visual.position = Vector3(0, y * model_scale, 0)
