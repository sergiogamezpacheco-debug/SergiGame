class_name GestureHand
extends Node3D
## Gestos cortos de la mano izquierda, vistos en primera persona: recoger, soltar, empujar y dar la mano para reanimar. Como
## CatchHand, solo esconde el brazo izquierdo: el arma (o el objeto) sigue en la derecha y nada queda bloqueado.

signal revived(who: Node3D)                    # han pasado los segundos enteros
signal reviving(who: Node3D, on: bool)         # empieza o deja de darle la mano
signal pushed

const TIMES := {"pick": 0.42, "drop": 0.36, "push": 0.34}

var player: Player
var kind := ""
var time := 0.0
var patient: Node3D                # a quién se está reanimando
var gestures := 0
var _root: Node3D
var _open: MeshInstance3D
var _grip: MeshInstance3D
var _other: Node3D                 # la mano del compañero
var _item: MeshInstance3D


func setup(p: Player) -> void:
	player = p
	name = "gesture_hand"
	visible = false
	set_process(false)
	p.weapons.fired.connect(func(_i: int) -> void: stop_revive())
	p.weapons.weapon_changed.connect(func(_i: int) -> void: stop_revive())
	p.damaged.connect(func(_a: float, _from: Vector3) -> void: stop_revive())


func is_reviving() -> bool:
	return patient != null


## 0..1 de la reanimación en curso (-1 si no hay).
func progress() -> float:
	return clampf(time / ZombieRules.REVIVE_TIME, 0.0, 1.0) if is_reviving() else -1.0


## `what`: "pick", "drop" o "push". `mesh`: lo que se lleva en la mano.
func play(what: String, mesh: Mesh = null, scale_ := 0.5) -> void:
	if is_reviving():
		return
	_begin(what)
	_item.mesh = mesh
	_item.scale = Vector3.ONE * scale_
	if what == "push":
		pushed.emit()


func start_revive(who: Node3D) -> bool:
	if is_reviving() or player.health <= 0.0:
		return false
	_begin("revive")
	_item.mesh = null
	patient = who
	player.weapons.locked = true       # con la mano ocupada no se dispara; moverse sí
	reviving.emit(who, true)
	Sfx.play("rifle_selector", 0.7, -4.0)
	return true


func stop_revive() -> void:
	if is_reviving():
		_finish_revive(false)


func _finish_revive(done: bool) -> void:
	var who := patient
	patient = null
	if player.health > 0.0:
		player.weapons.locked = false
	_end()
	if done:
		Sfx.play("botiquin", 1.1, 0.0)
		revived.emit(who)
	reviving.emit(who, false)


func _begin(what: String) -> void:
	if _root == null:
		_build()
	kind = what
	time = 0.0
	gestures += 1
	visible = true
	set_process(true)
	_pose()


func _end() -> void:
	kind = ""
	visible = false
	player.arms.left.visible = true
	set_process(false)


func _process(delta: float) -> void:
	time += delta
	if is_reviving():
		if not is_instance_valid(patient) or not (patient as PlayerDown).down or (patient as PlayerDown).away or player.health <= 0.0 or _gap() > ZombieRules.REVIVE_RANGE + 0.8:
			stop_revive()
			return
		if time >= ZombieRules.REVIVE_TIME:
			_finish_revive(true)
			return
	elif time >= float(TIMES[kind]):
		_end()
		return
	_pose()


func _gap() -> float:
	var d := (patient as PlayerDown).player.global_position - player.global_position
	return Vector2(d.x, d.z).length() if absf(d.y) < 2.0 else INF


func _pose() -> void:
	player.arms.left.visible = false
	var closed := false
	var at := Vector3.ZERO
	var rot := Vector3.ZERO
	var rest := Vector3(-0.34, -0.55, -0.34)
	_other.visible = kind == "revive"
	_item.visible = _item.mesh != null
	match kind:
		"pick":
			var t := time / float(TIMES[kind])
			var out := sin(minf(t * 1.05, 1.0) * PI)
			closed = t > 0.45
			_item.visible = closed and _item.mesh != null
			at = rest.lerp(Vector3(-0.10, -0.26, -0.62), out)
			rot = Vector3(-0.5 * out, -0.3 * out, -0.15)
		"drop":
			var t := time / float(TIMES[kind])
			var out := sin(minf(t * 1.05, 1.0) * PI)
			closed = t < 0.4
			_item.visible = closed and _item.mesh != null
			at = rest.lerp(Vector3(-0.12, -0.2, -0.56), out)
			rot = Vector3(0.35 * out - t * 0.5, -0.2 * out, 0.1)
		"push":
			var t := time / float(TIMES[kind])
			var out := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.5, 1.0, t))
			at = rest.lerp(Vector3(-0.05, -0.10, -0.68), out)
			rot = Vector3(1.15 * out, -0.15, -0.1)       # la palma por delante
		"revive":
			# Sale la mano, agarra la del compañero y tira de él hacia arriba, con más fuerza al final.
			var k := time / ZombieRules.REVIVE_TIME
			var out := smoothstep(0.0, 0.1, k)
			closed = k > 0.12
			var pull := smoothstep(0.15, 1.0, k)
			var strain := sin(time * 7.0) * 0.006 * pull
			at = rest.lerp(Vector3(-0.07, -0.21 + pull * 0.12 + strain, -0.60 + pull * 0.09), out)
			rot = Vector3(-0.35 + 0.45 * pull, -0.35, -0.5)
			var meet := smoothstep(0.04, 0.12, k)
			_other.transform = Transform3D(Basis.from_euler(Vector3(-0.15 + 0.35 * pull, PI - 0.35, 0.5)), at + Vector3(0.015, -0.035 - (1.0 - meet) * 0.3, -0.115))
	_open.visible = not closed
	_grip.visible = closed
	_root.position = at
	_root.rotation = rot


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
	_item.position = Vector3(0.0, -0.02, -0.09)
	_root.add_child(_item)
	_other = Node3D.new()
	add_child(_other)
	ProtagonistMesh.instance(_other, "fp_arm_l", light, "")
	ProtagonistMesh.instance(_other, "fp_grip_l", light, "")
