extends Node
## Música de ambiente PROVISIONAL, generada por código (sin archivos externos): un zumbido
## grave de fundición con pulsos lentos. Suena en el bus "Music", así que el volumen de
## música de Configuración la controla. Se genera poco a poco en el hilo principal
## (un trozo por fotograma, sin hilos aparte) y luego se repite en bucle.

const RATE := 22050
const LOOP_SECONDS := 8.0

const CHUNK := 4000  # muestras por fotograma

var player: AudioStreamPlayer
var _buf := PackedByteArray()
var _i := 0
var _n := 0
var _noise := 0.0
var _loops := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	player.volume_db = -8.0
	add_child(player)
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return  # las pruebas automáticas no necesitan música
	_n = int(RATE * LOOP_SECONDS)
	_buf.resize(_n * 2)
	_rng.seed = 666


func _process(_delta: float) -> void:
	var end := mini(_i + CHUNK, _n)
	while _i < end:
		_buf.encode_s16(_i * 2, int(clampf(_sample(float(_i) / RATE) * 0.7, -1.0, 1.0) * 32000.0))
		_i += 1
	if _i >= _n:
		set_process(false)
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = RATE
		s.data = _buf
		# Sin loop_mode: en algunos Android (Samsung A53, Mali) el juego se cerraba justo
		# cuando el WAV llegaba al punto de repetición. Se vuelve a lanzar al terminar.
		s.loop_mode = AudioStreamWAV.LOOP_DISABLED
		player.stream = s
		player.finished.connect(_on_finished)
		player.play()
		print("[musica] lista")


func _on_finished() -> void:
	_loops += 1
	if _loops <= 3:
		print("[musica] vuelta ", _loops)
	player.play()


## Todas las frecuencias completan ciclos enteros en 8 s, así el bucle no tiene saltos.
func _sample(t: float) -> float:
	var pulse := 0.55 + 0.45 * sin(TAU * t / 4.0)          # respiración lenta (4 s)
	var beat := pow(maxf(0.0, sin(TAU * t / 2.0)), 24.0)   # golpe sordo cada 2 s
	var v := 0.0
	v += sin(TAU * 41.0 * t) * 0.32 * pulse
	v += sin(TAU * 61.5 * t) * 0.16 * pulse
	v += sin(TAU * 82.0 * t + sin(TAU * 0.25 * t) * 2.0) * 0.09
	v += sin(TAU * 30.0 * t) * beat * 0.5
	_noise = _noise * 0.985 + _rng.randf_range(-1.0, 1.0) * 0.015   # rumor de horno filtrado
	return v + _noise * 0.9
