class_name SpectatorView
extends TouchControl
## Modo espectador: mientras el jugador de este móvil está muerto, la cámara sigue a un compañero en pie. Arrastrar gira
## alrededor de él y el botón SIGUIENTE cambia de compañero. No puede disparar, moverse ni interactuar.

const DISTANCE := 3.4
const HEIGHT := 1.75

var squad: ZombieSquad
var me: PlayerDown
var watched: PlayerDown
var camera: Camera3D


func setup(p_squad: ZombieSquad, p_me: PlayerDown) -> void:
	squad = p_squad
	me = p_me
	name = "spectator"
	visible = false
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = 75.0
	camera.near = 0.08
	camera.far = 900.0
	add_child(camera)
	me.died.connect(start)
	me.respawned.connect(stop)
	squad.member_downed.connect(func(_m: PlayerDown) -> void: _keep())
	squad.member_died.connect(func(_m: PlayerDown) -> void: _keep())


func active() -> bool:
	return visible


func start() -> void:
	watched = null
	next()
	if watched == null:
		return                         # no queda nadie: la partida ha terminado
	visible = true
	me.hud.router.controls.push_front(self)
	_place()
	camera.current = true


func stop() -> void:
	if not visible:
		return
	visible = false
	finger = -1
	me.hud.router.controls.erase(self)
	me.player.camera.current = true


## El siguiente compañero en pie; si no hay, uno abatido que aún espere ayuda.
func next() -> void:
	var from := squad.members.find(watched)
	for wanted: bool in [true, false]:
		for i in squad.members.size():
			var m := squad.members[(from + 1 + i + squad.members.size()) % squad.members.size()]
			if m != me and (m.standing() if wanted else m.down):
				watched = m
				queue_redraw()
				return


func _keep() -> void:
	if visible and (watched == null or not watched.standing()):
		next()


func _process(_delta: float) -> void:
	if visible:
		_place()


## Detrás del compañero, sin meterse en las paredes. La dirección es la de la mirada del propio jugador.
func _place() -> void:
	if not is_instance_valid(watched) or not is_instance_valid(watched.player):
		next()
		return
	var turn := Basis(Vector3.UP, me.player.yaw) * Basis(Vector3.RIGHT, clampf(me.player.pitch, -1.2, 0.6))
	var at := watched.player.global_position + Vector3(0, HEIGHT if watched.standing() else 0.7, 0)
	var to := at + turn * Vector3(0.35, 0.15, DISTANCE)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, to, WeaponController.LAYER_WORLD))
	if not hit.is_empty():
		to = at.lerp(hit["position"], 0.88)
	camera.global_transform = Transform3D(turn, to)


# ------------------------------------------------------------------ botón SIGUIENTE

func _button() -> Rect2:
	var s := Vector2(unit * 0.44, unit * 0.11)
	return Rect2(Vector2(screen.x * 0.5 - s.x * 0.5, screen.y * 0.89 - s.y * 0.5), s)


func _others() -> int:
	return squad.members.filter(func(m: PlayerDown) -> bool: return m != me and not m.dead).size()


func hit_test(pos: Vector2) -> bool:
	return visible and _others() > 1 and _button().has_point(pos)


func touch_down(index: int, _pos: Vector2) -> void:
	finger = index
	next()


func touch_up(_index: int, _pos: Vector2) -> void:
	finger = -1


func _draw() -> void:
	if not visible or _others() < 2:
		return
	var r := _button()
	draw_rect(r, Color(0.05, 0.03, 0.03, 0.75))
	draw_rect(r, UiTheme.AMBER, false, maxf(2.0, unit * 0.003))
	var f := UiTheme.bold_font()
	var fs := int(unit * 0.04)
	draw_string(f, Vector2(r.position.x, r.get_center().y + fs * 0.35), "SIGUIENTE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color.WHITE)
