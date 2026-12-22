class_name EnemyProjectiles
extends Node3D
## Proyectiles enemigos con una reserva fija (no se crean ni destruyen nodos en combate).
## Brillan y, salvo el del Francotirador, son más lentos que las balas del jugador para que se
## puedan ver y esquivar. Colisión por rayo entre la posición anterior y la nueva, así no
## atraviesan paredes aunque vayan rápido.
##
## Tipos:
##   bullet   ráfagas del Soldado y del Dron: pequeña, naranja
##   fireball bola de fuego: grande, con una pequeña explosión
##   shell    proyectil pesado: grande, explota en área
##   sniper   disparo del Francotirador: muy rápido y alargado, mucho daño
##   spine    púa ósea del Depredador óseo: blanca y alargada
##   minigun  bala de la minigun del Juggernaut y del Blindado: pequeña, roja y rápida
##   shuriken estrella del Ninja infernal: gira y corrige un poco su rumbo hacia el jugador
##            durante un instante (no persigue: girando se esquiva)

const POOL := 96

const KINDS := {
	"bullet": {"radius": 0.16, "color": Color(1.0, 0.45, 0.1), "splash": 0.0, "stretch": 2.2},
	"fireball": {"radius": 0.32, "color": Color(1.0, 0.3, 0.05), "splash": 1.6, "stretch": 1.0},
	"shell": {"radius": 0.28, "color": Color(1.0, 0.15, 0.1), "splash": 2.4, "stretch": 1.4},
	"spine": {"radius": 0.1, "color": Color(0.95, 0.9, 0.82), "splash": 0.0, "stretch": 5.0},
	"minigun": {"radius": 0.08, "color": Color(1.0, 0.25, 0.1), "splash": 0.0, "stretch": 6.0},
	"shuriken": {"radius": 0.2, "color": Color(0.78, 0.8, 0.86), "splash": 0.0, "stretch": 1.0, "spin": true},
	"sniper": {"radius": 0.09, "color": Color(1.0, 0.1, 0.25), "splash": 0.0, "stretch": 14.0},
}

static var instance: EnemyProjectiles

var _meshes: Array[MeshInstance3D] = []
var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _dmg: Array[float] = []
var _life: Array[float] = []
var _kind: Array[String] = []
var _mine: Array[bool] = []       # devuelto por el Guantelete: ahora daña a los enemigos
var _steer: Array[float] = []     # segundos que le quedan corrigiendo el rumbo
var _turn: Array[float] = []      # grados por segundo que puede girar mientras corrige
var _player: Node3D
var deflected := 0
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
		if d.get("spin", false):
			var star := _star_mesh(float(d["radius"]) * 1.6)
			star.surface_set_material(0, mat)
			_kind_mesh[k] = star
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
		_mine.append(false)
		_steer.append(0.0)
		_turn.append(0.0)


## steer: segundos que corrige el rumbo hacia el jugador; turn_deg: cuánto gira por segundo.
func spawn(pos: Vector3, vel: Vector3, damage: float, kind := "bullet", steer := 0.0, turn_deg := 0.0) -> void:
	var i := _next
	_next = (_next + 1) % POOL
	_pos[i] = pos
	_vel[i] = vel
	_dmg[i] = damage
	_life[i] = 5.0
	_kind[i] = kind
	_mine[i] = false
	_steer[i] = steer
	_turn[i] = deg_to_rad(turn_deg)
	var mi := _meshes[i]
	mi.mesh = _kind_mesh[kind]
	var stretch: float = KINDS[kind]["stretch"]
	var up := Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT
	mi.global_transform = Transform3D(Basis.looking_at(vel, up).scaled(Vector3(1, 1, stretch)), pos)
	mi.visible = true


## Parada perfecta del Guantelete: los proyectiles enemigos a menos de `radius` metros del
## punto `at`, que vienen hacia el jugador, salen rebotados hacia `dir` y pasan a dañar a
## los enemigos (con más daño). Devuelve cuántos ha devuelto.
func deflect(at: Vector3, dir: Vector3, radius: float, damage_mult := 2.0) -> int:
	var n := 0
	for i in POOL:
		if _life[i] <= 0.0 or _mine[i]:
			continue
		if _pos[i].distance_to(at) > radius:
			continue
		var speed := maxf(_vel[i].length() * 1.4, 45.0)
		_vel[i] = dir.normalized() * speed
		_dmg[i] *= damage_mult
		_mine[i] = true
		_steer[i] = 0.0
		_life[i] = 3.0
		_meshes[i].global_transform = Transform3D(Basis.looking_at(_vel[i], Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT)
			.scaled(Vector3(1, 1, KINDS[_kind[i]]["stretch"])), _pos[i])
		n += 1
	deflected += n
	return n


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
		if _steer[i] > 0.0 and not _mine[i]:
			_steer[i] -= delta
			_home(i, delta)
		var to := _pos[i] + _vel[i] * delta
		var mask := WeaponController.LAYER_WORLD | (WeaponController.LAYER_ENEMY if _mine[i] else WeaponController.LAYER_PLAYER)
		var q := PhysicsRayQueryParameters3D.create(_pos[i], to, mask)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var col: Object = hit["collider"]
			var d: Dictionary = KINDS[_kind[i]]
			if _mine[i]:
				_hit_enemies(col, hit["position"], _dmg[i], float(d["splash"]))
			elif col is Player:
				(col as Player).take_damage(_dmg[i], _pos[i] - _vel[i].normalized() * 3.0)
				hits_on_player += 1
			elif float(d["splash"]) > 0.0 and not _mine[i]:
				_splash(hit["position"], d["splash"], _dmg[i] * 0.6)
			if Fx.instance:
				Fx.instance.spark(hit["position"], d["color"], 1.0 + float(d["splash"]))
			if float(d["splash"]) > 0.0:
				Sfx.play("explosion", 1.4, -8.0)
			_life[i] = 0.0
		_pos[i] = to
		if KINDS[_kind[i]].get("spin", false):
			_meshes[i].global_transform = Transform3D(Basis(Vector3.UP, _life[i] * 28.0), to)
		else:
			_meshes[i].global_position = to
		if _life[i] <= 0.0:
			_meshes[i].visible = false


## Proyectil devuelto: daña al enemigo alcanzado (y alrededor si explota).
func _hit_enemies(col: Object, at: Vector3, dmg: float, splash: float) -> void:
	var ctrl: WeaponController = null
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		ctrl = p.weapons
	if col is Enemy:
		var res: Dictionary = (col as Enemy).apply_area_damage(dmg, at)
		if ctrl:
			ctrl._report(col, res)
	if splash > 0.0 and ctrl:
		ctrl.area_damage(at, splash + 1.0, dmg * 0.6)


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


## Corrección ligera del rumbo hacia el pecho del jugador, con un giro máximo por segundo.
func _home(i: int, delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var want := (_player.global_position + Vector3(0, 1.0, 0) - _pos[i])
	if want.length() < 0.5:
		return
	var v := _vel[i]
	var ang := v.angle_to(want)
	if ang < 0.001:
		return
	var axis := v.cross(want).normalized()
	if axis.length() < 0.5:
		return
	_vel[i] = v.rotated(axis, minf(ang, _turn[i] * delta))


## Estrella plana de cuatro puntas (shuriken), con algo de grosor en el centro.
static func _star_mesh(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := 8
	var h := r * 0.12
	for k in pts:
		var a0 := TAU * k / pts
		var a1 := TAU * (k + 1) / pts
		var r0 := r if k % 2 == 0 else r * 0.38
		var r1 := r if (k + 1) % 2 == 0 else r * 0.38
		var p0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var p1 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
		for tri: Array in [[Vector3(0, h, 0), p1, p0], [Vector3(0, -h, 0), p0, p1]]:
			for v: Vector3 in tri:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()
