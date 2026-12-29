extends "res://tests/zombie_ai_test.gd"
## Pruebas del gore y los desmembramientos en el modo Zombis (scripts/gore/): sangre, trozos, blindaje, muertes según el
## arma, extremidades, topes y opciones del jugador.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/zombie_gore_test.tscn   (ONLY=trail,armor... para algunas)

const GORE_TESTS := ["config", "trail", "drag", "pool", "wall", "head", "limbs_kinds", "plates", "deaths", "keep_going", "caps", "options", "leave"]

var bodies: GoreBodies
var gore: Gore


func _run() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Settings.values["effects_level"] = 2
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	Explore.with_zombies = true
	ZombieRefuge.wanted = 0
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	director = game.director
	bodies = GoreBodies.instance
	gore = Gore.instance
	await _frames(20)
	var only := OS.get_environment("ONLY")
	for t: String in GORE_TESTS:
		if only == "" or t in only.split(","):
			await _clean()
			await _wipe()
			await call("test_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _wipe() -> void:
	gore.clear()
	bodies.clear()
	Dismember.instance.clear()
	for k: String in bodies.stats:
		bodies.stats[k] = 0
	await _frames(2)


## Disparo del jugador, por el mismo camino que usan las armas.
func _blast(z: Zombie, dmg: float, fx: String, height := 1.1) -> void:
	var from := player.global_position + Vector3(0, 1.5, 0)
	var at := z.global_position + Vector3(0, height, 0)
	at += (from - at).slide(Vector3.UP).normalized() * z.radius * 0.8
	player.weapons._report(z, z.apply_damage(dmg, at, 0), at, fx, from)


func _still(id: String, at: Vector3) -> Zombie:
	var z := _spawn(id, at, player.global_position - at)
	await _frames(4)
	return z


func test_config() -> void:
	var ok := true
	for id: String in ZombieTypes.ids("granja"):
		ok = ok and GoreConfig.BODIES.has(id)
	for fx: String in GoreConfig.WEAPON_KIND:
		ok = ok and GoreConfig.DEATHS.has(GoreConfig.WEAPON_KIND[fx]) and GoreConfig.CUTS.has(fx)
	check(ok, "Apartado: los siete zombis y todas las armas tienen su gore en GoreConfig")
	check(is_same(Gore.PROFILES, GoreConfig.IMPACTS) and Gore.stain_life == GoreConfig.ZOMBIE_STAIN_LIFE, "Apartado: sangre y tiempos salen de GoreConfig")


func test_trail() -> void:
	var z := await _still("normal", Vector3(0, 0, 45))
	await _frames(90)
	check(bodies.stats["trail"] == 0, "Rastro: un zombi sano no deja sangre")
	_blast(z, z.max_health * 0.5, "m16")
	var before := int(gore.stats["stains"])
	await _frames(150)
	check(z.alive and bodies.stats["trail"] >= 3 and int(gore.stats["stains"]) > before, "Rastro: herido, va dejando manchas al andar", str(bodies.stats["trail"]))


func test_drag() -> void:
	var z := await _still("normal", Vector3(0, 0, 40))
	Dismember.instance.sever(z, "leg_l", Vector3.BACK, 0.4)
	await _frames(200)
	check(z.alive and z.crawling and bodies.stats["trail"] >= 3, "Rastro: el que se arrastra deja una franja", str(bodies.stats["trail"]))


func test_pool() -> void:
	var z := await _still("normal", Vector3(0, 0, 33))
	_blast(z, 9999.0, "ak47")
	await _frames(70)
	var small: Vector3 = (bodies._pools[(bodies._pool_next + GoreBodies.POOLS - 1) % GoreBodies.POOLS]["mi"] as MeshInstance3D).scale
	await _frames(240)
	var big: Vector3 = (bodies._pools[(bodies._pool_next + GoreBodies.POOLS - 1) % GoreBodies.POOLS]["mi"] as MeshInstance3D).scale
	check(bodies.active_pools() == 1 and big.x > small.x * 1.4, "Muerte: el charco se extiende poco a poco", "%.2f -> %.2f" % [small.x, big.x])
	await _wipe()
	z = await _still("normal", Vector3(0, 0, 33))
	_blast(z, 9999.0, "infierno")
	await _frames(70)
	check(bodies.active_pools() == 0, "Muerte: quemado no deja charco de sangre")


func test_wall() -> void:
	var p: ZombiePortal = ZombiePortal.all[0]
	var out := (p.b - p.a).slide(Vector3.UP).normalized()
	var side := out.cross(Vector3.UP)
	_put_player(p.b + out * 6.0 + side * 2.2)
	var z := await _still("normal", p.b + side * 2.2 + out * 0.6)
	_blast(z, 9999.0, "escopeta")
	await _frames(30)
	var on_wall := 0
	for i in gore._stains.size():
		if gore._s_age[i] != INF and absf(gore._stains[i].global_basis.z.normalized().y) < 0.3:
			on_wall += 1
	check(bodies.stats["walls"] >= 1 and on_wall >= 1, "Sangre: al matarlo junto a la casa salpica la pared", "%d %d" % [bodies.stats["walls"], on_wall])


func test_head() -> void:
	for fx: String in ["escopeta", "katana"]:
		await _wipe()
		var z := await _still("normal", Vector3(0, 0, 32))
		bodies._record(z)["kind"] = GoreConfig.kind_of(fx)
		var pieces := Dismember.instance.active_pieces()
		z.die()
		Dismember.instance.sever(z, "head", Vector3.BACK, 0.6)
		await _frames(3)
		if fx == "escopeta":
			check(bodies.stats["bursts"] == 1 and Dismember.instance.active_pieces() == pieces and bodies.active_chunks() >= 6, "Cabeza: la escopeta la revienta en trozos", "%s" % [bodies.stats])
		else:
			check(bodies.stats["bursts"] == 0 and Dismember.instance.active_pieces() == pieces + 1, "Cabeza: la katana la corta entera", "%s" % [bodies.stats])


func test_limbs_kinds() -> void:
	var got := {}
	for fx: String in ["katana", "ak47", "misiles"]:
		await _wipe()
		var z := await _still("normal", Vector3(0, 0, 32))
		bodies._record(z)["kind"] = GoreConfig.kind_of(fx)
		Dismember.instance.sever(z, "arm_l", Vector3.BACK, 0.6)
		got[fx] = bodies.stats["chunks"]
		z.queue_free()
	check(got["katana"] < got["ak47"] and got["ak47"] < got["misiles"], "Extremidades: el tajo es limpio y la explosión la destroza", str(got))
	await _frames(150)
	var c: Array = bodies._chunks[0]
	var low := c.all(func(x: Dictionary) -> bool: return x["rest"] and absf(x["pos"].y) < 0.4)
	check(not c.is_empty() and low, "Extremidades: los trozos caen y se quedan en el suelo")


func test_plates() -> void:
	for id: String in ["acorazado", "panzer"]:
		await _wipe()
		var z := await _still(id, Vector3(0, 0, 32))
		var bled := int(gore.stats["stains"])
		z.armor_multiplier = 0.35
		check(GoreBodies.on_armor(z), "Blindaje: %s reconoce el golpe en la placa" % id)
		for i in 3:
			z.health = z.max_health * (0.74 - i * 0.25)
			bodies.hit(z, z.global_position + Vector3(0, 1.2, 0), Vector3.BACK, "ak47", {"dealt": 1.0})
		check(bodies.stats["plates"] == 3 and (bodies._chunks[1] as Array).size() >= 9, "Blindaje: %s pierde trozos en tres tandas" % id, "%s %d" % [bodies.stats, bled])
	var n := await _still("normal", Vector3(3, 0, 32))
	check(not GoreBodies.on_armor(n), "Blindaje: el zombi normal no tiene")


func test_deaths() -> void:
	var went := {}
	var falls := {}
	for fx: String in ["m16", "recortada", "misiles", "katana"]:
		await _wipe()
		var z := await _still("normal", Vector3(0, 0, 33))
		var at := z.global_position
		var top := 0.0
		_blast(z, 9999.0, fx)
		falls[fx] = (z as ZombieHuman)._fall
		for i in 80:
			await get_tree().physics_frame
			top = maxf(top, z.global_position.y - at.y)
		went[fx] = [snappedf((z.global_position - at).slide(Vector3.UP).length(), 0.01), snappedf(top, 0.01)]
		check(z.visual.position.length() < 1.6 and z.global_position.y < 0.3, "Muerte: con %s acaba en el suelo" % fx, "%s %s" % [z.visual.position, z.global_position])
	check(went["recortada"][0] > went["m16"][0] + 0.5 and went["misiles"][0] > went["recortada"][0] and went["misiles"][1] > 0.25, "Muerte: cuanto más fuerte el arma, más lejos sale el cuerpo", str(went))
	check(falls["katana"] == 4 and falls["misiles"] == 5 and falls["recortada"] == 1, "Muerte: cada clase de arma tiene su caída", str(falls))
	await _wipe()
	var p := await _still("panzer", Vector3(0, 0, 33))
	var from := p.global_position
	_blast(p, 99999.0, "recortada")
	await _frames(80)
	check((p.global_position - from).length() < float(went["recortada"][0]) * 0.6, "Muerte: el Panzer apenas se mueve del sitio", str((p.global_position - from).length()))


func test_keep_going() -> void:
	var a := await _still("granjero", Vector3(-3, 0, 42))
	var b := await _still("perro", Vector3(3, 0, 42))
	Dismember.instance.sever(a, "arm_l", Vector3.RIGHT, 0.5)
	Dismember.instance.sever(a, "arm_r", Vector3.RIGHT, 0.5)
	Dismember.instance.sever(b, "shin_bl", Vector3.RIGHT, 0.5)
	var da := _dist(a)
	var db := _dist(b)
	await _frames(120)
	check(a.alive and _dist(a) < da - 1.5 and b.alive and _dist(b) < db - 1.5, "Extremidades: sin brazos o con tres patas siguen viniendo", "%.1f %.1f" % [da - _dist(a), db - _dist(b)])


func test_caps() -> void:
	for lv in 3:
		Settings.values["effects_level"] = lv
		await _wipe()
		for round_ in 3:
			var all: Array[Zombie] = []
			for i in 8:
				all.append(director.spawn(["normal", "granjero", "acorazado", "quimico"][i % 4], Vector3(-7 + i * 2.0, 0, 34 + round_ * 2)))
			await _frames(3)
			for z in all:
				for limb: String in ["arm_l", "leg_r", "head"]:
					bodies._record(z)["kind"] = "explosion"
					Dismember.instance.sever(z, limb, Vector3.BACK, 0.8)
				_blast(z, 99999.0, "misiles")
			await _frames(20)
		await _frames(30)
		check(bodies.active_chunks() <= int(GoreConfig.MAX_CHUNKS[lv]) * 2 and Dismember.instance.active_pieces() <= int(GoreConfig.MAX_PIECES[lv]) and gore.active_stains() <= int(GoreConfig.MAX_STAINS[lv]) and bodies.active_pools() <= GoreBodies.POOLS,
			"Topes: efectos %d, con 24 muertos seguidos" % lv, "%d %d %d" % [bodies.active_chunks(), Dismember.instance.active_pieces(), gore.active_stains()])
	Settings.values["effects_level"] = 2
	var n := get_tree().get_node_count()
	await _frames(int((ZombieTypes.CORPSE_TIME + 2.5) * 60))
	check(get_tree().get_node_count() <= n, "Topes: no quedan nodos de más al desaparecer los cuerpos")


func test_options() -> void:
	Settings.values["gore_limbs"] = false
	var z := await _still("normal", Vector3(0, 0, 32))
	for i in 12:
		_blast(z, z.max_health * 0.05, "escopeta", 0.5)
	_blast(z, 9999.0, "misiles")
	check(z.lost_limbs.is_empty(), "Opciones: sin desmembramientos no se arranca nada")
	Settings.values["gore_limbs"] = true
	var drops := []
	for v in 3:
		Settings.values["gore_blood"] = v
		var sum := 0
		for i in 12:
			await _wipe()
			var q := await _still("normal", Vector3(0, 0, 32))
			gore.clear()
			_blast(q, 1.0, "pistola")
			sum += gore.active_drops()
			q.queue_free()
		drops.append(sum)
	check(drops[0] < drops[1] and drops[1] < drops[2], "Opciones: Poca, Normal y Mucha cambian la sangre", str(drops))
	Settings.values["gore_blood"] = 1
	var s := preload("res://scripts/ui/settings_screen.gd")
	check(s != null and Settings.PLAYER_PREFS.has("gore_blood") and Settings.PLAYER_PREFS.has("gore_limbs") and Settings.PLAYER_PREFS.has("gore_remains"), "Opciones: se guardan entre versiones")


func test_leave() -> void:
	game.queue_free()
	await _frames(4)
	Explore.with_zombies = false
	check(not Gore.infected and Gore.stain_life == GoreConfig.STAIN_LIFE and Dismember.piece_life == GoreConfig.PIECE_LIFE, "Campaña: al salir recupera sus tiempos de siempre")
