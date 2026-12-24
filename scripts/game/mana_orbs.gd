class_name ManaOrbs
extends Node3D
## Partículas de Maná: saltan de donde estaban y vuelan en curva hasta el jugador, sin tener que
## acercarse. Verde, azul y rojo valen lo mismo. El Maná se suma al llegar cada una.
##
## Rendimiento (móvil): una reserva fija en un solo MultiMesh (una llamada de dibujo), sin física ni
## rayos, y sin coste cuando no hay ninguna en vuelo. El Maná nunca se pierde: si una recompensa es
## grande, cada partícula vale más; si la reserva está llena, su valor se suma a las que ya vuelan;
## y al salir del nivel o cerrar la aplicación se cobra lo que quede en el aire.

const COLORS := [Color(0.25, 1.0, 0.35), Color(0.25, 0.6, 1.0), Color(1.0, 0.22, 0.2)]
const MAX_ORBS := [70, 110, 160]     # a la vez, según "Efectos visuales" (Bajos, Medios, Altos)
const MAX_BURST := [10, 16, 24]      # por enemigo u objeto
const BOSS_BURST := 2.5              # los jefes sueltan más
const POP_TIME := 0.32               # salto inicial
const FLY_SPEED := 45.0              # m/s de referencia para la duración del vuelo
const FLY_MIN := 0.3
const FLY_MAX := 0.8
const SOUND_GAP := 0.055             # segundos entre sonidos: muchas a la vez no saturan las voces
const FLOATS := 16                   # números por partícula en el búfer: matriz (12) y color (4)

var colors := COLORS
## Tope de partículas a la vez, en parte de MAX_ORBS.
var pool_share := 1.0

## Color de la última recogida (lo usa el contador).
static var last_color: Color = COLORS[0]

var player: Player
## Partículas en vuelo: ocupan 0..count-1 en las listas.
var count := 0
var _mm: MultiMesh
var _buffer := PackedFloat32Array()
var _from := PackedVector3Array()    # origen y, al empezar a volar, punto de salida
var _bend := PackedVector3Array()    # velocidad del salto y, al volar, desvío de la curva
var _pos := PackedVector3Array()
var _age := PackedFloat32Array()     # negativa = todavía saltando
var _time := PackedFloat32Array()    # duración del vuelo
var _size := PackedFloat32Array()
var _value := PackedInt32Array()
var _color := PackedInt32Array()
var _next_color := 0
var _since_sound := 1.0
var _combo := 0


func _ready() -> void:
	var most: int = MAX_ORBS[2]
	for list in [_from, _bend, _pos, _age, _time, _size, _value, _color]:
		list.resize(most)
	_buffer.resize(most * FLOATS)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _crystal()
	_mm.instance_count = most
	_mm.visible_instance_count = 0
	# Las partículas cruzan todo el nivel: sin esto habría que recalcular la caja cada fotograma.
	_mm.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	set_process(false)


## Cristal facetado de 8 caras, con unas más claras que otras para que se lea el volumen sin luz.
func _crystal() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := [Vector3(0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(-0.5, 0, 0), Vector3(0, 0, -0.5)]
	for i in 4:
		for tip: float in [0.8, -0.8]:
			var shade := (1.0 if tip > 0.0 else 0.6) * (1.0 if i % 2 == 0 else 0.8)
			st.set_color(Color(shade, shade, shade))
			for v: Vector3 in [ring[i], ring[(i + 1) % 4], Vector3(0, tip, 0)]:
				st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()


func _most() -> int:
	return int(MAX_ORBS[_level()] * pool_share)


func _level() -> int:
	return clampi(int(Settings.get_value("effects_level")), 0, 2)


## Suelta `amount` de Maná desde un punto. big = jefe: más partículas.
func burst(at: Vector3, amount: int, big := false) -> void:
	if amount <= 0:
		return
	var lv := _level()
	var want := mini(amount, roundi(MAX_BURST[lv] * (BOSS_BURST if big else 1.0)))
	var n := mini(want, _most() - count)
	if n <= 0:
		# Reserva llena: se reparte entre las que ya están en el aire.
		for i in count:
			_value[i] += amount / count + (1 if i < amount % count else 0)
		return
	for k in n:
		var i := count
		count += 1
		var value := amount / n + (1 if k < amount % n else 0)
		var a := randf() * TAU
		_from[i] = at
		_pos[i] = at
		_bend[i] = Vector3(cos(a) * randf_range(1.5, 4.5), randf_range(3.0, 6.5), sin(a) * randf_range(1.5, 4.5))
		_age[i] = -POP_TIME - randf() * 0.12 - k * 0.008
		_value[i] = value
		_size[i] = 0.2 * clampf(1.0 + 0.12 * (value - 1), 1.0, 2.2)
		_color[i] = _next_color
		_next_color = (_next_color + 1) % colors.size()
	set_process(true)


func _process(delta: float) -> void:
	_since_sound += delta
	if _since_sound > 0.4:
		_combo = 0
	var target := _target()
	var got := 0
	var i := 0
	while i < count:
		var age := _age[i] + delta
		var size := _size[i]
		if age < 0.0:
			# Salto inicial: sale despedida y frena.
			_bend[i] *= maxf(1.0 - 4.0 * delta, 0.0)
			_pos[i] += _bend[i] * delta
			size *= minf(1.0, (age + POP_TIME + 0.32) * 5.0)
		else:
			if _age[i] < 0.0:
				_start_flight(i, target)
			var t := age / _time[i]
			if t >= 1.0:
				got += _value[i]
				_landed(i)
				_remove(i)
				continue
			# Curva hacia el jugador allí donde esté: aunque corra o se teletransporte, llega.
			t *= t
			var from := _from[i]
			_pos[i] = from.lerp(target, t) + _bend[i] * (4.0 * t * (1.0 - t))
			size *= 1.0 - 0.6 * t   # se encoge al llegar para no tapar la vista
		_age[i] = age
		_write(i, size)
		i += 1
	if got > 0:
		_collect(got)
	_mm.visible_instance_count = count
	if count > 0:
		_mm.buffer = _buffer
	else:
		set_process(false)


## A la altura del pecho, un poco por delante: se ven entrar sin cruzar la mira.
func _target() -> Vector3:
	var b := player.camera.global_transform
	return b.origin - Vector3(0, 0.55, 0) - b.basis.z * 0.35


func _start_flight(i: int, target: Vector3) -> void:
	var to := target - _pos[i]
	var dist := to.length()
	_from[i] = _pos[i]
	_time[i] = clampf(dist / FLY_SPEED, FLY_MIN, FLY_MAX) * randf_range(0.9, 1.15)
	var side := to.cross(Vector3.UP).normalized() * randf_range(-1.0, 1.0) + Vector3.UP * randf_range(0.2, 0.8)
	_bend[i] = side * clampf(dist * 0.22, 0.4, 5.0)


func _remove(i: int) -> void:
	count -= 1
	if i == count:
		return
	for list in [_from, _bend, _pos, _age, _time, _size, _value, _color]:
		list[i] = list[count]


## Matriz (girando sobre su eje) y color de una partícula, en el orden del búfer del MultiMesh.
func _write(i: int, size: float) -> void:
	var o := i * FLOATS
	var p := _pos[i]
	var a := _age[i] * 9.0 + i
	var c := cos(a) * size
	var s := sin(a) * size
	var col: Color = colors[_color[i]]
	_buffer[o] = c
	_buffer[o + 1] = 0.0
	_buffer[o + 2] = s
	_buffer[o + 3] = p.x
	_buffer[o + 4] = 0.0
	_buffer[o + 5] = size
	_buffer[o + 6] = 0.0
	_buffer[o + 7] = p.y
	_buffer[o + 8] = -s
	_buffer[o + 9] = 0.0
	_buffer[o + 10] = c
	_buffer[o + 11] = p.z
	_buffer[o + 12] = col.r
	_buffer[o + 13] = col.g
	_buffer[o + 14] = col.b
	_buffer[o + 15] = 1.0


func _landed(i: int) -> void:
	last_color = colors[_color[i]]


## A dónde va lo que llega.
func _deposit(amount: int) -> void:
	Progression.add_mana(amount)


func _collect(amount: int) -> void:
	_deposit(amount)
	if _since_sound >= SOUND_GAP:
		# Cada recogida seguida suena un poco más aguda.
		Sfx.play("mana", 1.0 + 0.05 * mini(_combo, 12), -4.0)
		_combo += 1
		_since_sound = 0.0


## Maná que todavía está en el aire.
func pending() -> int:
	var total := 0
	for i in count:
		total += _value[i]
	return total


## Cobra al momento todo lo que está en el aire (al salir del nivel o de la aplicación).
func collect_all() -> void:
	var total := pending()
	count = 0
	if _mm:
		_mm.visible_instance_count = 0
	set_process(false)
	_deposit(total)


func _exit_tree() -> void:
	if count > 0:
		collect_all()
		Settings.save_settings()


func _notification(what: int) -> void:
	if count > 0 and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		collect_all()
		Settings.save_settings()
