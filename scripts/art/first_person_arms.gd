class_name FirstPersonArms
extends Node3D
## Brazos y manos de Esquirla en primera persona, hijos de la cámara.
## Solo visuales: nunca bloquean ni retrasan una acción. Reaccionan a todo lo que hace el
## jugador: correr (balanceo), girar (inercia), saltar y caer (suben), aterrizar (golpe),
## deslizar (la mano izquierda baja al suelo y saca chispas), wall-run (la mano apoya en la
## pared), disparar (retroceso), cambiar de arma (bajada rápida de 0,14 s) e impulsos
## (las placas del antebrazo se ponen ámbar). La muñeca izquierda muestra la estamina.

const RIGHT_REST := Vector3(0.2, -0.22, -0.42)
const LEFT_REST := Vector3(-0.25, -0.27, -0.4)
const LEFT_SUPPORT := Vector3(-0.05, -0.23, -0.64)  # mano en el cañón (armas a dos manos)
const SWAP_TIME := 0.14
const ROBOT_RIGHT := "res://assets/models/robot/robot_brazo_der.res"
const ROBOT_LEFT := "res://assets/models/robot/robot_brazo_izq.res"

## Brazos del robot en lugar de los de Esquirla (niveles de pruebas). Se fija antes de setup().
var robot := false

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

var _heat_l: StandardMaterial3D
var _heat_r: StandardMaterial3D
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


func setup(p: Player) -> void:
	player = p
	_heat_l = Art.heatable(Color(0.32, 0.22, 0.13), Art.FURNACE)
	_heat_r = Art.heatable(Color(0.32, 0.22, 0.13), Art.FURNACE)
	_light_on = Art.glow(Art.EMERGENCY, 1.3)
	_light_off = Art.plate(Color(0.06, 0.12, 0.13), 0.2, 0.6)
	right = _arm(1.0, _heat_r)
	left = _arm(-1.0, _heat_l)
	for i in 3:
		var l := Art.box(left, Vector3(0.014, 0.008, 0.018), Vector3(0.0, 0.04, 0.05 + i * 0.026), _light_off)
		stamina_lights.append(l)
	weapon_root = Node3D.new()
	right.add_child(weapon_root)
	left_weapon_root = Node3D.new()
	left.add_child(left_weapon_root)
	_build_weapon()
	player.weapons.fired.connect(_on_fired)
	player.weapons.weapon_changed.connect(_on_weapon_changed)
	player.jumped.connect(func(_n): _jump_kick = 1.0)
	_prev_yaw = player.yaw
	_prev_pitch = player.pitch


## Mano + guantelete + antebrazo. side = 1 derecha, -1 izquierda.
func _arm(side: float, heat_mat: Material) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	if robot:
		var mi := MeshInstance3D.new()
		mi.mesh = load(ROBOT_RIGHT if side > 0.0 else ROBOT_LEFT)
		mi.material_override = RobotModel.material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		Art.box(root, Vector3(0.03, 0.012, 0.12), Vector3(side * 0.045, 0.0, 0.25), heat_mat, Vector3(0.2, side * -0.2, 0))
		return root
	var skin := Art.plate(Color(0.15, 0.16, 0.19), 0.45, 0.5)
	var armor := Art.plate(Color(0.25, 0.27, 0.31), 0.55, 0.45)
	var dark := Art.plate(Color(0.07, 0.075, 0.09), 0.3, 0.7)
	# Antebrazo hacia atrás y hacia fuera, hasta salir de la pantalla.
	Art.box(root, Vector3(0.085, 0.085, 0.5), Vector3(side * 0.05, -0.05, 0.26), skin, Vector3(0.12, side * -0.2, 0))
	Art.box(root, Vector3(0.1, 0.035, 0.3), Vector3(side * 0.045, -0.005, 0.2), armor, Vector3(0.12, side * -0.2, 0))
	Art.box(root, Vector3(0.07, 0.02, 0.16), Vector3(side * 0.04, 0.015, 0.22), heat_mat, Vector3(0.12, side * -0.2, 0))
	# Guantelete: dorso con actuadores y dedos segmentados.
	Art.box(root, Vector3(0.09, 0.07, 0.1), Vector3(0, 0, 0.02), armor)
	for i in 4:
		var x := side * (-0.03 + i * 0.02)
		Art.box(root, Vector3(0.016, 0.022, 0.05), Vector3(x, 0.0, -0.05), dark, Vector3(0.6, 0, 0))
		Art.box(root, Vector3(0.016, 0.006, 0.05), Vector3(x, 0.035, 0.01), Art.glow(Art.FURNACE, 0.5))
	Art.box(root, Vector3(0.02, 0.022, 0.05), Vector3(side * -0.05, -0.01, -0.02), dark, Vector3(0.3, side * 0.5, 0))
	return root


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


func _on_fired(_i: int) -> void:
	recoil = minf(recoil + player.weapons.weapon().kick * 1.6 + 0.04, 0.5)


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

	var common := bob + vertical + Vector3(_sway.x, _sway.y, 0)
	right.position = RIGHT_REST + right_offset + common + Vector3(0, -swap_dip, recoil * 0.12)
	right.rotation = right.rotation.lerp(r_rot + Vector3(recoil * 0.35, 0, roll), k)
	left.position = LEFT_REST + left_offset + common + Vector3(0, -swap_dip * 0.5, 0)
	left.rotation = left.rotation.lerp(l_rot + Vector3(0, 0, roll), k)

	# Chispas de la mano en el suelo al deslizar.
	if player.is_sliding and on_floor:
		_spark_t -= delta
		if _spark_t <= 0.0 and Fx.instance:
			_spark_t = 0.05
			sparks_emitted += 1
			var p := left.global_position
			Fx.instance.spark(Vector3(p.x, player.global_position.y + 0.05, p.z), Art.FURNACE, 0.5)

	# Placas calientes con los impulsos; luces de estamina en la muñeca.
	var target_heat := clampf(player.bonus_speed / 12.0, 0.0, 1.0)
	if player.is_sliding or player.is_wall_running:
		target_heat = maxf(target_heat, 0.7)
	heat = lerpf(heat, target_heat, minf(delta * 6.0, 1.0))
	_heat_l.emission_energy_multiplier = heat * 2.5
	_heat_r.emission_energy_multiplier = heat * 2.5
	var lit := ceili(player.stamina / Player.STAMINA_MAX * 3.0 - 0.001)
	for i in 3:
		stamina_lights[i].material_override = _light_on if i < lit else _light_off
	w.view_model_tick(delta, player.weapons.trigger_held)
