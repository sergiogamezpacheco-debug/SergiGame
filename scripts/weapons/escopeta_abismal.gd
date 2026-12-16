class_name EscopetaAbismal
extends Weapon
## Escopeta de dos cañones: dos disparos y recarga. Mucho daño a corta distancia, que cae
## rápido con la distancia. El retroceso te empuja hacia atrás (y en el aire sirve para
## frenar o ganar algo de altura), pero nunca bloquea los controles.

const PELLETS := 12
const PELLET_DAMAGE := 12.0
const SPREAD_DEG := 6.5
const FULL_RANGE := 6.0
const MAX_RANGE := 28.0
const RECOIL_PUSH := 7.0

var _barrels: Node3D
var _break := 0.0


func _init() -> void:
	display_name = "Escopeta abismal"
	description = "Dos cañones, devastadora de cerca. Retroceso que te empuja."
	color = Color(0.85, 0.12, 0.08)
	automatic = false
	fire_rate = 3.0
	sound = "shotgun2"
	kick = 0.32
	two_handed = true
	mag_size = 2
	reload_time = 1.35
	shape = [Vector2(-1.0, -0.05), Vector2(-0.5, -0.25), Vector2(1.0, -0.25), Vector2(1.0, 0.1),
		Vector2(-0.15, 0.1), Vector2(-0.2, 0.25), Vector2(-0.5, 0.15), Vector2(-1.0, 0.4)]


func fire(ctrl: WeaponController) -> void:
	for i in PELLETS:
		var hit := ctrl.hitscan(ctrl.aim_dir(SPREAD_DEG), MAX_RANGE)
		if i % 3 == 0:
			ctrl.tracer(hit, Color(1, 0.4, 0.1))
		if not hit.has("position"):
			continue
		var dist: float = ctrl.camera.global_position.distance_to(hit["position"])
		var falloff := 1.0 - 0.75 * clampf((dist - FULL_RANGE) / (MAX_RANGE - FULL_RANGE), 0.0, 1.0)
		ctrl.damage_hit(hit, PELLET_DAMAGE * falloff)
	# Retroceso potente: empuja en sentido contrario a la mira.
	ctrl.player.velocity += -ctrl.aim_dir() * RECOIL_PUSH  # sin cortar el deslizamiento
	if Fx.instance:
		Fx.instance.burst(ctrl.camera.global_position + ctrl.aim_dir() * 1.2, Color(1, 0.5, 0.15), 4, 5.0)


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.09, 0.08, 0.09), 0.65, 0.4)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var ember := Art.glow(color, 1.3)
	Art.box(root, Vector3(0.06, 0.12, 0.16), Vector3(0, -0.02, 0.04), dark, Vector3(0.3, 0, 0))    # culata corta
	Art.box(root, Vector3(0.1, 0.08, 0.14), Vector3(0, 0.06, -0.06), steel)                        # báscula
	_barrels = Node3D.new()
	_barrels.position = Vector3(0, 0.07, -0.12)
	root.add_child(_barrels)
	for x in [-0.026, 0.026]:
		Art.box(_barrels, Vector3(0.048, 0.048, 0.46), Vector3(x, 0.01, -0.23), steel)
		Art.box(_barrels, Vector3(0.03, 0.03, 0.02), Vector3(x, 0.01, -0.465), ember)  # bocas al rojo
	Art.box(_barrels, Vector3(0.1, 0.05, 0.16), Vector3(0, -0.04, -0.2), dark)              # guardamanos
	Art.box(_barrels, Vector3(0.012, 0.012, 0.36), Vector3(0, 0.042, -0.22), ember)


func view_model_tick(delta: float, _firing: bool) -> void:
	if _barrels == null or not is_instance_valid(_barrels):
		return
	# Recarga: los cañones se abren (basculan) y vuelven a cerrarse.
	var target := 0.0
	if reload_left > 0.0:
		var k := 1.0 - reload_left / reload_time
		target = 0.55 * sin(clampf(k, 0.0, 1.0) * PI)
	_break = lerpf(_break, target, minf(delta * 14.0, 1.0))
	_barrels.rotation.x = -_break


func stats() -> Array:
	return [["Daño", PELLETS * PELLET_DAMAGE / 140.0, "%d perdigones x %d de cerca" % [PELLETS, PELLET_DAMAGE]],
		["Cadencia", 0.3, "2 disparos y recarga de %.1f s" % reload_time],
		["Alcance", MAX_RANGE / 200.0, "plena hasta %d m" % FULL_RANGE],
		["Tipo", 0.0, "Dos cañones, retroceso que empuja"]]
