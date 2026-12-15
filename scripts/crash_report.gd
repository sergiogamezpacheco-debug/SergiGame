class_name CrashReport
## Detecta si la última partida se cerró de golpe y saca los errores de su registro
## (user://logs/), para poder enseñarlos en pantalla y copiarlos.

const SESSION_FILE := "user://session.txt"

static var previous_unclean := false


## Al arrancar: ¿la sesión anterior quedó abierta (cierre inesperado)?
static func start_session() -> void:
	if FileAccess.file_exists(SESSION_FILE):
		var f := FileAccess.open(SESSION_FILE, FileAccess.READ)
		previous_unclean = f != null and f.get_as_text().strip_edges() == "open"
	mark("open")


static func mark(state: String) -> void:
	var f := FileAccess.open(SESSION_FILE, FileAccess.WRITE)
	if f:
		f.store_string(state)


## Errores del registro anterior (o del actual si previous = false).
static func errors_text(previous := true, max_lines := 40) -> String:
	var path := _log_path(previous)
	if path == "":
		return "No hay registro guardado."
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "No se pudo abrir " + path
	var lines := f.get_as_text().split("\n")
	var out: PackedStringArray = []
	for i in lines.size():
		var l := lines[i]
		if l.contains("ERROR") or l.contains("crash") or l.contains("Crash") or l.contains("signal") or l.contains("backtrace") or l.begins_with("[") or l.strip_edges().begins_with("at:"):
			out.append(l.strip_edges())
	if out.is_empty():
		# Sin errores escritos: últimas líneas, por si ayudan.
		for i in range(maxi(0, lines.size() - 15), lines.size()):
			out.append(lines[i].strip_edges())
	var start := maxi(0, out.size() - max_lines)
	return "\n".join(out.slice(start)) + "\n\n(" + path.get_file() + ", v" + str(ProjectSettings.get_setting("application/config/version")) + ", " + OS.get_model_name() + ", Android " + OS.get_version() + ")"


static func _log_path(previous: bool) -> String:
	var dir := "user://logs"
	if not previous:
		return dir + "/godot.log"
	var d := DirAccess.open(dir)
	if d == null:
		return ""
	var best := ""
	for f in d.get_files():
		if f.ends_with(".log") and f != "godot.log" and f > best:
			best = f
	return "" if best == "" else dir + "/" + best
