class_name MatchRewards
## Recompensas de una partida del modo Zombis. APAGADAS: hoy el modo no da Maná, y si debe darlo (y cuánto) lo decide
## Sergio, porque ese Maná se gasta en la tienda y en el árbol de la campaña. Con ENABLED en false no se cobra ni se enseña nada.

const ENABLED := false
const PER_WAVE := 4                # PROVISIONAL
const RESCUE := 40                 # PROVISIONAL: por completar la extracción


static func mana(game: ZombieMatch, waves_done: int) -> int:
	if not ENABLED or game.result == "abandoned":
		return 0
	return waves_done * PER_WAVE + (RESCUE if game.won() else 0)
