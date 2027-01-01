class_name VectorModel
extends RifleModel
## KRISS Vector en primera persona. El mecanismo baja por dentro del cuerpo, así que el arma da golpecitos hacia atrás y
## casi no levanta el cañón. La palanca de montar va delante, a la izquierda: la mano tira de ella al recargar en vacío.
## Además tiene inspección: enseña el lado izquierdo, tira de la palanca para comprobar la recámara y enseña el derecho.

const PULL := 0.036               # recorrido de la palanca
const INSPECT_TIME := 3.6

var _look := -1.0                 # avance de la inspección (0..1); < 0 = no se está mirando
var _pull := 0.0                  # palanca: 0 = delante, 1 = atrás


func _setup() -> void:
	_flip = 0.014
	_calm = 1.5
	_bolt_speed = 24.0            # a 16 disparos por segundo el cierre tiene que volver antes del siguiente
	_rock = 0.0


func _build_poses() -> void:
	super()
	var handle: Vector3 = _rest * (anchors["palanca"].position as Vector3)
	_poses[3] = _hand(handle + Vector3(-0.030, -0.012, 0.012), Vector3(-0.62, -0.42, 0.66), Vector3(-0.9, 0.25, -0.35))
	_poses[4] = (_poses[3] as Transform3D).translated(Vector3(0, 0, PULL))


## Sale recto por el brocal, que va inclinado hacia atrás, y luego se aparta con la mano.
func _mag_path(out: float) -> Vector3:
	return Vector3(0, -0.13, 0.042) * minf(out * 2.2, 1.0) + Vector3(-0.115, -0.13, 0.07) * smoothstep(0.35, 1.0, out)


func _animate_action(t: float, empty: bool, no_ammo: bool) -> void:
	super(t, empty, no_ammo)
	_pull = 0.0
	if t >= 0.0 and empty:
		_pull = smoothstep(RACK, RACK + 0.08, t) * (1.0 - smoothstep(RACK + 0.12, RACK + 0.15, t))
		_offset("cierre", Vector3(0, 0, BOLT_TRAVEL[rifle] * (1.0 - smoothstep(RACK + 0.12, RACK + 0.15, t))))
	_offset("palanca", Vector3(0, 0, PULL * _pull))


# ------------------------------------------------------------------ inspección

func inspect() -> bool:
	if _look >= 0.0:
		return false
	_look = 0.0
	_heard = 0
	return true


func stop_inspecting() -> void:
	_look = -1.0


func inspecting() -> bool:
	return _look >= 0.0


func shoot(flash_size: float, push: float) -> void:
	stop_inspecting()
	super(flash_size, push)


## Posturas de la mano derecha: [momento, giro, desplazamiento].
const LOOK := [
	[0.00, Vector3.ZERO, Vector3.ZERO],
	[0.13, Vector3(0.12, 0.80, -0.30), Vector3(-0.10, 0.075, -0.05)],       # lado izquierdo
	[0.34, Vector3(0.14, 0.90, -0.36), Vector3(-0.10, 0.085, -0.05)],
	[0.44, Vector3(0.20, 0.62, -0.22), Vector3(-0.09, 0.085, -0.05)],       # monta
	[0.60, Vector3(0.24, 0.58, -0.26), Vector3(-0.09, 0.085, -0.05)],
	[0.72, Vector3(0.10, -0.95, 0.22), Vector3(-0.07, 0.085, -0.10)],       # lado derecho
	[0.88, Vector3(0.16, -1.05, 0.30), Vector3(-0.07, 0.095, -0.10)],
	[1.00, Vector3.ZERO, Vector3.ZERO],
]
var _heard := 0


func tick(delta: float, progress: float, empty: bool, no_ammo: bool) -> void:
	super(delta, progress, empty, no_ammo)
	if _look < 0.0:
		return
	_look += delta / INSPECT_TIME
	if _look >= 1.0 or progress >= 0.0:
		stop_inspecting()
		return
	for i in LOOK.size() - 1:
		if _look < LOOK[i + 1][0]:
			var k := smoothstep(LOOK[i][0], LOOK[i + 1][0], _look)
			hand_turn = (LOOK[i][1] as Vector3).lerp(LOOK[i + 1][1], k)
			hand_shift = held + (LOOK[i][2] as Vector3).lerp(LOOK[i + 1][2], k)
			break
	# La mano izquierda va a la palanca, abre el cierre a medias y lo suelta.
	var near := smoothstep(0.38, 0.46, _look) * (1.0 - smoothstep(0.60, 0.68, _look))
	var back := smoothstep(0.47, 0.51, _look) * (1.0 - smoothstep(0.57, 0.585, _look))
	_pull = back * 0.85
	_offset("palanca", Vector3(0, 0, PULL * _pull))
	if not no_ammo:
		_offset("cierre", Vector3(0, 0, BOLT_TRAVEL[rifle] * _pull))
	var hand := (_poses[3] as Transform3D).translated(Vector3(0, 0, PULL * _pull))
	left_hand = left_hand.interpolate_with(body.transform * _rest.affine_inverse() * hand, near)
	if _heard == 0 and _look > 0.47:
		_heard = 1
		Sfx.play("vector_bolt", 1.0, -9.0)
