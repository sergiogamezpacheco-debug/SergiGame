class_name EsquirlaModel
extends Node3D
## Modelo low-poly de Esquirla (protagonista), hecho con piezas rígidas articuladas para
## poder animarlo sin esqueleto: caderas → torso → cabeza / brazos, caderas → piernas.
## Poses: idle, run, jump, fall, slide, wallrun. Mide ~1,8 m.
## En el mapa se exhibe en un pedestal (showcase = true) recorriendo todas las poses.

const POSES := ["idle", "run", "jump", "fall", "slide", "wallrun"]

var showcase := false
var pose := "idle"
var heat := 0.0  # 0..1: aletas y placas en ámbar (impulsos)

var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var fore_l: Node3D
var fore_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var fins: Node3D
var _heat_mat: StandardMaterial3D
var _t := 0.0
var _showcase_t := 0.0


func _ready() -> void:
	var body := Art.plate(Color(0.17, 0.19, 0.22), 0.5, 0.5)
	var armor := Art.plate(Color(0.24, 0.26, 0.3), 0.55, 0.45)
	var dark := Art.plate(Color(0.09, 0.1, 0.12), 0.3, 0.7)
	_heat_mat = Art.heatable(Color(0.35, 0.22, 0.12), Art.FURNACE)
	var visor := Art.glow(Art.EMERGENCY, 1.2)

	hips = _pivot(self, Vector3(0, 0.95, 0))
	Art.box(hips, Vector3(0.34, 0.16, 0.22), Vector3.ZERO, dark)
	torso = _pivot(hips, Vector3(0, 0.08, 0))
	Art.box(torso, Vector3(0.3, 0.32, 0.2), Vector3(0, 0.18, 0), body)          # cintura estrecha
	Art.box(torso, Vector3(0.52, 0.26, 0.28), Vector3(0, 0.44, 0), armor)       # pecho ancho
	Art.box(torso, Vector3(0.08, 0.18, 0.02), Vector3(0, 0.42, -0.15), _heat_mat)  # núcleo
	# Hombreras angulosas.
	Art.box(torso, Vector3(0.2, 0.08, 0.3), Vector3(-0.32, 0.58, 0), armor, Vector3(0, 0, 0.35))
	Art.box(torso, Vector3(0.2, 0.08, 0.3), Vector3(0.32, 0.58, 0), armor, Vector3(0, 0, -0.35))
	Art.box(torso, Vector3(0.06, 0.06, 0.2), Vector3(-0.42, 0.55, 0), _heat_mat)
	# Aletas de refrigeración en abanico (espalda).
	fins = _pivot(torso, Vector3(0, 0.5, 0.16))
	for i in 5:
		var a := (i - 2) * 0.32
		Art.box(fins, Vector3(0.04, 0.34, 0.05), Vector3(sin(a) * 0.14, 0.1 + cos(a) * 0.1, 0.06), armor, Vector3(0.5, 0, -a))
		Art.box(fins, Vector3(0.045, 0.08, 0.055), Vector3(sin(a) * 0.24, 0.1 + cos(a) * 0.26, 0.12), _heat_mat, Vector3(0.5, 0, -a))
	# Cabeza: casco sin cara con una sola ranura cian.
	head = _pivot(torso, Vector3(0, 0.62, 0))
	Art.box(head, Vector3(0.22, 0.26, 0.26), Vector3(0, 0.13, 0), armor)
	Art.box(head, Vector3(0.2, 0.035, 0.02), Vector3(0, 0.16, -0.135), visor)
	Art.box(head, Vector3(0.24, 0.05, 0.3), Vector3(0, 0.27, 0.01), dark)
	# Brazos.
	arm_l = _limb(torso, Vector3(-0.33, 0.5, 0), 0.3, body, armor)
	arm_r = _limb(torso, Vector3(0.33, 0.5, 0), 0.3, body, armor)
	fore_l = _limb(arm_l, Vector3(0, -0.3, 0), 0.28, body, armor, true)
	fore_r = _limb(arm_r, Vector3(0, -0.3, 0), 0.28, body, armor, true)
	# Piernas con placa de espinilla y espolón en el talón.
	leg_l = _limb(hips, Vector3(-0.12, -0.05, 0), 0.42, body, armor)
	leg_r = _limb(hips, Vector3(0.12, -0.05, 0), 0.42, body, armor)
	shin_l = _limb(leg_l, Vector3(0, -0.42, 0), 0.42, body, armor)
	shin_r = _limb(leg_r, Vector3(0, -0.42, 0), 0.42, body, armor)
	for shin in [shin_l, shin_r]:
		Art.box(shin, Vector3(0.12, 0.26, 0.04), Vector3(0, -0.2, -0.08), _heat_mat)
		Art.box(shin, Vector3(0.14, 0.07, 0.3), Vector3(0, -0.44, -0.05), dark)         # pie
		Art.box(shin, Vector3(0.05, 0.05, 0.16), Vector3(0, -0.45, 0.16), _heat_mat, Vector3(-0.4, 0, 0))  # espolón
	set_pose("idle")


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	return p


func _limb(parent: Node3D, pos: Vector3, length: float, body: Material, armor: Material, gauntlet := false) -> Node3D:
	var p := _pivot(parent, pos)
	Art.box(p, Vector3(0.11, length, 0.11), Vector3(0, -length * 0.5, 0), body)
	var plate_size := Vector3(0.14, length * 0.55, 0.13) if not gauntlet else Vector3(0.15, length * 0.6, 0.15)
	Art.box(p, plate_size, Vector3(0, -length * 0.45, -0.01), armor)
	if gauntlet:
		Art.box(p, Vector3(0.1, 0.1, 0.12), Vector3(0, -length - 0.04, 0), armor)
	return p


## Coloca las articulaciones para una pose. `t` (0..1) anima los ciclos (correr).
func set_pose(p: String, t := 0.0) -> void:
	pose = p
	var s := sin(t * TAU)
	var r := Vector3.ZERO  # inclinación del cuerpo
	match p:
		"idle":
			_set_joints(0.0, 0.0, 0.1, 0.1, -0.15, -0.15, 0.0, 0.0, 0.05, 0.05)
		"run":
			r = Vector3(-0.25, 0, 0)
			_set_joints(s * 0.9, -s * 0.9, 0.1, 0.1, -0.9, -0.9, -s * 0.8, s * 0.8, maxf(s, 0.0) * 1.2 + 0.2, maxf(-s, 0.0) * 1.2 + 0.2)
		"jump":
			r = Vector3(-0.1, 0, 0)
			_set_joints(-2.4, -2.4, 0.5, 0.5, -0.4, -0.4, -1.1, 0.2, 1.6, 0.3)
		"fall":
			_set_joints(0.6, 0.6, 1.1, 1.1, -0.3, -0.3, -0.3, 0.2, 0.6, 0.4)
		"slide":
			r = Vector3(0.6, 0, 0)
			_set_joints(0.9, -1.2, 0.5, 0.2, -0.3, -1.2, -1.5, -0.2, 0.2, 1.9)
			hips.position.y = 0.45
		"wallrun":
			r = Vector3(-0.2, 0, -0.45)  # inclinada hacia la pared (a su izquierda)
			_set_joints(s * 0.7, -s * 0.7, 1.5, 0.15, -0.4, -1.0, -s * 0.7, s * 0.7, maxf(s, 0.0) + 0.3, maxf(-s, 0.0) + 0.3)
	if p != "slide":
		hips.position.y = 0.95
	torso.rotation = r
	fins.rotation.x = -0.6 if p in ["jump", "slide"] else 0.0  # aletas abiertas


func _set_joints(al: float, ar: float, al_out: float, ar_out: float, fl: float, fr: float, ll: float, lr: float, sl: float, sr: float) -> void:
	arm_l.rotation = Vector3(al, 0, -al_out)
	arm_r.rotation = Vector3(ar, 0, ar_out)
	fore_l.rotation = Vector3(fl, 0, 0)
	fore_r.rotation = Vector3(fr, 0, 0)
	leg_l.rotation = Vector3(ll, 0, 0)
	leg_r.rotation = Vector3(lr, 0, 0)
	shin_l.rotation = Vector3(sl, 0, 0)
	shin_r.rotation = Vector3(sr, 0, 0)


func _process(delta: float) -> void:
	_t += delta
	if showcase:
		_showcase_t += delta
		var i := int(_showcase_t / 2.0) % POSES.size()
		heat = 1.0 if POSES[i] in ["slide", "wallrun"] else 0.15
		set_pose(POSES[i], fmod(_t * 1.6, 1.0))
		rotation.y += delta * 0.3
	elif pose in ["run", "wallrun"]:
		set_pose(pose, fmod(_t * 1.6, 1.0))
	_heat_mat.emission_energy_multiplier = lerpf(_heat_mat.emission_energy_multiplier, heat * 2.5, minf(delta * 6.0, 1.0))
