extends SceneTree
## Paints client/art/surface.png, the one picture that gives every surface its look. It repeats without seams.
## Red: leaves. Green: blades of grass. Blue: stones with joints. Alpha: soft brush strokes. Middle gray changes nothing.
## Run from the project root: godot --path client -s ../tools/art/make_textures.gd -- <project root>

const SIZE := 512


class Leaves extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color(0.13, 0.13, 0.13))
		var random := RandomNumberGenerator.new()
		random.seed = 5
		for i in 2600:
			var at := Vector2(random.randf(), random.randf()) * SIZE
			var length := random.randf_range(17.0, 30.0)
			var turn := random.randf_range(-1.1, 1.1) + (PI if random.randf() < 0.25 else 0.0)
			var light := lerpf(0.2, 0.72, i / 2600.0) + random.randf_range(-0.1, 0.16)
			for x: float in [-SIZE, 0, SIZE]:
				for y: float in [-SIZE, 0, SIZE]:
					var spot := at + Vector2(x, y)
					if Rect2(-40, -40, SIZE + 80, SIZE + 80).has_point(spot):
						_leaf(spot, turn, length, light)

	func _leaf(at: Vector2, turn: float, length: float, light: float) -> void:
		var down := Vector2(sin(turn), cos(turn))
		var across := down.orthogonal() * length * 0.3
		for side: float in [-1.0, 1.0]:
			var half := PackedVector2Array([at, at + down * length * 0.25 + across * side * 0.85, at + down * length * 0.5 + across * side, at + down * length * 0.78 + across * side * 0.6, at + down * length])
			var shade := clampf(light * (1.12 if side * across.x < 0.0 else 0.84), 0.0, 1.0)
			draw_colored_polygon(half, Color(shade, shade, shade))
		var rim := light * 0.55
		draw_line(at, at + down * length * 0.9, Color(rim, rim, rim), 1.2, true)


class Grass extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color(0.42, 0.42, 0.42))
		var random := RandomNumberGenerator.new()
		random.seed = 8
		# From the back to the front, so nearer tufts cover the ones behind.
		for row in 74:
			for i in 34:
				var at := Vector2(random.randf() * SIZE, (row + random.randf()) * SIZE / 74.0)
				var tuft := random.randf_range(0.34, 0.62)
				for blade in 3:
					var tip := Vector2((blade - 1) * random.randf_range(3.0, 7.0), -random.randf_range(9.0, 19.0))
					var light := tuft + random.randf_range(-0.05, 0.1)
					for x: float in [-SIZE, 0, SIZE]:
						for y: float in [-SIZE, 0, SIZE]:
							var root := at + Vector2(x, y)
							if Rect2(-30, -30, SIZE + 60, SIZE + 60).has_point(root):
								draw_polygon([root - Vector2(1.7, 0), root + tip, root + Vector2(1.7, 0)],
										[Color(light, light, light) * 0.86, Color(light, light, light) * 1.2, Color(light, light, light) * 0.86])


func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var painted: Array[Image] = []
	for painter: Node2D in [Leaves.new(), Grass.new()]:
		view.add_child(painter)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		painted.append(view.get_texture().get_image())
		painter.free()
	var strokes := FastNoiseLite.new()
	strokes.seed = 4
	strokes.frequency = 0.0125
	strokes.fractal_octaves = 4
	var soft := strokes.get_seamless_image(SIZE, SIZE)
	var stones := _stones()
	var surface := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for x in SIZE:
		for y in SIZE:
			surface.set_pixel(x, y, Color(painted[0].get_pixel(x, y).r, painted[1].get_pixel(x, y).r, stones[y * SIZE + x], soft.get_pixel(x, y).r))
	surface.save_png(OS.get_cmdline_user_args()[0] + "/client/art/surface.png")
	quit()


## Rounded stones: each point belongs to its nearest center, and is darker close to the border.
func _stones() -> PackedFloat32Array:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	const CELLS := 7
	var centers := []
	var lights := []
	for i in CELLS * CELLS:
		centers.append(Vector2(i % CELLS + random.randf_range(0.2, 0.8), i / CELLS + random.randf_range(0.25, 0.75)) * SIZE / CELLS)
		lights.append(random.randf_range(0.42, 0.62))
	var out := PackedFloat32Array()
	out.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var cell := Vector2i(x * CELLS / SIZE, y * CELLS / SIZE)
			var first := INF
			var second := INF
			var light := 0.5
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var c := cell + Vector2i(dx, dy)
					var id := posmod(c.y, CELLS) * CELLS + posmod(c.x, CELLS)
					var center: Vector2 = centers[id] + Vector2(floori(c.x / float(CELLS)), floori(c.y / float(CELLS))) * SIZE
					var distance := Vector2(x, y).distance_to(center)
					if distance < first:
						second = first
						first = distance
						light = lights[id] + (center.y - y) * 0.0022
					elif distance < second:
						second = distance
			out[y * SIZE + x] = light * lerpf(0.45, 1.0, smoothstep(0.0, 11.0, second - first))
	return out
