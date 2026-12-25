extends SceneTree
## Renders every hairstyle on a head into client/art/hair_*.png, for the buttons.
## Run from the project root (not headless): godot --path client -s ../tools/art/render_hair.gd -- <project root>

func _initialize() -> void:
	var project: String = OS.get_cmdline_user_args()[0]
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(project + "/server/src/catalog.json"))
	RenderingServer.set_default_clear_color(Color.TRANSPARENT)
	var view := SubViewport.new()
	view.size = Vector2i(384, 384)
	view.msaa_3d = Viewport.MSAA_4X
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.7
	view.add_child(world)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 0.66
	view.add_child(lens)
	lens.make_current()
	var done := {}
	for body: String in catalog["hairstyles"]:
		for style: String in catalog["hairstyles"][body]:
			if done.has(style):
				continue
			done[style] = true
			var person: Node3D = load("res://scripts/avatar.gd").new()
			view.add_child(person)
			person.chin_up = 0.0
			person.dress({"body": body, "skin": "#d9a37a", "hair": "#6b3f22", "shirt": "#e88ab0" if body == "woman" else "#3f8fd2", "outfit": "shorts", "style": style})
			person.set_process(false)
			person._clock = 0.0
			person._pose()
			person.rotation.y = 0.55
			lens.position = Vector3(0, 1.545 * person._bones.scale.y, 3.0)
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGBA8)
			picture.resize(96, 96, Image.INTERPOLATE_LANCZOS)
			picture.save_png("%s/client/art/hair_%s.png" % [project, style])
			person.free()
	print(done.size(), " hairstyles")
	quit()
