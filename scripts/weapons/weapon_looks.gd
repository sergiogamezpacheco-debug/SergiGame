class_name WeaponLooks
extends RefCounted
## Detalles que las mejoras añaden al modelo de un arma. No sustituyen nada: son piezas pequeñas encima
## del diseño original, en su mismo color. Las etapas y cuándo llegan están en WeaponUpgradeConfig.
##   1. Detalles luminosos: líneas que brillan más con cada nivel comprado y al disparar.
##   2. Acabado reforzado: refuerzos de metal claro.
##   3. Energía visible: tres chispas que giran alrededor del arma, más deprisa al disparar.

## Piezas de cada arma. Etapas 1 y 2: [tamaño, posición] de cada caja. Etapa 3: [radio, posición, eje].
## Las coordenadas son las de su modelo (el cañón apunta a -z); en las de dos manos, las de cada una.
const PIECES := {
	"voltaico": {
		"lines": [[Vector3(0.006, 0.014, 0.5), Vector3(0.056, 0.08, -0.56)], [Vector3(0.006, 0.014, 0.5), Vector3(-0.056, 0.08, -0.56)]],
		"metal": [[Vector3(0.17, 0.02, 0.03), Vector3(0, 0.08, 0.06)], [Vector3(0.09, 0.02, 0.05), Vector3(0, 0.115, -0.8)]],
		"energy": [0.11, Vector3(0, 0.08, -0.82), Vector3.BACK]},
	"katana": {
		"lines": [[Vector3(0.08, 0.004, 0.01), Vector3(0, 0.155, 0)], [Vector3(0.01, 0.004, 0.07), Vector3(0, 0.155, 0)]],
		"metal": [[Vector3(0.05, 0.012, 0.05), Vector3(0, 0.118, 0)], [Vector3(0.05, 0.012, 0.05), Vector3(0, -0.095, 0)]],
		"energy": [0.075, Vector3(0, 0.21, 0), Vector3.UP]},
	"misiles": {
		"lines": [[Vector3(0.006, 0.014, 0.42), Vector3(0.066, 0.11, -0.25)], [Vector3(0.006, 0.014, 0.42), Vector3(-0.066, 0.11, -0.25)]],
		"metal": [[Vector3(0.03, 0.05, 0.1), Vector3(0.08, 0.11, -0.5)], [Vector3(0.03, 0.05, 0.1), Vector3(-0.08, 0.11, -0.5)], [Vector3(0.145, 0.015, 0.03), Vector3(0, 0.11, 0.05)]],
		"energy": [0.115, Vector3(0, 0.11, -0.6), Vector3.BACK]},
	"minigun": {
		"lines": [[Vector3(0.006, 0.014, 0.17), Vector3(0.078, 0.09, -0.1)], [Vector3(0.006, 0.014, 0.17), Vector3(-0.078, 0.09, -0.1)]],
		"metal": [[Vector3(0.1, 0.015, 0.04), Vector3(0, 0.152, -0.15)], [Vector3(0.1, 0.015, 0.04), Vector3(0, 0.152, -0.05)]],
		"energy": [0.095, Vector3(0, 0.07, -0.62), Vector3.BACK]},
	"cola": {
		"lines": [[Vector3(0.006, 0.014, 0.2), Vector3(0.087, 0.1, -0.1)], [Vector3(0.006, 0.014, 0.2), Vector3(-0.087, 0.1, -0.1)]],
		"metal": [[Vector3(0.075, 0.018, 0.075), Vector3(0, 0.34, -0.06)], [Vector3(0.07, 0.018, 0.03), Vector3(0, 0.11, -0.4)]],
		"energy": [0.085, Vector3(0, 0.21, -0.06), Vector3.UP]},
	"matadora": {
		"lines": [[Vector3(0.005, 0.01, 0.34), Vector3(0.015, -0.065, -0.4)], [Vector3(0.005, 0.01, 0.34), Vector3(-0.015, -0.065, -0.4)]],
		"metal": [[Vector3(0.175, 0.016, 0.05), Vector3(0, 0.074, -0.5)], [Vector3(0.17, 0.02, 0.03), Vector3(0, 0.12, 0.03)]],
		"energy": [0.115, Vector3(0, 0.1, -0.54), Vector3.BACK]},
	"infierno": {
		"lines": [[Vector3(0.006, 0.014, 0.2), Vector3(0.078, -0.04, -0.12)], [Vector3(0.006, 0.014, 0.2), Vector3(-0.078, -0.04, -0.12)]],
		"metal": [[Vector3(0.05, 0.012, 0.08), Vector3(0, 0.122, -0.48)], [Vector3(0.05, 0.012, 0.08), Vector3(0, 0.038, -0.48)]],
		"energy": [0.1, Vector3(0, 0.08, -0.58), Vector3.BACK]},
	"hojas": {
		"lines": [[Vector3(0.006, 0.012, 0.16), Vector3(0.054, 0.0, 0.08)], [Vector3(0.006, 0.012, 0.16), Vector3(-0.054, 0.0, 0.08)]],
		"metal": [[Vector3(0.115, 0.03, 0.018), Vector3(0, 0.0, 0.175)], [Vector3(0.115, 0.03, 0.018), Vector3(0, 0.0, -0.02)]],
		"energy": [0.08, Vector3(0, 0.0, 0.02), Vector3.BACK]},
	"brazales": {
		"lines": [[Vector3(0.006, 0.012, 0.15), Vector3(0.055, 0.0, 0.01)], [Vector3(0.006, 0.012, 0.15), Vector3(-0.055, 0.0, 0.01)]],
		"metal": [[Vector3(0.122, 0.03, 0.014), Vector3(0, 0.0, 0.04)], [Vector3(0.122, 0.03, 0.014), Vector3(0, 0.0, -0.022)]],
		"energy": [0.085, Vector3(0, 0.0, 0.0), Vector3.BACK]},
}

var stage := 0
var progress := 0.0
var _color := Color.WHITE
var _glow: StandardMaterial3D
var _spin: Array[Node3D] = []
var _axis := Vector3.BACK
var _pulse := 0.0


static func stage_of(share: float) -> int:
	var n := 0
	for from: float in WeaponUpgradeConfig.LOOK_STAGES:
		if share >= from:
			n += 1
	return n


## Añade al modelo recién construido los detalles que le tocan. null si el arma no tiene mejoras.
static func dress(w: Weapon, root: Node3D) -> WeaponLooks:
	var share := Progression.weapon_progress(w.id)
	if stage_of(share) == 0 or not PIECES.has(w.id):
		return null
	var out := WeaponLooks.new()
	out.progress = share
	out.stage = stage_of(share)
	out._build(PIECES[w.id], w.color, w.look_mounts(root))
	return out


func _build(pieces: Dictionary, color: Color, mounts: Array[Node3D]) -> void:
	_color = color.lerp(Color.WHITE, 0.25)
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_axis = pieces["energy"][2]
	for m in mounts:
		for p: Array in pieces["lines"]:
			Art.box(m, p[0], p[1], _glow)
		if stage >= 2:
			var metal := Art.plate(Color(0.72, 0.7, 0.66).lerp(color, 0.25), 0.9, 0.25)
			for p: Array in pieces["metal"]:
				Art.box(m, p[0], p[1], metal)
		if stage >= 3:
			var s := Node3D.new()
			s.position = pieces["energy"][1]
			m.add_child(s)
			for k in 3:
				var arm := (Vector3.RIGHT * float(pieces["energy"][0])).rotated(_axis, TAU * k / 3.0)
				Art.box(s, Vector3.ONE * 0.012, arm, _glow, Vector3(0.6, 0.6, 0.0))
			_spin.append(s)
	tick(0.0)


## El arma acaba de disparar o golpear.
func pulse() -> void:
	_pulse = 1.0


func tick(delta: float) -> void:
	_pulse = maxf(_pulse - delta * 5.0, 0.0)
	_glow.albedo_color = _color * (0.6 + 0.6 * progress + 0.8 * _pulse)
	for s in _spin:
		if is_instance_valid(s):
			s.rotate(_axis, delta * (2.0 + 10.0 * _pulse))
