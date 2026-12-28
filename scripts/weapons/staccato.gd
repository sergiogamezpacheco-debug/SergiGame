class_name Staccato
extends Pistola
## Staccato P, plataforma 2011: pistola precisa y competitiva. Números en RifleConfig.


func _init() -> void:
	super("staccato")
	display_name = "Staccato P"
	description = "Pistola de competición: la más precisa y con menos retroceso, con 17 balas."
	color = Color(0.78, 0.78, 0.7)
	reload_pitch = 0.94
	shape = [Vector2(1, 0.63), Vector2(0.85, 0.65), Vector2(0.86, 0.75), Vector2(0.54, 0.78), Vector2(0.48, 0.68), Vector2(0.3, 0.69), Vector2(0.35, 0.51), Vector2(0.25, -0.05), Vector2(0.13, -0.08),
		Vector2(0.05, 0), Vector2(-0.23, 0.01), Vector2(-0.29, -0.03), Vector2(-0.31, -0.28), Vector2(-0.97, -0.33), Vector2(-1, -0.63), Vector2(-0.95, -0.78), Vector2(-0.84, -0.77), Vector2(-0.83, -0.69),
		Vector2(0.58, -0.67), Vector2(0.59, -0.78), Vector2(0.67, -0.78), Vector2(0.72, -0.62), Vector2(0.81, -0.58), Vector2(0.72, -0.51), Vector2(0.74, -0.36), Vector2(0.81, -0.32), Vector2(0.97, -0.33),
		Vector2(0.71, -0.21), Vector2(0.81, 0.09), Vector2(0.68, -0.11), Vector2(0.68, -0.21), Vector2(0.61, -0.23), Vector2(0.88, 0.47)]
