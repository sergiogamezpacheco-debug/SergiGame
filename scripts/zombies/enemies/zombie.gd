class_name Zombie
extends Enemy
## Base de todos los zombis: elegir objetivo, verlo o notarlo, buscarlo, perseguirlo por la navegación, abrir puertas,
## entrar por las ventanas y atacar. Hereda de Enemy, así que las armas, la sangre, las heridas y los
## desmembramientos funcionan igual que en la campaña.
##
## Cada tipo cambia lo suyo: el cuerpo (_make_body), las animaciones (_animate) y, si acaso, un ataque (_attack_move).
## Los números están en ZombieTypes.
##
## OBJETIVOS: cualquier nodo del grupo "player" o "zombie_targets" (los civiles) con take_damage(daño, desde). Si tienen can_be_targeted() y devuelve false, dejan de contar.

enum State { IDLE, INVESTIGATE, CHASE, ATTACK, CROSS, STUNNED, DEAD }
const STATE_NAMES := ["reposo", "investigación", "persecución", "ataque", "entrada", "aturdimiento", "muerte"]
const STEP := 0.42
const TARGET_GROUP := "zombie_targets"

static var _models: Dictionary = {}
## Las pruebas fijan aquí qué parte trepa (-1 = la de cada tipo). A los que no saben nunca les afecta.
static var climb_share := -1.0

## PARTIDAS EN GRUPO: uno de los móviles (el anfitrión) mueve a los zombis de verdad; en los demás son marionetas (`puppet`):
## van donde dice el anfitrión, se animan igual y los golpes que reciben se le mandan a él (`relay`). Los lleva CoopMatch.
static var relay := Callable()    # (zombi, qué, valores)
## Mientras se repiten los disparos de otro jugador, que solo son para verlos, nada les hace daño.
static var muted := false
var puppet := false
var net_id := 0

var type := "normal"
var def: Dictionary
var state := State.IDLE
var target: Node3D
var crawling := false             # sin una pierna: se arrastra
var goal := Vector3.INF           # adonde va cuando no ve a nadie
var attack: Dictionary = {}
var portal: ZombiePortal
var hits := 0                     # ataques que han acertado (pruebas)
var planks_hit := 0               # golpes a tablones (pruebas)
var crossed := {"door": 0, "window": 0, "climb": 0}
var climber := false              # sabe trepar por las paredes
var scaling := false              # está en la pared (subiendo, bajando o colgado de una ventana)
var damage_scale := 1.0

var _left_prey := false           # ha dejado de perseguir a alguien por ese ruido
var lure_t := 0.0                 # segundos que le quedan distraído por un ruido

var _phase := ""                  # "windup", "strike", "recover" en un ataque; "kick", "scale", "break", "bash", "climb" en una entrada
var _t := 0.0
var _landed := false
var _high := false                # prefiere entrar por arriba
var _route := PackedVector3Array()
var _ri := 0
var _climb_speed := 0.0
var _climb_hurt := 0.0
var _grab := 0.0
var _cool: Dictionary = {}
var _notices := false
var _search := 0
var _search_from := Vector3.INF
var _pts := PackedVector3Array()
var _own := PackedInt64Array()
var _pi := 0
var _repath := 0.0
var _path_to := Vector3.INF
var _short := false               # el camino no llega hasta el objetivo
var _windows := 0.5               # qué parte de las ventanas tiene en cuenta: así no van todos a la misma
var _banned := 0
var _ban_t := 0.0
var _windows_used := {}            # ventanas que ha cruzado y cuándo (paso de física)
var _wait := 0.0
var _side_t := 0.0
var _side_dir := Vector3.ZERO
var _stuck := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _slot := 0.0
var _voice_t := 0.0
var _blind := 0.0                 # segundos golpeando una barricada sin notar a nadie detrás
var _flinch_t := 0.0
var fall_time := 0.75             # lo que tarda en caer al morir
var _speed := 0.0
var _stride := 0.0                # avance del paso, según lo que ha andado


func _init(p_type := "normal") -> void:
	type = p_type
	def = ZombieTypes.TYPES[type]


func _build() -> void:
	add_to_group("zombies")
	enemy_name = def["name"]
	max_health = def["health"]
	crit_multiplier = def["crit"]
	sight_range = def["sight"]
	radius = 0.42
	accel = 22.0
	color = Color(0.35, 0.03, 0.03)
	death_sound = ""
	death_burst = false
	death_time = 1.2 + ZombieTypes.CORPSE_TIME + 0.8
	floor_snap_length = 0.35
	_slot = randf_range(-0.9, 0.9)
	_windows = randf_range(0.35, 0.8)
	_voice_t = randf_range(1.0, 6.0)
	climber = randf() < (climb_share if climb_share >= 0.0 else float(def.get("climber", 0.0)))
	_high = climber and randf() < ZombieTypes.CLIMB_HIGH
	_make_body()


## Modelo, choques y partes separables. Lo pone cada familia.
func _make_body() -> void:
	pass


## Monta el .glb del tipo: un nodo por parte del cuerpo con su malla dentro.
func load_model(id: String) -> void:
	if not _models.has(id):
		var rows: Array = []
		var scene := (load("res://assets/models/zombies/%s.glb" % id) as PackedScene).instantiate()
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			rows.append([String(mi.name), String(mi.get_parent().name) if mi.get_parent() is MeshInstance3D else "", mi.position, mi.mesh])
		scene.free()
		_models[id] = rows
	var tint := randf_range(0.82, 1.08)
	var m := make_mat(Color(tint, tint * randf_range(0.96, 1.03), tint * randf_range(0.94, 1.03)), 0.0, 0.0, 0.9)
	m.albedo_texture = load("res://assets/models/zombies/%s_color.png" % id)
	if ResourceLoader.exists("res://assets/models/zombies/%s_orm.png" % id):
		var orm: Texture2D = load("res://assets/models/zombies/%s_orm.png" % id)
		m.roughness = 1.0
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 0.48        # por debajo de 0,5: las heridas de la carne siguen sangrando
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	for r: Array in _models[id]:
		var n := add_part(r[0], r[2], parts.get(r[1]))
		add_mesh(r[3], Vector3.ZERO, m, n)


func state_name() -> String:
	return STATE_NAMES[state]


# ------------------------------------------------------------------ objetivos

static func targets_in(tree: SceneTree) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for g: String in ["player", TARGET_GROUP]:
		for n in tree.get_nodes_in_group(g):
			if n is Node3D and valid_target(n) and not out.has(n):
				out.append(n)
	return out


static func valid_target(n: Variant) -> bool:
	if not is_instance_valid(n) or not (n as Node).is_inside_tree() or (n as Node).is_queued_for_deletion():
		return false
	if (n as Node).has_method("can_be_targeted") and not n.call("can_be_targeted"):
		return false
	if (n as Node).has_meta("riding"):
		return false                    # dentro del helicóptero
	return not "health" in n or float(n.get("health")) > 0.0


## ¿Tiene los pies en el suelo? De un jugador de otro móvil se sabe por lo que manda.
static func on_ground(n: Node3D) -> bool:
	if n is RemotePlayer:
		return (n as RemotePlayer).grounded
	return not n is CharacterBody3D or (n as CharacterBody3D).is_on_floor()


## Punto del cuerpo al que mira y ataca.
static func chest(n: Node3D) -> Vector3:
	return n.global_position + Vector3(0, 1.0, 0)


func eye_position() -> Vector3:
	return (parts["head"] as Node3D).global_position if parts.has("head") else global_position + Vector3(0, 1.5, 0)


## ¿Hay línea libre? Los cristales no tapan la vista, ni los tablones (se ve por las rendijas).
func sees_point(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye_position(), p, WeaponController.LAYER_WORLD)
	for i in 5:
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		if not hit["collider"] is FarmWindow and not hit["collider"] is BarricadePlank:
			return false
		q.exclude = q.exclude + [hit["rid"]]
	return false


func _sees_target(n: Node3D) -> bool:
	var p := chest(n)
	var d := p - eye_position()
	if d.length() > sight_range:
		return false
	if state == State.IDLE or state == State.INVESTIGATE:
		var look := -global_basis.z
		var flat := Vector3(d.x, 0, d.z)
		if flat.length() > 1.5 and look.angle_to(flat) > deg_to_rad(ZombieTypes.SIGHT_ANGLE):
			return false
	return sees_point(p)


func _update_perception(delta: float) -> void:
	time_since_seen += delta
	_sight_timer -= delta
	if target != null and not valid_target(target):
		_drop_target()
	if _sight_timer > 0.0:
		return
	_sight_timer = 0.15 + randf() * 0.05
	var best: Node3D = null
	var best_score := INF
	var best_sees := false
	for n in targets_in(get_tree()):
		var d := global_position.distance_to(n.global_position)
		if d > sight_range:
			continue
		if _left_prey and d > float(def["hear"]):
			continue
		var sees := _sees_target(n)
		if not sees and (d > float(def["hear"]) or absf(n.global_position.y - global_position.y) > 2.5):
			continue
		# El más cercano y a la vista; el que ya persigue tiene algo de ventaja, para no dudar entre dos.
		var score := d + (0.0 if sees else 6.0) - (3.0 if n == target else 0.0)
		if score < best_score:
			best_score = score
			best = n
			best_sees = sees
	_notices = best != null
	_sees = best_sees
	if best:
		if target != best or not aware:
			target = best
			if state == State.IDLE or state == State.INVESTIGATE:
				_voice("zombi_alerta", -2.0)
		aware = true
		last_seen_pos = best.global_position
		time_since_seen = 0.0


func _drop_target() -> void:
	target = null
	_sees = false
	_notices = false
	aware = false
	_sight_timer = 0.0
	if state == State.ATTACK or state == State.CHASE:
		_enter(State.INVESTIGATE if last_seen_pos != Vector3.ZERO else State.IDLE)
		goal = last_seen_pos


## Ha oído algo ahí (las cajas del ejército, un golpe, un disparo que le da): va a mirar.
func hear(at: Vector3) -> void:
	if not alive or state == State.CHASE or state == State.ATTACK:
		return
	goal = NavigationServer3D.map_get_closest_point(nav_map, at) if nav_map.is_valid() else at
	last_seen_pos = goal
	_search = 0
	_search_from = goal
	if state != State.CROSS and state != State.STUNNED:
		_enter(State.INVESTIGATE)


## Le llama la atención un ruido (una caja del ejército). Durante unos segundos nadie lo reorienta hacia la casa. false si está ocupado.
## Con `leave_prey`, deja incluso a quien persigue si no lo tiene cerca, y no vuelve a por nadie que no se le ponga al lado.
func lure(at: Vector3, seconds: float, leave_prey := false) -> bool:
	if not alive or state in [State.ATTACK, State.CROSS, State.STUNNED]:
		return false
	if state == State.CHASE:
		if not leave_prey or target == null or global_position.distance_to(target.global_position) < SupplyConfig.LURE_KEEP:
			return false
		target = null
		aware = false
		_enter(State.INVESTIGATE)
		_left_prey = true
	hear(at)
	lure_t = seconds
	return true


# ------------------------------------------------------------------ estados

func _enter(s: State) -> void:
	if state == State.CROSS and s != State.CROSS:
		_leave_portal()
	state = s
	_t = 0.0
	_phase = ""


func _ai(delta: float) -> void:
	_t += delta
	_ban_t -= delta
	lure_t -= delta
	if lure_t <= 0.0:
		_left_prey = false
	if _ban_t <= 0.0:
		_banned = 0
	for k: String in _cool:
		_cool[k] -= delta
	velocity.x = 0.0
	velocity.z = 0.0
	_talk(delta)
	match state:
		State.IDLE: _idle(delta)
		State.INVESTIGATE: _investigate(delta)
		State.CHASE: _chase(delta)
		State.ATTACK: _attacking(delta)
		State.CROSS: _crossing(delta)
		State.STUNNED: _enter(State.CHASE if target else State.INVESTIGATE)
	_speed = Vector2(velocity.x, velocity.z).length()


func _idle(delta: float) -> void:
	if target:
		_enter(State.CHASE)
		return
	# Da unos pasos de vez en cuando, sin alejarse.
	if goal != Vector3.INF:
		if _t > 6.0 or _go(goal, float(def["walk"]) * 0.7, delta):
			goal = Vector3.INF
			_t = 0.0
	elif _t > 5.0 + _slot * 2.0:
		goal = _ground_near(global_position, 4.0)
		_t = 0.0


func _investigate(delta: float) -> void:
	if target:
		_enter(State.CHASE)
		return
	if goal == Vector3.INF:
		_enter(State.IDLE)
		return
	if _phase == "look":
		# Mira a los lados antes de seguir buscando.
		face(-global_basis.z.rotated(Vector3.UP, sin(_t * 1.6) * 0.6), delta * 1.4)
		if _t > 1.8:
			_search += 1
			if _search > ZombieTypes.SEARCH_POINTS:
				goal = Vector3.INF
				_enter(State.IDLE)
			else:
				goal = _ground_near(_search_from if _search_from != Vector3.INF else global_position, 9.0)
				_enter(State.INVESTIGATE)
		return
	# Recién perdido va deprisa; después, andando.
	var fast := time_since_seen < 6.0 or _search == 0
	if _go(goal, float(def["run"]) * 0.75 if fast else float(def["walk"]), delta) or _t > 40.0:
		_phase = "look"
		_t = 0.0


func _chase(delta: float) -> void:
	if target == null:
		_enter(State.IDLE)
		return
	if time_since_seen > ZombieTypes.LOSE_AFTER:
		goal = last_seen_pos
		_search = 0
		_search_from = last_seen_pos
		target = null
		aware = false
		_enter(State.INVESTIGATE)
		return
	var to := target.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var a := _pick_attack(flat.length(), to.y)
	if not a.is_empty():
		_start_attack(a)
		return
	var there := target.global_position if time_since_seen < 1.0 else last_seen_pos
	# Cerca, cada uno busca su hueco alrededor en vez de amontonarse en la misma línea.
	if _sees and flat.length() < 5.0 and flat.length() > 1.0 and absf(to.y) < 1.0:
		there -= flat.normalized().rotated(Vector3.UP, _slot) * _reach() * 0.7
	if _go(there, float(def["run"]), delta):
		face(flat, delta * 8.0)


func _reach() -> float:
	return float(def["attacks"][0]["range"])


# ------------------------------------------------------------------ ataque

func attacks() -> Array:
	return def["attacks"]


func _pick_attack(dist: float, dy: float) -> Dictionary:
	if not _sees or absf(dy) > 1.7 or ZombiePortal.barred_between(global_position + Vector3(0, 1.0, 0), chest(target)):
		return {}
	var options: Array = []
	for a: Dictionary in attacks():
		if dist <= float(a["range"]) * (0.75 if crawling else 1.0) and dist >= float(a.get("min_range", 0.0)) and float(_cool.get(a["id"], 0.0)) <= 0.0 and _can_use(a):
			options.append(a)
	return options.pick_random() if not options.is_empty() else {}


func _can_use(_a: Dictionary) -> bool:
	return true


func _start_attack(a: Dictionary) -> void:
	_enter(State.ATTACK)
	attack = a
	_phase = "windup"
	_landed = false
	attacks_started += 1
	_cool[a["id"]] = float(a.get("cooldown", 0.0))
	_voice("zombi_ataque", 0.0, true)
	_attack_begin()


func _attack_begin() -> void:
	pass


## Aviso, golpe y recuperación. El daño solo entra si al golpear el objetivo sigue delante, a su alcance y sin nada
## en medio: apartarse a tiempo siempre lo evita.
func _attacking(delta: float) -> void:
	if target == null:
		_enter(State.IDLE)
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if _phase != "strike":
		# Mientras prepara o se recupera deja sitio a los demás, para no acabar todos en el mismo punto.
		var room := spread_out(Vector3.ZERO, delta) * 1.8
		velocity.x = room.x
		velocity.z = room.z
	match _phase:
		"windup":
			face(to, delta * (5.0 if _t < float(attack["windup"]) * 0.7 else 1.2))
			if _t >= float(attack["windup"]):
				_phase = "strike"
				_t = 0.0
				_strike_begin()
		"strike":
			_attack_move(delta)
			if not _landed and _connects():
				_landed = true
				hits += 1
				_hurt(target, float(attack["damage"]) * _arm_power())
			if _t >= float(attack["strike"]):
				_phase = "recover"
				_t = 0.0
				_strike_end()
		"recover":
			if _t >= float(attack["recover"]):
				_enter(State.CHASE)


func _strike_begin() -> void:
	Sfx.play("dodge", 0.7, _volume(-9.0))


func _strike_end() -> void:
	pass


func _attack_move(_delta: float) -> void:
	velocity = Vector3(0, velocity.y, 0) - global_basis.z * 1.6     # un paso hacia delante


func _connects() -> bool:
	return in_reach(target, float(attack["range"]) * (0.75 if crawling else 1.0) + 0.15, 0.35)


## Al alcance, delante y sin pared en medio.
func in_reach(n: Node3D, reach: float, facing: float) -> bool:
	var d := n.global_position - global_position
	if absf(d.y) > 1.8:
		return false
	d.y = 0.0
	if d.length() > reach or (d.length() > 0.5 and d.normalized().dot(-global_basis.z) < facing):
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), chest(n), WeaponController.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty() and not ZombiePortal.barred_between(q.from, q.to)


func _hurt(n: Node3D, amount: float) -> void:
	n.call("take_damage", amount * damage_scale, global_position)
	Sfx.play("claw", randf_range(0.55, 0.7), _volume(-3.0))


## Con un brazo pega menos; sin ninguno, solo muerde.
func _arm_power() -> float:
	if not limbs.has("forearm_l"):
		return 1.0
	return [0.45, 0.75, 1.0][int(has_arm("l")) + int(has_arm("r"))]


# ------------------------------------------------------------------ moverse

func _ground_near(p: Vector3, r: float) -> Vector3:
	var a := randf() * TAU
	var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(r * 0.4, r)
	return NavigationServer3D.map_get_closest_point(nav_map, q) if nav_map.is_valid() else q


## Va hacia un sitio por el camino más corto. true si ha llegado.
func _go(to: Vector3, speed: float, delta: float) -> bool:
	if crawling:
		speed = minf(speed * 0.35, 1.3)
	_plan(to, delta)
	var here := global_position
	while _pi < _pts.size():
		var p := _portal_at(_pi)
		var flat := Vector2(_pts[_pi].x - here.x, _pts[_pi].z - here.z).length()
		if p and p.needs_crossing():
			if flat < 0.55:
				_reach_portal(p, delta)
				return false
			break
		if flat > (0.45 if _pi < _pts.size() - 1 else 0.3):
			break
		_pi += 1
	if _pi >= _pts.size():
		return true
	var dir := _pts[_pi] - here
	dir.y = 0.0
	var left := dir.length()
	dir = dir.normalized()
	if _side_t > 0.0:            # atascado: un paso de lado
		_side_t -= delta
		dir = _side_dir
	face(dir, delta * 7.0)
	var move := spread_out(dir, delta) * speed
	if _pi == _pts.size() - 1:
		move = move.limit_length(maxf(left * 6.0, 0.6))
	# Antes de girar del todo no corre de lado.
	move *= clampf(0.35 + 0.65 * dir.dot(-global_basis.z), 0.25, 1.0)
	velocity.x = move.x
	velocity.z = move.z
	return false


## Los que van juntos se separan; cruzando un hueco estrecho, no.
func spread_out(move: Vector3, delta: float) -> Vector3:
	_sep_timer -= delta
	if _sep_timer <= 0.0:
		_sep_timer = 0.18 + randf() * 0.06
		_sep = Vector3.ZERO
		for z: Zombie in get_tree().get_nodes_in_group("zombies"):
			if z == self or not z.alive or absf(z.global_position.y - global_position.y) > 1.2:
				continue
			var d := global_position - z.global_position
			d.y = 0.0
			var room := radius + z.radius + 0.35
			var l := d.length()
			if l < room:
				_sep += (d / l if l > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, float(get_instance_id() % 63) * 0.1)) * (1.0 - l / room) * 1.6
	return (move + _sep).limit_length(1.0)


func _plan(to: Vector3, delta: float) -> void:
	_repath -= delta
	var moved := to.distance_to(_path_to)
	# Con el camino acabado y otro destino hay que buscar camino ya: con el viejo creía haber llegado y se quedaba quieto.
	var done := _pi >= _pts.size() and moved > 1.5
	if _pts.size() > 0 and _repath > 0.0 and not done and not (moved > 1.5 and _repath < 0.35):
		return
	if not nav_map.is_valid():
		_pts = PackedVector3Array([to])
		_own = PackedInt64Array([0])
		_pi = 0
		return
	_repath = 0.45 + randf() * 0.2 + minf(global_position.distance_to(to) * 0.02, 0.8)
	_path_to = to
	var up := climber and not crawling
	var m := ZombiePortal.mask(0.0 if crawling else _windows, get_instance_id(), _banned, up)
	_short = true
	# El que prefiere entrar por arriba no cuenta con la planta baja, mientras haya otro camino.
	if up and _high and not ZombiePortal.house.grow(-0.7).has_point(global_position + Vector3(0, 1.0, 0)):
		_query(to, m & ~ZombiePortal.ground_entries)
	if _short:
		_query(to, m)
	if _short and not crawling:
		_query(to, ZombiePortal.mask(1.0, 0, 0, up))


func _query(to: Vector3, layers: int) -> void:
	var q := NavigationPathQueryParameters3D.new()
	q.map = nav_map
	# Colgado de una ventana, el suelo más cercano sería el de dentro: cuenta desde el pie de la pared.
	q.start_position = portal.b if scaling and portal else global_position
	q.target_position = to
	q.navigation_layers = layers
	q.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_OWNERS
	var r := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, r)
	_pts = r.path
	_own = r.path_owner_ids
	# El primer punto es donde ya está, salvo que justo ahí empiece una entrada: saltárselo sería pasar de largo.
	_pi = 1 if _pts.size() > 1 and _portal_at(0) == null else 0
	_short = _pts.is_empty() or _pts[-1].distance_to(to) > 2.2


## La puerta o ventana que empieza en este punto del camino (null si es suelo).
func _portal_at(i: int) -> ZombiePortal:
	if i + 1 >= _pts.size() or i >= _own.size():
		return null
	for k: int in [i, i + 1]:
		var p := ZombiePortal.of(_own[k]) if k < _own.size() else null
		if p and _pts[i].distance_to(p.near_end(_pts[i])) < 0.4 and _pts[i + 1].distance_to(p.far_end(_pts[i])) < 0.4:
			return p
	return null


# ------------------------------------------------------------------ puertas y ventanas

func _reach_portal(p: ZombiePortal, delta: float) -> void:
	if p.is_blocked():
		_avoid(p)
		return
	if not p.is_free(self) or not p.is_clear() and _bashing(p) >= RefugeConfig.MAX_BASHERS:
		# Otro está pasando: espera un poco y, si tarda, busca otra entrada.
		face(p.center() - global_position, delta * 5.0)
		_wait += delta
		if _wait > 2.2:
			_avoid(p)
		return
	_wait = 0.0
	_enter(State.CROSS)
	portal = p
	var climbing := p.route.size() > 0
	if climbing or p.is_window and not p.is_barred():
		p.user = self
	_from = global_position
	_to = p.far_end(_pts[_pi])
	_landed = false
	if climbing:
		_start_scale(p.route, _pts[_pi].distance_to(p.a) < _pts[_pi].distance_to(p.b))
	elif not p.is_window and not (p.node as FarmDoor).is_open:
		_phase = "kick"          # primero la puerta; los tablones, después
	elif p.is_window and not (p.node as FarmWindow).broken:
		_phase = "break"
	elif p.is_barred():
		_start_bash()
	else:
		_phase = "climb"


## Cuántos están golpeando ya estos tablones.
func _bashing(p: ZombiePortal) -> int:
	var n := 0
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		n += int(z != self and z.state == State.CROSS and z.portal == p)
	return n


func _avoid(p: ZombiePortal) -> void:
	_banned |= p.layer
	_ban_t = maxf(_ban_t, 6.0)
	_wait = 0.0
	_repath = 0.0


func _leave_portal() -> void:
	if portal and portal.user == self:
		portal.user = null
	portal = null
	scaling = false
	floor_snap_length = 0.35
	uses_gravity = true
	_repath = 0.0
	_pts = PackedVector3Array()


func _back_to_work() -> void:
	_enter(State.CHASE if target else State.INVESTIGATE)


func _crossing(delta: float) -> void:
	if portal == null or portal.node != null and not is_instance_valid(portal.node):
		_back_to_work()
		return
	if scaling:
		velocity = Vector3.ZERO
	var out := portal.center() - global_position
	out.y = 0.0
	match _phase:
		"kick":
			_kick(delta, out)
		"scale":
			_scale(delta)
		"break":
			face(out, delta * 8.0)
			if (portal.node as FarmWindow).broken:
				if portal.is_barred():
					_start_bash()
				else:
					_start_climb()
			elif _t >= ZombieTypes.GLASS_TIME * ZombieTypes.GLASS_HITS:
				(portal.node as FarmWindow).smash()
			elif not _landed and _t >= ZombieTypes.GLASS_TIME:
				_landed = true
				Sfx.play("armor", 0.6, _volume(-4.0))
		"bash":
			_bash(delta, out)
		"climb":
			_climb(delta)


# ------------------------------------------------------------------ puertas a patadas

## Patada tras patada hasta que la puerta salta. Si alguien la abre antes, pasa.
func _kick(delta: float, out: Vector3) -> void:
	var door := portal.node as FarmDoor
	face(out, delta * 7.0)
	if portal.is_blocked():
		_avoid(portal)
		_back_to_work()
		return
	if door.is_open:
		if portal.is_barred():
			_start_bash()
		elif not _landed or _t > ZombieTypes.KICK_HIT + 0.25:
			_back_to_work()
		return
	# Se arrima hasta tenerla a la distancia de la pierna.
	var near := portal.near_end(global_position) - global_position
	near.y = 0.0
	if near.length() > 0.2 and not _landed:
		var step := spread_out(near.normalized(), delta) * 1.6
		velocity.x = step.x
		velocity.z = step.z
	if not _landed and _t >= ZombieTypes.KICK_HIT:
		_landed = true
		_voice("zombi_ataque", -4.0)
		if door.kick(float(def["kick"]) * (0.35 if crawling else 1.0), global_position):
			crossed["door"] += 1
	elif _t >= ZombieTypes.KICK_TIME:
		_t = 0.0
		_landed = false


# ------------------------------------------------------------------ trepar por la pared

func _start_scale(route: PackedVector3Array, down: bool) -> void:
	_phase = "scale"
	_t = 0.0
	scaling = true
	uses_gravity = false
	floor_snap_length = 0.0        # si no, el suelo lo retiene al despegar
	_route = route.duplicate()
	if down:
		_route.reverse()
	_ri = 0
	_climb_hurt = 0.0
	_climb_speed = ZombieTypes.CLIMB_DOWN if down else ZombieTypes.CLIMB_UP
	_grab = 0.0
	_voice("zombi_alerta", -2.0)
	get_tree().call_group("climb_watch", "on_climb", self)


## Sigue la ruta por la pared, punto a punto. Arriba, si es una ventana, se queda colgado para romper lo que haya.
func _scale(delta: float) -> void:
	var wall := portal.center() - global_position if portal.is_window else _route[-1] - _route[0]
	wall.y = 0.0
	if _climb_speed > ZombieTypes.CLIMB_UP:
		wall = -wall           # baja de cara a la pared
	face(wall, delta * 9.0)
	var step := _climb_speed * delta
	while _ri < _route.size() and step > 0.0:
		var d := _route[_ri].distance_to(global_position)
		if d > step:
			global_position = global_position.move_toward(_route[_ri], step)
			break
		global_position = _route[_ri]
		step -= d
		_ri += 1
	_grab -= delta
	if _grab <= 0.0:
		_grab = 0.42
		Sfx.play("trepar%d" % (1 + randi() % 2), randf_range(0.85, 1.1), _volume(2.0))
	if _ri < _route.size():
		return
	if not portal.is_window:
		crossed["climb"] += 1
		_back_to_work()
		return
	_t = 0.0
	_landed = false
	if not (portal.node as FarmWindow).broken:
		_phase = "break"
	elif portal.is_barred():
		_start_bash()
	else:
		_start_climb()


func _start_climb() -> void:
	if not portal.is_free(self):
		_back_to_work()
		return
	portal.user = self
	_phase = "climb"
	_t = 0.0
	_from = global_position


# ------------------------------------------------------------------ barricadas

func _start_bash() -> void:
	_phase = "bash"
	_t = 0.0
	_landed = false
	_blind = 0.0
	attack = def["attacks"][0]


## Golpe a golpe, con el ritmo y la fuerza de su ataque normal. Después de cada uno decide si sigue: lo deja si los
## tablones ya no están, si hay un camino mejor o si hace rato que no hay nadie detrás.
func _bash(delta: float, out: Vector3) -> void:
	face(out, delta * 6.0)
	_blind = 0.0 if target and time_since_seen < 1.0 else _blind + delta
	if not portal.is_barred():
		if portal.is_window:
			_start_climb()
		else:
			_back_to_work()
		return
	if portal.is_blocked():
		_avoid(portal)
		_back_to_work()
		return
	if not _landed and _t >= float(attack["windup"]):
		_landed = true
		planks_hit += 1
		portal.barricade.hit(float(attack["damage"]) * _arm_power(), global_position)
		_voice("zombi_ataque", -3.0)
	if _t < float(attack["windup"]) + float(attack["strike"]) + float(attack["recover"]):
		return
	_t = 0.0
	_landed = false
	if _blind > RefugeConfig.BASH_BLIND:
		var p := portal
		target = null
		aware = false
		goal = Vector3.INF
		_enter(State.IDLE)
		_avoid(p)
		return
	if target and time_since_seen > ZombieTypes.LOSE_AFTER:
		goal = last_seen_pos
		target = null
		aware = false
	var to := target.global_position if target else goal
	if to == Vector3.INF:
		_back_to_work()
		return
	_repath = 0.0
	_pts = PackedVector3Array()
	_plan(to, delta)
	# Solo la deja por un camino sin tablones: cambiar de una barricada a otra sería empezar de cero.
	for i in _pts.size():
		var p := _portal_at(i)
		if p and p.is_barred():
			return
	_back_to_work()


## Pasa por encima del alféizar: sube, cruza por dentro del hueco y baja. Va guiado, pero siempre por el hueco.
func _climb(delta: float) -> void:
	uses_gravity = false
	velocity = Vector3.ZERO
	var k := clampf(_t / float(def["climb"]), 0.0, 1.0)
	face(_to - _from, delta * 10.0)
	var mid := portal.center()
	mid.y = portal.sill + 0.04
	# Tres tramos: hasta el alféizar, encima y abajo.
	var p: Vector3
	var edge_a := mid + (_from - mid).slide(Vector3.UP).limit_length(0.45)
	var edge_b := mid + (_to - mid).slide(Vector3.UP).limit_length(0.45)
	if k < 0.4:
		var u := smoothstep(0.0, 1.0, k / 0.4)
		p = _from.lerp(edge_a, u)
		p.y = lerpf(_from.y, mid.y, smoothstep(0.0, 0.75, u))
	elif k < 0.62:
		p = edge_a.lerp(edge_b, (k - 0.4) / 0.22)
	else:
		var u := (k - 0.62) / 0.38
		p = edge_b.lerp(_to, u)
		p.y = lerpf(mid.y, _to.y, u * u)
	global_position = p
	if k >= 1.0:
		crossed["window"] += 1
		crossed["climb"] += int(scaling)
		# Otra vez por la misma, aunque haya pasado antes por otras: está yendo y viniendo. Durante un rato no la usa.
		var frame := Engine.get_physics_frames()
		if frame - int(_windows_used.get(portal, -99999)) < 60 * 14:
			_avoid(portal)
			_ban_t = 15.0
		elif not _sees:
			# Recién entrado no se da la vuelta por donde vino, si hay otro camino y no ve a nadie.
			_avoid(portal)
		_windows_used[portal] = frame
		_back_to_work()


# ------------------------------------------------------------------ atascos y escalones

## No se teletransporta como los de la campaña: aparta un paso, cambia de entrada y, si se ha salido del suelo
## caminable, vuelve al punto más cercano.
func _track_stuck(delta: float, wanted: float, before: Vector3) -> void:
	if state == State.CROSS:
		_stuck = 0.0
		return
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	if wanted > 0.5 and moved < wanted * 0.25:
		_stuck += delta
	else:
		_stuck = maxf(_stuck - delta * 1.5, 0.0)
	stuck_time = _stuck
	if _stuck > 0.45 and _side_t <= 0.0:
		_side_t = 0.35
		var want := (_pts[_pi] - global_position).slide(Vector3.UP).normalized() if _pi < _pts.size() else -global_basis.z
		_side_dir = (want.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0) - want * 0.2).normalized()
		_repath = 0.0
		_stuck += 0.25
	if _stuck > 2.5:
		_stuck = 0.0
		relocations += 1
		_windows = randf_range(0.35, 1.0)
		var p := NavigationServer3D.map_get_closest_point(nav_map, global_position)
		if p.distance_to(global_position) < 1.2:
			global_position = p + Vector3(0, 0.05, 0)


func _physics_process(delta: float) -> void:
	if puppet and alive:
		_puppet_step(delta)
		return
	var before := global_position
	var want := Vector3.ZERO
	super(delta)
	if not alive:
		return
	want = Vector3(velocity.x, 0, velocity.z)
	if uses_gravity and is_on_wall() and _speed > 0.4 and is_on_floor():
		_step_up(before, delta)
	_place_head()
	_stride += Vector2(global_position.x - before.x, global_position.z - before.z).length()
	_animate(delta)


## Marioneta: el sitio, el estado y el tiempo se los pone CoopMatch; aquí solo se anima.
func _puppet_step(delta: float) -> void:
	anim_time += delta
	_t += delta
	_stagger = maxf(_stagger - delta, 0.0)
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
	_talk(delta)
	_place_head()
	_animate(delta)


## Marioneta: pasa al estado que manda el anfitrión, con los mismos avisos y sonidos que si lo hubiera decidido ella.
func puppet_state(s: State, phase: String, t: float, attack_index: int) -> void:
	if s != state:
		if state == State.ATTACK:
			_strike_end()
		if s == State.CHASE and state in [State.IDLE, State.INVESTIGATE]:
			_voice("zombi_alerta", -2.0)
		state = s
	if attack_index < attacks().size():
		attack = attacks()[attack_index]
	if phase != _phase:
		var was := _phase
		_phase = phase
		_landed = false
		if s == State.ATTACK:
			if phase == "windup":
				_voice("zombi_ataque", 0.0, true)
				_attack_begin()
			elif phase == "strike":
				_strike_begin()
			elif was == "strike":
				_strike_end()
		_t = t
	elif absf(_t - t) > 0.25:
		_t = t


## Marioneta que pasa a decidir por su cuenta: su móvil es ahora el anfitrión.
func take_over() -> void:
	if not puppet:
		return
	puppet = false
	scaling = false
	uses_gravity = true
	velocity = Vector3.ZERO
	_strike_end()
	portal = null
	target = null
	aware = false
	var ground := NavigationServer3D.map_get_closest_point(nav_map, global_position) if nav_map.is_valid() else global_position
	if ground.distance_to(global_position) < 5.0:
		global_position = ground + Vector3(0, 0.05, 0)
	goal = ground
	_enter(State.INVESTIGATE)


## Peldaños y bordillos: los sube sin frenar.
func _step_up(before: Vector3, delta: float) -> void:
	var dir := (_pts[_pi] - global_position).slide(Vector3.UP).normalized() if _pi < _pts.size() else -global_basis.z
	var got := (global_position - before).slide(Vector3.UP).length()
	var rest := dir * maxf(_speed * delta - got, 0.02)
	var t := global_transform
	var up := Vector3(0, STEP, 0)
	if test_move(t, up):
		return
	t.origin += up
	# Cuanto más ancho, más hay que adelantarlo para que apoye arriba y no en el canto.
	var ahead := maxf(0.12, radius * 0.33)
	if test_move(t, dir * ahead):
		return
	t.origin += dir * ahead
	var col := KinematicCollision3D.new()
	if not test_move(t, -up * 1.2, col) or col.get_normal().y < 0.7:
		return
	var y := (t.origin + col.get_travel()).y
	if y - global_position.y > 0.03:
		global_position = Vector3(global_position.x + rest.x, y, global_position.z + rest.z)


## La zona de la cabeza sigue a la cabeza de verdad, que se mueve al correr y al agacharse.
func _place_head() -> void:
	if weak_shape and parts.has("head"):
		weak_shape.global_position = (parts["head"] as Node3D).global_transform * head_center()


func head_center() -> Vector3:
	return Vector3(0, 0.19, -0.02)


func _animate(_delta: float) -> void:
	pass


# ------------------------------------------------------------------ daño y muerte

## Las zonas con protección dejan pasar solo una parte del daño; las demás lo reciben entero.
func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if muted:
		return {}
	armor_multiplier = 1.0
	var zone := ""
	if def.has("armor") and Dismember.instance:
		zone = hit_zone(point)
		if zone in (def["armored"] as Array):
			armor_multiplier = def["armor"]
	var weak := weak_shape
	if zone == "head_back":
		weak_shape = null          # por detrás le da al casco
	var res := super(amount, point, shape_idx)
	weak_shape = weak
	return res


## Qué parte ha tocado un disparo del jugador: "" (torso), "head", "head_back", "arm_l"...
func hit_zone(point: Vector3) -> String:
	var from := player.global_position + Vector3(0, 1.5, 0) if player else point - global_basis.z
	var into := point - from
	into = into.normalized() if into.length() > 0.05 else global_basis.z
	var z := Dismember.instance.zone(self, point, into)
	if z == "head" and into.dot(-global_basis.z) > -0.2:
		return "head_back"
	return z


func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if muted:
		return {}
	armor_multiplier = def.get("blast", 1.0)
	return super(amount, point)


## Marioneta: se ve el golpe, pero la vida la lleva el anfitrión y aquí nunca muere por esto.
func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	if not puppet:
		return super(dmg, point, crit)
	_flash = 0.12
	_jolt = (global_position - point).normalized() * 0.12
	_flinch_t = 0.22
	return {"dealt": dmg, "crit": crit, "killed": false}


func knockback(vel: Vector3, stagger: float) -> void:
	if muted:
		return
	if puppet:
		if relay.is_valid():
			relay.call(self, "empuja", [vel, stagger])
		return
	super(vel, stagger)


func immobilize(t: float) -> void:
	if muted:
		return
	if puppet:
		if relay.is_valid():
			relay.call(self, "clava", [t])
		return
	super(t)


func _on_damaged(dmg: float) -> void:
	_left_prey = false
	_flinch_t = 0.22
	if not aware or target == null:
		aware = false
		if player:
			hear(player.global_position)
	if randf() < 0.35:
		_voice("zombi_dolor", -2.0)
	if scaling:
		# En la pared basta con sacudirlo: se suelta y cae.
		_climb_hurt += dmg
		if _climb_hurt >= max_health * ZombieTypes.CLIMB_SHAKE_OFF and health > 0.0:
			knockback(-global_basis.z * -2.5, 1.1)
			return
	var share: float = def["flinch"]
	if share > 0.0 and dmg >= max_health * share and health > 0.0 and not is_staggered() and float(_cool.get("flinch", 0.0)) <= 0.0:
		_cool["flinch"] = 1.6
		knockback(_jolt.normalized() * 2.0, 0.4)


## Aturdido: deja lo que estuviera haciendo.
func _on_interrupt() -> bool:
	var was := state == State.ATTACK and _phase != "recover"
	if state == State.CROSS:
		_leave_portal()
	_strike_end()
	state = State.STUNNED
	_phase = ""
	_t = 0.0
	return was


func _on_death() -> void:
	if state == State.CROSS:
		_leave_portal()
	state = State.DEAD
	remove_from_group("zombies")
	_voice("zombi_muerte", 0.0, true)
	var bodies := get_tree().get_nodes_in_group("dying_enemies")
	if bodies.size() > ZombieTypes.MAX_CORPSES:
		for b in bodies:
			if b is Zombie and b != self and b._dying < b.death_time - 0.8:
				b._dying = b.death_time - 0.8
				break
	_begin_death()


func _begin_death() -> void:
	pass


## Cómo responde el cuerpo al arma que lo ha matado (GoreConfig.DEATHS). Lo llama GoreBodies nada más morir.
func react(_kind: String, push: Vector3) -> void:
	velocity += push.slide(Vector3.UP)
	if push.y > 0.5:
		velocity.y = push.y
		move_and_slide()                # despega ya: en el suelo, la caída le quitaría el impulso


## Se desploma, se queda un rato en el suelo y se hunde.
func _death_anim(k: float) -> void:
	var t := k * death_time
	_collapse(clampf(t / fall_time, 0.0, 1.0))
	visual.position.y -= smoothstep(death_time - 0.8, death_time, t) * 0.7
	for m: StandardMaterial3D in _mats:
		m.emission = Color.BLACK


func _collapse(_k: float) -> void:
	pass


func _finish_death() -> void:
	queue_free()


# ------------------------------------------------------------------ voz

static var _last_voice := 0


func _talk(delta: float) -> void:
	_voice_t -= delta
	if _voice_t <= 0.0:
		_voice_t = randf_range(3.5, 9.0)
		_voice("zombi_gemido", -5.0)


## Volumen según lo lejos que esté de la cámara (los sonidos del juego no son posicionales).
func _volume(db: float) -> float:
	var cam := get_viewport().get_camera_3d()
	return db - (cam.global_position.distance_to(global_position) * 0.85 if cam else 0.0)


## Pocas voces a la vez: si no, taparían los disparos.
func _voice(sound: String, db := 0.0, always := false) -> void:
	var v := _volume(db)
	if v < -26.0:
		return
	var now := Time.get_ticks_msec()
	if not always and now - _last_voice < 450:
		return
	_last_voice = now
	Sfx.play(_voice_name(sound), voice_pitch(), v)


func _voice_name(sound: String) -> String:
	return "%s%d" % [sound, 1 + randi() % int(VOICES[sound])]


const VOICES := {"zombi_gemido": 4, "zombi_alerta": 2, "zombi_ataque": 3, "zombi_dolor": 2, "zombi_muerte": 2}


func voice_pitch() -> float:
	return 1.0
