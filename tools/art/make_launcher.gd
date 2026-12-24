extends SceneTree
## Fits the app icon into the round, square and drop shapes that Android phones cut icons into.
## Run: godot --headless --path client -s ../tools/art/make_launcher.gd -- <project root>, after cut_icons.gd changed app_icon.png.

const CANVAS := 432
const INSIDE := 236  # the whole picture with its golden frame still fits in the smallest circle


func _initialize() -> void:
	var root_dir: String = OS.get_cmdline_user_args()[0]
	var icon := Image.load_from_file(root_dir + "/client/art/app_icon.png")
	icon.convert(Image.FORMAT_RGBA8)
	var small: Image = icon.duplicate()
	small.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	small.save_png(root_dir + "/client/art/launcher/icon.png")
	icon.resize(INSIDE, INSIDE, Image.INTERPOLATE_LANCZOS)
	var front := Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	front.blit_rect(icon, Rect2i(0, 0, INSIDE, INSIDE), Vector2i.ONE * ((CANVAS - INSIDE) / 2))
	front.save_png(root_dir + "/client/art/launcher/front.png")
	# Behind it a morning sky with sunbeams.
	var back := Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	for y in CANVAS:
		for x in CANVAS:
			var from_middle := Vector2(x - CANVAS / 2.0, y - CANVAS / 2.0)
			var beam := smoothstep(-0.15, 0.15, sin(from_middle.angle() * 12.0))
			var color := Color("#ffe9a8").lerp(Color("#58b6e8"), smoothstep(60.0, 190.0, from_middle.length()))
			back.set_pixel(x, y, color.lightened(0.16 * beam))
	back.save_png(root_dir + "/client/art/launcher/back.png")
	quit()
