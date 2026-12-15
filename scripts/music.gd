extends Node
## Música de ambiente PROVISIONAL, generada por código (sin archivos externos): un zumbido
## grave de fundición con pulsos lentos. Suena en el bus "Music", así que el volumen de
## música de Configuración la controla. Se genera una vez en segundo plano y se repite en bucle.

const RATE := 22050
const LOOP_SECONDS := 8.0

var player: AudioStreamPlayer
var _task := -1
var _data: PackedByteArray


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	player.volume_db = -8.0
	add_child(player)
	if DisplayServer.get_name() == "headless":
		return  # las pruebas automáticas no necesitan música
	_task = WorkerThreadPool.add_task(_generate)


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = RATE
		s.data = _data
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = _data.size() / 2
		player.stream = s
		player.play()
		set_process(false)


## Todas las frecuencias completan ciclos enteros en 8 s, así el bucle no tiene saltos.
func _generate() -> void:
	var n := int(RATE * LOOP_SECONDS)
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	var noise := 0.0
	for i in n:
		var t := float(i) / RATE
		var pulse := 0.55 + 0.45 * sin(TAU * t / 4.0)          # respiración lenta (4 s)
		var beat := pow(maxf(0.0, sin(TAU * t / 2.0)), 24.0)   # golpe sordo cada 2 s
		var v := 0.0
		v += sin(TAU * 41.0 * t) * 0.32 * pulse
		v += sin(TAU * 61.5 * t) * 0.16 * pulse
		v += sin(TAU * 82.0 * t + sin(TAU * 0.25 * t) * 2.0) * 0.09
		v += sin(TAU * 30.0 * t) * beat * 0.5
		noise = noise * 0.985 + rng.randf_range(-1.0, 1.0) * 0.015   # rumor de horno filtrado
		v += noise * 0.9
		buf.encode_s16(i * 2, int(clampf(v * 0.7, -1.0, 1.0) * 32000.0))
	_data = buf
