class_name RifleModel
extends RefCounted
## Modelo de un fusil en primera persona: piezas, fogonazo y animaciones (disparo, recarga, sacar el arma).
## Solo es visual: nunca bloquea ni retrasa nada; el tiempo de recarga lo marca Rifle.
##
## El .glb (tools/gen_rifles.py) trae cada pieza en su nodo (cajon, canon, guardamanos, culata, empunadura,
## mira, cargador, cierre, gatillo...) y puntos "ancla_*". Todas comparten un material por arma.

const SCENE := "res://assets/models/rifles/%s.glb"
const TEXTURES := "res://assets/models/rifles/%s_%s.png"

## Momentos de la recarga (1 = fin de la recarga con balas; montar el arma vacía viene después).
const MAG_OUT := 0.20
const MAG_IN := 0.64
const RACK := 1.0
const EMPTY_LENGTH := 1.3

const EQUIP_TIME := 0.32
const FLASH_TIME := 0.045
## Sitio del arma en la mano: un poco girada hacia dentro para que el cañón mire al centro.
const REST := {
	"ak47": Transform3D(Basis(Vector3.UP, 0.055), Vector3(0.0, -0.012, -0.035)),
	"m16": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, -0.012, -0.035)),
	"pistola": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, 0.004, -0.014)),
	"escopeta": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, -0.004, -0.02)),
	"ksg": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, -0.004, -0.02)),
	"kral": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, 0.004, -0.02)),
	"m4": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, -0.004, -0.02)),
	"recortada": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, 0.004, -0.02)),
	"echelon": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, 0.012, -0.014)),
	"vector": Transform3D(Basis(Vector3.UP, 0.05), Vector3(-0.012, 0.004, -0.030)),
	"staccato": Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, 0.012, -0.014)),
}
## El de las armas que no están en la tabla (fusiles y subfusiles).
const REST_COMMON := Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.0, -0.012, -0.035))
## El fusil va más pegado al cuerpo que las demás armas: así la culata queda fuera de la vista.
const HELD := Vector3(-0.025, -0.005, 0.13)
const OWN_LIGHT := {"ak47": 0.22, "m16": 0.35, "pistola": 0.32, "escopeta": 0.4,
	"scar": 0.2, "ksg": 0.25, "recortada": 0.22, "mp7": 0.45, "usc": 0.45, "hk416": 0.32, "vector": 0.10}      # las demás, OWN_LIGHT_COMMON
const OWN_LIGHT_COMMON := 0.4
const BOLT_TRAVEL := {"ak47": 0.07, "m16": 0.055, "pistola": 0.046, "escopeta": 0.062,
	"usc": 0.052, "mp7": 0.040, "hk416": 0.055, "scar": 0.060, "ksg": 0.040, "kral": 0.062, "m4": 0.055, "echelon": 0.036, "staccato": 0.040, "vector": 0.034}

static var _shared_flash: ArrayMesh

var rifle := ""
var body: Node3D                  # se mueve con el retroceso
var parts := {}                   # nombre -> pieza
var anchors := {}                 # hueco -> Node3D
var left_hand := Transform3D()    # mano izquierda, en coordenadas del modelo
var held := HELD
var hand_shift := HELD
var hand_turn := Vector3.ZERO

var _rest: Transform3D
var _home := {}                   # posición original de las piezas móviles
var _flash: MeshInstance3D
var _flash_t := 0.0
var _kick := 0.0
var _flip := 0.045                # radianes que se levanta el cañón con el disparo
var _calm := 1.0                  # rapidez con la que el modelo vuelve de un disparo
var _bolt_speed := 16.0
var _keeps_open := false          # el cierre se queda atrás al vaciarse
var _big := 1.0                   # tamaño del modelo en la mano
var _rock := 0.12                 # giro del cargador al salir
var _push := 0.0
var _side := 0.0
var _bolt := 0.0
var _equip := 0.0
var eye := Vector3.ZERO           # centro de la lente de la mira puesta, en coordenadas del modelo
var eye_basis := Basis()          # giro de la mano que deja el cañón recto con la cámara
var eye_distance := 0.2           # del ojo a la lente, apuntando

var _added: Array[Node] = []      # piezas de los accesorios puestos
var _factory := {}                # pieza sustituida -> su malla de fábrica
var _scope: Array[Node3D] = []    # lo que se esconde al mirar por el ocular
var _lens: MeshInstance3D         # retícula
var _dark: MeshInstance3D         # lente oscura del ocular cuando no se apunta
var _poses: Array = []            # manos: apoyo, cargador, cargador abajo, montar, montar atrás


## Avance de la recarga (0..1, o -1) en los tiempos de arriba.
static func phase(progress: float, empty: bool) -> float:
	return progress * EMPTY_LENGTH if empty else progress


## Un material por arma, guardado con los de Art para que se prepare en la pantalla de carga.
## Con un cosmético (skin), el mismo material con los cambios de su "look".
static func material(p_rifle: String, skin := "") -> StandardMaterial3D:
	var key := "rifle|" + p_rifle + ("|" + skin if skin != "" else "")
	if not Art._cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(TEXTURES % [p_rifle, "color"])
		var orm: Texture2D = load(TEXTURES % [p_rifle, "orm"])
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		# Un poco de luz propia con su mismo color: en los niveles oscuros el arma negra no se veía.
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = OWN_LIGHT.get(p_rifle.trim_prefix("accesorios_"), OWN_LIGHT_COMMON)
		var look: Dictionary = ShopConfig.cosmetic(skin).get("look", {})
		if look.has("texture"):
			m.albedo_texture = load(look["texture"])
			m.emission_texture = m.albedo_texture
		if look.has("tint"):
			m.albedo_color = look["tint"]
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission = look["tint"]
		if look.has("roughness"):
			m.roughness = look["roughness"]
		if look.has("metallic"):
			m.metallic = look["metallic"]
		Art._cache[key] = m
	return Art._cache[key]


static func flash_material() -> StandardMaterial3D:
	if not Art._cache.has("rifle|flash"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_texture = load("res://assets/models/rifles/fogonazo.png")
		Art._cache["rifle|flash"] = m
	return Art._cache["rifle|flash"]


# ------------------------------------------------------------------ accesorios

## Centro y tamaño (m) de la lente, trozo de reticulas.png y distancia del ojo, por mira.
const LENS := {
	"punto_rojo": {"size": Vector2(0.0296, 0.0296), "cell": 0, "eye": 0.17},
	"holografica": {"size": Vector2(0.0375, 0.0345), "cell": 1, "eye": 0.19},
	"microrrojo": {"size": Vector2(0.0224, 0.0194), "cell": 0, "eye": 0.24},
	"telescopica": {"size": Vector2(0.0346, 0.0346), "cell": 2, "eye": 0.106},
	"smile": {"size": Vector2(0.0266, 0.0266), "cell": 4, "eye": 0.17},
}
const RETICLES := "res://assets/models/rifles/reticulas.png"
const CELLS := 5                  # dibujos que hay en reticulas.png

static var _library := {}         # juego -> {"mesh": {nombre: malla}, "points": {nombre: sitio}}


## Juego de accesorios de un arma: el AK-47 y el M16 tienen el suyo; las demás comparten uno.
static func library(p_rifle: String) -> String:
	return p_rifle if p_rifle in AccessoryConfig.BOTH else "comun"


## Modelo de un accesorio en un arma: {"mesh", "material", "own", "points"}. own = tiene la forma y las coordenadas
## de esa arma (nodo "x_<accesorio>" de su modelo o "<accesorio>__<arma>" del juego común); los demás se montan en
## su ancla. form = nombre del modelo, que también llevan sus puntos.
static func piece(p_rifle: String, id: String) -> Dictionary:
	var a: Dictionary = AccessoryConfig.LIST[id]
	if a.has("set"):
		var form: String = a.get("forms", {}).get(p_rifle, id)
		var own_set := accessories(a["set"])
		return {"mesh": own_set["mesh"][form], "material": material("accesorios_" + str(a["set"])), "own": false, "points": own_set["points"], "form": form}
	var lib := accessories(library(p_rifle))
	if (lib["mesh"] as Dictionary).has(id + "__" + p_rifle):
		return {"mesh": lib["mesh"][id + "__" + p_rifle], "material": material("accesorios_comun"), "own": true, "points": {}}
	if (lib["mesh"] as Dictionary).has(id):
		return {"mesh": lib["mesh"][id], "material": material("accesorios_" + library(p_rifle)), "own": false, "points": lib["points"]}
	if not _own.has(p_rifle):
		_own[p_rifle] = {}
		var root: Node3D = (load(SCENE % p_rifle) as PackedScene).instantiate()
		for c in root.get_children():
			if String(c.name).begins_with("x_"):
				_own[p_rifle][String(c.name).trim_prefix("x_")] = (c as MeshInstance3D).mesh
		root.free()
	return {"mesh": _own[p_rifle].get(id), "material": material(p_rifle), "own": true, "points": {}}


static var _own := {}             # arma -> {accesorio: malla propia}


static func accessories(set_name: String) -> Dictionary:
	if not _library.has(set_name):
		var root: Node3D = (load("res://assets/models/rifles/accesorios_%s.glb" % set_name) as PackedScene).instantiate()
		var lib := {"mesh": {}, "points": {}}
		for c in root.get_children():
			if c is MeshInstance3D:
				lib["mesh"][String(c.name)] = (c as MeshInstance3D).mesh
			else:
				lib["points"][String(c.name).trim_prefix("ancla_")] = (c as Node3D).position
		root.free()
		_library[set_name] = lib
	return _library[set_name]


## Carga modelos y materiales antes de jugar, para que ponerlos no dé un tirón.
static func prepare_accessories(p_rifle: String, attached := {}) -> void:
	for slot: String in attached:
		if AccessoryConfig.LIST[attached[slot]].has("set"):
			piece(p_rifle, attached[slot])
	accessories(library(p_rifle))
	material("accesorios_" + library(p_rifle))
	for cell in CELLS:
		lens_material(cell)


static func lens_material(cell: int) -> StandardMaterial3D:
	var key := "rifle|lente%d" % cell
	if not Art._cache.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = load(RETICLES)
		m.uv1_scale = Vector3(1.0 / CELLS, 1, 1)
		m.uv1_offset = Vector3(float(cell) / CELLS, 0, 0)
		Art._cache[key] = m
	return Art._cache[key]


func _attach_mesh(mesh: Mesh, mat: Material, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.layers = (parts["cajon"] as MeshInstance3D).layers
	parent.add_child(mi)
	_added.append(mi)
	return mi


## Monta los accesorios ({hueco: accesorio}) y devuelve a su sitio las piezas de fábrica que ya no se
## sustituyen. Vacío = el fusil original.
func fit(attached: Dictionary) -> void:
	for n in _scope:
		n.visible = true
	for n in _added:
		n.free()
	_added.clear()
	_scope.clear()
	_lens = null
	_dark = null
	for part: String in _factory:
		(parts[part] as MeshInstance3D).mesh = _factory[part]
	_factory.clear()
	eye = Vector3.ZERO
	_flash.position = (anchors["boca"] as Node3D).position
	_build_poses()
	for slot: String in attached:
		var id: String = attached[slot]
		var a: Dictionary = AccessoryConfig.LIST[id]
		if a.get("factory", false):
			continue
		var def := piece(rifle, id)
		var mat: Material = def["material"]
		var at: Vector3 = Vector3.ZERO if def["own"] else (anchors[a["anchor"]] as Node3D).position
		var on_gun := at
		var parent := body
		if (a.get("rides", {}) as Dictionary).has(rifle):
			var ride: String = a["rides"][rifle]
			parent = parts[ride]
			at -= _home[ride]
		for part: String in AccessoryConfig.hidden_parts(id, rifle):
			_factory[part] = (parts[part] as MeshInstance3D).mesh
			(parts[part] as MeshInstance3D).mesh = null
			if part == "cargador":      # se mueve con la recarga: va colgado de la pieza de fábrica
				parent = parts[part]
				at -= _home[part]
		var mi := _attach_mesh(def["mesh"], mat, parent, at)
		if slot == "canon":
			_scope.append(mi)
		var points: Dictionary = def["points"]
		if points.has("boca_" + id):
			_flash.position = on_gun + points["boca_" + id]
		if points.has("mano_" + id):
			_poses[0] = _grip_pose(a["effects"]["hand"], _rest * (on_gun + points["mano_" + id]))
		var form: String = def.get("form", id)
		if points.has("ojo_" + form):
			_fit_sight(id, mi, on_gun + points["ojo_" + form], mat, accessories(library(rifle)))
	left_hand = _poses[0]


func _fit_sight(id: String, mi: MeshInstance3D, at: Vector3, mat: Material, lib: Dictionary) -> void:
	var def: Dictionary = LENS[id]
	eye = _rest * at
	eye_basis = _rest.basis.inverse()
	eye_distance = def["eye"]
	var quad := QuadMesh.new()
	quad.size = def["size"]
	var parent := mi.get_parent() as Node3D
	_lens = _attach_mesh(quad, lens_material(def["cell"]), parent, at if parent == body else at - (_home[String(parent.name)] as Vector3))
	if (lib["mesh"] as Dictionary).has(id + "_ocular"):
		_attach_mesh(lib["mesh"][id + "_ocular"], mat, body, mi.position)
		_dark = _attach_mesh(quad, lens_material(3), body, at)
		_lens.visible = false
		_scope.append_array([mi, parts["canon"], parts["guardamanos"], parts["mira"]])


## La mano izquierda en una empuñadura delantera.
static func _grip_pose(kind: String, at: Vector3) -> Transform3D:
	if kind == "vertical":
		return _hand(at + Vector3(-0.046, 0.0, -0.004), Vector3(-0.55, -0.62, 0.56), Vector3(-1, -0.1, -0.2))
	return _hand(at + Vector3(-0.014, -0.026, 0.0), Vector3(-0.72, -0.50, 0.48), Vector3(-0.25, -1, 0.15))


## Al mirar por el ocular solo se dibuja él: el resto de la mira y la parte de delante del fusil quedan
## detrás de la lente y taparían el blanco.
func look(aim: float) -> void:
	if _dark == null:
		return
	var through := aim > 0.7
	if through == _lens.visible:
		return
	_lens.visible = through
	_dark.visible = not through
	for n in _scope:
		n.visible = not through


func _init(p_rifle: String, root: Node3D) -> void:
	rifle = p_rifle
	_keeps_open = rifle != "ak47"
	_rock = {"ak47": 0.3, "mp7": 0.0, "scar": 0.2}.get(rifle, 0.12)
	_setup()
	hand_shift = held
	_rest = REST.get(rifle, REST_COMMON)
	_rest.basis = _rest.basis.scaled(Vector3.ONE * _big)
	body = (load(SCENE % rifle) as PackedScene).instantiate()
	body.transform = _rest
	root.add_child(body)
	for c in body.get_children():
		if String(c.name).begins_with("x_"):      # accesorio propio: se pone con fit()
			(c as Node3D).visible = false
			c.queue_free()
		elif String(c.name).begins_with("ancla_"):
			anchors[String(c.name).trim_prefix("ancla_")] = c
		elif c is MeshInstance3D:
			parts[String(c.name)] = c
			(c as MeshInstance3D).material_override = material(rifle)
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_home[String(c.name)] = (c as Node3D).position
	_flash = MeshInstance3D.new()
	_flash.mesh = _flash_mesh()
	_flash.material_override = flash_material()
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.position = anchors["boca"].position
	_flash.visible = false
	body.add_child(_flash)
	_build_poses()
	left_hand = _poses[0]


## Ajustes propios de cada modelo, antes de montarlo.
func _setup() -> void:
	pass


## Una estrella de frente y dos lenguas cruzadas a lo largo del cañón. La mitad izquierda de la textura
## es la estrella y la derecha, la lengua.
static func _flash_mesh() -> ArrayMesh:
	if _shared_flash != null:
		return _shared_flash
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads := [
		[Vector3(-0.5, 0.5, -0.02), Vector3(0.5, 0.5, -0.02), Vector3(0.5, -0.5, -0.02), Vector3(-0.5, -0.5, -0.02), 0.0],
		[Vector3(-0.22, 0, 0), Vector3(-0.22, 0, -1.3), Vector3(0.22, 0, -1.3), Vector3(0.22, 0, 0), 0.5],
		[Vector3(0, 0.22, 0), Vector3(0, 0.22, -1.3), Vector3(0, -0.22, -1.3), Vector3(0, -0.22, 0), 0.5]]
	for q: Array in quads:
		var uv := [Vector2(q[4], 0), Vector2(q[4] + 0.5, 0), Vector2(q[4] + 0.5, 1), Vector2(q[4], 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i])
			st.add_vertex(q[i])
	_shared_flash = st.commit()
	return _shared_flash


## Postura de la mano: dónde está la palma, hacia dónde sale el antebrazo y hacia dónde mira el dorso.
static func _hand(at: Vector3, forearm: Vector3, back: Vector3) -> Transform3D:
	var z := forearm.normalized()
	var y := (back - z * back.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), at)


func _build_poses() -> void:
	var hold: Vector3 = _rest * (anchors["mano_izq"].position as Vector3)
	var mag: Vector3 = _rest * (anchors["cargador"].position as Vector3)
	var bolt: Vector3 = _rest * (anchors["expulsion"].position as Vector3)
	var support := _hand(hold + Vector3(-0.012, -0.03, 0.0), Vector3(-0.72, -0.50, 0.48), Vector3(-0.25, -1, -0.1))
	var grab := _hand(mag + Vector3(-0.045, -0.10, -0.02), Vector3(-0.45, -0.60, 0.66), Vector3(-1, -0.1, -0.2))
	var low := _hand(mag + Vector3(-0.16, -0.36, 0.10), Vector3(-0.45, -0.60, 0.66), Vector3(-1, -0.1, -0.2))
	var rack: Transform3D
	var back: Transform3D
	if rifle == "ak47":     # maneta del cierre, a la derecha: la mano pasa por debajo
		rack = _hand(bolt + Vector3(0.03, -0.02, 0.02), Vector3(-0.5, -0.75, 0.45), Vector3(0.6, 0.3, -0.6))
		back = rack.translated(Vector3(0, 0, BOLT_TRAVEL["ak47"]))
	else:                   # palmada en el retén del cierre, a la izquierda
		rack = _hand(bolt + Vector3(-0.115, -0.03, 0.03), Vector3(-0.6, -0.5, 0.62), Vector3(-1, 0.1, -0.1))
		back = rack.translated(Vector3(0.04, 0, 0))
	_poses = [support, grab, low, rack, back]


## Pinta las piezas del fusil con un cosmético ("" = de fábrica). Los accesorios conservan su material.
func paint(skin: String) -> void:
	for part: String in parts:
		(parts[part] as MeshInstance3D).material_override = material(rifle, skin)


func in_view() -> bool:
	return is_instance_valid(body) and body.is_inside_tree()


func eject_point() -> Transform3D:
	return (anchors["expulsion"] as Node3D).global_transform


# ------------------------------------------------------------------ animación

func shoot(flash_size: float, push: float) -> void:
	_kick = 1.0
	_push = push
	_side = randf_range(-1.0, 1.0)
	_bolt = 1.0
	_equip = EQUIP_TIME
	_flash_t = FLASH_TIME
	if is_instance_valid(_flash):
		_flash.visible = _dark == null or _dark.visible   # por el ocular taparía el blanco
		_flash.rotation.z = randf() * TAU
		_flash.scale = Vector3.ONE * flash_size * randf_range(0.8, 1.15)


func tick(delta: float, progress: float, empty: bool, no_ammo: bool) -> void:
	_kick = move_toward(_kick, 0.0, delta * (4.0 + _kick * 12.0) * _calm)
	_bolt = maxf(_bolt - delta * _bolt_speed, 0.0)
	_flash_t -= delta
	if _flash_t <= 0.0:
		_flash.visible = false
	_equip = minf(_equip + delta, EQUIP_TIME)
	# Sacar el arma: sube girada, se pasa un poco y se asienta.
	var e := 1.0 - _equip / EQUIP_TIME
	var swing := e * e
	var settle := sin((1.0 - e) * PI) * e
	var pose := Transform3D(Basis.from_euler(Vector3(-0.55 * swing + 0.07 * settle + _flip * _kick, -0.25 * swing, 0.5 * swing + 0.02 * _side * _kick)),
		Vector3(0, -0.06 * swing, _push * _kick))
	body.transform = pose * _rest
	var t := phase(progress, empty) if progress >= 0.0 else -1.0
	_animate_reload(t, EMPTY_LENGTH if empty else 1.0)
	_animate_action(t, empty, no_ammo)
	(parts["gatillo"] as Node3D).position = (_home["gatillo"] as Vector3) + Vector3(0, 0, 0.003 * _kick)


## Cierre: atrás con cada disparo. Todas menos el AK-47 lo dejan abierto al vaciarse.
func _animate_action(t: float, empty: bool, no_ammo: bool) -> void:
	var open := smoothstep(0.0, 1.0, _bolt)
	if t >= 0.0 and empty:
		if not _keeps_open:
			open = smoothstep(RACK - 0.02, RACK + 0.08, t) * (1.0 - smoothstep(RACK + 0.11, RACK + 0.14, t))
		else:
			open = 1.0 - smoothstep(RACK, RACK + 0.04, t)
	elif no_ammo and _keeps_open:
		open = 1.0
	_offset("cierre", Vector3(0, 0, BOLT_TRAVEL[rifle] * open))


## Camino del cargador al salir (0 = puesto, 1 = abajo del todo).
func _mag_path(out: float) -> Vector3:
	if rifle == "mp7":      # va dentro de la empuñadura: primero sale recto
		return Vector3(0, -0.17, 0.02) * minf(out * 2.0, 1.0) + Vector3(-0.115, -0.10, 0.10) * smoothstep(0.35, 1.0, out)
	return Vector3(-0.115, -0.26, 0.12) * out


func _offset(part: String, by: Vector3) -> void:
	(parts[part] as Node3D).position = (_home[part] as Vector3) + by


## t: momento de la recarga (-1 = no recarga). El cargador sale con la mano, entra otro y, si estaba
## vacío, se monta el arma.
func _animate_reload(t: float, length: float) -> void:
	var mag: MeshInstance3D = parts["cargador"]
	if t < 0.0:
		mag.visible = true
		mag.transform = Transform3D(Basis(), _home["cargador"])
		left_hand = body.transform * _rest.affine_inverse() * (_poses[0] as Transform3D)
		hand_shift = held
		hand_turn = Vector3.ZERO
		return
	var tilt := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(length - 0.18, length, t))
	var hit := maxf(0.0, 1.0 - absf(t - MAG_IN - 0.02) * 16.0) + 0.7 * maxf(0.0, 1.0 - absf(t - RACK - 0.12) * 14.0) * float(length > 1.0)
	hand_turn = Vector3(0.20 * tilt + 0.05 * hit, 0.16 * tilt, -0.42 * tilt)
	hand_shift = held + Vector3(-0.035 * tilt, 0.045 * tilt + 0.012 * hit, 0.02 * tilt)
	# Fuera, abajo y vuelta con otro cargador.
	var out := smoothstep(MAG_OUT, MAG_OUT + 0.18, t) * (1.0 - smoothstep(MAG_IN - 0.18, MAG_IN, t))
	mag.visible = not (t > MAG_OUT + 0.17 and t < MAG_IN - 0.17)
	var pivot := (anchors["cargador"] as Node3D).position
	var rock := Basis(Vector3.RIGHT, _rock * minf(out * 3.0, 1.0))
	mag.transform = Transform3D(rock, pivot - rock * pivot + _mag_path(out))
	var keys := [[0.0, 0], [MAG_OUT - 0.04, 1], [MAG_OUT, 1], [MAG_OUT + 0.18, 2], [MAG_IN - 0.18, 2], [MAG_IN, 1], [MAG_IN + 0.08, 1]]
	if length > 1.0:
		keys.append_array([[RACK - 0.06, 3], [RACK, 3], [RACK + 0.08, 4], [RACK + 0.12, 4], [length - 0.02, 0]])
	else:
		keys.append([0.97, 0])
	left_hand = _poses[0]
	for i in keys.size() - 1:
		if t >= keys[i][0] and t < keys[i + 1][0]:
			left_hand = (_poses[keys[i][1]] as Transform3D).interpolate_with(_poses[keys[i + 1][1]], smoothstep(keys[i][0], keys[i + 1][0], t))
			break
