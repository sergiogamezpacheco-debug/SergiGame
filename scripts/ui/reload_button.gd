class_name ReloadButton
extends TouchControl
## Botón de recarga del arma en la mano. Solo aparece con las armas que tienen cargador. Gris si está lleno o no queda
## munición; mientras recarga, un arco enseña lo que falta.

var weapons: WeaponController
var _shown := []


func _init() -> void:
	super()
	control_id = "reload"


func radius_px() -> float:
	return unit * 0.062 * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * radius_px()


func shown() -> bool:
	return weapons.weapon().mag_size > 0


func hit_test(pos: Vector2) -> bool:
	return shown() and pos.distance_to(center) <= radius_px() * 1.2


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	weapons.reload()
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index == finger:
		finger = -1
	queue_redraw()


func _process(_delta: float) -> void:
	var w := weapons.weapon()
	var now := [shown(), w.can_reload(), snappedf(w.reload_progress(), 0.03)]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if not shown() and not editing:
		return
	var r := radius_px()
	var p := weapons.weapon().reload_progress()
	var col := Color(UiTheme.AMBER, 0.95) if weapons.weapon().can_reload() or p >= 0.0 else Color(0.6, 0.6, 0.6, 0.6)
	draw_circle(center, r, Color(UiTheme.AMBER, 0.35) if is_active() else Color(0, 0, 0, 0.35))
	draw_arc(center, r, 0, TAU, 32, Color(col, col.a * (0.35 if p >= 0.0 else 1.0)), maxf(2.0, unit * 0.005))
	if p > 0.0:
		draw_arc(center, r, -PI * 0.5, -PI * 0.5 + TAU * p, 32, col, maxf(4.0, unit * 0.009))
	# Icono: flecha que da la vuelta.
	var k := r * 0.46
	draw_arc(center, k, -PI * 0.25, PI * 1.35, 24, col, maxf(3.0, r * 0.12))
	var tip := center + Vector2.from_angle(-PI * 0.25) * k
	draw_colored_polygon(PackedVector2Array([tip + Vector2(r * 0.2, r * 0.12), tip + Vector2(-r * 0.24, r * 0.1), tip + Vector2(r * 0.12, -r * 0.26)]), col)
	draw_editor_frame()
