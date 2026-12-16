class_name GuanteleteContraataque
extends Weapon
## Defensa activa. Al APOYAR el dedo se abre una parada perfecta de 0,2 s: devuelve los
## proyectiles cercanos con el doble de daño, anula un golpe cuerpo a cuerpo y aturde al
## atacante. Si MANTIENES el dedo, bloqueas: el daño que llega de frente se reduce al 30 %.
## Al soltar hay 0,8 s de recuperación (una parada con éxito la anula).

const PARRY_WINDOW := 0.2
const BLOCK_MULT := 0.3
const COOLDOWN := 0.8
const DEFLECT_RADIUS := 3.0
const FRONT_DOT := 0.2          # cuánto "de frente" tiene que venir el daño (cos del ángulo)

var parry_left := 0.0
var blocking := false
var cooldown_left := 0.0
var parries := 0
var blocked := 0
var _ctrl: WeaponController
var _hand: Node3D
var _shield: StandardMaterial3D
var _flash := 0.0


func _init() -> void:
	display_name = "Guantelete de contraataque"
	category = "cuerpo"
	description = "Toca justo a tiempo para devolver proyectiles y aturdir. Mantén para bloquear."
	color = Color(0.3, 0.85, 1.0)
	automatic = false
	fire_rate = 2.0
	sound = ""
	kick = 0.0
	shape = [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(0.9, -0.2), Vector2(0.9, 0.4),
		Vector2(0.5, 0.75), Vector2(-0.5, 0.75), Vector2(-0.9, 0.4), Vector2(-0.9, -0.2)]


## No "dispara": todo ocurre al apoyar y levantar el dedo.
func can_fire() -> bool:
	return false


func trigger_pressed(ctrl: WeaponController) -> void:
	_ctrl = ctrl
	_install(ctrl)
	if cooldown_left > 0.0 or parry_left > 0.0:
		Sfx.play("empty", 1.2, -8.0)
		return
	parry_left = PARRY_WINDOW
	blocking = true
	Sfx.play("block", 1.3, -8.0)
	_try_deflect(ctrl)


## Al soltar termina el bloqueo, pero la ventana de parada sigue abierta lo que le quede
## (así un toque rápido también para). La recuperación empieza al cerrarse la ventana.
func trigger_released(_c: WeaponController) -> void:
	if blocking:
		cooldown_left = COOLDOWN + maxf(parry_left, 0.0)
	blocking = false


func tick(ctrl: WeaponController, delta: float, _held: bool, cur: bool) -> void:
	_ctrl = ctrl
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_flash = maxf(_flash - delta * 4.0, 0.0)
	if not cur:
		blocking = false
		parry_left = 0.0
		_uninstall(ctrl)
	else:
		_install(ctrl)
		if parry_left > 0.0:
			parry_left -= delta
			_try_deflect(ctrl)
	if is_instance_valid(_hand):
		var up := 1.0 if blocking else 0.0
		_hand.position = _hand.position.lerp(Vector3(0.05 * up, 0.12 * up, -0.12 * up), minf(delta * 20.0, 1.0))
		_hand.rotation.z = lerpf(_hand.rotation.z, 1.2 * up, minf(delta * 20.0, 1.0))
	if _shield:
		_shield.emission_energy_multiplier = 0.5 + (1.5 if blocking else 0.0) + _flash * 4.0
		_shield.albedo_color = color.lerp(Color(1, 1, 1), _flash)


func _install(ctrl: WeaponController) -> void:
	if ctrl.player and not ctrl.player.damage_filter.is_valid():
		ctrl.player.damage_filter = filter_damage


func _uninstall(ctrl: WeaponController) -> void:
	if ctrl.player and ctrl.player.damage_filter.is_valid() and ctrl.player.damage_filter.get_object() == self:
		ctrl.player.damage_filter = Callable()


func _try_deflect(ctrl: WeaponController) -> void:
	if EnemyProjectiles.instance == null or ctrl.camera == null:
		return
	var fwd := ctrl.aim_dir()
	var at := ctrl.camera.global_position + fwd * 1.5
	if EnemyProjectiles.instance.deflect(at, fwd, DEFLECT_RADIUS, 2.0) > 0:
		_on_parry(ctrl, null)


func _frontal(from_position: Vector3) -> bool:
	if _ctrl == null or _ctrl.camera == null:
		return false
	var to := from_position - _ctrl.camera.global_position
	to.y *= 0.3
	if to.length() < 0.3:
		return true
	return to.normalized().dot(_ctrl.aim_dir()) > FRONT_DOT


## Filtro del daño que recibe el jugador mientras lleva el guantelete en la mano.
func filter_damage(amount: float, from_position: Vector3) -> float:
	if _ctrl == null or _ctrl.weapons.is_empty() or _ctrl.weapon() != self:
		if _ctrl:
			_uninstall(_ctrl)
		return amount
	if not _frontal(from_position):
		return amount
	if parry_left > 0.0:
		_on_parry(_ctrl, from_position)
		return 0.0
	if blocking:
		blocked += 1
		Sfx.play("block", 1.0, -2.0)
		if _ctrl and _ctrl.player:
			_ctrl.player.add_shake(0.08)
		return amount * BLOCK_MULT
	return amount


func _on_parry(ctrl: WeaponController, from_position: Variant) -> void:
	parries += 1
	parry_left = 0.0
	cooldown_left = 0.0
	_flash = 1.0
	Sfx.play("parry")
	if ctrl.player:
		ctrl.player.add_shake(0.15)
	# Aturde y empuja al atacante cuerpo a cuerpo más cercano.
	if from_position != null:
		ctrl.melee_sweep(3.5, 140.0, 15.0, 10.0, 1.0)
	if Fx.instance and ctrl.camera:
		Fx.instance.burst(ctrl.camera.global_position + ctrl.aim_dir() * 1.2, color, 10, 6.0)


func hud_meter() -> float:
	return 1.0 - cooldown_left / COOLDOWN if cooldown_left > 0.0 else -1.0


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.12, 0.12, 0.14), 0.7, 0.35)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	_shield = Art.glow(color, 0.5)
	_hand = Node3D.new()
	root.add_child(_hand)
	Art.box(_hand, Vector3(0.12, 0.11, 0.14), Vector3(0, 0.03, -0.06), steel)          # puño
	Art.box(_hand, Vector3(0.2, 0.2, 0.02), Vector3(0, 0.05, -0.15), _shield)          # placa de energía
	Art.box(_hand, Vector3(0.13, 0.12, 0.2), Vector3(0, 0.02, 0.1), dark)              # antebrazo
	Art.box(_hand, Vector3(0.135, 0.015, 0.16), Vector3(0, 0.085, 0.1), _shield)


func stats() -> Array:
	return [["Parada", 0.4, "ventana de %.1f s, devuelve proyectiles x2" % PARRY_WINDOW],
		["Bloqueo", 0.7, "recibes el %d %% de frente" % int(BLOCK_MULT * 100)],
		["Recuperación", 0.5, "%.1f s al soltar" % COOLDOWN],
		["Tipo", 0.0, "Cuerpo a cuerpo defensivo"]]
