class_name LightSwitch
extends Node3D
## Palanca que enciende y apaga los focos de la casa. Todas mandan sobre lo mismo (FarmNight).

const RANGE := 2.2

var night: FarmNight
var _lever: MeshInstance3D
var _led: StandardMaterial3D


func _ready() -> void:
	_lever = MeshInstance3D.new()
	_lever.mesh = Kit.bbox(Vector3(0.045, 0.15, 0.03), 0.01)
	_lever.material_override = Art.plate(Color(0.62, 0.08, 0.05), 0.2, 0.5)
	add_child(_lever)
	var led := MeshInstance3D.new()
	led.mesh = Kit.cyl(0.014, 0.014, 0.012, 8)
	led.transform = Kit.at(Vector3(0.07, -0.11, 0), 0, Vector3(90, 0, 0))
	_led = StandardMaterial3D.new()
	_led.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led.material_override = _led
	add_child(led)
	for m: MeshInstance3D in [_lever, led]:
		m.visibility_range_end = 25.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_state(false)


func attach(n: FarmNight) -> void:
	night = n
	add_to_group("refuge_interact")


func show_state(on: bool) -> void:
	_lever.transform = Transform3D(Basis(Vector3.RIGHT, 0.7 if on else -0.7), Vector3(0, 0.035 if on else -0.035, -0.03))
	_led.albedo_color = Color(0.3, 1.0, 0.35) if on else Color(0.9, 0.15, 0.1)


func interact_point() -> Vector3:
	return global_position - global_basis.z * 0.12


func interact_range() -> float:
	return RANGE


func interact_options(_player: Player) -> Array:
	return [{"id": "toggle", "text": "APAGAR FOCOS" if night.spots_on else "ENCENDER FOCOS", "sub": "INTERACTUAR", "direct": true}]


func interact(_id: String, _player: Player) -> void:
	night.set_spots(not night.spots_on)
	Sfx.play("rifle_selector", 0.6, 0.0)
