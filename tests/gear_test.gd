extends "res://tests/zombie_supplies_test.gd"
## Pruebas de las dos armas, los botones de apuntar, agacharse y disparar, el inventario médico, curar, soltar, empujar y
## reanimar, en la campaña y en Zombis jugando solo. En grupo: coop_test (ONLY=equipo).
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/gear_test.tscn   (ONLY=aim,swap... para algunas)

const GEAR_TESTS := ["layout", "aim", "crouch", "fire", "slots", "items", "pills", "adrenaline", "drop", "swap", "civilian", "push", "revive", "interrupt", "pose"]

var hud: Hud
var ctrl: WeaponController


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	get_tree().root.size = Vector2i(1600, 720)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(90000)
	for id: String in WeaponRegistry.CONVENTIONAL:
		Progression.buy_item("weapons", id)
	Settings.values["equipped_weapons"] = ["ak47", "pistola"]
	Settings.values["favorite_weapons"] = []
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	var only := OS.get_environment("ONLY")
	await _open(false)
	hud = game.hud
	ctrl = player.weapons
	for t: String in GEAR_TESTS:
		if only == "" or t in only.split(","):
			await _clean()
			game.gear.reset()
			game.kit.reset()
			player.respawn()
			player.health = player.health_max
			_put_player(Vector3(0, 0, 30))
			await _frames(5)
			await call("test_gear_" + t)
	Explore.with_zombies = false
	game.queue_free()
	await _frames(3)
	if only == "" or "campaign" in only:
		await test_gear_campaign()
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _tap(at: Vector2, f := 4) -> void:
	hud.router.handle_touch(f, at, true)
	hud.router.handle_touch(f, at, false)


## Ningún control nuevo tapa a otro ni se sale, en móviles y tabletas.
func test_gear_layout() -> void:
	Settings.set_value("fire_button", true)
	for s in [Vector2(2400, 1080), Vector2(1600, 720), Vector2(1280, 720), Vector2(800, 480), Vector2(1600, 1200), Vector2(2520, 1080)]:
		var all: Array[TouchControl] = []
		for c in hud.router.controls:
			c.apply_layout(s)
			if not c is LookFireZone and not c is RefugeInteraction:
				all.append(c)
		var bad := []
		for i in all.size():
			var a := all[i]
			var ra := Rect2(a.center - a.half_extent(), a.half_extent() * 2.0)
			if not Rect2(Vector2(-1, -1), s + Vector2(2, 2)).encloses(ra):
				bad.append("%s fuera" % a.name)
			for j in range(i + 1, all.size()):
				var b := all[j]
				if _overlap(a, b):
					bad.append("%s-%s" % [a.name if a.control_id == "" else a.control_id, b.name if b.control_id == "" else b.control_id])
		check(bad.is_empty(), "Pantalla %dx%d: nada se tapa ni se sale (%d controles)" % [s.x, s.y, all.size()], str(bad))
	Settings.set_value("fire_button", false)
	hud.router.relayout()


func _overlap(a: TouchControl, b: TouchControl) -> bool:
	var ha := a.half_extent()
	var hb := b.half_extent()
	var round_a := is_equal_approx(ha.x, ha.y)
	var round_b := is_equal_approx(hb.x, hb.y)
	if round_a and round_b:
		return a.center.distance_to(b.center) < ha.x + hb.x
	if round_a or round_b:
		var c := a if round_a else b
		var r := b if round_a else a
		var q := Rect2(r.center - r.half_extent(), r.half_extent() * 2.0)
		return c.center.clamp(q.position, q.end).distance_to(c.center) < c.half_extent().x
	return Rect2(a.center - ha, ha * 2.0).intersects(Rect2(b.center - hb, hb * 2.0))


## Un toque sube el arma y otro la baja, con todas. No frena y se puede disparar.
func test_gear_aim() -> void:
	var bad := []
	for id: String in WeaponRegistry.ids():
		var i := ctrl.slot_index(WeaponRegistry.slot_of(id))
		var w := WeaponRegistry.create(id)
		AmmoConfig.limit(w)
		w.refill()
		ctrl.swap(i, w)
		ctrl.select(i)
		await _frames(30)
		var rest := player.arms.right.transform
		var fov := player.camera.fov
		_tap(hud.aim_button.center)
		await _frames(25)
		var up := player.arms.right.transform
		if up.is_equal_approx(rest) and is_equal_approx(player.camera.fov, fov):
			bad.append(id + " no sube")
		if not w.is_melee() and player.camera.fov > fov - 1.0:
			bad.append(id + " sin aumento")
		_tap(hud.aim_button.center)
		await _frames(30)
		if player.arms.right.transform.origin.distance_to(rest.origin) > 0.02 or absf(player.camera.fov - fov) > 0.5:
			bad.append("%s no vuelve %s %s" % [id, player.arms.right.transform.origin - rest.origin, player.camera.fov - fov])
	check(bad.is_empty(), "Apuntar: las %d armas suben con un toque, sin mantener, y vuelven con otro" % WeaponRegistry.ids().size(), str(bad))
	hud.router.handle_touch(4, hud.aim_button.center, true)
	player.move_input = Vector2(0, 1)
	await _frames(30)
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	player.move_input = Vector2.ZERO
	check(v > player.walk_speed() - 0.3, "Apuntar: se anda igual de rápido", "%.1f" % v)
	var yaw := player.yaw
	hud.router.handle_drag(4, hud.aim_button.center + Vector2(60, 0), Vector2(60, 0))
	check(absf(player.yaw - yaw) > 0.02, "Apuntar: arrastrando desde el botón se mira")
	hud.router.handle_touch(4, hud.aim_button.center, false)
	check(ctrl.aiming and hud.aim_button.lit(), "Apuntar: al soltar se sigue apuntando y el botón queda encendido")
	ctrl.select(0 if ctrl.current == 1 else 1)
	check(not ctrl.aiming, "Apuntar: cambiar de arma lo quita")
	_tap(hud.aim_button.center)
	ctrl.locked = true
	ctrl.locked = false
	check(not ctrl.aiming, "Apuntar: caer abatido lo quita")
	_tap(hud.aim_button.center)
	hud.router.release_all()
	check(ctrl.aiming, "Apuntar: abrir un menú no lo cambia")
	_tap(hud.aim_button.center)
	check(not ctrl.aiming, "Apuntar: otro toque lo deja")


func test_gear_crouch() -> void:
	var c := hud.crouch_button.center
	_tap(c)
	await _frames(25)
	check(player.is_crouching and player.camera.position.y < Player.EYE_STAND - 0.4, "Agacharse: un toque baja la cámara", str(player.camera.position.y))
	player.move_input = Vector2(0, 1)
	await _frames(30)
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	check(v > 1.0 and v < player.walk_speed() * 0.6, "Agacharse: se anda despacio", "%.1f" % v)
	player.move_input = Vector2.ZERO
	_tap(c)
	await _frames(25)
	check(not player.is_crouching and is_equal_approx(player.camera.position.y, Player.EYE_STAND), "Agacharse: otro toque levanta", str(player.camera.position.y))
	_tap(c)
	await _frames(10)
	player.request_jump()
	await _frames(6)
	check(not player.is_crouching, "Agacharse: saltar levanta")
	await _frames(60)
	_tap(c)
	await _frames(5)
	player.move_input = Vector2(0, 1)
	player.set_sprint(true)
	await _frames(20)
	check(player.is_sprinting and not player.is_crouching, "Agacharse: el sprint levanta y corre")
	player.set_sprint(false)
	player.move_input = Vector2.ZERO


func test_gear_fire() -> void:
	ctrl.restore()
	var b := hud.fire_button
	check(not b.hit_test(b.center), "Botón de disparo: apagado de serie, no quita toques")
	Settings.set_value("fire_button", true)
	ctrl.select(0)
	await _frames(20)
	var s := ctrl.shots_fired
	hud.router.handle_touch(4, b.center, true)
	await _frames(40)
	hud.router.handle_touch(4, b.center, false)
	var auto := ctrl.shots_fired - s
	check(auto >= 4, "Botón de disparo: el AK-47 dispara mientras se mantiene", str(auto))
	ctrl.select(1)
	await _frames(20)
	s = ctrl.shots_fired
	hud.router.handle_touch(4, b.center, true)
	await _frames(60)
	hud.router.handle_touch(4, b.center, false)
	check(ctrl.shots_fired - s == 1, "Botón de disparo: la pistola, un tiro por pulsación", str(ctrl.shots_fired - s))
	var m := WeaponRegistry.create("m16") as Rifle
	AmmoConfig.limit(m)
	m.refill()
	ctrl.swap(0, m)
	m.set_mode(m.modes.filter(func(k: String) -> bool: return k.begins_with("r") or k == "burst")[0])
	await _frames(20)
	s = ctrl.shots_fired
	hud.router.handle_touch(4, b.center, true)
	await _frames(60)
	hud.router.handle_touch(4, b.center, false)
	check(ctrl.shots_fired - s == 3 or m.mag == m.mag_size - 3, "Botón de disparo: el M16 en ráfaga suelta tres", "%d %d %s" % [ctrl.shots_fired - s, m.mag, m.mode])
	s = ctrl.shots_fired
	_tap(Vector2(1000, 330))
	await _frames(10)
	check(ctrl.shots_fired > s, "Botón de disparo: el toque en la pantalla sigue disparando")
	Settings.set_value("fire_button", false)
	ctrl.restore()


func test_gear_slots() -> void:
	check(ctrl.count() == 2 and ctrl.weapons[0].id == "ak47" and ctrl.weapons[1].id == "pistola", "Dos armas: la principal y la secundaria", str(ctrl.weapons.map(func(w: Weapon) -> String: return w.id)))
	_tap(hud.slots.rect(1).get_center())
	check(ctrl.current == 1, "Rectángulos: tocar el de abajo saca la secundaria")
	_tap(hud.slots.rect(0).get_center())
	check(ctrl.current == 0, "Rectángulos: y el de arriba, la principal")
	check(WeaponRegistry.ids().all(func(id: String) -> bool: return WeaponSlots.icon(id) != null), "Rectángulos: las %d armas tienen su silueta" % WeaponRegistry.ids().size())
	var got := WeaponRegistry.ids().map(func(id: String) -> String: return WeaponRegistry.slot_of(id))
	check(got.has("principal") and got.has("secundaria") and got.all(func(s: String) -> bool: return s in WeaponRegistry.SLOTS), "Cada arma tiene su ranura")


func test_gear_items() -> void:
	var kit: FieldKit = game.kit
	var hands: MedkitHands = game.medkit
	kit.reset(true)
	check(kit.medkits == 1 and kit.pills == 3 and kit.adrenaline == 3, "Inventario: 1 botiquín, 3 pastillas y 3 adrenalinas como mucho")
	check(kit.room({"id": "medkit"}) == 0 and kit.room({"id": "pills"}) == 0 and kit.room({"id": "adrenaline"}) == 0, "Inventario: lleno no cabe ninguno más")
	for i in 3:
		var s: ItemSlot = game.gear.slots[i]
		_tap(s.center)
		await _frames(20)
		check(hands.held == s.id and ctrl.item == hands and not player.arms.visible, "%s: un toque lo saca" % s.id)
		_tap(s.center)
		await _frames(30)
		check(hands.held == "" and ctrl.item == null and player.arms.visible and not hands.visible, "%s: otro lo guarda" % s.id)
	_tap(game.gear.slots[1].center)
	await _frames(20)
	_tap(game.gear.slots[2].center)
	await _frames(20)
	check(hands.held == "adrenaline", "De un objeto se pasa a otro")
	var shots := ctrl.shots_fired
	_tap(hud.slots.rect(0).get_center())
	await _frames(20)
	check(hands.held == "" and player.arms.visible and ctrl.shots_fired == shots, "Tocar el arma la vuelve a equipar")


func _use(id: String) -> void:
	game.medkit.equip(id)
	await _frames(15)
	_tap(Vector2(1000, 330))
	await _until(func() -> bool: return not game.medkit.is_working(), 5.0)
	await _frames(20)


func test_gear_pills() -> void:
	var kit: FieldKit = game.kit
	kit.pills = 2
	player.health = 30.0
	await _use("pills")
	check(kit.pills == 1 and player.health > 78.0 and player.temp_health > 48.0, "Pastillas: dan 50 de vida temporal y gastan una", "%.1f %.1f" % [player.health, player.temp_health])
	var h := player.health
	await _frames(600)
	check(absf(h - player.health - SupplyConfig.PILL_FADE * 10.0) < 0.3, "Pastillas: esa vida se va gastando poco a poco", "%.2f en 10 s" % (h - player.health))
	player.temp_health = 0.5
	player.health = 30.5
	await _frames(300)
	check(is_equal_approx(player.health, 30.0), "Pastillas: al acabarse queda la vida de verdad", str(player.health))
	kit.medkits = 1
	player.add_temp_health(50.0)
	await _use("medkit")
	check(player.health >= 99.0 and player.temp_health < 21.0, "Botiquín: cura de verdad y no se pasa del máximo", "%.1f %.1f" % [player.health, player.temp_health])


func test_gear_adrenaline() -> void:
	game.kit.adrenaline = 1
	player.stamina = 10.0
	await _use("adrenaline")
	check(game.kit.adrenaline == 0 and is_equal_approx(player.stamina, Player.STAMINA_MAX), "Adrenalina: llena la estamina", str(player.stamina))
	player.move_input = Vector2(0, 1)
	player.set_sprint(true)
	await _frames(300)
	check(player.is_sprinting and player.stamina > Player.STAMINA_MAX - 1.0, "Adrenalina: 5 s de sprint sin gastar", str(player.stamina))
	await _frames(300)
	check(player.stamina < Player.STAMINA_MAX - 10.0, "Adrenalina: a los 8 s se vuelve a gastar", str(player.stamina))
	player.set_sprint(false)
	player.move_input = Vector2.ZERO


func test_gear_drop() -> void:
	var kit: FieldKit = game.kit
	kit.reset(true)
	var n: int = game.pickups.size()
	var c: Vector2 = game.gear.slots[1].center
	hud.router.handle_touch(4, c, true)
	await _frames(45)
	hud.router.handle_touch(4, c, false)
	check(kit.pills == 2 and game.pickups.size() == n + 1 and game.medkit.held == "", "Mantener pulsado suelta una unidad, y solo una", "%d %d" % [kit.pills, game.pickups.size() - n])
	var p: MapPickup = game.pickups[-1]
	await _frames(40)
	check(p.global_position.distance_to(player.global_position) < 1.6 and p.global_position.y < 0.5, "Cae al suelo, delante", str(p.global_position))
	player.pitch = -0.7
	await _frames(12)
	check(refuge.interaction.focus == p, "Se puede volver a coger")
	p.interact("take", player)
	p.interact("take", player)
	check(kit.pills == 3, "Y solo una vez", str(kit.pills))
	kit.medkits = 0
	check(not game.gear.drop_item("medkit"), "Sin nada no se suelta nada")


func test_gear_swap() -> void:
	ctrl.restore()
	await _frames(2)
	var mine := ctrl.weapons[0] as Rifle
	mine.set_attachments({"mira": "punto_rojo"})
	mine.mag = 7
	mine.reserve = 33
	var w := WeaponRegistry.create("scar")
	AmmoConfig.limit(w)
	w.refill()
	w.mag = 5
	w.reserve = 11
	var p := WeaponPickup.place(level, WeaponRegistry.pack(w), player.global_position + Vector3(0, 0, -1.0), 900)
	game.pickups.append(p)
	game.gear.watch(p)
	player.pitch = -0.6
	await _frames(12)
	check(refuge.interaction.focus == p and refuge.interaction.options[0]["text"].begins_with("COGER"), "Un arma en el suelo se puede coger", str(refuge.interaction.options))
	_touch("take")
	check(ctrl.count() == 2 and ctrl.weapons[0].id == "scar" and ctrl.weapons[0].mag == 5 and ctrl.weapons[0].reserve == 11 and ctrl.weapons[1].id == "pistola", "Cambia la de su ranura, con su munición")
	check(ctrl.current == 0 and p.weapon["id"] == "ak47" and is_instance_valid(p), "La anterior queda en el suelo")
	ctrl.trigger_down()
	await _frames(12)
	ctrl.trigger_up()
	check(ctrl.weapons[0].mag < 5, "Y dispara", str(ctrl.weapons[0].mag))
	var left := ctrl.weapons[0].mag
	await _frames(30)
	p.interact("take", player)
	var back := ctrl.weapons[0] as Rifle
	check(back.id == "ak47" and back.mag == 7 and back.reserve == 33 and back.attachments.get("mira") == "punto_rojo", "Al recogerla conserva munición y accesorios", "%s %d %d %s" % [back.id, back.mag, back.reserve, back.attachments])
	check(p.weapon["id"] == "scar" and int(p.weapon["mag"]) == left, "Y la otra vuelve al suelo con lo que le quedaba")
	# La KRISS Vector con la Smile: recoger, disparar con munición contada, recargar de la reserva y soltar.
	var v := WeaponRegistry.create("vector") as Rifle
	v.set_attachments({"mira": "smile"})
	AmmoConfig.limit(v)
	v.refill()
	v.mag = 4
	v.reserve = 40
	p.weapon = WeaponRegistry.pack(v)
	p.interact("take", player)
	v = ctrl.weapons[0] as Rifle
	check(v.id == "vector" and v.mag == 4 and v.reserve == 40 and v.attachments == {"mira": "smile"}, "Vector: se recoge con su munición y la Smile")
	ctrl.trigger_down()
	await _frames(8)
	ctrl.trigger_up()
	await _frames(1)
	var fired := 4 - v.mag
	ctrl.reload()
	await _frames(130)
	check(fired > 0 and v.mag == v.mag_size and v.reserve == 40 - (v.mag_size - 4 + fired), "Vector: recarga de su reserva en Zombis", "%d %d/%d" % [fired, v.mag, v.reserve])
	var had := v.reserve
	game.kit.receive({"id": "ammo", "type": "subfusil", "amount": 1})
	check(v.reserve == had + int(AmmoConfig.of("vector")["pack"]), "Vector: un paquete de subfusil de los suministros la repone", str(v.reserve - had))
	await _frames(20)
	p.interact("take", player)
	check(p.weapon["id"] == "vector" and p.weapon["parts"] == {"mira": "smile"} and p.is_inside_tree(), "Vector: queda en el suelo al cambiarla")
	var k := WeaponRegistry.create("katana")
	p.weapon = WeaponRegistry.pack(k)
	p.interact("take", player)
	check(ctrl.count() == 2 and ctrl.weapons[1].id == "katana" and p.weapon["id"] == "pistola", "Cuerpo a cuerpo: ocupa la secundaria")
	check(game.kit.weapons == ctrl.weapons, "El equipo cuenta las armas que se llevan ahora")
	ctrl.restore()
	check(ctrl.weapons[0].id == "ak47" and ctrl.weapons[1].id == "pistola", "Al reiniciar se vuelve a las equipadas")


func test_gear_civilian() -> void:
	refuge.start(1)
	await _frames(10)
	var c: Civilian = refuge.civilians[0]
	c.process_mode = Node.PROCESS_MODE_DISABLED
	c.global_position = player.global_position + Vector3(0, 0, -1.4)
	await _frames(12)
	check(refuge.interaction.focus == c and not refuge.interaction.options.any(func(o: Dictionary) -> bool: return o["id"] == "heal"), "Civil sano: no sale CURAR")
	c.health = 30.0
	await _frames(12)
	check(_touch("heal"), "Civil herido: sale CURAR", str(refuge.interaction.options))
	check(game.medkit.is_working() and game.medkit.patient == c, "Se le venda con las dos manos")
	await _frames(20)
	c.global_position += Vector3(0, 0, -9)
	await _frames(5)
	check(not game.medkit.is_working() and game.kit.medkits == 1 and is_equal_approx(c.health, 30.0), "Si se aleja se corta y no se gasta")
	c.global_position = player.global_position + Vector3(0, 0, -1.4)
	game.medkit.equip("medkit")
	await _frames(15)
	player.weapons.trigger_down()
	player.weapons.trigger_up()
	check(game.medkit.patient == c, "Con el botiquín en la mano, el disparo cura a quien se tiene delante")
	await _until(func() -> bool: return not game.medkit.is_working(), 5.0)
	check(is_equal_approx(c.health, minf(30.0 + SupplyConfig.MEDKIT_HEAL, RefugeConfig.HEALTH)) and game.kit.medkits == 0, "Queda curado y se gasta uno", str(c.health))
	refuge.start(0)


func test_gear_push() -> void:
	check(not game.gear.can_push() and not game.gear.push_button.hit_test(game.gear.push_button.center), "Empujar: sin nadie cerca no hay botón")
	var z := director.spawn("normal", player.global_position + Vector3(0, 0, -1.3))
	z.global_position = player.global_position + Vector3(0, 0, -1.3)
	await _frames(12)
	check(game.gear.can_push(), "Empujar: con un zombi pegado sale el botón")
	var d := z.global_position.distance_to(player.global_position)
	var hp := z.health
	_tap(game.gear.push_button.center)
	check(game.gear.gesture.kind == "push" and not player.arms.left.visible, "Empujar: se ve la mano")
	await _frames(15)
	check(z.global_position.distance_to(player.global_position) > d + 0.4 and is_equal_approx(z.health, hp), "Empujar: lo aparta sin hacerle daño", "%.2f -> %.2f" % [d, z.global_position.distance_to(player.global_position)])
	await _frames(20)
	check(player.arms.left.visible, "Empujar: la mano vuelve al arma")
	z.queue_free()


## Un compañero de mentira, abatido.
func _mate() -> PlayerDown:
	var r := RemotePlayer.new()
	r.setup_remote({"uid": "aa", "name": "Ana", "profile": {"weapons": ["matadora", "katana"], "health_max": 100.0}})
	game.add_child(r)
	r.move.push(player.global_position + Vector3(0, 0, -1.3), 0.0)
	r.global_position = player.global_position + Vector3(0, 0, -1.3)
	var d := PlayerDown.new()
	d.title = "Ana"
	d.setup(r)
	d.fall()
	return d


func test_gear_revive() -> void:
	var d := _mate()
	player.pitch = -0.6
	await _frames(12)
	check(refuge.interaction.focus == d and refuge.interaction.options[0]["id"] == "revive", "Reanimar: sale al acercarse", str(refuge.interaction.options))
	var g: GestureHand = game.gear.gesture
	check(_touch("revive") and g.is_reviving() and d.down, "Reanimar: empieza y no es al instante")
	check(g._other.visible and not player.arms.left.visible, "Reanimar: se ve la mano dando la mano")
	await _frames(228)
	check(d.down and g.is_reviving(), "Reanimar: a los 3,8 s aún no")
	await _frames(20)
	check(not d.down and d.player.health > 39.0 and not g.is_reviving() and not ctrl.locked, "Reanimar: a los 4 s se levanta", str(d.player.health))
	d.player.queue_free()


func test_gear_interrupt() -> void:
	var d := _mate()
	var g: GestureHand = game.gear.gesture
	await _frames(12)
	g.start_revive(d)
	await _frames(60)
	player.invulnerable = false
	player.take_damage(5.0, player.global_position + Vector3(0, 0, 3))
	await _frames(2)
	check(not g.is_reviving() and d.down and not ctrl.locked, "Reanimar: un golpe lo corta")
	g.start_revive(d)
	check(g.time < 0.1, "Reanimar: y se empieza de cero")
	await _frames(30)
	_put_player(player.global_position + Vector3(0, 0, 8))
	await _frames(3)
	check(not g.is_reviving() and d.down, "Reanimar: alejarse lo corta")
	d.player.queue_free()


## Las manos no se salen de sitio en ninguna animación (posiciones con números y delante de la cámara).
func test_gear_pose() -> void:
	var bad := []
	var g: GestureHand = game.gear.gesture
	for k: String in GestureHand.TIMES:
		g.play(k, LootMesh.mesh("pills"))
		for i in 30:
			await _frames(1)
			if g.visible and (not g._root.position.is_finite() or g._root.position.z > -0.2 or g._root.position.length() > 1.2):
				bad.append([k, g._root.position])
		if not player.arms.left.visible:
			bad.append(k + " no acaba")
	game.kit.reset(true)
	player.health = 20.0
	for id: String in FieldKit.MEDICAL:
		game.medkit.start(id)
		while game.medkit.is_working():
			await _frames(1)
			for n: Node3D in [game.medkit._right, game.medkit._left]:
				if not n.transform.is_finite() or n.position.length() > 1.3:
					bad.append([id, n.position])
	check(bad.is_empty(), "Animaciones: todas empiezan, acaban y no se descolocan", str(bad.slice(0, 4)))


func test_gear_campaign() -> void:
	MainScript.level_kind = "nivel1"
	MainScript.auto_start_combat = false
	MainScript.keyboard_debug = false
	var m: Node = (load("res://main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(m)
	await _frames(60)
	game = m
	hud = m.hud
	player = m.player
	ctrl = player.weapons
	check(m.gear != null and ctrl.count() == 2 and m.gear.slots.size() == 3 and m.gear.push_button == null, "Campaña: dos armas e inventario médico")
	check(m.pickups.size() == 2 and m.pickups.all(func(p: MapPickup) -> bool: return p.global_position.distance_to(player.global_position) < 5.0), "Campaña: dos armas en el suelo al empezar", str(m.pickups))
	check(not ctrl.weapons[0].is_limited(), "Campaña: la munición sigue sin contarse")
	var p: WeaponPickup = m.pickups[0]
	var id: String = p.weapon["id"]
	p.interact("take", player)
	check(ctrl.weapons[0].id == id and p.weapon["id"] == "ak47" and not ctrl.weapons[0].is_limited(), "Campaña: se cambia el arma", id)
	player.health = 30.0
	player.health_regen = false
	m.gear.medkit.equip("medkit")
	await _frames(15)
	ctrl.trigger_down()
	ctrl.trigger_up()
	await _until(func() -> bool: return not m.gear.medkit.is_working(), 5.0)
	check(is_equal_approx(player.health, 80.0) and m.gear.kit.medkits == 0, "Campaña: el botiquín cura 50", str(player.health))
	m.gear.drop_item("pills")
	await _frames(5)
	check(m.pickups.size() == 3 and m.gear.kit.pills == 0, "Campaña: se sueltan objetos")
	m.restart_level()
	await _frames(10)
	check(ctrl.weapons[0].id == "ak47" and m.gear.kit.medkits == 1 and m.pickups.size() == 2, "Campaña: reiniciar devuelve armas y objetos", "%s %d %d" % [ctrl.weapons[0].id, m.gear.kit.medkits, m.pickups.size()])
	m.queue_free()
	await _frames(3)
