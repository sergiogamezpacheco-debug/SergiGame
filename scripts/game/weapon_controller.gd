class_name WeaponController
extends Node3D
## Disparo provisional (hitscan) para validar el control combinado cámara + disparo.
## - Automáticas: mientras el dedo esté apoyado, dispara a su cadencia.
## - Semiautomáticas: un disparo por pulsación. Si la pulsación llega durante la
##   cadencia, se guarda un instante para no perder la entrada.

signal fired(weapon_index: int)
signal weapon_changed(weapon_index: int)
signal target_hit(target: Node)

const PRESS_BUFFER := 0.15
const RANGE := 200.0

var current := 0
var trigger_held := false
var shots_fired := 0
var cooldown := 0.0
var buffered_press := 0.0

var _camera: Camera3D
var _effects: Array[MeshInstance3D] = []
var _effect_life: Array[float] = []
var _effect_next := 0


func setup(camera: Camera3D) -> void:
	_camera = camera
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.9, 0.4)
	mesh.material = mat
	for i in 24:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.visible = false
		mi.top_level = true
		add_child(mi)
		_effects.append(mi)
		_effect_life.append(0.0)


func weapon() -> Dictionary:
	return WeaponData.get_weapon(current)


func select(index: int) -> void:
	index = clampi(index, 0, WeaponData.count() - 1)
	if index == current:
		return
	current = index
	cooldown = 0.0
	buffered_press = 0.0
	weapon_changed.emit(current)


## Llamado en el mismo evento táctil de pulsación: el primer disparo no espera al siguiente fotograma.
func trigger_down() -> void:
	trigger_held = true
	if cooldown <= 0.0:
		_fire()
	elif not weapon()["automatic"]:
		buffered_press = PRESS_BUFFER


func trigger_up() -> void:
	trigger_held = false


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	if buffered_press > 0.0:
		buffered_press -= delta
		if cooldown <= 0.0 and buffered_press > 0.0:
			buffered_press = 0.0
			_fire()
	if trigger_held and weapon()["automatic"] and cooldown <= 0.0:
		_fire()
	for i in _effects.size():
		if _effect_life[i] > 0.0:
			_effect_life[i] -= delta
			if _effect_life[i] <= 0.0:
				_effects[i].visible = false


func _fire() -> void:
	var w := weapon()
	cooldown += 1.0 / float(w["fire_rate"])
	shots_fired += 1
	fired.emit(current)
	if _camera == null or not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var origin := _camera.global_position
	var basis := _camera.global_transform.basis
	for p in int(w["pellets"]):
		var dir := -basis.z
		var spread := deg_to_rad(float(w["spread_deg"]))
		if spread > 0.0:
			dir = (dir + basis.x * randf_range(-spread, spread) + basis.y * randf_range(-spread, spread)).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * RANGE)
		query.exclude = [get_parent().get_rid()] if get_parent() is CollisionObject3D else []
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		_spawn_effect(hit["position"])
		var collider: Object = hit["collider"]
		if collider and collider.has_method("on_hit") and collider.on_hit():
			target_hit.emit(collider)


func _spawn_effect(pos: Vector3) -> void:
	if _effects.is_empty():
		return
	var mi := _effects[_effect_next]
	_effect_life[_effect_next] = 0.12
	_effect_next = (_effect_next + 1) % _effects.size()
	mi.global_position = pos
	mi.visible = true
