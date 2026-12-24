class_name CanonVoltaico
extends Weapon
## Cañón eléctrico pesado (arma 1 del arsenal oficial). Un toque suelta un rayo enorme e
## instantáneo: atraviesa al primer enemigo y salta a los enemigos cercanos uno tras otro,
## y cada salto hace la mitad de daño que el anterior (100 %, 50 %, 25 %, 12,5 %...).
## Sigue saltando mientras haya enemigos al alcance. Su batería tarda unos 3 s en volver.

## Valores ajustables.
var damage := 220.0
var rail_range := 250.0
var chain_range := 14.0        # distancia máxima de cada salto del rayo
var chain_falloff := 0.5       # cada salto multiplica el daño por esto
var max_chain := 10            # tope de enemigos por disparo (seguridad)
var recharge_time := 3.0

const BEAM_LIFE := 0.35
const SEGMENTS := 10
const LINK_SEGMENTS := 3
const SHOCK_TIME := 0.7

## Último disparo (para pruebas y HUD): enemigos alcanzados y daño de cada uno.
var chain_hits: Array = []
var chain_damage: Array[float] = []
var pierced_last := 0
var _bolt: Array[MeshInstance3D] = []
var _links: Array[MeshInstance3D] = []
var _core: MeshInstance3D
var _beam_from := Vector3.ZERO
var _beam_to := Vector3.ZERO
var _chain_pts: Array = []      # [desde, hasta] de cada salto
var _beam_life := 0.0
var _jitter_t := 0.0
var _shocked: Array = []        # [enemigo, tiempo restante]
var _core_mat: StandardMaterial3D
var _coil_mat: StandardMaterial3D
var _coils: Array[Node3D] = []
var _flash: MeshInstance3D
var _flash_t := 0.0
var _was_ready := true
var _recoil := 0.0


func _init() -> void:
	display_name = "Cañón voltaico"
	description = "Rayo eléctrico enorme que atraviesa al primer enemigo y salta a los cercanos. Cada salto hace menos daño."
	color = Color(0.3, 0.7, 1.0)
	automatic = false
	fire_rate = 1.0
	sound = "volt_shot"
	kick = 0.5
	two_handed = true
	uses_energy = true
	energy_per_shot = 1.0
	energy_regen_delay = 0.1
	_derive()
	shape = [Vector2(-1.0, -0.15), Vector2(-0.4, -0.3), Vector2(1.0, -0.3), Vector2(1.0, 0.0),
		Vector2(0.1, 0.05), Vector2(0.0, 0.25), Vector2(-0.35, 0.25), Vector2(-0.45, 0.05), Vector2(-1.0, 0.25)]


func _derive() -> void:
	energy_regen = 1.0 / (recharge_time - energy_regen_delay)


## Solo dispara con la batería llena.
func has_ammo() -> bool:
	return energy >= 0.999


func fire(ctrl: WeaponController) -> void:
	var dir := ctrl.aim_dir()
	var origin := ctrl.camera.global_position
	var space := ctrl.get_world_3d().direct_space_state
	var end := origin + dir * rail_range
	chain_hits.clear()
	chain_damage.clear()
	_chain_pts.clear()
	var q := PhysicsRayQueryParameters3D.create(origin, end, WeaponController.HIT_MASK)
	q.exclude = [ctrl.player.get_rid()]
	var hit := space.intersect_ray(q)
	var first: Enemy = null
	if not hit.is_empty():
		if hit["collider"] is Enemy:
			first = hit["collider"]
			ctrl.damage_hit(hit, damage)
			chain_hits.append(first)
			chain_damage.append(damage)
			_shocked.append([first, SHOCK_TIME])
			# Atraviesa al primero: el rayo sigue recto hasta la pared.
			var q2 := PhysicsRayQueryParameters3D.create(hit["position"], end, WeaponController.LAYER_WORLD)
			var wall := space.intersect_ray(q2)
			if not wall.is_empty():
				end = wall["position"]
		else:
			ctrl.damage_hit(hit, damage)
			end = hit["position"]
	if first:
		_chain_from(ctrl, first, damage)
	pierced_last = chain_hits.size()
	_beam_from = ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.12, -0.1, -0.9)
	_beam_to = end
	_beam_life = BEAM_LIFE
	_jitter_t = 0.0
	_flash_t = 0.14
	_recoil = 1.0
	_ensure_beam(ctrl)
	_layout_beam()
	if Fx.instance:
		Fx.instance.burst(end, color, 4, 8.0)
	if first and Gore.instance:
		Gore.instance.world_hit(end, -dir, "voltaico")   # sale por detrás y golpea la pared
	_was_ready = false


## Salta de enemigo en enemigo: siempre al más cercano que no haya tocado, con línea de
## visión, dentro de chain_range. Cada salto hace chain_falloff del daño anterior.
func _chain_from(ctrl: WeaponController, start: Enemy, dmg: float) -> void:
	var space := ctrl.get_world_3d().direct_space_state
	var cur := start
	while chain_hits.size() < max_chain:
		dmg *= chain_falloff
		if dmg < 1.0:
			break
		var from := cur.global_position + Vector3(0, 0.9, 0)
		var best: Enemy = null
		var best_d := chain_range
		for e in ctrl.get_tree().get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en == null or not en.alive or chain_hits.has(en):
				continue
			var to := en.global_position + Vector3(0, 0.9, 0)
			var d := from.distance_to(to)
			if d >= best_d:
				continue
			var q := PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD)
			if not space.intersect_ray(q).is_empty():
				continue
			best = en
			best_d = d
		if best == null:
			break
		var at := best.global_position + Vector3(0, 0.9, 0)
		ctrl._report(best, best.apply_area_damage(dmg, at), at, "voltaico", from)
		chain_hits.append(best)
		chain_damage.append(dmg)
		_chain_pts.append([from, at])
		_shocked.append([best, SHOCK_TIME])
		if Fx.instance:
			Fx.instance.spark(at, Color(0.6, 0.85, 1.0), 1.6)
		Sfx.play("rail_chain", 1.0 + chain_hits.size() * 0.08, -4.0)
		cur = best


func tick(ctrl: WeaponController, delta: float, _held: bool, cur: bool) -> void:
	if _beam_life > 0.0:
		_beam_life -= delta
		_jitter_t -= delta
		if _jitter_t <= 0.0:
			_jitter_t = 0.04
			_layout_beam()
		elif is_instance_valid(_core):
			_place(_core, _beam_from, _beam_to, clampf(_beam_life / BEAM_LIFE, 0.15, 1.0) * 1.6)
		var on := _beam_life > 0.0
		for m in _bolt:
			if is_instance_valid(m):
				m.visible = on
		for i in _links.size():
			if is_instance_valid(_links[i]):
				_links[i].visible = on and i < _chain_pts.size() * LINK_SEGMENTS
		if is_instance_valid(_core):
			_core.visible = on
	for s in _shocked:
		s[1] -= delta
		var e = s[0]
		if is_instance_valid(e) and Fx.instance and randf() < 0.35:
			Fx.instance.spark((e as Node3D).global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.6), randf_range(-0.4, 0.4)), Color(0.5, 0.8, 1.0), 0.8)
	_shocked = _shocked.filter(func(s): return s[1] > 0.0 and is_instance_valid(s[0]))
	if has_ammo() and not _was_ready:
		_was_ready = true
		if cur:
			Sfx.play("volt_ready", 1.0, -6.0)
	_flash_t = maxf(_flash_t - delta, 0.0)
	_recoil = maxf(_recoil - delta * 3.0, 0.0)


func view_model_tick(delta: float, _firing: bool) -> void:
	if is_instance_valid(_flash):
		_flash.visible = _flash_t > 0.0
		_flash.scale = Vector3.ONE * (1.0 + (0.14 - _flash_t) * 4.0)
	if _core_mat:
		_core_mat.albedo_color = Color(0.3, 0.65, 1.0) * (0.4 + 1.8 * energy * energy) + (Color(0.6, 0.6, 0.6) if has_ammo() else Color.BLACK)
	if _coil_mat:
		_coil_mat.albedo_color = Color(0.45, 0.8, 1.0) * (0.3 + 1.4 * energy)
	# Las bobinas giran más rápido según se carga la batería y el cañón retrocede al disparar.
	for i in _coils.size():
		if is_instance_valid(_coils[i]):
			_coils[i].rotation.z += delta * (2.0 + energy * 10.0) * (1.0 if i % 2 == 0 else -1.0)
	if is_instance_valid(vm):
		vm.position.z = _recoil * _recoil * 0.08
		vm.rotation.x = _recoil * _recoil * 0.25


func _ensure_beam(ctrl: WeaponController) -> void:
	if not _bolt.is_empty() and is_instance_valid(_bolt[0]):
		return
	_bolt.clear()
	_links.clear()
	var mesh := ProjectilePool.glow_mesh(Color(0.75, 0.9, 1.0), Vector3(0.05, 0.05, 1.0))
	for i in SEGMENTS + max_chain * LINK_SEGMENTS:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.top_level = true
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ctrl.add_child(m)
		if i < SEGMENTS:
			_bolt.append(m)
		else:
			_links.append(m)
	_core = MeshInstance3D.new()
	_core.mesh = ProjectilePool.glow_mesh(Color(0.3, 0.6, 1.0), Vector3(0.14, 0.14, 1.0))
	_core.top_level = true
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ctrl.add_child(_core)


## Rayo principal (núcleo recto + zigzag) y saltos entre enemigos (zigzag corto).
func _layout_beam() -> void:
	if _bolt.is_empty() or not is_instance_valid(_bolt[0]):
		return
	_zigzag(_bolt, 0, SEGMENTS, _beam_from, _beam_to, 0.4)
	for k in _chain_pts.size():
		_zigzag(_links, k * LINK_SEGMENTS, LINK_SEGMENTS, _chain_pts[k][0], _chain_pts[k][1], 0.5)
	if (_beam_to - _beam_from).length() > 0.1:
		_place(_core, _beam_from, _beam_to, clampf(_beam_life / BEAM_LIFE, 0.15, 1.0) * 1.6)


func _zigzag(meshes: Array[MeshInstance3D], start: int, n: int, a: Vector3, b: Vector3, amp: float) -> void:
	var d := b - a
	if d.length() < 0.1:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var side := d.normalized().cross(up).normalized()
	var up2 := side.cross(d.normalized())
	var prev := a
	for i in n:
		var t := float(i + 1) / n
		var p := a + d * t
		if i < n - 1:
			p += side * randf_range(-amp, amp) + up2 * randf_range(-amp, amp)
		_place(meshes[start + i], prev, p, 1.0)
		prev = p


func _place(m: MeshInstance3D, from: Vector3, to: Vector3, width: float) -> void:
	var d := to - from
	var l := maxf(d.length(), 0.01)
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	m.global_transform = Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(width, width, l)), (from + to) * 0.5)
	m.visible = true


func hud_meter() -> float:
	return energy


func hud_meter_color() -> Color:
	return color if has_ammo() else Color(0.45, 0.6, 0.8)


func ammo_text() -> String:
	return "LISTO" if has_ammo() else "%d %%" % roundi(energy * 100.0)


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.12, 0.12, 0.15), 0.75, 0.35)
	var dark := Art.plate(Color(0.04, 0.04, 0.05), 0.3, 0.7)
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(0.5, 0.8, 1.0)
	_coil_mat = StandardMaterial3D.new()
	_coil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_coil_mat.albedo_color = Color(0.45, 0.8, 1.0)
	var white := Art.glow(Color(0.9, 0.97, 1.0), 1.4)
	# Empuñadura y culata facetadas.
	Art.part(root, LowPoly.block(Vector3(0.05, 0.13, 0.07), 0.015, 0.85), Vector3(0, -0.05, 0.0), dark, Vector3(0.25, 0, 0))
	Art.part(root, LowPoly.block(Vector3(0.11, 0.1, 0.16), 0.03, 0.8), Vector3(0, 0.06, 0.12), steel)
	# Cuerpo pesado octogonal con el núcleo azul y blanco a la vista por una ventana lateral.
	Art.tube(root, 0.075, 0.38, Vector3(0, 0.08, -0.12), steel, 8)
	Art.tube(root, 0.045, 0.3, Vector3(0, 0.08, -0.12), _core_mat, 6)
	for sx in [-1.0, 1.0]:
		Art.box(root, Vector3(0.012, 0.05, 0.2), Vector3(sx * 0.074, 0.08, -0.12), _core_mat)
	Art.box(root, Vector3(0.02, 0.02, 0.24), Vector3(0, 0.155, -0.12), white)
	# Dos raíles largos con bobinas que giran.
	for sx in [-1.0, 1.0]:
		Art.part(root, LowPoly.block(Vector3(0.026, 0.06, 0.55), 0.008, 0.9), Vector3(sx * 0.04, 0.08, -0.56), steel)
	for k in 4:
		var c := Node3D.new()
		c.position = Vector3(0, 0.08, -0.36 - k * 0.11)
		root.add_child(c)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.07
		ring.outer_radius = 0.09
		ring.rings = 8
		ring.ring_segments = 4
		Art.part(c, ring, Vector3.ZERO, _coil_mat, Vector3(PI / 2.0, 0, 0))
		Art.box(c, Vector3(0.18, 0.012, 0.012), Vector3.ZERO, steel)
		_coils.append(c)
	# Conductos de energía del núcleo a la boca.
	for sx in [-1.0, 1.0]:
		Art.tube(root, 0.012, 0.5, Vector3(sx * 0.06, 0.03, -0.35), _coil_mat, 5)
	Art.tube(root, 0.06, 0.05, Vector3(0, 0.08, -0.84), dark, 8, 0.075)
	_flash = MeshInstance3D.new()
	_flash.mesh = ProjectilePool.glow_mesh(Color(0.75, 0.92, 1.0), Vector3(0.06, 0, 0), true)
	_flash.position = Vector3(0, 0.08, -0.9)
	_flash.visible = false
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_flash)


func stats() -> Array:
	return [["Daño", 1.0, "%d al primero; %d %% en cada salto" % [roundi(damage), roundi(chain_falloff * 100.0)]],
		["Cadencia", 0.08, "1 disparo cada %s s" % num(recharge_time)],
		["Alcance", 1.0, "%d m; salta a %s m" % [rail_range, num(chain_range)]],
		["Munición", 0.5, "batería que se recarga sola"]]
