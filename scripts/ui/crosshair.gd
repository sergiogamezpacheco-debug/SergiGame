class_name Crosshair
extends Control
## Retícula central con marca de impacto. Solo dibujo, no recibe toques.

var hit_flash := 0.0
var fire_flash := 0.0
## 0..1: se mira por una mira con su propia retícula. Las rayas se apagan; la marca de impacto, no.
var sight := 0.0:
	set(v):
		if v != sight:
			sight = v
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func flash_hit() -> void:
	hit_flash = 0.15


func flash_fire() -> void:
	fire_flash = 0.06


func _process(delta: float) -> void:
	if hit_flash > 0.0 or fire_flash > 0.0:
		hit_flash = maxf(hit_flash - delta, 0.0)
		fire_flash = maxf(fire_flash - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var s := get_viewport_rect().size
	var c := s * 0.5
	var u := minf(s.x, s.y)
	var gap := u * (0.012 + fire_flash * 0.15)
	var len := u * 0.018
	var w := maxf(2.0, u * 0.003)
	var col := Color(1, 1, 1, 0.9 * (1.0 - sight))
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + d * gap, c + d * (gap + len), col, w)
	draw_circle(c, w * 0.8, col)
	if hit_flash > 0.0:
		var hc := Color(1, 0.3, 0.2, hit_flash / 0.15)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var n: Vector2 = d.normalized()
			draw_line(c + n * u * 0.02, c + n * u * 0.04, hc, w * 1.5)
