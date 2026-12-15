class_name Cadena
extends Weapon
## Automática con calentamiento. Si llega al máximo se bloquea 1,5 s.
## Se enfría el doble de rápido mientras el jugador se desliza o corre por una pared.

const DAMAGE := 7.0
const SPREAD_DEG := 1.5
const HEAT_PER_SHOT := 0.045
const COOL_RATE := 0.5
const OVERHEAT_LOCK := 1.5

var heat := 0.0
var locked := 0.0


func _init() -> void:
	display_name = "Cadena"
	description = "Automática. Se sobrecalienta; se enfría antes deslizando o en paredes."
	color = Color(0.25, 0.9, 1.0)
	automatic = true
	fire_rate = 14.0
	sound = "shot_auto"
	kick = 0.03
	shape = [Vector2(-1.0, -0.15), Vector2(-0.5, -0.2), Vector2(0.9, -0.2), Vector2(0.9, -0.05),
		Vector2(0.3, -0.05), Vector2(0.25, 0.4), Vector2(0.05, 0.4), Vector2(0.1, -0.05),
		Vector2(-0.2, -0.05), Vector2(-0.35, 0.3), Vector2(-0.55, 0.3), Vector2(-0.5, 0.05),
		Vector2(-1.0, 0.2)]


func can_fire() -> bool:
	return locked <= 0.0


func fire(ctrl: WeaponController) -> void:
	var hit := ctrl.hitscan(ctrl.aim_dir(SPREAD_DEG), 150.0)
	ctrl.tracer(hit, color)
	ctrl.damage_hit(hit, DAMAGE)
	heat += HEAT_PER_SHOT
	if heat >= 1.0:
		heat = 1.0
		locked = OVERHEAT_LOCK
		Sfx.play("overheat")


func tick(ctrl: WeaponController, delta: float, trigger_held: bool, is_current: bool) -> void:
	if locked > 0.0:
		locked -= delta
		if locked <= 0.0:
			heat = 0.4
	var firing := trigger_held and is_current and locked <= 0.0
	if not firing:
		var rate := COOL_RATE
		if ctrl.player and (ctrl.player.is_sliding or ctrl.player.is_wall_running):
			rate *= 2.0
		heat = maxf(heat - rate * delta, 0.0)


func hud_meter() -> float:
	return heat


func hud_meter_color() -> Color:
	return Color(1, 0.25, 0.2) if locked > 0.0 else color.lerp(Color(1, 0.4, 0.1), heat)
