extends RefCounted
## Things players make, eat or catch, and the weather. Only their icons are used, so these models are not part of the game.

const PARTS: Array[String] = ["tomato_sauce", "salad", "cornbread", "cheese", "leche_flan", "scarf", "sunny", "cloudy", "windy", "rain", "storm", "moon", "energy",
		"coffee", "pandesal", "halo_halo", "pancit", "adobo", "sinigang",
		"grilled_fish", "okoy", "bait", "tilapia", "bangus", "hito", "hipon", "golden_fish", "fish",
		"calamansi", "banana", "coconut", "mango", "calamansi_juice", "banana_cue", "buko_pie", "mango_shake"]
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
		"sunny":
			kit.ball(Vector3(0, 0.45, 0), Vector3.ONE * 0.6, Color("#ffd23c"), 18)
			for i in 8:
				var angle := TAU * i / 8.0
				kit.box(Vector3(cos(angle) * 0.47, 0.45 + sin(angle) * 0.47, 0), Vector3(0.19, 0.1, 0.1), Color("#ffb32c"), Vector3(0, 0, angle))
		"moon":
			for i in 13:
				var angle := lerpf(-1.75, 1.75, i / 12.0) + PI
				var fat := 0.12 + 0.24 * cos((i - 6) / 6.0 * PI / 2.2)
				kit.ball(Vector3(0.12 + cos(angle) * 0.36, 0.45 + sin(angle) * 0.4, 0), Vector3(fat, fat, fat), Color("#f4ebc4"), 12)
			for spot: Array in [[0.22, 0.58, 0.12], [0.36, 0.36, 0.08]]:
				kit.ball(Vector3(spot[0], spot[1], 0), Vector3.ONE * spot[2], Color("#fff6d8"), 6)
		"cloudy":
			kit.ball(Vector3(0.24, 0.7, -0.4), Vector3.ONE * 0.5, Color("#ffd23c"), 16)
			_cloud(kit, 0.42, Color("#f3f6fa"))
		"windy":
			for line: Array in [[0.72, 0.9, 0.0, 0.17], [0.46, 1.15, 0.12, 0.2], [0.2, 0.75, -0.1, 0.0]]:
				var long: float = line[1]
				kit.capsule(Vector3(line[2] - 0.08, line[0], 0), 0.075, long, Color("#6fc3ee"), Vector3(0, 0, PI / 2.0), 10)
				if line[3] > 0.0:
					for i in 9:
						var angle := -PI / 2.0 + i * 0.5
						kit.ball(Vector3(line[2] - 0.08 + long / 2.0 + cos(angle) * line[3], line[0] + line[3] + sin(angle) * line[3], 0), Vector3.ONE * 0.15, Color("#6fc3ee"), 8)
			kit.leaf(Vector3(-0.35, 0.5, 0.2), Vector3(0.3, 0.16, 0), 0.2, Color("#79c043"))
		"energy":
			var lean := Vector3(0, 0, -0.5)
			kit.box(Vector3(0.1, 0.72, 0), Vector3(0.26, 0.55, 0.12), Color("#ffd23c"), lean)
			kit.box(Vector3(0.0, 0.46, 0), Vector3(0.56, 0.17, 0.12), Color("#ffd23c"))
			kit.box(Vector3(-0.1, 0.2, 0), Vector3(0.24, 0.55, 0.12), Color("#ffb32c"), lean)
		"coffee":
			kit.tube(Vector3(0, 0.05, 0), 0.4, 0.52, 0.07, PLATE)
			kit.tube(Vector3(0, 0.32, 0), 0.24, 0.36, 0.46, Color("#d9634a"))
			kit.tube(Vector3(0, 0.56, 0), 0.31, 0.31, 0.02, Color("#6b3f22"))
			kit.ball(Vector3(0.02, 0.57, 0.02), Vector3(0.3, 0.03, 0.3), Color("#f2dfc0"), 10)
			for y: float in [0.24, 0.44]:
				kit.box(Vector3(0.42, y, 0), Vector3(0.2, 0.07, 0.09), Color("#d9634a"))
			kit.box(Vector3(0.51, 0.34, 0), Vector3(0.07, 0.27, 0.09), Color("#d9634a"))
		"pandesal":
			kit.tube(Vector3(0, 0.05, 0), 0.5, 0.64, 0.08, PLATE)
			for spot: Array in [[-0.24, 0.22, 0.1], [0.26, 0.22, 0.08], [0.0, 0.22, -0.24], [0.02, 0.44, 0.0]]:
				kit.ball(Vector3(spot[0], spot[1], spot[2]), Vector3(0.52, 0.34, 0.42), Color("#dc9c4e"), 14)
				kit.ball(Vector3(spot[0], spot[1] + 0.06, spot[2]), Vector3(0.42, 0.26, 0.32), Color("#efc27c"), 12)
		"halo_halo":
			kit.tube(Vector3(0, 0.05, 0), 0.3, 0.26, 0.08, PLATE)
			for i in 4:
				kit.tube(Vector3(0, 0.17 + i * 0.15, 0), 0.2 + i * 0.045, 0.245 + i * 0.045, 0.15, [Color("#c0392b"), Color("#4fae5a"), Color("#f6c945"), Color("#eaf4fb")][i])
			kit.ball(Vector3(0, 0.76, 0), Vector3(0.7, 0.36, 0.7), Color("#f4fafe"), 12)
			kit.ball(Vector3(-0.08, 0.98, 0.04), Vector3.ONE * 0.38, Color("#9a63c4"), 14)
			kit.box(Vector3(0.2, 0.98, 0.1), Vector3(0.22, 0.16, 0.18), Color("#f3b63c"))
			kit.ball(Vector3(-0.06, 1.19, 0.06), Vector3.ONE * 0.12, Color("#e2412c"), 8)
		"pancit":
			kit.tube(Vector3(0, 0.06, 0), 0.5, 0.66, 0.1, PLATE)
			for i in 16:
				var angle := i * 2.4
				var reach := 0.09 + 0.024 * i
				kit.box(Vector3(cos(angle) * reach, 0.42 - reach * 0.55, sin(angle) * reach), Vector3(0.55, 0.06, 0.07), Color("#e9b44c").lightened(0.1 * (i % 3)), Vector3(0.1, angle * 1.7, 0.12))
			for spot: Array in [[-0.2, 0.36, 0.16, "#f08a2c"], [0.18, 0.38, 0.14, "#63b045"], [0.02, 0.44, -0.08, "#f3a08a"], [0.26, 0.32, -0.12, "#f08a2c"], [-0.1, 0.42, 0.0, "#63b045"]]:
				kit.box(Vector3(spot[0], spot[1], spot[2]), Vector3(0.17, 0.07, 0.1), Color(spot[3]), Vector3(0.2, spot[0] * 9.0, 0))
		"adobo":
			kit.tube(Vector3(0, 0.06, 0), 0.52, 0.68, 0.1, PLATE)
			kit.ball(Vector3(-0.27, 0.22, -0.04), Vector3(0.6, 0.5, 0.6), Color("#fffdf6"), 14)
			kit.tube(Vector3(0.24, 0.12, 0.08), 0.34, 0.34, 0.04, Color("#5a2c14"))
			for spot: Array in [[0.14, 0.24, 0.2], [0.38, 0.24, 0.08], [0.2, 0.26, -0.12], [0.26, 0.42, 0.06]]:
				kit.box(Vector3(spot[0], spot[1], spot[2]), Vector3(0.24, 0.2, 0.22), Color("#8d4a22"), Vector3(0.1, spot[0] * 6.0, 0.1))
			kit.box(Vector3(0.28, 0.54, 0.08), Vector3(0.24, 0.03, 0.09), Color("#4d8f35"), Vector3(0, 0.6, 0.1))
		"sinigang":
			kit.tube(Vector3(0, 0.24, 0), 0.34, 0.6, 0.44, Color("#c65a3a"))
			kit.tube(Vector3(0, 0.47, 0), 0.54, 0.54, 0.02, Color("#e9c98a"))
			for spot: Array in [[-0.22, 0.12], [0.24, -0.1]]:
				kit.ball(Vector3(spot[0], 0.5, spot[1]), Vector3(0.26, 0.18, 0.26), Color("#e2412c"), 10)
			for spot: Array in [[0.08, 0.24], [-0.1, -0.2]]:
				kit.box(Vector3(spot[0], 0.52, spot[1]), Vector3(0.26, 0.15, 0.2), Color("#b87a5a"), Vector3(0, spot[0] * 5.0, 0))
			for spot: Array in [[0.3, 0.16], [-0.32, -0.06], [0.04, 0.0]]:
				kit.ball(Vector3(spot[0], 0.52, spot[1]), Vector3(0.3, 0.08, 0.17), Color("#4d9a3a"), 8)
		"tilapia":
			_fish(kit, 0.45, 0.56, Color("#8fa3a0"), Color("#6d807e"))
			for x: float in [-0.12, 0.04, 0.2]:
				kit.box(Vector3(x, 0.47, 0.13), Vector3(0.05, 0.34, 0.06), Color("#6d807e"))
		"bangus":
			_fish(kit, 0.45, 0.36, Color("#c3d3e2"), Color("#7f97b0"))
		"golden_fish":
			_fish(kit, 0.45, 0.5, Color("#ffc83c"), Color("#f08a2c"))
			for spot: Array in [[-0.5, 0.85], [0.42, 0.9], [0.05, 0.98]]:
				kit.ball(Vector3(spot[0], spot[1], 0), Vector3.ONE * 0.1, Color("#fff3b0"), 6)
		"hito":
			_fish(kit, 0.45, 0.32, Color("#5b5a63"), Color("#3f3e47"))
			for y: float in [0.3, 0.4, 0.52]:
				kit.box(Vector3(0.56, y, 0.06), Vector3(0.3, 0.025, 0.025), Color("#2c2b33"), Vector3(0, 0, (y - 0.42) * 3.0))
		"hipon":
			for i in 8:
				var angle := lerpf(-0.5, 3.3, i / 7.0)
				var fat := 0.34 - i * 0.028
				kit.ball(Vector3(cos(angle) * 0.32, 0.42 + sin(angle) * 0.3, 0), Vector3(fat, fat, fat * 0.8), Color("#f58a68") if i % 2 else Color("#ffab8a"), 10)
			for turn: float in [-0.5, 0.0]:
				kit.box(Vector3(-0.42, 0.14, 0), Vector3(0.24, 0.07, 0.1), Color("#e2653f"), Vector3(0, 0, turn))
			for turn: float in [0.5, 0.9]:
				kit.box(Vector3(0.46, 0.5, 0.05), Vector3(0.5, 0.025, 0.025), Color("#e2653f"), Vector3(0, 0, turn))
			kit.ball(Vector3(0.34, 0.34, 0.14), Vector3.ONE * 0.08, Color("#222222"), 8)
		"bait":
			kit.tube(Vector3(0, 0.22, 0), 0.36, 0.4, 0.4, Color("#8fa3b5"))
			kit.tube(Vector3(0, 0.24, 0), 0.4, 0.41, 0.2, Color("#e2a03c"))
			kit.tube(Vector3(0, 0.43, 0), 0.36, 0.36, 0.02, Color("#5a3a20"))
			for worm: Array in [[-0.14, 0.1, 0.0], [0.16, 0.0, 2.0]]:
				for i in 7:
					kit.ball(Vector3(worm[0] + sin(i * 0.9 + worm[2]) * 0.09, 0.44 + i * 0.075, worm[1]), Vector3.ONE * 0.14, Color("#e58a8a") if i % 3 else Color("#d06f72"), 8)
		"fish":
			_fish(kit, 0.36, 0.42, Color("#5fb4e0"), Color("#3778b5"))
			kit.box(Vector3(0.52, 0.8, 0), Vector3(0.035, 0.6, 0.035), Color("#f4f4f4"))
			kit.ball(Vector3(0.52, 0.86, 0), Vector3.ONE * 0.2, Color("#e2412c"), 10)
		"grilled_fish":
			kit.tube(Vector3(0, 0.05, 0), 0.6, 0.72, 0.08, PLATE)
			kit.ball(Vector3(-0.02, 0.2, 0.05), Vector3(0.86, 0.22, 0.46), Color("#c07a3c"), 14)
			kit.prism(Vector3(-0.5, 0.2, 0.05), Vector3(0.36, 0.28, 0.1), Color("#8d5226"), Vector3(-PI / 2.0, 0, -PI / 2.0))
			for x: float in [-0.18, 0.0, 0.18]:
				kit.box(Vector3(x, 0.31, 0.05), Vector3(0.05, 0.03, 0.34), Color("#5a2c14"), Vector3(0, 0.4, 0))
			kit.ball(Vector3(0.3, 0.29, 0.1), Vector3.ONE * 0.07, Color("#222222"), 8)
			for x: float in [0.2, 0.42]:
				kit.tube(Vector3(x, 0.13, -0.34), 0.13, 0.13, 0.07, Color("#e2412c"))
		"okoy":
			kit.tube(Vector3(0, 0.05, 0), 0.6, 0.72, 0.08, PLATE)
			for spot: Array in [[-0.24, 0.16, 0.06], [0.26, 0.17, -0.04], [0.0, 0.29, 0.1]]:
				kit.ball(Vector3(spot[0], spot[1], spot[2]), Vector3(0.6, 0.17, 0.52), Color("#e39a3c"), 9)
				for i in 5:
					kit.box(Vector3(spot[0] + cos(i * 2.4) * 0.16, spot[1] + 0.08, spot[2] + sin(i * 2.4) * 0.13), Vector3(0.22, 0.04, 0.05), Color("#f08a2c") if i % 2 else Color("#8fbf4a"), Vector3(0, i * 1.3, 0))
				kit.ball(Vector3(spot[0], spot[1] + 0.11, spot[2]), Vector3(0.26, 0.12, 0.14), Color("#f58a68"), 8)
		"calamansi_sapling":
			_potted(kit, Color("#a6d32f"))
		"banana_sapling":
			_potted(kit, Color("#ffd93c"))
		"coconut_sapling":
			_potted(kit, Color("#7a4d28"))
		"mango_sapling":
			_potted(kit, Color("#ffa02e"))
		"calamansi":
			for spot: Array in [[-0.22, 0.24, 0.1], [0.24, 0.24, 0.06], [0.0, 0.56, 0.0]]:
				kit.ball(Vector3(spot[0], spot[1], spot[2]), Vector3(0.46, 0.44, 0.46), Color("#8dc63a") if spot[0] != 0.0 else Color("#b5d63c"), 16)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.16, 0.82, 0.02), Vector3(0.32, 0.06, 0.17), Color("#3f8a2f"), 8)
		"banana":
			for bunch in 3:
				for i in 8:
					var along := i / 7.0
					var angle := lerpf(PI + 0.25, TAU - 0.35, along)
					var fat := 0.09 + 0.12 * sin(PI * clampf(along, 0.08, 0.92))
					kit.ball(Vector3(cos(angle) * 0.46 + 0.02, 0.62 + sin(angle) * 0.4 + bunch * 0.13, 0.16 - bunch * 0.14), Vector3(fat * 1.5, fat * 1.2, fat * 1.2), Color("#ffd93c").darkened(0.07 * bunch) if i > 0 and i < 7 else Color("#7a5a2a"), 10)
		"coconut":
			kit.ball(Vector3(-0.16, 0.36, -0.12), Vector3.ONE * 0.7, Color("#7a4d28"), 16)
			for spot: Array in [[-0.24, 0.52], [-0.08, 0.54], [-0.16, 0.42]]:
				kit.ball(Vector3(spot[0], spot[1], 0.2), Vector3(0.08, 0.08, 0.04), Color("#3a2212"), 8)
			kit.ball(Vector3(0.3, 0.24, 0.22), Vector3(0.56, 0.48, 0.5), Color("#6b4222"), 14)
			kit.ball(Vector3(0.3, 0.4, 0.26), Vector3(0.5, 0.2, 0.44), Color("#fffdf4"), 14)
			kit.ball(Vector3(0.3, 0.46, 0.27), Vector3(0.34, 0.12, 0.3), Color("#dfe9ea"), 12)
		"mango":
			kit.ball(Vector3(-0.12, 0.4, 0), Vector3(0.6, 0.76, 0.5), Color("#ffb52e"), 18)
			kit.ball(Vector3(-0.2, 0.52, 0.04), Vector3(0.44, 0.48, 0.44), Color("#f58a3a"), 14)
			kit.ball(Vector3(0.28, 0.28, 0.18), Vector3(0.5, 0.52, 0.38), Color("#ffc83c"), 16)
			kit.tube(Vector3(-0.12, 0.8, 0), 0.03, 0.03, 0.14, Color("#6b4222"))
			kit.ball(Vector3(0.08, 0.84, 0), Vector3(0.4, 0.06, 0.17), Color("#3f8a2f"), 8)
		"calamansi_juice":
			_glass(kit, Color("#d9e86a"), Color("#eef5a8"))
			kit.ball(Vector3(0.26, 0.86, 0.1), Vector3(0.3, 0.3, 0.09), Color("#8dc63a"), 14)
			kit.ball(Vector3(0.26, 0.86, 0.14), Vector3(0.22, 0.22, 0.06), Color("#f4f7c0"), 12)
		"mango_shake":
			_glass(kit, Color("#ffb52e"), Color("#ffd27a"))
			kit.ball(Vector3(-0.02, 0.9, 0), Vector3(0.5, 0.26, 0.5), Color("#fff7e6"), 12)
			for x: float in [-0.12, 0.06]:
				kit.box(Vector3(x, 1.02, 0.1), Vector3(0.13, 0.12, 0.12), Color("#ffa02e"), Vector3(0.3, x * 5.0, 0.2))
		"banana_cue":
			kit.tube(Vector3(0, 0.05, 0), 0.6, 0.72, 0.08, PLATE)
			for z: float in [-0.14, 0.16]:
				kit.box(Vector3(0.02, 0.26, z), Vector3(1.25, 0.04, 0.04), Color("#d9b47a"), Vector3(0, 0, 0.12))
				for i in 3:
					kit.ball(Vector3(-0.3 + i * 0.3, 0.23 + i * 0.035, z), Vector3(0.29, 0.25, 0.24), Color("#b8641c"), 12)
					kit.ball(Vector3(-0.32 + i * 0.3, 0.3 + i * 0.035, z + 0.03), Vector3(0.18, 0.12, 0.14), Color("#e8a040"), 8)
		"buko_pie":
			kit.tube(Vector3(0, 0.05, 0), 0.6, 0.72, 0.08, PLATE)
			kit.tube(Vector3(0, 0.2, 0), 0.48, 0.56, 0.24, Color("#c98432"))
			kit.tube(Vector3(0, 0.34, 0), 0.54, 0.5, 0.07, Color("#eebf6c"))
			for i in 14:
				var angle := TAU * i / 14.0
				kit.ball(Vector3(cos(angle) * 0.53, 0.35, sin(angle) * 0.53), Vector3(0.2, 0.12, 0.2), Color("#dca050"), 7)
			for turn: float in [0.5, 1.55, 2.6]:
				kit.box(Vector3(0, 0.385, 0), Vector3(0.6, 0.02, 0.05), Color("#a86a24"), Vector3(0, turn, 0))
		"rain", "storm":
			_cloud(kit, 0.62, Color("#a9b8c8") if part == "rain" else Color("#77839a"))
			for x: float in [-0.3, 0.0, 0.3]:
				if part == "rain" or x != 0.0:
					kit.ball(Vector3(x, 0.12, 0.1), Vector3(0.1, 0.26, 0.1), Color("#4fa8ea"), 8)
			if part == "storm":
				kit.box(Vector3(0.04, 0.26, 0.2), Vector3(0.13, 0.3, 0.06), Color("#ffd23c"), Vector3(0, 0, -0.45))
				kit.box(Vector3(-0.02, 0.06, 0.2), Vector3(0.11, 0.3, 0.06), Color("#ffd23c"), Vector3(0, 0, -0.45))
				kit.box(Vector3(0.01, 0.16, 0.2), Vector3(0.24, 0.08, 0.06), Color("#ffd23c"))
	return kit.build()


## A young tree in a pot. The band shows which fruit it will give.
static func _potted(kit: MeshKit, fruit: Color) -> void:
	kit.tube(Vector3(0, 0.2, 0), 0.24, 0.34, 0.38, Color("#b8603a"))
	kit.tube(Vector3(0, 0.36, 0), 0.38, 0.38, 0.1, fruit)
	kit.tube(Vector3(0, 0.42, 0), 0.32, 0.32, 0.02, Color("#5a3a20"))
	kit.tube(Vector3(0, 0.64, 0), 0.04, 0.03, 0.46, Color("#7a5230"))
	for i in 6:
		var angle := i * 2.4
		kit.ball(Vector3(cos(angle) * 0.18, 0.68 + i * 0.07, sin(angle) * 0.14), Vector3(0.34, 0.12, 0.22), Color("#79c043") if i % 2 else Color("#4c9a35"), 8)


static func _glass(kit: MeshKit, drink: Color, top: Color) -> void:
	kit.tube(Vector3(0, 0.05, 0), 0.28, 0.26, 0.06, PLATE)
	kit.tube(Vector3(0, 0.45, 0), 0.25, 0.36, 0.76, drink)
	kit.tube(Vector3(0, 0.84, 0), 0.36, 0.36, 0.03, top)
	kit.tube(Vector3(-0.16, 1.02, -0.05), 0.03, 0.03, 0.5, Color("#e2574c"))


## Seen from the side, looking right.
static func _fish(kit: MeshKit, y: float, tall: float, color: Color, fins: Color) -> void:
	kit.ball(Vector3(0.05, y, 0), Vector3(0.95, tall, 0.26), color, 18)
	kit.prism(Vector3(-0.5, y, 0), Vector3(tall * 0.95, 0.34, 0.08), fins, Vector3(0, 0, -PI / 2.0))
	kit.prism(Vector3(0.0, y + tall * 0.5, 0), Vector3(0.42, 0.2, 0.06), fins)
	kit.prism(Vector3(0.05, y - tall * 0.1, 0.14), Vector3(0.18, 0.18, 0.04), fins, Vector3(0, 0, 2.2))
	kit.ball(Vector3(0.34, y + tall * 0.12, 0.12), Vector3.ONE * 0.11, Color.WHITE, 8)
	kit.ball(Vector3(0.36, y + tall * 0.12, 0.17), Vector3.ONE * 0.06, Color("#222222"), 8)


static func _cloud(kit: MeshKit, y: float, color: Color) -> void:
	for spot: Array in [[-0.3, 0.0, 0.42], [0.0, 0.12, 0.58], [0.3, 0.02, 0.44], [0.0, -0.04, 0.46]]:
		kit.ball(Vector3(spot[0], y + spot[1], 0), Vector3.ONE * spot[2], color, 16)
