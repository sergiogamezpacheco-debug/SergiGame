class_name WeaponRegistry
## Arsenal del juego: las 8 armas oficiales, los Brazales Serpiente (recompensa de un jefe) y las armas
## convencionales (CONVENTIONAL), que se compran en la tienda. Para añadir un arma, crea su archivo (ver weapon.gd)
## y añádela aquí con un identificador corto (se usa para guardar el equipamiento).
##
## En partida se llevan las DOS armas equipadas en "Personaje y arsenal": la principal (arriba en el HUD) y la secundaria.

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
	"vector": preload("res://scripts/weapons/vector.gd"),
}

## Armas convencionales ("normales" en la tienda). Las demás son legendarias.
const CONVENTIONAL := ["ak47", "m16", "pistola", "escopeta", "usc", "mp7", "hk416", "scar", "ksg", "kral", "m4", "recortada", "echelon", "staccato", "vector"]

## Dos ranuras y ninguna más, decidido por Sergio: una principal y una secundaria.
const SLOTS: Array[String] = ["principal", "secundaria"]
const MAX_EQUIPPED := 2
## Solo lo cambian las pruebas de armas, para llevarlas todas a la vez.
static var free_slots := false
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


## Ranura de un arma. Las legendarias de fuego son principales; las de cuerpo a cuerpo, secundarias.
static func slot_of(id: String) -> String:
	if not _slots.has(id):
		_slots[id] = ((ALL[id] as GDScript).new() as Weapon).slot_name()
	return _slots[id]

static var _slots := {}


## Deja una lista de armas en una por ranura: [principal, secundaria]. Manda la primera favorita, luego la primera de la lista
## y, si una ranura queda vacía, la de serie.
static func arrange(ids_: Array, favorites: Array, ok: Callable = func(_id: String) -> bool: return true) -> Array:
	var out: Array = []
	for slot in SLOTS:
		var pool: Array = favorites.filter(func(id: Variant) -> bool: return id in ids_) + ids_ + (_settings().DEFAULTS["equipped_weapons"] as Array if _settings() else []) + ALL.keys()
		for id: Variant in pool:
			if ALL.has(id) and slot_of(id) == slot and ok.call(id):
				out.append(id)
				break
	return out


## Las dos armas equipadas, la principal primero. Una bloqueada aquí (la Katana antes de vencer al Ronin) se cambia por otra
## de su misma ranura.
static func create_equipped() -> Array[Weapon]:
	var settings := _settings()
	if settings == null:
		return create_all()
	var eq: Array = settings.get_value("equipped_weapons")
	var fav: Array = settings.get_value("favorite_weapons")
	var out: Array[Weapon] = []
	var chosen: Array = arrange(eq, fav, usable_here)
	if free_slots and eq.any(usable_here):
		chosen = fav.filter(func(id: String) -> bool: return id in eq)
		chosen.append_array(ALL.keys().filter(func(id: String) -> bool: return id in eq and not id in fav))
		chosen = chosen.filter(func(id: String) -> bool: return usable_here(id))
	for id: String in chosen:
		out.append(create(id))
	return out


## Lo que hay que guardar de un arma que cambia de manos: cuál es, sus piezas y su munición.
static func pack(w: Weapon) -> Dictionary:
	return {"id": w.id, "parts": (w as Rifle).attachments.duplicate() if w is Rifle else {}, "skin": (w as Rifle).skin if w is Rifle else "",
		"mag": w.mag, "reserve": w.reserve, "stock": w.stock, "energy": w.energy}


## El arma de un pack(), tal como estaba. `limited`: con la munición contada del modo Zombis.
static func unpack(s: Dictionary, limited := false) -> Weapon:
	var id := str(s.get("id", ""))
	if not ALL.has(id):
		return null
	var w: Weapon = (ALL[id] as GDScript).new()
	w.id = id
	if w is Rifle:
		(w as Rifle).set_attachments(s.get("parts", {}))
		(w as Rifle).set_skin(str(s.get("skin", "")))
	if limited:
		AmmoConfig.limit(w)
	w.refill()
	w.mag = clampi(int(s.get("mag", w.mag)), 0, w.mag_size)
	w.reserve = clampi(int(s.get("reserve", w.reserve)), 0, maxi(w.reserve_max, 0))
	w.stock = clampi(int(s.get("stock", w.stock)), 0, maxi(w.stock_max, 0))
	w.energy = clampf(float(s.get("energy", 1.0)), 0.0, 1.0)
	w.energy_locked = w.uses_energy and w.energy <= 0.0
	return w
