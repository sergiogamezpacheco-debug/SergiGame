class_name DodgeButton
extends TouchControl
## Botón de esquiva lateral (uno a cada lado del botón de salto). Actúa al apoyar el dedo, una
## esquiva por pulsación: mantenerlo no repite. Si no hay estamina para una esquiva se ve gris,
## se va llenando hasta que vuelve a haberla, y pulsarlo da un destello rojo.

const W_FRAC := 0.15
const H_FRAC := 0.13
const GAP_FRAC := 0.03
const SIDE_SHARE := 0.21      # parte del hueco entre el salto y el borde de la pantalla que puede ocupar
const FLASH_TIME := 0.25
const READY_COLOR := Color(0.35, 0.9, 1.0)   # el mismo cian de la barra de estamina

var player: Player
var side := 1                 # -1 izquierda, 1 derecha
var jump: JumpSlideButton
var _flash := 0.0
var _shown := []              # lo último dibujado: solo se redibuja si cambia


func _init(p_side: int, p_player: Player, p_jump: JumpSlideButton) -> void:
	super()
	side = p_side
	player = p_player
	jump = p_jump
	control_id = "dodge_left" if side < 0 else "dodge_right"


## Sin posición propia (0, 0) va pegado al botón de salto y lo sigue si se mueve o cambia de
## tamaño. Al arrastrarlo en el editor pasa a tener la suya.
func apply_layout(screen_size: Vector2) -> void:
	super(screen_size)
	if Vector2(Settings.control_cfg(control_id)["pos"]) == Vector2.ZERO:
		var x := jump.half_extent().x + unit * GAP_FRAC + half_extent().x
		center = clamp_center(jump.center + Vector2(x * side, 0))


## En pantallas poco alargadas (tabletas 4:3) se estrecha para no pisar el joystick.
func half_extent() -> Vector2:
	var room := maxf(screen.x * 0.5 - unit * JumpSlideButton.W_FRAC * 0.5, 0.0)
	return Vector2(minf(unit * W_FRAC, room * SIDE_SHARE), unit * H_FRAC) * user_scale * 0.5


func hit_test(pos: Vector2) -> bool:
	var h := half_extent()
	return Rect2(center - h, h * 2).grow(unit * 0.02).has_point(pos)


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	if not player.dodge(side):
		_flash = FLASH_TIME
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index == finger:
		finger = -1
	queue_redraw()


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	var now := [player.can_dodge(), snappedf(_charge(), 0.05), _flash > 0.0]
	if now != _shown:
		_shown = now
		queue_redraw()


func _charge() -> float:
	return clampf(player.stamina / Player.DODGE_COST, 0.0, 1.0)


func _draw() -> void:
	var h := half_extent()
	var rect := Rect2(center - h, h * 2)
	var ready := player.can_dodge()
	draw_rect(rect, Color(READY_COLOR, 0.4) if is_active() and ready else Color(0, 0, 0, 0.30))
	if not ready:
		var fill := rect.size.y * _charge()
		draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - fill), Vector2(rect.size.x, fill)), Color(0.6, 0.6, 0.6, 0.25))
	var col := Color(READY_COLOR, 0.9) if ready else Color(0.55, 0.55, 0.55, 0.6)
	if _flash > 0.0:
		col = Color(1, 0.2, 0.15, 1)
	draw_rect(rect, col, false, maxf(2.0, unit * 0.005))
	# Icono: doble flecha hacia el lado de la esquiva.
	var s := minf(h.x, h.y) * 0.45
	for i in 2:
		var tip := center + Vector2((s * 1.0 - i * s * 0.9) * side, 0)
		draw_polyline(PackedVector2Array([tip + Vector2(-s * 0.8 * side, -s), tip, tip + Vector2(-s * 0.8 * side, s)]), col, maxf(3.0, s * 0.28))
	draw_editor_frame()
