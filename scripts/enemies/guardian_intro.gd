class_name GuardianIntro
extends RefCounted
## Presentación del Guardián Serpentino en el Templo de la Serpiente. Solo la primera vez.
##
##   1 ENTRADA    la sala, limpia y en silencio.
##   2 DESAGÜES   sale veneno por los ocho a la vez y se extiende por el suelo. No hace daño.
##   3 PRESENCIA  escamas detrás de un pilar; la cámara va hacia allí.
##   4 APARICIÓN  sale despacio y la cámara lo recorre de los pies a la cabeza.
##   5 AMENAZA    alza el brazo de veneno y ruge.
##   6 COMBATE    te mira, se pone en guardia, aparece su barra y vuelves a mandar tú.
##
## Mientras la cámara está fuera, jugador y mandos quedan en pausa. cancel() lo devuelve todo a su sitio
## pase lo que pase (reiniciar, salir al menú).

enum Step { ENTRADA, DESAGUES, PRESENCIA, APARICION, AMENAZA, COMBATE }

const TIMES := [2.4, 4.4, 2.4, 3.8, 2.5, 1.7]
const WALK := 2.9                 # metros por segundo al salir

const FLOOD := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 drains[8];
uniform float spread = 0.0;   // metros que ha avanzado desde cada desague
uniform float fade = 1.0;
uniform float clock = 0.0;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float d = 1e4;
	for (int i = 0; i < 8; i++) { d = min(d, distance(w, drains[i])); }
	d += sin(w.x * 0.9 + sin(w.y * 0.7) * 1.7) * 0.8 + sin(w.y * 1.6 + w.x * 0.4) * 0.45;
	float on = 1.0 - smoothstep(spread - 0.25, spread, d);
	float shore = on * smoothstep(spread - 1.1, spread - 0.2, d);
	float swirl = sin(w.x * 1.1 + sin(w.y * 0.9 + clock) * 1.6) * sin(w.y * 1.3 - clock * 0.8 + sin(w.x * 0.7) * 1.4);
	vec3 c = mix(vec3(0.1, 0.26, 0.02), vec3(0.4, 0.72, 0.05), 0.5 + 0.5 * swirl);
	c = mix(c, vec3(0.85, 1.0, 0.3), shore * 0.8);
	ALBEDO = c;
	ALPHA = on * 0.8 * fade;
}"

static var _shader: Shader

var step := Step.ENTRADA
var t := 0.0
var time := 0.0                   # duración real (pruebas)
var done := false
var bar := false                  # ya se ve la barra de vida
var pose := "quieto"
var spouts := 0                   # desagües expulsando veneno a la vez (pruebas)
var spread := 0.0

var _e: GuardianSerpentino
var _stage: Dictionary
var _hide := Vector3.ZERO
var _out := Vector3.ZERO
var _front := Vector3.BACK      # desde dónde lo mira la cámara
var _floor := 0.0
var _cam: Camera3D
var _from := Transform3D.IDENTITY
var _flood: MeshInstance3D
var _layer: CanvasLayer
var _hidden: Array[CanvasItem] = []
var _hud: Hud
var _near := Vector3.ZERO         # el desagüe más cercano al jugador


func _init(boss: GuardianSerpentino, stage: Dictionary) -> void:
	_e = boss
	_stage = stage
	_floor = stage["floor"]
	_hide = stage["hide"]
	_out = stage["out"]
	_front = (stage["front"] as Vector3).normalized()
	var p := _e.player.global_position
	if Vector2(p.x - _out.x, p.z - _out.z).length() < 9.0 or Vector2(p.x - _hide.x, p.z - _hide.z).length() < 6.0:
		_hide = stage["hide_far"]
		_out = stage["out_far"]
		_front = (stage["front_far"] as Vector3).normalized()
	_e.global_position = _hide + Vector3(0, 0.05, 0)
	_e.visual.visible = false
	_near = stage["drains"][0]
	for d: Vector3 in stage["drains"]:
		if absf(d.distance_to(p) - 7.0) < absf(_near.distance_to(p) - 7.0):
			_near = d
	_film()


func _go(next: Step) -> void:
	step = next
	t = 0.0
	_from = _cam.global_transform
	match next:
		Step.DESAGUES:
			_open_drains()
		Step.PRESENCIA:
			Sfx.play("guard_scales", 0.8, 3.0)
		Step.APARICION:
			_e.visual.visible = true
			_e.rotation.y = _yaw_to(_out - _hide)
		Step.AMENAZA:
			pose = "amenaza"
			Sfx.play("guard_gurgle", 0.6, 2.0)
		Step.COMBATE:
			pose = "combate"
			bar = true
			Sfx.play("guard_hiss", 0.7, 2.0)
			_drain_away()


func advance(delta: float) -> void:
	var before := t
	t += delta
	time += delta
	var k := clampf(t / float(TIMES[step]), 0.0, 1.0)
	var every := func(s: float) -> bool: return floorf(before / s) != floorf(t / s)
	_e.velocity.x = 0.0
	_e.velocity.z = 0.0
	match step:
		Step.ENTRADA:
			# de tus ojos a una vista de la sala entera
			_cam.global_transform = _from.interpolate_with(_wide(0.0), smoothstep(0.25, 1.0, k))
		Step.DESAGUES:
			_pour(delta)
			if every.call(0.16):
				Sfx.play("guard_bubble", randf_range(0.7, 1.3), -6.0)
			if k < 0.36:
				_cam.global_transform = _close(k / 0.36)
			else:
				_cam.global_transform = _wide((k - 0.36) / 0.64)
		Step.PRESENCIA:
			_pour(delta)
			if every.call(0.75):
				Sfx.play("guard_scales", randf_range(0.6, 0.9), 2.0)
				Sfx.play("stomp", 0.6, -8.0)
				_e.player.add_shake(0.05)
			_cam.global_transform = _from.interpolate_with(_stalk(k), smoothstep(0.0, 0.55, k))
		Step.APARICION:
			_pour(delta)
			var to := _out - _e.global_position
			to.y = 0.0
			if to.length() > 0.25:
				_e.burst_move = true
				_e.velocity.x = to.normalized().x * WALK
				_e.velocity.z = to.normalized().z * WALK
				_e.face(to.normalized(), delta * 3.0)
			else:
				_e.face(_front, delta * 2.5)
			if every.call(0.62):
				Sfx.play("stomp", 0.75, -3.0)
				Sfx.play("guard_scales", 1.0, -4.0)
			_cam.global_transform = _portrait(k)
		Step.AMENAZA:
			_pour(delta)
			_e.face(_front, delta * 3.0)
			if before < 0.75 and t >= 0.75:
				Sfx.play("guard_roar", 0.6, 5.0)
				Sfx.play("guard_roar", 0.9, 0.0)
				for i in 6:
					var a := TAU * i / 6.0
					Fx.instance.burst(_e.global_position + Vector3(sin(a) * 1.8, 1.0 + i * 0.5, cos(a) * 1.8), GuardianSerpentino.VENOM_GLOW, 5, 6.0)
			_cam.global_transform = _from.interpolate_with(_threat(k), smoothstep(0.0, 0.3, k))
			if t > 0.75 and t < 2.0:
				_cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.05
		Step.COMBATE:
			_pour(delta)
			_e.face(_to_player(), delta * 4.0)
			_aim_player()
			_cam.global_transform = _from.interpolate_with(_e.player.camera.global_transform, smoothstep(0.35, 1.0, k))
	if k >= 1.0:
		if step == Step.COMBATE:
			_finish()
		else:
			_go((step + 1) as Step)


# ------------------------------------------------------------------ planos

func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _to_player() -> Vector3:
	var d := _e.player.global_position - _e.global_position
	d.y = 0.0
	return d.normalized()


func _look(from: Vector3, at: Vector3) -> Transform3D:
	# Que no se meta en una pared.
	var h := _e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, from, WeaponController.LAYER_WORLD))
	if not h.is_empty():
		from = at.lerp(h["position"], 0.92)
	return Transform3D(Basis.looking_at(at - from, Vector3.UP), from)


## La sala entera, desde lo alto.
func _wide(k: float) -> Transform3D:
	var a: Vector3 = _stage["wide"]
	return Transform3D(Basis.looking_at((_stage["wide_at"] as Vector3) - a, Vector3.UP), a + Vector3(-k * 2.5, -k * 0.8, 0))


## Un desagüe de cerca, con los demás al fondo.
func _close(k: float) -> Transform3D:
	var c := (_stage["wide_at"] as Vector3) - _near
	c.y = 0.0
	c = c.normalized()
	return _look(_near - c * (4.6 - k * 0.6) + c.cross(Vector3.UP) * 1.6 + Vector3(0, 1.5 + k * 0.4, 0), _near + c * 1.5 + Vector3(0, 0.6, 0))


## Hacia el pilar tras el que se mueve algo.
func _stalk(k: float) -> Transform3D:
	return _look(_out + _front * (10.0 - k * 2.5) + Vector3(0, 2.2, 0), _hide.lerp(_out, 0.25) + Vector3(0, 2.4, 0))


## De los pies a la cabeza, desde abajo: enorme.
func _portrait(k: float) -> Transform3D:
	var front := _front
	var side := front.cross(Vector3.UP)
	var at := _e.global_position
	var from := _out + front * lerpf(7.6, 6.6, k) + side * lerpf(-2.4, 1.6, k) + Vector3(0, lerpf(0.9, 1.5, k), 0)
	return _look(from, at + Vector3(0, lerpf(1.0, 3.4, smoothstep(0.2, 0.9, k)), 0))


func _threat(k: float) -> Transform3D:
	var d := _front
	return _look(_e.global_position + d * (7.8 - k * 0.8) + d.cross(Vector3.UP) * 1.6 + Vector3(0, 1.4, 0), _e.global_position + Vector3(0, 3.7, 0))


func _aim_player() -> void:
	var pl := _e.player
	var d := _e.global_position + Vector3(0, 2.4, 0) - pl.camera.global_position
	pl.yaw = atan2(-d.x, -d.z)
	pl.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6)
	pl._apply_rotation()


# ------------------------------------------------------------------ veneno de los desagües

## Todos a la vez. Es solo dibujo: aquí el veneno no hace daño.
func _open_drains() -> void:
	Sfx.play("guard_flood", 0.7, 4.0)
	var list := PackedVector2Array()
	for d: Vector3 in _stage["drains"]:
		list.append(Vector2(d.x, d.z))
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLOOD
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("drains", list)
	var room: Rect2 = _stage["room"]
	var plane := PlaneMesh.new()
	plane.size = room.size
	_flood = MeshInstance3D.new()
	_flood.mesh = plane
	_flood.material_override = m
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flood.top_level = true
	_e.add_child(_flood)
	_flood.global_position = Vector3(room.get_center().x, _floor + 0.1, room.get_center().y)
	(_stage["flood"] as Callable).call(true)


func _pour(delta: float) -> void:
	# deprisa al salir y cada vez más despacio al extenderse
	spread = minf(spread + delta * lerpf(2.6, 0.7, clampf(spread / 9.0, 0.0, 1.0)), 11.0)
	var m := _flood.material_override as ShaderMaterial
	m.set_shader_parameter("spread", spread)
	m.set_shader_parameter("clock", time)
	# los surtidores: los mismos tubos de la Erupción
	var drains: Array = _stage["drains"]
	spouts = 0
	for i in mini(drains.size(), GuardianHazards.MAX_COLUMNS):
		var tube: Node3D = _e.venom._columns[i]["tube"]
		tube.visible = true
		spouts += 1
		var h := 1.5 * minf(time - float(TIMES[0]), 1.0) * (1.0 + 0.22 * sin(time * 7.0 + i * 1.9))
		tube.global_transform = Transform3D(Basis.from_scale(Vector3(0.85, maxf(h, 0.05), 0.85)), (drains[i] as Vector3) + Vector3(0, 0.05, 0))
	_e.venom._wall_mat.set_shader_parameter("clock", time)
	if Fx.instance and randf() < 0.35:
		Fx.instance.burst((drains[randi() % drains.size()] as Vector3) + Vector3(0, 1.2, 0), GuardianSerpentino.VENOM_GLOW, 3, 4.0)


## Al empezar el combate el veneno se escurre: la arena vuelve a estar limpia.
func _drain_away() -> void:
	var m := _flood.material_override as ShaderMaterial
	var tw := _flood.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, 2.2)
	tw.tween_callback(_flood.queue_free)


# ------------------------------------------------------------------ cámara y mandos

func _film() -> void:
	var pl := _e.player
	pl.weapons.trigger_up()
	pl.move_input = Vector2.ZERO
	pl.velocity = Vector3.ZERO
	_from = pl.camera.global_transform
	pl.visible = false
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_e.add_child(_cam)
	_cam.top_level = true
	_cam.global_transform = _from
	_cam.make_current()
	var main := pl.get_parent()
	_hud = main.get("hud") if main and "hud" in main else null
	if _hud:
		# Solo lo que se ve encima del juego: la pausa sigue funcionando.
		_hud.router.set_enabled(false)
		for c in _hud.get_children():
			if c is CanvasItem and c.visible and not c in [_hud.pause_panel, _hud.settings_panel, _hud.edit_panel, _hud.combat]:
				c.visible = false
				_hidden.append(c)
	_layer = CanvasLayer.new()
	_layer.layer = 5
	_e.add_child(_layer)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if i == 0 else 0.91
		b.anchor_bottom = 0.09 if i == 0 else 1.0
		_layer.add_child(b)


func _finish() -> void:
	_release()
	done = true


func _release() -> void:
	for c in _e.venom._columns:
		(c["tube"] as Node3D).visible = false
	_e.visual.visible = true
	var pl := _e.player
	if is_instance_valid(pl):
		pl.process_mode = Node.PROCESS_MODE_INHERIT
		pl.visible = true
		if pl.is_inside_tree():
			pl.camera.make_current()
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	if is_instance_valid(_hud):
		_hud.router.set_enabled(true)
	if is_instance_valid(_layer):
		_layer.queue_free()
	if is_instance_valid(_cam):
		_cam.queue_free()


## Se corta a medias (reiniciar, salir): la sala vuelve a quedar limpia para la próxima vez.
func cancel() -> void:
	if done:
		return
	_release()
	if is_instance_valid(_flood):
		_flood.queue_free()
	(_stage["flood"] as Callable).call(false)
	done = true
