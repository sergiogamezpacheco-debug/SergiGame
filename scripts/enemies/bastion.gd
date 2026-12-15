class_name Bastion
extends Enemy
## RESISTENTE. Lento, con escudo frontal que bloquea los disparos directos.
## Hay que rodearlo, saltarlo o atacarlo desde las paredes para dar en el núcleo de la espalda
## (daño x2,5). Las explosiones ignoran el escudo.
## Ataque: levanta el cuerpo 0,8 s y golpea el suelo: una onda se expande y daña a quien
## esté en el suelo. Se esquiva saltando.

enum State { WALK, WINDUP, RECOVER }

const SPEED := 3.5
const TURN := 1.2
const ATTACK_RANGE := 10.0
const WINDUP_TIME := 0.8
const RECOVER_TIME := 0.8
const COOLDOWN := 4.0
const WAVE_SPEED := 14.0
const WAVE_MAX := 14.0
const WAVE_DAMAGE := 25.0

var state := State.WALK
var timer := 0.0
var cooldown := 2.0
var wave_radius := -1.0
var wave_hit := false
var _wave_mesh: MeshInstance3D
var _wave_origin := Vector3.ZERO


func _build() -> void:
	enemy_name = "Bastión"
	max_health = 300.0
	color = Color(0.6, 0.65, 0.75)
	radius = 1.0
	crit_multiplier = 2.5
	var b := BoxShape3D.new()
	b.size = Vector3(1.6, 2.2, 1.2)
	add_shape(b, Vector3(0, 1.1, 0))
	var core := SphereShape3D.new()
	core.radius = 0.35
	weak_shape = add_shape(core, Vector3(0, 1.3, 0.7))
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.1, 2.5, 0.25)
	shield_shape = add_shape(sh, Vector3(0, 1.25, -0.85))
	add_mesh(box(Vector3(1.6, 2.2, 1.2)), Vector3(0, 1.1, 0), make_mat(color))
	add_mesh(sphere(0.35), Vector3(0, 1.3, 0.7), make_mat(Color(1, 0.4, 0.1), 1.0))
	var shield_mat := make_mat(Color(0.35, 0.65, 1.0), 0.5)
	add_mesh(box(Vector3(2.1, 2.5, 0.25)), Vector3(0, 1.25, -0.85), shield_mat)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(0.4, 0.8, 1.0)
	tm.material = wmat
	_wave_mesh = MeshInstance3D.new()
	_wave_mesh.mesh = tm
	_wave_mesh.top_level = true
	_wave_mesh.visible = false
	add_child(_wave_mesh)


func _ai(delta: float) -> void:
	cooldown -= delta
	var dir := flat_dir_to_player()
	_update_wave(delta)
	match state:
		State.WALK:
			face(dir, TURN * delta)
			var fwd := -global_transform.basis.z
			velocity.x = fwd.x * SPEED
			velocity.z = fwd.z * SPEED
			visual.position.y = 0
			if cooldown <= 0.0 and distance_to_player() < ATTACK_RANGE:
				state = State.WINDUP
				timer = WINDUP_TIME
				attacks_started += 1
				Sfx.play("warn", 0.5, -2.0)
		State.WINDUP:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			visual.position.y = (1.0 - timer / WINDUP_TIME) * 0.6  # se levanta: aviso
			if timer <= 0.0:
				visual.position.y = 0
				_slam()
				state = State.RECOVER
				timer = RECOVER_TIME
		State.RECOVER:
			velocity.x = 0
			velocity.z = 0
			timer -= delta
			if timer <= 0.0:
				state = State.WALK
				cooldown = COOLDOWN


func _slam() -> void:
	Sfx.play("explosion", 0.6)
	player.add_shake(0.2)
	wave_radius = 0.5
	wave_hit = false
	_wave_origin = global_position + Vector3(0, 0.15, 0)
	_wave_mesh.visible = true


func _update_wave(delta: float) -> void:
	if wave_radius < 0.0:
		return
	wave_radius += WAVE_SPEED * delta
	_wave_mesh.global_position = _wave_origin
	_wave_mesh.scale = Vector3(wave_radius, 1.0, wave_radius)
	var to_p := player.global_position - _wave_origin
	var flat := Vector2(to_p.x, to_p.z).length()
	var on_ground := player.is_on_floor() and absf(player.global_position.y - global_position.y) < 0.8
	if not wave_hit and on_ground and absf(flat - wave_radius) < 0.9:
		wave_hit = true
		player.take_damage(WAVE_DAMAGE, _wave_origin)
	if wave_radius >= WAVE_MAX:
		wave_radius = -1.0
		_wave_mesh.visible = false
