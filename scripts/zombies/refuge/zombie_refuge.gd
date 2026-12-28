class_name ZombieRefuge
extends Node3D
## El refugio: reúne a los civiles, las barricadas, el botón de interactuar y la derrota, y apunta el estado de los civiles
## en la partida (ZombieMatch). Aquí solo se conectan las piezas: lo que hace cada una está en su archivo.

signal defeat(who: String)

## Habitaciones donde empieza cada civil.
const START := ["salón", "cocina", "dormitorio de abajo", "distribuidor"]

## Civiles con los que empieza la prueba.
static var wanted := RefugeConfig.CIVILIANS.size()

var level: LevelBase
var player: Player
var hud: Hud
var game: ZombieMatch
var civilians: Array[Civilian] = []
var barricades: Array[Barricade] = []
var hands: HammerHands
var interaction: RefugeInteraction
var markers: CivilianMarkers
var defeat_screen: DefeatScreen
var _lost := false


func setup(p_level: LevelBase, p_player: Player, p_hud: Hud) -> void:
	level = p_level
	player = p_player
	hud = p_hud
	hands = HammerHands.new()
	player.camera.add_child(hands)
	hands.setup(player)
	markers = CivilianMarkers.new()
	hud.root.add_child(markers)
	hud.root.move_child(markers, 0)
	markers.setup(self)
	interaction = RefugeInteraction.new()
	interaction.setup(player, hands)
	hud.router.add_touch_control(interaction)
	# Lo primero en recibir el toque: solo existe mientras se ve.
	hud.router.controls.erase(interaction)
	hud.router.controls.push_front(interaction)
	defeat_screen = DefeatScreen.new()
	hud.add_child(defeat_screen)
	defeat_screen.setup(hud.unit())


## Civiles que hay. Cambiarlo empieza de nuevo la partida de pruebas.
func start(count: int) -> void:
	_lost = false
	defeat_screen.visible = false
	hands.stop()
	for b in barricades:
		b.clear()
	count = clampi(count, 0, RefugeConfig.CIVILIANS.size())
	while civilians.size() > count:
		var gone: Civilian = civilians.pop_back()
		gone.remove_from_group("civilians")
		gone.remove_from_group("refuge_interact")
		gone.remove_from_group(Zombie.TARGET_GROUP)
		gone.queue_free()
	while civilians.size() < count:
		var c := Civilian.new()
		c.setup(civilians.size(), start_point(civilians.size()))
		level.add_child(c)
		c.hurt.connect(func(_a: float) -> void: _sync())
		c.died.connect(_on_died.bind(c))
		civilians.append(c)
	for i in civilians.size():
		civilians[i].reset(start_point(i))
		civilians[i].protected = player.invulnerable
	game = ZombieMatch.create(ZombieMaps.current, 1, count)
	_sync()


func start_point(i: int) -> Vector3:
	var rooms: Dictionary = level.get("rooms")
	return rooms.get(START[i], level.player_start)


func protect(on: bool) -> void:
	for c in civilians:
		c.protected = on


## Las barricadas necesitan las puertas y ventanas ya enlazadas con la navegación.
func _physics_process(_delta: float) -> void:
	if barricades.is_empty() and not ZombiePortal.all.is_empty():
		_make_barricades()
	if game and Engine.get_physics_frames() % 15 == 0:
		_sync()


func _make_barricades() -> void:
	for e: Dictionary in level.get("entries"):
		var best: ZombiePortal = null
		for p in ZombiePortal.all:
			if best == null or p.center().distance_squared_to(e["pos"]) < best.center().distance_squared_to(e["pos"]):
				best = p
		if best == null or best.barricade or best.center().distance_to(e["pos"]) > 2.0:
			continue
		var b := Barricade.new()
		level.add_child(b)
		b.setup(best, -(e["normal"] as Vector3))
		barricades.append(b)


func _sync() -> void:
	for i in civilians.size():
		var c := civilians[i]
		game.civilians["civilian%d" % (i + 1)] = {"health": c.health, "alive": c.alive, "hidden": c.hidden}


func dead_count() -> int:
	return civilians.filter(func(c: Civilian) -> bool: return not c.alive).size()


func _on_died(c: Civilian) -> void:
	_sync()
	if _lost or dead_count() < ZombieRules.CIVILIAN_DEATHS_TO_FAIL:
		return
	_lost = true
	hands.stop()
	game.finish("civilian_died")
	defeat.emit(String(c.who["name"]))
	# Un momento para ver qué ha pasado antes de parar el juego.
	await get_tree().create_timer(1.6, false).timeout
	if _lost and is_inside_tree():
		hud.router.set_enabled(false)
		defeat_screen.show_for(String(c.who["name"]))
		get_tree().paused = true
