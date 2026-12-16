class_name WeaponRegistry
## Lista de armas del juego. Para añadir un arma, crea su archivo (ver weapon.gd) y añádela aquí
## con un identificador corto (se usa para guardar el equipamiento).
##
## En partida solo aparecen en la rueda las armas EQUIPADAS en "Personaje y arsenal",
## con las favoritas primero (la primera favorita es la que llevas al empezar).

const ALL := {
	"pulsador": preload("res://scripts/weapons/pulsador.gd"),
	"dispersor": preload("res://scripts/weapons/dispersor.gd"),
	"cadena": preload("res://scripts/weapons/cadena.gd"),
	"mortero": preload("res://scripts/weapons/mortero_adhesivo.gd"),
	"revolver": preload("res://scripts/weapons/revolver_infernal.gd"),
	"escopeta": preload("res://scripts/weapons/escopeta_abismal.gd"),
	"clavadora": preload("res://scripts/weapons/clavadora.gd"),
	"rifle": preload("res://scripts/weapons/rifle_ruptura.gd"),
	"lanzador": preload("res://scripts/weapons/lanzador_infernal.gd"),
	"plasma": preload("res://scripts/weapons/canon_plasma.gd"),
	"espada": preload("res://scripts/weapons/espada_abismo.gd"),
	"puno": preload("res://scripts/weapons/puno_sangriento.gd"),
	"sierra": preload("res://scripts/weapons/sierra_infernal.gd"),
	"guantelete": preload("res://scripts/weapons/guantelete_contraataque.gd"),
	"voltaico": preload("res://scripts/weapons/canon_voltaico.gd"),
}

const MAX_EQUIPPED := 4


static func ids() -> Array:
	return ALL.keys()


static func create(id: String) -> Weapon:
	var w: Weapon = (ALL[id] as GDScript).new()
	w.id = id
	return w


static func create_all() -> Array[Weapon]:
	var out: Array[Weapon] = []
	for id in ALL.keys():
		out.append(create(id))
	return out


## Armas equipadas según los ajustes guardados: favoritas primero, luego el orden normal.
static func create_equipped() -> Array[Weapon]:
	var settings: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Settings")
	if settings == null:
		return create_all()
	var eq: Array = settings.get_value("equipped_weapons")
	var fav: Array = settings.get_value("favorite_weapons")
	var out: Array[Weapon] = []
	for id in ALL.keys():
		if id in eq and id in fav:
			out.append(create(id))
	for id in ALL.keys():
		if id in eq and not id in fav:
			out.append(create(id))
	if out.is_empty():
		out.append(create(ALL.keys()[0]))
	return out.slice(0, MAX_EQUIPPED)
