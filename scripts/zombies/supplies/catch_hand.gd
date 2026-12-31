class_name CatchHand
extends Node3D
## Atrapar al vuelo lo que lanza un compañero, visto en primera persona: la mano izquierda sale abierta, se cierra al llegar el
## objeto, cede un poco y se lo lleva. Es hija de la cámara y solo esconde el brazo izquierdo: el arma sigue en la derecha y no
## bloquea nada. El momento de cerrar es el mismo en que el anfitrión cambia el objeto de dueño.

const LEAD := 0.2                   # segundos que tarda la mano en salir
const AFTER := 0.4                  # y en llevárselo
const ITEM_SCALE := 0.62
const AT := Vector3(-0.13, -0.13, -0.56)       # la palma, vista desde la cámara
const REST := Vector3(-0.34, -0.55, -0.34)

var player: Player
var time := -1.0
var catches := 0
var _root: Node3D
var _open: MeshInstance3D
var _grip: MeshInstance3D
var _item: MeshInstance3D
var _caught := false


func setup(p: Player) -> void:
	player = p
	name = "catch_hand"
	visible = false
	set_process(false)


func is_working() -> bool:
	return time >= 0.0


## Dónde está la palma cuando llega el objeto.
func catch_point() -> Vector3:
	return player.camera.global_transform * (AT + Vector3(0, 0.05, -0.03))


## Lo acaban de lanzar: la mano sale para llegar a la vez que él.
func start(what: String) -> void:
	if _root == null:
		_build()
	_item.mesh = LootMesh.mesh(what)
	time = 0.0
	_caught = false
	_item.visible = false
	set_process(true)
	_pose()


## Al final no se lo ha quedado: la mano se retira vacía.
func drop() -> void:
	if _item:
		_item.visible = false
		_item.mesh = null


func stop() -> void:
	if not is_working():
		return
	time = -1.0
	visible = false
	player.arms.left.visible = true
	set_process(false)


func _process(delta: float) -> void:
	time += delta
	if player.health <= 0.0 or time >= SupplyConfig.THROW_TIME + AFTER:
		stop()
		return
	if not _caught and time >= SupplyConfig.THROW_TIME:
		_caught = true
		catches += 1
		_item.visible = _item.mesh != null
		Sfx.play("rifle_mag_in", 0.9, 0.0)
	_pose()


func _pose() -> void:
	var out := smoothstep(SupplyConfig.THROW_TIME - LEAD, SupplyConfig.THROW_TIME - 0.03, time)
	var after := clampf((time - SupplyConfig.THROW_TIME) / AFTER, 0.0, 1.0)
	var give := sin(minf(after * 2.6, 1.0) * PI) if _caught else 0.0      # el golpe al cerrarse la mano
	var away := smoothstep(0.38, 1.0, after)
	visible = out > 0.0
	player.arms.left.visible = not visible
	_open.visible = not _caught
	_grip.visible = _caught
	var raise := out * (1.0 - away)
	_root.position = REST.lerp(AT, raise) + Vector3(0.0, -0.02, 0.07) * give
	_root.rotation = Vector3(0.75 * raise - 0.12 * give, -0.35 * raise, -0.2)


func _build() -> void:
	var skin := ProtagonistMesh.worn_skin()
	var light := ProtagonistMesh.light_material()
	_root = Node3D.new()
	add_child(_root)
	ProtagonistMesh.instance(_root, "fp_arm_l", light, skin)
	_open = ProtagonistMesh.instance(_root, "fp_open_l", light, skin)
	_grip = ProtagonistMesh.instance(_root, "fp_grip_l", light, skin)
	_item = MeshInstance3D.new()
	_item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_item.scale = Vector3.ONE * ITEM_SCALE
	_item.position = Vector3(0.0, 0.02, -0.07)
	_item.rotation = Vector3(0.9, 0.0, 0.0)
	_root.add_child(_item)
