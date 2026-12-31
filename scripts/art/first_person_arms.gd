class_name FirstPersonArms
extends Node3D
## Brazos y manos del protagonista (soldado robot) en primera persona, hijos de la cámara.
## Solo visuales: nunca bloquean ni retrasan una acción. Reaccionan a todo lo que hace el
## jugador: correr (balanceo), girar (inercia), saltar (la mano libre da el impulso), doble salto
## (los dos brazos se recogen), caer (se abren y tiemblan con el viento), aterrizar (golpe),
## deslizar (la mano izquierda baja abierta al suelo y saca chispas), wall-run (la mano apoya en la
## pared), disparar (retroceso), cambiar de arma (bajada rápida de 0,14 s), recibir daño (sacudida
## y aceite por el antebrazo) e impulsos (las luces verdes suben). La muñeca izquierda muestra la
## estamina.

const RIGHT_REST := Vector3(0.2, -0.22, -0.42)
const LEFT_REST := Vector3(-0.25, -0.27, -0.4)
const LEFT_SUPPORT := Vector3(-0.05, -0.23, -0.64)  # mano en el cañón (armas a dos manos)
const SWAP_TIME := 0.14

var player: Player
var right: Node3D        # mano derecha (empuñadura) + antebrazo
var left: Node3D         # mano izquierda + antebrazo
var weapon_root: Node3D  # modelo del arma actual
var left_weapon_root: Node3D  # parte del arma en la mano izquierda (Hojas gemelas)
var stamina_lights: Array[MeshInstance3D] = []

# Estado observable (también lo usan las pruebas).
var left_offset := Vector3.ZERO
var right_offset := Vector3.ZERO
var recoil := 0.0
var swap_timer := 0.0
var heat := 0.0
var sparks_emitted := 0

var oil_marks: Array[MeshInstance3D] = []   # etapas 1-3 del brazo derecho y del izquierdo

var _light: StandardMaterial3D
var _grip_l: MeshInstance3D
var _open_l: MeshInstance3D
var _flinch := 0.0
var _flinch_side := 1.0
var _tuck := 0.0
var _wind := 0.0
var _time := 0.0
var _light_on: Material
var _light_off: Material
var _bob := 0.0
var _sway := Vector2.ZERO
var _prev_yaw := 0.0
var _prev_pitch := 0.0
var _air := 0.0
var _land := 0.0
var _prev_vy := 0.0
var _was_floor := true
var _spark_t := 0.0
var _swap_built := true
var _jump_kick := 0.0
var _left_rot := Vector3.ZERO     # giro del brazo izquierdo sin contar el agarre al arma
var _hold := 0.0                  # 0..1: mano izquierda sujeta al arma (Weapon.holds_left)
var _hold_grip := Transform3D()


func setup(p: Player) -> void:
	player = p
	_light = ProtagonistMesh.light_material()
	_light_on = Art.glow(Art.EMERGENCY, 1.3)
	_light_off = Art.plate(Color(0.06, 0.12, 0.13), 0.2, 0.6)
	right = _arm(1.0)
	left = _arm(-1.0)
	for i in 3:
		var l := Art.box(left, Vector3(0.013, 0.007, 0.013), Vector3(0.018, 0.034, 0.088 + i * 0.024), _light_off, Vector3(-0.12, -0.2, 0))
		stamina_lights.append(l)
	weapon_root = Node3D.new()
	right.add_child(weapon_root)
	left_weapon_root = Node3D.new()
	left.add_child(left_weapon_root)
	_build_weapon()
	player.weapons.fired.connect(_on_fired)
	player.weapons.weapon_changed.connect(_on_weapon_changed)
	player.jumped.connect(_on_jumped)
	player.damaged.connect(_on_damaged)
	_prev_yaw = player.yaw
	_prev_pitch = player.pitch


## Mano + antebrazo del soldado robot (mallas en ProtagonistMesh). side = 1 derecha, -1 izquierda.
func _arm(side: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var tag := "_r" if side > 0.0 else "_l"
	var skin := ProtagonistMesh.worn_skin()
	ProtagonistMesh.instance(root, "fp_arm" + tag, _light, skin)
	var grip := ProtagonistMesh.instance(root, "fp_grip" + tag, _light, skin)
	if side < 0.0:
		_grip_l = grip
		_open_l = ProtagonistMesh.instance(root, "fp_open_l", _light, skin)
		_open_l.visible = false
	# Aceite que chorrea por el brazo cuando queda poca vida.
	for i in 3:
		var o := MeshInstance3D.new()
		o.mesh = ProtagonistMesh.part("fp_oil_%d" % (i + 1))
		o.material_override = _oil_material()
		o.scale.x = side
		o.visible = false
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(o)
		oil_marks.append(o)
	return root


static func _oil_material() -> StandardMaterial3D:
	var m := Art.plate(Color(0.018, 0.014, 0.018), 0.5, 0.12)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED   # las del brazo izquierdo van reflejadas
	return m


func _build_weapon() -> void:
	for c in weapon_root.get_children():
		c.queue_free()
	for c in left_weapon_root.get_children():
		c.queue_free()
	var w := player.weapons.weapon()
	var model := Node3D.new()
	weapon_root.add_child(model)
	var lmodel := Node3D.new()
	left_weapon_root.add_child(lmodel)
	model.set_meta("left", lmodel)
	w.vm = model
	w.build_view_model(model)
	_aim_shape = _measure(w, model)


## Caja del arma tal como queda apuntando: de ella sale dónde ponerla, así cada una sube a su manera.
func _measure(w: Weapon, model: Node3D) -> AABB:
	var box := AABB()
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.visible or m.name.contains("flash"):
			continue
		var xf := Transform3D()
		var n: Node3D = m
		while n != weapon_root:
			xf = n.transform * xf
			n = n.get_parent()
		var b := Transform3D(w.aim_basis) * xf * m.mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	return box


## La mano izquierda se pega al arma que lo pide y la acompaña. La suelta para apoyarse en el suelo o en
## la pared, salvo si está recargando.
func _hold_weapon(w: Weapon, delta: float) -> void:
	var busy := (player.is_sliding or (player.is_wall_running and _left_rot.z > 0.3)) and w.reload_left <= 0.0
	_hold = move_toward(_hold, 1.0 if w.holds_left and not busy else 0.0, delta * 9.0)
	if w.holds_left:
		_hold_grip = w.left_grip
	if _hold > 0.0:
		left.transform = left.transform.interpolate_with(right.transform * _hold_grip, smoothstep(0.0, 1.0, _hold))


var _aim_shape := AABB()


## Apuntar sin mira. Las de fuego se centran con el lomo justo bajo el punto de mira, más bajas cuanto más abultan; las de
## cuerpo a cuerpo suben a la guardia, cruzadas por delante.
func _raise_weapon(w: Weapon) -> void:
	var k := smoothstep(0.0, 1.0, w.aim)
	var before := right.position
	if w.is_melee():
		var guard := Vector3(0.1 if w.dual else 0.07, -0.15, -0.4) + Vector3(_sway.x, _sway.y, 0) * 0.5
		right.transform = right.transform.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.45, 0.25, 0.55 if not w.dual else 0.3)), guard), k)
	else:
		var turn := w.aim_basis.rotated(Vector3.RIGHT, recoil * 0.12)
		var top := Vector3(_aim_shape.get_center().x, _aim_shape.end.y, 0)
		var low := 0.03 + _aim_shape.size.y * 0.16 + _aim_shape.size.x * 0.12
		right.transform = right.transform.interpolate_with(Transform3D(turn, Vector3(_sway.x * 0.3, _sway.y * 0.3 - low, -0.34 + recoil * 0.06) - top), k)
	_aim_shift = right.position - before


var _aim_shift := Vector3.ZERO


## Sube el arma hasta que la mira queda en el centro de la pantalla. El balanceo casi desaparece.
func _aim_weapon(w: Weapon) -> void:
	var turn := w.aim_basis.rotated(Vector3.RIGHT, recoil * 0.05)
	var at := Vector3(_sway.x * 0.15, _sway.y * 0.15, -w.aim_distance + recoil * 0.03) - turn * w.aim_eye
	right.transform = right.transform.interpolate_with(Transform3D(turn, at), smoothstep(0.0, 1.0, w.aim))


func _on_fired(_i: int) -> void:
	recoil = minf(recoil + player.weapons.weapon().kick * 1.6 + 0.04, 0.5)


func _on_jumped(n: int) -> void:
	_jump_kick = 1.0
	if n >= 2:
		_tuck = 1.0


func _on_damaged(amount: float, _from: Vector3) -> void:
	_flinch = minf(_flinch + amount / 30.0, 1.0)
	_flinch_side = 1.0 if randf() < 0.5 else -1.0


func _on_weapon_changed(_i: int) -> void:
	swap_timer = SWAP_TIME
	_swap_built = false


func _process(delta: float) -> void:
	if player == null:
		return
	var v := player.velocity
	var hs := Vector2(v.x, v.z).length()
	var on_floor := player.is_on_floor()
	var w := player.weapons.weapon()
	var k := minf(delta * 14.0, 1.0)

	# Balanceo al correr (más rápido en la pared).
	if (on_floor and not player.is_sliding) or player.is_wall_running:
		_bob += delta * hs * (0.75 if player.is_wall_running else 0.55)
	var bob_amt := clampf(hs / 13.0, 0.0, 1.6) * (0.0 if player.is_sliding else 1.0)
	var bob := Vector3(sin(_bob) * 0.012, -absf(cos(_bob)) * 0.012, 0.0) * bob_amt

	# Inercia al girar la cámara: los brazos se quedan un poco atrás.
	var dyaw := wrapf(player.yaw - _prev_yaw, -PI, PI)
	var dpitch := player.pitch - _prev_pitch
	_prev_yaw = player.yaw
	_prev_pitch = player.pitch
	var sway_target := Vector2(clampf(-dyaw * 0.9, -0.06, 0.06), clampf(dpitch * 0.9, -0.05, 0.05))
	_sway = _sway.lerp(sway_target, minf(delta * 10.0, 1.0))

	# Salto / caída: los brazos suben al caer; golpe al aterrizar.
	if on_floor and not _was_floor and _prev_vy < -6.0:
		_land = clampf(-_prev_vy / 25.0, 0.2, 1.0)
	_was_floor = on_floor
	_prev_vy = v.y
	var air_target := 0.0 if on_floor or player.is_wall_running else clampf(-v.y * 0.005, -0.03, 0.07)
	_air = lerpf(_air, air_target, k)
	_land = move_toward(_land, 0.0, delta * 4.0)
	_jump_kick = move_toward(_jump_kick, 0.0, delta * 5.0)
	_tuck = move_toward(_tuck, 0.0, delta * 3.0)
	_flinch = move_toward(_flinch, 0.0, delta * 3.5)
	# Viento de una caída larga: los brazos tiemblan.
	_wind = lerpf(_wind, clampf((-v.y - 7.0) / 14.0, 0.0, 1.0) if not on_floor and not player.is_wall_running else 0.0, minf(delta * 5.0, 1.0))
	_time += delta
	var shake := Vector3(sin(_time * 31.0), sin(_time * 37.0 + 1.0), 0.0) * 0.0035 * _wind
	var vertical := Vector3(0, _air + _jump_kick * 0.04 - _land * 0.06, 0)

	# Ladeo con el movimiento lateral.
	var local_v := player.global_transform.basis.inverse() * v
	var roll := clampf(-local_v.x / 13.0, -1.0, 1.0) * 0.06

	# Destino de cada mano según la acción.
	var l_target := LEFT_SUPPORT if w.two_handed else LEFT_REST
	if w.dual:
		l_target = Vector3(-RIGHT_REST.x, RIGHT_REST.y, RIGHT_REST.z)
	var r_target := RIGHT_REST
	var l_rot := Vector3.ZERO
	var r_rot := Vector3.ZERO
	if player.is_sliding:
		l_target = Vector3(-0.36, -0.44, -0.46)  # mano hacia el suelo (visible en la esquina)
		l_rot = Vector3(-0.6, 0, 0.5)
		r_target = RIGHT_REST + Vector3(0.0, -0.03, 0.02)
		r_rot = Vector3(0, 0, -0.12)
	elif player.is_wall_running:
		var cam_right := player.camera.global_transform.basis.x
		if player.wall_normal.dot(cam_right) > 0.0:  # la pared está a la izquierda
			l_target = Vector3(-0.55, -0.02, -0.32)
			l_rot = Vector3(0, 0, 1.2)
		else:  # pared a la derecha: el brazo del arma se abre hacia ella
			r_target = RIGHT_REST + Vector3(0.1, 0.03, 0.02)
			r_rot = Vector3(0, 0, -0.35)
	elif not on_floor:
		# La mano libre acompaña: tira hacia delante al subir y se abre a un lado al caer.
		var free := 0.0 if w.two_handed or w.dual else 1.0
		if v.y > 0.0:
			l_target += Vector3(0.02, 0.05, -0.07) * free
			l_rot = Vector3(0.35, 0, 0.1) * free
		else:
			l_target += Vector3(-0.05, 0.05, 0.0) * free * minf(-v.y / 8.0, 1.0) + Vector3(-0.05, 0.03, 0.0) * free * _wind
			l_rot = Vector3(0.25, 0.15, 0.5) * free * maxf(_wind, minf(-v.y / 16.0, 1.0))
			r_target += Vector3(0.02, 0.015, 0.0) * _wind
			r_rot = Vector3(0.05, 0, -0.1) * _wind
	# Esquiva: los brazos se quedan atrás y se ladean; la mano libre se abre para equilibrarse.
	var lean := player.dodge_lean
	var dodge_shift := Vector3(-lean * 0.075, -absf(lean) * 0.035, absf(lean) * 0.03)
	roll += lean * 0.22
	if not w.two_handed and not w.dual:
		l_rot += Vector3(0.15, 0, 0.45) * absf(lean)
	var open := (absf(lean) > 0.35 or player.is_sliding or (player.is_wall_running and l_rot.z > 1.0) or (_wind > 0.35 and not on_floor)) and left_weapon_root.get_child_count() <= 1 and not w.two_handed and not w.dual
	if _open_l.visible != open:
		_open_l.visible = open
		_grip_l.visible = not open
	r_target += w.grip_shift
	r_rot += w.grip_turn
	left_offset = left_offset.lerp(l_target - LEFT_REST, k)
	right_offset = right_offset.lerp(r_target - RIGHT_REST, k)

	# Retroceso (muelle) y cambio de arma (bajada y subida).
	recoil = move_toward(recoil, 0.0, delta * (2.5 + recoil * 10.0))
	var swap_dip := 0.0
	if swap_timer > 0.0:
		swap_timer = maxf(swap_timer - delta, 0.0)
		var t := 1.0 - swap_timer / SWAP_TIME
		swap_dip = sin(t * PI) * 0.16
		if t >= 0.5 and not _swap_built:
			_build_weapon()
			_swap_built = true

	var hit := _flinch * _flinch
	var common := bob + vertical + shake + Vector3(_sway.x + _flinch_side * hit * 0.03, _sway.y - hit * 0.035, hit * 0.05) + dodge_shift
	right.position = RIGHT_REST + right_offset + common + Vector3(-_tuck * 0.02, -swap_dip - _tuck * 0.03, recoil * 0.12 + _tuck * 0.04)
	right.rotation = right.rotation.lerp(r_rot + Vector3(recoil * 0.35 + _tuck * 0.12, 0, roll + _flinch_side * hit * 0.12), k)
	_aim_shift = Vector3.ZERO
	if w.aim > 0.0 and w.sighted:
		_aim_weapon(w)
	elif w.aim > 0.0:
		_raise_weapon(w)
	left.position = LEFT_REST + left_offset + common + Vector3(_tuck * 0.05, -swap_dip * 0.5 - _tuck * 0.02, _tuck * 0.05)
	_left_rot = _left_rot.lerp(l_rot + Vector3(_tuck * 0.4, 0, roll + _flinch_side * hit * 0.2), k)
	left.rotation = _left_rot
	if w.dual:
		left.position += Vector3(-_aim_shift.x, _aim_shift.y, _aim_shift.z)
		left.rotation += Vector3(0.45, -0.25, -0.3) * smoothstep(0.0, 1.0, w.aim)
	elif w.two_handed:
		left.position += _aim_shift
	_hold_weapon(w, delta)

	# Chispas de la mano en el suelo al deslizar.
	if player.is_sliding and on_floor:
		_spark_t -= delta
		if _spark_t <= 0.0 and Fx.instance:
			_spark_t = 0.05
			sparks_emitted += 1
			var p := left.global_position
			Fx.instance.spark(Vector3(p.x, player.global_position.y + 0.05, p.z), Art.FURNACE, 0.5)

	# Las luces verdes suben con los impulsos; luces de estamina en la muñeca.
	var target_heat := clampf(player.bonus_speed / 12.0, 0.0, 1.0)
	if player.is_sliding or player.is_wall_running:
		target_heat = maxf(target_heat, 0.7)
	heat = lerpf(heat, target_heat, minf(delta * 6.0, 1.0))
	var glow := 0.75 + heat * 1.0
	_light.albedo_color = Color(glow, glow, glow)
	# Aceite por los antebrazos según la vida que queda.
	var stage := player.oil_stage()
	for i in oil_marks.size():
		oil_marks[i].visible = i % 3 < stage
	var lit := ceili(player.stamina / Player.STAMINA_MAX * 3.0 - 0.001)
	for i in 3:
		stamina_lights[i].material_override = _light_on if i < lit else _light_off
	w.view_model_tick(delta, player.weapons.trigger_held)
