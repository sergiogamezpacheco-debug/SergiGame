class_name RewardConfig
## Recompensas de jefes y de exploración: qué da cada uno. Todo se cambia aquí, sin tocar nada más.
## LAS CANTIDADES Y LOS COLECCIONABLES SON PROVISIONALES.
##
## Una recompensa es un diccionario, todo opcional:
##   {"mana": cantidad, "collectibles": [ids], "items": [ids], "visuals": [ids]}
## Aquí no van mejoras de estadísticas ni habilidades: esas se compran en su árbol.
## Los identificadores se guardan en la partida: no los cambies una vez publicados.

## Coleccionables, objetos especiales y modificaciones visuales: {id: nombre que ve el jugador}.
const COLLECTIBLES := {
	"reliquia_nivel1": "Reliquia de Despertar",
	"reliquia_nivel2": "Reliquia de la Fundición",
	"reliquia_nivel3": "Reliquia de la Fábrica de Guerra",
	"reliquia_nivel4": "Reliquia de los Mil Ninjas",
	"reliquia_japon2": "Reliquia de la capital",
	"reliquia_nivel5": "Reliquia del Templo del Samurái",
	"reliquia_nivel6": "Reliquia de la Jungla Maldita",
	"reliquia_nivel7": "Reliquia de la ciudadela",
	"reliquia_mexico3": "Reliquia de la Serpiente",
}
## Sin definir todavía: se añaden aquí cuando se decidan. Las visuales van por partes del robot:
##   {id: {"name": nombre, "part": una de UpgradeConfig.VISUAL_PARTS}}
const ITEMS := {}
static var VISUALS := {}

## Jefes. La primera victoria en la campaña da su arma, si tiene, y, además, "reward". El Maná que
## suelta el jefe al morir es aparte (ManaConfig.BOSSES).
##   level     nivel de la campaña donde está.
##   weapon    arma exclusiva: está bloqueada en la campaña hasta vencerlo. Es opcional.
##   pending   el jefe aún no existe en el juego: su arma no se bloquea, porque no se podría ganar.
## JEFE NUEVO: una línea aquí, su ajuste "<id>_defeated" en Settings.DEFAULTS y en
## Progression.CAMPAIGN_KEYS, y Progression.defeat_boss("<id>") cuando muera.
static var bosses := {
	"samurai": {"name": "Samurái Infernal", "level": "nivel5", "reward": {}},   # no da nada: la recompensa de Japón es del Ronin
	"ronin": {"name": "Ronin carmesí", "level": "nivel5", "weapon": "katana", "reward": {}},
	"guardian": {"name": "Guardián Serpentino", "level": "mexico3", "weapon": "brazales", "reward": {}},
	"grandullon": {"name": "Grandullón", "level": "nivel3", "weapon": "minigun", "reward": {}},
}

## Maná de un objeto destructible que esconde un secreto: lo mismo que un contenedor grande.
const HIDDEN_MANA: int = ManaConfig.OBJECTS["contenedor_grande"]

## Secretos por nivel. No forman parte del mapa: SecretSpots los coloca encima al cargarlo.
##   kind   "room" habitación oculta, "path" camino alternativo, "zone" zona secreta,
##          "hard" lugar difícil de alcanzar, "destructible" objeto que hay que romper.
##   pos    sobre el suelo.
##   route  ruta alternativa del nivel (posición en alt_routes) por la que se llega, para las pruebas.
static var secrets := {
	"nivel1": [
		{"id": "nivel1_ventilacion", "name": "la sala de ventilación", "kind": "room", "pos": Vector3(42.9, 0, -71), "route": 2, "reward": {"collectibles": ["reliquia_nivel1"]}},
		{"id": "nivel1_almacen", "name": "el almacén derrumbado", "kind": "destructible", "pos": Vector3(48.6, 0, 70.9), "route": 1, "reward": {"mana": HIDDEN_MANA}},
	],
	"nivel2": [
		{"id": "nivel2_crisol", "name": "la plataforma del crisol", "kind": "zone", "pos": Vector3(166, 3, 31), "route": 5, "reward": {"collectibles": ["reliquia_nivel2"]}},
		{"id": "nivel2_mirador", "name": "el mirador del abismo", "kind": "destructible", "pos": Vector3(68.6, 5, -33.4), "route": 3, "reward": {"mana": HIDDEN_MANA}},
	],
	"nivel3": [
		{"id": "nivel3_pasarela", "name": "la pasarela de observación", "kind": "zone", "pos": Vector3(150, 8, -8), "route": 0, "reward": {"collectibles": ["reliquia_nivel3"]}},
		{"id": "nivel3_canal", "name": "el otro lado del canal", "kind": "destructible", "pos": Vector3(65.2, 0, 27), "route": 1, "reward": {"mana": HIDDEN_MANA}},
	],
	"nivel4": [
		{"id": "nivel4_santuario", "name": "el santuario del jardín", "kind": "room", "pos": Vector3(-97, 1, -19), "route": 1, "reward": {"collectibles": ["reliquia_nivel4"]}},
		{"id": "nivel4_islote", "name": "el islote del precipicio", "kind": "destructible", "pos": Vector3(73, 8, -20.2), "route": 2, "reward": {"mana": HIDDEN_MANA}},
	],
	"japon2": [
		{"id": "japon2_casa", "name": "la casa quemada", "kind": "room", "pos": Vector3(-81, 0.3, -28), "route": 12, "reward": {"collectibles": ["reliquia_japon2"]}},
		{"id": "japon2_terraza", "name": "la terraza del mercado", "kind": "destructible", "pos": Vector3(-53.6, 9.2, 41.4), "route": 1, "reward": {"mana": HIDDEN_MANA}},
	],
	"nivel5": [
		{"id": "nivel5_islote", "name": "el islote norte", "kind": "hard", "pos": Vector3(79, 12, -22), "route": 1, "reward": {"collectibles": ["reliquia_nivel5"]}},
		{"id": "nivel5_jardines", "name": "los jardines interiores", "kind": "destructible", "pos": Vector3(-9.6, 4, -19.4), "route": 0, "reward": {"mana": HIDDEN_MANA}},
	],
	"nivel6": [
		{"id": "nivel6_cueva", "name": "la cueva de los hongos de jade", "kind": "path", "pos": Vector3(-85, 0, -19), "route": 0, "reward": {"collectibles": ["reliquia_nivel6"]}},
		{"id": "nivel6_barranco", "name": "el islote del barranco", "kind": "destructible", "pos": Vector3(30.8, 0, -18.9), "route": 2, "reward": {"mana": HIDDEN_MANA}},
	],
	"nivel7": [
		{"id": "nivel7_torre", "name": "la torre de vigilancia", "kind": "hard", "pos": Vector3(-30, 18, -32), "route": 2, "reward": {"collectibles": ["reliquia_nivel7"]}},
		{"id": "nivel7_puente", "name": "el puente norte de la sima", "kind": "destructible", "pos": Vector3(110.4, 12, 27.4), "route": 4, "reward": {"mana": HIDDEN_MANA}},
	],
	"mexico3": [
		{"id": "mexico3_cripta", "name": "el pasadizo de la cripta", "kind": "path", "pos": Vector3(0, -7, 32), "route": 1, "reward": {"collectibles": ["reliquia_mexico3"]}},
		{"id": "mexico3_ofrendas", "name": "la cámara de las ofrendas", "kind": "destructible", "pos": Vector3(86.6, -20, 32.4), "route": 8, "reward": {"mana": HIDDEN_MANA}},
	],
}


## Jefe que hay que vencer para tener el arma, o "" si no depende de ninguno.
static func boss_of_weapon(weapon: String) -> String:
	for id: String in bosses:
		if bosses[id].get("weapon", "") == weapon and not bosses[id].get("pending", false):
			return id
	return ""


static func secret(id: String) -> Dictionary:
	for level: String in secrets:
		for def: Dictionary in secrets[level]:
			if def["id"] == id:
				return def
	return {}


## Lo que se enseña al jugador: una línea por cosa ganada.
static func describe(reward: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if int(reward.get("mana", 0)) > 0:
		out.append("+%d de Maná" % int(reward["mana"]))
	for id in reward.get("collectibles", []):
		out.append("Coleccionable: %s" % COLLECTIBLES.get(id, id))
	for id in reward.get("items", []):
		out.append("Objeto especial: %s" % ITEMS.get(id, id))
	for id in reward.get("visuals", []):
		out.append("Modificación visual: %s" % VISUALS.get(id, {"name": id})["name"])
	return out
