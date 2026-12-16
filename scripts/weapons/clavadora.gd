class_name Clavadora
extends Weapon
## Automática de clavos: cadencia muy alta y proyectiles metálicos que vuelan (no son
## instantáneos) y atraviesan a un enemigo para seguir hacia el siguiente: buena contra
## grupos. Gasta munición muy deprisa (cargador de 50, reserva limitada).

const NAIL_DAMAGE := 8.0
const NAIL_SPEED := 110.0
const SPREAD_DEG := 1.6
const PIERCE := 1           # enemigos que atraviesa antes de clavarse
const POOL := 40

var pool := ProjectilePool.new()
var _drum: Node3D


func _init() -> void:
	display_name = "Clavadora"
	description = "Lluvia de clavos que atraviesan enemigos. Gasta munición muy rápido."
	color = Color(0.75, 0.75, 0.8)
	automatic = true
	fire_rate = 15.0
	sound = "nail"
	kick = 0.02
	two_handed = true
	mag_size = 50
	reload_time = 1.6
	reserve_max = 200
	reserve_regen = 3.0
	reserve_per_kill = 15
	shape = [Vector2(-1.0, -0.2), Vector2(1.0, -0.2), Vector2(1.0, 0.05), Vector2(0.3, 0.05),
		Vector2(0.25, 0.4), Vector2(-0.25, 0.4), Vector2(-0.3, 0.05), Vector2(-0.55, 0.05), Vector2(-0.6, 0.55), Vector2(-0.85, 0.55), Vector2(-0.8, 0.05), Vector2(-1.0, 0.05)]


func fire(ctrl: WeaponController) -> void:
	pool.setup(ctrl, ProjectilePool.glow_mesh(Color(0.85, 0.85, 0.9), Vector3(0.025, 0.025, 0.35)), POOL)
	var dir := ctrl.aim_dir(SPREAD_DEG)
	var from := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.1, -0.08, -0.6)
	# Apunta el clavo a lo que hay en la mira (el cañón está a un lado de la cámara).
	var aim := ctrl.hitscan(dir, 200.0)
	var target: Vector3 = aim.get("position", aim.get("miss_end", from + dir * 60.0))
	pool.fire(from, (target - from).normalized() * NAIL_SPEED, {"pierce": PIERCE}, 1.5)


func tick(ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	pool.step(ctrl, delta, func(i: int, hit: Dictionary) -> bool:
		var col: Object = hit["collider"]
		ctrl.damage_hit(hit, NAIL_DAMAGE)
		if col is Enemy and int(pool.data[i]["pierce"]) > 0:
			pool.data[i]["pierce"] = int(pool.data[i]["pierce"]) - 1
			return false  # sigue volando hacia el siguiente
		return true)
	if is_instance_valid(_drum) and _cur and _held and can_fire():
		_drum.rotation.z += delta * 25.0


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.12, 0.11, 0.12), 0.6, 0.45)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var ember := Art.glow(Color(1.0, 0.4, 0.1), 1.2)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.09, 0.09, 0.3), Vector3(0, 0.07, -0.14), steel)
	_drum = Node3D.new()
	_drum.position = Vector3(0, 0.07, -0.34)
	root.add_child(_drum)
	for k in 4:
		var a := k * TAU / 4.0
		Art.box(_drum, Vector3(0.018, 0.018, 0.2), Vector3(cos(a) * 0.028, sin(a) * 0.028, -0.06), steel)
	Art.box(root, Vector3(0.07, 0.1, 0.09), Vector3(0, 0.15, -0.1), dark)       # cargador de clavos arriba
	Art.box(root, Vector3(0.05, 0.012, 0.08), Vector3(0, 0.2, -0.1), ember)
	Art.box(root, Vector3(0.012, 0.012, 0.22), Vector3(0.048, 0.07, -0.16), ember)


func stats() -> Array:
	return [["Daño", NAIL_DAMAGE * fire_rate / 200.0, "%d por clavo, %d clavos/s" % [NAIL_DAMAGE, int(fire_rate)]],
		["Cadencia", 1.0, "automática"],
		["Munición", 0.6, "cargador %d, reserva %d" % [mag_size, reserve_max]],
		["Tipo", 0.0, "Proyectiles que atraviesan a un enemigo"]]
