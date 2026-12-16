class_name CanonPlasma
extends Weapon
## Fuego continuo de orbes de plasma que gasta ENERGÍA, no balas: no hay que recargar,
## la energía vuelve sola al dejar de disparar. Si se agota, se bloquea hasta recuperar
## un 35 %. Los orbes salpican un poco al estallar (daño sostenido).

const ORB_SPEED := 55.0
const DAMAGE := 13.0
const SPLASH := 1.3
const SPLASH_DAMAGE := 5.0
const POOL := 24

var pool := ProjectilePool.new()
var _glow_mat: StandardMaterial3D


func _init() -> void:
	display_name = "Cañón de plasma"
	description = "Fuego continuo de plasma. Gasta energía, que vuelve sola."
	color = Color(1.0, 0.25, 0.55)
	automatic = true
	fire_rate = 8.0
	sound = "plasma"
	kick = 0.03
	two_handed = true
	uses_energy = true
	energy_per_shot = 0.04
	energy_regen = 0.3
	energy_regen_delay = 0.5
	shape = [Vector2(-1.0, -0.25), Vector2(0.6, -0.35), Vector2(1.0, -0.1), Vector2(1.0, 0.1),
		Vector2(0.6, 0.35), Vector2(-0.2, 0.3), Vector2(-0.3, 0.6), Vector2(-0.6, 0.6), Vector2(-0.6, 0.25), Vector2(-1.0, 0.2)]


func fire(ctrl: WeaponController) -> void:
	pool.setup(ctrl, ProjectilePool.glow_mesh(Color(1.0, 0.35, 0.6), Vector3(0.11, 0, 0), true), POOL)
	var dir := ctrl.aim_dir(0.8)
	var from := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.12, -0.1, -0.7)
	var aim := ctrl.hitscan(dir, 200.0)
	var target: Vector3 = aim.get("position", aim.get("miss_end", from + dir * 60.0))
	var d := target - from
	pool.fire(from, (d.normalized() if d.length() > 1.5 else dir) * ORB_SPEED, {}, 2.0)


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	pool.step(ctrl, delta, func(_i: int, hit: Dictionary) -> bool:
		ctrl.damage_hit(hit, DAMAGE)
		ctrl.area_damage(hit["position"], SPLASH, SPLASH_DAMAGE)
		if Fx.instance:
			Fx.instance.burst(hit["position"], color, 4, 4.0)
		return true)
	if _glow_mat:
		_glow_mat.emission_energy_multiplier = 0.4 + 2.2 * energy * (1.4 if cur and held and can_fire() else 1.0)


func hud_meter() -> float:
	return energy


func hud_meter_color() -> Color:
	return Color(0.6, 0.6, 0.6) if energy_locked else color


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.12, 0.1, 0.12), 0.6, 0.4)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	_glow_mat = Art.glow(color, 1.5)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.11, 0.11, 0.36), Vector3(0, 0.08, -0.14), steel)
	Art.box(root, Vector3(0.07, 0.07, 0.16), Vector3(0, 0.08, -0.38), _glow_mat)    # cámara de plasma
	Art.box(root, Vector3(0.13, 0.025, 0.06), Vector3(0, 0.08, -0.47), steel)
	Art.box(root, Vector3(0.05, 0.08, 0.1), Vector3(0.0, 0.17, -0.1), dark)


func stats() -> Array:
	return [["Daño", 0.55, "%d por orbe + salpicadura" % DAMAGE],
		["Cadencia", fire_rate / 15.0, "%d orbes/s" % fire_rate],
		["Munición", 1.0, "energía: ~%.0f s seguidos, vuelve sola" % (1.0 / (energy_per_shot * fire_rate))]]
