class_name SierraInfernal
extends Weapon
## Sierra mecánica: mantener el dedo la hace morder sin parar a lo que tengas delante,
## con mucho daño a muy corta distancia. Gasta COMBUSTIBLE (barra del HUD) que se
## rellena solo y despacio al dejar de usarla.

const REACH := 2.6
const ARC := 70.0
const DAMAGE := 7.0          # por mordisco (12 por segundo)

var _disc: Node3D
var _spin := 0.0
var _ticks := 0
var last_hits := 0


func _init() -> void:
	display_name = "Sierra infernal"
	category = "cuerpo"
	description = "Muerde sin parar a corta distancia. Gasta combustible que vuelve solo."
	color = Color(1.0, 0.55, 0.0)
	automatic = true
	fire_rate = 12.0
	sound = ""
	kick = 0.015
	uses_energy = true
	energy_per_shot = 0.011
	energy_regen = 0.12
	energy_regen_delay = 0.8
	shape = [Vector2(-1.0, -0.2), Vector2(-0.1, -0.25), Vector2(0.2, -0.55), Vector2(0.7, -0.55),
		Vector2(1.0, -0.2), Vector2(1.0, 0.2), Vector2(0.7, 0.55), Vector2(0.2, 0.55), Vector2(-0.1, 0.25), Vector2(-1.0, 0.2)]


func fire(ctrl: WeaponController) -> void:
	var hits := ctrl.melee_sweep(REACH, ARC, DAMAGE, 0.0, 0.0)
	last_hits = hits.size()
	_ticks += 1
	if _ticks % 3 == 0:
		Sfx.play("saw", 1.0 + (0.15 if last_hits > 0 else 0.0), -3.0)
	_spin = 1.0


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	var running := cur and held and can_fire()
	_spin = maxf(_spin - delta * 1.5, 1.0 if running else 0.15)
	if is_instance_valid(_disc):
		_disc.rotation.x += delta * 40.0 * _spin
	if running and ctrl.player:
		ctrl.player.add_shake(0.01)


func hud_meter() -> float:
	return energy


func hud_meter_color() -> Color:
	return Color(0.6, 0.6, 0.6) if energy_locked else color


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.14, 0.12, 0.1), 0.7, 0.35)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var ember := Art.glow(color, 1.4)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.12, 0.13, 0.24), Vector3(0, 0.07, -0.1), steel)          # motor
	Art.box(root, Vector3(0.04, 0.05, 0.1), Vector3(0.0, 0.16, -0.06), ember)        # depósito
	Art.box(root, Vector3(0.03, 0.04, 0.3), Vector3(0, 0.07, -0.33), dark)           # brazo
	_disc = Node3D.new()
	_disc.position = Vector3(0, 0.07, -0.5)
	root.add_child(_disc)
	for k in 6:
		Art.box(_disc, Vector3(0.012, 0.3, 0.06), Vector3.ZERO, steel, Vector3(k * PI / 6.0, 0, 0))
	for k in 6:
		Art.box(_disc, Vector3(0.016, 0.31, 0.015), Vector3.ZERO, ember, Vector3(k * PI / 6.0 + PI / 12.0, 0, 0))


func stats() -> Array:
	return [["Daño", 0.9, "%d por mordisco, %d/s" % [DAMAGE, int(DAMAGE * fire_rate)]],
		["Cadencia", 1.0, "continua"],
		["Alcance", REACH / 4.0, "%.1f m" % REACH],
		["Combustible", 0.6, "~%.0f s seguidos, vuelve solo" % (1.0 / (energy_per_shot * fire_rate))]]
