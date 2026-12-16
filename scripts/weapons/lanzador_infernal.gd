class_name LanzadorInfernal
extends Weapon
## Cohetes explosivos: vuelan rectos, estallan al chocar (o al final de su vida) y hacen
## daño en área. La explosión NO hiere al jugador: solo lo empuja un poco (se puede usar
## para ganar altura). Cargador de 3 y reserva limitada.

const ROCKET_SPEED := 38.0
const RADIUS := 4.5
const DAMAGE := 110.0
const DIRECT_BONUS := 30.0
const SELF_PUSH := 9.0       # empuje máximo al jugador si está dentro de la explosión
const POOL := 6

var pool := ProjectilePool.new()
var explosions := 0
var _ctrl: WeaponController


func _init() -> void:
	display_name = "Lanzador infernal"
	description = "Cohetes que estallan en área. Su explosión no te hiere, solo te empuja."
	color = Color(1.0, 0.45, 0.05)
	automatic = false
	fire_rate = 1.25
	sound = "rocket"
	kick = 0.25
	two_handed = true
	mag_size = 3
	reload_time = 2.2
	reserve_max = 12
	reserve_regen = 0.2
	reserve_per_kill = 1
	shape = [Vector2(-1.0, -0.3), Vector2(1.0, -0.3), Vector2(1.0, 0.25), Vector2(0.2, 0.25),
		Vector2(0.1, 0.6), Vector2(-0.2, 0.6), Vector2(-0.25, 0.25), Vector2(-1.0, 0.25)]


func fire(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	pool.setup(ctrl, ProjectilePool.glow_mesh(Color(1.0, 0.5, 0.1), Vector3(0.12, 0.12, 0.45)), POOL)
	var dir := ctrl.aim_dir()
	var from := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.12, -0.1, -0.7)
	var aim := ctrl.hitscan(dir, 200.0)
	var target: Vector3 = aim.get("position", aim.get("miss_end", from + dir * 60.0))
	var d := (target - from)
	# Si el blanco está pegado al cañón, sale recto por la mira.
	var vdir := d.normalized() if d.length() > 1.5 else dir
	pool.fire(from, vdir * ROCKET_SPEED, {}, 4.0)


func tick(ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	if not pool.ready():
		return
	# Los cohetes que agotan su vida estallan donde estén.
	for i in pool.meshes.size():
		if pool.life[i] > 0.0 and pool.life[i] <= delta:
			explode(ctrl, pool.pos[i], null)
	pool.step(ctrl, delta, func(_i: int, hit: Dictionary) -> bool:
		var col: Object = hit["collider"]
		if col is Enemy:
			ctrl.damage_hit(hit, DIRECT_BONUS)
		explode(ctrl, hit["position"] + hit.get("normal", Vector3.ZERO) * 0.2, col)
		return true)


func explode(ctrl: WeaponController, at: Vector3, _direct: Object) -> void:
	explosions += 1
	ctrl.area_damage(at, RADIUS, DAMAGE)
	Sfx.play("explosion", 0.85)
	if Fx.instance:
		Fx.instance.burst(at, Color(1.0, 0.45, 0.05), 14, 11.0)
		Fx.instance.burst(at, Color(1.0, 0.85, 0.3), 6, 5.0)
	var p := ctrl.player
	if p:
		var c := p.global_position + Vector3(0, 0.9, 0)
		var dist := c.distance_to(at)
		if dist < RADIUS:
			var k := 1.0 - dist / RADIUS
			var away := (c - at).normalized() if dist > 0.1 else Vector3.UP
			p.velocity += (away + Vector3.UP * 0.4).normalized() * SELF_PUSH * k
			p.add_shake(0.35 * k)
		elif dist < RADIUS * 3.0:
			p.add_shake(0.12)


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.12, 0.1, 0.1), 0.6, 0.45)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var ember := Art.glow(color, 1.4)
	Art.box(root, Vector3(0.05, 0.12, 0.07), Vector3(0, -0.03, 0.0), dark, Vector3(0.25, 0, 0))
	Art.box(root, Vector3(0.14, 0.14, 0.55), Vector3(0, 0.1, -0.18), steel)       # tubo
	Art.box(root, Vector3(0.1, 0.1, 0.02), Vector3(0, 0.1, -0.46), ember)        # boca incandescente
	Art.box(root, Vector3(0.16, 0.03, 0.12), Vector3(0, 0.19, -0.05), dark)
	Art.box(root, Vector3(0.02, 0.02, 0.4), Vector3(0.075, 0.1, -0.2), ember)


func stats() -> Array:
	return [["Daño", 1.0, "%d en área de %.1f m" % [DAMAGE, RADIUS]],
		["Cadencia", 0.15, "%.1f disparos/s" % fire_rate],
		["Munición", 0.2, "cargador %d, reserva %d" % [mag_size, reserve_max]],
		["Tipo", 0.0, "Explosión: no te hiere, te empuja"]]
