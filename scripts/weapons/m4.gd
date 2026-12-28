class_name BenelliM4
extends Escopeta
## Benelli M4: escopeta semiautomática. Sin corredera: el cierre se mueve solo. Números en RifleConfig.


func _init() -> void:
	super("m4")
	display_name = "Benelli M4"
	description = "Escopeta semiautomática: dos disparos por segundo sin mover corredera. Pega algo menos por disparo."
	color = Color(0.62, 0.62, 0.7)
	pump = false
	shape = [Vector2(1, 0.21), Vector2(0.94, 0.22), Vector2(0.83, 0.1), Vector2(0.35, -0.03), Vector2(0.31, 0.05), Vector2(0.36, 0.2), Vector2(0.23, 0.23), Vector2(0.23, 0.17), Vector2(0.17, -0.01),
		Vector2(0.09, 0.04), Vector2(0.02, -0.02), Vector2(-0.27, -0.03), Vector2(-0.29, 0.01), Vector2(-0.67, 0.01), Vector2(-0.69, -0.01), Vector2(-0.96, -0.01), Vector2(-0.96, -0.07), Vector2(-0.78, -0.07),
		Vector2(-0.78, -0.09), Vector2(-1, -0.1), Vector2(-1, -0.14), Vector2(-0.94, -0.15), Vector2(-0.91, -0.19), Vector2(-0.88, -0.15), Vector2(0.1, -0.18), Vector2(0.13, -0.23), Vector2(0.15, -0.15),
		Vector2(0.21, -0.11), Vector2(0.51, -0.03), Vector2(0.53, -0.04), Vector2(0.47, -0.11), Vector2(0.99, -0.06)]
