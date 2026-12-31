class_name CoopMatch
extends Node
## Una partida del modo Zombis entre varios móviles. Todos cargan la misma escena (zombie_explore) y este nodo la mantiene
## igual en todos. Jugando solo no existe.
##
## EL ANFITRIÓN lleva zombis, civiles, casa, cajas, oleadas y quién está abatido. Los demás ven copias («marionetas»).
## CADA UNO lleva su propio movimiento, sus disparos y su vida: así los controles responden al instante.
##   - Disparo de un invitado: ve la sangre al momento y manda el golpe; el anfitrión lo comprueba, lo aplica y avisa a todos.
##   - Golpe de un zombi a un invitado: el anfitrión se lo manda y él contesta con la vida que le queda.
##   - Abrir, coger, tapiar, reanimar o dar una orden: se pide, y solo pasa si al anfitrión le cuadra.
##
## MENSAJES: posiciones 15 veces por segundo sin garantía de llegada; lo demás, seguro y en orden. Todo se puede mandar
## entero (full_state), así que quien vuelve de un corte, o hereda el puesto de anfitrión, sigue donde estaba.

signal ready_to_play
signal finished(result: String, stats: Dictionary)
signal restart_requested
signal connection_lost
signal connection_back
## La sala se ha acabado para este móvil.
signal room_ended(why: String)

const SNAP_EVERY := 1.0 / 15.0
const WORLD_EVERY := 0.15
const STATE_EVERY := 0.5
const LOAD_PATIENCE := 40.0         # segundos que se espera a que carguen todos
# Lo que se le admite a un invitado: más que cualquier arma del juego, pero no cualquier cosa.
const HIT_MAX := 700.0
const HIT_RATE := 3500.0
const HIT_BURST := 7000.0
const HIT_RANGE := 220.0
const REACH_EXTRA := 1.6            # metros de más al comprobar si llega a algo: lo que se mueve mientras viaja el mensaje
const PHASES := ["", "look", "windup", "strike", "recover", "kick", "scale", "break", "bash", "climb"]

var x: Node                         # la escena (zombie_explore)
var net: NetSession
var stats: MatchStats               # la de la escena
var remotes := {}                   # uid -> RemotePlayer
var downs := {}                     # uid -> PlayerDown (también el propio)
var hand_over: HandOver              # lanzar objetos a un compañero
var kits := {}                      # uid -> FieldKit (solo sirve al anfitrión)
var playing := false                # la partida ha empezado en este móvil
var missing := false                # sin conexión ahora mismo
static var rejoining := false       # lo pone el menú al volver a una partida a medias
var fresh := false                  # acaba de entrar en una partida ya empezada: hay que devolverle su munición
var snapshots := 0                  # recibidas (pruebas)
var _hosting := false
var _loaded := {}                   # quién ha terminado de cargar
var _wait := 0.0
var _snap_t := 0.0
var _world_t := 0.0
var _state_t := 0.0
var _ammo_t := 0.0
var _seq := 0
var _last_seq := -1
var _next_id := 1
var _zombies := {}                  # net_id -> Zombie
var _moves := {}                    # net_id -> NetMotion
var _gone := {}                     # net_id -> segundos sin noticias de él
var _ev: Array = []                 # lo que ha pasado desde el último envío
var _dead := {}                     # net_id de los que acaban de morir y aún no se ha avisado
var _hits: Array = []               # golpes propios por mandar (invitado)
var _budget := {}                   # uid -> daño que aún puede hacer
var _heal := {}                     # uid -> [vida que puede recuperar, hasta cuándo (ms)]
var _house_was: Array = []
var _ended := false


func setup(scene: Node) -> void:
	x = scene
	net = NetSession.instance
	stats = x.stats
	name = "coop"
	process_physics_priority = -20
	var me := net.member(net.me)
	downs[net.me] = x.down
	x.down.title = me.get("name", "")
	for m in net.others():
		_add_remote(m)
	net.message.connect(_on_message)
	net.dropped.connect(func(uid: String) -> void: _set_away(uid, true))
	net.returned.connect(func(uid: String) -> void: _set_away(uid, false))
	net.left.connect(_remove)
	net.changed.connect(_on_members)
	net.lost.connect(func() -> void:
		missing = true
		connection_lost.emit())
	net.recovered.connect(func() -> void:
		missing = false
		connection_back.emit()
		if not net.is_host:
			net.send("cargado"))
	net.promoted.connect(_become_host)
	net.ended.connect(func(why: String) -> void: room_ended.emit(why))
	fresh = rejoining
	rejoining = false
	x.player.damaged.connect(func(amount: float, _from: Vector3) -> void:
		if net.is_host:
			stats.add(net.me, "taken", amount))
	x.player.weapons.relay = _my_hit
	Zombie.relay = _touch
	x.refuge.interaction.relay = _ask
	x.refuge.hands.worked.connect(_worked)
	x.squad.member_downed.connect(func(m: PlayerDown) -> void:
		if m == x.down and not net.is_host:
			net.send("caigo"))
	hand_over = HandOver.new()
	add_child(hand_over)
	hand_over.setup(self)
	for w: Node in _windows():
		w.connect("smashed", _on_smashed.bind(w))
	if net.is_host:
		_host_side()
	else:
		_set_puppets(true)


func _exit_tree() -> void:
	Zombie.relay = Callable()
	Zombie.muted = false
	if Dismember.instance:
		Dismember.instance.relay = Callable()


func _add_remote(m: Dictionary) -> void:
	var r := RemotePlayer.new()
	r.setup_remote(m)
	x.add_child(r)
	var uid: String = m["uid"]
	remotes[uid] = r
	r.global_position = start_point(net.slot(uid))
	r.move.push(r.global_position, x.level.player_yaw)
	var d: PlayerDown = x.squad.add(r)
	d.title = m["name"]
	downs[uid] = d
	d.away = not m["online"]
	r.away = d.away
	var kit := FieldKit.new()
	kit.setup(uid, r.weapons.weapons, r)
	kits[uid] = kit
	r.hurt_remote.connect(func(amount: float, from: Vector3) -> void:
		if net.is_host:
			net.send("duele", [amount, from], true, uid))
	r.trust = _trusted_health


## Cada uno sale en su sitio, sin pisarse.
func start_point(slot: int) -> Vector3:
	return x.level.player_start + Vector3([0.0, 1.3, -1.3, 0.0][clampi(slot, 0, 3)], 0, [0.0, 0.0, 0.0, 1.3][clampi(slot, 0, 3)])


func _movables() -> Array:
	return x.level.get("_movables") if "_movables" in x.level else []


func _windows() -> Array:
	return _movables().filter(func(n: Node) -> bool: return n is FarmWindow)


func uid_of(p: Player) -> String:
	return (p as RemotePlayer).uid if p is RemotePlayer else net.me


func player_of(uid: String) -> Player:
	return x.player if uid == net.me else remotes.get(uid)


static func tag(uid: String) -> int:
	return uid.left(8).hex_to_int()


func _by_tag(t: int) -> String:
	for uid: String in downs:
		if tag(uid) == t:
			return uid
	return ""


# ------------------------------------------------------------------ quién lleva la partida

func _set_puppets(on: bool) -> void:
	x.waves.puppet = on
	x.director.puppet = on
	x.supplies.puppet = on
	for c: Civilian in x.refuge.civilians:
		c.puppet = on


func _host_side() -> void:
	if _hosting:
		return
	_hosting = true
	x.refuge.interaction.relay = Callable()
	Zombie.relay = Callable()
	Dismember.instance.relay = func(e: Enemy, limb: String, dir: Vector3, force: float) -> void:
		if e is Zombie:
			_ev.append(["c", (e as Zombie).net_id, limb, dir, force])
	for uid: String in remotes:
		_host_remote(uid)
	x.director.spawned.connect(_on_spawned)
	x.squad.member_downed.connect(func(m: PlayerDown) -> void:
		_ev.append(["abajo", _uid_of_down(m)])
		_drop_revive(_uid_of_down(m)))
	_own_pickups()
	x.squad.member_died.connect(func(m: PlayerDown) -> void: _ev.append(["muerto", _uid_of_down(m)]))
	x.squad.rescued.connect(func(m: PlayerDown, who: Player) -> void:
		stats.add(uid_of(who), "revives", 1)
		_allow_heal(_uid_of_down(m), m.player.health_max * ZombieRules.REVIVE_HEALTH)
		_ev.append(["arriba", _uid_of_down(m)]))
	for uid: String in downs:
		var d: PlayerDown = downs[uid]
		d.respawned.connect(func() -> void:
			_allow_heal(uid, d.player.health_max * ZombieRules.RESPAWN_HEALTH)
			_ev.append(["vuelve", uid, d.player.global_position]))
	x.supplies.took_off.connect(func(spots: Array, angle: float) -> void: _ev.append(["heli", spots, angle]))
	x.supplies.landed.connect(func(c: SupplyCrate, heard: int) -> void: _ev.append(["suelo", c.id, heard]))
	x.supplies.collected.connect(func(_c: SupplyCrate, who: Node, got: Array) -> void: _collected(who, got))
	for c: Civilian in x.refuge.civilians:
		c.died.connect(func() -> void: _ev.append(["civil", c.index]))


func _host_remote(uid: String) -> void:
	var r: RemotePlayer = remotes[uid]
	r.weapons.relay = func(col: Object, res: Dictionary, at: Vector3, fx: String, from: Vector3) -> void: _host_hit(uid, col, res, at, fx, from)
	if not kits[uid] in x.supplies.kits:
		x.supplies.kits.append(kits[uid])


## Lo que hay en el suelo avisa a este móvil, que es el que reparte (también al heredar la partida).
func _own_pickups() -> void:
	for p: MapPickup in _pickups():
		if not p.collected.is_connected(_collected):
			p.collected.connect(_collected)
			if p.collected.get_connections().size() == 1:
				x.gear.watch(p)


func _uid_of_down(m: PlayerDown) -> String:
	for uid: String in downs:
		if downs[uid] == m:
			return uid
	return ""


## Este móvil hereda la partida: sus copias empiezan a decidir por su cuenta desde donde estaban.
func _become_host() -> void:
	missing = false
	_set_puppets(false)
	_hits.clear()
	for id: int in _zombies.keys():
		var z: Variant = _zombies[id]
		if is_instance_valid(z) and (z as Zombie).alive:
			(z as Zombie).player = x.player
			(z as Zombie).take_over()
			_watch(z)
		_next_id = maxi(_next_id, id + 1)
	_moves.clear()
	_gone.clear()
	for c: Civilian in x.refuge.civilians:
		c.take_over()
	x.waves.take_over()
	x.supplies.take_over()
	_host_side()
	for m in net.others():
		_set_away(m["uid"], not m["online"])
	_on_members()
	connection_back.emit()
	x.squad.recheck()


func _on_members() -> void:
	# Quien ya no está en la sala (el anfitrión que se fue, por ejemplo) sale de la partida.
	for uid: String in remotes.keys():
		if net.member(uid).is_empty():
			_remove(uid)
		elif not net.is_host:
			_set_away(uid, not net.member(uid)["online"])


func _remove(uid: String) -> void:
	if not remotes.has(uid):
		return
	var r: RemotePlayer = remotes[uid]
	var d: PlayerDown = downs[uid]
	_drop_work(uid)
	if x.rescue:
		x.rescue.forget(uid)
	remotes.erase(uid)
	downs.erase(uid)
	x.supplies.kits.erase(kits.get(uid))
	kits.erase(uid)
	r.queue_free()
	x.squad.remove(d)
	for c: Civilian in x.refuge.civilians:
		if c.leader == r and net.is_host and not (x.rescue and x.rescue.stage == Rescue.BOARD):   # en el rescate, siguen a otro
			c.give_order("stay", null)


func _set_away(uid: String, on: bool) -> void:
	if not remotes.has(uid):
		return
	var r: RemotePlayer = remotes[uid]
	if r.away == on:
		return
	r.away = on
	if on:
		r.remote_weapons.hold(false)
		r.remove_from_group("player")
		r.collision_layer = 0
		_drop_work(uid)
		for c: Civilian in x.refuge.civilians:
			if c.leader == r and net.is_host and not (x.rescue and x.rescue.stage == Rescue.BOARD):   # en el rescate, siguen a otro
				c.give_order("stay", null)
	elif not (downs[uid] as PlayerDown).dead:
		r.add_to_group("player")
		r.collision_layer = 0 if r.riding else WeaponController.LAYER_PLAYER
	x.squad.set_away(downs[uid], on)


## Deja de clavar lo que estuviera clavando.
func _drop_work(uid: String) -> void:
	_drop_revive(uid)
	for b: Barricade in x.refuge.barricades:
		if b.helpers.has(uid):
			b.set_helper(uid, false)


## Deja de dar la mano a quien estuviera reanimando.
func _drop_revive(uid: String) -> void:
	if not net.is_host:
		return
	for u: String in downs:
		if (downs[u] as PlayerDown).helpers.has(uid):
			set_helper(downs[u], uid, false)


## (Anfitrión.) Alguien empieza o deja de reanimar. Mientras dure, al abatido no se le acaba el tiempo.
func set_helper(d: PlayerDown, uid: String, on: bool) -> void:
	if on:
		if not d.down or d.player == player_of(uid):
			return
		d.helpers[uid] = Time.get_ticks_msec()
	elif not d.helpers.erase(uid):
		return
	tell("ayuda", [_uid_of_down(d), uid, on])


# ------------------------------------------------------------------ objetos médicos y empujones

## Nombre de alguien a quien se puede vendar o empujar.
func care_id(n: Node) -> String:
	return "j" + uid_of(n) if n is Player else target_id(n)


func _care_of(id: String) -> Node3D:
	var n := target_of(id)
	if n is PlayerDown:
		return (n as PlayerDown).player
	return n if n is Civilian else null


## (Anfitrión.) Vida que un compañero le ha dado a un jugador.
func heal_player(p: Player) -> void:
	if p == x.player:
		p.heal(SupplyConfig.MEDKIT_HEAL)
		x.gear.notes.note("UN COMPAÑERO TE HA CURADO")
	else:
		var uid := uid_of(p)
		_allow_heal(uid, SupplyConfig.MEDKIT_HEAL)
		net.send("cura", [SupplyConfig.MEDKIT_HEAL], true, uid)


## (Anfitrión.) Un invitado ha terminado de usar un objeto. Si no cuadra, no se gasta y se le devuelve.
func _guest_item(uid: String, r: RemotePlayer, id: String, to: String) -> void:
	var kit: FieldKit = kits[uid]
	if (downs[uid] as PlayerDown).standing() and FieldKit.MEDICAL.has(id):
		if to == "":
			if kit.spend(id) and id != "adrenaline":
				_allow_heal(uid, SupplyConfig.MEDKIT_HEAL if id == "medkit" else SupplyConfig.PILL_HEAL)
		elif id == "medkit":
			var who := _care_of(to)
			if who and who != r and MedkitHands.needs_care(who) and who.global_position.distance_to(r.global_position) < SupplyConfig.HEAL_RANGE + 0.8 + REACH_EXTRA and kit.spend(id):
				x.gear.care_for(who)
	_send_kit(uid)


## (Anfitrión.) Un empujón a un civil o a un compañero.
func shove(n: Node3D, dir: Vector3) -> void:
	if n is Civilian:
		(n as Civilian).shove(dir)
	elif n is RemotePlayer:
		net.send("empujon", [dir], true, uid_of(n))
	elif n == x.player:
		_shoved(dir)


func _shoved(dir: Vector3) -> void:
	if (x.down as PlayerDown).standing() and not (x.rescue and x.rescue.riding(x.player)):
		x.player.lunge(dir, ZombieRules.PUSH_SPEED, 0.15)


## (Anfitrión.) Lo que hay en el suelo, ahora mismo y no con el próximo repaso.
func share_pickups() -> void:
	net.send("cosas", [_pickups().map(func(p: MapPickup) -> Dictionary: return p.state())])


func _my_ammo() -> Dictionary:
	var ammo := {}
	for w: Weapon in x.kit.weapons:
		if w.is_limited():
			ammo[w.id] = [w.mag, FieldKit.spare(w)]
	return ammo


## Las dos armas de cada uno, por si ha cambiado alguna.
func _arms_of(uid: String) -> Array:
	var c := player_of(uid).weapons
	return range(c.count()).map(func(i: int) -> Dictionary: return c.pack_of(i))


## Pone un arma en la ranura de un jugador, si no la llevaba ya.
func _give_weapon(uid: String, slot: int, state: Variant) -> void:
	var p := player_of(uid)
	if p == null or not state is Dictionary or slot < 0 or slot >= p.weapons.count() or p.weapons.weapons[slot].id == str(state.get("id", "")):
		return
	var w := WeaponRegistry.unpack(state, true)
	if w == null:
		return
	if uid == net.me and p.weapons.item:
		p.weapons.item.call("stow")
	p.weapons.swap(slot, w)


# ------------------------------------------------------------------ empezar

## Este móvil ha terminado de cargar.
func loaded() -> void:
	_loaded[net.me] = true
	_wait = 0.0
	if not net.is_host:
		net.send("cargado")


## Todos han cargado, o se ha acabado la paciencia: el anfitrión empieza y los demás reciben la partida.
func _check_start(delta: float) -> void:
	if playing or not net.is_host or not _loaded.has(net.me):
		return
	_wait += delta
	var waiting := net.members.any(func(m: Dictionary) -> bool: return m["online"] and not _loaded.has(m["uid"]))
	if waiting and _wait < LOAD_PATIENCE:
		return
	begin()


func begin() -> void:
	hand_over.clear()
	_ended = false
	stats.reset()
	for m in net.members:
		stats.row(m["uid"])["name"] = m["name"]
	for uid: String in kits:
		(kits[uid] as FieldKit).reset()
		_allow_heal(uid, (remotes[uid] as RemotePlayer).health_max)
	_own_pickups()
	playing = true
	_house_was.clear()
	_ev.clear()
	_zombies.clear()
	ready_to_play.emit()
	net.set_patience(NetSession.SILENCE)
	net.send("todo", [full_state()])


## La partida entera, para quien empieza, vuelve o se ha perdido algo.
func full_state(uid := "") -> Dictionary:
	var limbs := {}
	for id: int in _zombies:
		var z: Variant = _zombies[id]
		if is_instance_valid(z) and not (z as Zombie).lost_limbs.is_empty():
			limbs[id] = (z as Zombie).lost_limbs.keys()
	var who := {}
	for u: String in downs:
		var d: PlayerDown = downs[u]
		who[u] = [d.down, d.dead, d.left, d.player.health, _arms_of(u), d.helpers.keys()]
	var out := {"map": ZombieMaps.current, "waves": x.waves.state(), "night": [x.night.dusk, x.night.goal, x.night.spots_on],
		"house": house_state(), "crates": x.supplies.state(), "who": who, "limbs": limbs, "stats": stats.state(),
		"pickups": _pickups().map(func(p: MapPickup) -> Dictionary: return p.state()),
		"rescue": x.rescue.state() if x.rescue else [0],
		"civilians": x.refuge.civilians.map(func(c: Civilian) -> Array: return [c.alive, c.health, c.global_position])}
	if kits.has(uid):
		out["kit"] = (kits[uid] as FieldKit).state()
	return out


func _pickups() -> Array:
	return x.pickups.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Node).is_queued_for_deletion())


func _apply_full(s: Dictionary) -> void:
	if not playing:
		playing = true
		_ended = false
		net.set_patience(NetSession.SILENCE)
		ready_to_play.emit()
	x.waves.apply_state(s["waves"])
	var n: Array = s["night"]
	if absf(x.night.dusk - float(n[0])) > 0.05:
		x.night.jump_to(n[0])
	x.night.goal = n[1]
	x.night.set_spots(n[2])
	_apply_house(s["house"])
	x.supplies.apply_state(s["crates"])
	for p: Variant in x.pickups:
		if is_instance_valid(p):
			(p as Node).queue_free()
	x.pickups.clear()
	for p: Dictionary in s["pickups"]:
		if MapPickup.worth(p):
			x.pickups.append(MapPickup.copy_of(x.level, p))
	for i in mini((s["civilians"] as Array).size(), x.refuge.civilians.size()):
		var c: Civilian = x.refuge.civilians[i]
		if not s["civilians"][i][0]:
			c.net_death()
		else:
			c.health = s["civilians"][i][1]
	stats.apply_state(s["stats"])
	if x.rescue:
		x.rescue.apply_state(s["rescue"])
	for u: String in s["who"]:
		if not downs.has(u):
			continue
		var d: PlayerDown = downs[u]
		var w: Array = s["who"][u]
		if w[1]:
			d._die()
		elif w[0]:
			d.fall()
		elif d.down:
			d.revive()
		elif d.dead:
			d.respawn_at(d.player.global_position)
		d.left = w[2]
		for i in (w[4] as Array).size():
			_give_weapon(u, i, w[4][i])
		d.helpers.clear()
		for h: String in w[5]:
			d.helpers[h] = 0
		if fresh and u == net.me and not w[0] and not w[1]:
			x.player.health = clampf(w[3], 1.0, x.player.health_max)
	_moves.clear()
	for id: int in _zombies.keys():
		if is_instance_valid(_zombies[id]) and (_zombies[id] as Zombie).alive:
			(_zombies[id] as Zombie).queue_free()
			(_zombies[id] as Zombie).remove_from_group("zombies")
	_zombies.clear()
	_gone.clear()
	_last_seq = -1
	_limbs_due = s["limbs"]
	if s.has("kit"):
		_apply_kit(s["kit"], fresh)
	fresh = false


var _limbs_due := {}


## Botiquines y chapas los cuenta el anfitrión. La munición, cada uno; solo se recupera al volver a entrar.
func _apply_kit(k: Dictionary, ammo: bool) -> void:
	x.kit.set_counts(k["counts"])
	if ammo:
		for w: Weapon in x.kit.weapons:
			var a: Variant = k["ammo"].get(w.id)
			if a is Dictionary and w.is_limited():
				w.mag = clampi(int(a["mag"]), 0, w.mag_size)
				if w.stock_max >= 0:
					w.stock = clampi(int(a["spare"]), 0, w.stock_max)
				else:
					w.reserve = clampi(int(a["spare"]), 0, w.reserve_max)
	x.kit.changed.emit()


# ------------------------------------------------------------------ zombis (anfitrión)

func _on_spawned(z: Zombie) -> void:
	z.net_id = _next_id
	_next_id = _next_id % 60000 + 1
	_zombies[z.net_id] = z
	_watch(z)


func _watch(z: Zombie) -> void:
	z.killed.connect(func(_e: Enemy) -> void: _dead[z.net_id] = z.global_position)
	if z.has_signal("exploded"):
		z.connect("exploded", func(at: Vector3) -> void:
			_dead.erase(z.net_id)
			_ev.append(["b", z.net_id, at]))


## Un golpe que ya se ha aplicado aquí, sea de quien sea: los demás tienen que verlo.
func _host_hit(uid: String, col: Object, res: Dictionary, at: Vector3, fx: String, from: Vector3) -> void:
	stats.add(uid, "dealt", res["dealt"])
	if res.get("killed", false):
		stats.add(uid, "kills", 1)
	if not col is Zombie:
		return
	var z := col as Zombie
	_dead.erase(z.net_id)
	var c := z.global_position + Vector3(0, 0.9, 0)
	_ev.append(["g", z.net_id, at if at != Vector3.INF else c, from if from != Vector3.INF else player_of(uid).camera.global_position, fx,
		roundi(res["dealt"]), res.get("crit", false), res.get("killed", false), tag(uid)])


# ------------------------------------------------------------------ golpes (invitado)

func _my_hit(col: Object, res: Dictionary, at: Vector3, fx: String, from: Vector3) -> void:
	if net.is_host:
		_host_hit(net.me, col, res, at, fx, from)
	elif col is Zombie:
		_hits.append([(col as Zombie).net_id, res["dealt"], res.get("crit", false), at, fx, from if from != Vector3.INF else x.player.camera.global_position])


func _touch(z: Zombie, what: String, values: Array) -> void:
	net.send(what, [z.net_id] + values)


func _ask(who: Node, option: String) -> bool:
	if net.is_host:
		return false
	var id := target_id(who)
	if id == "":
		return false
	if who is WeaponPickup:             # la que se suelta va con la munición de ahora mismo
		net.send("municion", [_my_ammo()])
	net.send("usa", [id, option])
	return true


func _worked(what: String, b: Barricade, slot: int, plated: bool) -> void:
	if not net.is_host:
		net.send("tabla", [what, x.refuge.barricades.find(b), slot, plated])
	elif what == "clavado":
		stats.add(net.me, "planks", 1)


func _on_smashed(w: FarmWindow) -> void:
	if not net.is_host:
		net.send("cristal", [_movables().find(w)])


## Nombre de algo con lo que se puede interactuar, igual en todos los móviles.
func target_id(n: Node) -> String:
	if n is Civilian:
		return "c%d" % (n as Civilian).index
	if n is Barricade:
		return "b%d" % x.refuge.barricades.find(n)
	if n is SupplyCrate:
		return "k%d" % (n as SupplyCrate).id
	if n is MapPickup:
		return "p%d" % (n as MapPickup).id
	if n is PlayerDown:
		return "j" + _uid_of_down(n)
	if n is LightSwitch:
		return "l%d" % x.level.switches.find(n)
	if n.has_meta("net_name"):
		return "o" + str(n.get_meta("net_name"))
	return ""


func target_of(id: String) -> Node3D:
	var rest := id.substr(1)
	var i := rest.to_int()
	match id.left(1):
		"c": return x.refuge.civilians[i] if i >= 0 and i < x.refuge.civilians.size() else null
		"b": return x.refuge.barricades[i] if i >= 0 and i < x.refuge.barricades.size() else null
		"k": return x.supplies.find(i)
		"p":
			for p: MapPickup in _pickups():
				if p.id == i:
					return p
		"j": return downs.get(rest)
		"l": return x.level.switches[i] if i >= 0 and i < x.level.switches.size() else null
		"o":
			for n in x.get_tree().get_nodes_in_group("refuge_interact"):
				if str(n.get_meta("net_name", "")) == rest:
					return n
	return null


# ------------------------------------------------------------------ mensajes

func _on_message(from: String, kind: String, args: Array) -> void:
	if net.is_host:
		if remotes.has(from):
			_from_guest(from, kind, args)
	elif _loaded.has(net.me):          # cargando no se atiende nada: al acabar llega la partida entera
		_from_host(kind, args)


static func _is(v: Array, types: Array) -> bool:
	if v.size() < types.size():
		return false
	for i in types.size():
		if typeof(v[i]) != types[i] and not (types[i] == TYPE_FLOAT and v[i] is int):
			return false
		if v[i] is float and not is_finite(v[i]) or v[i] is Vector3 and not (v[i] as Vector3).is_finite():
			return false
	return true


## Nada de lo que llega se da por bueno: ni el tipo, ni la distancia, ni la cantidad.
func _from_guest(uid: String, kind: String, a: Array) -> void:
	var r: RemotePlayer = remotes[uid]
	var d: PlayerDown = downs[uid]
	match kind:
		"yo":
			if _is(a, [TYPE_PACKED_BYTE_ARRAY]) and a[0].size() == RemotePlayer.BYTES:
				var b := StreamPeerBuffer.new()
				b.data_array = a[0]
				RemotePlayer.read(b, r)
				r.set_meta("raw", a[0])
		"golpes":
			if _is(a, [TYPE_ARRAY]) and playing and d.standing():
				for h: Variant in (a[0] as Array).slice(0, 40):
					if h is Array and _is(h, [TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_VECTOR3, TYPE_STRING, TYPE_VECTOR3]):
						_guest_hit(uid, r, h)
		"empuja":
			if _is(a, [TYPE_INT, TYPE_VECTOR3, TYPE_FLOAT]) and d.standing():
				var z := _alive(a[0])
				if z:
					z.knockback((a[1] as Vector3).limit_length(18.0), clampf(a[2], 0.0, 1.5))
		"clava":
			if _is(a, [TYPE_INT, TYPE_FLOAT]) and d.standing():
				var z := _alive(a[0])
				if z:
					z.immobilize(clampf(a[1], 0.0, 1.5))
		"usa":
			if _is(a, [TYPE_STRING, TYPE_STRING]) and playing:
				_guest_uses(uid, r, a[0], a[1])
		"tabla":
			if _is(a, [TYPE_STRING, TYPE_INT, TYPE_INT, TYPE_BOOL]) and playing:
				_guest_boards(uid, r, a)
		"cristal":
			if _is(a, [TYPE_INT]) and a[0] >= 0 and a[0] < _movables().size() and _movables()[a[0]] is FarmWindow:
				(_movables()[a[0]] as FarmWindow).smash()
		"caigo":
			if playing:
				d.fall()
		"usa_objeto":
			if _is(a, [TYPE_STRING, TYPE_STRING]) and playing:
				_guest_item(uid, r, a[0], a[1])
		"suelta":
			if _is(a, [TYPE_STRING]) and playing:
				if d.standing():
					x.gear.drop_for(r, kits[uid], a[0])
				_send_kit(uid)
		"reanima":
			if _is(a, [TYPE_STRING, TYPE_BOOL]) and playing:
				var who := target_of(a[0]) as PlayerDown
				if who and (not a[1] or d.standing() and who.player.global_position.distance_to(r.global_position) < ZombieRules.REVIVE_RANGE + REACH_EXTRA):
					set_helper(who, uid, a[1])
		"empujon":
			if _is(a, [TYPE_STRING, TYPE_VECTOR3]) and playing and d.standing():
				var who := _care_of(a[0])
				if who and who != r and who.global_position.distance_to(r.global_position) < ZombieRules.PUSH_RANGE + REACH_EXTRA:
					shove(who, (a[1] as Vector3).limit_length(1.0))
		"lanza":
			if _is(a, [TYPE_STRING, TYPE_STRING]):
				hand_over.request(uid, a[0], a[1])
		"municion":
			if _is(a, [TYPE_DICTIONARY]):
				_mirror_ammo(kits[uid], a[0])
		"bajar":
			if x.rescue:
				x.rescue.unboard(uid)
		"cargado":
			_loaded[uid] = true
			if playing:
				net.send("todo", [full_state(uid)], true, uid)
				if _ended:
					net.send("fin", [x.refuge.game.result, stats.state()], true, uid)


func _alive(id: int) -> Zombie:
	var z: Variant = _zombies.get(id)
	return z if is_instance_valid(z) and (z as Zombie).alive and not (z as Zombie).is_queued_for_deletion() else null


func _guest_hit(uid: String, r: RemotePlayer, h: Array) -> void:
	var z := _alive(h[0])
	if z == null or z.global_position.distance_to(r.global_position) > HIT_RANGE:
		return
	var dealt := clampf(h[1], 0.0, HIT_MAX)
	var room: float = _budget.get(uid, HIT_BURST)
	dealt = minf(dealt, room)
	if dealt <= 0.0:
		return
	_budget[uid] = room - dealt
	var at: Vector3 = h[3] if h[3] != Vector3.INF and (h[3] as Vector3).distance_to(z.global_position) < 6.0 else z.global_position + Vector3(0, 1.0, 0)
	z.player = r
	var res := z._take(dealt, at, h[2])
	r.weapons._report(z, res, at, str(h[4]).left(16), h[5])
	z.player = x.player


func _guest_uses(uid: String, r: RemotePlayer, id: String, option: String) -> void:
	var n := target_of(id)
	if n == null or not (downs[uid] as PlayerDown).standing():
		return
	var p: Vector3 = n.call("interact_point")
	if Vector2(p.x - r.global_position.x, p.z - r.global_position.z).length() > float(n.call("interact_range")) + REACH_EXTRA or absf(p.y - r.global_position.y) > 4.0:
		return
	if option == "heal":                 # eso va con "usa_objeto", al terminar de vendar
		return
	if option == "revive":
		var since: Variant = (n as PlayerDown).helpers.get(uid) if n is PlayerDown else null
		if since == null or (Time.get_ticks_msec() - int(since)) / 1000.0 * Engine.time_scale < ZombieRules.REVIVE_TIME * 0.85 and not fast:
			return
	if not (n.call("interact_options", r) as Array).any(func(o: Dictionary) -> bool: return o["id"] == option):
		return
	n.call("interact", option, r)


func _guest_boards(uid: String, r: RemotePlayer, a: Array) -> void:
	if a[1] < 0 or a[1] >= x.refuge.barricades.size():
		return
	var b: Barricade = x.refuge.barricades[a[1]]
	match a[0]:
		"empieza":
			b.set_helper(uid, true)
			r.set_meta("board_at", Time.get_ticks_msec())
		"deja": b.set_helper(uid, false)
		"clavado":
			var kit: FieldKit = kits[uid]
			var took := (Time.get_ticks_msec() - int(r.get_meta("board_at", 0))) / 1000.0 * Engine.time_scale
			var near: bool = b.interact_point().distance_to(r.global_position) < RefugeConfig.BOARD_RANGE + 2.6 + REACH_EXTRA
			var legal := b.helpers.has(uid) and near and (took > RefugeConfig.PLACE_TIME * 0.7 or fast) and (downs[uid] as PlayerDown).standing()
			b.set_helper(uid, false)
			var plated: bool = a[3] and kit.plates > 0
			if legal and not b.is_busy() and b.put(a[2], plated) >= 0:
				stats.add(uid, "planks", 1)
				if plated:
					kit.spend_plate()
			_send_kit(uid)
			net.send("casa", [{"b": {a[1]: b.state()}}], true, uid)


var fast := false                    # pruebas a más velocidad que el reloj


func _send_kit(uid: String) -> void:
	var k: FieldKit = kits[uid]
	net.send("equipo", [k.counts()], true, uid)


func _collected(who: Node, got: Array) -> void:
	if not net.is_host or not who is Player:
		return
	var uid := uid_of(who)
	for lot: Dictionary in got:
		if lot["id"] == "weapon":
			tell("arma", [uid, lot["slot"], lot["state"]])
		else:
			stats.add(uid, "loot", int(lot["amount"]))
	if who is RemotePlayer:
		net.send("cogido", [got, (kits[uid] as FieldKit).counts()], true, uid)
	share_pickups.call_deferred()


func _mirror_ammo(kit: FieldKit, all: Dictionary) -> void:
	for w in kit.weapons:
		var a: Variant = all.get(w.id)
		if not a is Array or a.size() < 2 or not a[0] is int or not a[1] is int:
			continue
		var r := player_of(kit.key) as RemotePlayer
		if r:
			r.remote_weapons.ammo[w.id] = [clampi(a[0], 0, maxi(w.mag_size, 0)), clampi(a[1], 0, maxi(FieldKit.spare_max(w), 0))]
		if w.stock_max >= 0:
			w.stock = clampi(a[1], 0, w.stock_max)
		elif w.reserve_max >= 0:
			w.mag = clampi(a[0], 0, w.mag_size)
			w.reserve = clampi(a[1], 0, w.reserve_max)


## La vida que cuenta un invitado. Solo puede subir si ha usado un botiquín, y a cero solo se llega avisando («caigo»).
func _trusted_health(r: RemotePlayer, h: float) -> float:
	if not net.is_host:
		return h
	var uid := r.uid
	h = clampf(h, 1.0, r.health_max)
	if h < r.health:
		if r.health - h > 0.4:
			stats.add(uid, "taken", r.health - h)
		return h
	var free: Array = _heal.get(uid, [0.0, 0])
	if Time.get_ticks_msec() > free[1]:
		return r.health
	var up := minf(h - r.health, free[0])
	free[0] -= up
	return r.health + up


func _allow_heal(uid: String, amount: float) -> void:
	_heal[uid] = [amount + 1.0, Time.get_ticks_msec() + 3000]


func _from_host(kind: String, a: Array) -> void:
	match kind:
		"s": _apply_snapshot(a[0])
		"ev":
			for e: Array in a[0]:
				_event(e)
		"casa": _apply_house(a[0])
		"estado":
			if playing:
				x.waves.apply_state(a[0])
				x.supplies.apply_state(a[1])
				_apply_pickups(a[2])
				if x.night.spots_on != a[3]:
					x.night.set_spots(a[3])
				x.night.goal = a[4]
				stats.apply_state(a[5])
				for uid: String in a[6]:
					if kits.has(uid):
						(kits[uid] as FieldKit).set_counts(a[6][uid])
		"duele": x.player.take_damage(a[0], a[1])
		"cogido":
			for lot: Dictionary in a[0]:
				if lot["id"] == "ammo":
					for i in int(lot["amount"]):
						if x.kit.room(lot) > 0:
							x.kit.receive(lot)
				elif lot["id"] == "weapon":
					_give_weapon(net.me, lot["slot"], lot["state"])
			_apply_kit({"counts": a[1]}, false)
			Sfx.play("rifle_mag_in", 0.9, 0.0)
			x.gear.on_got(a[0])
		"equipo": _apply_kit({"counts": a[0]}, false)
		"cosas":
			if playing:
				_apply_pickups(a[0])
		"cura":
			if x.player.health > 0.0:
				x.player.heal(a[0])
				x.gear.notes.note("UN COMPAÑERO TE HA CURADO")
		"empujon": _shoved(a[0])
		"todo": _apply_full(a[0])
		"otra":
			playing = false
			restart_requested.emit()
		"fin":
			stats.apply_state(a[1])
			_ended = true
			finished.emit(a[0], a[1])


func _apply_pickups(all: Array) -> void:
	for p: MapPickup in _pickups():
		var found := false
		for s: Dictionary in all:
			if int(s["id"]) == p.id:
				p.apply_state(s)
				found = true
		if not found:
			p.queue_free()
			p.remove_from_group("refuge_interact")
	# Lo que otro acaba de soltar.
	var have := _pickups().map(func(p: MapPickup) -> int: return p.id)
	for s: Dictionary in all:
		if not int(s["id"]) in have and MapPickup.worth(s):
			var p := MapPickup.copy_of(x.level, s)
			x.pickups.append(p)
			if not p is WeaponPickup:
				p.fall(p.global_position + Vector3(0, 0.9, 0))


## Cosas que pasan una vez.
func _event(e: Array) -> void:
	match e[0]:
		"g":
			var z := _any(e[1])
			if z == null:
				return
			var mine: bool = e[8] == tag(net.me)
			var res := {"dealt": float(e[5]), "crit": e[6], "killed": e[7]}
			var into: Vector3 = ((e[2] as Vector3) - (e[3] as Vector3)).normalized()
			if e[7]:
				_kill(z)
			elif not mine:
				z._take(res["dealt"], e[2], e[6])
			if not mine or e[7]:
				if Gore.instance:
					Gore.instance.hit(z, e[2], e[3], e[4], res)
				if Wounds.instance and not mine:
					Wounds.instance.hit(z, e[2], e[3], into, e[4], res)
			if e[7] and mine:
				x.player.weapons.enemy_killed.emit(z)
		"c":
			var z := _any(e[1])
			if z and Dismember.instance:
				Dismember.instance.sever(z, e[2], e[3], e[4])
		"x":
			var z := _any(e[1])
			if z:
				_kill(z)
		"b":
			var z := _any(e[1])
			if z:
				_kill(z)
				z.call("vanish", e[2])
				ZombieBlast._show(z, e[2])
		"abajo":
			if downs.has(e[1]):
				(downs[e[1]] as PlayerDown).fall()
		"arriba":
			if downs.has(e[1]):
				(downs[e[1]] as PlayerDown).revive()
		"muerto":
			if downs.has(e[1]):
				(downs[e[1]] as PlayerDown)._die()
		"vuelve":
			if downs.has(e[1]):
				(downs[e[1]] as PlayerDown).respawn_at(e[2])
		"civil": (x.refuge.civilians[e[1]] as Civilian).net_death()
		"heli":
			var spots: Array[Vector3] = []
			spots.assign(e[1])
			x.supplies.launch(spots, e[2])
		"suelo":
			var c: SupplyCrate = x.supplies.find(e[1])
			if c:
				x.supplies.landed.emit(c, e[2])
		"extra":
			if e[1] == "rescate" and x.rescue:
				x.rescue.apply_state(e[2])
			elif e[1] == "arma":
				_give_weapon(e[2][0], e[2][1], e[2][2])
			elif e[1] == "ayuda" and downs.has(e[2][0]):
				var d: PlayerDown = downs[e[2][0]]
				if e[2][2]:
					d.helpers[e[2][1]] = 0
				else:
					d.helpers.erase(e[2][1])
			extra.emit(e[1], e[2])


## Para lo que se añada encima (el rescate): el anfitrión lo manda con tell() y aquí sale esta señal en todos.
signal extra(what: String, values: Array)


func tell(what: String, values: Array) -> void:
	_ev.append(["extra", what, values])


func _any(id: int) -> Zombie:
	var z: Variant = _zombies.get(id)
	return z if is_instance_valid(z) and not (z as Zombie).is_queued_for_deletion() else null


func _kill(z: Zombie) -> void:
	if z.alive:
		z.health = 0.0
		z.die()


# ------------------------------------------------------------------ la casa

## Puertas, ventanas y tablones: {"d": {índice: estado}, "w": [rotas], "b": {índice: estado}}.
func house_state() -> Dictionary:
	var out := {"d": {}, "w": [], "b": {}}
	var all := _movables()
	for i in all.size():
		if all[i] is FarmDoor:
			out["d"][i] = (all[i] as FarmDoor).state()
		elif (all[i] as FarmWindow).broken:
			out["w"].append(i)
	for i in x.refuge.barricades.size():
		out["b"][i] = (x.refuge.barricades[i] as Barricade).state()
	return out


func _house_changes() -> Dictionary:
	var now := house_state()
	var out := {}
	if _house_was.is_empty():
		_house_was = [now]
		return out
	var was: Dictionary = _house_was[0]
	for k: String in ["d", "b"]:
		for i: int in now[k]:
			if not was[k].has(i) or was[k][i] != now[k][i]:
				if not out.has(k):
					out[k] = {}
				out[k][i] = now[k][i]
	if now["w"] != was["w"]:
		out["w"] = now["w"]
	_house_was = [now]
	return out


func _apply_house(s: Dictionary) -> void:
	var all := _movables()
	for i: int in s.get("d", {}):
		(all[i] as FarmDoor).apply_state(s["d"][i])
	for i: int in s.get("w", []):
		(all[i] as FarmWindow).smash()
	for i: int in s.get("b", {}):
		if i < x.refuge.barricades.size():
			(x.refuge.barricades[i] as Barricade).apply_state(s["b"][i])


# ------------------------------------------------------------------ posiciones

func my_extra() -> Dictionary:
	return (x.gear.extra() as Dictionary).merged({"hammer": x.refuge.hands.is_working(), "torch": x.night.torch.visible})


func _snapshot() -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	_seq = (_seq + 1) & 0xffff
	b.put_u16(_seq)
	var who: Array = [net.me]
	for uid: String in remotes:
		if not remotes[uid].away and remotes[uid].has_meta("raw"):
			who.append(uid)
	b.put_u8(who.size())
	for uid: String in who:
		b.put_u32(tag(uid))
		b.put_u8(clampi(ceili((downs[uid] as PlayerDown).left), 0, 255))
		if uid == net.me:
			RemotePlayer.write(x.player, b, my_extra())
		else:
			b.put_data(remotes[uid].get_meta("raw"))
	var zs := x.get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.net_id > 0 and z.alive)
	b.put_u8(mini(zs.size(), 255))
	var types := ZombieTypes.TYPES.keys()
	for z: Zombie in zs.slice(0, 255):
		b.put_u16(z.net_id)
		b.put_u8(types.find(z.type))
		b.put_u8(int(z.state) * 16 + maxi(PHASES.find(z._phase), 0))
		b.put_u8(int(z.crawling) | int(z.scaling) << 1 | int(z.is_staggered()) << 2 | int(z._climb_speed > ZombieTypes.CLIMB_UP) << 3 | maxi(z.attacks().find(z.attack), 0) << 4)
		RemotePlayer.put_pos(b, z.global_position)
		b.put_u8(int(fposmod(z.rotation.y, TAU) / TAU * 255.0))
		b.put_u8(clampi(int(z._t * 50.0), 0, 255))
		b.put_u8(clampi(ceili(z.health / z.max_health * 255.0), 1, 255))
		b.put_u8(clampi(int(float(z.get("fuse")) * 50.0), 0, 254) if "fuse" in z and float(z.get("fuse")) >= 0.0 else 255)
	b.put_u8(x.refuge.civilians.size())
	for c: Civilian in x.refuge.civilians:
		b.put_u8(int(c.alive) | int(c.fear > 0.0) << 1 | int(c.order == "follow") << 2)
		RemotePlayer.put_pos(b, c.global_position)
		b.put_u8(int(fposmod(c.rotation.y, TAU) / TAU * 255.0))
		b.put_u16(clampi(ceili(c.health * 10.0), 0, 65535))
		b.put_u32(tag(uid_of(c.leader)) if is_instance_valid(c.leader) and c.leader is Player else 0)
	return b.data_array


func _apply_snapshot(data: PackedByteArray) -> void:
	if not playing:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var seq := b.get_u16()
	if _last_seq >= 0 and ((seq - _last_seq) & 0xffff) > 0x8000:
		return                                    # una más vieja que ha llegado tarde
	_last_seq = seq
	snapshots += 1
	for i in b.get_u8():
		var uid := _by_tag(b.get_u32())
		var left := b.get_u8()
		if downs.has(uid) and absf((downs[uid] as PlayerDown).left - left) > 1.5:
			(downs[uid] as PlayerDown).left = left
		RemotePlayer.read(b, remotes.get(uid))
	var types := ZombieTypes.TYPES.keys()
	var seen := {}
	for i in b.get_u8():
		var id := b.get_u16()
		var type: String = types[b.get_u8()]
		var st := b.get_u8()
		var f := b.get_u8()
		var at := RemotePlayer.get_pos(b)
		var yaw := b.get_u8() / 255.0 * TAU
		var t := b.get_u8() / 50.0
		var hp := b.get_u8() / 255.0
		var fuse := b.get_u8()
		seen[id] = true
		var z := _any(id)
		if z == null:
			if _zombies.has(id):
				continue
			z = x.director.spawn_puppet(type, at, id)
			z.rotation.y = yaw
			_zombies[id] = z
			_moves[id] = NetMotion.new()
			for limb: String in _limbs_due.get(id, []):
				Dismember.instance.sever(z, limb, Vector3.UP, 0.5)
			_limbs_due.erase(id)
		if not z.alive:
			continue
		(_moves[id] as NetMotion).push(at, yaw)
		_gone.erase(id)
		z.scaling = f & 2 != 0
		z._climb_speed = ZombieTypes.CLIMB_DOWN if f & 8 != 0 else ZombieTypes.CLIMB_UP
		z._stagger = 0.12 if f & 4 != 0 else 0.0
		z.puppet_state(st / 16, PHASES[st % 16], t, f >> 4)
		z.health = hp * z.max_health
		if z.has_method("update_leak"):
			z.call("update_leak")
		if fuse != 255:
			if not z.call("is_armed"):
				z.call("arm")
			z.set("fuse", fuse / 50.0)
	for id: int in _zombies.keys():
		var z := _any(id)
		if z == null:
			if not is_instance_valid(_zombies[id]):
				_zombies.erase(id)
				_moves.erase(id)
		elif z.alive and not seen.has(id):
			_gone[id] = float(_gone.get(id, 0.0)) + SNAP_EVERY
			if _gone[id] > 1.0:
				z.remove_from_group("zombies")
				z.queue_free()
				_gone.erase(id)
	for i in b.get_u8():
		var f := b.get_u8()
		var at := RemotePlayer.get_pos(b)
		var yaw := b.get_u8() / 255.0 * TAU
		var hp := b.get_u16() * 0.1
		var leader := _by_tag(b.get_u32())
		if i < x.refuge.civilians.size():
			var c: Civilian = x.refuge.civilians[i]
			if c.alive and f & 1 != 0:
				c.apply_net(at, yaw, f & 2 != 0, hp, "follow" if f & 4 != 0 else "stay", player_of(leader) if leader != "" else null)


# ------------------------------------------------------------------ cada paso

func _physics_process(delta: float) -> void:
	_check_start(delta)
	for id: int in _moves:
		var z := _any(id)
		if z and z.alive and z.puppet:
			var m: NetMotion = _moves[id]
			m.step(delta)
			z._stride += Vector2(z.global_position.x - m.pos.x, z.global_position.z - m.pos.z).length()
			z.global_position = m.pos
			z.rotation.y = m.yaw
			z._speed = m.speed
	if net.state != NetSession.ROOM:
		_ev.clear()
		_hits.clear()
		return
	_snap_t += delta
	if net.is_host:
		_host_tick(delta)
	elif playing:
		_guest_tick(delta)
	elif _loaded.has(net.me):
		# El anfitrión puede no haber terminado de cargar cuando se le avisó.
		_wait += delta
		if _wait > 1.5:
			_wait = 0.0
			net.send("cargado")


func _guest_tick(delta: float) -> void:
	if not _hits.is_empty():
		net.send("golpes", [_hits.slice(0, 40)])
		_hits = _hits.slice(40)
	if _snap_t >= SNAP_EVERY:
		_snap_t = fmod(_snap_t, SNAP_EVERY)
		var b := StreamPeerBuffer.new()
		RemotePlayer.write(x.player, b, my_extra())
		net.send("yo", [b.data_array], false)
	_ammo_t += delta
	if _ammo_t >= 1.0:
		_ammo_t = 0.0
		net.send("municion", [_my_ammo()])


func _host_tick(delta: float) -> void:
	for uid: String in remotes:
		_budget[uid] = minf(float(_budget.get(uid, HIT_BURST)) + HIT_RATE * delta, HIT_BURST)
	if not playing or remotes.is_empty():
		_ev.clear()
		_dead.clear()
		return
	for id: int in _dead:
		_ev.append(["x", id])
	_dead.clear()
	if _snap_t >= SNAP_EVERY:
		_snap_t = fmod(_snap_t, SNAP_EVERY)
		if not _ev.is_empty():
			net.send("ev", [_ev])
			_ev.clear()
		net.send("s", [_snapshot()], false)
	_world_t += delta
	if _world_t >= WORLD_EVERY:
		_world_t = 0.0
		var c := _house_changes()
		if not c.is_empty():
			net.send("casa", [c])
	_state_t += delta
	if _state_t >= STATE_EVERY:
		_state_t = 0.0
		for id: int in _zombies.keys():
			if not is_instance_valid(_zombies[id]):
				_zombies.erase(id)
		var bags := {}
		for uid: String in kits:
			bags[uid] = (kits[uid] as FieldKit).counts()
		bags[net.me] = x.kit.counts()
		net.send("estado", [x.waves.state(), x.supplies.state(), _pickups().map(func(p: MapPickup) -> Dictionary: return p.state()),
			x.night.spots_on, x.night.goal, stats.state(), bags])


## Se acabó (solo el anfitrión): el mismo resultado y los mismos números para todos.
func finish(result: String) -> void:
	if not net.is_host or _ended:
		return
	_ended = true
	if not _ev.is_empty():
		net.send("ev", [_ev])
		_ev.clear()
	net.send("fin", [result, stats.state()])


## Otra partida con la misma gente. La pide el anfitrión.
func again() -> void:
	playing = false
	_loaded.clear()
	_wait = 0.0
	net.send("otra")
