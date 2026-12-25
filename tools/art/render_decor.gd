extends SceneTree
## Renders the decorations the things players make and the weather into client/art, so icons always match the game.
## Run from the project root: godot --path client -s ../tools/art/render_decor.gd -- <project root> [names, separated by commas]

func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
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
	lens.rotation.x = -0.6
	view.add_child(lens)
	lens.make_current()
	# By name: scripts run with -s start before class names are known.
	var models: GDScript = load("res://scripts/decor_models.gd")
	var crafts: GDScript = load(OS.get_cmdline_user_args()[0] + "/tools/art/icon_models.gd")
	var trees: GDScript = load("res://scripts/tree_models.gd")
	var furniture: GDScript = load("res://scripts/furniture_models.gd")
	var stairs: GDScript = load("res://scripts/stair_models.gd")
	var flights: Array[String] = []
	for design: String in stairs.DESIGNS:
		flights.append("stairs_" + design)
	var vehicles: GDScript = load("res://scripts/vehicle_models.gd")
	var paints: Array = JSON.parse_string(FileAccess.get_file_as_string("%s/server/src/catalog.json" % OS.get_cmdline_user_args()[0]))["vehicles"]["colors"]
	var painted: Array[String] = []
	for vehicle: String in vehicles.KINDS:
		for i in paints.size():
			painted.append("%s_%d" % [vehicle, i])
	var orchard: Array[String] = []
	for kind: String in ["calamansi", "banana", "coconut", "mango"]:
		orchard.append_array([kind + "_tree", kind + "_sapling"])
	var args := OS.get_cmdline_user_args()
	var only := args[1].split(",") if args.size() > 1 else PackedStringArray()
	for kind: String in models.PARTS + crafts.PARTS + furniture.KINDS + flights + painted + orchard + ["remove"] + PORTRAITS.keys():
		if kind == "rail" or not (only.is_empty() or kind in only):
			continue
		if PORTRAITS.has(kind):
			await _portrait(view, lens, kind)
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
		elif kind in flights:
			var steps := MeshInstance3D.new()
			steps.mesh = stairs.mesh(kind.trim_prefix("stairs_"))
			steps.rotation.y = 0.75
			holder.add_child(steps)
			bounds = steps.mesh.get_aabb().grow(0.25)
		elif kind in furniture.KINDS:
			var piece := MeshInstance3D.new()
			piece.mesh = furniture.mesh(kind)
			piece.rotation.y = 0.5
			holder.add_child(piece)
			bounds = piece.mesh.get_aabb().grow(0.1)
		elif kind in painted:
			var vehicle: Node3D = vehicles.build(kind.get_slice("_", 0), Color(paints[int(kind.get_slice("_", 1))]))
			vehicle.rotation.y = 0.95
			holder.add_child(vehicle)
			bounds = (vehicle.get_node("Body") as MeshInstance3D).mesh.get_aabb().merge(AABB(Vector3(0, 0, -0.8), Vector3(0.01, 0.01, 1.7))).grow(0.35)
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
		if kind == "sprinkler":
			bounds = AABB(Vector3(-0.42, 0, -0.42), Vector3(0.84, 0.95, 0.84))  # the water may leave the picture
		lens.size = bounds.size.length() * 0.86
		lens.position = bounds.get_center() + lens.basis.z * 5.0
		view.size = Vector2i(384, 384) if kind in crafts.FULL + furniture.KINDS + flights + painted else Vector2i(128, 128)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		if kind in crafts.FULL + furniture.KINDS + flights + painted:
			picture = _fill(picture)
		picture.save_png("%s/client/art/%s.png" % [OS.get_cmdline_user_args()[0], kind])
		view.size = Vector2i(128, 128)
		holder.free()
	quit()


## Cuts off the empty edges.
func _fill(picture: Image) -> Image:
	picture.convert(Image.FORMAT_RGBA8)
	var used := picture.get_region(picture.get_used_rect())
	var by := 120.0 / maxi(used.get_width(), used.get_height())
	used.resize(roundi(used.get_width() * by), roundi(used.get_height() * by), Image.INTERPOLATE_LANCZOS)
	var full := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	full.blit_rect(used, Rect2i(Vector2i.ZERO, used.get_size()), (Vector2i(128, 128) - used.get_size()) / 2)
	return full


## An animal's head and shoulders in a round frame, like the pictures of the llama, the hen and the cow.
## animal: [middle of the face, how much to show, color behind it, turn]
const PORTRAITS := {
	"duck": [Vector3(0.0, 0.68, 0.24), 0.62, Color("#5b9fc4"), 0.55],
	"goat": [Vector3(0.0, 1.2, 0.56), 0.92, Color("#6f8f4a"), 0.55],
	"pig": [Vector3(0.0, 0.7, 0.55), 0.92, Color("#a8743f"), 0.5],
	"sheep": [Vector3(0.0, 1.06, 0.6), 0.8, Color("#4f8fae"), 0.55],
	"bunny": [Vector3(0.0, 0.67, 0.26), 0.84, Color("#7fae55"), 0.5],
	"horse": [Vector3(0.0, 1.82, 0.88), 1.12, Color("#d9a14a"), 0.6],
	"horse_chestnut": [Vector3(0.0, 1.82, 0.88), 1.12, Color("#7fae55"), 0.6],
	"horse_black": [Vector3(0.0, 1.82, 0.88), 1.12, Color("#d9a14a"), 0.6],
	"horse_gray": [Vector3(0.0, 1.82, 0.88), 1.12, Color("#5b87b8"), 0.6],
	"horse_golden": [Vector3(0.0, 1.82, 0.88), 1.12, Color("#5f9f8a"), 0.6],
	"horse_pinto": [Vector3(0.0, 1.82, 0.88), 1.12, Color("#c9836a"), 0.6],
	"dog_tan": [Vector3(0.0, 0.85, 0.42), 0.68, Color("#5b9fc4"), 0.5],
	"dog_patch": [Vector3(0.0, 0.85, 0.42), 0.68, Color("#d98a4a"), 0.5],
	"dog_choco": [Vector3(0.0, 0.85, 0.42), 0.68, Color("#7fae55"), -0.5],
	"cat_orange": [Vector3(0.0, 0.67, 0.34), 0.54, Color("#4f9a8f"), 0.45],
	"cat_gray": [Vector3(0.0, 0.67, 0.34), 0.54, Color("#d9807a"), 0.45],
	"cat_calico": [Vector3(0.0, 0.67, 0.34), 0.54, Color("#8a78c4"), -0.45],
	"dog_shihtzu": [Vector3(0.0, 0.74, 0.38), 0.78, Color("#7a62c0"), 0.5],
	"dog_golden": [Vector3(0.0, 0.98, 0.5), 0.78, Color("#2f7f8f"), 0.5],
	"dog_husky": [Vector3(0.0, 0.99, 0.45), 0.86, Color("#c9553f"), 0.5],
	"dog_corgi": [Vector3(0.0, 0.8, 0.52), 0.8, Color("#3f8f63"), 0.5],
	"dog_dalmatian": [Vector3(0.0, 1.08, 0.5), 0.72, Color("#c2404a"), 0.5],
	"cat_persian": [Vector3(0.0, 0.66, 0.32), 0.64, Color("#7d5cc4"), 0.45],
	"cat_siamese": [Vector3(0.0, 0.86, 0.32), 0.6, Color("#d39a3e"), 0.45],
	"cat_mainecoon": [Vector3(0.0, 0.87, 0.4), 0.84, Color("#4f8a5a"), 0.45],
	"cat_bengal": [Vector3(0.0, 0.76, 0.36), 0.58, Color("#2b6f86"), 0.45],
	"llama_brown": [Vector3(0.0, 1.82, 0.62), 1.3, Color("#2f9a90"), 0.55],
	"llama_white": [Vector3(0.0, 1.82, 0.62), 1.3, Color("#d8a02e"), 0.55],
	"bird_parrot": [Vector3(0.0, 0.52, 0.08), 0.62, Color("#3f9a4a"), 0.75],
	"bird_owl": [Vector3(0.0, 0.58, 0.06), 0.68, Color("#3a4a86"), 0.4],
	"bird_cockatoo": [Vector3(0.0, 0.62, 0.08), 0.68, Color("#d46a86"), 0.7],
}


func _portrait(view: SubViewport, lens: Camera3D, kind: String) -> void:
	var spec: Array = PORTRAITS[kind]
	var holder := Node3D.new()
	view.add_child(holder)
	for part: String in ["", "_head"] + (["_wing"] if kind == "duck" else ["_fold", "_tail"] if kind.begins_with("bird") else []):
		var model := MeshInstance3D.new()
		model.mesh = load("res://art/animals/%s%s.res" % ["horse_chestnut" if kind == "horse" else kind, part])
		model.material_override = load("res://scripts/mesh_kit.gd").material()
		holder.add_child(model)
	if kind == "bird_cockatoo":
		var crest := MeshInstance3D.new()
		crest.mesh = load("res://art/animals/bird_cockatoo_crest.res")
		crest.material_override = load("res://scripts/mesh_kit.gd").material()
		holder.add_child(crest)
	holder.rotation.y = spec[3]
	var before := lens.rotation.x
	lens.rotation.x = -0.12
	lens.size = spec[1]
	lens.position = holder.basis * spec[0] + lens.basis.z * 5.0
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var from_middle := Vector2(x - 63.5, y - 63.5)
			var behind := (spec[2] as Color).lightened(0.25 * (1.0 - y / 128.0)).darkened(0.35 * from_middle.length() / 64.0)
			var color := behind.blend(picture.get_pixel(x, y))
			color.a = clampf(63.5 - from_middle.length(), 0.0, 1.0)
			picture.set_pixel(x, y, color)
	picture.save_png("%s/client/art/%s.png" % [OS.get_cmdline_user_args()[0], kind])
	lens.rotation.x = before
	holder.free()
