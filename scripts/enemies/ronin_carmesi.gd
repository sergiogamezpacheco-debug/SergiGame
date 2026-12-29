class_name RoninCarmesi
extends Enemy
## VERDADERO JEFE FINAL DE JAPÓN. Aparece cuando el Samurái infernal cae: lo parte en dos y ocupa su
## sitio (ronin_intro.gd). Sereno y preciso: anda despacio, y cuando se mueve de verdad no se le ve.
## El modelo y las poses están en ronin_model.gd; lo que deja en la arena, en ronin_hazards.gd.
##
## FASE 1 · EL VERDUGO (100-65 %): duelo. Un ataque cada vez, con descansos claros.
##   Corte instantáneo   postura de desenvaine y línea roja; te atraviesa y el corte explota después.
##   Luna sangrienta     medias lunas: horizontales (saltar o deslizarse), diagonales y verticales.
##   Danza de espectros  copias grises a tu alrededor; solo el de la espada roja hace daño.
## FASE 2 · LA PESADILLA (65-30 %): el suelo deja de ser seguro y hay que moverse siempre.
##   Sepultura roja      clava la espada: hileras de cuchillas en abanico. Pegado a él no llegan.
##   Círculo de ejecución  zona marcada donde estabas; una onda baja la cruza (salir o saltar).
##   Mil cortes          cruza la zona muchas veces; cada pasada deja una línea que explota luego.
## FASE 3 · EL INFIERNO (30-0 %): el escenario pelea con él.
##   Río de sangre       la sangre del Samurái se mueve y corta la arena; se salta o se rodea.
##   Juicio carmesí      alza la espada; franja ancha que gira despacio, se fija y cae.
##
## Los ataques de una fase siguen en las siguientes. FOLLOW dice qué puede encadenar con qué: el
## segundo no llega hasta que lo marcado por el primero ha terminado (_gap), así que nunca coinciden
## dos peligros sin salida. Lo único que se solapa es el río, y con él solo usa OVER_RIVER.
## Ningún daño llega dos veces en menos de `mercy` segundos.
## Todos los valores ajustables están justo debajo; donde hay tres, son los de cada fase.

signal fight_started

enum State { INTRO, STALK, STEP, INST_TELL, INST_GONE, LUNA, DANZA, SEPULTURA, CIRCULO, MIL, RIO, JUICIO, GAP, RECOVER, SHIFT }

## Nombre provisional: Sergio no ha elegido uno.
const TITLE := "RONIN CARMESÍ"
const PHASES := ["EL VERDUGO", "LA PESADILLA", "EL INFIERNO"]
const ATTACKS := {
	"instante": 1, "luna": 1, "danza": 1,
	"sepultura": 2, "circulo": 2, "mil": 2,
	"rio": 3, "juicio": 3,
}
## Qué puede venir después de cada ataque y desde qué fase.
const FOLLOW := {
	"instante": {"luna": 1, "circulo": 2, "sepultura": 3},
	"luna": {"instante": 2, "danza": 3},
	"sepultura": {"mil": 2, "instante": 3},
	"circulo": {"instante": 2, "juicio": 3},
	"danza": {"sepultura": 3},
	"rio": {"instante": 3, "luna": 3},
}
const OVER_RIVER := ["instante", "luna"]

static var current: RoninCarmesi
## Las pruebas automáticas se saltan la entrada.
static var default_skip_intro := false
## La prepara el nivel: {"floor": altura, "rect": Rect2 (x, z) del combate, "stand": sitio al reintentar, "yaw"}.
static var stage := {}
## En las zonas de pruebas la cinemática se ve una vez por visita.
static var intro_seen_here := false

# ------------------------------------------------------------------ valores ajustables
var health_value := 6000.0            # Samurái 4500, Guardián 5600, Grandullón 6500
var phase_at := [0.65, 0.3]
var model_scale := 1.5                # unos 3 m con el sombrero; el Samurái, 3,6
var walk_speed := [5.0, 6.5, 7.0]
var rest := [[1.1, 1.6], [0.7, 1.1], [0.55, 0.9]]
var tell := [1.0, 0.9, 0.84]          # los avisos se acortan poco: lo que cambia es el tipo de peligro
var follow_chance := [0.45, 0.55, 0.7]
var max_follow := [1, 1, 2]
var mercy := 0.35
var crit_mult := 1.6
var recover_mult := 1.2
var exposed_mult := 1.45
var immobilize_factor := 0.35
# Corte instantáneo
var inst_tell := 0.78
var inst_lock := 0.24                 # los últimos segundos la línea ya no te sigue
var inst_gone := 0.1
var inst_fuse := 0.42
var inst_beyond := 5.5
var inst_width := 2.4
var inst_damage := [22.0, 24.0, 24.0]
var inst_cuts := [1, 1, 2]
# Luna sangrienta
var luna_first := 0.62
var luna_wind := 0.46
var luna_speed := [25.0, 27.0, 29.0]
var luna_near := 8.0                  # si estás más cerca, antes se aparta hasta luna_from: a quemarropa no se podrían esquivar
var luna_from := 11.0
var luna_rush := 5.0                  # si te le echas encima no la lanza: contesta con un corte o se queda sin terminar la serie
var luna_flat := 0.68                 # las horizontales van más lentas: hay que verlas venir para saltarlas
var luna_damage := [14.0, 15.0, 16.0]
var luna_sets := [["h", "d", "v"], ["d", "h", "e", "h"], ["h", "x", "h", "x"]]   # d/e: diagonales, x: dos cruzadas
# Danza de espectros
var danza_copies := [3, 4, 4]
var danza_radius := 9.0
var danza_cast := 0.55
var danza_every := [0.8, 0.68, 0.6]
var danza_wind := 0.62
var danza_lunge := 18.6             # a 12 m/s te da tiempo a salir del alcance corriendo de lado (era 31, para 20 m/s)
var danza_reach := 2.6              # (era 3)
var danza_damage := [22.0, 24.0, 26.0]
var danza_break := 200.0              # daño que hay que hacerle al verdadero para deshacerla
# Sepultura roja
var sep_fuse := 0.95
var sep_rows := [5, 5, 6]
var sep_spread := 26.0
var sep_from := 4.2                   # más cerca de él no salen cuchillas
var sep_length := 30.0
var sep_width := 2.1
var sep_damage := [24.0, 24.0, 26.0]
# Círculo de ejecución
var circ_radius := [8.0, 8.0, 9.0]
var circ_fuse := 1.05
var circ_speed := 26.0
var circ_damage := [26.0, 26.0, 28.0]
# Mil cortes
var mil_tell := 0.6
var mil_dashes := [7, 7, 9]
var mil_every := 0.13
var mil_fuse := 0.85
var mil_radius := 10.0
var mil_offset := 3.4
var mil_track := 9.0                  # el centro te sigue a esta velocidad (tú corres a 20)
var mil_width := 1.7
var mil_damage := 13.0
# Río de sangre
var river_warn := 1.5
var river_hold := 5.5
var river_speed := 24.0
var river_size := 5.0
var river_damage := 9.0
var river_every := 0.4
var river_grace := 0.12
# Juicio carmesí
var jui_tell := 1.7
var jui_lock := 0.45
var jui_turn := 0.9                   # radianes por segundo mientras apunta
var jui_width := 7.0
var jui_length := 46.0
var jui_damage := 46.0
# Tiempos de espera de cada ataque y descanso tras él
var cooldowns := {"instante": 2.0, "luna": 4.0, "danza": 14.0, "sepultura": 7.0, "circulo": 6.0, "mil": 11.0, "rio": 18.0, "juicio": 12.0}
var after := {"instante": 0.85, "luna": 0.7, "danza": 1.2, "sepultura": 1.0, "circulo": 0.7, "mil": 2.0, "rio": 0.3, "juicio": 2.1}
var step_after := 170.0               # si le castigas tanto seguido mientras anda, se aparta de un paso
var step_cd := 5.0

# ------------------------------------------------------------------ estado
var state := State.INTRO
var phase := 1
var timer := 0.0
var cooldown := 1.0
var skip_intro := false
var force_attack := ""                # pruebas: un ataque concreto, o "ninguno"
var last_attack := ""
var phase_flash := 0.0
var vanished := false
var model: RoninModel
var hazards: RoninHazards
var intro: RoninIntro
var floor_y := 0.0
# Contadores (pruebas)
var used := {}
var hits_by := {}
var chains: Array[String] = []
var steps := 0
var breaks := 0

var _attack := ""
var _cds := {}
var _recent := 0.0
var _vuln := 1.0
var _mercy := 0.0
var _chain_left := 0
var _next := ""
var _step_t := 0.0
var _started := false
var _seen := false
var _dir := Vector3.FORWARD
var _to := Vector3.ZERO
var _count := 0
var _stage := 0
var _roll := 0.0
var _tick := 0.0
var _anchor := Vector3.ZERO
var _aim := 0.0
var _ghosts: Array[RoninModel] = []
var _figures: Array[Dictionary] = []
var _dance_dmg := 0.0
var _preview: MeshInstance3D
var _arc: MeshInstance3D
var _arc_t := 0.0
var _env: Environment
var _used_at := {}                    # ataque -> en qué número de ataque lo usó por última vez
var _env_from := {}
var _base_layer := 0
var _headless := false
var _probe: CapsuleShape3D
var _hidden_for := 0.0


func _build() -> void:
	enemy_name = "Ronin carmesí"
	max_health = health_value
	color = Color(1, 0.08, 0.08)
	radius = 0.75
	crit_multiplier = crit_mult
	heavy = true
	accel = 30.0
	sight_range = 90.0
	death_time = 5.0
	death_sound = "ronin_bell"
	_base_layer = WeaponController.LAYER_ENEMY
	skip_intro = default_skip_intro
	var b := BoxShape3D.new()
	b.size = Vector3(1.15, 2.3, 0.95)
	add_shape(b, Vector3(0, 1.15, 0))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.75, 0.6, 0.75)
	weak_shape = add_shape(hb, Vector3(0, 2.6, 0))
	model = RoninModel.new(false, self)
	visual.add_child(model)
	visual.scale = Vector3.ONE * model_scale


func _ready() -> void:
	super()
	hazards = RoninHazards.new()
	hazards.boss = self
	add_child(hazards)
	for i in danza_copies.max():
		var g := RoninModel.new(true)
		g.top_level = true
		g.visible = false
		add_child(g)
		_ghosts.append(g)
	_preview = make_ground_warning(1.0)
	_preview.mesh = box(Vector3.ONE)
	_arc = MeshInstance3D.new()
	_arc.mesh = _arc_mesh()
	_arc.material_override = RoninHazards._wire
	_arc.top_level = true
	_arc.visible = false
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arc)
	_probe = CapsuleShape3D.new()
	_probe.radius = 0.7
	_probe.height = 2.2


## Estela de un tajo: media corona fina delante de él, de derecha a izquierda.
static func _arc_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for i in n:
		var a0 := lerpf(-1.5, 1.5, float(i) / n)
		var a1 := lerpf(-1.5, 1.5, float(i + 1) / n)
		var w0 := 0.85 * float(i) / n
		var w1 := 0.85 * float(i + 1) / n
		var o0 := Vector3(-sin(a0), 0, -cos(a0))
		var o1 := Vector3(-sin(a1), 0, -cos(a1))
		for v: Vector3 in [o0 * 3.1, o1 * 3.1, o1 * (3.1 - w1), o0 * 3.1, o1 * (3.1 - w1), o0 * (3.1 - w0)]:
			st.add_vertex(v)
	return st.commit()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	if intro:
		intro.cancel()
	_restore_env()


func _ph(arr: Array) -> Variant:
	return arr[phase - 1]


func _w(t: float) -> float:
	return t * float(tell[phase - 1])


# ------------------------------------------------------------------ daño que recibe

func invulnerable() -> bool:
	return state == State.INTRO or state == State.SHIFT or vanished


func vulnerable_multiplier() -> float:
	return _vuln if state == State.RECOVER else 1.0


func apply_damage(amount: float, point: Vector3, shape_idx: int) -> Dictionary:
	if not alive:
		return {}
	if invulnerable():
		if Fx.instance and not vanished:
			Fx.instance.spark(point, Color(1, 0.2, 0.15), 0.8)
		return {"blocked": true}
	return super(amount, point, shape_idx)


func apply_area_damage(amount: float, point: Vector3) -> Dictionary:
	if not alive or invulnerable():
		return {}
	return super(amount, point)


func _take(dmg: float, point: Vector3, crit: bool) -> Dictionary:
	if phase < 3:
		# Ningún golpe se salta una fase.
		var limit := max_health * float(phase_at[phase - 1])
		if health - dmg <= limit:
			var res := super(maxf(health - limit, 0.0), point, crit)
			_shift()
			return res
	_recent += dmg
	if state == State.DANZA and not _figures.is_empty():
		_dance_dmg += dmg
	return super(dmg, point, crit)


func _on_damaged(dmg: float) -> void:
	model.flinch = minf(model.flinch + dmg / 90.0, 1.0)


func immobilize(t: float) -> void:
	if not invulnerable():
		super(t * immobilize_factor)


# ------------------------------------------------------------------ daño que hace

## Devuelve si ha llegado a hacer daño. over_time: el río, que va por su cuenta.
func hurt_player(name: String, dmg: float, from: Vector3, over_time := false) -> bool:
	if not alive or presenting() or (not over_time and _mercy > 0.0):
		return false
	if not over_time:
		_mercy = mercy
		player.add_shake(0.15)
	hits_by[name] = int(hits_by.get(name, 0)) + 1
	player.take_damage(dmg, from)
	return true


## Tajo delante de `at`, mirando a `dir`.
func _slash_hits(at: Vector3, dir: Vector3, reach: float) -> bool:
	var to := player.global_position - at
	var flat := Vector3(to.x, 0, to.z)
	return flat.length() < reach and (flat.length() < 0.8 or dir.angle_to(flat.normalized()) < 1.3) and to.y < 2.2 and to.y > -1.3


func _swing(at: Vector3, dir: Vector3, roll := 0.0) -> void:
	_arc.visible = true
	_arc_t = 0.16
	_arc.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.BACK, roll), at + Vector3(0, 1.6, 0))


# ------------------------------------------------------------------ bucle

func _physics_process(delta: float) -> void:
	super(delta)
	if _dying < 0.0:
		model.update(delta)
	_mercy = maxf(_mercy - delta, 0.0)
	if _arc_t > 0.0:
		_arc_t -= delta
		_arc.scale = Vector3.ONE * (1.0 + (0.16 - _arc_t) * 1.2)
		_arc.visible = _arc_t > 0.0


func _ai(delta: float) -> void:
	if not _started:
		_started = true
		_take_place()
	for k: String in _cds:
		_cds[k] = float(_cds[k]) - delta
	cooldown -= delta
	_step_t -= delta
	_recent = maxf(_recent - delta * 45.0, 0.0)
	phase_flash = maxf(phase_flash - delta, 0.0)
	var to := player.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var dir := flat / dist if dist > 0.05 else -global_basis.z
	blocks_player = not vanished
	uses_gravity = not vanished
	model.walk = move_toward(model.walk, 0.0, delta * 5.0)
	model.look = model.look.lerp(Vector2.ZERO, minf(delta * 5.0, 1.0))
	if state != State.STALK:
		_stop()
	match state:
		State.INTRO:
			if intro:
				intro.advance(delta)
				if intro.done:
					_start_fight()
			else:
				_start_fight()
		State.STALK:
			_stalk(delta, dir, dist, to.y)
		State.STEP:
			burst_move = true
			velocity.x = _dir.x * 42.0
			velocity.z = _dir.z * 42.0
			timer -= delta
			if timer <= 0.0:
				_stop()
				model.pose = "baja"
				_to_stalk(0.25)
		State.INST_TELL:
			_inst_tell(delta, dir)
		State.INST_GONE:
			timer -= delta
			if timer <= 0.0:
				_inst_cut()
		State.LUNA:
			_luna(delta, dir)
		State.DANZA:
			_danza(delta, dir)
		State.SEPULTURA:
			_sepultura(delta, dir)
		State.CIRCULO:
			_circulo(delta, dir)
		State.MIL:
			_mil(delta, dir)
		State.RIO:
			face(dir, delta * 3.0)
			timer -= delta
			if timer <= 0.0:
				_finish_attack()
		State.JUICIO:
			_juicio(delta, dir)
		State.GAP:
			face(dir, delta * 5.0)
			timer -= delta
			# El siguiente no empieza hasta que su aviso termine después de lo que ya está marcado.
			if timer <= 0.0 and hazards.pending() < 0.3:
				_begin(_next)
		State.RECOVER:
			timer -= delta
			if timer <= 0.0:
				var r: Array = _ph(rest)
				_to_stalk(randf_range(r[0], r[1]))
		State.SHIFT:
			_shifting(delta, dir)


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _to_stalk(wait: float) -> void:
	state = State.STALK
	cooldown = wait
	model.rate = 6.0


## Se acerca sin prisa hasta media distancia y te rodea despacio, siempre de cara.
func _stalk(delta: float, dir: Vector3, dist: float, dy: float) -> void:
	face(dir, delta * 5.0)
	model.pose = "calma" if phase == 1 else "baja"
	model.look = model.look.lerp(Vector2(clampf(dy * 0.05, -0.2, 0.3), 0), minf(delta * 4.0, 1.0))
	var sees := can_see_player()
	_hidden_for = 0.0 if sees else _hidden_for + delta
	var go := Vector3.ZERO
	if not sees:
		go = hunt_dir(delta)
	elif dist > 13.0:
		go = nav_dir(dir, delta)
	elif dist > 5.0:
		go = open_dir(dir.cross(Vector3.UP) * (1.0 if fmod(anim_time, 9.0) < 4.5 else -1.0) + dir * 0.25, delta) * 0.6
	var sp: float = _ph(walk_speed)
	velocity.x = go.x * sp
	velocity.z = go.z * sp
	var v := Vector2(velocity.x, velocity.z).length()
	model.walk = move_toward(model.walk, clampf(v / 4.0, 0.0, 1.0), delta * 9.0)
	model.stride += delta * v * 1.25
	if force_attack == "ninguno":
		return
	if _recent > step_after and _step_t <= 0.0 and force_attack == "":
		if _sidestep(dir):
			return
	if cooldown <= 0.0 and (sees or _hidden_for > 1.5):
		_chain_left = int(_ph(max_follow))
		_begin(_choose(dist, sees))


## Se aparta de un paso cuando le castigas mucho seguido. No interrumpe un ataque ni una recuperación.
func _sidestep(dir: Vector3) -> bool:
	var side := dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	for s: float in [1.0, -1.0]:
		var spot := _free_spot(global_position + side * s * 6.0, global_position)
		if spot != Vector3.INF:
			_step_t = step_cd
			_recent = 0.0
			steps += 1
			_dir = side * s
			state = State.STEP
			timer = 6.0 / 42.0
			model.pose = "vuelo"
			model.rate = 30.0
			_smoke(global_position)
			Sfx.play("ronin_flash", 1.3, -4.0)
			return true
	_step_t = 1.0
	return false


# ------------------------------------------------------------------ elección de ataque

## Pesa cada ataque según dónde estás, cómo te mueves y qué acaba de usar.
func _choose(dist: float, sees: bool) -> String:
	if force_attack != "":
		return force_attack
	if _next != "":
		return _next
	if not sees:
		return "instante"       # te has escondido: te encuentra él
	var pv := Vector2(player.velocity.x, player.velocity.z).length()
	var bag := {}
	var river := hazards.river_dangerous()
	for a: String in ATTACKS:
		if ATTACKS[a] > phase or float(_cds.get(a, 0.0)) > 0.0 or river and not a in OVER_RIVER:
			continue
		var w := 1.0 + 0.35 * float(ATTACKS[a] - 1)      # algo más lo nuevo de cada fase
		match a:
			"instante":
				w *= 1.5 if dist > 12.0 else 0.9
			"luna":
				w *= 1.3 if dist > 8.0 else 0.6
			"danza":
				w *= 1.2 if dist < 16.0 else 0.6
			"sepultura":
				w *= 0.5 if dist < sep_from + 1.5 else (1.3 if pv > 10.0 else 1.0)
			"circulo":
				w *= 1.5 if pv < 6.0 else 1.0            # castiga quedarse quieto
			"mil":
				w *= 1.3 if dist < 12.0 else 0.8
			"juicio":
				w *= 1.3 if dist > 7.0 else 0.8
			"rio":
				w *= 1.5
		if not used.has(a):
			w *= 1.6
		# Cuanto más hace que no lo usa, más pesa: ninguno se queda olvidado y no hay un orden fijo.
		w *= clampf(float(attacks_started - int(_used_at.get(a, attacks_started - 6))) / 6.0, 0.4, 4.0)
		if a == last_attack:
			w *= 0.1
		bag[a] = w
	# Cada fase enseña primero lo que acaba de desbloquear.
	var fresh := bag.keys().filter(func(a: String) -> bool: return ATTACKS[a] == phase and not used.has(a))
	if not fresh.is_empty():
		return fresh.pick_random()
	if bag.is_empty():
		return "luna" if last_attack == "instante" else "instante"
	var total := 0.0
	for a: String in bag:
		total += bag[a]
	var pick := randf() * total
	for a: String in bag:
		pick -= bag[a]
		if pick <= 0.0:
			return a
	return bag.keys()[0]


func _begin(a: String) -> void:
	if a == "" or a == "ninguno":
		_next = ""
		_to_stalk(0.5)
		return
	_next = ""
	_attack = a
	last_attack = a
	attacks_started += 1
	used[a] = int(used.get(a, 0)) + 1
	_used_at[a] = attacks_started
	_cds[a] = cooldowns[a]
	_count = 0
	_stage = 0
	model.rate = 11.0
	match a:
		"instante":
			state = State.INST_TELL
			timer = _w(inst_tell)
			model.pose = "iai"
			Sfx.play("ronin_draw", 0.9, 0.0)
		"luna":
			state = State.LUNA
			timer = _w(luna_first)
			_step_away()
			_luna_pose()
			Sfx.play("ronin_draw", 1.2, -3.0)
		"danza":
			state = State.DANZA
			timer = danza_cast
			model.pose = "juicio"
			_figures.clear()
			_dance_dmg = 0.0
			Sfx.play("ronin_ghost", 1.0, 2.0)
		"sepultura":
			state = State.SEPULTURA
			timer = 0.28
			model.pose = "carga_v"
			model.rate = 16.0
			Sfx.play("ronin_tick", 0.7, 0.0)
		"circulo":
			state = State.CIRCULO
			timer = 0.12
			model.pose = "senalar"
			model.rate = 18.0
		"mil":
			state = State.MIL
			timer = _w(mil_tell)
			model.pose = "iai"
			_anchor = player.global_position
			Sfx.play("ronin_draw", 0.7, 2.0)
		"rio":
			state = State.RIO
			timer = 0.9
			model.pose = "sangre"
			hazards.surge(river_warn, river_hold, river_speed, river_size, player.global_position)
		"juicio":
			state = State.JUICIO
			timer = _w(jui_tell)
			model.pose = "juicio"
			model.rate = 7.0
			var d := flat_to_player()
			_aim = atan2(-d.x, -d.z)
			Sfx.play("ronin_charge", 1.0, 3.0)


func flat_to_player() -> Vector3:
	var d := player.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else -global_basis.z


## Fin de un ataque: encadena otro permitido o descansa (y es cuando más daño recibe).
func _finish_attack(exposed := false) -> void:
	var rec := float(after[_attack])
	if not exposed and _chain_left > 0 and force_attack == "" and randf() < (1.0 if _attack == "rio" else float(_ph(follow_chance))):
		var opts: Array[String] = []
		for a: String in FOLLOW.get(_attack, {}):
			if int(FOLLOW[_attack][a]) <= phase and (float(_cds.get(a, 0.0)) <= 0.0 or a in OVER_RIVER) and (not hazards.river_dangerous() or a in OVER_RIVER):
				opts.append(a)
		if not opts.is_empty():
			_chain_left -= 1
			# casi siempre, el que lleva más tiempo sin usar
			opts.shuffle()
			if randf() < 0.7:
				opts.sort_custom(func(a: String, b: String) -> bool: return int(_used_at.get(a, -1)) < int(_used_at.get(b, -1)))
			_next = opts[0]
			chains.append(_attack + ">" + _next)
			state = State.GAP
			timer = 0.22
			model.pose = "baja"
			return
	state = State.RECOVER
	timer = rec
	_vuln = exposed_mult if exposed else recover_mult
	model.rate = 7.0
	model.pose = "vendido" if exposed else "baja"
	model.blade_mat.emission_energy_multiplier = 1.0


# ------------------------------------------------------------------ desaparecer y aparecer

func _vanish() -> void:
	vanished = true
	visual.visible = false
	collision_layer = 0
	velocity = Vector3.ZERO


func _appear(p: Vector3, look_at := Vector3.INF) -> void:
	vanished = false
	visual.visible = true
	collision_layer = _base_layer
	global_position = p
	velocity = Vector3.ZERO
	var d := (player.global_position if look_at == Vector3.INF else look_at) - p
	d.y = 0.0
	if d.length() > 0.1:
		rotation.y = atan2(-d.x, -d.z)


func _smoke(p: Vector3) -> void:
	if Fx.instance and p.distance_to(player.global_position) < RoninHazards.FX_FAR:
		Fx.instance.burst(p + Vector3(0, 1.4, 0), Color(0.85, 0.85, 0.9), 4, 5.0)
		Fx.instance.burst(p + Vector3(0, 1.2, 0), Color(0.9, 0.04, 0.05), 3, 6.0)


## Sitio libre en `want` o cerca: con suelo a su altura, sin paredes entre él y `from` y donde quepa.
func _free_spot(want: Vector3, from: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var up := Vector3(0, 1.2, 0)
	want.y = floor_y
	from.y = floor_y
	for o: Vector3 in [Vector3.ZERO, Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
		var p := want + o
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, p + up, WeaponController.LAYER_WORLD)).is_empty():
			continue
		var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + up, p - Vector3(0, 1.0, 0), WeaponController.LAYER_WORLD))
		if g.is_empty() or absf((g["position"] as Vector3).y - floor_y) > 0.4:
			continue
		p.y = (g["position"] as Vector3).y
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _probe
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.35, 0))
		q.collision_mask = WeaponController.LAYER_WORLD
		if space.intersect_shape(q, 1).is_empty():
			return p + Vector3(0, 0.02, 0)
	return Vector3.INF


# ------------------------------------------------------------------ 1 corte instantáneo

func _inst_tell(delta: float, dir: Vector3) -> void:
	timer -= delta
	if timer > inst_lock:
		face(dir, delta * 14.0)
		_dir = dir
		_plan_exit()
	elif timer + delta > inst_lock:
		Sfx.play("ronin_tick", 1.2, 2.0)
	var fixed := timer <= inst_lock
	_preview.material_override = RoninHazards._hot if fixed else Enemy._warn_material()
	hazards._lay(_preview, global_position, _to, inst_width if fixed else 0.4)
	model.blade_mat.emission_energy_multiplier = 1.0 + 1.5 * (1.0 - clampf(timer / _w(inst_tell), 0.0, 1.0))
	if timer <= 0.0:
		_preview.visible = false
		_smoke(global_position)
		_dir = _to - global_position
		_anchor = global_position
		_vanish()
		state = State.INST_GONE
		timer = inst_gone
		Sfx.play("ronin_flash", 1.0, 2.0)


## Dónde reaparece: al otro lado del jugador, si cabe.
func _plan_exit() -> void:
	var p := player.global_position
	for b: float in [inst_beyond, 4.0, 7.5, 2.6]:
		var s := _free_spot(p + _dir * b, p)
		if s != Vector3.INF:
			_to = s
			return
	# Sin sitio detrás (pared, borde): se queda delante de ti, y el corte pasa igual.
	var near := _free_spot(p - _dir * 3.0, p)
	_to = near if near != Vector3.INF else global_position


func _inst_cut() -> void:
	var from := _anchor
	var d := _to - from
	d.y = 0.0
	if d.length() > 28.0:
		from = _to - d.normalized() * 28.0
	_appear(_to, _to + d if d.length() > 0.5 else Vector3.INF)
	model.pose = "iai_fin"
	model.update(0.0, true)
	_smoke(_to)
	hazards.line(from, _to, inst_width, inst_fuse, _ph(inst_damage), "instante")
	_count += 1
	if _count < int(_ph(inst_cuts)):
		state = State.INST_TELL
		timer = _w(inst_tell) * 0.85 + 0.1
		model.pose = "iai"
		model.rate = 7.0
		Sfx.play("ronin_draw", 1.1, 0.0)
	else:
		_finish_attack()


# ------------------------------------------------------------------ 2 luna sangrienta

func _planar(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Un paso instantáneo hacia atrás (o al lado, si no hay sitio) para lanzar desde lejos.
func _step_away() -> void:
	var p := player.global_position
	var d := global_position - p
	d.y = 0.0
	if d.length() > luna_near:
		return
	d = d.normalized() if d.length() > 0.1 else -flat_to_player()
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var want := p + d.rotated(Vector3.UP, a) * luna_from
		want.y = floor_y
		var s := _free_spot(want, p)
		if s != Vector3.INF and Vector2(s.x - p.x, s.z - p.z).length() > luna_near:
			_smoke(global_position)
			_vanish()
			_appear(s)
			_smoke(s)
			return


func _luna_kind() -> String:
	return (_ph(luna_sets) as Array)[_count]


func _luna_pose() -> void:
	model.pose = {"h": "carga_h", "d": "carga_d", "e": "carga_h", "v": "carga_v", "x": "carga_d"}[_luna_kind()]
	model.rate = 14.0


func _luna(delta: float, dir: Vector3) -> void:
	timer -= delta
	if _stage == 0:
		face(dir, delta * 8.0)
		model.blade_mat.emission_energy_multiplier = 2.4 if fmod(timer, 0.14) < 0.07 else 1.2
		if timer > 0.0:
			return
		if force_attack == "" and _planar(global_position, player.global_position) < luna_rush:
			if _count == 0:
				_begin("instante")
			else:
				_finish_attack()
			return
		var kind := _luna_kind()
		var from := global_position + dir * 1.4
		var sp: float = _ph(luna_speed)
		var dmg: float = _ph(luna_damage)
		var roll: float = {"h": 0.0, "d": -0.8, "e": 0.8, "v": PI / 2.0, "x": -0.8}[kind]
		hazards.moon(from, dir, roll, sp * (luna_flat if kind == "h" else 1.0), dmg)
		if kind == "x":
			hazards.moon(from, dir, -roll, sp, dmg)
		_swing(global_position, dir, roll)
		model.pose = {"h": "corte_h", "d": "corte_d", "e": "corte_h", "v": "corte_v", "x": "corte_d"}[kind]
		model.rate = 32.0
		Sfx.play("ronin_cut", 1.1, 0.0)
		_stage = 1
		timer = 0.16
	elif timer <= 0.0:
		_count += 1
		if _count >= (_ph(luna_sets) as Array).size():
			_finish_attack()
			return
		_stage = 0
		timer = _w(luna_wind)
		_luna_pose()
		Sfx.play("ronin_tick", 1.0 + 0.1 * _count, -4.0)


# ------------------------------------------------------------------ 3 danza de espectros

func _danza(delta: float, dir: Vector3) -> void:
	if _figures.is_empty():
		timer -= delta
		face(dir, delta * 5.0)
		if timer <= 0.0:
			_raise_ghosts()
		return
	if _dance_dmg >= danza_break:
		# Has encontrado al verdadero: las copias se deshacen y se queda vendido.
		breaks += 1
		_end_dance()
		Sfx.play("ronin_ghost", 0.6, 3.0)
		_finish_attack(true)
		return
	if phase >= 2:
		_tick -= delta
		if _tick <= 0.0 and _count < 3:
			_tick = 1.35
			_count += 1
			var a := randf() * TAU
			var d := Vector3(sin(a), 0, cos(a))
			var p := player.global_position
			hazards.line(p - d * hazards.reach(p, -d, 8.0), p + d * hazards.reach(p, d, 8.0), 2.6, 1.0, 14.0, "danza_zona")
	var busy := false
	for f in _figures:
		var m: RoninModel = f["model"]
		f["t"] = float(f["t"]) - delta
		var pos: Vector3 = f["pos"]
		var to := player.global_position - pos
		to.y = 0.0
		var fd := to.normalized() if to.length() > 0.1 else Vector3.FORWARD
		match int(f["stage"]):
			0:       # espera su turno, vigilándote
				busy = true
				_turn_figure(f, fd, delta * 7.0)
				if float(f["t"]) <= 0.0:
					f["stage"] = 1
					f["t"] = danza_wind
					m.pose = f["wind"]
					m.rate = 14.0
					Sfx.play("ronin_tick", 1.0 if f["real"] else 1.35, -1.0 if f["real"] else -8.0)
			1:
				busy = true
				_turn_figure(f, fd, delta * 7.0)
				if f["real"]:
					model.blade_mat.emission_energy_multiplier = 2.6 if fmod(float(f["t"]), 0.14) < 0.07 else 1.2
				if float(f["t"]) <= 0.0:
					f["stage"] = 2
					f["dir"] = fd
					f["t"] = clampf(to.length() - 1.8, 0.0, 12.0) / danza_lunge
					m.pose = "vuelo"
					m.rate = 30.0
			2:
				busy = true
				var d: Vector3 = f["dir"]
				if f["real"]:
					burst_move = true
					velocity.x = d.x * danza_lunge
					velocity.z = d.z * danza_lunge
					f["pos"] = global_position
				else:
					f["pos"] = pos + d * danza_lunge * delta
					m.global_position = _float(f["pos"])
				if float(f["t"]) <= 0.0:
					f["stage"] = 3
					f["t"] = 0.4
					m.pose = String(f["wind"]).replace("carga", "corte")
					m.rate = 34.0
					if f["real"]:
						_stop()
						model.blade_mat.emission_energy_multiplier = 1.0
						_swing(global_position, d)
						Sfx.play("ronin_cut", 1.0, 1.0)
						if _slash_hits(global_position, d, danza_reach):
							hurt_player("danza", _ph(danza_damage), global_position)
					else:
						Sfx.play("ronin_flash", 1.6, -9.0)
			3:
				busy = true
				if not f["real"]:
					m.scale = Vector3.ONE * model_scale * clampf(float(f["t"]) / 0.4, 0.05, 1.0)
				if float(f["t"]) <= 0.0:
					f["stage"] = 4
					if not f["real"]:
						_smoke(f["pos"])
						m.visible = false
		if not f["real"]:
			m.update(delta)
	if not busy:
		_figures.clear()
		_finish_attack()


## Los espectros flotan un poco: otra señal, además de la espada apagada, la falta de ojo y de sombra.
func _float(p: Vector3) -> Vector3:
	return p + Vector3(0, 0.2 + sin(anim_time * 5.0 + p.x) * 0.07, 0)


func _turn_figure(f: Dictionary, dir: Vector3, k: float) -> void:
	if f["real"]:
		face(dir, k)
		f["pos"] = global_position
	else:
		var m: RoninModel = f["model"]
		m.global_position = _float(f["pos"])
		m.rotation.y = rotate_toward(m.rotation.y, atan2(-dir.x, -dir.z), k)


func _raise_ghosts() -> void:
	var p := player.global_position
	p.y = floor_y
	var n := int(_ph(danza_copies)) + 1
	var base := randf() * TAU
	var spots: Array[Vector3] = []
	for i in n:
		var a := base + TAU * i / n
		for r: float in [danza_radius, 7.0, 5.0]:
			var s := _free_spot(p + Vector3(sin(a), 0, cos(a)) * r, p)
			if s != Vector3.INF:
				spots.append(s)
				break
	if spots.is_empty():
		spots.append(global_position)
	var order := range(spots.size())
	order.shuffle()
	var real := randi() % spots.size()
	var winds := ["carga_h", "carga_d", "carga_v"]
	_smoke(global_position)
	_tick = 0.9
	_count = 0
	for i in spots.size():
		var f := {"real": i == real, "pos": spots[i], "stage": 0, "t": 0.6 + float(_ph(danza_every)) * int(order[i]), "dir": Vector3.ZERO, "wind": winds.pick_random()}
		if i == real:
			_appear(spots[i])
			f["model"] = model
			model.pose = "baja"
		else:
			var g := _ghosts[i if i < real else i - 1]
			f["model"] = g
			g.visible = true
			g.scale = Vector3.ONE * model_scale
			g.global_position = _float(spots[i])
			var d := p - spots[i]
			g.rotation = Vector3(0, atan2(-d.x, -d.z), 0)
			g.pose = "baja"
			g.walk = 0.0
			g.update(0.0, true)
		_smoke(spots[i])
		_figures.append(f)
	Sfx.play("ronin_flash", 0.8, 0.0)


func _end_dance() -> void:
	for f in _figures:
		if not f["real"] and (f["model"] as Node3D).visible:
			_smoke(f["pos"])
			(f["model"] as Node3D).visible = false
	_figures.clear()


## Copias a la vista ahora mismo (pruebas).
func ghosts_up() -> int:
	return _ghosts.filter(func(g: RoninModel) -> bool: return g.visible).size()


# ------------------------------------------------------------------ 4 sepultura roja

func _sepultura(delta: float, dir: Vector3) -> void:
	timer -= delta
	if _stage == 0:
		face(dir, delta * 10.0)
		if timer <= 0.0:
			model.pose = "clavada"
			model.rate = 30.0
			Sfx.play("ronin_burst", 0.6, 1.0)
			player.add_shake(0.12)
			_aim = atan2(-dir.x, -dir.z)
			_open_ground(0.0)
			_stage = 1
			timer = _w(sep_fuse) * 0.8 if phase == 3 else _w(sep_fuse) + 0.35
	elif _stage == 1 and timer <= 0.0:
		if phase == 3:
			# Segunda tanda por los huecos de la primera.
			_open_ground(0.5)
			_stage = 2
			timer = _w(sep_fuse) + 0.35
		else:
			_finish_attack()
	elif _stage == 2 and timer <= 0.0:
		_finish_attack()


func _open_ground(shift: float) -> void:
	var n := int(_ph(sep_rows)) if shift == 0.0 else 1
	if shift != 0.0:
		n = mini(int(_ph(sep_rows)) - 1, RoninHazards.MAX_BLADES)
	var group := hazards.new_group()
	for i in n:
		var a := _aim + deg_to_rad((i - (n - 1) * 0.5) * sep_spread)
		var d := Vector3(-sin(a), 0, -cos(a))
		var from := global_position + d * sep_from
		var l := hazards.reach(global_position, d, sep_length + sep_from) - sep_from
		if l > 2.0:
			hazards.blades(from, d, l, sep_width, _w(sep_fuse), _ph(sep_damage), group)


# ------------------------------------------------------------------ 5 círculo de ejecución

func _circulo(delta: float, dir: Vector3) -> void:
	face(dir, delta * 8.0)
	timer -= delta
	if timer > 0.0:
		return
	if _stage == 0:
		_stage = 1
		# La onda entra de lado, no desde donde está él: así no te tapa la vista.
		var sweep := dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		hazards.circle(player.global_position, _ph(circ_radius), _w(circ_fuse), sweep, circ_speed, _ph(circ_damage))
		Sfx.play("ronin_circle", 1.0, 2.0)
		timer = _w(circ_fuse) + 0.25
	elif _stage == 1:
		_stage = 2
		model.pose = "corte_h"
		model.rate = 30.0
		timer = 0.4
	else:
		_finish_attack()


# ------------------------------------------------------------------ 6 mil cortes

func _mil(delta: float, dir: Vector3) -> void:
	timer -= delta
	if _stage == 0:
		face(dir, delta * 10.0)
		_anchor = player.global_position
		model.blade_mat.emission_energy_multiplier = 1.0 + 2.0 * (1.0 - clampf(timer / _w(mil_tell), 0.0, 1.0))
		if timer <= 0.0:
			_stage = 1
			_smoke(global_position)
			_vanish()
			_roll = randf() * TAU
	elif _stage == 1:
		var lag := player.global_position - _anchor
		lag.y = 0.0
		_anchor += lag.limit_length(mil_track * delta)
		if timer > 0.0:
			return
		if _count >= int(_ph(mil_dashes)):
			var end := _free_spot(_to, _anchor)
			_appear(end if end != Vector3.INF else _anchor + Vector3(0, 0.05, 0))
			model.pose = "iai_fin"
			model.update(0.0, true)
			_smoke(global_position)
			_stage = 2
			timer = mil_fuse + 0.1
			return
		timer = mil_every
		_count += 1
		_roll += 2.4 + randf_range(-0.35, 0.35)
		var d := Vector3(sin(_roll), 0, cos(_roll))
		var mid := _anchor + d.cross(Vector3.UP) * randf_range(-mil_offset, mil_offset)
		mid.y = floor_y
		var a := mid - d * hazards.reach(mid, -d, mil_radius)
		_to = mid + d * hazards.reach(mid, d, mil_radius)
		hazards.line(a, _to, mil_width, mil_fuse, mil_damage, "mil")
		# Se le ve un instante al final de cada pasada.
		visual.visible = true
		global_position = _to.lerp(a, 0.06) + Vector3(0, 0.05, 0)
		rotation.y = atan2(-d.x, -d.z)
		model.pose = "vuelo"
		model.update(0.0, true)
		Sfx.play("ronin_flash", randf_range(1.2, 1.5), -4.0)
	elif timer <= 0.0:
		_finish_attack(true)


# ------------------------------------------------------------------ 8 juicio carmesí

func _juicio(delta: float, dir: Vector3) -> void:
	timer -= delta
	if _stage == 0:
		if timer > jui_lock:
			_aim = rotate_toward(_aim, atan2(-dir.x, -dir.z), jui_turn * delta)
		elif timer + delta > jui_lock:
			Sfx.play("ronin_tick", 0.8, 5.0)
		var d := Vector3(-sin(_aim), 0, -cos(_aim))
		face(d, delta * 8.0)
		hazards.aim_judgement(global_position, d, jui_width, jui_length, timer)
		var k := 1.0 - clampf(timer / _w(jui_tell), 0.0, 1.0)
		model.blade_mat.emission_energy_multiplier = 1.0 + 4.0 * k
		if Fx.instance and randf() < 0.35:
			var a := randf() * TAU
			Fx.instance.spark(model.tip_position() + Vector3(sin(a), randf_range(-1.0, 0.4), cos(a)) * 1.6 * (1.0 - k), Color(1, 0.15, 0.1), 1.6)
		if timer <= 0.0:
			model.pose = "corte_v"
			model.rate = 40.0
			hazards.fire_judgement(jui_damage)
			_stage = 1
			timer = 0.35
	elif timer <= 0.0:
		_finish_attack(true)


# ------------------------------------------------------------------ fases

func _shift() -> void:
	phase += 1
	hazards.clear()
	hazards.cancel_judgement()
	_preview.visible = false
	_end_dance()
	_next = ""
	_chain_left = 0
	if vanished:
		var s := _free_spot(global_position, player.global_position)
		_appear(s if s != Vector3.INF else Vector3(player.global_position.x, floor_y + 0.05, player.global_position.z) - _dir.normalized() * 3.0)
	model.blade_mat.emission_energy_multiplier = 1.0
	state = State.SHIFT
	timer = 0.0
	_count = 0
	phase_flash = 3.2
	_recent = 0.0
	model.pose = "vendido"
	model.rate = 12.0
	Sfx.play("ronin_bell", 0.9 if phase == 2 else 0.7, 4.0)


## Encaja el golpe, se yergue y el sitio cambia con él. En la tercera, clava la espada y la sangre despierta.
func _shifting(delta: float, dir: Vector3) -> void:
	timer += delta
	face(dir, delta * 4.0)
	var total := 1.9 if phase == 2 else 2.4
	if _count == 0 and timer > 0.7:
		_count = 1
		model.rate = 7.0
		model.pose = "juicio" if phase == 2 else "clavada"
		if phase == 3:
			Sfx.play("ronin_burst", 0.5, 4.0)
			player.add_shake(0.35)
	_tint(clampf((timer - 0.6) / 1.2, 0.0, 1.0))
	model.blade_mat.emission_energy_multiplier = 1.0 + 2.0 * sin(PI * clampf(timer / total, 0.0, 1.0))
	if timer < total:
		return
	model.blade_mat.emission_energy_multiplier = 1.0
	if force_attack != "":
		_to_stalk(0.6)
	elif phase == 3:
		_cds["rio"] = 0.0
		_chain_left = 1
		_begin("rio")
	else:
		_cds["sepultura"] = 0.0
		_begin("sepultura")


func _find_env() -> Environment:
	var w := get_world_3d()
	if w and w.environment:
		return w.environment
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		return (we as WorldEnvironment).environment
	return null


## Luz y niebla de cada fase: [ambiente, niebla, densidad]. Al llegar, el rojo del Samurái se apaga y
## queda una luz fría: su túnica se ve blanca y todo lo rojo de la sala es peligro. Luego oscurece y,
## en la tercera, se tiñe de sangre.
const MOODS := [
	[Color(0.6, 0.6, 0.7), Color(0.05, 0.05, 0.09), 0.009],
	[Color(0.4, 0.34, 0.5), Color(0.05, 0.02, 0.06), 0.013],
	[Color(0.58, 0.36, 0.38), Color(0.2, 0.01, 0.02), 0.013],
]


## Pasa a la luz de la fase actual desde la anterior (o desde la de la sala, al llegar).
func _tint(k: float) -> void:
	if _env == null:
		_env = _find_env()
		if _env == null:
			return
	if _env_from.is_empty():
		_env_from = {"amb": _env.ambient_light_color, "fog": _env.fog_light_color, "dens": _env.fog_density}
	var a: Array = [_env_from["amb"], _env_from["fog"], _env_from["dens"]] if phase == 1 else MOODS[phase - 2]
	var b: Array = MOODS[phase - 1]
	_env.ambient_light_color = (a[0] as Color).lerp(b[0], k)
	_env.fog_light_color = (a[1] as Color).lerp(b[1], k)
	_env.fog_density = lerpf(a[2], b[2], k)


func _restore_env() -> void:
	if _env and not _env_from.is_empty():
		_env.ambient_light_color = _env_from["amb"]
		_env.fog_light_color = _env_from["fog"]
		_env.fog_density = _env_from["dens"]
	_env_from = {}


# ------------------------------------------------------------------ entrada y registro

## Prepara la arena y decide cómo entra: cinemática entera la primera vez, corta si ya se ha visto y,
## al reintentar, directo.
func _take_place() -> void:
	floor_y = stage.get("floor", _ground_below())
	hazards.floor_y = floor_y
	hazards.rect = stage.get("rect", Rect2())
	_seen = intro_seen()
	if skip_intro:
		hazards.spill(global_position, true)
		_tint(1.0)
		return
	intro = RoninIntro.new(self, _seen)


func _ground_below() -> float:
	var p := global_position
	var g := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 8.0, 0), WeaponController.LAYER_WORLD))
	return p.y if g.is_empty() else (g["position"] as Vector3).y


func presenting() -> bool:
	return state == State.INTRO


func _start_fight() -> void:
	intro = null
	_tint(1.0)
	_to_stalk(0.7)
	_record({"intro": true, "attempts": 1})
	intro_seen_here = true
	Sfx.play("ronin_bell", 1.0, 2.0)
	phase_flash = 2.6
	fight_started.emit()


static func intro_seen() -> bool:
	if WeaponRegistry.in_campaign():
		return bool((Settings.get_value("boss_fights") as Dictionary).get("ronin", {}).get("intro", false))
	return intro_seen_here


static func defeated() -> bool:
	return bool((Settings.get_value("boss_fights") as Dictionary).get("ronin", {}).get("defeated", false))


## Solo en la campaña. La recompensa la entrega Progression.defeat_boss al morir.
func _record(what: Dictionary) -> void:
	if not WeaponRegistry.in_campaign():
		return
	var all: Dictionary = (Settings.get_value("boss_fights") as Dictionary).duplicate(true)
	var mine: Dictionary = all.get("ronin", {})
	for k: String in what:
		mine[k] = int(mine.get(k, 0)) + 1 if k == "attempts" else what[k]
	all["ronin"] = mine
	Settings.set_value("boss_fights", all)
	Settings.save_settings()


# ------------------------------------------------------------------ muerte

func _on_death() -> void:
	hazards.clear()
	hazards.cancel_judgement()
	hazards.dry()
	_preview.visible = false
	_arc.visible = false
	_end_dance()
	vanished = false
	visual.visible = true
	model.pose = "baja"
	model.rate = 5.0
	model.blade_mat.emission_energy_multiplier = 1.0
	_record({"defeated": true})
	Progression.defeat_boss("ronin")   # la Katana infernal, solo en la campaña


## Muere como mataba: se queda quieto, sereno; un instante después el corte se abre, cae de rodillas
## y la cabeza se separa con el sombrero puesto (Dismember).
func _death_anim(k: float) -> void:
	var delta := get_physics_process_delta_time()
	var t := k * death_time
	model.update(delta)
	visual.position = Vector3.ZERO
	var g := Gore.instance
	if t >= 1.2 and t - delta < 1.2:
		model.pose = "rodillas"
		model.rate = 4.0
		Sfx.play("ronin_cut", 0.7, 2.0)
		if g:
			var at := global_position + Vector3(0, 1.8, 0)
			g.flash("blood", Gore.SLASH, at - global_basis.z * 0.5, global_basis.x + Vector3.UP * 0.6, 3.0, 0.3)
			_gush(at, 22)
	if t > 1.2 and t < 3.0 and fmod(t, 0.12) < delta and g:
		_gush(global_position + Vector3(0, 1.5, 0), 3)
	if t >= 2.7 and not _headless:
		_headless = true
		_behead()
	var fade := clampf((t - 3.6) / 1.2, 0.0, 1.0)
	model.blade_mat.emission_energy_multiplier = 1.0 - fade
	visual.position.y = -fade * 2.2


func _gush(at: Vector3, n: int) -> void:
	var g := Gore.instance
	for i in roundi(n * Settings.effects_factor()):
		g.drop(at, g._cone(Vector3.UP - global_basis.z * 0.5, 0.6) * randf_range(3.0, 7.5), g._blood_color(), randf_range(0.08, 0.17), randf_range(0.4, 0.8))
	g.fling("blood", at, g._cone(Vector3.DOWN - global_basis.z, 0.5), randf_range(1.0, 2.0), 5.0)


func _behead() -> void:
	if Dismember.instance == null:
		return
	# Se declara aquí y no al nacer: en combate no pierde nada (es un jefe) y no hace falta prepararlo.
	add_cut("head", model.head, Vector3.ZERO, Vector3(0, 0.25, 0), 0.12, 9.0, {"stump": Transform3D(Basis(), Vector3(0, -0.06, 0)), "stump_r": 0.055, "mass": 4.0})
	Dismember.prepare(self)
	Dismember.instance.sever(self, "head", (-global_basis.z + Vector3.UP * 0.5).normalized(), 0.35)


func _finish_death() -> void:
	_restore_env()
	super()
