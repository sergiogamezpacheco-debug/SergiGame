class_name AccessoryConfig
## Accesorios de las armas convencionales: todo lo que los define, junto.
## VALORES PROVISIONALES: se equilibran aquí, sin tocar nada más.
##
##   name, slot     nombre y categoría (hueco de RifleConfig.SLOTS). Solo cabe uno por hueco
##   rifles         armas compatibles
##   anchor         punto del fusil (ancla_*) donde se monta
##   hides          piezas del arma que sustituye, por arma ("*" = todas las demás)
##   rides          pieza móvil de la que cuelga, por arma (la corredera de una pistola, por ejemplo)
##   add, mult      valores de RifleConfig que cambia: suma y proporción (0.25 = un 25 % más). Las
##                  proporciones de varios accesorios se suman entre sí antes de aplicarse
##   effects        lo que no es un número: "sound" (sonido de disparo propio), "no_tracer" (sin trazadora),
##                  "hand" (postura de la mano izquierda: vertical o angular), "scope" (se mira por un ocular),
##                  "laser" (punto rojo donde apunta el arma)
##   cosmetic       solo cambia el aspecto: no lleva add ni mult
##   set, forms     opcionales: juego de modelos propio (accesorios_<set>.glb) y nombre de su modelo en un arma concreta
##   text           descripción breve;  pros, cons  ventajas y desventajas. Se enseñan en CustomizeScreen
##
## AÑADIR UN ACCESORIO: su línea aquí, su modelo, con el mismo nombre, en tools/gen_common_accessories.py, su imagen
## con tools/render_accessory_icons.tscn y su precio en ShopConfig.ACCESSORIES.
## AÑADIR UN ARMA: su ficha en RifleConfig.RIFLES y su nombre en `rifles`. Si un accesorio necesita una forma propia
## para ella, va en su modelo como "x_<accesorio>" (ver RifleModel.piece).
##
## Lo que lleva cada arma se guarda en Settings ("rifle_loadouts"); lo comprado, en Progression.

const BOTH := ["ak47", "m16"]
const SMGS := ["usc", "mp7", "vector"]
const LONG := ["ak47", "m16", "usc", "hk416", "scar", "vector"]   # fusiles y carabina: admiten casi todo
const RAILED := ["ak47", "m16", "usc", "mp7", "hk416", "scar", "vector"]
const PISTOLS := ["pistola", "echelon", "staccato"]
const NINES := ["echelon", "staccato"]
const PUMPS := ["escopeta", "ksg", "kral", "m4"]                  # escopetas de un cañón

static var LIST := {
	# ------------------------------------------------------------ miras
	# Al mantener el disparo el arma sube al ojo y la cámara se acerca. No hay ningún botón nuevo.
	"punto_rojo": {
		"name": "Punto rojo",
		"text": "Mira abierta con un punto luminoso. Para combates rápidos a corta y media distancia.",
		"slot": "mira", "rifles": RAILED + ["ksg", "m4"], "anchor": "mira", "hides": {"ak47": [], "*": ["mira"]},
		"add": {"zoom": 0.15, "hip_spread": 0.15},
		"mult": {"spread_max": -0.15, "spread_shot": -0.10, "aim_time": -0.25, "aim_move": -0.04},
		"pros": ["Sube al ojo muy rápido", "El fuego seguido se abre menos"],
		"cons": ["Apenas acerca", "El primer disparo, antes de subir el arma, es menos preciso"],
	},
	"holografica": {
		"name": "Holográfica",
		"text": "Ventana ancha con un círculo y un punto. Buena para ráfagas a media distancia.",
		"slot": "mira", "rifles": RAILED + ["ksg", "m4"], "anchor": "mira", "hides": {"ak47": [], "*": ["mira"]},
		"add": {"zoom": 0.35, "hip_spread": 0.35},
		"mult": {"spread_shot": -0.25, "recoil_side": -0.15, "aim_move": -0.10},
		"pros": ["Acerca algo más y deja ver mucho alrededor", "Las ráfagas se desvían menos"],
		"cons": ["Andas más despacio mientras apuntas", "Primer disparo menos preciso"],
	},
	"telescopica": {
		"name": "Telescópica",
		"text": "Tubo de aumento con cruz fina. Para disparar lejos y con calma.",
		"slot": "mira", "rifles": LONG, "anchor": "mira", "hides": {"ak47": [], "*": ["mira"]},
		"add": {"zoom": 1.4, "hip_spread": 1.0},
		"mult": {"spread": -0.6, "spread_max": -0.25, "aim_time": 0.75, "aim_move": -0.25},
		"effects": {"scope": true},
		"pros": ["Acerca 2,4 veces", "Mucha más precisión con el arma en el ojo"],
		"cons": ["De cerca tapa casi todo", "Tarda en subir y el primer disparo se va", "Apuntando andas un 25 % más despacio"],
	},
	"microrrojo": {
		"name": "Microrrojo",
		"text": "Punto rojo diminuto para pistolas. En las de 9 mm va sobre la corredera y se mueve con ella.",
		"slot": "mira", "rifles": PISTOLS, "anchor": "mira", "hides": {"echelon": ["mira"], "staccato": ["mira"]},
		"rides": {"echelon": "cierre", "staccato": "cierre"},
		"add": {"zoom": 0.12, "hip_spread": 0.15},
		"mult": {"spread_max": -0.18, "spread_shot": -0.15, "aim_time": -0.25, "aim_move": -0.06},
		"pros": ["Sube al ojo muy rápido", "Los disparos seguidos se abren menos"],
		"cons": ["El primer disparo, antes de subir el arma, es menos preciso", "Apuntando andas un 6 % más despacio"],
	},
	"smile": {
		"name": "Smile",
		"text": "Réflex compacta con una carita sonriente roja en lugar del punto.",
		"slot": "mira", "rifles": RAILED + ["ksg", "m4"] + PISTOLS, "anchor": "mira", "hides": {"ak47": [], "pistola": [], "*": ["mira"]},
		"rides": {"echelon": "cierre", "staccato": "cierre"},
		"cosmetic": true, "set": "smile", "forms": {"ak47": "smile_ak47", "pistola": "smile_pistola", "echelon": "smile_pistola", "staccato": "smile_pistola"},
		"pros": ["Apunta igual de bien y sonríe"],
		"cons": ["Solo estética: no mejora ningún valor del arma"],
	},
	# ------------------------------------------------------------ cañones
	"compensador": {
		"name": "Compensador",
		"text": "Boca con ranuras que echan el gas hacia arriba y sujetan el arma.",
		"slot": "canon", "rifles": RAILED, "anchor": "canon", "hides": {},
		"add": {"volume": 1.5},
		"mult": {"recoil_up": -0.25, "recoil_side": -0.30, "flash": 0.7, "spread": 0.2},
		"pros": ["La mira sube y se va a los lados mucho menos"],
		"cons": ["Fogonazo un 70 % mayor", "Primer disparo algo menos preciso"],
	},
	"silenciador": {
		"name": "Silenciador",
		"text": "Tubo que apaga el ruido y el fogonazo. Los enemigos te detectan igual.",
		"slot": "canon", "rifles": RAILED, "anchor": "canon", "hides": {},
		"add": {"volume": -7.0},
		"mult": {"flash": -0.85, "kick": -0.3, "recoil_up": -0.15, "recoil_side": -0.10, "damage": -0.07, "falloff_from": -0.2, "falloff_to": -0.1},
		"effects": {"sound": "sil", "no_tracer": true},
		"pros": ["Disparo sordo, casi sin fogonazo y sin trazadora: se ve mejor el blanco", "Menos sacudida y algo menos de retroceso"],
		"cons": ["7 % menos de daño", "Pierde fuerza antes con la distancia"],
	},
	"canon_precision": {
		"name": "Cañón de precisión",
		"text": "Cañón largo y pesado para los disparos sueltos a distancia.",
		"slot": "canon", "rifles": LONG, "anchor": "canon", "hides": {},
		"mult": {"spread": -0.35, "falloff_from": 0.25, "falloff_to": 0.25, "range": 0.15, "spread_shot": 0.2, "aim_time": 0.3, "move": -0.04},
		"pros": ["Primer disparo más preciso", "Conserva el daño un 25 % más lejos"],
		"cons": ["Se abre antes en fuego seguido", "Pesa: andas un 4 % más despacio"],
	},
	"compensador_pistola": {
		"name": "Compensador de pistola",
		"text": "Bloque corto delante de la corredera, con dos salidas de gas hacia arriba.",
		"slot": "canon", "rifles": PISTOLS, "anchor": "canon", "hides": {},
		"add": {"volume": 1.5},
		"mult": {"recoil_up": -0.25, "recoil_side": -0.20, "flash": 0.6, "spread": 0.25},
		"pros": ["La mira sube y se va a los lados mucho menos"],
		"cons": ["Fogonazo un 60 % mayor", "Primer disparo algo menos preciso"],
	},
	"silenciador_pistola": {
		"name": "Silenciador de pistola",
		"text": "Tubo fino para calibre 9 mm. Los enemigos te detectan igual.",
		"slot": "canon", "rifles": NINES, "anchor": "canon", "hides": {},
		"add": {"volume": -7.0},
		"mult": {"flash": -0.85, "kick": -0.3, "recoil_up": -0.12, "damage": -0.07, "falloff_from": -0.2, "falloff_to": -0.1},
		"effects": {"sound": "sil", "no_tracer": true},
		"pros": ["Disparo sordo, casi sin fogonazo y sin trazadora: se ve mejor el blanco", "Menos sacudida y algo menos de retroceso"],
		"cons": ["7 % menos de daño", "Pierde fuerza antes con la distancia"],
	},
	"choke": {
		"name": "Choke cerrado",
		"text": "Estrechador en la boca que junta los perdigones.",
		"slot": "canon", "rifles": PUMPS, "anchor": "canon", "hides": {},
		"mult": {"spread": -0.22, "spread_max": -0.22, "recoil_up": 0.10, "move": -0.02},
		"pros": ["Los perdigones van más juntos: llega más daño a media distancia"],
		"cons": ["Hay que apuntar mejor de cerca", "10 % más de retroceso", "Andas un 2 % más despacio"],
	},
	"freno_boca": {
		"name": "Freno de boca",
		"text": "Boca ancha con ventanas y dientes que sujeta el golpe de la escopeta.",
		"slot": "canon", "rifles": PUMPS, "anchor": "canon", "hides": {},
		"add": {"volume": 1.5},
		"mult": {"recoil_up": -0.28, "kick": -0.3, "flash": 0.7, "spread": 0.12, "spread_max": 0.12},
		"pros": ["Mucho menos retroceso y menos sacudida"],
		"cons": ["Los perdigones se abren un 12 % más", "Fogonazo un 70 % mayor"],
	},
	# ------------------------------------------------------------ culatas
	"culata_ligera": {
		"name": "Culata ligera",
		"text": "Culata de tubo, casi sin peso. Para no dejar de moverse.",
		"slot": "culata", "rifles": LONG + ["m4"], "anchor": "culata", "hides": {"*": ["culata"]},
		"mult": {"move": 0.06, "aim_time": -0.25, "recoil_up": 0.18, "spread_shot": 0.15},
		"pros": ["Te mueves un 6 % más rápido", "El arma sube antes al ojo"],
		"cons": ["Más retroceso", "Se abre antes en fuego seguido"],
	},
	"culata_tactica": {
		"name": "Culata táctica",
		"text": "Culata ajustable que ayuda a recuperar la puntería entre disparos.",
		"slot": "culata", "rifles": LONG + ["m4"], "anchor": "culata", "hides": {"*": ["culata"]},
		"mult": {"recoil_side": -0.25, "recoil_return": 0.25, "spread_recover": 0.25, "spread": 0.15, "reload": 0.05, "reload_empty": 0.05, "shell_time": 0.05},
		"pros": ["La mira vuelve antes a su sitio", "Menos desvío a los lados"],
		"cons": ["Primer disparo algo menos preciso", "Recarga un 5 % más lenta"],
	},
	"culata_pesada": {
		"name": "Culata pesada",
		"text": "Culata maciza que absorbe el golpe de cada disparo.",
		"slot": "culata", "rifles": LONG + ["m4"], "anchor": "culata", "hides": {"*": ["culata"]},
		"mult": {"recoil_up": -0.22, "spread_max": -0.15, "push": -0.3, "move": -0.07, "aim_time": 0.35},
		"pros": ["Mucho menos retroceso", "Fuego seguido más cerrado"],
		"cons": ["Andas un 7 % más despacio", "El arma tarda más en subir al ojo"],
	},
	"cantonera": {
		"name": "Cantonera de goma",
		"text": "Goma gruesa sobre la culata para aguantar mejor el golpe.",
		"slot": "culata", "rifles": ["escopeta", "ksg"], "anchor": "culata", "hides": {},
		"mult": {"recoil_up": -0.18, "push": -0.3, "kick": -0.2, "move": -0.03, "shell_time": 0.06},
		"pros": ["Menos retroceso y menos sacudida"],
		"cons": ["Recarga un 6 % más lenta", "Andas un 3 % más despacio"],
	},
	# ------------------------------------------------------------ cargadores
	# El estándar es el de fábrica: la referencia, sin cambios. No tiene modelo aparte.
	"cargador_estandar": {
		"name": "Cargador estándar",
		"text": "El cargador que trae el arma de fábrica.",
		"slot": "cargador", "rifles": RAILED + PISTOLS, "anchor": "cargador", "hides": {}, "factory": true,
		"pros": ["Equilibrado: sin penalización"],
		"cons": ["Ni más balas ni recarga más rápida"],
	},
	"cargador_ampliado": {
		"name": "Cargador ampliado",
		"text": "Cargador largo para aguantar más tiempo sin recargar.",
		"slot": "cargador", "rifles": RAILED + PISTOLS, "anchor": "cargador", "hides": {"*": ["cargador"]},
		"mult": {"mag_size": 0.5, "reload": 0.25, "reload_empty": 0.25, "move": -0.03, "aim_time": 0.1},
		"pros": ["Un 50 % más de balas"],
		"cons": ["Recarga un 25 % más lenta", "Andas un 3 % más despacio"],
	},
	"cargador_rapido": {
		"name": "Cargador rápido",
		"text": "Cargador corto con tirador, para cambiarlo en un momento.",
		"slot": "cargador", "rifles": RAILED + PISTOLS, "anchor": "cargador", "hides": {"*": ["cargador"]},
		"mult": {"mag_size": -0.2, "reload": -0.25, "reload_empty": -0.25},
		"pros": ["Recarga un 25 % más rápida"],
		"cons": ["Un 20 % menos de balas"],
	},
	"tubo_ampliado": {
		"name": "Tubo ampliado",
		"text": "Prolonga el depósito bajo el cañón para llevar más cartuchos.",
		"slot": "cargador", "rifles": ["escopeta", "kral", "m4"], "anchor": "cargador", "hides": {},
		"add": {"mag_size": 2.0},
		"mult": {"move": -0.04, "recoil_side": 0.15, "aim_time": 0.15},
		"pros": ["2 cartuchos más"],
		"cons": ["Andas un 4 % más despacio", "Se va algo más a los lados"],
	},
	# ------------------------------------------------------------ empuñaduras
	"vertical": {
		"name": "Empuñadura vertical",
		"text": "Agarre recto bajo el guardamanos para sujetar la subida del arma.",
		"slot": "empunadura", "rifles": RAILED + ["ksg"], "anchor": "guardamanos", "hides": {}, "rides": {"ksg": "guardamanos"},
		"mult": {"recoil_up": -0.18, "aim_time": 0.15, "recoil_side": 0.12},
		"effects": {"hand": "vertical"},
		"pros": ["La mira sube menos"],
		"cons": ["Se va algo más a los lados", "El arma tarda más en subir al ojo"],
	},
	"angular": {
		"name": "Empuñadura angular",
		"text": "Agarre inclinado que controla los lados y agiliza el arma.",
		"slot": "empunadura", "rifles": RAILED + ["ksg"], "anchor": "guardamanos", "hides": {}, "rides": {"ksg": "guardamanos"},
		"mult": {"recoil_side": -0.25, "spread_shot": -0.15, "recoil_up": -0.08, "aim_time": -0.2, "reload": 0.08, "reload_empty": 0.08, "shell_time": 0.08},
		"effects": {"hand": "angular"},
		"pros": ["Menos desvío a los lados y se abre menos en fuego seguido", "El arma sube antes al ojo"],
		"cons": ["Sujeta la subida menos que la vertical", "Recarga un 8 % más lenta"],
	},
	"precision": {
		"name": "Empuñadura de precisión",
		"text": "Empuñadura trasera ergonómica para el primer disparo.",
		"slot": "empunadura", "rifles": BOTH + ["hk416", "scar"], "anchor": "empunadura", "hides": {"*": ["empunadura"]},
		"mult": {"spread": -0.25, "spread_shot": -0.12, "spread_recover": -0.25, "move": -0.02},
		"pros": ["Primer disparo más preciso", "Se abre menos en ráfagas cortas"],
		"cons": ["Tarda más en recuperar la precisión", "Andas un 2 % más despacio"],
	},
	"cachas": {
		"name": "Cachas de goma",
		"text": "Funda de goma con apoyos para los dedos. Se agarra mejor, pero cuesta más soltarla para recargar.",
		"slot": "empunadura", "rifles": PISTOLS + ["recortada"], "anchor": "empunadura", "hides": {},
		"mult": {"recoil_up": -0.15, "recoil_return": 0.15, "reload": 0.10, "reload_empty": 0.10},
		"pros": ["Menos retroceso", "La mira vuelve antes a su sitio"],
		"cons": ["Recarga un 10 % más lenta"],
	},
	# ------------------------------------------------------------ especiales
	"laser": {
		"name": "Láser",
		"text": "Proyecta un punto rojo donde apunta el arma. Para disparar sin subirla al ojo.",
		"slot": "otros", "rifles": ["usc", "mp7", "hk416", "scar", "vector"], "anchor": "lateral", "hides": {},
		"mult": {"spread_max": -0.20, "hip_spread": -0.5, "recoil_return": -0.20, "move": -0.02},
		"effects": {"laser": true},
		"pros": ["El fuego seguido se abre menos", "Con una mira, el primer disparo falla la mitad"],
		"cons": ["La mira tarda más en volver a su sitio", "Andas un 2 % más despacio"],
	},
	"laser_pistola": {
		"name": "Láser de pistola",
		"text": "Módulo bajo el cañón que proyecta un punto rojo donde apunta el arma.",
		"slot": "otros", "rifles": NINES, "anchor": "guardamanos", "hides": {},
		"mult": {"spread_max": -0.20, "hip_spread": -0.5, "recoil_return": -0.20, "move": -0.02},
		"effects": {"laser": true},
		"pros": ["Los disparos seguidos se abren menos", "Con una mira, el primer disparo falla la mitad"],
		"cons": ["La mira tarda más en volver a su sitio", "Andas un 2 % más despacio"],
	},
	"portacartuchos": {
		"name": "Portacartuchos",
		"text": "Cartuchos a mano en un lado del arma.",
		"slot": "otros", "rifles": ["escopeta", "ksg", "m4", "recortada"], "anchor": "cajon", "hides": {},
		"mult": {"shell_time": -0.18, "reload": -0.18, "reload_empty": -0.18, "move": -0.03, "recoil_side": 0.12},
		"pros": ["Recarga un 18 % más rápida"],
		"cons": ["Andas un 3 % más despacio", "Se va algo más a los lados"],
	},
}


static func fits(accessory: String, rifle: String) -> bool:
	return LIST.has(accessory) and rifle in LIST[accessory]["rifles"]


static func slot_of(accessory: String) -> String:
	return LIST[accessory]["slot"] if LIST.has(accessory) else ""


## Piezas del arma que quita un accesorio.
static func hidden_parts(accessory: String, rifle: String) -> Array:
	var h: Dictionary = LIST[accessory]["hides"]
	return h.get(rifle, h.get("*", []))


## Accesorios de un hueco que admite un arma, en el orden de la lista.
static func options(rifle: String, slot: String) -> Array:
	return LIST.keys().filter(func(id: String) -> bool: return LIST[id]["slot"] == slot and fits(id, rifle))


## Deja solo lo que de verdad se puede montar en esa arma: cada accesorio existente, compatible y en su hueco.
static func clean(rifle: String, attached: Variant) -> Dictionary:
	var out := {}
	if attached is Dictionary:
		for slot: Variant in attached:
			var id := str(attached[slot])
			if fits(id, rifle) and slot_of(id) == str(slot):
				out[slot_of(id)] = id
	return out


## Valor con los accesorios puestos ({hueco: accesorio}). Una rebaja nunca pasa del 90 %.
static func apply(key: String, v: float, attached: Dictionary) -> float:
	var mult := 1.0
	for slot: String in attached:
		var a: Dictionary = LIST[attached[slot]]
		v += float(a.get("add", {}).get(key, 0.0))
		mult += float(a.get("mult", {}).get(key, 0.0))
	return v * maxf(mult, 0.1) if mult != 1.0 else v


## Efecto que no es un número (null si ningún accesorio puesto lo tiene).
static func effect(key: String, attached: Dictionary) -> Variant:
	for slot: String in attached:
		var e: Dictionary = LIST[attached[slot]].get("effects", {})
		if e.has(key):
			return e[key]
	return null
