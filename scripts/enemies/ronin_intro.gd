class_name RoninIntro
extends RefCounted
## Entrada del Ronin carmesí.
##
## Primera vez (cinemática, la cámara se va del jugador unos 5 s): el Samurái infernal está de
## rodillas, a punto de morir; un destello lo atraviesa; el Ronin ya está delante de él; el Samurái se
## parte por la mitad; su sangre cae y corre por el suelo como un río; la cámara presenta al Ronin.
## Ya vista: lo mismo en el sitio, sin quitarte la cámara. Al reintentar (sin Samurái): aparece y listo.
##
## Mientras la cámara está fuera, jugador y mandos quedan en pausa y nadie puede hacerte daño. cancel()
## lo devuelve todo a su sitio pase lo que pase (reiniciar, salir al menú).

const KNEEL := 1.15               # el Samurái cae de rodillas; todavía mandas tú
const DYING := 1.0                # plano del Samurái antes del destello
const STILL := 0.85               # silencio entre el destello y el corte
const SPLIT := 1.3                # se abre y la sangre corre
const PORTRAIT := 1.7             # plano del Ronin
const SHORT_WAIT := 0.5
const SHORT_END := 1.5
const DIRECT := 1.1               # sin Samurái

enum Step { KNEEL, DYING, STILL, SPLIT, PORTRAIT, DIRECT, DONE }

var step := Step.KNEEL
var t := 0.0
var done := false
var full := false
var filming := false              # la cámara está fuera del jugador
var camera_time := 0.0
var victim: SamuraiInfernal
var halves: Array[Node3D] = []

var _e: RoninCarmesi
var _spot := Vector3.ZERO
var _front := Vector3.FORWARD
var _side := Vector3.RIGHT
var _jobs: Array = []             # piezas del Samurái por cortar
var _parts := {}                  # lado -> {material: SurfaceTool}
var _cut := Transform3D.IDENTITY
var _cam: Camera3D
var _cam_a := Transform3D.IDENTITY
var _layer: CanvasLayer
var _flash: ColorRect
var _bars: Array[ColorRect] = []
var _streak: MeshInstance3D
var _hidden: Array[CanvasItem] = []
var _hud: Hud


func _init(boss: RoninCarmesi, seen: bool) -> void:
	_e = boss
	victim = SamuraiInfernal.fallen if is_instance_valid(SamuraiInfernal.fallen) else null
	SamuraiInfernal.fallen = null
	full = victim != null and not seen
	_e._vanish()
	if victim == null:
		step = Step.DIRECT


func _go(next: Step) -> void:
	step = next
	t = 0.0


func advance(delta: float) -> void:
	t += delta
	if filming:
		camera_time += delta
	if step in [Step.DYING, Step.STILL] and not is_instance_valid(victim):
		_finish()
		return
	match step:
		Step.KNEEL:
			if not is_instance_valid(victim):
				_go(Step.DIRECT)
				return
			victim.death_time = 60.0          # hasta que se parta, no se va
			if t >= KNEEL:
				_choose_spot()
				_start_cut()
				if full:
					_film()
				_go(Step.DYING)
		Step.DYING:
			_slice(7)
			_frame_victim(t / DYING)
			if t >= (DYING if full else SHORT_WAIT) and _jobs.is_empty():
				_strike()
				_go(Step.STILL)
		Step.STILL:
			_flash_fade()
			_frame_victim(1.0)
			if t > 0.4:
				_e.model.rate = 4.0
				_e.model.pose = "baja"
			if t >= (STILL if full else 0.4):
				_split()
				_go(Step.SPLIT)
		Step.SPLIT:
			_flash_fade()
			_fall(t)
			_frame_victim(1.0)
			_bleed(t)
			if full and t >= SPLIT:
				_e.model.pose = "calma"
				Sfx.play("ronin_bell", 1.0, 3.0)
				_go(Step.PORTRAIT)
			elif not full and t >= SHORT_END:
				_finish()
		Step.PORTRAIT:
			_fall(t + SPLIT)
			_frame_ronin(t / PORTRAIT)
			if t >= PORTRAIT:
				_finish()
		Step.DIRECT:
			if _e.vanished:
				var stand: Vector3 = RoninCarmesi.stage.get("stand", _e.global_position)
				stand.y = _e.floor_y + 0.02
				var s := _e._free_spot(stand, stand)
				_e._appear(s if s != Vector3.INF else stand)
				_e._smoke(_e.global_position)
				_e.model.pose = "calma"
				_e.model.update(0.0, true)
				_e.hazards.spill(_e.global_position - _e.flat_to_player() * 4.0, true)
				Sfx.play("ronin_flash", 1.0, 0.0)
			if t >= DIRECT:
				_finish()


# ------------------------------------------------------------------ sitio

## Delante del Samurái, hacia el jugador si se puede; nunca encima de él.
func _choose_spot() -> void:
	var at := victim.global_position
	at.y = _e.floor_y
	var to := _e.player.global_position - at
	to.y = 0.0
	var toward := to.normalized() if to.length() > 0.3 else -victim.global_basis.z
	var best := -INF
	_spot = at + toward * 3.6
	_front = toward
	for i in 12:
		var d := toward.rotated(Vector3.UP, TAU * i / 12.0)
		var s := _e._free_spot(at + d * 3.6, at)
		if s == Vector3.INF:
			continue
		var room := _open(at, d, 11.0)
		var v := d.dot(toward) * 1.5 + room * 0.35
		var gap := s.distance_to(_e.player.global_position)
		if gap < 4.0:
			v -= (4.0 - gap) * 1.5
		if v > best:
			best = v
			_spot = s
			_front = d
	_side = _front.cross(Vector3.UP)
	if _open(at + _front * 4.0, -_side, 5.0) > _open(at + _front * 4.0, _side, 5.0):
		_side = -_side


func _open(from: Vector3, dir: Vector3, far: float) -> float:
	var up := Vector3(0, 1.4, 0)
	var h := _e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, from + up + dir * far, WeaponController.LAYER_WORLD))
	return far if h.is_empty() else (from + up).distance_to(h["position"])


# ------------------------------------------------------------------ cámara

func _film() -> void:
	filming = true
	var pl := _e.player
	pl.weapons.trigger_up()
	pl.move_input = Vector2.ZERO
	pl.velocity = Vector3.ZERO
	pl.visible = false
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_e.add_child(_cam)
	_cam.top_level = true
	_frame_victim(0.0)
	_cam.make_current()
	var main := pl.get_parent()
	_hud = main.get("hud") if main and "hud" in main else null
	if _hud:
		# Solo lo que se ve encima del juego: la pausa sigue funcionando.
		_hud.router.set_enabled(false)
		for c in _hud.get_children():
			if c is CanvasItem and c.visible and not c in [_hud.pause_panel, _hud.settings_panel, _hud.edit_panel]:
				c.visible = false
				_hidden.append(c)
	_screen()
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if i == 0 else 0.89
		b.anchor_bottom = 0.11 if i == 0 else 1.0
		_layer.add_child(b)
		_bars.append(b)


func _screen() -> void:
	if _layer:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 5
	_e.add_child(_layer)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	_layer.add_child(_flash)


func _look(from: Vector3, at: Vector3) -> Transform3D:
	# Que no se meta en una pared.
	var h := _e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, from, WeaponController.LAYER_WORLD))
	if not h.is_empty():
		from = at.lerp(h["position"], 0.92)
	return Transform3D(Basis.looking_at(at - from, Vector3.UP), from)


## El Samurái de rodillas y, delante, el sitio donde aparecerá el Ronin.
func _frame_victim(k: float) -> void:
	if _cam == null:
		return
	var base := _spot - _front * 3.6
	var from := base + _front * (9.6 - 0.8 * k) + _side * (4.0 - 0.6 * k) + Vector3(0, 1.5, 0)
	_cam_a = _look(from, base + _front * 1.6 + Vector3(0, 1.7, 0))
	_cam.global_transform = _cam_a


## De ese plano a su cara, bajo el sombrero.
func _frame_ronin(k: float) -> void:
	if _cam == null:
		return
	var head := _spot + Vector3(0, 2.25, 0)
	var b := _look(_spot + _front * 3.1 + _side * 1.2 + Vector3(0, 1.45, 0), head)
	_cam.global_transform = _cam_a.interpolate_with(b, smoothstep(0.0, 0.65, k))
	_e.set_glow(_e.model.eye_mat, Color(1, 0.04, 0.03) * (1.0 + 2.5 * smoothstep(0.5, 0.75, k) * (1.0 - smoothstep(0.85, 1.0, k))))


## Devuelve la cámara y los mandos. Te deja mirando al Ronin, que es lo que tienes delante.
func _unfilm() -> void:
	if not filming:
		return
	filming = false
	var pl := _e.player
	if is_instance_valid(pl):
		pl.process_mode = Node.PROCESS_MODE_INHERIT
		pl.visible = true
		if pl.is_inside_tree():
			var d := _e.global_position + Vector3(0, 1.6, 0) - pl.camera.global_position
			if not _e.is_queued_for_deletion() and Vector2(d.x, d.z).length() > 0.5:
				pl.yaw = atan2(-d.x, -d.z)
				pl.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6)
				pl._apply_rotation()
			pl.camera.make_current()
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	if is_instance_valid(_hud):
		_hud.router.set_enabled(true)
	for b in _bars:
		b.queue_free()
	_bars.clear()
	if is_instance_valid(_cam):
		_cam.queue_free()
	_cam = null


# ------------------------------------------------------------------ el corte

## Un parpadeo: la pantalla se enciende, una línea cruza al Samurái y el Ronin ya está ahí.
func _strike() -> void:
	_screen()
	_flash.color = Color(1, 0.94, 0.92, 0.95 if full else 0.5)
	_e._appear(_spot, _spot + _front)
	_e._tint(1.0)                      # el destello se lleva el rojo de la sala
	_e.model.pose = "iai_fin"
	_e.model.update(0.0, true)
	Sfx.play("ronin_flash", 1.2, 5.0)
	Sfx.play("ronin_cut", 1.3, 4.0)
	_streak = MeshInstance3D.new()
	_streak.mesh = Enemy.box(Vector3(6.5, 0.05, 0.05))
	_streak.material_override = RoninHazards._wire
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak.top_level = true
	_e.add_child(_streak)
	_streak.global_transform = Transform3D(_cut.basis, _cut.origin)


func _flash_fade() -> void:
	var a := _flash.color.a
	if a > 0.0:
		_flash.color.a = maxf(a - _e.get_physics_process_delta_time() * 6.0, 0.0)
	if is_instance_valid(_streak):
		_streak.scale = Vector3(1, maxf(1.0 - t * 4.0, 0.02), 1)
		if t > 0.25 or step != Step.STILL:
			_streak.queue_free()


## Plano del corte: por la cintura, en diagonal, visto desde el Ronin. Las piezas del modelo se parten
## con LimbCutter unas pocas por fotograma (_slice) mientras sigue entero a la vista.
func _start_cut() -> void:
	victim.hold_pose = true
	var tilt := Basis(_front, deg_to_rad(24.0))
	var x := tilt * _front.cross(Vector3.UP)
	var y := tilt * Vector3.UP
	_cut = Transform3D(Basis(x, y, x.cross(y)), victim.global_position + Vector3(0, 1.75, 0))
	_parts = {"up": {}, "down": {}}
	for mi: MeshInstance3D in victim.visual.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.mesh:
			_jobs.append(mi)


func _slice(n: int) -> void:
	var inv := _cut.affine_inverse()
	for i in n:
		if _jobs.is_empty():
			return
		var mi: MeshInstance3D = _jobs.pop_back()
		if not is_instance_valid(mi):
			continue
		var s := LimbCutter.split(mi.mesh, inv * mi.global_transform, 0.0)
		for side: String in ["up", "down"]:
			if s[side]:
				_collect(side, mi.material_override, s[side])
			var lid := LimbCutter.cap(s["rim"], -1.0 if side == "up" else 1.0, LimbCutter.flesh_color())
			if lid:
				_collect(side, LimbCutter.cut_material(), lid)


func _collect(side: String, mat: Material, mesh: Mesh) -> void:
	if mesh.get_surface_count() == 0:
		return
	if not _parts[side].has(mat):
		_parts[side][mat] = SurfaceTool.new()
	(_parts[side][mat] as SurfaceTool).append_from(mesh, 0, Transform3D.IDENTITY)


func _split() -> void:
	for side: String in ["up", "down"]:
		var mesh := ArrayMesh.new()
		for mat: Material in _parts[side]:
			(_parts[side][mat] as SurfaceTool).commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.top_level = true
		_e.add_child(mi)
		mi.global_transform = _cut
		halves.append(mi)
	_parts = {}
	victim.queue_free()
	Sfx.play("sever_flesh", 0.6, 4.0)
	Sfx.play("ronin_burst", 0.7, 3.0)
	_e.hazards.spill(_floor(_cut.origin))
	var g := Gore.instance
	if g:
		g.flash("blood", Gore.SLASH, _cut.origin, _cut.basis.x, 4.5, 0.35)
		_spray(44)


func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, _e.floor_y, p.z)


func _spray(n: int) -> void:
	var g := Gore.instance
	for i in roundi(n * Settings.effects_factor()):
		var from := _cut * Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.4, 0.4))
		g.drop(from, g._cone(_cut.basis.y + _front * 0.25, 0.5) * randf_range(3.0, 9.5), g._blood_color(), randf_range(0.1, 0.22), randf_range(0.5, 1.0))
	for i in 2:
		g.fling("blood", _cut.origin, g._cone(Vector3.DOWN + _front * 0.7, 0.8), randf_range(1.4, 2.6), 6.0)


func _bleed(at: float) -> void:
	if Gore.instance and at < 1.1 and fmod(at, 0.07) < _e.get_physics_process_delta_time():
		_spray(int(16 * (1.1 - at)) + 2)


## La mitad de arriba resbala por el corte y vuelca; la de abajo se vence hacia atrás.
func _fall(at: float) -> void:
	if halves.size() < 2 or not is_instance_valid(halves[0]):
		return
	var slide := minf(at * at * 2.2, 0.75)
	var drop := clampf((at - 0.5) / 0.55, 0.0, 1.0)
	drop *= drop
	var up := _cut
	up.origin -= _cut.basis.x * slide
	up.origin += Vector3.DOWN * (_cut.origin.y - _e.floor_y - 0.55) * drop - _cut.basis.x * drop * 0.7
	up.basis = Basis(_front, 1.45 * drop) * up.basis
	halves[0].global_transform = up
	var k := clampf((at - 0.8) / 0.7, 0.0, 1.0)
	k = k * k
	var low := _cut
	var foot := _floor(_cut.origin) - _front * 0.5
	var r := Basis(_side, -0.9 * k * signf(_side.dot(_front.cross(Vector3.UP))))
	low.origin = foot + r * (_cut.origin - foot)
	low.basis = r * _cut.basis
	halves[1].global_transform = low


# ------------------------------------------------------------------ final

func _finish() -> void:
	if done:
		return
	_e.set_glow(_e.model.eye_mat, Color(1, 0.04, 0.03))
	if _e.vanished:
		var s := _e._free_spot(_e.global_position, _e.global_position)
		_e._appear(s if s != Vector3.INF else _e.global_position)
	if _e.hazards.river == RoninHazards.River.NONE:
		_e.hazards.spill(_floor(_e.global_position), true)
	# Los restos se quedan un rato y se hunden en su propia sangre.
	for h in halves:
		var tw := _e.create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(h, "global_position:y", _e.floor_y - 3.0, 4.0)
		tw.tween_callback(h.queue_free)
	_clean()
	done = true
	step = Step.DONE


func _clean() -> void:
	_unfilm()
	if is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	if is_instance_valid(_streak):
		_streak.queue_free()


## El jefe desaparece a media entrada (reiniciar, salir).
func cancel() -> void:
	if is_instance_valid(victim):
		victim.queue_free()
	_clean()
	done = true
