class_name WeaponRegistry
## Arsenal del juego: las 8 armas oficiales, los Brazales Serpiente (recompensa de un jefe) y las armas
## convencionales (CONVENTIONAL), que se compran en la tienda. Para añadir un arma, crea su archivo (ver weapon.gd)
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
	"brazales": preload("res://scripts/weapons/brazales_serpiente.gd"),
	"ak47": preload("res://scripts/weapons/ak47.gd"),
	"m16": preload("res://scripts/weapons/m16.gd"),
	"pistola": preload("res://scripts/weapons/pistola.gd"),
	"escopeta": preload("res://scripts/weapons/escopeta.gd"),
	"usc": preload("res://scripts/weapons/usc.gd"),
	"mp7": preload("res://scripts/weapons/mp7.gd"),
	"hk416": preload("res://scripts/weapons/hk416.gd"),
	"scar": preload("res://scripts/weapons/scar.gd"),
	"ksg": preload("res://scripts/weapons/ksg.gd"),
	"kral": preload("res://scripts/weapons/kral.gd"),
	"m4": preload("res://scripts/weapons/m4.gd"),
	"recortada": preload("res://scripts/weapons/recortada.gd"),
	"echelon": preload("res://scripts/weapons/echelon.gd"),
	"staccato": preload("res://scripts/weapons/staccato.gd"),
}

## Armas convencionales ("normales" en la tienda). Las demás son legendarias.
const CONVENTIONAL := ["ak47", "m16", "pistola", "escopeta", "usc", "mp7", "hk416", "scar", "ksg", "kral", "m4", "recortada", "echelon", "staccato"]

const MAX_EQUIPPED := 4
## Armas bloqueadas en la campaña hasta vencer a un jefe: la Minigun doble (Grandullón,
## nivel 3), la Katana infernal (Ronin carmesí, Japón 3) y los Brazales Serpiente (Guardián, México 3). Las reparte RewardConfig.bosses.
## En los niveles de pruebas (sala de pruebas, Fundición, zonas de bestias y del jefe) se puede
## usar siempre, pero eso no las desbloquea en la campaña. También se pueden comprar en la tienda (ShopConfig).


static func _settings() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Settings")


## ¿Se ha vencido ya al Samurái infernal en la campaña?
static func samurai_defeated() -> bool:
	var st := _settings()
	return st != null and bool(st.get_value("samurai_defeated"))


## ¿Se ha vencido ya al Guardián Serpentino en la campaña?
static func guardian_defeated() -> bool:
	var st := _settings()
	return st != null and bool(st.get_value("guardian_defeated"))


## Bloqueada en la campaña (todavía no se ha vencido a su jefe ni se ha comprado).
static func locked(id: String) -> bool:
	var boss := RewardConfig.boss_of_weapon(id)
	return boss != "" and not Progression.boss_defeated(boss) and not id in _settings().get_value("kept_weapons") and not Progression.bought("weapons", id)


## Convencional a la venta y sin comprar: no se puede equipar ni usar en ningún nivel.
static func unbought(id: String) -> bool:
	return id in CONVENTIONAL and ShopConfig.price("weapons", id) >= 0 and not Progression.bought("weapons", id)


## ¿Estamos en un nivel de campaña? (las reglas de bloqueo solo se aplican ahí)
static func in_campaign() -> bool:
	var main_script := load("res://scripts/main.gd") as GDScript
	return main_script != null and String(main_script.get("level_kind")) in Campaign.LEVEL_ORDER


## ¿Se puede usar aquí? Las de jefe solo se bloquean en la campaña.
static func usable_here(id: String) -> bool:
	return not unbought(id) and not (locked(id) and in_campaign())


static func ids() -> Array:
	return ALL.keys()


static func create(id: String) -> Weapon:
	var w: Weapon = (ALL[id] as GDScript).new()
	w.id = id
	if w is Rifle and _settings():
		(w as Rifle).set_attachments(_settings().loadout(id))
		(w as Rifle).set_skin(Progression.cosmetic_on(id))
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
	var taken: Array = []
	for id in fav:
		if id in eq and ALL.has(id) and usable_here(id):
			out.append(create(id))
			taken.append(id)
	for id in ALL.keys():
		if id in eq and not id in fav and usable_here(id):
			out.append(create(id))
			taken.append(id)
	# Un arma equipada pero bloqueada aquí (la Katana antes de vencer al Ronin) se
	# sustituye por otra del arsenal para seguir llevando las mismas armas.
	var want := mini(eq.size(), MAX_EQUIPPED)
	for id in ALL.keys():
		if out.size() >= want:
			break
		if not id in taken and usable_here(id):
			out.append(create(id))
			taken.append(id)
	if out.is_empty():
		out.append(create(ALL.keys()[0]))
	return out.slice(0, MAX_EQUIPPED)
