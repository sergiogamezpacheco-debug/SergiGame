class_name Grandullon
extends Enemy
## JEFE: el Grandullón, robot pesado con una minigun en la mano derecha, un lanzamisiles de
## cinco misiles en la parte izquierda de la espalda y un escudo holográfico en la mano izquierda.
## El modelo y sus poses están en grandullon_model.gd.

var health_value := 6500.0            # Guardián 5600
var model_scale := 2.05               # unos 4,8 m de alto

var model: GrandullonModel


func _build() -> void:
	biological = false
	enemy_name = "Grandullón"
	max_health = health_value
	color = Color(1, 0.5, 0.15)
	radius = 1.4
	heavy = true
	accel = 18.0
	sight_range = 90.0
	var b := BoxShape3D.new()
	b.size = Vector3(2.4, 3.9, 1.6)
	add_shape(b, Vector3(0, 2.0, 0))
	var hb := BoxShape3D.new()
	hb.size = Vector3(0.8, 0.9, 0.9)
	weak_shape = add_shape(hb, Vector3(0, 4.35, -0.5))
	visual.scale = Vector3.ONE * model_scale
	model = GrandullonModel.new()
	visual.add_child(model)
	model.setup(self)


func eye_position() -> Vector3:
	return global_position + Vector3(0, 3.6, 0)


func _ai(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	model.update(delta)
