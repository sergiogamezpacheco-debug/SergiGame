class_name HammerHands
extends Node3D
## Clavar un tablón, visto en primera persona: la mano izquierda lo sujeta y la derecha da seis martillazos, tres en cada
## clavo. Es hija de la cámara y mientras trabaja esconde los brazos normales. No bloquea nada: disparar, cambiar de
## arma, alejarse o recibir un golpe lo interrumpe.

signal finished(done: bool)
## Para las partidas en grupo: qué pasa ("empieza", "deja", "clavado") y dónde.
signal worked(what: String, b: Barricade, slot: int, plated: bool)

const BLOWS := 6
const LIFT := 0.4                  # segundos que tarda en llevar el tablón a su sitio
const REACH := 0.56                # distancia de la cámara a la que trabajan las manos
const HEAD := Vector3(-0.215, -0.012, -0.135)      # cara del martillo, vista desde la mano

static var _steel: StandardMaterial3D
static var _handle: StandardMaterial3D

var player: Player
var target: Barricade
var slot := -1
var time := 0.0
var blows := 0
var _right: Node3D
var _left: Node3D
var _drop := 1.0
var _plated := false               # este tablón lleva una chapa


func setup(p: Player) -> void:
	player = p
	visible = false
	set_process(false)
	p.weapons.fired.connect(func(_i: int) -> void: stop())
	p.weapons.weapon_changed.connect(func(_i: int) -> void: stop())
	p.damaged.connect(func(amount: float, _from: Vector3) -> void:
		if amount >= RefugeConfig.BREAK_OFF:
			stop())


func is_working() -> bool:
	return target != null


func start(b: Barricade) -> bool:
	var kit := FieldKit.of(player)
	var plated := kit != null and kit.plates > 0
	if is_working() or b.next_slot(plated) < 0 or b.is_busy():
		return false
	if _right == null:
		_build()
	target = b
	slot = b.next_slot(plated)
	_plated = plated
	time = 0.0
	blows = 0
	_drop = 1.0
	b.begin(slot, plated)
	worked.emit("empieza", b, slot, plated)
	visible = true
	player.arms.visible = false
	set_process(true)
	_pose()
	return true


## Lo deja a medias.
func stop() -> void:
	if target:
		target.cancel()
		worked.emit("deja", target, slot, _plated)
		_end(false)


func _end(done: bool) -> void:
	target = null
	visible = false
	player.arms.visible = true
	player.arms.swap_timer = FirstPersonArms.SWAP_TIME * 0.5      # el arma vuelve subiendo, no de golpe
	set_process(false)
	finished.emit(done)


func _process(delta: float) -> void:
	if not is_instance_valid(target) or player.health <= 0.0:
		stop()
		return
	var d := target.interact_point() - player.global_position
	if Vector2(d.x, d.z).length() > RefugeConfig.BOARD_RANGE + 0.7 or absf(d.y) > 2.6 or target.is_busy():
		stop()
		return
	time += delta
	target.carry(player.camera.global_transform, clampf(time / LIFT, 0.0, 1.0))
	var beat := (RefugeConfig.PLACE_TIME - LIFT) / BLOWS
	var struck := clampi(int((time - LIFT) / beat + 0.3), 0, BLOWS)
	if struck > blows:
		blows = struck
		_strike()
	_pose()
	if time >= RefugeConfig.PLACE_TIME:
		target.finish(slot)
		worked.emit("clavado", target, slot, _plated)
		if _plated:
			FieldKit.of(player).spend_plate()
		_end(true)


func _strike() -> void:
	Sfx.play("martillo%d" % (1 + randi() % 3), randf_range(0.94, 1.06), -3.0)
	target.nail(0.35)
	player.add_shake(0.05)
	if Fx.instance:
		Fx.instance.spark(target.nails(slot)[int(blows > BLOWS / 2)], Color(1.0, 0.75, 0.4), 0.35)


# ------------------------------------------------------------------ postura

## Punto a la distancia de las manos, en la línea de la vista hacia `world`.
func _aim(world: Vector3) -> Vector3:
	var p := player.camera.to_local(world)
	if p.z > -0.25:
		p.z = -0.25
	p = p.normalized() * REACH
	return Vector3(clampf(p.x, -0.42, 0.42), clampf(p.y, -0.26, 0.24), minf(p.z, -0.34))


func _pose() -> void:
	var nails := target.nails(slot)
	# El clavo de la derecha del jugador va primero; después cambia de lado.
	if player.camera.to_local(nails[0]).x < player.camera.to_local(nails[1]).x:
		nails.reverse()
	var beat := (RefugeConfig.PLACE_TIME - LIFT) / BLOWS
	var t := maxf(time - LIFT, 0.0) / beat
	var second := smoothstep(2.75, 3.15, t)
	var nail := _aim(nails[0]).lerp(_aim(nails[1]), second)
	# Dentro de cada golpe: levanta despacio, baja de golpe y rebota.
	var u := fposmod(t + 0.3, 1.0)
	var up := 1.0
	if u < 0.16:
		up = u / 0.16 * 0.3
	elif u < 0.72:
		up = lerpf(0.3, 1.0, smoothstep(0.16, 0.72, u))
	else:
		up = 1.0 - pow((u - 0.72) / 0.28, 2.0)
	var out := smoothstep(0.9, 0.0, time / LIFT)
	var turn := Basis.from_euler(Vector3(up * 1.05 - 0.02, 0.34, 0.0)) * Basis(Vector3.BACK, -PI * 0.5 + 0.12)
	_right.transform = Transform3D(turn, nail + Vector3(0.0, up * 0.07 - out * 0.4, up * 0.10) - turn * HEAD)
	# La izquierda aguanta el tablón. Con un lado ya clavado lo suelta y baja, para no cruzarse con el martillo.
	var free := smoothstep(2.35, 2.85, t)
	var hold := _aim(nails[0].lerp(nails[1], 0.62)) + Vector3(-0.03 - free * 0.12, -0.03 - free * 0.42, 0.03 + free * 0.08)
	var palm := Basis.from_euler(Vector3(1.12, 0.12, 0.0)) * Basis(Vector3.UP, 0.25)
	var shake := 0.006 if u < 0.12 and t > 0.0 else 0.0
	_left.transform = Transform3D(palm, hold + Vector3(0, -out * 0.35 + shake, 0.02) - palm * Vector3(0, -0.02, -0.09))


# ------------------------------------------------------------------ manos y martillo

func _build() -> void:
	var skin := ProtagonistMesh.worn_skin()
	var light := ProtagonistMesh.light_material()
	_right = Node3D.new()
	add_child(_right)
	ProtagonistMesh.instance(_right, "fp_arm_r", light, skin)
	ProtagonistMesh.instance(_right, "fp_grip_r", light, skin)
	var hammer := MeshInstance3D.new()
	hammer.mesh = _hammer_mesh()
	hammer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(hammer)
	_left = Node3D.new()
	add_child(_left)
	ProtagonistMesh.instance(_left, "fp_arm_l", light, skin)
	ProtagonistMesh.instance(_left, "fp_open_l", light, skin)


## Martillo de carpintero: mango de madera ovalado con funda de goma, cabeza de acero torneada y uñas curvas detrás.
static func _hammer_mesh() -> ArrayMesh:
	if _steel == null:
		_steel = StandardMaterial3D.new()
		_steel.albedo_color = Color(0.56, 0.57, 0.60)
		_steel.metallic = 0.75
		_steel.roughness = 0.32
		_handle = StandardMaterial3D.new()
		_handle.albedo_color = Color(0.62, 0.36, 0.16)
		_handle.roughness = 0.55
	var grip := Vector3(0, -0.012, -0.062)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Del final del mango (lado del meñique) a la cabeza, en x negativa.
	_lathe(wood, [[0.085, 0.0], [0.083, 0.015], [0.07, 0.0185], [0.03, 0.0155], [-0.03, 0.0145], [-0.10, 0.012], [-0.17, 0.0125], [-0.235, 0.013], [-0.24, 0.0]],
		Transform3D(Basis(), grip), Vector2(0.8, 1.15))
	var m := wood.commit()
	m.surface_set_material(0, _handle)
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var head := grip + Vector3(-0.215, 0, 0)
	# La maza mira hacia delante (-Z).
	_lathe(steel, [[0.078, 0.0], [0.077, 0.0145], [0.073, 0.0165], [0.056, 0.0165], [0.050, 0.0115], [0.030, 0.0115], [0.022, 0.0165], [-0.018, 0.0165], [-0.024, 0.0]],
		Transform3D(Basis(Vector3.UP, PI * 0.5), head), Vector2.ONE)
	for s: float in [-1.0, 1.0]:
		var prev := head + Vector3(0, s * 0.006, 0.016)
		for i in 6:
			var a := (i + 1) / 6.0
			var next := head + Vector3(0.030 * a * a, s * (0.006 + 0.004 * a), 0.016 + 0.046 * sin(a * 1.45))
			_claw(steel, prev, next, 0.0125 - 0.0085 * (i / 6.0), 0.0125 - 0.0085 * a, 0.0055)
			prev = next
	steel.commit(m)
	m.surface_set_material(1, _steel)
	return m


## Pieza torneada a lo largo de X. Cada punto del perfil es [x, radio].
static func _lathe(st: SurfaceTool, profile: Array, xf: Transform3D, squash: Vector2) -> void:
	var n := 14
	for i in profile.size() - 1:
		var p: Array = profile[i]
		var q: Array = profile[i + 1]
		var slope := Vector2(float(p[1]) - float(q[1]), float(q[0]) - float(p[0]))
		for j in n:
			var ring: Array = []
			for a: Array in [[p, j], [q, j], [q, j + 1], [p, j + 1]]:
				var w := TAU * float(a[1]) / n
				var dir := Vector3(0, cos(w) * squash.x, sin(w) * squash.y)
				var nor := (dir * absf(slope.y) + Vector3(-slope.x if slope.y < 0.0 else slope.x, 0, 0)).normalized()
				ring.append([xf * (Vector3(a[0][0], 0, 0) + dir * float(a[0][1])), (xf.basis * nor).normalized()])
			for k: int in ([0, 1, 2, 0, 2, 3] if slope.y < 0.0 else [0, 2, 1, 0, 3, 2]):
				st.set_normal(ring[k][1])
				st.add_vertex(ring[k][0])


## Tramo de una uña: una cuña entre dos puntos.
static func _claw(st: SurfaceTool, a: Vector3, b: Vector3, ha: float, hb: float, w: float) -> void:
	var dir := (b - a).normalized()
	var side := Vector3.UP
	var up := dir.cross(side).normalized()
	var c := [[a, ha], [b, hb]]
	var pts: Array = []
	for e: Array in c:
		for s: Array in [[1, 1], [-1, 1], [-1, -1], [1, -1]]:
			pts.append(e[0] + up * e[1] * 0.5 * s[0] + side * w * s[1])
	for i in 4:
		var j := (i + 1) % 4
		var nor: Vector3 = ((pts[i] + pts[j]) * 0.5 - a)
		nor = (nor - dir * nor.dot(dir)).normalized()
		var tri := [pts[i], pts[j], pts[j + 4], pts[i], pts[j + 4], pts[i + 4]]
		if (tri[1] - tri[0] as Vector3).cross(tri[2] - tri[0]).dot(nor) > 0.0:
			tri = [tri[0], tri[2], tri[1], tri[3], tri[5], tri[4]]
		for p: Vector3 in tri:
			st.set_normal(nor)
			st.add_vertex(p)
