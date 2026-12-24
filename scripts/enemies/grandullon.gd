class_name Grandullon
extends Enemy
## JEFE: el Grandullón, robot pesado con una minigun en la mano derecha, un lanzamisiles de
## cinco misiles en la parte izquierda de la espalda y un escudo holográfico en la mano izquierda.
## El modelo y sus poses están en grandullon_model.gd; aquí, la IA, los ataques y las fases.
##
## Ataques (todos avisan antes y se pueden esquivar):
##   rafaga   los cañones arrancan y un láser marca adónde apunta. La puntería va con retraso:
##            corriendo de lado no te alcanza.
##   barrido  abanico rojo en el suelo; barre de lado a lado a ras de suelo. Se salta o se
##            espera detrás de una cobertura. En la fase 3 va y vuelve.
##   misiles  se abre el lanzador y cada misil marca un círculo donde va a caer. No persiguen.
##   pisoton  si te pegas a él: anillo rojo y golpe. Se salta o se sale del anillo.
## Escudo: bloquea lo que impacta contra él y aguanta un daño; si se rompe, el jefe queda
## aturdido. Nunca dispara la minigun con el escudo encendido.
## Cuando gasta los cinco misiles se para a recargar, sin escudo.
## Fases: 1 Contención (un ataque cada vez), 2 Asedio (avanza con el escudo, misiles por encima
## y combinaciones de dos), 3 Sobrecarga (cinco misiles seguidos, barrido de ida y vuelta, el
## escudo falla y la minigun se recalienta: queda vendido).

enum State { INTRO, STALK, GUARD, RAF_WIND, RAFAGA, BAR_WIND, BARRIDO, MIS_WIND, MISILES, PIS_WIND, PISOTON,
	RELOAD, OVERHEAT, STUNNED, RECOVER, PHASE }

## El jefe que está en pie ahora (lo usa la barra de vida del HUD).
static var current: Grandullon
## Las pruebas automáticas se saltan la presentación.
static var default_skip_intro := false

# ------------------------------------------------------------------ valores ajustables
## Donde hay tres valores son los de [fase 1, fase 2, fase 3].
var health_value := 6500.0            # Guardián 5600
var phase_at := [0.65, 0.3]           # vida a la que empiezan las fases 2 y 3
var model_scale := 2.05               # unos 4,8 m de alto
var walk_speed := [3.4, 3.8, 4.2]
var turn_rate := [1.7, 1.9, 2.1]      # radianes por segundo
var rest := [[1.1, 1.6], [0.8, 1.2], [0.45, 0.75]]
var intro_time := 3.0
var phase_time := [1.8, 2.4]
var crit_mult := 1.6                  # la calavera es su punto débil
var immobilize_factor := 0.3
# Minigun
var raf_wind := 0.9
var raf_time := [1.5, 1.6, 1.8]
var raf_rate := 11.0                  # balas por segundo
var raf_damage := 3.0
var raf_speed := 42.0
var raf_track := 8.0                  # m/s a los que la puntería sigue al jugador (corre a 14-20)
var raf_range := 45.0
var bar_wind := 1.0
var bar_arc := 100.0                  # grados
var bar_time := 1.35                  # una pasada
var bar_rate := 30.0
var bar_damage := 9.0
var bar_height := 0.45                # a qué altura del suelo pasa donde estás
var bar_reach := 20.0
var heat_raf := 0.5                   # solo se recalienta en la fase 3 (al llegar a 1)
var heat_bar := 1.0
var overheat_time := 3.0
# Misiles
var mis_wind := 0.8
var mis_count := [1, 3, 5]
var mis_gap := [0.4, 0.38, 0.26]
var mis_flight := 1.3                 # segundos en el aire (el círculo rojo se ve todo ese rato)
var mis_radius := 2.7
var mis_damage := 22.0
var mis_spread := 5.6                 # separación entre círculos: siempre hay sitio entre ellos
var reload_time := 2.6
# Pisotón
var pis_wind := 0.85
var pis_range := 6.5
var pis_damage := 22.0
# Escudo
var shield_max := [520.0, 520.0, 300.0]
var guard_time := [1.8, 3.4, 1.1]
var guard_cooldown := [4.5, 5.0, 6.5]
var stun_time := 2.5
var exposed_mult := 1.35              # aturdido, recalentado o recargando recibe más daño

# ------------------------------------------------------------------ estado
var state := State.INTRO
var phase := 1
var timer := 0.0
var cooldown := 1.0
var skip_intro := false
var force_attack := ""                # las pruebas eligen el ataque ("ninguno" = no ataca)
var last_attack := ""
var prev_attack := ""
var phase_flash := 0.0
var shield_hp := 0.0
var shield_ready := 0.0               # segundos hasta poder encenderlo otra vez
var heat := 0.0
var combos := 0
var overheats := 0
var reloads := 0
var shield_breaks := 0
var used := {}
var hits_by := {}
var bullets := 0

var model: GrandullonModel
var _queue: Array[String] = []        # lo que falta de la combinación
var _aim := Vector3.ZERO
var _acc := 0.0
var _swing := 0.0                     # -1 a 1: por dónde va el barrido
var _from_side := 1.0
var _floor_y := 0.0
var _fire_t := 0.0
var _to_fire := 0
var _shots: Array = []                # sitios donde caerán los misiles que faltan
var _guard_missiles := 0
var _pressure := 0.0                  # daño recibido hace poco: pide escudo
var _missiles: Array = []             # [{node, trail, ring, v, t, on}]
var _spark_t := 0.0
var _presented := false
var _goal_point := Vector3.INF
var _fan: MeshInstance3D
var _stomp_ring: MeshInstance3D
var _laser: MeshInstance3D
var _boom: MeshInstance3D
var _boom_t := 0.0


# ------------------------------------------------------------------ construcción

func _build() -> void:
	biological = false
	enemy_name = "Grandullón"
	max_health = health_value
	color = Color(1, 0.5, 0.15)
	radius = 1.4
	crit_multiplier = crit_mult
	heavy = true
	accel = 18.0
	sight_range = 90.0
	death_time = 4.0
	skip_intro = default_skip_intro
	var b := BoxShape3D.new()
	b.size = Vector3(2.2, 3.7, 1.5)
	add_shape(b, Vector3(0, 1.9, 0))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.75, 0.9, 0.85)
	weak_shape = add_shape(hb, Vector3(0, 4.35, -0.5))
	var sb := BoxShape3D.new()
	sb.size = Vector3(1.15, 1.5, 0.12) * model_scale
	shield_shape = add_shape(sb, Vector3(0, 2.4, -2.2))
	shield_shape.disabled = true
	visual.scale = Vector3.ONE * model_scale
	model = GrandullonModel.new()
	visual.add_child(model)
	model.setup(self)
	_fan = _flat(GuardianSerpentino._sector(bar_reach, bar_arc))
	_stomp_ring = make_ground_warning(pis_range)
	_laser = make_laser(Color(1.0, 0.35, 0.05))
	for i in 5:
		_missiles.append(_make_missile())
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 0.55, 0.15, 0.6)
	_boom = MeshInstance3D.new()
	_boom.mesh = sphere(1.0)
	_boom.material_override = m
	_boom.top_level = true
	_boom.visible = false
	_boom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boom)


func _flat(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _warn_material()
	mi.top_level = true
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Los misiles que vuelan son siempre los mismos cinco nodos (no se crean en combate).
func _make_missile() -> Dictionary:
	var src := model.missiles[0].get_child(0) as MeshInstance3D
	var n := MeshInstance3D.new()
	n.mesh = src.mesh
	n.material_override = src.material_override
	n.top_level = true
	n.visible = false
	add_child(n)
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.45
	p.emitting = false
	p.local_coords = false
	p.gravity = Vector3.ZERO
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var pm := box(Vector3.ONE * 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.5, 0.15)
	pm.material = m
	p.mesh = pm
	p.position = Vector3(0, 0, 0.15)
	n.add_child(p)
	return {"node": n, "trail": p, "ring": make_ground_warning(mis_radius), "v": Vector3.ZERO, "t": 0.0, "on": false}


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func eye_position() -> Vector3:
	return global_position + Vector3(0, 3.6, 0)


func _ph(arr: Array) -> Variant:
	return arr[phase - 1]


func _fwd() -> Vector3:
	var f := -global_transform.basis.z
	return Vector3(f.x, 0, f.z).normalized()


# ------------------------------------------------------------------ daño

func invulnerable() -> bool:
	return state == State.INTRO or state == State.PHASE


func exposed() -> bool:
	return state in [State.STUNNED, State.OVERHEAT, State.RELOAD]


func vulnerable_multiplier() -> float:
	return exposed_mult if exposed() else 1.0


func shield_up() -> bool:
	return model.shield_on


func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if not alive:
		return {}
	if shape_idx < 0 and amount > 5000.0:
		# Lava o caída: a él no lo matan, vuelve a su sitio.
		if _home != Vector3.INF:
			global_position = _home
			velocity = Vector3.ZERO
		return {"blocked": true}
	if shield_up() and _shape_node(shape_idx) == shield_shape:
		return _absorb(amount, point)
	if invulnerable():
		if Fx.instance:
			Fx.instance.spark(point, GrandullonModel.HOLO, 0.8)
		return {"blocked": true}
	return super.apply_damage(amount, point, shape_idx)


## Explosiones y golpes cuerpo a cuerpo: los para el escudo si está en medio.
func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if not alive or invulnerable():
		return {}
	if shield_up() and _behind_shield(point):
		return _absorb(amount, point)
	return super.apply_area_damage(amount, point)


func _behind_shield(point: Vector3) -> bool:
	var a := model.shield.to_local(point)
	var b := model.shield.to_local(global_position + Vector3(0, 2.2, 0))
	if a.z > 0.25 or b.z < 0.05:
		return false          # viene de su lado del escudo
	var p := a.lerp(b, clampf(inverse_lerp(a.z, b.z, 0.0), 0.0, 1.0))
	return absf(p.x) < 0.65 and absf(p.y) < 0.85


func _absorb(amount: float, point: Vector3) -> Dictionary:
	shield_hp -= amount
	model.shield_hit(point)
	if Fx.instance:
		Fx.instance.spark(point, GrandullonModel.HOLO, 1.4)
	Sfx.play("block", 1.3, -5.0)
	if not aware and player:
		aware = true
	if shield_hp <= 0.0:
		_break_shield()
	return {"blocked": true}


func _break_shield() -> void:
	shield_breaks += 1
	_drop_shield()
	shield_ready = 10.0
	_clear_warnings()
	_queue.clear()
	_guard_missiles = 0
	state = State.STUNNED
	timer = stun_time
	Sfx.play("mana_break", 0.6, 3.0)
	player.add_shake(0.2)
	if Fx.instance:
		Fx.instance.burst(model.shield.global_position, GrandullonModel.HOLO, 22, 10.0)


func _raise_shield() -> void:
	shield_hp = _ph(shield_max)
	model.set_shield(true)
	Sfx.play("volt_ready", 0.7, 2.0)


func _drop_shield() -> void:
	if model.shield_on:
		model.set_shield(false)
		shield_ready = _ph(guard_cooldown)
		Sfx.play("volt_ready", 0.4, -2.0)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	if phase < 3:
		# Ningún golpe se salta una fase: se queda en el límite.
		var limit := max_health * float(phase_at[phase - 1])
		if health - dmg <= limit:
			var res := super._take(maxf(health - limit, 0.0), point, crit)
			_start_phase()
			return res
	return super._take(dmg, point, crit)


func _on_damaged(dmg: float) -> void:
	_pressure += dmg
	model.jerk = minf(model.jerk + dmg / 140.0, 1.0)


func immobilize(t: float) -> void:
	if not invulnerable() and not shield_up():
		super.immobilize(t * immobilize_factor)


# ------------------------------------------------------------------ IA

func _ai(delta: float) -> void:
	cooldown -= delta
	timer -= delta
	shield_ready -= delta
	phase_flash = maxf(phase_flash - delta, 0.0)
	_pressure = maxf(_pressure - delta * 60.0, 0.0)
	if phase < 3 or state in [State.STALK, State.GUARD, State.RECOVER]:
		heat = maxf(heat - delta * 0.12, 0.0)
	var to_p := player.global_position - global_position
	var dist := Vector2(to_p.x, to_p.z).length()
	var dir := Vector3(to_p.x, 0, to_p.z).normalized() if dist > 0.05 else _fwd()
	var tr: float = float(_ph(turn_rate)) * delta
	velocity.x = 0.0
	velocity.z = 0.0
	model.spin = move_toward(model.spin, 0.0, delta * 3.0)
	match state:
		State.INTRO:
			_intro(dir, tr)
		State.STALK:
			_walk(dir, dist, tr, delta, 1.0)
			if cooldown <= 0.0:
				_decide(dist, to_p.y, dir)
		State.GUARD:
			_guard(dir, dist, to_p.y, tr, delta)
		State.RAF_WIND:
			face(dir, tr)
			_spin_up(1.0 - timer / raf_wind)
			_aim = player_target() if _sees else last_seen_pos + Vector3(0, 1, 0)
			_point_gun(_aim, delta)
			set_laser(_laser, model.muzzle.global_position, _gun_line(), 0.05)
			if timer <= 0.0:
				_laser.visible = false
				state = State.RAFAGA
				timer = _ph(raf_time)
				_acc = 0.0
		State.RAFAGA:
			face(dir, tr * 0.8)
			_spin_up(1.0)
			_aim = _aim.move_toward(player_target(), raf_track * delta)
			_point_gun(_aim, delta)
			_acc += delta * raf_rate
			while _acc >= 1.0:
				_acc -= 1.0
				_shoot(_aim, raf_damage, 1.4)
			if timer <= 0.0:
				heat += heat_raf
				_end_attack(0.5)
		State.BAR_WIND:
			# Al final del aviso ya no gira: el abanico marca justo lo que va a barrer.
			if timer > 0.35:
				face(dir, tr * 1.4)
			_spin_up(1.0 - timer / bar_wind)
			_swing = -_from_side
			_point_gun(_sweep_point(dist), delta)
			_fan.visible = true
			_fan.global_transform = Transform3D(Basis.looking_at(_fwd()), global_position + Vector3(0, 0.07, 0))
			if timer <= 0.0:
				state = State.BARRIDO
				timer = bar_time * (2.0 if phase == 3 else 1.0)
				_acc = 0.0
		State.BARRIDO:
			_sweep(delta, dist)
		State.MIS_WIND:
			face(dir, tr)
			if timer <= 0.0:
				state = State.MISILES
				_plan_missiles(mini(int(_ph(mis_count)), model.missiles_left))
				_fire_t = 0.0
		State.MISILES:
			face(dir, tr * 0.5)
			_fire_t -= delta
			if _fire_t <= 0.0:
				if _shots.is_empty():
					_end_attack(0.45)
				else:
					_fire_t = _ph(mis_gap)
					_launch(_shots.pop_front())
		State.PIS_WIND:
			model.stomp = clampf(1.0 - timer / pis_wind, 0.0, 1.0)
			_stomp_ring.visible = true
			_stomp_ring.global_position = global_position + Vector3(0, 0.08, 0)
			if timer <= 0.0:
				_stomp(dist, to_p.y)
		State.PISOTON:
			if timer <= 0.0:
				_end_attack(0.4)
		State.RELOAD:
			if timer < reload_time * (1.0 - (model.missiles_left + 1) / 6.0):
				model.reload_one()
				Sfx.play("reload", 0.5, 2.0)
			if timer <= 0.0:
				model.reload()
				_to_stalk()
		State.OVERHEAT:
			heat = clampf(timer / overheat_time, 0.0, 1.0)
			if randf() < delta * 14.0 and Fx.instance:
				Fx.instance.burst(model.muzzle.global_position, Color(0.75, 0.75, 0.75), 2, 2.5)
			if timer <= 0.0:
				heat = 0.0
				_to_stalk()
		State.STUNNED:
			if randf() < delta * 10.0:
				_zap(model.hand_l.global_position)
			if timer <= 0.0:
				_to_stalk()
		State.RECOVER:
			if timer <= 0.0:
				_next()
		State.PHASE:
			_phase_step()
	if state not in [State.RAF_WIND, State.RAFAGA, State.BAR_WIND, State.BARRIDO]:
		model.aim = model.aim.lerp(Vector2.ZERO, minf(delta * 5.0, 1.0))
	if state != State.PIS_WIND:
		model.stomp = move_toward(model.stomp, 0.0, delta * 8.0)
	_damage_sparks(delta)
	_animate(delta)


## Las explosiones y los misiles en el aire siguen aunque lo aturdan o muera.
func _physics_process(delta: float) -> void:
	super(delta)
	_fly(delta)
	if _dying >= 0.0:
		return
	# El escudo y la calavera reciben los disparos donde se ven.
	weak_shape.position = to_local(model.head.global_position + Vector3(0, 0.1, 0))
	var up := shield_up()
	if shield_shape.disabled == up:
		shield_shape.disabled = not up
	if up:
		shield_shape.transform = (global_transform.affine_inverse() * model.shield.global_transform).orthonormalized()


func _intro(dir: Vector3, tr: float) -> void:
	if not _presented:
		_presented = true
		timer = 0.0 if skip_intro else intro_time
		if not skip_intro:
			Sfx.play("titan_wake", 0.8, 2.0)
	face(dir, tr)
	model.spin = 2.0 if timer < 1.6 else 0.0
	if timer <= 0.0:
		_to_stalk()
		cooldown = maxf(cooldown, 0.8)


func _to_stalk() -> void:
	state = State.STALK
	var r: Array = _ph(rest)
	cooldown = randf_range(r[0], r[1])


## Se acerca hasta tenerte a media distancia, siempre de cara y sin cambios bruscos.
func _walk(dir: Vector3, dist: float, tr: float, delta: float, k: float) -> void:
	var near := 9.0 if phase == 1 else 7.0
	var go := Vector3.ZERO
	if not _sees or dist > near:
		go = nav_dir(flat_dir_to_player(), delta)
		if GuardianSerpentino.own_map.is_valid() and _path_i >= _path.size():
			go = Vector3.ZERO      # ya está en el punto más cercano a ti al que puede llegar
	face(dir if _sees or go == Vector3.ZERO else go, tr)
	var sp: float = float(_ph(walk_speed)) * k
	velocity.x = go.x * sp
	velocity.z = go.z * sp


## Con el escudo encendido: en la fase 1 aguanta el sitio; en la 2 avanza y lanza misiles por
## encima; en la 3 se enciende poco rato y falla.
func _guard(dir: Vector3, dist: float, dy: float, tr: float, delta: float) -> void:
	_walk(dir, dist, tr * 0.7, delta, 0.45 if phase == 1 else 0.8)
	if phase == 3:
		model.shield_power = 0.35 + 0.5 * float(sin(anim_time * 37.0) * sin(anim_time * 13.0) > -0.3)
	if _guard_missiles > 0 and model.missiles_left > 0:
		_fire_t -= delta
		if _fire_t <= 0.0:
			_fire_t = 0.7
			_guard_missiles -= 1
			_plan_missiles(1)
			_launch(_shots.pop_front())
	if timer <= 0.0 and _guard_missiles <= 0 or dist < 4.0 and absf(dy) < 3.0 and timer < float(_ph(guard_time)) - 1.0:
		_drop_shield()
		_guard_missiles = 0
		state = State.STALK
		cooldown = 0.45       # se ve cómo baja el escudo antes de que dispare


# ------------------------------------------------------------------ decisiones

## Elige según la distancia, la altura, lo que ve y el estado de sus armas.
func _decide(dist: float, dy: float, dir: Vector3) -> void:
	if force_attack == "ninguno":
		cooldown = 0.5
		return
	if force_attack != "":
		_begin(force_attack)
		return
	var close := dist < pis_range - 0.5 and absf(dy) < 2.0
	if rad_to_deg(_fwd().angle_to(dir)) > 40.0:
		# Le has ganado la espalda: se gira. Solo te frena si estás pegado a él.
		if close and last_attack != "pisoton":
			_begin("pisoton")
		else:
			cooldown = 0.15
		return
	if model.missiles_left == 0:
		_start_reload()
		return
	if shield_ready <= 0.0 and dist > 5.0 and _sees and (_pressure > 120.0 or randf() < 0.45) and not _wall_ahead(_fwd()):
		_start_guard()
		return
	var opts: Array[String] = []
	if not _sees:
		# Detrás de una cobertura: los misiles te hacen salir.
		if time_since_seen > 0.8:
			opts.append("misiles")
	elif close:
		opts.append_array(["pisoton", "pisoton", "barrido"])
	elif dy > 2.5:
		opts.append_array(["rafaga", "misiles"])          # en alto el barrido no te llega
	elif dist < bar_reach - 3.0:
		opts.append_array(["rafaga", "barrido", "barrido", "misiles"])
	elif dist < raf_range:
		opts.append_array(["rafaga", "misiles", "misiles"])
	# No repite el último ataque; el penúltimo, solo si no hay otra cosa.
	opts = opts.filter(func(o: String) -> bool: return o != last_attack)
	var fresh := opts.filter(func(o: String) -> bool: return o != prev_attack)
	if not fresh.is_empty():
		opts = fresh
	if opts.is_empty():
		cooldown = 0.3
		return
	var pick := opts[randi() % opts.size()]
	if phase > 1 and randf() < (0.6 if phase == 2 else 0.8):
		# Combinaciones: los misiles te mueven y la minigun te corta la salida, o al revés.
		combos += 1
		_queue.assign({"misiles": ["barrido"] if dist < bar_reach - 3.0 and dy < 2.5 and last_attack != "barrido" else ["rafaga"],
			"rafaga": ["misiles"], "barrido": ["misiles"], "pisoton": ["barrido"]}[pick])
	_begin(pick)


func _begin(kind: String) -> void:
	prev_attack = last_attack
	last_attack = kind
	attacks_started += 1
	used[kind] = int(used.get(kind, 0)) + 1
	_drop_shield()
	match kind:
		"rafaga":
			state = State.RAF_WIND
			timer = raf_wind
			Sfx.play("minigun_spin", 0.9, 0.0)
		"barrido":
			state = State.BAR_WIND
			timer = bar_wind
			_floor_y = global_position.y
			_from_side = 1.0 if randf() < 0.5 else -1.0
			Sfx.play("minigun_spin", 0.65, 0.0)
			Sfx.play("slam_warn", 1.2, -3.0)
		"misiles":
			if model.missiles_left == 0:
				_start_reload()
				return
			state = State.MIS_WIND
			timer = mis_wind
			Sfx.play("reload", 0.45, 2.0)
			Sfx.play("warn", 0.7, 2.0)
		"pisoton":
			state = State.PIS_WIND
			timer = pis_wind
			Sfx.play("slam_warn", 0.8, 0.0)


func _start_guard() -> void:
	_raise_shield()
	state = State.GUARD
	timer = _ph(guard_time)
	_fire_t = 0.8
	_guard_missiles = mini(2, model.missiles_left) if phase == 2 else 0


func _start_reload() -> void:
	reloads += 1
	_queue.clear()
	_drop_shield()
	state = State.RELOAD
	timer = reload_time
	Sfx.play("empty", 0.5, 2.0)


## Fin de un ataque: descanso corto y, si queda, el siguiente de la combinación.
func _end_attack(t: float) -> void:
	_clear_warnings()
	model.set_heat(minf(heat, 1.0) if phase == 3 else 0.0)
	if phase == 3 and heat >= 1.0:
		overheats += 1
		_queue.clear()
		state = State.OVERHEAT
		timer = overheat_time
		Sfx.play("overheat", 0.6, 3.0)
		return
	state = State.RECOVER
	timer = t


func _next() -> void:
	if not _queue.is_empty() and force_attack == "":
		_begin(_queue.pop_front())
	else:
		_to_stalk()


func _clear_warnings() -> void:
	_fan.visible = false
	_stomp_ring.visible = false
	_laser.visible = false


# ------------------------------------------------------------------ minigun

func _spin_up(k: float) -> void:
	model.spin = maxf(model.spin, 4.0 * clampf(k, 0.0, 1.0))
	model.set_heat(clampf(k, 0.0, 1.0) * 0.6 + minf(heat, 1.0) * 0.4)


## Gira la mano (y con ella el arma) hacia un punto, sin pasarse de lo que da el brazo.
func _point_gun(at: Vector3, delta: float) -> void:
	var d := global_basis.inverse() * (at - model.gun.global_position)
	var lim := deg_to_rad(bar_arc * 0.5 + 5.0)
	var goal := Vector2(clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.7), clampf(atan2(-d.x, -d.z), -lim, lim))
	model.aim = model.aim.lerp(goal, minf(delta * 14.0, 1.0))


func _gun_dir() -> Vector3:
	return -model.muzzle.global_basis.z.normalized()


func _gun_line() -> Vector3:
	var from := model.muzzle.global_position
	var to := from + _gun_dir() * raf_range
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD))
	return to if hit.is_empty() else hit["position"]


## Bala hacia `at`. Sale por donde mira el cañón: fuera de su alcance de giro no puede darte.
func _shoot(at: Vector3, dmg: float, spread: float) -> void:
	bullets += 1
	model.recoil = 0.05
	Sfx.play("minigun", randf_range(0.7, 0.85), -6.0)
	if EnemyProjectiles.instance == null:
		return
	var from := model.muzzle.global_position
	var d := (at - from).normalized()
	var g := _gun_dir()
	if g.angle_to(d) > 0.3:
		d = g
	d = d.rotated(Vector3.UP, deg_to_rad(randf_range(-spread, spread)))
	d.y += deg_to_rad(randf_range(-spread, spread)) * 0.4
	EnemyProjectiles.instance.spawn(from, d.normalized() * raf_speed, dmg, "minigun")
	if Fx.instance and bullets % 2 == 0:
		Fx.instance.spark(from, Color(1, 0.7, 0.25), 1.6)


## Punto del suelo al que apunta el barrido, a la distancia a la que estás.
func _sweep_point(dist: float) -> Vector3:
	var a := deg_to_rad(bar_arc * 0.5) * _swing
	# La altura es la del suelo que pisas: si saltas, no te sigue.
	if player.is_on_floor():
		_floor_y = player.global_position.y
	var y := clampf(_floor_y, global_position.y - 1.5, global_position.y + 1.5)
	var p := global_position + _fwd().rotated(Vector3.UP, a) * clampf(dist, 5.0, bar_reach)
	return Vector3(p.x, y + bar_height, p.z)


func _sweep(delta: float, dist: float) -> void:
	_spin_up(1.0)
	var total := bar_time * (2.0 if phase == 3 else 1.0)
	var t := (total - timer) / bar_time           # 0-1 la ida, 1-2 la vuelta
	_swing = _from_side * (t * 2.0 - 1.0 if t <= 1.0 else 3.0 - t * 2.0)
	var at := _sweep_point(dist)
	_point_gun(at, delta * 3.0)
	_acc += delta * bar_rate
	while _acc >= 1.0:
		_acc -= 1.0
		_shoot(at, bar_damage, 0.0)
	if timer <= 0.0:
		if phase == 3:
			heat += heat_bar
		_end_attack(0.7)


# ------------------------------------------------------------------ misiles

## Reparte los círculos: el primero donde estás; los demás alrededor, con hueco entre ellos.
## Los cinco de la fase 3 caen como el 5 de un dado.
func _plan_missiles(n: int) -> void:
	_shots.clear()
	var c := player.global_position if _sees else last_seen_pos
	var v := Vector3(player.velocity.x, 0, player.velocity.z)
	var turn := randf() * TAU
	if n == 5:
		for q in GrandullonModel.MISSILE_AT:
			_shots.append(c + Vector3(signf(q.x), 0, signf(q.y)).rotated(Vector3.UP, turn) * mis_spread * 0.75)
		return
	_shots.append(c + v.limit_length(6.0) * 0.35)
	for i in range(1, n):
		_shots.append(c + Vector3(mis_spread, 0, 0).rotated(Vector3.UP, turn + PI * i))


func _launch(target: Vector3) -> void:
	var from: Variant = model.launch()
	if from == null:
		return
	# el suelo de verdad bajo el objetivo
	var up := target + Vector3(0, 1.5, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(up, up - Vector3(0, 40, 0), WeaponController.LAYER_WORLD))
	if not hit.is_empty():
		target = hit["position"]
	for m: Dictionary in _missiles:
		if m["on"]:
			continue
		var xf: Transform3D = from
		m["on"] = true
		m["t"] = mis_flight
		m["to"] = target
		m["v"] = (target - xf.origin) / mis_flight + Vector3(0, 12.0 * mis_flight * 0.5, 0)
		(m["node"] as Node3D).global_transform = xf
		(m["node"] as Node3D).visible = true
		(m["trail"] as CPUParticles3D).emitting = true
		(m["ring"] as Node3D).global_position = target + Vector3(0, 0.07, 0)
		(m["ring"] as Node3D).visible = true
		break
	Sfx.play("missile", 0.9, 0.0)
	if Fx.instance:
		Fx.instance.burst((from as Transform3D).origin, Color(1, 0.6, 0.2), 5, 5.0)


func _fly(delta: float) -> void:
	if _boom_t > 0.0:
		_boom_t -= delta
		_boom.scale = Vector3.ONE * lerpf(mis_radius, 0.6, clampf(_boom_t / 0.18, 0.0, 1.0))
		_boom.visible = _boom_t > 0.0
	for m: Dictionary in _missiles:
		if not m["on"]:
			continue
		var n: Node3D = m["node"]
		var p := n.global_position
		var v: Vector3 = m["v"]
		var np := p + v * delta - Vector3(0, 6.0 * delta * delta, 0)
		m["v"] = v - Vector3(0, 12.0 * delta, 0)
		m["t"] = float(m["t"]) - delta
		n.global_transform = Transform3D(Basis.looking_at(v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT).scaled(Vector3.ONE * model_scale), np)
		var k := clampf(float(m["t"]) / mis_flight, 0.0, 1.0)
		# el anillo late más deprisa cuanto menos falta
		(m["ring"] as Node3D).scale = Vector3(1, 0.05, 1) * (1.0 - 0.08 * absf(sin((1.0 - k) * (1.0 - k) * 22.0)))
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, np, WeaponController.LAYER_WORLD))
		if not hit.is_empty() or float(m["t"]) <= 0.0:
			_explode(m, hit["position"] if not hit.is_empty() else np)


func _explode(m: Dictionary, at: Vector3) -> void:
	_stow(m)
	Sfx.play("big_boom", 1.15, -5.0)
	_boom.global_position = at
	_boom.visible = true
	_boom_t = 0.18
	if Fx.instance:
		Fx.instance.burst(at + Vector3(0, 0.3, 0), Color(1, 0.45, 0.1), 9, 9.0)
		Fx.instance.burst(at + Vector3(0, 0.3, 0), Color(0.25, 0.25, 0.27), 5, 6.0)
	var c := player.global_position + Vector3(0, 0.9, 0)
	var d := Vector2(c.x - at.x, c.z - at.z).length()
	if d > mis_radius + 0.2 or absf(c.y - at.y) > 2.6:
		return
	# Una pared en medio protege de la explosión.
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.4, 0), c, WeaponController.LAYER_WORLD)
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		_hit_player("misiles", mis_damage * lerpf(1.0, 0.6, clampf(d / mis_radius, 0.0, 1.0)), at)


func _stow(m: Dictionary) -> void:
	m["on"] = false
	(m["node"] as Node3D).visible = false
	(m["trail"] as CPUParticles3D).emitting = false
	(m["ring"] as Node3D).visible = false


func missiles_flying() -> int:
	return _missiles.filter(func(m: Dictionary) -> bool: return m["on"]).size()


func _hit_player(kind: String, dmg: float, from: Vector3) -> void:
	hits_by[kind] = int(hits_by.get(kind, 0)) + 1
	player.take_damage(dmg, from)
	player.add_shake(0.15)


# ------------------------------------------------------------------ pisotón

func _stomp(dist: float, dy: float) -> void:
	_stomp_ring.visible = false
	state = State.PISOTON
	timer = 0.5
	Sfx.play("stomp", 0.9, 2.0)
	player.add_shake(0.25)
	if Fx.instance:
		for k in 8:
			var a := TAU * k / 8.0
			Fx.instance.burst(global_position + Vector3(sin(a), 0.05, cos(a)) * pis_range * 0.8, Color(0.7, 0.65, 0.55), 2, 5.0)
	if dist < pis_range and player.is_on_floor() and absf(dy) < 1.2:
		_hit_player("pisoton", pis_damage, global_position)


# ------------------------------------------------------------------ fases

func _start_phase() -> void:
	phase += 1
	_clear_warnings()
	_drop_shield()
	_queue.clear()
	_shots.clear()
	_guard_missiles = 0
	heat = 0.0
	model.set_heat(0.0)
	shield_ready = 1.5
	state = State.PHASE
	timer = float(phase_time[phase - 2])
	phase_flash = 2.5
	Sfx.play("jugg_roar", 0.7, 3.0)
	Sfx.play("sever_metal", 0.6, 3.0)
	player.add_shake(0.4)
	# Pierde blindaje y quedan los cables al aire: la hombrera izquierda y, al final, el pecho y
	# el antebrazo derecho.
	for i: int in ([2] if phase == 2 else [0, 1]):
		var side := global_basis.x * (-1.0 if i == 2 else 1.0)
		var at := model.break_plate(i, side * 4.0 + _fwd() * 3.0 + Vector3(0, 7.0, 0))
		if Fx.instance:
			Fx.instance.burst(at, Color(1, 0.7, 0.25), 12, 8.0)
			Fx.instance.burst(at, GrandullonModel.HOLO, 6, 6.0)


func _phase_step() -> void:
	var k := clampf(1.0 - timer / float(phase_time[phase - 2]), 0.0, 1.0)
	model.spin = 3.0 * k
	set_glow(model.eyes, GrandullonModel.EYE_GLOW * lerpf(1.3, [1.3, 2.0, 3.2][phase - 1], k))
	if timer <= 0.0:
		_to_stalk()
		cooldown = 0.6


## Chispas eléctricas en los cables que han quedado al aire.
func _damage_sparks(delta: float) -> void:
	if phase == 1:
		return
	_spark_t -= delta
	if _spark_t > 0.0:
		return
	_spark_t = randf_range(0.35, 0.9) / (phase - 1)
	var open := model.cables.filter(func(n: Node3D) -> bool: return n.visible)
	if not open.is_empty():
		_zap((open[randi() % open.size()] as Node3D).global_position)


func _zap(at: Vector3) -> void:
	if Fx.instance:
		Fx.instance.spark(at + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0), Color(0.6, 0.9, 1.0), 1.2)
		Fx.instance.burst(at, Color(1, 0.8, 0.35), 2, 4.0)


# ------------------------------------------------------------------ animación y muerte

func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / 2.5, 0.0, 1.0)
	model.walk = move_toward(model.walk, k, delta * 4.0)
	var before := model.stride
	model.stride += delta * (2.2 + spd * 0.75) * model.walk
	if k > 0.5 and floorf(before / PI) != floorf(model.stride / PI):
		Sfx.play("stomp", 1.5, -13.0)
	model.pose = _pose_name()
	model.update(delta)


func _pose_name() -> String:
	match state:
		State.INTRO:
			return "calma" if timer > 1.6 else "rugido"
		State.GUARD:
			return "escudo_misiles" if _guard_missiles > 0 else "escudo"
		State.RAF_WIND, State.RAFAGA:
			return "apuntar"
		State.BAR_WIND, State.BARRIDO:
			return "barrido"
		State.MIS_WIND, State.MISILES:
			return "misiles"
		State.PIS_WIND:
			return "pisoton"
		State.RELOAD:
			return "rodillas"
		State.OVERHEAT:
			return "recalentada"
		State.STUNNED:
			return "aturdido"
		State.PHASE:
			return "rugido"
	return "calma"


func _on_death() -> void:
	_clear_warnings()
	model.set_shield(false)
	shield_shape.disabled = true
	for m: Dictionary in _missiles:
		if m["on"]:
			_stow(m)
	model.pose = "rodillas"
	model.aim = Vector2.ZERO
	model.stomp = 0.0
	model.walk = 0.0
	Sfx.play("titan_wake", 0.45, 3.0)


## Cae de rodillas entre descargas, se le apagan las luces y se desploma hacia delante.
func _death_anim(k: float) -> void:
	var delta := get_physics_process_delta_time()
	model.spin = 4.0 * maxf(1.0 - k * 2.0, 0.0)
	model.jerk = maxf(model.jerk, 0.6 * absf(sin(k * 40.0)) * (1.0 - k))
	model.update(delta * 0.5)
	visual.position = Vector3.ZERO
	visual.rotation.x = -1.15 * ease(clampf((k - 0.6) / 0.22, 0.0, 1.0), 2.0)
	var flick := float(sin(k * 90.0) > -0.2) if k < 0.7 else 0.0
	for m: StandardMaterial3D in _mats:
		m.emission = (_glow[m] as Color) * (flick if m != model._body else 1.0)
	if randf() < delta * 14.0 * (1.0 - k * 0.6):
		var at := global_position + Vector3(randf_range(-1.2, 1.2), randf_range(0.6, 4.0) * (1.0 - k * 0.6), randf_range(-1.0, 1.0))
		_zap(at)
		if randf() < 0.25:
			Sfx.play("explosion", 1.5, -8.0)


func _finish_death() -> void:
	if Fx.instance:
		for i in 5:
			var at := global_position + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-3.0, 0.5))
			Fx.instance.burst(at, [Color(1, 0.5, 0.15), Color(0.3, 0.33, 0.36), GrandullonModel.HOLO][i % 3], 9, 9.0)
	Sfx.play("big_boom", 0.8, 0.0)
	super._finish_death()


# ------------------------------------------------------------------ caminos

## Usa el mapa de caminos de los jefes grandes (GuardianSerpentino.bake_nav), si el nivel lo tiene.
func _nav_point(goal: Vector3) -> Vector3:
	var map := GuardianSerpentino.own_map
	if not map.is_valid():
		return super(goal)
	_path_timer -= get_physics_process_delta_time()
	if _path_timer <= 0.0 or goal.distance_to(_path_goal) > 2.5:
		_path_timer = 0.35 + randf() * 0.2
		_path_goal = goal
		var from := NavigationServer3D.map_get_closest_point(map, global_position)
		var to := NavigationServer3D.map_get_closest_point(map, goal)
		if _goal_point != Vector3.INF and _goal_point.distance_to(goal) < to.distance_to(goal) + 1.0:
			to = _goal_point
		_goal_point = to
		_path = NavigationServer3D.map_get_path(map, from, to, true)
		_path_i = 0 if Vector2(from.x - global_position.x, from.z - global_position.z).length() > 0.3 else 1
	while _path_i < _path.size():
		var wp := _path[_path_i]
		if Vector2(wp.x - global_position.x, wp.z - global_position.z).length() > (0.3 if _path_i == 0 else 0.7):
			return wp
		_path_i += 1
	return Vector3.INF


func nav_dir(want: Vector3, delta: float) -> Vector3:
	if GuardianSerpentino.own_map.is_valid() and stuck_time < 0.6 and _detour_time <= 0.0:
		return want
	return super(want, delta)
