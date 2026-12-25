extends SceneTree
## Renders the picture of LlamaCash, a violet coin with a golden rim and a llama, into client/art/cash.png.
## Run from the project root: godot --path client -s ../tools/art/render_cash.gd -- <project root>

func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.msaa_3d = Viewport.MSAA_4X
	RenderingServer.set_default_clear_color(Color.TRANSPARENT)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.62
	view.add_child(world)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 2.3
	view.add_child(lens)
	lens.position = Vector3(0, 0, 5)
	lens.make_current()
	var gold := Color("#f2b52e")
	var pale := Color("#fff3d6")
	var kit: RefCounted = load("res://scripts/mesh_kit.gd").new()
	var flat := Vector3(PI / 2.0, 0, 0)
	kit.tube(Vector3(0, 0, -0.06), 1.08, 1.08, 0.24, gold.darkened(0.1), flat, 48)
	kit.tube(Vector3(0, 0, 0.0), 0.9, 0.9, 0.2, Color("#7a3fc0"), flat, 48)
	kit.ring(Vector3(0, 0, 0.06), 0.98, 0.09, gold, flat, 48)
	# The llama looks to the right: a long neck, a small head with two ears, and a woolly chest.
	kit.ball(Vector3(-0.16, -0.5, 0.12), Vector3(0.86, 0.54, 0.2), pale, 20)
	kit.capsule(Vector3(0.02, -0.08, 0.14), 0.19, 0.95, pale, Vector3(0, 0, -0.08), 16)
	kit.ball(Vector3(0.12, 0.38, 0.18), Vector3(0.48, 0.4, 0.24), pale, 20)
	kit.ball(Vector3(0.34, 0.31, 0.2), Vector3(0.36, 0.25, 0.2), Color("#f3d9a6"), 16)
	kit.ball(Vector3(0.05, 0.56, 0.2), Vector3(0.28, 0.2, 0.2), pale, 14)
	for x: float in [-0.08, 0.12]:
		kit.ball(Vector3(x, 0.7, 0.16), Vector3(0.12, 0.34, 0.12), pale, 12, Vector3(0, 0, 0.12))
	kit.ball(Vector3(0.19, 0.42, 0.31), Vector3(0.09, 0.11, 0.06), Color("#2a1836"), 12)
	kit.ball(Vector3(0.46, 0.35, 0.29), Vector3(0.06, 0.05, 0.05), Color("#7a4a30"), 8)
	kit.capsule(Vector3(0.03, -0.16, 0.27), 0.06, 0.42, Color("#e8433f"), Vector3(0, 0, PI / 2.0 - 0.12), 10)
	view.add_child(kit.node())
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	picture.save_png("%s/client/art/cash.png" % OS.get_cmdline_user_args()[0])
	quit()
