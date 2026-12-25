class_name Grandullon
extends Enemy
## JEFE: el Grandullón, robot pesado con una minigun en la mano derecha, un lanzamisiles de
## cinco misiles en la parte izquierda de la espalda y un escudo holográfico en la mano izquierda.
## El modelo y sus poses están en grandullon_model.gd; aquí, la IA, los ataques y las fases.
##
## Ataques (todos avisan antes y se pueden esquivar):
##   rafaga   los cañones arrancan y un láser marca adónde apunta. Tres tandas cortas; cada una
##            apunta a donde estarás si sigues igual, así que se esquiva cambiando de rumbo.
##   barrido  abanico en el suelo; barre de lado a lado. Rojo y pegado al suelo = pasada baja, se
##            salta. Ámbar y a la altura del pecho = pasada alta, se pasa deslizándose. Fase 1:
##            baja; fase 2: baja y alta; fase 3: baja, alta y baja.
##   misiles  se abre el lanzador y cada misil marca un círculo donde va a caer: hacia donde
##            corres. No persiguen.
##   pisoton  si te pegas a él: anillo rojo y golpe. Se salta o se sale del anillo.
##   cortina  (fases 2 y 3) una línea de fuego fija te corta el paso mientras caen misiles en tu
##            lado. Dispara a golpes: se cruza en las pausas.
##   empujon  (fase 2) avanza cubierto y, si te quedas cerca, embiste con el escudo. Se rodea.
##   cerco    (fase 3) cinco misiles a tu alrededor con una sola salida y luego un barrido que
##            empieza por el lado contrario a ella.
##   descarga (fase 3) carga el escudo y suelta una onda por el suelo. Se salta, se espera tras una
##            cobertura o se evita rompiendo el escudo.
## Escudo: bloquea lo que impacta contra él y aguanta un daño; si se rompe, el jefe queda
## aturdido. Nunca dispara la minigun con el escudo encendido.
## Los misiles se reponen solos, uno a uno, mientras sigue peleando.
## Fases: 1 Contención (un arma cada vez), 2 Asedio (combina dos armas y avanza con el escudo),
## 3 Sobrecarga (cerco, barrido triple y descarga; la minigun se recalienta y queda vendido).

## Empieza el combate de verdad (acabada la presentación, si la hay).
signal fight_started

enum State { INTRO, STALK, GUARD, RAF_WIND, RAFAGA, BAR_WIND, BARRIDO, MIS_WIND, MISILES, PIS_WIND, PISOTON,
	CORT_WIND, CORTINA, EMP_WIND, EMPUJON, DESC_WIND,
	OVERHEAT, STUNNED, RECOVER, PHASE }

## El jefe que está en pie ahora (lo usa la barra de vida del HUD).
static var current: Grandullon
## Las pruebas automáticas se saltan la presentación.
static var default_skip_intro := false
## Trono del nivel: ver GrandullonIntro. Vacío = aparece de pie, con su presentación corta.
static var stage := {}
## Fuera de la campaña la presentación se ve una vez cada vez que se entra en el nivel.
static var intro_seen_here := false

# ------------------------------------------------------------------ valores ajustables
## Donde hay tres valores son los de [fase 1, fase 2, fase 3].
var health_value := 6500.0            # Guardián 5600
var phase_at := [0.65, 0.3]           # vida a la que empiezan las fases 2 y 3
var model_scale := 2.05               # unos 4,8 m de alto
var walk_speed := [3.4, 3.8, 4.2]
var turn_rate := [1.7, 1.9, 2.1]      # radianes por segundo
var rest := [[0.8, 1.2], [0.6, 0.95], [0.45, 0.75]]
var intro_time := 3.0
var phase_time := [1.8, 2.4]
var crit_mult := 1.6                  # la calavera es su punto débil
var immobilize_factor := 0.3
# Minigun
var raf_wind := 0.9
var raf_tandas := 3
var raf_time := 0.42                  # lo que dura una tanda
var raf_gap := 0.3                    # entre tandas: el láser enseña el siguiente punto
var raf_rate := 14.0                  # balas por segundo
var raf_damage := 3.0
var raf_speed := 68.0
var raf_track := 5.0                  # m/s a los que la puntería corrige durante una tanda
var raf_lead := 1.0                   # cuánto se adelanta a tu carrera (1 = del todo)
var raf_react := 0.3                  # segundos que tarda en notar que has cambiado de rumbo
var raf_range := 45.0
var bar_wind := 1.0
var bar_arc := 100.0                  # grados
var bar_time := [1.35, 1.3, 1.15]      # una pasada
var bar_gap := 0.45                   # entre pasadas: el abanico enseña si la siguiente es baja o alta
var bar_passes := [[false], [false, true], [false, true, false]]      # true = alta
var bar_rate := 30.0
var bar_damage := 9.0
var bar_height := 0.45                # a qué altura del suelo pasa donde estás
var bar_high := 1.4                   # la pasada alta: deslizándote (0,9 m) no te da
var bar_reach := 20.0
var heat_raf := 0.5                   # solo se recalienta en la fase 3 (al llegar a 1)
var heat_bar := 1.0
var heat_cort := 0.5
var overheat_time := 3.0
# Misiles
var mis_wind := 0.8
var mis_count := [1, 2, 3]
var mis_gap := [0.4, 0.38, 0.26]
var mis_flight := 1.3                 # segundos en el aire (el círculo rojo se ve todo ese rato)
var mis_radius := 2.7
var mis_damage := 22.0
var mis_spread := 5.6                 # separación entre círculos: siempre hay sitio entre ellos
var mis_reload := [3.2, 2.6, 2.0]      # segundos en reponer cada misil, sin dejar de pelear
var mis_least := [1, 2, 3]            # con menos no empieza el ataque: usa otra arma
var mis_lead := 1.0                  # cuánto se adelanta el misil a tu carrera (1 = del todo)
# Cortina
var cort_wind := 1.0
var cort_time := 3.4
var cort_on := 0.55                   # dispara a golpes: esto disparando...
var cort_off := 0.45                  # ...y esto callada, para cruzar
var cort_rate := 20.0
var cort_damage := 5.0
var cort_offset := 3.5                # a cuántos metros de ti pone la línea
var cort_length := 26.0
var cort_missiles := 3
# Empujón de escudo
var emp_wind := 0.65
var emp_range := 6.0                  # a esta distancia deja de avanzar y embiste
var emp_speed := 15.0
var emp_time := 0.45
var emp_width := 3.0
var emp_damage := 20.0
# Cerco
var cerco_radius := 5.2
var cerco_gap := 0.12
# Descarga
var desc_wind := 2.2
var desc_speed := 14.0
var desc_range := 26.0
var desc_height := 0.6                # con los pies por encima, la onda no te toca
var desc_damage := 20.0
# Pisotón
var pis_wind := 0.85
var pis_range := 6.5
var pis_damage := 22.0
# Escudo
var shield_max := [520.0, 520.0, 300.0]
var guard_time := [1.8, 3.6, 1.1]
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
var _tanda := 0
var _gap := 0.0
var _run := Vector3.ZERO              # tu velocidad, tal como la percibe (con retraso)
var _reload_t := 0.0
var _curve := 0.0                     # rad/s a los que gira tu carrera, también con retraso
var _lock_v := Vector3.ZERO           # el rumbo que supone que llevas durante una tanda
var _passes: Array = []               # pasadas del barrido que faltan (true = alta)
var _high := false
var _shot_gap := 0.3
var _pulse := 0.0
var _emp_hit := false
var _cerco := false                   # el barrido que viene es el del cerco
var _exit := Vector3.ZERO             # hacia dónde está la salida del cerco
var _wave_r := -1.0                   # radio de la onda; -1 = no hay
var _wave_hit := false
var _wave_at := Vector3.ZERO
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
var _staged := false
var intro: GrandullonIntro
var _goal_point := Vector3.INF
var _fan: MeshInstance3D
var _fan_high: MeshInstance3D
var _strip: MeshInstance3D
var _wave: MeshInstance3D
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
	_fan_high = _flat(_fan.mesh)
	_fan_high.material_override = _tinted(Color(1.0, 0.75, 0.1, 0.4))
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	_strip = _flat(pm)
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = desc_height
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 40
	cm.rings = 0
	_wave = _flat(cm)
	_wave.material_override = _tinted(Color(GrandullonModel.HOLO, 0.65))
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


## El material de aviso, que comparten todos los enemigos, en otro color.
func _tinted(c: Color) -> StandardMaterial3D:
	var m := _warn_material().duplicate() as StandardMaterial3D
	m.albedo_color = c
	return m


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
	return state in [State.STUNNED, State.OVERHEAT]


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
	_cerco = false
	state = State.STUNNED
	timer = stun_time
	Sfx.play("mana_break", 0.6, 3.0)
	player.add_shake(0.2)
	if Fx.instance:
		Fx.instance.burst(model.shield.global_position, GrandullonModel.HOLO, 22, 10.0)


func _raise_shield() -> void:
	shield_hp = _ph(shield_max)
	model.shield_power = 1.0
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
	if not _staged:
		_staged = true
		_take_place()
	if intro != null:
		intro.advance(delta)
		if intro.step == GrandullonIntro.Step.DONE:
			intro = null
			_start_fight()
		return
	var to_p := player.global_position - global_position
	var dist := Vector2(to_p.x, to_p.z).length()
	var dir := Vector3(to_p.x, 0, to_p.z).normalized() if dist > 0.05 else _fwd()
	var tr: float = float(_ph(turn_rate)) * delta
	velocity.x = 0.0
	velocity.z = 0.0
	model.spin = move_toward(model.spin, 0.0, delta * 3.0)
	_watch(delta)
	_auto_reload(delta)
	accel = 120.0 if state == State.EMPUJON else 18.0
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
			_aim = _lead_point() if _sees else last_seen_pos + Vector3(0, 1, 0)
			_point_gun(_aim, delta)
			set_laser(_laser, model.muzzle.global_position, _gun_line(), 0.05)
			if timer <= 0.0:
				_laser.visible = false
				state = State.RAFAGA
				_tanda = raf_tandas
				timer = raf_time
				_gap = 0.0
				_acc = 0.0
				_lock_v = _run
		State.RAFAGA:
			face(dir, tr * 0.8)
			_spin_up(1.0)
			_burst(delta)
		State.BAR_WIND:
			# Al final del aviso ya no gira: el abanico marca justo lo que va a barrer.
			if timer > 0.35:
				face(dir, tr * 1.4)
			_spin_up(1.0 - timer / bar_wind)
			_swing = -_from_side
			_point_gun(_sweep_point(dist), delta)
			_show_fan()
			if timer <= 0.0:
				state = State.BARRIDO
				timer = _ph(bar_time)
				_acc = 0.0
		State.BARRIDO:
			_sweep(delta, dist)
		State.CORT_WIND:
			if timer > 0.4:
				face(dir, tr)
			_spin_up(1.0 - timer / cort_wind)
			_point_gun(_aim, delta)
			_show_strip(_aim - global_position, cort_length, 0.6)
			if timer <= 0.0:
				state = State.CORTINA
				timer = cort_time
				_acc = 0.0
				_pulse = 0.0
				_to_fire = mini(cort_missiles, model.missiles_left)
				_fire_t = 0.35
		State.CORTINA:
			_curtain(delta)
		State.EMP_WIND:
			if timer > 0.25:
				face(dir, tr * 1.6)
			model.shield_power = 1.0 + 0.8 * absf(sin(anim_time * 18.0))
			_show_strip(_fwd(), emp_speed * emp_time + 3.3, emp_width)
			if timer <= 0.0:
				state = State.EMPUJON
				timer = emp_time
				_emp_hit = false
				Sfx.play("stomp", 0.8, 2.0)
		State.EMPUJON:
			_bash()
		State.DESC_WIND:
			face(dir, tr * 0.6)
			var c := 1.0 - timer / desc_wind
			model.shield_power = 0.5 + 1.3 * c + 0.3 * sin(anim_time * (10.0 + 25.0 * c))
			# La onda se va encogiendo alrededor de él hasta que sale disparada.
			var w := lerpf(4.5, 1.5, c)
			_wave.visible = true
			_wave.global_transform = Transform3D(Basis.from_scale(Vector3(w, 0.4, w)), global_position + Vector3(0, desc_height * 0.2 + 0.05, 0))
			if timer <= 0.0:
				_discharge()
		State.MIS_WIND:
			face(dir, tr)
			if timer <= 0.0:
				state = State.MISILES
				if last_attack == "cerco":
					_plan_ring()
					_shot_gap = cerco_gap
				else:
					_plan_missiles(mini(int(_ph(mis_count)), model.missiles_left))
					_shot_gap = _ph(mis_gap)
				_fire_t = 0.0
		State.MISILES:
			face(dir, tr * 0.5)
			_fire_t -= delta
			if _fire_t <= 0.0:
				if _shots.is_empty():
					_end_attack(0.45)
				else:
					_fire_t = _shot_gap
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
	if state not in [State.RAF_WIND, State.RAFAGA, State.BAR_WIND, State.BARRIDO, State.CORT_WIND, State.CORTINA]:
		model.aim = model.aim.lerp(Vector2.ZERO, minf(delta * 5.0, 1.0))
	if state != State.PIS_WIND:
		model.stomp = move_toward(model.stomp, 0.0, delta * 8.0)
	_damage_sparks(delta)
	_animate(delta)


## Las explosiones y los misiles en el aire siguen aunque lo aturdan o muera.
func _physics_process(delta: float) -> void:
	super(delta)
	_fly(delta)
	_move_wave(delta)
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
		_start_fight()


## Si el nivel tiene trono, ocupa su sitio: sentado la primera vez y, en los demás intentos, de pie
## fuera del trono y listo.
func _take_place() -> void:
	if stage.is_empty():
		return
	if is_instance_valid(stage.get("sleeper")):
		(stage["sleeper"] as Node).free()
	if skip_intro or intro_seen():
		global_position = stage["stand"]
		rotation.y = stage["yaw"]
		skip_intro = true
	else:
		_presented = true
		intro = GrandullonIntro.new(self, stage)


func _start_fight() -> void:
	_to_stalk()
	cooldown = maxf(cooldown, 0.8)
	_record_start()
	fight_started.emit()


## Mientras dura la presentación no hay barra de vida ni combate.
func presenting() -> bool:
	return state == State.INTRO and not stage.is_empty()


# ------------------------------------------------------------------ registro del enfrentamiento

static func intro_seen() -> bool:
	if WeaponRegistry.in_campaign():
		return bool((Settings.get_value("boss_fights") as Dictionary).get("grandullon", {}).get("intro", false))
	return intro_seen_here


## En la campaña guarda que ya se ha visto la presentación y cuenta el intento.
func _record_start() -> void:
	intro_seen_here = true
	if not WeaponRegistry.in_campaign():
		return
	var all: Dictionary = (Settings.get_value("boss_fights") as Dictionary).duplicate(true)
	var mine: Dictionary = all.get("grandullon", {})
	mine["intro"] = true
	mine["attempts"] = int(mine.get("attempts", 0)) + 1
	all["grandullon"] = mine
	Settings.set_value("boss_fights", all)
	Settings.save_settings()


## Solo al quedarse sin vida. No entrega nada: su recompensa sigue pendiente (RewardConfig).
func _record_defeat() -> void:
	if WeaponRegistry.in_campaign():
		Settings.set_value("grandullon_defeated", true)
		Settings.save_settings()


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


## Con el escudo encendido: en la fase 1 aguanta el sitio; en la 2 avanza deprisa, lanza misiles por
## encima y, si te quedas cerca, embiste. (En la 3 el escudo solo se usa para la descarga.)
func _guard(dir: Vector3, dist: float, dy: float, tr: float, delta: float) -> void:
	_walk(dir, dist, tr * 0.7, delta, 0.45 if phase == 1 else 1.3)
	if phase == 2 and dist < emp_range + 1.5 and absf(dy) < 2.0 and _sees and timer < float(_ph(guard_time)) - 0.6 \
			and _fwd().angle_to(dir) < 0.5 and force_attack != "ninguno":
		_guard_missiles = 0
		_begin("empujon")
		return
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
	if shield_ready <= 0.0 and _sees and _wants_shield() and (phase == 3 or dist > 5.0 and not _wall_ahead(_fwd())):
		if phase < 3:
			_start_guard()
		elif last_attack != "descarga":
			_begin("descarga")
		if state != State.STALK:
			return
	var opts: Array[String] = []
	if not _sees:
		# Detrás de una cobertura: los misiles te hacen salir y la ráfaga te espera a la salida.
		if time_since_seen > 0.8:
			opts.append_array(["misiles", "rafaga"])
	elif close:
		opts.append_array(["pisoton", "pisoton", "barrido"])
	elif dy > 2.5:
		opts.append_array(["rafaga", "misiles"])          # en alto el barrido no te llega
	elif dist < bar_reach - 3.0:
		opts.append_array(["rafaga", "barrido", "misiles"])
	elif dist < raf_range:
		opts.append_array(["rafaga", "misiles"])
	if _sees and not close and dy < 2.5 and dist < cort_length - 4.0:
		if phase > 1 and model.missiles_left >= 2:
			opts.append("cortina")
		if phase == 3 and model.missiles_left == 5:
			opts.append_array(["cerco", "cerco"])
	# No repite el último ataque; el penúltimo, solo si no hay otra cosa.
	if model.missiles_left < int(_ph(mis_least)):
		opts = opts.filter(func(o: String) -> bool: return o != "misiles")
	if opts.size() > 1:
		opts = opts.filter(func(o: String) -> bool: return o != last_attack)
	var fresh := opts.filter(func(o: String) -> bool: return o != prev_attack)
	if not fresh.is_empty():
		opts = fresh
	if opts.is_empty():
		cooldown = 0.3
		return
	var pick := opts[randi() % opts.size()]
	if phase == 2 and randf() < 0.45 and pick in ["misiles", "rafaga", "barrido"]:
		# Combinaciones: los misiles te mueven y la minigun te corta la salida, o al revés.
		combos += 1
		_queue.assign({"misiles": ["barrido"] if dist < bar_reach - 3.0 and dy < 2.5 and last_attack != "barrido" else ["rafaga"],
			"rafaga": ["misiles"], "barrido": ["misiles"]}[pick])
	elif phase == 3 and randf() < 0.5 and pick in ["misiles", "pisoton"]:
		combos += 1
		_queue.assign(["rafaga"] if last_attack != "rafaga" else ["barrido"])
	_begin(pick)


## El escudo es una defensa: lo pide el daño que recibe. Desde la fase 2 también lo usa para avanzar.
func _wants_shield() -> bool:
	return _pressure > 120.0 or phase > 1 and randf() < 0.3


func _begin(kind: String) -> void:
	prev_attack = last_attack
	last_attack = kind
	attacks_started += 1
	used[kind] = int(used.get(kind, 0)) + 1
	if kind != "empujon":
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
			_passes = (_ph(bar_passes) as Array).duplicate()
			if _cerco:
				# Empieza por el lado contrario a la salida.
				_cerco = false
				_from_side = -1.0 if _exit.dot(global_basis.x) > 0.0 else 1.0
				_passes = [false, true]
			_high = _passes.pop_front()
			Sfx.play("minigun_spin", 0.65, 0.0)
			Sfx.play("slam_warn", 1.2, -3.0)
		"misiles", "cerco":
			state = State.MIS_WIND
			timer = mis_wind
			if kind == "cerco":
				combos += 1
				_queue.assign(["barrido"])
			Sfx.play("reload", 0.45, 2.0)
			Sfx.play("warn", 0.7, 2.0)
		"pisoton":
			state = State.PIS_WIND
			timer = pis_wind
			Sfx.play("slam_warn", 0.8, 0.0)
		"cortina":
			state = State.CORT_WIND
			timer = cort_wind
			_plan_curtain()
			Sfx.play("minigun_spin", 0.75, 0.0)
			Sfx.play("warn", 0.9, 0.0)
		"empujon":
			if not shield_up():
				_raise_shield()
			state = State.EMP_WIND
			timer = emp_wind
			Sfx.play("slam_warn", 1.0, 0.0)
		"descarga":
			_raise_shield()
			state = State.DESC_WIND
			timer = desc_wind
			Sfx.play("volt_ready", 0.5, 3.0)
			Sfx.play("warn", 0.6, 2.0)


func _start_guard() -> void:
	_raise_shield()
	state = State.GUARD
	timer = _ph(guard_time)
	_fire_t = 0.8
	_guard_missiles = mini(2, model.missiles_left) if phase == 2 else 0


## Repone los misiles uno a uno haga lo que haga, menos mientras los está lanzando.
func _auto_reload(delta: float) -> void:
	if model.missiles_left >= 5 or state in [State.INTRO, State.PHASE, State.MIS_WIND, State.MISILES, State.CORTINA]:
		_reload_t = 0.0 if model.missiles_left >= 5 else _reload_t
		return
	_reload_t += delta
	if _reload_t >= float(_ph(mis_reload)):
		_reload_t = 0.0
		reloads += 1
		model.reload_one()
		Sfx.play("reload", 0.5, 0.0)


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
	if not _queue.is_empty() and force_attack in ["", "ninguno"]:
		var kind: String = _queue.pop_front()
		if kind == "misiles" and model.missiles_left < int(_ph(mis_least)):
			kind = "rafaga" if last_attack != "rafaga" else "barrido"
		_begin(kind)
	else:
		_to_stalk()


func _clear_warnings() -> void:
	_fan.visible = false
	_fan_high.visible = false
	_strip.visible = false
	_wave.visible = _wave_r >= 0.0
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


## Se fija en cómo corres: velocidad y giro, con un retraso (raf_react) que es lo que se aprovecha
## para engañarlo.
func _watch(delta: float) -> void:
	var k := 1.0 - exp(-delta / raf_react * 2.0)
	var v := Vector3(player.velocity.x, 0, player.velocity.z)
	var before := _run
	_run = _run.lerp(v, k)
	var w := 0.0
	if before.length() > 3.0 and _run.length() > 3.0:
		w = clampf(before.signed_angle_to(_run, Vector3.UP) / delta, -1.8, 1.8)
	_curve = lerpf(_curve, w, k)


## Dónde estarás dentro de `t` segundos si sigues corriendo igual (también en círculo).
func _predict(t: float) -> Vector3:
	var at := player.global_position
	var late := raf_react * 0.5         # lo que ya has girado desde lo que percibe
	for i in 4:
		at += _run.rotated(Vector3.UP, _curve * (late + t * (i + 0.5) / 4.0)) * t / 4.0
	return at


## Dónde estarás cuando lleguen las balas si sigues corriendo igual.
func _lead_point() -> Vector3:
	if not _sees:
		return last_seen_pos + Vector3(0, 1, 0)
	var at := player_target()
	return _predict(raf_lead * model.muzzle.global_position.distance_to(at) / raf_speed) + Vector3(0, 1, 0)


## Tandas cortas: en cada pausa el láser enseña el siguiente punto. Durante la tanda supone que
## sigues el rumbo que llevabas al empezar y apenas corrige: cambiando de dirección, falla.
func _burst(delta: float) -> void:
	if _gap > 0.0:
		_gap -= delta
		_aim = _lead_point()
		_point_gun(_aim, delta)
		set_laser(_laser, model.muzzle.global_position, _gun_line(), 0.05)
		timer = raf_time
		_lock_v = _run if _sees else Vector3.ZERO
		return
	_laser.visible = false
	_lock_v = _lock_v.rotated(Vector3.UP, _curve * delta)
	_aim = (_aim + _lock_v * delta).move_toward(_lead_point(), raf_track * delta)
	_point_gun(_aim, delta)
	_acc += delta * raf_rate
	while _acc >= 1.0:
		_acc -= 1.0
		_shoot(_aim, raf_damage, 1.2)
	if timer <= 0.0:
		_tanda -= 1
		_gap = raf_gap
		if _tanda <= 0:
			heat += heat_raf
			_end_attack(0.5)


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
	return Vector3(p.x, y + (bar_high if _high else bar_height), p.z)


func _show_fan() -> void:
	_fan.visible = not _high
	_fan_high.visible = _high
	var at := global_position + Vector3(0, bar_high if _high else 0.07, 0)
	(_fan_high if _high else _fan).global_transform = Transform3D(Basis.looking_at(_fwd()), at)


## Cada pasada vuelve por donde acabó la anterior. En la pausa se ve si la siguiente es baja o alta.
func _sweep(delta: float, dist: float) -> void:
	_spin_up(1.0)
	_show_fan()
	var time: float = _ph(bar_time)
	_swing = _from_side * clampf(1.0 - timer / time, 0.0, 1.0) * 2.0 - _from_side
	var at := _sweep_point(dist)
	_point_gun(at, delta * 3.0)
	if timer > time:
		return
	_acc += delta * bar_rate
	while _acc >= 1.0:
		_acc -= 1.0
		_shoot(at, bar_damage, 0.0)
	if timer > 0.0:
		return
	if _passes.is_empty():
		if phase == 3:
			heat += heat_bar
		_end_attack(0.7)
		return
	_high = _passes.pop_front()
	_from_side = -_from_side
	timer = time + bar_gap
	_acc = 0.0
	Sfx.play("slam_warn", 1.6 if _high else 1.2, -2.0)


# ------------------------------------------------------------------ cortina

func _show_strip(dir: Vector3, length: float, width: float) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	_strip.visible = true
	_strip.global_transform = Transform3D(Basis.looking_at(d) * Basis.from_scale(Vector3(width, 1, length)),
		global_position + d * length * 0.5 + Vector3(0, 0.08, 0))


## La línea pasa junto a ti, por el lado hacia el que corres.
func _plan_curtain() -> void:
	var to := player.global_position - global_position
	var side := Vector3(-to.z, 0, to.x).normalized()
	if _run.dot(side) < 0.0 or _run.length() < 1.0 and randf() < 0.5:
		side = -side
	_aim = player.global_position + side * cort_offset + Vector3(0, 0.7, 0)


func _curtain(delta: float) -> void:
	_spin_up(1.0)
	_point_gun(_aim, delta)
	_show_strip(_aim - global_position, cort_length, 0.6)
	_pulse = fmod(_pulse + delta, cort_on + cort_off)
	if _pulse < cort_on:
		_acc += delta * cort_rate
		while _acc >= 1.0:
			_acc -= 1.0
			# Una bala cruza a tu distancia y la siguiente sigue hasta el fondo.
			var far := _aim - global_position
			far = global_position + Vector3(far.x, 0, far.z).normalized() * cort_length + Vector3(0, 0.9, 0)
			_shoot(_aim if bullets % 2 == 0 else far, cort_damage, 0.0)
	_fire_t -= delta
	if _to_fire > 0 and _fire_t <= 0.0:
		_fire_t = 0.8
		_to_fire -= 1
		_launch(_lead_spot(0.35))
	if timer <= 0.0:
		if phase == 3:
			heat += heat_cort
		_end_attack(0.5)


# ------------------------------------------------------------------ empujón y descarga del escudo

func _bash() -> void:
	velocity.x = _fwd().x * emp_speed
	velocity.z = _fwd().z * emp_speed
	var p := to_local(player.global_position)
	if not _emp_hit and absf(p.x) < emp_width * 0.5 and p.z < 0.5 and p.z > -3.3 and absf(p.y) < 2.2:
		_emp_hit = true
		_hit_player("empujon", emp_damage, global_position)
	if timer <= 0.0:
		_drop_shield()
		_end_attack(0.8)


func _discharge() -> void:
	_drop_shield()
	_wave_at = global_position + Vector3(0, 0.05, 0)
	_wave_r = 1.5
	_wave_hit = false
	Sfx.play("big_boom", 0.7, 0.0)
	player.add_shake(0.25)
	if Fx.instance:
		Fx.instance.burst(_wave_at + Vector3(0, 0.6, 0), GrandullonModel.HOLO, 16, 10.0)
	_end_attack(1.0)


## La onda avanza por el suelo: te da si pasa por donde estás y tienes los pies en ella.
func _move_wave(delta: float) -> void:
	if _wave_r < 0.0:
		return
	var before := _wave_r
	_wave_r += desc_speed * delta
	if _wave_r > desc_range or not alive:
		_wave_r = -1.0
		_wave.visible = false
		return
	_wave.visible = true
	_wave.global_transform = Transform3D(Basis.from_scale(Vector3(_wave_r, 1, _wave_r)), _wave_at + Vector3(0, desc_height * 0.5, 0))
	var to := player.global_position - _wave_at
	var d := Vector2(to.x, to.z).length()
	if _wave_hit or d < before - 0.3 or d > _wave_r + 0.3 or to.y > desc_height or to.y < -2.0:
		return
	# Una cobertura la para.
	var q := PhysicsRayQueryParameters3D.create(_wave_at + Vector3(0, 0.4, 0), player.global_position + Vector3(0, 0.4, 0), WeaponController.LAYER_WORLD)
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		_wave_hit = true
		_hit_player("descarga", desc_damage, _wave_at)


# ------------------------------------------------------------------ misiles

## Adónde llegarás si sigues corriendo igual, sin pasar de una pared.
func _lead_spot(k: float) -> Vector3:
	if not _sees:
		return last_seen_pos
	var at := player.global_position
	var up := Vector3(0, 0.8, 0)
	for i in 4:
		var to := _predict(mis_flight * k * (i + 1) / 4.0)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + up, to + up, WeaponController.LAYER_WORLD))
		if not hit.is_empty():
			return (hit["position"] as Vector3) - up
		at = to
	return at


## Reparte los círculos: el primero donde estarás si sigues igual; los demás por el camino (o a los
## lados, si estás quieto), siempre con hueco entre ellos.
func _plan_missiles(n: int) -> void:
	_shots.clear()
	_shots.append(_lead_spot(mis_lead))
	var turn := randf() * TAU
	for i in range(1, n):
		var at := _lead_spot(mis_lead * (1.0 - i / float(n)))
		if _shots.any(func(p: Vector3) -> bool: return p.distance_to(at) < mis_spread):
			at = (_shots[0] as Vector3) + Vector3(mis_spread, 0, 0).rotated(Vector3.UP, turn + PI * i)
		_shots.append(at)


## Cerco: seis sitios alrededor de ti y cinco misiles. El que falta es la salida, que nunca da a
## una pared y, si puede, queda a un lado del jefe.
func _plan_ring() -> void:
	_shots.clear()
	var c := player.global_position if _sees else last_seen_pos
	var side := global_basis.x
	var best := 0
	var best_score := -INF
	for i in 6:
		var d := side.rotated(Vector3.UP, TAU * i / 6.0)
		var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 0.8, 0), c + d * 10.0 + Vector3(0, 0.8, 0), WeaponController.LAYER_WORLD)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var free := 10.0 if hit.is_empty() else c.distance_to(hit["position"])
		var score := free + absf(d.dot(side)) * 2.0 + randf()
		if score > best_score:
			best_score = score
			best = i
	_exit = side.rotated(Vector3.UP, TAU * best / 6.0)
	_cerco = true
	for i in range(1, 6):
		_shots.append(c + _exit.rotated(Vector3.UP, TAU * i / 6.0) * cerco_radius)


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
	_cerco = false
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
	if model.look != Vector2.ZERO or model.twist != 0.0:
		model.look = model.look.move_toward(Vector2.ZERO, delta * 2.0)
		model.twist = move_toward(model.twist, 0.0, delta)
	model.update(delta)


func _pose_name() -> String:
	match state:
		State.INTRO:
			return "calma" if timer > 1.6 else "rugido"
		State.GUARD:
			return "escudo_misiles" if _guard_missiles > 0 else "escudo"
		State.EMP_WIND, State.EMPUJON:
			return "escudo"
		State.DESC_WIND:
			return "descarga"
		State.RAF_WIND, State.RAFAGA, State.CORT_WIND:
			return "apuntar"
		State.BAR_WIND, State.BARRIDO:
			return "barrido"
		State.CORTINA:
			return "cortina"
		State.MIS_WIND, State.MISILES:
			return "misiles"
		State.PIS_WIND:
			return "pisoton"
		State.OVERHEAT:
			return "recalentada"
		State.STUNNED:
			return "aturdido"
		State.PHASE:
			return "rugido"
	return "calma"


func _on_death() -> void:
	_record_defeat()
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
