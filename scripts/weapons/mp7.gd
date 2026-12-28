class_name Mp7
extends Rifle
## HK MP7: subfusil. Mucha cadencia y movilidad a corta distancia. Números en RifleConfig.


func _init() -> void:
	super("mp7")
	display_name = "HK MP7"
	description = "Subfusil pequeño y rapidísimo, con 40 balas. Te mueves un 5 % más rápido con él, pero de lejos pierde fuerza."
	color = Color(0.5, 0.75, 0.85)
	show_scale = 0.95
	reload_sounds = ["subfusil_mag_out", "subfusil_mag_in", "subfusil_bolt"]
	reload_pitch = 1.08
	shape = [Vector2(1, -0.3), Vector2(0.95, 0.07), Vector2(0.87, 0.05), Vector2(0.82, -0.27), Vector2(0.44, -0.27), Vector2(0.41, -0.15), Vector2(0.06, -0.14), Vector2(0.04, 0.16), Vector2(0.01, 0.18),
		Vector2(-0.06, 0.51), Vector2(-0.23, 0.49), Vector2(-0.12, 0.19), Vector2(-0.17, 0.18), Vector2(-0.14, -0.08), Vector2(-0.32, -0.08), Vector2(-0.37, -0.2), Vector2(-0.43, -0.16), Vector2(-0.81, -0.16),
		Vector2(-0.87, -0.2), Vector2(-0.86, -0.25), Vector2(-1, -0.25), Vector2(-1, -0.31), Vector2(-0.85, -0.3), Vector2(-0.86, -0.36), Vector2(-0.8, -0.41), Vector2(-0.7, -0.41), Vector2(-0.67, -0.51),
		Vector2(-0.59, -0.42), Vector2(0.18, -0.42), Vector2(0.25, -0.46), Vector2(0.27, -0.52), Vector2(0.3, -0.43), Vector2(0.45, -0.41), Vector2(0.42, -0.3)]
