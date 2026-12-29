class_name GrandullonMoves
extends RefCounted
## Los doce ataques añadidos al Grandullón, y su vuelo. El jefe (grandullon.gd) decide cuál toca y,
## mientras dura, está en el estado MOVE y llama a run() en cada paso.
##
##   Fase 1  plomo      descarga prolongada que gira despacio hacia ti: cambia de sentido y se pasa.
##           salva      cinco misiles en cruz; se sale por las diagonales.
##           sismico    puñetazo al suelo y onda: se salta o se espera tras una cobertura.
##           blindada   carga recta con el escudo. Si falla queda expuesto; si choca, aturdido.
##   Fase 2  precision  láser del francotirador; en el último instante se queda fijo y dispara.
##           retro      estallido de los propulsores y retroceso disparando la minigun.
##           carga      impulso hacia delante que acaba en un golpe donde marca el círculo.
##           cruzado    la minigun te cierra un lado mientras el francotirador apunta al otro.
##   Fase 3  bombardeo  cruza la nave en vuelo soltando misiles, y un disparo de precisión.
##           lluvia     ráfagas desde el aire sobre un círculo más lento que tú, y algún misil.
##           descenso   sube, marca una zona y cae; onda al aterrizar.
##           caza       pasadas en picado por la franja marcada, con un misil entre una y otra.
##
## El vuelo tiene siempre despegue, ataque (o una combinación), aterrizaje y recuperación.

const MIN_PHASE := {"plomo": 1, "salva": 1, "sismico": 1, "blindada": 1, "precision": 2, "retro": 2, "carga": 2, "cruzado": 2,
	"bombardeo": 3, "lluvia": 3, "descenso": 3, "caza": 3}
const AIR := ["bombardeo", "lluvia", "descenso", "caza"]

# ------------------------------------------------------------------ valores ajustables
var plomo_wind := 1.0
var plomo_time := 3.8
var plomo_turn := 1.2                 # rad/s que alcanza el giro...
var plomo_accel := 2.0                # ...y lo que tarda en cambiar de sentido (rad/s²)
var plomo_rate := 13.0
var plomo_damage := 2.5
var plomo_length := 30.0
var salva_wind := 0.95
var salva_gap := 0.26
var salva_spread := 6.2
var sis_wind := 1.05
var sis_speed := 15.0
var sis_range := 24.0
var sis_damage := 20.0
var bli_wind := 1.05
var bli_speed := 13.0
var bli_length := 18.0
var bli_width := 4.2
var bli_damage := 24.0
var bli_exposed := 1.6
var bli_crash := 2.2
var pre_aim := [1.25, 1.25, 1.1]      # apuntando antes del primer disparo
var pre_next := 0.95                  # y antes de los demás
var pre_lock := 0.32                  # el láser se queda fijo y engorda: es el momento de girar
var pre_shots := [1, 3, 3]
var pre_speed := 140.0
var pre_damage := 26.0
var ret_wind := 0.55
var ret_radius := 5.2
var ret_blast := 14.0
var ret_speed := 12.0
var ret_time := 0.95
var ret_rate := 16.0
var car_wind := 0.9
var car_speed := 15.0
var car_length := 22.0
var car_width := 3.6
var car_radius := 4.8
var car_damage := 28.0
var car_graze := 14.0                 # si te arrolla por el camino
var car_exposed := 1.5
var cru_wind := 0.95
var cru_time := 1.9
var cru_offset := 4.5
var cru_rounds := 2
var fly_height := 10.0                # por encima de la pasarela de la nave
var fly_least := 9.4                  # con menos sitio encima no despega (la barandilla llega a 9,05)
var fly_max := 13.0                   # segundos seguidos en el aire, como mucho
var fly_rest := 7.0                   # entre un vuelo y el siguiente
var fly_exposed := 1.5                # recuperación al aterrizar
var bom_time := 4.2
var bom_speed := 7.0
var bom_gap := 0.55
var llu_move := 7.0                   # con lo que te sigue por el aire (antes 11)
var llu_bursts := 4
var llu_warn := 0.75
var llu_time := 1.3
var llu_radius := 2.6
var llu_speed := 16.0                 # va adonde corres, pero más despacio que tú: cambia de rumbo
var llu_rate := 20.0
var llu_damage := 3.5
var des_track := 1.1
var des_lock := 0.8
var des_move := 14.0                  # hasta ponerse encima de ti (antes 26)
var des_speed := 46.0
var des_radius := 5.6
var des_damage := 30.0
var des_exposed := 1.8
var caz_passes := 3
var caz_height := 5.5
var caz_warn := 0.85
var caz_lock := 0.35
var caz_speed := 19.0
var caz_length := 26.0
var caz_turn := [10.0, 1.1]            # m/s y segundos para coger distancia entre pasadas (antes 17 y 0,7)
var caz_width := 4.4
var caz_damage := 18.0

# ------------------------------------------------------------------ estado
var kind := ""
var step := ""
var t := 0.0                          # lo que le queda al paso
var pose := "calma"
var aiming := false                   # la minigun apunta: el jefe no la devuelve a su sitio
var jet := 0.0                        # potencia que piden los propulsores
var flying := false
var air_time := 0.0
var fly_ready := 0.0
var flights := 0
var landings := 0
var misses := 0                       # cargas falladas: queda expuesto
var crashes := 0
var shots := 0                        # disparos del francotirador
var ground := 0.0                     # altura del suelo desde el que despegó

var e: Grandullon
var disc: MeshInstance3D              # zona de impacto
var laser: MeshInstance3D
var _dir := Vector3.FORWARD
var _spot := Vector3.ZERO
var _aim := Vector3.ZERO
var _locked := false
var _n := 0
var _acc := 0.0
var _ang := 0.0
var _angv := 0.0
var _hit := false
var _len := 0.0
var _dip := 0.0
var _from := Vector3.ZERO
var _pulse := 0.0
var _fire_t := 0.0
var _shots0 := 0
var _snipe_t := 0.0
var _takeoff := Vector3.ZERO
var _alt := 0.0
var _body := BoxShape3D.new()
var _round := CylinderShape3D.new()    # el cuerpo mire adonde mire: para elegir dónde aterrizar
var body_reach := 0.0


func _init(boss: Grandullon) -> void:
	e = boss
	_body.size = boss.body_size * 0.96
	_round.height = _body.size.y
	_round.radius = Vector2(boss.body_size.x, boss.body_size.z).length() * 0.5 + 0.15
	body_reach = Vector2(_body.size.x, _body.size.z).length() * 0.5 + 0.6
	disc = e._flat(GuardianSerpentino._sector(1.0, 360.0))
	laser = e.make_laser(Color(1.0, 0.05, 0.12))


# ------------------------------------------------------------------ geometría

## Cuánto puede moverse el cuerpo entero en esa dirección antes de chocar (0 a 1 de `motion`).
func _free_way(from: Vector3, motion: Vector3, any_turn := false) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _round if any_turn else _body
	q.transform = Transform3D(e.global_basis.orthonormalized(), from + Vector3(0, _body.size.y * 0.5 + 0.35, 0))
	q.motion = motion
	q.collision_mask = WeaponController.LAYER_WORLD
	q.exclude = [e.get_rid()]
	return e.get_world_3d().direct_space_state.cast_motion(q)[0]


func _floor_under(p: Vector3, up := 1.5) -> Vector3:
	var a := p + Vector3(0, up, 0)
	var hit := e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a - Vector3(0, 40, 0), WeaponController.LAYER_WORLD))
	return p if hit.is_empty() else hit["position"]


## Punto del suelo donde cabe de pie, lo más cerca posible de `near`.
func landing(near: Vector3) -> Vector3:
	var map := GuardianSerpentino.own_map
	for r: float in [0.0, 3.0, 6.0, 10.0, 15.0]:
		for i in (1 if r == 0.0 else 8):
			var p := near + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
			p.y = ground
			if map.is_valid():
				p = NavigationServer3D.map_get_closest_point(map, p)
				if Vector2(p.x - near.x, p.z - near.z).length() > r + 6.0:
					continue
			var at := _floor_under(p)
			if absf(at.y - ground) > 1.0:
				continue
			var h := maxf(e.global_position.y - at.y, 0.5)
			if _free_way(at + Vector3(0, h, 0), Vector3(0, -h, 0), true) > 0.97:
				return at
	return _takeoff


## Si acaba subido a algo de lo que no sabe bajar andando, baja volando.
func perched() -> bool:
	var map := GuardianSerpentino.own_map
	if not map.is_valid() or not e.is_on_floor():
		return false
	return e.global_position.y - NavigationServer3D.map_get_closest_point(map, e.global_position).y > 1.2


func hop_down() -> void:
	_takeoff = NavigationServer3D.map_get_closest_point(GuardianSerpentino.own_map, e.global_position)
	ground = _takeoff.y
	kind = "aterriza"
	pose = "impulso"
	jet = 0.7
	_alt = maxf(e.global_position.y - ground, 0.0) + clampf(_headroom(), 0.5, 3.0)
	_go("arranque", 0.5)


func can_fly() -> bool:
	return fly_ready <= 0.0 and e.is_on_floor() and _headroom() >= fly_least


func _headroom() -> float:
	return _free_way(e.global_position, Vector3(0, fly_height + 1.0, 0)) * (fly_height + 1.0) - 0.5


## ¿Hay `dist` metros libres por delante (o por detrás) y suelo por el que pueda andar?
func clear_run(dir: Vector3, dist: float) -> bool:
	if _free_way(e.global_position, dir * dist) < 0.98:
		return false
	return _walkable(e.global_position + dir * dist)


## Metros que puede cargar en línea recta: hasta una pared o hasta donde no pisaría (la escalera).
func _run_length(dir: Vector3, want: float) -> float:
	var far := _free_way(e.global_position, dir * want) * want
	var at := 3.0
	while at < far:
		if not _walkable(e.global_position + dir * at):
			return at
		at += 3.0
	return far


func _walkable(p: Vector3) -> bool:
	var map := GuardianSerpentino.own_map
	if not map.is_valid():
		return true
	var q := NavigationServer3D.map_get_closest_point(map, p)
	return Vector2(q.x - p.x, q.z - p.z).length() < 1.5 and absf(q.y - p.y) < 1.5


# ------------------------------------------------------------------ avisos

func _show_strip(from: Vector3, dir: Vector3, length: float, width: float) -> void:
	e._strip.visible = true
	e._strip.global_transform = Transform3D(Basis.looking_at(dir) * Basis.from_scale(Vector3(width, 1, length)), from + dir * length * 0.5 + Vector3(0, 0.08, 0))


func _show_disc(at: Vector3, r: float) -> void:
	disc.visible = true
	disc.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), at + Vector3(0, 0.09, 0))


func hide() -> void:
	disc.visible = false
	laser.visible = false
	e.model.gear.charge = 0.0
	e.model.gear.snipe_at = Vector3.INF


## Lo deja todo como si no hubiera ataque (aturdido, cambio de fase, muerte).
func cancel() -> void:
	hide()
	kind = ""
	aiming = false
	jet = 0.0
	if flying:
		_touch_down()


# ------------------------------------------------------------------ empezar y acabar

func _go(next: String, time: float) -> void:
	step = next
	t = time


func begin(what: String) -> void:
	kind = what
	aiming = false
	_n = 0
	_acc = 0.0
	_hit = false
	_locked = false
	if what in AIR:
		if flying:
			_air_start()
		else:
			_takeoff = e.global_position
			ground = e.global_position.y
			_alt = minf(_headroom(), fly_height)
			pose = "impulso"
			jet = 0.7
			_go("arranque", 0.6)
			Sfx.play("grand_jet", 0.8, 2.0)
			Sfx.play("warn", 0.8, 0.0)
		return
	match what:
		"plomo":
			pose = "plomo"
			_go("aviso", plomo_wind)
			_ang = _bearing()
			_angv = 0.0
			Sfx.play("minigun_spin", 0.6, 2.0)
			Sfx.play("warn", 1.1, 0.0)
		"salva":
			pose = "misiles"
			_go("aviso", salva_wind)
			Sfx.play("reload", 0.4, 2.0)
			Sfx.play("warn", 0.6, 2.0)
		"sismico":
			pose = "golpe_alto"
			_go("aviso", sis_wind)
			Sfx.play("grand_servo", 1.1, 0.0)
			Sfx.play("slam_warn", 0.7, 1.0)
		"blindada":
			pose = "carga"
			e._raise_shield()
			_go("aviso", bli_wind)
			Sfx.play("slam_warn", 0.9, 2.0)
		"precision":
			pose = "precision"
			_aim = e.player_target()
			_go("apunta", e._ph(pre_aim))
			Sfx.play("sniper_charge", 0.7, 0.0)
		"retro":
			pose = "retro"
			jet = 0.5
			_go("aviso", ret_wind)
			Sfx.play("grand_jet", 1.1, 0.0)
			Sfx.play("slam_warn", 1.2, 0.0)
		"carga":
			pose = "impulso"
			jet = 0.6
			_go("aviso", car_wind)
			Sfx.play("grand_jet", 0.9, 1.0)
			Sfx.play("slam_warn", 0.8, 2.0)
		"cruzado":
			pose = "cruzado"
			_plan_cross()
			_go("aviso", cru_wind)
			_aim = e.player_target()
			Sfx.play("minigun_spin", 0.75, 0.0)
			Sfx.play("sniper_charge", 0.8, 0.0)


func _end(rest: float) -> void:
	hide()
	kind = ""
	aiming = false
	jet = 0.0
	e._end_attack(rest)


## Fallo o aterrizaje: unos instantes sin defenderse, y recibe más daño.
func _vent(time: float) -> void:
	hide()
	kind = ""
	aiming = false
	jet = 0.0
	e.vent(time)


## Dónde estarás cuando llegue un ataque que queda fijado `lock` segundos y luego viaja a `speed`.
## Quien no cambia de rumbo se lo encuentra; quien cambia al fijarse, no.
func _meet(lock: float, speed: float) -> Vector3:
	var d := e.player.global_position - e.global_position
	return e._predict(lock + Vector2(d.x, d.z).length() / speed)


func _bearing() -> float:
	var d := (e._predict(0.2) if kind == "plomo" and e._sees else e.player.global_position) - e.global_position
	return atan2(-d.x, -d.z)


func _dir_of(a: float) -> Vector3:
	return Vector3(-sin(a), 0, -cos(a))


func _step_dash(speed: float) -> void:
	e.burst_move = true
	e.velocity.x = _dir.x * speed
	e.velocity.z = _dir.z * speed


## ¿Está el jugador delante, dentro del ancho y cerca del cuerpo?
func _run_over(width: float, ahead: float, under := 1.5) -> bool:
	var to := e.player.global_position - e.global_position
	var f := to.dot(_dir)
	var s := absf(to.dot(_dir.cross(Vector3.UP)))
	return f > -1.0 and f < ahead and s < width * 0.5 and to.y > -under and to.y < 4.0


# ------------------------------------------------------------------ cada paso

func run(delta: float, dir: Vector3, dist: float, tr: float) -> void:
	t -= delta
	if flying or step == "arranque":
		_run_air(delta, dir, tr)
		return
	match kind:
		"plomo": _plomo(delta, dist)
		"salva": _salva(delta, dir, tr)
		"sismico": _sismico(dir, tr)
		"blindada": _blindada(dir, tr)
		"precision": _precision(delta, dir, tr)
		"retro": _retro(delta, dir, tr)
		"carga": _carga(dir, tr)
		"cruzado": _cruzado(delta, dir, tr)


func _plomo(delta: float, dist: float) -> void:
	aiming = true
	if step == "aviso":
		e._spin_up(1.0 - t / plomo_wind)
		if t > 0.35:
			_ang = lerp_angle(_ang, _bearing(), minf(delta * 8.0, 1.0))
		if t <= 0.0:
			_go("fuego", plomo_time)
	else:
		e._spin_up(1.0)
		var diff := angle_difference(_ang, _bearing())
		if not e._sees:
			diff *= 0.3
		# tiene inercia: si cambias de sentido, tarda en frenar y en volver
		_angv = move_toward(_angv, signf(diff) * minf(plomo_turn, absf(diff) * 5.0), plomo_accel * delta)
		_ang += _angv * delta
		var line := _dir_of(_ang)
		_acc += delta * plomo_rate
		while _acc >= 1.0:
			_acc -= 1.0
			var d := clampf(dist, 6.0, plomo_length) if e.bullets % 2 == 0 else plomo_length
			e._shoot(e.global_position + line * d + Vector3(0, 0.9 + clampf(e.player.global_position.y - e.global_position.y, -1.5, 2.5), 0), plomo_damage, 0.4)
	var way := _dir_of(_ang)
	e.face(way, delta * 2.4)
	e._point_gun(e.global_position + way * maxf(dist, 6.0) + Vector3(0, 0.9, 0), delta)
	_show_strip(e.global_position, way, plomo_length, 1.0)
	if step == "fuego" and t <= 0.0:
		if e.phase == 3:
			e.heat += 0.5
		_end(0.6)


func _salva(delta: float, dir: Vector3, tr: float) -> void:
	e.face(dir, tr * 0.8)
	if step == "aviso":
		if t <= 0.0:
			# en cruz sobre el sitio al que vas: las cuatro diagonales quedan libres
			var c := e._lead_spot(0.8)
			var ax := Vector3(e._run.x, 0, e._run.z).normalized() if e._run.length() > 3.0 else dir.rotated(Vector3.UP, randf_range(-0.4, 0.4))
			var side := ax.cross(Vector3.UP)
			e._shots.assign([c, c + ax * salva_spread, c - side * salva_spread, c + side * salva_spread, c - ax * salva_spread])
			_fire_t = 0.0
			_go("fuego", 9.0)
		return
	_fire_t -= delta
	if _fire_t <= 0.0:
		if e._shots.is_empty() or e.model.missiles_left == 0:
			e._shots.clear()
			_end(0.6)
			return
		_fire_t = salva_gap
		e._launch(e._shots.pop_front())


func _sismico(dir: Vector3, tr: float) -> void:
	if step == "aviso":
		if t > 0.3:
			e.face(dir, tr)
		# la onda se ve encogerse alrededor de él antes de salir
		e.show_wave_ring(lerpf(2.0, 5.0, clampf(t / sis_wind, 0.0, 1.0)), true)
		if t < 0.14:
			pose = "golpe_bajo"
		if t <= 0.0:
			e.start_wave("sismico", e.global_position + e._fwd() * 1.6, sis_speed, sis_range, sis_damage)
			_go("fin", 0.45)
	elif t <= 0.0:
		_end(0.6)


func _blindada(dir: Vector3, tr: float) -> void:
	match step:
		"aviso":
			if t > 0.35:
				var to := _meet(0.3, bli_speed) - e.global_position
				e.face(Vector3(to.x, 0, to.z).normalized(), tr * 1.6)
				_dir = e._fwd()
				_len = maxf(_run_length(_dir, bli_length), 3.0)
			e.model.shield_power = 1.0 + 0.8 * absf(sin(e.anim_time * 18.0))
			_show_strip(e.global_position, _dir, _len + 2.0, bli_width)
			if t <= 0.0:
				_go("corre", (_len + 1.5) / bli_speed)
				_from = e.global_position
				Sfx.play("stomp", 0.7, 3.0)
		"corre":
			_step_dash(bli_speed)
			if not _hit and _run_over(bli_width, 5.0):
				_hit = true
				e._hit_player("blindada", bli_damage, e.global_position)
				t = minf(t, 0.08)
			var gone := e.global_position.distance_to(_from)
			if not _hit and gone > 1.5 and e.is_on_wall():
				# contra una pared o una cobertura
				crashes += 1
				Sfx.play("big_boom", 0.9, 0.0)
				e.player.add_shake(0.3)
				if Fx.instance:
					Fx.instance.burst(e.global_position + _dir * 2.0 + Vector3(0, 2.5, 0), Color(0.6, 0.58, 0.55), 16, 8.0)
				e._drop_shield()
				_vent(bli_crash)
			elif t <= 0.0:
				e._drop_shield()
				if _hit:
					_end(0.9)
				else:
					misses += 1
					_vent(bli_exposed)


# ------------------------------------------------------------------ francotirador

## Persigue con retraso; en `lock` se queda clavado donde estarás si no cambias de rumbo.
func _snipe(delta: float, left: float) -> void:
	var gear := e.model.gear
	if left > pre_lock:
		_locked = false
		var goal := e._predict(pre_lock + e.global_position.distance_to(e.player.global_position) / pre_speed) + Vector3(0, 0.9, 0) if e._sees else e.last_seen_pos + Vector3(0, 0.9, 0)
		_aim = _aim.lerp(goal, 1.0 - exp(-delta * 9.0))
	elif not _locked:
		_locked = true
		Sfx.play("sniper_charge", 1.6, 2.0)
	gear.snipe_at = _aim
	gear.charge = 1.0 if _locked else 0.4
	if not gear.ready_to_fire():
		laser.visible = false
		return
	var from := gear.tip.global_position
	var to := from + (_aim - from).normalized() * 70.0
	var hit := e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD))
	e.set_laser(laser, from, to if hit.is_empty() else hit["position"], 0.16 if _locked else 0.05)


func _fire_sniper() -> void:
	var gear := e.model.gear
	laser.visible = false
	_locked = false
	shots += 1
	gear.kick = 0.22
	Sfx.play("sniper_shot", 0.7, 3.0)
	var from := gear.tip.global_position
	if EnemyProjectiles.instance:
		EnemyProjectiles.instance.spawn(from, (_aim - from).normalized() * pre_speed, pre_damage, "sniper")
	if Fx.instance:
		Fx.instance.burst(from, Color(1.0, 0.75, 0.4), 6, 7.0)


func _precision(delta: float, dir: Vector3, tr: float) -> void:
	e.face(dir, tr)
	if not e.model.gear.ready_to_fire():
		t = maxf(t, 0.7)
	_snipe(delta, t)
	if t <= 0.0:
		_fire_sniper()
		_n += 1
		if _n >= int(e._ph(pre_shots)) or not e._sees and e.time_since_seen > 1.0:
			_end(0.6)
		else:
			t = pre_next


# ------------------------------------------------------------------ propulsores en el suelo

func _retro(delta: float, dir: Vector3, tr: float) -> void:
	aiming = true
	e.face(dir, tr * 1.3)
	e._spin_up(1.0)
	e._aim = e._lead_point()
	e._point_gun(e._aim, delta)
	if step == "aviso":
		_show_disc(e.global_position, ret_radius)
		if t > 0.0:
			return
		disc.visible = false
		jet = 1.0
		_dir = -e._fwd()
		_go("salta", ret_time)
		Sfx.play("big_boom", 1.0, 0.0)
		e.player.add_shake(0.2)
		if Fx.instance:
			Fx.instance.burst(e.global_position + Vector3(0, 0.5, 0), GrandullonGear.FLAME, 16, 11.0)
		var to := e.player.global_position - e.global_position
		if Vector2(to.x, to.z).length() < ret_radius and to.y < 1.4 and to.y > -1.5:
			e._hit_player("retro", ret_blast, e.global_position)
		return
	_step_dash(ret_speed * clampf(t / 0.2, 0.3, 1.0))
	_acc += delta * ret_rate
	while _acc >= 1.0:
		_acc -= 1.0
		e._shoot(e._aim, e.raf_damage, 2.0)
	if t <= 0.0 or not _walkable(e.global_position + _dir * 1.5):
		_end(0.3)


func _carga(dir: Vector3, tr: float) -> void:
	match step:
		"aviso":
			if t > 0.35:
				var to := _meet(0.35, car_speed) - e.global_position
				to.y = 0.0
				_dir = to.normalized() if to.length() > 0.5 else e._fwd()
				var want := clampf(to.length(), 5.0, car_length)
				_len = maxf(_run_length(_dir, want), 2.0)
				_spot = e.global_position + _dir * _len
			e.face(_dir, tr * 1.6)
			_show_strip(e.global_position, _dir, _len, car_width)
			_show_disc(_floor_under(_spot), car_radius)
			if t <= 0.0:
				jet = 1.0
				_from = e.global_position
				_go("corre", _len / car_speed + 0.25)
				Sfx.play("rocket", 0.6, 3.0)
				if Fx.instance:
					Fx.instance.burst(_from + Vector3(0, 0.6, 0) - _dir, GrandullonGear.FLAME, 12, 10.0)
		"corre":
			_step_dash(car_speed)
			if not _hit and _run_over(car_width, 2.6):
				_hit = true
				e._hit_player("carga", car_graze, e.global_position)
			if t <= 0.0 or (e.global_position - _from).dot(_dir) >= _len - 2.4 or e.is_on_wall():
				pose = "golpe_alto"
				jet = 0.2
				_go("golpe", 0.26)
		"golpe":
			if t < 0.1:
				pose = "golpe_bajo"
			if t > 0.0:
				return
			disc.visible = false
			Sfx.play("stomp", 0.6, 4.0)
			Sfx.play("big_boom", 0.8, 0.0)
			e.player.add_shake(0.3)
			if Fx.instance:
				Fx.instance.burst(_spot + Vector3(0, 0.3, 0), Color(0.65, 0.6, 0.55), 14, 9.0)
			var to := e.player.global_position - _spot
			if Vector2(to.x, to.z).length() < car_radius and absf(to.y) < 1.6:
				_hit = true
				e._hit_player("carga", car_damage, _spot)
			if _hit:
				_end(0.9)
			else:
				misses += 1
				_vent(car_exposed)


# ------------------------------------------------------------------ fuego cruzado

## Línea de la minigun por el lado hacia el que corres; el otro queda libre.
func _plan_cross() -> void:
	var to := e.player.global_position - e.global_position
	var side := Vector3(-to.z, 0, to.x).normalized()
	if e._run.dot(side) < 0.0 or e._run.length() < 1.0 and _n % 2 == 1:
		side = -side
	_spot = e.player.global_position + side * cru_offset + Vector3(0, 0.8, 0)


func _cruzado(delta: float, dir: Vector3, tr: float) -> void:
	aiming = true
	e.face(dir, tr)
	e._spin_up(1.0)
	e._point_gun(_spot, delta)
	var line := _spot - e.global_position
	line.y = 0.0
	line = line.normalized()
	_show_strip(e.global_position, line, e.cort_length, 0.7)
	if step == "aviso":
		_snipe(delta, 2.0)
		if t <= 0.0:
			_pulse = 0.0
			_acc = 0.0
			_fire_t = 0.0
			_go("fuego", cru_time)
		return
	# un disparo de precisión por vuelta, a dos tercios de la cortina
	var left := t - cru_time * 0.3
	if _fire_t == 0.0:
		_snipe(delta, left)
		if left <= 0.0 and e.model.gear.ready_to_fire():
			_fire_t = 1.0
			_fire_sniper()
	_pulse = fmod(_pulse + delta, e.cort_on + e.cort_off)
	if _pulse < e.cort_on:
		_acc += delta * e.cort_rate
		while _acc >= 1.0:
			_acc -= 1.0
			e._shoot(_spot if e.bullets % 2 == 0 else e.global_position + line * e.cort_length + Vector3(0, 0.9, 0), e.cort_damage, 0.0)
	if t <= 0.0:
		_n += 1
		if _n >= cru_rounds:
			if e.phase == 3:
				e.heat += 0.5
			_end(0.6)
		else:
			_plan_cross()
			_go("aviso", 0.8)
			Sfx.play("warn", 1.0, 0.0)


# ------------------------------------------------------------------ vuelo

## Velocidad para ir hacia un punto en el aire, frenando al llegar.
func _air_to(p: Vector3, speed: float, climb := 12.0) -> void:
	var d := p - e.global_position
	var h := Vector3(d.x, 0, d.z)
	var v := h.normalized() * minf(h.length() * 2.5, speed)
	e.velocity = Vector3(v.x, clampf(d.y * 4.0, -climb, climb), v.z)


func _sky(p: Vector3, extra := 0.0) -> Vector3:
	return Vector3(p.x, maxf(ground, e.player.global_position.y - 3.0) + _alt + extra, p.z)


func _lean(delta: float) -> void:
	var f := e.global_basis.inverse() * e.velocity
	e.model.pitch = lerpf(e.model.pitch, clampf(-f.z / 30.0, -0.35, 0.5), minf(delta * 5.0, 1.0))


func _run_air(delta: float, dir: Vector3, tr: float) -> void:
	if step == "arranque":
		if randf() < delta * 30.0 and Fx.instance:
			Fx.instance.burst(e.global_position + Vector3(randf_range(-2, 2), 0.2, randf_range(-2, 2)), Color(0.6, 0.6, 0.62), 2, 6.0)
		if t <= 0.0:
			flying = true
			flights += 1
			air_time = 0.0
			e.uses_gravity = false
			e.velocity.y = 6.0
			jet = 1.0
			pose = "volar"
			_go("sube", 1.6)
			Sfx.play("grand_jet", 0.6, 4.0)
			e.player.add_shake(0.2)
		return
	air_time += delta
	e.model.fly = move_toward(e.model.fly, 1.0, delta * 4.0)
	e._no_progress = 0.0
	_lean(delta)
	match step:
		"sube":
			e.face(dir, tr * 1.5)
			_air_to(_sky(e.global_position), 0.0)
			if t <= 0.0 or e.global_position.y > _sky(e.global_position).y - 0.6:
				_air_start()
		"baja":
			_descend(delta)
		_:
			match kind:
				"bombardeo": _bombardeo(delta, dir, tr)
				"lluvia": _lluvia(delta, dir, tr)
				"descenso": _descenso(delta, dir, tr)
				"caza": _caza(delta, dir, tr)
				_: _land()


## Ya está arriba: empieza el ataque aéreo de verdad.
func _air_start() -> void:
	jet = 0.8
	pose = "volar"
	_n = 0
	_hit = false
	match kind:
		"bombardeo":
			pose = "bombardeo"
			# cruza la nave pasando por un lado de donde estás
			var to := e.player.global_position - e.global_position
			to.y = 0.0
			var side := to.normalized().cross(Vector3.UP) * (7.0 if randf() < 0.5 else -7.0)
			_spot = e.player.global_position + to.normalized() * 14.0 + side
			_fire_t = 0.7
			_shots0 = shots
			_snipe_t = 1.3
			_aim = e.player_target()
			_go("vuela", bom_time)
			Sfx.play("reload", 0.45, 2.0)
			Sfx.play("warn", 0.7, 3.0)
		"lluvia":
			_spot = e.player.global_position
			_go("marca", llu_warn)
			Sfx.play("minigun_spin", 0.8, 2.0)
		"descenso":
			_go("busca", des_track)
			Sfx.play("grand_jet", 1.0, 2.0)
			Sfx.play("slam_warn", 0.6, 3.0)
		"caza":
			_go("marca", caz_warn + 0.4)
			Sfx.play("grand_jet", 1.2, 0.0)
			Sfx.play("slam_warn", 1.0, 1.0)
		_:
			_land()


## Fin de un ataque aéreo: enlaza con el siguiente de la combinación o aterriza.
func _air_done() -> void:
	hide()
	e._clear_warnings()
	aiming = false
	if air_time < fly_max * 0.6 and not e._queue.is_empty() and e._queue[0] in AIR and e.force_attack in ["", "ninguno"]:
		e._begin(e._queue.pop_front())
	else:
		_land()


func _land() -> void:
	hide()
	aiming = false
	kind = "aterriza"
	pose = "volar"
	jet = 0.6
	_spot = landing(e.global_position)
	_go("baja", 5.0)


func _descend(_delta: float) -> void:
	var d := _spot - e.global_position
	var off := Vector2(d.x, d.z).length()
	_show_disc(_spot, 3.2)
	# primero encima del sitio; luego, abajo
	_air_to(_spot if off < 1.0 else Vector3(_spot.x, maxf(e.global_position.y, _spot.y + 2.0), _spot.z), 14.0, 9.0)
	if off < 1.0:
		e.velocity.y = minf(e.velocity.y, -3.0)       # que llegue a tocar el suelo
	if e.is_on_floor() and off < 1.5 or t <= 0.0:
		_touch_down()
		landings += 1
		pose = "golpe_bajo"
		Sfx.play("stomp", 0.6, 3.0)
		e.player.add_shake(0.2)
		if Fx.instance:
			Fx.instance.burst(e.global_position + Vector3(0, 0.2, 0), Color(0.6, 0.6, 0.62), 12, 8.0)
		_vent(fly_exposed)


func _touch_down() -> void:
	flying = false
	e.uses_gravity = true
	e.velocity = Vector3.ZERO
	fly_ready = fly_rest
	jet = 0.0


func _bombardeo(delta: float, dir: Vector3, tr: float) -> void:
	e.face(dir, tr * 1.5)
	_air_to(_sky(_spot), bom_speed)
	_fire_t -= delta
	if _fire_t <= 0.0 and e.model.missiles_left > 0 and _n < 5:
		_fire_t = bom_gap
		_n += 1
		e._launch(_bomb_spot())
	# y a mitad de la pasada, un disparo de precisión
	if e._sees and shots == _shots0 and t < bom_time - 1.0:
		_snipe_t -= delta
		_snipe(delta, _snipe_t)
		if _snipe_t <= 0.0:
			_fire_sniper()
	elif laser.visible:
		laser.visible = false
	var busy := laser.visible and t > -1.0
	if not busy and (t <= 0.0 or _fire_t < -0.4 or _n >= 5 and _fire_t <= 0.0):
		_air_done()


## Una de cada dos cae donde vas; las demás, por otras zonas, sin juntarse con las que ya caen.
func _bomb_spot(aimed := true) -> Vector3:
	var c := e._lead_spot(0.9)
	for i in 10:
		var p := c if aimed and i == 0 and _n % 2 == 1 else c + Vector3(randf_range(5.0, 10.0), 0, 0).rotated(Vector3.UP, randf() * TAU)
		if e._missiles.all(func(m: Dictionary) -> bool: return not m["on"] or p.distance_to(m["to"]) > e.mis_spread):
			return p
	return c + Vector3(11, 0, 0).rotated(Vector3.UP, randf() * TAU)


func _lluvia(delta: float, dir: Vector3, tr: float) -> void:
	aiming = true
	e.face(dir, tr * 1.6)
	e._spin_up(1.0)
	var away := e.global_position - e.player.global_position
	away.y = 0.0
	_air_to(_sky(e.player.global_position + away.normalized() * 10.0), llu_move)
	var goal := e._predict(0.4) if e._sees else e.last_seen_pos
	if step == "marca":
		if t > 0.25:
			_spot = _spot.lerp(goal, 1.0 - exp(-delta * 8.0))
	else:
		_spot = _spot.move_toward(goal, llu_speed * delta)
	var at := _floor_under(_spot, 2.0)
	_show_disc(at, llu_radius)
	e._point_gun(at, delta)
	if step == "fuego":
		_acc += delta * llu_rate
		while _acc >= 1.0:
			_acc -= 1.0
			var r := llu_radius * sqrt(randf())
			e._shoot(at + Vector3(r, 0.3, 0).rotated(Vector3.UP, randf() * TAU), llu_damage, 0.0)
	if t > 0.0:
		return
	if step == "marca":
		_go("fuego", llu_time)
		if e.model.missiles_left > 2:
			e._launch(_bomb_spot(false))      # y un misil a la vez, en otra zona
	else:
		_n += 1
		if _n >= llu_bursts:
			_air_done()
		else:
			_go("marca", llu_warn)


func _descenso(_delta: float, dir: Vector3, tr: float) -> void:
	match step:
		"busca":
			# coge altura encima del sitio que elige: donde vas a estar
			e.face(dir, tr * 1.6)
			_spot = landing(e._lead_spot(0.8))
			_air_to(_sky(_spot, 2.0), des_move, 16.0)
			_show_disc(_spot, des_radius)
			if t <= 0.0:
				_go("fija", des_lock)
				Sfx.play("warn", 0.6, 4.0)
		"fija":
			_air_to(_sky(_spot, 2.0), des_move * 1.2, 16.0)
			_show_disc(_spot, des_radius * (1.0 - 0.06 * absf(sin(t * 20.0))))
			pose = "picado"
			if t <= 0.0:
				# solo cae si está justo encima y no hay nada en medio (la pasarela, la cuna)
				var drop := _spot - e.global_position
				if Vector2(drop.x, drop.z).length() > 1.5 and t > -0.8:
					return
				if Vector2(drop.x, drop.z).length() > 1.5 or _free_way(e.global_position, Vector3(0, drop.y, 0), true) < 0.95:
					_air_done()
					return
				jet = 1.0
				_go("cae", 1.0)
				Sfx.play("rocket", 0.5, 4.0)
		"cae":
			e.velocity = Vector3((_spot.x - e.global_position.x) * 6.0, -des_speed, (_spot.z - e.global_position.z) * 6.0)
			_show_disc(_spot, des_radius)
			if e.is_on_floor() or t <= 0.0:
				_impact()


func _impact() -> void:
	_touch_down()
	landings += 1
	e.model.pitch = 0.0
	e.model.fly = 0.0
	pose = "golpe_bajo"
	var at := e.global_position
	Sfx.play("big_boom", 0.6, 4.0)
	Sfx.play("stomp", 0.5, 4.0)
	e.player.add_shake(0.45)
	if Fx.instance:
		Fx.instance.burst(at + Vector3(0, 0.4, 0), Color(0.65, 0.6, 0.55), 18, 12.0)
		Fx.instance.burst(at + Vector3(0, 0.4, 0), GrandullonGear.FLAME, 10, 9.0)
	var to := e.player.global_position - at
	if Vector2(to.x, to.z).length() < des_radius and absf(to.y) < 2.0:
		e._hit_player("descenso", des_damage, at)
		e._wave_hit = true
	var already := e._wave_hit and Vector2(to.x, to.z).length() < des_radius
	e.start_wave("descenso", at, sis_speed, sis_range, sis_damage)
	e._wave_hit = already       # quien se come el golpe no recibe también la onda
	_vent(des_exposed)


func _caza(delta: float, dir: Vector3, tr: float) -> void:
	match step:
		"marca":
			var low := Vector3(e.global_position.x, ground + caz_height, e.global_position.z)
			_air_to(low, 0.0, 14.0)
			if t > caz_lock:
				var to := _meet(caz_lock, caz_speed) - e.global_position
				to.y = 0.0
				_dip = maxf(to.length(), 6.0)
				_dir = to.normalized() if to.length() > 1.0 else e._fwd()
				_len = clampf(to.length() + 10.0, 14.0, caz_length)
				_len = maxf(_free_way(Vector3(e.global_position.x, ground + caz_height, e.global_position.z), _dir * _len) * _len, 4.0)
			e.face(_dir, tr * 1.6)
			_show_strip(Vector3(e.global_position.x, _floor_under(e.global_position, 0.5).y, e.global_position.z), _dir, _len, caz_width)
			if t <= 0.0:
				pose = "picado"
				jet = 1.0
				_hit = false
				_from = e.global_position
				_go("pasa", _len / caz_speed + 0.3)
				Sfx.play("rocket", 0.7, 3.0)
		"pasa":
			var gone := (e.global_position - _from).dot(_dir)
			var s := clampf(gone / _len, 0.0, 1.0)
			# baja hasta rozar el suelo donde marcó que estarías y vuelve a subir
			var y := ground + 0.5 + (caz_height - 0.5) * pow(clampf((absf(gone - _dip + 1.0) - 2.0) / 10.0, 0.0, 1.0), 1.3)
			_step_dash(caz_speed)
			e.velocity.y = clampf((y - e.global_position.y) * 20.0, -40.0, 30.0)
			if not _hit and _run_over(caz_width, 2.8, 2.4):
				_hit = true
				e._hit_player("caza", caz_damage, e.global_position)
			if s >= 1.0 or t <= 0.0 or gone > 1.0 and e.is_on_wall():
				e._strip.visible = false
				_n += 1
				_go("gira", float(caz_turn[1]))
				if e.model.missiles_left > 2:
					e._launch(_bomb_spot(false))
		"gira":
			pose = "volar"
			jet = 0.8
			e.face(dir, tr * 1.6)
			# coge distancia para la siguiente pasada
			var away := e.global_position - e.player.global_position
			away.y = 0.0
			var p := e.player.global_position + away.normalized() * maxf(away.length(), 15.0)
			_air_to(Vector3(p.x, ground + caz_height, p.z), float(caz_turn[0]), 12.0)
			if t <= 0.0:
				if _n >= caz_passes:
					_air_done()
				else:
					_go("marca", caz_warn)
					Sfx.play("slam_warn", 1.1, 0.0)


# ------------------------------------------------------------------ fuera de los ataques

## Propulsores, piernas y despliegue del francotirador: en todos los estados.
func idle(delta: float) -> void:
	fly_ready -= delta
	# en el aire no choca contigo (se te quedaba subido encima); al aterrizar, cuando te apartas
	var gap := e.player.global_position - e.global_position
	e.blocks_player = not flying and (e.blocks_player or Vector2(gap.x, gap.z).length() > body_reach)
	var m := e.model
	var low := 0.16 if e.phase == 3 and e.alive and e.state != Grandullon.State.STUNNED else 0.0
	m.gear.thrust = move_toward(m.gear.thrust, maxf(jet, low), delta * 5.0)
	if not flying:
		m.fly = move_toward(m.fly, 0.0, delta * 5.0)
		m.pitch = move_toward(m.pitch, 0.0, delta * 2.0)
	if e.phase >= 2 and e.state != Grandullon.State.PHASE:
		m.gear.deploy = move_toward(m.gear.deploy, 1.0, delta / 1.2)
