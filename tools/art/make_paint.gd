extends SceneTree
## Paints the pictures that cover the ground and the plants, stroke by stroke. Those of the ground repeat without seams.
## Run from the project root (not headless): godot --path client -s ../tools/art/make_paint.gd -- <project root> [grass,sand,stones,foliage]

const SIZE := 1024

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for what: String in args[1].split(",") if args.size() > 1 else ["grass", "sand", "stones", "foliage"]:
		var view := SubViewport.new()
		view.size = Vector2i(SIZE, SIZE * 3 / 2 if what == "foliage" else SIZE)
		view.msaa_2d = Viewport.MSAA_8X
		view.disable_3d = true
		view.transparent_bg = what == "foliage"
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var brush := Brush.new()
		brush.what = what
		view.add_child(brush)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		if what == "foliage":
			picture.convert(Image.FORMAT_RGBA8)
			picture.fix_alpha_edges()
		else:
			picture.convert(Image.FORMAT_RGB8)
		picture.save_png("%s/client/art/paint_%s.png" % [args[0], what])
		print("paint_", what)
		view.queue_free()
	quit()


class Brush extends Node2D:
	var what := ""
	var _dice := RandomNumberGenerator.new()


	func _draw() -> void:
		_dice.seed = 5
		call("_" + what)


	func _any(from: float, to: float) -> float:
		return _dice.randf_range(from, to)


	func _spot() -> Vector2:
		return Vector2(_any(0, SIZE), _any(0, SIZE))


	## A shape near an edge is also drawn on the other side.
	func _shape(points: PackedVector2Array, color: Color) -> void:
		var box := Rect2(points[0], Vector2.ZERO)
		for p in points:
			box = box.expand(p)
		for x in [-SIZE, 0, SIZE]:
			for y in [-SIZE, 0, SIZE]:
				if Rect2(x, y, SIZE, SIZE).intersects(Rect2(box.position + Vector2(x, y) * 2.0, box.size)) or x == 0 and y == 0:
					draw_colored_polygon(Transform2D(0, Vector2(x, y)) * points, color)


	func _oval(at: Vector2, size: Vector2, turn: float, color: Color, rough := 0.0, corners := 18) -> void:
		var points := PackedVector2Array()
		for i in corners:
			var a := TAU * i / corners
			points.append(at + (Vector2(cos(a), sin(a)) * size * (1.0 + _any(-rough, rough))).rotated(turn))
		_shape(points, color)


	func _cloud(at: Vector2, size: float, color: Color) -> void:
		for i in 14:
			_oval(at, Vector2.ONE * size * (1.0 - i / 14.0), 0.0, color, 0.05, 22)


	func _blade(root: Vector2, lean: float, long: float, wide: float, color: Color) -> void:
		var way := Vector2(sin(lean), -cos(lean))
		var side := way.orthogonal() * wide / 2.0
		var bend := way.orthogonal() * long * 0.12 * signf(lean)
		var middle := root + way * long * 0.55 - bend
		_shape([root - side, middle - side * 0.8, root + way * long, middle], color.darkened(0.12))
		_shape([root + side, middle, root + way * long, middle + side * 0.8], color)


	func _grass() -> void:
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color("#5b8527"))
		for i in 16:
			_cloud(_spot(), _any(120, 260), Color(Color("#35601a") if i % 2 else Color("#7c9a30"), 0.045))
		var greens: Array[Color] = [Color("#4d7822"), Color("#598627"), Color("#66922c"), Color("#749d32"), Color("#84a93a"), Color("#97b546")]
		for layer in 6:
			for i in [900, 900, 850, 700, 430, 170][layer]:
				var root := _spot()
				if layer in [0, 2, 4]:
					_oval(root + Vector2(0, 3), Vector2(13, 6), 0.0, Color(0.12, 0.22, 0.03, 0.12))
				var tint: Color = greens[layer].lerp(greens[_dice.randi() % 6], 0.2)
				for k in 5:
					_blade(root + Vector2((k - 2) * 4.0 + _any(-3, 3), _any(-3, 3)), (k - 2) * 0.27 + _any(-0.2, 0.2), _any(24, 46), _any(5, 8), tint.lightened(_any(0, 0.1)))
		for i in 26:  # clover
			var at := _spot()
			for k in 5:
				var leaf := at + Vector2(_any(-26, 26), _any(-18, 18))
				for j in 3:
					_oval(leaf + Vector2.from_angle(TAU * j / 3.0 + k) * 6.0, Vector2(6.5, 5.5), 0.0, Color("#5f9a35").lightened(_any(0, 0.16)))


	func _sand() -> void:
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color("#c69a66"))
		for i in 40:
			_cloud(_spot(), _any(70, 210), Color([Color("#a87c4c"), Color("#dfba86"), Color("#b98b58")][i % 3], 0.045))
		for i in 800:
			_oval(_spot(), Vector2(_any(6, 26), _any(3, 9)), _any(-0.4, 0.4), Color(Color("#93683d") if i % 2 else Color("#ecca98"), 0.17), 0.12)
		for i in 1500:
			_oval(_spot(), Vector2.ONE * _any(1.5, 4.0), 0.0, Color(Color("#7f5833") if i % 3 else Color("#f3d9ae"), 0.5), 0.0, 7)
		for i in 210:
			var size := Vector2(_any(6, 17), 0)
			size.y = size.x * _any(0.6, 0.8)
			var at := _spot()
			_stone(at, size, _any(-0.5, 0.5), Color("#a7937a").lerp(Color("#cdb894"), _dice.randf()))


	func _stone(at: Vector2, size: Vector2, turn: float, color: Color) -> void:
		_oval(at + Vector2(size.x * 0.12, size.y * 0.3), size * 1.12, turn, Color(0.24, 0.15, 0.07, 0.45), 0.05)
		_oval(at, size, turn, color.darkened(0.22), 0.05)
		_oval(at - size * Vector2(0.06, 0.1), size * 0.86, turn, color, 0.05)
		_oval(at - size * Vector2(0.2, 0.28), size * 0.5, turn, Color(color.lightened(0.35), 0.6), 0.06)


	func _stones() -> void:
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color("#6d6446"))
		for i in 700:
			_oval(_spot(), Vector2(_any(4, 14), _any(4, 9)), _any(0, 3), Color(Color("#5d7a2c") if i % 3 else Color("#8a7650"), 0.5), 0.15, 9)
		# Flat stones that nearly touch: the space around each point of a crooked grid.
		const MANY := 7
		var cell := SIZE / float(MANY)
		var spots := {}
		for y in MANY:
			for x in MANY:
				spots[Vector2i(x, y)] = Vector2(x + 0.5 + _any(-0.27, 0.27) + 0.5 * (y % 2), y + 0.5 + _any(-0.27, 0.27)) * cell
		for y in MANY:
			for x in MANY:
				var at: Vector2 = spots[Vector2i(x, y)]
				var room := PackedVector2Array([at + Vector2(-200, -200), at + Vector2(200, -200), at + Vector2(200, 200), at + Vector2(-200, 200)])
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						if dx or dy:
							var wrapped := Vector2i(posmod(x + dx, MANY), posmod(y + dy, MANY))
							var other: Vector2 = spots[wrapped] + Vector2(x + dx - wrapped.x, y + dy - wrapped.y) * cell
							room = _cut(room, (at + other) / 2.0, (other - at).normalized())
				var color: Color = [Color("#b9ad97"), Color("#a79c88"), Color("#c9bda4"), Color("#9d9587"), Color("#bba98a")][_dice.randi() % 5]
				var round := _soften(room, at, 0.9)
				_shape(Transform2D(0, Vector2(3, 7)) * round, Color(0.13, 0.12, 0.05, 0.55))
				_shape(round, color.darkened(0.25))
				_shape(_soften(room, at - Vector2(1, 4), 0.85), color)
				_shape(_soften(room, at - Vector2(5, 9), 0.66), Color(color.lightened(0.18), 0.55))
				for i in 9:
					_oval(at + Vector2(_any(-46, 46), _any(-40, 40)), Vector2(_any(4, 16), _any(2, 6)), _any(-1, 1), Color(color.darkened(0.3) if i % 2 else color.lightened(0.3), 0.26), 0.15)
		for i in 150:  # grass in the gaps
			var at := _spot()
			if get_nearest(spots.values(), at) > cell * 0.52:
				for k in 4:
					_blade(at + Vector2(k * 4 - 6, 0), (k - 1.5) * 0.35, _any(14, 28), 6, Color("#6b942f").lightened(_any(0, 0.2)))


	func get_nearest(list: Array, at: Vector2) -> float:
		var best := INF
		for spot: Vector2 in list:
			var gap := (spot - at).abs()
			best = minf(best, Vector2(minf(gap.x, SIZE - gap.x), minf(gap.y, SIZE - gap.y)).length())
		return best


	func _cut(shape: PackedVector2Array, at: Vector2, out: Vector2) -> PackedVector2Array:
		var kept := PackedVector2Array()
		for i in shape.size():
			var a := shape[i]
			var b := shape[(i + 1) % shape.size()]
			var da := (a - at).dot(out)
			var db := (b - at).dot(out)
			if da <= 0.0:
				kept.append(a)
			if (da < 0.0) != (db < 0.0):
				kept.append(a.lerp(b, da / (da - db)))
		return kept


	## The same shape, smaller and with round corners.
	func _soften(shape: PackedVector2Array, at: Vector2, by: float) -> PackedVector2Array:
		var soft := shape
		for turn in 3:
			var next := PackedVector2Array()
			for i in soft.size():
				var a := soft[i]
				var b := soft[(i + 1) % soft.size()]
				next.append(a.lerp(b, 0.25))
				next.append(a.lerp(b, 0.75))
			soft = next
		for i in soft.size():
			soft[i] = at + (soft[i] - at) * by
		return soft


	## Six bunches, in gray so that every plant can give them its color: broad leaves, blossoms, needles, small leaves, tall grass, flowers on stems.
	func _foliage() -> void:
		for i in 6:
			var middle := Vector2(256 + 512 * (i % 2), 256 + 512 * (i / 2))
			match i:
				0: _bunch(middle, 96, 84, 0.56)
				1: _blossoms(middle)
				2: _needles(middle)
				3: _bunch(middle, 150, 62, 0.54)
				4: _stems(middle, false)
				5: _stems(middle, true)


	func _stems(middle: Vector2, flowers: bool) -> void:
		var foot := middle + Vector2(0, 225)
		for i in 60:
			var t := i / 59.0
			var x := _any(-1, 1)
			var root := foot + Vector2(x * 105.0, -26.0 * (1.0 - t) * (1.0 - x * x))
			var long := lerpf(390.0, 170.0, t) * _any(0.7, 1.05) * (1.0 - 0.35 * absf(x)) * (0.72 if flowers else 1.0)
			var lean := x * 0.6 + _any(-0.16, 0.16)
			_reed(root, lean, long, _any(15, 24), lerpf(0.34, 0.86, t) + _any(-0.07, 0.07))
		if flowers:
			for i in 15:
				var x := (fposmod(i * 0.618, 1.0) - 0.5) * 2.0
				var at := foot + Vector2(x * 180.0, -330.0 + 170.0 * absf(x) + 130.0 * (i / 14.0))
				for k in 5:
					_petal(at + Vector2(1, 5) + Vector2.from_angle(TAU * k / 5.0 + i) * 21.0, 19.0, 0.55)
				for k in 5:
					_petal(at + Vector2.from_angle(TAU * k / 5.0 + i) * 20.0, 16.0, 1.0)
				draw_circle(at, 10.0, Color.from_hsv(0, 0, 0.72))


	func _reed(root: Vector2, lean: float, long: float, wide: float, light: float) -> void:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var spine := PackedVector2Array()
		for k in 7:
			var t := k / 6.0
			var at := root + Vector2(sin(lean * (0.4 + t)), -cos(lean * (0.4 + t))) * long * t
			var half := wide * 0.5 * (1.0 - t * t)
			spine.append(at)
			left.append(at - Vector2(half, 0))
			right.append(at + Vector2(half, 0))
		for k in 6:
			var shade := light * (0.72 + 0.36 * k / 5.0)
			draw_colored_polygon([left[k] - Vector2(2, 0), right[k] + Vector2(2, 0), right[k + 1] + Vector2(2, 0), left[k + 1] - Vector2(2, 0)], Color.from_hsv(0, 0, shade * 0.5))
		for k in 6:
			var shade := light * (0.72 + 0.36 * k / 5.0)
			if k < 5:
				draw_colored_polygon([left[k], spine[k], spine[k + 1], left[k + 1]], Color.from_hsv(0, 0, minf(shade * 1.12, 1.0)))
				draw_colored_polygon([spine[k], right[k], right[k + 1], spine[k + 1]], Color.from_hsv(0, 0, shade * 0.86))
			else:
				draw_colored_polygon([left[k], right[k], spine[k + 1]], Color.from_hsv(0, 0, minf(shade * 1.12, 1.0)))


	func _bunch(middle: Vector2, many: int, long: float, wide: float) -> void:
		for i in many:
			var t := i / (many - 1.0)  # from the back to the front
			var out := sqrt(1.0 - t) * (238.0 - long * 0.62)
			var a := i * 2.39996 + _any(-0.2, 0.2)
			var at := middle + Vector2(cos(a), sin(a)) * out
			var way := (Vector2(cos(a), sin(a)) + Vector2(_any(-0.5, 0.5), 0.35 + _any(-0.4, 0.4))).normalized()
			_leaf(at, way, long * _any(0.85, 1.15), wide, lerpf(0.38, 0.86, t) + _any(-0.09, 0.12))


	func _leaf(at: Vector2, way: Vector2, long: float, wide: float, light: float) -> void:
		var side := way.orthogonal()
		var from := at - way * long * 0.45
		var halves: Array = [PackedVector2Array(), PackedVector2Array()]
		var edge := PackedVector2Array()
		for h in 2:
			var points := PackedVector2Array([from])
			for k in range(1, 8):
				var t := k / 8.0
				points.append(from + way * long * t + side * (1.0 if h else -1.0) * long * wide * 0.5 * pow(sin(PI * pow(t, 0.8)), 0.85))
			points.append(from + way * long)
			halves[h] = points
		edge.append_array(halves[0])
		for k in range(7, 0, -1):
			edge.append(halves[1][k])
		var grown := PackedVector2Array()
		for p in edge:
			grown.append(at + (p - at) * 1.09 + Vector2(1.5, 4))
		draw_colored_polygon(grown, Color(Color.from_hsv(0, 0, light * 0.42), 1.0))
		var lit := side.y < 0.0  # the half that faces the sky
		draw_colored_polygon(halves[1], Color.from_hsv(0, 0, clampf(light * (1.13 if lit else 0.84), 0, 1)))
		draw_colored_polygon(halves[0], Color.from_hsv(0, 0, clampf(light * (0.84 if lit else 1.13), 0, 1)))
		draw_line(from, from + way * long * 0.9, Color.from_hsv(0, 0, clampf(light * 1.32, 0, 1)), 2.5, true)


	func _blossoms(middle: Vector2) -> void:
		for i in 16:  # a few leaves and twigs behind, so the edge is ragged
			var a := i * 2.39996
			_leaf(middle + Vector2(cos(a), sin(a)) * _any(110, 190), Vector2(cos(a + _any(-0.6, 0.6)), sin(a)).normalized(), _any(50, 74), 0.42, _any(0.3, 0.42))
		for i in 74:
			var t := i / 73.0
			var a := i * 2.39996 + _any(-0.3, 0.3)
			var at := middle + Vector2(cos(a), sin(a)) * minf(sqrt(1.0 - t) * 175.0 + _any(-45, 55), 212.0)
			var big := _any(17, 31)
			var light := lerpf(0.5, 0.95, t * 0.6 + 0.4 * _dice.randf()) - 0.12 * (at.y - middle.y) / 200.0
			var turn := _any(0, 1.2)
			for k in 5:
				_petal(at + Vector2(2, 5) + Vector2.from_angle(TAU * k / 5.0 + turn) * big * 0.62, big * 0.68, light * 0.62)
			for k in 5:
				_petal(at + Vector2.from_angle(TAU * k / 5.0 + turn) * big * 0.6, big * 0.58, light)
				_petal(at + Vector2.from_angle(TAU * k / 5.0 + turn) * big * 0.68 - Vector2(2, 3), big * 0.36, minf(light * 1.14, 1.0))
			draw_circle(at, big * 0.24, Color.from_hsv(0, 0, light * 0.62), true, -1.0, true)


	func _petal(at: Vector2, big: float, light: float) -> void:
		draw_circle(at, big, Color.from_hsv(0, 0, light), true, -1.0, true)


	func _needles(middle: Vector2) -> void:
		for i in 34:  # twigs that hang down and out, like a branch of a pine seen from the front
			var t := i / 33.0
			var x := (fposmod(i * 0.618, 1.0) - 0.5) * 2.0
			var from := middle + Vector2(x * 110.0, -170.0 + t * 110.0)
			var way := Vector2(x * 0.9 + _any(-0.15, 0.15), 1.0).normalized()
			var long := lerpf(285.0, 170.0, t) * (1.0 - 0.25 * absf(x))
			var light := lerpf(0.36, 0.86, t)
			for k in 15:
				var s := k / 14.0
				var root := from + way * long * s
				for side: float in [-1.0, 1.0]:
					var needle := (way + way.orthogonal() * side * lerpf(1.1, 0.5, s)).normalized() * lerpf(46.0, 22.0, s)
					draw_colored_polygon([root - way * 7.0, root + needle + Vector2(1, 4), root + way * 9.0], Color.from_hsv(0, 0, light * 0.5))
					draw_colored_polygon([root - way * 5.0, root + needle, root + way * 6.0], Color.from_hsv(0, 0, clampf(light * (1.1 if side * way.orthogonal().y < 0 else 0.9) + 0.12 * s, 0, 1)))
