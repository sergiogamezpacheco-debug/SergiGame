class_name WeaponUpgradesView
extends VBoxContainer
## Mejoras del arma elegida, dentro del apartado ARMAS. Solo muestra lo que dice Progression: ninguna
## regla de compra está aquí. Cada mejora enseña cómo está el arma y cómo quedaría al comprarla.

var u := 720.0
var weapon: Weapon


func _init(w: Weapon, unit: float) -> void:
	weapon = w
	u = unit
	name = "weapon_upgrades"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	if UpgradeConfig.test_mana() > 0:
		var test := UiTheme.button("+%d (PRUEBA)" % UpgradeConfig.test_mana(), func() -> void: Progression.add_mana(UpgradeConfig.test_mana()), Vector2(0, u * 0.08))
		test.name = "test_mana"
		test.mouse_filter = Control.MOUSE_FILTER_PASS
		test.size_flags_horizontal = Control.SIZE_SHRINK_END
		add_child(test)
	var look: String = WeaponUpgradeConfig.LOOK_NAMES[WeaponLooks.stage_of(Progression.weapon_progress(weapon.id))]
	_label(self, "Nivel %d de %d  ·  Aspecto: %s" % [Progression.weapon_level(weapon.id), Progression.weapon_max_level(weapon.id), look], 0.03, UiTheme.AMBER).name = "weapon_level"
	var defs: Dictionary = ProgressionCatalog.weapon_upgrades.get(weapon.id, {})
	for cat: String in WeaponUpgradeConfig.CATEGORIES:
		var ids := defs.keys().filter(func(id: String) -> bool: return defs[id].get("category", "") == cat)
		if ids.is_empty():
			continue
		_label(self, WeaponUpgradeConfig.CATEGORIES[cat].to_upper(), 0.032, UiTheme.ORANGE)
		for id: String in ids:
			add_child(_card(id))
	# El aspecto no se compra: cambia solo con las mejoras.
	_label(self, "ASPECTO", 0.032, UiTheme.ORANGE)
	var most := Progression.weapon_max_level(weapon.id) - 1
	for i in range(1, WeaponUpgradeConfig.LOOK_NAMES.size()):
		var on := WeaponLooks.stage_of(Progression.weapon_progress(weapon.id)) >= i
		var at := 1 + ceili(WeaponUpgradeConfig.LOOK_STAGES[i - 1] * most - 0.0001)
		_label(self, "%s  ·  %s" % [WeaponUpgradeConfig.LOOK_NAMES[i], "conseguido" if on else "al llegar al nivel %d" % maxi(at, 2)], 0.03, UiTheme.TEXT if on else UiTheme.DIM).name = "look_%d" % i


func _card(id: String) -> Control:
	var state := Progression.weapon_upgrade_state(weapon.id, id)
	var row := HBoxContainer.new()
	row.name = "card_" + id
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	_label(info, UpgradeText.name_of(id, weapon.id) + "  ·  " + UpgradeText.next_level(id, weapon.id), 0.034,
		UiTheme.DIM if state == "locked" else UiTheme.TEXT)
	_label(info, UpgradeText.compare(weapon, id), 0.032, UiTheme.AMBER if state != "locked" else UiTheme.DIM).name = "compare_" + id
	_label(info, ProgressionCatalog.weapon_upgrade(weapon.id, id)["text"], 0.028, UiTheme.DIM)
	if state == "locked":
		for text in UpgradeText.missing(id, weapon.id):
			_label(info, text, 0.028, UiTheme.AMBER)
	var buy := UiTheme.button(UpgradeText.status(id, weapon.id), ConfirmDialog.buy.bind(self, u, id, weapon.id), Vector2(u * 0.25, u * 0.115))
	buy.name = "buy_" + id
	buy.disabled = state != "available"
	buy.mouse_filter = Control.MOUSE_FILTER_PASS   # deja arrastrar la lista desde el botón
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.add_theme_font_size_override("font_size", int(u * 0.032))
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 0)
	row.add_child(right)
	right.add_child(buy)
	if state != "max":
		var have := _label(right, ("Cuesta %d\n" % ProgressionCatalog.price(ProgressionCatalog.weapon_upgrade(weapon.id, id), Progression.weapon_upgrade_level(weapon.id, id)) if state == "locked" else "") + "Tienes %d" % Progression.mana(), 0.026, UiTheme.ORANGE if state == "no_mana" else UiTheme.DIM)
		have.name = "have_" + id
		have.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return row


func _label(box: Node, text: String, size: float, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(u * size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l
