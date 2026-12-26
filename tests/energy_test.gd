extends Node
## Pruebas de la rama Energía del árbol: cada mejora por separado, sus frenos, las combinaciones, la compra con
## sus requisitos, el guardado, el reinicio y la pantalla. Usa las habilidades de prueba (AbilityConfig).
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/energy_test.tscn

const MainScript := preload("res://scripts/main.gd")
const BRANCH := ["energy_max", "energy_core", "energy_reserve", "energy_regen", "energy_pickup", "energy_on_kill", "energy_recycle",
	"ability_power", "ability_saving", "ability_haste", "ability_overload"]

var failures := 0
var passed := 0
var main: Node
var player: Player
var run: AbilityRunner


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failures += 1
	print(("OK    " if cond else "FALLO ") + name + ("" if cond or detail == "" else "  -> " + detail))


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	MainScript.level_kind = "test"
	get_tree().root.size = Vector2i(1600, 720)
	test_config()
	test_buying()
	await test_core()
	await test_reserve()
	await test_recovery()
	await test_kills()
	await test_values()
	await test_overload()
	await test_combined()
	await test_save()
	await test_screen()
	Settings.reset_all()
	Progression.new_game()
	print("\n==== RAMA ENERGÍA: %d correctas, %d fallos ====" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ ayudas

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _most(id: String) -> int:
	return ProgressionCatalog.max_level(ProgressionCatalog.upgrade(id))


func _close() -> void:
	if main:
		main.queue_free()
		main = null
		await get_tree().process_frame


## Abre una partida con las dos habilidades y estas mejoras al máximo.
func _open(ups: Array, slots := ["test_heal", "test_pulse"]) -> void:
	await _close()
	Progression.new_game()
	Progression.loadout_locked = false
	for id: String in ["test_unlock_heal", "test_unlock_pulse", "test_unlock_boost"]:
		Progression.set_upgrade_level(id, 1)
	for id: String in ups:
		Progression.set_upgrade_level(id, _most(id))
	for i in slots.size():
		Progression.equip_active(i, slots[i])
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	player = main.player
	run = main.abilities
	player.invulnerable = true
	await _frames(3)
	run._since_use = -1000.0   # sin regeneración, salvo donde se mide


func _set_energy(value: float) -> void:
	Progression.refill_energy()
	Progression.use_energy(Progression.energy() - value)


func _kill() -> void:
	var e: Enemy = main.arena.spawn("condenado", player.global_position + Vector3(0, 0.3, -5))
	e.apply_damage(99999.0, e.global_position, -1)


## Energía que dan `n` bajas de golpe, sin contar las partículas.
func _kills_give(n: int) -> float:
	_set_energy(0.0)
	for i in n:
		_kill()
	return Progression.energy()


# ------------------------------------------------------------------ reglas

func test_config() -> void:
	var bad := []
	for id: String in ProgressionCatalog.upgrades:
		var d := ProgressionCatalog.upgrade(id)
		if d["category"] == "energy" and not (id in BRANCH and UpgradeConfig.GROUPS.has(d.get("group", ""))):
			bad.append(id)
	check(bad.is_empty() and BRANCH.all(func(id: String) -> bool: return ProgressionCatalog.upgrades.has(id)), "Las once mejoras están en Energía, cada una en su subdivisión", str(bad))


func test_buying() -> void:
	Progression.new_game()
	Progression.add_mana(1000000)
	var open := BRANCH.filter(func(id: String) -> bool: return Progression.upgrade_state(id) == "available")
	check(open == ["energy_max", "energy_pickup"], "Al empezar hay dos disponibles y el resto pide mejoras anteriores", str(open))
	Progression.buy_upgrade("energy_pickup")
	Progression.buy_upgrade("energy_pickup")
	check(Progression.upgrade_state("energy_on_kill") == "locked", "Conversión: pide también una mejora de Potencia física")
	Progression.buy_upgrade("melee_damage")
	check(Progression.upgrade_state("energy_on_kill") == "available", "Conversión: conectada con el resto del árbol")
	for turn in 20:
		for id: String in BRANCH:
			Progression.buy_upgrade(id)
	check(BRANCH.all(func(id: String) -> bool: return Progression.upgrade_state(id) == "max"), "Las once se consiguen en la misma partida")
	var mana := Progression.mana()
	check(BRANCH.all(func(id: String) -> bool: return not Progression.buy_upgrade(id)) and Progression.mana() == mana, "Al máximo no se vuelven a cobrar")


# ------------------------------------------------------------------ cada mejora

func test_core() -> void:
	await _open([])
	var was := [run.max_uses(0), run.max_uses(1), Progression.energy_max()]
	await _open(["energy_max"])
	check(was[2] == 100.0 and Progression.energy_max() == 160.0 and Progression.energy() == 160.0, "Reservorio: energía máxima de 100 a 160")
	await _open(["energy_core"])
	check(run.max_uses(0) == was[0] + 1 and run.max_uses(1) == was[1] + 1 and Progression.energy_max() == 100.0, "Núcleo: un uso más por habilidad, sin cambiar la capacidad")
	player.health = 1.0
	check(run.use(0) and Progression.energy() == 50.0, "Núcleo: cada uso gasta lo mismo")
	player.health = 1.0
	check(run.use(0) and not run.use(0) and Progression.energy() == 0.0, "Núcleo: permite repetir sin esperar, mientras quede energía")


func test_reserve() -> void:
	await _open(["energy_reserve"])
	_set_energy(25.0)
	check(run.use(1) and Progression.energy() == 10.0, "Reserva: al quedarse sin energía conserva 10", str(Progression.energy()))
	check(not run.use(1) and run.blocked_by(1) == "energy" and Progression.energy() == 10.0, "Reserva: no basta para usar una habilidad")
	_set_energy(25.0)
	run.use(1)
	check(Progression.energy() == 0.0, "Reserva: no se repite hasta pasados %.0f s" % AbilityConfig.RESERVE_WAIT)
	# Con una habilidad muy barata, la reserva se queda en la mitad de su coste.
	var real := ProgressionCatalog.upgrades
	ProgressionCatalog.upgrades = real.merged({"p": {"prices": [1], "ability": "test_pulse", "stat": "cost", "mult": -5.0}})
	Progression.set_upgrade_level("p", 1)
	check(run._cost[1] == 12.5 and run._reserve == 6.25, "Reserva: siempre por debajo de la habilidad más barata", str([run._cost[1], run._reserve]))
	Progression.set_upgrade_level("p", 0)
	ProgressionCatalog.upgrades = real


func test_recovery() -> void:
	var got := []
	for ups: Array in [[], ["energy_regen"]]:
		await _open(ups)
		_set_energy(0.0)
		run._since_use = 100.0
		await _frames(60)
		got.append(Progression.energy())
	check(absf(got[0] - 4.0) < 0.1 and absf(got[1] - 5.8) < 0.1, "Regeneración: de 4 a 5,8 por segundo", str(got))
	got.clear()
	for ups: Array in [[], ["energy_pickup"]]:
		await _open(ups)
		_set_energy(0.0)
		_kill()
		var t := 0
		while run.orbs.count > 0 and t < 240:
			await get_tree().physics_frame
			t += 1
		got.append(Progression.energy())
	check(is_equal_approx(got[0], 5.0) and is_equal_approx(got[1], 6.5), "Absorción: una partícula de 5 llena 6,5", str(got))


func test_kills() -> void:
	await _open(["energy_on_kill"])
	check(is_equal_approx(_kills_give(1), 2.0), "Conversión: 2 de energía por enemigo, al momento")
	run.restart()
	run._since_use = -1000.0
	check(is_equal_approx(_kills_give(20), AbilityConfig.KILL_ENERGY_CAP), "Conversión: veinte bajas de golpe no pasan del tope", str(Progression.energy()))
	await _frames(60)
	check(absf(_kills_give(5) - AbilityConfig.KILL_ENERGY_CAP / AbilityConfig.KILL_WINDOW) < 0.05, "Conversión: el tope se rellena poco a poco", str(Progression.energy()))
	await _open(["energy_recycle"])
	check(_kills_give(2) == 0.0, "Reciclaje: dos bajas no dan nada")
	_kill()
	check(is_equal_approx(Progression.energy(), 4.0), "Reciclaje: la tercera seguida da 4", str(Progression.energy()))
	run.restart()
	run._since_use = -1000.0
	_set_energy(0.0)
	_kill()
	_kill()
	run._since_kill = AbilityConfig.RECYCLE_WINDOW + 0.1
	run.orbs.collect_all()
	_set_energy(0.0)
	_kill()
	check(Progression.energy() == 0.0, "Reciclaje: si pasa demasiado tiempo se empieza a contar otra vez")
	var e: Enemy = main.arena.spawn("condenado", player.global_position + Vector3(0, 0.3, -5))
	e.apply_damage(99999.0, e.global_position, -1)
	e.killed.emit(e)
	check(run._streak == 2, "Una misma baja no cuenta dos veces", str(run._streak))


func test_values() -> void:
	await _open([])
	var was := [Progression.ability_value("test_heal", "power"), run.cost(1), run._cooldown[0]]
	await _open(["ability_power", "ability_saving", "ability_haste"])
	var now := [Progression.ability_value("test_heal", "power"), run.cost(1), run._cooldown[0]]
	check(is_equal_approx(now[0], was[0] * 1.24), "Amplificación: potencia +24 %", str(now[0]))
	check(is_equal_approx(now[1], was[1] * 0.88), "Eficiencia: coste -12 %", str(now[1]))
	check(is_equal_approx(now[2], was[2] * 0.85), "Reutilización: espera -15 %", str(now[2]))
	player.health = 1.0
	var energy := Progression.energy()
	run.use(0)
	check(is_equal_approx(player.health, 1.0 + now[0]) and is_equal_approx(energy - Progression.energy(), 44.0) and is_equal_approx(run.wait_left(0), 10.2), "En partida se aplican las tres")
	check(ProgressionCatalog.ability("test_heal")["power"] == 40.0 and ProgressionCatalog.ability("test_heal")["cost"] == 50.0, "La habilidad original no cambia")


func test_overload() -> void:
	await _open(["ability_overload"])
	player.health = player.health_max - 20.0
	check(not run.overloaded(0) and run.cost(0) == 50.0, "Sobrecarga: no se malgasta en una herida pequeña")
	player.health = 1.0
	check(run.overloaded(0) and run.cost(0) == 75.0, "Sobrecarga: con la barra llena, el botón enseña el coste mayor")
	run.use(0)
	check(is_equal_approx(player.health, 51.0) and is_equal_approx(Progression.energy(), 25.0), "Sobrecarga: +25 % de potencia por un 50 % más de energía")
	Progression.refill_energy()
	check(not run.overloaded(1) and run.cost(1) == 25.0, "Sobrecarga: la siguiente vuelve a ser normal")
	await _frames(int(AbilityConfig.OVERLOAD_WAIT * 60.0) + 5)
	check(run.overloaded(1), "Sobrecarga: vuelve a los %.0f s" % AbilityConfig.OVERLOAD_WAIT)
	_set_energy(90.0)
	check(not run.overloaded(1), "Sobrecarga: solo con la barra llena")


func test_combined() -> void:
	# Todo lo que sube la potencia a la vez: nunca más del doble de la habilidad.
	await _open(["ability_power", "ability_overload", "test_pulse_power"], ["test_pulse", ""])
	var e: Enemy = main.arena.spawn("verdugo", player.global_position + Vector3(3, 0, 0))
	e.set_physics_process(false)
	await _frames(2)
	var hits := []
	for turn in 2:
		var hp := e.health
		run.use(0)
		hits.append(hp - e.health)
		run.restart()
		run._overload_wait = 100.0
	var plain: float = Progression.ability_value("test_pulse", "power")
	check(is_equal_approx(hits[0] / hits[1], 120.0 / plain), "Amplificación y Sobrecarga juntas: con el tope del doble", str([hits, plain]))
	# La rama entera, pulsando siempre que se puede y con una baja cada tres segundos y pico.
	await _open(BRANCH)
	run._since_use = 100.0
	var idle := 0
	for t in 60 * 60:
		if t % 200 == 0:
			_kill()
		for s in 2:
			player.health = 1.0
			run.use(s)
		if run.uses(0) > 0 and not run.has_energy(0):
			idle += 1
		await get_tree().physics_frame
	check(idle > 60 * 10, "Rama completa: sigue habiendo que elegir en qué gastar", "%.0f s de 60 sin energía para curarse" % (idle / 60.0))
	await _open([], ["", ""])
	check(run.orbs == null and not run.is_physics_processing(), "Sin habilidades equipadas no hace nada ni cuesta nada")


# ------------------------------------------------------------------ guardado y pantalla

func test_save() -> void:
	await _close()
	Progression.new_game()
	Progression.add_mana(100000)
	Progression.buy_upgrade("melee_damage")
	for turn in 5:
		for id: String in BRANCH:
			Progression.buy_upgrade(id)
	var was := [Progression.upgrade_levels(), Progression.mana(), Progression.energy_max()]
	Progression.set_upgrade_level("energy_reserve", 1)
	Progression.set_upgrade_level("energy_reserve", 2)
	for turn in 2:
		Settings.save_settings()
		Settings.load_settings()
	check([Progression.upgrade_levels(), Progression.mana(), Progression.energy_max()] == was, "Guardado: niveles, Maná y efectos iguales al cargar dos veces")
	var spent := Progression.spent_on_upgrades()
	check(spent + Progression.mana() == 100000, "Guardado: ni se pierde Maná ni se cobra dos veces")
	var back := Progression.reset_upgrades()
	Settings.save_settings()
	Settings.load_settings()
	check(back == int(spent * UpgradeConfig.REFUND_SHARE) and Progression.mana() == was[1] + back and Progression.energy_max() == 100.0
		and BRANCH.all(func(id: String) -> bool: return Progression.upgrade_level(id) == 0), "Reinicio: devuelve lo configurado y quita todos los efectos")
	# Partida de antes de esta rama: las tres mejoras que ya existían siguen igual.
	Settings.values["progression"] = {"format": 1, "mana": 5, "upgrades": {"energy_max": 2, "energy_regen": 1, "ability_power": 3}, "upgrade_spent": {"energy_max": 410}}
	check(Progression.energy_max() == 140.0 and Progression.upgrade_level("ability_power") == 3 and Progression.mana() == 5, "Partidas anteriores: conservan lo comprado en Energía")


func test_screen() -> void:
	Progression.new_game()
	Progression.add_mana(300)
	MainMenu.scene_changer = func(_p: String) -> void: pass
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu.show_screen("upgrades")
	var s := menu.upgrades_screen
	s.show_category("energy")
	for i in 3:
		await get_tree().process_frame
	var texts := s._list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	var all := " | ".join(texts)
	var lacking := BRANCH.filter(func(id: String) -> bool: return not (ProgressionCatalog.upgrade(id)["name"] in all and s.find_child("buy_" + id, true, false)))
	check(lacking.is_empty() and UpgradeConfig.GROUPS.values().all(func(g: Array) -> bool: return g[0].to_upper() in texts), "Lista: las once mejoras bajo sus tres títulos", str(lacking))
	check("Necesitas" in all and "nivel 0 de 3" in all and "Energía por enemigo: 0 → 1" in all and "Ahorro de energía: 0 % → +4 %" in all, "Lista: requisitos, niveles y efecto", all)
	(s.find_child("buy_energy_max", true, false) as Button).pressed.emit()
	for i in 3:
		await get_tree().process_frame
	check(Progression.energy_max() == 120.0 and Progression.mana() == 150, "Lista: el botón compra")
	menu.queue_free()
	await get_tree().process_frame
