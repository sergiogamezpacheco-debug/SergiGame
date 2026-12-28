class_name Echelon
extends Pistola
## Springfield Armory Echelon, 9x19 mm: pistola equilibrada. Números en RifleConfig.


func _init() -> void:
	super("echelon")
	display_name = "Springfield Echelon"
	description = "Pistola de 9 mm equilibrada: 17 balas, ligera y rápida de recargar."
	color = Color(0.6, 0.66, 0.72)
	shape = [Vector2(1, 0.59), Vector2(0.92, 0.59), Vector2(0.92, 0.66), Vector2(0.57, 0.71), Vector2(0.53, 0.6), Vector2(0.46, 0.6), Vector2(0.4, 0.34), Vector2(0.2, -0.06), Vector2(0.14, -0.08),
		Vector2(0.11, -0.03), Vector2(0.03, 0.01), Vector2(-0.24, 0.04), Vector2(-0.37, 0.02), Vector2(-0.38, -0.2), Vector2(-0.44, -0.29), Vector2(-0.94, -0.29), Vector2(-1, -0.62), Vector2(-0.94, -0.63),
		Vector2(-0.94, -0.69), Vector2(-0.85, -0.7), Vector2(-0.83, -0.65), Vector2(0.55, -0.64), Vector2(0.65, -0.71), Vector2(0.72, -0.71), Vector2(0.73, -0.64), Vector2(0.78, -0.62), Vector2(0.78, -0.47),
		Vector2(0.82, -0.42), Vector2(0.8, -0.39), Vector2(0.67, -0.35), Vector2(0.64, -0.28), Vector2(0.64, -0.18), Vector2(0.9, 0.33)]
