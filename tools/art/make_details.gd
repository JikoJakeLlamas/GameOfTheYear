extends SceneTree
## Paints client/art/detail.png: the close-up wear of things. It repeats without seams. Middle gray changes nothing.
## Red: wood grain along x. Green: plaster with stains and cracks. Blue: weathered roof tiles. Alpha: bark, furrows along y.
## Run from the project root: godot --headless --path client -s ../tools/art/make_details.gd -- <project root>

const SIZE := 512


func _initialize() -> void:
	var grain := _noise(1, 0.035, Vector2i(48, SIZE))
	var fine := _noise(2, 0.16, Vector2i(32, SIZE))
	var stain := _noise(3, 0.008, Vector2i(SIZE, SIZE))
	var speck := _noise(4, 0.09, Vector2i(SIZE, SIZE))
	var crack := _noise(5, 0.011, Vector2i(SIZE, SIZE), 3)
	var furrow := _noise(6, 0.045, Vector2i(SIZE, 72), 3)
	var drip := _noise(7, 0.05, Vector2i(SIZE, 48))
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var knots: Array[Vector2] = []
	for i in 7:
		knots.append(Vector2(random.randf(), random.randf()) * SIZE)
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			# The grain bends around the knots.
			var bend := 0.0
			var knot := 0.0
			for at in knots:
				var away := Vector2(wrapf(x - at.x, -SIZE / 2.0, SIZE / 2.0), wrapf(y - at.y, -SIZE / 2.0, SIZE / 2.0))
				var near := exp(-pow(away.x / 34.0, 2) - pow(away.y / 13.0, 2))
				bend += near * 14.0 * signf(away.y)
				knot = maxf(knot, exp(-pow(away.x / 11.0, 2) - pow(away.y / 5.0, 2)))
			var row := posmod(roundi(y - bend), SIZE)
			var lines := _at(grain, x, row)
			var wood := 0.5 + (lines - 0.5) * 0.75 + (_at(fine, x, row) - 0.5) * 0.45
			wood -= 0.4 * (1.0 - smoothstep(0.0, 0.035, absf(lines - 0.36))) + 0.32 * knot
			var split := 1.0 - smoothstep(0.0, 0.012, absf(_at(crack, x, y) - 0.5))
			split *= smoothstep(0.52, 0.66, _at(stain, y, x))
			var plaster := 0.5 + (_at(stain, x, y) - 0.5) * 0.55 + (_at(speck, x, y) - 0.5) * 0.3 - split * 0.42
			var worn := 0.5 + (_at(speck, y, x) - 0.5) * 0.7 + (_at(drip, x, y) - 0.5) * 0.55
			var ridges := absf(_at(furrow, x, y) - 0.5) * 2.0
			var bark := 0.12 + 0.62 * smoothstep(0.0, 0.45, ridges) + (_at(speck, x, y) - 0.5) * 0.35
			image.set_pixel(x, y, Color(clampf(wood, 0, 1), clampf(plaster, 0, 1), clampf(worn, 0, 1), clampf(bark, 0, 1)))
	image.save_png(OS.get_cmdline_user_args()[0] + "/client/art/detail.png")
	quit()


## Seamless noise from 0 to 1, stretched to a square.
func _noise(own_seed: int, frequency: float, size: Vector2i, octaves := 4) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = own_seed
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var image := noise.get_seamless_image(size.x, size.y)
	image.convert(Image.FORMAT_RF)
	if size != Vector2i(SIZE, SIZE):
		image.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	return image


func _at(image: Image, x: int, y: int) -> float:
	return image.get_pixel(x, y).r
