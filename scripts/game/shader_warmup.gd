class_name ShaderWarmup
extends Node3D
## Prepara los sombreadores mientras se ve la pantalla de carga.
##
## El motor compila cada material la primera vez que lo dibuja, y otra vez distinta la primera
## vez que lo alcanza una luz. En la campaña no hay luces normales, así que la de la explosión del
## primer misil obligaba a compilar de golpe todos los materiales a la vista: un parón en pleno
## combate. Aquí se dibuja un cuadradito con cada material, sin luz y con ella.

const SIZE := 0.004
const LIT_FRAMES := 5   # Gore, Wounds y Dismember tardan 4 en dibujar lo suyo

var materials := 0


## Se llama con await. on_step recibe el avance (0..1).
func run(source: Node, on_step: Callable) -> void:
	var tree := get_tree()
	for i in 2:   # el nivel se dibuja una vez tal cual
		await tree.process_frame
	on_step.call(0.3)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var found := {}
	_collect(source, found)
	for m: Material in Art._cache.values():
		_add(m, found)
	_add(LimbCutter.cut_material(), found)
	for stages: Array in Gore.instance._mats.values():
		for m: Material in stages:
			_add(m, found)
	materials = found.size()
	var quad := QuadMesh.new()
	quad.size = Vector2(SIZE, SIZE)
	for m: Material in found.values():
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	global_transform = cam.global_transform.translated_local(Vector3(0, 0, -0.5))
	await tree.process_frame
	await tree.process_frame
	on_step.call(0.6)
	var light := OmniLight3D.new()
	light.omni_range = 4.0
	light.light_energy = 0.01
	light.shadow_enabled = false
	add_child(light)
	Gore.instance.warm_again()
	for i in LIT_FRAMES:
		await tree.process_frame
		on_step.call(0.6 + 0.4 * (i + 1) / LIT_FRAMES)


func _collect(n: Node, found: Dictionary) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		if g.material_override:
			_add(g.material_override, found)
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				_add((g as MeshInstance3D).get_active_material(i), found)
	for c in n.get_children():
		_collect(c, found)


## Los materiales con sombreador propio se repiten mucho (uno por trozo de mapa): basta uno de cada.
func _add(m: Material, found: Dictionary) -> void:
	if m == null:
		return
	var key: Variant = m.get_instance_id()
	if m is ShaderMaterial:
		if (m as ShaderMaterial).shader == null:
			return
		key = (m as ShaderMaterial).shader.get_instance_id()
	if not found.has(key):
		found[key] = m
