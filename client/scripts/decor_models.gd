class_name DecorModels
## Meshes for the things players place on their farm. Each fits on one tile, centred on its origin.

const PARTS: Array[String] = ["path", "fence", "rail", "flowers", "bush", "bench", "lamp", "scarecrow", "birdbath"]
const WOOD := Color("#9a6637")
const STONE := Color("#b3aca0")
const IRON := Color("#3c3a3d")


static func mesh(part: String) -> ArrayMesh:
	var kit := MeshKit.new()
	match part:
		"path":
			for spot: Array in [[-0.24, -0.22, 0.46], [0.24, -0.26, 0.4], [0.02, 0.06, 0.44], [-0.28, 0.3, 0.36], [0.28, 0.27, 0.44]]:
				kit.ball(Vector3(spot[0], 0.015, spot[1]), Vector3(spot[2], 0.07, spot[2] * 0.85), STONE.darkened(absf(spot[0]) * 0.4), 9)
		"fence":
			kit.box(Vector3(0, 0.42, 0), Vector3(0.15, 0.84, 0.15), Color("#f7efe2"))
			kit.prism(Vector3(0, 0.9, 0), Vector3(0.17, 0.12, 0.17), Color("#f7efe2"))
		"rail":
			for y: float in [0.32, 0.62]:
				kit.box(Vector3(0.25, y, 0), Vector3(0.5, 0.1, 0.06), Color("#efe4d2"))
		"flowers":
			for i in 9:
				var angle := TAU * i / 9.0
				var reach := 0.32 if i % 3 else 0.12
				var at := Vector3(cos(angle) * reach, 0.13, sin(angle) * reach)
				kit.ball(at, Vector3(0.26, 0.24, 0.26), Color("#4d8f35"), 6)
				kit.ball(at + Vector3(0, 0.15, 0.03), Vector3.ONE * 0.17, [Color("#f48fb1"), Color("#fff3f7"), Color("#b98ae0"), Color("#ffc84a")][i % 4], 6)
		"bush":
			for spot: Array in [[-0.2, 0.28, 0.05, 0.55], [0.2, 0.28, 0.08, 0.52], [0.0, 0.32, -0.16, 0.56], [0.0, 0.5, 0.02, 0.5]]:
				kit.ball(Vector3(spot[0], spot[1], spot[2]), Vector3.ONE * spot[3], Color("#558f33").lightened(spot[1] * 0.3), 9)
		"bench":
			kit.box(Vector3(0, 0.4, 0.05), Vector3(0.94, 0.08, 0.42), WOOD.lightened(0.1))
			for y: float in [0.6, 0.78]:
				kit.box(Vector3(0, y, -0.17), Vector3(0.94, 0.12, 0.06), WOOD)
			for x: float in [-0.38, 0.38]:
				kit.box(Vector3(x, 0.2, 0.05), Vector3(0.08, 0.4, 0.36), IRON)
				kit.box(Vector3(x, 0.6, -0.2), Vector3(0.08, 0.5, 0.05), IRON)
		"lamp":
			kit.tube(Vector3(0, 0.08, 0), 0.18, 0.12, 0.16, IRON)
			kit.tube(Vector3(0, 0.9, 0), 0.06, 0.05, 1.7, IRON)
			kit.box(Vector3(0, 1.88, 0), Vector3(0.26, 0.34, 0.26), MeshKit.glowing(Color("#ffe09a")))
			kit.prism(Vector3(0, 2.14, 0), Vector3(0.4, 0.2, 0.4), IRON)
		"scarecrow":
			kit.box(Vector3(0, 0.6, 0), Vector3(0.09, 1.2, 0.09), WOOD)
			kit.box(Vector3(0, 0.98, 0), Vector3(0.92, 0.08, 0.08), WOOD)
			kit.box(Vector3(0, 0.84, 0), Vector3(0.42, 0.5, 0.24), Color("#3f7fc4"))
			for x: float in [-0.32, 0.32]:
				kit.box(Vector3(x, 0.98, 0), Vector3(0.26, 0.18, 0.18), Color("#3f7fc4"))
				kit.ball(Vector3(x * 1.45, 0.98, 0), Vector3.ONE * 0.16, Color("#e8c46b"), 6)
			kit.box(Vector3(0.08, 0.76, 0.13), Vector3(0.14, 0.14, 0.02), Color("#e2574c"))
			kit.ball(Vector3(0, 1.3, 0), Vector3(0.36, 0.38, 0.34), Color("#ecd9a4"), 10)
			for x: float in [-0.07, 0.07]:
				kit.ball(Vector3(x, 1.33, 0.16), Vector3.ONE * 0.05, Color("#222222"), 6)
			kit.tube(Vector3(0, 1.46, 0), 0.34, 0.34, 0.03, Color("#b98a3c"))
			kit.tube(Vector3(0, 1.57, 0), 0.18, 0.08, 0.22, Color("#b98a3c"))
		"birdbath":
			kit.tube(Vector3(0, 0.08, 0), 0.32, 0.26, 0.16, STONE)
			kit.tube(Vector3(0, 0.42, 0), 0.14, 0.11, 0.6, STONE.lightened(0.08))
			kit.tube(Vector3(0, 0.78, 0), 0.18, 0.46, 0.16, STONE)
			kit.tube(Vector3(0, 0.865, 0), 0.4, 0.4, 0.02, Color("#5cc3dd"))
			kit.ball(Vector3(0.3, 0.98, 0.12), Vector3(0.22, 0.16, 0.15), Color("#4a90d9"), 8)
			kit.ball(Vector3(0.22, 1.08, 0.14), Vector3.ONE * 0.13, Color("#4a90d9"), 8)
			kit.prism(Vector3(0.14, 1.08, 0.15), Vector3(0.05, 0.08, 0.05), Color("#ffc83c"), Vector3(0, 0, PI / 2.0))
	return kit.build()
