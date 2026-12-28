class_name AccessoryConfig
## Accesorios de los fusiles convencionales: todo lo que los define, junto.
## VALORES PROVISIONALES: se equilibran aquí, sin tocar nada más.
##
##   name, slot     nombre y categoría (hueco de RifleConfig.SLOTS). Solo cabe uno por hueco
##   rifles         armas compatibles
##   anchor         punto del fusil (ancla_*) donde se monta
##   hides          piezas del fusil que sustituye, por arma
##   add, mult      valores de RifleConfig que cambia: suma y proporción (0.25 = un 25 % más). Las
##                  proporciones de varios accesorios se suman entre sí antes de aplicarse
##   effects        lo que no es un número: "sound" (sonido de disparo propio), "no_tracer" (sin trazadora),
##                  "hand" (postura de la mano izquierda: vertical o angular), "scope" (se mira por un ocular)
##   text           descripción breve;  pros, cons  ventajas y desventajas. Se enseñan en CustomizeScreen
##
## AÑADIR UN ACCESORIO: su línea aquí, su modelo, con el mismo nombre, en tools/gen_accessories.py y su imagen
## con tools/render_accessory_icons.tscn.
## AÑADIR UN ARMA: su ficha en RifleConfig.RIFLES, su nombre en `rifles` y sus modelos (accesorios_<arma>.glb).
##
## No hay precios ni desbloqueos: son de otras fases. Lo que lleva cada fusil se guarda en Settings ("rifle_loadouts").

const BOTH := ["ak47", "m16"]

static var LIST := {
	# ------------------------------------------------------------ miras
	# Al mantener el disparo el arma sube al ojo y la cámara se acerca. No hay ningún botón nuevo.
	"punto_rojo": {
		"name": "Punto rojo",
		"text": "Mira abierta con un punto luminoso. Para combates rápidos a corta y media distancia.",
		"slot": "mira", "rifles": BOTH, "anchor": "mira", "hides": {"m16": ["mira"]},
		"add": {"zoom": 0.15, "hip_spread": 0.15},
		"mult": {"spread_max": -0.15, "spread_shot": -0.10, "aim_time": -0.25, "aim_move": -0.04},
		"pros": ["Sube al ojo muy rápido", "El fuego seguido se abre menos"],
		"cons": ["Apenas acerca", "El primer disparo, antes de subir el arma, es menos preciso"],
	},
	"holografica": {
		"name": "Holográfica",
		"text": "Ventana ancha con un círculo y un punto. Buena para ráfagas a media distancia.",
		"slot": "mira", "rifles": BOTH, "anchor": "mira", "hides": {"m16": ["mira"]},
		"add": {"zoom": 0.35, "hip_spread": 0.35},
		"mult": {"spread_shot": -0.25, "recoil_side": -0.15, "aim_move": -0.10},
		"pros": ["Acerca algo más y deja ver mucho alrededor", "Las ráfagas se desvían menos"],
		"cons": ["Andas más despacio mientras apuntas", "Primer disparo menos preciso"],
	},
	"telescopica": {
		"name": "Telescópica",
		"text": "Tubo de aumento con cruz fina. Para disparar lejos y con calma.",
		"slot": "mira", "rifles": BOTH, "anchor": "mira", "hides": {"m16": ["mira"]},
		"add": {"zoom": 1.4, "hip_spread": 1.0},
		"mult": {"spread": -0.6, "spread_max": -0.25, "aim_time": 0.75, "aim_move": -0.25},
		"effects": {"scope": true},
		"pros": ["Acerca 2,4 veces", "Mucha más precisión con el arma en el ojo"],
		"cons": ["De cerca tapa casi todo", "Tarda en subir y el primer disparo se va", "Apuntando andas un 25 % más despacio"],
	},
	# ------------------------------------------------------------ cañones
	"compensador": {
		"name": "Compensador",
		"text": "Boca con ranuras que echan el gas hacia arriba y sujetan el arma.",
		"slot": "canon", "rifles": BOTH, "anchor": "canon", "hides": {},
		"add": {"volume": 1.5},
		"mult": {"recoil_up": -0.25, "recoil_side": -0.30, "flash": 0.7, "spread": 0.2},
		"pros": ["La mira sube y se va a los lados mucho menos"],
		"cons": ["Fogonazo un 70 % mayor", "Primer disparo algo menos preciso"],
	},
	"silenciador": {
		"name": "Silenciador",
		"text": "Tubo que apaga el ruido y el fogonazo. Los enemigos te detectan igual.",
		"slot": "canon", "rifles": BOTH, "anchor": "canon", "hides": {},
		"add": {"volume": -7.0},
		"mult": {"flash": -0.85, "kick": -0.3, "recoil_up": -0.15, "recoil_side": -0.10, "damage": -0.07, "falloff_from": -0.2, "falloff_to": -0.1},
		"effects": {"sound": "sil", "no_tracer": true},
		"pros": ["Disparo sordo, casi sin fogonazo y sin trazadora: se ve mejor el blanco", "Menos sacudida y algo menos de retroceso"],
		"cons": ["7 % menos de daño", "Pierde fuerza antes con la distancia"],
	},
	"canon_precision": {
		"name": "Cañón de precisión",
		"text": "Cañón largo y pesado para los disparos sueltos a distancia.",
		"slot": "canon", "rifles": BOTH, "anchor": "canon", "hides": {},
		"mult": {"spread": -0.35, "falloff_from": 0.25, "falloff_to": 0.25, "range": 0.15, "spread_shot": 0.2, "aim_time": 0.3, "move": -0.04},
		"pros": ["Primer disparo más preciso", "Conserva el daño un 25 % más lejos"],
		"cons": ["Se abre antes en fuego seguido", "Pesa: andas un 4 % más despacio"],
	},
	# ------------------------------------------------------------ culatas
	"culata_ligera": {
		"name": "Culata ligera",
		"text": "Culata de tubo, casi sin peso. Para no dejar de moverse.",
		"slot": "culata", "rifles": BOTH, "anchor": "culata", "hides": {"ak47": ["culata"], "m16": ["culata"]},
		"mult": {"move": 0.06, "aim_time": -0.25, "recoil_up": 0.18, "spread_shot": 0.15},
		"pros": ["Te mueves un 6 % más rápido", "El arma sube antes al ojo"],
		"cons": ["Más retroceso", "Se abre antes en fuego seguido"],
	},
	"culata_tactica": {
		"name": "Culata táctica",
		"text": "Culata ajustable que ayuda a recuperar la puntería entre disparos.",
		"slot": "culata", "rifles": BOTH, "anchor": "culata", "hides": {"ak47": ["culata"], "m16": ["culata"]},
		"mult": {"recoil_side": -0.25, "recoil_return": 0.25, "spread_recover": 0.25, "spread": 0.15, "reload": 0.05, "reload_empty": 0.05},
		"pros": ["La mira vuelve antes a su sitio", "Menos desvío a los lados"],
		"cons": ["Primer disparo algo menos preciso", "Recarga un 5 % más lenta"],
	},
	"culata_pesada": {
		"name": "Culata pesada",
		"text": "Culata maciza que absorbe el golpe de cada disparo.",
		"slot": "culata", "rifles": BOTH, "anchor": "culata", "hides": {"ak47": ["culata"], "m16": ["culata"]},
		"mult": {"recoil_up": -0.22, "spread_max": -0.15, "push": -0.3, "move": -0.07, "aim_time": 0.35},
		"pros": ["Mucho menos retroceso", "Fuego seguido más cerrado"],
		"cons": ["Andas un 7 % más despacio", "El arma tarda más en subir al ojo"],
	},
	# ------------------------------------------------------------ cargadores
	# El estándar es el de fábrica: la referencia, sin cambios. No tiene modelo aparte.
	"cargador_estandar": {
		"name": "Cargador estándar",
		"text": "El cargador que trae el fusil de fábrica.",
		"slot": "cargador", "rifles": BOTH, "anchor": "cargador", "hides": {}, "factory": true,
		"pros": ["Equilibrado: 30 balas sin penalización"],
		"cons": ["Ni más balas ni recarga más rápida"],
	},
	"cargador_ampliado": {
		"name": "Cargador ampliado",
		"text": "Cargador largo para aguantar más tiempo sin recargar.",
		"slot": "cargador", "rifles": BOTH, "anchor": "cargador", "hides": {"ak47": ["cargador"], "m16": ["cargador"]},
		"mult": {"mag_size": 0.5, "reload": 0.25, "reload_empty": 0.25, "move": -0.03, "aim_time": 0.1},
		"pros": ["45 balas"],
		"cons": ["Recarga un 25 % más lenta", "Andas un 3 % más despacio"],
	},
	"cargador_rapido": {
		"name": "Cargador rápido",
		"text": "Cargador corto con tirador, para cambiarlo en un momento.",
		"slot": "cargador", "rifles": BOTH, "anchor": "cargador", "hides": {"ak47": ["cargador"], "m16": ["cargador"]},
		"mult": {"mag_size": -0.2, "reload": -0.25, "reload_empty": -0.25},
		"pros": ["Recarga un 25 % más rápida"],
		"cons": ["Solo 24 balas"],
	},
	# ------------------------------------------------------------ empuñaduras
	"vertical": {
		"name": "Empuñadura vertical",
		"text": "Agarre recto bajo el guardamanos para sujetar la subida del arma.",
		"slot": "empunadura", "rifles": BOTH, "anchor": "guardamanos", "hides": {},
		"mult": {"recoil_up": -0.18, "aim_time": 0.15, "recoil_side": 0.12},
		"effects": {"hand": "vertical"},
		"pros": ["La mira sube menos"],
		"cons": ["Se va algo más a los lados", "El arma tarda más en subir al ojo"],
	},
	"angular": {
		"name": "Empuñadura angular",
		"text": "Agarre inclinado que controla los lados y agiliza el arma.",
		"slot": "empunadura", "rifles": BOTH, "anchor": "guardamanos", "hides": {},
		"mult": {"recoil_side": -0.25, "spread_shot": -0.15, "recoil_up": -0.08, "aim_time": -0.2, "reload": 0.08, "reload_empty": 0.08},
		"effects": {"hand": "angular"},
		"pros": ["Menos desvío a los lados y se abre menos en fuego seguido", "El arma sube antes al ojo"],
		"cons": ["Sujeta la subida menos que la vertical", "Recarga un 8 % más lenta"],
	},
	"precision": {
		"name": "Empuñadura de precisión",
		"text": "Empuñadura trasera ergonómica para el primer disparo.",
		"slot": "empunadura", "rifles": BOTH, "anchor": "empunadura", "hides": {"ak47": ["empunadura"], "m16": ["empunadura"]},
		"mult": {"spread": -0.25, "spread_shot": -0.12, "spread_recover": -0.25, "move": -0.02},
		"pros": ["Primer disparo más preciso", "Se abre menos en ráfagas cortas"],
		"cons": ["Tarda más en recuperar la precisión", "Andas un 2 % más despacio"],
	},
}


static func fits(accessory: String, rifle: String) -> bool:
	return LIST.has(accessory) and rifle in LIST[accessory]["rifles"]


static func slot_of(accessory: String) -> String:
	return LIST[accessory]["slot"] if LIST.has(accessory) else ""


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
