class_name RefugeInteraction
extends TouchControl
## Botón INTERACTUAR. Solo aparece cuando hay algo cerca con lo que se puede hacer algo, y el resto del tiempo no ocupa
## pantalla ni toques. Sirve para cualquier nodo del grupo "refuge_interact" con:
##   interact_point() -> Vector3, interact_range() -> float,
##   interact_options(jugador) -> [{id, text, sub, direct}]   y   interact(id, jugador).
## La primera opción es el botón. Si es "direct" actúa al momento; si no, abre las demás (las órdenes de un civil).

const MENU_TIME := 5.0

signal used(target: Node3D, option: String)

var player: Player
var hands: HammerHands
var busy: Array[Callable] = []     # otras cosas que ocupan las manos (un botiquín)
var focus: Node3D                  # con quién se puede interactuar ahora
var options: Array = []
var open := false
## En el móvil de un invitado lo que se pide lo hace el anfitrión: (con quién, qué) -> true si ya se lo ha mandado.
var relay := Callable()
## Lo que tarda y se ve en las manos (vendar, reanimar): (con quién, qué) -> true si ya lo está haciendo.
var starter := Callable()
var _t := 0.0
var _menu_left := 0.0
var _pressed := -1
var _shown := []


func setup(p: Player, p_hands: HammerHands) -> void:
	player = p
	hands = p_hands
	name = "interact"


func _physics_process(delta: float) -> void:
	_menu_left -= delta
	if open and _menu_left <= 0.0:
		open = false
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.08
	refresh()


func refresh() -> void:
	var best := find()
	if best != focus:
		focus = best
		open = false
	options = focus.call("interact_options", player) if focus else []
	var now := [focus, options, open, _pressed]
	if now != _shown:
		_shown = now.duplicate(true)
		queue_redraw()


## Lo más cercano y más centrado en la pantalla.
func find() -> Node3D:
	if hands.is_working() or busy.any(func(c: Callable) -> bool: return c.call()) or player.health <= 0.0 or not player.is_inside_tree():
		return null
	var best: Node3D = null
	var top := INF
	var eye := player.camera.global_position
	var fwd := -player.camera.global_basis.z
	for n: Node3D in get_tree().get_nodes_in_group("refuge_interact"):
		var p: Vector3 = n.call("interact_point")
		var flat := Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		if flat > float(n.call("interact_range")) or absf(p.y - eye.y) > 1.9:
			continue
		var facing := fwd.dot((p - eye).normalized())
		if facing < 0.55:
			continue
		var score := flat + (1.0 - facing) * 5.0 - (0.4 if n == focus else 0.0) - (4.0 if n is PlayerDown and (n as PlayerDown).down else 0.0)      # un caído, antes que nada
		if score < top and not (n.call("interact_options", player) as Array).is_empty() and _reachable(eye, p):
			top = score
			best = n
	return best


## Nada de hablar a través de las paredes. Los tablones y la propia puerta no cuentan.
func _reachable(eye: Vector3, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye, eye.lerp(p, 0.92), WeaponController.LAYER_WORLD)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit["collider"] is BarricadePlank or hit["collider"] is FarmDoor or hit["collider"] is FarmWindow


# ------------------------------------------------------------------ botones

## Lo que hay en pantalla ahora: [opción, rectángulo].
func pills() -> Array:
	var out: Array = []
	if focus == null or options.is_empty():
		return out
	var h := unit * 0.112
	var y := screen.y * 0.655
	if not open:
		var w := unit * 0.5
		out.append([options[0], Rect2(screen.x * 0.5 - w * 0.5, y - h * 0.5, w, h)])
		for i in range(1, options.size()):
			if options[i].get("direct", false):
				out.append([options[i], Rect2(screen.x * 0.5 + w * 0.5 + unit * 0.025, y - h * 0.5, unit * 0.22, h)])
		return out
	var w := unit * 0.42
	var list := options.slice(1).filter(func(o: Dictionary) -> bool: return not o.get("direct", false))
	var n := list.size()
	for i in n:
		out.append([list[i], Rect2(screen.x * 0.5 + (i - n * 0.5) * (w + unit * 0.025) + unit * 0.0125, y - h * 0.5, w, h)])
	return out


func half_extent() -> Vector2:
	return Vector2(unit * 0.25, unit * 0.06)


func hit_test(pos: Vector2) -> bool:
	for p: Array in pills():
		if (p[1] as Rect2).grow(unit * 0.008).has_point(pos):
			return true
	return false


func editor_hit_test(_pos: Vector2) -> bool:
	return false


## Actúa al apoyar el dedo, como el resto de botones.
func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	var all := pills()
	for i in all.size():
		if (all[i][1] as Rect2).grow(unit * 0.008).has_point(pos):
			_pressed = i
			choose(all[i][0])
			break
	refresh()


func touch_up(index: int, _pos: Vector2) -> void:
	if index == finger:
		finger = -1
	_pressed = -1
	refresh()


func choose(o: Dictionary) -> void:
	if o["id"] == "":
		open = true
		_menu_left = MENU_TIME
		return
	open = false
	var who := focus
	Sfx.play("rifle_selector", 0.9, -6.0)
	if starter.is_valid() and starter.call(who, o["id"]):
		pass
	elif who is Barricade and o["id"] == "place":
		if player.weapons.item:
			player.weapons.item.call("stow")
		hands.start(who)
	elif not relay.is_valid() or not relay.call(who, o["id"]):
		who.call("interact", o["id"], player)
	used.emit(who, o["id"])


## Teclado, solo para probar en ordenador: F interactúa (o la primera orden) y G la segunda opción.
func key(i: int) -> void:
	var all := pills()
	if i < all.size():
		choose(all[i][0])
		refresh()


func _draw() -> void:
	if editing:
		return
	var all := pills()
	for i in all.size():
		var o: Dictionary = all[i][0]
		var r: Rect2 = all[i][1]
		var main := i == 0 and not open
		var on: bool = o.get("current", false)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.45, 0.13, 0.04, 0.95) if _pressed == i or on else Color(0.07, 0.03, 0.025, 0.82)
		sb.set_corner_radius_all(int(r.size.y * 0.22))
		sb.set_border_width_all(int(maxf(2.0, unit * 0.005)))
		sb.border_color = UiTheme.AMBER if on else (UiTheme.ORANGE if main or open else Color(0.6, 0.45, 0.38))
		draw_style_box(sb, r)
		var sub: String = "ORDEN ACTUAL" if on else o["sub"]
		var c := r.get_center()
		_text(o["text"], c - Vector2(0, unit * 0.017 if sub != "" else 0.0), 0.04, Color.WHITE)
		if sub != "":
			_text(sub, c + Vector2(0, unit * 0.026), 0.029, UiTheme.AMBER)


func _text(t: String, at: Vector2, size: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(unit * size)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, at + Vector2(-w * 0.5, fs * 0.34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
