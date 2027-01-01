extends Node
## Sonidos PROVISIONALES generados por código. Los de los fusiles y las voces de los zombis son grabaciones reales
## de dominio público (assets/sounds, tools/gen_rifle_sounds.py y tools/gen_zombie_sounds.py).
## Se crean una sola vez al arrancar y se reproducen con una reserva fija de voces,
## así no se crea ni destruye nada durante el combate.

const RATE := 22050
const VOICES := 14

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
	_make("dodge", 0.2, 700, 220, 0.93, 11.0, 0.4)          # esquiva lateral: golpe de aire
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
	_make("sever_flesh", 0.24, 340, 70, 0.85, 13.0, 0.8)     # desmembramiento: carne
	_make("sever_metal", 0.28, 1500, 240, 0.6, 11.0, 0.65)   # desmembramiento: metal
	_make("door_open", 0.22, 320, 210, 0.55, 11.0, 0.45)     # granja: puerta de madera
	_make("door_close", 0.16, 150, 70, 0.6, 18.0, 0.6)
	_make("glass", 0.35, 4200, 2600, 0.7, 11.0, 0.6)         # granja: cristal roto
	_make("limb_thud", 0.1, 170, 70, 0.6, 26.0, 0.45)        # una pieza cae al suelo
	_make("creature_death", 0.45, 260, 70, 0.6, 6.5, 0.7)
	_make("mana", 0.1, 1050, 1700, 0.02, 20.0, 0.3)          # partícula de Maná recogida
	_make("mana_break", 0.35, 2600, 500, 0.6, 9.0, 0.6)      # contenedor de Maná roto
	# Arsenal oficial
	_make("rail_chain", 0.18, 3200, 900, 0.5, 14.0, 0.5)     # salto del rayo a otro enemigo
	_make("katana", 0.16, 900, 2600, 0.7, 16.0, 0.55)       # tajo de la katana
	_make("ninja_throw", 0.14, 1400, 3200, 0.8, 18.0, 0.45)  # Ninja: lanza shurikens
	_make("ninja_dash", 0.22, 300, 1200, 0.9, 10.0, 0.5)     # Ninja: desplazamiento sombrío
	_make("ninja_parry", 0.18, 3200, 2600, 0.15, 14.0, 0.5)  # Ninja: desvía un disparo
	_make("ninja_slash", 0.12, 1200, 3400, 0.7, 20.0, 0.55)  # Ninja: tajo
	_make("ninja_cry", 0.4, 220, 520, 0.5, 4.0, 0.5)         # Ninja: aviso del salto y último ataque
	_make("samurai_roar", 1.1, 70, 150, 0.7, 2.2, 0.75)      # Samurái: rugido (entrada, fases)
	_make("samurai_slash", 0.3, 500, 2400, 0.85, 9.0, 0.7)   # Samurái: tajo pesado de la katana gigante
	_make("samurai_vanish", 0.5, 900, 120, 0.6, 5.0, 0.55)   # Samurái: desaparece / reaparece
	_make("samurai_fire", 1.0, 90, 260, 0.95, 2.5, 0.7)      # Samurái: llamas de la espada ardiente
	_make("samurai_clang", 0.35, 2600, 1900, 0.2, 8.0, 0.6)  # Samurái: desvía con la katana
	_make("samurai_tick", 0.12, 1800, 2600, 0.3, 22.0, 0.5)  # Samurái: aviso corto antes de cada corte
	_make("samurai_crow", 0.45, 900, 600, 0.55, 6.0, 0.45)   # el cuervo grazna
	_make("guard_roar", 1.2, 110, 60, 0.75, 1.9, 0.85)       # Guardián: rugido (entrada, fases, embestida)
	_make("guard_hiss", 0.55, 3800, 2600, 0.97, 3.0, 0.45)   # Guardián: siseo antes de atacar
	_make("guard_swipe", 0.35, 260, 700, 0.85, 8.0, 0.75)    # Guardián: zarpazo
	_make("guard_gurgle", 0.6, 90, 210, 0.6, 2.4, 0.6)       # Guardián: carga el veneno
	_make("guard_spit", 0.16, 520, 180, 0.7, 16.0, 0.5)      # Guardián: escupe una bola
	_make("guard_splash", 0.35, 300, 90, 0.95, 9.0, 0.6)     # Guardián: la bola revienta
	_make("guard_tail", 0.5, 180, 520, 0.9, 4.0, 0.75)       # Guardián: barrido de cola
	_make("guard_dash", 0.6, 80, 240, 0.8, 3.5, 0.85)        # Guardián: embestida
	_make("guard_bite", 0.25, 900, 260, 0.75, 9.0, 0.7)      # Guardián: el brazo sale disparado
	_make("guard_erupt", 0.5, 70, 420, 0.92, 6.0, 0.7)       # Guardián: columna de veneno o mina que revienta
	_make("guard_mine", 0.5, 900, 1900, 0.2, 2.0, 0.55)      # Guardián: mina encendida (hay que apartarse)
	_make("guard_crack", 0.6, 240, 60, 0.88, 4.5, 0.7)       # Guardián: el suelo se abre
	_make("guard_flood", 1.4, 60, 140, 0.94, 1.4, 0.7)       # Guardián: corriente de veneno, desagües
	_make("guard_ring", 1.0, 260, 720, 0.35, 1.5, 0.55)      # Guardián: el anillo se levanta
	_make("guard_wave", 1.5, 45, 210, 0.9, 1.1, 0.85)        # Guardián: la oleada se acerca
	_make("guard_bubble", 0.22, 220, 520, 0.35, 13.0, 0.45)  # Guardián: burbujeo
	_make("guard_scales", 0.7, 1500, 900, 0.98, 2.2, 0.4)    # Guardián: escamas rozando la piedra
	_make("ronin_draw", 0.45, 2600, 5200, 0.35, 5.5, 0.4)    # Ronin: desenvaina (aviso del corte instantáneo)
	_make("ronin_tick", 0.1, 2400, 3300, 0.1, 26.0, 0.5)     # Ronin: destello de aviso
	_make("ronin_flash", 0.3, 5200, 380, 0.8, 9.0, 0.7)      # Ronin: se mueve más rápido que la vista
	_make("ronin_cut", 0.4, 3400, 700, 0.75, 7.0, 0.8)       # Ronin: tajo
	_make("ronin_burst", 0.26, 260, 70, 0.8, 11.0, 0.65)     # Ronin: el corte rojo explota
	_make("ronin_blades", 0.5, 160, 1300, 0.7, 5.5, 0.75)    # Ronin: cuchillas que salen del suelo
	_make("ronin_circle", 0.9, 320, 1050, 0.1, 1.6, 0.4)     # Ronin: círculo de ejecución
	_make("ronin_ghost", 0.6, 1500, 420, 0.7, 4.5, 0.45)     # Ronin: aparecen los espectros
	_make("ronin_river", 1.3, 70, 130, 0.92, 1.7, 0.8)       # Ronin: el río de sangre se mueve
	_make("ronin_charge", 1.5, 110, 900, 0.18, 0.5, 0.55)    # Ronin: carga el Juicio carmesí
	_make("ronin_judgement", 1.2, 150, 24, 0.82, 2.4, 1.0)   # Ronin: el Juicio carmesí cae
	_make("ronin_bell", 1.8, 196, 194, 0.03, 1.7, 0.6)       # Ronin: campanada de entrada y de fase
	_make("brazal", 0.09, 1300, 600, 0.75, 26.0, 0.45)       # Brazales Serpiente: mordisco
	_make("brazal_life", 0.14, 700, 1300, 0.1, 14.0, 0.25)   # Brazales Serpiente: vida robada
	_make("tajo_infernal", 0.5, 300, 900, 0.8, 5.0, 0.7)     # Katana: Tajo infernal (media luna de fuego)
	_make("katana_fire", 0.3, 200, 90, 0.85, 7.0, 0.4)      # rastro de fuego
	_make("missile", 0.4, 160, 520, 0.7, 4.0, 0.75)          # salida del misil
	_make("big_boom", 0.9, 90, 25, 0.85, 3.2, 1.0)           # explosión del misil
	_make("grand_servo", 1.1, 60, 210, 0.3, 1.6, 0.6)        # Grandullón: servomotores al levantarse
	_make("grand_jet", 0.9, 130, 70, 0.95, 2.2, 0.8)         # Grandullón: propulsores
	_make("grand_roar", 1.8, 210, 42, 0.5, 1.0, 1.0)         # Grandullón: rugido de máquina de guerra
	_make("titan_wake", 1.0, 40, 420, 0.3, 0.9, 0.95)        # Minigun: arranque mecánico enorme
	_make("minigun_p", 0.05, 600, 260, 0.65, 50.0, 0.45)     # cada disparo de tu minigun
	_make("cola_shot", 0.09, 420, 900, 0.3, 22.0, 0.45)      # bola de refresco
	_make("cola_fizz", 0.35, 3000, 5000, 0.95, 6.0, 0.35)    # burbujeo
	_make("cola_pop", 0.45, 240, 60, 0.9, 6.0, 0.95)         # el enemigo revienta
	_make("matadora", 0.3, 180, 50, 0.85, 9.0, 0.9)          # escopeta de 8 balas
	_make("cord_pull", 0.35, 300, 1200, 0.6, 5.0, 0.5)       # tirón de la cuerda de arranque
	_make("chainsaw_idle", 0.2, 95, 110, 0.55, 1.5, 0.35)    # motosierra en marcha
	_make("chainsaw_rev", 0.2, 180, 420, 0.6, 2.0, 0.55)     # motosierra acelerando
	_make("flame", 0.8, 120, 60, 0.95, 2.6, 0.85)            # llamarada
	_make("blade", 0.1, 1800, 3400, 0.6, 26.0, 0.45)         # hoja gemela
	_make("blade_launch", 0.25, 700, 2400, 0.5, 9.0, 0.55)   # salen las púas
	_make("blade_return", 0.3, 2200, 700, 0.5, 7.0, 0.5)     # vuelven las púas
	_make("bomba_activa", 0.35, 700, 1500, 0.08, 3.0, 0.6)   # infectado explosivo: se activa el detonador
	_make("bomba_pitido", 0.09, 2050, 2050, 0.0, 9.0, 0.55)  # y cada pitido de la cuenta
	_make("casing", 0.09, 5200, 4300, 0.05, 45.0, 0.3)       # casquillo contra el suelo
	_make("rifle_selector", 0.05, 2600, 1500, 0.45, 70.0, 0.5)   # M16: cambio de modo de tiro
	for f in ["ak47_shot", "m16_shot", "ak47_shot_sil", "m16_shot_sil", "rifle_mag_out", "rifle_mag_in", "rifle_bolt",
			"pistola_shot", "pistola_mag_out", "pistola_mag_in", "pistola_slide", "escopeta_shot", "escopeta_pump", "escopeta_shell",
			"usc_shot", "mp7_shot", "vector_shot", "vector_shot_sil", "vector_mag_out", "vector_mag_in", "vector_bolt", "hk416_shot", "scar_shot", "ksg_shot", "kral_shot", "m4_shot",
			"recortada_shot", "echelon_shot", "staccato_shot", "usc_shot_sil", "mp7_shot_sil", "hk416_shot_sil", "scar_shot_sil",
			"echelon_shot_sil", "staccato_shot_sil", "subfusil_mag_out", "subfusil_mag_in", "subfusil_bolt", "batalla_mag_out", "batalla_mag_in",
			"batalla_bolt", "recortada_open", "recortada_shells", "recortada_close",
			"zombi_gemido1", "zombi_gemido2", "zombi_gemido3", "zombi_gemido4", "zombi_alerta1", "zombi_alerta2", "zombi_ataque1", "zombi_ataque2",
			"zombi_ataque3", "zombi_dolor1", "zombi_dolor2", "zombi_muerte1", "zombi_muerte2", "perro_ladrido", "perro_quejido", "perro_grunido", "perro_jadeo",
			"martillo1", "martillo2", "martillo3", "tablon_coloca", "tablon_quita", "tablon_golpe1", "tablon_golpe2", "tablon_golpe3", "tablon_roto1", "tablon_roto2",
			"civil_f_susto", "civil_f_dolor", "civil_f_muerte", "civil_m_susto", "civil_m_dolor", "civil_m_muerte",
			"patada_puerta1", "patada_puerta2", "puerta_rota", "trepar1", "trepar2", "caja_impacto", "botiquin", "botiquin_abre"]:
		_streams[f] = load("res://assets/sounds/%s.wav" % f)


## Se suma a todo lo que suena (los disparos de otros jugadores suenan según lo lejos que estén).
var offset_db := 0.0


func play(name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not enabled or not _streams.has(name) or offset_db < -34.0:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.volume_db = volume_db + offset_db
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
