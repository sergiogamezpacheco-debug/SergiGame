class_name NinjaInfernal
extends Enemy
## Ninja infernal: secuaz demoníaco del Samurái infernal. Rápido y habilidoso, de dificultad
## media-alta, pero sin mucha vida: lo peligroso es que se mueve, esquiva y desvía disparos.
##
## Habilidades:
##   shurikens            lanza 2-3 estrellas que corrigen un poco el rumbo durante un instante
##   corte rápido         se acerca a toda velocidad y da dos tajos seguidos; luego se recupera
##   desplazamiento       a veces, al recibir un disparo, se aparta de un salto (lateral o atrás)
##   ataque descendente   anillo rojo donde va a caer, salta y cae katana abajo con onda de choque
##   desvío de proyectiles con la katana desvía algunos disparos frontales mientras te vigila;
##                        no desvía explosiones, cuerpo a cuerpo, rayos ni golpes muy fuertes,
##                        y su guardia se rompe tras varios desvíos seguidos
##   último ataque        con muy poca vida se lanza a por ti y da un último corte; después
##                        muere con el siguiente golpe (sin segunda fase ni curarse)
##
## Ventanas para atacarle: mientras ataca o se recupera no desvía, y tras fallar un corte o
## aterrizar se queda vendido un momento (recibe más daño). Todos los valores, abajo.

enum State { STALK, THROW_WINDUP, APPROACH, SLASH_WINDUP, SLASH, RECOVER, DASH, LEAP_WINDUP, LEAP, LAND, LAST_DASH, LAST_CUT }

# ------------------------------------------------------------------ valores ajustables
var health_value := 150.0         # Condenado 55, Depredador 75, Juggernaut 650
var run_speed := 9.0
var accel_value := 38.0
var turn_speed := 6.0
var keep_distance := 11.0         # distancia a la que te vigila lanzando shurikens
var rest_time := 1.0              # descanso entre habilidades (+ hasta 0,5 s al azar)
# Shurikens
var throw_min := 6.0
var throw_max := 26.0
var throw_windup := 0.45
var shuriken_min := 2
var shuriken_max := 3
var shuriken_spread := 9.0        # grados entre estrellas
var shuriken_speed := 22.0
var shuriken_damage := 8.0
var shuriken_steer := 0.45        # segundos que corrigen el rumbo
var shuriken_turn := 40.0         # grados por segundo que pueden girar mientras corrigen
# Corte rápido
var slash_trigger := 9.0          # más cerca de esto puede lanzarse a cortar
var approach_speed := 15.0
var approach_time := 0.9
var slash_reach := 2.6
var slash_arc := 120.0            # grados delante de él
var slash_windup := 0.32
var slash_gap := 0.28             # entre el primer y el segundo tajo
var slash_damage := 15.0
var recover_time := 0.9
var recover_vulnerable := 1.4     # multiplica el daño que recibe mientras se recupera
# Desplazamiento sombrío
var dash_speed := 17.0
var dash_time := 0.22
var dash_cooldown_time := 2.6
var dash_chance := 0.6            # probabilidad de apartarse al recibir un disparo
# Ataque descendente
var leap_min := 7.0
var leap_max := 16.0
var leap_windup := 0.7
var leap_radius := 3.0
var leap_damage := 22.0
var leap_cooldown_time := 6.0
var land_time := 0.6
# Desvío de proyectiles
var deflect_max_damage := 30.0    # impactos más fuertes que esto le atraviesan la guardia
var deflect_chance := 0.55
var deflect_arc := 70.0           # grados a cada lado de su frente
var guard_max := 4                # desvíos seguidos antes de que se rompa la guardia
var guard_regen := 1.3            # segundos para recuperar un desvío
var guard_break_time := 3.0
# Último ataque
var last_threshold := 0.18        # fracción de vida
var last_overkill := 60.0         # un golpe que se pase de esto lo mata sin último ataque
var last_dash_speed := 20.0
var last_dash_time := 0.8
var last_windup := 0.22
var last_damage := 20.0

# ------------------------------------------------------------------ estado
var state := State.STALK
var timer := 0.0
var cooldown := 1.2
var dash_cooldown := 0.0
var leap_cooldown := 2.0
var guard := 4
var guard_broken := 0.0
var last_used := false
var last_attack := ""
var force_attack := ""
# Contadores para las pruebas
var hits := 0
var misses := 0
var shurikens_thrown := 0
var dashes := 0
var deflects := 0
var leaps := 0
var slashes := 0
var last_attacks := 0
var attack_hit := false

var _dir := Vector3.FORWARD
var _target := Vector3.ZERO
var _slash_i := 0
var _guard_t := 0.0
var _parry_t := 0.0
var _orbit_side := 1.0
var _orbit_timer := 2.0
var _ring: MeshInstance3D

var _torso: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _sword: Node3D
var _hand_star: Node3D
var _scarf: Array[Node3D] = []
var _eye_mat: StandardMaterial3D
var _blade_mat: StandardMaterial3D
var _star_mat: StandardMaterial3D


func _build() -> void:
	enemy_name = "Ninja infernal"
	max_health = health_value
	accel = accel_value
	color = Color(1, 0.08, 0.1)
	radius = 0.45
	crit_multiplier = 2.2
	death_sound = "creature_death"
	death_time = 0.9
	guard = guard_max
	var b := BoxShape3D.new()
	b.size = Vector3(0.6, 1.5, 0.45)
	add_shape(b, Vector3(0, 0.75, 0))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.34, 0.36, 0.36)
	weak_shape = add_shape(hb, Vector3(0, 1.66, 0))

	var black := make_mat(Color(0.045, 0.04, 0.05), 0.02, 0.35, 0.55)
	var plate := make_mat(Color(0.11, 0.1, 0.115), 0.02, 0.5, 0.45)
	var cloth := make_mat(Color(0.42, 0.03, 0.04), 0.25, 0.0, 0.9)
	var red := glow_mat(Color(1, 0.06, 0.05), 1.4)
	_eye_mat = glow_mat(Color(1, 0.05, 0.04), 2.6)
	_blade_mat = glow_mat(Color(1, 0.12, 0.05), 1.3)
	_star_mat = make_mat(Color(0.7, 0.72, 0.78), 0.05, 0.9, 0.3)
	var LP := LowPoly

	# Piernas finas: muslo, rodillera con grieta roja, espinilla y pie en punta.
	for sx in [-1.0, 1.0]:
		var leg := add_pivot(Vector3(sx * 0.15, 0.92, 0))
		add_mesh(LP.loft([[-0.46, 0.08, 0.09], [-0.2, 0.11, 0.12], [0.02, 0.1, 0.11]], 0.035, 0.01, 21), Vector3.ZERO, black, leg)
		add_mesh(LP.block(Vector3(0.16, 0.14, 0.08), 0.03, 0.75, 0.0, 22), Vector3(0, -0.47, -0.1), plate, leg)
		add_mesh(box(Vector3(0.02, 0.09, 0.02)), Vector3(0, -0.47, -0.145), red, leg)
		add_mesh(LP.loft([[-0.9, 0.075, 0.08], [-0.48, 0.095, 0.1]], 0.03, 0.01, 23), Vector3.ZERO, black, leg)
		add_mesh(LP.block(Vector3(0.14, 0.08, 0.3), 0.03, 0.7, 0.0, 24), Vector3(0, -0.88, -0.07), plate, leg)
		_legs.append(leg)

	_torso = add_pivot(Vector3(0, 0.92, 0))
	# Cintura estrecha con fajín rojo, pecho en V y hombreras pequeñas con púa.
	add_mesh(LP.loft([[-0.04, 0.15, 0.11], [0.14, 0.17, 0.12]], 0.05, 0.01, 25), Vector3.ZERO, cloth, _torso)
	add_mesh(LP.loft([[0.12, 0.17, 0.12], [0.36, 0.24, 0.15], [0.56, 0.27, 0.15], [0.66, 0.16, 0.11]], 0.06, 0.015, 26), Vector3.ZERO, black, _torso)
	for sx in [-1.0, 1.0]:
		var v := add_mesh(box(Vector3(0.025, 0.28, 0.02)), Vector3(sx * 0.08, 0.42, -0.155), red, _torso)
		v.rotation.z = -sx * 0.45
		var sh := add_mesh(LP.loft([[-0.06, 0.09, 0.1], [0.06, 0.11, 0.12], [0.12, 0.06, 0.08]], 0.04, 0.01, 27), Vector3(sx * 0.27, 0.6, 0), plate, _torso)
		sh.rotation.z = -sx * 0.35
		add_mesh(LP.spike(0.035, 0.14, 4), Vector3(sx * 0.33, 0.7, 0.0), plate, _torso).rotation.z = -sx * 0.8
	# Tres shurikens colgados del fajín, a la espalda.
	for i in 3:
		var st := add_mesh(EnemyProjectiles._star_mesh(0.09), Vector3((i - 1) * 0.11, 0.06, 0.13), _star_mat, _torso)
		st.rotation.x = PI / 2.0

	# Capucha en punta hacia atrás, máscara negra y dos ojos rojos rasgados.
	_head = add_pivot(Vector3(0, 0.66, 0), _torso)
	add_mesh(LP.loft([[0.0, 0.08, 0.08], [0.1, 0.13, 0.14, 0.0, 0.01], [0.24, 0.14, 0.15, 0.0, 0.03], [0.36, 0.1, 0.12, 0.0, 0.07], [0.44, 0.02, 0.03, 0.0, 0.16]], 0.05, 0.015, 28), Vector3.ZERO, black, _head)
	add_mesh(LP.block(Vector3(0.2, 0.12, 0.06), 0.03, 0.8, 0.0, 29), Vector3(0, 0.1, -0.12), plate, _head)
	for sx in [-1.0, 1.0]:
		var eye := add_mesh(box(Vector3(0.07, 0.022, 0.02)), Vector3(sx * 0.05, 0.19, -0.145), _eye_mat, _head)
		eye.rotation.z = sx * 0.3
	# Bufanda roja que ondea detrás (dos tiras que cuelgan de la nuca).
	for sx in [-1.0, 1.0]:
		var sc := add_pivot(Vector3(sx * 0.05, 0.1, 0.13), _head)
		var strip := add_mesh(LP.loft([[-0.5, 0.025, 0.012], [0.0, 0.05, 0.012]], 0.01), Vector3.ZERO, cloth, sc)
		strip.rotation.x = 0.0
		add_mesh(LP.spike(0.04, 0.12, 3), Vector3(0, -0.56, 0), cloth, sc).rotation.x = PI
		_scarf.append(sc)

	# Brazos: el derecho lleva la katana; el izquierdo, un shuriken al lanzar.
	for sx in [-1.0, 1.0]:
		var arm := add_pivot(Vector3(sx * 0.3, 0.56, 0), _torso)
		add_mesh(LP.loft([[-0.3, 0.06, 0.065], [0.0, 0.075, 0.08]], 0.025, 0.01, 30), Vector3.ZERO, black, arm)
		add_mesh(LP.loft([[-0.62, 0.05, 0.055], [-0.3, 0.07, 0.075]], 0.025, 0.01, 31), Vector3.ZERO, plate, arm)
		add_mesh(box(Vector3(0.018, 0.16, 0.018)), Vector3(sx * 0.06, -0.46, -0.05), red, arm)
		_arms.append(arm)
	# Katana: mango con cordón, guarda octogonal y hoja curva al rojo.
	_sword = add_pivot(Vector3(0, -0.64, 0), _arms[1])
	add_mesh(LP.loft([[-0.12, 0.022, 0.022], [0.12, 0.022, 0.022]], 0.008), Vector3.ZERO, black, _sword).rotation.x = -PI / 2.0
	var tsuba := add_mesh(LP.loft([[-0.012, 0.06, 0.06], [0.012, 0.06, 0.06]], 0.025), Vector3(0, 0, -0.14), plate, _sword)
	tsuba.rotation.x = -PI / 2.0
	var blade := add_mesh(LP.loft([[0.0, 0.012, 0.035], [0.55, 0.009, 0.032, 0.0, -0.015], [0.86, 0.006, 0.026, 0.0, -0.04]], 0.004), Vector3(0, 0, -0.15), _blade_mat, _sword)
	blade.rotation.x = -PI / 2.0
	add_mesh(LP.spike(0.03, 0.14, 3, 0.15), Vector3(0, 0.04, -1.0), _blade_mat, _sword).rotation.x = -PI / 2.0
	_hand_star = add_pivot(Vector3(0, -0.66, -0.04), _arms[0])
	add_mesh(EnemyProjectiles._star_mesh(0.2), Vector3.ZERO, _star_mat, _hand_star).rotation.x = PI / 2.0
	_hand_star.visible = false

	_ring = make_ground_warning(leap_radius)


# ------------------------------------------------------------------ daño y desvío

func vulnerable_multiplier() -> float:
	return recover_vulnerable if state == State.RECOVER or state == State.LAND else 1.0


func is_attacking() -> bool:
	return state not in [State.STALK, State.RECOVER, State.DASH]


## Puede desviar mientras te vigila (no mientras ataca, se aparta o se recupera).
func can_deflect() -> bool:
	return alive and guard > 0 and guard_broken <= 0.0 and state in [State.STALK, State.THROW_WINDUP]


## Impacto directo (balas, perdigones): algunos frontales los desvía con la katana.
func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if alive and amount <= deflect_max_damage and can_deflect() and _is_frontal(point) and randf() < deflect_chance:
		_deflect(point)
		return {"blocked": true, "deflected": true}
	return super.apply_damage(amount, point, shape_idx)


func _is_frontal(point: Vector3) -> bool:
	var to := point - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return true
	var fwd := -global_transform.basis.z
	return rad_to_deg(fwd.angle_to(to.normalized())) <= deflect_arc


func _deflect(point: Vector3) -> void:
	deflects += 1
	guard -= 1
	_guard_t = 0.0
	_parry_t = 0.18
	if Fx.instance:
		Fx.instance.spark(point, Color(1, 0.35, 0.2), 1.3)
	Sfx.play("ninja_parry", randf_range(0.9, 1.15), -3.0)
	if guard <= 0:
		# Guardia rota: se queda sin desviar un rato (tu oportunidad).
		guard_broken = guard_break_time
		Sfx.play("armor", 0.6, -2.0)
		if Fx.instance:
			Fx.instance.burst(global_position + Vector3(0, 1.3, 0), Color(1, 0.3, 0.1), 6, 4.0)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	if alive and not last_used and health - dmg <= max_health * last_threshold and health - dmg > -last_overkill:
		# Último ataque: se queda con 1 de vida, se lanza a por ti y da un último corte.
		last_used = true
		var res := super._take(minf(dmg, health - 1.0), point, crit)
		_start_last()
		return res
	if state == State.LAST_DASH or state == State.LAST_CUT:
		dmg = minf(dmg, maxf(health - 1.0, 0.0))
	return super._take(dmg, point, crit)


func _on_damaged(_dmg: float) -> void:
	if state == State.STALK and dash_cooldown <= 0.0 and alive and randf() < dash_chance:
		_start_dash()


## Puño o golpe que aturde: corta lo que esté preparando.
func _on_interrupt() -> bool:
	var was := state in [State.THROW_WINDUP, State.SLASH_WINDUP, State.LEAP_WINDUP, State.APPROACH]
	if was:
		_ring.visible = false
		_hand_star.visible = false
		state = State.RECOVER
		timer = recover_time
	return was


# ------------------------------------------------------------------ IA

func _ai(delta: float) -> void:
	cooldown -= delta
	dash_cooldown -= delta
	leap_cooldown -= delta
	_parry_t -= delta
	if guard_broken > 0.0:
		guard_broken -= delta
		if guard_broken <= 0.0:
			guard = guard_max
	elif guard < guard_max:
		_guard_t += delta
		if _guard_t >= guard_regen:
			_guard_t = 0.0
			guard += 1
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	var sees := can_see_player()
	uses_gravity = true
	match state:
		State.STALK:
			blocks_player = true
			var go := _stalk_dir(delta, dir, dist, sees)
			face(dir if sees and dist < 20.0 else go, delta * turn_speed)
			velocity.x = go.x * run_speed
			velocity.z = go.z * run_speed
			set_glow(_blade_mat, Color(1, 0.12, 0.05) * (0.6 if guard_broken > 0.0 else 1.3))
			if sees and cooldown <= 0.0 and absf(to_p.y) < 3.0:
				_pick_attack(dist)
		State.THROW_WINDUP:
			velocity.x = 0
			velocity.z = 0
			face(dir, delta * turn_speed * 1.5)
			set_glow(_star_mat, Color(1, 0.3, 0.2) * (0.3 + 2.5 * (1.0 - timer / throw_windup)))
			timer -= delta
			if timer <= 0.0:
				_throw()
				_hand_star.visible = false
				set_glow(_star_mat, Color(0.7, 0.72, 0.78) * 0.05)
				attack_hit = true  # ataque a distancia: sin recuperación
				_rest()
		State.APPROACH:
			# Se lanza hacia ti (rápido, pero girando poco a poco: puedes apartarte).
			blocks_player = true
			_steer_dir(dir, delta * turn_speed * 1.5)
			face(_dir, delta * turn_speed * 2.0)
			velocity.x = _dir.x * approach_speed
			velocity.z = _dir.z * approach_speed
			timer -= delta
			if dist < slash_reach - 0.3:
				state = State.SLASH_WINDUP
				timer = slash_windup
				_slash_i = 0
				Sfx.play("ninja_slash", 0.7, -6.0)
			elif timer <= 0.0 or _wall_ahead(_dir):
				misses += 1
				_rest()
		State.SLASH_WINDUP:
			velocity.x = 0
			velocity.z = 0
			face(dir, delta * turn_speed)
			set_glow(_blade_mat, Color(1, 0.15, 0.05) * (1.3 + 4.0 * absf(sin(anim_time * 26.0))))
			timer -= delta
			if timer <= 0.0:
				_slash(slash_damage)
				state = State.SLASH
				timer = slash_gap
		State.SLASH:
			# Pequeño paso adelante entre tajos.
			var fwd := -global_transform.basis.z
			velocity.x = fwd.x * 4.0
			velocity.z = fwd.z * 4.0
			face(dir, delta * turn_speed * 0.6)
			timer -= delta
			if timer <= 0.0:
				if _slash_i < 2:
					_slash(slash_damage)
					timer = slash_gap
				else:
					set_glow(_blade_mat, Color(1, 0.12, 0.05) * 1.3)
					if attack_hit:
						_rest()
					else:
						misses += 1
						state = State.RECOVER
						timer = recover_time
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0, delta * 30.0)
			velocity.z = move_toward(velocity.z, 0, delta * 30.0)
			timer -= delta
			if timer <= 0.0:
				_rest()
		State.DASH:
			burst_move = true
			velocity.x = _dir.x * dash_speed
			velocity.z = _dir.z * dash_speed
			face(dir, delta * turn_speed)
			timer -= delta
			if timer <= 0.0 or (is_on_wall() and timer < dash_time - 0.05):
				if Fx.instance:
					Fx.instance.burst(global_position + Vector3(0, 0.9, 0), Color(0.25, 0.02, 0.04), 6, 2.5)
				state = State.STALK
				cooldown = maxf(cooldown, 0.35)
		State.LEAP_WINDUP:
			velocity.x = 0
			velocity.z = 0
			face(dir, delta * turn_speed)
			set_glow(_eye_mat, Color(1, 0.05, 0.04) * (2.6 + 4.0 * absf(sin(anim_time * 22.0))))
			_show_ring(1.0 - timer / leap_windup)
			timer -= delta
			if timer <= 0.0:
				_launch_leap()
		State.LEAP:
			burst_move = true
			blocks_player = false
			face(Vector3(_target.x - global_position.x, 0, _target.z - global_position.z), delta * turn_speed)
			timer += delta
			if timer > 0.15 and is_on_floor():
				_land()
		State.LAND:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				blocks_player = true
				_rest()
		State.LAST_DASH:
			# Desesperado: se lanza recto a por ti, corrigiendo poco.
			burst_move = true
			_steer_dir(dir, delta * 2.5)
			face(_dir, delta * turn_speed * 2.0)
			velocity.x = _dir.x * last_dash_speed
			velocity.z = _dir.z * last_dash_speed
			timer -= delta
			if dist < slash_reach - 0.2 or timer <= 0.0 or is_on_wall():
				state = State.LAST_CUT
				timer = last_windup
				Sfx.play("ninja_slash", 0.6, -2.0)
		State.LAST_CUT:
			velocity.x = 0
			velocity.z = 0
			face(dir, delta * turn_speed)
			set_glow(_blade_mat, Color(1, 0.2, 0.05) * (2.0 + 5.0 * absf(sin(anim_time * 30.0))))
			timer -= delta
			if timer <= 0.0:
				_slash_i = 0
				_slash(last_damage)
				set_glow(_blade_mat, Color(1, 0.12, 0.05) * 0.8)
				# Después ya muere con el siguiente golpe: se queda vendido.
				state = State.RECOVER
				timer = recover_time * 1.6
	_animate(delta)


## Te vigila a cierta distancia, cambiando de lado de vez en cuando; si no te ve, te busca.
func _stalk_dir(delta: float, dir: Vector3, dist: float, sees: bool) -> Vector3:
	if not sees or dist > 28.0:
		return hunt_dir(delta)
	_orbit_timer -= delta
	if _orbit_timer <= 0.0:
		_orbit_side = -_orbit_side
		_orbit_timer = randf_range(1.6, 3.0)
	var tangent := dir.cross(Vector3.UP) * _orbit_side
	var radial := clampf((dist - keep_distance) / 4.0, -1.0, 1.0)
	var want := (tangent * 0.8 + dir * radial).normalized()
	if _pushes_into_wall(want) or _wall_ahead(want):
		_orbit_side = -_orbit_side
		_orbit_timer = randf_range(1.6, 3.0)
		want = (dir.cross(Vector3.UP) * _orbit_side * 0.8 + dir * radial).normalized()
	return nav_dir(want, delta)


## Elige habilidad según la distancia, sin repetir la última si hay otra posible.
func _pick_attack(dist: float) -> void:
	var options: Array[String] = []
	if dist < slash_trigger:
		options.append("corte")
	if dist > leap_min and dist < leap_max and leap_cooldown <= 0.0:
		options.append("salto")
	if dist > throw_min and dist < throw_max:
		options.append("shurikens")
	var pick := force_attack
	if pick != "":
		if not options.has(pick) and not (pick == "salto" and dist > leap_min and dist < leap_max):
			return
	else:
		if options.is_empty():
			return
		if options.size() > 1:
			options.erase(last_attack)
		pick = options[randi() % options.size()]
	last_attack = pick
	attacks_started += 1
	attack_hit = false
	match pick:
		"shurikens":
			state = State.THROW_WINDUP
			timer = throw_windup
			_hand_star.visible = true
			Sfx.play("ninja_throw", 0.7, -6.0)
		"corte":
			state = State.APPROACH
			timer = approach_time
			_dir = _flat_to_player()
			Sfx.play("ninja_dash", 1.2, -4.0)
		"salto":
			state = State.LEAP_WINDUP
			timer = leap_windup
			leap_cooldown = leap_cooldown_time
			_target = player.global_position
			Sfx.play("ninja_cry", 1.0, -3.0)


func _throw() -> void:
	Sfx.play("ninja_throw", 1.0, -2.0)
	if EnemyProjectiles.instance == null:
		return
	var n := randi_range(shuriken_min, shuriken_max)
	var from := global_position + Vector3(0, 1.45, 0) - global_transform.basis.z * 0.4
	var aim := (player_target() - from).normalized()
	for i in n:
		var a := deg_to_rad((i - (n - 1) * 0.5) * shuriken_spread)
		EnemyProjectiles.instance.spawn(from, aim.rotated(Vector3.UP, a) * shuriken_speed, shuriken_damage, "shuriken", shuriken_steer, shuriken_turn)
		shurikens_thrown += 1


func _slash(dmg: float) -> void:
	_slash_i += 1
	slashes += 1
	Sfx.play("ninja_slash", randf_range(0.95, 1.15), -1.0)
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var fwd := -global_transform.basis.z
	var ang := rad_to_deg(fwd.angle_to(flat.normalized())) if flat.length() > 0.05 else 0.0
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 1.1, 0) + fwd * 1.0, Color(1, 0.15, 0.05), 5, 4.0)
	if flat.length() < slash_reach + 0.3 and ang < slash_arc * 0.5 and to_p.y < 1.6 and to_p.y > -1.0:
		attack_hit = true
		hits += 1
		player.take_damage(dmg, global_position)


func _start_dash() -> void:
	dashes += 1
	dash_cooldown = dash_cooldown_time
	state = State.DASH
	timer = dash_time
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z).normalized()
	var side := flat.cross(Vector3.UP) * (_orbit_side if randf() < 0.6 else -_orbit_side)
	var d := side if flat.length() > 0.1 else global_transform.basis.x
	if to_p.length() < 6.0 and randf() < 0.5:
		d = (-flat + side * 0.4).normalized()   # muy cerca: hacia atrás
	if _pushes_into_wall(d) or _wall_ahead(d):
		d = -d
		if _pushes_into_wall(d) or _wall_ahead(d):
			d = -flat
	_dir = d.normalized()
	burst_move = true
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.9, 0), Color(0.25, 0.02, 0.04), 8, 2.5)
	Sfx.play("ninja_dash", 1.0, -3.0)


func _launch_leap() -> void:
	leaps += 1
	state = State.LEAP
	timer = 0.0
	var d := _target - global_position
	var flat := Vector3(d.x, 0, d.z)
	var t := clampf(flat.length() / 14.0, 0.55, 1.0)
	velocity.x = flat.x / t
	velocity.z = flat.z / t
	velocity.y = GRAVITY * t * 0.5 + d.y / t
	burst_move = true
	Sfx.play("ninja_dash", 0.8, -2.0)


func _land() -> void:
	_ring.visible = false
	set_glow(_eye_mat, Color(1, 0.05, 0.04) * 2.6)
	state = State.LAND
	timer = land_time
	velocity.x = 0
	velocity.z = 0
	Sfx.play("explosion", 1.1, -7.0)
	player.add_shake(0.12)
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.2, 0), Color(1, 0.12, 0.05), 10, 6.0)
	var to_p := player.global_position - global_position
	if Vector2(to_p.x, to_p.z).length() < leap_radius + 0.4 and to_p.y < 1.2 and to_p.y > -1.2:
		attack_hit = true
		hits += 1
		player.take_damage(leap_damage, global_position)
	else:
		misses += 1


func _start_last() -> void:
	last_attacks += 1
	_ring.visible = false
	_hand_star.visible = false
	state = State.LAST_DASH
	timer = last_dash_time
	_dir = _flat_to_player()
	burst_move = true
	attack_hit = false
	Sfx.play("ninja_cry", 0.8, 0.0)
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 1.0, 0), Color(1, 0.1, 0.05), 10, 4.0)


func _flat_to_player() -> Vector3:
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	return to_p.normalized() if to_p.length() > 0.05 else -global_transform.basis.z


## Gira la dirección de la carrera hacia `want` como mucho `max_turn` radianes (sin giros en seco).
func _steer_dir(want: Vector3, max_turn: float) -> void:
	var a := atan2(_dir.x, _dir.z)
	var b := atan2(want.x, want.z)
	var y := rotate_toward(a, b, max_turn)
	_dir = Vector3(sin(y), 0, cos(y))


func _rest() -> void:
	state = State.STALK
	cooldown = rest_time + randf() * 0.5
	_ring.visible = false


func _show_ring(k: float) -> void:
	_ring.visible = true
	_ring.global_position = Vector3(_target.x, _target.y + 0.06, _target.z)
	var s := 0.6 + 0.4 * clampf(k, 0.0, 1.0)
	_ring.scale = Vector3(s, 0.05, s)


# ------------------------------------------------------------------ animación

func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / run_speed, 0.0, 1.3)
	var ph := anim_time * 13.0
	var f := clampf(delta * 18.0, 0.0, 1.0)
	var leg_swing := sin(ph) * 0.8 * k
	var lean := 0.25 * k
	var crouch := 0.0
	var arm_l := Vector3(-leg_swing * 0.6, 0, 0)
	var arm_r := Vector3(leg_swing * 0.4 + 0.5, 0, -0.2)   # katana baja hacia delante
	var sword := Vector3(-0.9, 0, 0)
	var roll := 0.0
	match state:
		State.THROW_WINDUP:
			arm_l = Vector3(2.6, 0, 0.4)          # brazo atrás y arriba con el shuriken
			lean = -0.1
		State.APPROACH:
			lean = 0.55
			arm_r = Vector3(0.2, 0, 0.9)
			sword = Vector3(-1.4, 0, 0)
		State.SLASH_WINDUP, State.LAST_CUT:
			arm_r = Vector3(2.6, 0.0, 0.6)        # katana alzada sobre el hombro
			sword = Vector3(-0.4, 0, 0)
			crouch = 0.4
		State.SLASH:
			var t := clampf(1.0 - timer / slash_gap, 0.0, 1.0)
			var s := 1.0 if _slash_i % 2 == 1 else -1.0
			arm_r = Vector3(1.4 - t * 0.6, s * (1.2 - t * 2.4), 0.4)   # barrido horizontal
			sword = Vector3(-1.5, 0, 0)
			lean = 0.3
		State.RECOVER:
			lean = 0.45
			crouch = 0.3
			arm_r = Vector3(-0.2, 0, -0.1)
		State.DASH, State.LAST_DASH:
			lean = 0.7
			roll = 0.5 * signf(_dir.dot(global_transform.basis.x))
			arm_r = Vector3(-0.6, 0, 0.3)
		State.LEAP_WINDUP:
			crouch = 1.0
			arm_r = Vector3(2.8, 0, 0.2)
		State.LEAP:
			arm_r = Vector3(1.7, 0, 0.0)          # brazo al frente y katana apuntando abajo para caer
			sword = Vector3(PI, 0, 0)
			leg_swing = 0.6
		State.LAND:
			crouch = 1.2
			arm_r = Vector3(1.2, 0, 0.0)          # katana clavada en el suelo
			sword = Vector3(PI, 0, 0)
	if _parry_t > 0.0:
		arm_r = Vector3(1.5, -0.9, 0.5)           # golpe de muñeca para desviar
		sword = Vector3(-0.2, 0, 0)
	for i in _legs.size():
		var s := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, leg_swing * s - crouch * 0.6, f)
	_torso.rotation.x = lerpf(_torso.rotation.x, -lean - crouch * 0.25, f)
	_torso.position.y = lerpf(_torso.position.y, 0.92 - crouch * 0.22, f)
	visual.rotation.z = lerpf(visual.rotation.z, roll, f)
	bob.y = absf(sin(ph)) * 0.05 * minf(k, 1.0)
	_arms[0].rotation = _arms[0].rotation.lerp(arm_l, f)
	_arms[1].rotation = _arms[1].rotation.lerp(arm_r, f)
	_sword.rotation = _sword.rotation.lerp(sword, f)
	var flutter := sin(anim_time * 9.0) * 0.25
	for i in _scarf.size():
		_scarf[i].rotation.x = lerpf(_scarf[i].rotation.x, -0.4 - 0.8 * minf(k, 1.0) + flutter * (1.0 if i == 0 else -1.0), f)


func _death_anim(k: float) -> void:
	_ring.visible = false
	visual.rotation.x = k * 1.3
	visual.position.y = -k * 0.2
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.12, 0.08) * sin(k * PI) * 0.5
