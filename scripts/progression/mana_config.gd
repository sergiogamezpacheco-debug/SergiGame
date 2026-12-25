class_name ManaConfig
## Cuánto Maná da cada cosa. TODOS LOS VALORES SON PROVISIONALES: sirven para probar el sistema y
## se ajustan aquí, sin tocar nada más. Un 0 (o quitar la línea) significa que no da Maná.

## Enemigos, por su identificador en Arena.create_enemy, de menos a más difícil.
const ENEMIES := {
	"condenado": 5,        # Soldado
	"calavera": 6,         # Dron
	"desgarrador": 6,      # Cazador
	"ejecutor": 10,        # Francotirador
	"verdugo": 15,         # Blindado
	"depredador": 12,
	"loupoli": 15,
	"ninja": 18,
	"juggernaut": 40,
}
const BOSSES := {
	"samurai": 0,          # lo da el Ronin, que viene justo detrás
	"ronin": 250,
	"guardian": 200,
	"grandullon": 175,
}

## Objetos del escenario que contienen Maná, por tipo.
const OBJECTS := {
	"contenedor": 10,
	"contenedor_grande": 30,
}
## Dónde hay contenedores: {nivel: [[tipo, posición, giro en grados]]}. No forman parte del mapa: se
## colocan encima al cargarlo. De momento solo en la Fundición Ceniza-4, para probarlos.
const CONTAINERS := {
	"foundry": [
		["contenedor", Vector3(-54.6, 0, -18), 20.0],
		["contenedor", Vector3(-54.4, 0, -19.6), -35.0],
		["contenedor_grande", Vector3(-54.4, 0, -34), 10.0],
		["contenedor", Vector3(54.5, 0, -22), 50.0],
		["contenedor", Vector3(54.5, 0, -36), 0.0],
		["contenedor_grande", Vector3(24, 0, -46.4), -15.0],
	],
}

## Encuentros con recompensa adicional, una sola vez por partida: {nivel: {encuentro: Maná}}.
## El encuentro es su posición en la lista `encounters` del nivel; FINAL es el último.
const FINAL := -1
const ENCOUNTERS := {
	"nivel1": {FINAL: 20},
	"nivel2": {FINAL: 25},
	"nivel3": {FINAL: 30},
	"nivel4": {FINAL: 35},
	"nivel6": {FINAL: 40},
	"nivel7": {FINAL: 45},
}

## ¿Se gana Maná fuera de la campaña (Fundición, sala y zonas de pruebas)?
## Sergio (2026-12-26): solo en la campaña, porque repetir a un jefe en su zona de pruebas daba demasiado.
const TRAINING_GIVES_MANA := false


static func enemy(kind: String) -> int:
	return int(BOSSES.get(kind, ENEMIES.get(kind, 0)))


static func is_boss(kind: String) -> bool:
	return BOSSES.has(kind)


static func object(kind: String) -> int:
	return int(OBJECTS.get(kind, 0))


static func encounter(level_id: String, index: int, count: int) -> int:
	var table: Dictionary = ENCOUNTERS.get(level_id, {})
	return int(table.get(index, table.get(FINAL, 0) if index == count - 1 else 0))
