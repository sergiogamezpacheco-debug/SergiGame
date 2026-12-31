class_name SprintButton
extends TouchControl
## Botón de sprint: se corre mientras se mantiene pulsado y al soltarlo se vuelve a la velocidad normal. Si se agota la
## estamina se apaga solo y hay que volver a pulsarlo.

var player: Player
var beside: DodgeButton          # en pantallas poco alargadas (tabletas) se aparta de él
var _shown := []


func _init() -> void:
	super()
	control_id = "sprint"


func apply_layout(s: Vector2) -> void:
	super(s)
	if beside and (Settings.control_cfg(control_id)["pos"] as Vector2).is_equal_approx(Settings.DEFAULT_LAYOUT["sprint"]["pos"]):
		# En tabletas 4:3 no cabe entre la esquiva y las habilidades sin pisarlas: se pone encima de la esquiva.
		var edge := beside.center + beside.half_extent() * Vector2(1, -1)
		if screen.x - edge.x < unit * 0.33:
			center = Vector2(screen.x * 0.836, edge.y - radius_px() - unit * 0.008)


func radius_px() -> float:
	return unit * 0.062 * user_scale


func half_extent() -> Vector2:
	return Vector2.ONE * radius_px()


func hit_test(pos: Vector2) -> bool:
	return pos.distance_to(center) <= radius_px() * 1.2


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	player.set_sprint(true)
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index != finger:
		return
	finger = -1
	player.set_sprint(false)
	queue_redraw()


func _process(_delta: float) -> void:
	var now := [player.is_sprinting, player.stamina >= Player.STAMINA_MIN_START]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var r := radius_px()
	var ready := player.is_sprinting or player.stamina >= Player.STAMINA_MIN_START
	var col := Color(DodgeButton.READY_COLOR, 0.95) if ready else Color(0.55, 0.55, 0.55, 0.6)
	draw_circle(center, r, Color(DodgeButton.READY_COLOR, 0.35) if player.is_sprinting else Color(0, 0, 0, 0.35))
	draw_arc(center, r, 0, TAU, 32, col, maxf(2.0, unit * 0.005))
	var s := r * 0.26
	for i in 2:
		var tip := center + Vector2(0, -r * 0.52 + i * s * 0.95)
		draw_polyline(PackedVector2Array([tip + Vector2(-s * 1.2, s), tip, tip + Vector2(s * 1.2, s)]), col, maxf(3.0, s * 0.35))
	var f := UiTheme.bold_font()
	var fs := int(r * 0.4)
	draw_string(f, center + Vector2(-f.get_string_size("SPRINT", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, r * 0.56), "SPRINT", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if ready else col)
	draw_editor_frame()
