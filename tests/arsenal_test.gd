extends "res://tests/shop_test.gd"
## Pruebas del arsenal ampliado (v0.56.0) y de la KRISS Vector y la mirilla Smile (v0.67.0): las once armas nuevas y los accesorios de todas las convencionales.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/arsenal_test.tscn   (ONLY=buy,mount... para algunas)

const NEW := ["usc", "mp7", "hk416", "scar", "ksg", "kral", "m4", "recortada", "echelon", "staccato", "vector"]
const SHOTGUNS := ["escopeta", "ksg", "kral", "m4", "recortada"]
const PRICES := {"usc": 650, "mp7": 750, "hk416": 850, "scar": 1100, "escopeta": 750, "ksg": 900, "kral": 850, "m4": 1000, "recortada": 700, "pistola": 450, "echelon": 400, "staccato": 650, "vector": 800}
## Lo que pidió Sergio: daño por disparo (todos los perdigones), disparos por segundo, balas y tipo.
const WANTED := {
	"usc": [23.0, 8.0, 25, "principal"], "mp7": [16.0, 13.0, 40, "principal"], "hk416": [25.0, 9.0, 30, "principal"],
	"scar": [38.0, 6.0, 20, "principal"], "escopeta": [100.0, 1.0, 6, "principal"], "ksg": [90.0, 1.0, 12, "principal"],
	"kral": [95.0, 1.0, 7, "principal"], "m4": [85.0, 2.0, 7, "principal"], "recortada": [130.0, 0.0, 2, "principal"],
	"pistola": [70.0, 2.0, 7, "secundaria"], "echelon": [32.0, 5.0, 17, "secundaria"], "staccato": [38.0, 5.0, 17, "secundaria"],
	"vector": [13.0, 16.0, 33, "principal"],
}
const MENU := ["buy", "poor", "accessories", "old", "restart"]
const PLAY := ["numbers", "models", "mount", "combos", "damage", "rate", "reload", "effects", "sights", "smile", "inspect", "laser", "enemies", "movement", "switching", "performance", "farm"]


func _run() -> void:
	WeaponRegistry.free_slots = true      # aquí se llevan más de dos armas para probarlas juntas
	if OS.get_environment("PHASE") != "":
		Settings.load_settings()      # al arrancar se leyó con las dos ranuras
	get_tree().root.size = Vector2i(1600, 720)
	var game := load("res://scripts/main.gd")
	game.auto_start_combat = false
	game.level_kind = "test"
	game.keyboard_debug = false
	MainMenu.scene_changer = func(_p: String) -> void: pass
	CrashReport.previous_unclean = false
	var only := OS.get_environment("ONLY")
	if OS.get_environment("PHASE") == "arsenal_restart":
		await _after_arsenal_restart()
	else:
		for t: String in MENU:
			if only == "" or t in only.split(","):
				await call("test_ars_" + t)
		if menu:
			menu.queue_free()
			menu = null
		Settings.reset_all()
		Settings.values["tutorial_done"] = true
		await _start_game()
		for t: String in PLAY:
			if only == "" or t in only.split(","):
				await call("test_ars_" + t)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _shoot() -> int:
	var before := ctrl.shots_fired
	ctrl.trigger_down()
	ctrl.trigger_up()
	return ctrl.shots_fired - before


func _dialog() -> Array:
	var d := menu.ui.find_child("confirm_dialog", true, false)
	return d.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) if d else []


# ------------------------------------------------------------------ compras y guardado

func test_ars_buy() -> void:
	await _new_player(20000)
	var left := 20000
	for id: String in PRICES:
		shop.select(id)
		await _frames(3)
		var texts := _texts()
		var w := shop._weapon()
		check(menu.bg.shown() == w and w.stats().all(func(s: Array) -> bool: return s[2] in texts) and w.description in texts and shop._price.text.contains(str(PRICES[id])), "1. %s: modelo, datos y precio en la tienda" % id, shop._price.text)
		check(not WeaponRegistry.usable_here(id), "1. %s: sin comprar no se puede usar" % id)
		await _buy()
		left -= PRICES[id]
		check(Progression.mana() == left and WeaponRegistry.usable_here(id) and _saved()["weapons"].get(id) == PRICES[id], "1. %s: cobra %d, la desbloquea y queda escrita" % [id, PRICES[id]], str(Progression.mana()))
		check(not Progression.buy_item("weapons", id) and Progression.mana() == left, "1. %s: no se compra dos veces" % id)
		menu.show_screen("arsenal")
		menu.select_weapon(WeaponRegistry.ids().find(id))
		menu.toggle_equipped(Settings.get_value("equipped_weapons")[0])
		menu.toggle_equipped(id)
		check(id in Settings.get_value("equipped_weapons") and menu._detail.find_child("customize", true, false) != null, "1. %s: se equipa y se puede personalizar" % id)
		menu.show_screen("shop")
		await _frames(2)
	check([ShopConfig.price("weapons", "ak47"), ShopConfig.price("weapons", "m16"), ShopConfig.price("weapons", "minigun"), ShopConfig.price("weapons", "katana"), ShopConfig.price("weapons", "brazales")] == [500, 600, 1200, 1500, 1500], "1. Los precios de antes no cambian")
	Progression.new_game()
	check(PRICES.keys().all(func(id: String) -> bool: return Progression.bought("weapons", id)) and Progression.mana() == 0, "3. NUEVA PARTIDA conserva las compras")


func test_ars_poor() -> void:
	await _new_player(399)
	for id: String in NEW:
		shop.select(id)
		await _frames(2)
		await _press("action")
		await _frames(12)
		check("NO TIENES SUFICIENTE MANÁ" in _dialog(), "1. %s: avisa si falta Maná" % id)
		await _press("confirm_no", menu.ui)
	check(Progression.mana() == 399, "1. Sin Maná no cobra ni da nada")


## La compra de accesorios, en Personalizar y con toques.
func test_ars_accessories() -> void:
	var bad := []
	for id: String in AccessoryConfig.LIST:
		if not ShopConfig.ACCESSORIES.has(id) or (ShopConfig.price("accessories", id) == 0) != bool(AccessoryConfig.LIST[id].get("factory", false)):
			bad.append(id)
	check(bad.is_empty() and ShopConfig.ACCESSORIES.size() == AccessoryConfig.LIST.size(), "2. Todos los accesorios tienen precio configurable; el de fábrica es gratis", str(bad))
	await _new_player(400)
	Progression.buy_item("weapons", "echelon")
	Progression.add_mana(200)
	await _open_screen("echelon")
	await _tap("slot_mira")
	await _tap("part_microrrojo")
	check(screen._equip.text.contains("COMPRAR") and screen._equip.text.contains("120"), "2. Un accesorio sin comprar enseña su precio", screen._equip.text)
	await _tap("equip")
	await _frames(12)
	check(not _dialog().is_empty() and screen.rifle.attachments.is_empty() and Progression.mana() == 200, "2. Pide confirmación antes de cobrar")
	await _press("confirm_no", menu.ui)
	check(not Progression.item_owned("accessories", "microrrojo") and Progression.mana() == 200, "2. CANCELAR no compra")
	await _tap("equip")
	await _frames(12)
	await _press("confirm_yes", menu.ui)
	check(Progression.item_owned("accessories", "microrrojo") and Progression.mana() == 80 and screen.rifle.attachments == {"mira": "microrrojo"}, "2. Lo compra, cobra 120 y lo pone")
	check(_saved()["accessories"].get("microrrojo") == 120, "3. La compra queda escrita en el archivo")
	await _tap("equip")
	check(screen.rifle.attachments.is_empty(), "2. Se retira")
	await _tap("equip")
	check(screen.rifle.attachments == {"mira": "microrrojo"} and Progression.mana() == 80, "2. Y se vuelve a poner sin pagar otra vez")
	await _tap("slot_canon")
	await _tap("part_silenciador_pistola")
	await _tap("equip")
	await _frames(12)
	check("NO TIENES SUFICIENTE MANÁ" in _dialog() and not screen.rifle.attachments.has("canon"), "2. Avisa si falta Maná para un accesorio")
	await _press("confirm_no", menu.ui)
	await _go("staccato")
	check(screen.rifle.attachments.is_empty(), "3. Cada arma guarda lo suyo")
	await _tap("slot_mira")
	await _tap("part_microrrojo")
	check(screen._equip.text == "EQUIPAR", "2. Comprado para una, vale en las demás que lo admiten", screen._equip.text)
	Progression.new_game()
	check(Progression.item_owned("accessories", "microrrojo"), "3. NUEVA PARTIDA conserva los accesorios")


func test_ars_old() -> void:
	Settings.reset_all()
	Settings.values["progression"] = {"format": 1, "mana": 77, "weapons": {"pistola": 450, "escopeta": 750, "ak47": 0}, "cosmetics": {}, "cosmetics_on": {}}
	Settings.values["rifle_loadouts"] = {"ak47": SET_AK, "m16": SET_M16}
	Settings.values["equipped_weapons"] = ["ak47", "pistola", "escopeta", "katana"]
	Settings.save_settings()
	Settings.load_settings()
	check(Progression.mana() == 77 and Progression.bought("weapons", "pistola") and Progression.bought("weapons", "escopeta") and not Progression.bought("weapons", "usc"), "9. Una partida anterior conserva Maná y armas, y las nuevas quedan por comprar")
	check(SET_AK.values().all(func(a: String) -> bool: return Progression.item_owned("accessories", a)) and not Progression.item_owned("accessories", "microrrojo"), "9. Los accesorios que ya podía usar siguen siendo suyos")
	check(Settings.loadout("ak47") == SET_AK and Settings.loadout("m16") == SET_M16 and Settings.get_value("equipped_weapons") == ["ak47", "pistola", "escopeta", "katana"], "9. Y lo que llevaba puesto")


## Una pieza de cada hueco: la última que admite.
func _full(gun: String) -> Dictionary:
	var out := {}
	for s: String in RifleConfig.SLOTS:
		var o := AccessoryConfig.options(gun, s)
		if not o.is_empty():
			out[s] = o[-1]
	return out


func test_ars_restart() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(20000)
	for id: String in PRICES:
		Progression.buy_item("weapons", id)
		Settings.set_loadout(id, _full(id))
	for id: String in ShopConfig.ACCESSORIES:
		Progression.buy_item("accessories", id)
	Settings.set_value("equipped_weapons", ["scar", "recortada", "staccato", "ksg"])
	Settings.save_settings()
	OS.set_environment("PHASE", "arsenal_restart")
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "res://tests/arsenal_test.tscn"], out, true)
	OS.set_environment("PHASE", "")
	for l in (out[0] as String).split("\n"):
		if l.begins_with("OK ") or l.begins_with("FALLO"):
			print("   (otro proceso) ", l)
	check(code == 0, "3. Al cerrar y abrir el juego siguen las compras y las configuraciones", "código %d" % code)


func _after_arsenal_restart() -> void:
	check(PRICES.keys().all(func(id: String) -> bool: return Progression.bought("weapons", id) and Settings.loadout(id) == _full(id)), "Todas las armas, compradas y con su configuración")
	check(ShopConfig.ACCESSORIES.keys().all(func(id: String) -> bool: return Progression.item_owned("accessories", id)), "Los accesorios siguen comprados")
	await _start_game()
	var bad := ctrl.weapons.filter(func(w: Weapon) -> bool: return (w as Rifle).attachments != _full(w.id))
	check(ctrl.weapons.size() == 4 and ["scar", "recortada", "staccato", "ksg"].all(func(id: String) -> bool: return ctrl.weapons.any(func(w: Weapon) -> bool: return w.id == id)) and bad.is_empty(), "La partida entra con las cuatro equipadas y sus accesorios")


# ------------------------------------------------------------------ fichas y modelos

func test_ars_numbers() -> void:
	for id: String in WANTED:
		var w := WeaponRegistry.create(id) as Rifle
		var want: Array = WANTED[id]
		check(is_equal_approx(w.stat("damage") * maxf(1.0, RifleConfig.value(id, "pellets")), want[0]) and (want[1] == 0.0 or w.fire_rate == want[1]) and w.mag_size == want[2] and w.slot == want[3], "4. %s: daño %s, %s/s, %d y %s" % [id, want[0], w.fire_rate, w.mag_size, w.slot])


func test_ars_models() -> void:
	var tris := {}
	for id: String in NEW:
		var w := await _equip([id])
		var n := 0
		for m: MeshInstance3D in w.model.body.find_children("*", "MeshInstance3D", true, false):
			if m.mesh:
				n += m.mesh.get_faces().size() / 3
		tris[id] = n
		var mat := (w.model.parts["cajon"] as MeshInstance3D).material_override as BaseMaterial3D
		check(n > 3000 and n < 12000 and mat != null and mat.albedo_texture != null and w.shape.size() > 12, "6. %s: modelo propio con textura (%d triángulos)" % [id, n])
	print("MEDIDA triángulos: ", tris)


func _boxes(n: MeshInstance3D, body: Node3D) -> AABB:
	return body.global_transform.affine_inverse() * n.global_transform * n.get_aabb()


func test_ars_mount() -> void:
	for gun: String in WANTED:
		var w := await _equip([gun])
		var bad := []
		var slots := 0
		for s: String in RifleConfig.SLOTS:
			var opts := AccessoryConfig.options(gun, s)
			slots += int(not opts.is_empty())
			for id: String in opts:
				if not w.attach(id):
					bad.append(id + " no entra")
				await _frames(1)
				var added := w.model._added.filter(func(n: Node) -> bool: return n is MeshInstance3D)
				if AccessoryConfig.LIST[id].get("factory", false):
					if not added.is_empty():
						bad.append(id + " no es el de fábrica")
				elif added.is_empty() or (added[0] as MeshInstance3D).mesh == null or (added[0] as MeshInstance3D).material_override == null:
					bad.append(id + " sin modelo")
				else:
					var box := _boxes(added[0], w.model.body)
					if not w.model.parts.values().any(func(p: MeshInstance3D) -> bool: return p.mesh != null and _boxes(p, w.model.body).intersects(box)):
						bad.append(id + " flota")
				w.detach_all()
				await _frames(1)
				if not w.model._added.is_empty() or w.model.parts.values().any(func(p: MeshInstance3D) -> bool: return p.mesh == null):
					bad.append(id + " deja el arma cambiada")
		for id: String in AccessoryConfig.LIST:
			if not AccessoryConfig.fits(id, gun) and w.attach(id):
				bad.append(id + " entra sin ser compatible")
		check(bad.is_empty() and slots >= 2, "2. %s: sus accesorios se montan tocando el arma, se quitan del todo y rechaza los demás (%d huecos)" % [gun, slots], str(bad))


## Todas las combinaciones de cada arma: valores válidos, y ninguna pieza mejor en todo.
func test_ars_combos() -> void:
	var less := ["spread", "spread_shot", "spread_max", "hip_spread", "recoil_up", "recoil_side", "reload", "reload_empty", "shell_time", "flash", "kick", "push", "aim_time", "volume"]
	var total := 0
	for gun: String in WANTED:
		var w := WeaponRegistry.create(gun) as Rifle
		var mode: String = w.modes[-1]
		var base := _numbers(w)
		var keys := RifleStatText.DEFS.keys().filter(func(k: String) -> bool: return RifleConfig.uses(gun, k))
		var sets := [{}]
		for s: String in RifleConfig.SLOTS:
			var more := []
			for set_now: Dictionary in sets:
				more.append(set_now)
				for id: String in AccessoryConfig.options(gun, s):
					var x := set_now.duplicate()
					x[s] = id
					more.append(x)
			sets = more
		var bad := []
		var top := 1.0
		for x: Dictionary in sets:
			for k: String in keys:
				var v := RifleConfig.value(gun, k, mode, x)
				if not is_finite(v) or (k != "volume" and v < 0.0) or (k in ["damage", "fire_rate", "mag_size", "reload", "shell_time", "recoil_up", "move", "zoom"] and v <= 0.0):
					bad.append("%s %s = %s" % [x, k, v])
			top = minf(top, RifleConfig.value(gun, "recoil_up", mode, x) / RifleConfig.value(gun, "recoil_up", mode))
		total += sets.size()
		check(bad.is_empty() and top > 0.3, "2. %s: las %d combinaciones dan valores válidos" % [gun, sets.size()], "%s %.2f" % [bad.slice(0, 3), top])
		w.set_attachments(sets[-1])
		w.detach_all()
		check(_numbers(w) == base, "2. %s: sin accesorios vuelve exactamente a los valores de serie" % gun)
		bad = []
		for s: String in RifleConfig.SLOTS:
			var opts := AccessoryConfig.options(gun, s)
			for a: String in opts:
				for b: String in opts + [""]:
					if a == b or ((AccessoryConfig.LIST[a].get("factory", false) or AccessoryConfig.LIST[a].get("cosmetic", false)) and b == ""):
						continue
					var worse := false
					for k: String in keys:
						var va := RifleConfig.value(gun, k, mode, {s: a})
						var vb := RifleConfig.value(gun, k, mode, {s: b} if b != "" else {})
						worse = worse or (not is_equal_approx(va, vb) and (va > vb) == (k in less))
					if not worse:
						bad.append("%s nunca es peor que %s" % [a, b if b != "" else "la de fábrica"])
		check(bad.is_empty(), "2. %s: ningún accesorio es mejor en todo" % gun, str(bad))
	print("MEDIDA combinaciones comprobadas: ", total)


# ------------------------------------------------------------------ combate

func test_ars_damage() -> void:
	for id: String in WANTED:
		var w := await _equip([id])
		var e := _dummy("condenado", Vector3(0, 0, 3.6))
		await _frames(2)
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		var hp := e.health
		var mag := w.mag
		check(_shoot() == 1 and w.mag == mag - 1, "4. %s: dispara al pulsar y gasta uno" % id)
		await _frames(2)
		check(absf(hp - e.health - WANTED[id][0]) < 0.2, "4. %s: hace %s de daño de cerca" % [id, WANTED[id][0]], "%.1f" % (hp - e.health))
		_free(e)
		# Lejos hace menos: por la caída del daño o porque los perdigones se abren.
		w = await _equip([id])
		e = _dummy("condenado", Vector3(0, 0, -14.0))
		await _frames(2)
		var got := 0.0
		for i in 8:
			w.refill()
			ctrl.cooldown = 0.0
			w.bloom = 0.0
			if w is Escopeta:
				w.pumped = true
			_aim_at(e.global_position + Vector3(0, 0.9, 0))
			hp = e.health
			_shoot()
			await _frames(1)
			got += (hp - e.health) / 8.0
		if id in SHOTGUNS:
			check(got < WANTED[id][0] * 0.6, "4. %s: a 20 m ya pega bastante menos" % id, "%.1f" % got)
		else:
			check(got > WANTED[id][0] * 0.7, "4. %s: a 20 m sigue haciendo su daño" % id, "%.1f" % got)
		_free(e)


func test_ars_rate() -> void:
	for id: String in WANTED:
		var w := await _equip([id])
		var held := "auto" in w.modes
		var times := []
		for i in 100:
			var before := ctrl.shots_fired
			if held:
				if i == 0:
					ctrl.trigger_down()
			else:
				ctrl.trigger_down()
				ctrl.trigger_up()
			await _frames(1)
			if ctrl.shots_fired > before:
				times.append(i)
			if w.mag == 0:
				break
		ctrl.trigger_up()
		var gap := float(times[-1] - times[0]) / maxi(1, times.size() - 1)
		check(times.size() >= 2 and absf(gap - 60.0 / w.fire_rate) < 1.05, "4. %s: %s disparos por segundo" % [id, w.fire_rate], "%.2f pasos entre %d" % [gap, times.size()])
		if not held:
			w = await _equip([id])
			check(await _hold(80) == 1, "4. %s: mantener pulsado no repite" % id)


func test_ars_reload() -> void:
	for id: String in WANTED:
		var w := await _equip([id])
		await _frames(20)
		var each := id in SHOTGUNS and id != "recortada"
		w.mag = 1
		check(ctrl.reload() != false or w.reload_left > 0.0, "5. %s: recarga al pedirlo" % id)
		var want := (w.mag_size - 1) * w.stat("shell_time") if each else w.stat("reload")
		var rest := {}
		for p: String in w.model.parts:
			rest[p] = (w.model.parts[p] as Node3D).transform
		var hand := 0.0
		var moved := {}
		var steps := []
		var t := 0
		while w.reload_left > 0.0 and t < 900:
			await _frames(1)
			t += 1
			hand = maxf(hand, w.model.left_hand.origin.distance_to((w.model._poses[0] as Transform3D).origin))
			for p: String in rest:
				var n := w.model.parts[p] as Node3D
				if not n.visible or not n.transform.is_equal_approx(rest[p]):
					moved[p] = true
			if steps.is_empty() or steps[-1] != w.mag:
				steps.append(w.mag)
		check(w.mag == w.mag_size and absf(t / 60.0 - want) < 0.06, "5. %s: queda llena en %.2f s" % [id, want], "%d en %.2f s" % [w.mag, t / 60.0])
		check(hand > 0.1 and not moved.is_empty(), "6. %s: la recarga mueve la mano y las piezas" % id, "%.2f %s" % [hand, moved.keys()])
		if each:
			check(steps.size() == w.mag_size, "5. %s: cartucho a cartucho" % id, str(steps))
		await _frames(30)
		var out := w.model.parts.keys().filter(func(p: String) -> bool: return p != "cartucho" and not (w.model.parts[p] as Node3D).transform.is_equal_approx(rest[p]))
		check(out.is_empty(), "6. %s: al acabar todo vuelve a su sitio" % id, str(out))
		# Vacía: recarga sola.
		w = await _equip([id])
		w.mag = 1
		_shoot()
		t = 0
		while (w.mag < w.mag_size or w.reload_left > 0.0) and t < 900:
			await _frames(1)
			t += 1
		check(w.mag == w.mag_size, "5. %s: vacía, recarga sola" % id, "%.2f s" % (t / 60.0))


func test_ars_effects() -> void:
	for id: String in NEW:
		var w := await _equip([id])
		await _frames(40)
		check(Sfx._streams.get(w.sound) != null and w.sound == id + "_shot", "6. %s: sonido propio de disparo" % id, w.sound)
		if AccessoryConfig.LIST.keys().any(func(a: String) -> bool: return AccessoryConfig.fits(a, id) and AccessoryConfig.LIST[a].get("effects", {}).get("sound", "") != ""):
			w.attach("silenciador" if AccessoryConfig.fits("silenciador", id) else "silenciador_pistola")
			check(w.sound == id + "_shot_sil" and Sfx._streams.get(w.sound) != null and w.sound_volume < 0.0, "6. %s: con silenciador suena más bajo" % id, w.sound)
			w.detach_all()
			await _frames(3)
		var pose := w.model.body.transform
		var bolt := (w.model.parts["cierre"] as Node3D).position if w.model.parts.has("cierre") else Vector3.ZERO
		var shells := w.casings.ejected
		var pitch := player.pitch
		_shoot()
		var flash := w.model._flash.visible
		var kick := 0.0
		var travel := 0.0
		var climb := 0.0
		for i in 55:
			await _frames(1)
			kick = maxf(kick, w.model.body.transform.origin.distance_to(pose.origin))
			climb = maxf(climb, player.pitch - pitch)
			if w.model.parts.has("cierre"):
				travel = maxf(travel, (w.model.parts["cierre"] as Node3D).position.distance_to(bolt))
		check(flash and not w.model._flash.visible and kick > 0.008 and climb > 0.003, "6. %s: fogonazo, golpe del arma y subida de la mira" % id, "%s %.3f %.3f" % [flash, kick, climb])
		if id != "recortada":
			check(travel > 0.02 and w.casings.ejected == shells + 1, "6. %s: se mueve el cierre y salta el casquillo" % id, "%.3f %d" % [travel, w.casings.ejected - shells])
		else:
			ctrl.reload()
			await _frames(int(w.stat("reload") * 60) + 10)
			check(w.casings.ejected > shells, "6. recortada: al abrirla saltan los cartuchos gastados")
		check(Gore.PROFILES.has(id) and Wounds.PROFILES.has(id) and Dismember.PROFILES.has(id), "4. %s: sangre y heridas propias" % id)
	var names := ["subfusil_mag_out", "subfusil_mag_in", "subfusil_bolt", "batalla_mag_out", "batalla_mag_in", "batalla_bolt", "recortada_open", "recortada_shells", "recortada_close"]
	check(names.all(func(n: String) -> bool: return Sfx._streams.get(n) != null), "6. Sonidos de recarga cargados")


func test_ars_sights() -> void:
	for gun: String in WANTED:
		for id: String in AccessoryConfig.options(gun, "mira"):
			var w := await _equip([gun])
			w.attach(id)
			await _frames(4)
			var hip := w.spread_now()
			ctrl.trigger_down()
			for i in 100:
				await _frames(1)
				if w.aim >= 1.0:
					break
			w._raised = 1.0
			await _frames(30)
			var lens := player.camera.global_transform.affine_inverse() * w.model._lens.global_position
			check(w.aim == 1.0 and lens.z < 0.0 and Vector2(lens.x, lens.y).length() / -lens.z < 0.06, "2. %s con %s: el arma sube y la retícula queda en el centro" % [gun, id], "%s %s" % [w.aim, lens])
			ctrl.trigger_up()
			w.bloom = 0.0
			if not gun in SHOTGUNS and not AccessoryConfig.LIST[id].get("cosmetic", false):
				check(w.spread_now() < hip, "2. %s con %s: en el ojo es más precisa" % [gun, id])
			w._raised = 0.0


## La Smile: se ve la carita, no cambia ni un número y apuntar por ella es como apuntar sin mira.
func test_ars_smile() -> void:
	var fits := 0
	for gun: String in RifleConfig.RIFLES:
		if not AccessoryConfig.fits("smile", gun):
			continue
		fits += 1
		var w := await _equip([gun])
		var before := [_numbers(w), w.fire_rate, w.mag_size, w.move_mult, w.sound, w.spread_now()]
		ctrl.aiming = true
		await _frames(30)
		before.append_array([w.zoom, w.move_mult, w.spread_now()])
		ctrl.aiming = false
		await _frames(30)
		w.attach("smile")
		await _frames(2)
		var after := [_numbers(w), w.fire_rate, w.mag_size, w.move_mult, w.sound, w.spread_now()]
		ctrl.aiming = true
		await _frames(30)
		after.append_array([w.zoom, w.move_mult, w.spread_now()])
		check(w.aim == 1.0 and w.model._lens.material_override == RifleModel.lens_material(4) and w.model._lens.is_visible_in_tree(), "Smile en %s: al apuntar se ve la carita" % gun)
		check(after == before, "Smile en %s: no cambia ningún valor, tampoco apuntando" % gun, "%s | %s" % [before, after])
		ctrl.aiming = false
		await _frames(2)
		w.detach_all()
		check(w.model._lens == null and not w.sighted, "Smile en %s: se quita" % gun)
	check(fits == 12, "Smile: vale en todas las que admiten mira", str(fits))


## Inspección de la Vector: el segundo toque en su rectángulo; no estorba a nada.
func test_ars_inspect() -> void:
	var w := await _equip(["vector", "mp7"])
	await _frames(40)
	var m := w.model as VectorModel
	var slots: WeaponSlots = main.hud.slots
	var tap := func(i: int) -> void:
		main.hud.router.handle_touch(6, slots.rect(i).get_center(), true)
		main.hud.router.handle_touch(6, slots.rect(i).get_center(), false)
	tap.call(0)
	var turn := 0.0
	var pull := 0.0
	var hand := 0.0
	var bolt := (m.parts["cierre"] as Node3D).position
	var t := 0
	while m.inspecting() and t < 400:
		await _frames(1)
		t += 1
		turn = maxf(turn, m.hand_turn.length())
		pull = maxf(pull, (m.parts["palanca"] as Node3D).position.distance_to(m._home["palanca"]))
		hand = maxf(hand, m.left_hand.origin.distance_to((m._poses[0] as Transform3D).origin))
	check(absf(t / 60.0 - VectorModel.INSPECT_TIME) < 0.1 and turn > 0.8 and pull > 0.02 and hand > 0.05, "Vector: se inspecciona por los dos lados y monta la palanca", "%.2f s %.2f %.3f %.2f" % [t / 60.0, turn, pull, hand])
	await _frames(20)
	check(m.hand_turn == Vector3.ZERO and (m.parts["palanca"] as Node3D).position.is_equal_approx(m._home["palanca"]) and (m.parts["cierre"] as Node3D).position.is_equal_approx(bolt) and w.mag == w.mag_size, "Vector: al acabar todo queda en su sitio, sin gastar balas")
	tap.call(0)
	await _frames(30)
	check(m.inspecting() and _shoot() == 1 and not m.inspecting(), "Vector: disparar corta la inspección al instante")
	await _frames(20)
	tap.call(0)
	await _frames(20)
	ctrl.reload()
	await _frames(3)
	check(not m.inspecting() and w.reload_left > 0.0, "Vector: recargar también")
	await _frames(120)
	tap.call(0)
	await _frames(20)
	ctrl.aiming = true
	await _frames(20)
	check(not m.inspecting() and w.aim == 1.0, "Vector: apuntar también")
	ctrl.aiming = false
	await _frames(20)
	tap.call(0)
	await _frames(20)
	tap.call(1)
	await _frames(30)
	check(ctrl.current == 1, "Vector: cambiar de arma también")
	tap.call(1)
	await _frames(3)
	check(ctrl.current == 1, "Un toque en la que ya se lleva no cambia nada en las demás")
	tap.call(0)
	await _frames(40)
	check(not (w.model as VectorModel).inspecting() and _shoot() == 1, "Vector: al volver a sacarla está lista")


func test_ars_laser() -> void:
	for gun: String in WANTED:
		for id: String in ["laser", "laser_pistola"]:
			if not AccessoryConfig.fits(id, gun):
				continue
			var w := await _equip([gun])
			w.attach(id)
			_aim_at(Vector3(0, 0.0, -2))
			await _frames(4)
			var dot := LaserDot.of(ctrl)
			var seen := dot.visible and absf(dot.global_position.y) < 0.1
			w.detach_all()
			await _frames(3)
			check(seen and not dot.visible, "2. %s: el láser marca donde apunta y se apaga al quitarlo" % gun, str(dot.global_position))


func test_ars_enemies() -> void:
	for kind: String in ["condenado", "desgarrador", "verdugo", "ejecutor", "calavera", "loupoli", "depredador", "juggernaut", "ninja"]:
		var alive := []
		for id: String in NEW:
			var w := await _equip([id])
			var e := _dummy(kind, Vector3(0, 0, 2), 200.0)
			await _frames(2)
			var body: Node3D = e.find_children("*", "CollisionShape3D", true, false)[0]
			for i in 60:
				if not is_instance_valid(e) or not e.alive or e.health <= 1.0:
					break
				_aim_at(body.global_position)
				w.refill()
				ctrl.cooldown = 0.0
				if w is Escopeta:
					w.pumped = true
				_shoot()
				await _frames(1)
			if is_instance_valid(e) and e.alive and e.health > 1.0:
				alive.append("%s %.0f" % [id, e.health])
			_free(e)
			await _frames(1)
		check(alive.is_empty(), "7. Campaña: las once vencen a " + kind, str(alive))


func test_ars_movement() -> void:
	for id: String in NEW:
		await _equip([id])
		check(not main.hud.special_button.shown() or id in ["hk416", "scar"], "8. %s: controles de siempre" % id)
		player.move_input = Vector2(0, 1)
		await _frames(10)
		player.request_jump()
		await _frames(12)
		var jumped := not player.is_on_floor()
		var shots := _shoot()
		await _frames(50)
		player.stamina = Player.STAMINA_MAX
		var slid := player.start_slide()
		await _frames(20)
		player.stop_slide()
		player.stamina = Player.STAMINA_MAX
		var dodged := player.dodge(1)
		player.move_input = Vector2.ZERO
		await _frames(20)
		check(jumped and slid and dodged and shots == 1, "8. %s: corre, salta y dispara, se desliza y esquiva" % id, "%s %s %s %d" % [jumped, slid, dodged, shots])


func test_ars_switching() -> void:
	var w := await _equip(["hk416", "ksg", "recortada", "staccato"])
	w.attach("silenciador")
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 80:
		ctrl.select(i % 4)
		await _frames(2)
		_shoot()
	ctrl.select(0)
	await _frames(60)
	check(w.attachments == {"canon": "silenciador"} and Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 20, "6. Cambiar y disparar 80 veces no acumula nada", "%d > %d" % [nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	w = await _equip(["m4", "scar"])
	w.mag = 2
	ctrl.reload()
	await _frames(int(w.stat("shell_time") * 60) + 8)
	ctrl.select(1)
	await _frames(3)
	check(w.mag == 3 and w.reload_left <= 0.0 and _shoot() == 1, "5. Cambiar de arma corta la recarga y conserva los cartuchos metidos", str(w.mag))


func test_ars_performance() -> void:
	var cost := {}
	var load_ms := {}
	for id: String in NEW:
		var t0 := Time.get_ticks_usec()
		var w := await _equip([id])
		load_ms[id] = (Time.get_ticks_usec() - t0) / 1000
		var e := _dummy("condenado", Vector3(0, 0, 2))
		_aim_at(e.global_position + Vector3(0, 0.9, 0))
		await _frames(10)
		var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var us := 0
		for i in 20:
			w.refill()
			ctrl.cooldown = 0.0
			if w is Escopeta:
				w.pumped = true
			var t := Time.get_ticks_usec()
			ctrl.trigger_down()
			us += Time.get_ticks_usec() - t
			ctrl.trigger_up()
			await _frames(2)
		cost[id] = us / 20
		check(cost[id] < 8000 and Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes + 4, "8. %s: el disparo es barato y no crea nodos" % id, "%d us, %d -> %d" % [cost[id], nodes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		_free(e)
		await _frames(1)
	print("MEDIDA microsegundos por disparo en este equipo: ", cost)
	print("MEDIDA milisegundos hasta tenerla en la mano: ", load_ms)


## El modo Zombis aún no tiene zombis: se comprueba en la visita a la granja que las armas funcionan igual.
func test_ars_farm() -> void:
	main.queue_free()
	await _frames(5)
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	Progression.add_mana(20000)
	for id: String in PRICES:
		Progression.buy_item("weapons", id)
	for group: Array in [NEW.slice(0, 4), NEW.slice(4, 8), NEW.slice(8)]:
		Settings.values["equipped_weapons"] = group
		load("res://scripts/main.gd").level_kind = "zombis"
		await _start_game()
		await _frames(20)
		var got := ctrl.weapons.map(func(w: Weapon) -> String: return w.id)
		check(got.slice(0, group.size()) == group, "7. Granja: se entra con %s" % str(group), str(got))
		for i in group.size():
			ctrl.select(i)
			await _frames(30)
			var w := ctrl.weapons[i] as Rifle
			var mag := w.mag
			var shot := _shoot()
			await _frames(60)
			ctrl.reload()
			await _frames(int(maxf(RifleConfig.value(w.id, "reload"), RifleConfig.value(w.id, "shell_time")) * 60) + 70)
			check(shot == 1 and mag == w.mag_size and w.mag == w.mag_size, "7. Granja: %s dispara y recarga" % w.id, "%d %d/%d" % [shot, w.mag, w.mag_size])
		main.queue_free()
		await _frames(5)
	load("res://scripts/main.gd").level_kind = "test"
