class_name ShellCasings
extends MultiMeshInstance3D
## Casquillos expulsados por las armas convencionales (y cartuchos rojos de la escopeta). Reserva fija en una sola llamada de dibujo: no crea nodos ni
## cuerpos físicos. Cada casquillo busca el suelo una vez, al salir, y rebota ahí.

const COUNT := [6, 12, 20]        # según "Efectos visuales"
const LIFE := 1.6
const GRAVITY := 13.0

var ejected := 0
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _spin := PackedVector3Array()
var _rot := PackedVector3Array()
var _life := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _next := 0
var _alive := 0


## La reserva de ese jugador (la comparten los fusiles y la pistola). shotgun: la de cartuchos.
static func of(ctrl: WeaponController, shotgun := false) -> ShellCasings:
	var name := "cartuchos" if shotgun else "casquillos"
	var c := ctrl.get_node_or_null(name) as ShellCasings
	if c == null:
		c = ShellCasings.new(shotgun)
		c.name = name
		ctrl.add_child(c)
	return c


func _init(shotgun := false) -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 60.0
	var n: int = COUNT[2]
	var brass := Art.plate(Color(0.85, 0.6, 0.22), 0.45, 0.3)
	var body: Mesh = _tube(0.0045, 0.0062, 0.04, brass)
	if shotgun:     # vaina roja con culote de latón
		var red := _tube(0.0092, 0.0092, 0.046, Art.plate(Color(0.55, 0.05, 0.04), 0.0, 0.5))
		var base := _tube(0.0098, 0.0098, 0.016, brass)
		body = ArrayMesh.new()
		for d: Array in [[red, 0.008], [base, -0.022]]:
			var moved := SurfaceTool.new()
			moved.append_from(d[0], 0, Transform3D(Basis(), Vector3(0, d[1], 0)))
			moved.set_material((d[0] as CylinderMesh).material)
			moved.commit(body)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = body
	multimesh.instance_count = n
	_pos.resize(n)
	_vel.resize(n)
	_spin.resize(n)
	_rot.resize(n)
	_life.resize(n)
	_floor.resize(n)
	for i in n:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	visible = false


static func _tube(top: float, bottom: float, height: float, mat: Material) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 6
	c.rings = 0
	c.material = mat
	return c


## from: ventana de expulsión, en el mundo. Salen hacia la derecha, arriba y un poco atrás.
func eject(ctrl: WeaponController, from: Transform3D) -> void:
	var i := _next
	_next = (_next + 1) % int(COUNT[clampi(int(Settings.get_value("effects_level")), 0, 2)])
	ejected += 1
	if _life[i] <= 0.0:
		_alive += 1
	var b := ctrl.camera.global_transform.basis
	_pos[i] = from.origin
	_vel[i] = (b.x * randf_range(1.8, 2.8) + b.y * randf_range(1.0, 1.8) + b.z * randf_range(0.1, 0.8)) + (ctrl.player.velocity if ctrl.player else Vector3.ZERO)
	_rot[i] = Vector3(randf() * TAU, 0, PI * 0.5)
	_spin[i] = Vector3(randf_range(-18, 18), randf_range(-10, 10), randf_range(-18, 18))
	_life[i] = LIFE
	var q := PhysicsRayQueryParameters3D.create(from.origin, from.origin + Vector3.DOWN * 6.0, WeaponController.LAYER_WORLD)
	var hit := ctrl.get_world_3d().direct_space_state.intersect_ray(q)
	_floor[i] = hit["position"].y + 0.007 if not hit.is_empty() else -INF
	visible = true


func _process(delta: float) -> void:
	if _alive == 0:
		return
	for i in _life.size():
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		if _life[i] <= 0.0:
			_alive -= 1
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		_vel[i].y -= GRAVITY * delta
		_pos[i] += _vel[i] * delta
		_rot[i] += _spin[i] * delta
		if _pos[i].y < _floor[i] and _vel[i].y < 0.0:
			_pos[i].y = _floor[i]
			if _vel[i].y < -2.0 and i % 3 == 0:
				Sfx.play("casing", 1.0, -16.0)
			_vel[i] = Vector3(_vel[i].x * 0.45, -_vel[i].y * 0.32 if _vel[i].y < -0.8 else 0.0, _vel[i].z * 0.45)
			_spin[i] *= 0.4
			if _vel[i].y == 0.0:
				_rot[i].z = PI * 0.5
				_rot[i].x = 0.0
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(_rot[i]).scaled(Vector3.ONE * minf(_life[i] * 5.0, 1.0)), _pos[i]))
	if _alive == 0:
		visible = false
