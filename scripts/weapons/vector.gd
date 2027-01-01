class_name Vector
extends Rifle
## KRISS Vector: subfusil. La cadencia más alta de las convencionales y casi sin subida. Números en RifleConfig.


func _init() -> void:
	super("vector")
	display_name = "KRISS Vector"
	description = "Subfusil blanco del calibre .45 que escupe 16 balas por segundo y apenas sube. Demoledor de cerca; el cargador dura dos segundos y de lejos pierde fuerza."
	color = Color(0.92, 0.94, 0.97)
	show_scale = 0.95
	reload_sounds = ["vector_mag_out", "vector_mag_in", "vector_bolt"]
	reload_pitch = 1.0
	shape = [Vector2(1, -0.09), Vector2(0.82, -0.09), Vector2(0.77, -0.11), Vector2(0.76, -0.2), Vector2(0.71, -0.22), Vector2(0.7, -0.28), Vector2(0.68, -0.22), Vector2(-0.13, -0.22), Vector2(-0.15, -0.28), Vector2(-0.18, -0.22), Vector2(-0.26, -0.2), Vector2(-0.31, -0.2), Vector2(-0.37, -0.18), Vector2(-0.43, -0.15), Vector2(-0.72, -0.14), Vector2(-0.78, -0.05), Vector2(-0.94, -0.06), Vector2(-1, -0.04), Vector2(-0.99, 0.19), Vector2(-0.99, 0.34), Vector2(-0.93, 0.36), Vector2(-0.82, 0.31), Vector2(-0.71, 0), Vector2(-0.66, -0.07), Vector2(-0.31, -0.08), Vector2(-0.23, -0.08), Vector2(-0.28, 0.05), Vector2(-0.31, 0.19), Vector2(-0.17, 0.24), Vector2(-0.04, 0.29), Vector2(0.21, 0.29), Vector2(0.12, 0.6), Vector2(0.24, 0.64), Vector2(0.36, 0.27), Vector2(0.39, 0.24), Vector2(0.46, 0.05), Vector2(0.52, 0.01), Vector2(0.78, -0.01), Vector2(0.79, -0.06), Vector2(1, -0.06)]


func _make_model(root: Node3D) -> RifleModel:
	return VectorModel.new(rifle, root)


func inspect() -> bool:
	if model == null or not model.in_view() or reload_left > 0.0 or aim > 0.0:
		return false
	return (model as VectorModel).inspect()


func view_model_tick(delta: float, firing: bool) -> void:
	if model and (aim > 0.0 or reload_left > 0.0):
		(model as VectorModel).stop_inspecting()
	super(delta, firing)
