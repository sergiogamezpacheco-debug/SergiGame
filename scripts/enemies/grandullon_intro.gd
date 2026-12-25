class_name GrandullonIntro
extends RefCounted
## Presentación del Grandullón en su trono: sentado y apagado, se levanta, parpadea, busca al
## jugador, lo encuentra, ruge y empieza el combate. No toca nada de su manera de pelear: mientras
## dura, el jefe sigue en su estado INTRO (no ataca ni recibe daño) y al acabar pasa a STALK.
## El jugador conserva el control y la cámara todo el tiempo.
##
## El nivel prepara el escenario en Grandullon.stage:
##   seat   dónde tiene los pies sentado      stand  adónde llega al levantarse
##   yaw    hacia dónde mira                  room   la secuencia empieza al entrar aquí

enum Step { SEATED, RISE, WALK, EYES, SEARCH, LOCK, ROAR, DONE }

const SEATED_TIME := 2.4
const RISE_TIME := 3.4
const WALK_SPEED := 1.5
const EYES_TIME := 2.1
const SIDE_TIME := 1.5            # lo que tarda en mirar hacia un lado
const LOCK_TIME := 0.9
const ROAR_TIME := 2.0
const LOOK := 1.0                 # giro de la cabeza, en radianes (y TWIST más con el torso)
const TWIST := 0.28
const SIGHT_ANGLE := 0.55         # medio ángulo de lo que ve
const NEAR := 9.0                 # más cerca lo nota aunque no lo mire, si no hay una pared en medio
const SEARCH_MAX := 14.0          # si no te encuentra en este tiempo, ruge igual: nunca se queda colgado

var step := Step.SEATED
var t := 0.0
var found := false                # te ha visto de verdad (no se le ha acabado el tiempo)
var looked := [false, false]      # ya ha mirado a cada lado
var _e: Grandullon
var _m: GrandullonModel
var _stage: Dictionary
var _mask := 0
var _waiting := true
var _from := 0.0
var _cue := 0
var _eye_color: Color


func _init(boss: Grandullon, stage: Dictionary) -> void:
	_e = boss
	_m = boss.model
	_stage = stage
	# Sentado ocupa el sitio del trono: hasta que se aparta, no choca con el escenario ni cae.
	_mask = boss.collision_mask
	boss.collision_mask = 0
	boss.uses_gravity = false
	boss.global_position = stage["seat"]
	boss.rotation.y = stage["yaw"]
	_eye_color = _m.eyes.albedo_color
	_m.pose = "sentado"
	_m.seat_down = 1.0
	_m.seat_back = 1.0
	_m.power = 0.0
	_m.look = Vector2(-0.4, 0.0)
	_m.update(0.0, true)
	_m.ease_rate = 2.2
	_eyes(0.0)


func _eyes(k: float) -> void:
	_e.set_glow(_m.eyes, GrandullonModel.EYE_GLOW * 1.3 * k)
	_m.eyes.albedo_color = Color(0.03, 0.02, 0.02).lerp(_eye_color, minf(k, 1.0))


func _go(next: Step) -> void:
	step = next
	t = 0.0
	_cue = 0


## Sonidos en su momento: cada uno suena una vez al pasar de `at`.
func _at(n: int, at: float) -> bool:
	if _cue == n and t >= at:
		_cue += 1
		return true
	return false


func advance(delta: float) -> void:
	t += delta
	_e.velocity = Vector3.ZERO
	_m.spin = 0.0
	match step:
		Step.SEATED:
			if _waiting:
				t = 0.0
				_waiting = not (_stage["room"] as AABB).has_point(_e.player.global_position)
			elif t >= SEATED_TIME:
				_go(Step.RISE)
		Step.RISE:
			_rise()
		Step.WALK:
			_walk(delta)
		Step.EYES:
			_blink()
		Step.SEARCH:
			_search(delta)
		Step.LOCK:
			_look_at_player(delta, 5.0)
			if t >= LOCK_TIME:
				_go(Step.ROAR)
		Step.ROAR:
			_roar(delta)
	_m.update(delta)


## Se echa hacia delante, despega del asiento y endereza las piernas.
func _rise() -> void:
	var k := t / RISE_TIME
	if _at(0, 0.0):
		Sfx.play("grand_servo", 0.8, 0.0)
		_dust(3)
	elif _at(1, 0.9):
		Sfx.play("sever_metal", 0.45, -6.0)
		Sfx.play("grand_servo", 0.65, 1.0)
		_e.player.add_shake(0.06)
	elif _at(2, 2.0):
		Sfx.play("grand_servo", 1.0, 0.0)
	elif _at(3, 2.9):
		Sfx.play("armor", 0.4, 0.0)
	_m.tilt = 0.5 * smoothstep(0.0, 0.3, k) * (1.0 - smoothstep(0.55, 1.0, k))
	_m.seat_back = 1.0 - smoothstep(0.22, 0.75, k)
	_m.seat_down = 1.0 - smoothstep(0.3, 0.95, k)
	_m.look.x = lerpf(-0.4, -0.15, smoothstep(0.5, 1.0, k))
	if k > 0.8:      # antes, la minigun daría en el suelo
		_m.pose = "calma"
	if k >= 1.0:
		_go(Step.WALK)


## Unos pasos pesados para apartarse del trono.
func _walk(delta: float) -> void:
	var to: Vector3 = _stage["stand"] - _e.global_position
	to.y = 0.0
	var left := to.length()
	_m.aim.x = move_toward(_m.aim.x, 0.08, delta * 0.2)      # la boca del arma, un poco más alta al andar
	_m.walk = move_toward(_m.walk, 1.0 if left > 0.35 else 0.0, delta * 2.5)
	var before := _m.stride
	_m.stride += delta * 3.4 * _m.walk
	if floorf(before / PI) != floorf(_m.stride / PI):
		Sfx.play("stomp", 0.8, 0.0)
		Sfx.play("grand_servo", 1.2, -7.0)
		_e.player.add_shake(0.1)
		_dust(2)
	_e.global_position += to.limit_length(WALK_SPEED * delta * clampf(left * 2.0, 0.3, 1.0))
	if left < 0.02 and _m.walk <= 0.0:
		_e.global_position = Vector3(_stage["stand"])
		_free_body()
		_go(Step.EYES)


## Quieto un instante; se encienden, se apagan y se quedan encendidos.
func _blink() -> void:
	if _at(0, 0.6) or _at(1, 1.15):
		Sfx.play("volt_ready", 0.5 if _cue == 1 else 0.7, 0.0)
	elif _at(2, 1.2):
		Sfx.play("titan_wake", 1.1, -2.0)
	if t < 0.6 or t > 0.82 and t < 1.15:
		_eyes(0.0)
	elif t < 0.82:
		_eyes(1.0)
	else:
		# definitivamente: entran con un golpe de luz y se quedan en su brillo de siempre
		_eyes(1.0 + 1.2 * maxf(1.0 - (t - 1.15) / 0.5, 0.0))
		_m.power = minf((t - 1.15) / 0.5, 1.0)
		_m.look.x = lerpf(-0.15, 0.0, minf((t - 1.15) / 0.5, 1.0))
	if t >= EYES_TIME:
		_eyes(1.0)
		_go(Step.SEARCH)


## Mira a un lado y luego al otro. Después sigue buscando hasta que te tiene delante de verdad.
func _search(delta: float) -> void:
	var n := int(t / SIDE_TIME)
	var side := -1.0 if n % 2 == 0 else 1.0
	if _from != side:
		_from = side
		Sfx.play("grand_servo", 1.5, -9.0)
	var goal := side * LOOK
	_m.look.y = lerpf(_m.look.y, goal, 1.0 - exp(-delta * 3.2))
	_m.twist = lerpf(_m.twist, side * TWIST, 1.0 - exp(-delta * 2.2))
	if absf(_m.look.y - goal) < 0.12:
		looked[0 if side < 0.0 else 1] = true
	if looked[0] and looked[1] and sees_player():
		found = true
		Sfx.play("volt_ready", 1.0, 0.0)
		_go(Step.LOCK)
	elif t >= SEARCH_MAX:
		_go(Step.LOCK)


## Lo tiene dentro de lo que abarca su mirada (o muy cerca) y no hay nada en medio.
func sees_player() -> bool:
	var to := _e.player_target() - _m.head.global_position
	var ahead := -_m.head.global_basis.z
	var a := Vector2(ahead.x, ahead.z).angle_to(Vector2(to.x, to.z))
	return (absf(a) < SIGHT_ANGLE or to.length() < NEAR) and _e._raw_can_see()


## La cabeza va hasta ti y, si no llega, el cuerpo acompaña.
func _look_at_player(delta: float, speed: float) -> void:
	var to := _e.to_local(_e.player_target())
	var yaw := atan2(-to.x, -to.z)
	var k := 1.0 - exp(-delta * speed)
	_m.twist = lerpf(_m.twist, clampf(yaw * 0.25, -TWIST, TWIST), k)
	_m.look.y = lerpf(_m.look.y, clampf(yaw - _m.twist, -1.1, 1.1), k)
	var up := atan2(to.y - 4.4, Vector2(to.x, to.z).length())
	_m.look.x = lerpf(_m.look.x, clampf(up, -0.5, 0.4), k)
	var dir := _e.player.global_position - _e.global_position
	_e.face(Vector3(dir.x, 0, dir.z).normalized(), delta * 0.9)


func _roar(delta: float) -> void:
	_m.ease_rate = 6.0
	_look_at_player(delta, 6.0)
	if _at(0, 0.25):
		Sfx.play("grand_roar", 1.0, 5.0)
		Sfx.play("jugg_roar", 0.6, 3.0)
		Sfx.play("guard_roar", 0.55, -1.0)
		_e.player.add_shake(0.3)
		_dust(8)
	elif _at(1, 0.75) or _at(2, 1.2):
		_e.player.add_shake(0.14)
	_m.pose = "rugido" if t < ROAR_TIME - 0.45 else "calma"
	var k := smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(1.4, ROAR_TIME, t))
	_m.jerk = maxf(_m.jerk, k * (0.35 + 0.25 * sin(t * 55.0)))
	_m.spin = 3.0 * k
	_eyes(1.0 + 2.0 * k)
	if t >= ROAR_TIME:
		finish()


## Polvo y chispas alrededor de los pies.
func _dust(n: int) -> void:
	if Fx.instance == null:
		return
	for i in n:
		var a := TAU * (i + randf()) / n
		Fx.instance.burst(_e.global_position + Vector3(sin(a) * 1.8, 0.1, cos(a) * 1.8), Color(0.55, 0.45, 0.38), 2, 3.5)


func _free_body() -> void:
	_e.collision_mask = _mask
	_e.uses_gravity = true


## Lo deja listo para combatir, venga de donde venga la secuencia.
func finish() -> void:
	_go(Step.DONE)
	_free_body()
	_e.global_position = Vector3(_stage["stand"])
	_m.seat_down = 0.0
	_m.seat_back = 0.0
	_m.tilt = 0.0
	_m.walk = 0.0
	_m.power = 1.0
	_m.ease_rate = 9.0
	_m.pose = "calma"
	_eyes(1.0)
