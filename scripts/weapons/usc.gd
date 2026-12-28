class_name Usc
extends Rifle
## HK USC: subfusil/carabina. Cómodo y controlable. Números en RifleConfig.


func _init() -> void:
	super("usc")
	display_name = "HK USC"
	description = "Carabina de polímero muy cómoda: retroceso bajo, buena precisión y ritmo tranquilo."
	color = Color(0.55, 0.68, 0.6)
	reload_sounds = ["subfusil_mag_out", "subfusil_mag_in", "subfusil_bolt"]
	reload_pitch = 0.92
	shape = [Vector2(-1, -0.35), Vector2(-0.65, -0.37), Vector2(-0.61, -0.55), Vector2(-0.56, -0.55), Vector2(-0.51, -0.44), Vector2(-0.25, -0.43), Vector2(-0.19, -0.46), Vector2(0.26, -0.46), Vector2(0.29, -0.53),
		Vector2(0.32, -0.45), Vector2(0.41, -0.46), Vector2(0.56, -0.32), Vector2(1, -0.27), Vector2(0.99, 0.02), Vector2(0.82, -0.01), Vector2(0.51, -0.19), Vector2(0.39, -0.18), Vector2(0.37, -0.12),
		Vector2(0.46, 0.12), Vector2(0.31, 0.16), Vector2(0.26, -0.03), Vector2(0.11, -0.01), Vector2(0.01, -0.04), Vector2(-0.03, -0.01), Vector2(-0.14, 0.55), Vector2(-0.27, 0.53), Vector2(-0.15, -0.05),
		Vector2(-0.16, -0.19), Vector2(-0.25, -0.24), Vector2(-0.59, -0.25), Vector2(-0.62, -0.16), Vector2(-0.64, -0.16), Vector2(-0.64, -0.29), Vector2(-1, -0.31)]
