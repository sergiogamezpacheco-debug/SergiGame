class_name Hud
extends CanvasLayer
## HUD de la demo: controles táctiles, retícula, menú de ajustes, editor de disposición
## y panel del tutorial. Todo se construye por código y se escala según el lado corto
## de la pantalla, así se ve igual en cualquier resolución.

signal replay_tutorial_requested
signal restart_requested
signal menu_requested
signal editor_closed

var player: Player
var router: TouchRouter
var move_stick: MoveStick
var look_zone: LookFireZone
var jump_button: JumpSlideButton
var dodge_left: DodgeButton
var dodge_right: DodgeButton
var sprint_button: SprintButton
var reload_button: ReloadButton
var special_button: SpecialButton
var aim_button: AimButton
var crouch_button: CrouchButton
var fire_button: FireButton
var slots: WeaponSlots
var crosshair: Crosshair
var stamina_bar: StaminaBar
var combat: CombatOverlay
var speed_lines: SpeedLines
var arena: Arena
var abilities: AbilityRunner   # se pone antes de setup()
var ability_buttons: Array[AbilityButton] = []
var energy_bar: EnergyBar

var root: Control
var menu_button: Button
var fps_label: Label
var speed_label: Label
var mana_counter: ManaCounter
var reward_notice: RewardNotice
var weapon_label: Label
var ammo_label: Label          # arma en la mano: cargador / reserva
var others_label: Label        # las demás armas equipadas
var tutorial_panel: PanelContainer
var tutorial_label: Label
var tutorial_progress: ProgressBar
var tutorial_skip: Button
var settings_panel: SettingsScreen
var pause_panel: Control
var pause_title: Label
var pause_buttons: Array[Button] = []
var _from_pause := false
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
	# Prioridad: armas > salto > esquivas > sprint, recarga, apuntar, agacharse y disparo > especial y habilidades > joystick > cámara/disparo.
	slots = WeaponSlots.new()
	slots.weapons = player.weapons
	router.add_touch_control(slots)
	jump_button = JumpSlideButton.new()
	jump_button.player = player
	router.add_touch_control(jump_button)
	dodge_left = DodgeButton.new(-1, player, jump_button)
	router.add_touch_control(dodge_left)
	dodge_right = DodgeButton.new(1, player, jump_button)
	router.add_touch_control(dodge_right)
	sprint_button = SprintButton.new()
	sprint_button.player = player
	sprint_button.beside = dodge_right
	router.add_touch_control(sprint_button)
	reload_button = ReloadButton.new()
	reload_button.weapons = player.weapons
	router.add_touch_control(reload_button)
	aim_button = AimButton.new()
	crouch_button = CrouchButton.new()
	fire_button = FireButton.new()
	for b: HoldButton in [aim_button, crouch_button, fire_button]:
		b.player = player
		router.add_touch_control(b)
	special_button = SpecialButton.new()
	special_button.weapons = player.weapons
	router.add_touch_control(special_button)
	for i in ProgressionData.ACTIVE_SLOTS if abilities else 0:
		var b := AbilityButton.new()
		b.abilities = abilities
		b.slot = i
		b.control_id = "ability%d" % (i + 1)
		router.add_touch_control(b)
		ability_buttons.append(b)
	move_stick = MoveStick.new()
	move_stick.player = player
	router.add_touch_control(move_stick)
	look_zone = LookFireZone.new()
	look_zone.player = player
	look_zone.button = fire_button
	fire_button.other = look_zone
	router.add_touch_control(look_zone)

	stamina_bar = StaminaBar.new()
	stamina_bar.player = player
	stamina_bar.anchor_control = jump_button
	root.add_child(stamina_bar)

	if abilities and abilities.any_equipped():
		energy_bar = EnergyBar.new()
		energy_bar.abilities = abilities
		energy_bar.anchor_control = jump_button
		root.add_child(energy_bar)

	speed_lines = SpeedLines.new()
	speed_lines.player = player
	root.add_child(speed_lines)

	combat = CombatOverlay.new()
	root.add_child(combat)
	reward_notice = RewardNotice.new()
	root.add_child(reward_notice)
	combat.setup(player, jump_button)
	combat.rows_above = 1 if energy_bar else 0

	player.weapons.fired.connect(func(_i): crosshair.flash_fire())
	player.weapons.target_hit.connect(func(_t): crosshair.flash_hit())
	player.weapons.weapon_changed.connect(func(_i): _update_weapon_label())
	player.weapons.mode_changed.connect(func(_i): _update_weapon_label())

	print("[juego] HUD: controles creados")
	_build_top_bar()
	_build_tutorial_panel()
	_build_settings_panel()
	print("[juego] HUD: pausa y configuración creadas")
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
	root.theme = UiTheme.make(u)
	settings_panel.u = u
	pause_title.add_theme_font_size_override("font_size", int(u * 0.07))
	for b in pause_buttons:
		b.custom_minimum_size = Vector2(u * 0.8, u * 0.105)
	menu_button.custom_minimum_size = Vector2(u * 0.12, u * 0.09)
	mana_counter.set_unit(u)
	reward_notice.set_unit(u)
	ammo_label.add_theme_font_size_override("font_size", int(u * 0.052))
	others_label.add_theme_font_size_override("font_size", int(u * 0.028))
	tutorial_panel.custom_minimum_size.x = u * 0.95
	tutorial_progress.custom_minimum_size.y = u * 0.02
	tutorial_skip.custom_minimum_size = Vector2(u * 0.3, u * 0.08)
	settings_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_panel.offset_left = u * 0.04
	settings_panel.offset_right = -u * 0.04
	settings_panel.offset_top = u * 0.03
	settings_panel.offset_bottom = -u * 0.03
	edit_panel.custom_minimum_size.x = u * 0.9
	tutorial_label.custom_minimum_size.x = u * 0.9
	edit_title.custom_minimum_size.x = u * 0.85
	for s in [edit_scale, edit_opacity]:
		s.custom_minimum_size.y = u * 0.07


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
	var w := player.weapons.weapon()
	crosshair.sight = clampf(w.aim * 2.0 - 1.0, 0.0, 1.0) if w.sighted else 0.0
	if show_ammo:
		_update_ammo()


var show_ammo := true            # en el helipuerto no se dispara


## Se lee del arma en cada fotograma, así que nunca enseña un número viejo. Si no cambia, la etiqueta no se redibuja.
func _update_ammo() -> void:
	var w := player.weapons.weapon()
	ammo_label.text = w.ammo_count()
	ammo_label.modulate = Color(1, 0.35, 0.25) if w.out_of_ammo() else Color.WHITE
	var rest := PackedStringArray()
	for o in player.weapons.weapons:
		if o != w:
			rest.append("%s  %s" % [o.display_name, o.ammo_count()])
	others_label.text = "\n".join(rest)
	others_label.visible = not rest.is_empty()


func _update_weapon_label() -> void:
	var w := player.weapons.weapon()
	weapon_label.text = "%s (%s)" % [w.display_name, w.mode_text()]
	weapon_label.add_theme_color_override("font_color", w.color)


func _on_settings_changed() -> void:
	fps_label.visible = bool(Settings.get_value("show_fps"))
	speed_label.visible = bool(Settings.get_value("show_speed"))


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
	menu_button.pressed.connect(open_pause)
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN      # sin estirarse: debajo va el inventario médico
	box.add_child(menu_button)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(info)
	var wrow := HBoxContainer.new()
	wrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(wrow)
	weapon_label = Label.new()
	wrow.add_child(weapon_label)
	ammo_label = Label.new()
	wrow.add_child(ammo_label)
	others_label = Label.new()
	others_label.modulate.a = 0.8
	info.add_child(others_label)
	mana_counter = ManaCounter.new()
	info.add_child(mana_counter)
	var small := HBoxContainer.new()
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	small.add_theme_constant_override("separation", 18)
	info.add_child(small)
	speed_label = Label.new()
	small.add_child(speed_label)
	fps_label = Label.new()
	fps_label.modulate.a = 0.7
	fps_label.visible = bool(Settings.get_value("show_fps"))
	small.add_child(fps_label)
	speed_label.visible = bool(Settings.get_value("show_speed"))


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


func _build_settings_panel() -> void:
	# Menú de pausa.
	pause_panel = Control.new()
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	root.add_child(pause_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(dim)
	var box := PanelContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_panel.add_child(box)
	var v := VBoxContainer.new()
	box.add_child(v)
	pause_title = UiTheme.title("PAUSA", 40, UiTheme.ORANGE)
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pause_title)
	for pair in [["CONTINUAR", resume], ["CONFIGURACIÓN", _settings_from_pause],
			["REINICIAR NIVEL", func() -> void: resume(); restart_requested.emit()],
			["VOLVER AL MENÚ PRINCIPAL", func() -> void: menu_requested.emit()]]:
		var b := UiTheme.button(pair[0], pair[1])
		b.name = (pair[0] as String).replace(" ", "_")
		v.add_child(b)
		pause_buttons.append(b)
	# Configuración (la misma pantalla que en el menú principal).
	settings_panel = SettingsScreen.new(true)
	settings_panel.u = unit()
	settings_panel.visible = false
	root.add_child(settings_panel)
	settings_panel.closed.connect(close_settings)
	settings_panel.edit_layout_requested.connect(open_editor)
	settings_panel.replay_tutorial_requested.connect(_replay_tutorial)


## false en las partidas en grupo: el menú se abre, pero la partida sigue para todos.
var pauses := true


func is_paused() -> bool:
	return pause_panel.visible or settings_panel.visible


## Pausa: se congela el árbol (jugador, enemigos, proyectiles y temporizadores de partida)
## y se sueltan todos los dedos para que no quede ningún disparo o movimiento pegado.
func open_pause() -> void:
	print("[juego] pausa")
	if edit_panel.visible:
		return
	router.set_enabled(false)
	settings_panel.visible = false
	UiTheme.fade_in(pause_panel, 0.15)
	get_tree().paused = pauses


## Cierra lo que haya abierto encima de la partida (el resumen final va delante).
func close_menus() -> void:
	pause_panel.visible = false
	settings_panel.visible = false
	_from_pause = false


func resume() -> void:
	pause_panel.visible = false
	settings_panel.visible = false
	_from_pause = false
	Settings.save_settings()
	get_tree().paused = false
	router.set_enabled(true)


func _settings_from_pause() -> void:
	_from_pause = true
	open_settings()


func open_settings() -> void:
	router.set_enabled(false)
	pause_panel.visible = false
	settings_panel.open()
	get_tree().paused = pauses


func close_settings() -> void:
	settings_panel.visible = false
	Settings.save_settings()
	if _from_pause:
		_from_pause = false
		open_pause()
	else:
		resume()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		toggle_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		toggle_pause()


func toggle_pause() -> void:
	if edit_panel.visible:
		close_editor()
	elif settings_panel.visible:
		close_settings()
	elif pause_panel.visible:
		resume()
	else:
		open_pause()


func _replay_tutorial() -> void:
	resume()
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
	pause_panel.visible = false
	_from_pause = false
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
	router.set_enabled(true)
	editor_closed.emit()


func _edit_set(key: String, val: float) -> void:
	if _syncing or router.selected == null:
		return
	Settings.set_control(router.selected.control_id, key, val)


func _on_edit_selected(c: TouchControl) -> void:
	_syncing = true
	var names := {"move": "Joystick de movimiento", "jump": "Botón de salto / deslizamiento", "wheel": "Armas (principal y secundaria)", "special": "Botón especial del arma",
		"dodge_left": "Esquiva izquierda", "dodge_right": "Esquiva derecha",
		"sprint": "Botón de sprint", "reload": "Botón de recarga", "aim": "Botón de apuntar", "crouch": "Botón de agacharse", "push": "Botón de empujar (solo en Zombis)", "fire": "Botón de disparo (se activa en Configuración)",
		"ability1": "Habilidad 1", "ability2": "Habilidad 2"}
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
