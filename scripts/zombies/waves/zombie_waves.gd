class_name ZombieWaves
extends Node
## Lleva la partida: preparación, oleadas y descansos. Pide los zombis a ZombieDirector y apunta el estado en ZombieMatch;
## la luz, la interfaz y los demás se enteran por las señales de la partida o preguntando aquí.

signal wave_started(n: int)
signal wave_cleared(n: int)
signal countdown(seconds: int)
signal completed

var director: ZombieDirector
var game: ZombieMatch
var left := 0.0                # segundos que quedan de preparación o descanso
var sides: Array[int] = []     # lados por los que llega esta oleada
var puppet := false            # en el móvil de un invitado: solo cuenta lo que dice el anfitrión
var net_remaining := 0
var _nudge := 0.0
var _starved := 0.0
var _seen := {}                # id del zombi -> [sitio, segundos sin moverse de él]


## Tras la última oleada viene el rescate (Rescue); sin él, la partida acaba ahí.
var rescue := false


func setup(p_director: ZombieDirector) -> void:
	director = p_director
	director.spawned.connect(func(_z: Zombie) -> void: _starved = 0.0)


## Empieza la partida desde el principio.
func start(p_game: ZombieMatch) -> void:
	game = p_game
	director.clear_all()
	director.kills = 0
	director.points.clear()
	_seen.clear()
	left = WaveConfig.PREPARE
	game.set_wave(0)
	game.set_state("preparing")


func remaining() -> int:
	if puppet:
		return net_remaining
	return director.queue.size() + director.alive()


func resting() -> bool:
	return game != null and game.state in ["preparing", "rest"]


func _physics_process(delta: float) -> void:
	if game == null or game.state == "finished":
		return
	if game.wave > 0:
		game.time += delta
	if resting():
		var before := ceili(left)
		left = maxf(left - delta, 0.0)
		var now := ceili(left)
		if now != before and now > 0 and now <= WaveConfig.WARNING:
			countdown.emit(now)
		if left <= 0.0 and not puppet:
			begin(game.wave + 1)
	elif game.state == "rescue" and not puppet:
		_keep_pressure(delta)
	elif game.state == "wave" and not puppet:
		if remaining() == 0:
			_end_wave()
		else:
			_keep_pressure(delta)


func begin(n: int) -> void:
	var w := WaveConfig.wave(n)
	sides = _pick_sides(w["fronts"])
	director.points = points_of(sides)
	director.max_alive = w["alive"]
	director.limits = {"explosivo": WaveConfig.EXPLOSIVES_AT_ONCE}
	director.queue = WaveConfig.order(n, director.map_id)
	_starved = 0.0
	_nudge = WaveConfig.NUDGE_EVERY
	_seen.clear()
	game.set_wave(n)
	game.set_state("wave")
	wave_started.emit(n)


func _end_wave() -> void:
	var n := game.wave
	wave_cleared.emit(n)
	if n >= WaveConfig.count():
		if rescue:
			game.set_state("rescue")
		else:
			game.finish("survived")
		completed.emit()
		return
	left = WaveConfig.rest(n)
	game.set_state("rest")


# ------------------------------------------------------------------ en grupo

## Lo que necesita saber otro móvil; `queue` y `sides`, por si tiene que seguir él con la partida.
func state() -> Dictionary:
	var types := ZombieTypes.TYPES.keys()
	var waiting := PackedByteArray()
	for id in director.queue:
		waiting.append(types.find(id))
	return {"wave": game.wave, "state": game.state, "left": left, "time": game.time, "remaining": remaining(), "queue": waiting, "sides": sides}


func apply_state(s: Dictionary) -> void:
	net_remaining = int(s["remaining"])
	game.time = float(s["time"])
	if absf(left - float(s["left"])) > 0.4:
		left = float(s["left"])
	var types := ZombieTypes.TYPES.keys()
	director.queue.clear()
	for i: int in s["queue"]:
		director.queue.append(types[i])
	sides.assign(s["sides"])
	var n := int(s["wave"])
	var was := game.state
	if n != game.wave:
		game.set_wave(n)
		if s["state"] == "wave":
			game.set_state("wave")
			wave_started.emit(n)
	if s["state"] != was and s["state"] != "finished":
		if was == "wave" and s["state"] in ["rest", "rescue"]:
			wave_cleared.emit(n)
		game.set_state(s["state"])


## Este móvil pasa a llevar la partida, tal como la dejó el anterior.
func take_over() -> void:
	puppet = false
	_nudge = 0.2                  # ya: al cambiar de anfitrión pierden a su presa y se quedaban hasta 5 s parados
	_starved = 0.0
	_seen.clear()
	if game == null or game.wave == 0:
		return
	var w := WaveConfig.wave(game.wave)
	director.points = points_of(sides)
	director.max_alive = w["alive"]
	director.limits = {"explosivo": WaveConfig.EXPLOSIVES_AT_ONCE}


# ------------------------------------------------------------------ por dónde llegan

## Lado de la granja de un punto: 0 norte, 1 este, 2 sur, 3 oeste.
static func side_of(p: Vector3) -> int:
	if absf(p.x) > absf(p.z):
		return 1 if p.x > 0.0 else 3
	return 2 if p.z > 0.0 else 0


func _pick_sides(n: int) -> Array[int]:
	var all: Array[int] = []
	for p: Vector3 in director.all_points():
		if not side_of(p) in all:
			all.append(side_of(p))
	all.shuffle()
	# Con pocos lados, que no repita el de la oleada anterior.
	if n < all.size() and sides.size() == 1 and all[0] == sides[0]:
		all.push_back(all.pop_front())
	return all.slice(0, n)


func points_of(which: Array[int]) -> Array[int]:
	var out: Array[int] = []
	var all := director.all_points()
	for i in all.size():
		if side_of(all[i]) in which:
			out.append(i)
	return out


# ------------------------------------------------------------------ que la oleada no se quede parada

func _keep_pressure(delta: float) -> void:
	if not director.queue.is_empty() and director.alive() < director.max_alive:
		_starved += delta
		if _starved > WaveConfig.SPAWN_PATIENCE:
			director.points.clear()
	_nudge -= delta
	if _nudge > 0.0:
		return
	_nudge = WaveConfig.NUDGE_EVERY
	var prey := Zombie.targets_in(get_tree())
	if prey.is_empty():
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		var moved: bool = not _seen.has(z) or z.state in [Zombie.State.ATTACK, Zombie.State.CROSS] \
			or (_seen[z][0] as Vector3).distance_to(z.global_position) > 1.5
		if moved:
			_seen[z] = [z.global_position, 0.0]
		else:
			_seen[z][1] += WaveConfig.NUDGE_EVERY
			if _seen[z][1] >= WaveConfig.STUCK_TIME and _forgotten(z, prey):
				var i := director.pick_point()
				if i >= 0:
					z.global_position = director.all_points()[i] + Vector3(0, 0.1, 0)
					z.velocity = Vector3.ZERO
					_seen[z] = [z.global_position, 0.0]
		if z.target == null and z.lure_t <= 0.0:
			z.hear((prey.pick_random() as Node3D).global_position)


func _forgotten(z: Zombie, prey: Array[Node3D]) -> bool:
	return z.target == null and not director.in_view(z.global_position) \
		and prey.all(func(t: Node3D) -> bool: return t.global_position.distance_to(z.global_position) > 12.0)
