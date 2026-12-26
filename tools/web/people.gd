extends SceneTree
## Puts each whole adventurer and hairstyle into a pack of its own, for the game in the browser. build-web.bat runs it:
##   godot --headless --path client -s ../tools/web/people.gd -- <folder>
## The first download has only the light ones (see exclude_filter in export_presets.cfg). Hero gets these when a look is chosen.

const FROM := "res://art/heroes/full/"

func _initialize() -> void:
	var to := OS.get_cmdline_user_args()[0]
	var all := 0
	var names := {}
	for file in DirAccess.get_files_at(FROM):
		if file.get_extension() == "res" or file.get_extension() == "png" and not file.ends_with("_mask.png"):
			names[file.get_basename()] = true
	for name: String in names:
		# Some models use the picture of another part, and man_cut is only a picture.
		var files := PackedStringArray()
		if FileAccess.file_exists(FROM + name + ".res"):
			files.append(FROM + name + ".res")
		for picture: String in ["%s%s.png.import" % [FROM, name], "%s%s_mask.png.import" % [FROM, name]]:
			if not FileAccess.file_exists(picture):
				continue
			var about := ConfigFile.new()
			about.load(picture)
			files.append(picture)
			files.append_array(about.get_value("deps", "dest_files"))
		var pack := PCKPacker.new()
		var path := "%s/hero_%s.pck" % [to, name]
		pack.pck_start(path)
		for one in files:
			if pack.add_file(one, one) != OK:
				push_error("%s is missing" % one)
				quit(1)
				return
		pack.flush()
		all += FileAccess.get_file_as_bytes(path).size()
	print("packs with whole people: %.1f MB" % (all / 1e6))
	quit()
