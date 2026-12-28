class_name BreakModel
extends RifleModel
## Escopeta recortada en primera persona. Al recargar, los cañones basculan sobre su eje, saltan los cartuchos
## gastados y la mano izquierda mete dos nuevos antes de cerrar de un golpe.

## Momentos de la recarga (0..1).
const OPEN := 0.14
const IN := 0.66
const CLOSE := 0.80
const ANGLE := 0.62               # radianes que se abre
## Piezas que basculan.
const BARRELS := ["canon", "guardamanos", "cartucho", "mira"]

var _swing := 0.0


func _setup() -> void:
	held = Vector3(-0.03, 0.01, 0.04)
	_flip = 0.26
	_calm = 0.45


func _build_poses() -> void:
	var hold: Vector3 = _rest * (anchors["mano_izq"].position as Vector3)
	var breech: Vector3 = _rest * (anchors["cargador"].position as Vector3)
	var arm := Vector3(-0.62, -0.42, 0.62)
	_poses = [
		_hand(hold + Vector3(-0.012, -0.034, 0.0), Vector3(-0.72, -0.50, 0.48), Vector3(-0.25, -1, -0.1)),
		_hand(breech + Vector3(-0.035, 0.075, 0.075), arm, Vector3(-0.6, 0.8, 0.3)),      # cartuchos en la recámara
		_hand(breech + Vector3(-0.030, 0.052, 0.040), arm, Vector3(-0.6, 0.8, 0.3)),      # empujados hasta el fondo
		_hand(breech + Vector3(-0.17, -0.24, 0.13), arm, Vector3(-0.6, 0.5, 0.3)),        # a por otros dos
	]


func _animate_action(_t: float, _empty: bool, _no_ammo: bool) -> void:
	# Los martillos caen con el disparo y se montan solos.
	var axis := Vector3(0, 0.044, 0)
	var turn := Basis(Vector3.RIGHT, -0.75 * smoothstep(0.5, 1.0, _bolt))
	(parts["martillo"] as Node3D).transform = Transform3D(turn, (_home["martillo"] as Vector3) + axis - turn * axis)


func _animate_reload(t: float, length: float) -> void:
	var p := t / length if t >= 0.0 else -1.0
	var tilt := smoothstep(0.0, OPEN, p) * (1.0 - smoothstep(CLOSE + 0.06, 1.0, p)) if p >= 0.0 else 0.0
	_swing = smoothstep(OPEN - 0.04, OPEN + 0.08, p) * (1.0 - smoothstep(CLOSE, CLOSE + 0.06, p)) if p >= 0.0 else 0.0
	var hit := maxf(0.0, 1.0 - absf(p - CLOSE - 0.07) * 18.0) if p >= 0.0 else 0.0
	hand_turn = Vector3(0.24 * tilt + 0.09 * hit, 0.22 * tilt, -0.30 * tilt)
	hand_shift = held + Vector3(-0.045 * tilt, 0.035 * tilt + 0.016 * hit, 0.0)
	var pivot := (anchors["eje"] as Node3D).position
	var open := Transform3D(Basis(Vector3.RIGHT, -ANGLE * _swing), Vector3.ZERO)
	open.origin = pivot - open.basis * pivot
	for part: String in BARRELS:
		(parts[part] as Node3D).transform = open * Transform3D(Basis(), _home[part])
	var shells := parts["cartucho"] as MeshInstance3D
	var moved := body.transform * _rest.affine_inverse()
	var on_barrel := body.transform * open * _rest.affine_inverse() * (_poses[0] as Transform3D)
	if p < 0.0:
		shells.visible = true
		left_hand = on_barrel
		return
	# Los gastados salen al abrir; los nuevos entran con la mano.
	var enter := smoothstep(0.42, IN, p)
	shells.visible = p < OPEN + 0.06 or p > 0.36
	if p > 0.36:
		shells.transform = open * Transform3D(Basis(), (_home["cartucho"] as Vector3) + Vector3(-0.02, 0.012, 0.09) * (1.0 - enter))
	var keys := [[0.0, on_barrel], [OPEN + 0.06, on_barrel], [0.36, moved * (_poses[3] as Transform3D)], [0.54, moved * (_poses[1] as Transform3D)], [IN, moved * (_poses[2] as Transform3D)], [CLOSE, on_barrel], [1.01, on_barrel]]
	left_hand = on_barrel
	for i in keys.size() - 1:
		if p >= keys[i][0] and p < keys[i + 1][0]:
			left_hand = (keys[i][1] as Transform3D).interpolate_with(keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], p))
			break
