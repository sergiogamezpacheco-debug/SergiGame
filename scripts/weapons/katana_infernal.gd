class_name KatanaInfernal
extends Weapon
## Espada samurái infernal (arma 2 del arsenal oficial). Katana al rojo vivo con un combo
## fijo de cuatro golpes que salen en orden mientras mantienes el dedo:
##   1. tajo horizontal, 2. tajo de vuelta, 3. tajo vertical, 4. estocada giratoria.
## Levantar el dedo detiene el combo después del golpe en curso (1, 2, 3 o 4).
## Cada golpe te impulsa hacia delante, deja un rastro de fuego y gasta ESTAMINA:
## no tiene munición ni recarga, su límite es la estamina.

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
	description = "Combo fijo de cuatro tajos de fuego que te impulsan hacia delante. Gasta estamina, no munición."
	color = Color(1.0, 0.2, 0.08)
	automatic = false
	fire_rate = 1.0 / 0.2
	sound = "katana"
	kick = 0.07
	shape = [Vector2(-1.0, 0.05), Vector2(-0.75, -0.08), Vector2(-0.62, -0.3), Vector2(-0.55, -0.08),
		Vector2(0.75, -0.06), Vector2(1.0, 0.06), Vector2(0.75, 0.08), Vector2(-0.55, 0.12), Vector2(-0.62, 0.3), Vector2(-0.75, 0.12)]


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
			ctrl._report(en, en.apply_area_damage(trail_burn, en.global_position + Vector3(0, 1, 0)))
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
		_pause = combo_pause


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	_ctrl = ctrl
	_since += delta
	_pause = maxf(_pause - delta, 0.0)
	# Mantener el dedo sigue el combo en orden; levantarlo lo detiene tras el golpe actual.
	if cur and held and ctrl.cooldown <= 0.0 and _since >= swing_gap and can_fire():
		ctrl.cooldown += swing_gap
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
	return [["Daño", 0.75, "%d / %d / %d / %d en combo" % [damage[0], damage[1], damage[2], damage[3]]],
		["Cadencia", 0.8, "4 tajos en ~%.1f s" % (swing_gap * 4.0)],
		["Alcance", reach / 4.0, "%.1f m, arco amplio" % reach],
		["Estamina", 0.5, "%d por golpe, sin munición" % stamina_cost]]
