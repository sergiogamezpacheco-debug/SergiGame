class_name EnemyProjectiles
extends Node3D
## Proyectiles enemigos con reserva fija. Brillan y son más lentos que las balas del
## jugador para que se puedan ver y esquivar. Colisión por rayo entre posiciones.

const POOL := 32

static var instance: EnemyProjectiles

var _meshes: Array[MeshInstance3D] = []
var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _dmg: Array[float] = []
var _life: Array[float] = []
var _next := 0
var hits_on_player := 0


func _ready() -> void:
	instance = self
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.25, 0.6)
	sm.material = mat
	for i in POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		_meshes.append(mi)
		_pos.append(Vector3.ZERO)
		_vel.append(Vector3.ZERO)
		_dmg.append(0.0)
		_life.append(0.0)


func spawn(pos: Vector3, vel: Vector3, damage: float) -> void:
	var i := _next
	_next = (_next + 1) % POOL
	_pos[i] = pos
	_vel[i] = vel
	_dmg[i] = damage
	_life[i] = 5.0
	_meshes[i].global_position = pos
	_meshes[i].visible = true


func clear() -> void:
	for i in POOL:
		_life[i] = 0.0
		_meshes[i].visible = false


func _physics_process(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for i in POOL:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		var to := _pos[i] + _vel[i] * delta
		var q := PhysicsRayQueryParameters3D.create(_pos[i], to, WeaponController.LAYER_WORLD | WeaponController.LAYER_PLAYER)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var col: Object = hit["collider"]
			if col is Player:
				(col as Player).take_damage(_dmg[i], _pos[i] - _vel[i].normalized() * 3.0)
				hits_on_player += 1
			elif Fx.instance:
				Fx.instance.spark(hit["position"], Color(1, 0.3, 0.6))
			_life[i] = 0.0
		_pos[i] = to
		_meshes[i].global_position = to
		if _life[i] <= 0.0:
			_meshes[i].visible = false
