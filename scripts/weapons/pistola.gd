class_name Pistola
extends Rifle
## Pistola pesada, y base de las demás pistolas (Echelon y Staccato): arma secundaria. Pocas balas, muy fuertes y precisas, con mucho retroceso. Semiautomática.
## Números en RifleConfig.


func _init(p_rifle := "pistola") -> void:
	super(p_rifle)
	show_scale = 1.55
	show_offset = Vector3(0, 0.14, 0)
	reload_sounds = ["pistola_mag_out", "pistola_mag_in", "pistola_slide"]
	reload_pitch = 1.0 if rifle == "pistola" else 1.12
	if rifle != "pistola":
		return
	display_name = "Pistola pesada"
	description = "Pistola grande de metal plateado. Cada bala pega muy fuerte y va recta, pero el retroceso es alto y solo lleva siete."
	color = Color(0.82, 0.84, 0.88)
	shape = [Vector2(-0.95, -0.42), Vector2(-0.86, -0.42), Vector2(-0.84, -0.48), Vector2(-0.78, -0.42), Vector2(0.44, -0.42), Vector2(0.5, -0.48), Vector2(0.62, -0.47), Vector2(0.66, -0.36),
		Vector2(0.78, -0.35), Vector2(0.73, -0.2), Vector2(0.75, -0.13), Vector2(0.95, -0.06), Vector2(0.93, -0.02), Vector2(0.7, -0.02), Vector2(0.62, 0.08), Vector2(0.66, 0.3),
		Vector2(0.78, 0.72), Vector2(0.76, 0.84), Vector2(0.16, 0.84), Vector2(0.2, 0.7), Vector2(0.14, 0.24), Vector2(0.1, 0.27), Vector2(-0.24, 0.27), Vector2(-0.25, 0.04), Vector2(-0.34, -0.04), Vector2(-0.93, -0.06), Vector2(-0.97, -0.12)]


func _make_model(root: Node3D) -> RifleModel:
	return PistolModel.new(rifle, root)
