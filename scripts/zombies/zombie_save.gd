class_name ZombieSave
## Guardado del modo Zombis: estadísticas, última partida y mapa elegido. Tiene su propio archivo; no toca el de la
## campaña (Settings, user://settings.cfg), así que una partida nueva de la campaña no lo borra.

const PATH := "user://zombies.cfg"
const VERSION := 1
const STATS := {"games": 0, "wins": 0, "best_wave": 0, "best_time": 0.0, "total_time": 0.0}

static var _stats := {}
static var _last := {}
static var _map := ""
static var _name := ""
static var _loaded := false


static func stats() -> Dictionary:
	_load()
	return _stats.duplicate()


## Última partida terminada, o null si no se ha jugado ninguna.
static func last_match() -> ZombieMatch:
	_load()
	return null if _last.is_empty() else ZombieMatch.from_dict(_last)


## Apunta una partida terminada y la guarda.
static func record(m: ZombieMatch) -> void:
	if m.state != "finished":
		return
	_load()
	_stats["games"] += 1
	_stats["wins"] += 1 if m.won() else 0
	_stats["best_wave"] = maxi(_stats["best_wave"], m.wave)
	_stats["best_time"] = maxf(_stats["best_time"], m.time)
	_stats["total_time"] += m.time
	_last = m.to_dict()
	_write()


static func selected_map() -> String:
	_load()
	return _map


## Cómo lo ven los demás en las salas.
static func player_name() -> String:
	_load()
	return _name if _name != "" else "Jugador"


static func set_player_name(n: String) -> void:
	_load()
	n = n.strip_edges().left(12)
	if n != _name:
		_name = n
		_write()


static func select_map(id: String) -> void:
	_load()
	if id != _map:
		_map = id
		_write()


## Olvida lo cargado y vuelve a leer el archivo la próxima vez (como al abrir el juego).
static func reload() -> void:
	_loaded = false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_stats = STATS.duplicate()
	_last = {}
	_map = ""
	_name = ""
	# Si falta o está dañado, vale el temporal o la copia anterior, igual que en Settings.
	for path: String in [PATH, PATH + ".tmp", PATH + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK or not cfg.has_section_key("meta", "version"):
			push_warning("Guardado de Zombis dañado: " + path)
			continue
		for key: String in STATS:
			var v := ZombieMatch.number(cfg.get_value("stats", key, 0))
			_stats[key] = int(v) if STATS[key] is int else v
		var last: Variant = cfg.get_value("match", "last", {})
		_last = last if last is Dictionary else {}
		_map = str(cfg.get_value("maps", "selected", ""))
		_name = str(cfg.get_value("player", "name", "")).left(12)
		return


static func _write() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	for key: String in _stats:
		cfg.set_value("stats", key, _stats[key])
	cfg.set_value("match", "last", _last)
	cfg.set_value("maps", "selected", _map)
	cfg.set_value("player", "name", _name)
	# Se escribe aparte y se cambia el nombre al final: un cierre a mitad no estropea lo guardado.
	if cfg.save(PATH + ".tmp") != OK:
		push_warning("No se ha podido guardar el modo Zombis")
		return
	if FileAccess.file_exists(PATH):
		DirAccess.rename_absolute(PATH, PATH + ".bak")
	DirAccess.rename_absolute(PATH + ".tmp", PATH)
