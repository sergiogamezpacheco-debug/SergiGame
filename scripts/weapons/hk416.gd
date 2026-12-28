class_name Hk416
extends Rifle
## HK416 / MR223: fusil de asalto equilibrado, con semiautomático y automático. Números en RifleConfig.


func _init() -> void:
	super("hk416")
	display_name = "HK416 / MR223"
	description = "Fusil de asalto equilibrado y versátil, preciso hasta lejos. Su botón redondo cambia entre semiautomático y automático."
	color = Color(0.68, 0.7, 0.74)
	reload_pitch = 1.04
	has_special = true
	set_mode(last_modes.get(rifle, "auto"))
	shape = [Vector2(1, -0.22), Vector2(0.96, 0.05), Vector2(0.92, 0.08), Vector2(0.83, 0.07), Vector2(0.69, -0.06), Vector2(0.62, -0.07), Vector2(0.61, -0.15), Vector2(0.51, -0.16), Vector2(0.49, -0.05),
		Vector2(0.56, 0.22), Vector2(0.44, 0.23), Vector2(0.4, 0.03), Vector2(0.35, 0.06), Vector2(0.25, 0.04), Vector2(0.21, 0.38), Vector2(0.04, 0.36), Vector2(0.08, 0.12), Vector2(0.08, -0.11),
		Vector2(-0.67, -0.11), Vector2(-0.67, -0.18), Vector2(-1, -0.18), Vector2(-1, -0.23), Vector2(-0.67, -0.22), Vector2(-0.63, -0.37), Vector2(-0.57, -0.29), Vector2(0.07, -0.29), Vector2(0.09, -0.31),
		Vector2(0.41, -0.31), Vector2(0.45, -0.38), Vector2(0.49, -0.29), Vector2(0.53, -0.28), Vector2(0.54, -0.24), Vector2(0.96, -0.26)]
