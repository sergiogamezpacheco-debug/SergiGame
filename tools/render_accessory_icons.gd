extends Node
## Dibuja la imagen de cada accesorio del menú de personalización a partir de su modelo 3D. Son imágenes
## fijas para que el menú no tenga que mantener varias escenas 3D a la vez en el móvil.
## Ejecutar:  xvfb-run godot --rendering-driver opengl3 --path . res://tools/render_accessory_icons.tscn

const OUT := "res://assets/ui/accesorios/%s_%s.png"
const SIZE := Vector2i(288, 180)


func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = SIZE * 2
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l: Array in [[Vector3(-35, 30, 0), Color(1, 0.95, 0.88), 3.2], [Vector3(-10, 150, 0), Color(1, 0.55, 0.3), 2.2], [Vector3(25, -40, 0), Color(0.6, 0.75, 1), 1.0]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		vp.add_child(d)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.current = true
	var mi := MeshInstance3D.new()
	mi.basis = Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.UP, PI * 0.5 + 0.5)
	vp.add_child(mi)
	var common := {}
	for gun: String in RifleConfig.RIFLES:
		for id: String in AccessoryConfig.LIST:
			if not AccessoryConfig.fits(id, gun):
				continue
			var file := gun
			if AccessoryConfig.LIST[id].get("factory", false):
				var body: Node3D = (load(RifleModel.SCENE % gun) as PackedScene).instantiate()
				mi.mesh = (body.get_node(AccessoryConfig.LIST[id]["slot"]) as MeshInstance3D).mesh
				mi.material_override = RifleModel.material(gun)
				body.free()
			else:
				var def := RifleModel.piece(gun, id)
				if not def["own"] and (RifleModel.library(gun) == "comun" or AccessoryConfig.LIST[id].has("set")):
					if common.has(id):      # el mismo modelo para todas: una sola imagen
						continue
					common[id] = true
				mi.mesh = def["mesh"]
				mi.material_override = def["material"]
				if not def["own"]:
					file = "comun" if common.has(id) else RifleModel.library(gun)
			var box := mi.transform * mi.mesh.get_aabb()
			cam.size = maxf(box.size.y, box.size.x * SIZE.y / SIZE.x) * 1.12
			cam.position = box.get_center() + Vector3(0, 0, 2)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
			img.save_png(ProjectSettings.globalize_path(OUT % [file, id]))
			print("IMAGEN ", file, " ", gun, " ", id)
	get_tree().quit()
