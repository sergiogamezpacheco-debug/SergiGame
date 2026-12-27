extends Node
## Pruebas de las mejoras de armas (fase 5): configuración, requisitos, compra, efecto real de cada
## mejora en su arma, aspecto, guardado, cambio de arma y pantalla.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/weapon_upgrades_test.tscn

const MainScript := preload("res://scripts/main.gd")

var failures := 0
var passed := 0
var main: Node
var player: Player
var ctrl: WeaponController


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("" if cond or detail == "" else "  -> " + detail))


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _fresh(mana := 1000000, bosses := true) -> void:
	Progression.new_game()
	Settings.values["samurai_defeated"] = bosses
	Settings.values["guardian_defeated"] = bosses
	Progression.add_mana(mana)


func _defs(weapon: String) -> Dictionary:
	return ProgressionCatalog.weapon_upgrades[weapon]


## Compra todo lo que se pueda de un arma, con sus requisitos.
func _buy_all(weapon: String) -> void:
	var bought := true
	while bought:
		bought = false
		for id in _defs(weapon):
			bought = Progression.buy_weapon_upgrade(weapon, id) or bought


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	MainScript.level_kind = "test"
	test_config()
	test_prices()
	test_buying()
	test_stats()
	test_saving()
	await test_menu()
	await test_game()
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	Progression.new_game()
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ configuración

func test_config() -> void:
	_fresh()
	# Las convencionales (AK-47 y M16) no tienen mejoras: sus accesorios llegarán en otra fase.
	var legendary := WeaponRegistry.ids().filter(func(id: String) -> bool: return not id in WeaponRegistry.CONVENTIONAL)
	check(ProgressionCatalog.weapon_upgrades.keys().all(func(id: String) -> bool: return id in legendary)
		and legendary.all(func(id: String) -> bool: return ProgressionCatalog.weapon_upgrades.has(id) and WeaponLooks.PIECES.has(id)),
		"Todas las armas legendarias tienen sus mejoras y su aspecto")
	var bad := []
	var sizes := {}
	var specials := []
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		var w := WeaponRegistry.create(weapon)
		sizes[Progression.weapon_max_level(weapon)] = true
		for id: String in _defs(weapon):
			var def: Dictionary = _defs(weapon)[id]
			if w.get(def["stat"]) == null or not WeaponUpgradeConfig.STATS.has(def["stat"]) or not WeaponUpgradeConfig.CATEGORIES.has(def["category"]) or def["name"] == "" or def["text"] == "":
				bad.append(weapon + "/" + id)
			for i in range(1, def["prices"].size()):
				if def["prices"][i] <= def["prices"][i - 1]:
					bad.append(weapon + "/" + id + " (precio)")
			if def["category"] == "special":
				specials.append(weapon)
				if not def.has("requires"):
					bad.append(weapon + "/" + id + " (sin requisitos)")
			for other: String in def.get("requires", {}).get("upgrades", {}):
				if not _defs(weapon).has(other) or int(def["requires"]["upgrades"][other]) > ProgressionCatalog.max_level(_defs(weapon)[other]):
					bad.append(weapon + "/" + id + " (requisito)")
	check(bad.is_empty(), "Cada mejora cambia una variable real, sube de precio y pide cosas que existen", str(bad))
	check(specials.size() == legendary.size() and sizes.size() >= 3, "Cada arma tiene su modificación especial y no todas tienen los mismos niveles", str(sizes.keys()))


# ------------------------------------------------------------------ precios

## Precios aprobados por Sergio (2026-12-24): 142 niveles, 22.600 de Maná.
const APPROVED := {
	"voltaico": {"damage": [110, 140, 170, 215, 270], "recharge": [215, 270, 335, 420], "chain": [100, 125, 155], "falloff": [300]},
	"katana": {"damage": [115, 145, 180, 225, 280], "speed": [70, 90, 110], "tajo": [55, 70, 90], "stamina": [210, 260, 325], "trail": [105, 130, 160], "tajo_core": [280]},
	"misiles": {"damage": [110, 140, 170, 215], "reload": [210, 260, 325, 410], "radius": [125, 155, 195], "stun": [100, 125], "steer": [260]},
	"minigun": {"damage": [110, 140, 170, 215, 270], "rate": [95, 120, 150], "cool": [55, 70, 85, 110], "heat": [100, 130, 160], "spread": [270]},
	"cola": {"damage": [105, 130, 160, 200], "rate": [85, 105, 130], "refill": [85, 105, 135], "tank": [145, 180, 225], "foam": [90, 110, 135], "pressure": [285]},
	"matadora": {"pellet": [105, 130, 165, 205, 255], "saw": [105, 130, 165, 205], "rate": [105, 130, 160], "pull": [55, 70], "reach": [95, 120], "chain": [450]},
	"infierno": {"damage": [50, 60, 75, 95], "recharge": [120, 150, 190, 235], "burn": [80, 100, 125], "range": [115, 145], "armored": [260]},
	"hojas": {"damage": [100, 125, 155, 195, 245], "spikes": [50, 65, 80], "speed": [60, 75, 95], "cooldown": [50, 65, 80, 100], "range": [90, 115], "arc": [280]},
	"brazales": {"damage": [115, 145, 180, 225], "speed": [75, 90, 115], "steal": [300, 380, 470], "poison": [105, 130, 160, 200], "venom": [250]},
}


func test_prices() -> void:
	var levels := 0
	var total := 0
	var wrong := []
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		for id: String in _defs(weapon):
			var now: Array = _defs(weapon)[id]["prices"]
			if now != APPROVED[weapon].get(id, []):
				wrong.append("%s/%s %s" % [weapon, id, now])
			levels += now.size()
			for price: int in now:
				total += price
	check(wrong.is_empty() and levels == 142 and total == 22600, "Precios: los 142 coinciden con la tabla aprobada", "%d, %d, %s" % [levels, total, wrong])
	_test_every_purchase()
	var c := WeaponPriceConfig
	check([c.BASE["damage"], c.BASE["speed"], c.BASE["reload"], c.BASE["effect"], c.BASE["visual"], c.BASE["special"]] == [100, 120, 100, 180, 80, 300], "Precios: las bases de cada categoría son las pedidas")
	var bad := []
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		for id: String in _defs(weapon):
			var def: Dictionary = _defs(weapon)[id]
			var prices: Array = def["prices"]
			if prices.size() != int(def["levels"]) or not c.IMPACT.has(def["stat"]) or not c.WEAPONS.has(weapon):
				bad.append(weapon + "/" + id)
			var unit: float = c.BASE[def["category"]] * c.WEAPONS[weapon][0]
			if prices[0] < unit * c.MIN_POWER - c.ROUND_TO or prices[0] > unit * c.MAX_POWER + c.ROUND_TO:
				bad.append("%s/%s primer nivel %d" % [weapon, id, prices[0]])
			for i in range(1, prices.size()):
				var step: float = float(prices[i]) / prices[i - 1]
				if step < 1.1 or step > 1.4:
					bad.append("%s/%s sube x%.2f" % [weapon, id, step])
	check(bad.is_empty(), "Precios: todas las mejoras tienen el suyo, cerca de su base y con subidas suaves", str(bad))
	var weak := {"category": "damage", "stat": "damage", "mult": 0.05, "levels": 1}
	var strong := {"category": "damage", "stat": "damage", "mult": 0.1, "levels": 1}
	check(c.first_price("hojas", strong, 21.0) > c.first_price("hojas", weak, 21.0), "Precios: una mejora más potente cuesta más")
	check(_defs("katana")["damage"]["prices"][0] > _defs("hojas")["damage"]["prices"][0], "Precios: la misma mejora cuesta distinto según el arma")
	var faster := {"category": "reload", "stat": "reload_secs", "mult": -0.1}
	check(is_equal_approx(c.potency(faster, 4.0), sqrt((1.0 / 0.9 - 1.0) / c.REFERENCE_GAIN)), "Precios: en las esperas cuenta lo que se gana en frecuencia")
	# Una partida con los precios de antes conserva lo comprado y lo pagado.
	_fresh(500)
	Progression._d()["weapon_upgrades"] = {"voltaico": {"damage": 2}}
	Progression._d()["weapon_spent"] = {"voltaico": {"damage": 160}}
	check(Progression.weapon_upgrade_level("voltaico", "damage") == 2 and Progression.mana() == 500 and Progression.buy_weapon_upgrade("voltaico", "damage")
		and Progression.mana() == 500 - _defs("voltaico")["damage"]["prices"][2] and Progression.spent_on_weapon("voltaico") == 160 + _defs("voltaico")["damage"]["prices"][2],
		"Precios: lo comprado antes se conserva y el siguiente nivel usa el precio nuevo")


# ------------------------------------------------------------------ compra

func test_buying() -> void:
	var first: int = _defs("minigun")["damage"]["prices"][0]
	_fresh(first - 1)
	check(not Progression.buy_weapon_upgrade("minigun", "damage") and Progression.weapon_upgrade_state("minigun", "damage") == "no_mana" and Progression.mana() == first - 1 and Progression.weapon_level("minigun") == 1,
		"Sin Maná suficiente no se compra ni cambia nada")
	Progression.add_mana(41)
	check(Progression.buy_weapon_upgrade("minigun", "damage") and Progression.mana() == 40 and Progression.weapon_level("minigun") == 2 and Progression.spent_on_weapon("minigun") == first,
		"La compra descuenta el precio exacto y sube el nivel del arma")
	check(Progression.weapon_level("katana") == 1 and Progression.weapon_upgrade_level("katana", "damage") == 0, "Comprar en un arma no toca las demás")
	check(not Progression.buy_weapon_upgrade("minigun", "no_existe") and not Progression.buy_weapon_upgrade("no_existe", "damage"), "Una mejora o un arma que no existen no se compran")

	_fresh(1000000, false)
	Progression.set_weapon_upgrade_level("voltaico", "chain", 2)
	check(Progression.weapon_upgrade_state("voltaico", "falloff") == "locked" and not Progression.buy_weapon_upgrade("voltaico", "falloff"), "Especial: bloqueada sin vencer al jefe")
	Settings.values["samurai_defeated"] = true
	Progression.set_weapon_upgrade_level("voltaico", "chain", 1)
	check(Progression.weapon_upgrade_state("voltaico", "falloff") == "locked", "Especial: bloqueada sin la mejora anterior")
	Progression.set_weapon_upgrade_level("voltaico", "chain", 2)
	check(Progression.buy_weapon_upgrade("voltaico", "falloff"), "Especial: se compra con todos los requisitos")
	Progression.set_weapon_upgrade_level("minigun", "damage", 5)
	check(UpgradeText.missing("spread", "minigun") == ["Necesitas el arma al nivel 7."], "Requisito de nivel del arma, explicado", str(UpgradeText.missing("spread", "minigun")))
	Progression.buy_weapon_upgrade("minigun", "rate")
	check(Progression.weapon_upgrade_state("minigun", "spread") == "available", "Requisito de nivel del arma, cumplido")
	var def := {"name": "x", "prices": [1], "requires": {"secret": "s1"}}
	var before := ProgressionCatalog.weapon_upgrades
	ProgressionCatalog.weapon_upgrades = {"cola": {"x": def}}
	var locked := not Progression.buy_weapon_upgrade("cola", "x")
	Progression.unlock("secrets", "s1")
	check(locked and Progression.buy_weapon_upgrade("cola", "x"), "Preparado: una mejora puede depender de un secreto")
	ProgressionCatalog.weapon_upgrades = before

	_fresh()
	var spent := 0
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		_buy_all(weapon)
		var cost := 0
		for id: String in _defs(weapon):
			for p: int in _defs(weapon)[id]["prices"]:
				cost += p
		spent += cost
		check(Progression.weapon_level(weapon) == Progression.weapon_max_level(weapon) and Progression.spent_on_weapon(weapon) == cost, "%s: se puede completar entera (%d Maná)" % [weapon, cost])
	check(Progression.mana() == 1000000 - spent, "Todas las mejoras de todas las armas caben en una partida y cuestan lo que dicen (%d Maná)" % spent)
	check(ProgressionCatalog.weapon_upgrades.keys().all(func(w: String) -> bool:
		return _defs(w).keys().all(func(id: String) -> bool: return Progression.weapon_upgrade_state(w, id) == "max" and not Progression.buy_weapon_upgrade(w, id))),
		"Al máximo no se puede seguir comprando")


# ------------------------------------------------------------------ efecto en las variables

func test_stats() -> void:
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		_fresh()
		var plain := WeaponRegistry.create(weapon)
		var same: bool = ((WeaponRegistry.ALL[weapon] as GDScript).new() as Weapon).stats() == plain.stats()
		var bad := []
		for id: String in _defs(weapon):
			_fresh()
			var def: Dictionary = _defs(weapon)[id]
			var most := ProgressionCatalog.max_level(def)
			var last: Variant = plain.get(def["stat"])
			for level in range(1, most + 1):
				Progression.set_weapon_upgrade_level(weapon, id, level)
				var now: Variant = WeaponRegistry.create(weapon).get(def["stat"])
				var up: bool = float(def.get("mult", def.get("add", 0.0))) > 0.0
				var a := float(now[0] if now is Array else now)
				var b := float(last[0] if last is Array else last)
				if (a > b) != up or is_equal_approx(a, b):
					bad.append("%s nivel %d: %s" % [id, level, now])
				last = now
		check(same and bad.is_empty(), weapon + ": sin mejoras es la original y cada nivel cambia su variable", str(bad))
	_fresh()
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		_buy_all(weapon)
	var over := []
	for weapon: String in ProgressionCatalog.weapon_upgrades:
		var base: Weapon = (WeaponRegistry.ALL[weapon] as GDScript).new()
		var w := WeaponRegistry.create(weapon)
		for stat: String in ProgressionCatalog.weapon_stats(weapon):
			var a: Variant = w.get(stat)
			var b: Variant = base.get(stat)
			var ratio := float(a[3] if a is Array else a) / float(b[3] if b is Array else b)
			if ratio > WeaponUpgradeConfig.MAX_RATIO + 0.001 or ratio < WeaponUpgradeConfig.MIN_RATIO - 0.001:
				over.append("%s/%s %.2f" % [weapon, stat, ratio])
	check(over.is_empty(), "Con todo comprado ninguna variable pasa de su tope", str(over))
	# Lo que depende de otra variable se recalcula.
	var vol := WeaponRegistry.create("voltaico") as CanonVoltaico
	var mis := WeaponRegistry.create("misiles") as Lanzamisiles
	var cola := WeaponRegistry.create("cola") as BurstCola
	var inf := WeaponRegistry.create("infierno") as InfiernoLiquido
	check(is_equal_approx(vol.energy_regen, 1.0 / (vol.recharge_time - vol.energy_regen_delay)) and is_equal_approx(mis.energy_regen, 1.0 / mis.reload_secs)
		and is_equal_approx(cola.energy_regen, 1.0 / cola.refill_secs) and is_equal_approx(cola.energy_per_shot, 1.0 / cola.tank_shots) and is_equal_approx(inf.energy_regen, 1.0 / inf.recharge_secs),
		"Las recargas mejoradas llegan a la batería, al misil, al depósito y a la presión")
	var kat := WeaponRegistry.create("katana") as KatanaInfernal
	var hoj := WeaponRegistry.create("hojas") as HojasGemelas
	var bra := WeaponRegistry.create("brazales") as BrazalesSerpiente
	var mat := WeaponRegistry.create("matadora") as Matadora
	check(is_equal_approx(kat.fire_rate, 1.0 / kat.swing_gap) and hoj.fire_rate == hoj.slash_rate and bra.fire_rate == bra.bite_rate and mat.fire_rate == mat.shotgun_rate,
		"Las cadencias mejoradas llegan al gatillo")
	# La identidad no cambia.
	check(kat.damage.size() == 4 and mat.pellets == 8 and vol.max_chain == 10 and is_equal_approx(vol.rail_range, 250.0) and kat.has_special and mat.has_special and hoj.has_special
		and WeaponRegistry.create("minigun").move_mult == 0.85, "Con todo comprado se conservan el combo de 4, los 8 proyectiles, la cadena y los especiales")
	# Aplicarlas muchas veces no las acumula.
	var d := vol.damage
	for i in 20:
		vol.apply_upgrades()
	check(vol.damage == d, "Volver a aplicar las mejoras no las acumula")


# ------------------------------------------------------------------ guardado

func test_saving() -> void:
	_fresh()
	Progression.buy_weapon_upgrade("katana", "damage")
	Progression.buy_weapon_upgrade("katana", "damage")
	Progression.buy_weapon_upgrade("cola", "tank")
	var mana := Progression.mana()
	Settings.save_settings()
	Settings.values.erase("progression")
	Settings.load_settings()
	check(Progression.weapon_upgrade_level("katana", "damage") == 2 and Progression.weapon_upgrade_level("cola", "tank") == 1 and Progression.mana() == mana and Progression.spent_on_weapon("katana") == _defs("katana")["damage"]["prices"][0] + _defs("katana")["damage"]["prices"][1],
		"Las mejoras y el Maná gastado siguen al volver a abrir el juego")
	check((WeaponRegistry.create("katana") as KatanaInfernal).damage[0] > 42.0 and (WeaponRegistry.create("cola") as BurstCola).tank_shots == 33, "Y su efecto también")
	Progression.buy_upgrade("health")
	Progression.reset_upgrades()
	check(Progression.weapon_upgrade_level("katana", "damage") == 2, "Reiniciar el árbol general no quita las mejoras de las armas")
	var old := ProgressionData.clean({"mana": 5, "weapon_upgrades": {"katana": {"damage": 1}}})
	check(old["weapon_spent"] == {} and old["weapon_upgrades"]["katana"]["damage"] == 1, "Una partida de la versión anterior se abre sin perder nada")
	Progression.new_game()
	check(Progression.weapon_level("katana") == 1, "Una partida nueva empieza sin mejoras de armas")


# ------------------------------------------------------------------ pantalla

func _btn(root: Node, name: String) -> Button:
	return root.find_child(name, true, false) as Button


func test_menu() -> void:
	get_tree().root.size = Vector2i(1600, 720)
	var prices: Array = _defs("voltaico")["damage"]["prices"]
	_fresh(prices[0] + prices[1], false)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("arsenal")
	_btn(menu._detail, "view_upgrades").pressed.emit()
	await _frames(3)
	var bad := []
	for i in menu._weapons.size():
		var w := menu._weapons[i]
		if w.id in WeaponRegistry.CONVENTIONAL:
			continue
		menu._cat = w.category
		menu.select_weapon(i)
		await _frames(2)
		var cards := menu._detail.find_children("card_*", "", true, false).size()
		if cards != _defs(w.id).size() or menu.bg.weapon_root.get_child_count() == 0:
			bad.append(w.id)
		for b: Button in menu._detail.find_children("buy_*", "Button", true, false):
			if minf(b.size.x, b.size.y) < menu.u * 0.1 or b.get_global_rect().end.x > get_viewport().get_visible_rect().size.x * 0.65:
				bad.append(w.id + "/" + b.name)
	check(bad.is_empty(), "Pantalla: cada arma enseña su modelo y todas sus mejoras, con botones cómodos y dentro del panel", str(bad))
	menu._cat = "fuego"
	menu.select_weapon(0)
	await _frames(2)
	var label := menu._detail.find_child("compare_damage", true, false) as Label
	check(label.text == "Daño: 220 → 233,2", "Pantalla: compara antes y después de comprar", label.text)
	var card := menu._detail.find_child("card_damage", true, false)
	var texts := card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(texts.has("Descarga más potente  ·  nivel 0 → 1 (de 5)") and texts.has("Tienes %d" % (prices[0] + prices[1])) and _btn(card, "buy_damage").text == "%d MANÁ" % prices[0],
		"Pantalla: cada mejora enseña nivel actual, siguiente, precio y Maná disponible", str(texts))
	check(_btn(menu._detail, "buy_falloff").disabled and _btn(menu._detail, "buy_falloff").text == "BLOQUEADA", "Pantalla: la mejora especial se ve bloqueada")
	_btn(menu._detail, "buy_damage").pressed.emit()
	await _frames(3)
	label = menu._detail.find_child("compare_damage", true, false) as Label
	check(Progression.mana() == prices[1] and label.text == "Daño: 233,2 → 246,4" and _btn(menu._detail, "view_upgrades").text.ends_with("NIVEL 2"), "Pantalla: al comprar se actualizan nivel y valores", label.text)
	check(menu._weapons[0].looks != null and menu._weapons[0].looks.stage == 1, "Pantalla: el arma del expositor cambia de aspecto al comprar")
	_btn(menu._detail, "buy_damage").pressed.emit()
	await _frames(3)
	check(_btn(menu._detail, "buy_damage").disabled and _btn(menu._detail, "buy_chain").disabled, "Pantalla: sin Maná no se puede pulsar")
	_btn(menu._detail, "view_stats").pressed.emit()
	await _frames(2)
	check(_btn(menu._detail, "equip") != null and menu._detail.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("246 al primero")), "Pantalla: la ficha sigue ahí, con el daño mejorado")
	menu.queue_free()
	await _frames(2)


# ------------------------------------------------------------------ en partida

## Enemigo quieto delante del jugador.
func _dummy(at: Vector3) -> Enemy:
	var e := Arena.create_enemy("condenado")
	e.player = player
	main.arena.add_child(e)
	e.global_position = at
	e.max_health = 100000.0
	e.health = 100000.0
	e.set_physics_process(false)
	return e


## Daño que hace un arma manteniendo el gatillo un rato contra un enemigo quieto.
func _burst(id: String, seconds: float) -> float:
	var w := WeaponRegistry.create(id)
	w.refill()
	ctrl.trigger_up()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.cooldown = 0.0
	ctrl.weapon_changed.emit(0)
	player.global_position = Vector3(0, 0.05, 6)
	player.velocity = Vector3.ZERO
	player.stamina = Player.STAMINA_MAX
	player.yaw = 0.0
	player.pitch = 0.0
	player.add_look(0, 0)
	var e := _dummy(Vector3(0, 0, 4.2))
	await _frames(12)
	player.global_position = Vector3(0, 0.05, 6)
	var hp := e.health
	seed(7)
	ctrl.trigger_down()
	for i in int(seconds * 60.0):
		player.global_position = Vector3(0, player.global_position.y, 6)
		await get_tree().physics_frame
	ctrl.trigger_up()
	await _frames(20)
	var lost := hp - e.health
	e.queue_free()
	await _frames(2)
	return lost


## Compra los 142 niveles en orden: cada uno descuenta su precio, sin saldo no se compra y todo se guarda.
func _test_every_purchase() -> void:
	_fresh()
	var bought := 0
	var bad := []
	var pending := true
	while pending:
		pending = false
		for weapon: String in APPROVED:
			for id: String in APPROVED[weapon]:
				var level := Progression.weapon_upgrade_level(weapon, id)
				if level >= APPROVED[weapon][id].size() or not Progression.missing_weapon_requirements(weapon, id).is_empty():
					continue
				var price: int = APPROVED[weapon][id][level]
				Progression.spend_mana(Progression.mana())
				Progression.add_mana(price - 1)
				if Progression.buy_weapon_upgrade(weapon, id):
					bad.append("%s/%s sin saldo" % [weapon, id])
				Progression.add_mana(1 + 7)
				if not Progression.buy_weapon_upgrade(weapon, id) or Progression.mana() != 7:
					bad.append("%s/%s nivel %d deja %d" % [weapon, id, level + 1, Progression.mana()])
				bought += 1
				pending = true
	check(bad.is_empty() and bought == 142, "Compras: los 142 niveles descuentan su precio exacto y no se compran sin saldo", "%d %s" % [bought, bad])
	Settings.save_settings()
	Settings.values.erase("progression")
	Settings.load_settings()
	var kept := Progression.mana() == 7
	var spent := 0
	for weapon: String in APPROVED:
		spent += Progression.spent_on_weapon(weapon)
		for id: String in APPROVED[weapon]:
			kept = kept and Progression.weapon_upgrade_level(weapon, id) == APPROVED[weapon][id].size()
	check(kept and spent == 22600, "Compras: los 142 niveles y los 22.600 de Maná siguen al volver a abrir el juego", str(spent))


## Ataques por segundo de verdad, con munición y estamina sin límite.
func _rate(id: String, level_ids: Dictionary, saw := false) -> float:
	_fresh()
	for up: String in level_ids:
		Progression.set_weapon_upgrade_level(id, up, level_ids[up])
	var w := WeaponRegistry.create(id)
	w.refill()
	ctrl.trigger_up()
	ctrl.weapons = [w]
	ctrl.current = 0
	ctrl.cooldown = 0.0
	ctrl.weapon_changed.emit(0)
	if saw:
		w.special_pressed(ctrl)
		await _frames(60)
	ctrl.trigger_down()
	await _frames(100)
	var first := -1
	var last := 0
	var count := 0
	for i in 600:
		player.stamina = Player.STAMINA_MAX
		w.energy = 1.0
		if w is MinigunDoble:
			(w as MinigunDoble).heat = 0.0
		if not w.automatic:
			ctrl.trigger_up()
			ctrl.trigger_down()
		var before := ctrl.shots_fired
		await get_tree().physics_frame
		# La Katana se cuenta por combos enteros, de primer golpe a primer golpe.
		if ctrl.shots_fired > before and not (w is KatanaInfernal and (w as KatanaInfernal).last_step != 0):
			if first < 0:
				first = i
			else:
				count += ctrl.shots_fired - before
			last = i
	ctrl.trigger_up()
	return count * 60.0 / maxf(last - first, 1.0)


## Cada nivel de cadencia se nota, ninguno da más de lo que anuncia y las armas sin mejoras no cambian.
func _test_cadence() -> void:
	# arma, mejora, ataques por segundo reales sin mejoras, ganancia por nivel
	for c: Array in [["minigun", "rate", 20.0, 0.05], ["cola", "rate", 7.5, 0.05], ["hojas", "speed", 6.67, 0.04],
			["brazales", "speed", 7.5, 0.04], ["matadora", "rate", 1.25, 0.05], ["matadora", "chain", 12.0, 0.15]]:
		var saw: bool = c[1] == "chain"
		var rates := []
		for level in ProgressionCatalog.max_level(ProgressionCatalog.weapon_upgrade(c[0], c[1])) + 1:
			rates.append(await _rate(c[0], {c[1]: level} if level > 0 else {}, saw))
		var ok := absf(rates[0] - c[2]) < 0.05
		for level in range(1, rates.size()):
			ok = ok and absf(rates[level] / rates[0] - (1.0 + c[3] * level)) < 0.012
		check(ok, "%s: cada nivel de %s da la cadencia que anuncia" % [c[0], c[1]], str(rates))
	# La Katana alterna golpes y descanso: solo se acortan los golpes, y el combo sigue siendo de cuatro.
	var combos := []
	for level in 4:
		combos.append(60.0 / await _rate("katana", {"speed": level} if level > 0 else {}))
	var good := absf(combos[0] - 61.0) < 0.6
	for level in range(1, 4):
		good = good and absf(combos[level] - (22.0 + 39.0 * (1.0 - 0.05 * level))) < 0.8
	check(good, "katana: cada nivel acorta el combo lo que anuncia", str(combos))


## Todas las mejoras juntas: el combo de la Katana y el tope de vida de los Brazales no cambian.
func _test_combos() -> void:
	_fresh()
	_buy_all("katana")
	await _burst("katana", 0.1)
	var k := ctrl.weapon() as KatanaInfernal
	var e := _dummy(Vector3(0, 0, 4.2))
	var steps := []
	ctrl.trigger_down()
	for i in 240:
		player.stamina = Player.STAMINA_MAX
		var n := k.swings
		await get_tree().physics_frame
		if k.swings > n:
			steps.append(k.last_step)
	ctrl.trigger_up()
	var order := steps.size() > 8
	for i in range(1, steps.size()):
		order = order and steps[i] == (steps[i - 1] + 1) % 4
	check(order, "katana: con todo comprado el combo sigue siendo de cuatro golpes", str(steps))
	e.queue_free()
	_fresh()
	_buy_all("brazales")
	player.bonus_health = 0.0
	await _burst("brazales", 4.0)
	# Robo de vida medido en cada nivel de Sed de sangre: 5, 6, 7 y 8 % del daño, con el mismo tope.
	var shares := []
	for level in 4:
		_fresh()
		if level > 0:
			Progression.set_weapon_upgrade_level("brazales", "steal", level)
		player.bonus_health = 0.0
		var hurt := await _burst("brazales", 0.5)
		var b := ctrl.weapon() as BrazalesSerpiente
		shares.append(b.stolen / (hurt - b.poison_dealt) * 100.0)
	var exact := true
	for level in 4:
		exact = exact and absf(shares[level] - (5.0 + level)) < 0.05
	check(exact, "brazales: roban el 5, 6, 7 y 8 % del daño según el nivel", str(shares))
	_fresh()
	_buy_all("brazales")
	player.bonus_health = 0.0
	await _burst("brazales", 8.0)
	check(is_equal_approx(player.bonus_health, Player.BONUS_HEALTH_MAX), "brazales: con todo comprado la vida robada no pasa del tope", "%.1f" % player.bonus_health)
	player.bonus_health = 0.0


func test_game() -> void:
	Settings.values["equipped_weapons"] = ["voltaico", "katana", "misiles", "hojas"]
	_fresh()
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons
	player.invulnerable = true
	main.arena.stop()

	# Comprar con el arma en la mano, cambiar de arma y morir.
	var vol := ctrl.weapon() as CanonVoltaico
	var arms: Node = player.camera.find_children("*", "FirstPersonArms", true, false).front() if not player.camera.find_children("*", "FirstPersonArms", true, false).is_empty() else null
	Progression.buy_weapon_upgrade("voltaico", "damage")
	check(vol.damage > 220.0, "En partida: funciona con el arma ya en la mano")
	check(arms != null and vol.looks != null and vol.looks.stage == 1, "En partida: el arma en la mano cambia de aspecto")
	ctrl.select(1)
	await _frames(20)
	ctrl.select(0)
	await _frames(20)
	check(ctrl.weapon() == vol and vol.damage > 220.0 and vol.looks != null, "En partida: cambiar de arma conserva las mejoras")
	player.respawn()
	ctrl.refill_all()
	await _frames(3)
	check((ctrl.weapon() as CanonVoltaico).damage > 220.0 and Progression.weapon_upgrade_level("voltaico", "damage") == 1, "En partida: morir no las quita")
	vol.looks.pulse()
	var bright := vol.looks._glow.albedo_color.b
	await _frames(1)
	check(vol.looks._pulse > 0.0 and vol.looks._pulse <= 1.0 and bright > 0.0, "En partida: el brillo responde al disparo")

	# Cada arma hace más daño real con todas sus mejoras que sin ellas, y no se dispara de más.
	var times := {"voltaico": 0.1, "misiles": 1.0, "infierno": 0.1, "matadora": 2.0, "cola": 1.2, "minigun": 2.0, "katana": 1.0, "hojas": 1.5, "brazales": 1.5}
	for id: String in times:
		_fresh()
		var before := await _burst(id, times[id])
		_buy_all(id)
		var after := await _burst(id, times[id])
		var ratio := after / maxf(before, 1.0)
		check(before > 0.0 and ratio > 1.1 and ratio < 2.0, "%s: golpea más fuerte de verdad (%.0f a %.0f, x%.2f)" % [id, before, after, ratio])
		check(ctrl.weapon().looks != null and ctrl.weapon().looks.stage == 3, id + ": con todo comprado llega a la última etapa visual")

	await _test_cadence()
	await _test_combos()

	# Efectos especiales en uso.
	for full in [false, true]:
		_fresh()
		if full:
			_buy_all("voltaico")
		var a := _dummy(Vector3(0, 0, 2))
		var b := _dummy(Vector3(0, 0, -14.5))   # a 16,5 m: fuera del salto original y dentro del mejorado
		var w := WeaponRegistry.create("voltaico") as CanonVoltaico
		w.refill()
		ctrl.weapons = [w]
		ctrl.current = 0
		ctrl.cooldown = 0.0
		ctrl.weapon_changed.emit(0)
		player.global_position = Vector3(0, 0.05, 6)
		await _frames(5)
		w.chain_hits.clear()
		w._chain_from(ctrl, a, 100.0)
		check(w.chain_hits.has(b) == full, "Cañón voltaico: el salto %s a 16,5 m" % ("mejorado llega" if full else "original no llega"))
		a.queue_free()
		b.queue_free()
		await _frames(2)

	# Coste: aplicar las mejoras y los detalles visuales.
	for id: String in WeaponUpgradeConfig.UPGRADES:
		_buy_all(id)
	var t := Time.get_ticks_usec()
	for i in 100:
		ctrl.weapon().apply_upgrades()
	var each := (Time.get_ticks_usec() - t) / 100.0
	t = Time.get_ticks_usec()
	for i in 1000:
		ctrl.weapon().looks.tick(0.016)
	var frame := (Time.get_ticks_usec() - t) / 1000.0
	check(each < 2000.0 and frame < 200.0, "Rendimiento: aplicar las mejoras y animar los detalles cuesta muy poco", "%.0f us y %.1f us" % [each, frame])
	print("      aplicar: %.0f us por arma, solo al comprar; detalles: %.1f us por fotograma" % [each, frame])
	main.queue_free()
	await _frames(2)
