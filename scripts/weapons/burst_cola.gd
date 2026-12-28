class_name BurstCola
extends Weapon
## Burst Cola (arma 5 del arsenal oficial). Escupe a toda velocidad bolas de refresco
## naranja. Cada impacto mete presión y burbujas dentro del enemigo (se va hinchando).
## Al llegar a su límite se infla del todo y REVIENTA en espuma: daño y empuje a los de
## alrededor, y esa explosión también les mete presión, así que puede haber reacciones
## en cadena. Los pequeños salen despedidos; los grandes reciben daño y un empujón.
## No recarga por disparo: tiene un depósito de presión que, si se vacía, tarda 3 s en
## volver a estar lleno.

## Valores ajustables.
var damage := 8.0
var ball_speed := 46.0
var tank_shots := 30
var refill_secs := 3.0
var pop_self_damage := 120.0     # daño al que revienta (los pequeños mueren, los grandes aguantan)
var pop_damage := 55.0           # daño a los de alrededor
var pop_radius := 4.5
var pop_pressure := 5.0          # presión que mete la explosión a los cercanos (cadena)
var pop_push := 15.0
var inflate_time := 0.3

const POOL := 24

var pool := ProjectilePool.new()
var pressure: Dictionary = {}    # enemigo -> presión acumulada
var _last_hit: Dictionary = {}   # enemigo -> tiempo desde el último impacto
var _inflating: Array = []       # [enemigo, tiempo, escala original]
var _base_scale: Dictionary = {}
var pops := 0
var chain_pops := 0
var _tank_lock := false
var _ctrl: WeaponController
var _liquid: MeshInstance3D
var _liquid_mat: StandardMaterial3D
var _bubbles: Array[MeshInstance3D] = []
var _bubble_t := 0.0
var _pump := 0.0


func _init() -> void:
	display_name = "Burst Cola"
	description = "Bolas de refresco que hinchan a los enemigos hasta que revientan en espuma y empujan a los de alrededor."
	color = Color(1.0, 0.55, 0.08)
	automatic = true
	fire_rate = 8.0
	sound = "cola_shot"
	kick = 0.03
	uses_energy = true
	_derive()
	energy_regen_delay = 0.35
	shape = [Vector2(-1.0, -0.3), Vector2(0.6, -0.3), Vector2(1.0, -0.1), Vector2(1.0, 0.15), Vector2(0.2, 0.15),
		Vector2(0.1, 0.65), Vector2(-0.45, 0.65), Vector2(-0.5, 0.15), Vector2(-1.0, 0.2)]


func _derive() -> void:
	energy_per_shot = 1.0 / tank_shots
	energy_regen = 1.0 / refill_secs


## Si el depósito se vacía hay que esperar a que se llene del todo.
func has_ammo() -> bool:
	return not _tank_lock and energy >= energy_per_shot * 0.5


func ammo_tick(delta: float, is_current: bool) -> void:
	super.ammo_tick(delta, is_current)
	if energy <= 0.001:
		_tank_lock = true
	if _tank_lock and energy >= 0.999:
		_tank_lock = false
		Sfx.play("cola_fizz", 1.3, -8.0)


func refill() -> void:
	super.refill()
	_tank_lock = false


## Presión necesaria para reventar: más cuanto más vida tiene el enemigo.
func threshold(e: Enemy) -> float:
	return clampf(5.0 + e.max_health / 35.0, 6.0, 24.0)


func prepare(ctrl: WeaponController) -> void:
	if not pool.ready():
		pool.setup(ctrl, ProjectilePool.glow_mesh(Color(1.0, 0.5, 0.05), Vector3(0.09, 0, 0), true), POOL)
		pool.gravity = 5.0


func fire(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	prepare(ctrl)
	var dir := ctrl.aim_dir(1.2)
	var from := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.12, -0.1, -0.7)
	var aim := ctrl.hitscan(dir, 150.0)
	var target: Vector3 = aim.get("position", aim.get("miss_end", from + dir * 60.0))
	var d := target - from
	pool.fire(from, (d.normalized() if d.length() > 1.5 else dir) * ball_speed, {}, 2.5)
	_pump = 1.0


func tick(ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	_ctrl = ctrl
	if pool.ready():
		pool.step(ctrl, delta, func(_i: int, hit: Dictionary) -> bool:
			var col: Object = hit["collider"]
			ctrl.damage_hit(hit, damage, "cola")
			if col is Enemy:
				add_pressure(ctrl, col as Enemy, 1.0)
			return true)
	# La presión baja despacio si dejas de darle.
	for e in pressure.keys():
		if not is_instance_valid(e) or not (e as Enemy).alive:
			pressure.erase(e)
			_last_hit.erase(e)
			continue
		_last_hit[e] = float(_last_hit.get(e, 0.0)) + delta
		if _last_hit[e] > 1.5:
			pressure[e] = maxf(float(pressure[e]) - delta * 1.0, 0.0)
		_apply_swell(e as Enemy)
		if Fx.instance and randf() < 0.04 * float(pressure[e]):
			var en := e as Enemy
			Fx.instance.spark(en.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.4, 1.6), randf_range(-0.4, 0.4)), Color(0.7, 1.0, 0.4), 0.5)
	# Inflado final y reventón.
	for item in _inflating.duplicate():
		if not is_instance_valid(item[0]):
			_inflating.erase(item)   # borrado sin morir (reiniciar el nivel)
			continue
		var en: Enemy = item[0]
		item[1] += delta
		var k := clampf(item[1] / inflate_time, 0.0, 1.0)
		if is_instance_valid(en.visual):
			en.visual.scale = (item[2] as Vector3) * (1.25 + 0.35 * k * k)
		if item[1] >= inflate_time:
			_inflating.erase(item)
			_pop(ctrl, en, item[2])
	_pump = maxf(_pump - delta * 8.0, 0.0)


func add_pressure(ctrl: WeaponController, e: Enemy, amount: float) -> void:
	if not e.alive or _is_inflating(e):
		return
	if not _base_scale.has(e) and is_instance_valid(e.visual):
		_base_scale[e] = e.visual.scale
	pressure[e] = float(pressure.get(e, 0.0)) + amount
	_last_hit[e] = 0.0
	if float(pressure[e]) >= threshold(e):
		pressure.erase(e)
		_inflating.append([e, 0.0, _base_scale.get(e, Vector3.ONE)])
		Sfx.play("cola_fizz", 1.0, -2.0)


func _is_inflating(e: Enemy) -> bool:
	for it in _inflating:
		if it[0] == e:
			return true
	return false


## El enemigo se va hinchando con la presión (hasta un 25 % antes de reventar).
func _apply_swell(e: Enemy) -> void:
	if not is_instance_valid(e.visual):
		return
	var base: Vector3 = _base_scale.get(e, Vector3.ONE)
	var k := clampf(float(pressure.get(e, 0.0)) / threshold(e), 0.0, 1.0)
	e.visual.scale = base * (1.0 + 0.25 * k)


func _pop(ctrl: WeaponController, e: Enemy, base: Vector3) -> void:
	pops += 1
	var at := e.global_position + Vector3(0, 0.9, 0)
	if is_instance_valid(e.visual):
		e.visual.scale = base
	_base_scale.erase(e)
	if e.alive:
		ctrl._report(e, e.apply_area_damage(pop_self_damage, at), at, "reventon")
		if e.alive:
			e.knockback(Vector3.UP * pop_push * 0.4, 0.4)
	Sfx.play("cola_pop")
	if Gore.instance:
		Gore.instance.explosion(at, "reventon")
	if Fx.instance:
		Fx.instance.burst(at, Color(1.0, 0.95, 0.85), 14, 8.0)    # espuma
		Fx.instance.burst(at, Color(1.0, 0.5, 0.05), 10, 10.0)    # líquido naranja
		Fx.instance.burst(at, Color(0.55, 1.0, 0.3), 5, 5.0)      # burbujas verdes
	for o in ctrl.get_tree().get_nodes_in_group("enemies"):
		var en := o as Enemy
		if en == null or en == e or not en.alive:
			continue
		var off := en.global_position + Vector3(0, 0.9, 0) - at
		var dist := off.length()
		if dist > pop_radius + en.radius:
			continue
		var k := 1.0 - clampf(dist / pop_radius, 0.0, 1.0) * 0.5
		ctrl._report(en, en.apply_area_damage(pop_damage * k, at), at + off.limit_length(maxf(dist - en.radius, 0.1)), "reventon", at)
		var flat := Vector3(off.x, 0, off.z).normalized() if Vector2(off.x, off.z).length() > 0.1 else Vector3.FORWARD
		# Los pequeños salen volando; los pesados solo se tambalean (knockback ya lo limita).
		var light := en.max_health <= 120.0
		en.knockback(flat * pop_push * k * (1.4 if light else 1.0) + Vector3.UP * pop_push * (0.7 if light else 0.2) * k, 0.5 * k)
		if en.alive:
			var was := _is_inflating(en)
			add_pressure(ctrl, en, pop_pressure * k)
			if not was and _is_inflating(en):
				chain_pops += 1
	var p := ctrl.player
	if p:
		var dist := (p.global_position + Vector3(0, 0.9, 0)).distance_to(at)
		if dist < pop_radius * 2.5:
			p.add_shake(0.15)


func view_model_tick(delta: float, firing: bool) -> void:
	if _liquid_mat:
		_liquid_mat.albedo_color = Color(1.0, 0.5, 0.05).lerp(Color(0.35, 0.18, 0.05), 1.0 - energy) * (1.1 + _pump * 0.5)
	if is_instance_valid(_liquid):
		_liquid.scale.y = maxf(energy, 0.02)
		_liquid.position.y = 0.21 - 0.075 * (1.0 - energy)
	# Burbujas que suben por el depósito, más rápidas al disparar.
	_bubble_t += delta * (3.0 if firing else 0.8)
	for i in _bubbles.size():
		var b := _bubbles[i]
		if is_instance_valid(b):
			var t := fmod(_bubble_t + i * 0.37, 1.0)
			b.position.y = 0.14 + t * 0.14 * maxf(energy, 0.1)
			b.visible = energy > 0.05
	if is_instance_valid(vm):
		vm.position.z = _pump * 0.015


func hud_meter() -> float:
	return energy


func hud_meter_color() -> Color:
	return Color(0.45, 0.45, 0.45) if _tank_lock else color


func ammo_text() -> String:
	return "RELLENANDO" if _tank_lock else "%d %%" % roundi(energy * 100.0)


func build_view_model(root: Node3D) -> void:
	vm = root
	var green := Art.plate(Color(0.08, 0.42, 0.18), 0.3, 0.4)
	var dgreen := Art.plate(Color(0.03, 0.16, 0.07), 0.3, 0.5)
	var chrome := Art.plate(Color(0.6, 0.62, 0.6), 0.9, 0.2)
	var orange := Art.glow(Color(1.0, 0.5, 0.05), 1.3)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.7, 0.9, 0.8, 0.25)
	glass.roughness = 0.1
	_liquid_mat = StandardMaterial3D.new()
	_liquid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_liquid_mat.albedo_color = Color(1.0, 0.5, 0.05)
	Art.part(root, LowPoly.block(Vector3(0.05, 0.13, 0.07), 0.015, 0.85), Vector3(0, -0.04, 0.0), dgreen, Vector3(0.25, 0, 0))
	# Cuerpo de máquina expendedora: bloque redondeado verde con franja naranja.
	Art.part(root, LowPoly.loft([[-0.1, 0.075, 0.08], [0.05, 0.085, 0.09], [0.2, 0.07, 0.075]], 0.035), Vector3(0, 0.07, -0.1), green, Vector3(-PI / 2.0, 0, 0))
	Art.box(root, Vector3(0.165, 0.02, 0.24), Vector3(0, 0.06, -0.1), orange)
	# Depósito transparente encima, con el líquido y burbujas visibles.
	Art.tube(root, 0.055, 0.2, Vector3(0, 0.21, -0.06), glass, 8).rotation = Vector3.ZERO
	var lm := CylinderMesh.new()
	lm.top_radius = 0.046
	lm.bottom_radius = 0.046
	lm.height = 0.15
	lm.radial_segments = 8
	lm.rings = 1
	_liquid = Art.part(root, lm, Vector3(0, 0.21, -0.06), _liquid_mat)
	Art.tube(root, 0.06, 0.025, Vector3(0, 0.32, -0.06), chrome, 8).rotation = Vector3.ZERO
	Art.tube(root, 0.06, 0.025, Vector3(0, 0.105, -0.06), chrome, 8).rotation = Vector3.ZERO
	var bm := ProjectilePool.glow_mesh(Color(1.0, 0.95, 0.8), Vector3(0.008, 0, 0), true)
	for k in 5:
		var b := MeshInstance3D.new()
		b.mesh = bm
		b.position = Vector3(randf_range(-0.025, 0.025), 0.15, -0.06 + randf_range(-0.025, 0.025))
		root.add_child(b)
		_bubbles.append(b)
	# Boquilla cromada de grifo y manguera de presión.
	Art.tube(root, 0.03, 0.16, Vector3(0, 0.07, -0.38), chrome, 8, 0.022)
	Art.tube(root, 0.036, 0.03, Vector3(0, 0.07, -0.46), orange, 8)
	Art.tube(root, 0.012, 0.2, Vector3(0.07, 0.13, -0.2), dgreen, 5)


func stats() -> Array:
	return [["Daño", 0.35, "%s por bola; reventón %d" % [num(damage), pop_self_damage]],
		["Cadencia", 0.6, "%s bolas/s" % num(real_rate(fire_rate))],
		["Área", 0.6, "explosión de espuma de %.1f m en cadena" % pop_radius],
		["Depósito", 0.5, "%d bolas, %s s para rellenar" % [tank_shots, num(refill_secs)]]]
