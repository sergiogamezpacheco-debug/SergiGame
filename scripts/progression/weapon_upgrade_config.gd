class_name WeaponUpgradeConfig
## Mejoras de cada arma: qué son, cuánto cuestan, qué piden y cuánto cambian.
## TODOS LOS NÚMEROS SON PROVISIONALES: se equilibran aquí, sin tocar nada más.
##
## Mismo formato que UpgradeConfig, con estas diferencias:
##   category   una de CATEGORIES (de este archivo)
##   stat       variable del arma que cambia (tiene que existir en su script y estar en STATS)
##   mult       también puede ser negativo: -0.07 = un 7 % menos (recargas, esperas, costes)
##   requires   además admite {"weapon_level": n}: nivel total del arma. "upgrades" y "any" se refieren
##              a mejoras de la misma arma.
## Solo se ajustan efectos que el arma ya tiene: ninguna mejora añade ataques.
##
## AÑADIR UNA MEJORA: una entrada aquí; si cambia una variable nueva, su línea en STATS.
## Los identificadores no se cambian una vez publicados: se guardan.

const CATEGORIES := {
	"damage": "Daño",
	"speed": "Velocidad de ataque",
	"reload": "Recarga y reutilización",
	"effect": "Efectos del arma",
	"special": "Modificaciones especiales",
}

## Cómo se lee cada variable: nombre, unidad y si es una proporción (se muestra en %).
const STATS := {
	"damage": {"name": "Daño"},
	"pellet_damage": {"name": "Daño por proyectil"},
	"saw_damage": {"name": "Daño por mordisco"},
	"initial_damage": {"name": "Daño inicial"},
	"spike_damage": {"name": "Daño por púa"},
	"tajo_damage": {"name": "Daño del Tajo"},
	"trail_burn": {"name": "Quemadura"},
	"poison_dps": {"name": "Veneno por segundo"},
	"swing_gap": {"name": "Tiempo entre golpes", "unit": " s", "step": 0.01},
	"fire_rate": {"name": "Cadencia", "unit": "/s"},
	"max_rate": {"name": "Cadencia máxima", "unit": "/s"},
	"shotgun_rate": {"name": "Cadencia", "unit": "/s", "step": 0.01},
	"saw_rate": {"name": "Mordiscos", "unit": "/s"},
	"slash_rate": {"name": "Tajos", "unit": "/s"},
	"bite_rate": {"name": "Mordiscos", "unit": "/s"},
	"recharge_time": {"name": "Recarga", "unit": " s", "step": 0.01},
	"reload_secs": {"name": "Recarga", "unit": " s", "step": 0.01},
	"refill_secs": {"name": "Rellenado", "unit": " s", "step": 0.01},
	"recharge_secs": {"name": "Recarga", "unit": " s", "step": 0.01},
	"cool_time": {"name": "Enfriamiento", "unit": " s", "step": 0.01},
	"pull_time": {"name": "Arranque", "unit": " s", "step": 0.01},
	"tajo_cooldown": {"name": "Espera del Tajo", "unit": " s"},
	"spike_cooldown": {"name": "Espera de las púas", "unit": " s"},
	"stamina_cost": {"name": "Estamina por golpe"},
	"tank_shots": {"name": "Bolas por depósito"},
	"chain_range": {"name": "Alcance del salto", "unit": " m"},
	"chain_falloff": {"name": "Daño que conserva", "percent": true},
	"radius": {"name": "Radio de explosión", "unit": " m"},
	"knock_stun": {"name": "Aturdimiento", "unit": " s", "step": 0.01},
	"steer_rate": {"name": "Giro del misil", "unit": " rad/s", "step": 0.01},
	"heat_time": {"name": "Fuego seguido", "unit": " s"},
	"spread": {"name": "Dispersión", "unit": "°", "step": 0.01},
	"pop_radius": {"name": "Radio de la espuma", "unit": " m", "step": 0.01},
	"pop_pressure": {"name": "Presión a los cercanos"},
	"saw_reach": {"name": "Alcance de la sierra", "unit": " m"},
	"burn_time": {"name": "Duración del fuego", "unit": " s"},
	"flame_range": {"name": "Alcance", "unit": " m"},
	"armored_mult": {"name": "Daño a blindados", "percent": true},
	"spike_range": {"name": "Alcance de las púas", "unit": " m"},
	"arc_deg": {"name": "Amplitud del tajo", "unit": "°"},
	"steal": {"name": "Vida robada", "percent": true},
	"poison_time": {"name": "Duración del veneno", "unit": " s"},
}

## Ninguna variable pasa de estas veces su valor original, se sumen las mejoras que se sumen.
const MAX_RATIO := 1.6
const MIN_RATIO := 0.6

## Aspecto: parte de los niveles comprados con la que empieza cada etapa (la 0 es el diseño original).
## La primera llega con la primera compra; el brillo sube con cada nivel.
const LOOK_STAGES := [0.0001, 0.5, 0.9]
const LOOK_NAMES := ["Original", "Detalles luminosos", "Acabado reforzado", "Energía visible"]

const UPGRADES := {
	"voltaico": {
		"damage": {"name": "Descarga más potente", "text": "El rayo hace más daño.",
			"category": "damage", "stat": "damage", "mult": 0.06, "prices": [60, 100, 160, 240, 340]},
		"recharge": {"name": "Batería rápida", "text": "La batería se llena antes.",
			"category": "reload", "stat": "recharge_time", "mult": -0.07, "prices": [80, 130, 200, 300]},
		"chain": {"name": "Salto largo", "text": "El rayo alcanza a enemigos más separados.",
			"category": "effect", "stat": "chain_range", "add": 1.5, "prices": [90, 150, 230]},
		"falloff": {"name": "Cadena estable", "text": "Cada salto pierde menos daño.",
			"category": "special", "stat": "chain_falloff", "add": 0.1, "prices": [600],
			"requires": {"upgrades": {"chain": 2}, "boss": "samurai"}},
	},
	"katana": {
		"damage": {"name": "Filo candente", "text": "Los cuatro golpes del combo hacen más daño.",
			"category": "damage", "stat": "damage", "mult": 0.06, "prices": [60, 100, 160, 240, 340]},
		"speed": {"name": "Combo rápido", "text": "Menos tiempo entre un golpe y el siguiente.",
			"category": "speed", "stat": "swing_gap", "mult": -0.05, "prices": [100, 170, 260]},
		"tajo": {"name": "Tajo frecuente", "text": "El Tajo infernal vuelve antes.",
			"category": "reload", "stat": "tajo_cooldown", "mult": -0.08, "prices": [80, 130, 200]},
		"stamina": {"name": "Golpes ligeros", "text": "Cada golpe gasta menos estamina.",
			"category": "effect", "stat": "stamina_cost", "mult": -0.07, "prices": [80, 130, 200],
			"requires": {"upgrades": {"speed": 1}}},
		"trail": {"name": "Rastro ardiente", "text": "El rastro de fuego quema más.",
			"category": "effect", "stat": "trail_burn", "add": 1.2, "prices": [70, 120, 190]},
		"tajo_core": {"name": "Tajo del Samurái", "text": "El Tajo infernal hace mucho más daño.",
			"category": "special", "stat": "tajo_damage", "mult": 0.25, "prices": [600],
			"requires": {"upgrades": {"tajo": 2}, "boss": "samurai"}},
	},
	"misiles": {
		"damage": {"name": "Carga explosiva", "text": "La explosión hace más daño.",
			"category": "damage", "stat": "damage", "mult": 0.06, "prices": [70, 120, 190, 290]},
		"reload": {"name": "Cargador hidráulico", "text": "El siguiente misil está listo antes.",
			"category": "reload", "stat": "reload_secs", "mult": -0.07, "prices": [80, 130, 200, 300]},
		"radius": {"name": "Onda expansiva", "text": "La explosión abarca más.",
			"category": "effect", "stat": "radius", "add": 0.4, "prices": [90, 150, 230]},
		"stun": {"name": "Impacto aturdidor", "text": "Los derribados tardan más en reaccionar.",
			"category": "effect", "stat": "knock_stun", "add": 0.15, "prices": [90, 160],
			"requires": {"upgrades": {"radius": 1}}},
		"steer": {"name": "Corrección afinada", "text": "El misil corrige algo más su camino. Sigue sin perseguir.",
			"category": "special", "stat": "steer_rate", "mult": 0.3, "prices": [550],
			"requires": {"boss": "guardian", "weapon_level": 6}},
	},
	"minigun": {
		"damage": {"name": "Munición perforada", "text": "Cada bala hace más daño.",
			"category": "damage", "stat": "damage", "mult": 0.06, "prices": [60, 100, 160, 240, 340]},
		"rate": {"name": "Motor de giro", "text": "Más balas por segundo a pleno giro.",
			"category": "speed", "stat": "max_rate", "mult": 0.05, "prices": [100, 170, 260]},
		"cool": {"name": "Refrigeración", "text": "Se enfría antes.",
			"category": "reload", "stat": "cool_time", "mult": -0.07, "prices": [80, 130, 200, 300]},
		"heat": {"name": "Cañones resistentes", "text": "Aguanta más fuego seguido antes de sobrecalentarse.",
			"category": "effect", "stat": "heat_time", "add": 0.5, "prices": [90, 150, 230],
			"requires": {"upgrades": {"cool": 1}}},
		"spread": {"name": "Cañones ajustados", "text": "Las balas se abren menos.",
			"category": "special", "stat": "spread", "mult": -0.2, "prices": [600],
			"requires": {"boss": "samurai", "weapon_level": 7}},
	},
	"cola": {
		"damage": {"name": "Refresco concentrado", "text": "Cada bola hace más daño.",
			"category": "damage", "stat": "damage", "mult": 0.07, "prices": [60, 100, 160, 240]},
		"rate": {"name": "Grifo abierto", "text": "Escupe más bolas por segundo.",
			"category": "speed", "stat": "fire_rate", "mult": 0.05, "prices": [100, 170, 260]},
		"refill": {"name": "Gas a presión", "text": "El depósito se rellena antes.",
			"category": "reload", "stat": "refill_secs", "mult": -0.08, "prices": [70, 120, 190]},
		"tank": {"name": "Depósito grande", "text": "Caben más bolas.",
			"category": "effect", "stat": "tank_shots", "add": 3, "prices": [80, 130, 200]},
		"foam": {"name": "Más espuma", "text": "El reventón alcanza más lejos.",
			"category": "effect", "stat": "pop_radius", "add": 0.35, "prices": [90, 150, 230]},
		"pressure": {"name": "Reacción en cadena", "text": "El reventón mete más presión a los enemigos cercanos.",
			"category": "special", "stat": "pop_pressure", "add": 1.5, "prices": [600],
			"requires": {"upgrades": {"foam": 2}, "boss": "guardian"}},
	},
	"matadora": {
		"pellet": {"name": "Postas pesadas", "text": "Cada uno de los 8 proyectiles hace más daño.",
			"category": "damage", "stat": "pellet_damage", "mult": 0.06, "prices": [60, 100, 160, 240, 340]},
		"saw": {"name": "Dientes afilados", "text": "La motosierra hace más daño.",
			"category": "damage", "stat": "saw_damage", "mult": 0.06, "prices": [60, 100, 160, 240]},
		"rate": {"name": "Cerrojo ágil", "text": "La escopeta dispara más seguido.",
			"category": "speed", "stat": "shotgun_rate", "mult": 0.05, "prices": [100, 170, 260]},
		"pull": {"name": "Arranque fácil", "text": "La motosierra se pone en marcha antes.",
			"category": "reload", "stat": "pull_time", "mult": -0.12, "prices": [80, 140]},
		"reach": {"name": "Espada larga", "text": "La motosierra llega un poco más lejos.",
			"category": "effect", "stat": "saw_reach", "add": 0.15, "prices": [90, 160],
			"requires": {"upgrades": {"saw": 1}}},
		"chain": {"name": "Cadena furiosa", "text": "La motosierra da más mordiscos por segundo.",
			"category": "special", "stat": "saw_rate", "mult": 0.15, "prices": [600],
			"requires": {"upgrades": {"saw": 3}, "boss": "guardian"}},
	},
	"infierno": {
		"damage": {"name": "Combustible denso", "text": "La llamarada hace más daño al instante.",
			"category": "damage", "stat": "initial_damage", "mult": 0.06, "prices": [70, 120, 190, 290]},
		"recharge": {"name": "Bomba de presión", "text": "La presión vuelve antes.",
			"category": "reload", "stat": "recharge_secs", "mult": -0.07, "prices": [80, 130, 200, 300]},
		"burn": {"name": "Fuego pegajoso", "text": "Los enemigos arden más tiempo.",
			"category": "effect", "stat": "burn_time", "add": 0.5, "prices": [80, 130, 200]},
		"range": {"name": "Boquilla larga", "text": "La llamarada llega más lejos.",
			"category": "effect", "stat": "flame_range", "add": 0.7, "prices": [100, 170]},
		"armored": {"name": "Llama fundente", "text": "Pierde menos daño contra blindados.",
			"category": "special", "stat": "armored_mult", "add": 0.15, "prices": [600],
			"requires": {"upgrades": {"burn": 2}, "boss": "samurai"}},
	},
	"hojas": {
		"damage": {"name": "Hojas templadas", "text": "Cada tajo hace más daño.",
			"category": "damage", "stat": "damage", "mult": 0.06, "prices": [60, 100, 160, 240, 340]},
		"spikes": {"name": "Púas dentadas", "text": "Las púas hieren más, al ir y al volver.",
			"category": "damage", "stat": "spike_damage", "mult": 0.08, "prices": [70, 120, 190]},
		"speed": {"name": "Muñecas rápidas", "text": "Más tajos por segundo.",
			"category": "speed", "stat": "slash_rate", "mult": 0.04, "prices": [100, 170, 260]},
		"cooldown": {"name": "Púas listas", "text": "Las púas se pueden lanzar antes otra vez.",
			"category": "reload", "stat": "spike_cooldown", "mult": -0.08, "prices": [80, 130, 200, 300]},
		"range": {"name": "Lanzamiento largo", "text": "Las púas llegan más lejos.",
			"category": "effect", "stat": "spike_range", "add": 2.0, "prices": [80, 140],
			"requires": {"upgrades": {"spikes": 1}}},
		"arc": {"name": "Tajo abierto", "text": "Cada tajo abarca más delante de ti.",
			"category": "special", "stat": "arc_deg", "add": 20.0, "prices": [550],
			"requires": {"boss": "guardian", "weapon_level": 7}},
	},
	"brazales": {
		"damage": {"name": "Colmillos largos", "text": "Cada mordisco hace más daño.",
			"category": "damage", "stat": "damage", "mult": 0.06, "prices": [70, 120, 190, 290]},
		"speed": {"name": "Mordisco veloz", "text": "Más mordiscos por segundo.",
			"category": "speed", "stat": "bite_rate", "mult": 0.04, "prices": [100, 170, 260]},
		"steal": {"name": "Sed de sangre", "text": "Robas una parte mayor del daño. El tope de vida adicional no cambia.",
			"category": "effect", "stat": "steal", "add": 0.02, "prices": [110, 180, 280]},
		"poison": {"name": "Veneno concentrado", "text": "El veneno hace más daño.",
			"category": "effect", "stat": "poison_dps", "add": 1.5, "prices": [80, 130, 200, 300]},
		"venom": {"name": "Veneno del Guardián", "text": "El veneno dura más.",
			"category": "special", "stat": "poison_time", "add": 1.5, "prices": [600],
			"requires": {"upgrades": {"poison": 2}, "boss": "guardian"}},
	},
}


static func bound(base: float, value: float) -> float:
	return clampf(value, base * MIN_RATIO, base * MAX_RATIO) if base > 0.0 else value
