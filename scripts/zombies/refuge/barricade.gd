class_name Barricade
extends Node3D
## Tablones de un acceso de la casa: puertas y ventanas de las dos plantas. Los de la calle se clavan por dentro; los de las
## puertas interiores, por el lado en el que estés. Con uno ya no se puede pasar: los zombis tienen que romperlos
## de uno en uno (hit) o dar un rodeo.
##
## Habla el idioma de RefugeInteraction: interact_point(), interact_options() e interact().

signal changed

const SLOTS := [1, 2, 0, 3]        # orden en que se llenan: primero los del centro

var portal: ZombiePortal
var planks: Array = []             # uno por hueco (null = libre)
var width := 2.0
var two_sided := false             # puerta interior
var _low := 0.3
var _step := 0.55
var helpers := {}                  # otros jugadores que están clavando aquí ahora mismo
var _ghost: BarricadePlank          # el que se está clavando
var _ghost_slot := -1


## `inside` es la dirección hacia el interior de la casa.
func setup(p: ZombiePortal, inside: Vector3) -> void:
	portal = p
	p.barricade = self
	planks.resize(RefugeConfig.PLANKS)
	var box := (p.node.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).shape as BoxShape3D
	width = box.size.x
	_low = 0.32 if p.is_window else 0.5
	_step = (box.size.y - _low - 0.25) / (RefugeConfig.PLANKS - 1)
	add_to_group("refuge_interact")
	two_sided = not p.is_outer()
	_place(inside)


func _place(inside: Vector3) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, atan2(inside.x, inside.z)), portal.center() + inside * 0.24)


func count() -> int:
	var n := 0
	for p in planks:
		n += int(p != null)
	return n


## Hueco donde iría el siguiente tablón: uno libre, el del más estropeado o, si se llevan chapas, uno sin reforzar. -1 si no
## hace falta ninguno.
func next_slot(with_plates := false) -> int:
	for i: int in SLOTS:
		if planks[i] == null:
			return i
	var worst := -1
	var least := RefugeConfig.REPAIR_BELOW
	for i in planks.size():
		if (planks[i] as BarricadePlank).fraction() < least:
			least = (planks[i] as BarricadePlank).fraction()
			worst = i
	if worst < 0 and with_plates:
		for i: int in SLOTS:
			if not (planks[i] as BarricadePlank).reinforced:
				return i
	return worst


func plank_transform(slot: int) -> Transform3D:
	var tilt := sin(slot * 2.3 + global_position.x * 1.7 + global_position.z) * 0.07
	return Transform3D(Basis(Vector3.BACK, tilt), Vector3(0, _low + _step * slot, 0.012 * (slot % 2)))


## Los dos clavos de un tablón, en el mundo.
func nails(slot: int) -> Array[Vector3]:
	var t := global_transform * plank_transform(slot)
	return [t * Vector3(_length() * 0.5 - 0.11, 0, 0.03), t * Vector3(-_length() * 0.5 + 0.11, 0, 0.03)]


func _length() -> float:
	return width + 0.5


func _make(slot: int, reinforced := false) -> BarricadePlank:
	var p := BarricadePlank.new()
	add_child(p)
	p.setup(_length(), (slot + int(absf(global_position.x) + absf(global_position.z))) % 3, reinforced)
	p.transform = plank_transform(slot)
	return p


# ------------------------------------------------------------------ clavar y quitar

## Alguien en medio del hueco, o un zombi ya encima: ahora no se puede.
func is_busy() -> bool:
	if is_instance_valid(portal.user) and portal.user.alive and portal.user.state == Zombie.State.CROSS:
		return true
	for g: String in ["zombies", "civilians", "player"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			var l := to_local(n.global_position)
			if absf(l.x) < width * 0.5 + 0.2 and l.z < 0.35 and l.z > -0.85 and absf(l.y) < 2.2:
				return true
	return false


## El tablón ya está en su sitio, sin sujetar: lo sostiene quien lo clava.
func begin(slot: int, reinforced := false) -> void:
	cancel()
	_ghost = _make(slot, reinforced)
	_ghost_slot = slot
	_ghost.set_solid(false)
	if not portal.is_window:
		(portal.node as FarmDoor).barred = true
	Sfx.play("tablon_coloca", 1.0, -4.0)


## El tablón que se está clavando va de las manos del jugador (k = 0) a su sitio (k = 1).
func carry(eye: Transform3D, k: float) -> void:
	if _ghost == null:
		return
	var home := plank_transform(_ghost_slot)
	var hand := global_transform.affine_inverse() * (eye * Transform3D(Basis(Vector3.BACK, 0.25), Vector3(0.0, -0.5, -0.85)))
	hand.basis = hand.basis.orthonormalized()
	var e := smoothstep(0.0, 1.0, k)
	_ghost.transform = Transform3D(Basis(hand.basis.get_rotation_quaternion().slerp(home.basis.get_rotation_quaternion(), e)), hand.origin.lerp(home.origin, e))


func nail(k := 0.5) -> void:
	if _ghost:
		_ghost.shake(k)


## Clavado del todo.
func finish(slot: int) -> void:
	if _ghost == null:
		return
	_ghost.transform = plank_transform(slot)
	if planks[slot]:
		_drop(planks[slot])
	_ghost.set_solid(true)
	planks[slot] = _ghost
	_ghost = null
	_changed()


## Lo suelta a medias: el tablón se cae.
func cancel() -> void:
	if _ghost:
		_drop(_ghost)
		_ghost = null
	_sync_door()


func remove_one() -> void:
	for i in range(SLOTS.size() - 1, -1, -1):
		var s: int = SLOTS[i]
		if planks[s]:
			Sfx.play("tablon_quita", 1.0, -2.0)
			_drop(planks[s])
			planks[s] = null
			_changed()
			return


func _changed() -> void:
	_sync_door()
	portal.refresh()
	changed.emit()


func _sync_door() -> void:
	if not portal.is_window:
		(portal.node as FarmDoor).barred = count() > 0 or _ghost != null or not helpers.is_empty()


## Alguien de otro móvil empieza o deja de clavar: mientras tanto, la puerta no se abre.
func set_helper(uid: String, on: bool) -> void:
	if on:
		helpers[uid] = true
	else:
		helpers.erase(uid)
	_sync_door()


## Pone un tablón ya clavado, sin manos delante. Devuelve el hueco usado, o -1 si no hacía falta ninguno.
func put(slot: int, plated: bool) -> int:
	if slot < 0 or slot >= planks.size() or planks[slot] and (planks[slot] as BarricadePlank).fraction() >= 1.0 and not (plated and not (planks[slot] as BarricadePlank).reinforced):
		slot = next_slot(plated)
	if slot < 0:
		return -1
	if planks[slot]:
		_drop(planks[slot])
	planks[slot] = _make(slot, plated)
	(planks[slot] as BarricadePlank).set_solid(true)
	Sfx.play("tablon_coloca", 1.0, _volume(-3.0))
	_changed()
	return slot


## Los tablones, para los demás móviles: por hueco, -1 si está libre o su vida (más 1000 si lleva chapa).
func state() -> PackedInt32Array:
	var out := PackedInt32Array()
	for p: BarricadePlank in planks:
		out.append(-1 if p == null else ceili(p.health) + (1000 if p.reinforced else 0))
	return out


func apply_state(s: PackedInt32Array) -> void:
	var moved := false
	for i in mini(s.size(), planks.size()):
		var p: BarricadePlank = planks[i]
		if s[i] < 0:
			if p:
				_splinters(p, 14)
				_drop(p, p.fraction() < 0.99)
				Sfx.play("tablon_roto1" if p.fraction() < 0.99 else "tablon_quita", 1.0, _volume(0.0))
				planks[i] = null
				moved = true
			continue
		var plated := s[i] >= 1000
		var hp := float(s[i] % 1000)
		if p == null or p.reinforced != plated or hp > ceili(p.health):
			if p:
				_drop(p)
			else:
				Sfx.play("tablon_coloca", 1.0, _volume(-3.0))
			p = _make(i, plated)
			p.set_solid(true)
			planks[i] = p
			moved = true
		if hp < ceili(p.health):
			p.hurt(p.health - hp)
			_splinters(p, 7)
			Sfx.play("tablon_golpe%d" % (1 + randi() % 3), randf_range(0.85, 1.05), _volume(-1.0))
	if moved:
		_changed()


func clear() -> void:
	helpers.clear()
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	for i in planks.size():
		if planks[i]:
			(planks[i] as Node).queue_free()
			planks[i] = null
	_changed()


# ------------------------------------------------------------------ golpes

## Un golpe solo daña un tablón, el que esté peor, y lo que sobra no pasa al siguiente.
func hit(amount: float, _from: Vector3) -> void:
	var at := -1
	for i in planks.size():
		if planks[i] and (at < 0 or (planks[i] as BarricadePlank).health < (planks[at] as BarricadePlank).health):
			at = i
	if at < 0:
		return
	var p: BarricadePlank = planks[at]
	var broken := p.hurt(amount)
	_splinters(p, 7 if not broken else 20)
	Sfx.play("tablon_golpe%d" % (1 + randi() % 3), randf_range(0.85, 1.05), _volume(-1.0))
	if broken:
		Sfx.play("tablon_roto%d" % (1 + randi() % 2), 1.0, _volume(1.0))
		_drop(p, true)
		planks[at] = null
		_changed()


## Una explosión alcanza a todos los tablones a la vez.
func blast(amount: float) -> void:
	var any := false
	for i in planks.size():
		if planks[i] == null:
			continue
		var p: BarricadePlank = planks[i]
		var broken := p.hurt(amount)
		_splinters(p, 16 if broken else 8)
		any = true
		if broken:
			_drop(p, true)
			planks[i] = null
	if any:
		Sfx.play("tablon_roto1", 0.9, _volume(1.0))
		_changed()


func _volume(db: float) -> float:
	var cam := get_viewport().get_camera_3d()
	return db - (cam.global_position.distance_to(global_position) * 0.7 if cam else 0.0)


static var _chip: Mesh


func _splinters(p: BarricadePlank, n: int) -> void:
	var c := splinters(n, Vector3(width * 0.35, 0.05, 0.02))
	add_child(c)
	c.position = p.position
	c.emitting = true


## Astillas de madera; quien las pide las coloca y las suelta. Se borran solas.
static func splinters(n: int, room: Vector3) -> CPUParticles3D:
	if _chip == null:
		var m := PrismMesh.new()
		m.size = Vector3(0.025, 0.13, 0.012)
		m.material = BarricadePlank.wood()
		_chip = m
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.amount = maxi(3, int(n * Settings.effects_factor()))
	c.lifetime = 0.75
	c.explosiveness = 1.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = room
	c.direction = Vector3.BACK
	c.spread = 55.0
	c.initial_velocity_min = 1.2
	c.initial_velocity_max = 3.6
	c.gravity = Vector3(0, -11, 0)
	c.angle_max = 360.0
	c.scale_amount_min = 0.5
	c.mesh = _chip
	c.finished.connect(c.queue_free)
	return c


## Los trozos (o el tablón entero) caen al suelo y desaparecen.
func _drop(p: BarricadePlank, broken := false) -> void:
	# el suelo de este lado: el de fuera de una ventana alta está cuatro metros más abajo
	var floor_y := (portal.a.y if to_local(portal.a).z > to_local(portal.b).z else portal.b.y) - global_position.y + 0.05
	for s: int in ([-1, 1] if broken else [0]):
		var mi := MeshInstance3D.new()
		mi.mesh = BarricadePlank.half_mesh(p.length, p.look, s) if s != 0 else BarricadePlank.plank_mesh(p.length, p.look, p.stage)
		mi.transform = p.transform
		add_child(mi)
		var fall := randf_range(0.45, 0.6)
		var from := mi.position
		var to := Vector3(from.x + s * 0.12, floor_y, from.z + randf_range(0.25, 0.6))
		var turn := Vector3(-PI * 0.5, randf_range(-0.25, 0.25), s * randf_range(0.1, 0.35))
		var tw := mi.create_tween()
		tw.tween_method(func(k: float) -> void:
			mi.position = Vector3(lerpf(from.x, to.x, k), lerpf(from.y, to.y, k * k), lerpf(from.z, to.z, k))
			mi.rotation = turn * k, 0.0, 1.0, fall)
		tw.tween_interval(2.5)
		tw.tween_property(mi, "position:y", floor_y - 0.12, 0.5)
		tw.tween_callback(mi.queue_free)
	p.set_solid(false)
	p.visible = false
	p.queue_free()


# ------------------------------------------------------------------ interacción

## Clavar lo hacen las manos (HammerHands); aquí solo llega quitar.
func interact(what: String, _player: Node3D) -> void:
	if what == "remove":
		remove_one()


func interact_point() -> Vector3:
	return global_position + global_basis.z * 0.1 + Vector3(0, 1.1 if not portal.is_window else 0.7, 0)


func interact_range() -> float:
	return RefugeConfig.BOARD_RANGE


## Desde dentro de la casa. En una puerta interior sin tablones, desde cualquiera de los dos lados.
func interact_options(player: Node3D) -> Array:
	var kit := FieldKit.of(player)
	var plates := kit.plates if kit else 0
	var l := to_local(player.global_position)
	if two_sided and l.z < -0.7 and count() == 0 and _ghost == null and absf(l.x) < width * 0.5 + 0.9 and absf(l.y) < 1.5:
		_place(-global_basis.z)
		l = to_local(player.global_position)
	if l.z < 0.3 or absf(l.x) > width * 0.5 + 0.9:
		return []
	var out: Array = []
	if next_slot(plates > 0) >= 0:
		var what := "COLOCAR TABLÓN" if plates == 0 else ("REFORZAR TABLÓN" if next_slot() < 0 else "TABLÓN REFORZADO")
		out.append({"id": "place", "text": "INTERACTUAR", "sub": "%s  %d/%d" % [what, count(), planks.size()], "direct": true})
	if count() > 0:
		out.append({"id": "remove", "text": "QUITAR", "sub": "", "direct": true})
	return out
