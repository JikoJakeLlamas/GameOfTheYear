class_name FestivalModels
## Decorations of the festivals. The farm shows them as prizes, and the plaza shows bigger ones.

const PARTS: Array[String] = ["parol", "snowman", "christmas_tree", "balloons", "heart_bush", "love_bench", "bunting", "clay_pots", "kubo", "pumpkin", "ghost", "cauldron"]
const WOOD := Color("#9a6637", MeshKit.WOODEN)
const STONE := Color("#c2b9a8", MeshKit.STONY)
const IRON := Color("#3c3a3d")
const LEAF := Color("#4c9a35")
const BRIGHT: Array[Color] = [Color("#e8483a"), Color("#ffc83c"), Color("#3f9fd8"), Color("#58b04a"), Color("#f07fb4"), Color("#f08a2c")]


static func add(kit: MeshKit, part: String) -> void:
	match part:
		"parol":
			kit.tube(Vector3(0, 0.05, 0), 0.24, 0.2, 0.1, STONE, Vector3.ZERO, 16)
			kit.tube(Vector3(0, 0.85, -0.04), 0.045, 0.04, 1.6, Color("#c9a45c"), Vector3.ZERO, 10)
			for y: float in [0.35, 0.75, 1.15]:
				kit.ring(Vector3(0, y, -0.04), 0.045, 0.014, Color("#a8823e"), Vector3.ZERO, 10)
			star_lantern(kit, Vector3(0, 1.52, 0.06), 0.46, Color("#ffd04a"), Color("#ef4538"), Color("#4fb04f"))
		"snowman":
			var snow := Color("#f7fbff")
			kit.ball(Vector3(0, 0.05, 0), Vector3(0.95, 0.14, 0.85), snow.darkened(0.04), 18)
			kit.ball(Vector3(0, 0.32, 0), Vector3(0.72, 0.62, 0.68), snow, 24)
			kit.ball(Vector3(0, 0.76, 0), Vector3(0.52, 0.48, 0.5), snow, 22)
			kit.ball(Vector3(0, 1.1, 0.01), Vector3(0.39, 0.37, 0.38), snow, 22)
			for y: float in [0.68, 0.82, 0.38]:
				kit.ball(Vector3(0, y, 0.25 if y > 0.5 else 0.335), Vector3.ONE * 0.055, Color("#2b2624"), 9)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.075, 1.15, 0.175), Vector3(0.045, 0.055, 0.04), Color("#1f1a19"), 10)
				kit.ball(Vector3(side * 0.12, 1.07, 0.16), Vector3(0.07, 0.045, 0.03), Color("#f6a5a0"), 9)
				var hand := Vector3(side * 0.52, 0.98, 0.08)
				kit.pipe(Vector3(side * 0.22, 0.8, 0.02), hand, 0.02, Color("#7a5334", MeshKit.BARK))
				for i in 3:
					kit.pipe(hand, hand + Vector3(side * (0.09 - 0.03 * i), 0.03 + 0.04 * i, 0.02 * (i - 1)), 0.012, Color("#7a5334", MeshKit.BARK))
			for i in 5:
				var turn := (i - 2) * 0.32
				kit.ball(Vector3(sin(turn) * 0.1, 1.03 - cos(turn) * 0.04 + 0.02, 0.18), Vector3.ONE * 0.02, Color("#1f1a19"), 6)
			kit.tube(Vector3(0, 1.1, 0.26), 0.036, 0.006, 0.18, Color("#f08a2c"), Vector3(PI / 2.0, 0, 0), 12)
			# Scarf and straw hat.
			kit.ring(Vector3(0, 0.93, 0), 0.185, 0.05, Color("#d63f31", MeshKit.CLOTH), Vector3.ZERO, 22)
			for i in 4:
				kit.box(Vector3(0.12, 0.88 - i * 0.07, 0.235 + i * 0.007), Vector3(0.11, 0.07, 0.035), Color("#d63f31", MeshKit.CLOTH) if i % 2 else Color("#f7efe2", MeshKit.CLOTH), Vector3(0, 0.2, 0.08))
			kit.tube(Vector3(0, 1.29, -0.02), 0.27, 0.25, 0.03, Color("#e4bd66"), Vector3.ZERO, 24)
			kit.tube(Vector3(0, 1.385, -0.02), 0.175, 0.13, 0.18, Color("#ecc873"), Vector3.ZERO, 22)
			kit.tube(Vector3(0, 1.325, -0.02), 0.18, 0.172, 0.05, Color("#c4402c"), Vector3.ZERO, 22)
		"christmas_tree":
			tree(kit, Vector3.ZERO, 1.55, 0.46)
			present(kit, Vector3(-0.3, 0, 0.3), 0.2, Color("#d63f31"), Color("#ffd65c"), 0.3)
			present(kit, Vector3(0.3, 0, 0.32), 0.17, Color("#3f8fd2"), Color("#fffaf0"), -0.4)
			present(kit, Vector3(0.03, 0, 0.42), 0.13, Color("#58b04a"), Color("#e8483a"), 0.1)
		"balloons":
			var foot := Vector3(0, 0.12, 0)
			present(kit, Vector3.ZERO, 0.26, Color("#f7a8c0"), Color("#fffaf0"), 0.2)
			for one: Array in [[Vector3(0, 1.5, -0.02), 0.44, "#e8344a"], [Vector3(-0.29, 1.18, 0.05), 0.36, "#f77fa8"], [Vector3(0.3, 1.22, 0.04), 0.37, "#ffd0dc"], [Vector3(-0.06, 0.94, 0.15), 0.3, "#c4283f"], [Vector3(0.31, 0.8, 0.14), 0.24, "#f7608c"]]:
				var at: Vector3 = one[0]
				kit.pipe(foot + Vector3(0, 0.14, 0), at - Vector3(0, one[1] * 0.45, 0), 0.006, Color("#fff6ea"))
				heart(kit, at, one[1], Color(one[2]))
				kit.ball(at + Vector3(-one[1] * 0.24, one[1] * 0.2, one[1] * 0.23), Vector3(0.18, 0.13, 0.06) * one[1], Color("#ffffff"), 8, Vector3(0, 0, 0.6))
		"heart_bush":
			kit.tube(Vector3(0, 0.16, 0), 0.2, 0.28, 0.32, Color("#c96f42"), Vector3.ZERO, 22)
			kit.ring(Vector3(0, 0.31, 0), 0.28, 0.035, Color("#dc8656"), Vector3.ZERO, 22)
			heart(kit, Vector3(0, 0.18, 0.245), 0.15, Color("#fff3f5"))
			kit.tube(Vector3(0, 0.45, 0), 0.05, 0.045, 0.35, Color("#8a5c38", MeshKit.BARK), Vector3.ZERO, 10)
			flower_heart(kit, Vector3(0, 0.98, 0), 0.84, 34)
		"love_bench":
			var white := Color("#fbf5e9", MeshKit.WOODEN)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.41, 0.72, -0.16), Vector3(0.06, 1.44, 0.06), white)
				kit.box(Vector3(side * 0.38, 0.17, 0.16), Vector3(0.06, 0.34, 0.06), white)
				kit.box(Vector3(side * 0.4, 0.54, 0.02), Vector3(0.06, 0.05, 0.42), white)
				kit.box(Vector3(side * 0.38, 0.43, 0.18), Vector3(0.045, 0.2, 0.045), white)
			for i in 4:
				kit.box(Vector3(0, 0.34, -0.12 + i * 0.1), Vector3(0.84, 0.04, 0.085), white.darkened(0.04 * (i % 2)))
			for i in 7:
				kit.box(Vector3(-0.33 + i * 0.11, 0.6, -0.16), Vector3(0.045, 0.5, 0.03), white)
			kit.box(Vector3(0, 0.86, -0.16), Vector3(0.84, 0.06, 0.05), white)
			for x: float in [-0.19, 0.19]:
				kit.ball(Vector3(x, 0.4, 0.02), Vector3(0.37, 0.12, 0.36), Color("#f2708f", MeshKit.CLOTH), 16)
				heart(kit, Vector3(x, 0.6, -0.08), 0.27, Color("#e8344a", MeshKit.CLOTH) if x < 0 else Color("#ffd0dc", MeshKit.CLOTH))
			var last := Vector3(-0.41, 1.4, -0.16)
			for i in range(1, 11):
				var turn := PI * i / 10.0
				var next := Vector3(-cos(turn) * 0.41, 1.4 + sin(turn) * 0.26, -0.16)
				kit.pipe(last, next, 0.03, white)
				last = next
			for i in 19:
				var turn := PI * i / 18.0
				var at := Vector3(-cos(turn) * 0.43, 1.4 + sin(turn) * 0.29, -0.13)
				kit.leaf(at, Vector3(cos(i * 2.0) * 0.1, sin(i * 2.0) * 0.08, 0.08), 0.1, LEAF.lightened(0.06 * (i % 3)))
				if i % 2 == 0:
					rose(kit, at + Vector3(0, 0, 0.05), 0.1, [Color("#e8344a"), Color("#ffd0dc"), Color("#f77fa8")][(i / 2) % 3])
		"bunting":
			for side: float in [-1.0, 1.0]:
				kit.tube(Vector3(side * 0.47, 0.8, 0), 0.032, 0.026, 1.6, Color("#c9a45c"), Vector3.ZERO, 10)
				for y: float in [0.4, 0.8, 1.2]:
					kit.ring(Vector3(side * 0.47, y, 0), 0.03, 0.011, Color("#a8823e"), Vector3.ZERO, 10)
				kit.ball(Vector3(side * 0.47, 1.63, 0), Vector3.ONE * 0.09, BRIGHT[0] if side < 0 else BRIGHT[1], 12)
			string(kit, Vector3(-0.47, 1.55, 0), Vector3(0.47, 1.55, 0), 0.12, "fiesta", 6, 0.22)
			string(kit, Vector3(-0.47, 1.12, 0), Vector3(0.47, 1.12, 0), 0.1, "fiesta", 6, 0.18, 3)
		"clay_pots":
			for pot: Array in [[Vector3(-0.2, 0, -0.12), 0.56, 0], [Vector3(0.24, 0, 0.0), 0.44, 1], [Vector3(-0.08, 0, 0.28), 0.32, 2]]:
				var at: Vector3 = pot[0]
				var wide: float = pot[1]
				var clay := Color("#b9562f").lightened(0.05 * pot[2])
				kit.ball(at + Vector3(0, wide * 0.42, 0), Vector3(wide, wide * 0.84, wide), clay, 24)
				kit.tube(at + Vector3(0, wide * 0.84, 0), wide * 0.27, wide * 0.34, wide * 0.16, clay.darkened(0.08), Vector3.ZERO, 22)
				kit.ring(at + Vector3(0, wide * 0.92, 0), wide * 0.33, wide * 0.045, clay.lightened(0.1), Vector3.ZERO, 22)
				kit.ring(at + Vector3(0, wide * 0.5, 0), wide * 0.485, wide * 0.03, BRIGHT[1], Vector3.ZERO, 26)
				for i in 12:
					var turn := TAU * i / 12.0
					kit.ball(at + Vector3(cos(turn) * wide * 0.465, wide * 0.6, sin(turn) * wide * 0.465), Vector3.ONE * wide * 0.09, BRIGHT[(i + int(pot[2])) % 3 + (2 if pot[2] else 0)], 8)
				for i in 7 - int(pot[2]):
					var turn := i * 2.4
					var top := at + Vector3(cos(turn) * wide * 0.3, wide * (1.3 + 0.12 * (i % 3)), sin(turn) * wide * 0.3)
					kit.pipe(at + Vector3(0, wide * 0.9, 0), top, 0.01, LEAF.darkened(0.1))
					kit.leaf(at + Vector3(0, wide * 0.95, 0), Vector3(cos(turn + 1.0), 0.7, sin(turn + 1.0)) * wide * 0.36, 0.07, LEAF.lightened(0.08 * (i % 3)))
					Landscape.blossom(kit, top, 0.11, BRIGHT[(i + int(pot[2]) * 2) % 6])
		"kubo":
			var bamboo := Color("#d9b56a", MeshKit.WOODEN)
			var straw := Color("#c99f55")
			for x: float in [-0.33, 0.33]:
				for z: float in [-0.27, 0.27]:
					kit.tube(Vector3(x, 0.3, z), 0.03, 0.03, 0.6, bamboo.darkened(0.15), Vector3.ZERO, 9)
			for i in 9:
				kit.box(Vector3(-0.36 + i * 0.09, 0.33, 0.02), Vector3(0.08, 0.035, 0.74), bamboo.lightened(0.05 * (i % 2)))
			for i in 8:
				for z: float in [-0.27, 0.27]:
					if z < 0 or i in [0, 1, 6, 7]:
						kit.tube(Vector3(-0.31 + i * 0.0885, 0.6, z), 0.043, 0.043, 0.5, bamboo.darkened(0.05 * (i % 2)), Vector3.ZERO, 8)
			for side: float in [-1.0, 1.0]:
				for i in 6:
					if i in [0, 1, 4, 5]:
						kit.tube(Vector3(side * 0.33, 0.6, -0.22 + i * 0.09), 0.043, 0.043, 0.5, bamboo.darkened(0.05 * (i % 2)), Vector3.ZERO, 8)
				kit.box(Vector3(side * 0.33, 0.45, 0), Vector3(0.05, 0.2, 0.2), bamboo)
				kit.box(Vector3(side * 0.44, 0.78, 0), Vector3(0.03, 0.2, 0.22), bamboo.lightened(0.1), Vector3(0, 0, side * 0.9))
			kit.box(Vector3(0, 0.6, -0.1), Vector3(0.6, 0.5, 0.02), Color("#5a3d28"))
			# A thatched roof in four rows.
			for row in 4:
				var y := 0.84 + row * 0.13
				var out := 0.52 - row * 0.12
				kit.box(Vector3(0, y, 0), Vector3(maxf(out * 1.75, 0.3), 0.14, out * 1.5), straw.darkened(0.12))
				for i in 34 - row * 6:
					var turn := TAU * i / (34 - row * 6)
					var dir := Vector3(cos(turn), 0, sin(turn) * 0.86)
					dir = dir / maxf(absf(cos(turn)), absf(sin(turn)))
					kit.leaf(Vector3(dir.x * (out - 0.13) + signf(dir.x) * 0.03, y + 0.1, dir.z * (out - 0.13)), Vector3(dir.x * 0.13, -0.17, dir.z * 0.13), 0.13, straw.lightened(0.07 * (i % 3) + 0.02 * row))
			kit.capsule(Vector3(0, 1.32, 0), 0.045, 0.42, straw.darkened(0.2), Vector3(0, 0, PI / 2.0), 10)
			for side: float in [-0.08, 0.08]:
				kit.pipe(Vector3(side, 0.36, 0.38), Vector3(side, 0.0, 0.48), 0.018, bamboo)
			for i in 3:
				kit.pipe(Vector3(-0.1, 0.09 + i * 0.1, 0.455 - i * 0.028), Vector3(0.1, 0.09 + i * 0.1, 0.455 - i * 0.028), 0.014, bamboo.lightened(0.1))
			string(kit, Vector3(-0.42, 0.8, 0.42), Vector3(0.42, 0.8, 0.42), 0.05, "fiesta", 7, 0.1)
			for x: float in [-0.36, 0.36]:
				kit.ball(Vector3(x, 0.08, 0.4), Vector3(0.17, 0.16, 0.16), Color("#b9562f"), 14)
				Landscape.blossom(kit, Vector3(x, 0.22, 0.41), 0.12, BRIGHT[4] if x < 0 else BRIGHT[1])
		"pumpkin":
			pumpkin(kit, Vector3(-0.08, 0, -0.05), 0.66, true)
			pumpkin(kit, Vector3(0.32, 0, 0.18), 0.36, false)
			pumpkin(kit, Vector3(-0.3, 0, 0.3), 0.3, true)
			for i in 5:
				kit.leaf(Vector3(0.1 + 0.07 * i, 0.02, 0.36), Vector3(cos(i * 1.8) * 0.15, 0.08, 0.1), 0.13, LEAF.lightened(0.06 * (i % 2)))
		"ghost":
			ghost(kit, Vector3(0, 0.1, 0), 1.0)
			pumpkin(kit, Vector3(0.33, 0, 0.26), 0.24, true)
		"cauldron":
			for i in 5:
				var turn := TAU * i / 5.0 + 0.4
				kit.pipe(Vector3(cos(turn) * 0.42, 0.05, sin(turn) * 0.4), Vector3(cos(turn) * 0.05, 0.08, sin(turn) * 0.05), 0.045, Color("#6d4526", MeshKit.BARK))
			for i in 7:
				var turn := TAU * i / 7.0
				kit.tube(Vector3(cos(turn) * 0.27, 0.16, sin(turn) * 0.26), 0.07, 0.004, 0.26, MeshKit.glowing(Color("#ff8a26") if i % 2 else Color("#ffc23c")), Vector3.ZERO, 9)
			for i in 3:
				var turn := TAU * i / 3.0 + 0.5
				kit.tube(Vector3(cos(turn) * 0.27, 0.16, sin(turn) * 0.27), 0.03, 0.045, 0.3, IRON, Vector3.ZERO, 9)
			kit.ball(Vector3(0, 0.5, 0), Vector3(0.84, 0.66, 0.84), Color("#47434a"), 26)
			kit.tube(Vector3(0, 0.76, 0), 0.34, 0.38, 0.12, Color("#47434a"), Vector3.ZERO, 26)
			kit.ring(Vector3(0, 0.82, 0), 0.37, 0.045, Color("#625d66"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.815, 0), 0.34, 0.34, 0.03, MeshKit.glowing(Color("#7fe04a")), Vector3.ZERO, 26)
			for i in 9:
				kit.ball(Vector3(cos(i * 2.4) * 0.09 * sqrt(i), 0.83 + 0.015 * (i % 3), sin(i * 2.4) * 0.09 * sqrt(i)), Vector3.ONE * (0.08 + 0.025 * (i % 3)), MeshKit.glowing(Color("#a8f26a")), 10)
			for bubble: Array in [[Vector3(0.1, 1.02, 0.05), 0.1], [Vector3(-0.09, 1.14, 0), 0.07], [Vector3(0.03, 1.27, 0.03), 0.05]]:
				kit.ball(bubble[0], Vector3.ONE * bubble[1], MeshKit.glowing(Color("#b8f58a")), 10)
			for side: float in [-1.0, 1.0]:
				kit.ring(Vector3(side * 0.43, 0.6, 0), 0.075, 0.018, Color("#7a747e"), Vector3(PI / 2.0, 0, 0), 14)
			kit.pipe(Vector3(0.1, 0.8, 0.1), Vector3(0.36, 1.26, 0.02), 0.025, WOOD)


## A star of bamboo and paper with a ring and two tails, as seen at every house in December.
static func star_lantern(kit: MeshKit, at: Vector3, size: float, light: Color, edge: Color, ring: Color) -> void:
	kit.ring(at - Vector3(0, 0, size * 0.05), size * 0.88, size * 0.035, ring, Vector3(PI / 2.0, 0, 0), 30)
	for i in 20:
		var turn := TAU * i / 20.0
		kit.ball(at + Vector3(cos(turn) * size * 0.88, sin(turn) * size * 0.88, 0), Vector3.ONE * size * 0.11, [edge, light, Color("#fffaf0")][i % 3], 8)
	kit.tube(at, size * 0.42, size * 0.42, size * 0.2, MeshKit.glowing(light), Vector3(PI / 2.0, 0, 0), 20)
	for i in 5:
		var turn := TAU * i / 5.0
		var out := Vector3(-sin(turn), cos(turn), 0)
		kit.prism(at + out * size * 0.62, Vector3(0.52, 0.7, 0.26) * size, MeshKit.glowing(edge), Vector3(0, 0, turn))
		kit.prism(at + out * size * 0.56 + Vector3(0, 0, size * 0.08), Vector3(0.3, 0.44, 0.16) * size, MeshKit.glowing(light), Vector3(0, 0, turn))
		var between := Vector3(-sin(turn + PI / 5.0), cos(turn + PI / 5.0), 0)
		kit.leaf(at + between * size * 0.3 + Vector3(0, 0, size * 0.12), between * size * 0.5, size * 0.22, ring)
	for i in 10:
		var turn := TAU * i / 10.0
		kit.leaf(at + Vector3(0, 0, size * 0.13), Vector3(cos(turn), sin(turn), 0.15) * size * 0.32, size * 0.17, Color("#fffaf0") if i % 2 else edge.lightened(0.2))
	kit.ball(at + Vector3(0, 0, size * 0.16), Vector3.ONE * size * 0.2, light.lightened(0.3), 12)
	for side: float in [-1.0, 1.0]:
		var knot := at + Vector3(side * size * 0.6, -size * 0.82, 0)
		kit.ball(knot, Vector3.ONE * size * 0.2, edge, 12)
		for i in 9:
			kit.leaf(knot, Vector3(cos(i * 0.7) * 0.16, -0.62 - 0.05 * (i % 3), sin(i * 0.7) * 0.14) * size, size * 0.09, [edge, light, ring][i % 3])


## A fir with balls, lights and a star. wide is its radius.
static func tree(kit: MeshKit, at: Vector3, high: float, wide: float) -> void:
	kit.tube(at + Vector3(0, high * 0.07, 0), wide * 0.2, wide * 0.16, high * 0.16, Color("#7a5334", MeshKit.BARK), Vector3.ZERO, 12)
	var rows := 5
	var low := high * 0.1
	var step := (high * 0.86 - low) / rows
	for row in rows:
		var out := wide * (1.0 - row * 0.17)
		var y := low + row * step
		var green := Color("#2f7f3c").lightened(0.045 * row)
		kit.tube(at + Vector3(0, y + step * 0.75, 0), out * 0.84, out * 0.12, step * 1.5, green.darkened(0.12), Vector3.ZERO, 18)
		var needles := 26 - row * 3
		for ring in 3:
			for i in needles:
				var turn := TAU * (i + 0.5 * (ring % 2)) / needles
				var dir := Vector3(cos(turn), 0, sin(turn))
				var from := out * (0.62 - ring * 0.2)
				kit.leaf(at + dir * from + Vector3(0, y + step * (0.42 + ring * 0.42), 0), dir * out * 0.4 - Vector3(0, step * 0.5, 0), out * 0.24, green.lightened(0.07 * ((i + ring) % 3)))
		for i in 9 - row:
			var turn := TAU * i / (9 - row) + row * 0.5
			var spot := at + Vector3(cos(turn) * out * 0.98, y + step * 0.02, sin(turn) * out * 0.98)
			kit.ball(spot, Vector3.ONE * wide * 0.17, BRIGHT[(i + row) % 6], 12)
			kit.ball(spot + Vector3(-0.03, 0.05, 0.05) * wide, Vector3.ONE * wide * 0.045, Color("#ffffff"), 6)
		for i in 13 - row * 2:
			var turn := TAU * i / (13 - row * 2)
			kit.ball(at + Vector3(cos(turn) * out * 0.72, y + step * (0.62 + 0.12 * sin(turn * 3.0)), sin(turn) * out * 0.72), Vector3.ONE * wide * 0.07, MeshKit.glowing(Color("#ffe27a") if i % 2 else Color("#fff6d0")), 7)
	star_lantern(kit, at + Vector3(0, high * 0.98, 0), wide * 0.34, Color("#ffe27a"), Color("#ffb52e"), Color("#ffe9a8"))


static func present(kit: MeshKit, at: Vector3, size: float, paper: Color, ribbon: Color, turn: float) -> void:
	var spin := Vector3(0, turn, 0)
	var basis := Basis(Vector3.UP, turn)
	kit.box(at + Vector3(0, size * 0.4, 0), Vector3(size, size * 0.8, size), paper, spin)
	kit.box(at + Vector3(0, size * 0.78, 0), Vector3(1.08, 0.18, 1.08) * size, paper.lightened(0.1), spin)
	kit.box(at + Vector3(0, size * 0.44, 0), Vector3(0.18, 0.9, 1.1) * size, ribbon, spin)
	kit.box(at + Vector3(0, size * 0.44, 0), Vector3(1.1, 0.9, 0.18) * size, ribbon, spin)
	for i in 6:
		kit.leaf(at + Vector3(0, size * 0.88, 0), basis * Vector3(cos(i * TAU / 6.0), 0.75, sin(i * TAU / 6.0)) * size * 0.36, size * 0.24, ribbon.lightened(0.1 * (i % 2)))
	kit.ball(at + Vector3(0, size * 0.92, 0), Vector3.ONE * size * 0.17, ribbon, 8)


static func heart(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(side * size * 0.17, size * 0.02, 0), Vector3(0.56, 0.98, 0.42) * size, color, 20, Vector3(0, 0, -side * 0.62))


static func rose(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for i in 5:
		var turn := TAU * i / 5.0
		kit.ball(at + Vector3(cos(turn), sin(turn), 0) * size * 0.3, Vector3(0.6, 0.6, 0.36) * size, color.darkened(0.06 * (i % 2)), 8)
	kit.ball(at + Vector3(0, 0, size * 0.14), Vector3.ONE * size * 0.46, color.lightened(0.16), 8)


## A heart of leaves with roses on it.
static func flower_heart(kit: MeshKit, at: Vector3, size: float, roses: int) -> void:
	heart(kit, at, size * 0.94, Color("#3f8a3a", MeshKit.LEAFY))
	# Points on the front and the rim of the two halves.
	for i in roses * 5:
		var side := 1.0 if i % 2 else -1.0
		var turn := i * 2.4
		var up := fposmod(i * 0.377, 1.0)
		var out := sqrt(1.0 - up * up)
		var local := Vector3(cos(turn) * out * 0.28, sin(turn) * out * 0.49, up * 0.21) * size
		var way := local.normalized()
		local = Basis(Vector3.BACK, -side * 0.62) * local
		way = Basis(Vector3.BACK, -side * 0.62) * way
		var spot := at + local + Vector3(side * size * 0.17, size * 0.02, 0)
		if i < roses * 4:
			kit.leaf(spot, (way + Vector3(cos(i), sin(i), 0.2) * 0.8) * size * 0.1, size * 0.09, LEAF.lightened(0.06 * (i % 4)))
		else:
			rose(kit, spot + way * size * 0.03, size * 0.13, [Color("#e8344a"), Color("#f77fa8"), Color("#ffd0dc")][i % 3])


static func pumpkin(kit: MeshKit, at: Vector3, size: float, face: bool) -> void:
	var skin := Color("#ec7f22")
	for i in 10:
		var turn := TAU * i / 10.0
		kit.ball(at + Vector3(cos(turn) * 0.24, 0.4, sin(turn) * 0.24) * size, Vector3(0.42, 0.8, 0.42) * size, skin.darkened(0.07 * (i % 2)), 14, Vector3(0, -turn, 0))
	kit.tube(at + Vector3(0.02, 0.86, 0) * size, 0.085 * size, 0.05 * size, 0.2 * size, Color("#6f8f3c"), Vector3(0, 0, -0.25), 10)
	kit.ring(at + Vector3(0.18, 0.82, 0.08) * size, 0.07 * size, 0.014 * size, Color("#6f8f3c"), Vector3(PI / 2.0, 0, 0), 12)
	kit.leaf(at + Vector3(0, 0.8, 0) * size, Vector3(-0.32, 0.06, 0.16) * size, 0.3 * size, LEAF)
	if not face:
		return
	var light := MeshKit.glowing(Color("#ffd65c"))
	for side: float in [-1.0, 1.0]:
		kit.prism(at + Vector3(side * 0.16, 0.52, 0.415) * size, Vector3(0.17, 0.16, 0.06) * size, light, Vector3(-0.15, side * 0.35, 0))
	kit.prism(at + Vector3(0, 0.41, 0.455) * size, Vector3(0.08, 0.08, 0.05) * size, light)
	for i in 7:
		var turn := (i - 3) * 0.24
		kit.box(at + Vector3(sin(turn) * 0.42, 0.27 + absf(i - 3) * 0.025 - 0.03 * (i % 2), cos(turn) * 0.44) * size, Vector3(0.085, 0.09, 0.05) * size, light, Vector3(0, turn, 0))


static func ghost(kit: MeshKit, at: Vector3, size: float) -> void:
	var white := Color("#f6f4ff")
	kit.ball(at + Vector3(0, 0.86, 0) * size, Vector3(0.56, 0.56, 0.52) * size, white, 24)
	kit.tube(at + Vector3(0, 0.52, 0) * size, 0.36 * size, 0.275 * size, 0.7 * size, white, Vector3.ZERO, 26)
	for i in 11:
		var turn := TAU * i / 11.0
		kit.ball(at + Vector3(cos(turn) * 0.31, 0.16 - 0.03 * (i % 2), sin(turn) * 0.31) * size, Vector3(0.21, 0.24, 0.21) * size, white.darkened(0.03 * (i % 2)), 12)
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(side * 0.1, 0.9, 0.235) * size, Vector3(0.085, 0.13, 0.05) * size, Color("#241f30"), 12)
		kit.ball(at + Vector3(side * 0.1 - 0.015, 0.935, 0.262) * size, Vector3(0.028, 0.036, 0.016) * size, Color.WHITE, 7)
		kit.ball(at + Vector3(side * 0.17, 0.8, 0.215) * size, Vector3(0.09, 0.05, 0.03) * size, Color("#f7b3c4"), 9)
		kit.capsule(at + Vector3(side * 0.36, 0.66, 0.1) * size, 0.075 * size, 0.3 * size, white, Vector3(0.5, 0, side * 0.9), 14)
	kit.ball(at + Vector3(0, 0.76, 0.262) * size, Vector3(0.08, 0.09, 0.05) * size, Color("#c4486a"), 10)
	kit.tube(at + Vector3(0.05, 1.18, 0) * size, 0.2 * size, 0.2 * size, 0.025 * size, Color("#5a3f86"), Vector3(0, 0, -0.15), 20)
	kit.tube(at + Vector3(0.08, 1.32, 0) * size, 0.12 * size, 0.01 * size, 0.28 * size, Color("#5a3f86"), Vector3(0, 0, -0.2), 18)
	kit.tube(at + Vector3(0.055, 1.215, 0) * size, 0.125 * size, 0.12 * size, 0.04 * size, Color("#f08a2c"), Vector3(0, 0, -0.18), 18)


## Things hanging from a line between two points.
static func string(kit: MeshKit, from: Vector3, to: Vector3, sag: float, what: String, count: int, size: float, shift := 0) -> void:
	var last := from
	var steps := maxi(count, 8)
	for i in range(1, steps + 1):
		var p := i / float(steps)
		var next := from.lerp(to, p) - Vector3(0, sin(p * PI) * sag, 0)
		kit.pipe(last, next, 0.009, Color("#f3ead8"))
		last = next
	var along := (to - from).normalized()
	# Everything faces the camera, which looks north.
	for i in count:
		var p := (i + 0.5) / count
		var at := from.lerp(to, p) - Vector3(0, sin(p * PI) * sag, 0)
		var color := BRIGHT[(i + shift) % 6]
		match what:
			"christmas":
				if i % 4 == 2:
					star_lantern(kit, at - Vector3(0, size * 1.1, 0), size, Color("#ffe27a"), [BRIGHT[0], BRIGHT[2], BRIGHT[3]][(i / 4) % 3], Color("#fff3d0"))
				else:
					kit.tube(at - Vector3(0, size * 0.1, 0), size * 0.1, size * 0.1, size * 0.14, Color("#3a5a3a"), Vector3.ZERO, 7)
					kit.ball(at - Vector3(0, size * 0.32, 0), Vector3(0.3, 0.42, 0.3) * size, MeshKit.glowing(color.lightened(0.15)), 9)
			"hearts":
				heart(kit, at - Vector3(0, size * 0.55, 0), size, [Color("#e8344a"), Color("#ffd0dc"), Color("#f77fa8")][i % 3])
			"fiesta":
				kit.box(at - Vector3(0, 0.012, 0), Vector3(size * 0.8, 0.022, 0.012), color.lightened(0.15), Vector3(0, -atan2(along.z, along.x), 0))
				kit.prism(at - Vector3(0, size * 0.46, 0), Vector3(size * 0.78, size * 0.9, 0.012), color, Vector3(PI, -atan2(along.z, along.x), 0))
			"halloween":
				if i % 4 == 2:
					pumpkin(kit, at - Vector3(0, size * 1.05, 0), size, true)
				else:
					kit.prism(at - Vector3(0, size * 0.46, 0), Vector3(size * 0.78, size * 0.9, 0.012), [Color("#ec7f22"), Color("#5a3f86"), Color("#2f2b36")][i % 3], Vector3(PI, -atan2(along.z, along.x), 0))
