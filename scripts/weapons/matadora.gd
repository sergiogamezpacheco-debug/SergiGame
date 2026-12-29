class_name Matadora
extends Weapon
## Matadora (arma 6 del arsenal oficial): escopeta y motosierra en una sola arma.
## - Modo ESCOPETA: cada disparo suelta exactamente 8 proyectiles grandes que salen
##   todos en línea recta y en paralelo, sin ninguna dispersión lateral.
## - Botón ESPECIAL: el personaje tira de la cuerda de arranque, agarra el mango negro y la
##   motosierra se pone en marcha. Mantener el ataque acelera la cadena y corta.
##   Pulsar otra vez el especial suelta el mango, para la sierra y vuelve a la escopeta.
## No tiene recarga convencional.

enum Mode { SHOTGUN, PULLING, SAW, RELEASING }

## Valores ajustables.
var pellet_damage := 14.0
var pellets := 8
var shotgun_rate := 1.25        # disparos/s
var shotgun_range := 45.0
var falloff_from := 8.0           # daño completo hasta aquí (m); baja hasta falloff_min en falloff_to
var falloff_to := 28.0
var falloff_min := 0.4
var saw_damage := 13.0           # por mordisco
var saw_rate := 14.0            # mordiscos/s acelerando
var saw_reach := 2.5
var saw_arc := 75.0
var pull_time := 0.45           # tirar de la cuerda
var release_time := 0.22

var mode := Mode.SHOTGUN
var _t := 0.0
var revving := false
var saw_hits := 0
var last_pellet_hits := 0
var _idle_t := 0.0
var _chain_off := 0.0
var _chain_speed := 0.0
var _teeth: Array[MeshInstance3D] = []
var _cord: Node3D
var _body: Node3D
var _flame_mat: StandardMaterial3D
var _muzzle: MeshInstance3D
var _muzzle_t := 0.0
var _recoil := 0.0
var _ctrl: WeaponController

const BAR_LEN := 0.42
const TEETH := 10


func _init() -> void:
	display_name = "Matadora"
	description = "Escopeta de 8 proyectiles grandes en línea recta. Con el botón especial arranca su motosierra."
	color = Color(0.7, 0.3, 1.0)
	automatic = false
	_derive()
	sound = "matadora"
	kick = 0.35
	two_handed = true
	has_special = true
	shape = [Vector2(-1.0, -0.2), Vector2(-0.3, -0.2), Vector2(-0.2, -0.6), Vector2(0.9, -0.6), Vector2(1.0, -0.35),
		Vector2(1.0, 0.2), Vector2(-0.2, 0.2), Vector2(-0.3, 0.45), Vector2(-1.0, 0.45)]


func _derive() -> void:
	_apply_mode()


func is_saw() -> bool:
	return mode == Mode.SAW


func can_fire() -> bool:
	return mode == Mode.SHOTGUN or mode == Mode.SAW


## La motosierra no gasta cartuchos.
func uses_stock() -> bool:
	return mode == Mode.SHOTGUN


func special_ready() -> bool:
	return mode == Mode.SHOTGUN or mode == Mode.SAW


func special_label() -> String:
	return "ESCOPETA" if mode == Mode.SAW or mode == Mode.PULLING else "SIERRA"


func special_pressed(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	if mode == Mode.SHOTGUN:
		mode = Mode.PULLING
		_t = 0.0
		Sfx.play("cord_pull")
	elif mode == Mode.SAW:
		mode = Mode.RELEASING
		_t = 0.0
		revving = false


func on_unequip(_ctrl: WeaponController) -> void:
	mode = Mode.SHOTGUN
	revving = false
	_apply_mode()


func _apply_mode() -> void:
	automatic = mode == Mode.SAW
	fire_rate = saw_rate if mode == Mode.SAW else shotgun_rate
	sound = "" if mode == Mode.SAW else "matadora"
	kick = 0.012 if mode == Mode.SAW else 0.35


## Parte del daño que conserva cada proyectil a esa distancia.
func falloff(distance: float) -> float:
	return lerpf(1.0, falloff_min, clampf(inverse_lerp(falloff_from, falloff_to, distance), 0.0, 1.0))


func fire(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	if mode == Mode.SAW:
		var hits := ctrl.melee_sweep(saw_reach, saw_arc, saw_damage, 0.0, 0.0, "sierra")
		saw_hits += hits.size()
		return
	# 8 proyectiles en dos filas de 4, todos paralelos a la mira (sin dispersión).
	var b := ctrl.camera.global_transform.basis
	var dir := -b.z
	var origin := ctrl.camera.global_position
	var space := ctrl.get_world_3d().direct_space_state
	last_pellet_hits = 0
	for k in pellets:
		var col := k % 4
		var row := k / 4
		var off := b.x * ((col - 1.5) * 0.11) + b.y * ((row - 0.5) * 0.1)
		var q := PhysicsRayQueryParameters3D.create(origin + off, origin + off + dir * shotgun_range, WeaponController.HIT_MASK)
		q.exclude = [ctrl.player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			hit = {"miss_end": origin + off + dir * shotgun_range}
		elif hit["collider"] is Enemy:
			last_pellet_hits += 1
		if hit.has("position"):
			ctrl.damage_hit(hit, pellet_damage * falloff(origin.distance_to(hit["position"])))
		ctrl.tracer(hit, Color(0.8, 0.4, 1.0))
	_muzzle_t = 0.07
	_recoil = 1.0


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	_ctrl = ctrl
	_t += delta
	match mode:
		Mode.PULLING:
			if _t >= pull_time:
				mode = Mode.SAW
				_t = 0.0
				Sfx.play("chainsaw_rev", 0.8)
		Mode.RELEASING:
			if _t >= release_time:
				mode = Mode.SHOTGUN
				_t = 0.0
	_apply_mode()
	revving = mode == Mode.SAW and cur and held
	var target := 1.0 if revving else (0.25 if mode == Mode.SAW else 0.0)
	_chain_speed = move_toward(_chain_speed, target, delta * 4.0)
	_chain_off = fmod(_chain_off + delta * _chain_speed * 2.5, 1.0)
	if mode == Mode.SAW and cur:
		_idle_t -= delta
		if _idle_t <= 0.0:
			_idle_t = 0.16
			Sfx.play("chainsaw_rev" if revving else "chainsaw_idle", 1.0 + _chain_speed * 0.3, -3.0 if revving else -9.0)
		if revving and ctrl.player:
			ctrl.player.add_shake(0.012)
	_muzzle_t = maxf(_muzzle_t - delta, 0.0)
	_recoil = maxf(_recoil - delta * 3.5, 0.0)


func view_model_tick(_delta: float, _firing: bool) -> void:
	if not is_instance_valid(_body):
		return
	# Pose: en modo sierra el arma baja y gira para presentar la cadena por delante.
	var saw_k := 0.0
	match mode:
		Mode.PULLING:
			saw_k = clampf(_t / pull_time, 0.0, 1.0)
		Mode.SAW:
			saw_k = 1.0
		Mode.RELEASING:
			saw_k = 1.0 - clampf(_t / release_time, 0.0, 1.0)
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.004 * _chain_speed
	_body.rotation = Vector3(-0.35 * saw_k + _recoil * _recoil * 0.4, 0.0, 0.5 * saw_k)
	_body.position = Vector3(-0.05 * saw_k, -0.03 * saw_k, _recoil * _recoil * 0.1) + shake
	# Cuerda de arranque: sale hacia atrás al tirar y vuelve.
	if is_instance_valid(_cord):
		var pull := 0.0
		if mode == Mode.PULLING:
			var k := _t / pull_time
			pull = sin(clampf(k, 0.0, 1.0) * PI)
		_cord.position = Vector3(0.0, 0.17, 0.02 + pull * 0.28)
	# Dientes que corren por la espada de la sierra.
	for i in _teeth.size():
		var m := _teeth[i]
		if not is_instance_valid(m):
			continue
		var u := fmod(float(i) / _teeth.size() + _chain_off, 1.0)
		var top := u < 0.5
		var along := (u * 2.0) if top else ((u - 0.5) * 2.0)
		var z := -0.22 - (along if top else (1.0 - along)) * BAR_LEN
		m.position = Vector3(0.0, -0.025 if top else -0.105, z)
		m.rotation.x = 0.0 if top else PI
	if _flame_mat:
		_flame_mat.albedo_color = Color(0.75, 0.3, 1.0) * (1.0 + _chain_speed * 1.2)
	if is_instance_valid(_muzzle):
		_muzzle.visible = _muzzle_t > 0.0


func ammo_text() -> String:
	return "MOTOSIERRA" if mode == Mode.SAW else ("ARRANCANDO" if mode == Mode.PULLING else "ESCOPETA")


func build_view_model(root: Node3D) -> void:
	vm = root
	var black := Art.plate(Color(0.03, 0.03, 0.035), 0.4, 0.5)
	var steel := Art.plate(Color(0.3, 0.3, 0.32), 0.85, 0.3)
	var fire_c := Art.glow(Color(1.0, 0.45, 0.08), 1.5)
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_mat.albedo_color = Color(0.75, 0.3, 1.0)
	_body = Node3D.new()
	root.add_child(_body)
	Art.part(_body, LowPoly.block(Vector3(0.05, 0.13, 0.07), 0.015, 0.85), Vector3(0, -0.04, 0.0), black, Vector3(0.25, 0, 0))
	# Cajón negro de la escopeta con aristas biseladas y vetas moradas.
	Art.part(_body, LowPoly.loft([[-0.12, 0.07, 0.08], [0.06, 0.085, 0.09], [0.2, 0.07, 0.08]], 0.03, 0.006, 51), Vector3(0, 0.07, -0.06), black, Vector3(-PI / 2.0, 0, 0))
	for sx in [-1.0, 1.0]:
		Art.box(_body, Vector3(0.006, 0.014, 0.24), Vector3(sx * 0.087, 0.08, -0.08), _flame_mat)
	# Cuatro cañones cortos en fila (los 8 proyectiles salen en dos filas paralelas).
	for k in 4:
		Art.tube(_body, 0.018, 0.34, Vector3((k - 1.5) * 0.038, 0.1, -0.33), steel, 6)
	Art.part(_body, LowPoly.block(Vector3(0.17, 0.05, 0.05), 0.015, 0.9), Vector3(0, 0.1, -0.5), black)
	Art.box(_body, Vector3(0.15, 0.012, 0.012), Vector3(0, 0.13, -0.5), fire_c)
	# Espada de la motosierra bajo los cañones, con la cadena de dientes.
	Art.part(_body, LowPoly.loft([[0.0, 0.012, 0.05], [BAR_LEN, 0.012, 0.045], [BAR_LEN + 0.04, 0.012, 0.015]], 0.01), Vector3(0, -0.065, -0.2), steel, Vector3(-PI / 2.0, 0, 0))
	var tooth := LowPoly.spike(0.014, 0.03, 3)
	for k in TEETH:
		var m := Art.part(_body, tooth, Vector3.ZERO, steel)
		_teeth.append(m)
	# Motor con aletas y llamas talladas, mango negro superior y tirador de la cuerda.
	Art.part(_body, LowPoly.block(Vector3(0.13, 0.09, 0.12), 0.025, 0.85, 0.005, 52), Vector3(0, -0.03, -0.12), black)
	for z in [-0.08, -0.11, -0.14, -0.17]:
		Art.box(_body, Vector3(0.135, 0.006, 0.006), Vector3(0, -0.01, z), fire_c)
	Art.tube(_body, 0.015, 0.16, Vector3(0, 0.2, -0.16), black, 6)
	Art.box(_body, Vector3(0.015, 0.06, 0.015), Vector3(0, 0.17, -0.08), black)
	Art.box(_body, Vector3(0.015, 0.06, 0.015), Vector3(0, 0.17, -0.24), black)
	_cord = Node3D.new()
	_body.add_child(_cord)
	Art.box(_cord, Vector3(0.06, 0.018, 0.018), Vector3.ZERO, _flame_mat)
	Art.box(_cord, Vector3(0.004, 0.004, 0.1), Vector3(0, -0.02, -0.05), steel)
	_muzzle = MeshInstance3D.new()
	_muzzle.mesh = ProjectilePool.glow_mesh(Color(0.85, 0.5, 1.0), Vector3(0.09, 0, 0), true)
	_muzzle.position = Vector3(0, 0.1, -0.58)
	_muzzle.scale = Vector3(1.8, 1.0, 0.6)
	_muzzle.visible = false
	_body.add_child(_muzzle)


func stats() -> Array:
	return [["Daño", 0.85, "8 × %s en línea recta" % num(pellet_damage)],
		["Alcance", 0.25, "daño completo hasta %s m, %d %% desde %s m" % [num(falloff_from), roundi(falloff_min * 100.0), num(falloff_to)]],
		["Cadencia", 0.2, "%.1f disparos/s" % shotgun_rate],
		["Motosierra", 0.9, "%s por mordisco, %d/s" % [num(saw_damage), roundi(saw_damage * real_rate(saw_rate))]],
		["Tipo", 0.0, "Botón especial: escopeta / motosierra"]]
