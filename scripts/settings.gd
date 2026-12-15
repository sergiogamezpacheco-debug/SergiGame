extends Node
## Ajustes persistentes del jugador: disposición del HUD, sensibilidad y opciones de control.
## Las posiciones se guardan como fracción de la pantalla (0..1) y los tamaños como
## multiplicador, así la disposición se adapta a cualquier resolución.

signal changed

const SAVE_PATH := "user://settings.cfg"
## Subir este número cuando cambien los valores por defecto de los ajustes de prueba:
## al cargar una versión anterior se conservan las preferencias del jugador y la
## disposición del HUD, pero los valores de prueba vuelven a los nuevos por defecto.
const SETTINGS_VERSION := 10
const PLAYER_PREFS := ["look_sensitivity", "invert_y", "look_mode", "floating_move_stick",
	"global_opacity", "slide_hold_ms", "double_tap_window_ms", "show_fps", "tutorial_done", "camera_shake",
	"fps_limit", "render_scale", "speed_effects"]

const DEFAULT_LAYOUT := {
	"move": {"pos": Vector2(0.16, 0.72), "scale": 1.0, "opacity": 1.0},
	"jump": {"pos": Vector2(0.50, 0.90), "scale": 1.0, "opacity": 1.0},
	"wheel": {"pos": Vector2(0.92, 0.16), "scale": 1.0, "opacity": 1.0},
}

const DEFAULTS := {
	"look_sensitivity": 1.0,       # 1.0 = arrastrar la altura de la pantalla gira 180 grados
	"invert_y": false,
	"look_mode": "drag",           # "drag" (arrastre directo) o "stick" (joystick de velocidad)
	"floating_move_stick": false,  # el joystick aparece donde se toca dentro de la zona izquierda
	"global_opacity": 0.75,
	"slide_hold_ms": 170,          # tiempo mínimo de pulsación para deslizarse
	"double_tap_window_ms": 450,   # tiempo máximo entre pulsaciones para el doble salto
	"show_fps": true,
	"fps_limit": 60,               # 30 / 60 / 0 (sin límite). 60 ahorra batería y calor
	"render_scale": 0.0,           # resolución del 3D: 0 = automática (máx. 1080 p de lado corto)
	# Gestos de la zona de cámara/disparo.
	"fire_hold_ms": 300,           # tiempo con el dedo quieto para empezar a disparar (modo A)
	"look_slop": 0.025,            # movimiento (fracción del alto) que convierte el gesto en solo cámara (modo B)
	"tap_fires": true,             # un toque rápido sin arrastrar dispara un tiro (solo armas semiautomáticas)
	# Estamina. VALORES PROVISIONALES, para ajustarlos probando.
	"stamina_slide_cost": 55.0,    # puntos por segundo deslizando (máximo 100): ~1,8 s con la barra llena
	"stamina_wallrun_cost": 60.0,  # puntos por segundo corriendo por la pared: ~1,7 s
	"stamina_regen_time": 4.5,     # segundos para recuperar de 0 a 100
	# Velocidad. VALORES PROVISIONALES. Fase 7: movimiento ultrarrápido.
	"slide_boost": 12.0,           # m/s que se suman de golpe al empezar a deslizar
	"slide_burst_time": 0.6,       # segundos en que ese golpe baja hasta la velocidad sostenida
	"slide_sustain": 0.3,          # parte del golpe que se mantiene mientras sigues deslizando
	"walk_speed": 14.0,            # caminar: joystick sin llevar al borde (antes no había distinción)
	"move_speed": 20.0,            # correr: joystick al borde (Fase 7; antes 13)
	"ground_accel": 220.0,         # m/s² al arrancar o acelerar en el suelo: 0 a 20 m/s en ~0,09 s
	"over_speed_decel": 35.0,      # m/s² con que se pierde la velocidad sobrante en el suelo
	"air_accel": 60.0,             # m/s² para ganar velocidad en el aire con el joystick
	"air_turn": 720.0,             # grados/s que gira la trayectoria en el aire sin perder velocidad
	"jump_keep": 0.9,              # parte de la velocidad sobrante que se conserva al saltar, hasta aterrizar
	"wallrun_end_fade": 0.5,       # segundos en volver a correr normal al terminar el wall-run (0 = de golpe)
	"slide_end_fade": 0.5,         # segundos en volver a correr normal al terminar de deslizar (0 = de golpe)
	"wallrun_boost": 8.0,          # m/s que se suman al engancharse a una pared
	"bonus_hold": 2.5,             # segundos que se conserva la velocidad extra completa
	"bonus_fade": 2.0,             # segundos en volver a la velocidad normal
	"max_speed": 45.0,             # tope de velocidad horizontal
	# Combate. VALORES PROVISIONALES.
	"health_regen_delay": 2.0,     # segundos sin recibir daño antes de recuperar vida
	"health_regen_rate": 25.0,     # puntos de vida por segundo (máximo 100)
	"camera_shake": true,
	"speed_effects": true,         # líneas de velocidad y campo de visión más abierto a alta velocidad
	"tutorial_done": false,
}

var layout: Dictionary = {}
var values: Dictionary = {}


func _ready() -> void:
	load_settings()
	changed.connect(apply_performance)
	get_tree().root.size_changed.connect(apply_performance)
	apply_performance()


## Límite de FPS y resolución del 3D (el HUD siempre se dibuja a resolución nativa).
func apply_performance() -> void:
	Engine.max_fps = int(values.get("fps_limit", 60))
	var root := get_tree().root
	root.scaling_3d_scale = effective_render_scale()


func effective_render_scale() -> float:
	var v := float(values.get("render_scale", 0.0))
	if v > 0.0:
		return clampf(v, 0.5, 1.0)
	var short_side := float(mini(get_tree().root.size.x, get_tree().root.size.y))
	return clampf(1080.0 / maxf(short_side, 1.0), 0.5, 1.0)


func reset_layout() -> void:
	layout = DEFAULT_LAYOUT.duplicate(true)
	changed.emit()


func reset_all() -> void:
	values = DEFAULTS.duplicate(true)
	reset_layout()


func get_value(key: String):
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value) -> void:
	values[key] = value
	changed.emit()


func control_cfg(id: String) -> Dictionary:
	if not layout.has(id):
		layout[id] = DEFAULT_LAYOUT[id].duplicate(true)
	return layout[id]


func set_control(id: String, key: String, value) -> void:
	control_cfg(id)[key] = value
	changed.emit()


func load_settings() -> void:
	reset_all()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var same_version: bool = int(cfg.get_value("meta", "version", 1)) == SETTINGS_VERSION
	for key in DEFAULTS.keys():
		if same_version or key in PLAYER_PREFS:
			values[key] = cfg.get_value("values", key, DEFAULTS[key])
	for id in DEFAULT_LAYOUT.keys():
		var c: Dictionary = DEFAULT_LAYOUT[id].duplicate(true)
		for key in c.keys():
			c[key] = cfg.get_value("layout_" + id, key, c[key])
		c["pos"] = Vector2(clampf(c["pos"].x, 0.0, 1.0), clampf(c["pos"].y, 0.0, 1.0))
		layout[id] = c
	changed.emit()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	for key in values.keys():
		cfg.set_value("values", key, values[key])
	for id in layout.keys():
		for key in layout[id].keys():
			cfg.set_value("layout_" + id, key, layout[id][key])
	cfg.save(SAVE_PATH)
