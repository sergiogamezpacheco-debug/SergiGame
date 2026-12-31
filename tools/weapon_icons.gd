extends Node
## Dibuja la silueta de cada arma para los dos rectángulos del HUD, de perfil y a partir de su modelo de verdad. Son imágenes
## fijas: el móvil no tiene que mantener otra escena 3D. Después, tools/weapon_icons.py las deja en blanco con su contorno.
## Ejecutar:  xvfb-run godot --rendering-driver opengl3 --path . res://tools/weapon_icons.tscn && python3 tools/weapon_icons.py

const OUT := "user://weapon_icons/%s.png"
const SIZE := Vector2i(1200, 420)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://weapon_icons")
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 70, 0)
	sun.light_energy = 2.5
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation.y = PI * 0.5
	vp.add_child(cam)
	cam.current = true
	for id: String in WeaponRegistry.ids():
		var w := WeaponRegistry.create(id)
		var root := Node3D.new()
		vp.add_child(root)
		root.set_meta("left", root)
		w.vm = root
		w.build_view_model(root)
		await get_tree().process_frame
		var box := AABB()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if m.mesh and m.is_visible_in_tree():
				var b := m.global_transform * m.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
		cam.size = maxf(box.size.y, box.size.z * SIZE.y / SIZE.x) * 1.1
		cam.position = box.get_center() + Vector3(5, 0, 0)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(OUT % id)
		print("SILUETA ", id, " ", box.size)
		root.free()
	get_tree().quit()
