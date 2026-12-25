class_name Arena
extends Node3D
## Oleadas de enemigos (los cinco del infierno tecnológico).
## Al morir, el jugador reaparece al instante y la oleada actual vuelve a empezar.

signal wave_started(number: int)
signal wave_cleared(number: int)
signal enemies_changed(remaining: int)
## Ha muerto un enemigo (no se emite al retirarlos por reiniciar). kind = su nombre en create_enemy.
signal enemy_killed(enemy: Enemy, kind: String)

const MAX_ACTIVE := 10
const BREAK_TIME := 3.0

## Composición de cada oleada. Después de la última se repiten con más enemigos.
const WAVES := [
	{"condenado": 3, "desgarrador": 2},
	{"condenado": 3, "calavera": 2, "desgarrador": 2},
	{"verdugo": 1, "condenado": 2, "ejecutor": 1, "desgarrador": 2},
	{"verdugo": 1, "calavera": 2, "ejecutor": 2, "condenado": 3, "desgarrador": 2},
]
## Sala de pruebas: los cinco de uno en uno, luego por parejas y al final juntos.
const TRIAL_WAVES := [
	{"condenado": 1},
	{"desgarrador": 1},
	{"verdugo": 1},
	{"ejecutor": 1},
	{"calavera": 1},
	{"verdugo": 1, "calavera": 1},
	{"ejecutor": 1, "desgarrador": 2},
	{"condenado": 2, "desgarrador": 2, "verdugo": 1, "ejecutor": 1, "calavera": 1},
]
const SPAWN_POINTS := [
	Vector3(-30, 0.5, -30), Vector3(30, 0.5, -30), Vector3(0, 0.5, -36), Vector3(-34, 0.5, 0),
	Vector3(34, 0.5, -8), Vector3(30, 0.5, 30), Vector3(-30, 0.5, 30), Vector3(14, 0.5, -36),
]

## Zona de pruebas de los tres enemigos principales: primero uno a uno y luego juntos.
const BEAST_WAVES := [
	{"loupoli": 1},
	{"depredador": 2},
	{"juggernaut": 1},
	{"loupoli": 1, "depredador": 1},
	{"loupoli": 1, "depredador": 2, "juggernaut": 1},
	{"ninja": 1},
	{"ninja": 1, "depredador": 1, "loupoli": 1},
]
## Oleadas del nivel cargado (por defecto, las de siempre).
static var wave_list: Array = WAVES

## Puntos de aparición del nivel cargado (por defecto, los de la sala de pruebas).
static var spawn_list: Array = SPAWN_POINTS

var player: Player
var wave := 0
var active := false
var queue: Array[String] = []
var alive_enemies: Array[Enemy] = []
var kills := 0
var _spawn_timer := 0.0
var _break := -1.0


func start(from_wave := 1) -> void:
	active = true
	_begin_wave(from_wave)


func stop() -> void:
	active = false
	_clear()
	queue.clear()
	_break = -1.0
	enemies_changed.emit(0)


func restart_wave() -> void:
	if active:
		_begin_wave(maxi(wave, 1))


func remaining() -> int:
	return alive_enemies.size() + queue.size()


func _clear() -> void:
	for e in alive_enemies:
		if is_instance_valid(e):
			e.queue_free()
	alive_enemies.clear()
	# Los que están haciendo la animación de muerte también se retiran.
	for e in get_tree().get_nodes_in_group("dying_enemies"):
		e.queue_free()
	if EnemyProjectiles.instance:
		EnemyProjectiles.instance.clear()


func _begin_wave(n: int) -> void:
	_clear()
	wave = n
	_break = -1.0
	queue.clear()
	var def: Dictionary = wave_list[(n - 1) % wave_list.size()]
	var extra := (n - 1) / wave_list.size()
	for kind in def.keys():
		for i in int(def[kind]) + extra:
			queue.append(kind)
	queue.shuffle()
	_spawn_timer = 0.5
	print("[juego] oleada ", n)
	wave_started.emit(n)
	enemies_changed.emit(remaining())


static func create_enemy(kind: String) -> Enemy:
	match kind:
		"condenado": return Condenado.new()
		"desgarrador": return Desgarrador.new()
		"calavera": return Calavera.new()
		"verdugo": return Verdugo.new()
		"ejecutor": return Ejecutor.new()
		"loupoli": return Loupoli.new()
		"depredador": return DepredadorOseo.new()
		"juggernaut": return Juggernaut.new()
		"ninja": return NinjaInfernal.new()
		"samurai": return SamuraiInfernal.new()
		"guardian": return GuardianSerpentino.new()
		"grandullon": return Grandullon.new()
		"ronin": return RoninCarmesi.new()
	return null


func spawn(kind: String, pos: Vector3) -> Enemy:
	var e := create_enemy(kind)
	e.player = player
	add_child(e)
	# Los invocados por la arena saben dónde empezó el jugador (lo "oyen"), pero solo
	# atacan cuando lo ven: no detectan a través de paredes.
	e.aware = true
	e.last_seen_pos = player.global_position if player else pos
	e.global_position = pos + (Vector3(0, 4, 0) if e is Calavera else Vector3.ZERO)
	e.killed.connect(_on_killed.bind(kind))
	alive_enemies.append(e)
	if Fx.instance:
		Fx.instance.burst(e.global_position + Vector3(0, 1, 0), e.color, 6, 4.0)
	return e


func _on_killed(e: Enemy, kind: String) -> void:
	alive_enemies.erase(e)
	kills += 1
	enemies_changed.emit(remaining())
	enemy_killed.emit(e, kind)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if _break >= 0.0:
		_break -= delta
		if _break < 0.0:
			_begin_wave(wave + 1)
		return
	_spawn_timer -= delta
	if not queue.is_empty() and _spawn_timer <= 0.0 and alive_enemies.size() < MAX_ACTIVE:
		_spawn_timer = 0.6
		# El punto de aparición más lejano de los visibles al jugador entre unos cuantos al azar.
		var best: Vector3 = spawn_list[0]
		var best_d := -1.0
		for i in 3:
			var p: Vector3 = spawn_list[randi() % spawn_list.size()]
			var d := p.distance_to(player.global_position)
			if d > best_d:
				best_d = d
				best = p
		spawn(queue.pop_back(), best)
	if queue.is_empty() and alive_enemies.is_empty():
		wave_cleared.emit(wave)
		_break = BREAK_TIME
