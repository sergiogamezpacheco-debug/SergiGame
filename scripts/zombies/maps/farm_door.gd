class_name FarmDoor
extends StaticBody3D
## Puerta de dos hojas. Se abre sola hacia el otro lado cuando se acerca el jugador y se cierra cuando se
## aleja. Los civiles la abren (force_open); los zombis la echan abajo a patadas (kick). Al abrirse deja de estorbar en el
## acto, para no frenar a quien pasa corriendo.
##
## RESISTENCIA: cada puerta aguanta `strength` de daño (ver RefugeConfig.DOOR_*). Al agotarse salta, se queda colgando de las
## bisagras y ya no se puede cerrar hasta la próxima partida, aunque sí tapiar.

const OPEN_AT := 3.4
const CLOSE_AT := 4.6
const SPEED := 9.0
const ANGLE := deg_to_rad(100.0)

signal blocked_changed
signal burst_open

var is_open := false
## Con tablones (Barricade): se cierra y nadie la abre, pero los zombis pueden echar abajo los tablones.
var barred := false:
	set(v):
		barred = v
		if v and is_open and not broken:
			_held = 0.0
			set_open(false)
## Atrancada del todo: ni se abre ni se puede romper.
var blocked := false:
	set(v):
		blocked = v
		if v and is_open:
			set_open(false)
		blocked_changed.emit()
var strength := 80.0
var health := 80.0
var broken := false                # derribada
var kicks := 0                     # patadas que ha recibido (pruebas)
var _shake := 0.0
var _shake_side := 1.0
var _width := 1.0
var _height := 2.0
var _hang := 0.0                   # cuánto se han descolgado las hojas
var _held := 0.0      # segundos que se queda abierta aunque no esté el jugador: la ha abierto otro
var _leaves: Array[Node3D] = []
var _shape: CollisionShape3D
var _side := 1.0
var _t := 0.0


func setup(w: float, h: float, mat: Material, iron: Material) -> void:
	_width = w
	_height = h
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
	if broken or _shake > 0.0:
		_shake = maxf(_shake - delta * 2.6, 0.0)
		_t = move_toward(_t, 1.0 if is_open else 0.0, delta * SPEED * 1.6)
		_hang = move_toward(_hang, 1.0 if broken else 0.0, delta * 2.5)
		_pose()
	if broken:
		return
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
	if blocked or barred or broken:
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
	var jolt := sin(_shake * 46.0) * _shake * _shake * 0.16 * _shake_side
	_leaves[0].rotation = Vector3(0.05 * _hang, -a - jolt + 0.35 * _hang * _side, 0.075 * _hang)
	_leaves[1].rotation = Vector3(-0.04 * _hang, a + jolt * 0.8, -0.03 * _hang)
	_leaves[0].position.y = -0.03 * _hang


# ------------------------------------------------------------------ patadas

## Un golpe desde `from`. Devuelve true si con este salta.
func kick(damage: float, from: Vector3) -> bool:
	if broken or blocked or is_open:
		return broken or is_open
	var side := -signf(to_local(from).z)
	kicks += 1
	health -= damage
	_shake = 1.0
	_shake_side = side
	_splinters(8 if health > 0.0 else 26, side)
	Sfx.play("patada_puerta%d" % (1 + randi() % 2), randf_range(0.92, 1.06), _volume(1.0))
	if health > 0.0:
		return false
	broken = true
	health = 0.0
	is_open = true
	_side = side
	_shape.set_deferred("disabled", true)
	Sfx.play("puerta_rota", 1.0, _volume(3.0))
	burst_open.emit()
	return true


## Estado para los demás móviles y para las partidas en grupo: [vida, derribada, lado].
func state() -> Array:
	return [ceili(health), broken, blocked, int(_side if broken else _shake_side)]


func apply_state(s: Array) -> void:
	var hp := float(s[0])
	if blocked != s[2]:
		blocked = s[2]
	var from := global_position - global_basis.z * float(s[3])
	if s[1] and not broken:
		is_open = false
		blocked = false
		kick(health + 1.0, from)
	elif hp < ceili(health):
		var open := is_open
		is_open = false
		kick(health - hp, from)
		is_open = open
	health = hp


func _volume(db: float) -> float:
	var cam := get_viewport().get_camera_3d()
	return db - (cam.global_position.distance_to(global_position) * 0.6 if cam else 0.0)


## Astillas hacia el lado contrario al de la patada.
func _splinters(n: int, side: float) -> void:
	var p := Barricade.splinters(n, Vector3(_width * 0.35, 0.35, 0.03))
	p.direction = Vector3(0, 0.25, side)
	p.initial_velocity_max = 5.0
	add_child(p)
	p.position = Vector3(0, minf(1.0, _height * 0.5), 0)
	p.emitting = true


func reset() -> void:
	blocked = false
	broken = false
	health = strength
	kicks = 0
	_shake = 0.0
	_hang = 0.0
	barred = false
	is_open = false
	_held = 0.0
	_t = 0.0
	_shape.set_deferred("disabled", false)
	_pose()
