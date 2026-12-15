class_name Chispa
extends Enemy
## RÁPIDO. Pequeño y veloz, se acerca en zigzag y explota al contacto.
## Pita cada vez más rápido al acercarse. Poca vida: un tiro lo elimina.

const SPEED := 15.0
const ZIGZAG := 0.8
const EXPLODE_DIST := 1.4
const BLAST_RADIUS := 2.5
const DAMAGE := 15.0

var _t := 0.0
var _beep := 0.0
var exploded := false


func _build() -> void:
	enemy_name = "Chispa"
	max_health = 15.0
	color = Color(0.8, 1.0, 0.2)
	radius = 0.35
	var s := SphereShape3D.new()
	s.radius = 0.35
	add_shape(s, Vector3(0, 0.4, 0))
	add_mesh(sphere(0.35), Vector3(0, 0.4, 0), make_mat(color, 0.6))
	add_mesh(box(Vector3(0.9, 0.08, 0.08)), Vector3(0, 0.4, 0), make_mat(Color(1, 1, 1), 0.8))
	_t = randf() * TAU


func _ai(delta: float) -> void:
	_t += delta
	var dir := flat_dir_to_player()
	var side := dir.cross(Vector3.UP)
	var move := (dir + side * sin(_t * 6.0) * ZIGZAG).normalized()
	velocity.x = move.x * SPEED
	velocity.z = move.z * SPEED
	visual.rotation.y += delta * 12.0
	var d := distance_to_player()
	if d < 8.0:
		_beep -= delta
		if _beep <= 0.0:
			Sfx.play("warn", 2.0, -8.0)
			_beep = clampf(d / 8.0, 0.08, 1.0) * 0.4
	if d < EXPLODE_DIST:
		explode()


func explode() -> void:
	if exploded or not alive:
		return
	exploded = true
	attacks_started += 1
	Sfx.play("explosion", 1.6, -4.0)
	if global_position.distance_to(player.global_position) < BLAST_RADIUS + 0.5:
		player.take_damage(DAMAGE, global_position)
	die()
