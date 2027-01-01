class_name WeaponSlots
extends TouchControl
## Las dos armas, a la derecha: la principal arriba y la secundaria debajo, cada una en su rectángulo con su silueta blanca y su
## munición. La que se lleva en la mano destaca. Un toque en un rectángulo saca esa arma; si se tenía un objeto médico en la
## mano, lo guarda; en la que ya se lleva, la inspecciona (las que tienen esa animación: Weapon.inspect). Las siluetas salen de los modelos del juego (tools/weapon_icons.gd).

const W := 0.30
const H := 0.115
const GAP := 0.016

var weapons: WeaponController
var _shown := []
static var _icons := {}


func _init() -> void:
	super()
	control_id = "wheel"          # el mismo hueco del editor que tenía la rueda de armas


func size_px() -> Vector2:
	return Vector2(W, H) * unit * user_scale * _fit()


## Siempre son dos; solo las pruebas de armas llevan más, y entonces se estrechan para ocupar lo mismo.
func _fit() -> float:
	return minf(2.0 / maxi(weapons.count(), 1), 1.0) if weapons else 1.0


func half_extent() -> Vector2:
	var n := weapons.count() if weapons else 2
	return Vector2(W, H * n + GAP * (n - 1)) * unit * user_scale * _fit() * 0.5


func rect(i: int) -> Rect2:
	var s := size_px()
	return Rect2(center - half_extent() + Vector2(0, i * (s.y + GAP * unit * user_scale * _fit())), s)


func hit_test(pos: Vector2) -> bool:
	return _at(pos) >= 0


func _at(pos: Vector2) -> int:
	for i in weapons.count():
		if rect(i).grow(GAP * unit * 0.5).has_point(pos):
			return i
	return -1


func touch_down(index: int, pos: Vector2) -> void:
	finger = index
	var i := _at(pos)
	if i == weapons.current and weapons.item == null:
		weapons.inspect()
	else:
		weapons.select(i)
	queue_redraw()


func touch_up(index: int, _pos: Vector2) -> void:
	if index == finger:
		finger = -1


## Silueta de un arma. null si no hay imagen (se dibuja entonces la forma sencilla de Weapon.shape).
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var path := "res://assets/ui/weapons/%s.png" % id
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]


func _process(_delta: float) -> void:
	var now := [weapons.current, weapons.item != null]
	for w in weapons.weapons:
		now.append_array([w.id, w.ammo_count(), w.out_of_ammo()])
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if weapons == null:
		return
	for i in weapons.count():
		var w := weapons.get_weapon(i)
		var r := rect(i)
		var on := i == weapons.current and weapons.item == null
		draw_rect(r, Color(0.16, 0.10, 0.06, 0.78) if on else Color(0.03, 0.03, 0.04, 0.5))
		draw_rect(r, Color(UiTheme.AMBER, 0.95) if on else Color(1, 1, 1, 0.35), false, maxf(2.0, unit * (0.005 if on else 0.003)))
		if on:
			draw_rect(Rect2(r.position, Vector2(r.size.x * 0.022, r.size.y)), UiTheme.AMBER)
		var white := Color(1, 1, 1, 1.0 if on else 0.62)
		var melee := w.is_melee()
		var box := Rect2(r.position + r.size * Vector2(0.05, 0.1), r.size * Vector2(0.90 if melee else 0.58, 0.8))
		var tex := icon(w.id)
		if tex:
			var k := minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
			var s := tex.get_size() * k
			draw_texture_rect(tex, Rect2(box.get_center() - s * 0.5, s), false, white)
		else:
			draw_silhouette(self, w.shape, white, box.get_center(), minf(box.size.x * 0.5, box.size.y * 0.8))
		if melee:
			continue
		var parts := w.ammo_count().split(" / ")
		var col := Color(1, 0.35, 0.25) if w.out_of_ammo() else white
		var right := r.end.x - r.size.x * 0.04
		_num(parts[0], Vector2(right, r.position.y + r.size.y * (0.50 if parts.size() > 1 else 0.66)), r.size.y * 0.46, col)
		if parts.size() > 1:
			_num("/ " + parts[1], Vector2(right, r.position.y + r.size.y * 0.87), r.size.y * 0.30, Color(col, col.a * 0.8))
	draw_editor_frame()


## Número pegado a la derecha.
func _num(t: String, at: Vector2, h: float, col: Color) -> void:
	var f := UiTheme.bold_font()
	var fs := int(h)
	var o := at - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 0)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.7 * col.a))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Forma sencilla de un arma (también la usa la lista del arsenal).
static func draw_silhouette(ci: CanvasItem, shape: Array, color: Color, at: Vector2, half_size: float) -> void:
	if shape.size() < 3:
		ci.draw_circle(at, half_size * 0.5, color)
		return
	var pts := PackedVector2Array()
	for p in shape:
		pts.append(at + Vector2(p) * half_size)
	ci.draw_colored_polygon(pts, color)
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, color.darkened(0.6), maxf(1.5, half_size * 0.06), true)
