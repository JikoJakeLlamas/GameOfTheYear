extends SceneTree
## Renders the farmer doing every move into client/art/move_*.png, for the buttons.
## Run from the project root: godot --path client -s ../tools/art/render_moves.gd -- <project root>

const LOOKS := [
	{"skin": "#d9a37a", "hair": "#2b1d17", "shirt": "#e2574c"},
	{"body": "woman", "skin": "#b57a50", "hair": "#6b3f22", "style": "bob", "outfit": "jeans", "shirt": "#f0b63a", "pants": "#3b7fc0", "shoes": "sneakers", "shoe_color": "#f3ead8"},
]
## When each move looks its best, in seconds, how the farmer is turned, and how much of the height fits on the button.
const MOMENTS := {"wave": [0.7, 0.0, 0.56], "clap": [0.55, 0.3, 0.52], "dance": [1.15, 0.0, 0.8], "cheer": [0.65, 0.0, 0.58], "heart": [1.0, 0.0, 0.66], "jump": [0.15, 0.0, 1.0], "bow": [0.8, 0.9, 1.0], "sit": [1.0, 0.25, 1.0], "pose": [1.0, 0.0, 0.58]}

func _initialize() -> void:
	RenderingServer.set_default_clear_color(Color.TRANSPARENT)
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.msaa_3d = Viewport.MSAA_4X
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	view.add_child(world)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 3.4
	lens.rotation.x = -0.25
	view.add_child(lens)
	lens.position = Vector3(0, 1.3, 0) + lens.basis.z * 6.0
	lens.make_current()
	var i := 0
	for move: String in MOMENTS:
		var person: Node3D = load("res://scripts/avatar.gd").new()
		view.add_child(person)
		person.chin_up = 0.1
		person.dress(LOOKS[i % 2])
		person.rotation.y = MOMENTS[move][1]
		person.emote(move)
		await create_timer(MOMENTS[move][0]).timeout
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		var part := picture.get_used_rect()
		part.size.y = roundi(part.size.y * MOMENTS[move][2])
		var used := picture.get_region(part)
		var by := 124.0 / maxi(used.get_width(), used.get_height())
		used.resize(roundi(used.get_width() * by), roundi(used.get_height() * by), Image.INTERPOLATE_LANCZOS)
		var full := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		full.blit_rect(used, Rect2i(Vector2i.ZERO, used.get_size()), (Vector2i(128, 128) - used.get_size()) / 2)
		full.save_png("%s/client/art/move_%s.png" % [OS.get_cmdline_user_args()[0], move])
		person.free()
		i += 1
	quit()
