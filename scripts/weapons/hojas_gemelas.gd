class_name HojasGemelas
extends Weapon
## Hojas gemelas infernales (arma 8 del arsenal oficial). Dos cuchillas acopladas a los
## antebrazos: tajos rapidísimos alternando derecha e izquierda; mantener el dedo encadena.
## Botón ESPECIAL: lanza hacia delante las cuatro púas de las dos hojas (hieren a lo que
## atraviesan). Pulsar otra vez las hace volver al jugador, y en el regreso también hieren.
## Cuando han vuelto todas, la habilidad entra en recarga (6 s).

enum Spikes { READY, OUT, RETURNING, COOLDOWN }

## Valores ajustables.
var damage := 21.0
var reach := 2.7
var arc_deg := 95.0
var slash_rate := 7.0
var spike_damage := 32.0
var spike_speed := 42.0
var spike_range := 22.0
var return_speed := 46.0
var spike_cooldown := 6.0
var auto_return := 5.0          # si no las recoges, vuelven solas

var state := Spikes.READY
var cooldown_left := 0.0
var slashes := 0
var spike_hits := 0
var return_hits := 0
var last_hits := 0
var _side := 1.0
var _swing := 0.0
var _since := 99.0
var _out_t := 0.0
var _spk: Array[MeshInstance3D] = []      # púas en vuelo (mundo)
var _spk_pos: Array[Vector3] = []
var _spk_vel: Array[Vector3] = []
var _spk_stuck: Array[bool] = []
var _spk_hit: Array = []                  # enemigos ya heridos en este tramo
var _held_spikes: Array[Node3D] = []      # púas montadas en las hojas
var _blade_r: Node3D
var _blade_l: Node3D
var _rune_mat: StandardMaterial3D


func _init() -> void:
	display_name = "Hojas gemelas"
	category = "cuerpo"
	description = "Dos cuchillas en los antebrazos, tajos rapidísimos. Especial: lanza sus 4 púas y vuelve a llamarlas."
	color = Color(1.0, 0.5, 0.1)
	automatic = false
	_derive()
	sound = "blade"
	kick = 0.03
	dual = true
	has_special = true
	shape = [Vector2(-1.0, -0.6), Vector2(-0.1, -0.15), Vector2(-0.1, -0.6), Vector2(1.0, -0.05),
		Vector2(-0.1, 0.6), Vector2(-0.1, 0.15), Vector2(-1.0, 0.6), Vector2(-0.6, 0.0)]


func _derive() -> void:
	fire_rate = slash_rate


func base_rate() -> float:
	return original("slash_rate")


func look_mounts(_root: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = [_blade_r]
	if is_instance_valid(_blade_l):
		out.append(_blade_l)
	return out


func can_fire() -> bool:
	return true


func special_ready() -> bool:
	return state == Spikes.READY or state == Spikes.OUT


func special_label() -> String:
	match state:
		Spikes.OUT:
			return "RECOGER"
		Spikes.RETURNING:
			return "VOLVIENDO"
		Spikes.COOLDOWN:
			return "%.0f s" % ceilf(cooldown_left)
	return "LANZAR"


func special_pressed(ctrl: WeaponController) -> void:
	if state == Spikes.READY:
		_launch(ctrl)
	elif state == Spikes.OUT:
		_recall()


func fire(ctrl: WeaponController) -> void:
	var hits := ctrl.melee_sweep(reach, arc_deg, damage, 2.0, 0.0)
	last_hits = hits.size()
	slashes += 1
	_side = -_side
	_swing = 1.0
	_since = 0.0


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	_since += delta
	if cur and held and ctrl.cooldown <= 0.0 and _since + delta >= fire_interval():
		ctrl.cooldown += fire_interval()
		ctrl.shots_fired += 1
		fire(ctrl)
		Sfx.play(sound, 1.0 + (0.1 if _side > 0.0 else 0.0))
		ctrl.fired.emit(ctrl.current)
	_swing = maxf(_swing - delta * 9.0, 0.0)
	match state:
		Spikes.OUT:
			_out_t += delta
			_fly_out(ctrl, delta)
			if _out_t >= auto_return:
				_recall()
		Spikes.RETURNING:
			_fly_back(ctrl, delta)
		Spikes.COOLDOWN:
			cooldown_left = maxf(cooldown_left - delta, 0.0)
			if cooldown_left <= 0.0:
				state = Spikes.READY
				Sfx.play("volt_ready", 1.4, -8.0)


func _ensure_spikes(ctrl: WeaponController) -> void:
	if not _spk.is_empty() and is_instance_valid(_spk[0]):
		return
	_spk.clear()
	var mesh := LowPoly.spike(0.05, 0.42, 4)
	var steel := Art.plate(Color(0.2, 0.19, 0.2), 0.85, 0.3)
	var glow := Art.glow(Color(1.0, 0.5, 0.1), 1.6)
	for i in 4:
		var root := MeshInstance3D.new()
		root.top_level = true
		root.visible = false
		ctrl.add_child(root)
		Art.part(root, mesh, Vector3(0, 0, 0.2), steel, Vector3(-PI / 2.0, 0, 0))
		Art.box(root, Vector3(0.02, 0.02, 0.3), Vector3(0, 0.035, 0.05), glow)
		_spk.append(root)
	_spk_pos.resize(4)
	_spk_vel.resize(4)
	_spk_stuck.resize(4)
	_spk_hit.resize(4)


func _launch(ctrl: WeaponController) -> void:
	_ensure_spikes(ctrl)
	state = Spikes.OUT
	_out_t = 0.0
	var b := ctrl.camera.global_transform.basis
	var eye := ctrl.camera.global_position
	var aim := ctrl.aim_dir()
	for i in 4:
		var sx := -1.0 if i < 2 else 1.0
		var sy := -1.0 if i % 2 == 0 else 1.0
		_spk_pos[i] = eye + b.x * sx * 0.25 + b.y * (sy * 0.05 - 0.15) + aim * 0.6
		var dir := (aim + b.x * sx * 0.035 + b.y * sy * 0.02).normalized()
		_spk_vel[i] = dir * spike_speed
		_spk_stuck[i] = false
		_spk_hit[i] = []
		_spk[i].visible = true
		_orient(i)
	Sfx.play("blade_launch")


func _recall() -> void:
	state = Spikes.RETURNING
	for i in 4:
		_spk_hit[i] = []
		_spk_stuck[i] = false
	Sfx.play("blade_return")


func _fly_out(ctrl: WeaponController, delta: float) -> void:
	var eye := ctrl.camera.global_position
	var space := ctrl.get_world_3d().direct_space_state
	for i in 4:
		if _spk_stuck[i]:
			continue
		var from := _spk_pos[i]
		var to := from + _spk_vel[i] * delta
		var q := PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			to = hit["position"]
			_spk_stuck[i] = true
			if Fx.instance:
				Fx.instance.spark(to, Color(1.0, 0.6, 0.2), 1.0)
		elif to.distance_to(eye) >= spike_range:
			_spk_stuck[i] = true   # se queda flotando al final de su alcance
		_damage_along(ctrl, i, from, to, false)
		_spk_pos[i] = to
		_orient(i)


func _fly_back(ctrl: WeaponController, delta: float) -> void:
	var home := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0, -0.2, -0.3)
	var back := 0
	for i in 4:
		if not _spk[i].visible:
			back += 1
			continue
		var from := _spk_pos[i]
		var d := home - from
		var step := return_speed * delta
		var to := home if d.length() <= step else from + d.normalized() * step
		_spk_vel[i] = -d.normalized() * return_speed   # la punta mira hacia fuera al volver
		_damage_along(ctrl, i, from, to, true)
		_spk_pos[i] = to
		_orient(i)
		if to.distance_to(home) < 0.05:
			_spk[i].visible = false
			back += 1
	if back >= 4:
		state = Spikes.COOLDOWN
		cooldown_left = spike_cooldown


## Hiere una vez por tramo a cada enemigo que la púa atraviesa.
func _damage_along(ctrl: WeaponController, i: int, a: Vector3, b: Vector3, returning: bool) -> void:
	for e in ctrl.get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or not en.alive or (_spk_hit[i] as Array).has(en):
			continue
		var c := en.global_position + Vector3(0, 0.9, 0)
		var ab := b - a
		var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var closest := a + ab * t
		if closest.distance_to(c) <= en.radius + 0.5:
			(_spk_hit[i] as Array).append(en)
			ctrl._report(en, en.apply_area_damage(spike_damage, closest), closest, "hojas", a)
			if returning:
				return_hits += 1
			else:
				spike_hits += 1
			Sfx.play("hit", 1.2, -4.0)


func _orient(i: int) -> void:
	var v := _spk_vel[i]
	if v.length() < 0.01:
		return
	var up := Vector3.UP if absf(v.normalized().y) < 0.95 else Vector3.RIGHT
	_spk[i].global_transform = Transform3D(Basis.looking_at(v, up), _spk_pos[i])


func on_unequip(_ctrl: WeaponController) -> void:
	# Si cambias de arma con las púas fuera, vuelven solas.
	if state == Spikes.OUT:
		_recall()


func view_model_tick(_delta: float, _firing: bool) -> void:
	var s := _swing * _swing
	if is_instance_valid(_blade_r):
		var r := s if _side > 0.0 else 0.0
		_blade_r.rotation = Vector3(-0.2 - r * 0.6, r * 1.1, -r * 0.5)
	if is_instance_valid(_blade_l):
		var l := s if _side < 0.0 else 0.0
		_blade_l.rotation = Vector3(-0.2 - l * 0.6, -l * 1.1, l * 0.5)
	var mounted := state == Spikes.READY or state == Spikes.COOLDOWN
	for n in _held_spikes:
		if is_instance_valid(n):
			n.visible = mounted
			n.scale = Vector3.ONE * (1.0 if state == Spikes.READY else clampf(1.0 - cooldown_left / spike_cooldown, 0.2, 1.0))
	if _rune_mat:
		var k := 1.4 if state == Spikes.READY else 0.6
		_rune_mat.albedo_color = Color(1.0, 0.5, 0.1) * (k + _swing)


func hud_meter() -> float:
	if state == Spikes.COOLDOWN:
		return 1.0 - cooldown_left / spike_cooldown
	return 1.0 if state == Spikes.READY else 0.0


func ammo_text() -> String:
	return "PÚAS: " + special_label()


## Una hoja larga acoplada al antebrazo, con dos púas montadas y grabados naranjas.
func _build_blade(parent: Node3D, side: float) -> Node3D:
	var steel := Art.plate(Color(0.17, 0.16, 0.17), 0.85, 0.3)
	var dark := Art.plate(Color(0.05, 0.05, 0.055), 0.3, 0.7)
	var b := Node3D.new()
	parent.add_child(b)
	# Brazalete facetado sobre el antebrazo.
	Art.part(b, LowPoly.loft([[0.0, 0.055, 0.05], [0.22, 0.05, 0.045]], 0.02, 0.004, 61), Vector3(0, 0.0, 0.18), dark, Vector3(-PI / 2.0, 0, 0))
	for k in 3:
		Art.box(b, Vector3(0.1, 0.006, 0.012), Vector3(0, 0.052, 0.12 - k * 0.06), _rune_mat, Vector3(0, side * 0.6 * (1 if k % 2 == 0 else -1), 0))
	# Hoja larga y afilada que sale por delante del puño, curvada hacia fuera.
	Art.part(b, LowPoly.loft([[0.0, 0.012, 0.04], [0.3, 0.008, 0.032], [0.5, 0.004, 0.004]], 0.006), Vector3(side * 0.03, 0.02, -0.02), steel, Vector3(-PI / 2.0, side * 0.12, 0))
	Art.box(b, Vector3(0.004, 0.006, 0.4), Vector3(side * 0.03 + side * 0.012, 0.02, -0.22), _rune_mat, Vector3(0, side * 0.12, 0))
	# Dos púas montadas (se lanzan con el especial).
	for k in 2:
		var p := Node3D.new()
		p.position = Vector3(side * 0.055, 0.035 - k * 0.04, -0.03)
		b.add_child(p)
		Art.part(p, LowPoly.spike(0.016, 0.16, 4), Vector3.ZERO, steel, Vector3(-PI / 2.0, 0, 0))
		_held_spikes.append(p)
	return b


func build_view_model(root: Node3D) -> void:
	vm = root
	_held_spikes.clear()
	_rune_mat = StandardMaterial3D.new()
	_rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rune_mat.albedo_color = Color(1.4, 0.7, 0.14)
	_blade_r = _build_blade(root, 1.0)
	var left: Node3D = root.get_meta("left") if root.has_meta("left") else null
	if left:
		_blade_l = _build_blade(left, -1.0)


func stats() -> Array:
	return [["Daño", 0.4, "%d por tajo, alternando hojas" % roundi(damage)],
		["Cadencia", 1.0, "%s tajos/s" % num(slash_rate)],
		["Púas", 0.7, "4 × %d al ir y al volver (hasta %.0f m)" % [roundi(spike_damage), spike_range]],
		["Recarga", 0.3, "%s s tras recoger las púas" % num(spike_cooldown)]]
