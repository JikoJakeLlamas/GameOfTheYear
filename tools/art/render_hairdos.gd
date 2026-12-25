extends SceneTree
## Renders the hair of the adventurers into client/art/heroes/hairdo_*.png, for the buttons:
##   godot --path client -s ../tools/art/render_hairdos.gd

func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.msaa_3d = Viewport.MSAA_4X
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 0.7
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.5
	view.add_child(world)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(lens)
	lens.make_current()
	for body: String in ["man", "woman"]:
		for i in 5:
			var person: Node3D = load("res://scripts/avatar.gd").new()
			view.add_child(person)
			person.chin_up = 0.0
			person.dress({"body": body, "outfit": "adventurer", "skin": "#f3cfae", "hair": "#2b1d17" if body == "man" else "#6b3f22", "shirt": "#e2574c", "hairdo": str(i + 1)})
			person.rotation.y = 0.55
			lens.size = 0.62 if body == "man" else 0.72
			lens.position = Vector3(0.02, 1.52 if body == "man" else 1.42, 6)
			await create_timer(0.1).timeout
			await RenderingServer.frame_post_draw
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGBA8)
			picture.resize(128, 128, Image.INTERPOLATE_LANCZOS)
			picture.save_png("res://art/heroes/hairdo_%s_%d.png" % [body, i + 1])
			person.free()
	quit()
