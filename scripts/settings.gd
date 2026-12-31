extends Node
## Ajustes y partida guardada del jugador: disposición del HUD, sensibilidad, gráficos, audio,
## equipamiento (armas equipadas y favoritas) y progreso por nivel. Se guarda solo en
## user://settings.cfg cada vez que algo cambia y al cerrar o salir de la aplicación.
## Las posiciones se guardan como fracción de la pantalla (0..1) y los tamaños como
## multiplicador, así la disposición se adapta a cualquier resolución.

signal changed

const SAVE_PATH := "user://settings.cfg"
## Subir este número cuando cambien los valores por defecto de los ajustes de prueba:
## al cargar una versión anterior se conservan las preferencias del jugador y la
## disposición del HUD, pero los valores de prueba vuelven a los nuevos por defecto.
const SETTINGS_VERSION := 14
const PLAYER_PREFS := ["look_sensitivity", "invert_y", "look_mode", "floating_move_stick",
	"global_opacity", "slide_hold_ms", "double_tap_window_ms", "show_fps", "tutorial_done", "camera_shake",
	"fps_limit", "render_scale", "speed_effects", "fire_button",
	# Menú principal (Prompt 9): todo lo que elige el jugador se conserva entre versiones.
	"aim_sensitivity", "controls_scale", "quality", "shadows", "effects_level",
	"master_volume", "music_volume", "sfx_volume", "show_speed", "show_damage_dirs", "show_wave_info",
	"vibration", "language", "equipped_weapons", "favorite_weapons", "best_wave_foundry", "best_wave_test",
	"best_wave_bestias", "last_level", "character_skin", "campaign_progress", "samurai_defeated", "guardian_defeated", "grandullon_defeated",
	"gore_blood", "gore_limbs", "gore_remains", "ronin_defeated", "kept_weapons", "boss_fights", "progression", "rifle_loadouts"]

## Presets de calidad gráfica: Baja, Media, Alta.
const QUALITY_PRESETS := [
	{"render_scale": 0.7, "shadows": false, "effects_level": 0},
	{"render_scale": 0.0, "shadows": false, "effects_level": 1},
	{"render_scale": 1.0, "shadows": true, "effects_level": 2},
]

const DEFAULT_LAYOUT := {
	"move": {"pos": Vector2(0.16, 0.72), "scale": 1.0, "opacity": 1.0},
	"jump": {"pos": Vector2(0.50, 0.90), "scale": 1.0, "opacity": 1.0},
	# (0, 0) = automático: pegados al botón de salto (ver DodgeButton).
	"dodge_left": {"pos": Vector2.ZERO, "scale": 1.0, "opacity": 1.0},
	"dodge_right": {"pos": Vector2.ZERO, "scale": 1.0, "opacity": 1.0},
	"wheel": {"pos": Vector2(0.922, 0.14), "scale": 1.0, "opacity": 1.0},
	# Sprint abajo a la derecha, agacharse en la esquina izquierda y recarga a la derecha: donde los marcó Sergio sobre sus capturas.
	"sprint": {"pos": Vector2(0.86, 0.85), "scale": 1.0, "opacity": 1.0},
	"reload": {"pos": Vector2(0.922, 0.54), "scale": 1.0, "opacity": 1.0},
	"aim": {"pos": Vector2(0.83, 0.40), "scale": 1.0, "opacity": 1.0},
	"crouch": {"pos": Vector2(0.058, 0.905), "scale": 1.0, "opacity": 1.0},
	"fire": {"pos": Vector2(0.735, 0.76), "scale": 1.0, "opacity": 1.0},
	"push": {"pos": Vector2(0.70, 0.42), "scale": 1.0, "opacity": 1.0},
	"special": {"pos": Vector2(0.82, 0.60), "scale": 1.0, "opacity": 1.0},
	"ability1": {"pos": Vector2(0.95, 0.74), "scale": 1.0, "opacity": 1.0},
	"ability2": {"pos": Vector2(0.955, 0.935), "scale": 1.0, "opacity": 1.0},
}

## Sitios de serie hasta la v0.64.
const OLD_PLACES := {"wheel": Vector2(0.92, 0.16), "sprint": Vector2(0.27, 0.44), "reload": Vector2(0.79, 0.78), "special": Vector2(0.86, 0.58)}
## Los que cambiaron de sitio después de la v0.65.0.
const OLD_PLACES_65 := {"sprint": Vector2(0.19, 0.933), "crouch": Vector2(0.29, 0.44), "ability2": Vector2(0.87, 0.88)}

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
	"fire_button": false,          # botón de disparo en pantalla, además del gesto de siempre
	"tap_fires": true,             # un toque rápido sin arrastrar dispara un tiro (solo armas semiautomáticas)
	# Estamina. VALORES PROVISIONALES, para ajustarlos probando.
	"stamina_slide_cost": 55.0,    # puntos por segundo deslizando (máximo 100): ~1,8 s con la barra llena
	"stamina_wallrun_cost": 60.0,  # puntos por segundo corriendo por la pared: ~1,7 s
	"stamina_sprint_time": 4.5,    # segundos de sprint continuo con la barra llena. Pedido por Sergio
	"stamina_regen_time": 4.5,     # segundos para recuperar de 0 a 100
	# Velocidad. VALORES PROVISIONALES. Fase 7: movimiento ultrarrápido.
	"slide_boost": 12.0,           # m/s que se suman de golpe al empezar a deslizar
	"slide_burst_time": 0.6,       # segundos en que ese golpe baja hasta la velocidad sostenida
	"slide_sustain": 0.3,          # parte del golpe que se mantiene mientras sigues deslizando
	"walk_speed": 10.0,            # velocidad normal: joystick al borde, sin sprint. Pedido por Sergio en la v0.65.1
	"move_speed": 15.0,            # sprint, con su botón. Pedido por Sergio en la v0.65.1 (antes 12)
	"ground_accel": 220.0,         # m/s² al arrancar o acelerar en el suelo: 0 a 15 m/s en ~0,07 s
	"over_speed_decel": 35.0,      # m/s² con que se pierde la velocidad sobrante en el suelo
	"air_accel": 60.0,             # m/s² para ganar velocidad en el aire con el joystick
	"air_turn": 720.0,             # grados/s que gira la trayectoria en el aire sin perder velocidad
	"jump_keep": 0.9,              # parte de la velocidad sobrante que se conserva al saltar, hasta aterrizar
	"wallrun_end_fade": 0.5,       # segundos en volver a correr normal al terminar el wall-run (0 = de golpe)
	"slide_end_fade": 0.5,         # segundos en volver a correr normal al terminar de deslizar (0 = de golpe)
	"dodge_distance": 4.5,         # metros que recorre una esquiva lateral
	"dodge_duration": 0.2,         # segundos que tarda en recorrerlos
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
	# Menú principal (Prompt 9).
	"aim_sensitivity": 1.0,        # multiplica la sensibilidad mientras disparas (modo A)
	"controls_scale": 1.0,         # tamaño de todos los botones táctiles (se suma al de cada uno)
	"quality": 1,                  # 0 Baja, 1 Media, 2 Alta, -1 Personalizada
	"shadows": false,              # sombras de la luz principal
	"effects_level": 1,            # 0 bajo, 1 medio, 2 alto: fragmentos, chispas y partículas
	# Gore (scripts/gore/gore_config.gd).
	"gore_blood": 1,               # 0 poca, 1 normal, 2 mucha
	"gore_limbs": true,            # se pueden arrancar brazos, piernas y cabezas
	"gore_remains": 1,             # cuánto duran la sangre y los restos: 0 poco, 1 normal, 2 mucho
	"master_volume": 0.9,
	"music_volume": 0.6,
	"sfx_volume": 0.9,
	"show_speed": true,
	"show_damage_dirs": true,      # flechas rojas que indican de dónde viene el daño
	"show_wave_info": true,        # oleada y enemigos restantes
	"vibration": true,
	"language": "es",              # solo hay español por ahora
	"equipped_weapons": ["matadora", "katana"],   # [principal, secundaria]
	"favorite_weapons": [],
	"rifle_loadouts": {},          # accesorios de cada fusil: {"ak47": {"mira": "punto_rojo"}, ...}
	"best_wave_foundry": 0,        # progreso: mejor oleada alcanzada en cada nivel
	"best_wave_test": 0,
	"best_wave_bestias": 0,       # zona de pruebas de Loupoli, Depredador óseo y Juggernaut
	"last_level": "foundry",
	"samurai_defeated": false,    # vencido en la campaña: abre mejoras del árbol, sin más recompensa
	"guardian_defeated": false,   # vencido en la campaña: desbloquea los Brazales Serpiente
	"grandullon_defeated": false, # vencido en la campaña: desbloquea la Minigun doble
	"ronin_defeated": false,      # vencido en la campaña: desbloquea la Katana infernal y su Tajo infernal
	"kept_weapons": [],           # armas ganadas con otro jefe antes de un cambio de reglas: no se quitan
	"boss_fights": {},            # {"grandullon": {"intro": presentación vista, "attempts": intentos}}
	"campaign_progress": {},      # niveles de campaña: {"nivel1": {"done": true, "best_time": 123.4}, ...}
	"progression": {},            # Maná, mejoras, habilidades, secretos...: lo gestiona Progression
	"character_skin": "estandar",  # solo existe la apariencia estándar
}

var layout: Dictionary = {}
var values: Dictionary = {}


var _dirty := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	CrashReport.start_session()
	_ensure_audio_buses()
	load_settings()
	changed.connect(apply_performance)
	changed.connect(apply_audio)
	changed.connect(_mark_dirty)
	get_tree().root.size_changed.connect(apply_performance)
	apply_performance()
	apply_audio()
	_dirty = false


## Guardado automático: al final del fotograma en que algo cambió.
func _mark_dirty() -> void:
	if not _dirty:
		_dirty = true
		_flush.call_deferred()


## Pide guardar al final del fotograma sin avisar de cambios de configuración (lo usa Progression).
func request_save() -> void:
	_mark_dirty()


func _flush() -> void:
	if _dirty:
		_dirty = false
		save_settings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		save_settings()
	# Si Android cierra la app estando en segundo plano no es un fallo del juego.
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		CrashReport.mark("closed")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		CrashReport.mark("open")


func _ensure_audio_buses() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


func apply_audio() -> void:
	for pair in [["Master", "master_volume"], ["Music", "music_volume"], ["SFX", "sfx_volume"]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i < 0:
			continue
		var v := clampf(float(get_value(pair[1])), 0.0, 1.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)


## Aplica un preset de calidad (0 Baja, 1 Media, 2 Alta).
func apply_quality_preset(q: int) -> void:
	var p: Dictionary = QUALITY_PRESETS[clampi(q, 0, 2)]
	for k in p.keys():
		values[k] = p[k]
	values["quality"] = q
	changed.emit()


## Factor para fragmentos, chispas y partículas según "Efectos visuales".
func effects_factor() -> float:
	return [0.4, 0.7, 1.0][clampi(int(get_value("effects_level")), 0, 2)]


## Vibración corta (si está activada y el dispositivo la tiene).
func vibrate(ms: int) -> void:
	if bool(get_value("vibration")) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, 0.6)  # intensidad explícita (no la de por defecto)


## Mejor oleada alcanzada en un nivel (progreso guardado).
func record_wave(level: String, wave: int) -> void:
	var key := "best_wave_" + level
	if values.has(key) and wave > int(values[key]):
		set_value(key, wave)


## Límite de FPS y resolución del 3D (el HUD siempre se dibuja a resolución nativa).
func apply_performance() -> void:
	Engine.max_fps = int(values.get("fps_limit", 60))
	var root := get_tree().root
	root.scaling_3d_scale = effective_render_scale()
	# Sombras: solo la luz principal de cada nivel (grupo "shadow_light").
	for l in get_tree().get_nodes_in_group("shadow_light"):
		(l as Light3D).shadow_enabled = bool(values.get("shadows", false))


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


## Restablece solo la configuración: conserva equipamiento, progreso y tutorial.
func reset_config() -> void:
	var keep := {}
	for k in ["equipped_weapons", "favorite_weapons", "best_wave_foundry", "best_wave_test", "best_wave_bestias", "last_level", "tutorial_done", "character_skin", "campaign_progress", "samurai_defeated", "guardian_defeated", "grandullon_defeated", "ronin_defeated", "kept_weapons", "boss_fights", "progression", "rifle_loadouts"]:
		keep[k] = values.get(k)
	reset_all()
	for k in keep.keys():
		values[k] = keep[k]
	changed.emit()


func get_value(key: String):
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value) -> void:
	values[key] = value
	# Tocar un ajuste de gráficos suelto convierte el preset en "Personalizada".
	if key in ["render_scale", "shadows", "effects_level"]:
		var q := int(values.get("quality", 1))
		if q >= 0 and QUALITY_PRESETS[q].get(key) != value:
			values["quality"] = -1
	changed.emit()


## Accesorios guardados de un fusil: {hueco: accesorio}. Se guarda qué piezas lleva; sus efectos salen
## siempre de AccessoryConfig, así que un ajuste de equilibrio llega también a lo ya guardado.
func loadout(rifle: String) -> Dictionary:
	return ((get_value("rifle_loadouts") as Dictionary).get(rifle, {}) as Dictionary).duplicate()


func set_loadout(rifle: String, attached: Dictionary) -> void:
	var all: Dictionary = (get_value("rifle_loadouts") as Dictionary).duplicate(true)
	if attached.is_empty():
		all.erase(rifle)
	else:
		all[rifle] = attached.duplicate()
	set_value("rifle_loadouts", all)


func control_cfg(id: String) -> Dictionary:
	if not layout.has(id):
		layout[id] = DEFAULT_LAYOUT[id].duplicate(true)
	return layout[id]


func set_control(id: String, key: String, value) -> void:
	control_cfg(id)[key] = value
	changed.emit()


## Abre el guardado. Si falta o está dañado, usa el temporal (un cierre justo entre los dos cambios
## de nombre de save_settings) o la copia anterior. null si no hay ninguno válido.
func _open_save() -> ConfigFile:
	for path in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) == OK and cfg.has_section_key("meta", "version"):
			return cfg
		push_warning("Guardado dañado: " + path)
	return null


func load_settings() -> void:
	reset_all()
	var cfg := _open_save()
	if cfg == null:
		return
	# La versión 12 solo cambia las velocidades de caminar y correr: lo demás se conserva desde la 11.
	var saved := int(cfg.get_value("meta", "version", 1))
	for key in DEFAULTS.keys():
		if saved < 12 and key in ["walk_speed", "move_speed"]:
			continue
		if saved >= 11 or key in PLAYER_PREFS:
			values[key] = cfg.get_value("values", key, DEFAULTS[key])
	# v0.65.1: caminar a 10 y correr a 15. Quien tuviera las velocidades de serie pasa a las nuevas; las que cambió a mano se quedan.
	for old: Array in [["walk_speed", 8.5], ["move_speed", 12.0]] if saved < 14 else []:
		if is_equal_approx(float(values[old[0]]), old[1]):
			values[old[0]] = DEFAULTS[old[0]]
	if not values["progression"] is Dictionary or (values["progression"] as Dictionary).is_empty():
		values["progression"] = {"format": 1}   # hay partida guardada: no es un jugador nuevo (ProgressionData.BEFORE_SHOP)
	if not cfg.has_section_key("values", "ronin_defeated"):
		# Partida anterior a la v0.39.0: la Katana la daba el Samurái. Quien la ganó la conserva.
		if values["samurai_defeated"]:
			values["kept_weapons"] = ["katana"]
		values["ronin_defeated"] = bool((values["boss_fights"] as Dictionary).get("ronin", {}).get("defeated", false))
	# Equipamiento: solo armas que existen, y al menos una.
	var known := WeaponRegistry.ids()
	var eq: Array = []
	for id in values["equipped_weapons"]:
		if id in known and not id in eq:
			eq.append(id)
	var fav: Array = []
	for id in values["favorite_weapons"]:
		if id in known and not id in fav:
			fav.append(id)
	values["favorite_weapons"] = fav
	# Dos ranuras: de una partida con cuatro armas queda la primera principal y la primera secundaria (antes, las favoritas).
	values["equipped_weapons"] = eq if WeaponRegistry.free_slots else WeaponRegistry.arrange(eq, fav)
	# Accesorios: fuera los que ya no existan o no le valgan a su arma.
	var loadouts := {}
	if values["rifle_loadouts"] is Dictionary:
		for id: String in RifleConfig.RIFLES:
			var kept := AccessoryConfig.clean(id, values["rifle_loadouts"].get(id))
			if not kept.is_empty():
				loadouts[id] = kept
	values["rifle_loadouts"] = loadouts
	for id in DEFAULT_LAYOUT.keys():
		var c: Dictionary = DEFAULT_LAYOUT[id].duplicate(true)
		for key in c.keys():
			c[key] = cfg.get_value("layout_" + id, key, c[key])
		# Los que estaban en su sitio de serie pasan al nuevo; los que movió el jugador se quedan donde los puso.
		if saved < 13 and OLD_PLACES.has(id) and (c["pos"] as Vector2).is_equal_approx(OLD_PLACES[id]):
			c["pos"] = DEFAULT_LAYOUT[id]["pos"]
		if saved < 14 and OLD_PLACES_65.has(id) and (c["pos"] as Vector2).is_equal_approx(OLD_PLACES_65[id]):
			c["pos"] = DEFAULT_LAYOUT[id]["pos"]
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
	# Se escribe aparte y se cambia el nombre al final: un cierre a mitad no estropea lo guardado.
	var tmp := SAVE_PATH + ".tmp"
	if cfg.save(tmp) != OK:
		push_warning("No se ha podido guardar")
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".bak")
	DirAccess.rename_absolute(tmp, SAVE_PATH)
