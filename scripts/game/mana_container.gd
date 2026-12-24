class_name ManaContainer
extends StaticBody3D
## Contenedor de Maná: base y tapa de metal con cristales de los tres colores. Se rompe de un golpe
## con cualquier arma: está en el grupo "targets", el mismo aviso on_hit() que ya usan las dianas.
## Otro objeto destruible puede hacer lo mismo y llamar a ManaDrops.drop().

signal broken(box: ManaContainer)

## Tipo en ManaConfig.OBJECTS.
var kind := "contenedor"
var _is_broken := false

static var _metal: StandardMaterial3D
static var _glow: Array[StandardMaterial3D] = []


func _ready() -> void:
	add_to_group("targets")
	var s := 1.5 if kind == "contenedor_grande" else 1.0
	if _metal == null:
		_metal = StandardMaterial3D.new()
		_metal.albedo_color = Color(0.2, 0.2, 0.24)
		_metal.metallic = 0.5
		_metal.roughness = 0.5
		for c: Color in ManaOrbs.COLORS:
			var m := StandardMaterial3D.new()
			m.albedo_color = c * 0.6
			m.emission_enabled = true
			m.emission = c * 0.75
			_glow.append(m)
	_piece(LowPoly.loft([[0.0, 0.45, 0.45], [0.12, 0.45, 0.45], [0.22, 0.34, 0.34]], 0.16), _metal, Vector3.ZERO, s)
	_piece(LowPoly.loft([[0.0, 0.3, 0.3], [0.08, 0.38, 0.38], [0.2, 0.2, 0.2]], 0.13), _metal, Vector3(0, 0.95, 0), s)
	for i in 3:
		var a := TAU * i / 3.0
		_piece(LowPoly.spike(0.14, 0.72 + 0.06 * i, 5), _glow[i], Vector3(cos(a) * 0.14, 0.2, sin(a) * 0.14), s)
		_piece(LowPoly.tube(0.035, 0.8), _metal, Vector3(cos(a + 0.5) * 0.31, 0.18, sin(a + 0.5) * 0.31), s)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.45 * s
	shape.height = 1.15 * s
	col.shape = shape
	col.position.y = shape.height * 0.5
	add_child(col)


func _piece(mesh: Mesh, mat: Material, at: Vector3, s: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at * s
	mi.scale = Vector3.ONE * s
	add_child(mi)


## Lo llaman las armas. Devuelve true si estaba entero.
func on_hit() -> bool:
	if _is_broken:
		return false
	_is_broken = true
	remove_from_group("targets")
	if Fx.instance:
		Fx.instance.burst(global_position + Vector3(0, 0.6, 0), Color(0.35, 0.35, 0.4), 10, 6.0)
	Sfx.play("mana_break")
	broken.emit(self)
	queue_free()
	return true
