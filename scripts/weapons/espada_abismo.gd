class_name EspadaAbismo
extends Weapon
## Cuerpo a cuerpo: tajos rápidos en combo de 3 (el tercero es más fuerte y te impulsa un
## poco hacia delante). Cada toque es un tajo (como las semiautomáticas); mantener el dedo
## también encadena tajos. Si pasas 0,6 s sin golpear el combo vuelve a empezar.
## No gasta munición y no frena el movimiento.

const REACH := 3.2
const ARC := 110.0
const DAMAGE := [34.0, 34.0, 65.0]
const COMBO_RESET := 0.6
const LUNGE := 6.0

var combo := 0
var _since := 99.0
var _swing := 0.0          # 0..1 animación del tajo actual
var _side := 1.0
var _blade: Node3D
var _arc: MeshInstance3D
var last_hits := 0


func _init() -> void:
	display_name = "Espada del abismo"
	category = "cuerpo"
	description = "Tajos rápidos en combo de tres. El tercero golpea más y te lanza hacia delante."
	color = Color(1.0, 0.3, 0.15)
	automatic = false
	fire_rate = 4.5
	sound = "sword"
	kick = 0.06
	shape = [Vector2(-1.0, 0.0), Vector2(-0.7, -0.15), Vector2(-0.6, -0.35), Vector2(-0.5, -0.15),
		Vector2(1.0, -0.05), Vector2(1.0, 0.05), Vector2(-0.5, 0.15), Vector2(-0.6, 0.35), Vector2(-0.7, 0.15)]


func fire(ctrl: WeaponController) -> void:
	if _since > COMBO_RESET:
		combo = 0
	var dmg: float = DAMAGE[combo]
	var hits := ctrl.melee_sweep(REACH, ARC, dmg, 3.0 if combo < 2 else 8.0, 0.0 if combo < 2 else 0.25)
	last_hits = hits.size()
	if combo == 2 and ctrl.player:
		var f := ctrl.aim_dir()
		ctrl.player.velocity += Vector3(f.x, 0, f.z).normalized() * LUNGE
	_side = -_side if combo < 2 else 0.0
	_swing = 1.0
	if is_instance_valid(_arc):
		_arc.visible = true
		_arc.rotation.z = 0.6 * _side if combo < 2 else PI * 0.5
	combo = (combo + 1) % 3
	_since = 0.0


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	_since += delta
	# Mantener el dedo encadena tajos aunque no sea automática.
	if cur and held and ctrl.cooldown <= 0.0 and _since >= 1.0 / fire_rate:
		ctrl.cooldown += 1.0 / fire_rate
		fire(ctrl)
		Sfx.play(sound)
		ctrl.fired.emit(ctrl.current)
	if _swing > 0.0:
		_swing = maxf(_swing - delta * 7.0, 0.0)
	if is_instance_valid(_blade):
		var s := _swing
		_blade.rotation = Vector3(-1.0 + s * 0.5, s * 1.2 * (_side if _side != 0.0 else 0.4), s * 0.8 * _side)
	if is_instance_valid(_arc):
		_arc.visible = _swing > 0.35
		_arc.scale = Vector3.ONE * (1.4 - _swing * 0.4)


func can_fire() -> bool:
	return true


func build_view_model(root: Node3D) -> void:
	vm = root
	var steel := Art.plate(Color(0.16, 0.14, 0.15), 0.8, 0.25)
	var dark := Art.plate(Color(0.05, 0.045, 0.05), 0.3, 0.7)
	var ember := Art.glow(color, 1.6)
	_blade = Node3D.new()
	root.add_child(_blade)
	Art.box(_blade, Vector3(0.04, 0.14, 0.04), Vector3(0, -0.02, 0.0), dark)            # empuñadura
	Art.box(_blade, Vector3(0.16, 0.03, 0.05), Vector3(0, 0.06, 0.0), steel)            # guarda
	Art.box(_blade, Vector3(0.012, 0.52, 0.06), Vector3(0, 0.33, 0.0), steel)           # hoja
	Art.box(_blade, Vector3(0.016, 0.5, 0.012), Vector3(0, 0.33, -0.03), ember)         # filo al rojo
	_blade.rotation.x = -1.0
	_arc = MeshInstance3D.new()
	_arc.mesh = ProjectilePool.glow_mesh(Color(1.0, 0.35, 0.15, 1.0), Vector3(1.4, 0.03, 0.12))
	_arc.position = Vector3(-0.15, 0.2, -0.7)
	_arc.visible = false
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_arc)


func stats() -> Array:
	return [["Daño", 0.65, "%d / %d / %d en combo" % [DAMAGE[0], DAMAGE[1], DAMAGE[2]]],
		["Cadencia", fire_rate / 6.0, "%.1f tajos/s" % fire_rate],
		["Alcance", REACH / 4.0, "%.1f m, arco amplio" % REACH],
		["Tipo", 0.0, "Cuerpo a cuerpo, sin munición"]]
