class_name ZombieMaps
## Mapas del modo Zombis. Van aparte de los niveles de la campaña (MainMenu.LEVELS y Campaign.LEVEL_ORDER).
##
## AÑADIR UN MAPA: una entrada en MAPS con su nombre, texto, imagen y el guion del nivel (hereda de
## LevelBase). El menú lo enseña solo y ZombieExplore lo carga.

const MAPS := {
	"granja": {
		"name": "GRANJA",
		"text": "Una casa de dos plantas en mitad del campo, con granero, maizal, huerto y un prado despejado. Hay puertas y ventanas por todos los lados.",
		"image": "res://assets/zombies/granja.jpg",
		"level": "res://scripts/zombies/maps/level_granja.gd",
	},
}

## Mapa que se está visitando.
static var current := ""


static func exists(id: String) -> bool:
	return MAPS.has(id)


## Mapa elegido por el jugador (el primero si no hay ninguno guardado o ya no existe).
static func selected() -> String:
	var id := ZombieSave.selected_map()
	return id if exists(id) else MAPS.keys()[0]


static func create(id: String) -> LevelBase:
	return (load(MAPS[id]["level"]) as GDScript).new()
