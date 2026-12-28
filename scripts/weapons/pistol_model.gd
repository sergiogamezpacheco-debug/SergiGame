class_name PistolModel
extends RifleModel
## Pistolas en primera persona, a dos manos: la izquierda abraza la empuñadura. La corredera y el martillo
## se mueven con cada disparo; al vaciarse, la corredera se queda atrás hasta montar el cargador nuevo.

## Eje del martillo de la pistola pesada, en coordenadas del modelo. Las demás traen "ancla_martillo"; la Echelon no
## tiene martillo a la vista: esa pieza es la tapa de atrás de la corredera.
const HAMMER := Vector3(0, 0.042, 0.034)


func _setup() -> void:
	held = Vector3(-0.06, 0.042, -0.03)
	_big = 1.16
	_flip = 0.30
	_calm = 0.62
	_bolt_speed = 9.0
	_rock = 0.0
	if rifle != "pistola":      # las de 9 mm son más pequeñas (se acercan un poco para que se vean) y pegan menos
		_big = 1.36
		_flip = 0.16
		_calm = 0.85
		_bolt_speed = 14.0


func _build_poses() -> void:
	var hold: Vector3 = _rest * (anchors["mano_izq"].position as Vector3)
	var mag: Vector3 = _rest * (anchors["cargador"].position as Vector3)
	var slide: Vector3 = _rest * Vector3(-0.02, 0.03, -0.02)
	var arm := Vector3(-0.62, -0.42, 0.66)
	_poses = [
		_hand(hold + Vector3(-0.042, 0.008, -0.012), arm, Vector3(-0.85, -0.35, -0.5)),
		_hand(mag + Vector3(-0.02, -0.045, 0.0), Vector3(-0.5, -0.6, 0.62), Vector3(-0.4, -1, -0.1)),
		_hand(mag + Vector3(-0.13, -0.27, 0.08), Vector3(-0.5, -0.6, 0.62), Vector3(-0.4, -1, -0.1)),
		_hand(slide + Vector3(-0.05, 0.0, 0.0), arm, Vector3(-1, 0.1, -0.2)),
		_hand(slide + Vector3(-0.036, -0.004, 0.0), arm, Vector3(-1, 0.1, -0.2)),
	]


## Primero recto por dentro de la empuñadura y después hacia abajo y a la izquierda, con la mano.
func _mag_path(out: float) -> Vector3:
	return Vector3(0, -0.12, 0.028) * minf(out * 2.2, 1.0) + Vector3(-0.11, -0.12, 0.052) * smoothstep(0.35, 1.0, out)


func _animate_action(t: float, empty: bool, no_ammo: bool) -> void:
	super(t, empty, no_ammo)
	if parts.has("mira"):       # el alza va en la corredera
		_offset("mira", (parts["cierre"] as Node3D).position - (_home["cierre"] as Vector3))
	if rifle == "echelon":
		_offset("martillo", (parts["cierre"] as Node3D).position - (_home["cierre"] as Vector3))
		return
	var axis: Vector3 = (anchors["martillo"] as Node3D).position if anchors.has("martillo") else HAMMER
	# El martillo cae con el disparo y la corredera lo vuelve a montar.
	var turn := Basis(Vector3.RIGHT, -0.7 * smoothstep(0.75, 1.0, _bolt))
	(parts["martillo"] as Node3D).transform = Transform3D(turn, (_home["martillo"] as Vector3) + axis - turn * axis)
