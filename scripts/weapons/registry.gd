class_name WeaponRegistry
## Lista de armas del juego, en el orden en que aparecen en la rueda.
## Para añadir un arma, crea su archivo (ver weapon.gd) y añádela aquí.


static func create_all() -> Array[Weapon]:
	return [
		Pulsador.new(),
		Dispersor.new(),
		Cadena.new(),
		MorteroAdhesivo.new(),
	]
