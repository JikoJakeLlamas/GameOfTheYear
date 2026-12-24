class_name DecorModels
## Meshes for the things players place on their farm. Each fits on one tile, centred on its origin.

const PARTS: Array[String] = ["path", "fence", "rail", "flowers", "bush", "bench", "lamp", "scarecrow", "birdbath", "sprinkler"]
const WOOD := Color("#9a6637", MeshKit.WOODEN)
const STONE := Color("#c2b9a8", MeshKit.STONY)
const IRON := Color("#3c3a3d")


static func mesh(part: String) -> ArrayMesh:
	var kit := MeshKit.new()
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
