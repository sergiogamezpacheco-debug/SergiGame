extends Node3D
## El jugador no se queda clavado contra las aristas. Barre alineaciones de décimas de milímetro (donde falla el motor)
## contra una caja, y comprueba que siempre puede apartarse, que no la atraviesa y que lejos de ese caso todo es idéntico.

var p: Player
var passed := 0
var failed := 0


func check(ok: bool, what: String, extra := "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("  %s %s%s" % ["ok   " if ok else "FALLO", what, "" if ok or extra == "" else "  [" + extra + "]"])


func _box(at: Vector3, s: Vector3, turn := 0.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	c.shape = sh
	b.add_child(c)
	add_child(b)
	b.position = at
	b.rotation.y = turn


func _ready() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(400, 1, 400))
	_box(Vector3(0, 1.5, 0), Vector3(2, 3, 2))
	add_child(Fx.new())
	p = Player.new()
	add_child(p)
	p.invulnerable = true
	await get_tree().physics_frame
	# El fallo del motor depende del paso por fotograma: este barrido lo reproduce al ritmo con que se encontró (20 m/s).
	var run: float = Settings.values["move_speed"]
	Settings.values["move_speed"] = 20.0
	Settings.values["stamina_sprint_time"] = 1000000.0
	p.set_sprint(true)
	p.free_false_contacts = false
	var before := await _sweep()
	p.free_false_contacts = true
	p.false_contacts = 0
	var after := await _sweep()
	print("    sin el arreglo: %d clavados de %d; con él: %d (corregidos %d pasos)" % [before["stuck"], before["n"], after["stuck"], p.false_contacts])
	check(before["stuck"] > 0, "el barrido reproduce el fallo del motor")
	Settings.values["move_speed"] = run
	var now := await _sweep()
	check(now["stuck"] == 0, "a la velocidad de correr de ahora (%.0f m/s) tampoco se queda clavado" % run)
	check(after["stuck"] == 0, "con el arreglo no se queda clavado nunca", str(after["where"]))
	check(after["inside"] == 0, "y no se mete dentro de la caja", str(after["inside"]))
	# Lejos de esa alineación, el recorrido es el mismo al milímetro.
	var a := await _tour(false)
	var b := await _tour(true)
	var gap := 0.0
	for i in a.size():
		gap = maxf(gap, (a[i] as Vector3).distance_to(b[i]))
	check(gap == 0.0 and p.false_contacts == 0, "el movimiento normal no cambia: correr, saltar, deslizar y esquivar", "%f, %d" % [gap, p.false_contacts])
	print("\nPasadas: %d  Falladas: %d" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _place(at: Vector3) -> void:
	p.move_input = Vector2.ZERO
	p.respawn()
	p.yaw = 0.0
	p.global_position = at
	for i in 2:
		await get_tree().physics_frame


func _sweep() -> Dictionary:
	var out := {"n": 0, "stuck": 0, "inside": 0, "where": []}
	for corner: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		for k in 8:
			var a := TAU * k / 8.0
			var d := Vector3(sin(a), 0, cos(a))
			if d.dot(corner) > 0.1:
				continue                # se aleja de la esquina
			for j in range(-6, 7):
				var off := j * 0.00004
				await _place(corner - d * 2.5 + Vector3(cos(a), 0, -sin(a)) * off + Vector3(0, 0.02, 0))
				for i in 12:
					p.move_input = Vector2(d.x, -d.z)
					await get_tree().physics_frame
				var q := p.global_position
				if absf(q.x) < 1.2 and absf(q.z) < 1.2:
					out["inside"] += 1
				var back := 0.0
				for i in 8:
					p.move_input = Vector2(-d.x, d.z)
					await get_tree().physics_frame
					back = maxf(back, p.global_position.distance_to(q))
				out["n"] += 1
				if back < 0.4:
					out["stuck"] += 1
					out["where"].append([corner, k, off])
	return out


func _tour(fix: bool) -> Array:
	p.queue_free()                     # uno nuevo cada vez: sin restos del recorrido anterior
	await get_tree().physics_frame
	p = Player.new()
	add_child(p)
	p.invulnerable = true
	p.free_false_contacts = fix
	await _place(Vector3(6.013, 0.02, 5.027))
	var out := []
	for i in 420:
		var a := i * 0.021
		p.move_input = Vector2(-cos(a), sin(a * 0.7))
		if i % 70 == 20:
			p.request_jump()
		if i % 70 == 32:
			p.request_double_jump()
		if i % 110 == 60:
			p.start_slide()
		if i % 110 == 85:
			p.stop_slide()
		if i % 90 == 45:
			p.dodge(1)
		await get_tree().physics_frame
		out.append(p.global_position)
	return out
