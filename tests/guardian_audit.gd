extends "res://tests/guardian_bot.gd"
## Auditoría de armas contra el Guardián Serpentino. No es una prueba de la CI: imprime una tabla.
##   godot --headless --fixed-fps 60 --path . res://tests/guardian_audit.tscn
## WEAPON=minigun,katana (o "minigun+misiles" para combinaciones), RUNS=repeticiones,
## IDLE=1 el jefe no ataca (mide solo el arma), SEED=semilla.

const LIMIT := 420.0


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	get_tree().root.size = Vector2i(1280, 720)
	var st = get_node("/root/Settings")
	st.reset_all()
	st.values["tutorial_done"] = true
	var M = load("res://scripts/main.gd")
	M.auto_start_combat = false
	M.level_kind = "guardian"
	M.keyboard_debug = false
	GuardianSerpentino.default_skip_intro = true
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(5)
	var sets: PackedStringArray = OS.get_environment("WEAPON").split(",") if OS.has_environment("WEAPON") else PackedStringArray(WeaponRegistry.ALL.keys() if WeaponRegistry.ALL is Dictionary else WeaponRegistry.ALL)
	var runs := maxi(int(OS.get_environment("RUNS")), 1)
	for w in sets:
		for r in runs:
			seed(int(OS.get_environment("SEED")) + r * 77 + 5)
			await _fight(w, r)
	st.reset_all()
	get_tree().quit()


func _fight(ids: String, run: int) -> void:
	var st = get_node("/root/Settings")
	st.values["equipped_weapons"] = Array(ids.split("+"))
	st.values["favorite_weapons"] = Array(ids.split("+"))
	await _open("guardian")
	var ctrl := player.weapons
	var list: Array[Weapon] = []
	for id in ids.split("+"):
		var w := WeaponRegistry.create(id)
		w.refill()
		list.append(w)
	ctrl.weapons = list
	ctrl.current = 0
	ctrl.weapon_changed.emit(0)
	area = Rect2(86, -21, 60, 43)
	await _until(func() -> bool: return GuardianSerpentino.current != null)
	var e := GuardianSerpentino.current
	await _until(func() -> bool: return not e.invulnerable(), 6.0)
	_new_bot()
	_armed = true
	if OS.has_environment("IDLE"):
		e.force_attack = "ninguno"
	player.invulnerable = false
	var got := [0.0, 0, 0.0]
	player.damaged.connect(func(a: float, _f: Vector3) -> void:
		got[0] += a
		got[1] += 1)
	var secs := 0.0
	var ph := 1
	var marks := []
	var by := [0.0, 0.0, 0.0]
	var open := 0.0
	while is_instance_valid(e) and e.alive and secs < LIMIT:
		await get_tree().physics_frame
		if not is_instance_valid(e) or not e.alive:
			break
		secs += 1.0 / 60.0
		by[e.phase - 1] += 100.0 - player.health
		player.health = 100.0
		if e.state in [S.RECOVER, S.STUNNED]:
			open += 1.0 / 60.0
		_dodge(e)
		if e.phase != ph:
			ph = e.phase
			marks.append(roundi(secs))
	ctrl.trigger_up()
	player.move_input = Vector2.ZERO
	var left := 100.0 * e.health / e.max_health if is_instance_valid(e) and e.alive else 0.0
	print("ARMA %s | %d | %.1f s | fases %s | queda %.0f%% | dps %.0f | recibido %.0f (%.0f/min) por fase %s | vendido %.0f%% | golpes %s" % [ids, run, secs, marks, left, ctrl.damage_dealt / secs, got[0], got[0] / secs * 60.0, by.map(func(v: float) -> int: return roundi(v)), 100.0 * open / secs, e.hits_by if is_instance_valid(e) else {}])
