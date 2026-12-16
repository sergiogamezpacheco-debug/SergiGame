class_name RifleRuptura
extends Weapon
## Rayo energético que hay que cargar: al apoyar el dedo de disparo empieza a cargar y el
## rayo sale solo al llegar al máximo (1 s) o al levantar el dedo si ya pasó la carga
## mínima (0,35 s). Atraviesa a todos los enemigos en línea. Munición limitada.

const CHARGE_TIME := 1.0
const MIN_CHARGE := 0.35
const DAMAGE_MIN := 40.0
const DAMAGE_MAX := 110.0
const RANGE := 200.0

var charge := 0.0
var charging := false
var pierced_last := 0
var _beam: MeshInstance3D
var _beam_life := 0.0
var _coils: StandardMaterial3D
var _ctrl: WeaponController


func _init() -> void:
	display_name = "Rifle de ruptura"
	description = "Carga y suelta un rayo que atraviesa a todos los enemigos en línea."
	color = Color(1.0, 0.2, 0.1)
	automatic = false
	fire_rate = 1.6
	sound = ""
	kick = 0.22
	two_handed = true
	mag_size = 4
	reload_time = 2.0
	reserve_max = 16
	reserve_regen = 0.25
	reserve_per_kill = 2
	shape = [Vector2(-1.0, -0.1), Vector2(-0.6, -0.25), Vector2(1.0, -0.15), Vector2(1.0, 0.05),
		Vector2(0.2, 0.1), Vector2(0.15, 0.3), Vector2(-0.3, 0.3), Vector2(-0.35, 0.1), Vector2(-1.0, 0.35)]


## La carga la lleva tick(); fire() solo se llama desde aquí (no desde el gatillo normal).
func can_fire() -> bool:
	return false


func trigger_pressed(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	if needs_reload() or reload_left > 0.0 or not has_ammo():
		return
	charging = true
	charge = 0.0
	Sfx.play("rail_charge", 1.0, -4.0)


func trigger_released(ctrl: WeaponController) -> void:
	if charging and charge >= MIN_CHARGE:
		_release(ctrl)
	charging = false
	charge = 0.0


func tick(ctrl: WeaponController, delta: float, _held: bool, is_current: bool) -> void:
	if _beam_life > 0.0:
		_beam_life -= delta
		if _beam and is_instance_valid(_beam):
			_beam.visible = _beam_life > 0.0
			_beam.scale.x = _beam_life / 0.18
			_beam.scale.y = _beam_life / 0.18
	if not is_current:
		charging = false
		charge = 0.0
	if charging:
		charge += delta
		if int(charge * 8.0) != int((charge - delta) * 8.0):
			Sfx.play("rail_charge", 1.0 + charge, -10.0)
		if charge >= CHARGE_TIME:
			_release(ctrl)
			charging = false
			charge = 0.0
	if _coils:
		_coils.emission_energy_multiplier = 0.6 + 4.0 * clampf(charge / CHARGE_TIME, 0.0, 1.0)


func hud_meter() -> float:
	return clampf(charge / CHARGE_TIME, 0.0, 1.0) if charging else -1.0


func _release(ctrl: WeaponController) -> void:
	var k := clampf((charge - MIN_CHARGE) / (CHARGE_TIME - MIN_CHARGE), 0.0, 1.0)
	fire_beam(ctrl, lerpf(DAMAGE_MIN, DAMAGE_MAX, k))
	consume()
	Sfx.play("rail")
	ctrl.player.add_shake(kick)
	ctrl.shots_fired += 1
	ctrl.fired.emit(ctrl.current)
	if reload_left > 0.0:
		ctrl.reload_started.emit(ctrl.current)


## El rayo: atraviesa enemigos (cada uno una vez) hasta chocar con el escenario.
func fire_beam(ctrl: WeaponController, damage: float) -> void:
	var dir := ctrl.aim_dir()
	var origin := ctrl.camera.global_position
	var space := ctrl.get_world_3d().direct_space_state
	var ex: Array = [ctrl.player.get_rid()]
	var end := origin + dir * RANGE
	pierced_last = 0
	for guard in 12:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * RANGE, WeaponController.HIT_MASK)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		if hit["collider"] is Enemy:
			ctrl.damage_hit(hit, damage)
			pierced_last += 1
			ex.append(hit["rid"])
			continue
		ctrl.damage_hit(hit, damage)
		end = hit["position"]
		break
	_show_beam(ctrl, end)


func _show_beam(ctrl: WeaponController, to: Vector3) -> void:
	if _beam == null or not is_instance_valid(_beam):
		_beam = MeshInstance3D.new()
		_beam.mesh = ProjectilePool.glow_mesh(Color(1.0, 0.35, 0.2), Vector3(0.08, 0.08, 1.0))
		_beam.top_level = true
		ctrl.add_child(_beam)
	var from := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.12, -0.1, -0.9)
	var len := from.distance_to(to)
	_beam.global_transform = Transform3D(Basis.looking_at(to - from, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT), (from + to) * 0.5)
	_beam.scale = Vector3(1, 1, len)
	_beam.visible = true
	_beam_life = 0.18
	if Fx.instance:
		Fx.instance.burst(to, color, 5, 6.0)


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.1, 0.09, 0.1), 0.6, 0.4)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	_coils = Art.glow(color, 0.6)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.08, 0.1, 0.3), Vector3(0, 0.07, -0.12), steel)
	Art.box(root, Vector3(0.03, 0.03, 0.5), Vector3(0, 0.08, -0.45), steel)       # cañón largo
	for k in 4:
		Art.box(root, Vector3(0.07, 0.07, 0.025), Vector3(0, 0.08, -0.3 - k * 0.08), _coils)  # bobinas
	Art.box(root, Vector3(0.04, 0.05, 0.14), Vector3(0, 0.15, -0.12), dark)       # visor


func stats() -> Array:
	return [["Daño", DAMAGE_MAX / 110.0, "%d a %d según la carga" % [DAMAGE_MIN, DAMAGE_MAX]],
		["Cadencia", 0.15, "carga de %.1f s" % CHARGE_TIME],
		["Alcance", 1.0, "%d m, atraviesa enemigos" % RANGE],
		["Munición", 0.25, "cargador %d, reserva %d" % [mag_size, reserve_max]]]
