class_name Enemy
extends CharacterBody3D
## Base de los enemigos del infierno tecnológico: vida, punto débil, blindaje, escudo
## opcional, reacción al impacto, animación de muerte, percepción (no ven a través de
## paredes), avisos de ataque (brillo, láser, anillo en el suelo) y sonidos propios.
## Cada enemigo concreto programa _build() (modelo y colisiones) y _ai() (comportamiento).

signal killed(enemy: Enemy)

const GRAVITY := 30.0

var enemy_name := "Enemigo"
var max_health := 50.0
var health := 50.0
var color := Color(1, 0.3, 0.3)
var radius := 0.6                 # radio aproximado (para explosiones y contacto)
var crit_multiplier := 2.0
var armor_multiplier := 1.0       # daño fuera del punto débil (Verdugo: blindaje, < 1)
var sight_range := 45.0           # más lejos no detecta al jugador
var death_time := 0.8             # duración de la animación de muerte
var death_sound := "mech_death"
var uses_gravity := true
var player: Player
var alive := true
## De carne (sangra) o mecánico (chispas, metal y aceite). Ver scripts/gore/gore.gd.
var biological := true
## De carne pero con coraza o piezas de metal: sangra y además suelta alguna chispa.
var plated := false
## Suelta esquirlas de su color al morir. Los zombis no: sueltan trozos de verdad (GoreBodies).
var death_burst := true

var weak_shape: CollisionShape3D
var shield_shape: CollisionShape3D
var visual: Node3D
var _mats: Array[StandardMaterial3D] = []
var _glow: Dictionary = {}        # material -> emisión base (los avisos la cambian con set_glow)
var _glow_dirty := true           # solo se tocan los materiales cuando algo cambia
var _flash := 0.0
var _jolt := Vector3.ZERO

# Rodeo de obstáculos (ver chase_dir).
var _detour := Vector3.ZERO
var _detour_time := 0.0
var _side := 0.0

## Puertas del nivel: muros largos que solo se cruzan por un hueco. Cada una es
## {"z": centro del muro, "half": medio grosor, "x_min", "x_max": hueco, "approach": distancia
## al muro desde la que se encara el hueco (opcional)}. Si el jugador
## está al otro lado del muro, el enemigo va primero hacia el hueco en vez de empujar
## contra el muro. La define cada nivel (vacía en la sala de pruebas).
static var doorways: Array = []
## Mapa de navegación de los niveles de campaña (vacío en la Fundición y la sala de
## pruebas, que siguen usando la persecución con rodeos de siempre).
static var nav_map := RID()
## Zonas de lava del nivel actual (AABB): no baja a ellas por su cuenta.
static var hazard_boxes: Array = []
## Límites del mapa jugable (AABB). Nadie sale de ellos: ni los voladores por encima de los
## muros ni las bestias con sus saltos. Tamaño cero = sin límite (salas de pruebas).
static var bounds := AABB()
var _path := PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3.INF
var _path_timer := 0.0
var stuck_time := 0.0        # segundos seguidos intentando moverse sin conseguirlo
var relocations := 0

# Percepción. La línea de visión se comprueba cada ~0,15 s (escalonado entre enemigos)
# en vez de en cada fotograma, para ahorrar rayos en móvil.
var aware := false                # ha detectado al jugador
var last_seen_pos := Vector3.ZERO
var time_since_seen := 999.0
var _sees := false
var _sight_timer := 0.0
var anim_time := 0.0              # reloj para las animaciones procedurales
var bob := Vector3.ZERO           # desplazamiento de la animación (pasos), se suma a la sacudida
var _dying := -1.0

# Estadísticas para pruebas.
var attacks_started := 0
var damage_taken := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = WeaponController.LAYER_ENEMY
	# No atraviesa paredes ni al jugador. Entre enemigos no chocan: en grupo se atascarían
	# en pasillos y rampas (lo vimos en las pruebas de la Fundición).
	collision_mask = WeaponController.LAYER_WORLD | WeaponController.LAYER_PLAYER
	visual = Node3D.new()
	add_child(visual)
	_build()
	health = max_health
	if not limbs.is_empty():
		Dismember.prepare(self)
		if Wounds.instance:
			Wounds.instance.prepare(self)
	_sight_timer = randf() * 0.15
	anim_time = randf() * 10.0


## Construye malla y colisiones. Lo implementa cada enemigo.
func _build() -> void:
	pass


## Comportamiento. Lo implementa cada enemigo.
func _ai(_delta: float) -> void:
	pass


## Multiplicador extra de daño (p. ej. vulnerable mientras carga un ataque).
func vulnerable_multiplier() -> float:
	return 1.0


# ------------------------------------------------------------------ construcción

func make_mat(c: Color, emissive := 0.15, metallic := 0.0, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	m.emission_enabled = true
	m.emission = c * emissive
	_mats.append(m)
	_glow[m] = c * emissive
	return m


## Material que brilla (ojos, núcleos, cañones). energy multiplica el color.
func glow_mat(c: Color, energy := 1.5) -> StandardMaterial3D:
	return make_mat(c, energy)


## Cambia el brillo base de un material (avisos de ataque). El destello de impacto se suma.
func set_glow(m: StandardMaterial3D, c: Color) -> void:
	if _glow[m] != c:
		_glow[m] = c
		_glow_dirty = true


static func cylinder(r_top: float, r_bottom: float, h: float, seg := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


static func prism(size: Vector3) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = size
	return m


## Nodo pivote para animar una parte (pierna, brazo, mandíbula) girándola.
func add_pivot(pos: Vector3, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent else visual).add_child(n)
	return n


# ------------------------------------------------------------------ cuerpo por partes

## Partes separables del cuerpo (nombre -> pivote en su articulación): "torso", "head",
## "arm_l", "forearm_l", "leg_l", "shin_l", "weapon"... Cada una es una pieza cerrada que
## arrastra a las que cuelgan de ella, lista para el futuro sistema de desmembramiento.
var parts: Dictionary = {}
var _pieces: Dictionary = {}      # pivote -> {material: [[malla, transformación], ...]}
static var _baked: Dictionary = {}


func add_part(name: String, pos: Vector3, parent: Node3D = null) -> Node3D:
	var n := add_pivot(pos, parent)
	n.name = name
	parts[name] = n
	return n


## Parte alargada (brazo) que va de un punto a otro, en coordenadas de `parent`. Su eje -Y
## apunta al segundo punto.
func add_limb(name: String, from: Vector3, to: Vector3, parent: Node3D) -> Node3D:
	var n := add_part(name, from, parent)
	n.basis = limb_basis(to - from)
	return n


## Antebrazo: sigue al brazo `upper` desde el codo hasta la mano (puntos en el espacio del brazo entero).
func add_forelimb(name: String, elbow: Vector3, hand: Vector3, upper: Node3D) -> Node3D:
	var n := add_part(name, upper.transform.affine_inverse() * elbow, upper)
	n.basis = upper.basis.inverse() * limb_basis(hand - elbow)
	return n


static func limb_basis(dir: Vector3) -> Basis:
	var y := -dir.normalized()
	var x := y.cross(Vector3.BACK).normalized() if absf(y.z) < 0.95 else Vector3.RIGHT
	return Basis(x, y, x.cross(y).normalized())


## Anota una pieza (solo mallas de LowPoly) de una parte. bake_pieces() las une.
func piece(part: Node3D, mesh: Mesh, pos: Vector3, mat: StandardMaterial3D, rot := Vector3.ZERO) -> void:
	if not _pieces.has(part):
		_pieces[part] = {}
	if not _pieces[part].has(mat):
		_pieces[part][mat] = []
	_pieces[part][mat].append([mesh, Transform3D(Basis.from_euler(rot), pos)])


## Une las piezas de cada parte que comparten material en una sola malla (menos llamadas de
## dibujo en el móvil). Se calcula una vez por tipo de enemigo y luego se reutiliza.
func bake_pieces(kind: String) -> void:
	var i := 0
	for part: Node3D in _pieces:
		for mat: StandardMaterial3D in _pieces[part]:
			var key := "%s%d" % [kind, i]
			i += 1
			if not _baked.has(key):
				var st := SurfaceTool.new()
				for p: Array in _pieces[part][mat]:
					st.append_from(p[0], 0, p[1])
				_baked[key] = st.commit()
			add_mesh(_baked[key], Vector3.ZERO, mat, part)
	_pieces.clear()


# ------------------------------------------------------------------ desmembramiento

## Partes que puede perder (ver scripts/gore/dismember.gd). Las declara cada enemigo con add_cut().
var limbs: Dictionary = {}
var lost_limbs: Dictionary = {}
var limb_damage: Dictionary = {}
## Volumen del torso: un disparo que lo toca antes que a una extremidad no la daña.
var body_zone: Dictionary = {}
## Parte de su velocidad que conserva según las piernas que le quedan (0 = no se desplaza).
var mobility := 1.0
var _drop := 0.0                  # cuánto ha bajado el cuerpo al quedarse sin piernas
var _drop_goal := 0.0


## Declara una parte separable. De a hasta b (en el espacio de `node`) con radio r es donde se la
## puede alcanzar; tough = daño que aguanta, en fracción de la vida máxima. Opciones:
##   slice/cut: nodo que se corta y a qué distancia de la articulación (deja un muñón)
##   stump/stump_r: sitio y radio del corte si no hay slice (+Y sale del cuerpo). 0 = sin muñón
##   along: otros nodos que se van con ella   parent: parte de la que cuelga   mass: kg
func add_cut(id: String, node: Node3D, a: Vector3, b: Vector3, r: float, tough: float, opts := {}) -> void:
	var d := {"node": node, "a": a, "b": b, "r": r, "tough": tough, "slice": null, "cut": 0.0, "stump": Transform3D.IDENTITY,
		"stump_r": 0.0, "piece_gap": 0.0, "along": [], "parent": "", "mass": 3.0}
	d.merge(opts, true)
	if d["slice"]:
		d["stump"] = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -float(d["cut"]), 0))
	limbs[id] = d


## Extremidad de dos tramos cortada por arriba (`upper`) o por la articulación (`lower`).
func add_cut_pair(ids: Array, upper: Node3D, lower: Node3D, l1: float, l2: float, r: float, cuts: Array, toughs: Array, along: Array = [], root: Node3D = null) -> void:
	var node := root if root else upper
	var xf := Transform3D.IDENTITY if root == null else upper.transform
	add_cut(ids[0], node, xf * Vector3(0, -cuts[0], 0), xf * Vector3(0, -l1, 0), r, toughs[0], {"slice": upper, "cut": cuts[0], "stump_r": r * 0.72, "along": along})
	add_cut(ids[1], lower, Vector3(0, -cuts[1], 0), Vector3(0, -l2, 0), r * 0.9, toughs[1], {"slice": lower, "cut": cuts[1], "stump_r": r * 0.62, "along": along, "parent": ids[0], "mass": 2.0})


## La conserva: ni se ha soltado ella ni aquello de lo que cuelga.
func has_limb(id: String) -> bool:
	if not limbs.has(id) or lost_limbs.has(id):
		return false
	var up: String = limbs[id]["parent"]
	return up == "" or has_limb(up)


func hangs_from(id: String, from: String) -> bool:
	var up: String = limbs[id]["parent"]
	return up != "" and (up == from or hangs_from(up, from))


func lose_limb(id: String) -> void:
	lost_limbs[id] = true
	if alive:
		_on_limb_lost(id)


## Qué deja de poder hacer. Lo implementa cada enemigo.
func _on_limb_lost(_id: String) -> void:
	pass


func has_leg(side: String) -> bool:
	return has_limb("shin_" + side)


func has_arm(side: String) -> bool:
	return has_limb("forearm_" + side)


## Movilidad de los de dos piernas: con una va a saltos; sin ninguna queda sentado en el suelo.
func _update_legs(sit_drop: float) -> void:
	var n := int(has_leg("l")) + int(has_leg("r"))
	mobility = [0.0, 0.35, 1.0][n]
	if n == 0:
		sink(sit_drop)


## Baja el cuerpo y, con él, las zonas de impacto (el punto débil sigue donde se ve).
func sink(d: float) -> void:
	if d <= _drop_goal:
		return
	var more := d - _drop_goal
	_drop_goal = d
	for cs in find_children("*", "CollisionShape3D", false, false):
		if cs == weak_shape:
			cs.position.y -= more
		elif cs.shape is CapsuleShape3D:
			var h: float = maxf(cs.shape.height - more, cs.shape.radius * 2.0)
			cs.position.y -= (cs.shape.height - h) * 0.5
			cs.shape.height = h
		elif cs.shape is BoxShape3D:
			cs.shape.size.y -= more
			cs.position.y -= more * 0.5


## Postura de los de dos piernas heridos. Se llama al final de su _animate(): sustituye a los pasos.
func _pose_legs(freq: float) -> void:
	var l := has_leg("l")
	var r := has_leg("r")
	if l and r:
		return
	if not l and not r:
		# Sentado: los muñones hacia delante y el tronco se balancea.
		for s: String in ["l", "r"]:
			parts["leg_" + s].rotation.x = lerpf(parts["leg_" + s].rotation.x, 1.35, 0.15)
			parts["shin_" + s].rotation.x = 0.0
		visual.rotation.z = lerpf(visual.rotation.z, sin(anim_time * 2.3) * 0.05, 0.1)
		bob.y = 0.0
		return
	# A la pata coja: salta sobre la pierna que queda, inclinado hacia ella.
	var keep := "l" if l else "r"
	var gone := "r" if l else "l"
	var k := clampf(Vector2(velocity.x, velocity.z).length(), 0.0, 1.0)
	var hop := absf(sin(anim_time * freq))
	parts["leg_" + keep].rotation.x = 0.12 + (hop - 0.4) * 0.45 * k
	parts["shin_" + keep].rotation.x = -0.24 - (1.0 - hop) * 0.3 * k
	parts["leg_" + gone].rotation.x = lerpf(parts["leg_" + gone].rotation.x, 0.3 - hop * 0.25 * k, 0.2)
	parts["shin_" + gone].rotation.x = 0.0
	visual.rotation.z = lerpf(visual.rotation.z, 0.11 if l else -0.11, 0.12) + sin(anim_time * 3.1) * 0.004
	bob.y = hop * 0.13 * k - 0.02


# ------------------------------------------------------------------ avisos de ataque

static var _warn_mat: StandardMaterial3D
static var _laser_mat: StandardMaterial3D


static func _warn_material() -> StandardMaterial3D:
	if _warn_mat == null:
		_warn_mat = StandardMaterial3D.new()
		_warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warn_mat.albedo_color = Color(1, 0.12, 0.05, 0.45)
		_warn_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _warn_mat


## Láser de puntería (Ejecutor): una barra fina sin sombreado, fuera de la jerarquía.
func make_laser(c := Color(1, 0.05, 0.05)) -> MeshInstance3D:
	if _laser_mat == null or _laser_mat.albedo_color != c:
		_laser_mat = StandardMaterial3D.new()
		_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_laser_mat.albedo_color = c
	var mi := MeshInstance3D.new()
	mi.mesh = box(Vector3(1, 1, 1))
	mi.material_override = _laser_mat
	mi.top_level = true
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func set_laser(mi: MeshInstance3D, from: Vector3, to: Vector3, width: float) -> void:
	var d := to - from
	var l := d.length()
	if l < 0.01:
		mi.visible = false
		return
	mi.visible = true
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	mi.global_transform = Transform3D(Basis.looking_at(d, up), from + d * 0.5)
	mi.scale = Vector3(width, width, l)


## Anillo rojo en el suelo que marca el alcance de un ataque de área.
func make_ground_warning(r: float) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.25
	tm.outer_radius = r
	tm.rings = 32
	tm.ring_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = _warn_material()
	mi.top_level = true
	mi.visible = false
	mi.scale = Vector3(1, 0.05, 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func add_mesh(mesh: Mesh, pos: Vector3, mat: StandardMaterial3D, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	(parent if parent else visual).add_child(mi)
	return mi


func add_shape(shape: Shape3D, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	add_child(cs)
	return cs


static func sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 5
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


# ------------------------------------------------------------------ daño

func _shape_node(shape_idx: int) -> Node:
	if shape_idx < 0:
		return null
	var owner_id := shape_find_owner(shape_idx)
	return shape_owner_get_owner(owner_id) if owner_id >= 0 else null


## Daño de un impacto directo. Devuelve {dealt, crit, killed, blocked}.
func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if not alive:
		return {}
	var node := _shape_node(shape_idx)
	if shield_shape and node == shield_shape:
		if Fx.instance:
			Fx.instance.spark(point, Color(0.5, 0.8, 1.0), 1.3)
		Sfx.play("hit", 0.6, -4.0)
		return {"blocked": true}
	var crit := _is_weak(node)
	var armored := not crit and armor_multiplier < 1.0
	var dmg := amount * (crit_multiplier if crit else armor_multiplier) * vulnerable_multiplier()
	if Fx.instance:
		# El impacto normal (sangre o metal) lo pone Gore; aquí solo los avisos de crítico y blindaje.
		if crit:
			Fx.instance.spark(point, Color(1, 1, 1), 1.2)
		elif armored:
			Fx.instance.spark(point, Color(0.7, 0.7, 0.75), 0.7)  # chispa gris: rebota en el blindaje
	Sfx.play("crit" if crit else ("armor" if armored else "hit"))
	var res := _take(dmg, point, crit)
	res["armored"] = armored
	return res


## Puntos débiles: weak_shape y, si el enemigo tiene varios, los de weak_shapes.
var weak_shapes: Array[CollisionShape3D] = []


func _is_weak(node: Node) -> bool:
	if node == null:
		return false
	return node == weak_shape or weak_shapes.has(node)


## Daño en área (explosiones): ignora escudos y puntos débiles; el blindaje sí lo reduce.
func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if not alive:
		return {}
	return _take(amount * armor_multiplier * vulnerable_multiplier(), point, false)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	if not aware and player:
		# Recibir un disparo le hace detectar al jugador aunque no lo viera.
		aware = true
		last_seen_pos = player.global_position
	health -= dmg
	damage_taken += dmg
	_flash = 0.12
	_jolt = (global_position - point).normalized() * 0.12
	_on_damaged(dmg)
	var dead := health <= 0.0
	if dead:
		die()
	return {"dealt": dmg, "crit": crit, "killed": dead}


func _on_damaged(_dmg: float) -> void:
	pass


## Muerte: deja de colisionar al instante (las balas lo atraviesan), avisa a la arena y
## reproduce una animación corta (se desploma, chisporrotea y estalla). No bloquea nada.
func die() -> void:
	if not alive:
		return
	alive = false
	remove_from_group("enemies")
	add_to_group("dying_enemies")
	set_physics_process(true)  # la animación de muerte corre aunque estuviera congelado
	collision_layer = 0
	collision_mask = WeaponController.LAYER_WORLD
	if Fx.instance and death_burst:
		Fx.instance.burst(global_position + Vector3(0, radius, 0), color, 8, 6.0)
	Sfx.play("kill")
	Sfx.play(death_sound, 1.0, -3.0)
	_on_death()
	killed.emit(self)
	_dying = 0.0


## Para apagar láseres, avisos, etc. al morir.
func _on_death() -> void:
	pass


## Animación de muerte por defecto: se inclina y cae, se hunde un poco y se apaga.
## k va de 0 a 1. Los voladores caen por gravedad (ver _physics_process).
func _death_anim(k: float) -> void:
	visual.rotation.x = -k * 1.4
	visual.position.y = -k * 0.4 * radius - _drop
	var dim := 1.0 - k
	for m: StandardMaterial3D in _mats:
		m.emission = Color(1, 0.5, 0.2) * (1.0 - k) * 0.8 + (_glow[m] as Color) * dim


func _finish_death() -> void:
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, radius * 0.5, 0), Color(1, 0.4, 0.1), 10, 7.0)
	queue_free()


# ------------------------------------------------------------------ percepción

func eye_position() -> Vector3:
	return global_position + Vector3(0, radius, 0)


func player_target() -> Vector3:
	return player.global_position + Vector3(0, 1.0, 0)


func distance_to_player() -> float:
	return global_position.distance_to(player.global_position)


## Línea de visión hacia el jugador (solo la geometría del mundo la bloquea): no ve a
## través de paredes. Se usa el resultado guardado; se renueva cada ~0,15 s.
func can_see_player() -> bool:
	return _sees


func _raw_can_see() -> bool:
	if player == null:
		return false
	if eye_position().distance_to(player_target()) > sight_range:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye_position(), player_target(), WeaponController.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _update_perception(delta: float) -> void:
	_sight_timer -= delta
	time_since_seen += delta
	if _sight_timer <= 0.0:
		_sight_timer = 0.15
		_sees = _raw_can_see()
		if _sees:
			aware = true
			last_seen_pos = player.global_position
			time_since_seen = 0.0


## Fuerza a renovar la visión ya (para pruebas y tras teletransportes).
func refresh_sight() -> void:
	_sight_timer = 0.0
	_update_perception(0.0)


func flat_dir_to_player() -> Vector3:
	return flat_dir_to(player.global_position)


## Dirección hacia un punto, pasando por la puerta si hay un muro largo en medio.
func flat_dir_to(goal: Vector3) -> Vector3:
	var d := goal - global_position
	var via := _nav_point(goal)
	if via == Vector3.INF:
		via = _doorway_target(goal)
	if via != Vector3.INF:
		d = via - global_position
	d.y = 0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


## Siguiente punto del camino por el mapa de navegación (rampas, escaleras, rodeos de
## varias salas). INF si no hay mapa, si vuela o si ya va en línea recta.
func _nav_point(goal: Vector3) -> Vector3:
	if not nav_map.is_valid() or not uses_gravity:
		return Vector3.INF
	_path_timer -= get_physics_process_delta_time()
	if _path_timer <= 0.0 or goal.distance_to(_path_goal) > 2.5:
		_path_timer = 0.35 + randf() * 0.2
		_path_goal = goal
		var from := NavigationServer3D.map_get_closest_point(nav_map, global_position)
		var to := NavigationServer3D.map_get_closest_point(nav_map, goal)
		_path = NavigationServer3D.map_get_path(nav_map, from, to, true)
		_path_i = 1
	while _path_i < _path.size():
		var wp := _path[_path_i]
		if Vector2(wp.x - global_position.x, wp.z - global_position.z).length() > 0.9:
			break
		_path_i += 1
	if _path_i >= _path.size() - 1:
		return Vector3.INF if _path_i >= _path.size() else _path[_path_i]
	return _path[_path_i]


func _doorway_target(goal: Vector3) -> Vector3:
	for door: Dictionary in doorways:
		var zc: float = door["z"]
		var margin: float = float(door.get("approach", float(door["half"]) + 1.5))
		var me := global_position.z - zc
		var him := goal.z - zc
		if signf(me) == signf(him) or absf(me) < 0.01:
			continue
		var x_min: float = door["x_min"] + 1.0
		var x_max: float = door["x_max"] - 1.0
		var x := global_position.x
		if x >= x_min and x <= x_max:
			# Ya está frente al hueco: lo cruza recto.
			return Vector3((x_min + x_max) * 0.5 if absf(me) > margin else x, 0, goal.z)
		return Vector3((x_min + x_max) * 0.5, 0, zc + signf(me) * margin)
	return Vector3.INF


## Dirección para perseguir al jugador rodeando paredes: si choca de frente contra una pared,
## la bordea por un lado hasta pasarla; si se atasca en una esquina, cambia de lado.
func chase_dir(delta: float) -> Vector3:
	return nav_dir(flat_dir_to_player(), delta)


## Va hacia un punto (p. ej. donde vio al jugador por última vez) rodeando paredes.
func go_to_dir(target: Vector3, delta: float) -> Vector3:
	var d := target - global_position
	d.y = 0
	return nav_dir(flat_dir_to(target) if d.length() > 0.01 else Vector3.ZERO, delta)


## Dirección de búsqueda: si ve al jugador, hacia él; si no, hacia donde lo vio por última
## vez (no sabe dónde está a través de las paredes). Sin haberlo visto nunca, se queda quieto.
func hunt_dir(delta: float) -> Vector3:
	if can_see_player():
		return chase_dir(delta)
	if not aware:
		return Vector3.ZERO
	if global_position.distance_to(last_seen_pos) < 1.5 or time_since_seen > 8.0:
		# Llegó y no lo encuentra: lo busca hacia donde está (como si lo oyera), sin atajos.
		return chase_dir(delta)
	return go_to_dir(last_seen_pos, delta)


func nav_dir(want: Vector3, delta: float) -> Vector3:
	if want == Vector3.ZERO:
		return want
	if _direct_time > 0.0:
		_direct_time -= delta
		return want
	if is_on_wall():
		var n := get_wall_normal()
		n.y = 0.0
		if n.length() > 0.1:
			n = n.normalized()
			if want.dot(n) < -0.25:
				var tangent := n.cross(Vector3.UP).normalized()
				if _side == 0.0:
					_side = 1.0 if randf() < 0.5 else -1.0
				if _detour_time <= 0.0 or _detour.dot(n) < -0.1:
					_detour = tangent * _side
				_detour_time = 0.7
				_detour_n = n
	if stuck_time > 0.5 and _detour_time <= 0.0:
		# Atascado sin pared delante (p. ej. bajo una rampa): se aparta hacia un lado.
		if _side == 0.0:
			_side = 1.0 if randf() < 0.5 else -1.0
		_detour = (want.cross(Vector3.UP) * _side - want * 0.5).normalized()
		_detour_time = 0.8
		stuck_time = 0.0
	elif stuck_time > 1.2:
		_side = -_side
		_detour = -_detour
		stuck_time = 0.0
	if _detour_time > 0.0:
		_detour_time -= delta
		# Sigue rodeando mientras la pared siga delante del camino que quiere: si no, con la
		# aceleración limitada se quedaría yendo y viniendo junto a la pared sin avanzar.
		if _detour_time <= 0.05 and _detour_n != Vector3.ZERO and want.dot(_detour_n) < -0.25 and _wall_ahead(-_detour_n):
			_detour_time = 0.3
		# En una esquina (dos paredes a la vez): si el rodeo empuja contra alguna, el otro lado.
		if _pushes_into_wall(_detour):
			if not _pushes_into_wall(-_detour):
				_detour = -_detour
				_side = -_side
			else:
				_detour = (-want).normalized()
		return _detour
	return want


var _detour_n := Vector3.ZERO


## ¿Hay pared a menos de 1,2 m en esa dirección? (un rayo; solo al acabar un rodeo)
func _wall_ahead(dir: Vector3) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir.normalized() * (radius + 1.2), WeaponController.LAYER_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _pushes_into_wall(dir: Vector3) -> bool:
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		n.y = 0.0
		if n.length() > 0.5 and dir.dot(n.normalized()) < -0.3:
			return true
	return false


## Para moverse de lado o retroceder sin quedarse empujando una pared: la dirección pedida o,
## si está tapada, la más parecida que esté libre. Se decide cada 0,3 s, sin temblores.
func open_dir(want: Vector3, delta: float) -> Vector3:
	if want.length() < 0.01:
		return Vector3.ZERO
	_open_timer -= delta
	if _open_timer <= 0.0:
		_open_timer = 0.3
		_open_angle = INF
		for a: float in [0.0, 0.8, -0.8, 1.6, -1.6]:
			if not _wall_ahead(want.rotated(Vector3.UP, a)):
				_open_angle = a
				break
	return Vector3.ZERO if _open_angle == INF else want.rotated(Vector3.UP, _open_angle)


var _open_timer := 0.0
var _open_angle := 0.0


## En grupo: se aparta un poco de los compañeros que tiene encima. Entre enemigos no chocan
## (se atascarían en los pasillos), así que esto evita que se amontonen en el mismo sitio.
func spread_out(move: Vector3, delta: float) -> Vector3:
	_sep_timer -= delta
	if _sep_timer <= 0.0:
		_sep_timer = 0.2
		_sep = Vector3.ZERO
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Enemy
			if e == null or e == self or absf(e.global_position.y - global_position.y) > 1.5:
				continue
			var d := global_position - e.global_position
			d.y = 0.0
			var room := radius + e.radius + 0.8
			var l := d.length()
			if l >= room:
				continue
			var away := d / l if l > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, float(get_instance_id() % 63) * 0.1)
			_sep += away * (1.0 - l / room)
	if _sep == Vector3.ZERO or _detour_time > 0.0:
		return move
	return (move + _sep).limit_length(maxf(move.length(), 0.5))


var _sep := Vector3.ZERO
var _sep_timer := 0.0


# ------------------------------------------------------------------ mejora del Dron de apoyo

## Multiplica la velocidad de ataque (recargas y cadencia) y la precisión. Los avisos de
## ataque duran siempre lo mismo, para que se sigan pudiendo esquivar.
var boost := 1.0
var booster: Enemy = null
## Prioridad para el Dron (0 = no se puede potenciar).
var boost_priority := 0


func set_boost(by: Enemy, amount: float) -> void:
	booster = by
	boost = amount if by else 1.0


## Donde apunta: al pecho del jugador si lo ve; si no, a donde lo vio por última vez.
func aim_target() -> Vector3:
	return player_target() if can_see_player() else last_seen_pos + Vector3(0, 1.0, 0)


func face(dir: Vector3, max_turn: float) -> void:
	if dir.length() < 0.01:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = rotate_toward(rotation.y, target_yaw, max_turn)


# ------------------------------------------------------------------ bucle

func _physics_process(delta: float) -> void:
	if _dying >= 0.0:
		_dying += delta
		var k := clampf(_dying / death_time, 0.0, 1.0)
		velocity.x = move_toward(velocity.x, 0.0, delta * 20.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 20.0)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		_death_anim(k)
		if k >= 1.0:
			_finish_death()
		return
	if not alive or player == null:
		return
	anim_time += delta
	_update_perception(delta)
	if uses_gravity and not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _stagger > 0.0:
		# Aturdido por un golpe: sale despedido y no actúa.
		_stagger -= delta
		velocity.x = _knock.x
		velocity.z = _knock.z
		_knock = _knock.move_toward(Vector3.ZERO, delta * 30.0)
	else:
		var prev := Vector2(_h_vel.x, _h_vel.y)
		_ai(delta)
		if mobility < 1.0:
			velocity.x *= mobility
			velocity.z *= mobility
		# Aceleración limitada: sin giros ni frenazos instantáneos (salvo ataques rápidos,
		# que ya se anuncian antes con su aviso).
		if not burst_move:
			var want := Vector2(velocity.x, velocity.z)
			# Rodeando una pared o atascado: maniobra sin suavizar (como antes), para no
			# quedarse yendo y viniendo junto al obstáculo.
			var a := INF if _detour_time > 0.0 or is_on_wall() or stuck_time > 0.3 else accel
			var cur := want if a == INF else prev.move_toward(want, a * delta)
			velocity.x = cur.x
			velocity.z = cur.y
		burst_last = burst_move
		burst_move = false
	set_collision_mask_value(2, blocks_player)  # capa 2 = jugador
	if _stagger <= 0.0:
		_guard_ledge()
	var wanted := Vector2(velocity.x, velocity.z).length()
	var before := global_position
	move_and_slide()
	_keep_in_bounds()
	_h_vel = Vector2(velocity.x, velocity.z)
	_track_stuck(delta, wanted, before)
	# Reacción visual al impacto: destello y pequeña sacudida (sin aturdir).
	if _flash > 0.0:
		_flash -= delta
		_glow_dirty = true
	if _glow_dirty:
		var k := clampf(_flash / 0.12, 0.0, 1.0)
		for m: StandardMaterial3D in _mats:
			m.emission = (_glow[m] as Color) + Color(1, 1, 1) * k * 1.5
		_glow_dirty = false
	_jolt = _jolt.move_toward(Vector3.ZERO, delta * 1.5)
	_drop = move_toward(_drop, _drop_goal, delta * 4.0)
	visual.position = _jolt + bob - Vector3(0, _drop, 0)
	if global_position.y < -30.0:
		die()


## Devuelve al enemigo dentro de los límites del mapa si se ha salido (y anula la velocidad
## hacia fuera).
func _keep_in_bounds() -> void:
	if bounds.size == Vector3.ZERO:
		return
	var p := global_position
	var lo := bounds.position + Vector3(1.5, 0, 1.5)
	var hi := bounds.end - Vector3(1.5, 1.5, 1.5)
	var q := Vector3(clampf(p.x, lo.x, hi.x), minf(p.y, hi.y), clampf(p.z, lo.z, hi.z))
	if q != p:
		if q.x != p.x:
			velocity.x = 0.0
		if q.z != p.z:
			velocity.z = 0.0
		if q.y != p.y:
			velocity.y = minf(velocity.y, 0.0)
		global_position = q


## Aceleración máxima en m/s²: cambios de dirección fluidos y previsibles.
var accel := 45.0
## true durante un fotograma = movimiento instantáneo (embestidas ya avisadas).
var burst_move := false
var burst_last := false        # si el último fotograma fue un movimiento instantáneo (pruebas)
## false = puede pasar a través del jugador (p. ej. el salto del Desgarrador por encima).
var blocks_player := true
var _h_vel := Vector2.ZERO

var _stagger := 0.0
var _knock := Vector3.ZERO
var interrupts := 0
## Los enemigos muy pesados (Verdugo) no se dejan empujar ni interrumpir.
var heavy := false


## Golpe cuerpo a cuerpo: empuja y aturde. Si estaba preparando un ataque, lo interrumpe.
func knockback(vel: Vector3, stagger: float) -> void:
	if not alive:
		return
	if heavy:
		_jolt += vel.normalized() * 0.15
		return
	_knock = Vector3(vel.x, 0, vel.z)
	if vel.y > 0.0 and uses_gravity:
		velocity.y = vel.y
	if stagger > 0.0:
		_stagger = maxf(_stagger, stagger)
		if _on_interrupt():
			interrupts += 1


## Lo deja clavado en el sitio (llamas del Infierno líquido): no se mueve ni ataca, sin empujarlo.
## Funciona también con los pesados. Cancela el ataque que estuviera preparando.
func immobilize(t: float) -> void:
	if not alive:
		return
	_knock = Vector3.ZERO
	velocity.x = 0.0
	velocity.z = 0.0
	if not uses_gravity:
		velocity.y = 0.0
	if _stagger <= 0.0 and _on_interrupt():
		interrupts += 1
	_stagger = maxf(_stagger, t)


## Cancela el ataque en preparación (avisos y láseres incluidos). true si había alguno.
func _on_interrupt() -> bool:
	return false


func is_staggered() -> bool:
	return _stagger > 0.0


## No se tira al vacío ni a la lava por su cuenta: si delante no hay suelo a menos de
## 6 m de caída, o el suelo está en una zona de lava, frena en el borde (un empujón del
## jugador sí puede tirarlo). Los desniveles normales los sigue bajando.
func _guard_ledge() -> void:
	if not uses_gravity or not is_on_floor():
		return
	var h := Vector3(velocity.x, 0, velocity.z)
	var sp := h.length()
	if sp < 0.5:
		return
	var ahead := global_position + h / sp * clampf(sp * 0.15, 0.7, 1.8)
	var q := PhysicsRayQueryParameters3D.create(ahead + Vector3(0, 0.6, 0), ahead + Vector3(0, -6.0, 0), 1)
	q.exclude = [get_rid()]
	q.hit_from_inside = true  # delante hay un escalón o muro: no es un borde
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var safe := not hit.is_empty()
	if safe:
		var at: Vector3 = hit["position"] + Vector3(0, 0.3, 0)
		for box: AABB in hazard_boxes:
			if box.has_point(at):
				safe = false
				break
	if not safe:
		velocity.x = 0.0
		velocity.z = 0.0


## Detecta si lleva rato sin avanzar. Último recurso: si sigue atascado 5 s y el jugador
## no lo ve (o 10 s aunque lo vea), reaparece en un punto de aparición (sin que se note).
var _no_progress := 0.0
var _loop_from := Vector3.INF
var _loop_time := 0.0
var _loop_detour := 0.0
var _direct_time := 0.0
var _home := Vector3.INF


func _track_stuck(delta: float, wanted: float, before: Vector3) -> void:
	if _home == Vector3.INF and is_on_floor():
		_home = global_position
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	if wanted > 1.0 and moved < wanted * 0.25:
		stuck_time += delta
		_no_progress += delta
	else:
		stuck_time = maxf(stuck_time - delta * 2.0, 0.0)
		_no_progress = maxf(_no_progress - delta, 0.0)
	# Yendo y viniendo: se mueve en cada paso, pero rodeando un obstáculo no sale del sitio (p. ej.
	# entre un contenedor y la pared). Deja de rodear un segundo y va recto por el camino.
	_loop_time += delta
	if wanted > 1.0 and _detour_time > 0.0:
		_loop_detour += delta
	if _loop_time >= 1.5:
		if _loop_detour > 1.0 and global_position.distance_to(_loop_from) < 1.2:
			_direct_time = 1.0
			_detour_time = 0.0
			_side = 0.0
			_no_progress += 3.0
		_loop_from = global_position
		_loop_time = 0.0
		_loop_detour = 0.0
	if (_no_progress > 5.0 and not can_see_player()) or _no_progress > 10.0:
		_no_progress = 0.0
		relocations += 1
		if Arena.spawn_list.is_empty():
			# Niveles de campaña: vuelve a donde apareció.
			if _home != Vector3.INF:
				global_position = _home
		else:
			global_position = Arena.spawn_list[randi() % Arena.spawn_list.size()]
		velocity = Vector3.ZERO
