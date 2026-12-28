class_name Dismember
extends Node3D
## Desmembramientos. Lo crea Fx y lo llama el WeaponController con cada impacto que hace daño,
## justo después de Gore. No cambia el daño: solo decide si se suelta una parte y cuál.
##
## Cada enemigo declara en _build() qué puede perder (Enemy.add_cut) y qué deja de poder hacer
## (Enemy._on_limb_lost). Un enemigo sin partes declaradas no se ve afectado.
##
## CUÁNDO SE SUELTA: cada parte acumula el daño que recibe multiplicado por la capacidad del arma
## ("sever"). Al pasar su resistencia (fracción de la vida máxima) se separa. La resistencia baja
## si el enemigo está malherido, aturdido o si es el golpe que lo mata. La cabeza solo se separa
## con el golpe de gracia: así nadie muere antes de lo que marcan sus estadísticas.
##
## PIEZAS: reserva fija de cuerpos rígidos que solo chocan con el escenario. Al pararse se congelan;
## lejos del jugador no simulan. Con la reserva llena se recicla la más vieja.

## sever: capacidad de arrancar por punto de daño. force: 0..1, con cuánta fuerza sale la pieza.
## cut: corte cuerpo a cuerpo (elige la parte más cercana a la mira). blast: explosión (varias).
const PROFILES := {
	"minigun": {"sever": 0.35, "force": 0.2},
	"ak47": {"sever": 0.55, "force": 0.4},
	"m16": {"sever": 0.35, "force": 0.25},
	"pistola": {"sever": 0.7, "force": 0.55},
	"escopeta": {"sever": 0.95, "force": 0.75},
	"usc": {"sever": 0.45, "force": 0.3},
	"mp7": {"sever": 0.3, "force": 0.2},
	"hk416": {"sever": 0.5, "force": 0.35},
	"scar": {"sever": 0.65, "force": 0.5},
	"ksg": {"sever": 0.9, "force": 0.7},
	"kral": {"sever": 0.95, "force": 0.8},
	"m4": {"sever": 0.85, "force": 0.65},
	"recortada": {"sever": 1.0, "force": 0.95},
	"echelon": {"sever": 0.45, "force": 0.3},
	"staccato": {"sever": 0.5, "force": 0.35},
	"voltaico": {"sever": 1.0, "force": 0.9},
	"misiles": {"sever": 1.2, "force": 1.0, "blast": true},
	"matadora": {"sever": 0.9, "force": 0.7},
	"sierra": {"sever": 2.0, "force": 0.3, "cut": true},
	"katana": {"sever": 0.8, "force": 0.55, "cut": true},
	"hojas": {"sever": 0.75, "force": 0.4, "cut": true},
	"brazales": {"sever": 0.5, "force": 0.4, "cut": true},
	"infierno": {"sever": 0.15, "force": 0.2},
	"cola": {"sever": 0.2, "force": 0.1},
	"reventon": {"sever": 1.0, "force": 0.9, "blast": true},
	# Daño con el tiempo: nunca arranca nada.
	"quemadura": {"sever": 0.0, "force": 0.0},
	"veneno": {"sever": 0.0, "force": 0.0},
}
const DEFAULT_PROFILE := {"sever": 0.3, "force": 0.3}
## Reparto del daño de una explosión entre las partes, de la más cercana a la más lejana.
const BLAST_SHARES := [1.0, 0.7, 0.5, 0.35]
const KILL_TEAR := 0.8            # golpe de gracia al torso con esta potencia: arranca algo igualmente

const MAX_PIECES := [6, 10, 14]   # según "Efectos visuales"
const LIFE := 7.0                 # segundos enteras
const FADE := 1.2                 # segundos encogiéndose
const FAR := 30.0                 # más lejos no simulan
const MAX_SPEED := 9.0
const GRAVITY_SCALE := 2.0
const MAX_WOUNDS := 12

static var instance: Dismember
static var _meshes: Dictionary = {}     # tipo|parte|partes ya perdidas -> malla de la pieza
static var _splits: Dictionary = {}     # tipo|parte -> mallas del muñón y de la parte cortada
static var _dead_mats: Dictionary = {}  # tipo -> materiales de las piezas sueltas

var _pieces: Array[Dictionary] = []
var _next := 0
var _wounds: Array[Dictionary] = []
var _todo: Array = []             # mallas por preparar: [enemigo, parte]
var _warm := 4
var _warm_mesh: MeshInstance3D

# Estadísticas para pruebas.
var stats := {"severed": 0, "caught": 0, "far": 0}


func _ready() -> void:
	instance = self
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.28
	pm.friction = 0.85
	for i in MAX_PIECES[2]:
		var b := RigidBody3D.new()
		b.top_level = true
		b.collision_layer = 0                                # nada choca con ellas
		b.collision_mask = WeaponController.LAYER_WORLD
		b.physics_material_override = pm
		b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		b.freeze = true
		b.angular_damp = 1.2
		b.visible = false
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		cs.disabled = true
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		add_child(b)
		_pieces.append({"body": b, "shape": cs, "mesh": mi, "age": INF, "still": 0.0, "moving": false,
			"prev": Vector3.ZERO, "vel": Vector3.ZERO, "bounces": 0, "bio": false, "heavy": false, "half": 0.1, "center": Vector3.ZERO})
	# El material de los cortes se dibuja una vez al empezar, minúsculo, para que no dé un tirón luego.
	_warm_mesh = MeshInstance3D.new()
	_warm_mesh.mesh = LimbCutter.stump(true, 0.1)
	_warm_mesh.material_override = LimbCutter.cut_material()
	_warm_mesh.top_level = true
	_warm_mesh.scale = Vector3.ONE * 0.02
	add_child(_warm_mesh)


# ------------------------------------------------------------------ decidir

## Impacto con daño. from = de dónde viene. aim = dirección de la mira (golpes cuerpo a cuerpo).
func hit(e: Enemy, at: Vector3, from: Vector3, aim: Vector3, fx: String, res: Dictionary) -> void:
	if e.limbs.is_empty():
		return
	var p: Dictionary = PROFILES.get(fx, DEFAULT_PROFILE)
	var power := float(res.get("dealt", 0.0)) * float(p["sever"]) / e.max_health
	if power <= 0.0:
		return
	var killed: bool = res.get("killed", false)
	var into := at - from
	into = into.normalized() if into.length() > 0.05 else Vector3.DOWN
	var picks: Array = []             # [parte, proporción del daño]
	var most := 1
	if p.has("blast"):
		most = 4 if killed else 2
		var near := _by_distance(e, killed, func(c: Vector3) -> float: return c.distance_to(from))
		for i in mini(near.size(), BLAST_SHARES.size()):
			picks.append([near[i], BLAST_SHARES[i]])
	elif p.has("cut"):
		most = 2 if killed else 1
		var near := _by_distance(e, killed, func(c: Vector3) -> float: return _ray_gap(from, aim, c) + randf() * 0.3)
		for i in mini(near.size(), most):
			picks.append([near[i], 1.0 - 0.4 * i])
	else:
		var z := zone(e, at, into)
		if z != "" and (killed or z != "head"):
			picks.append([z, 1.0])
		elif killed and power >= KILL_TEAR:
			var near := _by_distance(e, true, func(c: Vector3) -> float: return _ray_gap(from, into, c))
			if not near.is_empty():
				picks.append([near[0], 0.6])
	var done := 0
	for pick: Array in picks:
		var limb: String = pick[0]
		if done >= most or not e.has_limb(limb):
			continue
		e.limb_damage[limb] = float(e.limb_damage.get(limb, 0.0)) + power * float(pick[1])
		if e.limb_damage[limb] >= toughness(e, limb, killed) * randf_range(0.85, 1.25):
			var dir := into
			if p.has("blast"):
				var out := limb_center(e, limb) - from
				dir = out.normalized() if out.length() > 0.1 else Vector3.UP
			elif p.has("cut"):
				# El tajo la lanza de lado además de hacia atrás.
				dir = (into + into.cross(Vector3.UP) * randf_range(-0.7, 0.7)).normalized()
			sever(e, limb, dir, float(p["force"]))
			done += 1


## Resistencia actual de una parte, en fracción de la vida máxima.
func toughness(e: Enemy, limb: String, killed := false) -> float:
	var t: float = e.limbs[limb]["tough"]
	if killed:
		return t * 0.5
	if e.health < e.max_health * 0.35:
		t *= 0.75
	if e.is_staggered():
		t *= 0.85
	return t


static func limb_center(e: Enemy, limb: String) -> Vector3:
	var d: Dictionary = e.limbs[limb]
	return (d["node"] as Node3D).global_transform * (((d["a"] as Vector3) + (d["b"] as Vector3)) * 0.5)


static func _ray_gap(from: Vector3, dir: Vector3, p: Vector3) -> float:
	return (p - from).slide(dir.normalized()).length()


## Partes que aún conserva, de menor a mayor distancia. La cabeza solo cuenta al matar.
func _by_distance(e: Enemy, killed: bool, dist: Callable) -> Array:
	var rows: Array = []
	for limb: String in e.limbs:
		if e.has_limb(limb) and (killed or limb != "head"):
			rows.append([float(dist.call(limb_center(e, limb))), limb])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return rows.map(func(x: Array) -> String: return x[1])


## Parte alcanzada por un disparo que entra por `at` hacia `into` ("" = torso). Se mira qué
## parte del modelo encuentra antes la bala, no solo la cápsula de colisión.
func zone(e: Enemy, at: Vector3, into: Vector3) -> String:
	var start := at - into * 0.4
	var end := at + into * (e.radius * 2.0 + 0.6)
	var best := ""
	var best_score := INF
	var torso := _reach(e.body_zone, start, end)
	if torso.x <= 0.0:
		best_score = torso.y
	elif torso.x < 0.12:
		best_score = 100.0 + torso.x
	for limb: String in e.limbs:
		if not e.has_limb(limb):
			continue
		var r := _reach(e.limbs[limb], start, end)
		if r.x > 0.12:
			continue
		# Dentro de la parte: gana la primera que toca. Rozando: gana la más cercana.
		var score := r.y if r.x <= 0.0 else 100.0 + r.x
		if score < best_score:
			best_score = score
			best = limb
	return best


## (distancia entre la trayectoria y la superficie de la parte, a qué profundidad la toca)
static func _reach(d: Dictionary, start: Vector3, end: Vector3) -> Vector2:
	if d.is_empty():
		return Vector2(INF, INF)
	var xf := (d["node"] as Node3D).global_transform
	var pts := Geometry3D.get_closest_points_between_segments(start, end, xf * (d["a"] as Vector3), xf * (d["b"] as Vector3))
	var gap := pts[0].distance_to(pts[1])
	var r: float = d["r"]
	var depth := start.distance_to(pts[0]) - sqrt(maxf(r * r - gap * gap, 0.0))
	return Vector2(gap - r, depth)


# ------------------------------------------------------------------ separar

## Prepara las mallas de un tipo de enemigo la primera vez que aparece (no en pleno combate).
static func prepare(e: Enemy) -> void:
	var kind := _kind(e)
	if _dead_mats.has(kind):
		return
	var mats: Array[StandardMaterial3D] = []
	for m in e._mats:
		var d := m.duplicate() as StandardMaterial3D
		var g: Color = e._glow[m]
		# Las luces (ojos, bocachas) quedan casi apagadas; lo demás, idéntico.
		d.emission = g * 0.25 if maxf(g.r, maxf(g.g, g.b)) > 0.35 else g
		mats.append(d)
	_dead_mats[kind] = mats
	if instance:
		for limb: String in e.limbs:
			instance._todo.append([e, limb])


## Una parte por fotograma: así el primer enemigo de cada tipo no da un tirón al aparecer. Si se
## corta antes de llegarle el turno, se calcula en ese momento.
func _prepare_next() -> void:
	while not _todo.is_empty():
		var job: Array = _todo.pop_front()
		if not is_instance_valid(job[0]) or not (job[0] as Enemy).has_limb(job[1]):
			continue
		_piece_mesh(job[0], job[1])
		return


static func _kind(e: Enemy) -> String:
	return (e.get_script() as Script).resource_path


static func _color(e: Enemy) -> Color:
	return LimbCutter.flesh_color() if e.biological else LimbCutter.metal_color()


## Mallas visibles que se van con una parte: las suyas y las de todo lo que cuelga de ella.
static func _meshes_of(d: Dictionary) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node3D in [d["node"]] + (d["along"] as Array):
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.visible and not out.has(mi):
				out.append(mi)
	return out


## {"up": [[malla, material], ...], "down": [...]}: el muñón que se queda y la parte cortada,
## en el espacio del nodo que se corta.
static func _split_of(e: Enemy, limb: String) -> Dictionary:
	var key := _kind(e) + "|" + limb
	if _splits.has(key):
		return _splits[key]
	var d: Dictionary = e.limbs[limb]
	var node: Node3D = d["slice"]
	var level := -float(d["cut"])
	var out := {"up": [], "down": []}
	var rim: Array = []
	for mi: Node in node.get_children():
		if not mi is MeshInstance3D or not e._mats.has(mi.material_override):
			continue
		var s := LimbCutter.split(mi.mesh, mi.transform, level)
		var mat := e._mats.find(mi.material_override)
		for side: String in ["up", "down"]:
			if s[side]:
				out[side].append([s[side], mat])
		rim.append_array(s["rim"])
	var lower := LimbCutter.cap(rim, -1.0, _color(e))
	if lower:
		out["up"].append([lower, -1])
		out["down"].append([LimbCutter.cap(rim, 1.0, _color(e)), -1])
	_splits[key] = out
	return out


## Malla completa de la pieza suelta, en el espacio de su nodo. Una superficie por material.
static func _piece_mesh(e: Enemy, limb: String) -> ArrayMesh:
	var gone := ""
	for l: String in e.limbs:
		if e.lost_limbs.has(l) and e.hangs_from(l, limb):
			gone += "," + l
	var key := _kind(e) + "|" + limb + "|" + gone
	if _meshes.has(key):
		return _meshes[key]
	var d: Dictionary = e.limbs[limb]
	var node: Node3D = d["node"]
	var inv := node.global_transform.affine_inverse()
	var by_mat: Dictionary = {}
	var slice: Node3D = d["slice"]
	for mi in _meshes_of(d):
		if mi.get_parent() == slice and e._mats.has(mi.material_override):
			continue
		var i := e._mats.find(mi.material_override)
		if not by_mat.has(i):
			by_mat[i] = []
		by_mat[i].append([mi.mesh, inv * mi.global_transform])
	if slice:
		var rel := inv * slice.global_transform
		for s: Array in _split_of(e, limb)["down"]:
			if not by_mat.has(s[1]):
				by_mat[s[1]] = []
			by_mat[s[1]].append([s[0], rel])
	if float(d["stump_r"]) > 0.0:
		if not by_mat.has(-1):
			by_mat[-1] = []
		var at: Transform3D = d["stump"]
		var flip := Transform3D(at.basis * Basis(Vector3.RIGHT, PI), at.origin + at.basis.y * float(d["piece_gap"]))
		var root := slice if slice else node
		by_mat[-1].append([LimbCutter.stump(e.biological, d["stump_r"]), inv * root.global_transform * flip])
	var mesh := ArrayMesh.new()
	for i: int in by_mat:
		var st := SurfaceTool.new()
		for s: Array in by_mat[i]:
			st.append_from(s[0], 0, s[1])
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, LimbCutter.cut_material() if i < 0 else _dead_mats[_kind(e)][i])
	_meshes[key] = mesh
	return mesh


## Separa una parte: oculta sus mallas, deja el muñón, lanza la pieza y avisa al enemigo.
func sever(e: Enemy, limb: String, dir: Vector3, force: float) -> void:
	if not e.has_limb(limb):
		return
	var d: Dictionary = e.limbs[limb]
	var node: Node3D = d["node"]
	var mesh := _piece_mesh(e, limb)
	var xf := node.global_transform.orthonormalized()
	for mi in _meshes_of(d):
		mi.visible = false
	var slice: Node3D = d["slice"]
	if slice:
		for s: Array in _split_of(e, limb)["up"]:
			e.add_mesh(s[0], Vector3.ZERO, LimbCutter.cut_material() if s[1] < 0 else e._mats[s[1]], slice)
	var mark := Node3D.new()          # punto del corte; +Y sale del cuerpo
	mark.transform = d["stump"]
	(slice if slice else node).add_child(mark)
	if float(d["stump_r"]) > 0.0:
		e.add_mesh(LimbCutter.stump(e.biological, d["stump_r"]), Vector3.ZERO, LimbCutter.cut_material(), mark)
	stats["severed"] += 1
	var piece := _launch(e, mesh, xf, dir, force, float(d["mass"]))
	if Wounds.instance:
		Wounds.instance.sever(e, d, piece, mark.global_transform)
	_burst(e, mark, dir, float(d["stump_r"]))
	if float(d["stump_r"]) > 0.0:
		if _wounds.size() >= MAX_WOUNDS:
			_wounds.pop_front()
		_wounds.append({"mark": mark, "enemy": e, "bio": e.biological, "age": 0.0, "next": 0.05})
	e.lose_limb(limb)


## Estallido del corte: sangre en los de carne; chispas y aceite en los mecánicos.
func _burst(e: Enemy, mark: Node3D, dir: Vector3, r: float) -> void:
	Sfx.play("sever_flesh" if e.biological else "sever_metal", randf_range(0.9, 1.1) * (0.75 if e.heavy else 1.0), -3.0)
	var g := Gore.instance
	if g == null:
		return
	var at := mark.global_position
	var out := (mark.global_transform.basis.y + dir * 0.6 + Vector3.UP * 0.3).normalized()
	var k := Settings.effects_factor()
	var big := clampf(r / 0.12, 0.7, 1.6)
	if e.biological:
		g.flash("blood", Gore.SPLATS, at, out, 1.7 * big, 0.26)
		for i in roundi(30 * k):
			g.drop(at, g._cone(out, 0.6) * randf_range(2.5, 7.5), g._blood_color(), randf_range(0.07, 0.15), randf_range(0.4, 0.75))
		g.fling("blood", at, Vector3.DOWN, 1.7 * big)
		for i in 1 + roundi(3 * k):
			g.fling("blood", at, g._cone(dir + Vector3.DOWN * 0.4, 0.6), randf_range(0.8, 1.5) * big, 6.0)
	else:
		g.flash("spark", Gore.BOLTS, at, out, 1.0 * big, 0.12)
		g._sparks(at, out, roundi(12 * k), 9.0)
		for i in roundi(7 * k):
			g.drop(at, g._cone(out, 0.7) * randf_range(2.0, 6.0), Color(0.05, 0.04, 0.05), randf_range(0.07, 0.13), randf_range(0.4, 0.7))
		for i in roundi(4 * k):
			g.drop(at, g._cone(out, 0.8) * randf_range(3.0, 7.0), Color(0.45, 0.47, 0.5).darkened(randf() * 0.5), randf_range(0.08, 0.16), randf_range(0.4, 0.7))
		g.fling("oil", at, Vector3.DOWN, 0.8 * big)


# ------------------------------------------------------------------ piezas sueltas

func _launch(e: Enemy, mesh: ArrayMesh, xf: Transform3D, dir: Vector3, force: float, mass: float) -> MeshInstance3D:
	var cap: int = MAX_PIECES[clampi(int(Settings.get_value("effects_level")), 0, 2)]
	var slot := -1
	var oldest := -1.0
	for i in cap:
		if _pieces[i]["age"] == INF:
			slot = i
			break
		if _pieces[i]["age"] > oldest:
			oldest = _pieces[i]["age"]
			slot = i
	var p := _pieces[slot]
	var b: RigidBody3D = p["body"]
	var box := mesh.get_aabb()
	var c := box.get_center()
	var size := (box.size * 0.9).max(Vector3.ONE * 0.08)
	((p["shape"] as CollisionShape3D).shape as BoxShape3D).size = size
	(p["shape"] as CollisionShape3D).disabled = false
	(p["mesh"] as MeshInstance3D).mesh = mesh
	(p["mesh"] as MeshInstance3D).transform = Transform3D(Basis.IDENTITY, -c)
	p["center"] = c
	p["half"] = minf(size.x, minf(size.y, size.z)) * 0.5
	p["age"] = 0.0
	p["still"] = 0.0
	p["bounces"] = 0
	p["bio"] = e.biological
	p["heavy"] = e.heavy
	# Si el enemigo está pegado a una pared, la pieza nace de este lado, no dentro del muro.
	var at := xf * c
	var core := Vector3(e.global_position.x, maxf(at.y, e.global_position.y + 0.3), e.global_position.z)
	var wall := _ray(core, at)
	if not wall.is_empty():
		at = wall["position"] + wall["normal"] * (float(p["half"]) + 0.02)
	var away := at - core
	away.y = 0.0
	var v := dir * lerpf(1.5, 6.5, force) + away.limit_length(1.0) * 1.8 + Vector3.UP * randf_range(1.8, 3.2)
	if e.heavy:
		v *= 0.65                 # piezas pesadas: salen menos y caen a plomo
	v = v.limit_length(MAX_SPEED)
	b.freeze = false
	b.sleeping = false
	b.mass = mass
	b.gravity_scale = GRAVITY_SCALE * (1.25 if e.heavy else 1.0)
	b.global_transform = Transform3D(xf.basis, at)
	b.linear_velocity = v
	b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (3.0 if e.heavy else 9.0)
	b.visible = true
	p["moving"] = true
	p["prev"] = at
	p["vel"] = v
	return p["mesh"]


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD))


func _free_piece(p: Dictionary) -> void:
	p["age"] = INF
	_stop(p)
	(p["body"] as RigidBody3D).visible = false


func _stop(p: Dictionary) -> void:
	var b: RigidBody3D = p["body"]
	p["moving"] = false
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.freeze = true
	(p["shape"] as CollisionShape3D).set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for p in _pieces:
		if p["age"] == INF:
			continue
		p["age"] += delta
		if p["age"] >= LIFE + FADE:
			_free_piece(p)
		elif p["moving"]:
			_step(p, delta, cam)
	_step_wounds(delta)


func _step(p: Dictionary, delta: float, cam: Camera3D) -> void:
	var b: RigidBody3D = p["body"]
	var pos := b.global_position
	var prev: Vector3 = p["prev"]
	# Seguro contra atravesar paredes o suelo: el centro nunca cruza una superficie.
	if pos.distance_squared_to(prev) > 0.0004:
		var wall := _ray(prev, pos)
		if not wall.is_empty() and (wall["normal"] as Vector3).length() > 0.5:
			var n: Vector3 = wall["normal"]
			pos = wall["position"] + n * (float(p["half"]) + 0.02)
			b.global_position = pos
			b.linear_velocity = (p["vel"] as Vector3).bounce(n) * 0.3
			stats["caught"] += 1
	p["prev"] = pos
	var v := b.linear_velocity
	if v.length() > MAX_SPEED * 1.8:
		v = v.limit_length(MAX_SPEED * 1.8)
		b.linear_velocity = v
	# Golpe contra el escenario: sonido y mancha, solo las primeras veces.
	if (v - (p["vel"] as Vector3)).length() > 2.5 and int(p["bounces"]) < 3:
		p["bounces"] += 1
		Sfx.play("limb_thud", randf_range(0.6, 0.75) if p["heavy"] else randf_range(0.9, 1.2), -6.0 - 4.0 * int(p["bounces"]))
		if Gore.instance:
			Gore.instance.fling("blood" if p["bio"] else "oil", pos, Vector3.DOWN, (1.2 if p["bio"] else 0.75) / float(p["bounces"]), 1.5)
			if not p["bio"]:
				Gore.instance._sparks(pos, Vector3.UP, 2, 4.0)
	p["vel"] = v
	# Rastro mientras vuela.
	if p["bounces"] == 0 and (p["bio"] or Engine.get_physics_frames() % 3 == 0) and Gore.instance and randf() < Settings.effects_factor():
		Gore.instance.drop(pos, v * 0.3, Gore.instance._blood_color() if p["bio"] else Color(0.05, 0.04, 0.05), randf_range(0.05, 0.1), 0.4)
	if pos.y < -40.0:
		_free_piece(p)
		return
	if cam and cam.global_position.distance_to(pos) > FAR:
		# Lejos no se simula: se deja en el suelo que tenga debajo.
		var g := _ray(pos, pos + Vector3.DOWN * 40.0)
		stats["far"] += 1
		if g.is_empty():
			_free_piece(p)
		else:
			b.global_position = g["position"] + Vector3.UP * float(p["half"])
			_stop(p)
		return
	p["still"] = float(p["still"]) + delta if b.sleeping or v.length() < 0.35 else 0.0
	# A los 4 s se congela aunque siga temblando apoyada en algo, mientras no esté cayendo.
	if float(p["still"]) > 0.35 or (float(p["age"]) > 4.0 and v.length() < 2.0):
		var g := _ray(pos, pos + Vector3.DOWN * 1.5)
		if not g.is_empty() and not g["collider"] is AnimatableBody3D:
			_stop(p)              # quieta en el suelo: deja de gastar física
		p["still"] = 0.0


func _process(_delta: float) -> void:
	if _warm > 0:
		_warm_up()
	_prepare_next()
	for p in _pieces:
		var age: float = p["age"]
		if age == INF or age < LIFE:
			continue
		var s := clampf(1.0 - (age - LIFE) / FADE, 0.01, 1.0)
		(p["mesh"] as MeshInstance3D).transform = Transform3D(Basis.from_scale(Vector3.ONE * s), -(p["center"] as Vector3) * s + Vector3.ZERO)


func _warm_up() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_warm -= 1
	_warm_mesh.global_position = cam.global_position - cam.global_transform.basis.z * 0.6
	if _warm == 0:
		_warm_mesh.queue_free()


# ------------------------------------------------------------------ heridas abiertas

## Mientras el enemigo sigue en pie, el muñón sangra a chorros y luego gotea (o suelta chispas y aceite).
func _step_wounds(delta: float) -> void:
	var g := Gore.instance
	var i := 0
	while i < _wounds.size():
		var w := _wounds[i]
		if not is_instance_valid(w["mark"]) or not is_instance_valid(w["enemy"]):
			_wounds.remove_at(i)
			continue
		i += 1
		w["age"] += delta
		w["next"] -= delta
		if w["next"] > 0.0 or g == null:
			continue
		var fresh: bool = w["age"] < (4.0 if w["bio"] else 2.0)
		w["next"] = (0.07 if fresh else 0.45) * randf_range(0.7, 1.3) / Settings.effects_factor()
		var mark: Node3D = w["mark"]
		var at := mark.global_position
		var out := mark.global_transform.basis.y
		if w["bio"]:
			# Chorro a pulsos, como un latido; luego un goteo que no para.
			var beat := 0.5 + 0.5 * absf(sin(float(w["age"]) * 5.0))
			for n in 3 if fresh else 2:
				g.drop(at, g._cone(out + Vector3.UP * 0.25, 0.22) * (randf_range(3.0, 5.5) * beat if fresh else 0.8), g._blood_color(), randf_range(0.06, 0.13), 0.6)
			if randf() < (0.2 if fresh else 0.35):
				g.fling("blood", at, g._cone(out + Vector3.DOWN * 1.5, 0.5), randf_range(0.5, 1.0), 2.5)
		else:
			g.drop(at, g._cone(out, 0.4) * (1.6 if fresh else 0.6), Color(0.05, 0.04, 0.05), randf_range(0.05, 0.09), 0.5)
			if randf() < 0.35:
				g._sparks(at, out, 2, 4.5)
			if randf() < 0.06:
				g.flash("volt", Gore.BOLTS, at, out, 0.4, 0.08)
			if randf() < 0.06:
				g.fling("oil", at, Vector3.DOWN, randf_range(0.3, 0.5), 2.5)


func active_pieces() -> int:
	return _pieces.filter(func(p: Dictionary) -> bool: return p["age"] != INF).size()


func moving_pieces() -> int:
	return _pieces.filter(func(p: Dictionary) -> bool: return p["age"] != INF and p["moving"]).size()


func clear() -> void:
	for p in _pieces:
		if p["age"] != INF:
			_free_piece(p)
	_wounds.clear()
