extends ZombieHuman
## Zombi acorazado: antidisturbios infectado. El chaleco, el casco por detrás, los hombros y las espinilleras paran buena parte
## del daño (ZombieTypes: "armor" y "armored"); la cara, los antebrazos y los muslos lo reciben entero.


func _init() -> void:
	super("acorazado")


func _build() -> void:
	super()
	plated = true
	heavy = true


func voice_pitch() -> float:
	return 0.82
