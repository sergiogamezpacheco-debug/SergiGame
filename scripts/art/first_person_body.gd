class_name FirstPersonBody
extends Node3D
## Tus piernas y tu tronco vistos desde dentro (el mismo modelo del menú, sin cabeza ni brazos).
## Solo visual: sigue lo que ya está haciendo el jugador y nunca frena una acción.
##
## Va un poco por detrás de la cámara: mirando al frente no tapa nada; se ve al bajar la vista, y al
## deslizar la pierna estirada asoma por delante.

const BACK := 0.26           # metros por detrás de la cámara
const BACK_SLIDE := 0.1
const LAND_SPEED := 9.0      # caída (m/s) a partir de la cual se encaja el golpe en cuclillas
const LAND_SHOW := 0.22
const FLIPLESS_TUCK := 0.3   # doble salto: encoge las piernas (sin voltereta, que marearía)

var player: Player
var model: ProtagonistModel
var _yaw := 0.0
var _land := 0.0
var _tuck := 0.0
var _was_floor := true
var _fall_speed := 0.0
var _back := BACK


func setup(p: Player) -> void:
	player = p
	model = ProtagonistModel.new()
	model.first_person = true
	model.skin = ProtagonistMesh.worn_skin()
	add_child(model)
	player.jumped.connect(func(n: int) -> void: _tuck = FLIPLESS_TUCK if n >= 2 else 0.0)


func _process(delta: float) -> void:
	if player == null:
		return
	var v := player.velocity
	var local := player.global_transform.basis.inverse() * v
	var flat := Vector2(local.x, -local.z)       # x = derecha, y = delante
	var speed := flat.length()
	var on_floor := player.is_on_floor()
	if on_floor and not _was_floor and _fall_speed > LAND_SPEED:
		_land = LAND_SHOW
	_was_floor = on_floor
	_fall_speed = -v.y
	_land = maxf(_land - delta, 0.0)
	_tuck = maxf(_tuck - delta, 0.0)

	var turn := 0.0
	var pose := "idle"
	model.stride_scale = 1.0
	if player.is_sliding:
		pose = "slide"
		turn = _facing(player.slide_dir)
	elif player.is_wall_running:
		pose = "wallrun"
		model.wall_side = -1.0 if player.wall_normal.dot(player.global_transform.basis.x) > 0.0 else 1.0
		model.stride_speed = clampf(speed / 5.5, 1.8, 3.2)
	elif absf(player.dodge_lean) > 0.3:
		pose = "dodge"
		model.dodge_side = signf(player.dodge_lean)
	elif not on_floor and player.time_since_floor > 0.06:
		pose = "jump" if v.y > 1.0 or _tuck > 0.0 else "fall"
	elif player.is_crouching:
		pose = "crouch"
		model.stride_speed = clampf(speed / 4.0, 0.0, 1.6)
	elif speed > 0.6:
		pose = "run"
		# Las piernas giran hacia donde se avanza; hacia atrás, el paso va al revés.
		var back := flat.y < -0.1
		turn = clampf(-atan2(flat.x, absf(flat.y)), -0.9, 0.9) * (-1.0 if back else 1.0)
		model.stride_scale = clampf(speed / player.move_speed(), 0.4, 1.0)
		model.stride_speed = clampf(speed / 5.5, 1.0, 3.2) * (-1.0 if back else 1.0)
	elif _land > 0.0:
		pose = "land"
	if pose != model.pose:
		model.set_pose(pose)
	_yaw = lerp_angle(_yaw, turn, minf(delta * 12.0, 1.0))
	model.rotation.y = _yaw
	_back = lerpf(_back, BACK_SLIDE if player.is_sliding else BACK, minf(delta * 12.0, 1.0))
	model.position.z = _back
	model.heat = player.arms.heat if player.arms else 0.0
	model.advance(delta)


## Giro para mirar en una dirección del mundo, limitado para que las piernas no salgan por detrás.
func _facing(dir: Vector3) -> float:
	var l := player.global_transform.basis.inverse() * dir
	return clampf(atan2(-l.x, -l.z), -1.0, 1.0)
