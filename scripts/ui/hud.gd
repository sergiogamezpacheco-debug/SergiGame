class_name Hud
extends CanvasLayer
## HUD de la demo: controles táctiles, retícula, menú de ajustes, editor de disposición
## y panel del tutorial. Todo se construye por código y se escala según el lado corto
## de la pantalla, así se ve igual en cualquier resolución.

signal replay_tutorial_requested

var player: Player
var router: TouchRouter
var move_stick: MoveStick
var look_zone: LookFireZone
var jump_button: JumpSlideButton
var wheel: WeaponWheelControl
var crosshair: Crosshair
var stamina_bar: StaminaBar
var combat: CombatOverlay
var speed_lines: SpeedLines
var arena: Arena

var root: Control
var menu_button: Button
var fps_label: Label
var speed_label: Label
var weapon_label: Label
var tutorial_panel: PanelContainer
var tutorial_label: Label
var tutorial_progress: ProgressBar
var tutorial_skip: Button
var settings_panel: PanelContainer
var edit_panel: PanelContainer
var edit_title: Label
var edit_scale: HSlider
var edit_opacity: HSlider
var _syncing := false


func setup(p: Player) -> void:
	player = p
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	crosshair = Crosshair.new()
	root.add_child(crosshair)

	router = TouchRouter.new()
	root.add_child(router)
	# Prioridad: rueda > salto > joystick > cámara/disparo.
	wheel = WeaponWheelControl.new()
	wheel.weapons = player.weapons
	router.add_touch_control(wheel)
	jump_button = JumpSlideButton.new()
	jump_button.player = player
	router.add_touch_control(jump_button)
	move_stick = MoveStick.new()
	move_stick.player = player
	router.add_touch_control(move_stick)
	look_zone = LookFireZone.new()
	look_zone.player = player
	router.add_touch_control(look_zone)

	stamina_bar = StaminaBar.new()
	stamina_bar.player = player
	stamina_bar.anchor_control = jump_button
	root.add_child(stamina_bar)

	speed_lines = SpeedLines.new()
	speed_lines.player = player
	root.add_child(speed_lines)

	combat = CombatOverlay.new()
	root.add_child(combat)
	combat.setup(player, jump_button)

	player.weapons.fired.connect(func(_i): crosshair.flash_fire())
	player.weapons.target_hit.connect(func(_t): crosshair.flash_hit())
	player.weapons.weapon_changed.connect(func(_i): _update_weapon_label(); wheel.queue_redraw())

	_build_top_bar()
	_build_tutorial_panel()
	_build_settings_panel()
	_build_edit_panel()
	router.blocked_rects.append(func(): return menu_button.get_global_rect().grow(8))
	router.blocked_rects.append(func(): return tutorial_skip.get_global_rect().grow(8) if tutorial_panel.visible else Rect2())
	router.blocked_rects.append(func(): return edit_panel.get_global_rect() if edit_panel.visible else Rect2())
	router.control_selected.connect(_on_edit_selected)

	get_viewport().size_changed.connect(_rescale)
	Settings.changed.connect(_on_settings_changed)
	_rescale()
	_update_weapon_label()


func attach_arena(a: Arena) -> void:
	arena = a
	combat.attach_arena(a)


func unit() -> float:
	var s := root.get_viewport_rect().size
	return minf(s.x, s.y)


func _rescale() -> void:
	var u := unit()
	var theme := Theme.new()
	theme.default_font_size = int(maxf(14.0, u * 0.04))
	root.theme = theme
	menu_button.custom_minimum_size = Vector2(u * 0.12, u * 0.09)
	tutorial_panel.custom_minimum_size.x = u * 0.95
	tutorial_progress.custom_minimum_size.y = u * 0.02
	tutorial_skip.custom_minimum_size = Vector2(u * 0.3, u * 0.08)
	settings_panel.custom_minimum_size = Vector2(u * 1.1, u * 0.85)
	edit_panel.custom_minimum_size.x = u * 0.9
	tutorial_label.custom_minimum_size.x = u * 0.9
	edit_title.custom_minimum_size.x = u * 0.85
	for s in [edit_scale, edit_opacity]:
		s.custom_minimum_size.y = u * 0.07
	_style_sliders(settings_panel, u)


func _style_sliders(n: Node, u: float) -> void:
	for c in n.get_children():
		if c is HSlider:
			c.custom_minimum_size.y = u * 0.07
		elif c is Button or c is OptionButton:
			c.custom_minimum_size.y = u * 0.085
		_style_sliders(c, u)


func _process(_delta: float) -> void:
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	speed_label.text = "%d m/s" % roundi(hs)
	speed_label.modulate = Color.WHITE.lerp(Color(1, 0.55, 0.2), clampf((hs - player.move_speed()) / 20.0, 0.0, 1.0))
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _update_weapon_label() -> void:
	var w := player.weapons.weapon()
	weapon_label.text = "%s (%s)" % [w.display_name, "auto" if w.automatic else "semi"]
	weapon_label.add_theme_color_override("font_color", w.color)


func _on_settings_changed() -> void:
	fps_label.visible = bool(Settings.get_value("show_fps"))


# ---------------------------------------------------------------- barra superior

func _build_top_bar() -> void:
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.position = Vector2(12, 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	menu_button = Button.new()
	menu_button.text = "II"
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.pressed.connect(open_settings)
	box.add_child(menu_button)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(info)
	weapon_label = Label.new()
	info.add_child(weapon_label)
	speed_label = Label.new()
	info.add_child(speed_label)
	fps_label = Label.new()
	fps_label.modulate.a = 0.7
	fps_label.visible = bool(Settings.get_value("show_fps"))
	info.add_child(fps_label)


# ---------------------------------------------------------------- tutorial

func _build_tutorial_panel() -> void:
	tutorial_panel = PanelContainer.new()
	tutorial_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tutorial_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tutorial_panel.position.y = 10
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tutorial_panel.modulate.a = 0.92
	root.add_child(tutorial_panel)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tutorial_panel.add_child(v)
	tutorial_label = Label.new()
	tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tutorial_label)
	tutorial_progress = ProgressBar.new()
	tutorial_progress.show_percentage = false
	tutorial_progress.max_value = 1.0
	tutorial_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tutorial_progress)
	tutorial_skip = Button.new()
	tutorial_skip.text = "Saltar tutorial"
	tutorial_skip.focus_mode = Control.FOCUS_NONE
	tutorial_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tutorial_skip)
	tutorial_panel.visible = false


func show_tutorial_step(text: String, progress: float, can_skip := true) -> void:
	tutorial_panel.visible = true
	tutorial_label.text = text
	tutorial_progress.value = progress
	tutorial_progress.visible = progress >= 0.0
	tutorial_skip.visible = can_skip
	# Recentrar tras cambiar el texto.
	_fit_top_center.call_deferred(tutorial_panel)


## Ajusta un panel a su contenido y lo centra arriba.
func _fit_top_center(panel: Control) -> void:
	panel.size = Vector2.ZERO
	panel.size = panel.get_combined_minimum_size()
	panel.position = Vector2((root.get_viewport_rect().size.x - panel.size.x) * 0.5, 10)


func hide_tutorial() -> void:
	tutorial_panel.visible = false


# ---------------------------------------------------------------- ajustes

func _row(parent: Node, text: String, ctrl: Control) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = 0.8
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ctrl)
	if ctrl is HSlider:
		var val := Label.new()
		val.custom_minimum_size.x = 70
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var fmt := "%d" if ctrl.step >= 1.0 else ("%.3f" if ctrl.step < 0.01 else "%.2f")
		val.text = fmt % ctrl.value
		ctrl.value_changed.connect(func(v): val.text = fmt % v)
		h.add_child(val)
	parent.add_child(h)


func _slider(min_v: float, max_v: float, step: float, key: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = float(Settings.get_value(key))
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(v): Settings.set_value(key, int(v) if step >= 1.0 else v))
	s.set_meta("key", key)
	return s


func _options(key: String, labels: Array, vals: Array) -> OptionButton:
	var o := OptionButton.new()
	for i in labels.size():
		o.add_item(labels[i], i)
	o.focus_mode = Control.FOCUS_NONE
	o.set_meta("key", key)
	o.set_meta("values", vals)
	o.selected = _option_index(vals, Settings.get_value(key))
	o.item_selected.connect(func(i): Settings.set_value(key, vals[i]))
	return o


func _option_index(vals: Array, val) -> int:
	for i in vals.size():
		if is_equal_approx(float(vals[i]), float(val)):
			return i
	return 0


func _check(text: String, key: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = bool(Settings.get_value(key))
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(v): Settings.set_value(key, v))
	c.set_meta("key", key)
	return c


func _build_settings_panel() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	settings_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	settings_panel.visible = false
	root.add_child(settings_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	settings_panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	var title := Label.new()
	title.text = "Ajustes de control"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	_row(v, "Sensibilidad de cámara", _slider(0.2, 3.0, 0.05, "look_sensitivity"))
	_row(v, "Transparencia general", _slider(0.15, 1.0, 0.05, "global_opacity"))
	_row(v, "Pulsación para deslizar (ms)", _slider(100, 400, 10, "slide_hold_ms"))
	_row(v, "Ventana del doble salto (ms)", _slider(200, 900, 10, "double_tap_window_ms"))

	var mode := OptionButton.new()
	mode.add_item("Arrastre directo", 0)
	mode.add_item("Joystick de velocidad", 1)
	mode.selected = 0 if Settings.get_value("look_mode") == "drag" else 1
	mode.focus_mode = Control.FOCUS_NONE
	mode.item_selected.connect(func(i): Settings.set_value("look_mode", "drag" if i == 0 else "stick"))
	mode.set_meta("key", "look_mode")
	_row(v, "Modo de cámara", mode)

	v.add_child(_check("Invertir eje vertical", "invert_y"))
	v.add_child(_check("Joystick flotante (aparece donde tocas)", "floating_move_stick"))
	v.add_child(_check("Mostrar FPS", "show_fps"))
	_row(v, "Límite de FPS", _options("fps_limit", ["30", "60", "Sin límite"], [30, 60, 0]))
	_row(v, "Resolución 3D", _options("render_scale", ["Automática", "100 %", "85 %", "70 %"], [0.0, 1.0, 0.85, 0.7]))
	v.add_child(_check("Sacudida de cámara", "camera_shake"))
	v.add_child(_check("Efectos de velocidad (líneas y campo de visión)", "speed_effects"))

	var test_title := Label.new()
	test_title.text = "Ajustes de prueba (provisionales)"
	test_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(test_title)
	_row(v, "Mantener para disparar (ms)", _slider(0, 600, 10, "fire_hold_ms"))
	_row(v, "Movimiento para solo cámara", _slider(0.005, 0.06, 0.005, "look_slop"))
	v.add_child(_check("Toque rápido dispara un tiro (semiautomáticas)", "tap_fires"))
	_row(v, "Gasto deslizando (/s)", _slider(5, 120, 1, "stamina_slide_cost"))
	_row(v, "Gasto en pared (/s)", _slider(5, 120, 1, "stamina_wallrun_cost"))
	_row(v, "Recuperación total (s)", _slider(2, 8, 0.1, "stamina_regen_time"))
	_row(v, "Impulso al deslizar (m/s)", _slider(0, 30, 1, "slide_boost"))
	_row(v, "Duración del golpe al deslizar (s)", _slider(0.1, 2.0, 0.05, "slide_burst_time"))
	_row(v, "Parte del golpe que se mantiene", _slider(0.0, 1.0, 0.05, "slide_sustain"))
	_row(v, "Velocidad al caminar (m/s)", _slider(4, 25, 0.5, "walk_speed"))
	_row(v, "Velocidad al correr (m/s)", _slider(6, 35, 0.5, "move_speed"))
	_row(v, "Aceleración en el suelo (m/s²)", _slider(40, 400, 10, "ground_accel"))
	_row(v, "Pérdida de velocidad sobrante (m/s²)", _slider(5, 120, 1, "over_speed_decel"))
	_row(v, "Aceleración en el aire (m/s²)", _slider(10, 150, 5, "air_accel"))
	_row(v, "Giro en el aire (grados/s)", _slider(90, 1440, 30, "air_turn"))
	_row(v, "Impulso conservado al saltar", _slider(0.0, 1.0, 0.05, "jump_keep"))
	_row(v, "Frenada al terminar de deslizar (s)", _slider(0.0, 2.0, 0.05, "slide_end_fade"))
	_row(v, "Frenada al terminar el wall-run (s)", _slider(0.0, 3.0, 0.05, "wallrun_end_fade"))
	_row(v, "Impulso en pared (m/s)", _slider(0, 30, 1, "wallrun_boost"))
	_row(v, "Velocidad extra se mantiene (s)", _slider(0, 6, 0.1, "bonus_hold"))
	_row(v, "Velocidad extra se pierde en (s)", _slider(0.2, 5, 0.1, "bonus_fade"))
	_row(v, "Velocidad máxima (m/s)", _slider(15, 70, 1, "max_speed"))
	_row(v, "Espera para recuperar vida (s)", _slider(0, 6, 0.1, "health_regen_delay"))
	_row(v, "Recuperación de vida (/s)", _slider(5, 100, 1, "health_regen_rate"))

	var buttons := HFlowContainer.new()
	v.add_child(buttons)
	for pair in [["Editar controles", open_editor], ["Repetir tutorial", _replay_tutorial],
			["Reiniciar oleadas", _restart_waves], ["Restablecer todo", _reset_all], ["Cerrar", close_settings]]:
		var b := Button.new()
		b.text = pair[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(pair[1])
		buttons.add_child(b)


func _sync_settings_widgets(n: Node) -> void:
	for c in n.get_children():
		if c.has_meta("key"):
			var val = Settings.get_value(c.get_meta("key"))
			if c is HSlider:
				c.value = float(val)
			elif c is CheckButton:
				c.set_pressed_no_signal(bool(val))
			elif c is OptionButton and c.has_meta("values"):
				c.selected = _option_index(c.get_meta("values"), val)
			elif c is OptionButton:
				c.selected = 0 if val == "drag" else 1
		_sync_settings_widgets(c)


func open_settings() -> void:
	router.set_enabled(false)
	_sync_settings_widgets(settings_panel)
	settings_panel.visible = true
	get_tree().paused = true


func close_settings() -> void:
	settings_panel.visible = false
	Settings.save_settings()
	get_tree().paused = false
	router.set_enabled(true)


func _reset_all() -> void:
	var done := bool(Settings.get_value("tutorial_done"))
	Settings.reset_all()
	Settings.values["tutorial_done"] = done
	_sync_settings_widgets(settings_panel)


func _restart_waves() -> void:
	close_settings()
	if arena:
		player.respawn()
		arena.start(1)


func _replay_tutorial() -> void:
	close_settings()
	replay_tutorial_requested.emit()


# ---------------------------------------------------------------- editor de disposición

func _build_edit_panel() -> void:
	edit_panel = PanelContainer.new()
	edit_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	edit_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	edit_panel.position.y = 10
	edit_panel.visible = false
	root.add_child(edit_panel)
	var v := VBoxContainer.new()
	edit_panel.add_child(v)
	edit_title = Label.new()
	edit_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(edit_title)
	edit_scale = HSlider.new()
	edit_scale.min_value = 0.6
	edit_scale.max_value = 1.8
	edit_scale.step = 0.05
	edit_scale.focus_mode = Control.FOCUS_NONE
	edit_scale.value_changed.connect(func(val): _edit_set("scale", val))
	_row(v, "Tamaño", edit_scale)
	edit_opacity = HSlider.new()
	edit_opacity.min_value = 0.2
	edit_opacity.max_value = 1.0
	edit_opacity.step = 0.05
	edit_opacity.focus_mode = Control.FOCUS_NONE
	edit_opacity.value_changed.connect(func(val): _edit_set("opacity", val))
	_row(v, "Opacidad", edit_opacity)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var reset := Button.new()
	reset.text = "Restablecer disposición"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func(): Settings.reset_layout(); _on_edit_selected(router.selected))
	h.add_child(reset)
	var done := Button.new()
	done.text = "Listo"
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close_editor)
	h.add_child(done)


func open_editor() -> void:
	settings_panel.visible = false
	edit_panel.visible = true
	router.set_enabled(true)
	router.set_editing(true)
	_on_edit_selected(null)
	_style_sliders(edit_panel, unit())
	_fit_top_center(edit_panel)


func close_editor() -> void:
	router.set_editing(false)
	edit_panel.visible = false
	Settings.save_settings()
	get_tree().paused = false


func _edit_set(key: String, val: float) -> void:
	if _syncing or router.selected == null:
		return
	Settings.set_control(router.selected.control_id, key, val)


func _on_edit_selected(c: TouchControl) -> void:
	_syncing = true
	var names := {"move": "Joystick de movimiento", "jump": "Botón de salto / deslizamiento", "wheel": "Rueda de armas"}
	if c == null:
		edit_title.text = "Toca un control para elegirlo y arrástralo para moverlo"
		edit_scale.editable = false
		edit_opacity.editable = false
	else:
		var cfg := Settings.control_cfg(c.control_id)
		edit_title.text = names.get(c.control_id, c.control_id)
		edit_scale.editable = true
		edit_opacity.editable = true
		edit_scale.value = float(cfg["scale"])
		edit_opacity.value = float(cfg["opacity"])
	_syncing = false
