class_name Photos
## Pictures the player took. They stay on this device: an album inside the game, and a copy in the phone's own Pictures.

const MOST := 40  # the album never throws anything away by itself
const WIDTH := 1920
const SMALL := 320

static var folder := "user://photos"  # tests replace both
static var gallery := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Llama Town")


## The names of all photos, newest first.
static func all() -> PackedStringArray:
	var names := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return names
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".jpg") and not file.ends_with("_small.jpg"):
			names.append(file.get_basename())
	names.sort()
	names.reverse()
	return names


static func is_full() -> bool:
	return all().size() >= MOST


## Returns {name, in_gallery}, or an empty name when the album could not be written.
static func save(picture: Image) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(folder)
	picture.convert(Image.FORMAT_RGB8)
	if picture.get_width() > WIDTH:
		picture.resize(WIDTH, roundi(picture.get_height() * float(WIDTH) / picture.get_width()), Image.INTERPOLATE_BILINEAR)
	var now := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	var id := "%s-%03d" % [now, Time.get_ticks_msec() % 1000]
	var jpg := picture.save_jpg_to_buffer(0.92)
	if not _write("%s/%s.jpg" % [folder, id], jpg):
		return {"name": "", "in_gallery": false}
	var small := picture.duplicate() as Image
	small.resize(SMALL, roundi(small.get_height() * float(SMALL) / small.get_width()), Image.INTERPOLATE_LANCZOS)
	_write("%s/%s_small.jpg" % [folder, id], small.save_jpg_to_buffer(0.85))
	var copied := false
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(jpg, "Llama Town %s.jpg" % id, "image/jpeg")
		copied = true
	elif gallery.is_absolute_path():
		# Android 11 and newer puts this straight into the Gallery. Older phones refuse, and then the album is all there is.
		if not OS.has_feature("android"):
			DirAccess.make_dir_recursive_absolute(gallery)
		copied = _write("%s/%s.jpg" % [gallery, id], jpg)
	return {"name": id, "in_gallery": copied}


static func _write(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_buffer(bytes)


static func picture(id: String, small := false) -> Texture2D:
	var image := Image.load_from_file("%s/%s%s.jpg" % [folder, id, "_small" if small else ""])
	return ImageTexture.create_from_image(image) if image else null


## Takes it out of the album. The copy in the phone's Pictures stays.
static func remove(id: String) -> void:
	for ending: String in ["", "_small"]:
		DirAccess.remove_absolute("%s/%s%s.jpg" % [folder, id, ending])
