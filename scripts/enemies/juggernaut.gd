class_name Juggernaut
extends Enemy
## JUGGERNAUT DEL INFIERNO. Humanoide pesado.
## Soldado de asalto infernal de 3 m: armadura balística negra muy gruesa con grietas rojas,
## casco con cuernos y visera roja en T, hombreras con púas, faldón rojo y una minigun de
## doble cañón que sujeta con las dos manos. Lento, gira despacio y aguanta muchísimo.
##  - FUEGO DEVASTADOR: la minigun arranca (zumbido y cañones al rojo, 0,9 s) y dispara
##    varios segundos. Gira despacio y su puntería va con retraso: corriendo de lado o
##    rodeándolo se esquiva.
##  - LLUVIA DE BALAS: marca tu zona con un anillo rojo y la barre con una ráfaga larga.
##    Se esquiva saliendo del anillo.
##  - EMBESTIDA BLINDADA: baja el hombro y pisa fuerte (aviso) y carga con todo su peso,
##    casi sin girar. Si choca contra una pared queda aturdido (más daño).
##  - PISOTÓN INFERNAL: si estás cerca, levanta la pierna con un anillo rojo en el suelo y
##    lanza una onda expansiva. Se esquiva SALTANDO o saliendo del anillo.
##  - ÚLTIMO ASALTO: con poca vida ruge y se vuelve más agresivo: dispara más rápido,
##    descansa menos y anda algo más deprisa.
## Blindaje: el cuerpo recibe menos daño. Punto débil: la visera del casco.

enum State { WALK, SPIN_UP, FIRE, BARRAGE_WINDUP, BARRAGE, CHARGE_WINDUP, CHARGE, STUNNED, STOMP_WINDUP, STOMP_RECOVER }

# ------------------------------------------------------------------ valores ajustables
var health_value := 650.0
var armor_value := 0.45          # parte del daño que pasa el blindaje
var walk_speed := 2.6
var turn_speed := 1.0            # rad/s: tarda en girarse
var accel_value := 10.0
var spin_up_time := 0.9
var fire_time := 3.0
var fire_rate := 11.0            # balas por segundo
var bullet_speed := 40.0
var bullet_damage := 2.5
var aim_track_speed := 7.5       # m/s a los que su puntería sigue al jugador (tú caminas a 8,5 y corres a 12)
var aim_cone := 25.0             # grados: más allá de su frente no puede apuntar
var fire_cooldown_time := 2.4
var barrage_windup := 1.0
var barrage_time := 1.6
var barrage_rate := 14.0
var barrage_radius := 4.0
var barrage_damage := 4.0
var barrage_cooldown_time := 7.0
var charge_min := 6.0
var charge_max := 16.0
var charge_windup := 1.0
var charge_speed := 13.0
var charge_time := 1.5
var charge_turn := 0.35          # rad/s durante la carga
var charge_damage := 30.0
var charge_cooldown_time := 8.0
var stun_time := 1.5
var stomp_range := 6.5
var stomp_windup := 0.9
var stomp_damage := 24.0
var wave_speed := 13.0
var stomp_cooldown_time := 5.0
var rage_threshold := 0.35       # fracción de vida para el último asalto
var rage_fire := 1.5             # multiplica la cadencia
var rage_rest := 0.6             # multiplica los descansos
var rage_speed := 1.3            # multiplica la velocidad al andar y al girar

var state := State.WALK
var timer := 0.0
var fire_cooldown := 1.2
var barrage_cooldown := 4.0
var charge_cooldown := 3.0
var stomp_cooldown := 1.5
var enraged := false
var last_attack := ""
var force_attack := ""
var bullets := 0
var charges := 0
var stomps := 0
var hits := 0
var attack_hit := false
var wave_radius := -1.0
var wave_hit := false
var _aim := Vector3.ZERO
var _shot_acc := 0.0
var _zone := Vector3.ZERO
var _dir := Vector3.FORWARD
var _wave_origin := Vector3.ZERO
var _spin := 0.0

var _torso: Node3D
var _legs: Array[Node3D] = []
var _gun: Node3D
var _barrels: Node3D
var _muzzle: Node3D
var _glow_mat: StandardMaterial3D
var _gun_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _stomp_ring: MeshInstance3D
var _wave_mesh: MeshInstance3D


func _build() -> void:
	heavy = true
	plated = true
	enemy_name = "Juggernaut del infierno"
	max_health = health_value
	armor_multiplier = armor_value
	crit_multiplier = 2.5
	accel = accel_value
	color = Color(1, 0.12, 0.05)
	radius = 1.1
	death_sound = "mech_death"
	death_time = 1.4
	sight_range = 55.0
	var body := BoxShape3D.new()
	body.size = Vector3(1.7, 2.5, 1.1)
	add_shape(body, Vector3(0, 1.25, 0))
	var gun := BoxShape3D.new()
	gun.size = Vector3(0.55, 0.55, 0.7)   # solo la carcasa: los cañones no chocan con las esquinas
	add_shape(gun, Vector3(0.3, 1.45, -0.85))
	var head := BoxShape3D.new()
	head.size = Vector3(0.5, 0.55, 0.55)
	weak_shape = add_shape(head, Vector3(0, 2.78, -0.08))

	var armor := make_mat(Color(0.15, 0.12, 0.115), 0.02, 0.35, 0.7)
	var plate := make_mat(Color(0.22, 0.18, 0.17), 0.02, 0.35, 0.7)
	var cloth := make_mat(Color(0.55, 0.04, 0.04), 0.2, 0.0, 0.9)
	_glow_mat = glow_mat(Color(1, 0.08, 0.04), 1.5)
	_gun_mat = glow_mat(Color(1, 0.12, 0.04), 1.2)
	_visor_mat = glow_mat(Color(1, 0.06, 0.03), 2.2)
	var LP := LowPoly

	# Piernas abiertas y robustas: muslo, rodillera con grieta roja en Y, espinilla y bota con púa.
	for sx in [-1.0, 1.0]:
		var leg := add_pivot(Vector3(sx * 0.5, 1.25, 0.05))
		add_mesh(LP.loft([[-0.6, 0.27, 0.29], [-0.25, 0.32, 0.33], [0.05, 0.3, 0.3]], 0.09, 0.025, 3), Vector3.ZERO, armor, leg)
		add_mesh(LP.block(Vector3(0.48, 0.42, 0.2), 0.08, 0.8, 0.02, 4), Vector3(0, -0.62, -0.3), plate, leg).rotation.x = 0.2
		for a in [0.0, 2.1, -2.1]:
			var crack := add_mesh(box(Vector3(0.04, 0.14, 0.03)), Vector3(sin(a) * 0.06, -0.62 + cos(a) * 0.06, -0.41), _glow_mat, leg)
			crack.rotation.z = -a
		add_mesh(LP.loft([[-1.0, 0.25, 0.27], [-0.62, 0.29, 0.31]], 0.08, 0.02, 5), Vector3.ZERO, armor, leg)
		add_mesh(LP.block(Vector3(0.56, 0.3, 0.9), 0.1, 0.75, 0.02, 6), Vector3(0, -1.1, -0.12), plate, leg)
		var toe := add_mesh(LP.spike(0.12, 0.35, 4), Vector3(sx * 0.12, -1.0, 0.25), plate, leg)
		toe.rotation.x = 1.1
		_legs.append(leg)
	_torso = add_pivot(Vector3(0, 1.2, 0))
	# Cintura, faldón rojo con el borde rasgado y pecho blindado que se ensancha hacia arriba.
	add_mesh(LP.loft([[-0.05, 0.46, 0.34], [0.32, 0.52, 0.36]], 0.1, 0.02, 7), Vector3.ZERO, plate, _torso)
	add_mesh(LP.loft([[-0.75, 0.2, 0.025], [0.0, 0.27, 0.025]], 0.02), Vector3(0, 0, -0.38), cloth, _torso)
	for x in [-0.14, 0.0, 0.14]:
		var rag := add_mesh(LP.spike(0.06, 0.22 + absf(x), 3), Vector3(x, -0.72, -0.38), cloth, _torso)
		rag.rotation.x = PI
	add_mesh(LP.loft([[0.28, 0.6, 0.42], [0.8, 0.86, 0.52], [1.22, 0.8, 0.48], [1.45, 0.5, 0.36]], 0.14, 0.035, 8), Vector3.ZERO, armor, _torso)
	add_mesh(LP.block(Vector3(0.5, 0.55, 0.12), 0.06, 0.8, 0.02, 9), Vector3(0, 0.95, -0.53), plate, _torso)
	add_mesh(box(Vector3(0.05, 0.4, 0.03)), Vector3(0, 0.95, -0.6), _glow_mat, _torso)
	for sx in [-1.0, 1.0]:
		var crack := add_mesh(box(Vector3(0.34, 0.05, 0.03)), Vector3(sx * 0.42, 0.62, -0.55), _glow_mat, _torso)
		crack.rotation.z = sx * 0.55
	# Casco de caballero con cresta, cuernos y visera roja vertical.
	add_mesh(LP.loft([[1.38, 0.24, 0.27], [1.72, 0.27, 0.3], [1.95, 0.17, 0.22]], 0.08, 0.015, 10), Vector3(0, 0, -0.05), plate, _torso)
	add_mesh(box(Vector3(0.07, 0.36, 0.04)), Vector3(0, 1.64, -0.36), _visor_mat, _torso)
	add_mesh(box(Vector3(0.3, 0.06, 0.04)), Vector3(0, 1.76, -0.35), _visor_mat, _torso)
	add_mesh(LP.spike(0.08, 0.3, 4, 0.1), Vector3(0, 1.92, -0.05), plate, _torso).rotation.x = 0.3
	for sx in [-1.0, 1.0]:
		var horn := add_mesh(LP.spike(0.08, 0.4, 4, -0.12), Vector3(sx * 0.24, 1.82, -0.04), plate, _torso)
		horn.rotation.z = -sx * 0.75
	# Hombreras enormes y facetadas, con costura roja y dos púas cada una.
	for sx in [-1.0, 1.0]:
		var sh := add_pivot(Vector3(sx * 0.98, 1.28, 0), _torso)
		add_mesh(LP.loft([[-0.28, 0.34, 0.42], [0.12, 0.46, 0.52], [0.36, 0.32, 0.4]], 0.14, 0.04, 11), Vector3.ZERO, armor, sh)
		add_mesh(box(Vector3(0.05, 0.36, 0.5)), Vector3(sx * 0.47, 0.0, 0), _glow_mat, sh)
		add_mesh(box(Vector3(0.5, 0.05, 0.05)), Vector3(0, 0.05, -0.53), _glow_mat, sh)
		for z in [-0.18, 0.2]:
			add_mesh(LP.spike(0.12, 0.5, 4, 0.05), Vector3(sx * 0.1, 0.3, z), plate, sh).rotation.z = -sx * 0.25
	# Brazos gruesos con guanteletes, cerrados sobre la minigun.
	for sx in [-1.0, 1.0]:
		var arm := add_pivot(Vector3(sx * 0.9, 1.05, 0), _torso)
		add_mesh(LP.loft([[-0.55, 0.2, 0.22], [0.0, 0.24, 0.26]], 0.07, 0.02, 12), Vector3.ZERO, armor, arm)
		var fore := add_mesh(LP.loft([[0.0, 0.26, 0.28], [0.5, 0.22, 0.24]], 0.08, 0.03, 13), Vector3(-sx * 0.15, -0.55, -0.05), plate, arm)
		fore.rotation = Vector3(-1.3, sx * 0.5, 0)
		add_mesh(box(Vector3(0.05, 0.05, 0.3)), Vector3(-sx * 0.3, -0.6, -0.35), _glow_mat, arm)
	# Minigun de doble cañón: carcasa octogonal con luz roja, anillos rojos, dos cañones que
	# giran y una boca con dos agujeros rojos.
	_gun = add_pivot(Vector3(0.3, 0.3, -0.62), _torso)
	_gun.scale = Vector3.ONE * 1.25
	var housing := add_mesh(LP.loft([[-0.25, 0.27, 0.27], [0.55, 0.3, 0.3]], 0.11, 0.0), Vector3.ZERO, armor, _gun)
	housing.rotation.x = -PI / 2.0
	add_mesh(box(Vector3(0.04, 0.16, 0.18)), Vector3(-0.31, 0.02, -0.12), _gun_mat, _gun)
	for z in [-0.6, -0.68]:
		var rg := add_mesh(LP.loft([[-0.03, 0.33, 0.33], [0.03, 0.33, 0.33]], 0.12), Vector3(0, 0, z), _gun_mat, _gun)
		rg.rotation.x = -PI / 2.0
	_barrels = add_pivot(Vector3(0, 0, -0.72), _gun)
	for sx in [-1.0, 1.0]:
		var b := add_mesh(LP.loft([[0.0, 0.1, 0.1], [1.0, 0.1, 0.1]], 0.04), Vector3(sx * 0.12, 0, 0), plate, _barrels)
		b.rotation.x = -PI / 2.0
	var band := add_mesh(LP.loft([[0.0, 0.3, 0.17], [0.1, 0.3, 0.17]], 0.08), Vector3(0, 0, -0.62), plate, _barrels)
	band.rotation.x = -PI / 2.0
	var cap := add_mesh(LP.loft([[0.0, 0.29, 0.17], [0.12, 0.29, 0.17]], 0.1), Vector3(0, 0, -1.0), _gun_mat, _barrels)
	cap.rotation.x = -PI / 2.0
	for sx in [-1.0, 1.0]:
		var hole := add_mesh(cylinder(0.07, 0.07, 0.03, 6), Vector3(sx * 0.12, 0, -1.13), armor, _barrels)
		hole.rotation.x = PI / 2.0
	_muzzle = add_pivot(Vector3(0, 0, -1.2), _barrels)

	_ring = make_ground_warning(barrage_radius)
	_stomp_ring = make_ground_warning(stomp_range + 1.0)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(1, 0.25, 0.05)
	tm.material = wmat
	_wave_mesh = MeshInstance3D.new()
	_wave_mesh.mesh = tm
	_wave_mesh.top_level = true
	_wave_mesh.visible = false
	add_child(_wave_mesh)


func vulnerable_multiplier() -> float:
	return 1.5 if state == State.STUNNED else 1.0


func is_attacking() -> bool:
	return state != State.WALK and state != State.STUNNED


func _rest(t: float) -> float:
	return t * (rage_rest if enraged else 1.0)


func _on_damaged(_dmg: float) -> void:
	if not enraged and alive and health <= max_health * rage_threshold:
		enraged = true
		Sfx.play("jugg_roar", 1.0, 0.0)
		player.add_shake(0.2)
		set_glow(_glow_mat, Color(1, 0.1, 0.03) * 3.5)
		set_glow(_visor_mat, Color(1, 0.08, 0.02) * 4.0)
		if Fx.instance:
			Fx.instance.burst(global_position + Vector3(0, 2.2, 0), Color(1, 0.15, 0.05), 12, 6.0)


func _ai(delta: float) -> void:
	fire_cooldown -= delta
	barrage_cooldown -= delta
	charge_cooldown -= delta
	stomp_cooldown -= delta
	_update_wave(delta)
	var sees := can_see_player()
	var to_p := player.global_position - global_position
	var flat := Vector3(to_p.x, 0, to_p.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.05 else -global_transform.basis.z
	var turn := turn_speed * (rage_speed if enraged else 1.0)
	var spin_target := 0.0
	match state:
		State.WALK:
			var go := hunt_dir(delta)
			if sees and dist < 11.0:
				go = Vector3.ZERO   # ya te tiene a tiro: no se acerca más, gira para encararte
			face(dir if sees else go, turn * delta)
			var sp := walk_speed * (rage_speed if enraged else 1.0)
			velocity.x = go.x * sp
			velocity.z = go.z * sp
			if sees and absf(to_p.y) < 3.0:
				_pick_attack(dist)
		State.SPIN_UP:
			face(dir, turn * delta)
			velocity.x = 0
			velocity.z = 0
			spin_target = 1.0
			timer -= delta
			set_glow(_gun_mat, Color(1, 0.15, 0.04) * (1.2 + 4.0 * (1.0 - timer / spin_up_time)))
			if timer <= 0.0:
				state = State.FIRE
				timer = fire_time
				_shot_acc = 0.0
		State.FIRE:
			face(dir, turn * 0.9 * delta)
			velocity.x = 0
			velocity.z = 0
			spin_target = 1.0
			_aim = _aim.move_toward(player_target(), aim_track_speed * delta)
			_shot_acc += delta * fire_rate * (rage_fire if enraged else 1.0)
			while _shot_acc >= 1.0:
				_shot_acc -= 1.0
				_fire_at(_aim, 1.5)
			timer -= delta
			if timer <= 0.0 or (not sees and timer < fire_time - 1.0):
				state = State.WALK
				fire_cooldown = _rest(fire_cooldown_time)
				set_glow(_gun_mat, Color(1, 0.12, 0.04) * 1.2)
		State.BARRAGE_WINDUP:
			face(dir, turn * delta)
			velocity.x = 0
			velocity.z = 0
			spin_target = 0.6
			_show_ring(_ring, _zone, 1.0 - timer / barrage_windup)
			timer -= delta
			if timer <= 0.0:
				state = State.BARRAGE
				timer = barrage_time
				_shot_acc = 0.0
		State.BARRAGE:
			face((_zone - global_position) * Vector3(1, 0, 1), turn * delta)
			velocity.x = 0
			velocity.z = 0
			spin_target = 1.0
			_show_ring(_ring, _zone, 1.0)
			_shot_acc += delta * barrage_rate * (rage_fire if enraged else 1.0)
			while _shot_acc >= 1.0:
				_shot_acc -= 1.0
				var a := randf() * TAU
				var r := sqrt(randf()) * barrage_radius
				_fire_at(_zone + Vector3(cos(a) * r, 0.9, sin(a) * r), 0.0, barrage_damage)
			timer -= delta
			if timer <= 0.0:
				_ring.visible = false
				state = State.WALK
				barrage_cooldown = _rest(barrage_cooldown_time)
				fire_cooldown = maxf(fire_cooldown, _rest(1.5))
		State.CHARGE_WINDUP:
			face(dir, turn * delta)
			velocity.x = 0
			velocity.z = 0
			set_glow(_glow_mat, Color(1, 0.1, 0.03) * (1.5 + 4.0 * absf(sin(anim_time * 18.0))))
			timer -= delta
			if timer <= 0.0:
				state = State.CHARGE
				timer = charge_time
				_dir = -global_transform.basis.z
				_dir.y = 0
				_dir = _dir.normalized()
				attack_hit = false
				burst_move = true
				Sfx.play("stomp", 1.2, -4.0)
		State.CHARGE:
			burst_move = true
			# Gira muy poco: si te apartas a tiempo, pasa de largo.
			var want := atan2(-dir.x, -dir.z)
			var cur := atan2(-_dir.x, -_dir.z)
			var nxt := rotate_toward(cur, want, charge_turn * delta)
			_dir = Vector3(-sin(nxt), 0, -cos(nxt))
			face(_dir, 10.0)
			velocity.x = _dir.x * charge_speed
			velocity.z = _dir.z * charge_speed
			# La minigun va por delante del cuerpo: alcanza un poco antes.
			if not attack_hit and dist < 2.9 and to_p.y < 2.0 and to_p.y > -1.0:
				attack_hit = true
				hits += 1
				player.take_damage(charge_damage, global_position)
				player.add_shake(0.3)
			timer -= delta
			var walled := is_on_wall() and timer < charge_time - 0.15
			if walled:
				Sfx.play("explosion", 0.6, -4.0)
				player.add_shake(0.15)
				state = State.STUNNED
				timer = stun_time
				charge_cooldown = _rest(charge_cooldown_time)
			elif timer <= 0.0:
				state = State.WALK
				charge_cooldown = _rest(charge_cooldown_time)
				fire_cooldown = maxf(fire_cooldown, _rest(1.0))
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0, delta * 30.0)
			velocity.z = move_toward(velocity.z, 0, delta * 30.0)
			visual.rotation.z = sin(anim_time * 20.0) * 0.06
			timer -= delta
			if timer <= 0.0:
				visual.rotation.z = 0
				set_glow(_glow_mat, Color(1, 0.08, 0.04) * (3.5 if enraged else 1.5))
				state = State.WALK
		State.STOMP_WINDUP:
			velocity.x = 0
			velocity.z = 0
			_show_ring(_stomp_ring, global_position, 1.0 - timer / stomp_windup)
			timer -= delta
			if timer <= 0.0:
				_stomp()
				state = State.STOMP_RECOVER
				timer = 0.8
		State.STOMP_RECOVER:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				state = State.WALK
				stomp_cooldown = _rest(stomp_cooldown_time)
				fire_cooldown = maxf(fire_cooldown, _rest(0.8))
	_spin = lerpf(_spin, spin_target, delta * 3.0)
	_barrels.rotation.z += _spin * delta * 25.0
	_animate(delta)


func _pick_attack(dist: float) -> void:
	var pick := force_attack
	if pick == "":
		if dist < stomp_range and stomp_cooldown <= 0.0:
			pick = "pisoton"
		elif charge_cooldown <= 0.0 and dist > charge_min and dist < charge_max and randf() < 0.4:
			pick = "embestida"
		elif barrage_cooldown <= 0.0 and dist > 8.0 and dist < 32.0 and randf() < 0.5:
			pick = "lluvia"
		elif fire_cooldown <= 0.0 and dist < 34.0:
			pick = "fuego"
		else:
			return
	else:
		var ok := {"pisoton": dist < stomp_range, "embestida": dist > charge_min and dist < charge_max,
			"lluvia": dist > 6.0 and dist < 32.0, "fuego": dist < 34.0}
		if not ok.get(pick, false):
			return
	last_attack = pick
	attacks_started += 1
	attack_hit = false
	match pick:
		"fuego":
			state = State.SPIN_UP
			timer = spin_up_time
			_aim = player_target() + (player_target() - global_position).cross(Vector3.UP).normalized() * 3.0
			Sfx.play("minigun_spin", 1.0, -3.0)
		"lluvia":
			state = State.BARRAGE_WINDUP
			timer = barrage_windup
			_zone = player.global_position
			Sfx.play("slam_warn", 1.3, -3.0)
			Sfx.play("minigun_spin", 0.8, -5.0)
		"embestida":
			state = State.CHARGE_WINDUP
			timer = charge_windup
			charges += 1
			Sfx.play("jugg_roar", 1.4, -4.0)
		"pisoton":
			state = State.STOMP_WINDUP
			timer = stomp_windup
			Sfx.play("slam_warn", 0.9, -1.0)


## Dispara hacia `at`, sin salirse de su cono de tiro (tiene que girarse para apuntarte).
func _fire_at(at: Vector3, spread_deg: float, dmg := -1.0) -> void:
	bullets += 1
	Sfx.play("minigun", randf_range(0.9, 1.1), -9.0)
	if EnemyProjectiles.instance == null:
		return
	var from := _muzzle.global_position
	var d := (at - from).normalized()
	var fwd := -global_transform.basis.z
	var flat := Vector3(d.x, 0, d.z).normalized()
	var ang := fwd.signed_angle_to(flat, Vector3.UP)
	var lim := deg_to_rad(aim_cone)
	if absf(ang) > lim:
		d = d.rotated(Vector3.UP, clampf(ang, -lim, lim) - ang)
	if spread_deg > 0.0:
		d = d.rotated(Vector3.UP, deg_to_rad(randf_range(-spread_deg, spread_deg)))
		d = d.rotated(fwd.cross(Vector3.UP).normalized(), deg_to_rad(randf_range(-spread_deg, spread_deg) * 0.5))
	EnemyProjectiles.instance.spawn(from, d * bullet_speed, bullet_damage if dmg < 0.0 else dmg, "minigun")


func _stomp() -> void:
	stomps += 1
	_stomp_ring.visible = false
	Sfx.play("stomp", 1.0, 0.0)
	Sfx.play("explosion", 0.45, -4.0)
	player.add_shake(0.3)
	wave_radius = 0.8
	wave_hit = false
	_wave_origin = global_position + Vector3(0, 0.15, 0)
	_wave_mesh.visible = true
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.3, 0), Color(1, 0.3, 0.05), 12, 6.0)


func _update_wave(delta: float) -> void:
	if wave_radius < 0.0:
		return
	wave_radius += wave_speed * delta
	_wave_mesh.global_position = _wave_origin
	_wave_mesh.scale = Vector3(wave_radius, 1.5, wave_radius)
	var to_p := player.global_position - _wave_origin
	var flat := Vector2(to_p.x, to_p.z).length()
	var on_ground := player.is_on_floor() and absf(player.global_position.y - global_position.y) < 0.8
	if not wave_hit and on_ground and absf(flat - wave_radius) < 1.0:
		wave_hit = true
		hits += 1
		player.take_damage(stomp_damage, _wave_origin)
	if wave_radius >= stomp_range + 1.0:
		wave_radius = -1.0
		_wave_mesh.visible = false


func _show_ring(ring: MeshInstance3D, at: Vector3, k: float) -> void:
	ring.visible = true
	ring.global_position = Vector3(at.x, at.y + 0.06, at.z)
	var s := 0.6 + 0.4 * clampf(k, 0.0, 1.0)
	ring.scale = Vector3(s, 0.05, s)


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / walk_speed, 0.0, 1.5)
	var ph := anim_time * (4.0 if state != State.CHARGE else 9.0)
	var f := clampf(delta * 10.0, 0.0, 1.0)
	var lean := 0.0
	var leg_lift := 0.0
	var gun_pitch := 0.0
	match state:
		State.CHARGE_WINDUP, State.CHARGE:
			lean = 0.3       # hombro por delante
		State.STOMP_WINDUP:
			leg_lift = 1.0 - clampf(timer / stomp_windup, 0.0, 1.0)
		State.BARRAGE_WINDUP:
			gun_pitch = 0.25
		State.FIRE, State.BARRAGE:
			_torso.position.z = sin(anim_time * 60.0) * 0.02   # retroceso
	_legs[0].rotation.x = sin(ph) * 0.35 * minf(k, 1.0) - leg_lift * 1.1
	_legs[1].rotation.x = -sin(ph) * 0.35 * minf(k, 1.0)
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, f)
	_torso.rotation.z = sin(ph) * 0.04 * minf(k, 1.0)
	_gun.rotation.x = lerpf(_gun.rotation.x, gun_pitch, f)
	bob.y = absf(sin(ph)) * 0.07 * minf(k, 1.0) + leg_lift * 0.1


func _on_death() -> void:
	_ring.visible = false
	_stomp_ring.visible = false
	_wave_mesh.visible = false
	wave_radius = -1.0


func _death_anim(k: float) -> void:
	# Cae de rodillas, suelta la minigun y se desploma hacia delante.
	visual.position.y = -k * 1.0
	visual.rotation.x = -maxf(k - 0.45, 0.0) * 1.5
	_gun.rotation.x = k * 0.8
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (1.0 - k) + Color(1, 0.3, 0.1) * sin(k * PI) * 0.6
