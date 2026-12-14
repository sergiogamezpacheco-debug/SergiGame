class_name Tutorial
extends Node
## Tutorial interactivo: cada paso solo avanza cuando el jugador HACE la acción.
## Orden: movimiento, cámara y disparo, salto, doble salto, deslizamiento, rueda de armas.

signal finished

var player: Player
var hud: Hud
var level: Node
var step := -1
var _start := {}
var _done_timer := 0.0

var steps := [
	{"text": "1/6  MOVIMIENTO\nArrastra el joystick de la izquierda para moverte en cualquier dirección.", "goal": 8.0},
	{"text": "2/6  CÁMARA Y DISPARO\nApoya el dedo en la mitad derecha: disparas mientras lo mantienes y la cámara sigue al dedo. Derriba 3 dianas.", "goal": 3.0},
	{"text": "3/6  SALTO\nToca rápido el botón rectangular de abajo para saltar.", "goal": 1.0},
	{"text": "4/6  DOBLE SALTO\nToca dos veces seguidas el botón rectangular: la segunda en el aire.", "goal": 1.0},
	{"text": "5/6  DESLIZAMIENTO\nMantén pulsado el botón rectangular mientras corres para deslizarte. Pasa bajo el túnel bajo.", "goal": 0.6},
	{"text": "6/6  RUEDA DE ARMAS\nMantén el botón de arriba a la derecha, arrastra hacia otra arma y suelta.", "goal": 1.0},
]
var targets_hit := 0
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
		1: v = targets_hit - _start["hits"]
		2: v = player.jump_count - _start["jumps"]
		3: v = player.double_jump_count - _start["djumps"]
		4: v = player.slide_time - _start["slide"]
		5: v = weapon_changes - _start["weap"]
	return clampf(v / goal, 0.0, 1.0)


func _refresh(p: float) -> void:
	hud.show_tutorial_step(steps[step]["text"], p)


func _process(delta: float) -> void:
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
