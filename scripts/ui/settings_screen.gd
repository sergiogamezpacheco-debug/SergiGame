class_name SettingsScreen
extends PanelContainer
## Pantalla de CONFIGURACIÓN, la misma en el menú principal y en la pausa.
## Pestañas: Gráficos, Controles, Audio, Juego y Avanzado (valores provisionales de prueba).
## Cada cambio se aplica al momento y se guarda solo (ver Settings).

signal closed
signal edit_layout_requested
signal replay_tutorial_requested
signal show_log_requested

const TABS := ["GRÁFICOS", "CONTROLES", "AUDIO", "JUEGO", "AVANZADO"]

var in_game := false
var u := 720.0
var _tab_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _scroll: ScrollContainer
var _current := 0
var _syncing := false
var _note: Label


func _init(game := false) -> void:
	in_game = game


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	Settings.changed.connect(sync)
	_build()


func _build() -> void:
	var vb := VBoxContainer.new()
	add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(UiTheme.title("CONFIGURACIÓN", int(u * 0.06), UiTheme.ORANGE))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(UiTheme.button("Restablecer", _reset, Vector2(u * 0.32, u * 0.1)))
	top.add_child(UiTheme.button("VOLVER", close, Vector2(u * 0.3, u * 0.1)))
	var tabs := HBoxContainer.new()
	vb.add_child(tabs)
	for i in TABS.size():
		var b := UiTheme.button(TABS[i], show_tab.bind(i), Vector2(0, u * 0.095))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		_tab_buttons.append(b)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_scroll)
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(holder)
	for i in TABS.size():
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.add_child(page)
		_pages.append(page)
	_build_graphics(_pages[0])
	_build_controls(_pages[1])
	_build_audio(_pages[2])
	_build_game(_pages[3])
	_build_advanced(_pages[4])
	_note = Label.new()
	_note.modulate = UiTheme.DIM
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_note)
	show_tab(0)


func show_tab(i: int) -> void:
	_current = i
	for k in _pages.size():
		_pages[k].visible = k == i
		_tab_buttons[k].set_pressed_no_signal(k == i)
	_scroll.scroll_vertical = 0
	_note.text = ""
	sync()


func open() -> void:
	sync()
	UiTheme.fade_in(self)


func close() -> void:
	ConfirmDialog.close_in(self)
	Settings.save_settings()
	visible = false
	closed.emit()


func _reset() -> void:
	ConfirmDialog.open(self, u, "¿RESTABLECER LA CONFIGURACIÓN?", [],
		"Gráficos, controles, audio y juego vuelven a sus valores de serie. El equipamiento y el progreso se conservan.", "RESTABLECER", _do_reset)


func _do_reset() -> void:
	Settings.reset_config()
	_note.text = "Configuración restablecida. El equipamiento y el progreso se conservan."


# ------------------------------------------------------------------ pestañas

func _build_graphics(v: VBoxContainer) -> void:
	_section(v, "Calidad")
	var q := _options("quality", ["Baja", "Media", "Alta", "Personalizada"], [0, 1, 2, -1])
	q.item_selected.connect(func(i: int) -> void:
		if i <= 2:
			Settings.apply_quality_preset(i)
		else:
			sync())
	_row(v, "Calidad gráfica", q, "Cambia a la vez resolución, sombras y efectos.")
	_row(v, "Escala de renderizado 3D", _options("render_scale", ["Automática", "100 %", "85 %", "70 %", "50 %"], [0.0, 1.0, 0.85, 0.7, 0.5]),
		"Menos resolución = más FPS y menos calor. El HUD siempre se ve nítido.")
	_row(v, "Efectos visuales", _options("effects_level", ["Bajos", "Medios", "Altos"], [0, 1, 2]), "Fragmentos, chispas y partículas.")
	_row(v, "Sombras", _check("shadows"), "Sombras de la luz principal. Gasta más batería.")
	_row(v, "Límite de FPS", _options("fps_limit", ["30", "60", "Sin límite"], [30, 60, 0]), "60 recomendado: fluido y sin calentar tanto.")
	_row(v, "Efectos de velocidad", _check("speed_effects"), "Líneas en los bordes y campo de visión más abierto al ir rápido.")
	_row(v, "Sacudida de cámara", _check("camera_shake"))
	_section(v, "Gore")
	_row(v, "Sangre", _options("gore_blood", ["Poca", "Normal", "Mucha"], [0, 1, 2]))
	_row(v, "Desmembramientos", _check("gore_limbs"), "Los enemigos pueden perder brazos, piernas y cabeza.")
	_row(v, "Duración de los restos", _options("gore_remains", ["Corta", "Normal", "Larga"], [0, 1, 2]), "Cuánto tiempo se quedan la sangre y los trozos. No hay más a la vez: se quita lo más viejo.")


func _build_controls(v: VBoxContainer) -> void:
	_section(v, "Cámara")
	_row(v, "Sensibilidad de cámara", _slider(0.2, 3.0, 0.05, "look_sensitivity", "x%.2f"))
	_row(v, "Sensibilidad de apuntado", _slider(0.3, 2.0, 0.05, "aim_sensitivity", "x%.2f"), "Se aplica mientras disparas (dedo mantenido).")
	_row(v, "Invertir eje vertical", _check("invert_y"))
	var mode := _options("look_mode", ["Arrastre directo", "Joystick de velocidad"], ["drag", "stick"])
	_row(v, "Modo de cámara", mode)
	_section(v, "Botones táctiles")
	_row(v, "Tamaño de los botones", _slider(0.6, 1.6, 0.05, "controls_scale", "x%.2f"))
	_row(v, "Opacidad de los controles", _slider(0.15, 1.0, 0.05, "global_opacity", "%d %%", 100.0))
	_row(v, "Botón de disparo", _check("fire_button"), "Añade un botón para disparar. El gesto de mantener el dedo a la derecha sigue funcionando.")
	_row(v, "Joystick flotante", _check("floating_move_stick"), "Aparece donde tocas, en la mitad izquierda.")
	_row(v, "Pulsación para deslizar", _slider(100, 400, 10, "slide_hold_ms", "%d ms"))
	_row(v, "Ventana del doble salto", _slider(200, 900, 10, "double_tap_window_ms", "%d ms"))
	var edit := UiTheme.button("Editar distribución táctil", func() -> void: edit_layout_requested.emit(), Vector2(u * 0.7, u * 0.1))
	v.add_child(edit)
	var hint := Label.new()
	hint.text = "Mueve cada control arrastrándolo y cambia su tamaño y opacidad." + ("" if in_game else " Se abre la partida en modo edición y vuelves aquí al terminar.")
	hint.modulate = UiTheme.DIM
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)


func _build_audio(v: VBoxContainer) -> void:
	_section(v, "Volumen")
	_row(v, "Volumen general", _slider(0.0, 1.0, 0.05, "master_volume", "%d %%", 100.0))
	_row(v, "Música", _slider(0.0, 1.0, 0.05, "music_volume", "%d %%", 100.0), "Ambiente del menú y de la partida (provisional).")
	_row(v, "Efectos de sonido", _slider(0.0, 1.0, 0.05, "sfx_volume", "%d %%", 100.0))


func _build_game(v: VBoxContainer) -> void:
	_section(v, "Indicadores")
	_row(v, "Mostrar FPS", _check("show_fps"))
	_row(v, "Mostrar velocidad", _check("show_speed"))
	_row(v, "Indicadores de daño", _check("show_damage_dirs"), "Marcas rojas que señalan de dónde viene el daño.")
	_row(v, "Oleada y enemigos restantes", _check("show_wave_info"))
	_section(v, "Otros")
	_row(v, "Vibración", _check("vibration"), "Al recibir daño (si el móvil tiene vibración).")
	var lang := OptionButton.new()
	lang.add_item("Español")
	lang.focus_mode = Control.FOCUS_NONE
	_row(v, "Idioma", lang, "Por ahora solo hay español.")
	var tut := UiTheme.button("Repetir tutorial", _on_tutorial, Vector2(u * 0.6, u * 0.1))
	v.add_child(tut)
	if not in_game:
		v.add_child(UiTheme.button("Ver registro de errores", func() -> void: show_log_requested.emit(), Vector2(u * 0.6, u * 0.1)))


func _build_advanced(v: VBoxContainer) -> void:
	var l := Label.new()
	l.text = "Valores provisionales para ajustar el juego probando."
	l.modulate = UiTheme.DIM
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	_section(v, "Gestos de disparo")
	_row(v, "Mantener para disparar", _slider(0, 600, 10, "fire_hold_ms", "%d ms"))
	_row(v, "Movimiento para solo cámara", _slider(0.005, 0.06, 0.005, "look_slop", "%.3f"))
	_row(v, "Toque rápido dispara (semiautomáticas)", _check("tap_fires"))
	_section(v, "Estamina")
	_row(v, "Gasto deslizando", _slider(5, 120, 1, "stamina_slide_cost", "%d /s"))
	_row(v, "Gasto en pared", _slider(5, 120, 1, "stamina_wallrun_cost", "%d /s"))
	_row(v, "Duración del sprint", _slider(1, 10, 0.1, "stamina_sprint_time", "%.1f s"))
	_row(v, "Recuperación total", _slider(2, 8, 0.1, "stamina_regen_time", "%.1f s"))
	_section(v, "Movimiento")
	_row(v, "Velocidad normal", _slider(4, 25, 0.5, "walk_speed", "%.1f m/s"))
	_row(v, "Velocidad de sprint", _slider(6, 35, 0.5, "move_speed", "%.1f m/s"))
	_row(v, "Aceleración en el suelo", _slider(40, 400, 10, "ground_accel", "%d m/s²"))
	_row(v, "Pérdida de velocidad sobrante", _slider(5, 120, 1, "over_speed_decel", "%d m/s²"))
	_row(v, "Aceleración en el aire", _slider(10, 150, 5, "air_accel", "%d m/s²"))
	_row(v, "Giro en el aire", _slider(90, 1440, 30, "air_turn", "%d °/s"))
	_row(v, "Impulso conservado al saltar", _slider(0.0, 1.0, 0.05, "jump_keep", "%d %%", 100.0))
	_row(v, "Impulso al deslizar", _slider(0, 30, 1, "slide_boost", "%d m/s"))
	_row(v, "Duración del golpe al deslizar", _slider(0.1, 2.0, 0.05, "slide_burst_time", "%.2f s"))
	_row(v, "Parte del golpe que se mantiene", _slider(0.0, 1.0, 0.05, "slide_sustain", "%d %%", 100.0))
	_row(v, "Frenada al terminar de deslizar", _slider(0.0, 2.0, 0.05, "slide_end_fade", "%.2f s"))
	_row(v, "Frenada al terminar el wall-run", _slider(0.0, 3.0, 0.05, "wallrun_end_fade", "%.2f s"))
	_row(v, "Distancia de la esquiva", _slider(2, 8, 0.25, "dodge_distance", "%.2f m"))
	_row(v, "Duración de la esquiva", _slider(0.05, 0.4, 0.01, "dodge_duration", "%.2f s"))
	_row(v, "Impulso en pared", _slider(0, 30, 1, "wallrun_boost", "%d m/s"))
	_row(v, "Velocidad extra se mantiene", _slider(0, 6, 0.1, "bonus_hold", "%.1f s"))
	_row(v, "Velocidad extra se pierde en", _slider(0.2, 5, 0.1, "bonus_fade", "%.1f s"))
	_row(v, "Velocidad máxima", _slider(15, 70, 1, "max_speed", "%d m/s"))
	_section(v, "Vida")
	_row(v, "Espera para recuperar vida", _slider(0, 6, 0.1, "health_regen_delay", "%.1f s"))
	_row(v, "Recuperación de vida", _slider(5, 100, 1, "health_regen_rate", "%d /s"))


func _on_tutorial() -> void:
	if in_game:
		replay_tutorial_requested.emit()
	else:
		Settings.set_value("tutorial_done", false)
		_note.text = "El tutorial empezará la próxima vez que entres a jugar."


# ------------------------------------------------------------------ widgets

func _section(v: VBoxContainer, text: String) -> void:
	var l := UiTheme.title(text.to_upper(), int(u * 0.036), UiTheme.ORANGE)
	v.add_child(l)


func _row(v: VBoxContainer, text: String, ctrl: Control, hint := "") -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = u * 0.1
	v.add_child(h)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(box)
	var l := Label.new()
	l.text = text
	box.add_child(l)
	if hint != "":
		var hl := Label.new()
		hl.text = hint
		hl.modulate = UiTheme.DIM
		hl.add_theme_font_size_override("font_size", int(u * 0.03))
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hl)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ctrl.custom_minimum_size.y = maxf(ctrl.custom_minimum_size.y, u * 0.085)
	h.add_child(ctrl)


func _slider(min_v: float, max_v: float, step: float, key: String, fmt: String, mult := 1.0) -> Control:
	var h := HBoxContainer.new()
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = u * 0.07
	s.focus_mode = Control.FOCUS_NONE
	s.set_meta("key", key)
	var val := Label.new()
	val.custom_minimum_size.x = u * 0.2
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show := func(x: float) -> void:
		val.text = fmt % (x * mult) if not fmt.contains("%d") else fmt % roundi(x * mult)
	s.value = float(Settings.get_value(key))
	show.call(s.value)
	s.value_changed.connect(func(x: float) -> void:
		show.call(x)
		if not _syncing:
			Settings.set_value(key, x))
	s.set_meta("label_cb", show)
	h.add_child(s)
	h.add_child(val)
	return h


func _options(key: String, labels: Array, vals: Array) -> OptionButton:
	var o := OptionButton.new()
	for i in labels.size():
		o.add_item(labels[i], i)
	o.focus_mode = Control.FOCUS_NONE
	o.set_meta("key", key)
	o.set_meta("values", vals)
	o.selected = _index(vals, Settings.get_value(key))
	if key != "quality":
		o.item_selected.connect(func(i: int) -> void:
			if not _syncing:
				Settings.set_value(key, vals[i]))
	return o


func _check(key: String) -> CheckButton:
	var c := CheckButton.new()
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = bool(Settings.get_value(key))
	c.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.toggled.connect(func(x: bool) -> void:
		if not _syncing:
			Settings.set_value(key, x))
	c.set_meta("key", key)
	return c


func _index(vals: Array, val) -> int:
	for i in vals.size():
		if typeof(vals[i]) == TYPE_STRING or typeof(val) == TYPE_STRING:
			if str(vals[i]) == str(val):
				return i
		elif is_equal_approx(float(vals[i]), float(val)):
			return i
	return 0


## Pone cada control con el valor guardado (al abrir o tras restablecer).
func sync() -> void:
	if not is_inside_tree():
		return
	_syncing = true
	_sync(self)
	_syncing = false


func _sync(n: Node) -> void:
	for c in n.get_children():
		if c.has_meta("key"):
			var val = Settings.get_value(c.get_meta("key"))
			if c is HSlider:
				c.value = float(val)
				(c.get_meta("label_cb") as Callable).call(float(val))
			elif c is CheckButton:
				c.set_pressed_no_signal(bool(val))
			elif c is OptionButton:
				c.selected = _index(c.get_meta("values"), val)
		_sync(c)
