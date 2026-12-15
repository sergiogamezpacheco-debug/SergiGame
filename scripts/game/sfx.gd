extends Node
## Sonidos PROVISIONALES generados por código (sin archivos externos).
## Se crean una sola vez al arrancar y se reproducen con una reserva fija de voces,
## así no se crea ni destruye nada durante el combate.

const RATE := 22050
const VOICES := 12

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var enabled := true


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	# nombre: [duración s, frecuencia inicial, frecuencia final, ruido 0..1, caída, volumen]
	_make("shot_light", 0.09, 900, 300, 0.35, 30.0, 0.5)
	_make("shot_heavy", 0.22, 220, 60, 0.75, 14.0, 0.8)
	_make("shot_auto", 0.06, 700, 350, 0.45, 40.0, 0.4)
	_make("shot_charge", 0.35, 1600, 200, 0.2, 8.0, 0.7)
	_make("charge_loop", 0.12, 300, 600, 0.05, 2.0, 0.25)
	_make("hit", 0.05, 1400, 1000, 0.1, 50.0, 0.35)
	_make("crit", 0.12, 2200, 2600, 0.05, 20.0, 0.45)
	_make("kill", 0.30, 500, 80, 0.6, 9.0, 0.7)
	_make("hurt", 0.18, 180, 90, 0.5, 12.0, 0.7)
	_make("explosion", 0.45, 120, 30, 0.9, 6.0, 0.9)
	_make("enemy_shot", 0.15, 500, 900, 0.2, 14.0, 0.4)
	_make("warn", 0.20, 1000, 1000, 0.0, 6.0, 0.3)
	_make("overheat", 0.30, 400, 150, 0.7, 8.0, 0.5)


func play(name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not enabled or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.volume_db = volume_db
	p.play()


func _make(name: String, dur: float, f0: float, f1: float, noise: float, decay: float, vol: float) -> void:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		var f := lerpf(f0, f1, k)
		phase += TAU * f / RATE
		var tone := sin(phase) * 0.6 + signf(sin(phase * 0.5)) * 0.2
		var v := lerpf(tone, rng.randf_range(-1.0, 1.0), noise)
		var env := exp(-t * decay) * minf(1.0, float(i) / 40.0)
		var s := int(clampf(v * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	_streams[name] = st
