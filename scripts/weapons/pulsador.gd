class_name Pulsador
extends Weapon
## Tiro preciso instantáneo. Crítico en el punto débil.
## Disparo en vuelo: +50 % de daño si el jugador está en el aire o corriendo por una pared.

const DAMAGE := 25.0
const AIR_BONUS := 1.5


func _init() -> void:
	display_name = "Pulsador"
	description = "Preciso. +50 % de daño en el aire o en una pared."
	color = Color(1.0, 0.82, 0.2)
	automatic = false
	fire_rate = 4.0
	sound = "shot_light"
	kick = 0.06
	shape = [Vector2(-0.8, -0.35), Vector2(0.8, -0.35), Vector2(0.8, -0.05), Vector2(-0.1, -0.05),
		Vector2(-0.25, 0.6), Vector2(-0.65, 0.6), Vector2(-0.55, -0.05), Vector2(-0.8, -0.05)]


func fire(ctrl: WeaponController) -> void:
	var airborne := not ctrl.player.is_on_floor() or ctrl.player.is_wall_running
	var dmg := DAMAGE * (AIR_BONUS if airborne else 1.0)
	var hit := ctrl.hitscan(ctrl.aim_dir(), 200.0)
	ctrl.tracer(hit, color if not airborne else Color(1, 1, 1))
	ctrl.damage_hit(hit, dmg)


## Pistola pesada de una mano: cuerpo corto, raíl de energía amarillo.
func build_view_model(root: Node3D) -> void:
	var body := Art.plate(Color(0.16, 0.17, 0.2), 0.55, 0.4)
	var dark := Art.plate(Color(0.08, 0.085, 0.1), 0.3, 0.7)
	Art.box(root, Vector3(0.06, 0.1, 0.34), Vector3(0, 0.07, -0.15), body)
	Art.box(root, Vector3(0.04, 0.04, 0.1), Vector3(0, 0.08, -0.36), dark)
	Art.box(root, Vector3(0.05, 0.13, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.018, 0.012, 0.24), Vector3(0, 0.126, -0.15), Art.glow(color, 1.1))


func stats() -> Array:
	return [["Daño", DAMAGE / 70.0, "%d (x%.1f en el aire)" % [DAMAGE, AIR_BONUS]],
		["Cadencia", fire_rate / 15.0, "%.0f disparos/s" % fire_rate],
		["Alcance", 1.0, "200 m, instantáneo"],
		["Tipo", 0.0, "Semiautomática"]]
