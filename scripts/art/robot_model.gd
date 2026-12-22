class_name RobotModel
extends Node3D
## Personaje robot (robot.fbx de Sergio, esqueleto de Mixamo). El archivo no trae animaciones,
## así que las poses se hacen por código girando los huesos: idle, run, jump, fall, slide, wallrun.
## Mide ~1,8 m y mira hacia -Z, como el resto de modelos del juego.
## En el mapa de entrenamiento se exhibe en un pedestal (showcase = true) recorriendo las poses.

const SCENE := "res://assets/models/robot/robot.fbx"
const TEXTURE := "res://assets/models/robot/Robot_Base_color.png"
const LIGHTS := "res://assets/models/robot/robot_luces.png"
const POSES := ["idle", "run", "jump", "fall", "slide", "wallrun"]
const HEIGHT := 1.8
const FBX_HEIGHT := 9.9     # altura del modelo en las unidades del FBX
const FOOT_Y := 0.52        # altura del tobillo
const BLEND := 10.0         # rapidez con la que se pasa de una pose a otra

## Huesos animados: [hueso, hueso hijo]. Las extremidades se enderezan primero hacia abajo
## (el modelo viene con los brazos y piernas abiertos) y después se les aplica el giro de la pose.
const LIMBS := {
	"arm_l": ["LeftArm", "LeftForeArm"], "arm_r": ["RightArm", "RightForeArm"],
	"fore_l": ["LeftForeArm", "LeftHand"], "fore_r": ["RightForeArm", "RightHand"],
	"leg_l": ["LeftUpLeg", "LeftLeg"], "leg_r": ["RightUpLeg", "RightLeg"],
	"shin_l": ["LeftLeg", "LeftFoot"], "shin_r": ["RightLeg", "RightFoot"],
	"foot_l": ["LeftFoot", ""], "foot_r": ["RightFoot", ""],
	"spine": ["Spine", ""], "head": ["Head", ""],
}
const PARENT := {"fore_l": "arm_l", "fore_r": "arm_r", "shin_l": "leg_l", "shin_r": "leg_r", "foot_l": "shin_l", "foot_r": "shin_r"}

static var _material: StandardMaterial3D

var showcase := false
var pose := "idle"
var skeleton: Skeleton3D
var _t := 0.0
var _bones := {}        # nombre -> índice del hueso
var _straight := {}     # nombre -> giro (ejes del modelo) que endereza la extremidad
var _current := {}      # nombre -> giro actual
var _hips := 0
var _hips_y := 0.0      # descenso actual de la cadera
var _lean := Quaternion.IDENTITY


## Material compartido por el modelo completo y los brazos en primera persona.
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = load(TEXTURE)
		_material.metallic = 0.35
		_material.roughness = 0.5
		_material.emission_enabled = true
		_material.emission_texture = load(LIGHTS)
		_material.emission_energy_multiplier = 1.6
	return _material


func _ready() -> void:
	var body := (load(SCENE) as PackedScene).instantiate() as Node3D
	body.scale = Vector3.ONE * HEIGHT / FBX_HEIGHT
	body.rotation.y = PI   # el FBX mira hacia +Z
	add_child(body)
	skeleton = body.find_child("Skeleton3D", true, false)
	(body.find_child("Robot", true, false) as MeshInstance3D).material_override = material()
	# Las pegatinas necesitan su dibujo en la textura original; sin ella serían placas lisas.
	(body.find_child("Stickers", true, false) as MeshInstance3D).visible = false
	_hips = _bone("Hips")
	for key: String in LIMBS:
		var b := _bone(LIMBS[key][0])
		_bones[key] = b
		_straight[key] = Quaternion.IDENTITY
		_current[key] = Quaternion.IDENTITY
		if LIMBS[key][1] != "":
			var dir := skeleton.get_bone_global_rest(_bone(LIMBS[key][1])).origin - skeleton.get_bone_global_rest(b).origin
			_straight[key] = Quaternion(dir.normalized(), Vector3.DOWN)
	_apply(1.0)


func _bone(n: String) -> int:
	return skeleton.find_bone("mixamorig_" + n)


func set_pose(p: String) -> void:
	pose = p


## Giros de cada articulación (x: + hacia delante, z: + hacia la derecha del robot), la
## inclinación del cuerpo y si los pies deben quedar apoyados en el suelo.
func _targets() -> Dictionary:
	var s := sin(_t * TAU * 1.6)
	var c := cos(_t * TAU * 1.6)
	match pose:
		"run":
			return _joints([0.8 * -s, 0.8 * s], [0.12, 0.12], [1.3, 1.3], [0.85 * s + 0.15, -0.85 * s + 0.15],
				[-0.35 - 1.1 * maxf(c, 0.0), -0.35 - 1.1 * maxf(-c, 0.0)], Vector3(-0.22, 0, 0), true)
		"jump":
			return _joints([0.5, 0.9], [0.5, 0.4], [0.9, 1.1], [1.2, 0.1], [-1.5, -0.5], Vector3(-0.1, 0, 0), false)
		"fall":
			return _joints([0.3, 0.3], [1.1, 1.1], [0.6, 0.6], [0.5, 0.1], [-0.8, -0.5], Vector3(0.05, 0, 0), false)
		"slide":
			return _joints([-0.7, 0.9], [0.5, 0.2], [0.2, 1.0], [1.15, 1.35], [-0.15, -1.75], Vector3(0.55, 0, 0), true)
		"wallrun":
			return _joints([0.7 * -s, 0.7 * s], [1.3, 0.2], [0.4, 1.2], [0.8 * s + 0.2, -0.8 * s + 0.2],
				[-0.4 - maxf(c, 0.0), -0.4 - maxf(-c, 0.0)], Vector3(-0.15, 0, -0.3), true)
	var breath := sin(_t * 1.8) * 0.025
	return _joints([0.05 + breath, 0.05 + breath], [0.22, 0.22], [0.35, 0.35], [0.1, 0.1], [-0.2, -0.2], Vector3(breath, 0, 0), true)


## Cada par es [izquierda, derecha].
func _joints(arm: Array, out: Array, fore: Array, leg: Array, shin: Array, lean: Vector3, grounded: bool) -> Dictionary:
	return {
		"arm_l": Vector3(arm[0], 0, -out[0]), "arm_r": Vector3(arm[1], 0, out[1]),
		"fore_l": Vector3(fore[0], 0, 0), "fore_r": Vector3(fore[1], 0, 0),
		"leg_l": Vector3(leg[0], 0, -0.08), "leg_r": Vector3(leg[1], 0, 0.08),
		"shin_l": Vector3(shin[0], 0, 0), "shin_r": Vector3(shin[1], 0, 0),
		# El pie compensa el giro de la pierna para quedar casi paralelo al suelo.
		"foot_l": Vector3(-(leg[0] + shin[0]) * 0.7, 0, 0), "foot_r": Vector3(-(leg[1] + shin[1]) * 0.7, 0, 0),
		"spine": lean * 0.6, "head": Vector3(-lean.x * 0.7, 0, -lean.z * 0.7),
		"lean": lean * 0.4, "grounded": grounded,
	}


## Pasa un giro de los ejes del juego (delante = -Z) a los del FBX (delante = +Z).
static func _to_fbx(e: Vector3) -> Quaternion:
	return Quaternion.from_euler(Vector3(-e.x, e.y, -e.z))


func _apply(k: float) -> void:
	var target := _targets()
	_lean = _lean.slerp(_to_fbx(target["lean"]), k)
	for key: String in LIMBS:
		_current[key] = (_current[key] as Quaternion).slerp(_to_fbx(target[key]), k)
	_rotate_bone(_hips, _lean)
	for key: String in LIMBS:
		# El giro del hijo se expresa respecto al padre ya enderezado.
		var up: Quaternion = _straight[PARENT[key]] if PARENT.has(key) else Quaternion.IDENTITY
		_rotate_bone(_bones[key], up.inverse() * (_current[key] as Quaternion) * (_straight[key] as Quaternion))
	# La cadera baja lo justo para que el pie más bajo toque el suelo.
	var rest := skeleton.get_bone_rest(_hips).origin
	var drop := 0.0
	if target["grounded"]:
		skeleton.set_bone_pose_position(_hips, rest)
		var low := INF
		for foot in ["foot_l", "foot_r"]:
			low = minf(low, skeleton.get_bone_global_pose(_bones[foot]).origin.y)
		drop = low - FOOT_Y
	_hips_y = lerpf(_hips_y, drop, k)
	skeleton.set_bone_pose_position(_hips, rest - Vector3(0, _hips_y, 0))


## Gira un hueso con un giro dado en los ejes del modelo (no en los del hueso, que cambian en cada uno).
func _rotate_bone(b: int, q: Quaternion) -> void:
	var parent := skeleton.get_bone_parent(b)
	var pr := skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	skeleton.set_bone_pose_rotation(b, pr.inverse() * q * pr * skeleton.get_bone_rest(b).basis.get_rotation_quaternion())


func _process(delta: float) -> void:
	_t += delta
	if showcase:
		pose = POSES[int(_t / 2.0) % POSES.size()]
		rotation.y += delta * 0.3
	_apply(minf(delta * BLEND, 1.0))
