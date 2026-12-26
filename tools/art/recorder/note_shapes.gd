extends SceneTree
## Writes down what decorations, furniture, stairs, vehicles and cups are made of, for the icons.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var all := {}
	for part: String in DecorModels.PARTS:
		all[part] = DecorModels.mesh(part).get_meta("ops")
	for kind: String in FurnitureModels.KINDS:
		all[kind] = FurnitureModels.mesh(kind).get_meta("ops")
	for design: String in StairModels.DESIGNS:
		all["stairs_" + design] = StairModels.mesh(design).get_meta("ops")
	var paper := Color("#f3e3c3")
	all["room_wall"] = WallModels.full(["room_wall", "room_wall"], paper, 2.7).mesh.get_meta("ops")
	all["room_door"] = WallModels.full(["room_door"], paper, 2.7).mesh.get_meta("ops")
	all["door"] = WallModels.door().mesh.get_meta("ops")
	var paints: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))["vehicles"]["colors"]
	for kind: String in VehicleModels.KINDS:
		for i in paints.size():
			var vehicle := VehicleModels.build(kind, Color(paints[i]))
			var ops := []
			for part: MeshInstance3D in vehicle.get_children():
				ops.append(["move", "", 1.0, [[part.position.x, part.position.y, part.position.z]]])
				ops.append_array(part.mesh.get_meta("ops"))
			all["%s_%d" % [kind, i]] = ops
			vehicle.free()
	FileAccess.open(args[1], FileAccess.WRITE).store_string(JSON.stringify(all))
	print(all.size(), " noted")
	quit()
