class_name Gore
extends Node3D
## Sangre, impactos y manchas. Lo crea Fx y lo llama el WeaponController cuando un arma hace
## daño (no sale nada si el golpe se bloquea o se desvía).
##
## Enemigos biológicos (Enemy.biological): sangre. Mecánicos: chispas, fragmentos de metal,
## aceite oscuro y destellos eléctricos. Cada arma tiene su perfil en PROFILES.
##
## Rendimiento (móvil): todo son reservas fijas creadas al empezar, nada nace ni muere en combate.
##  - Gotas: dos MultiMesh (con luz y brillantes) = 2 llamadas de dibujo como mucho.
##  - Destellos: láminas planas que duran unas décimas.
##  - Manchas: láminas pegadas a suelo y paredes. Al llenarse la reserva se recicla la más vieja.
## Las láminas usan recorte (no transparencia): se ven sólidas y para desaparecer se encogen
## desde los bordes subiendo el umbral de recorte (STAGES).
## "Efectos visuales" en Configuración cambia los topes (Bajos, Medios, Altos).

const ATLAS := "res://assets/textures/impactos.png"
## Cuánta sangre: multiplica gotas, manchas y salpicaduras de los enemigos de carne.
const BLOOD_DROPS := 2.6
const BLOOD_STAINS := 2.2
const BLOOD_SIZE := 1.3
const MAX_DROPS := [80, 150, 220]
const MAX_STAINS := [24, 44, 64]
const FLASHES := 14
const STAGES := [0.3, 0.4, 0.52, 0.66, 0.82]
const STAIN_LIFE := 14.0          # segundos enteras
const STAIN_FADE := 2.5           # segundos encogiéndose
const RAYS_PER_FRAME := 36        # tope de rayos para colocar manchas
const STAINS_PER_FRAME := 7
const GRAVITY := 17.0
## Las tarimas y losas decorativas de los niveles sobresalen hasta 8 cm de la colisión del suelo.
const LIFT := 0.085

# Celdas del atlas (ver tools/gen_gore.py).
const SPLATS := [0, 1, 2, 3, 4, 5]
const DRIPS := [6, 7]
const SPRAYS := [8, 9, 10]
const SLASH := [11]
const BOLTS := [12, 13]
const FOAM := [14]
const SCORCH := [15]

## Materias: [color, brillo propio, sin sombreado]
const KINDS := {
	"blood": [Color(0.8, 0.015, 0.02), 0.45, false],
	"oil": [Color(0.035, 0.03, 0.04), 0.0, false],
	"venom": [Color(0.3, 0.85, 0.08), 0.45, false],
	"cola": [Color(0.95, 0.4, 0.04), 0.3, false],
	"foam": [Color(1.0, 0.94, 0.82), 0.25, false],
	"scorch": [Color(0.05, 0.04, 0.035), 0.0, false],
	"volt": [Color(0.6, 0.92, 1.0), 0.0, true],
	"fire": [Color(1.0, 0.48, 0.08), 0.0, true],
	"spark": [Color(1.0, 0.85, 0.45), 0.0, true],
}

## Perfil de cada arma contra un enemigo:
##   drops/speed/spread  gotas, velocidad (m/s) y apertura    splash  tamaño del destello de sangre
##   stains/size         manchas (media) y tamaño en metros    through parte que sale por detrás
##   cut                 longitud del corte                   volt, venom, fire, foam: efecto propio
const PROFILES := {
	"minigun": {"drops": 3, "speed": 4.5, "spread": 0.5, "splash": 0.8, "stains": 0.45, "size": 0.55, "through": 0.25},
	"ak47": {"drops": 6, "speed": 6.0, "spread": 0.45, "splash": 1.1, "stains": 0.8, "size": 0.75, "through": 0.45},
	"m16": {"drops": 4, "speed": 6.5, "spread": 0.3, "splash": 0.8, "stains": 0.55, "size": 0.6, "through": 0.5},
	"pistola": {"drops": 9, "speed": 7.0, "spread": 0.4, "splash": 1.4, "stains": 1.4, "size": 0.9, "through": 0.55},
	"escopeta": {"drops": 3, "speed": 6.5, "spread": 0.6, "splash": 0.9, "stains": 0.6, "size": 0.75, "through": 0.4},
	"usc": {"drops": 5, "speed": 5.5, "spread": 0.4, "splash": 1.0, "stains": 0.7, "size": 0.7, "through": 0.35},
	"mp7": {"drops": 3, "speed": 5.5, "spread": 0.35, "splash": 0.7, "stains": 0.45, "size": 0.55, "through": 0.35},
	"hk416": {"drops": 5, "speed": 6.5, "spread": 0.35, "splash": 1.0, "stains": 0.75, "size": 0.7, "through": 0.5},
	"scar": {"drops": 8, "speed": 7.5, "spread": 0.4, "splash": 1.3, "stains": 1.1, "size": 0.9, "through": 0.65},
	"ksg": {"drops": 3, "speed": 6.5, "spread": 0.6, "splash": 0.9, "stains": 0.55, "size": 0.7, "through": 0.35},
	"kral": {"drops": 3, "speed": 6.5, "spread": 0.55, "splash": 0.9, "stains": 0.6, "size": 0.75, "through": 0.4},
	"m4": {"drops": 3, "speed": 6.0, "spread": 0.55, "splash": 0.8, "stains": 0.5, "size": 0.7, "through": 0.35},
	"recortada": {"drops": 3, "speed": 7.5, "spread": 0.8, "splash": 1.0, "stains": 0.7, "size": 0.85, "through": 0.4},
	"echelon": {"drops": 5, "speed": 5.5, "spread": 0.35, "splash": 0.9, "stains": 0.7, "size": 0.65, "through": 0.4},
	"staccato": {"drops": 6, "speed": 6.0, "spread": 0.35, "splash": 1.0, "stains": 0.8, "size": 0.7, "through": 0.45},
	"voltaico": {"drops": 6, "speed": 6.0, "spread": 0.6, "splash": 1.0, "stains": 1.6, "size": 0.8, "through": 0.5, "volt": 1.8},
	"misiles": {"drops": 16, "speed": 9.0, "spread": 1.2, "splash": 2.4, "stains": 4.5, "size": 1.7, "through": 0.4, "fire": 6},
	"matadora": {"drops": 3, "speed": 7.0, "spread": 0.6, "splash": 1.2, "stains": 0.9, "size": 1.0, "through": 0.45},
	"sierra": {"drops": 5, "speed": 6.0, "spread": 0.7, "splash": 1.0, "stains": 0.9, "size": 1.0, "through": 0.35, "cut": 1.4},
	"katana": {"drops": 10, "speed": 6.0, "spread": 0.35, "splash": 1.0, "stains": 2.6, "size": 1.2, "through": 0.4, "cut": 2.2, "trail": true, "fire": 3},
	"hojas": {"drops": 3, "speed": 5.0, "spread": 0.5, "splash": 0.6, "stains": 0.6, "size": 0.7, "through": 0.3, "cut": 1.1},
	"infierno": {"drops": 0, "speed": 3.0, "spread": 0.8, "splash": 0.0, "stains": 0.0, "size": 0.6, "through": 0.0, "fire": 9, "burn": 1.5},
	"brazales": {"drops": 4, "speed": 5.0, "spread": 0.6, "splash": 0.75, "stains": 0.6, "size": 0.7, "through": 0.3, "venom": 5},
	"cola": {"drops": 0, "speed": 4.0, "spread": 0.8, "splash": 0.0, "stains": 0.0, "size": 0.4, "through": 0.0, "foam": 0.8},
	"reventon": {"drops": 5, "speed": 6.0, "spread": 1.2, "splash": 0.0, "stains": 0.8, "size": 0.9, "through": 0.3, "foam": 1.5},
	# Daño con el tiempo: muy poco, solo recuerda que sigue ardiendo o envenenado.
	"quemadura": {"drops": 0, "speed": 2.0, "spread": 0.8, "splash": 0.0, "stains": 0.0, "size": 0.4, "through": 0.0, "fire": 3},
	"veneno": {"drops": 1, "speed": 2.5, "spread": 0.8, "splash": 0.0, "stains": 0.12, "size": 0.35, "through": 0.0, "venom": 3},
}
const DEFAULT_PROFILE := {"drops": 4, "speed": 5.0, "spread": 0.6, "splash": 0.6, "stains": 0.5, "size": 0.5, "through": 0.2}

static var instance: Gore

# Gotas (matrices paralelas; las vivas ocupan 0.._n[capa]-1). Capa 0 = con luz, 1 = brillante.
var _mm: Array[MultiMesh] = []
var _n := [0, 0]
var _p_pos: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _p_vel: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _p_life: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _p_size: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _p_col: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray()]

var _quads: Array[ArrayMesh] = []
var _mats: Dictionary = {}        # materia -> un material por etapa
var _stains: Array[MeshInstance3D] = []
var _s_age := PackedFloat32Array()     # < 0 = esperando a que llegue la gota; INF = libre
var _s_stage := PackedInt32Array()
var _s_kind: Array[String] = []
var _s_size := PackedFloat32Array()
var _s_next := 0
var _flashes: Array[MeshInstance3D] = []
var _f_age := PackedFloat32Array()
var _f_life := PackedFloat32Array()
var _f_size := PackedFloat32Array()
var _f_stage := PackedInt32Array()
var _f_kind: Array[String] = []
var _f_next := 0
var _rays := 0
var _placed := 0
var _warm := 4

# Estadísticas para pruebas.
var stats := {"blood": 0, "mech": 0, "stains": 0, "player_oil": 0}


func _ready() -> void:
	instance = self
	for c in 16:
		_quads.append(_cell_quad(c))
	for k: String in KINDS:
		_mats[k] = _make_mats(KINDS[k])
	for layer in 2:
		_mm.append(_make_drops(layer == 1))
		_p_pos[layer].resize(MAX_DROPS[2])
		_p_vel[layer].resize(MAX_DROPS[2])
		_p_life[layer].resize(MAX_DROPS[2])
		_p_size[layer].resize(MAX_DROPS[2])
		_p_col[layer].resize(MAX_DROPS[2])
	for i in MAX_STAINS[2]:
		_stains.append(_card())
		_s_age.append(INF)
		_s_stage.append(0)
		_s_kind.append("blood")
		_s_size.append(1.0)
	for i in FLASHES:
		_flashes.append(_card())
		_f_age.append(INF)
		_f_life.append(0.1)
		_f_size.append(1.0)
		_f_stage.append(0)
		_f_kind.append("blood")


# ------------------------------------------------------------------ construcción

## Lámina de 1x1 m mirando a +z con una celda del atlas.
func _cell_quad(cell: int) -> ArrayMesh:
	var o := Vector2(cell % 4, floori(cell / 4.0)) * 0.25
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0), Vector3(0.5, -0.5, 0), Vector3(-0.5, -0.5, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([o, o + Vector2(0.25, 0), o + Vector2(0.25, 0.25), o + Vector2(0, 0.25)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _make_mats(k: Array) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for t: float in STAGES:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(ATLAS)
		m.albedo_color = k[0]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = t
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if k[2]:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			m.roughness = 0.45   # húmeda: recoge los brillos de las luces del nivel
			m.metallic_specular = 0.4
			m.emission_enabled = true
			m.emission = (k[0] as Color) * float(k[1])
		out.append(m)
	return out


func _card() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _quads[0]
	mi.top_level = true
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Gota facetada: dos pirámides de 4 caras, larga hacia atrás (la cola) sobre el eje z.
func _make_drops(glow: bool) -> MultiMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := [Vector3(0.5, 0, -0.15), Vector3(0, 0.5, -0.15), Vector3(-0.5, 0, -0.15), Vector3(0, -0.5, -0.15)]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		for tri: Array in [[a, b, Vector3(0, 0, -0.5)], [b, a, Vector3(0, 0, 0.5)]]:
			var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
			if n.dot(tri[0] + tri[1]) < 0.0:
				n = -n
			for v: Vector3 in tri:
				st.set_normal(n)
				st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.roughness = 0.4
		m.emission_enabled = true
		m.emission = Color(0.09, 0.0, 0.0)   # que no se pierdan en los niveles oscuros
	st.set_material(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = MAX_DROPS[2]
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


func _level() -> int:
	return clampi(int(Settings.get_value("effects_level")), 0, 2)


# ------------------------------------------------------------------ piezas básicas

## Una gota o partícula. glow = brillante (chispas, veneno, brasas).
func drop(pos: Vector3, vel: Vector3, col: Color, size: float, life: float, glow := false) -> void:
	var l := 1 if glow else 0
	var i: int = _n[l]
	if i >= MAX_DROPS[_level()]:
		i = randi() % i   # reserva llena: se recicla una cualquiera
	else:
		_n[l] = i + 1
	_p_pos[l][i] = pos
	_p_vel[l][i] = vel
	_p_life[l][i] = life
	_p_size[l][i] = size
	_p_col[l][i] = col


## Lámina que aparece de golpe, crece un poco y se deshace. axis = hacia dónde apunta la
## silueta (+x del dibujo); siempre mira a la cámara.
func flash(kind: String, cells: Array, pos: Vector3, axis: Vector3, size: float, life: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var i := _f_next
	_f_next = (_f_next + 1) % FLASHES
	var z := cam.global_position - pos
	var dist := z.length()
	if dist < 0.05:
		return
	z /= dist
	var x := axis - z * axis.dot(z)
	if x.length() < 0.25:
		# Apunta a la cámara: en pantalla no tiene dirección, se gira al azar.
		x = cam.global_transform.basis.x.rotated(z, randf() * TAU)
		x -= z * x.dot(z)
	x = x.normalized()
	var mi := _flashes[i]
	# De lejos algo más grande (se distingue en combate); pegado a la cara, más pequeño.
	size *= clampf(dist / 14.0, 1.0, 1.7) * clampf(dist / 2.2, 0.4, 1.0)
	mi.mesh = _quads[cells.pick_random()]
	mi.material_override = _mats[kind][0]
	mi.global_transform = Transform3D(Basis(x, z.cross(x), z), pos + z * minf(0.2, dist * 0.2))
	mi.scale = Vector3.ONE * size * 0.6
	mi.visible = true
	_f_age[i] = 0.0
	_f_life[i] = life
	_f_size[i] = size
	_f_stage[i] = 0
	_f_kind[i] = kind


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	_rays += 1
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD))


## Lanza una gota "grande" que mancha la superficie que encuentre: primero en su dirección
## y, si no hay nada cerca, en el suelo de debajo.
func fling(kind: String, from: Vector3, dir: Vector3, size: float, reach := 5.0) -> void:
	if _placed >= STAINS_PER_FRAME or _rays >= RAYS_PER_FRAME:
		return
	dir = dir.normalized()
	var hit := _ray(from, from + dir * reach)
	var travel := reach
	if hit.is_empty():
		var end := from + dir * reach * randf_range(0.25, 0.7)
		travel = from.distance_to(end)
		hit = _ray(end, end + Vector3.DOWN * 5.0)
	if hit.is_empty():
		return
	travel += from.distance_to(hit["position"]) * 0.2
	stain(kind, hit, size, dir, minf(travel / 14.0, 0.4))


## Mancha en una superficie (resultado de un rayo contra el mundo). Tarda `delay` en verse.
func stain(kind: String, hit: Dictionary, size: float, dir := Vector3.ZERO, delay := 0.0) -> void:
	var col: Object = hit.get("collider")
	# Nada de manchas en cosas que se mueven (puertas, plataformas, dianas).
	if not col is StaticBody3D or col is AnimatableBody3D or col.has_method("on_hit"):
		return
	var n: Vector3 = hit["normal"]
	var pos: Vector3 = hit["position"]
	if n.length() < 0.5:
		return
	# Si ya hay una igual casi encima, crece y se renueva en lugar de amontonarse.
	for i in _stains.size():
		if _s_age[i] < STAIN_LIFE and _s_kind[i] == kind and _stains[i].global_position.distance_to(pos) < _s_size[i] * 0.3 and _stains[i].global_transform.basis.z.normalized().dot(n) > 0.9:
			if _s_age[i] >= 0.0 and _s_size[i] < size * 1.8:
				_s_size[i] *= 1.1
				_s_age[i] = 0.05
			return
	var wall := absf(n.y) < 0.35
	var cells := SPLATS
	var x := Vector3.ZERO
	if kind == "scorch":
		cells = SCORCH
	elif kind == "foam":
		cells = FOAM
	elif wall and randf() < 0.6:
		cells = DRIPS
		x = Vector3.UP.cross(n)      # chorretones siempre hacia abajo
	elif randf() < 0.35:
		cells = SPRAYS
		x = dir - n * dir.dot(n)     # llega de lado: mancha alargada en su dirección
	if x.length() < 0.1:
		x = n.cross(Vector3.UP if wall else Vector3.RIGHT).normalized().rotated(n, randf() * TAU)
	x = (x - n * x.dot(n)).normalized()
	var y := n.cross(x)
	# Que no asome por los bordes: si alguna esquina queda en el aire, se hace pequeña.
	if size > 0.3:
		var r := size * 0.36
		for c: Vector3 in [x + y, x - y, -x + y, -x - y]:
			if _rays >= RAYS_PER_FRAME:
				return
			var at := pos + c * r
			var under := _ray(at + n * 0.15, at - n * 0.12)
			if under.is_empty() or (under["normal"] as Vector3).dot(n) < 0.9:
				size = maxf(size * 0.4, 0.2)
				break
	_placed += 1
	stats["stains"] += 1
	var cap: int = MAX_STAINS[_level()]
	var slot := _s_next % cap
	for i in cap:                    # primero una libre; si no, la más vieja
		if _s_age[(slot + i) % cap] == INF:
			slot = (slot + i) % cap
			break
	_s_next = (slot + 1) % cap
	var mi := _stains[slot]
	mi.visible = false
	mi.mesh = _quads[cells.pick_random()]
	mi.material_override = _mats[kind][0]
	mi.global_transform = Transform3D(Basis(x, y, n), pos + n * ((0.04 if wall else LIFT) + 0.0005 * slot))
	_s_age[slot] = -maxf(delay, 0.001)
	_s_stage[slot] = 0
	_s_kind[slot] = kind
	_s_size[slot] = size


func active_stains() -> int:
	var k := 0
	for a in _s_age:
		if a != INF:
			k += 1
	return k


func active_drops() -> int:
	return _n[0] + _n[1]


func clear() -> void:
	_n = [0, 0]
	for l in 2:
		_mm[l].visible_instance_count = 0
	for i in _stains.size():
		_s_age[i] = INF
		_stains[i].visible = false
	for i in FLASHES:
		_f_age[i] = INF
		_flashes[i].visible = false


# ------------------------------------------------------------------ impactos

func _cone(dir: Vector3, spread: float) -> Vector3:
	return (dir + Vector3(randfn(0.0, spread), randfn(0.0, spread), randfn(0.0, spread)) * 0.7).normalized()


## Cantidad con decimales: 0,3 = una de cada tres veces.
func _some(x: float) -> int:
	return floori(x) + (1 if randf() < x - floorf(x) else 0)


func _blood_color() -> Color:
	return Color(0.88, 0.02, 0.03).darkened(randf_range(0.0, 0.45))


## Impacto de un arma en un enemigo. from = de dónde viene el golpe.
func hit(e: Enemy, at: Vector3, from: Vector3, fx: String, res: Dictionary) -> void:
	var p: Dictionary = PROFILES.get(fx, DEFAULT_PROFILE)
	var into := at - from
	into = into.normalized() if into.length() > 0.05 else Vector3.DOWN
	# Contraria al impacto y algo hacia arriba.
	var out := (-into + Vector3.UP * 0.35).normalized()
	var k := Settings.effects_factor()
	var boost := 1.35 if res.get("crit", false) else 1.0
	var vary := randf_range(0.8, 1.25)
	if e.biological:
		stats["blood"] += 1
		_bleed(p, at, into, out, k, vary * boost)
		if e.plated:
			_sparks(at, out, _some(2.0 * k), 6.0)
	else:
		stats["mech"] += 1
		_metal(p, at, into, out, k, vary * boost)
	_signature(p, at, out, k, vary)
	if res.get("killed", false):
		_kill(e, p, into)


func _bleed(p: Dictionary, at: Vector3, into: Vector3, out: Vector3, k: float, vary: float) -> void:
	var speed: float = p["speed"]
	var spread: float = p["spread"]
	var through: float = p["through"]
	var along := Vector3.ZERO
	if p.has("cut"):
		# Corte: lámina curva y sangre que sale despedida siguiendo el filo.
		along = _cut_axis(into)
		flash("blood", SLASH, at, along, float(p["cut"]) * vary, 0.2)
	if float(p["splash"]) > 0.0:
		flash("blood", SPRAYS if randf() < 0.6 else SPLATS, at, _cone(out + along * 0.8, 0.35), float(p["splash"]) * vary * BLOOD_SIZE, randf_range(0.15, 0.24))
		if randf() < through:
			# Sale también por detrás.
			flash("blood", SPRAYS, at + into * 0.4, _cone(into, 0.3), float(p["splash"]) * vary * BLOOD_SIZE, randf_range(0.15, 0.24))
	var count := _some(float(p["drops"]) * k * vary * BLOOD_DROPS)
	for i in count:
		var d := _cone(into * 0.8 + Vector3.UP * 0.2 if randf() < through else out, spread)
		var pos := at
		if p.get("trail", false):
			# Estela: las gotas nacen a lo largo del tajo y siguen su dirección.
			var t := (i + 0.5) / count
			pos += along * (t - 0.5) * float(p["cut"])
			d = (d * 0.5 + along * (0.5 + t)).normalized()
		drop(pos, d * speed * randf_range(0.5, 1.2), _blood_color(), randf_range(0.06, 0.13) * (1.0 + float(p["splash"]) * 0.3), randf_range(0.35, 0.65))
	for i in _some(float(p["stains"]) * k * vary * BLOOD_STAINS):
		var d := _cone(into if randf() < through else out + Vector3.DOWN * 0.6 + along, spread + 0.25)
		fling("blood", at, d, float(p["size"]) * randf_range(0.8, 1.7) * BLOOD_SIZE)


func _metal(p: Dictionary, at: Vector3, into: Vector3, out: Vector3, k: float, vary: float) -> void:
	var speed: float = p["speed"]
	var drops: float = p["drops"]
	if drops <= 0.0:
		return
	var along := Vector3.ZERO
	if p.has("cut"):
		along = _cut_axis(into)
		flash("spark", SLASH, at, along, float(p["cut"]) * vary * 0.85, 0.12)
	flash("spark", BOLTS if randf() < 0.3 else SPRAYS, at, _cone(out + along, 0.4), float(p["splash"]) * vary * 0.85, 0.08)
	_sparks(at, (out + along * 0.7).normalized(), _some(drops * 0.9 * k * vary), speed * 1.7)
	for i in _some(drops * 0.35 * k * vary):
		drop(at, _cone(out, 0.7) * speed * randf_range(0.6, 1.1), Color(0.5, 0.52, 0.56).darkened(randf() * 0.5), randf_range(0.08, 0.16), randf_range(0.4, 0.7))
	for i in _some(drops * 0.3 * k * vary):
		drop(at, _cone(out, 0.5) * speed * 0.6, Color(0.05, 0.04, 0.05), randf_range(0.06, 0.11), randf_range(0.35, 0.55))
	if randf() < 0.12:
		flash("volt", BOLTS, at, out, 0.55 * vary, 0.09)
	for i in _some(float(p["stains"]) * 0.45 * k):
		fling("oil", at, _cone(out + Vector3.DOWN, 0.5), float(p["size"]) * randf_range(0.5, 0.9))


## Dirección del filo: casi horizontal, hacia un lado o hacia el otro.
func _cut_axis(into: Vector3) -> Vector3:
	var side := into.cross(Vector3.UP)
	if side.length() < 0.1:
		side = Vector3.RIGHT
	return (side.normalized() * (1.0 if randf() < 0.5 else -1.0) + Vector3.UP * randf_range(-0.5, 0.5)).normalized()


func _sparks(at: Vector3, out: Vector3, count: int, speed: float) -> void:
	for i in count:
		drop(at, _cone(out, 0.65) * speed * randf_range(0.5, 1.2), Color(1.0, randf_range(0.6, 0.95), 0.35), randf_range(0.03, 0.055), randf_range(0.15, 0.35), true)


func _embers(at: Vector3, count: int, speed: float) -> void:
	for i in count:
		drop(at + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.4), randf_range(-0.3, 0.3)), _cone(Vector3.UP, 0.7) * speed * randf_range(0.6, 1.3), Color(1.0, randf_range(0.25, 0.7), 0.05), randf_range(0.05, 0.09), randf_range(0.3, 0.6), true)


## Lo propio de cada arma, igual en carne que en metal.
func _signature(p: Dictionary, at: Vector3, out: Vector3, k: float, vary: float) -> void:
	if p.has("volt"):
		var s: float = p["volt"]
		flash("volt", BOLTS, at, out, s * vary, 0.16)
		flash("volt", BOLTS, at, -out, s * 0.6, 0.24)
		for i in _some(9.0 * k):
			drop(at, _cone(out, 1.2) * randf_range(5.0, 13.0), Color(0.55, 0.9, 1.0), randf_range(0.035, 0.06), randf_range(0.15, 0.35), true)
	if p.has("fire"):
		_embers(at, _some(float(p["fire"]) * k), 4.5)
	if p.has("burn"):
		flash("fire", SPLATS, at, Vector3.UP, float(p["burn"]) * vary, 0.18)
		flash("scorch", SCORCH, at, out, float(p["burn"]) * 0.7, 0.3)
	if p.has("venom"):
		if int(p["venom"]) > 3:
			flash("venom", SPLATS, at, _cone(out, 0.5), 0.5 * vary, 0.16)
			if randf() < 0.25 * k:
				fling("venom", at, _cone(out + Vector3.DOWN, 0.5), 0.4)
		for i in _some(float(p["venom"]) * k):
			drop(at, _cone(out, 0.8) * randf_range(2.0, 5.5), Color(0.35, 1.0, 0.1).darkened(randf() * 0.35), randf_range(0.05, 0.09), randf_range(0.3, 0.55), true)
	if p.has("foam"):
		var s: float = p["foam"]
		flash("foam", FOAM, at, out, s * vary, 0.18)
		if randf() < 0.6:
			flash("cola", SPLATS, at, out, s * 1.2, 0.14)
		for i in _some(5.0 * s * k):
			var foamy := randf() < 0.45
			drop(at, _cone(out, 0.7) * randf_range(2.5, 6.0), Color(1.0, 0.95, 0.85) if foamy else Color(1.0, 0.45, 0.05), randf_range(0.06, 0.12), randf_range(0.3, 0.55))


## Golpe de gracia: más grande. Los trozos los pone Dismember.
func _kill(e: Enemy, p: Dictionary, into: Vector3) -> void:
	var c := e.global_position + Vector3(0, maxf(e.radius, 0.8), 0)
	var k := Settings.effects_factor()
	var big := clampf(e.radius / 0.55, 0.9, 2.0)
	if p.has("fire") and float(p["drops"]) <= 0.0:
		# Muere quemado: brasas y ceniza, sin charco de sangre.
		flash("fire", SPLATS, c, Vector3.UP, 1.5 * big, 0.25)
		_embers(c, _some(12.0 * k), 6.0)
		fling("scorch", c, Vector3.DOWN, 1.3 * big, 4.0)
		return
	if e.biological:
		flash("blood", SPLATS, c, Vector3.UP, 2.2 * big, 0.28)
		flash("blood", SPRAYS, c, into, 2.0 * big, 0.24)
		for i in _some(40.0 * k):
			drop(c, _cone(Vector3.UP * 0.6 + into * 0.5, 0.9) * randf_range(3.0, 9.0), _blood_color(), randf_range(0.1, 0.22), randf_range(0.5, 0.9))
		fling("blood", c, Vector3.DOWN, 2.6 * big, 4.0)   # charco
		for i in _some(5.0 * k):
			fling("blood", c, _cone(into + Vector3.DOWN * 0.3, 0.7), randf_range(0.9, 1.8), 7.0)
	else:
		flash("spark", BOLTS, c, Vector3.UP, 1.4 * big, 0.14)
		flash("volt", BOLTS, c, Vector3.RIGHT, 1.1 * big, 0.2)
		_sparks(c, Vector3.UP, _some(14.0 * k), 10.0)
		for i in _some(8.0 * k):
			drop(c, _cone(Vector3.UP, 0.9) * randf_range(3.0, 8.0), Color(0.45, 0.47, 0.5).darkened(randf() * 0.5), randf_range(0.12, 0.24), randf_range(0.5, 0.8))
		fling("oil", c, Vector3.DOWN, 1.2 * big, 4.0)


const OIL_COLOR := Color(0.05, 0.04, 0.05)


## Gota que sale de tu propio cuerpo: algo más grande, porque de cerca las gotas se encogen.
func _own_drop(pos: Vector3, vel: Vector3, size: float, life: float) -> void:
	drop(pos, vel, OIL_COLOR.lightened(randf_range(0.0, 0.05)), size, life)


## El jugador recibe un golpe: chorro de aceite hacia delante y a los lados, chispas y manchas.
func player_hit(p: Player, amount: float, from: Vector3) -> void:
	stats["player_oil"] += 1
	var k := Settings.effects_factor()
	var power := clampf(amount / 20.0, 0.25, 1.8)
	var fwd := -p.global_transform.basis.z
	var side := p.global_transform.basis.x
	var chest := p.global_position + Vector3(0, p.camera.position.y * 0.78, 0) + fwd * 0.4
	# Sale por el lado del golpe.
	var to := from - p.global_position
	var lean := clampf(to.normalized().dot(side), -1.0, 1.0) if to.length() > 0.1 else 0.0
	for i in _some(16.0 * power * k):
		var d := (fwd * randf_range(0.5, 1.3) + side * (lean * 0.8 + randf_range(-0.8, 0.8)) + Vector3.UP * randf_range(0.0, 0.7)).normalized()
		_own_drop(chest + side * lean * 0.2, p.velocity * 0.6 + d * randf_range(2.5, 6.5), randf_range(0.09, 0.2), randf_range(0.45, 0.8))
	for i in _some(6.0 * power * k):
		drop(chest + side * lean * 0.25, p.velocity * 0.6 + _cone(fwd + side * lean + Vector3.UP * 0.3, 0.8) * randf_range(4.0, 9.0), Color(1.0, randf_range(0.6, 0.95), 0.35), randf_range(0.04, 0.07), randf_range(0.2, 0.4), true)
	for i in _some(2.4 * power * k):
		fling("oil", chest, _cone(fwd * 0.9 + side * lean * 0.7 + Vector3.DOWN * 0.9, 0.5), randf_range(0.45, 0.95) * (0.8 + power * 0.3), 6.0)


## Goteo cuando queda poca vida.
func player_drip(p: Player, stage: int) -> void:
	stats["player_oil"] += 1
	var fwd := -p.global_transform.basis.z
	var side := p.global_transform.basis.x * (0.28 if randf() < 0.5 else -0.28)
	var at := p.global_position + Vector3(0, p.camera.position.y * 0.62, 0) + fwd * 0.45 + side
	for i in stage:
		_own_drop(at, p.velocity * 0.9 + Vector3(randf_range(-0.4, 0.4), randf_range(-0.6, 0.3), randf_range(-0.4, 0.4)), randf_range(0.1, 0.16), 0.55)
	if randf() < 0.35 + stage * 0.15:
		fling("oil", at, Vector3.DOWN, randf_range(0.22, 0.32) + stage * 0.07, 3.0)


## Destrucción del jugador: reventón de aceite, chispas y charco donde ha caído.
func player_wrecked(p: Player) -> void:
	stats["player_oil"] += 1
	var k := Settings.effects_factor()
	var c := p.global_position + Vector3.UP
	flash("spark", BOLTS, c, Vector3.UP, 1.6, 0.16)
	_sparks(c, Vector3.UP, _some(16.0 * k), 10.0)
	for i in _some(34.0 * k):
		_own_drop(c, _cone(Vector3.UP * 0.7, 0.9) * randf_range(3.0, 8.0), randf_range(0.1, 0.22), randf_range(0.5, 0.9))
	fling("oil", c, Vector3.DOWN, 2.0, 4.0)
	for i in _some(4.0 * k):
		fling("oil", c, _cone(Vector3.DOWN * 0.4, 0.9), randf_range(0.7, 1.3), 6.0)


## Explosiones de Lanzamisiles y Burst Cola: lo que se ve aunque no alcancen a nadie.
func explosion(at: Vector3, fx: String) -> void:
	var k := Settings.effects_factor()
	if fx == "reventon":
		flash("cola", SPLATS, at, Vector3.UP, 2.6, 0.22)
		flash("foam", FOAM, at, Vector3.UP, 2.2, 0.3)
		for i in _some(18.0 * k):
			drop(at, _cone(Vector3.UP * 0.4, 1.2) * randf_range(4.0, 10.0), Color(1.0, 0.95, 0.85) if i % 2 == 0 else Color(1.0, 0.45, 0.05), randf_range(0.1, 0.2), randf_range(0.4, 0.7))
		fling("cola", at, Vector3.DOWN, 1.7, 4.0)
		for i in _some(2.0 * k):
			fling("foam", at, _cone(Vector3.DOWN * 0.3, 1.2), randf_range(0.6, 1.0))
		return
	flash("fire", SPLATS, at, Vector3.UP, 3.2, 0.2)
	flash("spark", SPLATS, at, Vector3.RIGHT, 1.9, 0.12)
	_embers(at, _some(16.0 * k), 9.0)
	fling("scorch", at, Vector3.DOWN, 2.4, 3.0)


## Impacto en el escenario, según el arma.
func world_hit(at: Vector3, normal: Vector3, fx: String) -> void:
	var k := Settings.effects_factor()
	match fx:
		"voltaico":
			flash("volt", BOLTS, at, normal, 1.3, 0.18)
			for i in _some(10.0 * k):
				drop(at, _cone(normal, 0.9) * randf_range(4.0, 11.0), Color(0.55, 0.9, 1.0), randf_range(0.035, 0.06), randf_range(0.15, 0.35), true)
		"cola":
			flash("foam", FOAM, at, normal, 0.35, 0.14)
			for i in _some(3.0 * k):
				drop(at, _cone(normal, 0.7) * randf_range(2.0, 4.5), Color(1.0, 0.45, 0.05), randf_range(0.05, 0.09), randf_range(0.2, 0.4))
		"misiles":
			pass   # la explosión lo tapa
		_:
			flash("spark", SPRAYS, at, normal, 0.35 * randf_range(0.8, 1.3), 0.07)
			_sparks(at, normal, _some(3.0 * k), 6.0)


# ------------------------------------------------------------------ bucle

func _physics_process(_delta: float) -> void:
	_rays = 0
	_placed = 0


func _process(delta: float) -> void:
	if _warm > 0:
		_prewarm()
		delta = 0.0   # compilar alarga el fotograma: si pasara el tiempo, caducarían sin dibujarse
	for l in 2:
		if _n[l] > 0:
			_step_drops(l, delta)
	for i in FLASHES:
		var age := _f_age[i]
		if age == INF:
			continue
		age += delta
		var k := age / _f_life[i]
		if k >= 1.0:
			_f_age[i] = INF
			_flashes[i].visible = false
			continue
		_f_age[i] = age
		_flashes[i].scale = Vector3.ONE * _f_size[i] * (0.6 + 0.4 * (1.0 - (1.0 - k) * (1.0 - k)))
		var s := clampi(int((k - 0.4) / 0.6 * STAGES.size()), 0, STAGES.size() - 1)
		if s != _f_stage[i]:
			_f_stage[i] = s
			_flashes[i].material_override = _mats[_f_kind[i]][s]
	for i in _stains.size():
		var age := _s_age[i]
		if age == INF:
			continue
		var was := age
		age += delta
		_s_age[i] = age
		if age < 0.0:
			continue
		if age > STAIN_LIFE + STAIN_FADE:
			_s_age[i] = INF
			_stains[i].visible = false
			continue
		if was < 0.15:
			# Se extiende de golpe al chocar.
			_stains[i].visible = true
			_stains[i].scale = Vector3.ONE * _s_size[i] * clampf(0.55 + age * 3.5, 0.55, 1.0)
		var s := clampi(int((age - STAIN_LIFE) / STAIN_FADE * STAGES.size()), 0, STAGES.size() - 1) if age > STAIN_LIFE else 0
		if s != _s_stage[i]:
			_s_stage[i] = s
			_stains[i].material_override = _mats[_s_kind[i]][s]


func _step_drops(l: int, delta: float) -> void:
	var pos := _p_pos[l]
	var vel := _p_vel[l]
	var life := _p_life[l]
	var size := _p_size[l]
	var col := _p_col[l]
	var mm := _mm[l]
	var n: int = _n[l]
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.INF
	var fall := (GRAVITY if l == 0 else GRAVITY * 0.55) * delta
	var i := 0
	while i < n:
		life[i] -= delta
		if life[i] <= 0.0:
			# Muerta: la última viva ocupa su sitio.
			n -= 1
			pos[i] = pos[n]
			vel[i] = vel[n]
			life[i] = life[n]
			size[i] = size[n]
			col[i] = col[n]
			continue
		var v := vel[i]
		v.y -= fall
		vel[i] = v
		var p := pos[i] + v * delta
		pos[i] = p
		lo = lo.min(p)
		hi = hi.max(p)
		var sp := maxf(v.length(), 0.01)
		var z := v / sp
		var x := Vector3(z.z, 0, -z.x)
		x = x.normalized() if x.length_squared() > 0.001 else Vector3.RIGHT
		var s := size[i] * minf(life[i] * 6.0, 1.0) * clampf(p.distance_to(eye) / 3.0 - 0.15, 0.0, 1.0)   # no tapan la vista de cerca
		mm.set_instance_transform(i, Transform3D(Basis(x * s, z.cross(x) * s, z * -s * (1.4 + sp * (0.22 if l == 0 else 0.5))), p))
		mm.set_instance_color(i, col[i])
		i += 1
	_n[l] = n
	_p_pos[l] = pos
	_p_vel[l] = vel
	_p_life[l] = life
	_p_size[l] = size
	_p_col[l] = col
	mm.visible_instance_count = n
	if n > 0:
		# Caja ajustada: así cada nube recibe las luces que tiene cerca.
		mm.custom_aabb = AABB(lo - Vector3.ONE, hi - lo + Vector3.ONE * 2.0)


## Repite la preparación con la luz de ShaderWarmup encendida.
func warm_again() -> void:
	_warm = maxi(_warm, 4)


## Dibuja una vez cada tipo de material, minúsculo, durante el fundido de entrada: los
## sombreadores se preparan ahí y no dan un tirón con el primer disparo.
func _prewarm() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_warm -= 1
	var at := cam.global_position - cam.global_transform.basis.z * 0.6
	for kind: String in ["blood", "volt"]:
		flash(kind, SPLATS, at, Vector3.UP, 0.02, 0.05)
	drop(at, Vector3.ZERO, Color.BLACK, 0.002, 0.05)
	drop(at, Vector3.ZERO, Color.BLACK, 0.002, 0.05, true)
