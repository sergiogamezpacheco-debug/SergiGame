class_name Gear
extends Node
## Lo que el jugador de este móvil lleva y hace con las manos aparte de disparar: inventario médico, soltar y recoger, vendar,
## reanimar y empujar. Lo usan la campaña (main.gd) y el modo Zombis (zombie_explore.gd). En una partida en grupo pide las cosas
## al anfitrión (CoopMatch), que es quien decide; aquí solo se ven.

var x: Node                        # la escena: tiene `pickups` y el nivel
var player: Player
var kit: FieldKit
var medkit: MedkitHands
var gesture: GestureHand
var interaction: RefugeInteraction
var notes: KitHud
var coop: CoopMatch                # null jugando solo
var slots: Array[ItemSlot] = []
var push_button: PushButton
var _push_wait := 0.0
var _look := 0.0
var _near: Array[Node3D] = []


func setup(scene: Node, p: Player, hud: Hud, p_kit: FieldKit, p_interaction: RefugeInteraction, zombies: bool) -> void:
	x = scene
	player = p
	kit = p_kit
	interaction = p_interaction
	name = "gear"
	medkit = MedkitHands.new()
	p.camera.add_child(medkit)
	medkit.setup(p)
	medkit.patient_finder = _patient
	medkit.used.connect(_on_used)
	gesture = GestureHand.new()
	p.camera.add_child(gesture)
	gesture.setup(p)
	gesture.reviving.connect(_on_reviving)
	gesture.revived.connect(_on_revived)
	medkit.others.append_array([interaction.hands.is_working, gesture.is_reviving])
	interaction.busy.append_array([medkit.is_working, gesture.is_reviving])
	interaction.starter = _start
	for id: String in FieldKit.MEDICAL:
		var s := ItemSlot.new()
		s.setup(self, id, slots.size())
		slots.append(s)
		_in_front(hud, s)
	if zombies:
		push_button = PushButton.new()
		push_button.player = p
		push_button.gear = self
		_in_front(hud, push_button)
	notes = KitHud.new()
	hud.root.add_child(notes)
	hud.root.move_child(notes, 0)
	notes.setup(p, kit, medkit)
	notes.gesture = gesture


## El de la campaña: sin munición contada y con su propio botón de interactuar.
static func for_campaign(scene: Node, p: Player, hud: Hud) -> Gear:
	var hands := HammerHands.new()
	p.camera.add_child(hands)
	hands.setup(p)
	var button := RefugeInteraction.new()
	button.setup(p, hands)
	_in_front(hud, button)
	var bag := FieldKit.new()
	bag.setup("player1", p.weapons.weapons, p, false)
	var g := Gear.new()
	scene.add_child(g)
	g.setup(scene, p, hud, bag, button, false)
	return g


## Por delante de la zona de cámara y del joystick flotante.
static func _in_front(hud: Hud, c: TouchControl) -> void:
	hud.router.add_touch_control(c)
	hud.router.controls.erase(c)
	hud.router.controls.push_front(c)


## Partida o nivel desde el principio.
func reset() -> void:
	medkit.stop()
	medkit.stow()
	gesture.stop_revive()
	player.weapons.restore()


## Se le acaban de quitar las manos (sube al helicóptero).
func hands_off() -> void:
	medkit.stop()
	medkit.stow()
	gesture.stop_revive()


func _asks() -> bool:
	return coop != null and not coop.net.is_host


# ------------------------------------------------------------------ recoger y soltar

## Conecta algo del suelo que puede coger este jugador.
func watch(p: MapPickup) -> void:
	p.collected.connect(func(who: Node, got: Array) -> void:
		if who == player:
			on_got(got))


## Lo que se acaba de coger: el aviso y la mano que lo recoge.
func on_got(got: Array) -> void:
	notes.picked(got)
	var id: String = got[0]["id"]
	if not medkit.is_working():
		gesture.play("pick", LootMesh.mesh(id, got[0].get("type", "")) if id != "weapon" else null, 0.42)


## Mantener pulsado un hueco: deja una unidad en el suelo, delante.
func drop_item(id: String) -> bool:
	if kit.carried(id) <= 0 or player.health <= 0.0 or medkit.is_working() or gesture.is_reviving():
		return false
	gesture.play("drop", LootMesh.mesh(id), MedkitHands.SCALES[id])
	Sfx.play("dodge", 0.8, -8.0)
	if _asks():
		coop.net.send("suelta", [id])
	else:
		drop_for(player, kit, id)
	return true


## (Anfitrión o jugando solo.) Resta una unidad y la pone en el suelo: cambia de sitio de una sola vez.
func drop_for(who: Player, from: FieldKit, id: String) -> bool:
	if not FieldKit.MEDICAL.has(id) or not from.spend(id):
		return false
	var fwd := Basis(Vector3.UP, who.yaw) * Vector3.FORWARD
	var space := player.get_world_3d().direct_space_state
	var eye := who.global_position + Vector3(0, 1.0, 0)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + fwd * 1.3, WeaponController.LAYER_WORLD))
	var at := eye + fwd * (1.0 if hit.is_empty() else maxf(eye.distance_to(hit["position"]) - 0.3, 0.0))
	var floor_ := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 30, 0), WeaponController.LAYER_WORLD))
	var p := MapPickup.new()
	p.id = MapPickup.next_id(x.pickups)
	x.level.add_child(p)
	p.setup({"id": id, "amount": 1})
	p.global_position = floor_["position"] if not floor_.is_empty() else who.global_position
	p.fall(at)
	x.pickups.append(p)
	watch(p)
	if coop:
		p.collected.connect(coop._collected)
		coop.share_pickups()
	return true


# ------------------------------------------------------------------ vendar y reanimar

func _start(who: Node3D, option: String) -> bool:
	match option:
		"heal":
			medkit.start("medkit", (who as PlayerDown).player if who is PlayerDown else who)
			return true
		"revive":
			medkit.stow()
			gesture.start_revive(who)
			return true
	return false


## A quién se vendaría ahora: a quien ofrece CURAR el botón de interactuar.
func _patient() -> Node3D:
	interaction.refresh()
	var f := interaction.focus
	if f == null or not interaction.options.any(func(o: Dictionary) -> bool: return o["id"] == "heal"):
		return null
	return (f as PlayerDown).player if f is PlayerDown else f


func _on_used(id: String, patient: Node3D) -> void:
	if _asks():
		coop.net.send("usa_objeto", [id, "" if patient == null else coop.care_id(patient)])
	elif patient:
		care_for(patient)
	if patient:
		notes.note("CURADO: " + (str((patient as Civilian).who["name"]) if patient is Civilian else str((patient as RemotePlayer).title)).to_upper())
	elif id == "adrenaline":
		notes.note("ADRENALINA: %d s SIN CANSARTE" % int(SupplyConfig.ADRENALINE_SECONDS))


## (Anfitrión o jugando solo.) Un botiquín puesto a otro.
func care_for(patient: Node3D) -> void:
	if patient is Civilian:
		(patient as Civilian).heal(SupplyConfig.MEDKIT_HEAL)
	elif coop and patient is Player:
		coop.heal_player(patient)


func _on_reviving(who: Node3D, on: bool) -> void:
	if _asks():
		coop.net.send("reanima", [coop.target_id(who), on])
	elif coop:
		coop.set_helper(who, coop.net.me, on)


func _on_revived(who: Node3D) -> void:
	if _asks():
		coop.net.send("usa", [coop.target_id(who), "revive"])
	else:
		who.call("interact", "revive", player)


# ------------------------------------------------------------------ empujar

func can_push() -> bool:
	return not _near.is_empty() and _push_wait <= 0.0 and player.health > 0.0 and not medkit.is_working() and not gesture.is_reviving() and not interaction.hands.is_working()


## Zombis, civiles y compañeros pegados y delante.
func _look_near() -> void:
	_near.clear()
	var eye := player.global_position
	var fwd := Basis(Vector3.UP, player.yaw) * Vector3.FORWARD
	for g: String in ["zombies", "civilians", "remote_players"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			var d := n.global_position - eye
			if absf(d.y) > 1.6 or Vector2(d.x, d.z).length() > ZombieRules.PUSH_RANGE or Vector3(d.x, 0, d.z).normalized().dot(fwd) < 0.55:
				continue
			if n is Zombie and not (n as Zombie).alive or n is Civilian and (not (n as Civilian).alive or (n as Civilian).riding) or n is Player and (n as Player).health <= 0.0:
				continue
			_near.append(n)


func push() -> bool:
	_look_near()
	if not can_push():
		return false
	_push_wait = ZombieRules.PUSH_WAIT
	gesture.play("push")
	Sfx.play("dodge", 0.9, -2.0)
	for n in _near:
		var dir := n.global_position - player.global_position
		dir = Vector3(dir.x, 0, dir.z).normalized()
		if n is Zombie:
			(n as Zombie).knockback(dir * ZombieRules.PUSH_SPEED, ZombieRules.PUSH_STAGGER)
		elif _asks():
			coop.net.send("empujon", [coop.care_id(n), dir])
		elif coop:
			coop.shove(n, dir)
		elif n is Civilian:
			(n as Civilian).shove(dir)
	return true


func _physics_process(delta: float) -> void:
	_push_wait -= delta
	_look -= delta
	if push_button and _look <= 0.0:
		_look = 0.1
		_look_near()


## Para los demás móviles: qué se está haciendo con las manos.
func extra() -> Dictionary:
	return {"heal": medkit.is_working(), "item": 1 + FieldKit.MEDICAL.keys().find(medkit.using if medkit.is_working() else medkit.held),
		"revive": gesture.is_reviving(), "gesture": gesture.kind in ["pick", "drop", "push"]}
