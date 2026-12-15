class_name PracticeTarget
extends StaticBody3D
## Diana de práctica provisional: cae al recibir un impacto y vuelve a levantarse.

const DOWN_TIME := 2.5

var mesh: MeshInstance3D
var mat: StandardMaterial3D
var down := 0.0
var base_color := Color(0.95, 0.2, 0.2)


func _ready() -> void:
	add_to_group("targets")
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 0.25)
	mesh = MeshInstance3D.new()
	mesh.mesh = box
	mat = StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.emission_enabled = true
	mat.emission = base_color * 0.3
	mesh.material_override = mat
	add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	add_child(col)


## Devuelve true si la diana estaba en pie (cuenta como derribo).
func on_hit() -> bool:
	if down > 0.0:
		return false
	down = DOWN_TIME
	mat.albedo_color = Color(0.3, 0.3, 0.3)
	mat.emission = Color.WHITE * 0.6
	mesh.rotation.x = deg_to_rad(-75)
	return true


func reset() -> void:
	down = 0.0
	mat.albedo_color = base_color
	mat.emission = base_color * 0.3
	mesh.rotation.x = 0


func _physics_process(delta: float) -> void:
	if down > 0.0:
		down -= delta
		if down <= 0.0:
			reset()
