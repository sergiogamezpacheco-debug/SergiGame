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
		p.bus = "SFX"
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
	_make("armor", 0.07, 2600, 1800, 0.15, 45.0, 0.3)       # impacto que rebota en blindaje
	# Enemigos del infierno tecnológico (provisionales, generados por código).
	_make("mech_shot", 0.10, 650, 250, 0.45, 26.0, 0.45)    # ráfaga del Condenado
	_make("mech_alert", 0.25, 220, 330, 0.35, 8.0, 0.4)     # Condenado: te ha visto
	_make("growl", 0.35, 90, 60, 0.75, 5.0, 0.55)           # Desgarrador: va a embestir
	_make("claw", 0.08, 1800, 600, 0.7, 35.0, 0.45)         # Desgarrador: zarpazo
	# Arsenal ampliado (provisionales).
	_make("reload", 0.16, 900, 1300, 0.35, 14.0, 0.35)      # recarga (chasquido metálico)
	_make("empty", 0.04, 2400, 2000, 0.2, 60.0, 0.3)        # gatillo sin munición
	_make("revolver", 0.25, 420, 70, 0.6, 11.0, 0.85)       # Revólver infernal: estampido
	_make("shotgun2", 0.32, 160, 40, 0.85, 8.0, 0.95)       # Escopeta abismal: doble trueno
	_make("nail", 0.05, 1500, 900, 0.3, 55.0, 0.35)         # Clavadora: clac
	_make("rail_charge", 0.12, 500, 1400, 0.05, 3.0, 0.3)   # Rifle de ruptura: carga
	_make("rail", 0.4, 2600, 300, 0.25, 7.0, 0.85)          # Rifle de ruptura: rayo
	_make("volt_shot", 0.7, 3200, 60, 0.55, 5.0, 1.0)       # Cañón voltaico: descarga
	_make("volt_ready", 0.18, 900, 1800, 0.1, 10.0, 0.35)   # Cañón voltaico: cargado
	_make("rocket", 0.3, 260, 120, 0.7, 7.0, 0.7)           # Lanzador infernal: salida del cohete
	_make("plasma", 0.08, 1100, 600, 0.05, 30.0, 0.4)       # Cañón de plasma
	_make("sword", 0.14, 2200, 500, 0.85, 22.0, 0.5)        # Espada: tajo
	_make("punch", 0.12, 140, 60, 0.6, 18.0, 0.9)           # Puño: golpe seco
	_make("saw", 0.09, 180, 240, 0.55, 2.0, 0.45)           # Sierra: motor (se repite)
	_make("block", 0.1, 700, 500, 0.4, 25.0, 0.5)           # Guantelete: bloqueo
	_make("parry", 0.35, 1800, 3200, 0.1, 6.0, 0.8)         # Guantelete: parada perfecta
	_make("fireball", 0.30, 160, 380, 0.85, 7.0, 0.55)      # Calavera: bola de fuego
	_make("skull_cackle", 0.30, 700, 1200, 0.3, 9.0, 0.3)   # Calavera: carga
	_make("heavy_shot", 0.28, 140, 45, 0.8, 9.0, 0.8)       # Verdugo: proyectil pesado
	_make("slam_warn", 0.60, 80, 160, 0.5, 2.5, 0.6)        # Verdugo: va a golpear el suelo
	_make("sniper_charge", 0.30, 1200, 2400, 0.05, 3.0, 0.3)# Ejecutor: apuntando
	_make("sniper_shot", 0.35, 2600, 120, 0.55, 10.0, 0.9)  # Ejecutor: disparo
	_make("mech_death", 0.55, 300, 40, 0.7, 5.5, 0.7)
	_make("beast_screech", 0.4, 1500, 420, 0.55, 5.5, 0.6)   # Loupoli: chillido antes de saltar
	_make("bone_rattle", 0.28, 2400, 1700, 0.85, 14.0, 0.5)  # Depredador óseo: huesos y púas
	_make("bone_spit", 0.12, 1800, 700, 0.5, 25.0, 0.5)      # púa disparada
	_make("minigun_spin", 0.9, 180, 950, 0.25, 1.2, 0.45)    # Juggernaut: la minigun arranca
	_make("minigun", 0.06, 520, 220, 0.7, 45.0, 0.45)        # cada disparo de la minigun
	_make("jugg_roar", 1.1, 95, 55, 0.45, 1.8, 0.95)         # Juggernaut: rugido del último asalto
	_make("stomp", 0.5, 70, 35, 0.6, 5.0, 1.0)               # pisotón
	_make("creature_death", 0.45, 260, 70, 0.6, 6.5, 0.7)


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
