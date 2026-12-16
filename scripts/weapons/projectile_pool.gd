class_name ProjectilePool
extends RefCounted
## Proyectiles del jugador con una reserva fija de mallas (no se crean nodos en combate).
## Cada paso se comprueba con un rayo entre la posición anterior y la nueva, así no
## atraviesan paredes aunque vayan muy rápido. Lo usan Clavadora, Lanzador y Cañón de plasma.

var meshes: Array[MeshInstance3D] = []
var pos: Array[Vector3] = []
var vel: Array[Vector3] = []
var life: Array[float] = []
var pierced: Array = []           # RIDs ya atravesados por cada proyectil
var data: Array = []              # lo que el arma quiera guardar (daño, perforaciones...)
var gravity := 0.0
var _next := 0


func setup(ctrl: WeaponController, mesh: Mesh, count: int, stretch := 1.0) -> void:
	if not meshes.is_empty():
		return
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.top_level = true
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3(1, 1, stretch)
		ctrl.add_child(mi)
		meshes.append(mi)
		pos.append(Vector3.ZERO)
		vel.append(Vector3.ZERO)
		life.append(0.0)
		pierced.append([])
		data.append({})


func ready() -> bool:
	return not meshes.is_empty()


func fire(from: Vector3, velocity: Vector3, info: Dictionary, max_life := 3.0) -> int:
	var i := _next
	_next = (_next + 1) % meshes.size()
	pos[i] = from
	vel[i] = velocity
	life[i] = max_life
	pierced[i] = []
	data[i] = info
	_place(i)
	meshes[i].visible = true
	return i


func active_count() -> int:
	var n := 0
	for l in life:
		if l > 0.0:
			n += 1
	return n


func clear() -> void:
	for i in meshes.size():
		life[i] = 0.0
		meshes[i].visible = false


## Mueve los proyectiles. on_hit(i, hit) se llama al chocar; si devuelve true el proyectil
## se para, si devuelve false sigue (perfora) y no vuelve a chocar con ese mismo objeto.
func step(ctrl: WeaponController, delta: float, on_hit: Callable) -> void:
	if meshes.is_empty():
		return
	var space := ctrl.get_world_3d().direct_space_state
	for i in meshes.size():
		if life[i] <= 0.0:
			continue
		life[i] -= delta
		vel[i].y -= gravity * delta
		var to := pos[i] + vel[i] * delta
		var stopped := false
		for guard in 4:
			var q := PhysicsRayQueryParameters3D.create(pos[i], to, WeaponController.HIT_MASK)
			var ex: Array = [ctrl.player.get_rid()]
			ex.append_array(pierced[i])
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				break
			if on_hit.call(i, hit):
				pos[i] = hit["position"]
				stopped = true
				break
			(pierced[i] as Array).append(hit["rid"])
		if stopped:
			life[i] = 0.0
		else:
			pos[i] = to
		if life[i] <= 0.0:
			meshes[i].visible = false
		else:
			_place(i)


func _place(i: int) -> void:
	var v := vel[i]
	var t := meshes[i].global_transform
	if v.length() > 0.01:
		var up := Vector3.UP if absf(v.normalized().y) < 0.95 else Vector3.RIGHT
		t.basis = Basis.looking_at(v, up) * Basis.from_scale(meshes[i].scale)
	t.origin = pos[i]
	meshes[i].global_transform = t


## Malla brillante sencilla (sin luz propia: barata en móvil).
static func glow_mesh(c: Color, size: Vector3, sphere := false) -> Mesh:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if sphere:
		var sm := SphereMesh.new()
		sm.radius = size.x
		sm.height = size.x * 2.0
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = m
		return sm
	var b := BoxMesh.new()
	b.size = size
	b.material = m
	return b
