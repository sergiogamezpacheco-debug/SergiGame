class_name MorteroAdhesivo
extends Weapon
## Lanza una carga con arco que se pega a superficies o enemigos y explota a los 0,8 s.
## La explosión daña en área (ignora escudos) y empuja al jugador si está cerca:
## sirve para impulsarse (salto explosivo). No hace daño al propio jugador.

const SPEED := 30.0
const GRAVITY := 16.0
const FUSE := 0.8
const RADIUS := 4.5
const DAMAGE := 70.0
const SELF_IMPULSE := 13.0
const POOL := 6

var _meshes: Array[MeshInstance3D] = []
var _pos: Array[Vector3] = []
var _vel: Array[Vector3] = []
var _timer: Array[float] = []        # < 0: libre; >= 0 en vuelo o pegada
var _stuck: Array[bool] = []
var _stuck_node: Array = []          # Node3D al que está pegada (o null)
var _stuck_offset: Array[Vector3] = []
var _next := 0
var _blast_mesh: MeshInstance3D
var _blast_life := 0.0
var explosions := 0


func _init() -> void:
	display_name = "Mortero adhesivo"
	description = "Carga adhesiva que explota. Su explosión te impulsa."
	color = Color(1.0, 0.3, 0.85)
	automatic = false
	fire_rate = 1.1
	sound = "shot_charge"
	kick = 0.12
	shape = [Vector2(-0.95, -0.35), Vector2(0.85, -0.35), Vector2(1.0, -0.2), Vector2(1.0, 0.1),
		Vector2(0.85, 0.2), Vector2(0.0, 0.2), Vector2(-0.1, 0.6), Vector2(-0.35, 0.6),
		Vector2(-0.3, 0.2), Vector2(-0.95, 0.2)]


func _ensure_pool(ctrl: WeaponController) -> void:
	if not _meshes.is_empty():
		return
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	sm.material = mat
	for i in POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.top_level = true
		mi.visible = false
		ctrl.add_child(mi)
		_meshes.append(mi)
		_pos.append(Vector3.ZERO)
		_vel.append(Vector3.ZERO)
		_timer.append(-1.0)
		_stuck.append(false)
		_stuck_node.append(null)
		_stuck_offset.append(Vector3.ZERO)
	var bm := SphereMesh.new()
	bm.radius = 1.0
	bm.height = 2.0
	bm.radial_segments = 16
	bm.rings = 8
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(1, 0.5, 0.9, 0.35)
	bm.material = bmat
	_blast_mesh = MeshInstance3D.new()
	_blast_mesh.mesh = bm
	_blast_mesh.top_level = true
	_blast_mesh.visible = false
	ctrl.add_child(_blast_mesh)


func fire(ctrl: WeaponController) -> void:
	_ensure_pool(ctrl)
	var i := _next
	_next = (_next + 1) % POOL
	if _timer[i] >= 0.0:
		_explode(ctrl, i)  # reutiliza la más antigua: explota antes
	_pos[i] = ctrl.camera.global_position + ctrl.aim_dir() * 0.6
	# Hereda parte de la velocidad del jugador para que no se quede atrás al correr.
	_vel[i] = ctrl.aim_dir() * SPEED + ctrl.player.velocity * 0.5
	_timer[i] = 0.0
	_stuck[i] = false
	_stuck_node[i] = null
	_meshes[i].global_position = _pos[i]
	_meshes[i].visible = true


func tick(ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	if _meshes.is_empty():
		return
	if _blast_life > 0.0:
		_blast_life -= delta
		_blast_mesh.scale = Vector3.ONE * RADIUS * (1.0 - _blast_life / 0.25 * 0.6)
		if _blast_life <= 0.0:
			_blast_mesh.visible = false
	var space := ctrl.get_world_3d().direct_space_state
	for i in POOL:
		if _timer[i] < 0.0:
			continue
		if _stuck[i]:
			var n = _stuck_node[i]
			if n != null and is_instance_valid(n):
				_pos[i] = (n as Node3D).global_transform * _stuck_offset[i]
			_timer[i] += delta
			_meshes[i].global_position = _pos[i]
			# Parpadeo de aviso antes de explotar.
			_meshes[i].visible = int(_timer[i] * 16.0) % 2 == 0 or _timer[i] < FUSE * 0.5
			if _timer[i] >= FUSE:
				_explode(ctrl, i)
			continue
		_vel[i].y -= GRAVITY * delta
		var to := _pos[i] + _vel[i] * delta
		var q := PhysicsRayQueryParameters3D.create(_pos[i], to, WeaponController.HIT_MASK)
		q.exclude = [ctrl.player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_pos[i] = to
		else:
			_pos[i] = hit["position"] + hit["normal"] * 0.15
			_stuck[i] = true
			_timer[i] = 0.0
			var col: Object = hit["collider"]
			if col is Enemy:
				_stuck_node[i] = col
				_stuck_offset[i] = (col as Node3D).global_transform.affine_inverse() * _pos[i]
		_meshes[i].global_position = _pos[i]
		# Seguridad: si vuela demasiado tiempo, explota.
		_timer[i] += 0.0 if _stuck[i] else delta * 0.25
		if not _stuck[i] and _timer[i] > 1.5:
			_explode(ctrl, i)


func _explode(ctrl: WeaponController, i: int) -> void:
	var at := _pos[i]
	_timer[i] = -1.0
	_meshes[i].visible = false
	explosions += 1
	Sfx.play("explosion")
	ctrl.player.add_shake(0.3)
	if Fx.instance:
		Fx.instance.burst(at, color, 8, 9.0)
	_blast_mesh.global_position = at
	_blast_mesh.scale = Vector3.ONE * RADIUS * 0.4
	_blast_mesh.visible = true
	_blast_life = 0.25
	ctrl.area_damage(at, RADIUS, DAMAGE)
	# Impulso al jugador (sin daño propio).
	var center := ctrl.player.global_position + Vector3(0, 0.9, 0)
	var d := center.distance_to(at)
	if d < RADIUS * 1.1:
		var dir := (center - at).normalized()
		var strength := SELF_IMPULSE * (1.0 - 0.5 * d / RADIUS)
		ctrl.player.apply_impulse(dir * strength + Vector3.UP * strength * 0.5)


## Lanzador de tubo apoyado en el antebrazo, con la carga magenta a la vista.
func build_view_model(root: Node3D) -> void:
	var body := Art.plate(Color(0.16, 0.16, 0.19), 0.5, 0.45)
	var dark := Art.plate(Color(0.08, 0.085, 0.1), 0.3, 0.7)
	var tube := CylinderMesh.new()
	tube.top_radius = 0.06
	tube.bottom_radius = 0.07
	tube.height = 0.5
	tube.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = tube
	mi.material_override = body
	mi.rotation.x = PI / 2.0
	mi.position = Vector3(0, 0.09, -0.2)
	root.add_child(mi)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.06, 0.06, 0.06), Vector3(0, 0.09, -0.47), Art.glow(color, 1.1))
	Art.box(root, Vector3(0.02, 0.05, 0.2), Vector3(0.07, 0.09, -0.15), Art.glow(color, 0.8))


func stats() -> Array:
	return [["Daño", DAMAGE / 70.0, "%d en %.1f m de radio" % [DAMAGE, RADIUS]],
		["Cadencia", fire_rate / 15.0, "%.1f disparos/s" % fire_rate],
		["Alcance", 0.35, "parábola, explota a los %.1f s" % FUSE],
		["Tipo", 0.0, "Explosiva, te impulsa"]]
