class_name Tutorial
extends Node
## Tutorial interactivo: cada paso solo avanza cuando el jugador HACE la acción.
## Orden: movimiento, cámara y disparo, salto, doble salto, deslizamiento, cambio de arma.

signal finished

var player: Player
var hud: Hud
var level: Node
var step := -1
var _start := {}
var _done_timer := 0.0

var steps := [
	{"text": "1/8  MOVIMIENTO\nArrastra el joystick de la izquierda para moverte en cualquier dirección. Mantén SPRINT para correr: gasta estamina.", "goal": 8.0},
	{"text": "2/8  MIRAR SIN DISPARAR\nToca la mitad derecha y arrastra enseguida: la cámara gira sin disparar. Gira media vuelta.", "goal": PI},
	{"text": "3/8  DISPARAR Y APUNTAR\nApoya el dedo en la mitad derecha y déjalo quieto un momento (0,3 s): empiezas a disparar. Sin levantarlo, arrastra para apuntar. Derriba 3 dianas.", "goal": 3.0},
	{"text": "4/8  SALTO\nToca rápido el botón rectangular de abajo para saltar.", "goal": 1.0},
	{"text": "5/8  DOBLE SALTO\nToca dos veces seguidas el botón rectangular: la segunda en el aire.", "goal": 1.0},
	{"text": "6/8  DESLIZAMIENTO\nMantén pulsado el botón rectangular mientras corres. Gasta estamina (barra azul). Pasa bajo el túnel bajo.", "goal": 0.6},
	{"text": "7/8  CARRERA POR PAREDES\nCorre hacia una pared con franjas ámbar, salta y pégate a ella: correrás solo por la pared. Gasta estamina.", "goal": 1.0},
	{"text": "8/8  CAMBIAR DE ARMA\nArriba a la derecha llevas la principal y la secundaria. Toca la otra para sacarla.", "goal": 1.0},
]
var targets_hit := 0
var _look_only := 0.0   # radianes girados en gestos de solo cámara
var _last_look := 0.0
var weapon_changes := 0


func start() -> void:
	targets_hit = 0
	weapon_changes = 0
	if not hud.tutorial_skip.pressed.is_connected(skip):
		hud.tutorial_skip.pressed.connect(skip)
	if not player.weapons.target_hit.is_connected(_on_target_hit):
		player.weapons.target_hit.connect(_on_target_hit)
		player.weapons.weapon_changed.connect(_on_weapon_changed)
	_go(0)


func _on_target_hit(_t) -> void:
	targets_hit += 1


func _on_weapon_changed(_i) -> void:
	weapon_changes += 1


func _go(i: int) -> void:
	step = i
	_done_timer = 0.0
	_start = {
		"dist": player.distance_moved, "hits": targets_hit, "jumps": player.jump_count,
		"djumps": player.double_jump_count, "slide": player.slide_time, "weap": weapon_changes,
		"wall": player.wallrun_time, "look": _look_only,
	}
	if level and level.has_method("reset_targets"):
		level.reset_targets()
	_refresh(0.0)


func progress() -> float:
	if step < 0 or step >= steps.size():
		return 0.0
	var goal: float = steps[step]["goal"]
	var v := 0.0
	match step:
		0: v = player.distance_moved - _start["dist"]
		1: v = _look_only - _start["look"]
		2: v = targets_hit - _start["hits"]
		3: v = player.jump_count - _start["jumps"]
		4: v = player.double_jump_count - _start["djumps"]
		5: v = player.slide_time - _start["slide"]
		6: v = player.wallrun_time - _start["wall"]
		7: v = weapon_changes - _start["weap"]
	return clampf(v / goal, 0.0, 1.0)


func _refresh(p: float) -> void:
	hud.show_tutorial_step(steps[step]["text"], p)


func _process(delta: float) -> void:
	# Acumula lo girado solo durante gestos de "solo cámara" (modo B).
	var d := player.total_look - _last_look
	_last_look = player.total_look
	if hud.look_zone.gesture == LookFireZone.Gesture.LOOK:
		_look_only += d
	if step < 0:
		return
	if step >= steps.size():
		_done_timer += delta
		if _done_timer > 4.0:
			step = -1
			hud.hide_tutorial()
		return
	var p := progress()
	if p >= 1.0:
		_done_timer += delta
		hud.show_tutorial_step("¡Bien hecho!", 1.0)
		if _done_timer > 0.6:
			if step + 1 >= steps.size():
				_complete()
			else:
				_go(step + 1)
	else:
		_refresh(p)


func _complete() -> void:
	step = steps.size()
	_done_timer = 0.0
	Settings.set_value("tutorial_done", true)
	Settings.save_settings()
	hud.show_tutorial_step("TUTORIAL COMPLETADO\nAhora combina todo: muévete, salta, deslízate y dispara a la vez.", -1.0, false)
	finished.emit()


func skip() -> void:
	step = -1
	hud.hide_tutorial()
	Settings.set_value("tutorial_done", true)
	Settings.save_settings()
	finished.emit()


func is_running() -> bool:
	return step >= 0 and step < steps.size()
