class_name NetMotion
extends RefCounted
## Movimiento de algo que lleva otro móvil: entre un dato y el siguiente va de uno a otro sin saltos, un paso por detrás.

const JUMP := 7.0                   # más lejos que esto no se desliza: aparece allí

var pos := Vector3.ZERO
var yaw := 0.0
var speed := 0.0                    # m/s que lleva en pantalla
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _ya := 0.0
var _yb := 0.0
var _t := 1.0
var _gap := 0.07                    # segundos entre datos, medidos
var _since := 0.0
var _new := true


func push(p: Vector3, y: float) -> void:
	if _new or pos.distance_to(p) > JUMP:
		pos = p
		yaw = y
		_new = false
	else:
		_gap = lerpf(_gap, clampf(_since, 0.03, 0.3), 0.15)
	_since = 0.0
	_a = pos
	_ya = yaw
	_b = p
	_yb = y
	_t = 0.0


func step(delta: float) -> void:
	_since += delta
	_t = minf(_t + delta / (_gap * 1.15), 1.0)
	var was := pos
	pos = _a.lerp(_b, _t)
	yaw = lerp_angle(_ya, _yb, _t)
	speed = lerpf(speed, Vector2(pos.x - was.x, pos.z - was.z).length() / maxf(delta, 0.001), 1.0 - exp(-14.0 * delta))
