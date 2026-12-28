class_name Lanzamisiles
extends Weapon
## Lanzamisiles teledirigidos (arma 3 del arsenal oficial). Misiles de enorme potencia con
## explosión grande que derriba. NO persiguen a los enemigos: vuelan rectos y solo corrigen
## un poco su trayectoria hacia un enemigo que pase cerca de su recorrido (giro limitado).
## Un misil cada 4 s. La explosión no hiere al jugador; solo lo empuja.

## Valores ajustables.
var damage := 190.0
var radius := 6.0
var direct_bonus := 40.0
var missile_speed := 32.0
var reload_secs := 4.0
var steer_cone_deg := 22.0      # solo corrige hacia enemigos dentro de este cono delante del misil
var steer_range := 20.0
var steer_rate := 0.9           # rad/s máximo de giro (corrección ligera, nunca un giro cerrado)
var knock := 13.0               # derribo
var knock_stun := 0.7
var self_push := 10.0

const POOL := 4

var pool := ProjectilePool.new()
var explosions := 0
var steer_total := 0.0          # grados que han girado los misiles (pruebas)
var _smoke_t := 0.0
var _flash_light: OmniLight3D
var _flash_t := 0.0
var _loaded: Node3D             # misil visible en el lanzador
var _lights: Array[MeshInstance3D] = []
var _blink := 0.0
var _recoil := 0.0


func _init() -> void:
	display_name = "Lanzamisiles"
	description = "Misiles enormes que derriban. Vuelan rectos y solo corrigen un poco hacia enemigos cerca de su camino."
	color = Color(1.0, 0.55, 0.1)
	automatic = false
	fire_rate = 1.0
	sound = "missile"
	kick = 0.45
	two_handed = true
	uses_energy = true
	energy_per_shot = 1.0
	energy_regen_delay = 0.0
	_derive()
	shape = [Vector2(-1.0, -0.35), Vector2(0.8, -0.35), Vector2(1.0, -0.15), Vector2(1.0, 0.25), Vector2(0.2, 0.25),
		Vector2(0.1, 0.6), Vector2(-0.25, 0.6), Vector2(-0.3, 0.25), Vector2(-1.0, 0.25)]


func _derive() -> void:
	energy_regen = 1.0 / reload_secs


func has_ammo() -> bool:
	return energy >= 0.999


func _setup_pool(ctrl: WeaponController) -> void:
	if pool.ready():
		return
	pool.setup(ctrl, ProjectilePool.glow_mesh(Color(1.0, 0.7, 0.25), Vector3(0.09, 0.09, 0.25)), POOL)
	var body_mat := Art.plate(Color(0.16, 0.16, 0.17), 0.6, 0.4)
	var red := Art.glow(Color(1.0, 0.15, 0.05), 1.5)
	for m in pool.meshes:
		var b := Art.part(m, LowPoly.loft([[0.0, 0.07, 0.07], [0.5, 0.07, 0.07], [0.66, 0.02, 0.02]], 0.03), Vector3(0, 0, 0.05), body_mat, Vector3(-PI / 2.0, 0, 0))
		b.scale = Vector3.ONE
		Art.box(m, Vector3(0.15, 0.015, 0.08), Vector3(0, 0, -0.05), body_mat)
		Art.box(m, Vector3(0.015, 0.15, 0.08), Vector3(0, 0, -0.05), body_mat)
		Art.box(m, Vector3(0.145, 0.02, 0.02), Vector3(0, 0, -0.45), red)
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.55, 0.2)
	_flash_light.omni_range = 14.0
	_flash_light.light_energy = 0.0
	_flash_light.shadow_enabled = false
	_flash_light.top_level = true
	_flash_light.visible = false
	ctrl.add_child(_flash_light)


func prepare(ctrl: WeaponController) -> void:
	_setup_pool(ctrl)


func fire(ctrl: WeaponController) -> void:
	_setup_pool(ctrl)
	var dir := ctrl.aim_dir()
	var from := ctrl.camera.global_position + ctrl.camera.global_transform.basis * Vector3(0.14, -0.08, -0.8)
	var aim := ctrl.hitscan(dir, 200.0)
	var target: Vector3 = aim.get("position", aim.get("miss_end", from + dir * 60.0))
	var d := target - from
	var vdir := d.normalized() if d.length() > 1.5 else dir
	pool.fire(from, vdir * missile_speed, {}, 4.0)
	_recoil = 1.0
	if ctrl.player:
		ctrl.player.add_shake(0.2)


func tick(ctrl: WeaponController, delta: float, _held: bool, _cur: bool) -> void:
	_flash_t = maxf(_flash_t - delta, 0.0)
	if _flash_light:
		_flash_light.light_energy = 6.0 * _flash_t / 0.25
		_flash_light.visible = _flash_t > 0.0
	_recoil = maxf(_recoil - delta * 2.5, 0.0)
	if not pool.ready():
		return
	_smoke_t -= delta
	var smoke := _smoke_t <= 0.0
	if smoke:
		_smoke_t = 0.05
	for i in pool.meshes.size():
		if pool.life[i] <= 0.0:
			continue
		_steer(ctrl, i, delta)
		if smoke and Fx.instance:
			Fx.instance.spark(pool.pos[i] - pool.vel[i].normalized() * 0.4, Color(0.5, 0.45, 0.42), 1.2)
		if pool.life[i] <= delta:
			explode(ctrl, pool.pos[i])
	pool.step(ctrl, delta, func(_i: int, hit: Dictionary) -> bool:
		var col: Object = hit["collider"]
		if col is Enemy:
			ctrl.damage_hit(hit, direct_bonus, "misiles")
		explode(ctrl, hit["position"] + hit.get("normal", Vector3.ZERO) * 0.3)
		return true)


## Corrección ligera: busca el enemigo más alineado con su vuelo (dentro de un cono
## estrecho) y gira hacia él como mucho steer_rate rad/s. Fuera del cono vuela recto.
## Centro del cuerpo. La calavera vuela y ya tiene el suyo en su posición: a 0,9 m el misil le pasaba por encima.
static func _middle(e: Enemy) -> Vector3:
	return e.global_position + (Vector3.ZERO if e is Calavera else Vector3(0, 0.9, 0))


func _steer(ctrl: WeaponController, i: int, delta: float) -> void:
	var v := pool.vel[i]
	var fwd := v.normalized()
	var best: Enemy = null
	var best_dot := cos(deg_to_rad(steer_cone_deg))
	for e in ctrl.get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or not en.alive:
			continue
		var to := _middle(en) - pool.pos[i]
		var dist := to.length()
		if dist > steer_range or dist < 1.0:
			continue
		var dt := to.normalized().dot(fwd)
		if dt > best_dot:
			best_dot = dt
			best = en
	if best == null:
		return
	var want := (_middle(best) - pool.pos[i]).normalized()
	var ang := fwd.angle_to(want)
	var turn := minf(ang, steer_rate * delta)
	if ang < 0.001:
		return
	var axis := fwd.cross(want).normalized()
	if axis.length() < 0.5:
		return
	pool.vel[i] = fwd.rotated(axis, turn) * v.length()
	steer_total += rad_to_deg(turn)


func explode(ctrl: WeaponController, at: Vector3) -> void:
	explosions += 1
	ctrl.area_damage(at, radius, damage, "misiles")
	# Derribo: lanza a los enemigos hacia fuera y los deja aturdidos (los pesados solo se tambalean).
	for e in ctrl.get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or not en.alive:
			continue
		var off := en.global_position - at
		var dist := off.length()
		if dist <= radius + en.radius:
			var k := 1.0 - clampf(dist / radius, 0.0, 1.0) * 0.5
			var flat := Vector3(off.x, 0, off.z).normalized() if Vector2(off.x, off.z).length() > 0.1 else Vector3.FORWARD
			en.knockback(flat * knock * k + Vector3.UP * knock * 0.5 * k, knock_stun)
	Sfx.play("big_boom")
	Sfx.play("explosion", 0.7)
	if Gore.instance:
		Gore.instance.explosion(at, "misiles")
	if Fx.instance:
		Fx.instance.burst(at, Color(1.0, 0.45, 0.05), 18, 13.0)
		Fx.instance.burst(at, Color(1.0, 0.9, 0.5), 8, 6.0)
		Fx.instance.burst(at, Color(0.3, 0.28, 0.27), 8, 4.0)
	if _flash_light:
		_flash_light.global_position = at + Vector3.UP * 0.8
		_flash_t = 0.25
	var p := ctrl.player
	if p:
		var c := p.global_position + Vector3(0, 0.9, 0)
		var dist := c.distance_to(at)
		if dist < radius:
			var k := 1.0 - dist / radius
			var away := (c - at).normalized() if dist > 0.1 else Vector3.UP
			p.velocity += (away + Vector3.UP * 0.4).normalized() * self_push * k
			p.add_shake(0.45 * k)
		elif dist < radius * 3.0:
			p.add_shake(0.18)


func view_model_tick(delta: float, _firing: bool) -> void:
	_blink += delta
	if is_instance_valid(_loaded):
		_loaded.visible = has_ammo()
		_loaded.position.z = -0.05 - 0.25 * (1.0 - energy) if not has_ammo() else -0.05
	var on := has_ammo() or fmod(_blink, 0.5) < 0.25
	for l in _lights:
		if is_instance_valid(l):
			l.visible = on
	if is_instance_valid(vm):
		vm.position.z = _recoil * _recoil * 0.12
		vm.rotation.x = _recoil * _recoil * 0.3


func hud_meter() -> float:
	return energy


func hud_meter_color() -> Color:
	return color if has_ammo() else Color(0.55, 0.45, 0.35)


func ammo_text() -> String:
	return "LISTO" if has_ammo() else "%.1f s" % ((1.0 - energy) * reload_secs)


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.17, 0.16, 0.15), 0.6, 0.45)
	var dark := Art.plate(Color(0.05, 0.05, 0.055), 0.3, 0.7)
	var hazard := Art.plate(Color(0.7, 0.45, 0.05), 0.2, 0.6)
	var red := Art.glow(Color(1.0, 0.12, 0.05), 1.6)
	var ember := Art.glow(color, 1.3)
	Art.part(root, LowPoly.block(Vector3(0.05, 0.13, 0.07), 0.015, 0.85), Vector3(0, -0.04, 0.0), dark, Vector3(0.25, 0, 0))
	# Tubo de lanzamiento octogonal grueso, con boca abocinada y bandas de aviso.
	Art.tube(root, 0.065, 0.62, Vector3(0, 0.11, -0.24), steel, 8)
	Art.tube(root, 0.075, 0.07, Vector3(0, 0.11, -0.58), dark, 8, 0.09)
	for z in [-0.4, -0.1]:
		Art.tube(root, 0.068, 0.03, Vector3(0, 0.11, z), hazard, 8)
	# Misil cargado visible por la ventana superior (desaparece al disparar).
	_loaded = Node3D.new()
	root.add_child(_loaded)
	_loaded.position = Vector3(0, 0.0, -0.05)
	Art.part(_loaded, LowPoly.loft([[0.0, 0.03, 0.03], [0.3, 0.03, 0.03], [0.4, 0.005, 0.005]], 0.012), Vector3(0, 0.19, 0.0), Art.plate(Color(0.6, 0.6, 0.62), 0.5, 0.4), Vector3(-PI / 2.0, 0, 0))
	Art.box(_loaded, Vector3(0.062, 0.012, 0.03), Vector3(0, 0.19, -0.25), red)
	Art.box(root, Vector3(0.04, 0.02, 0.36), Vector3(0, 0.175, -0.2), dark)
	# Mira lateral y luces de advertencia (parpadean mientras recarga).
	Art.part(root, LowPoly.block(Vector3(0.05, 0.06, 0.1), 0.015, 0.8), Vector3(-0.12, 0.16, -0.1), dark)
	Art.box(root, Vector3(0.035, 0.035, 0.01), Vector3(-0.12, 0.165, -0.155), ember)
	for x in [-0.07, 0.07]:
		var l := Art.box(root, Vector3(0.02, 0.02, 0.02), Vector3(x * 0.8, 0.18, -0.5), red)
		_lights.append(l)
	Art.box(root, Vector3(0.12, 0.03, 0.12), Vector3(0, 0.03, -0.08), steel)


func stats() -> Array:
	return [["Daño", 1.0, "%d en área de %s m, derriba" % [roundi(damage), num(radius)]],
		["Cadencia", 0.06, "1 misil cada %s s" % num(reload_secs)],
		["Guiado", 0.25, "corrige un poco (cono de %d°)" % steer_cone_deg],
		["Tipo", 0.0, "Explosión: no te hiere, te empuja"]]
