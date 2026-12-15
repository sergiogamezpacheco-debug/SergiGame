class_name EnemyProjectiles
extends Node3D
## Proyectiles enemigos con una reserva fija (no se crean ni destruyen nodos en combate).
## Brillan y, salvo el del Ejecutor, son más lentos que las balas del jugador para que se
## puedan ver y esquivar. Colisión por rayo entre la posición anterior y la nueva, así no
## atraviesan paredes aunque vayan rápido.
##
## Tipos:
##   bullet   ráfaga del Condenado: pequeña, naranja
##   fireball bola de fuego de la Calavera: grande, con una pequeña explosión
##   shell    proyectil pesado del Verdugo: grande, explota en área
##   sniper   disparo del Ejecutor: muy rápido y alargado, mucho daño

const POOL := 48

const KINDS := {
	"bullet": {"radius": 0.16, "color": Color(1.0, 0.45, 0.1), "splash": 0.0, "stretch": 2.2},
	"fireball": {"radius": 0.32, "color": Color(1.0, 0.3, 0.05), "splash": 1.6, "stretch": 1.0},
	"shell": {"radius": 0.28, "color": Color(1.0, 0.15, 0.1), "splash": 2.4, "stretch": 1.4},
	"sniper": {"radius": 0.09, "color": Color(1.0, 0.1, 0.25), "splash": 0.0, "stretch": 14.0},
}

static var instance: EnemyProjectiles

var _meshes: Array[MeshInstance3D] = []
var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _dmg: Array[float] = []
var _life: Array[float] = []
var _kind: Array[String] = []
var _next := 0
var _kind_mesh: Dictionary = {}
var hits_on_player := 0
var splash_hits := 0


func _ready() -> void:
	instance = self
	for k: String in KINDS:
		var d: Dictionary = KINDS[k]
		var sm := SphereMesh.new()
		sm.radius = d["radius"]
		sm.height = float(d["radius"]) * 2.0
		sm.radial_segments = 8
		sm.rings = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = d["color"]
		sm.material = mat
		_kind_mesh[k] = sm
	for i in POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = _kind_mesh["bullet"]
		mi.top_level = true
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_meshes.append(mi)
		_pos.append(Vector3.ZERO)
		_vel.append(Vector3.ZERO)
		_dmg.append(0.0)
		_life.append(0.0)
		_kind.append("bullet")


func spawn(pos: Vector3, vel: Vector3, damage: float, kind := "bullet") -> void:
	var i := _next
	_next = (_next + 1) % POOL
	_pos[i] = pos
	_vel[i] = vel
	_dmg[i] = damage
	_life[i] = 5.0
	_kind[i] = kind
	var mi := _meshes[i]
	mi.mesh = _kind_mesh[kind]
	var stretch: float = KINDS[kind]["stretch"]
	var up := Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT
	mi.global_transform = Transform3D(Basis.looking_at(vel, up).scaled(Vector3(1, 1, stretch)), pos)
	mi.visible = true


func active_count() -> int:
	var n := 0
	for l in _life:
		if l > 0.0:
			n += 1
	return n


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
			var d: Dictionary = KINDS[_kind[i]]
			if col is Player:
				(col as Player).take_damage(_dmg[i], _pos[i] - _vel[i].normalized() * 3.0)
				hits_on_player += 1
			elif float(d["splash"]) > 0.0:
				_splash(hit["position"], d["splash"], _dmg[i] * 0.6)
			if Fx.instance:
				Fx.instance.spark(hit["position"], d["color"], 1.0 + float(d["splash"]))
			if float(d["splash"]) > 0.0:
				Sfx.play("explosion", 1.4, -8.0)
			_life[i] = 0.0
		_pos[i] = to
		_meshes[i].global_position = to
		if _life[i] <= 0.0:
			_meshes[i].visible = false


## Explosión pequeña al chocar con el escenario: daña al jugador si está cerca y a la vista.
func _splash(at: Vector3, r: float, damage: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var c := p.global_position + Vector3(0, 0.9, 0)
	if c.distance_to(at) > r + 0.4:
		return
	var q := PhysicsRayQueryParameters3D.create(at + (c - at).normalized() * 0.2, c, WeaponController.LAYER_WORLD)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	p.take_damage(damage, at)
	splash_hits += 1
