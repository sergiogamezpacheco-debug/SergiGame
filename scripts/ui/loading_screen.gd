class_name LoadingScreen
extends CanvasLayer
## Pantalla de carga. Cuelga de la raíz, así sigue visible al cambiar de escena: tapa la
## construcción del nivel y la preparación de los sombreadores (ShaderWarmup), que antes se
## pasaban con la pantalla en negro.

static var instance: LoadingScreen

var _name := ""
var _bar: ProgressBar
var _root: Control


static func open(tree: SceneTree, level_name: String) -> LoadingScreen:
	if not is_instance_valid(instance):
		instance = LoadingScreen.new()
		instance._name = level_name
		tree.root.add_child(instance)
	return instance


static func close() -> void:
	if is_instance_valid(instance):
		instance.queue_free()
	instance = null


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var s := _root.get_viewport_rect().size
	var u := minf(s.x, s.y)
	_root.theme = UiTheme.make(u)
	var bg := ColorRect.new()
	bg.color = UiTheme.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", int(u * 0.035))
	_root.add_child(v)
	var title := UiTheme.title(_name, int(u * 0.055), UiTheme.ORANGE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.value = 0.15
	_bar.custom_minimum_size = Vector2(u * 0.9, u * 0.022)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_bar)
	var l := Label.new()
	l.text = "CARGANDO"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate = UiTheme.DIM
	v.add_child(l)


func progress(p: float) -> void:
	_bar.value = p


## Se desvanece y se borra. Ya no es la pantalla actual: otra carga puede abrir la suya.
func finish(time := 0.4) -> void:
	if instance == self:
		instance = null
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, time)
	tw.tween_callback(queue_free)
