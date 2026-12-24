class_name DecorModels
## Meshes for the things players place on their farm. Each fits on one tile, centred on its origin.

const PARTS: Array[String] = ["path", "fence", "rail", "flowers", "bush", "bench", "lamp", "scarecrow", "birdbath", "sprinkler", "birdhouse", "campfire", "flower_arch", "harvest_cart"] + FestivalModels.PARTS
const WOOD := Color("#9a6637", MeshKit.WOODEN)
const STONE := Color("#c2b9a8", MeshKit.STONY)
const IRON := Color("#3c3a3d")


static func mesh(part: String) -> ArrayMesh:
	var kit := MeshKit.new()
	if part in FestivalModels.PARTS:
		FestivalModels.add(kit, part)
		return kit.build()
	match part:
		"path":
			for spot: Array in [[-0.24, -0.22, 0.46], [0.24, -0.26, 0.4], [0.02, 0.06, 0.44], [-0.28, 0.3, 0.36], [0.28, 0.27, 0.44]]:
				kit.ball(Vector3(spot[0], 0.015, spot[1]), Vector3(spot[2], 0.09, spot[2] * 0.85), STONE.darkened(absf(spot[0]) * 0.4), 10)
			for i in 9:
				var angle := i * 2.4
				kit.leaf(Vector3(cos(angle) * 0.12 * sqrt(i), 0, sin(angle) * 0.13 * sqrt(i)), Vector3(0.03 * (i % 3 - 1), 0.08, 0.03), 0.04, Color("#6fae3a"))
		"fence":
			kit.box(Vector3(0, 0.42, 0), Vector3(0.15, 0.84, 0.15), Color("#f7efe2", MeshKit.WOODEN))
			kit.box(Vector3(0, 0.05, 0), Vector3(0.2, 0.1, 0.2), Color("#e2d6c2", MeshKit.WOODEN))
			kit.box(Vector3(0, 0.84, 0), Vector3(0.21, 0.05, 0.21), Color("#fffaf0", MeshKit.WOODEN))
			kit.ball(Vector3(0, 0.92, 0), Vector3.ONE * 0.15, Color("#fffaf0"), 8)
		"rail":
			for y: float in [0.32, 0.62]:
				kit.box(Vector3(0.25, y, 0), Vector3(0.5, 0.08, 0.05), Color("#efe4d2", MeshKit.WOODEN))
			for x: float in [0.17, 0.34]:
				kit.box(Vector3(x, 0.42, 0.03), Vector3(0.1, 0.66, 0.04), Color("#fbf5e9", MeshKit.WOODEN))
				kit.prism(Vector3(x, 0.79, 0.03), Vector3(0.1, 0.09, 0.04), Color("#fbf5e9", MeshKit.WOODEN))
		"flowers":
			for i in 9:
				var angle := TAU * i / 9.0
				var reach := 0.32 if i % 3 else 0.12
				var at := Vector3(cos(angle) * reach, 0.13, sin(angle) * reach)
				for k in 4:
					var turn := angle + k * 1.6
					kit.leaf(at - Vector3(0, 0.12, 0), Vector3(cos(turn) * 0.15, 0.13, sin(turn) * 0.15), 0.12, Color("#4d8f35").lightened(0.05 * k))
				Landscape.blossom(kit, at + Vector3(0, 0.12 + 0.05 * (i % 3), 0.02), 0.13, Landscape.PETALS[i % 4])
		"bush":
			for spot: Array in [[-0.2, 0.28, 0.05, 0.55], [0.2, 0.28, 0.08, 0.52], [0.0, 0.32, -0.16, 0.56], [0.0, 0.5, 0.02, 0.5]]:
				var green := MeshKit.brighter(Color("#558f33"), spot[1] * 0.5)
				kit.ball(Vector3(spot[0], spot[1], spot[2]), Vector3.ONE * spot[3], Color(green, MeshKit.LEAFY), 8)
				kit.leaves(Vector3(spot[0], spot[1], spot[2]), Vector3.ONE * spot[3], 18, 0.17, MeshKit.brighter(green, 0.12), -0.3)
			for i in 9:
				var angle := i * 2.4
				kit.ball(Vector3(cos(angle) * 0.36, 0.34 + 0.05 * (i % 4), sin(angle) * 0.34), Vector3.ONE * 0.075, Color("#e8504a"), 6)
		"bench":
			for i in 4:
				kit.box(Vector3(0, 0.41, -0.1 + i * 0.105), Vector3(0.94, 0.06, 0.09), WOOD.lightened(0.1 + 0.05 * (i % 2)))
			for y: float in [0.56, 0.7, 0.84]:
				kit.box(Vector3(0, y, -0.17 - (y - 0.56) * 0.15), Vector3(0.94, 0.1, 0.05), WOOD.lightened(0.06))
			for x: float in [-0.44, 0.44]:
				kit.box(Vector3(x, 0.6, 0.06), Vector3(0.06, 0.05, 0.42), IRON)
				kit.box(Vector3(x, 0.5, 0.23), Vector3(0.05, 0.2, 0.05), IRON)
			kit.box(Vector3(-0.24, 0.54, -0.03), Vector3(0.26, 0.22, 0.1), Color("#e2574c"), Vector3(-0.35, 0.15, 0.1))
			for x: float in [-0.38, 0.38]:
				kit.box(Vector3(x, 0.2, 0.05), Vector3(0.08, 0.4, 0.36), IRON)
				kit.box(Vector3(x, 0.6, -0.2), Vector3(0.08, 0.5, 0.05), IRON)
		"lamp":
			Landscape.lamp_post(kit, Vector3.ZERO)
		"harvest_cart":
			# A small wooden cart full of vegetables.
			for side: float in [-1.0, 1.0]:
				var hub := Vector3(side * 0.33, 0.24, 0.05)
				for size: Array in [[0.225, 0.035, WOOD.darkened(0.25)], [0.19, 0.022, WOOD.lightened(0.1)]]:
					kit.ring(hub, size[0], size[1], size[2], Vector3(0, 0, PI / 2.0), 26)
				for i in 8:
					var turn := TAU * i / 8.0
					kit.pipe(hub, hub + Vector3(0, cos(turn), sin(turn)) * 0.21, 0.016, WOOD.lightened(0.05))
				kit.tube(hub, 0.055, 0.055, 0.09, IRON, Vector3(0, 0, PI / 2.0), 14)
				kit.pipe(Vector3(side * 0.24, 0.34, 0.3), Vector3(side * 0.19, 0.24, 0.49), 0.024, WOOD)
				for y: float in [0.38, 0.5]:
					kit.box(Vector3(side * 0.27, y, 0), Vector3(0.035, 0.1, 0.72), WOOD.lightened(0.16 if y > 0.4 else 0.08))
				for z: float in [-0.35, 0.35]:
					kit.box(Vector3(side * 0.27, 0.44, z), Vector3(0.06, 0.3, 0.06), WOOD.darkened(0.2))
			for y: float in [0.38, 0.5]:
				for z: float in [-0.35, 0.35]:
					kit.box(Vector3(0, y, z), Vector3(0.54, 0.1, 0.035), WOOD.lightened(0.16 if y > 0.4 else 0.08))
			kit.box(Vector3(0, 0.33, 0), Vector3(0.54, 0.04, 0.7), WOOD.darkened(0.1))
			kit.box(Vector3(0, 0.44, 0), Vector3(0.5, 0.16, 0.66), Color("#5a3f28"))
			for spot: Array in [[-0.12, -0.2, 2], [0.13, -0.18, 1], [-0.12, 0.02, 3], [0.14, 0.04, 0], [-0.1, 0.22, 4], [0.13, 0.23, 5]]:
				BarangayScenery.vegetables(kit, Vector3(spot[0], 0.53, spot[1]), spot[2], 0.42, 9)
			for i in 9:
				kit.leaf(Vector3(-0.25 + i * 0.062, 0.52, 0.34), Vector3(0.03 * (i % 3 - 1), -0.1, 0.06), 0.09, Color("#5fa344").lightened(0.06 * (i % 3)))
			kit.ring(Vector3(0, 0.44, 0.375), 0.05, 0.02, Color("#e2574c"), Vector3(PI / 2.0, 0, 0), 14)
			Landscape.blossom(kit, Vector3(0, 0.44, 0.39), 0.12, Landscape.PETALS[3])
		"scarecrow":
			kit.box(Vector3(0, 0.6, 0), Vector3(0.09, 1.2, 0.09), WOOD)
			kit.box(Vector3(0, 0.98, 0), Vector3(0.92, 0.08, 0.08), WOOD)
			kit.box(Vector3(0, 0.84, 0), Vector3(0.42, 0.5, 0.24), Color("#3f7fc4", MeshKit.FUR))
			for x: float in [-0.32, 0.32]:
				kit.box(Vector3(x, 0.98, 0), Vector3(0.26, 0.18, 0.18), Color("#3f7fc4", MeshKit.FUR))
				kit.ball(Vector3(x * 1.45, 0.98, 0), Vector3.ONE * 0.16, Color("#e8c46b"), 6)
			kit.box(Vector3(0.08, 0.76, 0.13), Vector3(0.14, 0.14, 0.02), Color("#e2574c"))
			kit.ball(Vector3(0, 1.3, 0), Vector3(0.36, 0.38, 0.34), Color("#ecd9a4", MeshKit.FUR), 10)
			for x: float in [-0.07, 0.07]:
				kit.ball(Vector3(x, 1.33, 0.16), Vector3.ONE * 0.05, Color("#222222"), 6)
			for side: float in [-1.0, 1.0]:
				for i in 5:
					kit.leaf(Vector3(side * 0.42, 0.98, 0), Vector3(side * 0.13, 0.07 * (i - 2), 0.05 * (i % 2)), 0.05, Color("#f0cd66"))
				kit.box(Vector3(side * 0.12, 0.98, 0.115), Vector3(0.05, 0.24, 0.03), Color("#6d4526"))
				kit.ball(Vector3(side * 0.12, 1.24, 0.14), Vector3(0.08, 0.05, 0.03), Color("#f0a07a"), 6)
				kit.box(Vector3(side * 0.03, 1.2, 0.165), Vector3(0.07, 0.015, 0.02), Color("#6d4526"), Vector3(0, 0, side * 0.35))
			for i in 9:
				kit.leaf(Vector3(-0.18 + i * 0.045, 0.62, 0.08), Vector3(0.02 * (i % 3 - 1), -0.15, 0.04), 0.06, Color("#f0cd66"))
				kit.leaf(Vector3(-0.16 + i * 0.04, 1.44, 0.1), Vector3((i - 4) * 0.018, -0.09, 0.08), 0.05, Color("#f0cd66"))
			kit.ring(Vector3(0, 1.12, 0), 0.13, 0.035, Color("#e2574c"))
			kit.tube(Vector3(0, 1.49, 0), 0.19, 0.18, 0.06, Color("#c4402c"))
			kit.tube(Vector3(0, 1.45, 0), 0.36, 0.33, 0.03, Color("#b98a3c", MeshKit.FUR))
			kit.box(Vector3(0.1, 1.6, 0.13), Vector3(0.1, 0.1, 0.02), Color("#3f7fc4", MeshKit.FUR), Vector3(-0.3, 0, 0.2))
			kit.tube(Vector3(0, 1.57, 0), 0.18, 0.08, 0.22, Color("#b98a3c", MeshKit.FUR))
		"sprinkler":
			var brass := Color("#d9a441")
			var hose := Color("#3f9a4c")
			for i in 3:
				var turn := i * TAU / 3.0 + 0.5
				kit.pipe(Vector3(0, 0.42, 0), Vector3(cos(turn) * 0.26, 0.03, sin(turn) * 0.26), 0.022, Color("#6b7078"))
				kit.ball(Vector3(cos(turn) * 0.26, 0.03, sin(turn) * 0.26), Vector3(0.1, 0.06, 0.1), IRON, 10)
			kit.tube(Vector3(0, 0.46, 0), 0.06, 0.05, 0.16, brass, Vector3.ZERO, 14)
			kit.ring(Vector3(0, 0.42, 0), 0.06, 0.018, brass.darkened(0.15), Vector3.ZERO, 14)
			kit.ball(Vector3(0, 0.57, 0), Vector3(0.13, 0.1, 0.13), Color("#d63f31"), 14)
			for side: float in [-1.0, 1.0]:
				kit.pipe(Vector3(0, 0.57, 0), Vector3(side * 0.2, 0.63, 0.03 * side), 0.02, brass)
				kit.ball(Vector3(side * 0.21, 0.635, 0.03 * side), Vector3.ONE * 0.065, Color("#d63f31"), 10)
			for i in 10:  # the hose lies in a loop
				var from := i * 0.5
				kit.pipe(Vector3(cos(from) * 0.36, 0.03, sin(from) * 0.33), Vector3(cos(from + 0.5) * 0.36, 0.03, sin(from + 0.5) * 0.33), 0.024, hose)
			# Water flies in arcs over the tiles around it.
			for arc in 8:
				var turn := arc * TAU / 8.0 + 0.2
				for i in 9:
					var far := i / 8.0
					var drop := Vector3(cos(turn + far * 0.5) * (0.24 + far * 0.95), 0.64 + far * 1.1 - far * far * 1.68, sin(turn + far * 0.5) * (0.24 + far * 0.95))
					kit.ball(drop, Vector3(0.045, 0.06, 0.045) * (1.1 - 0.3 * far), Color("#a8e2f7") if (i + arc) % 3 else Color("#eafaff"), 6)
		"birdhouse":
			kit.tube(Vector3(0, 0.5, 0), 0.05, 0.045, 1.0, WOOD, Vector3.ZERO, 10)
			kit.tube(Vector3(0, 0.03, 0), 0.16, 0.12, 0.06, STONE, Vector3.ZERO, 14)
			for i in 5:
				kit.box(Vector3(0, 1.0 + i * 0.09, 0), Vector3(0.44, 0.086, 0.38), Color("#5fa9c9", MeshKit.WOODEN).lightened(0.06 * (i % 2)))
			kit.roof(Vector3(0, 1.4, 0), 0.4, 0.24, 0.6, Color("#c4483a"), Color("#5fa9c9", MeshKit.WOODEN))
			kit.box(Vector3(0, 0.94, 0.05), Vector3(0.54, 0.04, 0.56), WOOD.lightened(0.15))
			kit.tube(Vector3(0, 1.22, 0.19), 0.1, 0.1, 0.03, Color("#fff3df"), Vector3(PI / 2.0, 0, 0), 20)
			kit.tube(Vector3(0, 1.22, 0.196), 0.075, 0.075, 0.03, Color("#2e211a"), Vector3(PI / 2.0, 0, 0), 20)
			# A small red bird on the step.
			var bird := Vector3(0.15, 1.05, 0.25)
			kit.ball(bird, Vector3(0.15, 0.15, 0.19), Color("#e2574c"), 14)
			kit.ball(bird + Vector3(0, 0.09, 0.05), Vector3.ONE * 0.12, Color("#e8695c"), 12)
			kit.ball(bird + Vector3(0, -0.02, 0.05), Vector3(0.11, 0.1, 0.11), Color("#ffe6c4"), 10)
			kit.tube(bird + Vector3(0, 0.085, 0.125), 0.02, 0.002, 0.05, Color("#f0b63a"), Vector3(PI / 2.0, 0, 0), 8)
			kit.leaf(bird + Vector3(0, 0, -0.07), Vector3(0, 0.03, -0.14), 0.07, Color("#b83a30"))
			for side: float in [-1.0, 1.0]:
				kit.ball(bird + Vector3(side * 0.042, 0.11, 0.095), Vector3.ONE * 0.022, Color("#1d1512"), 6)
				kit.leaf(bird + Vector3(side * 0.07, 0.03, 0.03), Vector3(side * 0.02, -0.02, -0.13), 0.07, Color("#b83a30"))
			for i in 5:  # ivy on the post
				kit.leaf(Vector3(0.04 * cos(i * 2.0), 0.15 + i * 0.15, 0.04), Vector3(0.1 * cos(i * 2.0), 0.05, 0.09), 0.1, Color("#5fa344").lightened(0.05 * (i % 2)))
		"campfire":
			for i in 11:
				var turn := TAU * i / 11.0
				kit.ball(Vector3(cos(turn) * 0.38, 0.06, sin(turn) * 0.36), Vector3(0.2, 0.16, 0.17), STONE.darkened(0.1 * (i % 3)), 10, Vector3(0, -turn, 0))
			kit.tube(Vector3(0, 0.03, 0), 0.32, 0.3, 0.05, Color("#3a302b"), Vector3.ZERO, 22)
			for i in 6:
				var turn := TAU * i / 6.0 + 0.3
				kit.pipe(Vector3(cos(turn) * 0.27, 0.05, sin(turn) * 0.26), Vector3(-cos(turn) * 0.03, 0.36, -sin(turn) * 0.03), 0.045, Color("#6d4526", MeshKit.BARK).lightened(0.05 * (i % 2)))
			for i in 8:
				kit.ball(Vector3(cos(i * 2.4) * 0.17, 0.07, sin(i * 2.4) * 0.16), Vector3(0.1, 0.06, 0.09), MeshKit.glowing(Color("#ff6a2a")), 7)
			for flame: Array in [[0.0, 0.0, 0.2, 0.62, "#ff7a1e"], [0.1, 0.05, 0.13, 0.42, "#ff9a2e"], [-0.1, 0.04, 0.13, 0.45, "#ff8a26"], [0.02, 0.1, 0.12, 0.42, "#ffc23c"], [0.0, 0.13, 0.07, 0.26, "#fff0a0"]]:
				var foot := Vector3(flame[0], 0.13, flame[1])
				kit.ball(foot + Vector3(0, flame[2] * 0.6, 0), Vector3(flame[2] * 1.5, flame[2] * 1.9, flame[2] * 1.4), MeshKit.glowing(Color(flame[4])), 14)
				kit.tube(foot + Vector3(0, flame[2] * 0.9 + flame[3] * 0.4, 0), flame[2] * 0.68, 0.004, flame[3] * 0.85, MeshKit.glowing(Color(flame[4])), Vector3(0, 0, flame[0]), 14)
		"flower_arch":
			for side: float in [-1.0, 1.0]:
				for z: float in [-0.14, 0.14]:
					kit.box(Vector3(side * 0.42, 0.72, z), Vector3(0.06, 1.44, 0.06), Landscape.TRIM)
				for i in 5:
					kit.box(Vector3(side * 0.42, 0.2 + i * 0.27, 0), Vector3(0.035, 0.035, 0.28), Landscape.TRIM)
				kit.tube(Vector3(side * 0.42, 0.04, 0), 0.14, 0.11, 0.08, STONE, Vector3.ZERO, 12)
			for z: float in [-0.14, 0.14]:
				var last := Vector3(-0.42, 1.42, z)
				for i in range(1, 11):
					var turn := PI * i / 10.0
					var next := Vector3(-cos(turn) * 0.42, 1.42 + sin(turn) * 0.38, z)
					kit.pipe(last, next, 0.032, Landscape.TRIM)
					last = next
			for i in 46:
				var p := i / 45.0
				var at := Vector3.ZERO
				if p < 0.33:
					at = Vector3(-0.44, 0.15 + p / 0.33 * 1.27, 0)
				elif p > 0.67:
					at = Vector3(0.44, 0.15 + (1.0 - p) / 0.33 * 1.27, 0)
				else:
					var turn := (p - 0.33) / 0.34 * PI
					at = Vector3(-cos(turn) * 0.46, 1.42 + sin(turn) * 0.43, 0)
				at += Vector3(0, 0, 0.17 * sin(i * 2.4))
				for k in 3:
					var angle := i * 1.3 + k * 2.1
					kit.leaf(at, Vector3(cos(angle) * 0.11, sin(angle) * 0.08, 0.07), 0.1, Color("#5a9f3f").lightened(0.06 * k))
				if i % 2 == 0:
					Landscape.blossom(kit, at + Vector3(0, 0.02, 0.09), 0.095, [Color("#f07fb4"), Color("#fff3f7"), Color("#8f6be0"), Color("#ffc84a")][(i / 2) % 4])
		"birdbath":
			kit.tube(Vector3(0, 0.08, 0), 0.32, 0.26, 0.16, STONE)
			kit.tube(Vector3(0, 0.42, 0), 0.14, 0.11, 0.6, STONE.lightened(0.08))
			kit.tube(Vector3(0, 0.78, 0), 0.18, 0.46, 0.16, STONE)
			kit.ring(Vector3(0, 0.87, 0), 0.44, 0.045, STONE.lightened(0.15), Vector3.ZERO, 18)
			kit.tube(Vector3(0, 0.865, 0), 0.4, 0.4, 0.02, Color("#5cc3dd"))
			kit.ring(Vector3(0, 0.3, 0), 0.135, 0.03, STONE.lightened(0.15), Vector3.ZERO, 12)
			kit.leaf(Vector3(0.38, 0.98, 0.1), Vector3(0.16, 0.03, 0), 0.08, Color("#356fb0"))
			kit.leaf(Vector3(0.3, 1.02, 0.18), Vector3(0.13, -0.03, 0.03), 0.1, Color("#356fb0"))
			kit.ball(Vector3(0.19, 1.1, 0.2), Vector3.ONE * 0.03, Color("#1d1d1d"), 5)
			kit.leaf(Vector3(-0.2, 0.88, 0.1), Vector3(0.14, 0.01, 0.06), 0.09, Color("#7fbf4d"))
			kit.ball(Vector3(0.3, 0.98, 0.12), Vector3(0.22, 0.16, 0.15), Color("#4a90d9"), 8)
			kit.ball(Vector3(0.22, 1.08, 0.14), Vector3.ONE * 0.13, Color("#4a90d9"), 8)
			kit.prism(Vector3(0.14, 1.08, 0.15), Vector3(0.05, 0.08, 0.05), Color("#ffc83c"), Vector3(0, 0, PI / 2.0))
	return kit.build()
