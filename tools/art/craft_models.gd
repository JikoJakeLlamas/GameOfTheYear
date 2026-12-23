extends RefCounted
## Things players make. Only their icons are used, so these models are not part of the game.

const PARTS: Array[String] = ["tomato_sauce", "salad", "cornbread", "cheese", "leche_flan", "scarf"]
const PLATE := Color("#eef1f4")


static func mesh(part: String) -> ArrayMesh:
	var kit := MeshKit.new()
	match part:
		"tomato_sauce":
			kit.tube(Vector3(0, 0.36, 0), 0.32, 0.32, 0.66, Color("#d63a26"))
			kit.tube(Vector3(0, 0.74, 0), 0.32, 0.25, 0.1, Color("#e8614c"))
			kit.tube(Vector3(0, 0.85, 0), 0.29, 0.29, 0.13, Color("#f2d9a0"))
			kit.tube(Vector3(0, 0.36, 0), 0.335, 0.335, 0.34, Color("#fff3d8"))
			kit.ball(Vector3(0, 0.36, 0.32), Vector3(0.24, 0.22, 0.08), Color("#e2412c"))
			kit.box(Vector3(0, 0.48, 0.34), Vector3(0.12, 0.04, 0.04), Color("#4d8f35"))
		"salad":
			for i in 8:
				var angle := TAU * i / 8.0
				kit.ball(Vector3(cos(angle) * 0.3, 0.42, sin(angle) * 0.3), Vector3(0.34, 0.26, 0.34), Color("#6fb544") if i % 2 else Color("#9fd36a"), 8)
			kit.ball(Vector3(0, 0.46, 0), Vector3(0.5, 0.3, 0.5), Color("#86c556"), 9)
			for spot: Array in [[-0.2, 0.18], [0.22, 0.12], [0.0, -0.2]]:
				kit.ball(Vector3(spot[0], 0.62, spot[1]), Vector3.ONE * 0.2, Color("#e2412c"), 9)
			for spot: Array in [[0.02, 0.28], [-0.22, -0.1], [0.24, -0.14]]:
				kit.tube(Vector3(spot[0], 0.62, spot[1]), 0.1, 0.1, 0.05, Color("#f08a2c"))
			kit.tube(Vector3(0, 0.2, 0), 0.24, 0.5, 0.38, Color("#a8703c"))
		"cornbread":
			kit.tube(Vector3(0, 0.05, 0), 0.5, 0.62, 0.08, PLATE)
			for i in 3:
				var at := Vector3([-0.22, 0.24, 0.0][i], [0.24, 0.24, 0.52][i], [0.02, 0.06, 0.0][i])
				var turn := Vector3(0, [0.2, -0.25, 0.5][i], 0)
				kit.box(at, Vector3(0.42, 0.26, 0.42), Color("#f6cf58"), turn)
				kit.box(at + Vector3(0, 0.14, 0), Vector3(0.43, 0.06, 0.43), Color("#c98432"), turn)
		"cheese":
			kit.prism(Vector3(0, 0.3, 0), Vector3(0.95, 0.75, 0.42), Color("#ffce45"), Vector3(-PI / 2.0, 0, 0))
			for spot: Array in [[-0.25, 0.36, 0.1], [0.08, 0.24, 0.14], [0.3, 0.38, 0.09]]:
				kit.ball(Vector3(spot[0], spot[1], 0.375), Vector3(spot[2] * 1.5, spot[2] * 1.5, 0.03), Color("#d99a22"), 10)
			for spot: Array in [[0.02, 0.0, 0.16], [-0.2, 0.22, 0.12], [0.2, 0.2, 0.1]]:
				kit.ball(Vector3(spot[0], 0.51, spot[1]), Vector3(spot[2], 0.03, spot[2]), Color("#d99a22"), 10)
		"leche_flan":
			kit.tube(Vector3(0, 0.05, 0), 0.5, 0.66, 0.08, PLATE)
			kit.tube(Vector3(0, 0.1, 0), 0.54, 0.54, 0.03, Color("#a8551a"))
			kit.tube(Vector3(0, 0.28, 0), 0.46, 0.38, 0.34, Color("#f9cf5c"))
			kit.tube(Vector3(0, 0.47, 0), 0.4, 0.37, 0.05, Color("#b8601c"))
			for angle: float in [0.4, 1.5, 2.5]:
				kit.ball(Vector3(cos(angle) * 0.4, 0.38, sin(angle) * 0.4), Vector3(0.12, 0.26, 0.09), Color("#b8601c"), 8)
		"scarf":
			for i in 10:
				var angle := TAU * i / 10.0
				kit.ball(Vector3(cos(angle) * 0.32, 0.72, sin(angle) * 0.22), Vector3(0.32, 0.26, 0.3), Color("#e2574c") if i % 2 else Color("#fff0dc"), 8)
			for x: float in [-0.14, 0.18]:
				for i in 4:
					kit.box(Vector3(x, 0.58 - i * 0.15, 0.3 + x * 0.2), Vector3(0.26, 0.15, 0.09), Color("#fff0dc") if i % 2 else Color("#e2574c"))
				for fringe in 3:
					kit.box(Vector3(x - 0.08 + fringe * 0.08, 0.02, 0.3 + x * 0.2), Vector3(0.04, 0.12, 0.05), Color("#e2574c"))
	return kit.build()
