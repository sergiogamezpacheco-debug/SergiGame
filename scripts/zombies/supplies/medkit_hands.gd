class_name MedkitHands
extends Node3D
## Los objetos médicos en las manos, vistos en primera persona: sacarlos, guardarlos y usarlos. Es hija de la cámara y mientras
## tanto esconde los brazos normales. No bloquea nada: se puede andar y saltar, y cambiar de arma lo corta. Si se corta antes de
## que haga efecto, el objeto no se gasta.
##   BOTIQUÍN    venda enrollada en el propio antebrazo, o en el del compañero o civil que se tiene delante.
##   PASTILLAS   el bote sube a la boca.  ADRENALINA  inyector contra el antebrazo.

signal healed(amount: float)                  # vida que ha recuperado este jugador
signal used(id: String, patient: Node3D)      # ha hecho efecto; patient = null si es para uno mismo
signal finished(done: bool)
signal held_changed

const REACH := 0.46
const DRAW_TIME := 0.18
const SCALES := {"medkit": 0.42, "pills": 0.62, "adrenaline": 1.0}

static var _injector: ArrayMesh
static var _shot_mesh: ArrayMesh
static var _roll_mesh: ArrayMesh

var player: Player
var others: Array[Callable] = []      # otras cosas que ocupan las manos (el martillo)
var patient_finder := Callable()      # a quién se vendaría ahora (Gear): Node3D o null
var time := -1.0
var held := ""                        # el que se lleva en la mano en vez del arma ("" = ninguno)
var using := "medkit"
var patient: Node3D
var _done := false
var _raise := 0.0
var _seen := ""                       # el que se ve: al guardarlo sigue bajando un momento
var _right: Node3D
var _left: Node3D
var _item: MeshInstance3D
var _wrap: MeshInstance3D


func setup(p: Player) -> void:
	player = p
	visible = false
	set_process(false)
	p.weapons.fired.connect(func(_i: int) -> void: stop())
	p.weapons.weapon_changed.connect(func(_i: int) -> void:
		stop()
		stow())


func is_working() -> bool:
	return time >= 0.0


func duration() -> float:
	match using:
		"pills": return SupplyConfig.PILL_TIME
		"adrenaline": return SupplyConfig.ADRENALINE_TIME
	return SupplyConfig.HEAL_OTHER_TIME if patient else SupplyConfig.MEDKIT_TIME


func _free() -> bool:
	return player.health > 0.0 and not is_working() and not others.any(func(c: Callable) -> bool: return c.call())


## Lleva alguno, sirve de algo, está en pie y tiene las manos libres. `who`: a quién (null = uno mismo).
func can_use(id := "medkit", who: Node3D = null) -> bool:
	var kit := FieldKit.of(player)
	if kit == null or kit.carried(id) <= 0 or not _free():
		return false
	if who:
		return id == "medkit" and needs_care(who)
	if id == "adrenaline":
		return player.adrenaline <= 0.0
	# Con pastillas en el cuerpo un botiquín aún cura: convierte esa vida en vida de verdad.
	return player.health < player.health_max or (id == "medkit" and player.temp_health > 0.0)


## Un compañero en pie o un civil vivo al que le falta vida.
static func needs_care(who: Node3D) -> bool:
	if not is_instance_valid(who):
		return false
	if who is Civilian:
		return (who as Civilian).alive and not (who as Civilian).riding and (who as Civilian).health < RefugeConfig.HEALTH - 0.5
	return who is Player and (who as Player).health > 0.0 and (who as Player).health < (who as Player).health_max - 0.5


# ------------------------------------------------------------------ sacar y guardar

## Un toque en su hueco: lo saca, o lo guarda si ya estaba en la mano.
func toggle(id: String) -> void:
	if held == id:
		stow()
	else:
		equip(id)


func equip(id: String) -> bool:
	var kit := FieldKit.of(player)
	if kit == null or kit.carried(id) <= 0 or not _free() or player.weapons.locked:
		return false
	if player.weapons.trigger_held:
		player.weapons.trigger_up()
	player.weapons.weapon().reload_left = 0.0
	held = id
	player.weapons.item = self
	_show(id)
	_raise = 0.0
	Sfx.play("rifle_selector", 0.8, -4.0)
	held_changed.emit()
	return true


func stow() -> void:
	if held == "":
		return
	held = ""
	player.weapons.item = null
	if not is_working():
		_arms_back()
	held_changed.emit()


## El gatillo con un objeto en la mano: lo usa, en quien se tenga delante si es un botiquín y le hace falta.
func use() -> void:
	var who: Node3D = patient_finder.call() if held == "medkit" and patient_finder.is_valid() else null
	start(held, who)


# ------------------------------------------------------------------ usar

func start(id := "medkit", who: Node3D = null) -> bool:
	if not can_use(id, who):
		return false
	using = id
	patient = who
	time = 0.0
	_done = false
	_show(id)
	if held == "":
		_raise = 1.0
	Sfx.play("botiquin_abre", 1.25 if id == "pills" else 1.0, 0.0)
	_pose()
	return true


func stop() -> void:
	if is_working():
		_end()


func _end() -> void:
	time = -1.0
	patient = null
	var kit := FieldKit.of(player)
	if held != "" and (kit == null or kit.carried(held) <= 0):
		stow()
	elif held == "":
		_raise = 0.0
		_arms_back()
	else:
		_show(held)
	finished.emit(_done)


func _arms_back() -> void:
	player.arms.visible = true
	player.arms.swap_timer = FirstPersonArms.SWAP_TIME * 0.5
	if _raise <= 0.0:
		visible = false
		set_process(false)


func _show(id: String) -> void:
	if _right == null:
		_build()
	_seen = id
	_item.mesh = _roll() if is_working() and id == "medkit" else (_injector_mesh(true) if id == "adrenaline" else LootMesh.mesh(id))
	visible = true
	player.arms.visible = false
	set_process(true)


func _process(delta: float) -> void:
	if player.health <= 0.0:
		stop()
		stow()
		_raise = 0.0
		visible = false
		player.arms.visible = false
		set_process(false)
		return
	_raise = move_toward(_raise, 1.0 if held != "" or is_working() else 0.0, delta / DRAW_TIME)
	if not is_working():
		if held == "" and _raise <= 0.0:
			visible = false
			set_process(false)
			return
		if held != "" and FieldKit.of(player).carried(held) <= 0:
			stow()
		_pose()
		return
	if patient and not _in_reach():
		stop()
		return
	time += delta
	if not _done and time >= duration() * SupplyConfig.MEDKIT_AT:
		_apply()
		if not is_working():
			return
	_pose()
	if time >= duration():
		_end()


func _in_reach() -> bool:
	return is_instance_valid(patient) and needs_care(patient) and patient.global_position.distance_to(player.global_position) < SupplyConfig.HEAL_RANGE + 0.8


func _apply() -> void:
	if not FieldKit.of(player).spend(using):
		stop()
		return
	_done = true
	var got := 0.0
	if patient == null:
		match using:
			"medkit": got = player.heal(SupplyConfig.MEDKIT_HEAL)
			"pills": got = player.add_temp_health(SupplyConfig.PILL_HEAL)
			"adrenaline": player.adrenaline = SupplyConfig.ADRENALINE_SECONDS
	Sfx.play("botiquin", 0.85 if using == "adrenaline" else 1.0, 2.0)
	used.emit(using, patient)
	if got > 0.0:
		healed.emit(got)


# ------------------------------------------------------------------ postura

func _pose() -> void:
	player.arms.visible = held == "" and not is_working()
	_wrap.visible = false
	var down := (1.0 - smoothstep(0.0, 1.0, _raise)) * 0.4
	if not is_working():
		_left.visible = false
		_right.transform = _carry(_seen).translated(Vector3(0, -down, 0) + _sway())
		_place_item(_seen)
		return
	_left.visible = using != "pills"
	match using:
		"pills": _pose_pills()
		"adrenaline": _pose_shot()
		_: _pose_bandage()


## El vaivén al andar.
func _sway() -> Vector3:
	var run := clampf(Vector2(player.velocity.x, player.velocity.z).length() / 9.0, 0.0, 1.2) if player.is_on_floor() else 0.0
	var t := player.distance_moved * 1.1
	return Vector3(sin(t) * 0.012, -absf(cos(t)) * 0.014, 0) * run


## La mano derecha con el objeto, quieta.
static func _carry(id: String) -> Transform3D:
	if id == "medkit":
		return Transform3D(Basis.from_euler(Vector3(0.1, 0.3, 0.0)), Vector3(0.17, -0.11, -0.44))
	return Transform3D(Basis.from_euler(Vector3(0.25, 0.35, -0.12)) * Basis(Vector3.BACK, -PI * 0.5), Vector3(0.16, -0.14, -0.42))


## Coloca el objeto dentro del puño: el agarre va a lo largo de X.
func _place_item(id: String) -> void:
	var k: float = SCALES[id]
	var grip := Vector3(0, -0.012, -0.062)
	match id:
		"medkit": _item.transform = Transform3D(Basis().scaled(Vector3.ONE * k), grip - Vector3(0, 0.262 * k, 0))
		"pills": _item.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3.ONE * k), grip + Vector3(0.09 * k, 0, 0))
		_: _item.transform = Transform3D()


## 1 al entrar y al salir, 0 mientras trabaja.
func _edges(t: float) -> float:
	return 1.0 - smoothstep(0.0, 0.2, t) + smoothstep(0.84, 1.0, t)


func _pose_shot() -> void:
	var t := time / duration()
	var hit := SupplyConfig.MEDKIT_AT
	var out := _edges(t)
	# El antebrazo cruza de abajo a la izquierda hacia el centro, con la palma hacia dentro.
	var arm := Basis.from_euler(Vector3(0.12, -0.95, 0.25))
	var wrist := Vector3(0.075, -0.115 - out * 0.34, -REACH)
	_left.transform = Transform3D(arm, wrist)
	# La derecha apunta desde arriba, baja de golpe, aguanta mientras entra y se aparta.
	var stab := smoothstep(hit - 0.09, hit - 0.01, t)
	var off := smoothstep(0.80, 0.9, t)
	var up := lerpf(0.13, 0.0, stab) + off * 0.12 + 0.012 * sin(time * 9.0) * (1.0 - stab)
	var spot := wrist + arm * Vector3(-0.004, 0.026, 0.14)
	var turn := Basis.from_euler(Vector3(0.62, 0.75, 0.0)) * Basis(Vector3.BACK, -PI * 0.5)
	_right.transform = Transform3D(turn, spot + Vector3(off * 0.1, up - out * 0.1, 0.0) - turn * Vector3(0.108, -0.012, -0.062))
	_item.transform = Transform3D()


## Venda: la derecha da vueltas con el rollo alrededor del antebrazo propio, que se va cubriendo. Con otro, las dos manos
## trabajan estiradas hacia él.
func _pose_bandage() -> void:
	var t := time / duration()
	var out := _edges(t)
	var work := smoothstep(0.16, 0.8, t)
	var a := work * TAU * (4.0 if patient else 3.0)
	var arm := Basis.from_euler(Vector3(0.12, -0.95, 0.25))
	var wrist := Vector3(0.075, -0.115 - out * 0.34, -REACH)
	var axis := arm.z
	var side := arm.x
	var up := arm.y
	var spot := wrist + arm * Vector3(0.0, 0.0, 0.09 + 0.09 * work)
	var radius := 0.075
	if patient:
		arm = Basis.from_euler(Vector3(0.55, -0.25, 0.35))
		wrist = Vector3(-0.13, -0.10 - out * 0.4, -0.58)
		_left.transform = Transform3D(arm, wrist + Vector3(0, 0.012 * sin(a), 0))
		spot = Vector3(0.02, -0.06 - out * 0.4, -0.62)
		side = Vector3.RIGHT
		up = Vector3.UP
		radius = 0.055
	else:
		_left.transform = Transform3D(arm, wrist)
		_wrap.visible = work > 0.03
		_wrap.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, maxf(work, 0.05), 1.0)), Vector3(0.0, 0.0, 0.08 + 0.055 * work))
	var turn := Basis.from_euler(Vector3(0.5 + 0.18 * sin(a), 0.6, 0.0))
	var at := spot + (side * cos(a) + up * sin(a)) * radius + up * 0.03
	_right.transform = Transform3D(turn, at + Vector3(0.0, -out * 0.1, 0.03) - turn * Vector3(0, -0.012, -0.075))
	_item.transform = Transform3D(Basis(Vector3.RIGHT, a * 1.5), Vector3(0, -0.012, -0.075))


## El bote sube a la boca, se inclina un par de veces y vuelve.
func _pose_pills() -> void:
	var t := time / duration()
	var lift := smoothstep(0.08, 0.42, t) * (1.0 - smoothstep(0.72, 0.98, t))
	var from := _carry("pills")
	var to := Transform3D(Basis.from_euler(Vector3(1.25 + 0.16 * sin(time * 24.0), 0.15, -0.1)) * Basis(Vector3.BACK, -PI * 0.5), Vector3(0.035, -0.135, -0.24))
	_right.transform = from.interpolate_with(to, lift).translated(Vector3(0, -(1.0 - smoothstep(0.0, 1.0, _raise)) * 0.4, 0))
	_place_item("pills")


func _build() -> void:
	var skin := ProtagonistMesh.worn_skin()
	var light := ProtagonistMesh.light_material()
	_right = Node3D.new()
	add_child(_right)
	ProtagonistMesh.instance(_right, "fp_arm_r", light, skin)
	ProtagonistMesh.instance(_right, "fp_grip_r", light, skin)
	_item = MeshInstance3D.new()
	_item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(_item)
	_left = Node3D.new()
	add_child(_left)
	ProtagonistMesh.instance(_left, "fp_arm_l", light, skin)
	ProtagonistMesh.instance(_left, "fp_open_l", light, skin)
	_wrap = MeshInstance3D.new()
	_wrap.mesh = Kit.cyl(0.05, 0.047, 0.13, 14)
	_wrap.material_override = LootMesh.mat("gauze", Color(0.88, 0.86, 0.80), 0.0, 0.95)
	_wrap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_left.add_child(_wrap)
	_wrap.visible = false


## Rollo de venda, a lo largo del agarre.
static func _roll() -> ArrayMesh:
	if _roll_mesh == null:
		_roll_mesh = ArrayMesh.new()
		for part: Array in [[LootMesh.mat("gauze", Color(0.88, 0.86, 0.80), 0.0, 0.95), [[0.036, 0.0], [0.035, 0.029], [-0.035, 0.029], [-0.036, 0.0]]],
				[LootMesh.mat("red", Color(0.82, 0.08, 0.07), 0.0, 0.5, 0.25), [[0.006, 0.0], [0.005, 0.0298], [-0.005, 0.0298], [-0.006, 0.0]]]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			HammerHands._lathe(st, part[1], Transform3D(), Vector2.ONE)
			st.commit(_roll_mesh)
			_roll_mesh.surface_set_material(_roll_mesh.get_surface_count() - 1, part[0])
	return _roll_mesh


## Inyector: cuerpo blanco torneado con anillo rojo, ventana del líquido, botón arriba y boquilla abajo (+X).
static func _injector_mesh(shot := false) -> ArrayMesh:
	if shot and _shot_mesh:
		return _shot_mesh
	if not shot and _injector:
		return _injector
	var at := Transform3D(Basis(), Vector3(0, -0.012, -0.062))
	var out := ArrayMesh.new()
	var body := LootMesh.mat("adrena", Color(0.95, 0.76, 0.10), 0.0, 0.4, 0.15) if shot else LootMesh.mat("white", Color(0.86, 0.87, 0.84), 0.0, 0.45)
	var trim := LootMesh.mat("dark", Color(0.12, 0.13, 0.13), 0.3, 0.5) if shot else LootMesh.mat("red", Color(0.82, 0.08, 0.07), 0.0, 0.5, 0.25)
	var serum := LootMesh.mat("adrena2", Color(1.0, 0.45, 0.15), 0.0, 0.2, 0.9) if shot else LootMesh.mat("serum", Color(0.45, 0.95, 0.75), 0.0, 0.2, 0.9)
	for part: Array in [
			[body, [[0.078, 0.0], [0.077, 0.013], [0.03, 0.0165], [-0.06, 0.0165], [-0.066, 0.012], [-0.067, 0.0]]],
			[trim, [[0.066, 0.0], [0.065, 0.0162], [0.052, 0.0170], [0.051, 0.0]]],
			[trim, [[-0.066, 0.0], [-0.0665, 0.0095], [-0.088, 0.0095], [-0.092, 0.0]]],
			[serum, [[0.046, 0.0], [0.045, 0.0172], [0.034, 0.0174], [0.033, 0.0]]],
			[LootMesh.mat("steel", Color(0.62, 0.64, 0.66), 0.8, 0.3), [[0.108, 0.0], [0.107, 0.0045], [0.092, 0.0055], [0.090, 0.0095], [0.077, 0.0105], [0.076, 0.0]]]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		HammerHands._lathe(st, part[1], at, Vector2.ONE)
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, part[0])
	if shot:
		_shot_mesh = out
	else:
		_injector = out
	return out
