class_name TouchRouter
extends Control
## Reparto de dedos (multitouch).
## Cada dedo nuevo se asigna al primer control cuya zona contiene el punto, por prioridad:
## rueda de armas > botón de salto > joystick > zona de cámara/disparo.
## Ese dedo queda ligado a ese control hasta que se levanta, aunque salga de su zona,
## y ningún otro control puede robarlo. Así no hay conflictos ni entradas cruzadas.
##
## Los eventos se procesan en _input (antes que la GUI) y al momento, sin esperar al
## siguiente fotograma: una pulsación y su liberación dentro del mismo fotograma
## siguen produciendo su acción.

signal control_selected(control: TouchControl)

var controls: Array[TouchControl] = []   # en orden de prioridad
var owner_of: Dictionary = {}             # índice de dedo -> TouchControl
var blocked_rects: Array[Callable] = []   # zonas reservadas a botones de menú
var enabled := true
var editing := false

var _edit_finger := -1
var _edit_target: TouchControl
var _edit_offset := Vector2.ZERO
var selected: TouchControl


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func add_touch_control(c: TouchControl) -> void:
	controls.append(c)
	add_child(c)
	if is_inside_tree():
		c.apply_layout(get_viewport_rect().size)


func relayout() -> void:
	var s := get_viewport_rect().size
	for c in controls:
		c.apply_layout(s)


func _ready() -> void:
	get_viewport().size_changed.connect(relayout)
	Settings.changed.connect(relayout)
	relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


func release_all() -> void:
	for c in controls:
		c.cancel()
	owner_of.clear()
	_edit_finger = -1


func set_enabled(v: bool) -> void:
	if not v:
		release_all()
	enabled = v


func set_editing(v: bool) -> void:
	release_all()
	editing = v
	for c in controls:
		c.editing = v
		c.selected_in_editor = false
		c.queue_redraw()
	selected = null


func _is_blocked(pos: Vector2) -> bool:
	for f in blocked_rects:
		var r: Rect2 = f.call()
		if r.has_point(pos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		handle_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		handle_drag(event.index, event.position, event.relative)


func handle_touch(index: int, pos: Vector2, pressed: bool) -> void:
	if editing:
		_edit_touch(index, pos, pressed)
		return
	if pressed:
		if not enabled or owner_of.has(index) or _is_blocked(pos):
			return
		for c in controls:
			if c.hit_test(pos):
				# Un dedo extra sobre un control ya ocupado se ignora: no cae en la zona de
				# cámara/disparo por debajo ni le roba el control al primer dedo.
				if c.is_active():
					return
				owner_of[index] = c
				c.touch_down(index, pos)
				return
	else:
		var c: TouchControl = owner_of.get(index)
		if c:
			owner_of.erase(index)
			c.touch_up(index, pos)


func handle_drag(index: int, pos: Vector2, relative: Vector2) -> void:
	if editing:
		if index == _edit_finger and _edit_target:
			var s := get_viewport_rect().size
			var p := _edit_target.clamp_center(pos + _edit_offset)
			Settings.set_control(_edit_target.control_id, "pos", Vector2(p.x / s.x, p.y / s.y))
		return
	var c: TouchControl = owner_of.get(index)
	if c:
		c.touch_drag(index, pos, relative)


func _edit_touch(index: int, pos: Vector2, pressed: bool) -> void:
	if not pressed:
		if index == _edit_finger:
			_edit_finger = -1
			_edit_target = null
		return
	if _edit_finger != -1 or _is_blocked(pos):
		return
	for c in controls:
		if c.control_id != "" and c.editor_hit_test(pos):
			_edit_finger = index
			_edit_target = c
			_edit_offset = c.center - pos
			select(c)
			return


func select(c: TouchControl) -> void:
	selected = c
	for other in controls:
		other.selected_in_editor = other == c
		other.queue_redraw()
	control_selected.emit(c)
