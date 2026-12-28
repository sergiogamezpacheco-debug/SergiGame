extends "res://tests/weapons_test.gd"
## Auditoría del arsenal: no es una prueba de la CI, imprime medidas (una línea "MED|..." por caso).
##   godot --headless --fixed-fps 60 --path . res://tests/arsenal_audit.tscn
## WEAPON=ak47,m16:semi (vacío = todas)  WHAT=dps,armor,kill,group,recoil,combos  RUNS=repeticiones  KIT=accesorios de los fusiles ("compensador+vertical")
##
## Las armas se disparan de verdad con el WeaponController. Quien apunta es un jugador automático: sigue el
## centro del cuerpo (nunca la cabeza a propósito) con un pequeño retraso y un temblor de 0,6 grados, y
## corrige el retroceso con ese mismo retraso. El jugador no se mueve (salvo con
## armas cuerpo a cuerpo contra un grupo); los blancos no atacan.

const VARIANTS := ["voltaico", "katana", "katana:tajo", "misiles", "minigun", "cola", "matadora", "matadora:sierra", "infierno",
	"hojas", "hojas:puas", "brazales", "ak47", "m16:auto", "m16:rafaga", "m16:semi", "pistola", "escopeta",
	"usc", "mp7", "hk416:auto", "hk416:semi", "scar:auto", "scar:semi", "ksg", "kral", "m4", "recortada", "echelon", "staccato"]
const FOES := ["condenado", "desgarrador", "calavera", "verdugo", "ejecutor", "loupoli", "depredador", "juggernaut", "ninja"]
const BASE := Vector3(0, 100, 0)
const LAG := 25.0
const WOBBLE := 0.0105
## Altura del centro del cuerpo de cada uno.
const MID := {"desgarrador": 0.75, "calavera": 0.0, "verdugo": 1.1, "loupoli": 1.0, "depredador": 0.6, "juggernaut": 1.5}

var clock := 0.0
var _last_target := Vector3.INF
var held := false
var held_t := 0.0
var variant := ""
var stand := BASE + Vector3(0, 0.05, 0)     # sitio del jugador


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var settings = get_node("/root/Settings")
	settings.reset_all()
	settings.values["tutorial_done"] = true
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = "test"
	game.keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons
	# Una pasarela larga y despejada en el aire, para medir cualquier distancia sin paredes.
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 300)
	cs.shape = box
	floor_body.add_child(cs)
	floor_body.collision_layer = 1
	floor_body.position = BASE + Vector3(0, -0.5, -100)
	main.add_child(floor_body)
	var only := OS.get_environment("WEAPON")
	var what := OS.get_environment("WHAT") if OS.has_environment("WHAT") else "dps,armor,kill,group,recoil"
	var runs := maxi(int(OS.get_environment("RUNS")), 1)
	for v: String in (VARIANTS if only == "" else Array(only.split(","))):
		variant = v
		for w in what.split(","):
			await call("audit_" + w, runs)
	settings.reset_all()
	get_tree().quit()


func _setup(seed_value: int) -> void:
	seed(seed_value)
	await _place_player(BASE + Vector3(0, 0.05, 0))
	player.stamina = 100.0
	held = false
	clock = 0.0
	_last_target = Vector3.INF
	stand = BASE + Vector3(0, 0.05, 0)
	var w := await _equip(variant.get_slice(":", 0))
	if w is Rifle:
		if ":" in variant:
			(w as Rifle).set_mode(variant.get_slice(":", 1))
		if OS.get_environment("KIT") != "" and (w as Rifle).customizable():
			for a in OS.get_environment("KIT").split("+"):
				if a != "":
					(w as Rifle).attach(a)
		w.refill()
	ctrl.damage_dealt = 0.0


func _mid(e: Enemy, kind: String) -> Vector3:
	return e.global_position + Vector3(0, MID.get(kind, 1.0), 0)


func _place(kind: String, at: Vector3, hp := 0.0) -> Enemy:
	var e := _dummy(kind, BASE + at + (Vector3(0, 1.4, 0) if kind == "calavera" else Vector3.ZERO), hp if hp > 0.0 else 1.0)
	if hp <= 0.0:
		var fresh := Arena.create_enemy(kind)
		add_child(fresh)
		e.max_health = fresh.max_health
		e.health = fresh.max_health
		fresh.free()
	e.rotation.y = PI     # de cara al jugador
	return e


## Un paso del jugador automático: apuntar, sujetar el arma y apretar cuando toca.
func _step(target: Vector3, shoot := true) -> void:
	await get_tree().physics_frame
	var delta := 1.0 / 60.0
	clock += delta
	player.global_position = stand
	player.velocity = Vector3.ZERO
	# A lo que se cruza le apunta por delante lo que tardará la bala en llegar.
	var speed: float = {"cola": 46.0, "misiles": 32.0}.get(variant, 0.0)
	var vel := (target - _last_target) / delta if _last_target != Vector3.INF else Vector3.ZERO
	_last_target = target
	if speed > 0.0 and vel.length() < 8.0:
		target += vel * target.distance_to(player.camera.global_position) / speed
	var d := target - player.camera.global_position
	var k := 1.0 - exp(-LAG * delta)
	player.yaw = lerp_angle(player.yaw, atan2(-d.x, -d.z) + WOBBLE * sin(clock * 5.0), k)
	player.pitch = lerpf(player.pitch, atan2(d.y, Vector2(d.x, d.z).length()) + WOBBLE * 0.6 * sin(clock * 3.7), k)
	player._apply_rotation()
	if not shoot:
		return
	var w := ctrl.weapon()
	if variant == "matadora:sierra" and not (w as Matadora).is_saw() and w.special_ready():
		ctrl.special()
	elif variant == "katana:tajo" and w.special_ready() or variant == "hojas:puas" and w.special_ready():
		ctrl.special()
	held_t += delta
	if not held:
		ctrl.trigger_down()
		held = true
		held_t = 0.0
	elif not w.automatic and not (w is HojasGemelas or w is BrazalesSerpiente) and held_t > 0.05:
		ctrl.trigger_up()     # semiautomáticas: unas ocho pulsaciones por segundo como mucho
		held = false


## Eliminado. El ninja cuenta al quedarse con 1 de vida: su último ataque necesita que se mueva.
func _down(e: Variant) -> bool:
	return not is_instance_valid(e) or not (e as Enemy).alive or e is NinjaInfernal and (e as NinjaInfernal).last_used


## Un tercio de segundo para encarar antes del primer disparo.
func _face(target: Vector3) -> void:
	for i in 20:
		await _step(target, false)


func _release() -> void:
	if ctrl.trigger_held:
		ctrl.trigger_up()
	held = false


func _dps(kind: String, dist: float, secs: float, s: int) -> float:
	await _setup(s)
	var e := _place(kind, Vector3(0, 0, -dist), 1.0e7)
	await _frames(1)
	await _face(_mid(e, kind))
	ctrl.damage_dealt = 0.0
	for i in int(secs * 60.0):
		await _step(_mid(e, kind))
	_release()
	var out := ctrl.damage_dealt / secs
	_free(e)
	await _frames(2)
	return out


## Daño por segundo sostenido (con recargas) contra un blanco humano, por distancia.
func audit_dps(_runs: int) -> void:
	for dist: float in [2.0, 5.0, 10.0, 20.0, 35.0, 60.0]:
		print("MED|dps|%s|%d|%.1f" % [variant, dist, await _dps("condenado", dist, 30.0, 11)])


func audit_armor(_runs: int) -> void:
	for kind: String in ["verdugo", "juggernaut"]:
		print("MED|armor|%s|%s|%.1f" % [variant, kind, await _dps(kind, 3.0, 30.0, 12)])


func _range() -> float:
	var id := variant.get_slice(":", 0)
	return 2.6 if id in ["katana", "hojas", "brazales"] or variant == "matadora:sierra" else 3.0 if id == "recortada" else 6.0 if id in ["infierno", "matadora", "escopeta", "ksg", "kral", "m4"] else 12.0


## Segundos hasta eliminar a cada enemigo con su vida real, quieto y cruzándose a 5 m/s.
func audit_kill(runs: int) -> void:
	for kind: String in FOES:
		for moving: bool in [false, true]:
			var times: Array[float] = []
			for r in runs:
				await _setup(100 + r * 7)
				var e := _place(kind, Vector3(0, 0, -_range() - (0.8 if kind == "juggernaut" else 0.0)))
				await _face(_mid(e, kind))
				var home := e.global_position
				var t := 0.0
				while t < 40.0 and not _down(e):
					if moving:
						e.global_position = home + Vector3(pingpong(t * 5.0 + 1.5, 3.0) - 1.5, 0, 0)
					await _step(_mid(e, kind))
					t += 1.0 / 60.0
				_release()
				times.append(t)
				_free(e)
				await _frames(2)
			times.sort()
			print("MED|kill|%s|%s%s|%.2f|%.2f|%.2f" % [variant, kind, "*" if moving else "", times[0], times[times.size() / 2], times[-1]])


## Segundos hasta limpiar un grupo de seis condenados repartidos delante.
func audit_group(runs: int) -> void:
	var times: Array[float] = []
	for r in runs:
		await _setup(300 + r * 7)
		var es: Array = []
		var d := _range()
		for i in 6:
			es.append(_place("condenado", Vector3((i - 2.5) * 1.1, 0, -d + (0.0 if i % 2 == 0 else 0.6))))
		await _face(_mid(es[0], "condenado"))
		var t := 0.0
		while t < 60.0:
			es = es.filter(func(e: Variant) -> bool: return is_instance_valid(e) and (e as Enemy).alive)
			if es.is_empty():
				break
			# Las de cuerpo a cuerpo van andando de uno a otro (10 m/s).
			var to: Vector3 = es[0].global_position - stand
			if d < 3.0 and to.length() > d:
				stand += to.normalized() * minf(10.0 / 60.0, to.length() - d)
				stand.y = BASE.y + 0.05
			await _step(_mid(es[0], "condenado"))
			t += 1.0 / 60.0
		_release()
		times.append(t)
		for e: Variant in es:
			_free(e)
		await _frames(2)
	times.sort()
	print("MED|group|%s|6|%.2f|%.2f|%.2f" % [variant, times[0], times[times.size() / 2], times[-1]])


## Daño por segundo de dos cargadores completos (disparo y recarga) con cada combinación de accesorios: 1.024 por
## fusil. SHARD=0/4 reparte el trabajo entre procesos.
func audit_combos(_runs: int) -> void:
	var gun := variant.get_slice(":", 0)
	var shard := OS.get_environment("SHARD").split("/") if OS.has_environment("SHARD") else PackedStringArray(["0", "1"])
	var options := ["mira", "canon", "culata", "cargador", "empunadura"].map(func(s: String) -> Array: return [""] + AccessoryConfig.options(gun, s))
	await _setup(1)
	var w := ctrl.weapon() as Rifle
	for i in 1024:
		if i % int(shard[1]) != int(shard[0]):
			continue
		var ids := []
		for s in 5:
			var id: String = options[s][(i >> (s * 2)) & 3]
			if id != "":
				ids.append(id)
		var out := []
		for dist: float in [10.0, 35.0]:
			w.detach_all()
			for id: String in ids:
				w.attach(id)
			w.refill()
			w.bloom = 0.0
			seed(i)
			_last_target = Vector3.INF
			var e := _place("condenado", Vector3(0, 0, -dist), 1.0e7)
			await _face(_mid(e, "condenado"))
			ctrl.damage_dealt = 0.0
			var t := 0.0
			var full := 0
			var was := false
			while full < 2 and t < 40.0:
				await _step(_mid(e, "condenado"))
				t += 1.0 / 60.0
				var now := w.reload_left > 0.0
				full += int(was and not now)
				was = now
			_release()
			out.append(ctrl.damage_dealt / t)
			_free(e)
			await _frames(1)
		print("COMBO|%s|%s|%.1f|%.1f|%.3f" % [variant, "+".join(PackedStringArray(ids)), out[0], out[1], w.stat("move")])


## Lo que sube y se desvía la mira al vaciar el cargador (diez segundos como mucho) sin corregir nada.
func audit_recoil(runs: int) -> void:
	var up := 0.0
	var side := 0.0
	for r in runs:
		await _setup(500 + r)
		if not ctrl.weapon() is Rifle:
			return
		player.yaw = 0.0
		player.pitch = 0.0
		player._apply_rotation()
		held_t = 0.0
		var w := ctrl.weapon()
		for i in 600:
			await get_tree().physics_frame
			player.global_position = stand
			player.velocity = Vector3.ZERO
			held_t += 1.0 / 60.0
			if not held:
				ctrl.trigger_down()
				held = true
				held_t = 0.0
			elif not w.automatic and held_t > 0.05:
				ctrl.trigger_up()
				held = false
			up = maxf(up, rad_to_deg(player.pitch))
			side = maxf(side, absf(rad_to_deg(player.yaw)))
			if w.reload_left > 0.0:
				break
		_release()
	print("MED|recoil|%s|sube|%.1f" % [variant, up])
	print("MED|recoil|%s|lado|%.1f" % [variant, side])


## Balas de un cargador que dan a 15 m a quien NO corrige el retroceso (apunta al pecho y aprieta), con cada accesorio
## suelto, y tiempo hasta eliminar a un condenado a 5 m con el arma en la cadera.
func audit_loose(runs: int) -> void:
	await _setup(1)
	var w := ctrl.weapon() as Rifle
	if w == null or not w.customizable():
		return
	for id: String in [""] + AccessoryConfig.LIST.keys():
		w.detach_all()
		if id != "":
			w.attach(id)
		var hits := 0
		var shots := 0
		var kill := 0.0
		for r in runs:
			for dist: float in [15.0, 5.0]:
				seed(900 + r)
				w.refill()
				w.bloom = 0.0
				ctrl.cooldown = 0.0
				_last_target = Vector3.INF
				var e := _place("condenado", Vector3(0, 0, -dist), 1.0e7 if dist > 10.0 else 100.0)
				await _face(_mid(e, "condenado"))
				var seen := [0]
				var count := func(_e: Node, _d: float, _c: bool) -> void: seen[0] += 1
				ctrl.enemy_hit.connect(count)
				ctrl.trigger_down()
				var t := 0.0
				while w.mag > 0 and w.reload_left <= 0.0 and is_instance_valid(e) and e.alive:
					await get_tree().physics_frame
					player.global_position = stand
					player.velocity = Vector3.ZERO
					t += 1.0 / 60.0
				ctrl.trigger_up()
				ctrl.enemy_hit.disconnect(count)
				if dist > 10.0:
					hits += seen[0]
					shots += w.mag_size
				else:
					kill += t
				_free(e)
				await _frames(20)
		# Seis ráfagas cortas (0,45 s, con 0,25 s de pausa) a 20 m, también sin corregir.
		var short := 0
		for r in runs:
			seed(700 + r)
			w.refill()
			w.bloom = 0.0
			ctrl.cooldown = 0.0
			_last_target = Vector3.INF
			var e := _place("condenado", Vector3(0, 0, -20), 1.0e7)
			await _face(_mid(e, "condenado"))
			var seen := [0]
			var count := func(_e: Node, _d: float, _c: bool) -> void: seen[0] += 1
			ctrl.enemy_hit.connect(count)
			for i in 6 * 42:
				if i % 42 == 0:
					w.mag = w.mag_size
					ctrl.trigger_down()
				elif i % 42 == 27:
					ctrl.trigger_up()
				await get_tree().physics_frame
				player.global_position = stand
				player.velocity = Vector3.ZERO
			ctrl.enemy_hit.disconnect(count)
			short += seen[0]
			_free(e)
			await _frames(20)
		print("MED|loose|%s+%s|cortas|%.1f" % [variant, id, float(short) / runs])
		print("MED|loose|%s+%s|dan%%|%.0f" % [variant, id, 100.0 * hits / shots])
		print("MED|loose|%s+%s|balas|%.1f" % [variant, id, float(hits) / runs])
		print("MED|loose|%s+%s|mata5m|%.2f" % [variant, id, kill / runs])
