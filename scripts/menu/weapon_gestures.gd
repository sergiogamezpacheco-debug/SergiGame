class_name WeaponGestures
extends Control
## Gestos sobre el arma en 3D de los menús (personalización y tienda): un dedo la gira y la inclina; dos dedos
## o la rueda la acercan. Solo cuentan los que empiezan en su zona. No dibuja nada.

const WHEEL := 0.08

var bg: MenuBackground
var zone := Rect2()           # en partes de la pantalla
var used := false             # ¿ha tocado ya el arma?
var _touches := {}
var _pinch_start := 0.0
var _zoom_start := 0.0


func _init(p_bg: MenuBackground, p_zone: Rect2) -> void:
	bg = p_bg
	zone = p_zone
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func reset() -> void:
	_touches.clear()
	used = false


func _hit(p: Vector2) -> bool:
	return zone.has_point(p / get_viewport_rect().size)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _hit(event.position):
			_touches[event.index] = event.position
			used = true
		elif not event.pressed:
			_touches.erase(event.index)
		if _touches.size() == 2:
			_pinch_start = _finger_gap()
			_zoom_start = bg.weapon_zoom
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var vs := get_viewport_rect().size
		_touches[event.index] = event.position
		if _touches.size() == 1:
			bg.turn_weapon(event.relative / minf(vs.x, vs.y))
		elif _touches.size() == 2 and _pinch_start > 1.0:
			bg.zoom_weapon(_zoom_start + (_finger_gap() - _pinch_start) / (minf(vs.x, vs.y) * 0.6))
	elif event is InputEventMouseButton and event.pressed and _hit(event.position):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			bg.zoom_weapon(bg.weapon_zoom + WHEEL)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			bg.zoom_weapon(bg.weapon_zoom - WHEEL)


func _finger_gap() -> float:
	var p := _touches.values()
	return (p[0] as Vector2).distance_to(p[1])
