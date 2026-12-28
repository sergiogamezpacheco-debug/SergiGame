extends ZombieHuman
## Zombi granjero: solo sale en GRANJA. Se comporta como el normal; sin herramientas ni habilidades propias.


func _init() -> void:
	super("granjero")


func voice_pitch() -> float:
	return 0.9
