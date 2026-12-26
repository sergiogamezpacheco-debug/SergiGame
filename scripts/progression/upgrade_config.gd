class_name UpgradeConfig
## Mejoras del árbol general: qué son, cuánto cuestan, qué piden y cuánto suben.
## TODOS LOS NÚMEROS SON PROVISIONALES: se equilibran aquí, sin tocar nada más.
##
## Cada mejora:
##   name, text   lo que lee el jugador
##   category     una de CATEGORIES
##   prices       Maná de cada nivel; cuántos hay es el nivel máximo (uno solo = mejora única)
##   stat         estadística que cambia (ProgressionCatalog.STATS)
##   add / mult   lo que sube por nivel: suma, o proporción sobre la base (0.04 = +4 %)
##   requires     opcional: {"upgrades": {id: nivel}, "any": [{id: nivel}, ...], "boss": "samurai" o
##                "guardian", "secret": id}. "any" se cumple con una cualquiera de sus opciones.
##   unlocks      opcional: habilidad que desbloquea (entonces no lleva "stat")
##   ability      opcional: habilidad que mejora; "stat" es entonces uno de sus campos (AbilityConfig)
##   ready        false = preparada, pero no se puede comprar porque aún no tendría efecto
##   visual       opcional: parte del robot que la refleja (VISUAL_PARTS)
##   group        opcional: subdivisión de su categoría (GROUPS). Las de un grupo van en filas seguidas
##   row          fila dentro de su categoría en el árbol dibujado (la columna sale de los requisitos)
## El orden de aquí es el que se ve en la pantalla. Los identificadores no se cambian: se guardan.

const CATEGORIES := {
	"survival": "Resistencia y supervivencia",
	"mobility": "Movilidad",
	"power": "Potencia física",
	"energy": "Energía",
	"abilities": "Habilidades",
	"special": "Sistemas especiales",   # reservada: todavía sin mejoras definidas
}

## Subdivisiones de una categoría: título en la lista y, más corto, en el árbol dibujado.
const GROUPS := {
	"energy_capacity": ["Capacidad energética", "Capacidad"],
	"energy_recovery": ["Recuperación energética", "Recuperación"],
	"energy_abilities": ["Potencia de habilidades", "Potencia"],
}

## Partes del robot que podrán cambiar de aspecto (documento maestro, punto 9).
const VISUAL_PARTS := ["arms", "legs", "chest", "head", "energy_fx"]
const PART_NAMES := {"arms": "Brazos y armadura", "legs": "Piernas y sistema de movimiento", "chest": "Pecho y núcleo de energía",
	"head": "Cabeza y sensores", "energy_fx": "Efectos de energía"}

## Desde este precio, comprar pide confirmación. Solo afecta a la pantalla. PROVISIONAL.
const CONFIRM_FROM := 300

## Jefes que abren mejoras: cómo se nombran en la pantalla y dónde están.
const BOSSES := {
	"samurai": "al Samurái Infernal (Japón 3)",
	"guardian": "al Guardián Serpentino (México 3)",
}

const UPGRADES := {
	# --- Resistencia y supervivencia
	"health": {
		"name": "Vida máxima", "text": "Aumenta la vida del robot.",
		"category": "survival", "stat": "health_max", "add": 15.0,
		"prices": [100, 160, 250, 380, 550], "visual": "chest", "row": 1,
	},
	"armor": {
		"name": "Armadura", "text": "Resta una cantidad fija a cada golpe: rinde más contra muchos impactos pequeños.",
		"category": "survival", "stat": "armor", "add": 1.0,
		"prices": [150, 260, 420, 650], "visual": "arms",
		"requires": {"upgrades": {"health": 1}},
	},
	"damage_reduction": {
		"name": "Reducción de daño", "text": "Quita un porcentaje a todo el daño: rinde más contra golpes fuertes.",
		"category": "survival", "stat": "damage_reduction", "add": 0.04,
		"prices": [300, 500, 800], "visual": "arms", "row": 1,
		"requires": {"any": [{"armor": 2}, {"health": 3}]},
	},
	"health_core": {
		"name": "Vida máxima avanzada", "text": "Una gran mejora de vida, de una sola vez.",
		"category": "survival", "stat": "health_max", "add": 25.0,
		"prices": [1200], "visual": "chest", "row": 2,
		"requires": {"boss": "samurai", "upgrades": {"health": 3}},
	},
	# --- Movilidad
	"move_speed": {
		"name": "Velocidad de movimiento", "text": "Caminas y corres más rápido.",
		"category": "mobility", "stat": "move_speed", "mult": 0.04,
		"prices": [120, 200, 320, 500], "visual": "legs",
	},
	"slide_speed": {
		"name": "Velocidad de deslizamiento", "text": "Te deslizas más rápido, del golpe inicial al final.",
		"category": "mobility", "stat": "slide_speed", "add": 1.5,
		"prices": [150, 250, 400], "visual": "legs", "row": 1,
		"requires": {"upgrades": {"move_speed": 1}},
	},
	"wallrun_speed": {
		"name": "Velocidad de carrera por paredes", "text": "Corres más rápido por las paredes.",
		"category": "mobility", "stat": "wallrun_speed", "add": 1.5,
		"prices": [150, 250, 400], "visual": "legs",
		"requires": {"any": [{"move_speed": 2}, {"slide_speed": 1}]},
	},
	"move_core": {
		"name": "Velocidad de movimiento avanzada", "text": "Un salto de velocidad al caminar y correr, de una sola vez.",
		"category": "mobility", "stat": "move_speed", "mult": 0.08,
		"prices": [1400], "visual": "legs", "row": 1,
		"requires": {"boss": "guardian", "any": [{"slide_speed": 2}, {"wallrun_speed": 2}]},
	},
	# --- Potencia física
	"melee_damage": {
		"name": "Daño cuerpo a cuerpo", "text": "Tus golpes cuerpo a cuerpo hacen más daño.",
		"category": "power", "stat": "melee_damage", "mult": 0.1,
		"prices": [120, 200, 320, 480, 700], "visual": "arms",
	},
	"melee_core": {
		"name": "Daño cuerpo a cuerpo avanzado", "text": "Una gran mejora de los golpes, de una sola vez.",
		"category": "power", "stat": "melee_damage", "mult": 0.2,
		"prices": [1200], "visual": "arms",
		"requires": {"boss": "samurai", "upgrades": {"melee_damage": 3}, "any": [{"armor": 1}, {"move_speed": 2}]},
	},
	# --- Energía. Cómo funciona cada una y sus frenos están en AbilityConfig (Rama Energía).
	"energy_max": {
		"name": "Reservorio ampliado", "text": "Más energía máxima para las habilidades.",
		"category": "energy", "group": "energy_capacity", "stat": "energy_max", "add": 20.0, "prices": [150, 260, 420], "visual": "chest",
	},
	"energy_core": {
		"name": "Núcleo reforzado", "text": "Cada habilidad activa guarda un uso más. Gasta la misma energía.",
		"category": "energy", "group": "energy_capacity", "stat": "ability_charges", "add": 1.0, "prices": [600], "visual": "chest",
		"requires": {"upgrades": {"energy_max": 3}},
	},
	"energy_reserve": {
		"name": "Reserva de emergencia", "text": "Al quedarte casi sin energía conservas un poco. Nunca basta para usar una habilidad.",
		"category": "energy", "group": "energy_capacity", "stat": "energy_reserve", "add": 5.0, "prices": [120, 200], "visual": "chest", "row": 1,
		"requires": {"upgrades": {"energy_max": 1}},
	},
	"energy_regen": {
		"name": "Regeneración acelerada", "text": "La energía vuelve antes.",
		"category": "energy", "group": "energy_recovery", "stat": "energy_regen", "mult": 0.15, "prices": [200, 340, 540], "visual": "energy_fx", "row": 2,
		"requires": {"upgrades": {"energy_max": 1}},
	},
	"energy_pickup": {
		"name": "Absorción energética", "text": "Las partículas de energía llenan más.",
		"category": "energy", "group": "energy_recovery", "stat": "energy_pickup", "mult": 0.1, "prices": [100, 170, 280], "visual": "energy_fx", "row": 3,
	},
	"energy_on_kill": {
		"name": "Conversión de combate", "text": "Cada enemigo derrotado te da energía al momento.",
		"category": "energy", "group": "energy_recovery", "stat": "energy_on_kill", "add": 1.0, "prices": [180, 320], "visual": "energy_fx", "row": 3,
		"requires": {"upgrades": {"melee_damage": 1}, "any": [{"energy_regen": 2}, {"energy_pickup": 2}]},
	},
	"energy_recycle": {
		"name": "Reciclaje energético", "text": "Tres bajas seguidas te dan energía extra.",
		"category": "energy", "group": "energy_recovery", "stat": "energy_recycle", "add": 2.0, "prices": [250, 400], "visual": "energy_fx", "row": 3,
		"requires": {"upgrades": {"energy_on_kill": 1}},
	},
	"ability_power": {
		"name": "Amplificación", "text": "Las habilidades activas son más potentes.",
		"category": "energy", "group": "energy_abilities", "stat": "ability_power", "mult": 0.08, "prices": [250, 420, 650], "visual": "head", "row": 4,
		"requires": {"upgrades": {"energy_max": 1}},
	},
	"ability_saving": {
		"name": "Eficiencia energética", "text": "Las habilidades gastan menos energía.",
		"category": "energy", "group": "energy_abilities", "stat": "ability_saving", "add": 0.04, "prices": [170, 290, 460], "visual": "head", "row": 4,
		"requires": {"upgrades": {"ability_power": 1}},
	},
	"ability_haste": {
		"name": "Reutilización optimizada", "text": "Las habilidades se recuperan antes.",
		"category": "energy", "group": "energy_abilities", "stat": "ability_haste", "add": 0.05, "prices": [170, 290, 460], "visual": "head", "row": 5,
		"requires": {"upgrades": {"ability_power": 1}},
	},
	"ability_overload": {
		"name": "Sobrecarga", "text": "Con la barra llena, la siguiente habilidad gasta un 50 % más y es más potente. Cada 20 s como mucho.",
		"category": "energy", "group": "energy_abilities", "stat": "ability_overload", "add": 0.25, "prices": [800], "visual": "energy_fx", "row": 5,
		"requires": {"upgrades": {"ability_saving": 2, "ability_haste": 1}},
	},
}

## Cómo se lee cada estadística en la pantalla. "base" = valor sin mejoras (1 en las que multiplican).
const STAT_INFO := {
	"health_max": {"name": "Vida máxima", "base": Player.HEALTH_MAX},
	"armor": {"name": "Armadura", "base": 0.0},
	"damage_reduction": {"name": "Reducción de daño", "base": 0.0, "percent": true},
	"move_speed": {"name": "Velocidad de movimiento", "base": 1.0, "percent": true},
	"slide_speed": {"name": "Velocidad de deslizamiento", "base": 0.0, "unit": " m/s"},
	"wallrun_speed": {"name": "Carrera por paredes", "base": 0.0, "unit": " m/s"},
	"melee_damage": {"name": "Daño cuerpo a cuerpo", "base": 1.0, "percent": true},
	"energy_max": {"name": "Capacidad de energía", "base": AbilityConfig.ENERGY_MAX},
	"energy_regen": {"name": "Recuperación de energía", "base": 1.0, "percent": true},
	"ability_power": {"name": "Potencia de las habilidades", "base": 1.0, "percent": true},
	"ability_charges": {"name": "Usos guardados de más", "base": 0.0},
	"energy_reserve": {"name": "Energía de reserva", "base": 0.0},
	"energy_pickup": {"name": "Energía de las partículas", "base": 1.0, "percent": true},
	"energy_on_kill": {"name": "Energía por enemigo", "base": 0.0},
	"energy_recycle": {"name": "Energía por tres bajas seguidas", "base": 0.0},
	"ability_saving": {"name": "Ahorro de energía", "base": 0.0, "percent": true},
	"ability_haste": {"name": "Reducción de la espera", "base": 0.0, "percent": true},
	"ability_overload": {"name": "Potencia extra en sobrecarga", "base": 0.0, "percent": true},
}

## Tope de cada estadística, se sumen las mejoras que se sumen. "max" = valor final;
## "ratio" = veces el valor de base (para lo que depende de los ajustes).
const LIMITS := {
	"health_max": {"max": 200.0},
	"armor": {"max": 6.0},
	"damage_reduction": {"max": 0.3},
	"move_speed": {"ratio": 1.25},
	"slide_speed": {"max": 5.0},       # m/s de más
	"wallrun_speed": {"max": 5.0},     # m/s de más
	"melee_damage": {"ratio": 1.75},
	"energy_max": {"max": 200.0},
	"energy_regen": {"ratio": 2.0},
	"ability_power": {"ratio": 1.5},
	"ability_charges": {"max": 1.0},
	"energy_reserve": {"max": 15.0},
	"energy_pickup": {"ratio": 1.6},
	"energy_on_kill": {"max": 4.0},
	"energy_recycle": {"max": 10.0},
	"ability_saving": {"max": 0.25},   # y nunca por debajo de AbilityConfig.BOUNDS
	"ability_haste": {"max": 0.25},
	"ability_overload": {"max": 0.3},
}

## La armadura nunca quita más de esta parte de un golpe: ningún daño queda en nada.
const ARMOR_MAX_SHARE := 0.4

## Parte del Maná gastado que se recupera al reiniciar el árbol (0 a 1). SIN DECIDIR: es un valor de
## prueba hasta que Sergio fije el definitivo.
const REFUND_SHARE := 0.5

## Botón "+500" en la pantalla de mejoras, solo para probar el árbol. Solo existe en compilaciones de
## depuración (el APK de prueba): al exportar la versión normal del juego (release) desaparece solo.
const TEST_MANA := 500


## Maná del botón de prueba: 0, y por tanto sin botón, en una versión normal.
static func test_mana(debug := OS.is_debug_build()) -> int:
	return TEST_MANA if debug else 0
