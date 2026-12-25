extends SceneTree
## Renders the icons of the tools that plow and pave into client/art.
## Run from the project root: godot --path client -s ../tools/art/render_ground.gd -- <project root>

func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(256, 256)
	view.msaa_3d = Viewport.MSAA_4X
	RenderingServer.set_default_clear_color(Color.TRANSPARENT)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.5
	view.add_child(world)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.rotation = Vector3(-0.75, PI / 4.0, 0)
	lens.size = 3.2
	view.add_child(lens)
	lens.position = Vector3(1.5, -0.1, 1.5) + lens.basis.z * 6.0
	lens.make_current()
	# By name: scripts run with -s start before class names are known.
	var kit: GDScript = load("res://scripts/mesh_kit.gd")
	var look: ShaderMaterial = kit.shaded(load("res://scripts/ground_painted.gdshader"))
	for paint: String in ["grass", "sand", "stone"]:
		look.set_shader_parameter(paint + "_paint", load("res://art/paint_%s.png" % {"stone": "stones"}.get(paint, paint)))
	for kind: String in ["soil", "dirt", "stones", "bricks", "grass"]:
		var holder := Node3D.new()
		view.add_child(holder)
		var earth := MeshInstance3D.new()
		earth.mesh = BoxMesh.new()
		earth.mesh.size = Vector3(2, 0.4, 2)
		earth.mesh.material = StandardMaterial3D.new()
		earth.mesh.material.albedo_color = Color("#6d4428")
		earth.position = Vector3(1.5, -0.21, 1.5)
		holder.add_child(earth)
		if kind == "soil":
			for x: float in [1.0, 2.0]:
				for z: float in [1.0, 2.0]:
					var bed := MeshInstance3D.new()
					bed.mesh = load("res://scripts/crop_models.gd").soil()
					bed.position = Vector3(x, 0, z)
					holder.add_child(bed)
		else:
			var color: Color = {"dirt": Color(0.5, 0, 0, 1), "stones": Color(0.5, 0, 1, 1), "bricks": Color(0.5, 0, 0, 0), "grass": Color(0.6, 1, 0, 1)}[kind]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.5, 0, 0.5), Vector3(2.5, 0, 0.5), Vector3(2.5, 0, 2.5), Vector3(0.5, 0, 2.5)])
			arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
			arrays[Mesh.ARRAY_COLOR] = PackedColorArray([color, color, color, color])
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
			var top := MeshInstance3D.new()
			top.mesh = ArrayMesh.new()
			top.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			top.material_override = look
			holder.add_child(top)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		picture.save_png("%s/client/art/ground_%s.png" % [OS.get_cmdline_user_args()[0], kind])
		holder.free()
	quit()
