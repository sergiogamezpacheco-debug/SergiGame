class_name Ak47
extends Rifle
## AK-47: fusil convencional de golpe fuerte. Solo automático; sube mucho y se abre al insistir, así que
## rinde más de cerca y a media distancia. Números en RifleConfig.


func _init() -> void:
	super("ak47")
	reload_pitch = 1.0
	display_name = "AK-47"
	description = "Fusil automático de golpe fuerte. Sube bastante al disparar: rinde de cerca y a media distancia."
	color = Color(0.93, 0.5, 0.2)
	shape = [Vector2(-1.0, -0.09), Vector2(-0.69, -0.14), Vector2(-0.64, -0.12), Vector2(-0.45, -0.16), Vector2(-0.4, -0.23), Vector2(0.09, -0.23), Vector2(0.11, -0.26),
		Vector2(0.68, -0.24), Vector2(0.75, -0.19), Vector2(0.89, -0.19), Vector2(0.92, -0.29), Vector2(0.97, -0.29), Vector2(1.0, -0.19), Vector2(1.0, -0.14),
		Vector2(0.5, -0.11), Vector2(0.19, -0.08), Vector2(0.03, -0.08), Vector2(0.08, 0.06), Vector2(0.21, 0.19), Vector2(0.14, 0.3), Vector2(-0.04, 0.14), Vector2(-0.12, -0.07),
		Vector2(-0.29, -0.06), Vector2(-0.37, 0.16), Vector2(-0.46, 0.15), Vector2(-0.43, -0.04), Vector2(-0.45, -0.05), Vector2(-0.95, 0.13)]
