class_name CanonVoltaico
extends Weapon
## Cañón eléctrico pesado: un toque suelta una descarga instantánea que atraviesa a TODOS
## los enemigos en línea con muchísimo daño. Cada disparo vacía su batería, que se recarga
## sola en unos 3,5 s (barra de energía junto a la mira): cadencia muy baja.

const DAMAGE := 200.0
const RANGE := 250.0
const BEAM_LIFE := 0.3
const SEGMENTS := 10          # trozos del rayo en zigzag (electricidad)
const SHOCK_TIME := 0.6       # chispas sobre los enemigos alcanzados

var pierced_last := 0
var _bolt: Array[MeshInstance3D] = []
var _core: MeshInstance3D
var _beam_from := Vector3.ZERO
var _beam_to := Vector3.ZERO
var _beam_life := 0.0
var _jitter_t := 0.0
var _shocked: Array = []      # [enemigo, tiempo restante]
var _core_mat: StandardMaterial3D
var _coil_mat: StandardMaterial3D
var _flash: MeshInstance3D
var _flash_t := 0.0
var _was_ready := true


func _init() -> void:
	display_name = "Cañón voltaico"
	description = "Descarga eléctrica que atraviesa a todos los enemigos en línea. Vacía su batería en cada disparo."
	color = Color(0.25, 0.65, 1.0)
	automatic = false
	fire_rate = 1.0
	sound = "volt_shot"
	kick = 0.45
	two_handed = true
	uses_energy = true
	energy_per_shot = 1.0
	energy_regen = 0.3
	energy_regen_delay = 0.2
	shape = [Vector2(-1.0, -0.15), Vector2(-0.4, -0.3), Vector2(1.0, -0.3), Vector2(1.0, 0.0),
		Vector2(0.1, 0.05), Vector2(0.0, 0.25), Vector2(-0.35, 0.25), Vector2(-0.45, 0.05), Vector2(-1.0, 0.25)]


## Solo dispara con la batería llena.
func has_ammo() -> bool:
	return energy >= 0.999


func fire(ctrl: WeaponController) -> void:
	var dir := ctrl.aim_dir()
	var origin := ctrl.camera.global_position
	var space := ctrl.get_world_3d().direct_space_state
	var ex: Array = [ctrl.player.get_rid()]
	var end := origin + dir * RANGE
	pierced_last = 0
	for guard in 16:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * RANGE, WeaponController.HIT_MASK)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		ctrl.damage_hit(hit, DAMAGE)
		if hit["collider"] is Enemy:
			pierced_last += 1
			ex.append(hit["rid"])
			_shocked.append([hit["collider"], SHOCK_TIME])
			continue
		end = hit["position"]
		break
	_beam_from = ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.12, -0.1, -0.9)
	_beam_to = end
	_beam_life = BEAM_LIFE
	_jitter_t = 0.0
	_flash_t = 0.12
	_ensure_beam(ctrl)
	_layout_beam()
	if Fx.instance:
		Fx.instance.burst(end, color, 8, 8.0)
	_was_ready = false


func tick(ctrl: WeaponController, delta: float, _held: bool, cur: bool) -> void:
	if _beam_life > 0.0:
		_beam_life -= delta
		_jitter_t -= delta
		if _jitter_t <= 0.0:
			_jitter_t = 0.04
			_layout_beam()
		elif is_instance_valid(_core):
			_place(_core, _beam_from, _beam_to, clampf(_beam_life / BEAM_LIFE, 0.15, 1.0))
		for m in _bolt:
			if is_instance_valid(m):
				m.visible = _beam_life > 0.0
		if is_instance_valid(_core):
			_core.visible = _beam_life > 0.0
	# Chispas eléctricas sobre los enemigos alcanzados (pocas: barato en móvil).
	for s in _shocked:
		s[1] -= delta
		var e = s[0]
		if is_instance_valid(e) and Fx.instance and randf() < 0.35:
			Fx.instance.spark((e as Node3D).global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.6), randf_range(-0.4, 0.4)), Color(0.5, 0.8, 1.0), 0.8)
	_shocked = _shocked.filter(func(s): return s[1] > 0.0 and is_instance_valid(s[0]))
	# Avisa con un pitido al volver a estar cargado.
	if has_ammo() and not _was_ready:
		_was_ready = true
		if cur:
			Sfx.play("volt_ready", 1.0, -6.0)
	_flash_t = maxf(_flash_t - delta, 0.0)
	if is_instance_valid(_flash):
		_flash.visible = _flash_t > 0.0
		_flash.scale = Vector3.ONE * (1.0 + (0.12 - _flash_t) * 3.0)
	if _core_mat:
		_core_mat.emission_energy_multiplier = 0.4 + 3.0 * energy * energy + (1.5 if has_ammo() else 0.0)
	if _coil_mat:
		_coil_mat.emission_energy_multiplier = 0.3 + 2.0 * energy


func _ensure_beam(ctrl: WeaponController) -> void:
	if not _bolt.is_empty() and is_instance_valid(_bolt[0]):
		return
	_bolt.clear()
	var mesh := ProjectilePool.glow_mesh(Color(0.6, 0.85, 1.0), Vector3(0.035, 0.035, 1.0))
	for i in SEGMENTS:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ctrl.add_child(m)
		_bolt.append(m)
	_core = MeshInstance3D.new()
	_core.mesh = ProjectilePool.glow_mesh(Color(0.25, 0.55, 1.0), Vector3(0.12, 0.12, 1.0))
	_core.top_level = true
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ctrl.add_child(_core)


## Coloca el rayo: un núcleo recto y un zigzag que cambia cada pocos fotogramas.
func _layout_beam() -> void:
	if _bolt.is_empty() or not is_instance_valid(_bolt[0]):
		return
	var a := _beam_from
	var b := _beam_to
	var d := b - a
	if d.length() < 0.1:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var side := d.normalized().cross(up).normalized()
	var up2 := side.cross(d.normalized())
	var prev := a
	for i in SEGMENTS:
		var t := float(i + 1) / SEGMENTS
		var p := a + d * t
		if i < SEGMENTS - 1:
			p += side * randf_range(-0.35, 0.35) + up2 * randf_range(-0.35, 0.35)
		_place(_bolt[i], prev, p, 1.0)
		prev = p
	# El núcleo se va estrechando mientras se apaga.
	_place(_core, a, b, clampf(_beam_life / BEAM_LIFE, 0.15, 1.0))


## Estira una malla de 1 m (eje z) entre dos puntos. width escala el grosor.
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
	var steel := Art.plate(Color(0.1, 0.1, 0.12), 0.7, 0.4)
	var dark := Art.plate(Color(0.04, 0.04, 0.05), 0.3, 0.7)
	_core_mat = Art.glow(Color(0.25, 0.6, 1.0), 2.0)
	_coil_mat = Art.glow(Color(0.45, 0.8, 1.0), 1.5)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))   # empuñadura
	Art.box(root, Vector3(0.12, 0.12, 0.34), Vector3(0, 0.08, -0.12), steel)                      # cuerpo
	Art.box(root, Vector3(0.06, 0.06, 0.16), Vector3(0, 0.08, -0.12), _core_mat)                  # núcleo (visible por los lados)
	Art.box(root, Vector3(0.124, 0.03, 0.18), Vector3(0, 0.08, -0.12), dark)
	# Dos raíles paralelos con bobinas.
	for x in [-0.035, 0.035]:
		Art.box(root, Vector3(0.022, 0.05, 0.5), Vector3(x, 0.08, -0.52), steel)
	for k in 4:
		Art.box(root, Vector3(0.11, 0.022, 0.03), Vector3(0, 0.11, -0.35 - k * 0.1), _coil_mat)
		Art.box(root, Vector3(0.11, 0.022, 0.03), Vector3(0, 0.05, -0.35 - k * 0.1), _coil_mat)
	Art.box(root, Vector3(0.05, 0.07, 0.12), Vector3(0, 0.17, -0.05), dark)                       # batería
	Art.box(root, Vector3(0.052, 0.012, 0.1), Vector3(0, 0.205, -0.05), _core_mat)
	_flash = MeshInstance3D.new()
	_flash.mesh = ProjectilePool.glow_mesh(Color(0.7, 0.9, 1.0), Vector3(0.045, 0, 0), true)
	_flash.position = Vector3(0, 0.08, -0.8)
	_flash.visible = false
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_flash)


func stats() -> Array:
	return [["Daño", 1.0, "%d, atraviesa a todos los enemigos" % DAMAGE],
		["Cadencia", 0.08, "1 disparo cada ~%.1f s" % (energy_regen_delay + 1.0 / energy_regen)],
		["Alcance", 1.0, "%d m" % RANGE],
		["Munición", 0.5, "batería que se recarga sola"]]
