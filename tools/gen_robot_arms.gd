extends SceneTree
## Genera los brazos en primera persona del robot a partir de assets/models/robot/robot.fbx:
## recorta brazo, antebrazo y mano, cierra los dedos en un puño de agarre y guarda dos mallas fijas
## (sin esqueleto, para que en el móvil cuesten lo mínimo). Repetir solo si cambia el FBX:
##   godot --headless --path . -s tools/gen_robot_arms.gd

const DIR := "res://assets/models/robot/"
const SCALE := 0.19
const CURL := [1.15, 1.35, 0.9]   # giro de cada falange, en radianes

var sk: Skeleton3D
var delta := {}   # hueso -> transformación desde la postura original


func _init() -> void:
	var scene: Node = load(DIR + "robot.fbx").instantiate()
	sk = scene.find_child("Skeleton3D", true, false)
	var mi: MeshInstance3D = scene.find_child("Robot", true, false)
	for side in ["Right", "Left"]:
		var mesh := _arm(mi, side)
		ResourceSaver.save(mesh, DIR + "robot_brazo_%s.res" % ("der" if side == "Right" else "izq"), ResourceSaver.FLAG_COMPRESS)
		print(side, ": ", mesh.surface_get_array_index_len(0) / 3, " triángulos ", mesh.get_aabb())
	scene.free()
	quit()


func _id(n: String) -> int:
	return sk.find_bone("mixamorig_" + n)


func _pos(n: String) -> Vector3:
	return sk.get_bone_global_rest(_id(n)).origin


func _around(p: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, p - b * p)


func _arm(mi: MeshInstance3D, side: String) -> ArrayMesh:
	delta.clear()
	var s := 1.0 if side == "Right" else -1.0
	var hand := _pos(side + "Hand")
	# Ejes de la mano en el FBX: dedos, lado del pulgar y palma (hacia el cuerpo).
	var f := (_pos(side + "HandMiddle1") - hand).normalized()
	var t := _pos(side + "HandIndex1") - _pos(side + "HandPinky1")
	t = (t - f * t.dot(f)).normalized()
	var palm := -s * f.cross(t)
	# En el juego: dedos hacia -Z, pulgar arriba, palma hacia el otro brazo.
	var to_game := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(-s, 0, 0)) * Basis(f, t, palm).inverse()
	delta[_id(side + "Hand")] = Transform3D.IDENTITY
	# Dedos: cada falange gira hacia la palma y arrastra a las siguientes.
	var axis := f.cross(palm).normalized()
	for finger in ["Index", "Middle", "Ring", "Pinky"]:
		var d := Transform3D.IDENTITY
		for i in 4:
			var bone: String = side + "Hand" + finger + str(i + 1)
			if i < 3:
				d = d * _around(_pos(bone), Basis(axis, CURL[i]))
			delta[_id(bone)] = d
	var dt := Transform3D.IDENTITY
	for i in 4:
		var bone: String = side + "HandThumb" + str(i + 1)
		if i < 3:
			dt = dt * _around(_pos(bone), Basis(axis, 0.45))
		delta[_id(bone)] = dt
	# Antebrazo hacia atrás, abajo y afuera; el codo dobla y el brazo baja hasta salir de la pantalla.
	var back := to_game.inverse() * Vector3(s * 0.2, -0.22, 1.0).normalized()
	var elbow := _pos(side + "ForeArm")
	var df := _around(hand, Basis(Quaternion((elbow - hand).normalized(), back)))
	delta[_id(side + "ForeArm")] = df
	var down := df.basis.inverse() * to_game.inverse() * Vector3(s * 0.15, -0.8, 0.6).normalized()
	delta[_id(side + "Arm")] = df * _around(elbow, Basis(Quaternion((_pos(side + "Arm") - elbow).normalized(), down)))
	var grip := hand + f * 0.62 + palm * 0.22
	return _cut(mi, Transform3D(to_game.scaled(Vector3.ONE * SCALE), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -grip))


## Copia los triángulos cuyos vértices dependen de los huesos del brazo, ya colocados.
func _cut(mi: MeshInstance3D, place: Transform3D) -> ArrayMesh:
	var a := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := bones.size() / vs.size()
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_uv := PackedVector2Array()
	var out_i := PackedInt32Array()
	var remap := {}
	var bind := {}
	for i in mi.skin.get_bind_count():
		var b := mi.skin.get_bind_bone(i)
		bind[i] = b if b >= 0 else sk.find_bone(mi.skin.get_bind_name(i))
	for k in range(0, ix.size(), 3):
		var ok := true
		for q in 3:
			var inside := 0.0
			for j in n:
				if delta.has(bind[bones[ix[k + q] * n + j]]):
					inside += weights[ix[k + q] * n + j]
			ok = ok and inside > 0.5
		if not ok:
			continue
		for q in 3:
			var v := ix[k + q]
			if not remap.has(v):
				remap[v] = out_v.size()
				var p := Vector3.ZERO
				var nn := Vector3.ZERO
				var total := 0.0
				for j in n:
					var b: int = bind[bones[v * n + j]]
					var w := weights[v * n + j]
					if w > 0.0 and delta.has(b):
						var d: Transform3D = delta[b]
						p += d * vs[v] * w
						nn += d.basis * ns[v] * w
						total += w
				out_v.append(place * (p / total))
				out_n.append((place.basis * nn).normalized())
				out_uv.append(uv[v])
			out_i.append(remap[v])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v
	arrays[Mesh.ARRAY_NORMAL] = out_n
	arrays[Mesh.ARRAY_TEX_UV] = out_uv
	arrays[Mesh.ARRAY_INDEX] = out_i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
