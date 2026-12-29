class_name Fx
extends Node3D
## Efectos visuales con reservas fijas (chispas de impacto y fragmentos al eliminar enemigos).
## Nada se crea ni se destruye durante el combate: se reutilizan las mismas mallas.

const SPARKS := 32
const SHARDS := 48

static var instance: Fx

var _sparks: Array[MeshInstance3D] = []
var _spark_life: Array[float] = []
var _spark_next := 0
var _shards: Array[MeshInstance3D] = []
var _shard_vel: Array[Vector3] = []
var _shard_life: Array[float] = []
var _shard_next := 0
var _mats: Dictionary = {}


func _ready() -> void:
	instance = self
	add_child(Gore.new())
	add_child(GoreBodies.new())
	add_child(Wounds.new())
	add_child(Dismember.new())
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	sm.radial_segments = 6
	sm.rings = 3
	for i in SPARKS:
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.visible = false
		mi.top_level = true
		add_child(mi)
		_sparks.append(mi)
		_spark_life.append(0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.18, 0.18)
	for i in SHARDS:
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.visible = false
		mi.top_level = true
		add_child(mi)
		_shards.append(mi)
		_shard_vel.append(Vector3.ZERO)
		_shard_life.append(0.0)


func _mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		_mats[key] = m
	return _mats[key]


## Chispa en el punto de impacto. size 1 = normal, 2 = crítico.
func spark(pos: Vector3, color := Color(1, 0.9, 0.4), size := 1.0) -> void:
	var mi := _sparks[_spark_next]
	_spark_life[_spark_next] = 0.1 * size
	_spark_next = (_spark_next + 1) % SPARKS
	mi.global_position = pos
	mi.scale = Vector3.ONE * size
	mi.material_override = _mat(color)
	mi.visible = true


## Estallido de fragmentos del color del enemigo. Duran menos de 1 s para no tapar la vista.
func burst(pos: Vector3, color: Color, count := 10, speed := 7.0) -> void:
	# "Efectos visuales" en Configuración: menos fragmentos en calidad baja.
	count = maxi(2, roundi(count * Settings.effects_factor()))
	for i in count:
		var mi := _shards[_shard_next]
		_shard_vel[_shard_next] = Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)).normalized() * speed * randf_range(0.6, 1.2)
		_shard_life[_shard_next] = randf_range(0.45, 0.8)
		_shard_next = (_shard_next + 1) % SHARDS
		mi.global_position = pos
		mi.scale = Vector3.ONE
		mi.material_override = _mat(color)
		mi.visible = true


func _process(delta: float) -> void:
	for i in SPARKS:
		if _spark_life[i] > 0.0:
			_spark_life[i] -= delta
			if _spark_life[i] <= 0.0:
				_sparks[i].visible = false
	for i in SHARDS:
		if _shard_life[i] > 0.0:
			_shard_life[i] -= delta
			_shard_vel[i].y -= 20.0 * delta
			var mi := _shards[i]
			mi.global_position += _shard_vel[i] * delta
			mi.scale = Vector3.ONE * clampf(_shard_life[i] / 0.5, 0.05, 1.0)
			if _shard_life[i] <= 0.0:
				mi.visible = false
