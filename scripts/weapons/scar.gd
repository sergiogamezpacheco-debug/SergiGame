class_name Scar
extends Rifle
## SCAR-H / Mk 17: fusil de batalla. Mucho daño por disparo y mucho retroceso. Números en RifleConfig.


func _init() -> void:
	super("scar")
	display_name = "SCAR-H / Mk 17"
	description = "Fusil de batalla: cada bala pega muy fuerte y llega lejísimos, pero el retroceso es alto y solo lleva 20. Su botón redondo cambia entre semiautomático y automático."
	color = Color(0.86, 0.72, 0.48)
	reload_sounds = ["batalla_mag_out", "batalla_mag_in", "batalla_bolt"]
	reload_pitch = 1.0
	has_special = true
	set_mode(last_modes.get(rifle, "auto"))
	shape = [Vector2(0.98, 0.2), Vector2(0.94, 0.21), Vector2(0.93, 0.18), Vector2(0.88, 0.14), Vector2(0.78, 0.02), Vector2(0.49, 0), Vector2(0.38, 0.01), Vector2(0.36, 0.03), Vector2(0.42, 0.24),
		Vector2(0.32, 0.25), Vector2(0.24, 0.08), Vector2(0.21, 0.1), Vector2(0.1, 0.1), Vector2(0.1, 0.26), Vector2(-0.06, 0.25), Vector2(-0.06, 0.06), Vector2(-0.1, -0.04), Vector2(-0.47, -0.04),
		Vector2(-0.48, -0.08), Vector2(-0.57, -0.09), Vector2(-1, -0.09), Vector2(-1, -0.13), Vector2(-0.56, -0.12), Vector2(-0.55, -0.17), Vector2(-0.47, -0.17), Vector2(-0.44, -0.26), Vector2(-0.41, -0.2),
		Vector2(0.29, -0.2), Vector2(0.34, -0.2), Vector2(0.37, -0.26), Vector2(0.38, -0.22), Vector2(0.42, -0.18), Vector2(0.88, -0.12), Vector2(0.99, -0.13)]
