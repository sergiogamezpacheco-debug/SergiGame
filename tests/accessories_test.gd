extends "res://tests/rifles_test.gd"
## Pruebas de los accesorios del AK-47 y el M16, con las utilidades de rifles_test.gd.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/accessories_test.tscn   (ONLY=fit,sights... para algunas)

const GUNS := ["ak47", "m16"]
const SLOTS := ["mira", "canon", "culata", "cargador", "empunadura"]
## Valores en los que menos es mejor. En los demás, más es mejor.
const LESS := ["spread", "spread_shot", "spread_max", "hip_spread", "recoil_up", "recoil_side", "reload", "reload_empty", "flash", "kick", "push", "aim_time", "volume", "shell_time"]
const KEYS := ["damage", "fire_rate", "mag_size", "reload", "reload_empty", "spread", "spread_shot", "spread_max", "spread_recover", "range", "falloff_from", "falloff_to",
	"falloff_min", "recoil_up", "recoil_side", "recoil_max", "recoil_return", "kick", "push", "flash", "move", "aim_move", "zoom", "aim_time", "hip_spread", "volume", "shell_time"]


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	load("res://scripts/main.gd").auto_start_combat = false
	load("res://scripts/main.gd").level_kind = "test"
	load("res://scripts/main.gd").keyboard_debug = false
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	player = main.player
	ctrl = player.weapons
	var only := OS.get_environment("ONLY")
	for t in ["config", "fit", "stats", "combos", "factory", "sights", "barrels", "stocks", "mags", "grips", "switching", "cost"]:
		if only == "" or t in only.split(","):
			await call("test_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _all(w: Rifle) -> Dictionary:
	var out := {}
	for m: String in w.modes:
		w.set_mode(m)
		for k: String in KEYS:
			out[m + "/" + k] = w.stat(k)
	w.set_mode("auto")
	for k: String in ["mag_size", "kick", "move_mult", "sound", "sound_volume", "fire_rate", "aim", "zoom"]:
		out[k] = w.get(k)
	return out


## Los accesorios que admite un arma.
func _fitting(gun: String) -> Array:
	return AccessoryConfig.LIST.keys().filter(func(id: String) -> bool: return AccessoryConfig.fits(id, gun))


func _with(gun: String, ids: Array) -> Rifle:
	var w := await _equip([gun], "auto")
	for id: String in ids:
		w.attach(id)
	w.refill()
	await _frames(2)
	return w


# ------------------------------------------------------------------ ficha y compatibilidad

func test_config() -> void:
	var want := {"mira": 4, "canon": 3, "culata": 3, "cargador": 3, "empunadura": 3}
	for gun: String in GUNS:
		var counts := {}
		for s: String in SLOTS:
			counts[s] = AccessoryConfig.options(gun, s).size()
		check(counts == want, "%s: sus accesorios en cada una de las cinco categorías" % gun, str(counts))
	var bad := []
	for id: String in AccessoryConfig.LIST:
		var a: Dictionary = AccessoryConfig.LIST[id]
		for k: String in ["name", "slot", "rifles", "anchor", "pros", "cons"]:
			if not a.has(k) or a[k].is_empty():
				bad.append("%s sin %s" % [id, k])
		if not RifleConfig.SLOTS.has(a["slot"]) or a.has("price"):
			bad.append(id)
		for part: String in ["add", "mult"]:
			for k: String in a.get(part, {}):
				if not k in KEYS:
					bad.append("%s cambia %s, que no existe" % [id, k])
	check(bad.is_empty(), "Cada accesorio tiene nombre, categoría, armas, anclaje, ventajas y desventajas", str(bad))
	# Ninguno es mejor que la pieza de fábrica en todo, ni que otro de su categoría.
	bad = []
	for gun: String in GUNS:
		for s: String in SLOTS:
			var opts := AccessoryConfig.options(gun, s)
			for a: String in opts:
				for b: String in opts + [""]:
					if a == b or (AccessoryConfig.LIST[a].get("factory", false) or AccessoryConfig.LIST[a].get("cosmetic", false)) and b == "":
						continue
					var worse := false
					for k: String in KEYS:
						var va := RifleConfig.value(gun, k, "auto", {s: a})
						var vb := RifleConfig.value(gun, k, "auto", {s: b} if b != "" else {})
						if not is_equal_approx(va, vb) and (va > vb) == (k in LESS):
							worse = true
					if not worse and AccessoryConfig.LIST[a].get("effects", {}).is_empty():
						bad.append("%s: %s nunca es peor que %s" % [gun, a, b if b != "" else "fábrica"])
	check(bad.is_empty(), "Ningún accesorio es simplemente mejor que otro ni que la pieza de fábrica", str(bad))


# ------------------------------------------------------------------ montaje

func _box(n: MeshInstance3D, body: Node3D) -> AABB:
	return body.global_transform.affine_inverse() * n.global_transform * n.get_aabb()


func test_fit() -> void:
	for gun: String in GUNS:
		var w := await _equip([gun], "auto")
		var shared := RifleModel.material("accesorios_" + gun)
		var bad := []
		for id: String in _fitting(gun):
			check(w.attach(id) and w.attachments == {AccessoryConfig.slot_of(id): id}, "%s: admite %s" % [gun, AccessoryConfig.LIST[id]["name"]])
			await _frames(1)
			var model := w.model
			var added := model._added.filter(func(n: Node) -> bool: return n is MeshInstance3D)
			if AccessoryConfig.LIST[id].get("factory", false):
				if not added.is_empty() or (model.parts["cargador"] as MeshInstance3D).mesh == null:
					bad.append(id + ": no es el de fábrica")
			elif added.is_empty() or (added[0] as MeshInstance3D).mesh == null or (added[0] as MeshInstance3D).mesh.get_surface_count() != 1 or (added[0] as MeshInstance3D).material_override != (RifleModel.material("accesorios_" + str(AccessoryConfig.LIST[id]["set"])) if AccessoryConfig.LIST[id].has("set") else shared):
				bad.append(id + ": sin modelo o material")
			else:
				var box := _box(added[0], model.body)
				var touches := model.parts.values().any(func(p: MeshInstance3D) -> bool: return p.mesh != null and _box(p, model.body).intersects(box))
				if not touches:
					bad.append(id + ": flota")
				for part: String in AccessoryConfig.hidden_parts(id, gun):
					if (model.parts[part] as MeshInstance3D).mesh != null:
						bad.append(id + ": no quita " + part)
			w.detach_all()
			await _frames(1)
			if not model._added.is_empty() or model.parts.values().any(func(p: MeshInstance3D) -> bool: return p.mesh == null or not p.visible):
				bad.append(id + ": al quitarlo no vuelve la pieza")
		check(bad.is_empty(), "%s: cada pieza se monta tocando el arma, sustituye la que toca y al quitarla vuelve la de fábrica" % gun, str(bad))
		check(not w.attach("no_existe") and w.attachments.is_empty(), "%s: rechaza un accesorio que no existe" % gun)
	# Compatibilidad: basta con cambiar la lista de armas.
	AccessoryConfig.LIST["prueba"] = {"name": "Prueba", "slot": "canon", "rifles": ["m16"], "anchor": "canon", "hides": {}, "factory": true, "mult": {"damage": 1.0}}
	var ak := WeaponRegistry.create("ak47") as Rifle
	var m16 := WeaponRegistry.create("m16") as Rifle
	check(not ak.attach("prueba") and m16.attach("prueba") and m16.stat("damage") == 30.0, "Un accesorio nuevo se añade con una línea y solo entra en sus armas")
	AccessoryConfig.LIST.erase("prueba")


# ------------------------------------------------------------------ estadísticas

func test_stats() -> void:
	for gun: String in GUNS:
		var w := WeaponRegistry.create(gun) as Rifle
		var base := _all(w)
		var bad := []
		for id: String in _fitting(gun):
			var a: Dictionary = AccessoryConfig.LIST[id]
			w.attach(id)
			for m: String in w.modes:
				w.set_mode(m)
				for k: String in KEYS:
					var want: float = (base[m + "/" + k] + float(a.get("add", {}).get(k, 0.0))) * (1.0 + float(a.get("mult", {}).get(k, 0.0)))
					if not is_equal_approx(w.stat(k), want):
						bad.append("%s %s %s: %s y no %s" % [id, m, k, w.stat(k), want])
			w.detach(a["slot"])
			if _all(w) != base:
				bad.append(id + ": al quitarlo no queda como estaba")
		check(bad.is_empty(), "%s: cada accesorio cambia justo sus valores y al quitarlo todo vuelve a los de fábrica" % gun, str(bad.slice(0, 5)))
		w.attach("compensador")
		w.attach("silenciador")
		check(w.attachments == {"canon": "silenciador"} and is_equal_approx(w.stat("recoil_side"), base["auto/recoil_side"] * 0.9), "%s: poner otro en el mismo hueco sustituye al anterior" % gun)
		check(not w.detach("mira") and w.detach("canon") and _all(w) == base, "%s: quitar un hueco vacío no hace nada" % gun)


func test_combos() -> void:
	for gun: String in GUNS:
		var w := WeaponRegistry.create(gun) as Rifle
		var base := _all(w)
		var n := 0
		var bad := []
		var options := SLOTS.map(func(s: String) -> Array: return [""] + AccessoryConfig.options(gun, s))
		var worst := {"recoil_up": 9.0, "spread": 9.0, "move": 9.0, "reload": 0.0}
		for i in 1024:
			var set_ids := []
			for s in 5:
				var id: String = options[s][(i >> (s * 2)) & 3]
				if id != "":
					set_ids.append(id)
			w.detach_all()
			for id: String in set_ids:
				w.attach(id)
			n += 1
			for k: String in KEYS:
				var v := w.stat(k)
				if not is_finite(v) or (k != "volume" and v < 0.0) or (k in ["damage", "fire_rate", "mag_size", "reload", "spread", "recoil_up", "move", "aim_time", "zoom"] and v <= 0.0):
					bad.append("%s: %s = %s" % [set_ids, k, v])
			if w.mag_size != roundi(w.stat("mag_size")) or w.stat("range") < w.stat("falloff_from") or w.stat("falloff_to") <= w.stat("falloff_from"):
				bad.append(str(set_ids))
			for k: String in worst:
				worst[k] = maxf(worst[k], w.stat(k)) if k == "reload" else minf(worst[k], w.stat(k))
		check(n == 1024 and bad.is_empty(), "%s: las 1024 combinaciones dan valores válidos" % gun, str(bad.slice(0, 4)))
		check(worst["recoil_up"] > base["auto/recoil_up"] * 0.3 and worst["move"] > 0.8, "%s: ni la mejor combinación anula el retroceso ni la peor deja clavado" % gun, str(worst))
		w.detach_all()
		check(_all(w) == base, "%s: después de todas, sin accesorios es la de siempre" % gun)
	# Montar y desmontar combinaciones en el arma que se lleva en la mano.
	for gun: String in GUNS:
		var w := await _equip([gun], "auto")
		var before := w.model.body.get_child_count()
		for i in 60:
			for s: String in SLOTS:
				var opts := AccessoryConfig.options(gun, s)
				w.attach(opts[(i / (1 + SLOTS.find(s))) % 3])
		await _frames(2)
		var busy := w.model.body.get_child_count()
		w.detach_all()
		await _frames(1)
		check(busy <= before + 9 and w.model.body.get_child_count() == before, "%s: cambiar accesorios 60 veces no deja piezas de más" % gun, "%d, %d, %d" % [before, busy, w.model.body.get_child_count()])


func test_factory() -> void:
	for gun: String in GUNS:
		var w := await _equip([gun], "auto")
		var fov := player.camera.fov
		var shots := await _hold(60)
		check(w.attachments.is_empty() and w.aim == 0.0 and w.zoom == 1.0 and w.move_mult == 1.0 and is_equal_approx(player.camera.fov, fov) and w.model._lens == null, "%s sin accesorios: ni sube al ojo ni acerca la cámara" % gun)
		check(absi(shots - roundi(w.fire_rate)) <= 1 and w.mag == 30 - shots, "%s sin accesorios: misma cadencia y munición" % gun, "%d disparos, quedan %d" % [shots, w.mag])
		w.attach("cargador_estandar")
		check(w.mag_size == 30 and w.stat("reload") == RifleConfig.value(gun, "reload"), "%s: el cargador estándar es el de fábrica" % gun)


# ------------------------------------------------------------------ efectos en el juego

func test_sights() -> void:
	for gun: String in GUNS:
		for id: String in AccessoryConfig.options(gun, "mira"):
			var w := await _with(gun, [id])
			var tag := "%s con %s" % [gun, AccessoryConfig.LIST[id]["name"]]
			var hip := w.spread_now()
			ctrl.trigger_down()
			var frames := 0
			while w.aim < 1.0 and frames < 120:
				await _frames(1)
				frames += 1
			await _frames(4)
			var zoom := maxf(w.stat("zoom"), Weapon.AIM_ZOOM)      # nunca menos que apuntar sin mira
			var want := rad_to_deg(2.0 * atan(tan(deg_to_rad(45.0)) / zoom))
			check(absf(frames / 60.0 - w.stat("aim_time")) < 0.035 and absf(player.camera.fov - want) < 1.0, "%s: al mantener el disparo sube al ojo y acerca %.2f veces" % [tag, zoom], "%d fotogramas, fov %.1f y no %.1f" % [frames, player.camera.fov, want])
			# La lente, en el centro de la pantalla.
			var cam := player.camera
			var lens := cam.global_transform.affine_inverse() * w.model._lens.global_position
			check(Vector2(lens.x, lens.y).length() / -lens.z < 0.06 and lens.z < -cam.near, "%s: la retícula queda en el centro de la pantalla" % tag, str(lens))
			check(main.hud.crosshair.sight == 1.0, "%s: la cruz del HUD se apaga" % tag)
			ctrl.trigger_up()
			w.bloom = 0.0
			check(w.spread_now() < hip or is_equal_approx(w.spread_now(), hip) and AccessoryConfig.LIST[id].get("cosmetic", false), "%s: con el arma en el ojo es más precisa que en la cadera" % tag)
			# El mismo gesto gira menos con aumento.
			var y := player.yaw
			player.add_look(0.1, 0.0)
			check(absf(absf(wrapf(player.yaw - y, -PI, PI)) - 0.1 / w.zoom) < 0.001, "%s: el gesto de cámara se ajusta al aumento" % tag)
			if id == "telescopica":
				check(w.model._lens.visible and not (w.model.parts["canon"] as Node3D).visible, "%s: por el ocular no estorba el resto del arma" % tag)
			await _frames(roundi((Rifle.AIM_HOLD + w.stat("aim_time")) * 60) + 12)
			check(w.aim == 0.0 and w.zoom == 1.0 and absf(player.camera.fov - 90.0) < 1.0 and (w.model.parts["canon"] as Node3D).visible, "%s: al dejar de disparar vuelve sola a la cadera" % tag, "%s %s" % [w.aim, player.camera.fov])
			w.mag = 5
			ctrl.trigger_down()
			await _frames(30)
			ctrl.trigger_up()
			await _frames(30)
			check(w.reload_left > 0.0 and w.aim == 0.0, "%s: baja del ojo para recargar" % tag, "%s %s" % [w.reload_left, w.aim])


func _climb(w: Rifle) -> float:
	_aim_at(Vector3(0, 1.5, -30))
	var p0 := player.pitch
	var top := p0
	ctrl.trigger_down()
	for i in 40:
		await _frames(1)
		top = maxf(top, player.pitch)
	ctrl.trigger_up()
	await _frames(60)
	w.refill()
	return rad_to_deg(top - p0)


func test_barrels() -> void:
	for gun: String in GUNS:
		var w := await _with(gun, [])
		var up0 := await _climb(w)
		var tip := w.model._flash.position.z
		var flash0 := w.stat("flash")
		w.attach("compensador")
		w.refill()
		var up := await _climb(w)
		check(up < up0 * 0.92, "%s con compensador: la mira sube menos de verdad" % gun, "%.2f° y %.2f°" % [up, up0])
		check(w.stat("flash") > flash0 * 1.5 and w.model._flash.position.z < tip, "%s con compensador: fogonazo mayor y en la nueva boca" % gun)
		w.attach("silenciador")
		w.refill()
		var lit := ctrl._tracer_life.max() as float
		ctrl.trigger_down()
		await _frames(2)
		var small := w.model._flash.scale.x
		for i in 20:
			await _frames(1)
			lit = maxf(lit, ctrl._tracer_life.max())
		ctrl.trigger_up()
		check(w.sound == gun + "_shot_sil" and Sfx._streams.get(w.sound) != null and w.sound_volume < 0.0, "%s con silenciador: suena distinto y más bajo" % gun, w.sound)
		check(small < flash0 * 0.3 and lit <= 0.0, "%s con silenciador: casi sin fogonazo y sin trazadora" % gun, "%.3f %.3f" % [small, lit])
		await _frames(40)
		var hurt := {}
		for id: String in ["", "silenciador", "canon_precision"]:
			w.detach_all()
			if id != "":
				w.attach(id)
			hurt[id] = []
			for z: float in [-4.0, -36.0]:
				w.refill()
				var e := _dummy("condenado", Vector3(0, 0, z))
				_aim_at(e.global_position + Vector3(0, 0.9, 0))
				await _frames(2)
				var h := e.health
				ctrl.trigger_down()
				ctrl.trigger_up()
				(hurt[id] as Array).append(h - e.health)
				_free(e)
				await _frames(40)
		check(hurt["silenciador"][0] < hurt[""][0] and hurt["silenciador"][0] > 0.0, "%s con silenciador: hace menos daño a un enemigo" % gun, str(hurt))
		check(hurt["canon_precision"][0] == hurt[""][0] and hurt["canon_precision"][1] >= hurt[""][1] and w.falloff(w.stat("falloff_from")) == 1.0, "%s con cañón de precisión: conserva el daño de lejos" % gun, str(hurt))


func test_stocks() -> void:
	for gun: String in GUNS:
		var speed := {}
		for id: String in ["", "culata_ligera", "culata_tactica", "culata_pesada"]:
			var w := await _with(gun, [id] if id != "" else [])
			speed[id] = player.move_speed()
			if id == "culata_pesada":
				var up := await _climb(w)
				w.detach_all()
				w.refill()
				var up0 := await _climb(w)
				check(up < up0 * 0.93, "%s con culata pesada: menos retroceso de verdad" % gun, "%.2f° y %.2f°" % [up, up0])
		check(is_equal_approx(speed["culata_ligera"], speed[""] * 1.06) and is_equal_approx(speed["culata_pesada"], speed[""] * 0.93) and speed["culata_tactica"] == speed[""], "%s: la culata cambia la velocidad al andar" % gun, str(speed))


func test_mags() -> void:
	for gun: String in GUNS:
		var times := {}
		for id: String in AccessoryConfig.options(gun, "cargador"):
			var w := await _with(gun, [id])
			var size: int = {"cargador_estandar": 30, "cargador_ampliado": 45, "cargador_rapido": 24}[id]
			var shots := 0
			var before := ctrl.shots_fired
			ctrl.trigger_down()
			while w.reload_left <= 0.0 and shots < 100:
				await _frames(1)
				shots = ctrl.shots_fired - before
			ctrl.trigger_up()
			var n := 0
			var moved := 0.0
			var home := (w.model.parts["cargador"] as Node3D).position
			while w.reload_left > 0.0 and n < 300:
				await _frames(1)
				n += 1
				moved = maxf(moved, (w.model.parts["cargador"] as Node3D).position.distance_to(home))
			times[id] = n / 60.0
			check(shots == size and w.mag == size and w.ammo_text() == "%d / ∞" % size, "%s con %s: vacía %d balas y las recupera" % [gun, AccessoryConfig.LIST[id]["name"], size], "%d, %s" % [shots, w.ammo_text()])
			check(moved > 0.1, "%s con %s: el cargador sale y entra al recargar" % [gun, AccessoryConfig.LIST[id]["name"]], str(moved))
		check(times["cargador_rapido"] < times["cargador_estandar"] * 0.8 and times["cargador_ampliado"] > times["cargador_estandar"] * 1.2, "%s: el rápido recarga antes y el ampliado, después" % gun, str(times))
		# Cambiar de cargador con balas dentro no regala ninguna.
		var w := await _with(gun, ["cargador_ampliado"])
		w.mag = 40
		w.attach("cargador_rapido")
		var few := w.mag
		w.mag = 10
		w.attach("cargador_ampliado")
		check(few == 24 and w.mag == 10, "%s: al cambiar de cargador no aparecen balas" % gun, "%d y %d" % [few, w.mag])


func test_grips() -> void:
	for gun: String in GUNS:
		var w := await _with(gun, [])
		await _frames(20)
		var free := w.model.left_hand.origin
		var ups := await _climb(w)
		for id: String in ["vertical", "angular"]:
			w.attach(id)
			await _frames(3)
			check(w.model.left_hand.origin.distance_to(free) > 0.01, "%s con %s: la mano izquierda va a la empuñadura" % [gun, AccessoryConfig.LIST[id]["name"]], str(w.model.left_hand.origin - free))
		w.attach("vertical")
		w.refill()
		var up := await _climb(w)
		check(up < ups * 0.95, "%s con empuñadura vertical: la mira sube menos" % gun, "%.2f° y %.2f°" % [up, ups])
		w.attach("precision")
		await _frames(3)
		check(w.model.left_hand.origin.distance_to(free) < 0.01 and w.spread_now() < RifleConfig.value(gun, "spread", "auto"), "%s con empuñadura de precisión: más precisa y la mano vuelve al guardamanos" % gun)


func test_switching() -> void:
	var w := await _equip(["ak47", "m16"], "auto")
	for id: String in ["telescopica", "culata_pesada", "cargador_ampliado"]:
		w.attach(id)
	ctrl.trigger_down()
	await _frames(30)
	ctrl.trigger_up()
	ctrl.select(1)
	await _frames(20)
	var other := ctrl.weapon() as Rifle
	check(other.attachments.is_empty() and other.zoom == 1.0 and other.move_mult == 1.0 and absf(player.camera.fov - 90.0) < 0.5, "Cambio de arma: los accesorios son de cada fusil y la cámara vuelve", "%s %s" % [other.attachments, player.camera.fov])
	ctrl.select(0)
	await _frames(20)
	check(w.attachments.size() == 3 and w.model._dark != null and w.aim == 0.0 and (w.model.parts["culata"] as MeshInstance3D).mesh == null, "Cambio de arma: al volver, el fusil conserva sus accesorios")
	# Los tres modos del M16 con todo puesto.
	var m := await _with("m16", ["holografica", "compensador", "culata_tactica", "cargador_rapido", "vertical"])
	var out := []
	for mode: String in ["semi", "rafaga", "auto"]:
		m.set_mode(mode)
		m.refill()
		await _frames(20)
		var before := ctrl.shots_fired
		ctrl.trigger_down()
		await _frames(3 if mode != "auto" else 30)
		ctrl.trigger_up()
		await _frames(20)
		out.append(ctrl.shots_fired - before)
	check(out[0] == 1 and out[1] == 3 and out[2] >= 5, "M16 con cinco accesorios: semi, ráfaga y automático siguen igual", str(out))
	# Moverse con el arma cargada de accesorios.
	player.move_input = Vector2(0, 1)
	ctrl.trigger_down()
	await _frames(12)
	player.request_jump()
	await _frames(20)
	var jumped := not player.is_on_floor()
	await _frames(40)
	player.stamina = Player.STAMINA_MAX
	var slid := player.start_slide()
	await _frames(8)
	player.stop_slide()
	player.stamina = Player.STAMINA_MAX
	var dodged := player.dodge(1)
	await _frames(12)
	ctrl.trigger_up()
	player.move_input = Vector2.ZERO
	check(jumped and slid and dodged, "Con accesorios se puede saltar, deslizarse y esquivar disparando", "%s %s %s" % [jumped, slid, dodged])


func test_cost() -> void:
	var cost := {}
	for full in [false, true]:
		for gun: String in GUNS:
			var w := await _with(gun, ["telescopica", "compensador", "culata_tactica", "cargador_ampliado", "vertical"] if full else [])
			await _frames(20)
			var us := 0
			var tris := 0
			for n in w.model.body.find_children("*", "MeshInstance3D", true, false):
				if (n as MeshInstance3D).mesh is ArrayMesh:
					tris += (n as MeshInstance3D).mesh.surface_get_array_index_len(0) / 3
			ctrl.set_physics_process(false)
			ctrl.trigger_down()
			for i in 120:
				var t := Time.get_ticks_usec()
				ctrl.tick(1.0 / 60.0)
				us += Time.get_ticks_usec() - t
				await _frames(1)
			ctrl.trigger_up()
			ctrl.set_physics_process(true)
			cost["%s %s" % [gun, "completo" if full else "de fábrica"]] = us / 120.0
			print("      %s %s: %.0f us por fotograma, %d triángulos, %d mallas" % [gun, "con 5 accesorios" if full else "de fábrica", us / 120.0, tris, w.model.body.find_children("*", "MeshInstance3D", true, false).size()])
			check(tris < 22000, "%s: el modelo se queda por debajo de 22.000 triángulos" % gun, str(tris))
	check(cost.values().max() < 2000.0, "Rendimiento: disparar con cinco accesorios cuesta menos de 2 ms por fotograma", str(cost))
	var w := await _with("ak47", [])
	var t0 := Time.get_ticks_usec()
	for i in 50:
		w.attach(AccessoryConfig.options("ak47", "canon")[i % 3])
	var each := (Time.get_ticks_usec() - t0) / 50.0
	print("      cambiar un accesorio: %.0f us" % each)
	check(each < 4000.0, "Rendimiento: cambiar un accesorio no da un tirón", "%.0f us" % each)
	var kb := 0
	for gun: String in GUNS:
		var m := RifleModel.material("accesorios_" + gun)
		kb += (m.albedo_texture.get_width() * m.albedo_texture.get_height() * 2) / 1024 * 4 / 3
	print("      texturas de los accesorios en memoria: unos %d KB (ASTC 4x4)" % kb)
