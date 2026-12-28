class_name ZombieMaps
## Mapas del modo Zombis. Van aparte de los niveles de la campaña (MainMenu.LEVELS y Campaign.LEVEL_ORDER).
##
## AÑADIR UN MAPA: una entrada en MAPS, {"id": {"name": ..., "text": ..., "scene": "res://..."}}.
## El menú lo enseña solo. Todavía no hay ninguno: se crean en otra fase.

const MAPS := {}


static func exists(id: String) -> bool:
	return MAPS.has(id)
