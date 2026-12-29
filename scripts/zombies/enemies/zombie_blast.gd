class_name ZombieBlast
## La explosión del infectado explosivo: a quién alcanza y cuánto. Baja con la distancia al centro, y las paredes la paran.
## Daña a jugadores, civiles, zombis, tablones, puertas y cristales. Los números están en ZombieTypes (BLAST_*).


## Parte del daño que llega a una distancia: 1 en el centro, BLAST_EDGE en el borde y 0 fuera.
static func falloff(d: float) -> float:
	if d > ZombieTypes.BLAST_RADIUS:
		return 0.0
	return lerpf(1.0, ZombieTypes.BLAST_EDGE, clampf(d / ZombieTypes.BLAST_RADIUS, 0.0, 1.0))


## Lo que deja pasar lo que haya en medio: una pared, nada; una puerta cerrada o unos tablones, una parte.
static func cover(from: Node3D, at: Vector3, to: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at, to, WeaponController.LAYER_WORLD)
	var k := 1.0
	for i in 6:
		var hit := from.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return k
		var what: Object = hit["collider"]
		if what is BarricadePlank or what is FarmDoor:
			k = ZombieTypes.BLAST_COVER
		elif not what is FarmWindow:
			return 0.0
		q.exclude = q.exclude + [hit["rid"]]
	return k


static func explode(by: Zombie, at: Vector3) -> void:
	var tree := by.get_tree()
	# Primero se calcula todo, con las puertas y los tablones aún en su sitio.
	var blows: Array = []
	for t in Zombie.targets_in(tree):
		var c := Zombie.chest(t)
		var k := falloff(c.distance_to(at)) * cover(by, at, c)
		if k > 0.0:
			blows.append([t, k])
	var others: Array = []
	for z: Zombie in tree.get_nodes_in_group("zombies"):
		var c := z.global_position + Vector3(0, 0.9, 0)
		var k := falloff(maxf(c.distance_to(at) - z.radius, 0.0)) * cover(by, at, c)
		if z != by and z.alive and k > 0.0:
			others.append([z, k])
	for b: Array in blows:
		var t: Node3D = b[0]
		var amount: float = b[1] * (ZombieTypes.BLAST_PLAYER if t is Player else ZombieTypes.BLAST_CIVILIAN)
		if t is Civilian and (t as Civilian).health >= RefugeConfig.HEALTH:
			amount = minf(amount, RefugeConfig.HEALTH * 0.9)      # a uno sano nunca lo mata de una vez
		t.call("take_damage", amount, at)
		if t is Player:
			(t as Player).add_shake(0.5 * b[1])
	_hurt_zombies(tree, others, at)
	for p in ZombiePortal.all:
		var c := p.center()
		var k := falloff(Vector2(c.x - at.x, c.z - at.z).length())
		if k <= 0.0 or absf(at.y - (c.y + (0.0 if p.is_window else 1.0))) > 2.2:
			continue
		if p.barricade:
			p.barricade.blast(ZombieTypes.BLAST_PLANK * k)
		if p.is_window:
			if not (p.node as FarmWindow).broken:
				(p.node as FarmWindow).smash()
		else:
			(p.node as FarmDoor).kick(ZombieTypes.BLAST_DOOR * k, at)
	_show(by, at)


## A un grupo grande lo alcanza en varios pasos seguidos (centésimas de segundo), para que no dé un tirón en el móvil.
static func _hurt_zombies(tree: SceneTree, others: Array, at: Vector3) -> void:
	others.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for i in others.size():
		if i > 0 and i % ZombieTypes.BLAST_PER_STEP == 0:
			await tree.physics_frame
		var o: Array = others[i]
		var z: Zombie = o[0] if is_instance_valid(o[0]) else null
		if z == null or not z.alive:
			continue
		var push: Vector3 = (z.global_position - at).slide(Vector3.UP).normalized() * 6.0 * float(o[1])
		var res := z.apply_area_damage(ZombieTypes.BLAST_ZOMBIE * float(o[1]), at)
		var c := z.global_position + Vector3(0, 0.9, 0)
		var hit := c + (at - c).limit_length(z.radius)
		# Igual que las explosiones del jugador: sangre, heridas, miembros y la muerte que toca.
		if Gore.instance:
			Gore.instance.hit(z, hit, at, "misiles", res)
		if Wounds.instance:
			Wounds.instance.hit(z, hit, at, (hit - at).normalized(), "misiles", res)
		if Dismember.instance:
			Dismember.instance.hit(z, hit, at, (hit - at).normalized(), "misiles", res)
		if not res.get("killed", false):
			z.knockback(push, 0.6)


static func _show(by: Zombie, at: Vector3) -> void:
	Sfx.play("big_boom", 0.85, by._volume(4.0))
	Sfx.play("explosion", 0.6, by._volume(2.0))
	if Gore.instance:
		Gore.instance.explosion(at, "misiles")
	if Fx.instance:
		Fx.instance.burst(at, Color(1.0, 0.45, 0.05), 16, 11.0)
		Fx.instance.burst(at, Color(1.0, 0.9, 0.5), 6, 6.0)
		Fx.instance.burst(at, Color(0.3, 0.28, 0.27), 8, 4.0)
