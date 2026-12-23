extends SceneTree
## Cuts UI icons out of docs/art into client/art. Run: godot --headless -s cut_icons.gd -- <project root>

const ICONS := {
	# name: [sheet, centre x, centre y, radius]
	"quests": ["farm-hud", 65, 200, 28], "build": ["farm-hud", 65, 300, 28],
	"inventory": ["farm-hud", 65, 401, 29], "craft": ["farm-hud", 65, 502, 29],
	"social": ["farm-hud", 65, 604, 28], "harvest": ["farm-hud", 1485, 687, 31],
	"coin": ["farm-hud", 1118, 34, 20], "plant": ["town-hud", 1018, 849, 30],
	"shop": ["town-hud", 1476, 849, 28],
	"town": ["town-hud", 55, 630, 27], "farm": ["town-hud", 1018, 849, 30],
	"greet": ["farm-hud", 65, 604, 28],
	"tomato": ["crops-stages", 1055, 164, 24], "corn": ["crops-stages", 547, 165, 24],
	"carrot": ["crops-stages", 550, 396, 29], "cabbage": ["crops-stages", 40, 398, 30],
	"egg": ["animals-collection", 992, 912, 40], "milk": ["animals-collection", 893, 908, 42],
	"wool": ["animals-collection", 1103, 908, 40], "feed": ["farm-medium", 1243, 200, 34],
	"chicken": ["animals-collection", 1018, 190, 48], "cow": ["animals-collection", 208, 180, 44],
	"llama": ["animals-collection", 393, 872, 36],
}


func _init() -> void:
	var root: String = OS.get_cmdline_user_args()[0]
	var sheets := {}
	var preview := Image.create(ICONS.size() * 128, 128, false, Image.FORMAT_RGBA8)
	preview.fill(Color("#2a2018"))
	var column := 0
	for icon: String in ICONS:
		var spec: Array = ICONS[icon]
		if not sheets.has(spec[0]):
			sheets[spec[0]] = Image.load_from_file("%s/docs/art/%s.png" % [root, spec[0]])
			sheets[spec[0]].convert(Image.FORMAT_RGBA8)
		var r: int = spec[3]
		var cut: Image = sheets[spec[0]].get_region(Rect2i(spec[1] - r, spec[2] - r, r * 2, r * 2))
		cut.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		_mask(cut, func(p: Vector2) -> float: return 63.0 - p.length())
		cut.save_png("%s/client/art/%s.png" % [root, icon])
		preview.blend_rect(cut, Rect2i(0, 0, 128, 128), Vector2i(column * 128, 0))
		column += 1
	# App icon: the source has black corners, so round them off to transparent.
	var app := Image.load_from_file(root + "/docs/art/app-icon.png")
	app.convert(Image.FORMAT_RGBA8)
	app.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	_mask(app, func(p: Vector2) -> float:
		var q := p.abs() - Vector2(254, 254) + Vector2(122, 122)
		return 122.0 - q.max(Vector2.ZERO).length())
	app.save_png(root + "/client/art/app_icon.png")
	preview.save_png(OS.get_cmdline_user_args()[1])
	quit()


func _mask(image: Image, inside: Callable) -> void:
	var half := image.get_size() / 2.0
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			color.a *= clampf(inside.call(Vector2(x + 0.5, y + 0.5) - half), 0.0, 1.0)
			image.set_pixel(x, y, color)
