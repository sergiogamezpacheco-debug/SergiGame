class_name GrandullonGear
extends RefCounted
## Equipo del Grandullón añadido a su armadura: el francotirador plegable (parte derecha de la
## espalda) y los propulsores de la espalda y de las piernas. Lo construye y lo mueve
## GrandullonModel; el jefe solo cambia `deploy`, `snipe_at`, `thrust` y `kick`.
##
## Francotirador: plegado va dentro de su funda, cerrada, y no se ve. Al desplegarse se abre la
## tapa, sube el mástil, el arma gira hasta quedar horizontal sobre el hombro y el cañón se alarga.

const CASE := Vector3(0.5, 0.84, 0.5)          # funda, espacio del torso
const LOW := 0.72                              # altura del mástil plegado y desplegado
const HIGH := 1.42
const FLAME := Color(0.15, 0.5, 1.0)

var deploy := 0.0                    # 0 plegado y oculto, 1 listo para disparar
var snipe_at := Vector3.INF          # punto del mundo al que apunta (INF = al frente)
var thrust := 0.0                    # 0 apagados, 1 a toda potencia
var kick := 0.0                      # retroceso del disparo
var charge := 0.0                    # brillo de la lente mientras apunta

var mast: Node3D
var gun: Node3D
var tip: Node3D                      # punta del cañón
var lid: Node3D
var flames: Array[MeshInstance3D] = []
var lens: StandardMaterial3D
var jets: StandardMaterial3D

var _m: GrandullonModel
var _tubes: Array[Node3D] = []
var _yaw := 0.0
var _pitch := 0.0
var _flame_mat: ShaderMaterial
var _t := 0.0


func _init(model: GrandullonModel, enemy: Enemy) -> void:
	_m = model
	lens = enemy.glow_mat(Color(1.0, 0.1, 0.12), 0.4)
	jets = enemy.glow_mat(FLAME, 0.1)
	_build_sniper()
	_build_jets()


func _build_sniper() -> void:
	var LP := LowPoly
	var f := Vector3(-PI / 2.0, 0, 0)
	var t := _m.torso
	# funda blindada, unida a la mochila
	_m._put(t, LP.loft([[-0.4, 0.1, 0.1], [-0.32, 0.125, 0.125], [0.3, 0.125, 0.125], [0.36, 0.11, 0.11]], 0.04), CASE, GrandullonModel.NAVY)
	_m._put(t, LP.block(Vector3(0.03, 0.5, 0.14), 0.012), CASE + Vector3(0.125, -0.02, 0), GrandullonModel.TEAL)
	_m._put(t, LP.block(Vector3(0.26, 0.05, 0.26), 0.03), CASE + Vector3(0, -0.22, 0), GrandullonModel.RUST)
	_m._put(t, LP.block(Vector3(0.24, 0.12, 0.12), 0.03), CASE + Vector3(-0.15, 0.05, -0.02), GrandullonModel.NAVY_D)
	lid = _m._pivot(CASE + Vector3(0, 0.365, 0.11), t)
	_m._put(lid, LP.block(Vector3(0.23, 0.05, 0.23), 0.025), Vector3(0, 0.02, -0.11), GrandullonModel.PALE)
	_m._put(lid, LP.block(Vector3(0.08, 0.02, 0.1), 0.008), Vector3(0, 0.05, -0.11), GrandullonModel.YELLOW)
	# mástil y arma
	mast = _m._pivot(Vector3(CASE.x, LOW, CASE.z), t)
	_m._put(mast, LP.block(Vector3(0.07, 0.62, 0.07), 0.015), Vector3(0, -0.33, 0.03), GrandullonModel.STEEL)
	_m._put(mast, LP.block(Vector3(0.12, 0.1, 0.12), 0.03), Vector3(0, -0.03, 0.02), GrandullonModel.NAVY_D)
	gun = _m._pivot(Vector3.ZERO, mast)
	_m._put(gun, LP.loft([[-0.3, 0.06, 0.07], [-0.2, 0.08, 0.095], [0.2, 0.08, 0.095], [0.3, 0.06, 0.07]], 0.03), Vector3(0, 0.03, 0), GrandullonModel.NAVY, f)
	_m._put(gun, LP.block(Vector3(0.17, 0.09, 0.26), 0.02), Vector3(0, 0.02, 0.02), GrandullonModel.TEAL)
	_m._put(gun, LP.loft([[0.0, 0.075, 0.075], [0.04, 0.075, 0.075]], 0.03), Vector3(0, 0.03, -0.26), GrandullonModel.YELLOW, f)
	# visor
	_m._put(gun, Enemy.cylinder(0.035, 0.035, 0.24, 7), Vector3(0, 0.155, 0.0), GrandullonModel.NAVY_D, f)
	_m._put(gun, Enemy.cylinder(0.03, 0.03, 0.02, 7), Vector3(0, 0.155, -0.13), Color.WHITE, f, lens)
	for k in 2:
		var tube := _m._pivot(Vector3.ZERO, gun)
		var r := 0.055 - k * 0.013
		_m._put(tube, Enemy.cylinder(r, r, 0.58, 7), Vector3(0, 0.03, 0.0), GrandullonModel.STEEL, f)
		if k == 1:
			# freno de boca
			_m._put(tube, LP.block(Vector3(0.11, 0.075, 0.13), 0.02), Vector3(0, 0.03, -0.27), GrandullonModel.NAVY_D)
			_m._put(tube, LP.block(Vector3(0.12, 0.03, 0.04), 0.008), Vector3(0, 0.03, -0.27), GrandullonModel.RUST)
		_tubes.append(tube)
	tip = _m._pivot(Vector3(0, 0.03, -0.35), _tubes[1])


## Boca de un propulsor que mira hacia abajo, con su llama (de momento, apagada).
func _jet(parent: Node3D, at: Vector3, r: float, h: float, long: float) -> void:
	var LP := LowPoly
	var j := _m._pivot(at, parent)
	_m._put(j, LP.loft([[-h * 0.5, r, r], [h * 0.2, r * 1.1, r * 1.1], [h * 0.5, r * 0.65, r * 0.65]], r * 0.45), Vector3.ZERO, GrandullonModel.NAVY)
	_m._put(j, LP.block(Vector3(r * 0.5, h * 0.55, r * 0.4), 0.01), Vector3(0, 0, r), GrandullonModel.TEAL)
	_m._put(j, Enemy.cylinder(r * 0.7, r * 1.05, h * 0.3, 8), Vector3(0, -h * 0.6, 0), GrandullonModel.STEEL)
	_m._put(j, Enemy.cylinder(r * 0.8, r * 0.8, 0.02, 8), Vector3(0, -h * 0.74, 0), Color.WHITE, Vector3.ZERO, jets)
	var c := CylinderMesh.new()
	c.top_radius = r * 0.85
	c.bottom_radius = 0.0
	c.height = long
	c.radial_segments = 8
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var hang := _m._pivot(Vector3(0, -h * 0.74, 0), j)       # se estira desde la boca
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = _flame_mat
	mi.position.y = -long * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	hang.add_child(mi)
	flames.append(mi)


func _build_jets() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float power = 0.0;
void fragment() {
	float d = clamp(UV.y * 2.0, 0.0, 1.0);
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 c = mix(vec3(0.25, 0.65, 1.0), vec3(0.02, 0.18, 1.0), smoothstep(0.0, 0.55, d));
	float flick = 0.85 + 0.15 * sin(TIME * 47.0 + d * 14.0);
	ALBEDO = c * (0.45 + 0.9 * face) * (1.0 - d * d) * flick * power * 1.25;
}
"""
	_flame_mat = ShaderMaterial.new()
	_flame_mat.shader = sh
	for sx: float in [1.0, -1.0]:
		var i := 0 if sx > 0.0 else 1
		_m._put(_m.torso, LowPoly.block(Vector3(0.2, 0.1, 0.14), 0.03), Vector3(sx * 0.34, 0.33, 0.36), GrandullonModel.NAVY_D)
		_jet(_m.torso, Vector3(sx * 0.46, 0.26, 0.46), 0.13, 0.36, 1.5)
		_m._put(_m._shins[i], LowPoly.block(Vector3(0.14, 0.16, 0.08), 0.02), Vector3(0, -0.12, 0.2), GrandullonModel.NAVY_D)
		_jet(_m._shins[i], Vector3(0, -0.14, 0.28), 0.09, 0.28, 1.0)


func update(delta: float) -> void:
	_t += delta
	var k := clampf(deploy, 0.0, 1.0)
	var open := smoothstep(0.0, 0.2, k)
	var up := smoothstep(0.18, 0.5, k)
	var turn := smoothstep(0.5, 0.76, k)
	var out := smoothstep(0.76, 1.0, k)
	lid.rotation.x = 1.9 * open
	mast.visible = k > 0.0
	if mast.visible:
		mast.position.y = lerpf(LOW, HIGH, up)
		# apunta en el espacio del torso: compensa su inclinación y su giro
		var d := _m.torso.basis.inverse() * Vector3(0, 0, -1)
		if snipe_at != Vector3.INF:
			d = _m.torso.global_basis.inverse() * (snipe_at - mast.global_position)
		var gy := clampf(atan2(-d.x, -d.z), -1.2, 1.2)
		var gp := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 1.1)
		var f := 1.0 - exp(-delta * 16.0)
		_yaw = lerp_angle(_yaw, gy, f)
		_pitch = lerpf(_pitch, gp, f)
		gun.rotation = Vector3(lerpf(PI / 2.0, _pitch, turn), _yaw * turn, 0)
		kick = move_toward(kick, 0.0, delta * 0.7)
		gun.position = gun.basis.z * kick
		_tubes[0].position.z = lerpf(0.0, -0.54, out)
		_tubes[1].position.z = lerpf(0.0, -1.06, out)
	lens.emission = Color(1.0, 0.1, 0.12) * (0.4 + 3.5 * charge) * k
	for i in flames.size():
		var mi := flames[i]
		mi.visible = thrust > 0.02
		if mi.visible:
			var n := mi.get_parent() as Node3D
			n.scale = Vector3(0.8 + 0.3 * thrust, (0.25 + 0.85 * thrust) * (0.92 + 0.08 * sin(_t * 41.0 + i * 1.7)), 0.8 + 0.3 * thrust)
	_flame_mat.set_shader_parameter("power", clampf(0.4 + thrust, 0.0, 1.4))
	jets.emission = FLAME * (0.1 + 3.0 * thrust)


func ready_to_fire() -> bool:
	return deploy >= 1.0
