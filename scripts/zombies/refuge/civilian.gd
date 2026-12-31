class_name Civilian
extends Node3D
## Un civil refugiado. No pelea: sigue al jugador o se queda donde le digan, y cuando ve zombis se aparta, se esconde y
## se agacha. Los zombis lo tienen como objetivo por el grupo "zombie_targets"; nadie más necesita conocerlo.
##
## No tiene cuerpo físico a propósito: así nunca puede encajonar al jugador ni taponar una puerta o la escalera. Anda por
## el mapa de caminos, que ya esquiva paredes y muebles, y se hace a un lado si alguien le viene encima.
##
## Habla el idioma de RefugeInteraction: interact_point(), interact_options() e interact().

## El mapa de caminos va un poco por encima del suelo: sin esto, en la escalera cogería el piso equivocado.
const NAV_LIFT := Vector3(0, 0.3, 0)

signal hurt(amount: float)
signal died
signal order_changed(order: String)

const ORDERS := {"follow": "SÍGUEME", "stay": "QUÉDATE AQUÍ"}

var id := ""
var who: Dictionary                # su ficha en RefugeConfig.CIVILIANS
var index := 0
var health := RefugeConfig.HEALTH
var alive := true
var order := "stay"
var leader: Node3D                 # a quién sigue
var protected := false             # la herramienta de pruebas: DAÑO: NO
var post := Vector3.ZERO           # donde le han dicho que se quede
var body: CivilianBody
var riding := false                # sentado en el helicóptero: a salvo
var errand := Vector3.INF          # va derecho a un sitio (el helicóptero del rescate), con miedo o sin él
var hidden := false                # a cubierto, sin zombis a la vista

var goal := Vector3.INF
var fear := 0.0                    # segundos que le quedan de susto
var threats: Array[Node3D] = []
var breath := RefugeConfig.BREATH  # lo que aguanta corriendo
var _pts := PackedVector3Array()
var _i := 0
var _repath := 0.0
var _look_t := 0.0
var _speed := 0.0
var _stuck := 0.0
var _seat := Vector3.INF           # sitio elegido para esconderse
var _seat_t := 0.0
var _cry := 0.0
var _hurt_cry := 0.0
var _moving := false


func setup(p_index: int, at: Vector3) -> void:
	index = p_index
	who = RefugeConfig.CIVILIANS[index]
	id = who["id"]
	name = "civil_" + id
	add_to_group("civilians")
	add_to_group("refuge_interact")
	add_to_group(Zombie.TARGET_GROUP)
	body = CivilianBody.new()
	add_child(body)
	body.setup(id)
	position = at
	post = at
	_look_t = index * 0.07


# ------------------------------------------------------------------ órdenes

func give_order(o: String, from: Node3D) -> void:
	if not alive or not ORDERS.has(o):
		return
	order = o
	leader = from if o == "follow" else null
	_seat = Vector3.INF
	_seat_t = 0.0
	_repath = 0.0
	if o == "stay":
		post = _quiet_spot(global_position)
		goal = post
	order_changed.emit(o)


func order_text() -> String:
	return "TE SIGUE" if order == "follow" else "SE QUEDA AQUÍ"


func interact_point() -> Vector3:
	return global_position + Vector3(0, 1.25 if body.cower < 0.5 else 0.8, 0)


func interact_range() -> float:
	return RefugeConfig.TALK_RANGE


## El botón abre las órdenes; la actual sale marcada.
func interact_options(player: Node3D) -> Array:
	if not alive or riding:
		return []
	var out: Array = [{"id": "", "text": "INTERACTUAR", "sub": String(who["name"]).to_upper(), "direct": false}]
	for o: String in ORDERS:
		out.append({"id": o, "text": ORDERS[o], "sub": "", "current": o == order})
	var kit := FieldKit.of(player)
	if kit and kit.medkits > 0 and MedkitHands.needs_care(self):
		out.append({"id": "heal", "text": "CURAR", "sub": "%d %%" % roundi(health / RefugeConfig.HEALTH * 100.0), "direct": true})
	return out


## Lo han vendado (anfitrión o jugando solo).
func heal(amount: float) -> void:
	if alive:
		health = minf(health + amount, RefugeConfig.HEALTH)


## Un empujón: se hace a un lado un paso, sin salirse del camino.
func shove(dir: Vector3) -> void:
	if alive and not riding:
		_shove = Vector3(dir.x, 0, dir.z).normalized() * 4.5


var _shove := Vector3.ZERO


func interact(what: String, player: Node3D) -> void:
	give_order(what, player)


# ------------------------------------------------------------------ daño

func can_be_targeted() -> bool:
	return alive


func take_damage(amount: float, from: Vector3) -> void:
	if not alive or protected or puppet or riding or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	fear = maxf(fear, RefugeConfig.CALM_AFTER)
	hurt.emit(amount)
	var side := signf(global_basis.x.dot(from - global_position))
	if health <= 0.0:
		_die(from)
		return
	if amount > 3.0:
		body.flinch(side if side != 0.0 else 1.0)
	if _hurt_cry <= 0.0:
		_hurt_cry = 0.9
		_voice("dolor")


func _die(from: Vector3) -> void:
	alive = false
	hidden = false
	remove_from_group(Zombie.TARGET_GROUP)
	remove_from_group("refuge_interact")
	body.die((from - global_position).dot(-global_basis.z) > 0.0)
	_voice("muerte")
	died.emit()


func _voice(what: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if far < 32.0:
		Sfx.play("civil_%s_%s" % [who["voice"], what], float(who["pitch"]) * randf_range(0.97, 1.04), -4.0 - far * 0.7)


# ------------------------------------------------------------------ cada fotograma

## En los móviles de los invitados el civil es una marioneta: va donde dice el anfitrión (CoopMatch).
var puppet := false
var move := NetMotion.new()


func _physics_process(delta: float) -> void:
	_cry -= delta
	_hurt_cry -= delta
	if not alive:
		body.animate(delta)
		return
	if riding:
		body.animate(delta)
		return
	if puppet:
		_puppet_step(delta)
		return
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.2
		_look_around()
	fear = maxf(fear - delta, 0.0)
	_decide(delta)
	breath = clampf(breath + (-delta if fear > 0.0 and _speed > RefugeConfig.TIRED else delta * 0.4), 0.0, RefugeConfig.BREATH)
	_move(delta)
	_animate(delta)


func _puppet_step(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.2
		var was := fear
		_look_around()             # para el aviso de peligro y el grito
		fear = was
	move.step(delta)
	global_position = move.pos
	rotation.y = move.yaw
	_speed = move.speed
	_moving = _speed > 0.3
	_animate(delta, false)


## Lo que manda el anfitrión.
func apply_net(at: Vector3, yaw: float, scared: bool, hp: float, p_order: String, p_leader: Node3D) -> void:
	if riding:
		return
	move.push(at, yaw)
	fear = 1.0 if scared else 0.0
	leader = p_leader
	if p_order != order:
		order = p_order
		order_changed.emit(order)
	if hp < health - 0.4:
		hurt.emit(health - hp)
		if health - hp > 3.0:
			body.flinch(1.0)
		if _hurt_cry <= 0.0:
			_hurt_cry = 0.9
			_voice("dolor")
	health = hp


## Ha muerto en el móvil del anfitrión.
func net_death() -> void:
	if alive:
		health = 0.0
		_die(global_position + global_basis.z)


## Este móvil pasa a llevarlo de verdad.
func take_over() -> void:
	puppet = false
	post = _ground(global_position)
	goal = post
	_pts = PackedVector3Array()
	_seat = Vector3.INF
	_seat_t = 0.0


## Los zombis que le dan miedo: los que ve cerca y los que tiene encima aunque haya algo en medio.
func _look_around() -> void:
	threats.clear()
	var eye := global_position + Vector3(0, 1.4, 0)
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if not z.alive or absf(z.global_position.y - global_position.y) > 2.4:
			continue
		var d := z.global_position.distance_to(global_position)
		if d < RefugeConfig.PANIC or (d < RefugeConfig.DANGER and _clear(eye, Zombie.chest(z))):
			threats.append(z)
	if not threats.is_empty() or _gas_at(global_position) > 0.0:
		if fear <= 0.0 and _cry <= 0.0:
			_cry = 6.0
			_voice("susto")
		fear = RefugeConfig.CALM_AFTER


func _gas_at(p: Vector3) -> float:
	var g := ToxicGas.current()
	return g.dps_at(p + Vector3(0, 1.0, 0)) if g else 0.0


func _clear(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD)).is_empty()


func _nearest(p: Vector3) -> float:
	var best := INF
	for z in threats:
		if is_instance_valid(z):
			best = minf(best, z.global_position.distance_to(p))
	return best


func _decide(delta: float) -> void:
	_seat_t -= delta
	if errand != Vector3.INF:
		goal = errand
		return
	if fear > 0.0:
		var near := _nearest(global_position)
		var gas := _gas_at(global_position) > 0.0
		if _seat_t <= 0.0 and (near < INF or gas):
			_seat_t = 0.9
			_choose_seat(near < RefugeConfig.PANIC or gas)
		goal = _seat if _seat != Vector3.INF else global_position
		return
	_seat = Vector3.INF
	_seat_t = 0.0
	if order == "follow" and is_instance_valid(leader):
		var gap := RefugeConfig.FOLLOW_NEAR + RefugeConfig.FOLLOW_GAP * index
		var d := global_position.distance_to(leader.global_position)
		var far_floor := absf(leader.global_position.y - global_position.y) > 0.7 and _on_ground(leader)
		if d > gap + RefugeConfig.FOLLOW_SLACK or far_floor or (_moving and d > gap):
			goal = _ground(leader.global_position)
		else:
			goal = Vector3.INF
	else:
		goal = post
		# Si el jugador está justo en su sitio, no insiste.
		var p: Node3D = get_tree().get_first_node_in_group("player")
		if p and p.global_position.distance_to(post) < 1.1 and global_position.distance_to(post) < 1.6:
			goal = Vector3.INF


func _on_ground(n: Node3D) -> bool:
	return Zombie.on_ground(n)


# ------------------------------------------------------------------ dónde esconderse

## Busca un sitio donde no lo vean y lejos de los zombis. Con la orden de quedarse no sale de su zona, salvo que ya lo
## tengan encima; siguiendo al jugador, se queda cerca de él.
func _choose_seat(panic: bool) -> void:
	var center := post
	var radius := RefugeConfig.STAY_RADIUS
	if order == "follow" and is_instance_valid(leader):
		center = leader.global_position
		radius = 6.0
	if panic:
		center = global_position
		radius = RefugeConfig.FLEE_RADIUS
	var list: Array = []
	for i in 14:
		var a := TAU * i / 14.0 + randf() * 0.4
		var want := center + Vector3(cos(a), 0, sin(a)) * radius * (0.35 + 0.65 * fposmod(i * 0.618, 1.0))
		var p := _ground(want)
		if absf(p.y - center.y) < 1.0 and Vector2(p.x - want.x, p.z - want.z).length() < 1.6:
			list.append(p)
	list.append(_ground(global_position))
	var rated: Array = []
	for p: Vector3 in list:
		rated.append([_rate(p), p])
	rated.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	# El camino se mira solo en los mejores: no sirve si pasa al lado de un zombi.
	var best := -INF
	for i in mini(5, rated.size()):
		var way := _path_to(rated[i][1])
		var s: float = rated[i][0] - _length(way) * 0.35 - _risk(way)
		if way.is_empty() or way[way.size() - 1].distance_to(rated[i][1]) > 0.8:
			s -= 20.0
		if s > best:
			best = s
			_seat = rated[i][1]
	_repath = 0.0


func _rate(p: Vector3) -> float:
	var s := minf(_nearest(p), 14.0) * 1.1 - _gas_at(p) * 2.0
	for z in threats:
		if is_instance_valid(z) and not _clear(p + Vector3(0, 0.8, 0), Zombie.chest(z)):
			s += 5.0
	for c: Civilian in get_tree().get_nodes_in_group("civilians"):
		if c != self and c._seat != Vector3.INF and c._seat.distance_to(p) < 1.0:
			s -= 3.0
	return s


## Lo cerca que pasa de los zombis un camino.
func _risk(way: PackedVector3Array) -> float:
	var s := 0.0
	for z in threats:
		if not is_instance_valid(z):
			continue
		var now := z.global_position.distance_to(global_position)
		for i in way.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(z.global_position, way[i], way[i + 1])
			var d := q.distance_to(z.global_position)
			if d < minf(2.4, now - 0.2):
				s += (2.6 - d) * 7.0
				break
	return s


## Un rincón de por aquí que no esté en medio del paso.
func _quiet_spot(at: Vector3) -> Vector3:
	var best := _ground(at)
	var top := -INF
	for i in 13:
		var a := TAU * i / 12.0
		var want := at if i == 12 else at + Vector3(cos(a), 0, sin(a)) * (1.2 + 1.3 * (i % 3) * 0.5)
		var p := _ground(want)
		if absf(p.y - at.y) > 0.6 or not _clear(at + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0)):
			continue
		var s := -p.distance_to(at) * 0.5
		for e in ZombiePortal.all:
			var d := e.center().distance_to(p)
			s -= maxf(2.6 - d, 0.0) * (2.5 if e.is_window else 2.0)
		for c: Node3D in get_tree().get_nodes_in_group("civilians"):
			if c != self:
				s -= maxf(1.2 - c.global_position.distance_to(p), 0.0) * 3.0
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			if not _clear(p + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0) + d * 1.1):
				s += 0.7      # con una pared al lado
		if s > top:
			top = s
			best = p
	return best


# ------------------------------------------------------------------ andar

func _ground(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(Enemy.nav_map, p) if Enemy.nav_map.is_valid() else p


func _path_to(p: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(Enemy.nav_map, global_position + NAV_LIFT, p, true, ZombiePortal.civilian_mask())


static func _length(way: PackedVector3Array) -> float:
	var l := 0.0
	for i in way.size() - 1:
		l += way[i].distance_to(way[i + 1])
	return l


func _move(delta: float) -> void:
	_repath -= delta
	var before := global_position
	var want := 0.0
	if goal == Vector3.INF or Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 0.35 and absf(goal.y - global_position.y) < 0.8:
		_moving = false
		_pts = PackedVector3Array()
	else:
		if _i >= _pts.size() or (_repath <= 0.0 and not _in_doorway()):
			_repath = 0.45 + index * 0.03
			_pts = _path_to(goal)
			_i = 1
		_moving = _i < _pts.size()
		if _moving:
			want = _pace()
	_speed = move_toward(_speed, want, delta * (22.0 if want > RefugeConfig.WALK or want == 0.0 else 9.0))
	var left := _speed * delta
	while _moving and left > 0.0 and _i < _pts.size():
		var to := _pts[_i] - global_position
		to.y = 0.0
		var d := to.length()
		if d < 0.04:
			_i += 1
			continue
		_open_doors(to / d)
		var step := minf(left, d)
		global_position += to / d * step
		left -= step
		_face(to / d, delta)
		if step >= d:
			_i += 1
	if _shove != Vector3.ZERO:
		var to := global_position + _shove * delta
		var g := _ground(to)
		if Vector2(g.x - to.x, g.z - to.z).length() < 0.1:
			global_position = Vector3(to.x, global_position.y, to.z)
		_shove = _shove.move_toward(Vector3.ZERO, delta * 14.0)
	_make_room(delta)
	_settle(delta)
	_unstick(before, delta)


## Cruzando una puerta no se cambia de idea: el camino nuevo empezaría por volver atrás.
func _in_doorway() -> bool:
	if _stuck > 0.6:
		return false
	for p in ZombiePortal.all:
		if not p.is_window and not p.is_barred() and absf(p.center().y - global_position.y) < 1.2:
			var l := p.node.to_local(global_position)
			if absf(l.z) < 0.84 and absf(l.x) < 0.9:
				return true
	return false


func _pace() -> float:
	if fear > 0.0 or errand != Vector3.INF:
		return lerpf(RefugeConfig.TIRED, RefugeConfig.RUN, clampf(breath / 1.5, 0.0, 1.0))
	if order == "follow" and is_instance_valid(leader):
		return lerpf(RefugeConfig.WALK, RefugeConfig.RUN, clampf((global_position.distance_to(leader.global_position) - 4.0) / 4.0, 0.0, 1.0))
	return RefugeConfig.WALK


## Abre la puerta que tiene delante y la suelta enseguida, para que se cierre detrás.
func _open_doors(dir: Vector3) -> void:
	var at := global_position + Vector3(0, 0.5, 0)
	for p in ZombiePortal.all:
		if not p.is_window and p.center().distance_squared_to(global_position) < 9.0 and p.crosses(at, at + dir * 1.6):
			(p.node as FarmDoor).force_open(global_position, 0.7)


## Se aparta del jugador, de los otros civiles y de quien le pise, sin salirse del suelo.
func _make_room(delta: float) -> void:
	var push := Vector3.ZERO
	for g: Array in [["player", 0.95], ["civilians", 0.75]]:
		for n: Node3D in get_tree().get_nodes_in_group(g[0]):
			var away := global_position - n.global_position
			if n == self or absf(away.y) > 1.5:
				continue
			away.y = 0.0
			var d := away.length()
			if d < g[1]:
				push += (away / d if d > 0.05 else Vector3(cos(index * 1.7), 0, sin(index * 1.7))) * (g[1] - d) * 5.0
	if push == Vector3.ZERO:
		return
	# Contra un mueble o una pared, resbala hacia el lado que quede libre.
	for turn: float in [0.0, 0.9, -0.9, 1.6, -1.6]:
		var next := global_position + NAV_LIFT + push.limit_length(3.0).rotated(Vector3.UP, turn) * delta
		var g := _ground(next)
		if Vector2(g.x - next.x, g.z - next.z).length() < 0.03:
			global_position = next - NAV_LIFT
			return


## Los pies en el suelo, también en la escalera.
func _settle(delta: float) -> void:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.75, 0), global_position - Vector3(0, 1.2, 0), WeaponController.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit["collider"] is FarmDoor:
		return
	global_position.y = lerpf(global_position.y, (hit["position"] as Vector3).y, 1.0 - exp(-16.0 * delta))


## Si quiere andar y no avanza, busca otro camino; si sigue igual, vuelve al punto del suelo más cercano.
func _unstick(before: Vector3, delta: float) -> void:
	if not _moving or before.distance_to(global_position) > _speed * delta * 0.3:
		_stuck = 0.0
		return
	_stuck += delta
	if _stuck > 0.6:
		_repath = 0.0
	if _stuck > 1.5:
		_stuck = 0.0
		var g := _ground(global_position + NAV_LIFT) - NAV_LIFT
		if g.distance_to(global_position) < 1.0:
			global_position = g


func _face(dir: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-10.0 * delta))


func _animate(delta: float, turns := true) -> void:
	body.speed = _speed if _moving else 0.0
	body.scared = fear > 0.0
	hidden = fear > 0.0 and not _moving
	body.cower = move_toward(body.cower, 1.0 if hidden else 0.0, delta * 4.0)
	body.look = 0.0
	if not _moving:
		var watch: Node3D = leader if order == "follow" and is_instance_valid(leader) else get_tree().get_first_node_in_group("player")
		if fear <= 0.0 and watch and watch.global_position.distance_to(global_position) < 5.0:
			var to := to_local(watch.global_position)
			var a := atan2(-to.x, -to.z)
			body.look = clampf(a, -0.9, 0.9)
			if absf(a) > 0.9 and turns:
				_face(watch.global_position - global_position, delta * 0.4)
	var cam := get_viewport().get_camera_3d()
	# Lejos no hace falta moverle las articulaciones.
	if cam == null or cam.global_position.distance_squared_to(global_position) < 3600.0:
		body.animate(delta)


## Sube al helicóptero o baja de él. Dónde va sentado lo pone TransportHeli.
func ride(on: bool) -> void:
	riding = on
	body.seated = on
	body.speed = 0.0
	body.scared = false
	body.cower = 0.0
	body.look = 0.0
	hidden = false
	errand = Vector3.INF
	threats.clear()
	fear = 0.0
	_speed = 0.0
	_moving = false
	_pts = PackedVector3Array()
	if not on:
		move = NetMotion.new()
		goal = Vector3.INF


func reset(at: Vector3) -> void:
	ride(false)
	if not alive:
		add_to_group(Zombie.TARGET_GROUP)
		add_to_group("refuge_interact")
		body.revive()
	alive = true
	health = RefugeConfig.HEALTH
	order = "stay"
	leader = null
	fear = 0.0
	breath = RefugeConfig.BREATH
	move = NetMotion.new()
	goal = Vector3.INF
	_seat = Vector3.INF
	threats.clear()
	_pts = PackedVector3Array()
	_speed = 0.0
	global_position = at
	post = at
	body.cower = 0.0
	order_changed.emit(order)
