class_name FarmBuild
extends LevelRegion
## Albañilería y carpintería del mapa GRANJA: paleta, muros con huecos, forjados, escalera de madera y
## tejados. Las piezas se colocan respecto a un marco (F): el mismo código sirve para la casa, el
## granero o un mueble girado.

const DOOR_W := 2.2
const DOOR_H := 2.7
const WALL_T := 0.3

var F := Transform3D.IDENTITY
## Hojas de puerta y cristales: se crean después de calcular la navegación (no la cortan).
var _movables: Array[Node3D] = []


func farm_palette() -> void:
	region = "granja"
	range_medium = 95.0
	range_small = 42.0
	default_palette()
	var defs := {
		# nombre: [capa, metros por repetición, tinte, opciones]
		"siding": [0, 2.6, Color(0.92, 0.92, 0.88), {"blend": 0.0}],
		"floor_wood": [1, 2.4, Color(0.78, 0.72, 0.68), {"rough": 0.7}],
		"wood": [1, 1.6, Color(0.72, 0.62, 0.55), {}],
		"wood_dark": [1, 1.4, Color(0.42, 0.33, 0.29), {"rough": 0.65}],
		"wood_grey": [1, 2.0, Color(0.72, 0.82, 0.92), {}],
		"wood_white": [1, 3.0, Color(1.9, 2.7, 4.2), {"rough": 0.7, "relief": 0.4}],
		"barn_red": [1, 2.8, Color(0.92, 0.30, 0.27), {}],
		"green_paint": [1, 1.6, Color(0.24, 0.55, 0.62), {}],
		"roof": [2, 2.6, Color(1.0, 1.0, 1.0), {"slope": 1.0}],
		"roof_red": [2, 3.0, Color(1.3, 0.8, 0.7), {"slope": 1.0}],
		"grass": [3, 5.0, Color(0.92, 0.92, 0.85), {"blend": 1.0}],
		"dirt": [4, 3.5, Color(1, 1, 1), {"blend": 1.0}],
		"soil": [4, 2.6, Color(0.55, 0.47, 0.42), {"blend": 1.0, "relief": 1.6}],
		"asphalt": [4, 2.2, Color(0.42, 0.5, 0.62), {"blend": 1.0, "relief": 0.5}],
		"wall_cream": [5, 3.0, Color(0.80, 0.72, 0.55), {}],
		"wall_green": [5, 3.0, Color(0.52, 0.62, 0.50), {}],
		"wall_blue": [5, 3.0, Color(0.48, 0.60, 0.72), {}],
		"wall_rose": [5, 3.0, Color(0.78, 0.55, 0.48), {}],
		"wall_plain": [5, 6.0, Color(0.72, 0.70, 0.66), {}],
		"ceiling": [1, 3.0, Color(1.15, 1.6, 2.35), {"relief": 0.5}],
		"tiles": [6, 3.2, Color(0.85, 0.85, 0.85), {"rough": 0.45}],
		"tiles_wall": [6, 1.6, Color(0.80, 0.92, 0.95), {"rough": 0.4}],
		"ceramic": [7, 9.0, Color(1.15, 1.15, 1.1), {"rough": 0.3, "relief": 0.2}],
		"metal": [7, 2.0, Color(0.62, 0.64, 0.66), {"rough": 0.5, "metal": 0.35}],
		"metal_dark": [7, 1.6, Color(0.20, 0.20, 0.22), {"rough": 0.6, "metal": 0.3}],
		"zinc": [7, 3.0, Color(0.80, 0.84, 0.88), {"rough": 0.45, "metal": 0.4}],
		"paint_red": [7, 2.2, Color(0.72, 0.12, 0.09), {"rough": 0.45}],
		"paint_blue": [7, 2.2, Color(0.16, 0.30, 0.45), {"rough": 0.45}],
		"paint_green": [7, 2.2, Color(0.12, 0.36, 0.16), {"rough": 0.45}],
		"paint_yellow": [7, 2.2, Color(0.85, 0.58, 0.12), {"rough": 0.45}],
		"paint_white": [7, 2.6, Color(0.90, 0.90, 0.86), {"rough": 0.5}],
		"burnt": [7, 1.8, Color(0.16, 0.13, 0.12), {"rough": 0.95}],
		"rubber": [4, 1.0, Color(0.12, 0.13, 0.15), {}],
		"window_dark": [7, 9.0, Color(0.05, 0.07, 0.08), {"rough": 0.12, "metal": 0.4, "relief": 0.0}],
		"brick": [8, 1.6, Color(0.92, 0.92, 0.92), {}],
		"stone": [4, 1.5, Color(1.2, 1.4, 1.7), {}],
		"straw": [9, 1.4, Color(0.95, 0.9, 0.85), {}],
		"corn": [1, 1.2, Color(0.80, 1.18, 0.62), {"relief": 0.4}],
		"corn_dry": [1, 1.2, Color(1.35, 1.6, 1.25), {"relief": 0.4}],
		"grass_blade": [1, 1.2, Color(0.55, 0.92, 0.45), {"relief": 0.4}],
		"leaves": [10, 2.6, Color(1.0, 0.95, 0.85), {"blend": 1.0}],
		"leaves_dry": [10, 2.6, Color(1.8, 0.95, 0.55), {"blend": 1.0}],
		"hedge": [10, 1.8, Color(0.75, 0.85, 0.7), {"blend": 1.0}],
		"bark": [1, 1.1, Color(0.42, 0.42, 0.45), {"relief": 2.0}],
		"cloth": [11, 1.2, Color(0.85, 0.82, 0.75), {}],
		"cloth_red": [11, 1.0, Color(0.55, 0.16, 0.13), {}],
		"cloth_blue": [11, 1.0, Color(0.22, 0.32, 0.46), {}],
		"cloth_green": [11, 1.0, Color(0.30, 0.38, 0.24), {}],
		"cloth_brown": [11, 1.0, Color(0.44, 0.29, 0.18), {}],
		"blood": [4, 1.7, Color(0.42, 0.05, 0.04), {"rough": 0.85, "relief": 0.2}],
	}
	for k: String in defs:
		var d: Array = defs[k]
		var o: Dictionary = (d[3] as Dictionary).duplicate()
		o["tint"] = d[2]
		M[k] = RegionMats.make(region, d[0], d[1], o)
	M["earth"] = M["dirt"]
	M["dead_wood"] = M["bark"]
	M["lamp"] = Art.glow(Color(1.0, 0.80, 0.55), 1.0)


# ============================================================ marco y piezas sueltas

## Mueve el marco a un punto (relativo al actual) y devuelve el anterior, para restaurarlo.
func frame(pos: Vector3, yaw := 0.0) -> Transform3D:
	var old := F
	F = F * Kit.at(pos, yaw)
	return old


func put(mesh: Mesh, xf: Transform3D, mat: String, tier := 1) -> void:
	add(mesh, F * xf, M[mat], tier)


func b(size: Vector3, pos: Vector3, mat: String, tier := 1, bevel := 0.0, yaw := 0.0, tilt := Vector3.ZERO) -> void:
	put(Kit.bbox(size, bevel), Kit.at(pos, yaw, tilt), mat, tier)


func rod(p0: Vector3, p1: Vector3, r: float, mat: String, tier := 1, sides := 6) -> void:
	put(Kit.cyl(r, r, p0.distance_to(p1), sides), Kit.span(p0, p1), mat, tier)


func solid(pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	col(F * Kit.at(pos, yaw), size)


# ============================================================ muros, puertas y ventanas

## Muro recto entre dos puntos (a la altura y0). `out` queda a la izquierda al ir de p0 a p1.
## Huecos: {at: metros desde p0, w, y0, y1, kind: "door"|"window"|"gap", leaf: material}.
func fwall(p0: Vector3, p1: Vector3, h: float, out: String, inside: String, holes: Array = [], t := WALL_T, base := true) -> void:
	var l := p0.distance_to(p1)
	var old := F
	F = F * Transform3D(Basis(Vector3.UP, atan2(-(p1.z - p0.z), p1.x - p0.x)), p0)   # x local = a lo largo; -z = fuera
	holes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["at"] < y["at"])
	var x0 := 0.0
	for o: Dictionary in holes:
		var a: float = o["at"] - o["w"] * 0.5
		var e: float = o["at"] + o["w"] * 0.5
		_pier(x0, a, 0.0, h, out, inside, t, base)
		if o["y0"] > 0.01:
			_pier(a, e, 0.0, o["y0"], out, inside, t, base)
		if o["y1"] < h - 0.01:
			_pier(a, e, o["y1"], h, out, inside, t, false)
		_casing(a, e, o, t)
		x0 = e
	_pier(x0, l, 0.0, h, out, inside, t, base)
	F = old


func _pier(a: float, e: float, y0: float, y1: float, out: String, inside: String, t: float, base: bool) -> void:
	if e - a < 0.02:
		return
	var c := Vector3((a + e) * 0.5, (y0 + y1) * 0.5, 0)
	b(Vector3(e - a, y1 - y0, t * 0.5), c + Vector3(0, 0, -t * 0.25), out, 0)
	b(Vector3(e - a, y1 - y0, t * 0.5), c + Vector3(0, 0, t * 0.25), inside, 0)
	if base and y0 < 0.01:
		b(Vector3(e - a, 0.18, 0.04), Vector3(c.x, 0.09, t * 0.5 + 0.02), "wood_white", 2)
	solid(c, Vector3(e - a, y1 - y0, t))
	if e - a > 2.4 and y1 - y0 > 2.5:
		var g := F * c
		occluder(g, Vector3(e - a - 0.2, y1 - y0 - 0.2, 0.05), rad_to_deg(F.basis.get_euler().y))


## Marco del hueco y, según el tipo, puerta de dos hojas o ventana con cristal.
func _casing(a: float, e: float, o: Dictionary, t: float) -> void:
	var y0: float = o["y0"]
	var y1: float = o["y1"]
	var w := e - a
	var m: String = o.get("trim", "wood_white")
	var d := t + 0.1
	for x: float in [a + 0.05, e - 0.05]:
		b(Vector3(0.1, y1 - y0, d), Vector3(x, (y0 + y1) * 0.5, 0), m, 1)
	b(Vector3(w + 0.24, 0.16, d + 0.04), Vector3((a + e) * 0.5, y1 + 0.06, 0), m, 1)
	var mid := Vector3((a + e) * 0.5, y0, 0)
	match o["kind"]:
		"door":
			var door := FarmDoor.new()
			door.setup(w - 0.2, y1 - y0 - 0.06, M[o.get("leaf", "wood_white")], M["metal_dark"])
			door.transform = F * Kit.at(mid)
			door.strength = {"green_paint": RefugeConfig.DOOR_OUTER, "barn_red": RefugeConfig.DOOR_BARN, "wood_dark": RefugeConfig.DOOR_BARN}.get(o.get("leaf", ""), RefugeConfig.DOOR_INNER)
			door.health = door.strength
			_movables.append(door)
		"window":
			b(Vector3(w + 0.3, 0.08, d + 0.16), Vector3(mid.x, y0 - 0.02, 0), m, 1)
			var win := FarmWindow.new()
			win.setup(w - 0.2, y1 - y0 - 0.1)
			win.transform = F * Kit.at(mid + Vector3(0, 0.05, -0.04))
			_movables.append(win)
			if o.get("shutters", false):
				# contraventanas: alguna cuelga de una sola bisagra
				var k := int(absf(F.origin.x * 3.0 + mid.x * 7.0 + F.origin.y)) % 5
				for s: float in [-1.0, 1.0]:
					if k == 1 and s > 0.0:
						continue
					var x := mid.x + s * (w * 0.5 + 0.42)
					var tilt := Vector3(0, 0, 9.0 * s) if k == 3 and s < 0.0 else Vector3.ZERO
					b(Vector3(0.62, y1 - y0, 0.05), Vector3(x, (y0 + y1) * 0.5, -t * 0.5 - 0.05), "green_paint", 1, 0.0, 0.0, tilt)
					for i in 3:
						b(Vector3(0.66, 0.08, 0.04), Vector3(x, lerpf(y0 + 0.2, y1 - 0.2, i / 2.0), -t * 0.5 - 0.09), "green_paint", 2, 0.0, 0.0, tilt)


static func door(at: float, leaf := "wood_white", w := DOOR_W) -> Dictionary:
	return {"at": at, "w": w, "y0": 0.0, "y1": DOOR_H, "kind": "door", "leaf": leaf}


static func gap(at: float, w := DOOR_W, h := DOOR_H) -> Dictionary:
	return {"at": at, "w": w, "y0": 0.0, "y1": h, "kind": "gap"}


static func window(at: float, w := 1.9, shutters := true) -> Dictionary:
	return {"at": at, "w": w, "y0": 0.75, "y1": 3.0, "kind": "window", "shutters": shutters}


# ============================================================ forjados, escalera y tejados

## Losa rectangular (coordenadas del marco) con material distinto por arriba y por abajo.
func slab(x0: float, x1: float, z0: float, z1: float, top: float, thick: float, up: String, down: String) -> void:
	var c := Vector3((x0 + x1) * 0.5, top, (z0 + z1) * 0.5)
	var s := Vector3(x1 - x0, thick * 0.5, z1 - z0)
	b(s, c - Vector3(0, thick * 0.25, 0), up, 0)
	b(s, c - Vector3(0, thick * 0.75, 0), down, 0)
	solid(c - Vector3(0, thick * 0.5, 0), Vector3(s.x, thick, s.z))


## Escalera maciza que sube hacia -z desde `foot` (se pisa como una rampa).
func wood_stairs(foot: Vector3, w: float, rise: float, run: float, tread := "wood_dark", side := "wood_white") -> void:
	var n := int(round(rise / 0.23))
	var ds := run / n
	var dh := rise / n
	for i in n:
		var z := foot.z - ds * (i + 0.5)
		b(Vector3(w, dh * (i + 1) - 0.05, ds), Vector3(foot.x, foot.y + (dh * (i + 1) - 0.05) * 0.5, z), side, 0)
		b(Vector3(w + 0.06, 0.05, ds + 0.05), Vector3(foot.x, foot.y + dh * (i + 1) - 0.025, z + 0.02), tread, 0)
	var g := F * Kit.at(foot + Vector3(0, 0, -run * 0.5))
	col_ramp(g.origin, w, rise, run, rad_to_deg(F.basis.get_euler().y))


func railing(p0: Vector3, p1: Vector3, mat := "wood_white", gap_m := 0.24) -> void:
	var up := Vector3(0, 1.0, 0)
	put(Kit.bbox(Vector3(0.09, 0.07, p0.distance_to(p1)), 0.0), Kit.along(p0 + up, p1 + up), mat, 1)
	var n := maxi(1, int(p0.distance_to(p1) / gap_m))
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / n)
		var post := i % 8 == 0 or i == n
		b(Vector3.ONE * (0.11 if post else 0.04) + Vector3(0, 1.0, 0), p + up * 0.5, mat, 1 if post else 2)
	if absf(p0.y - p1.y) > 0.01:   # barandilla de escalera: se choca con ella siguiendo la cuesta
		var side := Vector3(p1.z - p0.z, 0, p0.x - p1.x).normalized() * 0.05
		var pts := PackedVector3Array()
		for p: Vector3 in [p0, p1, p0 + up, p1 + up]:
			pts.append_array([p + side, p - side])
		col_hull(F, pts)
	else:
		var d := p1 - p0
		solid((p0 + p1) * 0.5 + up * 0.5, Vector3(d.length(), 1.05, 0.1), rad_to_deg(atan2(-d.z, d.x)))


## Tejado a partir de su perfil exterior (de un alero al otro, x = ancho, y = alto) extruido a lo
## largo de z. Con colisión por faldones.
func froof(profile: PackedVector2Array, length: float, at: Vector3, yaw: float, mat: String, thick := 0.22) -> void:
	var old := frame(at, yaw)
	for i in profile.size() - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var d := p1 - p0
		var n := Vector2(-d.y, d.x).normalized()
		var c := (p0 + p1) * 0.5 - n * thick * 0.5
		var ang := atan2(d.y, d.x)
		var seg := maxi(1, int(ceil(length / 12.0)))
		for k in seg:
			var z := -length * 0.5 + length * (k + 0.5) / seg
			put(Kit.bbox(Vector3(d.length() + 0.1, thick, length / seg), 0.0),
				Transform3D(Basis(Vector3.BACK, ang), Vector3(c.x, c.y, z)), mat, 0)
		for s: float in [-1.0, 1.0]:   # tablas del canto
			put(Kit.bbox(Vector3(d.length() + 0.14, 0.3, 0.08), 0.0),
				Transform3D(Basis(Vector3.BACK, ang), Vector3(c.x, c.y, s * (length * 0.5 + 0.03))), "wood_white", 1)
		col(F * Transform3D(Basis(Vector3.BACK, ang), Vector3(c.x, c.y, 0)), Vector3(d.length(), thick, length))
	F = old


## Relleno vertical bajo el tejado (hastial), con grosor.
func gable(profile: PackedVector2Array, at: Vector3, yaw: float, mat: String, key: String, t := 0.24) -> void:
	var old := frame(at, yaw)
	put(Kit.extrude(profile, t, "farm_" + key), Transform3D.IDENTITY, mat, 0)
	var pts := PackedVector3Array()
	for p in profile:
		for z: float in [-t * 0.5, t * 0.5]:
			pts.append(Vector3(p.x, p.y, z))
	col_hull(F, pts)
	F = old


func _bake_navigation() -> void:
	super()
	# El mapa solo cambia si se atranca una puerta: se recalcula en el acto y no a los pocos fotogramas.
	NavigationServer3D.map_set_use_async_iterations(Enemy.nav_map, false)
	NavigationServer3D.region_set_use_async_iterations(nav_region.get_rid(), false)
	for n in _movables:
		add_child(n)
	_connect_portals.call_deferred()


## Quita del suelo caminable el hueco de cada puerta: se cruza por su enlace (ver ZombiePortal), que se puede cortar.
func _prepare_navigation(src: NavigationMeshSourceGeometryData3D) -> void:
	for n in _movables:
		if n is FarmDoor:
			var t := n.transform
			var pts := PackedVector3Array()
			for c: Vector2 in [Vector2(-1.3, -0.3), Vector2(1.3, -0.3), Vector2(1.3, 0.3), Vector2(-1.3, 0.3)]:
				pts.append(t * Vector3(c.x, 0, c.y))
			src.add_projected_obstruction(pts, t.origin.y - 0.4, 1.4, true)


func _connect_portals() -> void:
	# El servidor de navegación tarda unos pasos en tener el mapa: hasta entonces responde siempre con el origen.
	for i in 120:
		await get_tree().physics_frame
		if not is_inside_tree() or NavigationServer3D.map_get_iteration_id(Enemy.nav_map) > 0 and NavigationServer3D.map_get_closest_point(Enemy.nav_map, player_start).distance_to(player_start) < 2.0:
			break
	if is_inside_tree():
		ZombiePortal.setup(self, _movables)


func _exit_tree() -> void:
	super()
	ZombiePortal.clear()


## Vuelve a dejar puertas y cristales como al principio.
func reset_movables() -> void:
	for n in _movables:
		n.call("reset")
