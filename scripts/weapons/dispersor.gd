class_name Dispersor
extends Weapon
## Escopeta de perdigones. Inercia: el daño sube con la velocidad del jugador
## (+60 % a 30 m/s). Pierde daño con la distancia.

const PELLETS := 9
const PELLET_DAMAGE := 9.0
const SPREAD_DEG := 6.0
const FULL_RANGE := 10.0
const MAX_RANGE := 40.0
const SPEED_BONUS := 0.6


func _init() -> void:
	display_name = "Dispersor"
	description = "Perdigones. Más daño cuanto más rápido vas."
	color = Color(1.0, 0.45, 0.15)
	automatic = false
	fire_rate = 1.4
	sound = "shot_heavy"
	kick = 0.18
	two_handed = true
	shape = [Vector2(-1.0, -0.1), Vector2(-0.45, -0.25), Vector2(1.0, -0.25), Vector2(1.0, -0.05),
		Vector2(-0.2, -0.05), Vector2(-0.2, 0.12), Vector2(-0.45, 0.05), Vector2(-1.0, 0.3)]


func speed_multiplier(ctrl: WeaponController) -> float:
	var v := ctrl.player.velocity
	var speed := Vector2(v.x, v.z).length()
	return 1.0 + SPEED_BONUS * clampf((speed - ctrl.player.move_speed()) / 20.0, 0.0, 1.0)


func fire(ctrl: WeaponController) -> void:
	var mult := speed_multiplier(ctrl)
	for i in PELLETS:
		var hit := ctrl.hitscan(ctrl.aim_dir(SPREAD_DEG), MAX_RANGE)
		if i % 3 == 0:
			ctrl.tracer(hit, color)
		if not hit.has("position"):  # perdigón al aire (hitscan devuelve solo "miss_end")
			continue
		var dist: float = ctrl.camera.global_position.distance_to(hit["position"])
		var falloff := 1.0 - 0.5 * clampf((dist - FULL_RANGE) / (MAX_RANGE - FULL_RANGE), 0.0, 1.0)
		ctrl.damage_hit(hit, PELLET_DAMAGE * mult * falloff)


## Escopeta ancha de dos cañones, a dos manos.
func build_view_model(root: Node3D) -> void:
	var body := Art.plate(Color(0.15, 0.16, 0.19), 0.5, 0.45)
	var dark := Art.plate(Color(0.08, 0.085, 0.1), 0.3, 0.7)
	Art.box(root, Vector3(0.12, 0.1, 0.3), Vector3(0, 0.06, -0.12), body)
	for x in [-0.03, 0.03]:
		Art.box(root, Vector3(0.05, 0.05, 0.36), Vector3(x, 0.09, -0.42), dark)
	Art.box(root, Vector3(0.1, 0.06, 0.14), Vector3(0, 0.02, -0.46), body)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.02, 0.012, 0.2), Vector3(0, 0.116, -0.12), Art.glow(color, 1.0))


func stats() -> Array:
	return [["Daño", PELLETS * PELLET_DAMAGE / 100.0, "%d perdigones x %d (+%d %% a toda velocidad)" % [PELLETS, PELLET_DAMAGE, int(SPEED_BONUS * 100)]],
		["Cadencia", fire_rate / 15.0, "%.1f disparos/s" % fire_rate],
		["Alcance", MAX_RANGE / 200.0, "pleno hasta %d m, máx. %d m" % [FULL_RANGE, MAX_RANGE]],
		["Tipo", 0.0, "Semiautomática"]]
