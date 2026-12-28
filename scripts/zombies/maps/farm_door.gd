class_name FarmDoor
extends StaticBody3D
## Puerta de dos hojas. Se abre sola hacia el otro lado cuando se acerca el jugador y se cierra cuando se
## aleja. Los zombis tienen que empujarla (force_open). Al abrirse deja de estorbar en el acto, para no frenar a quien pasa corriendo.

const OPEN_AT := 3.4
const CLOSE_AT := 4.6
const SPEED := 9.0
const ANGLE := deg_to_rad(100.0)

signal blocked_changed

var is_open := false
## Con tablones (Barricade): se cierra y nadie la abre, pero los zombis pueden echar abajo los tablones.
var barred := false:
	set(v):
		barred = v
		if v and is_open:
			_held = 0.0
			set_open(false)
## Atrancada del todo: ni se abre ni se puede romper.
var blocked := false:
	set(v):
		blocked = v
		if v and is_open:
			set_open(false)
		blocked_changed.emit()
var _held := 0.0      # segundos que se queda abierta aunque no esté el jugador: la ha abierto otro
var _leaves: Array[Node3D] = []
var _shape: CollisionShape3D
var _side := 1.0
var _t := 0.0


func setup(w: float, h: float, mat: Material, iron: Material) -> void:
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 0.12)
	_shape.shape = bs
	_shape.position.y = h * 0.5
	add_child(_shape)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position.x = s * w * 0.5
		add_child(leaf)
		var lw := w * 0.5 - 0.01
		var mi := MeshInstance3D.new()
		mi.mesh = _leaf_mesh(lw, h)
		mi.position = Vector3(-s * lw * 0.5, h * 0.5, 0)
		mi.material_override = mat
		mi.visibility_range_end = 60.0
		leaf.add_child(mi)
		var knob := MeshInstance3D.new()
		knob.mesh = Kit.cyl(0.035, 0.035, 0.22, 6)
		knob.basis = Basis(Vector3.RIGHT, PI * 0.5)
		knob.position = Vector3(-s * (lw - 0.1), 1.05, 0)
		knob.material_override = iron
		knob.visibility_range_end = 25.0
		knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaf.add_child(knob)
		_leaves.append(leaf)


## Hoja con bastidor y dos paneles rehundidos, en una sola malla.
static func _leaf_mesh(w: float, h: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(Kit.bbox(Vector3(w, h, 0.03), 0.0), 0, Transform3D.IDENTITY)
	for x: float in [-1.0, 1.0]:
		st.append_from(Kit.bbox(Vector3(0.13, h, 0.07), 0.0), 0, Kit.at(Vector3(x * (w * 0.5 - 0.065), 0, 0)))
	for y: float in [-h * 0.5 + 0.12, -0.15, h * 0.5 - 0.08]:
		st.append_from(Kit.bbox(Vector3(w - 0.24, 0.18, 0.07), 0.0), 0, Kit.at(Vector3(0, y, 0)))
	return st.commit()


func _physics_process(delta: float) -> void:
	var near := INF
	var who: Node3D = null
	for p: Node3D in get_tree().get_nodes_in_group("player"):
		var l := to_local(p.global_position)
		if absf(l.y) < 2.5 and Vector2(l.x, l.z).length() < near:
			near = Vector2(l.x, l.z).length()
			who = p
	_held -= delta
	if is_open and _held <= 0.0 and near > CLOSE_AT and _someone_inside():
		_held = 0.5
	if not is_open and near < OPEN_AT and not blocked and not barred:
		set_open(true, -signf(to_local(who.global_position).z))
	elif is_open and near > CLOSE_AT and _held <= 0.0:
		set_open(false)
	var goal := 1.0 if is_open else 0.0
	if _t != goal:
		_t = move_toward(_t, goal, delta * SPEED * (1.0 if is_open else 0.4))
		_pose()


## La abre un zombi (o un civil) desde `from` y se queda abierta un rato: con los zombis, para que pase el grupo.
func force_open(from: Vector3, hold := 5.0) -> void:
	if blocked or barred:
		return
	_held = maxf(_held, hold)
	if not is_open:
		set_open(true, -signf(to_local(from).z))


func _someone_inside() -> bool:
	for g: String in ["zombies", "civilians"]:
		for z: Node3D in get_tree().get_nodes_in_group(g):
			var l := to_local(z.global_position)
			if absf(l.z) < (1.4 if g == "zombies" else 0.6) and absf(l.x) < 1.5 and absf(l.y) < 2.0:
				return true
	return false


func set_open(open: bool, side := 0.0) -> void:
	if side != 0.0 and _t <= 0.01:
		_side = side
	is_open = open
	_shape.set_deferred("disabled", open)
	Sfx.play("door_open" if open else "door_close", randf_range(0.92, 1.08), -9.0)


func _pose() -> void:
	var a := ANGLE * smoothstep(0.0, 1.0, _t) * _side
	_leaves[0].rotation.y = -a
	_leaves[1].rotation.y = a


func reset() -> void:
	blocked = false
	barred = false
	is_open = false
	_held = 0.0
	_t = 0.0
	_shape.set_deferred("disabled", false)
	_pose()
