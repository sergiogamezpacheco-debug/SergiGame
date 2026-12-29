class_name ToxicGas
extends Node3D
## Gas del zombi con traje químico. Un solo nodo por mapa lleva todas las nubes: las que acompañan a un zombi y las
## que se quedan un rato donde ha pasado. Se dibujan juntas, en una sola llamada.
##
## Quien está dentro recibe daño poco a poco, y nunca de más de una nube a la vez: no puede matar de golpe. Las paredes, las
## puertas cerradas y los cristales enteros lo paran. Por las puertas abiertas y las ventanas rotas se cuela a la
## habitación de al lado, cada vez con menos fuerza (ZombieTypes.GAS_THROUGH_OPENINGS y GAS_ROOM_FACTOR).

const BLOBS := 6                  # bocanadas por nube
const TICK := 0.4                 # segundos entre un daño y el siguiente
const HEIGHT := 1.7

const SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying float seed;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	seed = INSTANCE_CUSTOM.x;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	POSITION = PROJECTION_MATRIX * vec4(c + vec3(VERTEX.xy * s, 0.0), 1.0);
}
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	vec2 q = UV * 2.6 + vec2(seed * 17.0 + TIME * 0.12, seed * 9.0 - TIME * 0.17);
	float v = n(q) * 0.65 + n(q * 2.3) * 0.35;
	ALBEDO = COLOR.rgb * (0.72 + v * 0.5);
	ALPHA = COLOR.a * smoothstep(1.0, 0.25, r + (0.5 - v) * 0.55);
}"

static var _instance: ToxicGas

var puffs: Array[Dictionary] = []
var _multi: MultiMesh
var _tick := 0.0
var _seep: Dictionary = {}        # hueco -> segundos hasta la siguiente bocanada
var _spread_t := 0.0


## El gas del mapa donde está este nodo; se crea la primera vez que hace falta.
static func get_for(n: Node) -> ToxicGas:
	if not is_instance_valid(_instance) or not _instance.is_inside_tree():
		_instance = ToxicGas.new()
		n.get_parent().add_child(_instance)
	return _instance


static func current() -> ToxicGas:
	return _instance if is_instance_valid(_instance) else null


func _init() -> void:
	top_level = true
	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	_multi.mesh = quad
	_multi.instance_count = ZombieTypes.GAS_MAX_PUFFS * BLOBS
	_multi.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _multi
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	add_child(mi)


static func radius_for(leak: float) -> float:
	return lerpf(ZombieTypes.GAS_RADIUS_MIN, ZombieTypes.GAS_RADIUS_MAX, leak)


static func dps_for(leak: float) -> float:
	return lerpf(ZombieTypes.GAS_DPS_MIN, ZombieTypes.GAS_DPS_MAX, leak)


## La nube que acompaña al zombi: se renueva en cada paso.
func follow(z: Node3D, at: Vector3, leak: float) -> void:
	for p in puffs:
		if p["owner"] == z.get_instance_id():
			p["pos"] = at
			p["leak"] = leak
			p["age"] = 0.0
			p["check"] = float(p["check"]) - get_physics_process_delta_time()
			if p["check"] <= 0.0:
				p["check"] = 0.25
				_fit(p)
			return
	_add(at, leak, z.get_instance_id())


## Una nube que se queda en el sitio y se va deshaciendo.
func leave(at: Vector3, leak: float) -> void:
	_add(at, leak, 0)


func _add(at: Vector3, leak: float, owner_id: int, power := 1.0, age := 0.0, via: ZombiePortal = null) -> void:
	if puffs.size() >= ZombieTypes.GAS_MAX_PUFFS:
		# Se va la más vieja de las que se han quedado en el suelo.
		for i in puffs.size():
			if puffs[i]["owner"] == 0:
				puffs.remove_at(i)
				break
		if puffs.size() >= ZombieTypes.GAS_MAX_PUFFS:
			return
	var p := {"pos": at, "leak": leak, "age": age, "owner": owner_id, "check": 0.25, "seed": randf(), "reach": [],
		"power": power, "via": via}
	_fit(p)
	puffs.append(p)


## Hasta dónde llega cada bocanada: no asoman al otro lado de una pared.
func _fit(p: Dictionary) -> void:
	var reach: Array = []
	var r := radius_of(p)
	for i in BLOBS:
		var d := _blob_dir(i, p["seed"])
		var far := r * 0.62
		var hit := _first_wall(p["pos"], p["pos"] + d * r)
		if hit < INF:
			far = clampf(hit - r * 0.4, 0.0, far)
		reach.append(far)
	p["reach"] = reach


func _blob_dir(i: int, s: float) -> Vector3:
	var a := TAU * (float(i) / BLOBS + s)
	return Vector3(cos(a), 0, sin(a))


## Metros hasta lo primero que para el gas (INF = nada).
func _first_wall(from: Vector3, to: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, to, WeaponController.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	for i in 3:
		if hit.is_empty() or not hit["collider"] is BarricadePlank:
			break
		q.exclude = q.exclude + [hit["rid"]]      # entre los tablones quedan rendijas
		hit = get_world_3d().direct_space_state.intersect_ray(q)
	var d := from.distance_to(hit["position"]) if not hit.is_empty() else INF
	if not ZombieTypes.GAS_THROUGH_OPENINGS:
		for p in ZombiePortal.all:
			if p.center().distance_squared_to(from) < 25.0 and p.crosses(from, to):
				d = minf(d, Vector2(p.center().x - from.x, p.center().z - from.z).length())
	return d


## Lo que llega de un punto a otro: 0 si hay algo en medio, y menos por cada puerta o ventana que cruza.
func passes(from: Vector3, to: Vector3) -> float:
	if _first_wall(from, to) < INF:
		return 0.0
	var k := 1.0
	for p in ZombiePortal.all:
		if p.center().distance_squared_to(from) < 25.0 and p.crosses(from, to):
			k *= ZombieTypes.GAS_ROOM_FACTOR * _through_planks(p)
	return k


## Los tablones frenan una parte del gas, según cuántos haya.
static func _through_planks(p: ZombiePortal) -> float:
	if p.barricade == null:
		return 1.0
	return lerpf(1.0, ZombieTypes.GAS_PLANK_FACTOR, float(p.barricade.count()) / RefugeConfig.PLANKS)


func radius_of(p: Dictionary) -> float:
	return radius_for(p["leak"]) * lerpf(0.7, 1.0, p["power"])


## El gas que hay junto a un hueco abierto se cuela al otro lado.
func _spread() -> void:
	if not ZombieTypes.GAS_THROUGH_OPENINGS:
		return
	for i in puffs.size():
		var p := puffs[i]
		var power := float(p["power"]) * ZombieTypes.GAS_ROOM_FACTOR
		if power < ZombieTypes.GAS_ROOM_MIN or strength(p) < 0.15:
			continue
		var at: Vector3 = p["pos"]
		for g in ZombiePortal.all:
			var c := g.center()
			if g == p["via"] or not g.lets_gas() or float(_seep.get(g, 0.0)) > 0.0 or absf(at.y - c.y) > 2.0 or Vector2(at.x - c.x, at.z - c.z).length() > radius_of(p):
				continue
			var there := g.far_end(at) + Vector3(0, 1.0, 0)
			if there.y < c.y - 2.0:
				there.y = c.y          # ventana alta: sale a su altura, no aparece en la calle
			if passes(at, c + Vector3(0, 1.2 if not g.is_window else 0.7, 0)) <= 0.0:
				continue
			_seep[g] = ZombieTypes.GAS_SEEP_EVERY
			_add(there, p["leak"], 0, power * _through_planks(g), p["age"], g)
			break


## Fuerza de una nube: entera mientras acompaña y cada vez menor al quedarse atrás o al cambiar de habitación.
func strength(p: Dictionary) -> float:
	return float(p["power"]) * (1.0 - smoothstep(0.35, 1.0, float(p["age"]) / ZombieTypes.GAS_LIFE))


## Daño por segundo en un punto: el de la nube más fuerte, sin sumar.
func dps_at(at: Vector3) -> float:
	var best := 0.0
	for p in puffs:
		var d: Vector3 = at - p["pos"]
		if absf(d.y) > HEIGHT or Vector2(d.x, d.z).length() > radius_of(p):
			continue
		var s := dps_for(p["leak"]) * strength(p)
		if s > best:
			best = maxf(best, s * passes(p["pos"], at))
	return best


func _physics_process(delta: float) -> void:
	for i in range(puffs.size() - 1, -1, -1):
		var p := puffs[i]
		p["age"] += delta
		if p["owner"] != 0 and p["age"] > 0.2:
			p["owner"] = 0            # el zombi ya no está: la nube se queda y se deshace
		if p["age"] > ZombieTypes.GAS_LIFE:
			puffs.remove_at(i)
	for g: ZombiePortal in _seep:
		_seep[g] = float(_seep[g]) - delta
	_spread_t += delta
	if _spread_t > 0.3:
		_spread_t = 0.0
		_spread()
	_tick += delta
	if _tick >= TICK:
		_tick = 0.0
		if not puffs.is_empty() and NetSession.authority():
			for t in Zombie.targets_in(get_tree()):
				var dps := dps_at(Zombie.chest(t))
				if dps > 0.0:
					t.call("take_damage", dps * TICK, t.global_position)
	_draw_puffs()


func _draw_puffs() -> void:
	var n := 0
	var now := Time.get_ticks_msec() * 0.001
	for p in puffs:
		var s := strength(p)
		var r := radius_of(p)
		var a := lerpf(0.26, 0.46, p["leak"]) * s
		for i in BLOBS:
			var w := sin(now * 0.8 + i * 1.7 + float(p["seed"]) * 9.0)
			var at: Vector3 = p["pos"] + _blob_dir(i, p["seed"]) * float(p["reach"][i]) + Vector3(0, -0.55 + (i % 3) * 0.5 + w * 0.12, 0)
			var size := r * (1.0 + 0.12 * w)
			_multi.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
			_multi.set_instance_color(n, Color(0.34, 0.39, 0.10, a))
			_multi.set_instance_custom_data(n, Color(fposmod(float(p["seed"]) + i * 0.137, 1.0), 0, 0, 0))
			n += 1
	_multi.visible_instance_count = n


func clear() -> void:
	puffs.clear()
	_seep.clear()
	_multi.visible_instance_count = 0
