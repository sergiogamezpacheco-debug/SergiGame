class_name GoreConfig
## Todos los números del gore y los desmembramientos, en un solo sitio. Nada de aquí cambia el daño, la vida ni las
## armas: solo lo que se ve. Los programas que lo usan están en esta misma carpeta:
##   gore.gd          A) sangre: impactos, salpicaduras, manchas en suelo y paredes
##   dismember.gd     B) desmembramientos y piezas sueltas (limb_cutter.gd corta las mallas)
##   wounds.gd        C) heridas visibles y deterioro del modelo
##   gore_bodies.gd   el gore ampliado de los zombis: rastros, charcos, trozos, blindaje que salta y muertes
## Donde hay tres valores son los de "Efectos visuales" Bajos, Medios y Altos.

# ================================================================== A) SANGRE

## Cuánta sangre: multiplica gotas, manchas y salpicaduras de los enemigos de carne.
const BLOOD_DROPS := 2.6
const BLOOD_STAINS := 2.2
const BLOOD_SIZE := 1.3

## Perfil de cada arma contra un enemigo:
##   drops/speed/spread  gotas, velocidad (m/s) y apertura    splash  tamaño del destello de sangre
##   stains/size         manchas (media) y tamaño en metros    through parte que sale por detrás
##   cut                 longitud del corte                   volt, venom, fire, foam: efecto propio
const IMPACTS := {
	"minigun": {"drops": 3, "speed": 4.5, "spread": 0.5, "splash": 0.8, "stains": 0.45, "size": 0.55, "through": 0.25},
	"ak47": {"drops": 6, "speed": 6.0, "spread": 0.45, "splash": 1.1, "stains": 0.8, "size": 0.75, "through": 0.45},
	"m16": {"drops": 4, "speed": 6.5, "spread": 0.3, "splash": 0.8, "stains": 0.55, "size": 0.6, "through": 0.5},
	"pistola": {"drops": 9, "speed": 7.0, "spread": 0.4, "splash": 1.4, "stains": 1.4, "size": 0.9, "through": 0.55},
	"escopeta": {"drops": 3, "speed": 6.5, "spread": 0.6, "splash": 0.9, "stains": 0.6, "size": 0.75, "through": 0.4},
	"usc": {"drops": 5, "speed": 5.5, "spread": 0.4, "splash": 1.0, "stains": 0.7, "size": 0.7, "through": 0.35},
	"mp7": {"drops": 3, "speed": 5.5, "spread": 0.35, "splash": 0.7, "stains": 0.45, "size": 0.55, "through": 0.35},
	"vector": {"drops": 3, "speed": 5.0, "spread": 0.4, "splash": 0.75, "stains": 0.45, "size": 0.6, "through": 0.25},
	"hk416": {"drops": 5, "speed": 6.5, "spread": 0.35, "splash": 1.0, "stains": 0.75, "size": 0.7, "through": 0.5},
	"scar": {"drops": 8, "speed": 7.5, "spread": 0.4, "splash": 1.3, "stains": 1.1, "size": 0.9, "through": 0.65},
	"ksg": {"drops": 3, "speed": 6.5, "spread": 0.6, "splash": 0.9, "stains": 0.55, "size": 0.7, "through": 0.35},
	"kral": {"drops": 3, "speed": 6.5, "spread": 0.55, "splash": 0.9, "stains": 0.6, "size": 0.75, "through": 0.4},
	"m4": {"drops": 3, "speed": 6.0, "spread": 0.55, "splash": 0.8, "stains": 0.5, "size": 0.7, "through": 0.35},
	"recortada": {"drops": 3, "speed": 7.5, "spread": 0.8, "splash": 1.0, "stains": 0.7, "size": 0.85, "through": 0.4},
	"echelon": {"drops": 5, "speed": 5.5, "spread": 0.35, "splash": 0.9, "stains": 0.7, "size": 0.65, "through": 0.4},
	"staccato": {"drops": 6, "speed": 6.0, "spread": 0.35, "splash": 1.0, "stains": 0.8, "size": 0.7, "through": 0.45},
	"voltaico": {"drops": 6, "speed": 6.0, "spread": 0.6, "splash": 1.0, "stains": 1.6, "size": 0.8, "through": 0.5, "volt": 1.8},
	"misiles": {"drops": 16, "speed": 9.0, "spread": 1.2, "splash": 2.4, "stains": 4.5, "size": 1.7, "through": 0.4, "fire": 6},
	"matadora": {"drops": 3, "speed": 7.0, "spread": 0.6, "splash": 1.2, "stains": 0.9, "size": 1.0, "through": 0.45},
	"sierra": {"drops": 5, "speed": 6.0, "spread": 0.7, "splash": 1.0, "stains": 0.9, "size": 1.0, "through": 0.35, "cut": 1.4},
	"katana": {"drops": 10, "speed": 6.0, "spread": 0.35, "splash": 1.0, "stains": 2.6, "size": 1.2, "through": 0.4, "cut": 2.2, "trail": true, "fire": 3},
	"hojas": {"drops": 3, "speed": 5.0, "spread": 0.5, "splash": 0.6, "stains": 0.6, "size": 0.7, "through": 0.3, "cut": 1.1},
	"infierno": {"drops": 0, "speed": 3.0, "spread": 0.8, "splash": 0.0, "stains": 0.0, "size": 0.6, "through": 0.0, "fire": 9, "burn": 1.5},
	"brazales": {"drops": 4, "speed": 5.0, "spread": 0.6, "splash": 0.75, "stains": 0.6, "size": 0.7, "through": 0.3, "venom": 5},
	"cola": {"drops": 0, "speed": 4.0, "spread": 0.8, "splash": 0.0, "stains": 0.0, "size": 0.4, "through": 0.0, "foam": 0.8},
	"reventon": {"drops": 5, "speed": 6.0, "spread": 1.2, "splash": 0.0, "stains": 0.8, "size": 0.9, "through": 0.3, "foam": 1.5},
	# Daño con el tiempo: muy poco, solo recuerda que sigue ardiendo o envenenado.
	"quemadura": {"drops": 0, "speed": 2.0, "spread": 0.8, "splash": 0.0, "stains": 0.0, "size": 0.4, "through": 0.0, "fire": 3},
	"veneno": {"drops": 1, "speed": 2.5, "spread": 0.8, "splash": 0.0, "stains": 0.12, "size": 0.35, "through": 0.0, "venom": 3},
}

# ================================================================== B) DESMEMBRAMIENTOS

## sever: capacidad de arrancar por punto de daño. force: 0..1, con cuánta fuerza sale la pieza.
## cut: corte cuerpo a cuerpo (elige la parte más cercana a la mira). blast: explosión (varias).
const CUTS := {
	"minigun": {"sever": 0.35, "force": 0.2},
	"ak47": {"sever": 0.55, "force": 0.4},
	"m16": {"sever": 0.35, "force": 0.25},
	"pistola": {"sever": 0.7, "force": 0.55},
	"escopeta": {"sever": 0.95, "force": 0.75},
	"usc": {"sever": 0.45, "force": 0.3},
	"mp7": {"sever": 0.3, "force": 0.2},
	"vector": {"sever": 0.3, "force": 0.25},
	"hk416": {"sever": 0.5, "force": 0.35},
	"scar": {"sever": 0.65, "force": 0.5},
	"ksg": {"sever": 0.9, "force": 0.7},
	"kral": {"sever": 0.95, "force": 0.8},
	"m4": {"sever": 0.85, "force": 0.65},
	"recortada": {"sever": 1.0, "force": 0.95},
	"echelon": {"sever": 0.45, "force": 0.3},
	"staccato": {"sever": 0.5, "force": 0.35},
	"voltaico": {"sever": 1.0, "force": 0.9},
	"misiles": {"sever": 1.2, "force": 1.0, "blast": true},
	"matadora": {"sever": 0.9, "force": 0.7},
	"sierra": {"sever": 2.0, "force": 0.3, "cut": true},
	"katana": {"sever": 0.8, "force": 0.55, "cut": true},
	"hojas": {"sever": 0.75, "force": 0.4, "cut": true},
	"brazales": {"sever": 0.5, "force": 0.4, "cut": true},
	"infierno": {"sever": 0.15, "force": 0.2},
	"cola": {"sever": 0.2, "force": 0.1},
	"reventon": {"sever": 1.0, "force": 0.9, "blast": true},
	# Daño con el tiempo: nunca arranca nada.
	"quemadura": {"sever": 0.0, "force": 0.0},
	"veneno": {"sever": 0.0, "force": 0.0},
}
## Reparto del daño de una explosión entre las partes, de la más cercana a la más lejana.
const BLAST_SHARES := [1.0, 0.7, 0.5, 0.35]
const KILL_TEAR := 0.8            # golpe de gracia al torso con esta potencia: arranca algo igualmente

# ================================================================== C) DAÑO CORPORAL

const STATE_2 := 0.66             # por debajo de esta parte de la vida: salud media
const STATE_3 := 0.33             # salud baja
const HEAT := Color(1.0, 0.36, 0.06)
const VOLT := Color(0.35, 0.8, 1.0)
const VENOM := Color(0.3, 1.0, 0.08)

## Cada arma: celdas en carne y en metal, tamaño (m), marcas extra repartidas, brillo y segundos
## que tarda en apagarse. cut = alineada con el tajo. spread = apertura de las marcas extra.
const WOUNDS := {
	"minigun": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.19},
	"ak47": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.22},
	"m16": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.18},
	"pistola": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.27},
	"escopeta": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.17},
	"usc": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.2},
	"mp7": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.16},
	"vector": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.18},
	"hk416": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.2},
	"scar": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.25},
	"ksg": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.17},
	"kral": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.17},
	"m4": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.16},
	"recortada": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.18},
	"echelon": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.19},
	"staccato": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.21},
	"matadora": {"flesh": [0, 1, 2], "metal": [16, 17], "size": 0.23},
	"voltaico": {"flesh": [9], "metal": [24], "size": 0.55, "glow": VOLT, "cool": 2.6},
	"misiles": {"flesh": [6, 7], "metal": [21, 22], "size": 0.62, "extra": 3, "spread": 0.5, "small": [[0, 1, 2], [18, 16, 27]], "glow": HEAT, "cool": 2.2},
	"sierra": {"flesh": [5], "metal": [20], "size": 0.42, "cut": true},
	"katana": {"flesh": [3, 4], "metal": [19], "size": 0.72, "cut": true, "glow": HEAT, "cool": 3.0},
	"hojas": {"flesh": [3, 4], "metal": [19, 18], "size": 0.42, "cut": true},
	"infierno": {"flesh": [10, 11], "metal": [25], "size": 0.55, "extra": 2, "spread": 0.35, "small": [[10, 11], [25]], "glow": HEAT, "cool": 5.0, "dry": true},
	"brazales": {"flesh": [8], "metal": [23], "size": 0.36, "glow": VENOM, "cool": 6.0},
	"cola": {"flesh": [12], "metal": [26], "size": 0.21, "dry": true},
	"reventon": {"flesh": [12], "metal": [26], "size": 0.55, "extra": 2, "spread": 0.45, "small": [[12], [26]]},
	# Daño con el tiempo: empeora de vez en cuando lo que ya tiene quemado o envenenado.
	"quemadura": {"flesh": [10, 11], "metal": [25], "size": 0.34, "glow": HEAT, "cool": 3.0, "dry": true, "slow": 0.22},
	"veneno": {"flesh": [8], "metal": [23], "size": 0.26, "glow": VENOM, "cool": 5.0, "slow": 0.3},
}

# ================================================================== D) CUERPOS DE LOS ZOMBIS

## Qué hace cada arma con un cuerpo. "corte" separa limpio; "potente" y "metralla" revientan la cabeza y lanzan el
## cuerpo; "explosion" lo hace volar; "fuego" no salpica. Lo que no está aquí es "bala".
const WEAPON_KIND := {
	"escopeta": "metralla", "ksg": "metralla", "kral": "metralla", "m4": "metralla", "recortada": "metralla", "matadora": "metralla",
	"pistola": "potente", "scar": "potente", "voltaico": "potente",
	"katana": "corte", "hojas": "corte", "sierra": "corte", "brazales": "corte",
	"misiles": "explosion", "reventon": "explosion",
	"infierno": "fuego", "quemadura": "fuego", "veneno": "fuego", "cola": "fuego",
}
## Por clase de arma: throw = m/s a los que sale despedido el cuerpo al morir; lift = cuánto se levanta;
## burst = probabilidad de que la cabeza reviente en vez de caer entera; chunks = trozos al reventar algo;
## wall = tamaño (m) de la salpicadura en la pared de detrás al matar.
const DEATHS := {
	"bala": {"throw": 2.0, "lift": 0.0, "burst": 0.25, "chunks": 5, "wall": 1.3},
	"potente": {"throw": 5.0, "lift": 0.8, "burst": 0.8, "chunks": 7, "wall": 2.1},
	"metralla": {"throw": 7.5, "lift": 1.6, "burst": 1.0, "chunks": 9, "wall": 2.4},
	"corte": {"throw": 1.2, "lift": 0.0, "burst": 0.0, "chunks": 2, "wall": 1.6},
	"explosion": {"throw": 9.0, "lift": 4.5, "burst": 1.0, "chunks": 12, "wall": 2.4},
	"fuego": {"throw": 0.0, "lift": 0.0, "burst": 0.0, "chunks": 0, "wall": 0.0},
}
const HEAVY_THROW := 0.35         # los cuerpos blindados salen mucho menos despedidos
## Lo propio de cada tipo de zombi. blood = cantidad de sangre; armor = trozos de blindaje que saltan cada vez que
## empeora; tint = color de esos trozos. Un tipo que no está aquí no usa el gore ampliado.
const BODIES := {
	"normal": {"blood": 1.0},
	"granjero": {"blood": 1.0},
	"explosivo": {"blood": 1.0},
	"quimico": {"blood": 0.8},
	"perro": {"blood": 0.6},
	"acorazado": {"blood": 0.8, "armor": 4, "tint": Color(0.16, 0.18, 0.21)},
	"panzer": {"blood": 0.7, "armor": 6, "tint": Color(0.36, 0.37, 0.35)},
}
const TRAIL_STEP := 1.1           # metros entre manchas del rastro de un herido
const TRAIL_SIZE := [0.32, 0.5]   # tamaño del goteo: a media vida y a punto de caer
const DRAG_STEP := 0.55           # el que se arrastra sin piernas deja una franja casi continua
const DRAG_SIZE := 0.75
const POOL_SIZE := 2.3            # charco bajo un cuerpo
const POOL_TIME := 5.0            # segundos en extenderse
const POOL_DELAY := 0.7           # lo que tarda el cuerpo en llegar al suelo
## Sangre de los infectados: [color, brillo propio, sin sombreado]. La de la campaña está en Gore.KINDS.
const INFECTED_BLOOD := [Color(0.46, 0.012, 0.014), 0.22, false]
const FLESH := Color(0.42, 0.03, 0.03)
const BONE := Color(0.78, 0.72, 0.58)

# ================================================================== E) RENDIMIENTO

## Todo son reservas fijas: al llenarse se recicla lo más viejo.
const MAX_DROPS := [80, 150, 220]
const MAX_STAINS := [24, 44, 64]
const STAIN_LIFE := 14.0          # segundos enteras
const STAIN_FADE := 2.5           # segundos encogiéndose
const RAYS_PER_FRAME := 36        # tope de rayos para colocar manchas
const STAINS_PER_FRAME := 7
const MAX_PIECES := [6, 10, 14]   # según "Efectos visuales"
const PIECE_LIFE := 7.0                 # segundos enteras
const PIECE_FADE := 1.2                 # segundos encogiéndose
const MAX_STUMPS := 12
const MAX_LAYERS := [28, 48, 72]
const MAX_MARKS := [60, 120, 190]
const MAX_PER_ENEMY := [16, 30, 42]
const MARKS_PER_FRAME := [2, 3, 5]
const MAX_CHUNKS := [16, 32, 56]
const CHUNK_LIFE := 16.0
## En el modo Zombis la sangre y los restos duran más, con los mismos topes.
const ZOMBIE_STAIN_LIFE := 30.0
const ZOMBIE_PIECE_LIFE := 18.0

# ================================================================== OPCIONES DEL JUGADOR (Configuración > Gore)

const BLOOD_AMOUNT := [0.35, 1.0, 1.5]      # Poca, Normal, Mucha
const REMAINS_TIME := [0.4, 1.0, 2.0]       # Poco, Normal, Mucho


static func blood() -> float:
	return BLOOD_AMOUNT[clampi(int(Settings.get_value("gore_blood")), 0, 2)]


static func remains() -> float:
	return REMAINS_TIME[clampi(int(Settings.get_value("gore_remains")), 0, 2)]


static func limbs() -> bool:
	return bool(Settings.get_value("gore_limbs"))


static func kind_of(fx: String) -> String:
	return WEAPON_KIND.get(fx, "bala")
