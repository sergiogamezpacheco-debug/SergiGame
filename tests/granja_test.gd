extends Node
## Pruebas del mapa GRANJA: carga, recorrido andando de toda la casa y la finca, puertas, ventanas, choques
## con suelos, paredes y muebles, límites, y que visitarlo no toca la campaña.
## Ejecutar:  godot --headless --fixed-fps 60 --path . res://tests/granja_test.tscn   (ONLY=rooms,doors... para algunas)

const MainScript := preload("res://scripts/main.gd")
const Explore := preload("res://scripts/zombies/zombie_explore.gd")

var failures := 0
var passed := 0
var game: Node3D
var level: LevelGranja
var player: Player
var last_scene := ""


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
		print("OK    " + name)
	else:
		failures += 1
		print("FALLO " + name + ("  -> " + detail if detail != "" else ""))


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Settings.reset_all()
	Settings.values["tutorial_done"] = true
	MainMenu.scene_changer = func(p: String) -> void: last_scene = p
	CrashReport.previous_unclean = false
	Explore.keyboard_debug = false
	# partidas de otras pruebas: aquí se comprueba que la visita no apunta ninguna
	for end: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(ZombieSave.PATH + end):
			DirAccess.remove_absolute(ZombieSave.PATH + end)
	ZombieSave.reload()
	var file := _campaign_save()
	MainScript.level_kind = "zombis"
	ZombieMaps.current = "granja"
	game = (load("res://zombie_explore.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	level = game.level
	player = game.player
	await _frames(20)
	var only := OS.get_environment("ONLY")
	for t: String in ["load", "rooms", "outside", "doors", "windows", "furniture", "sweep_house", "sweep_farm", "edges", "restart", "budget"]:
		if only == "" or t in only.split(","):
			await call("test_" + t)
	if only == "" or "leave" in only.split(","):
		await test_leave(file)
	print("Pasadas: %d  Fallidas: %d" % [passed, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _campaign_save() -> String:
	Progression.add_mana(321)
	Settings.values["campaign_progress"] = {Campaign.LEVEL_ORDER[0]: {"done": true, "best_time": 80.0}}
	Settings.save_settings()
	return FileAccess.get_md5(Settings.SAVE_PATH)


# ------------------------------------------------------------------ mover al jugador

func _place(p: Vector3) -> void:
	player.move_input = Vector2.ZERO
	player.global_position = p + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	await _frames(4)


func _steer(to: Vector3, push := 1.0) -> void:
	var d := to - player.global_position
	player.yaw = atan2(-d.x, -d.z)
	player.move_input = Vector2(0, push)


func _nav(from: Vector3, to: Vector3) -> PackedVector3Array:
	# Las puertas son enlaces con su propia capa (ZombiePortal): andando se usan todas, y las ventanas no.
	return NavigationServer3D.map_get_path(Enemy.nav_map, from, to, true, ZombiePortal.mask(0.0, 0))


## Va andando hasta `to` por el camino que calcula la navegación. Devuelve "" si llega.
func _walk(to: Vector3) -> String:
	var path := _nav(player.global_position, to)
	if path.is_empty() or path[-1].distance_to(to) > 1.3:
		return "sin camino hasta %s (se queda en %s)" % [to, path[-1] if path.size() else "nada"]
	var last := player.global_position
	var still := 0
	for q in path:
		var time := 0
		while Vector2(q.x - player.global_position.x, q.z - player.global_position.z).length() > 0.25:
			_steer(q, 0.35)   # caminando: a la carrera se pasaría de largo en las esquinas
			await get_tree().physics_frame
			time += 1
			still = still + 1 if player.global_position.distance_to(last) < 0.01 else 0
			last = player.global_position
			if still > 40 or time > 2400:
				player.move_input = Vector2.ZERO
				return "atascado en %s yendo a %s" % [player.global_position, q]
	player.move_input = Vector2.ZERO
	await _frames(6)
	if absf(player.global_position.y - to.y) > 1.0:
		return "acaba a otra altura: %s" % player.global_position
	return ""


# ------------------------------------------------------------------ pruebas

func test_load() -> void:
	check(level.level_id == "granja" and level.title == "GRANJA" and ZombieMaps.create("granja") is LevelGranja, "Carga: el mapa se crea desde la lista del modo")
	check(player.is_on_floor() and player.global_position.distance_to(level.player_start) < 0.5, "Carga: el jugador aparece en el camino, sobre el suelo", str(player.global_position))
	check(player.weapons.weapons.size() > 0 and game.hud.move_stick != null, "Carga: con sus armas y sus controles táctiles")
	check(get_tree().get_nodes_in_group("enemies").is_empty(), "Carga: no hay zombis ni enemigos")
	check(level.rooms.size() == 11, "Casa: tiene once espacios con nombre", str(level.rooms.keys()))
	for bad in level.find_children("*", "CollisionShape3D", true, false):
		var s := (bad as CollisionShape3D).shape
		if s is BoxShape3D and (s as BoxShape3D).size[(s as BoxShape3D).size.min_axis_index()] <= 0.0:
			check(false, "Carga: choques con tamaño válido", str(bad.global_position))
			return
	check(true, "Carga: choques con tamaño válido")


func test_rooms() -> void:
	await _place(level.player_start)
	for id: String in level.rooms:
		var err := await _walk(level.rooms[id])
		check(err == "", "Casa: se llega andando a %s" % id, err)
		if err != "":
			await _place(level.rooms[id])
	var out := await _walk(level.player_start)
	check(out == "", "Casa: se vuelve andando desde arriba hasta el camino", out)


func test_outside() -> void:
	await _place(level.player_start)
	var places := {"granero": Vector3(-38, 0.1, -18.5), "pajar": Vector3(-46, 3.5, -18), "cobertizo": Vector3(35, 0.12, -22), "huerto": Vector3(-5.4, 0, -19),
		"pozo": Vector3(7.5, 0, -12.8), "maizal": Vector3(41.2, 0, 30), "tumbas": Vector3(-19, 0, -6), "prado del helicóptero": level.landing["pos"], "carretera": Vector3(4, 0, 57)}
	for id: String in places:
		var err := await _walk(places[id])
		check(err == "", "Finca: se llega andando a %s" % id, err)
		if err != "":
			await _place(places[id])
	var bad := []
	for p in level.zombie_spawns:
		var path := _nav(p, level.rooms["salón"])
		if path.is_empty() or path[-1].distance_to(level.rooms["salón"]) > 1.0 or path[0].distance_to(p) > 1.2:
			bad.append(p)
	check(bad.is_empty() and level.zombie_spawns.size() >= 8, "Finca: hay camino a la casa desde los %d puntos del borde" % level.zombie_spawns.size(), str(bad))
	var sides := {}
	for p in level.zombie_spawns:
		sides[Vector2(p.x, p.z).snapped(Vector2(57, 57))] = true
	check(sides.size() >= 6, "Finca: esos puntos rodean la casa", str(sides.size()))
	# El claro tiene que estar libre a lo ancho y a lo alto.
	var q := PhysicsShapeQueryParameters3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = level.landing["radius"]
	cyl.height = 25.0
	q.shape = cyl
	q.transform.origin = level.landing["pos"] + Vector3(0, 12.7, 0)
	check(player.get_world_3d().direct_space_state.intersect_shape(q).filter(func(h: Dictionary) -> bool: return h["collider"] != player).is_empty(), "Finca: el prado del helicóptero está despejado")


func test_doors() -> void:
	var doors := level.find_children("*", "FarmDoor", true, false)
	check(doors.size() == 13, "Puertas: %d en la casa y los edificios" % doors.size())
	var bad := []
	for d: FarmDoor in doors:
		for s: float in [1.0, -1.0]:
			d.reset()
			var from := d.to_global(Vector3(0, 0, 5.5 * s))
			from = NavigationServer3D.map_get_closest_point(Enemy.nav_map, d.to_global(Vector3(0, 0, 1.6 * s)))
			await _place(d.to_global(Vector3(0, 40, 0)))   # lejos: la puerta sigue cerrada
			var shut := not d.is_open and _blocked(d)
			await _place(from)
			await _frames(4)
			var opened := d.is_open
			for i in 40:
				_steer(d.to_global(Vector3(0, 0, -1.6 * s)))
				await get_tree().physics_frame
				if d.to_local(player.global_position).z * s < -0.9:
					break
			var crossed: bool = d.to_local(player.global_position).z * s < -0.6
			await _place(d.to_global(Vector3(0, 40, 0)))
			await _frames(3)
			if not (shut and opened and crossed and not d.is_open):
				bad.append("%s lado %d: cerrada %s, abre %s, cruza %s, cierra %s" % [d.global_position, s, shut, opened, crossed, not d.is_open])
	check(bad.is_empty(), "Puertas: cerradas cortan el paso, se abren al acercarse, dejan pasar por los dos lados y se cierran", "\n".join(bad))


## ¿Un rayo a la altura del pecho choca con la puerta o el cristal?
func _blocked(n: Node3D, y := 1.2) -> bool:
	var r := PhysicsRayQueryParameters3D.create(n.to_global(Vector3(0.2, y, 0.7)), n.to_global(Vector3(0.2, y, -0.7)), 1)
	return player.get_world_3d().direct_space_state.intersect_ray(r).get("collider") == n


func test_windows() -> void:
	var wins := level.find_children("*", "FarmWindow", true, false)
	check(wins.size() >= 26, "Ventanas: %d con cristal" % wins.size())
	# De un disparo.
	var w: FarmWindow = wins[0]
	await _place(w.to_global(Vector3(0, -1.05, -4.0)))
	var c := w.to_global(Vector3(0.3, 1.2, 0)) - player.camera.global_position
	player.yaw = atan2(-c.x, -c.z)
	player.pitch = atan2(c.y, Vector2(c.x, c.z).length())
	await _frames(3)
	var solid := _blocked(w)
	var hits := [0]
	var count := func(_t: Object) -> void: hits[0] += 1
	player.weapons.target_hit.connect(count)
	player.weapons.trigger_down()
	await _frames(30)
	player.weapons.trigger_up()
	player.weapons.target_hit.disconnect(count)
	check(solid and w.broken and not _blocked(w) and hits[0] == 0, "Ventanas: el cristal para el paso y se rompe de un disparo", "sólido %s, roto %s, avisos %d" % [solid, w.broken, hits[0]])
	player.pitch = 0.0
	# Saltando a través de cada ventana de la planta baja, hacia dentro.
	var bad := []
	var tried := 0
	for e: FarmWindow in wins:
		if e.global_position.y > 2.0:
			continue
		e.reset()
		tried += 1
		await _place(e.to_global(Vector3(0, -0.75, -3.0)))
		player.global_position.y = maxf(player.global_position.y, 0.1)
		await _frames(6)
		var whole := not e.broken
		player.request_jump()
		for i in 60:
			_steer(e.to_global(Vector3(0, 0, 3)), 0.82)
			await get_tree().physics_frame
			if e.to_local(player.global_position).z > 0.8:
				break
		if not (whole and e.broken and e.to_local(player.global_position).z > 0.5):
			bad.append("%s: entera %s, rota %s, jugador %s" % [e.global_position, whole, e.broken, player.global_position])
	check(bad.is_empty() and tried >= 12, "Ventanas: se entra saltando por las %d de la planta baja" % tried, "\n".join(bad))
	check(level.entries.size() == 15 and level.entries.all(func(e: Dictionary) -> bool: return _entry_is_real(e)), "Accesos: los 15 puntos anotados coinciden con una puerta o ventana")


func _entry_is_real(e: Dictionary) -> bool:
	for n: Node3D in level.find_children("*", "FarmDoor" if e["kind"] == "door" else "FarmWindow", true, false):
		var d := n.global_position - (e["pos"] as Vector3)
		if Vector2(d.x, d.z).length() < 0.5 and absf(d.y) < 1.0:
			return true
	print("      acceso sin hueco: ", e)
	return false


## Nada de muebles en medio de una puerta, y la altura libre de cada cuarto permite saltar.
func test_furniture() -> void:
	var space := player.get_world_3d().direct_space_state
	var bad := []
	for d: FarmDoor in level.find_children("*", "FarmDoor", true, false):
		for z: float in [-1.0, 1.0]:
			var q := PhysicsShapeQueryParameters3D.new()
			var s := BoxShape3D.new()
			s.size = Vector3(1.6, 1.5, 1.2)
			q.shape = s
			q.collision_mask = 1
			q.transform = d.global_transform * Transform3D(Basis(), Vector3(0, 1.3, z))
			if not space.intersect_shape(q).is_empty():
				bad.append(d.to_global(Vector3(0, 0, z)))
	check(bad.is_empty(), "Muebles: ninguno tapa una puerta", str(bad))
	bad.clear()
	for id: String in level.rooms:
		var r := PhysicsRayQueryParameters3D.create(level.rooms[id] + Vector3(0, 0.3, 0), level.rooms[id] + Vector3(0, 6, 0), 1)
		var h := space.intersect_ray(r)
		if h.is_empty() or (h["position"] as Vector3).y - level.rooms[id].y < 2.9:
			bad.append(id)
	check(bad.is_empty(), "Casa: todas las habitaciones tienen techo y altura para saltar", str(bad))


## Desde una rejilla de puntos se corre contra lo que haya en ocho direcciones. Nunca se debe atravesar el
## suelo ni acabar encajado sin poder salir.
func _sweep(points: Array, name: String) -> void:
	var fell := []
	var stuck := []
	for p: Vector3 in points:
		var best := 0.0
		for k in 8:
			var r := await _go_and_back(p, TAU * k / 8.0)
			best = maxf(best, r["far"])
			if r["fell"]:
				fell.append("%s -> %s" % [p, r["end"]])
			if r["back"] < 0.4:
				# El enganche conocido del jugador (ver _grid) exige una alineación exacta: 5 mm a un lado no se repite.
				# Una trampa de verdad del mapa, sí. Se repite desde cuatro puntos y basta que falle uno para contarlo.
				# Se apartan de lado respecto al rumbo: moverse a lo largo de él deja la misma alineación.
				var again := false
				var side := Vector3(cos(TAU * k / 8.0), 0, -sin(TAU * k / 8.0))
				for off: float in [0.005, -0.005, 0.01, -0.01]:
					again = again or (await _go_and_back(p + side * off, TAU * k / 8.0))["back"] < 0.4
				var note := "%s -> %s, rumbo %d, vuelve %.2f" % [p, r["end"], k, r["back"]]
				if again:
					stuck.append(note)
				else:
					print("AVISO enganche del jugador por alineación exacta: ", note)
		if best < 1.0:
			stuck.append("%s sin salida" % p)
	player.move_input = Vector2.ZERO
	check(fell.is_empty(), "%s: nadie atraviesa el suelo (%d puntos, 8 direcciones)" % [name, points.size()], "\n".join(fell.slice(0, 6)))
	check(stuck.is_empty(), "%s: nadie se queda atascado" % name, "\n".join(stuck.slice(0, 8)) + " (%d)" % stuck.size())


## Corre desde p en una dirección y vuelve: hasta dónde llega, si se cae y cuánto consigue volver.
func _go_and_back(p: Vector3, a: float) -> Dictionary:
	await _place(p)
	for i in 14:
		_steer(player.global_position + Vector3(sin(a), 0, cos(a)))
		await get_tree().physics_frame
	var q := player.global_position
	var back := 0.0
	for i in 14:                 # a 12 m/s, lo mismo que 8 fotogramas a 20
		_steer(player.global_position - Vector3(sin(a), 0, cos(a)))
		await get_tree().physics_frame
		back = maxf(back, player.global_position.distance_to(q))
	return {"end": q, "far": Vector2(q.x - p.x, q.z - p.z).length(), "back": back,
		"fell": q.y < p.y - 4.6 or q.y < -0.3 or not is_finite(q.y)}


## Los puntos no caen en números redondos: si el jugador choca con su centro alineado a menos de 0,2 mm con la
## arista de una caja, el motor lo deja clavado (pasa igual en la campaña). Jugando no se da esa alineación.
func _grid(area: Rect2, y: float, step: float) -> Array:
	var out := []
	area.position += Vector2(0.0137, 0.0271)
	var x := area.position.x
	while x <= area.end.x:
		var z := area.position.y
		while z <= area.end.y:
			var p := Vector3(x, y, z)
			var n := NavigationServer3D.map_get_closest_point(Enemy.nav_map, p)
			if Vector2(n.x - x, n.z - z).length() < 0.3 and absf(n.y - y) < 0.7:
				out.append(n)
			z += step
		x += step
	return out


func test_sweep_house() -> void:
	await _sweep(_grid(Rect2(-11, -7, 22, 14), 0.3, 2.0) + _grid(Rect2(-11, -7, 22, 14), 4.0, 2.0), "Casa")


func test_sweep_farm() -> void:
	await _sweep(_grid(Rect2(-60, -60, 120, 120), 0.0, 8.0) + _grid(Rect2(-48, -25, 6, 14), 3.5, 2.0), "Finca")


func test_edges() -> void:
	var bad := []
	for k in 32:
		var a := TAU * k / 32.0
		var d := Vector3(sin(a), 0, cos(a))
		await _place(d * 52.0 + Vector3(0, 0.1, 0))
		for i in 110:
			_steer(player.global_position + d)
			if i % 25 == 10:
				if not player.request_double_jump():
					player.request_jump()
			await get_tree().physics_frame
		var q := player.global_position
		if absf(q.x) > LevelGranja.HALF + 0.5 or absf(q.z) > LevelGranja.HALF + 0.5 or q.y < -0.3:
			bad.append(q)
	check(bad.is_empty(), "Límites: no se sale del mapa ni corriendo y saltando contra el borde", str(bad))


func test_restart() -> void:
	player.move_input = Vector2.ZERO
	var w: FarmWindow = level.find_children("*", "FarmWindow", true, false)[0]
	w.smash()
	player.global_position = Vector3(0, 0.4, 0)
	await _frames(20)
	game.hud.restart_requested.emit()
	await _frames(20)
	check(not w.broken and player.global_position.distance_to(level.player_start) < 1.0, "Reiniciar: cristales enteros y jugador en la entrada")
	player.global_position = Vector3(0, -30, 0)
	await _frames(20)
	check(player.global_position.distance_to(level.player_start) < 1.0, "Caída: si alguien saliera del mundo, vuelve a la entrada")


func test_budget() -> void:
	print("      ", level.stats, " montaje ", level.build_ms, " ms, navegación ", level.nav_ms, " ms")
	check(level.stats["triangulos"] < 220000, "Coste: menos de 220.000 triángulos en todo el mapa", str(level.stats["triangulos"]))
	check(level.stats["mallas"] < 120 and level.stats["materiales"] < RegionMats.MAX_ROWS, "Coste: menos de 120 mallas fijas y un solo material", str(level.stats))


func test_leave(file: String) -> void:
	ZombieSave.reload()
	check(ZombieSave.stats()["games"] == 0 and ZombieSave.last_match() == null, "Visita: no cuenta como partida")
	check(Progression.mana() == 321, "Visita: no da Maná", str(Progression.mana()))
	last_scene = ""
	game.hud.menu_requested.emit()
	await _frames(5)
	check(last_scene == "res://menu.tscn" and MainMenu.open_screen == "zombies", "Salir: la pausa devuelve al menú Zombis", last_scene)
	Settings.save_settings()
	check(FileAccess.get_md5(Settings.SAVE_PATH) == file, "Campaña: su guardado queda igual, byte a byte")
	game.queue_free()
	await _frames(5)
	check(not Enemy.nav_map.is_valid(), "Salir: la navegación del mapa no se queda puesta")
