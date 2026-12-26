extends SceneTree
## Brings the pieces of the interface into the game, with colors a little stronger than Blender makes them.
## godot --headless -s tools/art/take_ui.gd -- <folder of pictures> <folder in the game>
## Make the pictures with tools/blender/ui_kit.py first.

func _init() -> void:
	var folders := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(folders[1])
	for file in DirAccess.get_files_at(folders[0]):
		if not file.ends_with(".png") or file.begins_with("vine"):
			continue
		var image := Image.load_from_file(folders[0].path_join(file))
		image.convert(Image.FORMAT_RGBA8)
		if not file.begins_with("swatch"):  # is white, to be painted in the game
			var bytes := image.get_data()
			for i in range(0, bytes.size(), 4):
				if bytes[i + 3] == 0:
					continue
				var grey := bytes[i] * 0.213 + bytes[i + 1] * 0.715 + bytes[i + 2] * 0.072
				for k in 3:
					bytes[i + k] = clampi(roundi(((grey + (bytes[i + k] - grey) * 1.22 - 127.5) * 1.06 + 127.5) * 1.05), 0, 255)
			image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes)
		image.fix_alpha_edges()
		image.save_png(folders[1].path_join(file))
	quit()
