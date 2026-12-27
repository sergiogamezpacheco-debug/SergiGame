class_name InfiernoLiquido
extends Weapon
## Infierno líquido (arma 7 del arsenal oficial). Lanzallamas industrial que no suelta un
## chorrito: cada toque escupe una LLAMARADA enorme y ancha que cubre una zona delante del
## jugador y alcanza a varios enemigos a la vez. Daño inicial alto, los deja INMOVILIZADOS
## mientras arden (sin empujarlos) y luego siguen quemándose unos segundos.
## Alcance corto-medio y menos eficaz contra blindados. La presión tarda 5 s en volver.

## Valores ajustables.
var initial_damage := 48.0
var burn_dps := 12.0
var burn_time := 3.0
var stun_time := 1.5
var flame_range := 11.0
var cone_deg := 70.0            # ancho total de la llamarada
var armored_mult := 0.55        # contra blindados (además de su blindaje)
var recharge_secs := 5.0

const PUFFS := 16
const BLAST_TIME := 0.55

var burning: Array = []         # [enemigo, tiempo restante, acumulador]
var last_hits: Array = []
var blasts := 0
var _puffs: Array[MeshInstance3D] = []
var _puff_dir: Array[Vector3] = []
var _puff_mats: Array[StandardMaterial3D] = []
var _blast_t := 0.0
var _blast_from := Vector3.ZERO
var _blast_basis := Basis()
var _light: OmniLight3D
var _pilot: MeshInstance3D
var _gauge: Node3D
var _recoil := 0.0


func _init() -> void:
	display_name = "Infierno líquido"
	description = "Llamarada gigante que alcanza a varios a la vez, los inmoviliza y los deja ardiendo. Corto alcance."
	color = Color(1.0, 0.4, 0.05)
	automatic = false
	fire_rate = 1.0
	sound = "flame"
	kick = 0.3
	two_handed = true
	uses_energy = true
	energy_per_shot = 1.0
	energy_regen_delay = 0.0
	_derive()
	shape = [Vector2(-1.0, -0.25), Vector2(0.4, -0.25), Vector2(0.6, -0.15), Vector2(1.0, -0.2), Vector2(1.0, 0.2),
		Vector2(0.6, 0.15), Vector2(0.3, 0.6), Vector2(-0.5, 0.6), Vector2(-0.6, 0.25), Vector2(-1.0, 0.25)]


func _derive() -> void:
	energy_regen = 1.0 / recharge_secs


func has_ammo() -> bool:
	return energy >= 0.999


func is_burning(e: Enemy) -> bool:
	for b in burning:
		if b[0] == e:
			return true
	return false


func fire(ctrl: WeaponController) -> void:
	blasts += 1
	last_hits.clear()
	var eye := ctrl.camera.global_position
	var fwd := ctrl.aim_dir()
	var cos_half := cos(deg_to_rad(cone_deg * 0.5))
	var space := ctrl.get_world_3d().direct_space_state
	for e in ctrl.get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or not en.alive:
			continue
		var c := en.global_position + Vector3(0, 0.9, 0)
		var to := c - eye
		var d := to.length() - en.radius
		if d > flame_range:
			continue
		if d > 0.8 and to.normalized().dot(fwd) < cos_half:
			continue
		var q := PhysicsRayQueryParameters3D.create(eye, c, WeaponController.LAYER_WORLD)
		if not space.intersect_ray(q).is_empty():
			continue
		var mult := armored_mult if (en.armor_multiplier < 1.0 or en.heavy) else 1.0
		ctrl._report(en, en.apply_area_damage(initial_damage * mult, c), c - to.normalized() * en.radius, "infierno")
		if en.alive:
			en.immobilize(stun_time)
			_ignite(en)
		last_hits.append(en)
	for t in ctrl.get_tree().get_nodes_in_group("targets"):
		var tp := (t as Node3D).global_position
		if tp.distance_to(eye) <= flame_range and (tp - eye).normalized().dot(fwd) > cos_half and t.on_hit():
			ctrl.target_hit.emit(t)
	_start_blast(ctrl)
	_recoil = 1.0


func _ignite(e: Enemy) -> void:
	for b in burning:
		if b[0] == e:
			b[1] = burn_time
			return
	burning.append([e, burn_time, 0.0])


func prepare(ctrl: WeaponController) -> void:
	if _puffs.is_empty() or not is_instance_valid(_puffs[0]):
		_puffs.clear()
		_puff_dir.clear()
		_puff_mats.clear()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 6
		sm.rings = 3
		for i in PUFFS:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = m
			mi.top_level = true
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ctrl.add_child(mi)
			_puffs.append(mi)
			_puff_dir.append(Vector3.ZERO)
			_puff_mats.append(m)
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.5, 0.15)
		_light.omni_range = 12.0
		_light.shadow_enabled = false
		_light.top_level = true
		_light.visible = false
		ctrl.add_child(_light)


func _start_blast(ctrl: WeaponController) -> void:
	prepare(ctrl)
	_blast_t = BLAST_TIME
	_blast_from = ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.1, -0.15, -0.9)
	_blast_basis = ctrl.camera.global_transform.basis
	var half := deg_to_rad(cone_deg * 0.5)
	for i in PUFFS:
		var yaw := randf_range(-half, half) * 0.9
		var pitch := randf_range(-half, half) * 0.35
		_puff_dir[i] = (_blast_basis * Vector3(sin(yaw), sin(pitch), -cos(yaw)).normalized()) * randf_range(0.7, 1.0)


func tick(ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	# Quemadura: daño por segundo a cada enemigo en llamas.
	for b in burning:
		b[1] -= delta
		# Se comprueba antes de asignar: al reiniciar el nivel el enemigo puede estar ya borrado.
		var en: Enemy = b[0] if is_instance_valid(b[0]) else null
		if en == null or not en.alive:
			b[1] = 0.0
			continue
		b[2] += delta
		if b[2] >= 0.25:
			b[2] -= 0.25
			var mult := armored_mult if (en.armor_multiplier < 1.0 or en.heavy) else 1.0
			ctrl._report(en, en.apply_area_damage(burn_dps * 0.25 * mult, en.global_position + Vector3(0, 1, 0)), en.global_position + Vector3(0, 1, 0), "quemadura")
			if Fx.instance:
				Fx.instance.spark(en.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.6), randf_range(-0.4, 0.4)), Color(1.0, 0.45, 0.08), 1.2)
	burning = burning.filter(func(b): return b[1] > 0.0 and is_instance_valid(b[0]))
	# Llamarada: bolas de fuego que se abren en abanico, de blanco a naranja y rojo.
	if _blast_t > 0.0:
		_blast_t = maxf(_blast_t - delta, 0.0)
		var k := 1.0 - _blast_t / BLAST_TIME
		for i in _puffs.size():
			var m := _puffs[i]
			if not is_instance_valid(m):
				continue
			var lag := float(i % 4) * 0.08
			var kk := clampf((k - lag) / (1.0 - lag), 0.0, 1.0)
			m.visible = _blast_t > 0.0 and kk > 0.0
			m.global_position = _blast_from + _puff_dir[i] * flame_range * (0.15 + 0.85 * kk)
			m.scale = Vector3.ONE * (0.4 + 2.6 * kk)
			var c := Color(1.0, 0.95, 0.7).lerp(Color(1.0, 0.45, 0.05), clampf(kk * 1.6, 0.0, 1.0)).lerp(Color(0.8, 0.08, 0.02), clampf(kk * 2.0 - 1.0, 0.0, 1.0))
			_puff_mats[i].albedo_color = Color(c.r, c.g, c.b, 0.55 * (1.0 - kk * kk))
		if is_instance_valid(_light):
			_light.visible = true
			_light.global_position = _blast_from + (-_blast_basis.z) * 4.0
			_light.light_energy = 5.0 * (1.0 - k)
	elif is_instance_valid(_light):
		_light.visible = false
	_recoil = maxf(_recoil - delta * 3.0, 0.0)


func view_model_tick(delta: float, _firing: bool) -> void:
	if is_instance_valid(_pilot):
		_pilot.scale = Vector3.ONE * (0.8 + randf() * 0.4) * (1.0 if has_ammo() else 0.5)
	if is_instance_valid(_gauge):
		_gauge.rotation.z = lerpf(_gauge.rotation.z, -2.2 + 4.4 * energy, minf(delta * 10.0, 1.0))
	if is_instance_valid(vm):
		vm.position.z = _recoil * _recoil * 0.07
		vm.rotation.x = _recoil * _recoil * 0.15


func hud_meter() -> float:
	return energy


func hud_meter_color() -> Color:
	return color if has_ammo() else Color(0.55, 0.4, 0.3)


func ammo_text() -> String:
	return "LISTO" if has_ammo() else "%.1f s" % ((1.0 - energy) * recharge_secs)


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.2, 0.18, 0.16), 0.7, 0.4)
	var dark := Art.plate(Color(0.05, 0.045, 0.045), 0.3, 0.7)
	var rust := Art.plate(Color(0.35, 0.12, 0.05), 0.4, 0.6)
	var red := Art.plate(Color(0.55, 0.05, 0.03), 0.3, 0.5)
	var hot := Art.glow(Color(1.0, 0.45, 0.08), 1.5)
	Art.part(root, LowPoly.block(Vector3(0.05, 0.13, 0.07), 0.015, 0.85), Vector3(0, -0.04, 0.0), dark, Vector3(0.25, 0, 0))
	# Gran depósito de combustible bajo el arma, con bandas y válvula.
	Art.tube(root, 0.075, 0.3, Vector3(0, -0.04, -0.12), rust, 8)
	for z in [-0.0, -0.24]:
		Art.tube(root, 0.08, 0.025, Vector3(0, -0.04, z), dark, 8)
	Art.tube(root, 0.077, 0.04, Vector3(0, -0.04, -0.12), red, 8)
	# Cuerpo y tubo de la boquilla, ancha y abocinada.
	Art.part(root, LowPoly.block(Vector3(0.1, 0.08, 0.22), 0.025, 0.85), Vector3(0, 0.08, -0.1), steel)
	Art.tube(root, 0.035, 0.32, Vector3(0, 0.08, -0.36), steel, 8)
	Art.tube(root, 0.04, 0.09, Vector3(0, 0.08, -0.55), dark, 8, 0.075)
	for z in [-0.28, -0.42]:
		Art.tube(root, 0.045, 0.02, Vector3(0, 0.08, z), hot, 8)
	# Tubos del depósito al cañón y válvulas.
	for sx in [-1.0, 1.0]:
		Art.tube(root, 0.012, 0.36, Vector3(sx * 0.055, 0.02, -0.25), dark, 5)
	var valve := TorusMesh.new()
	valve.inner_radius = 0.02
	valve.outer_radius = 0.03
	valve.rings = 8
	valve.ring_segments = 4
	Art.part(root, valve, Vector3(0.07, 0.12, -0.05), red, Vector3(0, 0, PI / 2.0))
	Art.part(root, valve, Vector3(-0.07, 0.03, -0.25), red, Vector3(0, 0, PI / 2.0))
	# Manómetro de presión (la aguja marca la recarga).
	Art.tube(root, 0.03, 0.015, Vector3(-0.06, 0.13, -0.02), steel, 8).rotation = Vector3(0, PI / 2.0, 0)
	_gauge = Node3D.new()
	_gauge.position = Vector3(-0.07, 0.13, -0.02)
	_gauge.rotation = Vector3(0, PI / 2.0, 0)
	root.add_child(_gauge)
	Art.box(_gauge, Vector3(0.004, 0.022, 0.004), Vector3(0, 0.01, 0), hot)
	# Llama piloto en la boca.
	_pilot = MeshInstance3D.new()
	_pilot.mesh = ProjectilePool.glow_mesh(Color(0.4, 0.6, 1.0), Vector3(0.015, 0, 0), true)
	_pilot.position = Vector3(0, 0.05, -0.6)
	root.add_child(_pilot)


func stats() -> Array:
	return [["Daño", 0.7, "%d al instante + %d/s ardiendo %s s" % [roundi(initial_damage), burn_dps, num(burn_time)]],
		["Alcance", 0.35, "%s m, llamarada de %d°" % [num(flame_range), cone_deg]],
		["Control", 0.8, "inmoviliza %.1f s sin empujar" % stun_time],
		["Presión", 0.2, "1 llamarada cada %s s; floja contra blindados" % num(recharge_secs)]]
