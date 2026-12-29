class_name CivilianBody
extends Node3D
## Cuerpo de un civil: modelo, posturas y caída. Como en ZombieHuman, cada fotograma se calcula la postura que toca y el
## cuerpo va hacia ella poco a poco, así que ningún cambio da un salto.

const JOINTS := ["hips", "torso", "head", "arm_l", "arm_r", "forearm_l", "forearm_r", "leg_l", "leg_r", "shin_l", "shin_r"]
const THIGH := 0.43                # de la cadera a la rodilla y de la rodilla al suelo, en metros del modelo
const SHIN := 0.41

static var _mats: Dictionary = {}

var parts: Dictionary = {}
var gait := 0.0
var speed := 0.0                   # m/s a los que anda ahora
var scared := false                # corre encogido y mira atrás
var cower := 0.0                   # 0 de pie, 1 agachado y tapándose la cabeza
var look := 0.0                    # giro de la cabeza hacia lo que mira
var _flinch := 0.0
var _side := 1.0
var _time := randf() * 10.0
var _pose: Dictionary = {}
var _rate := 11.0
var _drop := 0.0
var _root: Node3D
var _dead := -1.0
var _fall_back := false


func setup(id: String) -> void:
	_root = (load("res://assets/models/civiles/%s.glb" % id) as PackedScene).instantiate()
	add_child(_root)
	if not _mats.has(id):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/models/civiles/%s_color.png" % id)
		m.roughness = 0.9
		_mats[id] = m
	for mi: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		parts[String(mi.name)] = mi
		mi.material_override = _mats[id]
		mi.visibility_range_end = 90.0
	(parts["head"] as Node3D).scale = Vector3.ONE * 1.08
	(parts["head"] as Node3D).position.y -= 0.025
	for j: String in JOINTS:
		_pose[j] = Vector3.ZERO


func flinch(side: float) -> void:
	_flinch = 0.35
	_side = side


func die(back: bool) -> void:
	_dead = 0.0
	_fall_back = back


func revive() -> void:
	_dead = -1.0
	_root.rotation = Vector3.ZERO
	_root.position = Vector3.ZERO
	for j: String in JOINTS:
		(parts[j] as Node3D).rotation = Vector3.ZERO


var seated := false


func animate(delta: float) -> void:
	_time += delta
	if _dead >= 0.0:
		_collapse(delta)
		return
	_flinch -= delta
	var run := smoothstep(3.0, 5.5, speed)
	gait += speed * delta * lerpf(4.3, 2.9, run)
	_rate = 12.0
	_walk(run)
	if seated:
		_limbs(1.45, 1.45, 1.45, 1.45)
		for a: String in ["l", "r"]:
			_pose["arm_" + a] = Vector3(0.5, 0, 0.08 if a == "l" else -0.08)
			_pose["forearm_" + a] = Vector3(0.75, 0, 0)
	if cower > 0.0:
		_cower_pose(cower)
	if _flinch > 0.0:
		_rate = 22.0
		_pose["torso"] += Vector3(-0.3, 0.3 * _side, 0.0)
		_pose["head"] += Vector3(-0.15, 0, 0.15 * _side)
	var k := 1.0 - exp(-_rate * delta)
	for j: String in JOINTS:
		var n: Node3D = parts[j]
		n.rotation = n.rotation.lerp(_pose[j], k)
	_drop = lerpf(_drop, -0.4 if seated else _foot_drop(), k)
	_root.position.y = _drop


## Lo que baja la cadera para que el pie más bajo toque el suelo.
func _foot_drop() -> float:
	var reach := 0.0
	for s: String in ["l", "r"]:
		var a: float = (parts["leg_" + s] as Node3D).rotation.x
		var k: float = -(parts["shin_" + s] as Node3D).rotation.x
		reach = maxf(reach, THIGH * cos(a) + SHIN * cos(k - a))
	return reach - THIGH - SHIN


func _limbs(leg_l: float, leg_r: float, knee_l: float, knee_r: float) -> void:
	_pose["leg_l"] = Vector3(leg_l, 0, 0.02)
	_pose["leg_r"] = Vector3(leg_r, 0, -0.02)
	_pose["shin_l"] = Vector3(-knee_l, 0, 0)
	_pose["shin_r"] = Vector3(-knee_r, 0, 0)


func _walk(run: float) -> void:
	var move := smoothstep(0.1, 1.0, speed)
	var s := sin(gait)
	var c := cos(gait)
	var amp := move * lerpf(0.42, 0.85, run)
	var knee := move * lerpf(0.6, 1.35, run)
	_limbs(s * amp + run * 0.1, -s * amp + run * 0.1, 0.05 + maxf(c, 0.0) * knee, 0.05 + maxf(-c, 0.0) * knee)
	var breath := sin(_time * 1.6)
	var idle := 1.0 - move
	_pose["hips"] = Vector3(0, s * 0.08 * move, c * 0.035 * move + sin(_time * 0.7) * 0.02 * idle)
	_pose["torso"] = Vector3(-0.02 - run * 0.24 - (0.12 if scared else 0.0) + breath * 0.012, -s * 0.14 * move, sin(_time * 0.7) * -0.02 * idle)
	_pose["head"] = Vector3(run * 0.16 + (0.05 if scared else 0.0), clampf(look, -1.1, 1.1) + sin(_time * 0.45) * 0.18 * idle, 0)
	if scared and move > 0.5:
		_pose["head"].y += maxf(sin(_time * 1.7) - 0.6, 0.0) * 1.8
	var swing := lerpf(0.4, 0.85, run) * move
	var elbow := lerpf(0.18, 1.45, run)
	_pose["arm_l"] = Vector3(0.04 - s * swing, 0, 0.07)
	_pose["arm_r"] = Vector3(0.04 + s * swing, 0, -0.07)
	_pose["forearm_l"] = Vector3(elbow + breath * 0.03, 0, 0)
	_pose["forearm_r"] = Vector3(elbow + breath * 0.03, 0, 0)
	if scared and move < 0.5:
		# De pie y asustado: las manos delante del pecho.
		_pose["arm_l"] = Vector3(0.75, 0, -0.25)
		_pose["arm_r"] = Vector3(0.7, 0, 0.25)
		_pose["forearm_l"] = Vector3(1.6, 0, 0)
		_pose["forearm_r"] = Vector3(1.7, 0, 0)


## En cuclillas, con los brazos sobre la cabeza y temblando.
func _cower_pose(k: float) -> void:
	var shiver := sin(_time * 27.0) * 0.014
	var goal := {
		"leg_l": Vector3(1.75, 0, 0.12), "leg_r": Vector3(1.45, 0, -0.12), "shin_l": Vector3(-2.2, 0, 0), "shin_r": Vector3(-2.3, 0, 0),
		"hips": Vector3.ZERO, "torso": Vector3(-0.62 + shiver, 0, shiver), "head": Vector3(-0.42, 0, shiver),
		"arm_l": Vector3(2.35, 0, 0.12), "arm_r": Vector3(2.3, 0, -0.12), "forearm_l": Vector3(1.75, 0, 0), "forearm_r": Vector3(1.85, 0, 0)}
	for j: String in JOINTS:
		_pose[j] = (_pose[j] as Vector3).lerp(goal[j], k)


## Se le doblan las rodillas y cae de espaldas o de bruces.
func _collapse(delta: float) -> void:
	_dead += delta
	var k := clampf(_dead / 0.85, 0.0, 1.0)
	var buckle := sin(clampf(k * 1.3, 0.0, 1.0) * PI) * 0.7
	_limbs(0.1 + buckle, 0.05 + buckle * 0.5, 0.2 + buckle * 1.8, 0.1 + buckle * 1.2)
	var s := 1.0 if _fall_back else -1.0
	_pose["hips"] = Vector3.ZERO
	_pose["torso"] = Vector3(0.0, 0.08, 0)
	_pose["head"] = Vector3(0, 0.6, 0)
	_pose["arm_l"] = Vector3(-0.1 if _fall_back else 2.1, 0, 0.8 if _fall_back else 0.4)
	_pose["arm_r"] = Vector3(-0.1 if _fall_back else 0.5, 0, -0.5)
	_pose["forearm_l"] = Vector3(0.4, 0, 0)
	_pose["forearm_r"] = Vector3(0.3, 0, 0)
	var g := 1.0 - exp(-14.0 * delta)
	for j: String in JOINTS:
		(parts[j] as Node3D).rotation = (parts[j] as Node3D).rotation.lerp(_pose[j], g)
	_root.rotation.x = PI * 0.5 * s * k * k
	_root.position.y = 0.12 * k * k + _foot_drop() * (1.0 - k)
