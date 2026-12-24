class_name KatanaInfernal
extends Weapon
## Espada samurái infernal (arma 2 del arsenal oficial). Katana al rojo vivo con un combo
## fijo de cuatro golpes que salen en orden mientras mantienes el dedo:
##   1. tajo horizontal, 2. tajo de vuelta, 3. tajo vertical, 4. estocada giratoria.
## Levantar el dedo detiene el combo después del golpe en curso (1, 2, 3 o 4).
## Cada golpe te impulsa hacia delante, deja un rastro de fuego y gasta ESTAMINA:
## no tiene munición ni recarga, su límite es la estamina.
## Habilidad especial (botón especial), TAJO INFERNAL: lanza hacia delante una media luna
## de fuego que atraviesa a todos los enemigos que encuentra. Recarga de unos 8 s.
## En la campaña la Katana se desbloquea (con el Tajo) al vencer al Samurái infernal.

## Valores ajustables.
var damage: Array[float] = [42.0, 42.0, 58.0, 95.0]
var lunge: Array[float] = [4.5, 4.5, 5.5, 9.0]       # impulso hacia delante (m/s)
var stamina_cost := 11.0                               # por golpe
var reach := 3.3
var arc_deg := 120.0
var swing_gap := 0.2                                   # entre golpes del combo
var combo_pause := 0.35                                # descanso tras el 4.º golpe
var combo_reset := 0.6                                 # sin golpear, el combo vuelve al 1.º
var trail_burn := 6.0                                  # daño extra del rastro de fuego
# Tajo infernal (botón especial)
var tajo_damage := 90.0
var tajo_speed := 30.0
var tajo_range := 28.0
var tajo_width := 4.2
var tajo_height := 2.6
var tajo_cooldown := 8.0
var tajo_left := 0.0
var tajos := 0
var tajo_hits := 0
var _tajo_list: Array = []    # [{node, from, dir, d, hit: Array}]
static var _crescent: ArrayMesh

## Estado (también para pruebas).
var step := 0               # próximo golpe del combo (0..3)
var swings := 0
var last_step := -1
var last_hits := 0
var _since := 99.0
var _pause := 0.0
var _swing := 0.0           # 1 → 0 animación del golpe en curso
var _blade: Node3D
var _trail: MeshInstance3D
var _trail_mat: StandardMaterial3D
var _edge_mat: StandardMaterial3D
var _ctrl: WeaponController


func _init() -> void:
	display_name = "Katana infernal"
	category = "cuerpo"
	description = "Combo fijo de cuatro tajos de fuego que te impulsan hacia delante. Gasta estamina, no munición. Especial: Tajo infernal, una media luna de fuego que atraviesa enemigos."
	color = Color(1.0, 0.2, 0.08)
	automatic = false
	_derive()
	has_special = true
	sound = "katana"
	kick = 0.07
	shape = [Vector2(-1.0, 0.05), Vector2(-0.75, -0.08), Vector2(-0.62, -0.3), Vector2(-0.55, -0.08),
		Vector2(0.75, -0.06), Vector2(1.0, 0.06), Vector2(0.75, 0.08), Vector2(-0.55, 0.12), Vector2(-0.62, 0.3), Vector2(-0.75, 0.12)]


func _derive() -> void:
	fire_rate = 1.0 / swing_gap


func base_rate() -> float:
	return 1.0 / float(original("swing_gap"))


func look_mounts(_root: Node3D) -> Array[Node3D]:
	return [_blade]


func _stamina_ok(ctrl: WeaponController) -> bool:
	return ctrl == null or ctrl.player == null or ctrl.player.stamina >= stamina_cost


func can_fire() -> bool:
	return _pause <= 0.0 and _stamina_ok(_ctrl)


func trigger_pressed(ctrl: WeaponController) -> void:
	_ctrl = ctrl


func fire(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	if _since > combo_reset:
		step = 0
	var p := ctrl.player
	if p:
		p.stamina = maxf(p.stamina - stamina_cost, 0.0)
	var dmg: float = damage[step]
	var hits := ctrl.melee_sweep(reach, arc_deg, dmg, 3.0 if step < 3 else 7.0, 0.0 if step < 3 else 0.3)
	last_hits = hits.size()
	# Rastro de fuego: quema un poco a los alcanzados y deja llamas delante.
	for e in hits:
		var en := e as Enemy
		if is_instance_valid(en) and en.alive:
			ctrl._report(en, en.apply_area_damage(trail_burn, en.global_position + Vector3(0, 1, 0)), en.global_position + Vector3(0, 1, 0), "quemadura")
	if p:
		var f := ctrl.aim_dir()
		var flat := Vector3(f.x, 0, f.z).normalized()
		p.lunge(flat, lunge[step], 0.18 if step < 3 else 0.22)
		if Fx.instance:
			var eye := ctrl.camera.global_position
			var right := ctrl.camera.global_transform.basis.x
			for k in 4:
				var t := (k / 3.0 - 0.5) * (1.0 if step != 2 else 0.0)
				var up := (k / 3.0 - 0.5) * (0.9 if step == 2 else 0.0)
				Fx.instance.spark(eye + flat * 1.8 + right * t * 2.0 + Vector3.UP * up, Color(1.0, 0.45, 0.1), 1.3)
	if step == 3:
		Sfx.play("katana_fire", 0.8)
	else:
		Sfx.play("katana_fire", 1.2, -6.0)
	last_step = step
	swings += 1
	_swing = 1.0
	_since = 0.0
	step += 1
	if step >= 4:
		step = 0
		# El tiempo que sobró en los golpes del combo se descuenta del descanso, para no perder cadencia.
		_pause = _steps(combo_pause) + minf(ctrl.cooldown - fire_interval(), 0.0)


# ------------------------------------------------------------------ Tajo infernal

func special_ready() -> bool:
	return tajo_left <= 0.0


func special_label() -> String:
	return "TAJO" if tajo_left <= 0.0 else "%.0f s" % ceilf(tajo_left)


func special_pressed(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	if tajo_left > 0.0:
		return
	tajo_left = tajo_cooldown
	tajos += 1
	var f := ctrl.aim_dir()
	var flat := Vector3(f.x, 0, f.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD
	var from := ctrl.camera.global_position - Vector3(0, 0.45, 0) + flat * 0.8
	var mi := MeshInstance3D.new()
	mi.mesh = _crescent_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.45, 0.1, 0.95)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var host: Node = ctrl.player.get_parent() if ctrl.player and ctrl.player.get_parent() else ctrl
	host.add_child(mi)
	mi.global_transform = Transform3D(Basis.looking_at(flat, Vector3.UP), from)
	_tajo_list.append({"node": mi, "from": from, "dir": flat, "d": 0.0, "hit": []})
	Sfx.play("tajo_infernal", 1.0, 0.0)
	Sfx.play("katana_fire", 0.7, -2.0)
	_swing = 1.0
	last_step = 2
	if ctrl.player:
		ctrl.player.add_shake(0.12)


## Media luna de fuego (cinta curva, más gruesa en el centro).
static func _crescent_mesh() -> ArrayMesh:
	if _crescent:
		return _crescent
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var r := 2.1
	for i in n:
		var a0 := deg_to_rad(-75.0 + 150.0 * i / n)
		var a1 := deg_to_rad(-75.0 + 150.0 * (i + 1) / n)
		var t0 := 1.0 - absf(float(i) / n - 0.5) * 2.0
		var t1 := 1.0 - absf(float(i + 1) / n - 0.5) * 2.0
		var h0 := 0.08 + 0.5 * t0
		var h1 := 0.08 + 0.5 * t1
		var p0 := Vector3(sin(a0) * r, 0, -cos(a0) * r + r * 0.7)
		var p1 := Vector3(sin(a1) * r, 0, -cos(a1) * r + r * 0.7)
		var q0 := p0 * 0.86 + Vector3(0, 0, r * 0.7 * 0.14)
		var q1 := p1 * 0.86 + Vector3(0, 0, r * 0.7 * 0.14)
		for v: Vector3 in [p0 + Vector3(0, h0, 0), p1 + Vector3(0, h1, 0), p1 - Vector3(0, h1, 0),
				p0 + Vector3(0, h0, 0), p1 - Vector3(0, h1, 0), p0 - Vector3(0, h0, 0),
				q0, p0 + Vector3(0, h0, 0), p0 - Vector3(0, h0, 0), q1, p1 - Vector3(0, h1, 0), p1 + Vector3(0, h1, 0)]:
			st.add_vertex(v)
	st.generate_normals()
	_crescent = st.commit()
	return _crescent


func _tick_tajos(ctrl: WeaponController, delta: float) -> void:
	tajo_left = maxf(tajo_left - delta, 0.0)
	for t: Dictionary in _tajo_list.duplicate():
		var node: MeshInstance3D = t["node"]
		if not is_instance_valid(node):
			_tajo_list.erase(t)
			continue
		var dir: Vector3 = t["dir"]
		var from: Vector3 = t["from"]
		var prev: float = t["d"]
		var d := prev + tajo_speed * delta
		t["d"] = d
		var at := from + dir * d
		node.global_position = at
		node.scale = Vector3.ONE * (1.0 + d / tajo_range * 0.4)
		if Fx.instance and randf() < 0.6:
			Fx.instance.spark(at + dir.cross(Vector3.UP) * randf_range(-1.8, 1.8), Color(1.0, 0.45, 0.1), 1.3)
		# Atraviesa: daña una vez a cada enemigo que cruza (no lo desvían guardias ni katanas).
		var hit: Array = t["hit"]
		for e in node.get_tree().get_nodes_in_group("enemies"):
			var en := e as Enemy
			if en == null or not en.alive or hit.has(en):
				continue
			var rel := en.global_position - from
			var along := rel.dot(dir)
			var side := absf(rel.dot(dir.cross(Vector3.UP)))
			var dy := en.global_position.y + en.radius - at.y
			if along >= prev - 1.0 - en.radius and along <= d + en.radius and side <= tajo_width * 0.5 + en.radius and absf(dy) < tajo_height + en.radius:
				hit.append(en)
				tajo_hits += 1
				ctrl._report(en, en.apply_area_damage(tajo_damage, at), en.global_position + Vector3(0, 0.9, 0), "katana", from)
				if Fx.instance:
					Fx.instance.burst(en.global_position + Vector3(0, en.radius, 0), Color(1.0, 0.4, 0.1), 8, 6.0)
		var q := PhysicsRayQueryParameters3D.create(at, at + dir * (tajo_speed * delta + 0.4), WeaponController.LAYER_WORLD)
		var wall := not node.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		if d >= tajo_range or wall:
			if Fx.instance:
				Fx.instance.burst(at, Color(1.0, 0.4, 0.1), 8, 5.0)
			node.queue_free()
			_tajo_list.erase(t)


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	_ctrl = ctrl
	_tick_tajos(ctrl, delta)
	_since += delta
	if _pause > 0.0:
		_pause -= delta
		if _pause < 0.00001:
			if cur and ctrl.cooldown <= 0.0:
				ctrl.cooldown = minf(_pause, 0.0)
			_pause = 0.0
	# Mantener el dedo sigue el combo en orden; levantarlo lo detiene tras el golpe actual.
	if cur and held and ctrl.cooldown <= 0.0 and _since + delta >= fire_interval() and can_fire():
		ctrl.cooldown += fire_interval()
		ctrl.shots_fired += 1
		fire(ctrl)
		Sfx.play(sound, 1.0 + last_step * 0.08)
		if ctrl.player:
			ctrl.player.add_shake(kick)
		ctrl.fired.emit(ctrl.current)
	_swing = maxf(_swing - delta * 5.0, 0.0)


func view_model_tick(_delta: float, _firing: bool) -> void:
	if not is_instance_valid(_blade):
		return
	var s := _swing * _swing
	var st := last_step
	# Pose de cada golpe: horizontal derecha→izquierda, vuelta, vertical y estocada con giro.
	var rot := Vector3(-0.9, 0.0, 0.0)
	var pos := Vector3.ZERO
	match st:
		0:
			rot = Vector3(-1.45, lerpf(-1.3, 1.1, 1.0 - s), 0.0) if s > 0.0 else rot
		1:
			rot = Vector3(-1.45, lerpf(1.1, -1.3, 1.0 - s), 0.0) if s > 0.0 else rot
		2:
			rot = Vector3(lerpf(0.3, -1.8, 1.0 - s), 0.0, 0.0) if s > 0.0 else rot
		3:
			rot = Vector3(-1.57, 0.0, (1.0 - s) * TAU) if s > 0.0 else rot
			pos = Vector3(0, 0, -0.25 * s)
	_blade.rotation = _blade.rotation.lerp(rot, 0.6)
	_blade.position = pos
	if is_instance_valid(_trail):
		_trail.visible = _swing > 0.25
		_trail.rotation.z = 0.0 if st < 2 else PI * 0.5
		_trail.scale = Vector3(1.0 + (1.0 - _swing), 1.0, 1.0)
		_trail_mat.albedo_color = Color(1.0, 0.35 + 0.3 * _swing, 0.1, 0.6 * _swing)
	if _edge_mat:
		var hot := 1.2 + 1.5 * _swing
		_edge_mat.albedo_color = Color(1.0 * hot, 0.22 * hot, 0.05 * hot)


func hud_meter() -> float:
	return clampf(_ctrl.player.stamina / Player.STAMINA_MAX, 0.0, 1.0) if _ctrl and _ctrl.player else 1.0


func hud_meter_color() -> Color:
	return color if _stamina_ok(_ctrl) else Color(0.45, 0.45, 0.45)


func ammo_text() -> String:
	return "GOLPE %d/4" % (step + 1)


func build_view_model(root: Node3D) -> void:
	vm = root
	var dark := Art.plate(Color(0.04, 0.035, 0.04), 0.2, 0.8)
	var wrap := Art.plate(Color(0.25, 0.03, 0.03), 0.1, 0.9)
	var gold := Art.plate(Color(0.35, 0.22, 0.1), 0.8, 0.35)
	_edge_mat = StandardMaterial3D.new()
	_edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_edge_mat.albedo_color = Color(1.6, 0.35, 0.08)
	var core := Art.glow(Color(1.0, 0.75, 0.35), 1.6)
	_blade = Node3D.new()
	root.add_child(_blade)
	# Mango largo y oscuro con el trenzado en rombos.
	Art.tube(_blade, 0.018, 0.24, Vector3(0, 0.02, 0.0), dark, 6).rotation = Vector3.ZERO
	for k in 4:
		Art.part(_blade, LowPoly.block(Vector3(0.04, 0.025, 0.04), 0.012, 0.9), Vector3(0, -0.07 + k * 0.05, 0), wrap, Vector3(0, PI / 4.0, 0))
	Art.part(_blade, LowPoly.block(Vector3(0.03, 0.03, 0.03), 0.01, 0.6), Vector3(0, -0.115, 0), gold)
	# Tsuba (guarda) octogonal.
	Art.part(_blade, LowPoly.loft([[0.0, 0.055, 0.045], [0.012, 0.055, 0.045]], 0.025), Vector3(0, 0.14, 0), gold)
	# Hoja curva al rojo vivo: varias piezas que se van curvando y estrechando hasta la punta.
	var segs := 6
	var y := 0.155
	var z := 0.0
	for k in segs:
		var t := float(k) / segs
		var w := lerpf(0.032, 0.02, t)
		var h := 0.115
		var piece := Art.part(_blade, LowPoly.block(Vector3(0.008, h, w), 0.003, 0.95), Vector3(0, y + h * 0.5, z), _edge_mat, Vector3(-t * 0.3, 0, 0))
		piece.name = "hoja_%d" % k
		Art.part(_blade, LowPoly.block(Vector3(0.011, h, w * 0.35), 0.002, 0.95), Vector3(0, y + h * 0.5, z - w * 0.4), core, Vector3(-t * 0.3, 0, 0))
		y += h * cos(t * 0.3)
		z -= h * sin(t * 0.3)
	Art.part(_blade, LowPoly.spike(0.016, 0.09, 3, 0.2), Vector3(0, y, z), _edge_mat, Vector3(-0.35, 0, 0))
	_blade.rotation = Vector3(-0.9, 0, 0)
	# Rastro de fuego del tajo (una cinta curva que brilla y se desvanece).
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.albedo_color = Color(1.0, 0.5, 0.1, 0.6)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.62
	tm.rings = 16
	tm.ring_segments = 3
	_trail = Art.part(root, tm, Vector3(-0.2, 0.15, -0.55), _trail_mat, Vector3(PI / 2.0 - 0.2, 0, 0), Vector3(1, 0.2, 0.5))
	_trail.visible = false


func stats() -> Array:
	return [["Daño", 0.75, "%d / %d / %d / %d en combo" % damage.map(roundi)],
		["Cadencia", 0.8, "4 tajos en ~%.2f s" % (swing_gap * 4.0)],
		["Alcance", reach / 4.0, "%.1f m, arco amplio" % reach],
		["Estamina", 0.5, "%s por golpe, sin munición" % num(stamina_cost)],
		["Tajo infernal", 0.8, "especial: media luna de fuego, %d de daño, atraviesa; cada %s s" % [roundi(tajo_damage), num(tajo_cooldown)]]]
