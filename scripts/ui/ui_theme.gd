class_name UiTheme
## Estética de los menús: negro, rojo oscuro y naranja infernal, con letra futurista
## (Orbitron para títulos, Rajdhani para el resto; ambas con licencia OFL, en assets/fonts).
## Todo se escala con el lado corto de la pantalla (u), así se ve igual en cualquier móvil.

const BLACK := Color(0.03, 0.015, 0.015)
const PANEL := Color(0.07, 0.025, 0.02, 0.94)
const PANEL_2 := Color(0.12, 0.04, 0.03, 0.96)
const RED := Color(0.62, 0.07, 0.04)
const RED_DARK := Color(0.28, 0.03, 0.02)
const ORANGE := Color(1.0, 0.42, 0.08)
const AMBER := Color(1.0, 0.68, 0.25)
const TEXT := Color(0.96, 0.91, 0.86)
const DIM := Color(0.68, 0.58, 0.53)

static var _body: Font
static var _bold: Font
static var _title: FontVariation


static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	return _body


static func bold_font() -> Font:
	if _bold == null:
		_bold = load("res://assets/fonts/Rajdhani-Bold.ttf")
	return _bold


static func title_font() -> Font:
	if _title == null:
		_title = FontVariation.new()
		_title.base_font = load("res://assets/fonts/Orbitron.ttf")
		_title.variation_opentype = {"wght": 800}
	return _title


static func _box(bg: Color, border: Color, bw: int, skew := 0.0, radius := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(0)
	b.border_width_left = bw
	b.border_width_bottom = maxi(1, bw / 3)
	b.skew = Vector2(skew, 0)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 18
	b.content_margin_right = 18
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	b.anti_aliasing = true
	return b


## Tema completo para una pantalla de lado corto u (en píxeles).
static func make(u: float) -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = int(maxf(15.0, u * 0.042))
	var bw := int(maxf(3.0, u * 0.006))
	# Botones: rectángulos inclinados, borde naranja a la izquierda.
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, _box(Color(0.1, 0.03, 0.025, 0.92), RED, bw, 0.18))
		t.set_stylebox("hover", type, _box(Color(0.18, 0.05, 0.03, 0.95), ORANGE, bw, 0.18))
		t.set_stylebox("pressed", type, _box(Color(0.55, 0.14, 0.04, 0.98), AMBER, bw, 0.18))
		t.set_stylebox("disabled", type, _box(Color(0.06, 0.04, 0.04, 0.7), Color(0.25, 0.2, 0.2), bw, 0.18))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, AMBER)
		t.set_color("font_pressed_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, Color(0.5, 0.45, 0.42))
	t.set_font("font", "Button", bold_font())
	# Paneles.
	var p := _box(PANEL, RED_DARK, bw)
	p.border_width_top = bw
	p.border_width_right = 1
	p.content_margin_left = u * 0.03
	p.content_margin_right = u * 0.03
	p.content_margin_top = u * 0.025
	p.content_margin_bottom = u * 0.025
	t.set_stylebox("panel", "PanelContainer", p)
	t.set_stylebox("panel", "PopupMenu", _box(PANEL_2, ORANGE, bw))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", AMBER)
	t.set_stylebox("hover", "PopupMenu", _box(Color(0.4, 0.1, 0.04), ORANGE, 0))
	t.set_font_size("font_size", "PopupMenu", int(maxf(16.0, u * 0.045)))
	t.set_constant("v_separation", "PopupMenu", int(u * 0.02))
	# Texto.
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", AMBER)
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", AMBER)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	# Deslizadores.
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.2, 0.08, 0.06)
	track.content_margin_top = u * 0.008
	track.content_margin_bottom = u * 0.008
	track.set_corner_radius_all(int(u * 0.006))
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = ORANGE
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	# Interruptores grandes, fáciles de pulsar con el pulgar.
	var sw_on := _switch(int(u * 0.1), true)
	var sw_off := _switch(int(u * 0.1), false)
	for n in ["checked", "checked_mirrored"]:
		t.set_icon(n, "CheckButton", sw_on)
	for n in ["unchecked", "unchecked_mirrored"]:
		t.set_icon(n, "CheckButton", sw_off)
	var grab := _grabber(int(u * 0.045))
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", grab)
	# Barras de progreso (estadísticas de armas).
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.18, 0.07, 0.05)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = ORANGE
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_constant("separation", "VBoxContainer", int(u * 0.018))
	t.set_constant("separation", "HBoxContainer", int(u * 0.02))
	t.set_constant("h_separation", "HFlowContainer", int(u * 0.02))
	t.set_constant("v_separation", "HFlowContainer", int(u * 0.02))
	# Barra de desplazamiento ancha para el dedo.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.05, 0.04, 0.6)
	sb.content_margin_left = u * 0.012
	var sg := StyleBoxFlat.new()
	sg.bg_color = RED
	sg.set_corner_radius_all(int(u * 0.01))
	t.set_stylebox("scroll", "VScrollBar", sb)
	t.set_stylebox("grabber", "VScrollBar", sg)
	t.set_stylebox("grabber_highlight", "VScrollBar", sg)
	t.set_stylebox("grabber_pressed", "VScrollBar", sg)
	return t


static func _switch(w: int, on: bool) -> ImageTexture:
	w = maxi(w, 40)
	var h := int(w * 0.5)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := h * 0.5
	var knob := Vector2(w - r if on else r, r)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			# Pastilla de fondo.
			var cx := clampf(p.x, r, w - r)
			var d := p.distance_to(Vector2(cx, r)) / r
			if d <= 1.0:
				var col := (RED if on else Color(0.2, 0.12, 0.1)) if d < 0.9 else (ORANGE if on else DIM.darkened(0.4))
				col.a = clampf((1.0 - d) * r, 0.0, 1.0)
				img.set_pixel(x, y, col)
			var dk := p.distance_to(knob) / (r * 0.72)
			if dk <= 1.0:
				var kc := AMBER if on else DIM
				kc.a = clampf((1.0 - dk) * r * 0.7, 0.0, 1.0)
				img.set_pixel(x, y, img.get_pixel(x, y).blend(kc))
	return ImageTexture.create_from_image(img)


static func _grabber(size: int) -> ImageTexture:
	size = maxi(size, 16)
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / (size * 0.5)
			if d <= 1.0:
				var col := AMBER if d < 0.55 else ORANGE.darkened(0.1)
				col.a = clampf((1.0 - d) * size * 0.5, 0.0, 1.0)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Etiqueta de título con la letra futurista.
static func title(text: String, size: int, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Botón con pequeña animación al pulsar (se hunde y vuelve).
static func button(text: String, on_press: Callable, min_size := Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06))
	b.button_up.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(func() -> void:
		Sfx.play("hit", 0.6, -10.0)
		on_press.call())
	return b


## Aparición suave de una pantalla (se desliza un poco y se ilumina).
static func fade_in(c: CanvasItem, time := 0.22) -> void:
	c.visible = true
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 1.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
