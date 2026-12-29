class_name MedkitHands
extends Node3D
## Usar un botiquín, visto en primera persona: el antebrazo izquierdo se cruza delante y la mano derecha le clava un
## inyector. Es hija de la cámara y mientras tanto esconde los brazos normales. No bloquea nada: se puede andar y saltar, y
## disparar o cambiar de arma lo corta. Si se corta antes de que haga efecto, el botiquín no se gasta.

signal healed(amount: float)
signal finished(done: bool)

const REACH := 0.46

static var _injector: ArrayMesh

var player: Player
var others: Array[Callable] = []      # otras cosas que ocupan las manos (el martillo)
var time := -1.0
var _done := false
var _right: Node3D
var _left: Node3D


func setup(p: Player) -> void:
	player = p
	visible = false
	set_process(false)
	p.weapons.fired.connect(func(_i: int) -> void: stop())
	p.weapons.weapon_changed.connect(func(_i: int) -> void: stop())


func is_working() -> bool:
	return time >= 0.0


## Lleva alguno, le falta vida, está en pie y tiene las manos libres.
func can_use() -> bool:
	var kit := FieldKit.of(player)
	return kit != null and kit.medkits > 0 and not is_working() and player.health > 0.0 and player.health < player.health_max \
		and not others.any(func(c: Callable) -> bool: return c.call())


func start() -> bool:
	if not can_use():
		return false
	if _right == null:
		_build()
	time = 0.0
	_done = false
	visible = true
	player.arms.visible = false
	set_process(true)
	Sfx.play("botiquin_abre", 1.0, 0.0)
	_pose()
	return true


func stop() -> void:
	if is_working():
		_end()


func _end() -> void:
	time = -1.0
	visible = false
	player.arms.visible = true
	player.arms.swap_timer = FirstPersonArms.SWAP_TIME * 0.5
	set_process(false)
	finished.emit(_done)


func _process(delta: float) -> void:
	if player.health <= 0.0:
		stop()
		return
	time += delta
	if not _done and time >= SupplyConfig.MEDKIT_TIME * SupplyConfig.MEDKIT_AT:
		_apply()
	_pose()
	if time >= SupplyConfig.MEDKIT_TIME:
		_end()


func _apply() -> void:
	if not FieldKit.of(player).spend_medkit():
		stop()
		return
	_done = true
	var before := player.health
	player.health = minf(player.health + SupplyConfig.MEDKIT_HEAL, player.health_max)
	Sfx.play("botiquin", 1.0, 2.0)
	healed.emit(player.health - before)


# ------------------------------------------------------------------ postura

func _pose() -> void:
	var t := time / SupplyConfig.MEDKIT_TIME
	var hit := SupplyConfig.MEDKIT_AT
	var out := 1.0 - smoothstep(0.0, 0.2, t) + smoothstep(0.84, 1.0, t)
	# El antebrazo cruza de abajo a la izquierda hacia el centro, con la palma hacia dentro.
	var arm := Basis.from_euler(Vector3(0.12, -0.95, 0.25))
	var wrist := Vector3(0.075, -0.115 - out * 0.34, -REACH)
	_left.transform = Transform3D(arm, wrist)
	# La derecha apunta desde arriba, baja de golpe, aguanta mientras entra y se aparta.
	var stab := smoothstep(hit - 0.09, hit - 0.01, t)
	var off := smoothstep(0.80, 0.9, t)
	var up := lerpf(0.13, 0.0, stab) + off * 0.12 + 0.012 * sin(time * 9.0) * (1.0 - stab)
	var spot := wrist + arm * Vector3(-0.004, 0.026, 0.14)
	var turn := Basis.from_euler(Vector3(0.62, 0.75, 0.0)) * Basis(Vector3.BACK, -PI * 0.5)
	_right.transform = Transform3D(turn, spot + Vector3(off * 0.1, up - out * 0.1, 0.0) - turn * Vector3(0.108, -0.012, -0.062))
	player.arms.visible = false


func _build() -> void:
	var skin := ProtagonistMesh.worn_skin()
	var light := ProtagonistMesh.light_material()
	_right = Node3D.new()
	add_child(_right)
	ProtagonistMesh.instance(_right, "fp_arm_r", light, skin)
	ProtagonistMesh.instance(_right, "fp_grip_r", light, skin)
	var tube := MeshInstance3D.new()
	tube.mesh = _injector_mesh()
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(tube)
	_left = Node3D.new()
	add_child(_left)
	ProtagonistMesh.instance(_left, "fp_arm_l", light, skin)
	ProtagonistMesh.instance(_left, "fp_open_l", light, skin)


## Inyector: cuerpo blanco torneado con anillo rojo, ventana del líquido, botón arriba y boquilla abajo (+X).
static func _injector_mesh() -> ArrayMesh:
	if _injector:
		return _injector
	var at := Transform3D(Basis(), Vector3(0, -0.012, -0.062))
	_injector = ArrayMesh.new()
	for part: Array in [
			[LootMesh.mat("white", Color(0.86, 0.87, 0.84), 0.0, 0.45), [[0.078, 0.0], [0.077, 0.013], [0.03, 0.0165], [-0.06, 0.0165], [-0.066, 0.012], [-0.067, 0.0]]],
			[LootMesh.mat("red", Color(0.82, 0.08, 0.07), 0.0, 0.5, 0.25), [[0.066, 0.0], [0.065, 0.0162], [0.052, 0.0170], [0.051, 0.0]]],
			[LootMesh.mat("red", Color(0.82, 0.08, 0.07), 0.0, 0.5, 0.25), [[-0.066, 0.0], [-0.0665, 0.0095], [-0.088, 0.0095], [-0.092, 0.0]]],
			[LootMesh.mat("serum", Color(0.45, 0.95, 0.75), 0.0, 0.2, 0.9), [[0.046, 0.0], [0.045, 0.0172], [0.034, 0.0174], [0.033, 0.0]]],
			[LootMesh.mat("steel", Color(0.62, 0.64, 0.66), 0.8, 0.3), [[0.108, 0.0], [0.107, 0.0045], [0.092, 0.0055], [0.090, 0.0095], [0.077, 0.0105], [0.076, 0.0]]]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		HammerHands._lathe(st, part[1], at, Vector2.ONE)
		st.commit(_injector)
		_injector.surface_set_material(_injector.get_surface_count() - 1, part[0])
	return _injector
