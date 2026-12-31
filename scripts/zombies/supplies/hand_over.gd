class_name HandOver
extends Node3D
## Lanzar un objeto a un compañero, que lo atrapa al vuelo. Solo en las partidas en grupo.
##
## EL ANFITRIÓN decide: comprueba la puntería, que el otro esté en pie, con las manos libres y con sitio. El objeto cambia de
## dueño de una sola vez, al llegar; hasta entonces sigue siendo de quien lo lanza. Así ni se duplica ni se pierde aunque
## alguien caiga, se vaya o se corte la conexión a mitad de camino.
## El vuelo y la mano que lo atrapa los dibuja cada móvil al recibir el aviso, con la misma duración.

## Los objetos que se pueden lanzar. Uno nuevo necesita sitio en FieldKit (carried, room, receive, take_out) y malla en LootMesh.
const ITEMS: Array[String] = ["medkit", "pills", "adrenaline"]

var coop: CoopMatch
var x: Node
var hand: CatchHand
var button: ThrowButton
var target := ""                    # a quién se está apuntando ("" = a nadie)
var blocked := ""                   # por qué no se le puede lanzar ("" = se puede)
var _wait := 0.0
var _look := 0.0
var _pending: Array[Dictionary] = []      # anfitrión: {from, to, item, t}
var _flying: Array[Dictionary] = []       # lo que se ve: {node, from, to, t}


func setup(c: CoopMatch) -> void:
	coop = c
	x = c.x
	name = "hand_over"
	hand = CatchHand.new()
	x.player.camera.add_child(hand)
	hand.setup(x.player)
	x.medkit.others.append(hand.is_working)
	x.refuge.interaction.busy.append(hand.is_working)
	button = ThrowButton.new()
	button.setup(self)
	x.hud.router.add_touch_control(button)
	x.hud.router.controls.erase(button)       # por delante de la zona de cámara
	x.hud.router.controls.push_front(button)
	coop.extra.connect(_on_extra)


func item() -> String:
	return x.medkit.held if x.medkit.held != "" else ITEMS[0]      # con el arma en la mano, el botiquín


func kit_of(uid: String) -> FieldKit:
	return x.kit if uid == coop.net.me else coop.kits.get(uid)


func clear() -> void:
	_pending.clear()
	for f in _flying:
		f["node"].queue_free()
	_flying.clear()
	hand.stop()


# ------------------------------------------------------------------ a quién

func _hands_busy(uid: String) -> bool:
	if uid == coop.net.me:
		return x.medkit.is_working() or x.refuge.hands.is_working() or x.gear.gesture.is_reviving()
	var r: RemotePlayer = coop.remotes[uid]
	return r.healing or r.hammering or r.reviving


func _can_play(uid: String) -> bool:
	return coop.downs.has(uid) and (coop.downs[uid] as PlayerDown).standing() and not (x.rescue and x.rescue.riding(coop.player_of(uid)))


## Lo lejos que pasa la mira del pecho del otro, en metros (INF = no lo tiene a tiro).
func _off_aim(from: String, to: String, slack := 1.0) -> float:
	var eye := coop.player_of(from).camera.global_transform
	var chest := coop.player_of(to).global_position + Vector3(0, 1.1, 0)
	var d := chest - eye.origin
	var along := d.dot(-eye.basis.z)
	if along <= 0.0 or d.length() > SupplyConfig.THROW_RANGE * slack:
		return INF
	var off := (d + eye.basis.z * along).length()
	if off > SupplyConfig.THROW_AIM * slack:
		return INF
	var q := PhysicsRayQueryParameters3D.create(eye.origin, chest, WeaponController.LAYER_WORLD)
	return off if get_world_3d().direct_space_state.intersect_ray(q).is_empty() else INF


func _look_for() -> void:
	target = ""
	blocked = ""
	var me := coop.net.me
	if not coop.playing or coop.missing or not _can_play(me) or _hands_busy(me) or x.kit.carried(item()) <= 0:
		return
	var best := INF
	for uid: String in coop.remotes:
		var off := _off_aim(me, uid) if _can_play(uid) else INF
		if off < best:
			best = off
			target = uid
	if target == "":
		return
	if kit_of(target).room({"id": item()}) <= 0:
		blocked = "LLENO"
	elif _hands_busy(target):
		blocked = "OCUPADO"


func can_throw() -> bool:
	return target != "" and blocked == "" and _wait <= 0.0


## Lo lanza al compañero que se tiene delante.
func throw_it() -> bool:
	_look_for()
	if not can_throw():
		return false
	_wait = SupplyConfig.THROW_TIME + 0.15
	if coop.net.is_host:
		return request(coop.net.me, target, item())
	coop.net.send("lanza", [target, item()])
	return true


# ------------------------------------------------------------------ el anfitrión

func request(from: String, to: String, what: String) -> bool:
	if not what in ITEMS or from == to or not coop.playing or not _can_play(from) or not _can_play(to) or _hands_busy(from) or _hands_busy(to):
		return false
	# A un invitado se le deja algo de margen: lo que se mueven los dos mientras viaja el mensaje.
	if _off_aim(from, to, 1.0 if from == coop.net.me else 1.6) == INF:
		return false
	if _pending.any(func(p: Dictionary) -> bool: return p["from"] == from or p["to"] == to):
		return false
	if kit_of(from).carried(what) <= 0 or kit_of(to).room({"id": what}) <= 0:
		return false
	_pending.append({"from": from, "to": to, "item": what, "t": 0.0})
	coop.tell("lanza", [from, to, what])
	_show(from, to, what)
	return true


func _arrive(p: Dictionary) -> void:
	var ok := _can_play(p["from"]) and _can_play(p["to"]) and FieldKit.hand_over(kit_of(p["from"]), kit_of(p["to"]), p["item"])
	for uid: String in [p["from"], p["to"]]:
		if coop.remotes.has(uid):
			coop._send_kit(uid)
	coop.tell("entrega", [p["from"], p["to"], p["item"], ok])
	_result(p["from"], p["to"], p["item"], ok)


# ------------------------------------------------------------------ lo que se ve

func _on_extra(what: String, v: Array) -> void:
	match what:
		"lanza": _show(v[0], v[1], v[2])
		"entrega": _result(v[0], v[1], v[2], v[3])


func _show(from: String, to: String, what: String) -> void:
	var a := coop.player_of(from)
	var b := coop.player_of(to)
	if a == null or b == null:
		return
	var m := LootMesh.make(what)
	m.scale = Vector3.ONE * CatchHand.ITEM_SCALE
	add_child(m)
	m.global_position = a.camera.global_transform * Vector3(0.22, -0.2, -0.5)
	_flying.append({"node": m, "from": m.global_position, "to": to, "t": 0.0})
	Sfx.play("dodge", 1.25, -4.0 if from == coop.net.me else -10.0)
	if to == coop.net.me:
		hand.start(what)


func _result(from: String, to: String, what: String, ok: bool) -> void:
	if to == coop.net.me:
		if ok:
			x._kit_hud.picked([{"id": what, "type": "", "amount": 1}])
		else:
			hand.drop()
	elif from == coop.net.me:
		x._kit_hud.note("ENTREGADO A %s" % coop.downs[to].title.to_upper() if ok and coop.downs.has(to) else "NO SE HA ENTREGADO: LO CONSERVAS")


func _physics_process(delta: float) -> void:
	_wait -= delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.08
		_look_for()
	if _pending.is_empty():
		return
	for p in _pending.duplicate():
		p["t"] += delta
		if p["t"] >= SupplyConfig.THROW_TIME:
			_pending.erase(p)
			if coop.net.is_host:
				_arrive(p)


func _process(delta: float) -> void:
	if _flying.is_empty():
		return
	for f in _flying.duplicate():
		f["t"] += delta
		var k: float = f["t"] / SupplyConfig.THROW_TIME
		var who := coop.player_of(f["to"])
		var node: Node3D = f["node"]
		if k >= 1.0 or who == null:
			_flying.erase(f)
			node.queue_free()
			continue
		# Va siempre hacia donde está ahora quien lo recibe, así llega aunque corra.
		var end: Vector3 = hand.catch_point() if f["to"] == coop.net.me else who.global_position + who.global_basis * Vector3(-0.15, 1.2, -0.45)
		node.global_position = (f["from"] as Vector3).lerp(end, k) + Vector3.UP * sin(k * PI) * 0.35
		node.rotation = Vector3(-k * TAU, node.rotation.y, 0)
