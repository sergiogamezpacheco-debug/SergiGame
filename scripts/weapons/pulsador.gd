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
