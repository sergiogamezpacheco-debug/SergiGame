class_name RevolverInfernal
extends Weapon
## Revólver de tambor: un disparo por pulsación, muy preciso y con mucho daño.
## Tambor de 6 balas; al vaciarse recarga solo (o al tocar el contador de munición).
## Un impacto en el punto débil hace un crítico grande (x2,5 en vez de x2).

const DAMAGE := 55.0
const RANGE := 220.0

var _hammer: Node3D
var _cylinder: Node3D
var _spin := 0.0


func _init() -> void:
	display_name = "Revólver infernal"
	description = "Seis balas muy precisas y potentes. Recarga el tambor al vaciarse."
	color = Color(1.0, 0.32, 0.12)
	automatic = false
	fire_rate = 2.6
	sound = "revolver"
	kick = 0.12
	mag_size = 6
	reload_time = 1.15
	shape = [Vector2(-0.95, -0.15), Vector2(-0.5, -0.3), Vector2(1.0, -0.3), Vector2(1.0, -0.05),
		Vector2(-0.1, -0.05), Vector2(-0.15, 0.2), Vector2(-0.45, 0.2), Vector2(-0.55, 0.05), Vector2(-0.95, 0.7), Vector2(-1.0, 0.45)]


func fire(ctrl: WeaponController) -> void:
	var hit := ctrl.hitscan(ctrl.aim_dir(), RANGE)
	ctrl.tracer(hit, color)
	ctrl.damage_hit(hit, DAMAGE)
	_spin += TAU / 6.0


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.1, 0.09, 0.1), 0.7, 0.35)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var ember := Art.glow(color, 1.4)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.02), dark, Vector3(0.35, 0, 0))   # culata
	Art.box(root, Vector3(0.055, 0.07, 0.12), Vector3(0, 0.06, -0.06), steel)                       # armazón
	_cylinder = Node3D.new()
	_cylinder.position = Vector3(0, 0.06, -0.08)
	root.add_child(_cylinder)
	for k in 6:
		var a := k * TAU / 6.0
		Art.box(_cylinder, Vector3(0.022, 0.022, 0.07), Vector3(cos(a) * 0.028, sin(a) * 0.028, 0), steel)
	Art.box(_cylinder, Vector3(0.02, 0.02, 0.075), Vector3.ZERO, ember)
	Art.box(root, Vector3(0.03, 0.035, 0.26), Vector3(0, 0.075, -0.25), steel)                     # cañón largo
	Art.box(root, Vector3(0.012, 0.012, 0.24), Vector3(0, 0.097, -0.25), ember)                     # veta de brasa
	Art.box(root, Vector3(0.01, 0.03, 0.02), Vector3(0, 0.105, -0.37), steel)                       # mira
	_hammer = Node3D.new()
	_hammer.position = Vector3(0, 0.09, 0.0)
	root.add_child(_hammer)
	Art.box(_hammer, Vector3(0.015, 0.04, 0.015), Vector3(0, 0.02, 0), dark)
	# Cuernos en la empuñadura: toque infernal.
	for x in [-1.0, 1.0]:
		Art.box(root, Vector3(0.01, 0.05, 0.01), Vector3(x * 0.03, 0.0, 0.05), ember, Vector3(0.5, 0, x * 0.5))


func view_model_tick(delta: float, _firing: bool) -> void:
	if _cylinder == null or not is_instance_valid(_cylinder):
		return
	# El tambor gira una sexta parte por disparo; al recargar se abre hacia un lado.
	_cylinder.rotation.z = lerp_angle(_cylinder.rotation.z, _spin, minf(delta * 18.0, 1.0))
	var open := 1.0 if reload_left > 0.0 else 0.0
	_cylinder.position.x = lerpf(_cylinder.position.x, 0.06 * open, minf(delta * 12.0, 1.0))
	if reload_left > 0.0:
		_spin += delta * 14.0
	_hammer.rotation.x = lerpf(_hammer.rotation.x, 0.0, minf(delta * 10.0, 1.0))


func stats() -> Array:
	return [["Daño", DAMAGE / 70.0, "%d por bala, muy preciso" % DAMAGE],
		["Cadencia", fire_rate / 15.0, "%.1f disparos/s" % fire_rate],
		["Munición", 0.4, "tambor de %d, recarga %.1f s" % [mag_size, reload_time]],
		["Tipo", 0.0, "Semiautomática"]]
