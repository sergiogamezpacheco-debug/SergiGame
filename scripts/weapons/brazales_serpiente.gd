class_name BrazalesSerpiente
extends Weapon
## Brazales Serpiente: recompensa del Guardián Serpentino. Dos brazales con cabezas de
## serpiente que muerden alternando, muy rápido. Cada impacto roba vida: una parte del daño
## hecho pasa a ser VIDA ADICIONAL del jugador (barra verde, con tope, no se regenera sola y se
## gasta antes que la normal). Además envenena: daño por segundo durante un rato, que no se
## acumula ni roba vida.
## En la campaña se desbloquean al vencer al Guardián; en las zonas de pruebas se pueden usar ya.

## Valores ajustables.
var damage := 17.0
var reach := 2.8
var arc_deg := 90.0
var bite_rate := 8.0
var steal := 0.05             # parte del daño que pasa a vida adicional
var poison_dps := 14.0
var poison_time := 3.0

## Estado (también para pruebas).
var bites := 0
var stolen := 0.0
var poison_dealt := 0.0
var last_hits := 0
var _poisoned := {}           # enemigo -> [segundos que le quedan, tiempo hasta el próximo pulso]
var _side := 1.0
var _swing := 0.0
var _since := 99.0
var _gulp := 0.0              # brillo al robar vida
var _snakes := {}             # lado -> {root, jaw}
var _venom_mat: StandardMaterial3D


func _init() -> void:
	display_name = "Brazales Serpiente"
	category = "cuerpo"
	description = "Dos brazales con cabezas de serpiente. Mordiscos rapidísimos que envenenan y roban vida: la vida robada es una barra verde aparte que se gasta antes que la tuya."
	color = Color(0.45, 0.95, 0.15)
	automatic = false
	_derive()
	sound = "brazal"
	kick = 0.025
	dual = true
	shape = [Vector2(-1.0, -0.3), Vector2(-0.2, -0.35), Vector2(0.4, -0.6), Vector2(1.0, -0.25), Vector2(0.55, 0.0),
		Vector2(1.0, 0.3), Vector2(0.4, 0.5), Vector2(-0.2, 0.35), Vector2(-1.0, 0.3), Vector2(-0.75, 0.0)]


func _derive() -> void:
	fire_rate = bite_rate


func base_rate() -> float:
	return original("bite_rate")


func look_mounts(_root: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for s: Dictionary in _snakes.values():
		out.append(s["root"])
	return out


func can_fire() -> bool:
	return true


func fire(ctrl: WeaponController) -> void:
	var before := ctrl.damage_dealt
	var hits := ctrl.melee_sweep(reach, arc_deg, damage, 1.0, 0.0)
	last_hits = hits.size()
	bites += 1
	_side = -_side
	_swing = 1.0
	_since = 0.0
	# Solo cuenta el daño que ha entrado de verdad (un golpe bloqueado no roba nada).
	var dealt := ctrl.damage_dealt - before
	if dealt <= 0.0:
		return
	for e in hits:
		var en := e as Enemy
		if is_instance_valid(en) and en.alive:
			_poisoned[en] = [poison_time, minf(float(_poisoned[en][1]), 0.5) if _poisoned.has(en) else 0.5]
	if ctrl.player:
		var got := ctrl.player.add_bonus_health(dealt * steal)
		if got > 0.0:
			stolen += got
			_gulp = 1.0
			Sfx.play("brazal_life", 1.0, -8.0)


func tick(ctrl: WeaponController, delta: float, held: bool, cur: bool) -> void:
	_since += delta
	if cur and held and ctrl.cooldown <= 0.0 and _since + delta >= fire_interval():
		ctrl.cooldown += fire_interval()
		ctrl.shots_fired += 1
		fire(ctrl)
		Sfx.play(sound, 1.0 + (0.12 if _side > 0.0 else 0.0))
		ctrl.fired.emit(ctrl.current)
	_swing = maxf(_swing - delta * 9.0, 0.0)
	_gulp = maxf(_gulp - delta * 3.0, 0.0)
	# El veneno sigue actuando aunque cambies de arma.
	for e: Variant in _poisoned.keys():
		if not is_instance_valid(e) or not (e as Enemy).alive:
			_poisoned.erase(e)
			continue
		var en := e as Enemy
		var st: Array = _poisoned[en]
		st[0] = float(st[0]) - delta
		st[1] = float(st[1]) - delta
		if float(st[1]) <= 0.0:
			st[1] = 0.5
			var at := en.global_position + Vector3(0, 1.0, 0)
			var res := en.apply_area_damage(poison_dps * 0.5, at)
			poison_dealt += float(res.get("dealt", 0.0))
			ctrl._report(en, res, at, "veneno")
			if Fx.instance:
				Fx.instance.spark(at + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.8), randf_range(-0.4, 0.4)), Color(0.5, 1.0, 0.1), 1.1)
		if float(st[0]) <= 0.0:
			_poisoned.erase(en)


func hud_meter() -> float:
	return -1.0


# ------------------------------------------------------------------ modelo

func view_model_tick(_delta: float, _firing: bool) -> void:
	for side: float in _snakes:
		var s: Dictionary = _snakes[side]
		if not is_instance_valid(s["root"]):
			continue
		# Muerde estirándose hacia delante con las fauces abiertas y las cierra al llegar.
		var k := _swing if _side == side else 0.0
		var out := sin(k * PI)
		(s["root"] as Node3D).position = Vector3(-side * out * 0.05, out * 0.03, -out * 0.2)
		(s["root"] as Node3D).rotation = Vector3(-0.12 - out * 0.15, side * out * 0.25, -side * out * 0.5)
		(s["jaw"] as Node3D).rotation.x = -(0.25 + 0.75 * clampf(k * 1.6 - 0.5, 0.0, 1.0))
	if _venom_mat:
		_venom_mat.albedo_color = Color(0.5, 0.95, 0.12) * (1.0 + _swing * 0.5 + _gulp * 1.2)


func _build_snake(parent: Node3D, side: float) -> void:
	var LP := LowPoly
	var green := Art.plate(Color(0.12, 0.3, 0.07), 0.25, 0.55)
	var dark := Art.plate(Color(0.05, 0.13, 0.04), 0.2, 0.6)
	var gold := Art.plate(Color(0.75, 0.5, 0.14), 0.85, 0.35)
	var bone := Art.plate(Color(0.85, 0.8, 0.62), 0.0, 0.6)
	var f := Vector3(-PI / 2.0, 0, 0)
	var r := Node3D.new()
	parent.add_child(r)
	# brazal con aros dorados y escamas en la parte de arriba
	Art.part(r, LP.loft([[0.0, 0.044, 0.04], [0.1, 0.052, 0.046], [0.18, 0.046, 0.042]], 0.018), Vector3(0, 0, 0.09), dark, f)
	for k in 3:
		Art.part(r, LP.loft([[-0.006, 0.056, 0.05], [0.006, 0.056, 0.05]], 0.021), Vector3(0, 0, 0.07 - k * 0.062), gold, f)
	for k in 4:
		Art.part(r, LP.spike(0.022, 0.055, 4, 0.0, 1), Vector3((-1 if k % 2 == 0 else 1) * 0.014, 0.045, 0.05 - k * 0.034), green, Vector3(PI / 2.0 + 0.35, 0, 0))
	# cabeza sobre el puño
	var h := Node3D.new()
	h.position = Vector3(0, 0.0, -0.06)
	h.scale = Vector3.ONE * 1.2
	r.add_child(h)
	Art.part(h, LP.loft([[-0.03, 0.045, 0.04], [0.05, 0.068, 0.05, 0, 0.004], [0.12, 0.06, 0.038], [0.19, 0.036, 0.022, 0, -0.004]], 0.02), Vector3(0, 0.035, -0.04), green, f)
	for sx: float in [-1.0, 1.0]:
		Art.part(h, LP.block(Vector3(0.022, 0.016, 0.1), 0.006), Vector3(sx * 0.05, 0.076, -0.11), gold, Vector3(0, sx * 0.25, 0))
		Art.part(h, LP.block(Vector3(0.014, 0.018, 0.028), 0.005), Vector3(sx * 0.061, 0.055, -0.12), _venom_mat, Vector3(0, sx * 0.25, 0))
		Art.part(h, LP.spike(0.009, 0.06, 4, -0.012), Vector3(sx * 0.024, 0.02, -0.205), bone, Vector3(PI, 0, 0))
	var jaw := Node3D.new()
	jaw.position = Vector3(0, 0.0, -0.05)
	h.add_child(jaw)
	Art.part(jaw, LP.loft([[0.0, 0.05, 0.014], [0.08, 0.045, 0.014], [0.15, 0.024, 0.01]], 0.008), Vector3.ZERO, gold, f)
	Art.part(jaw, LP.block(Vector3(0.05, 0.008, 0.1), 0.003), Vector3(0, 0.014, -0.06), _venom_mat)
	for sx: float in [-1.0, 1.0]:
		Art.part(jaw, LP.spike(0.007, 0.035, 4), Vector3(sx * 0.022, 0.01, -0.13), bone)
	_snakes[side] = {"root": r, "jaw": jaw}


func build_view_model(root: Node3D) -> void:
	vm = root
	_snakes.clear()
	_venom_mat = StandardMaterial3D.new()
	_venom_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_venom_mat.albedo_color = Color(0.5, 0.95, 0.12)
	_build_snake(root, 1.0)
	var left: Node3D = root.get_meta("left") if root.has_meta("left") else null
	if left:
		_build_snake(left, -1.0)


func stats() -> Array:
	return [["Daño", 0.32, "%d por mordisco" % roundi(damage)],
		["Cadencia", 1.0, "%s mordiscos/s" % num(bite_rate)],
		["Robo de vida", 0.6, "%d %% del daño, hasta %d de vida adicional" % [roundi(steal * 100.0), Player.BONUS_HEALTH_MAX]],
		["Veneno", 0.45, "%s por segundo durante %s s" % [num(poison_dps), num(poison_time)]]]
