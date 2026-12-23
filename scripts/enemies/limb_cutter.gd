class_name LimbCutter
## Corta las mallas que ya tienen los enemigos para separar una extremidad. No hay modelos
## nuevos: la pieza que sale volando y el muñón salen de los mismos triángulos y materiales.
##
## split(): parte una malla por un plano y tapa los dos lados con la forma exacta del corte
## (sin huecos). stump(): interior visible del corte, de hueso y carne o de metal y cables.
## Todo se calcula una vez por tipo de enemigo y extremidad y se reutiliza.

static var _cut_mat: StandardMaterial3D
static var _stumps: Dictionary = {}


## Un único material para todos los cortes: el color va en los vértices.
static func cut_material() -> StandardMaterial3D:
	if _cut_mat == null:
		_cut_mat = StandardMaterial3D.new()
		_cut_mat.vertex_color_use_as_albedo = true
		_cut_mat.vertex_color_is_srgb = true
		_cut_mat.roughness = 0.45
		_cut_mat.metallic_specular = 0.4
	return _cut_mat


static func flesh_color() -> Color:
	return Color(0.42, 0.02, 0.03)


static func metal_color() -> Color:
	return Color(0.13, 0.13, 0.15)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		return
	st.set_normal(n.normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Parte una malla (con su transformación) por el plano y = level. Devuelve
## {"up": malla o null, "down": malla o null, "rim": [[p, q], ...] segmentos del corte}.
static func split(mesh: Mesh, xf: Transform3D, level: float) -> Dictionary:
	var up := _new_st()
	var down := _new_st()
	var n_up := 0
	var n_down := 0
	var rim: Array = []
	var f := mesh.get_faces()
	for i in range(0, f.size(), 3):
		var v: Array[Vector3] = [xf * f[i], xf * f[i + 1], xf * f[i + 2]]
		var above: Array[bool] = [v[0].y >= level, v[1].y >= level, v[2].y >= level]
		var count := int(above[0]) + int(above[1]) + int(above[2])
		if count == 3:
			_tri(up, v[0], v[1], v[2])
			n_up += 1
			continue
		if count == 0:
			_tri(down, v[0], v[1], v[2])
			n_down += 1
			continue
		# Un vértice queda solo a un lado: se parte en un triángulo y un cuadrilátero.
		var k := 0
		for j in 3:
			if above[j] == (count == 1):
				k = j
		var a := v[k]
		var b := v[(k + 1) % 3]
		var c := v[(k + 2) % 3]
		var ab := a.lerp(b, (level - a.y) / (b.y - a.y))
		var ac := a.lerp(c, (level - a.y) / (c.y - a.y))
		var one := up if count == 1 else down
		var two := down if count == 1 else up
		_tri(one, a, ab, ac)
		_tri(two, ab, b, c)
		_tri(two, ab, c, ac)
		n_up += 1
		n_down += 1
		rim.append([ab, ac])
	return {"up": up.commit() if n_up > 0 else null, "down": down.commit() if n_down > 0 else null, "rim": rim}


## Tapa el corte: agrupa los segmentos en contornos cerrados y rellena cada uno desde su centro.
## facing = +1 si la tapa mira hacia +Y, -1 si mira hacia -Y.
static func cap(rim: Array, facing: float, color: Color) -> ArrayMesh:
	if rim.is_empty():
		return null
	var group: Dictionary = {}      # punto -> número de contorno
	var loops: Dictionary = {}      # contorno -> segmentos
	var next := 0
	for s: Array in rim:
		var ka := (s[0] as Vector3).snapped(Vector3.ONE * 0.0005)
		var kb := (s[1] as Vector3).snapped(Vector3.ONE * 0.0005)
		var ga: int = group.get(ka, -1)
		var gb: int = group.get(kb, -1)
		var g := ga if ga >= 0 else gb
		if g < 0:
			g = next
			next += 1
			loops[g] = []
		elif ga >= 0 and gb >= 0 and ga != gb:
			for p: Vector3 in group:
				if group[p] == gb:
					group[p] = ga
			loops[ga].append_array(loops[gb])
			loops.erase(gb)
		group[ka] = g
		group[kb] = g
		loops[g].append(s)
	var st := _new_st()
	var up := Vector3.UP * facing
	for g: int in loops:
		var c := Vector3.ZERO
		for s: Array in loops[g]:
			c += s[0] + s[1]
		c /= loops[g].size() * 2.0
		for s: Array in loops[g]:
			st.set_color(color)
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			if (b - c).cross(a - c).dot(up) < 0.0:
				_tri(st, c, b, a)
			else:
				_tri(st, c, a, b)
	return st.commit()


static func _colored(st: SurfaceTool, mesh: Mesh, xf: Transform3D, color: Color) -> void:
	st.set_color(color)
	var f := mesh.get_faces()
	for i in range(0, f.size(), 3):
		_tri(st, xf * f[i], xf * f[i + 1], xf * f[i + 2])


## Interior del corte, apoyado en el origen y saliendo hacia +Y. r = radio de la extremidad.
static func stump(bio: bool, r: float) -> ArrayMesh:
	var key := "%s%.3f" % [bio, r]
	if _stumps.has(key):
		return _stumps[key]
	var LP := LowPoly
	var st := _new_st()
	if bio:
		_colored(st, LP.loft([[-0.02, r, r], [r * 0.18, r * 0.8, r * 0.8]], r * 0.55, r * 0.09, 5), Transform3D.IDENTITY, flesh_color())
		_colored(st, LP.loft([[0.0, r * 0.5, r * 0.5], [r * 0.32, r * 0.4, r * 0.4]], r * 0.28, r * 0.07, 6), Transform3D.IDENTITY, Color(0.62, 0.05, 0.05))
		_colored(st, LP.loft([[0.0, r * 0.22, r * 0.22], [r * 0.75, r * 0.17, r * 0.17]], r * 0.12, r * 0.04, 7), Transform3D.IDENTITY, Color(0.86, 0.8, 0.66))
	else:
		_colored(st, LP.loft([[-0.02, r, r], [r * 0.14, r * 0.9, r * 0.9]], r * 0.55), Transform3D.IDENTITY, metal_color())
		_colored(st, LP.loft([[0.0, r * 0.36, r * 0.36], [r * 0.45, r * 0.3, r * 0.3]], r * 0.2), Transform3D.IDENTITY, Color(0.5, 0.5, 0.54))
		# Cables arrancados: tubos finos que se doblan hacia fuera.
		var cables := [Color(0.65, 0.08, 0.05), Color(0.06, 0.06, 0.07), Color(0.75, 0.42, 0.12), Color(0.06, 0.06, 0.07), Color(0.12, 0.3, 0.42)]
		for i in cables.size():
			var a := TAU * i / cables.size() + 0.4
			var l := r * (0.9 + 0.35 * ((i * 7) % 3))
			var w := r * 0.1
			var bend := r * 0.55
			var mesh := LP.loft([[0.0, w, w], [l * 0.5, w, w, bend * 0.2], [l * 0.85, w, w, bend * 0.65], [l, w * 0.6, w * 0.6, bend]], w * 0.58)
			_colored(st, mesh, Transform3D(Basis(Vector3.UP, a), Basis(Vector3.UP, a) * Vector3(r * 0.58, 0, 0)), cables[i])
	_stumps[key] = st.commit()
	return _stumps[key]
