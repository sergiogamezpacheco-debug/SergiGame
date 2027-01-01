class_name ProtagonistModel
extends Node3D
## Protagonista: el soldado robot de la referencia de Sergio, con piezas rígidas articuladas
## (mallas en ProtagonistMesh). Mide 1,8 m y mira a -Z.
##
## Cada pose da los ángulos de todas las articulaciones y el cuerpo va hacia ellos con suavidad, así
## que cualquier acción se encadena con la siguiente. Con los pies en el suelo, la altura de la
## cadera se calcula para que las suelas toquen el suelo.
##
## Dos usos: de cuerpo entero (menú y pedestal de Ceniza-4, showcase = true) y en primera persona
## (FirstPersonBody), donde solo se ven tronco y piernas.
##
## Ángulos en radianes. x: + lleva brazos y piernas hacia delante, + levanta la cabeza y la punta del
## pie, y - inclina el tronco hacia delante. z: + hacia su derecha.

const POSES := ["idle", "run", "jump", "double_jump", "fall", "land", "slide", "wallrun", "hurt"]
const HIP_Y := 0.93
const JOINTS := ["torso", "head", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r"]
const PIVOTS := {
	"torso": ["hips", Vector3(0, 0.07, 0)], "head": ["torso", Vector3(0, 0.5, 0.005)],
	"arm_l": ["torso", Vector3(-0.232, 0.42, 0)], "arm_r": ["torso", Vector3(0.232, 0.42, 0)],
	"fore_l": ["arm_l", Vector3(0, -0.262, 0)], "fore_r": ["arm_r", Vector3(0, -0.262, 0)],
	"hand_l": ["fore_l", Vector3(0, -0.262, 0)], "hand_r": ["fore_r", Vector3(0, -0.262, 0)],
	"leg_l": ["hips", Vector3(-0.108, -0.04, 0)], "leg_r": ["hips", Vector3(0.108, -0.04, 0)],
	"shin_l": ["leg_l", Vector3(0, -0.35, 0)], "shin_r": ["leg_r", Vector3(0, -0.35, 0)],
	"foot_l": ["shin_l", Vector3(0, -0.44, 0)], "foot_r": ["shin_r", Vector3(0, -0.44, 0)],
}
const SOLE := [Vector3(0, -0.1, 0.06), Vector3(0, -0.1, -0.13)]   # talón y punta
## Telas que cuelgan por detrás: dónde, cuánto miden y a qué distancia del eje queda su espalda (arriba y por metro de caída).
const HANGING := {
	"payaso": {"at": Vector3(0, -0.01, 0.122), "length": 0.68, "back": 0.0, "flare": 0.13},
	"peaky": {"at": Vector3.ZERO, "length": 0.54, "back": 0.125, "flare": 0.16},
}
const FLIP_TIME := 0.45      # voltereta del doble salto
const LAND_TIME := 0.7
const HURT_TIME := 0.6

var showcase := false
var skin := ""                # aspecto (ProtagonistMesh.part); se cambia con set_skin()
var first_person := false    # sin cabeza, brazos ni antena
var pose := "idle"
var heat := 0.0              # 0..1: las luces suben con los impulsos
var stride_speed := 1.6      # ciclos por segundo al correr
var stride_scale := 1.0      # amplitud del paso (caminar < correr)
var wall_side := -1.0        # -1 = pared a su izquierda, 1 = a su derecha
var dodge_side := 1.0        # -1 = esquiva a su izquierda, 1 = a su derecha
var phase := 0.0             # ciclo de carrera (0..1)
var pose_time := 0.0         # segundos en la pose actual
var hips: Node3D
var joints := {}             # nombre -> Node3D

var _light: StandardMaterial3D
var _parts := {}             # nombre -> malla
var _antenna: Node3D
var _oil: CPUParticles3D
var _t := 0.0
var _show := 0
var _sway := Vector2.ZERO    # muelle de la antena
var _sway_v := Vector2.ZERO
var _last_lean := Vector2.ZERO
var _cur := {}               # nombre -> Vector3 actual
var _hip_rot := Vector3.ZERO
var _hip_off := Vector3.ZERO
var _ground := 1.0           # 1 = pies apoyados, 0 = en el aire


func _ready() -> void:
	_light = ProtagonistMesh.light_material()
	hips = Node3D.new()
	hips.position.y = HIP_Y
	add_child(hips)
	_part(hips, "hips")
	for j: String in JOINTS:
		var spec: Array = PIVOTS[j]
		var n := Node3D.new()
		n.position = spec[1]
		(hips if spec[0] == "hips" else joints[spec[0]] as Node3D).add_child(n)
		joints[j] = n
		_cur[j] = Vector3.ZERO
		if first_person and (j == "head" or j.begins_with("arm") or j.begins_with("fore") or j.begins_with("hand")):
			continue
		_part(n, j)
	if not first_person:
		_antenna = Node3D.new()
		joints["torso"].add_child(_antenna)
		_part(_antenna, "antenna")
		_place_antenna()
	advance(0.0, true)


func _part(parent: Node3D, part: String) -> void:
	_parts[part] = ProtagonistMesh.instance(parent, part, _light, skin)


## La antena va en la espalda; el unicornio lleva en su lugar la cola, detrás del cinturón, el reactor la tela, delante, y el payaso
## y el Peaky sus faldones (HANGING). El alien no lleva nada.
func _place_antenna() -> void:
	if _antenna:
		match skin:
			"unicornio": _antenna.position = Vector3(0, -0.02, 0.125)
			"reactor": _antenna.position = Vector3(-0.08, -0.012, -0.112)
			"payaso", "peaky": _antenna.position = HANGING[skin]["at"]
			_: _antenna.position = Vector3(0.115, 0.42, 0.17)
		_antenna.rotation = Vector3.ZERO


## Cambia el aspecto sin tocar la postura ni la animación.
func set_skin(p_skin: String) -> void:
	if p_skin == skin:
		return
	skin = p_skin
	for part: String in _parts:
		ProtagonistMesh.dress(_parts[part], part, _light, skin)
	_place_antenna()


## Cambia de pose. t = punto de partida del ciclo de carrera (0..1).
func set_pose(p: String, t := -1.0) -> void:
	if t >= 0.0:
		phase = t
	if p != pose or p in ["double_jump", "land", "hurt"]:
		pose_time = 0.0
		if p == "hurt" and is_inside_tree() and not first_person:
			_spurt()
	pose = p


func _process(delta: float) -> void:
	if first_person:
		return    # lo mueve FirstPersonBody
	if showcase:
		if pose_time > (1.4 if pose in ["double_jump", "land", "hurt"] else 2.4):
			_show = (_show + 1) % POSES.size()
			set_pose(POSES[_show])
		rotation.y += delta * 0.3
		heat = 1.0 if pose in ["slide", "wallrun"] else 0.1
	advance(delta)


## Avanza la animación. snap = colocarse de golpe.
func advance(delta: float, snap := false) -> void:
	_t += delta
	pose_time += delta
	if pose in ["run", "wallrun", "crouch"]:
		phase = fposmod(phase + delta * stride_speed, 1.0)
	var g := _targets()
	if first_person and g.has("torso"):
		# Desde dentro el tronco va casi recto: echado hacia delante taparía la vista.
		var lean: Vector3 = g["torso"]
		g["torso"] = Vector3(maxf(lean.x, 0.04), lean.y * 0.4, lean.z)
	var k := 1.0 if snap else 1.0 - exp(-delta * float(g.get("rate", 14.0)))
	for j: String in JOINTS:
		_cur[j] = (_cur[j] as Vector3).lerp(g.get(j, Vector3.ZERO), k)
		(joints[j] as Node3D).rotation = _cur[j]
	_hip_rot = _hip_rot.lerp(g.get("hips", Vector3.ZERO), k)
	_hip_off = _hip_off.lerp(g.get("off", Vector3.ZERO), k)
	_ground = lerpf(_ground, 0.0 if g.get("air", false) else 1.0, k)
	hips.rotation = _hip_rot + Vector3(g.get("flip", 0.0), 0, 0)
	hips.position = Vector3.ZERO
	hips.position = Vector3(_hip_off.x, lerpf(HIP_Y, -_lowest_sole(), _ground) + _hip_off.y, _hip_off.z)
	_step_antenna(delta)
	var glow := lerpf(_light.albedo_color.r, 1.0 + heat * 0.9 + sin(_t * 2.2) * 0.08, minf(delta * 6.0, 1.0) if not snap else 1.0)
	_light.albedo_color = Color(glow, glow, glow)


func _lowest_sole() -> float:
	var low := INF
	for s in ["l", "r"]:
		var t: Transform3D = hips.transform * (joints["leg_" + s] as Node3D).transform * (joints["shin_" + s] as Node3D).transform * (joints["foot_" + s] as Node3D).transform
		for p: Vector3 in SOLE:
			low = minf(low, (t * p).y)
	return low


## La antena se queda atrás con los movimientos bruscos y vuelve oscilando.
func _step_antenna(delta: float) -> void:
	if _antenna == null or delta <= 0.0:
		return
	var lean := Vector2(_hip_rot.x + (_cur["torso"] as Vector3).x + hips.position.y * 1.5, _hip_rot.z + (_cur["torso"] as Vector3).z)
	var push := (lean - _last_lean).clamp(Vector2(-0.3, -0.3), Vector2(0.3, 0.3))
	_last_lean = lean
	var d := minf(delta, 0.033)
	_sway_v += -push * 14.0 - _sway * 160.0 * d - _sway_v * 5.0 * d
	_sway = (_sway + _sway_v * d).clamp(Vector2(-0.35, -0.35), Vector2(0.35, 0.35))
	if skin == "unicornio":
		# La cola cuelga a plomo aunque el tronco se incline, ondea al correr y se levanta si la cadera baja.
		var lift := clampf((HIP_Y - 0.06 - hips.position.y) * 1.9, 0.0, 1.25) + (0.4 if pose in ["run", "wallrun"] else 0.0)
		var want := Vector3(-lean.x + hips.position.y * 1.5 - lift + _sway.x * 1.6 + sin(_t * 1.7) * 0.03, 0, -lean.y + _sway.y * 1.6 + sin(_t * 1.1) * 0.05)
		_antenna.rotation = _antenna.rotation.lerp(want, minf(d * 12.0, 1.0))
		return
	if skin == "reactor":
		# La tela cuelga a plomo y el muslo izquierdo la empuja hacia delante; así no la atraviesa.
		var thigh := _hip_rot.x + (_cur["leg_l"] as Vector3).x
		var hang := maxf(thigh, 0.0) * 1.04 + 0.05 + sin(_t * 1.6) * 0.025
		var to := Vector3(hang - lean.x + hips.position.y * 1.5 + _sway.x * 0.8, 0, -lean.y + _sway.y + sin(_t * 1.1) * 0.03)
		_antenna.rotation = _antenna.rotation.lerp(to, minf(d * 22.0, 1.0))
		return
	if HANGING.has(skin):
		var lift := _clear_legs(HANGING[skin]) + (0.12 if pose in ["run", "wallrun"] else 0.0)
		# Agachado o deslizándose no cabe de pie: se tumba hacia atrás para no hundirse en el suelo.
		var high := (hips.transform * (joints["torso"] as Node3D).transform * _antenna.position).y
		if _ground > 0.5:
			lift = maxf(lift, acos(clampf((high - 0.03) / float(HANGING[skin]["length"]), 0.05, 1.0)))
		var goal := Vector3(-lift - _hip_rot.x - (_cur["torso"] as Vector3).x + _sway.x * 0.8 + sin(_t * 1.5) * 0.02, 0, -lean.y + _sway.y * 0.8 + sin(_t * 1.1) * 0.02)
		_antenna.rotation = _antenna.rotation.lerp(goal, minf(d * 20.0, 1.0))
		return
	_antenna.rotation = Vector3(0.12 + _sway.x, 0, 0.1 + _sway.y)


## Cuánto hay que levantar la tela hacia atrás para que no la atraviesen rodillas, tobillos ni talones.
func _clear_legs(cloth: Dictionary) -> float:
	var turn := Basis.from_euler(_hip_rot)
	var pivot := turn * ((joints["torso"] as Node3D).transform * (cloth["at"] as Vector3))
	var lift := 0.0
	for s: String in ["l", "r"]:
		var knee: Transform3D = (joints["leg_" + s] as Node3D).transform * (joints["shin_" + s] as Node3D).transform
		var foot: Transform3D = knee * (joints["foot_" + s] as Node3D).transform
		for p: Vector3 in [knee.origin, knee * Vector3(0, -0.2, 0.05), foot.origin, foot * Vector3(0, -0.06, 0.06)]:
			var q := turn * p - pivot
			var far := Vector2(q.z, q.y).length()
			if q.z > 0.0 and far < float(cloth["length"]) + 0.05:
				lift = maxf(lift, atan2(q.z + 0.07, -q.y) - atan2(float(cloth["back"]) + float(cloth["flare"]) * far, far))
	return clampf(lift, 0.0, 1.5)


# ------------------------------------------------------------------ poses

## Paso de carrera de una pierna en el punto p del ciclo: [cadera, rodilla, tobillo].
func _stride(p: float) -> Vector3:
	var a := p * TAU
	var thigh := 0.22 + sin(a) * 0.86 * stride_scale
	# La rodilla se dobla mientras la pierna pasa hacia delante y se estira para pisar.
	var knee := -0.22 - pow(maxf(cos(a - 0.35), 0.0), 1.3) * 1.55 * stride_scale
	# El pie pisa plano y empuja con la punta al quedarse atrás.
	var ankle := lerpf(-(thigh + knee) * 0.55, -0.55, maxf(-sin(a), 0.0) * 0.6 * stride_scale)
	return Vector3(thigh, knee, ankle)


func _run_legs(g: Dictionary) -> void:
	var l := _stride(phase)
	var r := _stride(fposmod(phase + 0.5, 1.0))
	g["leg_l"] = Vector3(l.x, 0, 0)
	g["shin_l"] = Vector3(l.y, 0, 0)
	g["foot_l"] = Vector3(l.z, 0, 0)
	g["leg_r"] = Vector3(r.x, 0, 0)
	g["shin_r"] = Vector3(r.y, 0, 0)
	g["foot_r"] = Vector3(r.z, 0, 0)


func _targets() -> Dictionary:
	var s := sin(phase * TAU)
	match pose:
		"run":
			var g := {
				"rate": 30.0,
				"hips": Vector3(-0.1, s * 0.16, -s * 0.05), "torso": Vector3(-0.24, -s * 0.36, s * 0.06),
				"head": Vector3(0.24, s * 0.18, 0),
				"arm_l": Vector3(-s * 0.95 + 0.1, 0, -0.16), "arm_r": Vector3(s * 0.95 + 0.1, 0, 0.16),
				"fore_l": Vector3(1.35 - s * 0.25, 0, 0), "fore_r": Vector3(1.35 + s * 0.25, 0, 0),
				# Fase de vuelo: los dos pies dejan el suelo entre paso y paso.
				"off": Vector3(0, absf(s) * 0.055 * stride_scale, 0),
			}
			_run_legs(g)
			return g
		"jump":
			return {
				"air": true, "rate": 16.0, "off": Vector3(0, 0.12, 0),
				"hips": Vector3(-0.06, 0.12, 0), "torso": Vector3(0.1, -0.2, 0), "head": Vector3(0.22, 0, 0),
				"arm_l": Vector3(-0.75, 0, -0.55), "fore_l": Vector3(0.7, 0, 0),
				"arm_r": Vector3(1.15, 0, 0.4), "fore_r": Vector3(1.25, 0, 0),
				"leg_l": Vector3(1.35, 0, 0), "shin_l": Vector3(-1.75, 0, 0), "foot_l": Vector3(-0.35, 0, 0),
				"leg_r": Vector3(-0.32, 0, 0), "shin_r": Vector3(-0.4, 0, 0), "foot_r": Vector3(-0.7, 0, 0),
			}
		"double_jump":
			# Voltereta hacia delante hecho un ovillo y, al salir, piernas abiertas.
			var u := clampf(pose_time / FLIP_TIME, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			if u < 0.8:
				return {
					"air": true, "rate": 22.0, "off": Vector3(0, 0.3, 0), "flip": -TAU * e,
					"torso": Vector3(-0.75, 0, 0), "head": Vector3(-0.45, 0, 0),
					"arm_l": Vector3(1.0, 0, -0.25), "fore_l": Vector3(1.5, 0, 0), "arm_r": Vector3(1.0, 0, 0.25), "fore_r": Vector3(1.5, 0, 0),
					"leg_l": Vector3(1.9, 0, -0.1), "shin_l": Vector3(-2.15, 0, 0), "foot_l": Vector3(-0.4, 0, 0),
					"leg_r": Vector3(1.75, 0, 0.1), "shin_r": Vector3(-2.15, 0, 0), "foot_r": Vector3(-0.4, 0, 0),
				}
			return {
				"air": true, "rate": 12.0, "off": Vector3(0, 0.2, 0), "flip": -TAU * e,
				"torso": Vector3(0.12, 0.15, 0), "head": Vector3(0.05, 0, 0),
				"arm_l": Vector3(0.9, 0, -1.3), "fore_l": Vector3(0.5, 0, 0), "arm_r": Vector3(0.7, 0, 1.3), "fore_r": Vector3(0.5, 0, 0),
				"leg_l": Vector3(-0.45, 0, -0.12), "shin_l": Vector3(-0.75, 0, 0), "foot_l": Vector3(-0.6, 0, 0),
				"leg_r": Vector3(1.0, 0, 0.12), "shin_r": Vector3(-1.1, 0, 0), "foot_r": Vector3(-0.2, 0, 0),
			}
		"fall":
			# Cae mirando al suelo: brazos abiertos buscando equilibrio y piernas pedaleando.
			var w := sin(_t * 9.0)
			var w2 := sin(_t * 7.3 + 1.0)
			return {
				"air": true, "rate": 10.0, "off": Vector3(0, 0.1, 0),
				"hips": Vector3(-0.12, 0, w2 * 0.05), "torso": Vector3(-0.16, w * 0.06, 0), "head": Vector3(-0.35, 0, 0),
				"arm_l": Vector3(0.35 + w * 0.16, 0, -1.55 - w2 * 0.16), "fore_l": Vector3(0.5 + w2 * 0.15, 0, 0),
				"arm_r": Vector3(0.35 - w * 0.16, 0, 1.55 - w2 * 0.16), "fore_r": Vector3(0.5 - w2 * 0.15, 0, 0),
				"leg_l": Vector3(0.75 + w * 0.2, 0, -0.1), "shin_l": Vector3(-1.05 - w * 0.15, 0, 0), "foot_l": Vector3(-0.35, 0, 0),
				"leg_r": Vector3(0.05 - w * 0.2, 0, 0.1), "shin_r": Vector3(-0.75 + w * 0.15, 0, 0), "foot_r": Vector3(-0.45, 0, 0),
			}
		"land":
			# Encaja el golpe en cuclillas con el puño en el suelo y se levanta.
			if pose_time < LAND_TIME * 0.55:
				return {
					"rate": 26.0,
					"hips": Vector3(-0.3, 0, 0), "torso": Vector3(-0.55, 0.3, 0.12), "head": Vector3(0.65, -0.2, 0),
					"arm_l": Vector3(-0.95, 0, -0.75), "fore_l": Vector3(0.5, 0, 0),
					"arm_r": Vector3(0.95, 0, 0.12), "fore_r": Vector3(0.12, 0, 0),
					"leg_l": Vector3(1.95, 0, -0.22), "shin_l": Vector3(-2.05, 0, 0), "foot_l": Vector3(0.4, 0, 0),
					"leg_r": Vector3(0.75, 0, 0.18), "shin_r": Vector3(-2.2, 0, 0), "foot_r": Vector3(0.9, 0, 0),
				}
			return _idle(8.0)
		"crouch":
			# Rodillas dobladas y pasos cortos; parado, stride_speed es 0 y se queda quieto.
			var step := s * minf(stride_speed, 1.0) * 0.32
			return {
				"rate": 14.0,
				"hips": Vector3(-0.16, 0, 0), "torso": Vector3(-0.3, 0, 0), "head": Vector3(0.36, 0, 0),
				"arm_l": Vector3(0.5, 0, -0.12), "fore_l": Vector3(1.2, 0, 0), "arm_r": Vector3(0.5, 0, 0.12), "fore_r": Vector3(1.2, 0, 0),
				"leg_l": Vector3(1.55 + step, 0, -0.14), "shin_l": Vector3(-1.95 - step * 0.4, 0, 0), "foot_l": Vector3(0.5, 0, 0),
				"leg_r": Vector3(0.85 - step, 0, 0.14), "shin_r": Vector3(-1.95 + step * 0.4, 0, 0), "foot_r": Vector3(0.75, 0, 0),
			}
		"slide":
			# Echado hacia atrás, pierna derecha por delante y mano izquierda rozando el suelo.
			var j := sin(_t * 40.0) * 0.012
			return {
				"rate": 18.0,
				"hips": Vector3(0.62 + j, 0.12, 0.06), "torso": Vector3(-0.1, -0.25, -0.12), "head": Vector3(-0.42, 0.15, 0),
				"arm_l": Vector3(-0.8, 0, -0.45), "fore_l": Vector3(0.35, 0, 0), "hand_l": Vector3(-0.4, 0, 0),
				"arm_r": Vector3(0.75, 0, 0.3), "fore_r": Vector3(1.0, 0, 0),
				"leg_l": Vector3(0.5, 0, -0.9), "shin_l": Vector3(-2.6, 0, 0), "foot_l": Vector3(-0.9, 0, 0),
				"leg_r": Vector3(0.78 + j, 0, 0.05), "shin_r": Vector3(-0.05, 0, 0), "foot_r": Vector3(0.05, 0, 0),
			}
		"wallrun":
			# Corre inclinado, con la mano del lado de la pared apoyada en ella.
			var near := "l" if wall_side < 0.0 else "r"
			var far := "r" if wall_side < 0.0 else "l"
			var g := {
				"rate": 30.0,
				"hips": Vector3(-0.1, s * 0.14, wall_side * 0.36), "torso": Vector3(-0.2, -s * 0.24, wall_side * -0.08),
				"head": Vector3(0.18, wall_side * 0.1, wall_side * -0.2),
				"arm_" + near: Vector3(0.35, 0, wall_side * 1.35), "fore_" + near: Vector3(0.45, 0, 0), "hand_" + near: Vector3(0, 0, wall_side * 0.5),
				"arm_" + far: Vector3((s if wall_side < 0.0 else -s) * 0.9 + 0.1, 0, wall_side * -0.35), "fore_" + far: Vector3(1.25, 0, 0),
				"off": Vector3(0, absf(s) * 0.05, 0),
			}
			_run_legs(g)
			return g
		"dodge":
			# Zancada lateral: una pierna se lanza al lado y la otra empuja estirada. Solo en partida.
			var lead := "r" if dodge_side > 0.0 else "l"
			var push := "l" if dodge_side > 0.0 else "r"
			return {
				"rate": 34.0,
				"hips": Vector3(-0.12, 0, dodge_side * -0.22), "torso": Vector3(-0.12, 0, dodge_side * -0.12), "head": Vector3(0.1, 0, dodge_side * 0.2),
				"arm_l": Vector3(0.3, 0, -0.8), "fore_l": Vector3(0.8, 0, 0), "arm_r": Vector3(0.3, 0, 0.8), "fore_r": Vector3(0.8, 0, 0),
				"leg_" + lead: Vector3(0.75, 0, dodge_side * 0.75), "shin_" + lead: Vector3(-0.95, 0, 0), "foot_" + lead: Vector3(0.1, 0, dodge_side * -0.3),
				"leg_" + push: Vector3(0.1, 0, dodge_side * -0.5), "shin_" + push: Vector3(-0.2, 0, 0), "foot_" + push: Vector3(-0.3, 0, dodge_side * 0.3),
			}
		"hurt":
			if pose_time < HURT_TIME * 0.5:
				return {
					"rate": 28.0,
					"hips": Vector3(0.16, 0.25, 0), "torso": Vector3(0.32, 0.5, 0.12), "head": Vector3(-0.3, -0.3, 0.2),
					"arm_l": Vector3(0.95, 0, 0.3), "fore_l": Vector3(1.5, 0, 0),
					"arm_r": Vector3(-0.5, 0, 0.9), "fore_r": Vector3(0.6, 0, 0),
					"leg_l": Vector3(0.45, 0, -0.08), "shin_l": Vector3(-0.35, 0, 0), "foot_l": Vector3(-0.1, 0, 0),
					"leg_r": Vector3(-0.35, 0, 0.12), "shin_r": Vector3(-0.35, 0, 0), "foot_r": Vector3(0.5, 0, 0),
				}
			# Encorvado, tapándose la fuga con la mano.
			return {
				"rate": 7.0,
				"hips": Vector3(-0.08, 0.1, 0), "torso": Vector3(-0.3 + sin(_t * 3.0) * 0.03, 0.12, 0.05), "head": Vector3(0.05, 0, 0.05),
				"arm_l": Vector3(0.75, 0, 0.32), "fore_l": Vector3(1.55, 0, 0.25),
				"arm_r": Vector3(0.05, 0, 0.12), "fore_r": Vector3(0.3, 0, 0),
				"leg_l": Vector3(0.38, 0, -0.08), "shin_l": Vector3(-0.55, 0, 0), "foot_l": Vector3(0.2, 0, 0),
				"leg_r": Vector3(-0.05, 0, 0.1), "shin_r": Vector3(-0.4, 0, 0), "foot_r": Vector3(0.45, 0, 0),
			}
	return _idle(9.0)


## Reposo: respira, cambia el peso y mira a los lados.
func _idle(rate: float) -> Dictionary:
	var br := sin(_t * 1.7)
	var shift := sin(_t * 0.55)
	var gaze := clampf(sin(_t * 0.42) * 2.2, -1.0, 1.0)
	return {
		"rate": rate, "off": Vector3(shift * 0.012, 0, 0),
		"hips": Vector3(0, 0.12, shift * 0.02), "torso": Vector3(0.015 * br - 0.02, -0.08, -shift * 0.03),
		"head": Vector3(0.02 - 0.02 * br, gaze * 0.28, 0),
		"arm_l": Vector3(0.04 + 0.015 * br, 0, -0.13 - 0.012 * br), "arm_r": Vector3(-0.06 + 0.015 * br, 0, 0.17 + 0.012 * br),
		"fore_l": Vector3(0.16, 0, 0.03), "fore_r": Vector3(0.26, 0, -0.03),
		"leg_l": Vector3(0.12, 0, -0.07), "shin_l": Vector3(-0.14, 0, 0), "foot_l": Vector3(0.02, 0, 0.05),
		"leg_r": Vector3(-0.05, 0.12, 0.09), "shin_r": Vector3(-0.1, 0, 0), "foot_r": Vector3(0.15, 0, -0.07),
	}


# ------------------------------------------------------------------ aceite (solo de cuerpo entero)

## Chorro de aceite del pecho para la pose "hurt" del menú. En partida lo hace Gore.player_hit.
func _spurt() -> void:
	if _oil == null:
		_oil = CPUParticles3D.new()
		_oil.position = Vector3(-0.06, 0.24, -0.19)
		_oil.one_shot = true
		_oil.emitting = false
		_oil.explosiveness = 0.75
		_oil.amount = 46
		_oil.lifetime = 0.8
		_oil.local_coords = false
		_oil.direction = Vector3(0, 0.45, -1)
		_oil.spread = 32.0
		_oil.gravity = Vector3(0, -9.0, 0)
		_oil.initial_velocity_min = 1.0
		_oil.initial_velocity_max = 3.4
		_oil.scale_amount_min = 0.5
		_oil.scale_amount_max = 1.5
		_oil.mesh = LowPoly.block(Vector3(0.022, 0.03, 0.022), 0.008, 0.4)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.02, 0.016, 0.02)
		m.roughness = 0.15
		m.metallic = 0.4
		_oil.material_override = m
		(joints["torso"] as Node3D).add_child(_oil)
	_oil.restart()
	_oil.emitting = true
