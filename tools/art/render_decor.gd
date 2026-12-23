extends SceneTree
## Renders the decorations the things players make and the weather into client/art, so icons always match the game.
## Run from the project root: godot --path client -s ../tools/art/render_decor.gd -- <project root>

func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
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
	lens.rotation.x = -0.6
	view.add_child(lens)
	lens.make_current()
	# By name: scripts run with -s start before class names are known.
	var models: GDScript = load("res://scripts/decor_models.gd")
	var crafts: GDScript = load(OS.get_cmdline_user_args()[0] + "/tools/art/icon_models.gd")
	var trees: GDScript = load("res://scripts/tree_models.gd")
	var orchard: Array[String] = []
	for kind: String in ["calamansi", "banana", "coconut", "mango"]:
		orchard.append_array([kind + "_tree", kind + "_sapling"])
	for kind: String in models.PARTS + crafts.PARTS + orchard + ["remove"]:
		if kind == "rail":
			continue
		var holder := Node3D.new()
		view.add_child(holder)
		var bounds := AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, 0.9, 0.9))
		if kind == "remove":
			for turn: float in [PI / 4.0, -PI / 4.0]:
				var bar := MeshInstance3D.new()
				bar.mesh = BoxMesh.new()
				bar.mesh.size = Vector3(1.1, 0.24, 0.1)
				bar.mesh.material = StandardMaterial3D.new()
				bar.mesh.material.albedo_color = Color("#e2574c")
				bar.rotation = Vector3(-0.6, 0, turn)
				bar.position.y = 0.45
				holder.add_child(bar)
		elif kind in orchard:
			var model := MeshInstance3D.new()
			model.mesh = trees.stages(kind.get_slice("_", 0))[3] if kind.ends_with("_tree") else crafts.mesh(kind)
			holder.add_child(model)
			bounds = model.mesh.get_aabb()
		else:
			for piece: Array in [[kind, 0.0]] + ([["rail", 0.0], ["rail", PI]] if kind == "fence" else []):
				var model := MeshInstance3D.new()
				model.mesh = (crafts if kind in crafts.PARTS else models).mesh(piece[0])
				model.rotation.y = piece[1]
				holder.add_child(model)
				bounds = bounds.merge(model.mesh.get_aabb())
		lens.size = bounds.size.length() * 0.86
		lens.position = bounds.get_center() + lens.basis.z * 5.0
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/client/art/%s.png" % [OS.get_cmdline_user_args()[0], kind])
		holder.free()
	quit()
