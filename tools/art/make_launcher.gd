extends SceneTree
## Makes every logo and icon of the game from docs/art/app-icon.png: in the game, for Android, and for the website.
## Phones cut icons into round, square and drop shapes, so some have the picture smaller, on a morning sky.
## Run after changing the picture: godot --headless --path client -s ../tools/art/make_launcher.gd -- <project root>

const CANVAS := 432
const ROUND := 118.0  # the corners of the golden frame, in the 512 pixel icon. Outside them the picture is black
const INSIDE := 236  # the whole picture with its golden frame still fits in the smallest circle


func _initialize() -> void:
	var root_dir: String = OS.get_cmdline_user_args()[0]
	var icon := Image.load_from_file(root_dir + "/docs/art/app-icon.png")
	icon.convert(Image.FORMAT_RGBA8)
	icon.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	for y in 512:
		for x in 512:
			var q := (Vector2(x + 0.5, y + 0.5) - Vector2(256, 256)).abs() - Vector2.ONE * (255.0 - ROUND)
			var color := icon.get_pixel(x, y)
			color.a = clampf(ROUND - q.max(Vector2.ZERO).length(), 0.0, 1.0)
			icon.set_pixel(x, y, color)
	icon.save_png(root_dir + "/client/art/app_icon.png")
	var web := root_dir + "/tools/web/static/"
	icon.save_png(web + "icon-512.png")
	var small: Image = icon.duplicate()
	small.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	small.save_png(root_dir + "/client/art/launcher/icon.png")
	small.save_png(web + "icon-192.png")
	var whole: Image = icon.duplicate()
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
	# Browsers cut a circle of 80% out of this one at most, and iPhones only round the corners.
	_on_sky(back, whole, 512, 372).save_png(web + "icon-maskable-512.png")
	_on_sky(back, whole, 180, 172).save_png(web + "apple-touch-icon.png")
	quit()


func _on_sky(sky: Image, picture: Image, size: int, inside: int) -> Image:
	var all: Image = sky.duplicate()
	all.resize(size, size, Image.INTERPOLATE_LANCZOS)
	var top: Image = picture.duplicate()
	top.resize(inside, inside, Image.INTERPOLATE_LANCZOS)
	all.blend_rect(top, Rect2i(0, 0, inside, inside), Vector2i.ONE * ((size - inside) / 2))
	all.convert(Image.FORMAT_RGB8)
	return all
