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
	two_handed = true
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


## Automática larga de cañones rotativos, a dos manos. Los cañones giran al disparar.
var _barrels: Node3D


func build_view_model(root: Node3D) -> void:
	var body := Art.plate(Color(0.15, 0.17, 0.2), 0.5, 0.45)
	var dark := Art.plate(Color(0.08, 0.085, 0.1), 0.3, 0.7)
	Art.box(root, Vector3(0.1, 0.12, 0.34), Vector3(0, 0.06, -0.12), body)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	_barrels = Node3D.new()
	_barrels.position = Vector3(0, 0.07, -0.5)
	root.add_child(_barrels)
	for i in 3:
		var a := i * TAU / 3.0
		Art.box(_barrels, Vector3(0.025, 0.025, 0.4), Vector3(cos(a) * 0.03, sin(a) * 0.03, 0), dark)
	Art.box(root, Vector3(0.02, 0.012, 0.26), Vector3(0, 0.126, -0.12), Art.glow(color, 1.0))


func view_model_tick(delta: float, firing: bool) -> void:
	if is_instance_valid(_barrels):
		_barrels.rotation.z += delta * (30.0 if firing else 2.0) * (1.0 - 0.7 * float(locked > 0.0))


func stats() -> Array:
	return [["Daño", DAMAGE * fire_rate / 120.0, "%d por bala (%d por segundo)" % [DAMAGE, DAMAGE * fire_rate]],
		["Cadencia", fire_rate / 15.0, "%.0f disparos/s" % fire_rate],
		["Alcance", 0.8, "largo, poca dispersión"],
		["Tipo", 0.0, "Automática, se sobrecalienta"]]
