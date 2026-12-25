class_name ProduceModels
extends RefCounted
## One vegetable or fruit of each kind, as it flies from the field to the farmer.

const GREEN := Color("#4c9a35")
const LIGHT := Color("#79c043")

static var _made := {}  # item -> mesh


## About as big as half a tile, around the origin.
static func mesh(item: String) -> ArrayMesh:
	if not _made.has(item):
		var kit := MeshKit.new()
		_shape(kit, item)
		_made[item] = kit.build()
	return _made[item]


static func _shape(kit: MeshKit, item: String) -> void:
	var o := Vector3.ZERO
	match item:
		"tomato":
			for i in 5:
				var turn := TAU * i / 5.0
				kit.ball(Vector3(cos(turn) * 0.05, 0, sin(turn) * 0.05), Vector3(0.34, 0.33, 0.34), Color("#ea2f22"), 16)
			_cap(kit, Vector3(0, 0.19, 0), 0.15, 6)
		"carrot":
			kit.tube(Vector3(0, -0.06, 0), 0.02, 0.12, 0.44, Color("#f28322"), o, 16)
			kit.ball(Vector3(0, 0.16, 0), Vector3(0.24, 0.12, 0.24), Color("#f28322"), 16)
			for i in 4:
				kit.ring(Vector3(0, -0.16 + i * 0.09, 0), 0.052 + i * 0.022, 0.006, Color("#d96a14"), o, 16)
			_tuft(kit, Vector3(0, 0.2, 0), 0.3, 9)
		"corn":
			kit.ball(Vector3(0, 0.22, 0), Vector3(0.11, 0.14, 0.11), Color("#ffdc5c"), 10)
			for row in 8:
				for i in 10:
					var turn := TAU * (i + 0.5 * (row % 2)) / 10.0
					var wide := 0.105 * sqrt(1.0 - pow(row / 8.6, 2.6))
					kit.ball(Vector3(cos(turn) * wide, -0.1 + row * 0.05, sin(turn) * wide), Vector3(0.075, 0.06, 0.075), Color("#ffd23c").darkened(0.06 * ((i + row) % 2)), 7)
			for i in 5:
				var turn := TAU * i / 5.0
				kit.leaf(Vector3(cos(turn) * 0.06, -0.22, sin(turn) * 0.06), Vector3(cos(turn) * 0.15, 0.3, sin(turn) * 0.15), 0.16, LIGHT.darkened(0.08 * (i % 2)))
		"cabbage":
			kit.ball(o, Vector3(0.38, 0.34, 0.38), Color("#a9d872"), 18)
			for i in 10:
				var turn := TAU * i / 5.0 + (0.6 if i > 4 else 0.0)
				var low := 0.0 if i > 4 else 0.05
				kit.leaf(Vector3(cos(turn) * 0.1, -0.17, sin(turn) * 0.1), Vector3(cos(turn) * (0.2 + low), 0.25 - low * 2.0, sin(turn) * (0.2 + low)), 0.28, Color("#8fcf5a").darkened(0.1 * (i % 2)))
		"eggplant":
			kit.ball(Vector3(0, -0.08, 0), Vector3(0.28, 0.32, 0.28), Color("#5b2a7e"), 18)
			kit.ball(Vector3(0, 0.06, 0), Vector3(0.2, 0.34, 0.2), Color("#5b2a7e"), 18)
			kit.ball(Vector3(-0.07, -0.02, 0.1), Vector3(0.04, 0.12, 0.03), Color("#a377c4"), 8)
			_cap(kit, Vector3(0, 0.2, 0), 0.14, 5)
		"strawberry":
			kit.ball(Vector3(0, 0.05, 0), Vector3(0.32, 0.26, 0.32), Color("#e8283a"), 18)
			kit.tube(Vector3(0, -0.09, 0), 0.02, 0.145, 0.26, Color("#e8283a"), o, 18)
			for i in 16:
				var turn := i * 2.4
				var up := -0.12 + 0.017 * i
				var wide := 0.16 if up > 0.0 else 0.16 + up * 0.75
				kit.ball(Vector3(cos(turn) * wide, up, sin(turn) * wide), Vector3(0.022, 0.034, 0.022), Color("#ffe08a"), 6)
			_cap(kit, Vector3(0, 0.17, 0), 0.17, 7)
		"chili":
			for i in 7:
				var t := i / 6.0
				kit.ball(Vector3(0.09 * t * t, 0.16 - 0.38 * t, 0), Vector3(0.13 - 0.1 * t, 0.13, 0.13 - 0.1 * t), Color("#dd2a1c"), 12)
			_cap(kit, Vector3(0, 0.2, 0), 0.07, 5)
		"rice", "wheat":
			var gold := Color("#f0d58a") if item == "rice" else Color("#e5b04a")
			for stem in 5:
				var lean := Vector3((stem - 2) * 0.07, 0, 0.03 * (stem % 2))
				kit.pipe(Vector3(0, -0.24, 0), lean + Vector3(0, 0.08, 0), 0.01, Color("#c9b04e"))
				for i in 7:
					kit.ball(lean * (1.0 + i * 0.11) + Vector3(0.022 * (1 if i % 2 else -1), 0.06 + i * 0.033, 0), Vector3(0.045, 0.07, 0.045), gold.darkened(0.07 * (i % 2)), 7)
			kit.ring(Vector3(0, -0.08, 0), 0.05, 0.016, Color("#c4553c"), o, 14)
		"watermelon":
			kit.ball(o, Vector3(0.4, 0.36, 0.4), Color("#4f9a3c"), 22)
			for i in 8:
				var turn := TAU * i / 8.0
				var last := Vector3.ZERO
				for k in 9:
					var up := -1.4 + k * 0.35
					var next := Vector3(cos(turn + 0.07 * (k % 2)) * cos(up) * 0.186, sin(up) * 0.168, sin(turn + 0.07 * (k % 2)) * cos(up) * 0.186)
					if k:
						kit.pipe(last, next, 0.021, Color("#235c27"))
					last = next
			kit.pipe(Vector3(0, 0.17, 0), Vector3(0.05, 0.25, 0), 0.016, Color("#7a8f3c"))
		"onion":
			kit.ball(Vector3(0, -0.03, 0), Vector3(0.32, 0.29, 0.32), Color("#b5477a"), 18)
			kit.tube(Vector3(0, 0.13, 0), 0.08, 0.015, 0.14, Color("#c76a92"), o, 14)
			for i in 8:
				kit.leaf(Vector3(0, -0.17, 0), Vector3(cos(i * 0.8) * 0.05, -0.07, sin(i * 0.8) * 0.05), 0.015, Color("#efe3c4"))
			_tuft(kit, Vector3(0, 0.17, 0), 0.16, 4)
		"potato":
			kit.ball(o, Vector3(0.38, 0.27, 0.28), Color("#cfa468"), 18)
			kit.ball(Vector3(0.07, 0.03, 0.02), Vector3(0.26, 0.26, 0.26), Color("#cfa468"), 16)
			for i in 6:
				kit.ball(Vector3(-0.13 + i * 0.055, 0.03 * (i % 3), 0.128), Vector3(0.035, 0.018, 0.018), Color("#8f6a3c"), 6)
		"sunflower":
			for i in 28:
				var turn := TAU * i / 14.0 + (0.22 if i > 13 else 0.0)
				kit.leaf(Vector3(cos(turn) * 0.1, sin(turn) * 0.1, 0.0 if i > 13 else 0.02), Vector3(cos(turn) * 0.17, sin(turn) * 0.17, 0.03), 0.09, Color("#ffc928") if i > 13 else Color("#ffdc4a"))
			kit.ball(Vector3(0, 0, 0.03), Vector3(0.24, 0.24, 0.09), Color("#6b3f1d"), 16)
			for i in 14:
				kit.ball(Vector3(cos(i * 2.4) * 0.022 * sqrt(i) * 1.2, sin(i * 2.4) * 0.022 * sqrt(i) * 1.2, 0.075), Vector3.ONE * 0.022, Color("#c98a3a"), 6)
		"kalabasa":
			for i in 9:
				var turn := TAU * i / 9.0
				kit.ball(Vector3(cos(turn) * 0.09, 0, sin(turn) * 0.09), Vector3(0.22, 0.29, 0.22), Color("#ee8a24").darkened(0.06 * (i % 2)), 14)
			kit.pipe(Vector3(0, 0.11, 0), Vector3(0.04, 0.22, 0), 0.028, Color("#6b8f3a"))
		"banana":
			for k in 3:
				var last := Vector3(0, 0.2, 0)
				for i in range(1, 9):
					var t := i / 8.0
					var next := Vector3((k - 1) * 0.13 * sin(t * 1.6) + 0.17 * sin(t * PI), 0.2 - 0.42 * t, 0.07 * (k % 2) + 0.05 * sin(t * PI))
					var color := Color("#ffd93a").darkened(0.06 * k) if i < 8 else Color("#6b5426")
					kit.pipe(last, next, 0.022 if i in [1, 8] else 0.05, color)
					kit.ball(next, Vector3.ONE * (0.045 if i in [1, 8] else 0.1), color, 10)
					last = next
			kit.ball(Vector3(0, 0.21, 0), Vector3(0.08, 0.08, 0.08), Color("#8a7a2c"), 8)
		"mango":
			kit.ball(o, Vector3(0.3, 0.38, 0.27), Color("#ffb52e"), 18)
			kit.ball(Vector3(0.05, 0.07, 0.02), Vector3(0.24, 0.27, 0.25), Color("#f7863a"), 16)
			_fruit_leaf(kit, 0.2)
		"coconut":
			kit.ball(o, Vector3(0.36, 0.37, 0.36), Color("#7a4d2b"), 18)
			for i in 24:
				var turn := i * 2.4
				var up := -0.9 + i * 0.075
				var at := Vector3(cos(turn) * cos(up), sin(up), sin(turn) * cos(up)) * 0.178
				kit.leaf(at, Vector3(0.0, -0.09, 0.0), 0.02, Color("#a8794a"))
			for i in 3:
				kit.ball(Vector3(cos(i * 2.1) * 0.05, 0.14 + 0.01 * i, 0.09 + sin(i * 2.1) * 0.04), Vector3.ONE * 0.045, Color("#3b2415"), 8)
		_:  # round, such as calamansi
			kit.ball(o, Vector3(0.32, 0.31, 0.32), Color("#9ccb3b"), 18)
			kit.ball(Vector3(-0.06, 0.07, 0.11), Vector3(0.07, 0.06, 0.04), Color("#d3ee8a"), 8)
			_fruit_leaf(kit, 0.15)


## The green star on top.
static func _cap(kit: MeshKit, at: Vector3, wide: float, points: int) -> void:
	for i in points:
		var turn := TAU * i / points
		kit.leaf(at, Vector3(cos(turn) * wide, -0.02, sin(turn) * wide), wide * 0.55, GREEN.lightened(0.08 * (i % 2)))
	kit.pipe(at, at + Vector3(0.02, 0.09, 0), 0.016, GREEN.darkened(0.1))


static func _tuft(kit: MeshKit, at: Vector3, tall: float, blades: int) -> void:
	for i in blades:
		var turn := i * 2.4
		kit.leaf(at, Vector3(cos(turn) * tall * 0.4, tall * (0.75 + 0.25 * (i % 2)), sin(turn) * tall * 0.4), tall * 0.2, GREEN.lightened(0.1 * (i % 3)))


static func _fruit_leaf(kit: MeshKit, top: float) -> void:
	kit.pipe(Vector3(0, top - 0.03, 0), Vector3(0.01, top + 0.06, 0), 0.014, Color("#6b4a26"))
	kit.leaf(Vector3(0, top + 0.03, 0), Vector3(0.18, 0.05, 0.04), 0.1, GREEN)
	kit.leaf(Vector3(0, top + 0.03, 0), Vector3(-0.13, 0.07, -0.04), 0.08, LIGHT)
