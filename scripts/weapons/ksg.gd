class_name Ksg
extends Escopeta
## Kel-Tec KSG: escopeta de corredera de gran capacidad. Los cartuchos salen por debajo. Números en RifleConfig.


func _init() -> void:
	super("ksg")
	display_name = "Kel-Tec KSG"
	description = "Escopeta compacta con dos depósitos: doce cartuchos. Cada disparo pega algo menos que otras, pero aguanta mucho sin recargar."
	color = Color(0.72, 0.68, 0.6)
	show_scale = 0.95
	shape = [Vector2(-1, -0.23), Vector2(-0.91, -0.28), Vector2(-0.91, -0.33), Vector2(-0.85, -0.25), Vector2(-0.22, -0.25), Vector2(-0.17, -0.28), Vector2(-0.15, -0.34), Vector2(-0.12, -0.24), Vector2(0.29, -0.22),
		Vector2(0.35, -0.25), Vector2(0.97, -0.23), Vector2(1, -0.2), Vector2(0.99, 0.12), Vector2(0.88, 0.12), Vector2(0.76, 0.01), Vector2(0.61, -0.05), Vector2(0.3, -0.05), Vector2(0.26, 0.01),
		Vector2(0.15, 0.03), Vector2(0.24, 0.33), Vector2(0.1, 0.34), Vector2(0.04, 0.1), Vector2(-0.13, 0.1), Vector2(-0.19, -0.02), Vector2(-0.32, -0.03), Vector2(-0.32, -0.08), Vector2(-0.55, -0.08),
		Vector2(-0.56, -0.01), Vector2(-0.9, -0.01), Vector2(-0.92, -0.07), Vector2(-0.98, -0.08), Vector2(-0.97, -0.17), Vector2(-1, -0.17)]
