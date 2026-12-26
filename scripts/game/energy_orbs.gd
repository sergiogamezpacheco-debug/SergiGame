class_name EnergyOrbs
extends ManaOrbs
## Partículas de energía: el mismo vuelo que las de Maná, en amarillo, y llenan la barra de energía.

const ENERGY_COLOR := Color(1.0, 0.85, 0.2)

## Cuánto llenan (mejora Absorción energética). Lo pone AbilityRunner.
var gain := 1.0


func _init() -> void:
	colors = [ENERGY_COLOR]
	pool_share = 0.3


func _landed(_i: int) -> void:
	pass   # el color de la última recogida es solo del contador de Maná


func _deposit(amount: int) -> void:
	Progression.add_energy(amount * gain)
