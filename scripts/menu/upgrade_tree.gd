class_name UpgradeTree
extends Control
## Dibujo del árbol general. Los nodos son las mejoras del catálogo y las líneas, sus requisitos
## (ProgressionCatalog.links): línea continua = obligatorio, discontinua = basta con una de ellas.
## La columna de cada nodo sale de sus requisitos; la fila, del campo "row" de UpgradeConfig.
## Solo se redibuja cuando cambia algo.

signal picked(id: String)

const NODE := Vector2(0.29, 0.125)   # tamaños en partes del lado corto de la pantalla
const GAP := Vector2(0.12, 0.03)
const HEAD := 0.055                  # alto del nombre de cada categoría
const SUBHEAD := 0.045               # y del de cada subdivisión

var u := 720.0
var selected := ""
var nodes := {}                      # {id: Button}
var paths := []                      # [{"from", "to", "level", "any", "points"}]
var _heads := {}                     # {categoría: y}
var _groups := {}                    # {subdivisión: y}
var _boxes := {}


## Tamaño y posición de todo. Se llama una vez, con u ya puesto.
func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	for c in get_children():
		remove_child(c)
		c.queue_free()
	nodes.clear()
	_heads.clear()
	_groups.clear()
	var y := 0.0
	var wide := 0.0
	for cat: String in UpgradeConfig.CATEGORIES:
		_heads[cat] = y
		y += HEAD * u
		var rows := 0
		var extra := 0.0   # lo que bajan las filas por los títulos de subdivisión
		for id: String in ProgressionCatalog.upgrades:
			var def := ProgressionCatalog.upgrade(id)
			if def.get("category", "") != cat:
				continue
			var row := int(def.get("row", 0))
			rows = maxi(rows, row + 1)
			var group: String = def.get("group", "")
			if group != "" and not _groups.has(group):
				_groups[group] = y + row * (NODE.y + GAP.y) * u + extra
				extra += SUBHEAD * u
			var b := _node(id)
			b.position = Vector2(column(id) * (NODE.x + GAP.x), 0) * u + Vector2(0, y + row * (NODE.y + GAP.y) * u + extra)
			wide = maxf(wide, b.position.x + b.size.x)
		y += maxf(rows * (NODE.y + GAP.y), HEAD) * u + extra + GAP.y * u
	custom_minimum_size = Vector2(wide + u * 0.01, y)
	_make_paths()
	refresh()


## Cuántas mejoras hay por delante, por el camino más largo.
static func column(id: String) -> int:
	var c := 0
	for l: Dictionary in ProgressionCatalog.links(id):
		c = maxi(c, column(l["from"]) + 1)
	return c


func _node(id: String) -> Button:
	var b := UiTheme.button("", func() -> void: picked.emit(id))
	b.name = "node_" + id
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # deja arrastrar el árbol desde un nodo
	b.size = NODE * u
	b.custom_minimum_size = b.size
	b.draw.connect(_draw_node.bind(id))
	add_child(b)
	nodes[id] = b
	return b


## Cada línea sale de su mejora, baja o sube por el hueco entre columnas y entra en la que la pide.
func _make_paths() -> void:
	paths.clear()
	var lanes := {}   # hueco de cada mejora de origen, para que dos líneas distintas no se pisen
	var used := {}
	for to: String in nodes:
		var links := ProgressionCatalog.links(to)
		links.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (nodes[a["from"]] as Button).position.y < (nodes[b["from"]] as Button).position.y)
		var t: Button = nodes[to]
		for i in links.size():
			var l: Dictionary = links[i]
			var f: Button = nodes[l["from"]]
			if not lanes.has(l["from"]):
				var c := column(l["from"])
				lanes[l["from"]] = used.get(c, 0)
				used[c] = used.get(c, 0) + 1
			var a := f.position + Vector2(f.size.x, f.size.y * 0.5)
			var z := t.position + Vector2(0, t.size.y * (i + 1.0) / (links.size() + 1.0))
			var x := a.x + GAP.x * u * (0.12 + 0.09 * (int(lanes[l["from"]]) % 4))
			l["to"] = to
			l["points"] = PackedVector2Array([a, Vector2(x, a.y), Vector2(x, z.y), z])
			paths.append(l)


func refresh() -> void:
	for id: String in nodes:
		var style := _style(id)
		for s in ["normal", "hover", "pressed"]:
			(nodes[id] as Button).add_theme_stylebox_override(s, style)
		(nodes[id] as Button).queue_redraw()
	queue_redraw()


## Color según el estado: comprada, disponible, sin Maná o bloqueada.
func _style(id: String) -> StyleBox:
	var state := Progression.upgrade_state(id)
	var key := "%s %s %s" % [state, Progression.upgrade_level(id) > 0, id == selected]
	if not _boxes.has(key):
		var bg := Color(0.06, 0.035, 0.035)
		var border := Color(0.3, 0.24, 0.23)
		if state in ["available", "no_mana", "max"]:
			bg = Color(0.42, 0.11, 0.04) if Progression.upgrade_level(id) > 0 else Color(0.13, 0.04, 0.03)
			border = UiTheme.RED if state == "no_mana" else (UiTheme.AMBER if state == "available" else UiTheme.ORANGE)
		var b := StyleBoxFlat.new()
		b.bg_color = bg
		b.border_color = Color.WHITE if id == selected else border
		b.set_border_width_all(maxi(2, int(u * (0.006 if id == selected else 0.003))))
		b.border_width_left = maxi(4, int(u * 0.008))
		b.set_corner_radius_all(int(u * 0.008))
		_boxes[key] = b
	return _boxes[key]


func _draw_node(id: String) -> void:
	var b: Button = nodes[id]
	var state := Progression.upgrade_state(id)
	var lit := state in ["available", "no_mana", "max"]
	var pad := u * 0.018
	var fs := int(u * 0.03)
	var width := b.size.x - pad * 1.6
	var font := UiTheme.bold_font()
	b.draw_multiline_string(font, Vector2(pad, font.get_ascent(fs) + u * 0.008), UpgradeText.name_of(id), HORIZONTAL_ALIGNMENT_LEFT, width, fs, 2,
		UiTheme.TEXT if lit else UiTheme.DIM)
	var base := b.size.y - u * 0.013
	var text := UpgradeText.status(id)
	for r: Dictionary in Progression.missing_requirements(id) if state == "locked" else []:
		if r.has("boss") or r.has("secret"):
			text += " · JEFE" if r.has("boss") else " · SECRETO"
	var color := UiTheme.DIM
	if state == "available":
		color = UiTheme.AMBER
	elif state == "max":
		color = UiTheme.TEXT
	b.draw_string(font, Vector2(pad, base), text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, color)
	# Derecha: un rombo si es única; una barrita por nivel si es repetible.
	var most := ProgressionCatalog.max_level(ProgressionCatalog.upgrade(id))
	var level := Progression.upgrade_level(id)
	var off := Color(0.36, 0.28, 0.26)
	if most == 1:
		var c := Vector2(b.size.x - pad - u * 0.011, base - u * 0.011)
		var r := u * 0.013
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		b.draw_colored_polygon(pts, UiTheme.AMBER if level > 0 else off)
	for i in most if most > 1 else 0:
		var w := u * 0.009
		b.draw_rect(Rect2(b.size.x - pad - (most - i) * w * 1.6 + w * 0.6, base - u * 0.021, w, u * 0.021), UiTheme.AMBER if i < level else off)


func _draw() -> void:
	var font := UiTheme.bold_font()
	var fs := int(u * 0.032)
	for cat: String in _heads:
		var y: float = _heads[cat] + font.get_ascent(fs)
		draw_string(font, Vector2(0, y), UpgradeConfig.CATEGORIES[cat].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.ORANGE)
		if not ProgressionCatalog.upgrades.values().any(func(d: Dictionary) -> bool: return d.get("category", "") == cat):
			draw_string(UiTheme.body_font(), Vector2(0, y + HEAD * u * 0.8), "Reservado para mejoras futuras.", HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.03), UiTheme.DIM)
	for group: String in _groups:
		draw_string(font, Vector2(0, _groups[group] + font.get_ascent(int(u * 0.028))), UpgradeConfig.GROUPS[group][1], HORIZONTAL_ALIGNMENT_LEFT, NODE.x * u, int(u * 0.028), UiTheme.AMBER)
	# Primero las que faltan, para que las cumplidas queden encima.
	for done: bool in [false, true]:
		for p: Dictionary in paths:
			var ok: bool = Progression.upgrade_level(p["from"]) >= p["level"]
			if ok == done:
				_draw_path(p, ok)


func _draw_path(p: Dictionary, ok: bool) -> void:
	var color := UiTheme.ORANGE if ok else Color(0.48, 0.38, 0.35)
	var w := maxf(2.0, u * 0.004)
	var pts: PackedVector2Array = p["points"]
	if p["any"]:
		for i in pts.size() - 1:
			draw_dashed_line(pts[i], pts[i + 1], color, w, u * 0.012)
	else:
		draw_polyline(pts, color, w)
	var z := pts[pts.size() - 1]
	var s := u * 0.01
	draw_colored_polygon(PackedVector2Array([z, z + Vector2(-s * 1.4, -s), z + Vector2(-s * 1.4, s)]), color)
	if not UpgradeText.unique(p["from"]):
		var fs := int(u * 0.026)
		draw_string(UiTheme.bold_font(), z + Vector2(-u * 0.062, -u * 0.006), "nv %d" % p["level"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.AMBER if ok else UiTheme.DIM)
