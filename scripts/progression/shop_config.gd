class_name ShopConfig
## Qué vende la tienda y a qué precio. Lo comprado está en Progression (buy_item, item_state...).
## Todo se cambia aquí, sin tocar nada más. LOS PRECIOS SON PROVISIONALES: faltan los definitivos.
##
## Categorías: "weapons" (armas), "cosmetics" (cosméticos) y "accessories" (accesorios de las armas). Los identificadores se guardan con la partida:
## no los cambies una vez publicados.

## Mientras sea true, la tienda avisa de que los precios son provisionales.
const PROVISIONAL := true

## Armas en venta: {arma de WeaponRegistry: precio en Maná}. Las que no están aquí no se venden:
##   · legendarias que se tienen desde el principio (no dependen de ningún jefe);
##   · las de jefe siguen ganándose al vencerlo. Con precio, además se pueden comprar antes;
##   · una convencional sin precio también se tiene desde el principio.
static var WEAPONS := {
	"ak47": 500,
	"m16": 600,
	"pistola": 450,
	"escopeta": 750,
	"usc": 650,
	"mp7": 750,
	"hk416": 850,
	"scar": 1100,
	"ksg": 900,
	"kral": 850,
	"m4": 1000,
	"recortada": 700,
	"echelon": 400,
	"staccato": 650,
	"vector": 800,
	"minigun": 1200,
	"katana": 1500,
	"brazales": 1500,
}

## Accesorios: {accesorio de AccessoryConfig: precio en Maná}. Se compran en Personalizar, una sola vez, y valen para
## todas las armas que los admitan. 0 = se tiene desde el principio. Uno que falte aquí también es gratis.
static var ACCESSORIES := {
	"punto_rojo": 120,
	"holografica": 180,
	"telescopica": 250,
	"microrrojo": 120,
	"smile": 120,
	"compensador": 150,
	"silenciador": 200,
	"canon_precision": 180,
	"compensador_pistola": 120,
	"silenciador_pistola": 160,
	"choke": 140,
	"freno_boca": 140,
	"culata_ligera": 120,
	"culata_tactica": 150,
	"culata_pesada": 150,
	"cantonera": 120,
	"cargador_estandar": 0,
	"cargador_ampliado": 180,
	"cargador_rapido": 150,
	"tubo_ampliado": 180,
	"vertical": 120,
	"angular": 120,
	"precision": 120,
	"cachas": 100,
	"laser": 150,
	"laser_pistola": 120,
	"portacartuchos": 150,
}

## Cosméticos. Solo cambian el aspecto: aquí no hay ningún valor de combate.
##   name, text   nombre y descripción breve
##   kind         "personaje", "skin", "color" (variante de color) o "acabado" (ver KINDS)
##   target       arma que lo lleva puesto, o "personaje". Cada uno lleva un cosmético como mucho
##   price        precio en Maná
##   look         lo que cambia del material, todo opcional: "tint" (color que multiplica la textura),
##                "texture" (ruta de otra textura de color), "roughness" y "metallic" (proporción, 0 a 1).
##                En el personaje, "model": juego de piezas de ProtagonistMesh.part()
##   icon         opcional: [textura, trozo en píxeles] para su ficha. Sin él se usa la silueta del arma
## AÑADIR UNO: su línea aquí. La tienda, el guardado y el modelo ya lo entienden. Por ahora solo se pintan las
## armas convencionales (RifleModel.material) y el personaje: las legendarias conservan su diseño.
static var COSMETICS := {
	"angry_shark": {"name": "Angry Shark", "text": "Blindaje verde oliva de contratista, con visera negra, mandíbula de tiburón y fauces pintadas en las placas. También se ve en los brazos y las piernas durante la partida.",
		"kind": "personaje", "target": "personaje", "price": 800, "look": {"model": "angry_shark"},
		"icon": ["res://assets/textures/skins/angry_shark_marcas.png", Rect2(0, 0, 640, 360)]},
	"unicornio": {"name": "Unicornio", "text": "Blindaje blanco y rosa con cuerno, orejas, crines y cola de arcoíris, y pegatinas de corazones, estrellas y unicornios. También se ve en los brazos y las piernas durante la partida.",
		"kind": "personaje", "target": "personaje", "price": 900, "look": {"model": "unicornio"},
		"icon": ["res://assets/textures/skins/unicornio_marcas.png", Rect2(24, 16, 300, 466)]},
	"reactor": {"name": "Reactor Nuclear", "text": "Blindaje negro con líneas de verde nuclear, reactor de cristal en la espalda, tela radiactiva y símbolos de peligro. También se ve en los brazos y las piernas durante la partida.",
		"kind": "personaje", "target": "personaje", "price": 1000, "look": {"model": "reactor"},
		"icon": ["res://assets/textures/skins/reactor_marcas.png", Rect2(264, 8, 240, 288)]},
	"payaso": {"name": "Payaso PMC", "text": "Máscara blanca de nariz roja, peluca de rizos, pajarita y blindaje de circo con rayas, rombos y estrellas. Faldón roto de lunares y espiral en la mochila. También se ve en los brazos y las piernas durante la partida.",
		"kind": "personaje", "target": "personaje", "price": 1000, "look": {"model": "payaso"},
		"icon": ["res://assets/textures/skins/payaso_marcas.png", Rect2(376, 8, 256, 256)]},
	"peaky": {"name": "Peaky PMC", "text": "Boina, abrigo largo, chaleco de tres piezas con cadena de oro y máscara negra de ojos encendidos. Corona dorada en la espalda. También se ve en los brazos y las piernas durante la partida.",
		"kind": "personaje", "target": "personaje", "price": 1000, "look": {"model": "peaky"},
		"icon": ["res://assets/textures/skins/peaky_marcas.png", Rect2(8, 8, 400, 376)]},
	"alien": {"name": "Alien PMC", "text": "Casco de cristal estrellado con ojos verdes enormes, armadura negra y plata y líneas bioluminiscentes. También se ve en los brazos y las piernas durante la partida.",
		"kind": "personaje", "target": "personaje", "price": 1000, "look": {"model": "alien"},
		"icon": ["res://assets/textures/skins/alien_marcas.png", Rect2(256, 8, 240, 310)]},
}

const KINDS := {"personaje": "Skin de personaje", "skin": "Skin de arma", "color": "Variante de color", "acabado": "Acabado especial"}

## Cosméticos de prueba para las armas. Estos dos solo existen en las compilaciones de depuración, para poder probar la
## compra, el equipamiento y el guardado (como las habilidades de prueba de AbilityConfig).
const TEST_COSMETICS := {
	"prueba_ak47_rojo": {"name": "Rojo forja (PRUEBA)", "text": "Tiñe el AK-47 de rojo oscuro.", "kind": "color", "target": "ak47", "price": 150,
		"look": {"tint": Color(1.0, 0.42, 0.36)}},
	"prueba_m16_arena": {"name": "Arena mate (PRUEBA)", "text": "Deja el M16 de color arena y sin brillo.", "kind": "acabado", "target": "m16", "price": 150,
		"look": {"tint": Color(2.6, 2.1, 1.45), "roughness": 1.0, "metallic": 0.25}},
}


static func cosmetics() -> Dictionary:
	return COSMETICS.merged(TEST_COSMETICS) if OS.is_debug_build() else COSMETICS


static func cosmetic(id: String) -> Dictionary:
	return cosmetics().get(id, {})


## Precio de un artículo. -1 si no se vende.
static func price(kind: String, id: String) -> int:
	if kind == "weapons":
		return int(WEAPONS.get(id, -1)) if WeaponRegistry.ALL.has(id) else -1
	if kind == "accessories":
		return int(ACCESSORIES.get(id, 0)) if AccessoryConfig.LIST.has(id) else -1
	return int(cosmetic(id).get("price", -1))
