class_name Kral
extends Escopeta
## Kral Arms Tactical, calibre 12: escopeta de corredera contundente. Números en RifleConfig.


func _init() -> void:
	super("kral")
	display_name = "Kral Arms Tactical"
	description = "Escopeta táctica del calibre 12, contundente y con los perdigones más juntos. Lleva la culata plegada por encima."
	color = Color(0.8, 0.36, 0.3)
	show_scale = 0.95
	shape = [Vector2(-1, -0.18), Vector2(-0.09, -0.19), Vector2(-0.48, -0.27), Vector2(-0.25, -0.32), Vector2(-0.08, -0.31), Vector2(-0.04, -0.37), Vector2(-0.01, -0.31), Vector2(0.07, -0.36), Vector2(0.09, -0.3),
		Vector2(0.14, -0.36), Vector2(0.19, -0.3), Vector2(0.23, -0.36), Vector2(0.28, -0.29), Vector2(0.35, -0.35), Vector2(0.38, -0.29), Vector2(0.59, -0.24), Vector2(0.87, -0.07), Vector2(0.96, -0.06),
		Vector2(0.92, 0.08), Vector2(1, 0.34), Vector2(0.83, 0.37), Vector2(0.81, 0.18), Vector2(0.72, 0.04), Vector2(0.56, 0.14), Vector2(0.43, 0.03), Vector2(-0.17, 0), Vector2(-0.21, 0.06),
		Vector2(-0.84, 0.05), Vector2(-0.97, 0), Vector2(-0.91, -0.11), Vector2(-1, -0.12)]
