extends ZombieHuman
## Panzer Soldat: enemigo de élite. Un soldado infectado dentro de una armadura mecánica. Lento y muy resistente:
## martillazo a dos manos y un pisotón que marca el suelo antes de caer. La cara y las corvas son lo desprotegido.

var _ring: MeshInstance3D
var _last_step := 0


func _init() -> void:
	super("panzer")
	model_scale = 1.14


func _build() -> void:
	super()
	plated = true
	heavy = true
	accel = 14.0
	for a: Dictionary in def["attacks"]:
		if a["id"] == "stomp":
			_ring = make_ground_warning(float(a["radius"]))


func _attack_begin() -> void:
	if attack["id"] == "stomp":
		_ring.visible = true
		_ring.global_position = global_position + Vector3(0, 0.06, 0)
		Sfx.play("grand_servo", 1.25, _volume(-4.0))
	else:
		Sfx.play("grand_servo", 1.7, _volume(-8.0))


func _strike_begin() -> void:
	if attack["id"] != "stomp":
		super()
		return
	_ring.visible = false
	Sfx.play("stomp", 1.0, _volume(0.0))
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.15, 0), Color(0.45, 0.4, 0.33), 14, 5.0)


func _strike_end() -> void:
	_ring.visible = false


func _attack_move(delta: float) -> void:
	if attack["id"] != "stomp":
		super(delta)


## El pisotón alcanza alrededor, pero solo a quien tiene los pies en el suelo: saltando se evita.
func _connects() -> bool:
	if attack["id"] != "stomp":
		return super()
	if target.has_method("is_on_floor") and not target.call("is_on_floor"):
		return false
	return in_reach(target, float(attack["radius"]), -1.0)


func _strike_pose(down: bool, side: float) -> void:
	if attack["id"] != "stomp":
		super(down, side)
		return
	_legs(0.1 if down else 1.35, 0.0, 0.1 if down else 1.3, 0.15)
	_arms(Vector3(0.3, 0, -0.6), Vector3(0.3, 0, 0.6), 0.7, 0.7)
	_pose["torso"].x = -0.3 if down else 0.15
	_shift.y = -0.08 if down else 0.02


## Se le oye venir.
func _animate(delta: float) -> void:
	super(delta)
	var step := int(floorf(gait / PI))
	if step != _last_step:
		_last_step = step
		if _speed > 0.4 and not crawling:
			Sfx.play("stomp", 1.7, _volume(-13.0))


func _on_death() -> void:
	super()
	_ring.visible = false


func voice_pitch() -> float:
	return 0.68
