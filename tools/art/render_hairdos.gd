extends SceneTree
## Renders the hair of the adventurers into client/art/heroes/hairdo_*.png, for the buttons:
##   godot --path client -s ../tools/art/render_hairdos.gd [-- <folder> <size>]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var to := args[0] if args.size() > 0 else "res://art/heroes"
	var size := int(args[1]) if args.size() > 1 else 128
	var view := SubViewport.new()
	view.size = Vector2i(1024, 1024)
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	load("res://scripts/hero.gd").light_up(view)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(lens)
	lens.make_current()
	for body: String in ["man", "woman"]:
		for i in 5:
			var person: Node3D = load("res://scripts/avatar.gd").new()
			view.add_child(person)
			person.chin_up = 0.0
			person.whole = true
			person.dress({"body": body, "outfit": "adventurer", "skin": "#f3cfae", "hair": "#2b1d17" if body == "man" else "#6b3f22", "shirt": "#e2574c", "hairdo": str(i + 1)})
			person.rotation.y = 0.55
			person._blink = 9.0
			lens.size = 0.62 if body == "man" else 0.72
			lens.position = Vector3(0.02, 1.52 if body == "man" else 1.42, 6)
			while person._size != 0:  # until it is the whole one
				await process_frame
			await create_timer(0.1).timeout
			await RenderingServer.frame_post_draw
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGBA8)
			picture.resize(size, size, Image.INTERPOLATE_LANCZOS)
			picture.save_png("%s/hairdo_%s_%d.png" % [to, body, i + 1])
			person.free()
	quit()
