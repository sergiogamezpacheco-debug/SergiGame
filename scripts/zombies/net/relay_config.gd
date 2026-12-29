class_name RelayConfig
## Servidor de salas para jugar por internet (carpeta servidor/). Mientras URL esté vacía, el juego no se conecta a ningún
## sitio de fuera: solo se puede jugar en la misma wifi, y el menú lo dice.

const URL := ""                     # por ejemplo "wss://sergigame-salas.<cuenta>.workers.dev"

## Para probar en el ordenador con el servidor en local: --salas=ws://127.0.0.1:8787
static var _override := ""


static func url() -> String:
	if _override == "":
		_override = URL
		if OS.is_debug_build():
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--salas="):
					_override = a.trim_prefix("--salas=")
	return _override


static func available() -> bool:
	return url() != ""
