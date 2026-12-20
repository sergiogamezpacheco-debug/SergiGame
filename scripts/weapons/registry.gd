class_name WeaponRegistry
## Arsenal oficial del juego (8 armas). Para añadir un arma, crea su archivo (ver weapon.gd)
## y añádela aquí con un identificador corto (se usa para guardar el equipamiento).
##
## En partida solo aparecen en la rueda las armas EQUIPADAS en "Personaje y arsenal",
## con las favoritas primero (la primera favorita es la que llevas al empezar).

const ALL := {
	"voltaico": preload("res://scripts/weapons/canon_voltaico.gd"),
	"katana": preload("res://scripts/weapons/katana_infernal.gd"),
	"misiles": preload("res://scripts/weapons/lanzamisiles.gd"),
	"minigun": preload("res://scripts/weapons/minigun_doble.gd"),
	"cola": preload("res://scripts/weapons/burst_cola.gd"),
	"matadora": preload("res://scripts/weapons/matadora.gd"),
	"infierno": preload("res://scripts/weapons/infierno_liquido.gd"),
	"hojas": preload("res://scripts/weapons/hojas_gemelas.gd"),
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


## Armas equipadas según los ajustes guardados: favoritas primero (en el orden en que se
## marcaron), luego el orden normal.
static func create_equipped() -> Array[Weapon]:
	var settings: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Settings")
	if settings == null:
		return create_all()
	var eq: Array = settings.get_value("equipped_weapons")
	var fav: Array = settings.get_value("favorite_weapons")
	var out: Array[Weapon] = []
	for id in fav:
		if id in eq and ALL.has(id):
			out.append(create(id))
	for id in ALL.keys():
		if id in eq and not id in fav:
			out.append(create(id))
	if out.is_empty():
		out.append(create(ALL.keys()[0]))
	return out.slice(0, MAX_EQUIPPED)
