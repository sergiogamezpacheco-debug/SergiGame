extends ZombieHuman
## Infectado explosivo: un obrero de cantera con cartuchos atados al pecho. No pega: al acercarse a alguien se activa el
## detonador, suena la alarma y a los pocos segundos estalla (ZombieBlast). Todos los números están en ZombieTypes.
##
## Si muere antes de activarse, no explota. Si ya estaba activado, la cuenta sigue aunque caiga.

signal armed
signal exploded(at: Vector3)

const LAMP := Vector3(0.024, 0.196, -0.225)      # el piloto de la caja, respecto al torso

static var _glow_tex: GradientTexture2D

var fuse := -1.0                  # segundos que quedan (-1 = sin activar)
var _lamp: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _beep := 0.0
var _blink := 0.0


func _init() -> void:
	super("explosivo")
	def = def.duplicate()         # al activarse cambia su velocidad, y solo la suya


func _make_body() -> void:
	super()
	if _glow_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 0.75, 0.6, 1), Color(1, 0.12, 0.04, 0.55), Color(1, 0.05, 0.02, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(0.5, 0.0)
		_glow_tex.width = 64
		_glow_tex.height = 64
	_lamp = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	_lamp.mesh = q
	var m := _unshaded(Color.WHITE)
	m.albedo_texture = _glow_tex
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	_lamp.material_override = m
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts["torso"].add_child(_lamp)
	_lamp.position = LAMP


static func _unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


func is_armed() -> bool:
	return fuse >= 0.0


## No tiene golpe: su ataque es estallar.
func _pick_attack(_dist: float, _dy: float) -> Dictionary:
	return {}


func _physics_process(delta: float) -> void:
	super(delta)
	if alive and not puppet and not is_armed() and _close_enough():
		arm()
	_signals(delta)
	if is_armed():
		fuse -= delta
		if fuse <= 0.0 and not puppet:
			_explode()
		fuse = maxf(fuse, 0.0) if puppet else fuse


## Con alguien a su alcance y a la vista, también por entre los tablones. Trepando o entrando por una ventana, no.
func _close_enough() -> bool:
	if target == null or not _sees or is_staggered() or state == State.CROSS and _phase in ["scale", "climb"]:
		return false
	var to := target.global_position - global_position
	return absf(to.y) < 1.7 and Vector2(to.x, to.z).length() <= ZombieTypes.BLAST_TRIGGER


func arm() -> void:
	if is_armed() or not alive:
		return
	fuse = ZombieTypes.BLAST_FUSE
	_beep = 0.0
	def["run"] = ZombieTypes.BLAST_ARMED_SPEED
	def["walk"] = ZombieTypes.BLAST_ARMED_SPEED
	if state == State.CROSS:
		_back_to_work()
	_voice("zombi_alerta", 2.0, true)
	Sfx.play("bomba_activa", 1.0, _volume(2.0))
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = ZombieTypes.BLAST_RADIUS - 0.09
	t.outer_radius = ZombieTypes.BLAST_RADIUS
	t.rings = 40
	t.ring_segments = 3
	_ring.mesh = t
	_ring_mat = _unshaded(Color(1.0, 0.12, 0.05, 0.7))
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.position.y = 0.06
	_ring.scale.y = 0.15
	armed.emit()


## Piloto y pitidos: lentos mientras busca y cada vez más seguidos al final.
func _signals(delta: float) -> void:
	var every := 1.3
	if is_armed():
		every = lerpf(0.09, 0.42, clampf(fuse / ZombieTypes.BLAST_FUSE, 0.0, 1.0))
	elif not alive:
		_lamp.visible = false
		return
	_beep -= delta
	_blink -= delta
	if _beep <= 0.0:
		_beep = every
		_blink = minf(every * 0.5, 0.2)
		if is_armed():
			Sfx.play("bomba_pitido", 1.0 + 0.35 * (1.0 - fuse / ZombieTypes.BLAST_FUSE), _volume(3.0))
	_lamp.visible = _blink > 0.0
	_lamp.scale = Vector3.ONE * (2.6 if is_armed() else 1.0)
	if _ring:
		_ring_mat.albedo_color.a = 0.85 if _blink > 0.0 else 0.35


func _explode() -> void:
	fuse = -1.0
	var at := global_position + Vector3(0, 0.3 if crawling or not alive else 1.0, 0)
	if alive:
		die()
	exploded.emit(at)
	ZombieBlast.explode(self, at)
	vanish(at)


## Lo que se ve en el sitio donde estaba. En una marioneta es lo único que pasa: el daño lo reparte el anfitrión.
func vanish(at: Vector3) -> void:
	fuse = -1.0
	if _ring:
		_ring.queue_free()
		_ring = null
	# Del cuerpo no queda más que lo que haya saltado.
	visual.visible = false
	if GoreBodies.instance:
		for i in 9:
			var a := TAU * i / 9.0
			GoreBodies.instance.chunk("flesh", at, Vector3(cos(a), randf_range(0.5, 1.4), sin(a)) * randf_range(3.0, 6.5), randf_range(0.06, 0.14), Color(0.33, 0.03, 0.03))
	get_tree().create_timer(0.1, false).timeout.connect(queue_free)


func _on_death() -> void:
	super()
	if is_armed() and not puppet and randf() < ZombieTypes.BLAST_DEATH_CANCELS:
		fuse = -1.0
		if _ring:
			_ring.queue_free()
			_ring = null


func voice_pitch() -> float:
	return 1.12


## Activado: se agarra el pecho, tiembla y avanza a tirones, con la cabeza hacia atrás.
func _pose_walk() -> void:
	super()
	if not is_armed():
		# Encorvado sobre la carga, con un brazo cruzado delante.
		_pose["torso"].x -= 0.12
		_pose["arm_l"] = Vector3(0.75, 0, -0.35)
		_pose["forearm_l"] = Vector3(1.55, 0, 0)
		return
	var w := sin(anim_time * 34.0) * 0.09
	_rate = 22.0
	_arms(Vector3(0.95 + w, 0, -0.42), Vector3(0.95 - w, 0, 0.42), 1.75, 1.75)
	_pose["torso"] = Vector3(0.10 + w * 0.6, w, 0)
	_pose["head"] = Vector3(0.42 + w, w * 1.5, float(_style["tilt"]))
