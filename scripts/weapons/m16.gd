class_name M16
extends Rifle
## M16: fusil convencional preciso y manejable, con tres modos de tiro (semiautomático, ráfaga de tres y
## automático). El modo se cambia con el botón especial de siempre. Números en RifleConfig.

## Último modo elegido: se conserva al cambiar de nivel o reaparecer.
static var last_mode := "auto"


func _init() -> void:
	super("m16")
	display_name = "M16"
	description = "Fusil preciso y con poco retroceso. Su botón redondo cambia entre semiautomático, ráfaga de tres y automático."
	color = Color(0.62, 0.72, 0.8)
	has_special = true
	set_mode(last_mode)
	shape = [Vector2(-1.0, -0.09), Vector2(-0.45, -0.09), Vector2(-0.42, -0.11), Vector2(-0.39, -0.19), Vector2(-0.34, -0.2), Vector2(-0.09, -0.18), Vector2(-0.06, -0.12),
		Vector2(0.58, -0.12), Vector2(0.65, -0.2), Vector2(0.68, -0.19), Vector2(0.69, -0.09), Vector2(1.0, -0.09), Vector2(1.0, -0.05), Vector2(0.68, -0.05), Vector2(0.58, -0.01),
		Vector2(-0.06, -0.01), Vector2(-0.08, 0.08), Vector2(-0.05, 0.28), Vector2(-0.16, 0.31), Vector2(-0.21, 0.11), Vector2(-0.33, 0.11), Vector2(-0.4, 0.24), Vector2(-0.49, 0.22),
		Vector2(-0.4, 0.04), Vector2(-0.45, 0.01), Vector2(-0.96, 0.17)]


func set_mode(m: String) -> void:
	super(m)
	if has_special:
		last_mode = m
