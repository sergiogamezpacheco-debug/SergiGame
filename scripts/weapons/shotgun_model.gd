class_name ShotgunModel
extends RifleModel
## Escopetas de un cañón en primera persona. La mano izquierda va en el guardamanos y lo mueve; el cierre
## acompaña y abre la ventana. Al recargar, la mano mete los cartuchos por debajo, uno a uno.

const PUMP_TRAVEL := 0.072
## Momento, dentro de cada cartucho, en que entra del todo.
const INSERT := 0.72

var pump := 0.0                   # 0 = delante, 1 = atrás (lo pone Escopeta)
var shell := -1.0                 # 0..1 dentro del cartucho que se mete, -1 si no se recarga
var _auto := false                # semiautomática: el cierre se mueve con cada disparo y no hay corredera
var _load := 0.0                  # 0..1: arma ladeada para recargar


func _setup() -> void:
	held = Vector3(-0.03, 0.0, 0.11)
	_flip = 0.13
	_calm = 0.5
	_auto = rifle == "m4"
	if _auto:
		_flip = 0.10
		_calm = 0.7
		_bolt_speed = 9.0


func _build_poses() -> void:
	(parts["cartucho"] as Node3D).visible = false      # solo se ve en la mano, al recargar
	var hold: Vector3 = _rest * (anchors["mano_izq"].position as Vector3)
	var port: Vector3 = _rest * (anchors["cargador"].position as Vector3)
	var arm := Vector3(-0.5, -0.62, 0.62)
	_poses = [
		_hand(hold + Vector3(-0.012, -0.036, 0.0), Vector3(-0.72, -0.50, 0.48), Vector3(-0.25, -1, -0.1)),
		_hand(port + Vector3(-0.012, -0.05, 0.05), arm, Vector3(-0.5, -1, 0.1)),        # cartucho en la boca
		_hand(port + Vector3(-0.012, -0.034, 0.012), arm, Vector3(-0.5, -1, 0.1)),      # empujado hasta el fondo
		_hand(port + Vector3(-0.13, -0.24, 0.13), arm, Vector3(-0.5, -1, 0.1)),         # a por el siguiente
	]


func _animate_action(_t: float, _empty: bool, _no_ammo: bool) -> void:
	_offset("cierre", Vector3(0, 0, BOLT_TRAVEL[rifle] * (smoothstep(0.0, 1.0, _bolt) if _auto else pump)))
	_offset("guardamanos", Vector3(0, 0, PUMP_TRAVEL * pump))


func tick(delta: float, progress: float, empty: bool, no_ammo: bool) -> void:
	_load = move_toward(_load, 1.0 if shell >= 0.0 else 0.0, delta * 6.0)
	super(delta, progress, empty, no_ammo)


func _animate_reload(_t: float, _length: float) -> void:
	var tilt := smoothstep(0.0, 1.0, _load)
	var push := maxf(0.0, 1.0 - absf(shell - INSERT) * 9.0) if shell >= 0.0 else 0.0
	hand_turn = Vector3(0.22 * tilt + 0.03 * push + 0.03 * pump, 0.14 * tilt, -0.62 * tilt - 0.05 * pump)
	hand_shift = held + Vector3(-0.03 * tilt, 0.055 * tilt + 0.008 * push, 0.02 * tilt + 0.012 * pump - 0.01 * push)
	var moved := body.transform * _rest.affine_inverse()
	var on_pump := moved * (_poses[0] as Transform3D).translated(_rest.basis * Vector3(0, 0, PUMP_TRAVEL * pump))
	var mesh: MeshInstance3D = parts["cartucho"]
	mesh.visible = shell >= 0.0 and shell < INSERT
	if _load <= 0.0:
		left_hand = on_pump
		return
	var s := maxf(shell, 0.0)
	var hand: Transform3D
	if s < 0.46:
		hand = (_poses[3] as Transform3D).interpolate_with(_poses[1], smoothstep(0.0, 0.46, s))
	elif s < INSERT:
		hand = (_poses[1] as Transform3D).interpolate_with(_poses[2], smoothstep(0.46, INSERT, s))
	else:
		hand = (_poses[2] as Transform3D).interpolate_with(_poses[3], smoothstep(INSERT + 0.04, 1.0, s))
	left_hand = on_pump.interpolate_with(moved * hand, tilt)
	# El cartucho va con la mano: en _poses[2] está en su sitio, dentro del arma.
	var from := _rest.affine_inverse() * (hand.origin - (_poses[2] as Transform3D).origin + _rest.origin)
	mesh.position = (_home["cartucho"] as Vector3) + from + Vector3(0, 0.012, 0) * smoothstep(0.5, INSERT, s)
