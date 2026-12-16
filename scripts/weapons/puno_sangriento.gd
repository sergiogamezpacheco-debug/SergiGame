class_name PunoSangriento
extends Weapon
## Puñetazo potente que empuja al enemigo y lo aturde: corta la ráfaga del Condenado, la
## embestida del Desgarrador, la carga de la Calavera y el apuntado del Ejecutor. El
## Verdugo es demasiado pesado para empujarlo. Tiene una pequeña recuperación entre golpes.

const REACH := 2.8
const ARC := 80.0
const DAMAGE := 45.0
const PUSH := 14.0
const STAGGER := 0.7

var _punch := 0.0
var _fist: Node3D
var last_hits := 0


func _init() -> void:
	display_name = "Puño sangriento"
	category = "cuerpo"
	description = "Golpe que empuja y aturde. Interrumpe los ataques de casi todos los enemigos."
	color = Color(0.85, 0.08, 0.1)
	automatic = false
	fire_rate = 1.4
	sound = "punch"
	kick = 0.14
	shape = [Vector2(-0.6, -0.5), Vector2(0.5, -0.6), Vector2(0.8, -0.3), Vector2(0.8, 0.4),
		Vector2(0.4, 0.6), Vector2(-0.6, 0.5), Vector2(-1.0, 0.2), Vector2(-1.0, -0.2)]


func fire(ctrl: WeaponController) -> void:
	var hits := ctrl.melee_sweep(REACH, ARC, DAMAGE, PUSH, STAGGER)
	last_hits = hits.size()
	_punch = 1.0


func tick(_ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	if _punch > 0.0:
		_punch = maxf(_punch - delta * 4.0, 0.0)
	if is_instance_valid(_fist):
		# Sale rápido y vuelve más despacio.
		var p := sin(_punch * PI) if _punch > 0.5 else _punch * 2.0 * 0.9
		_fist.position = Vector3(-0.05 * p, 0.03 * p, -0.35 * p)


func can_fire() -> bool:
	return true


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.14, 0.1, 0.1), 0.7, 0.35)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var blood := Art.glow(color, 1.3)
	_fist = Node3D.new()
	root.add_child(_fist)
	Art.box(_fist, Vector3(0.13, 0.12, 0.16), Vector3(0, 0.03, -0.08), steel)          # puño blindado
	for k in 4:
		Art.box(_fist, Vector3(0.025, 0.03, 0.03), Vector3(-0.045 + k * 0.03, 0.08, -0.17), blood)  # nudillos
	Art.box(_fist, Vector3(0.11, 0.1, 0.14), Vector3(0, 0.02, 0.07), dark)            # muñequera
	Art.box(_fist, Vector3(0.115, 0.012, 0.1), Vector3(0, 0.075, 0.07), blood)


func stats() -> Array:
	return [["Daño", 0.45, "%d" % DAMAGE],
		["Cadencia", fire_rate / 6.0, "%.1f golpes/s" % fire_rate],
		["Empuje", 1.0, "empuja y aturde %.1f s" % STAGGER],
		["Tipo", 0.0, "Cuerpo a cuerpo, interrumpe ataques"]]
