class_name MinigunDoble
extends Weapon
## Minigun de doble cañón (arma 4 del arsenal oficial). Munición ilimitada y una lluvia de
## balas enorme. Al apoyar el dedo arranca (ruido de titán despertando) y los cañones giran
## cada vez más rápido: la cadencia sube con el giro. Tras unos 5 s de fuego seguido se
## SOBRECALIENTA y no dispara hasta enfriarse (unos 3 s).
## Pesa: con ella en la mano vas un poco más lento, no puedes correr por las paredes y
## el deslizamiento es mucho más corto.

## Valores ajustables.
var damage := 9.0
var spread := 2.2               # grados
var min_rate := 8.0             # disparos/s al empezar a girar
var max_rate := 24.0            # disparos/s a pleno giro
var spin_up := 0.6              # s hasta pleno giro
var heat_time := 5.0            # s de fuego seguido hasta sobrecalentarse
var cool_time := 3.0            # s para enfriarse del todo
var range_m := 120.0

var spin := 0.0                 # 0..1 giro de los cañones
var heat := 0.0                 # 0..1
var overheated := false
var overheats := 0
var _was_spinning := false
var _barrels: Node3D
var _barrel_angle := 0.0
var _heat_mat: StandardMaterial3D
var _muzzle: MeshInstance3D
var _muzzle_t := 0.0
var _steam_t := 0.0


func _init() -> void:
	display_name = "Minigun doble"
	description = "Lluvia de balas sin fin. Se sobrecalienta tras 5 s de fuego. Pesa: no corres por paredes y deslizas menos."
	color = Color(1.0, 0.35, 0.1)
	automatic = true
	fire_rate = min_rate
	sound = "minigun_p"
	kick = 0.035
	two_handed = true
	move_mult = 0.85
	allow_wallrun = false
	slide_mult = 0.3
	shape = [Vector2(-1.0, -0.4), Vector2(-0.3, -0.4), Vector2(-0.2, -0.2), Vector2(1.0, -0.2), Vector2(1.0, 0.2),
		Vector2(-0.2, 0.2), Vector2(-0.3, 0.45), Vector2(-1.0, 0.45)]


func base_rate() -> float:
	return lerpf(min_rate, original("max_rate"), spin)


func can_fire() -> bool:
	return not overheated and spin >= 0.3


func trigger_pressed(_ctrl: WeaponController) -> void:
	if not overheated and spin < 0.2:
		Sfx.play("titan_wake", 1.0, -2.0)


func fire(ctrl: WeaponController) -> void:
	var hit := ctrl.hitscan(ctrl.aim_dir(spread), range_m)
	ctrl.damage_hit(hit, damage)
	if randi() % 2 == 0:
		ctrl.tracer(hit, Color(1.0, 0.7, 0.3))
	_muzzle_t = 0.04


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	var spinning := cur and held and not overheated
	spin = move_toward(spin, 1.0 if spinning else 0.0, delta / (spin_up if spinning else 1.2))
	fire_rate = lerpf(min_rate, max_rate, spin)
	var firing := spinning and spin >= 0.3
	if firing:
		heat = minf(heat + delta / heat_time, 1.0)
		if heat >= 1.0:
			overheated = true
			overheats += 1
			Sfx.play("overheat")
	else:
		heat = maxf(heat - delta / cool_time, 0.0)
		if overheated and heat <= 0.0:
			overheated = false
	_muzzle_t = maxf(_muzzle_t - delta, 0.0)
	if overheated and Fx.instance and is_instance_valid(_barrels):
		_steam_t -= delta
		if _steam_t <= 0.0:
			_steam_t = 0.12
			Fx.instance.spark(_barrels.global_position + Vector3(0, 0.08, 0), Color(0.8, 0.8, 0.8), 0.7)
	if spinning and ctrl.player and spin > 0.5:
		ctrl.player.add_shake(0.008)
	_was_spinning = spinning


func view_model_tick(delta: float, _firing: bool) -> void:
	_barrel_angle += delta * spin * 40.0
	if is_instance_valid(_barrels):
		_barrels.rotation.z = _barrel_angle
	if _heat_mat:
		_heat_mat.emission_energy_multiplier = heat * heat * 4.0
	if is_instance_valid(_muzzle):
		_muzzle.visible = _muzzle_t > 0.0
		_muzzle.rotation.z = randf() * TAU
	if is_instance_valid(vm):
		vm.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.003 * spin


func hud_meter() -> float:
	return heat


func hud_meter_color() -> Color:
	return Color(1, 0.2, 0.15) if overheated else color.lerp(Color(1, 0.9, 0.3), heat)


func ammo_text() -> String:
	return "SOBRECALENTADA" if overheated else "∞"


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.15, 0.14, 0.14), 0.7, 0.4)
	var dark := Art.plate(Color(0.05, 0.05, 0.055), 0.3, 0.7)
	var red := Art.glow(Color(1.0, 0.2, 0.06), 1.4)
	_heat_mat = Art.heatable(Color(0.12, 0.11, 0.11), Color(1.0, 0.35, 0.08))
	Art.part(root, LowPoly.block(Vector3(0.05, 0.13, 0.07), 0.015, 0.85), Vector3(0, -0.04, 0.0), dark, Vector3(0.25, 0, 0))
	# Carcasa del motor: bloque facetado con la caja de munición debajo y asa arriba.
	Art.part(root, LowPoly.loft([[-0.1, 0.06, 0.065], [0.0, 0.075, 0.08], [0.12, 0.065, 0.07]], 0.025, 0.006, 41), Vector3(0, 0.07, -0.1), steel, Vector3(-PI / 2.0, 0, 0))
	Art.part(root, LowPoly.block(Vector3(0.09, 0.08, 0.12), 0.02, 0.85), Vector3(-0.02, -0.03, -0.12), dark)
	Art.box(root, Vector3(0.092, 0.015, 0.09), Vector3(-0.02, -0.01, -0.12), red)
	Art.tube(root, 0.012, 0.16, Vector3(0, 0.22, -0.1), dark, 6)
	Art.box(root, Vector3(0.02, 0.05, 0.02), Vector3(0, 0.19, -0.02), dark)
	Art.box(root, Vector3(0.02, 0.05, 0.02), Vector3(0, 0.19, -0.18), dark)
	# Dos cañones que giran, con anillos de refuerzo que se ponen al rojo con el calor.
	_barrels = Node3D.new()
	_barrels.position = Vector3(0, 0.07, -0.22)
	root.add_child(_barrels)
	for sx in [-1.0, 1.0]:
		Art.tube(_barrels, 0.024, 0.55, Vector3(sx * 0.04, 0, -0.27), _heat_mat, 6)
	for z in [-0.08, -0.3, -0.52]:
		Art.tube(_barrels, 0.065, 0.03, Vector3(0, 0, z), steel, 8)
	Art.tube(_barrels, 0.07, 0.05, Vector3(0, 0, -0.56), dark, 8)
	for sx in [-1.0, 1.0]:
		Art.tube(_barrels, 0.018, 0.02, Vector3(sx * 0.04, 0, -0.59), red, 6)
	_muzzle = MeshInstance3D.new()
	_muzzle.mesh = ProjectilePool.glow_mesh(Color(1.0, 0.8, 0.4), Vector3(0.05, 0, 0), true)
	_muzzle.position = Vector3(0, 0.07, -0.84)
	_muzzle.scale = Vector3(1.4, 1.4, 0.6)
	_muzzle.visible = false
	root.add_child(_muzzle)


func stats() -> Array:
	return [["Daño", 0.2, "%s por bala, hasta %s balas/s" % [num(damage), num(max_rate)]],
		["Cadencia", 1.0, "arranca en %.1f s" % spin_up],
		["Calor", 0.5, "%s s de fuego, %s s para enfriar" % [num(heat_time), num(cool_time)]],
		["Peso", 0.3, "-15 % velocidad, sin paredes, deslizas menos"]]
