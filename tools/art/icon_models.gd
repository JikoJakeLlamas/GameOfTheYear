extends RefCounted
## Things players make, eat or catch, and the weather. Only their icons are used, so these models are not part of the game.

const PARTS: Array[String] = ["tomato_sauce", "salad", "cornbread", "cheese", "leche_flan", "scarf", "sunny", "cloudy", "windy", "rain", "storm", "moon", "energy",
		"coffee", "pandesal", "halo_halo", "pancit", "adobo", "sinigang",
		"grilled_fish", "okoy", "bait", "tilapia", "bangus", "hito", "hipon", "golden_fish", "fish",
		"calamansi", "banana", "coconut", "mango", "calamansi_juice", "banana_cue", "buko_pie", "mango_shake"] + FULL
## These fill their picture from edge to edge.
const FULL: Array[String] = ["eggplant", "strawberry", "chili", "rice", "watermelon", "duck_egg", "goat_milk", "truffle",
		"tortang_talong", "arroz_caldo", "chili_sauce", "strawberry_jam", "salted_egg", "kesong_puti", "melon_shake", "medicine", "sick", "gift", "heart", "outside", "piggy", "vitamins", "stethoscope", "fertilizer", "pest_spray", "crate", "basket", "wood", "mushroom", "wildflower", "berries", "mushroom_soup", "berry_pie", "flower_crown", "wooden_llama", "forest", "barangay", "work", "star", "camera", "watering_can", "cooking_pot", "lumpia", "bibingka", "paella", "fruit_cake", "truffle_pasta", "blanket",
		"onion", "potato", "wheat", "sunflower", "kalabasa", "angora", "horseshoe", "french_fries", "onion_rings", "bread", "sunflower_snack", "ginataan", "kalabasa_pie", "sweater",
		"trophy_farming_1", "trophy_farming_2", "trophy_farming_3", "trophy_pretty_1", "trophy_pretty_2", "trophy_pretty_3", "trophy_show_1", "trophy_show_2", "trophy_show_3",
		"lavender", "rose", "grapes", "orchid", "bouquet", "perfume", "grape_juice", "lavender_soap"]
const Sculpt := preload("sculpt.gd")
const LEAF := Color("#4c9a35")
const PLATE := Color("#eef1f4")


static func mesh(part: String) -> ArrayMesh:
	var kit := MeshKit.new()
	match part:
		"eggplant":
			var clay := _clay()
			for one: Array in [[Vector3(-0.2, 0, -0.08), -0.32, 1.0], [Vector3(0.24, -0.02, 0.12), 0.38, 0.9]]:
				var lean := Basis(Vector3.BACK, one[1])
				var size: float = one[2]
				clay.limb(one[0] + lean * Vector3(0, 0.2, 0) * size, one[0] + lean * Vector3(0, 0.72, 0) * size, 0.2 * size, 0.115 * size, Color("#5a2580"), 0.03)
				clay.ball(one[0] + lean * Vector3(0, 0.8, 0) * size, Vector3(0.26, 0.13, 0.26) * size, Color("#5da23f"), 0.01)
				for i in 5:
					var turn := i * 1.257
					clay.limb(one[0] + lean * Vector3(0, 0.8, 0) * size, one[0] + lean * Vector3(cos(turn) * 0.135, 0.66, sin(turn) * 0.135) * size, 0.04, 0.012, Color("#6fb34a"), 0.01)
				clay.limb(one[0] + lean * Vector3(0, 0.82, 0) * size, one[0] + lean * Vector3(0.03, 1.0, 0) * size, 0.036, 0.045, Color("#4d8a35"), 0.02)
			kit = clay.skin()
			_shine(kit, Vector3(-0.17, 0.33, 0.11), Vector3(0.05, 0.32, 0.03), -0.32)
			_shine(kit, Vector3(0.06, 0.28, 0.28), Vector3(0.045, 0.26, 0.03), 0.38)
		"strawberry":
			for one: Array in [[Vector3(-0.22, 0.34, -0.06), 0.25, 1.0], [Vector3(0.28, 0.27, 0.16), -0.3, 0.8]]:
				var clay := _clay()
				var lean := Basis(Vector3.BACK, one[1])
				var size: float = one[2]
				clay.limb(one[0] + lean * Vector3(0, 0.1, 0) * size, one[0] + lean * Vector3(0, -0.24, 0) * size, 0.27 * size, 0.09 * size, Color("#e6222c"), 0.02)
				_add(kit, clay.skin())
				for row in 5:
					for i in 9:
						var turn := (i + 0.5 * (row % 2)) * TAU / 9.0
						var wide: float = [0.265, 0.25, 0.215, 0.17, 0.125][row] * size
						kit.ball(one[0] + lean * Vector3(cos(turn) * wide, (0.13 - row * 0.09) * size, sin(turn) * wide), Vector3(0.022, 0.042, 0.022), Color("#ffe07a"), 6)
				for i in 8:
					var turn := i * TAU / 8.0
					kit.ball(one[0] + lean * Vector3(cos(turn) * 0.13, 0.355, sin(turn) * 0.13) * size, Vector3(0.27, 0.05, 0.11) * size, LEAF.lightened(0.1 * (i % 2)), 8, Vector3(0, -turn, one[1]))
				kit.tube(one[0] + lean * Vector3(0, 0.44, 0) * size, 0.022, 0.028, 0.16, Color("#6fb34a"), Vector3(0, 0, one[1]))
				_shine(kit, one[0] + lean * Vector3(-0.12, 0.17, 0.215) * size, Vector3(0.08, 0.11, 0.04), 0.4)
		"chili":
			var clay := _clay()
			for one: Array in [[Vector3(-0.42, 0.62, -0.05), 0.0, Color("#e2231c")], [Vector3(-0.3, 0.34, 0.12), -0.18, Color("#ee3b22")], [Vector3(-0.3, 0.86, -0.18), 0.2, Color("#f08a24")]]:
				var last: Vector3 = one[0]
				for i in 9:
					var next := last + Vector3(0.105, -0.055 + i * 0.013 + one[1] * 0.1, 0)
					clay.limb(last, next, 0.1 - i * 0.0095, 0.1 - (i + 1) * 0.0095, one[2], 0.01)
					last = next
				clay.ball(one[0] + Vector3(-0.06, 0.02, 0), Vector3(0.12, 0.17, 0.17), Color("#5da23f"), 0.015)
				clay.limb(one[0] + Vector3(-0.08, 0.02, 0), one[0] + Vector3(-0.24, 0.14, 0), 0.03, 0.036, Color("#4d8a35"), 0.02)
			kit = clay.skin()
			_shine(kit, Vector3(-0.2, 0.61, 0.03), Vector3(0.24, 0.03, 0.03), -0.3)
			_shine(kit, Vector3(-0.08, 0.31, 0.2), Vector3(0.24, 0.03, 0.03), -0.35)
		"rice":
			# A sheaf tied in the middle, with heavy ears, and a bowl's worth of grains in front.
			for i in 26:
				var turn := i * 2.4
				var out := Vector3(cos(turn), 0, sin(turn)) * (0.3 + 0.7 * fposmod(i * 0.618, 1.0))
				kit.leaf(out * 0.05 + Vector3(0, 0.36, 0), out * 0.26 + Vector3(0, 0.55, 0), 0.05, Color("#e0bd55").darkened(0.12 * (i % 3)))
				kit.leaf(out * 0.05 + Vector3(0, 0.36, 0), out * 0.2 + Vector3(0, -0.36, 0), 0.05, Color("#b9b04a").darkened(0.1 * (i % 3)))
			for i in 11:
				var turn := i * 2.4
				var out := Vector3(cos(turn), 0, sin(turn) * 0.7)
				for k in 7:
					var along := k / 6.0
					for side: float in [-1.0, 1.0]:
						kit.ball(out * (0.14 + 0.36 * along) + Vector3(side * 0.024, 0.98 - 0.36 * along * along + 0.05 * (i % 3), side * 0.02), Vector3(0.055, 0.09, 0.055), Color("#f2c84a") if (k + i) % 2 else Color("#d99f30"), 8, Vector3(0, 0, side * 0.5))
			kit.tube(Vector3(0, 0.36, 0), 0.1, 0.1, 0.1, Color("#c4402c"), Vector3.ZERO, 14)
		"watermelon":
			kit.ball(Vector3(-0.12, 0.42, -0.2), Vector3(1.0, 0.84, 0.84), Color("#86c552"), 26)
			for i in 6:
				kit.ball(Vector3(-0.12, 0.42, -0.2), Vector3(1.012, 0.862, 0.18), Color("#256b30"), 26, Vector3(PI * i / 6.0, 0, 0))
			_shine(kit, Vector3(-0.3, 0.72, 0.1), Vector3(0.2, 0.07, 0.05), 0.3)
			# A slice.
			var at := Vector3(0.2, 0.05, 0.36)
			for layer: Array in [[0.47, 0.13, Color("#2f7d38")], [0.44, 0.135, Color("#dff0b8")], [0.4, 0.14, Color("#ef3f46")]]:
				var arc := PackedVector2Array()
				for i in 17:
					arc.append(Vector2(cos(PI * i / 16.0), sin(PI * i / 16.0)) * layer[0])
				kit.wall(at + Vector3(0, 0, layer[1] / 2.0), arc, layer[2])
				for i in 16:
					var middle := (arc[i] + arc[i + 1]) / 2.0
					kit.box(at + Vector3(middle.x, middle.y, 0) * 0.99, Vector3(arc[i].distance_to(arc[i + 1]) * 1.05, 0.012, layer[1]), layer[2], Vector3(0, 0, PI * (i + 0.5) / 16.0 + PI / 2.0))
			for seed_at: Vector2 in [Vector2(-0.22, 0.1), Vector2(-0.08, 0.14), Vector2(0.08, 0.12), Vector2(0.23, 0.1), Vector2(-0.14, 0.24), Vector2(0.02, 0.27), Vector2(0.16, 0.23)]:
				kit.ball(at + Vector3(seed_at.x, seed_at.y, 0.075), Vector3(0.035, 0.055, 0.02), Color("#2c1a16"), 8)
		"duck_egg":
			for one: Array in [[Vector3(-0.2, 0.4, -0.06), 0.25, 1.0], [Vector3(0.26, 0.34, 0.14), -0.35, 0.86]]:
				kit.ball(one[0], Vector3(0.52, 0.7, 0.52) * one[2], Color("#c3dfe0"), 26, Vector3(0, 0, one[1]))
				for i in 9:
					var turn := i * 2.4
					var up := 0.3 - i * 0.07
					var wide := sqrt(1.0 - up * up * 4.0) * 0.26
					kit.ball(one[0] + Basis(Vector3.BACK, one[1]) * Vector3(cos(turn) * wide, up * 0.7, absf(sin(turn)) * wide) * one[2], Vector3.ONE * 0.022, Color("#8fb4b6"), 6)
				_shine(kit, one[0] + Vector3(-0.1, 0.16, 0.2) * one[2], Vector3(0.09, 0.14, 0.05), 0.4)
			for i in 26:
				var turn := i * 2.4
				kit.leaf(Vector3(cos(turn) * 0.36, 0.06, sin(turn) * 0.3), Vector3(cos(turn + 1.0) * 0.26, 0.05 + 0.03 * (i % 3), sin(turn + 1.0) * 0.2), 0.05, Color("#e6c566").darkened(0.12 * (i % 3)))
		"goat_milk":
			kit.tube(Vector3(0, 0.34, 0), 0.3, 0.32, 0.64, Color("#fbf8f0"), Vector3.ZERO, 26)
			kit.tube(Vector3(0, 0.75, 0), 0.32, 0.17, 0.2, Color("#f4f0e6"), Vector3.ZERO, 26)
			kit.tube(Vector3(0, 0.9, 0), 0.17, 0.18, 0.12, Color("#f4f0e6"), Vector3.ZERO, 22)
			kit.tube(Vector3(0, 0.98, 0), 0.21, 0.2, 0.09, Color("#3f9a5c"), Vector3.ZERO, 22)
			kit.tube(Vector3(0, 0.35, 0), 0.318, 0.322, 0.34, Color("#5cab6c"), Vector3.ZERO, 26)
			# The face of a goat on the label.
			kit.ball(Vector3(0, 0.36, 0.32), Vector3(0.2, 0.24, 0.06), Color("#fffaf0"), 14)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.13, 0.4, 0.315), Vector3(0.12, 0.06, 0.05), Color("#c08a55"), 10, Vector3(0, 0, side * -0.5))
				kit.ball(Vector3(side * 0.045, 0.39, 0.35), Vector3(0.03, 0.04, 0.02), Color("#2c1a16"), 8)
				kit.capsule(Vector3(side * 0.06, 0.5, 0.325), 0.018, 0.12, Color("#8f7c60"), Vector3(0, 0, side * -0.4))
			kit.ball(Vector3(0, 0.3, 0.35), Vector3(0.05, 0.03, 0.02), Color("#d98a80"), 8)
			_shine(kit, Vector3(-0.17, 0.72, 0.21), Vector3(0.05, 0.13, 0.04), -0.5)
		"truffle":
			var clay := _clay()
			clay.lump_size = 0.09
			clay.lump_depth = 0.035
			clay.ball(Vector3(-0.16, 0.36, -0.08), Vector3(0.72, 0.62, 0.64), Color("#5a4034"), 0.04, Vector3.ZERO, true)
			clay.ball(Vector3(0.34, 0.22, 0.2), Vector3(0.46, 0.4, 0.42), Color("#6d4d3c"), 0.01, Vector3.ZERO, true)
			kit = clay.skin()
			kit.tube(Vector3(-0.2, 0.17, 0.4), 0.21, 0.21, 0.07, Color("#4a332a"), Vector3(1.0, 0, 0), 20)
			kit.tube(Vector3(-0.2, 0.19, 0.428), 0.185, 0.185, 0.05, Color("#e2c7a0"), Vector3(1.0, 0, 0), 20)
			for i in 9:
				var turn := i * 2.4
				kit.ball(Vector3(-0.2 + cos(turn) * 0.017 * i, 0.206 + sin(turn) * 0.009 * i, 0.45 - sin(turn) * 0.013 * i), Vector3(0.07, 0.012, 0.022), Color("#a37a58"), 6, Vector3(1.0, 0, turn))
			for i in 3:
				kit.ball(Vector3(-0.3 + 0.14 * i, 0.66 - 0.05 * absf(i - 1), 0.02), Vector3(0.2, 0.04, 0.1), LEAF, 8, Vector3(0, 0, 0.6 - i * 0.6))
		"tortang_talong":
			kit.tube(Vector3(0, 0.05, 0), 0.6, 0.74, 0.08, PLATE, Vector3.ZERO, 30)
			var clay := _clay()
			clay.lump_size = 0.1
			clay.lump_depth = 0.02
			clay.ball(Vector3(-0.08, 0.16, 0.03), Vector3(0.98, 0.17, 0.62), Color("#f0b83e"), 0.04, Vector3(0, 0.2, 0), true)
			clay.paint(Vector3(-0.2, 0.25, 0.1), Vector3(0.4, 0.12, 0.3), Color("#c97f2a"), 0.4, 0.2)
			clay.paint(Vector3(0.14, 0.25, -0.05), Vector3(0.36, 0.12, 0.24), Color("#d08a30"), 0.4, 0.2)
			_add(kit, clay.skin())
			clay = _clay()
			clay.limb(Vector3(0.26, 0.24, -0.06), Vector3(0.52, 0.32, -0.12), 0.075, 0.05, Color("#6b3a78"), 0.02)
			clay.limb(Vector3(0.52, 0.32, -0.12), Vector3(0.7, 0.42, -0.16), 0.05, 0.04, Color("#5da23f"), 0.02)
			_add(kit, clay.skin())
			for i in 6:
				kit.ball(Vector3(-0.36 + i * 0.11, 0.255, 0.14 * sin(i * 2.1)), Vector3(0.06, 0.025, 0.05), LEAF.lightened(0.1 * (i % 2)), 8)
			for i in 2:
				kit.tube(Vector3(0.36 + i * 0.12, 0.13, 0.34 - i * 0.1), 0.12, 0.12, 0.04, Color("#e8382a"), Vector3(0.2, 0, 0), 18)
		"arroz_caldo":
			_bowl(kit, Color("#3f7fae"), Color("#f2d98a"))
			for i in 34:
				var turn := i * 2.4
				var out := sqrt(i / 34.0) * 0.44
				kit.ball(Vector3(cos(turn) * out, 0.5, sin(turn) * out), Vector3(0.075, 0.035, 0.04), Color("#fbf0c8"), 7, Vector3(0, turn, 0))
			kit.ball(Vector3(-0.12, 0.52, 0.02), Vector3(0.34, 0.12, 0.26), Color("#fffaf0"), 18, Vector3(0, 0.4, 0))
			kit.ball(Vector3(-0.12, 0.56, 0.03), Vector3(0.17, 0.08, 0.16), Color("#ffab2e"), 14)
			for i in 12:
				var turn := i * 2.4 + 0.5
				kit.ring(Vector3(cos(turn) * (0.2 + 0.018 * i), 0.535, sin(turn) * (0.16 + 0.018 * i)), 0.028, 0.009, LEAF.lightened(0.12 * (i % 2)), Vector3.ZERO, 9)
			for i in 9:
				var turn := i * 1.9
				kit.ball(Vector3(0.24 + cos(turn) * 0.1, 0.535, -0.12 + sin(turn) * 0.09), Vector3(0.06, 0.035, 0.04), Color("#b8731f"), 7)
		"chili_sauce":
			kit.tube(Vector3(0, 0.34, 0), 0.23, 0.24, 0.64, Color("#d42a1c"), Vector3.ZERO, 24)
			kit.tube(Vector3(0, 0.76, 0), 0.24, 0.09, 0.22, Color("#e04430"), Vector3.ZERO, 24)
			kit.tube(Vector3(0, 0.95, 0), 0.085, 0.085, 0.2, Color("#e04430"), Vector3.ZERO, 18)
			kit.tube(Vector3(0, 1.08, 0), 0.115, 0.1, 0.13, Color("#4d8a35"), Vector3.ZERO, 18)
			kit.tube(Vector3(0, 0.36, 0), 0.248, 0.248, 0.36, Color("#fff3d8"), Vector3.ZERO, 24)
			for i in 7:
				kit.ball(Vector3(-0.1 + i * 0.033, 0.44 - i * 0.026 + 0.0035 * i * i, 0.245), Vector3(0.085 - i * 0.008, 0.075 - i * 0.008, 0.03), Color("#e2231c"), 10)
			kit.ball(Vector3(-0.13, 0.46, 0.245), Vector3(0.05, 0.07, 0.03), LEAF, 8)
			_shine(kit, Vector3(-0.13, 0.7, 0.16), Vector3(0.035, 0.13, 0.03), -0.4)
			for one: Array in [[0.4, 0.14, 0.2], [0.46, 0.1, 0.36]]:
				for i in 7:
					kit.ball(Vector3(one[0] - i * 0.05, one[1] + 0.01 * i, one[2] + 0.012 * i), Vector3.ONE * (0.12 - i * 0.012), Color("#ee3b22"), 10)
				kit.ball(Vector3(one[0] + 0.07, one[1] + 0.02, one[2]), Vector3(0.08, 0.1, 0.1), LEAF, 8)
		"strawberry_jam":
			kit.tube(Vector3(0, 0.34, 0), 0.36, 0.38, 0.58, Color("#c81e30"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.67, 0), 0.38, 0.31, 0.1, Color("#dc3a48"), Vector3.ZERO, 28)
			for i in 16:  # a cloth over the lid
				var turn := i * TAU / 16.0
				kit.ball(Vector3(cos(turn) * 0.35, 0.72, sin(turn) * 0.35), Vector3(0.17, 0.16, 0.17), Color("#fff3ea") if i % 2 else Color("#e8565e"), 9)
			kit.ball(Vector3(0, 0.8, 0), Vector3(0.7, 0.17, 0.7), Color("#fff3ea", MeshKit.PLAID), 22)
			kit.ring(Vector3(0, 0.755, 0), 0.355, 0.02, Color("#e0b04a"), Vector3.ZERO, 26)
			kit.tube(Vector3(0, 0.34, 0), 0.376, 0.384, 0.32, Color("#fff8ea"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.33, 0.375), 0.03, 0.09, 0.15, Color("#e6222c"), Vector3.ZERO, 14)
			kit.ball(Vector3(0, 0.405, 0.375), Vector3(0.19, 0.08, 0.1), Color("#e6222c"), 14)
			for i in 5:
				kit.ball(Vector3(-0.06 + 0.03 * i, 0.445, 0.4), Vector3(0.035, 0.07, 0.03), LEAF, 6, Vector3(0, 0, 0.7 - i * 0.35))
			_shine(kit, Vector3(-0.26, 0.55, 0.26), Vector3(0.05, 0.08, 0.04), 0.0)
		"salted_egg":
			kit.tube(Vector3(0, 0.05, 0), 0.6, 0.72, 0.08, PLATE, Vector3.ZERO, 30)
			for one: Array in [[-0.28, 0.32, -0.16, 0.3], [0.2, 0.32, -0.22, -0.3]]:
				kit.ball(Vector3(one[0], one[1], one[2]), Vector3(0.42, 0.54, 0.42), Color("#b8326e"), 24, Vector3(0, 0, one[3]))
				_shine(kit, Vector3(one[0] - 0.08, one[1] + 0.14, one[2] + 0.15), Vector3(0.07, 0.1, 0.04), 0.3)
			for x: float in [-0.12, 0.34]:  # cut in half
				kit.ball(Vector3(x, 0.17, 0.27), Vector3(0.42, 0.17, 0.34), Color("#b8326e"), 20)
				kit.tube(Vector3(x, 0.215, 0.27), 0.165, 0.18, 0.03, Color("#fffaf0"), Vector3(0.12, 0, 0), 24)
				kit.ball(Vector3(x, 0.235, 0.275), Vector3(0.2, 0.06, 0.2), Color("#ff9420"), 16)
				kit.ball(Vector3(x - 0.03, 0.262, 0.285), Vector3(0.07, 0.015, 0.05), Color("#ffc46a"), 8)
		"kesong_puti":
			# On a banana leaf.
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0, 0.05, side * 0.24), Vector3(1.3, 0.03, 0.46), Color("#4f9a3c"), Vector3(side * -0.13, 0, 0))
				for i in 9:
					kit.box(Vector3(-0.56 + i * 0.14, 0.078, side * 0.24), Vector3(0.018, 0.012, 0.44), Color("#7cbf55"), Vector3(side * -0.13, side * 0.12, 0))
			kit.box(Vector3(0, 0.05, 0), Vector3(1.34, 0.03, 0.035), Color("#a5d06c"))
			var clay := _clay()
			clay.lump_size = 0.13
			clay.lump_depth = 0.008
			clay.ball(Vector3(-0.12, 0.27, -0.06), Vector3(0.72, 0.44, 0.62), Color("#fffaf0"), 0.02, Vector3.ZERO, true)
			clay.ball(Vector3(-0.12, 0.2, -0.06), Vector3(0.76, 0.3, 0.66), Color("#fbf4e4"), 0.05, Vector3.ZERO, true)
			_add(kit, clay.skin())
			kit.box(Vector3(0.38, 0.16, 0.2), Vector3(0.36, 0.16, 0.24), Color("#fffaf0"), Vector3(0, 0.4, 0.05))
			kit.box(Vector3(0.36, 0.3, 0.18), Vector3(0.34, 0.12, 0.23), Color("#fbf4e4"), Vector3(0, 0.15, 0.1))
			for i in 3:
				kit.ball(Vector3(-0.2 + i * 0.09, 0.51, -0.04 + 0.03 * i), Vector3(0.17, 0.03, 0.08), LEAF, 8, Vector3(0, i * 1.1, 0.2))
		"melon_shake":
			_glass(kit, Color("#f0525a"), Color("#ffa9a6"))
			for i in 7:
				kit.ball(Vector3(-0.2 + i * 0.066, 0.3 + 0.09 * (i % 4), 0.29), Vector3(0.028, 0.045, 0.02), Color("#3a1c1c"), 7)
			var arc := PackedVector2Array()
			for i in 13:
				arc.append(Vector2(cos(PI * i / 12.0), sin(PI * i / 12.0)) * 0.25)
			for layer: Array in [[0.0, 1.16, Color("#2f7d38")], [0.01, 1.08, Color("#dff0b8")], [0.02, 0.98, Color("#ef3f46")]]:
				var piece := PackedVector2Array()
				for p in arc:
					piece.append((p * layer[1]).rotated(-0.5))
				kit.wall(Vector3(0.2, 0.86, 0.2 + layer[0]), piece, layer[2])
			for p: Vector2 in [Vector2(-0.1, 0.07), Vector2(0.02, 0.12), Vector2(0.12, 0.06)]:
				var turned := p.rotated(-0.5)
				kit.ball(Vector3(0.2 + turned.x, 0.86 + turned.y, 0.225), Vector3(0.025, 0.04, 0.015), Color("#2c1a16"), 7)
		"medicine":
			kit.tube(Vector3(0, 0.34, 0), 0.32, 0.33, 0.62, Color("#a8582c"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.71, 0), 0.33, 0.17, 0.13, Color("#b8683a"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.82, 0), 0.16, 0.16, 0.12, Color("#a8582c"), Vector3.ZERO, 22)
			kit.tube(Vector3(0, 0.94, 0), 0.23, 0.22, 0.17, Color("#fbf8f0"), Vector3.ZERO, 24)
			for i in 20:
				var turn := TAU * i / 20.0
				kit.box(Vector3(cos(turn) * 0.228, 0.94, sin(turn) * 0.228), Vector3(0.02, 0.15, 0.02), Color("#d9dfe0"), Vector3(0, -turn, 0))
			kit.tube(Vector3(0, 0.34, 0), 0.337, 0.34, 0.42, Color("#fffaf0"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.14, 0), 0.342, 0.342, 0.05, Color("#2f9e93"), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.54, 0), 0.341, 0.341, 0.05, Color("#2f9e93"), Vector3.ZERO, 28)
			kit.ball(Vector3(0, 0.29, 0.335), Vector3(0.18, 0.14, 0.05), Color("#7a4d32"), 14)
			for toe: Array in [[-0.115, 0.37], [-0.042, 0.425], [0.042, 0.425], [0.115, 0.37]]:
				kit.ball(Vector3(toe[0], toe[1], 0.33), Vector3(0.062, 0.082, 0.05), Color("#7a4d32"), 10)
			_shine(kit, Vector3(-0.2, 0.7, 0.2), Vector3(0.05, 0.09, 0.04), -0.5)
			# A spoon with a drop of syrup.
			kit.ball(Vector3(0.42, 0.06, 0.34), Vector3(0.24, 0.07, 0.18), Color("#cfd6da"), 16)
			kit.ball(Vector3(0.42, 0.085, 0.34), Vector3(0.18, 0.05, 0.13), Color("#e2574c"), 14)
			kit.box(Vector3(0.62, 0.09, 0.26), Vector3(0.3, 0.03, 0.05), Color("#cfd6da"), Vector3(0, 0.35, 0.15))
		"outside":
			# An open front door with a green field behind it.
			kit.box(Vector3(0, 0.62, -0.06), Vector3(0.92, 1.24, 0.08), Color("#a9dcf0"))
			kit.box(Vector3(0, 0.22, -0.01), Vector3(0.9, 0.44, 0.06), Color("#6fb84a"))
			kit.ball(Vector3(0.2, 0.95, 0.0), Vector3(0.2, 0.2, 0.04), Color("#ffd23c"), 18)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.5, 0.64, 0), Vector3(0.12, 1.32, 0.18), Color("#6d4526", MeshKit.WOODEN))
			kit.box(Vector3(0, 1.31, 0), Vector3(1.2, 0.13, 0.22), Color("#6d4526", MeshKit.WOODEN))
			kit.box(Vector3(0, 0.0, 0.1), Vector3(1.2, 0.1, 0.5), Color("#c2b9a8", MeshKit.STONY))
			kit.box(Vector3(-0.3, 0.64, 0.33), Vector3(0.09, 1.16, 0.72), Color("#c4483a", MeshKit.WOODEN), Vector3(0, 0.55, 0))
			kit.ball(Vector3(-0.05, 0.62, 0.55), Vector3.ONE * 0.12, Color("#f0c14b"), 12)
		"fertilizer":
			# A full sack with a green leaf on it, open at the top.
			var sack := Color("#d9bd8b", MeshKit.CLOTH)
			kit.ball(Vector3(0, 0.4, 0), Vector3(0.9, 0.86, 0.66), sack, 24)
			kit.box(Vector3(0, 0.22, 0), Vector3(0.74, 0.4, 0.5), sack)
			kit.ball(Vector3(0, 0.78, 0), Vector3(0.68, 0.24, 0.52), Color("#6d4a2f", MeshKit.SCUFFED), 20)
			for i in 12:
				var turn := TAU * i / 12.0
				kit.ball(Vector3(cos(turn) * 0.33, 0.8, sin(turn) * 0.25), Vector3(0.2, 0.15, 0.17), sack.lightened(0.1 * (i % 2)), 12)
			for i in 14:
				kit.ball(Vector3(cos(i * 2.4) * 0.05 * sqrt(i) * 1.2, 0.9 - 0.006 * i, sin(i * 2.4) * 0.05 * sqrt(i)), Vector3.ONE * 0.075, [Color("#f4f1e4"), Color("#8fd0ea"), Color("#f0c14b")][i % 3], 9)
			kit.ball(Vector3(0, 0.4, 0.31), Vector3(0.44, 0.44, 0.07), Color("#fffaf0"), 22)
			for side: float in [-1.0, 1.0]:
				kit.leaf(Vector3(0, 0.36, 0.36), Vector3(side * 0.16, 0.13, 0.01), 0.13, Color("#4f9a3c"))
			kit.pipe(Vector3(0, 0.26, 0.355), Vector3(0, 0.4, 0.36), 0.014, Color("#4f9a3c"))
		"pest_spray":
			# A green bottle with a spray head, and a leaf and a crossed-out bug on its label.
			var glass := Color("#5fb35a")
			kit.tube(Vector3(0, 0.38, 0), 0.3, 0.3, 0.62, glass, Vector3.ZERO, 28)
			kit.ball(Vector3(0, 0.69, 0), Vector3(0.6, 0.36, 0.6), glass, 24)
			kit.tube(Vector3(0, 0.07, 0), 0.31, 0.31, 0.08, glass.darkened(0.2), Vector3.ZERO, 28)
			kit.tube(Vector3(0, 0.9, 0), 0.12, 0.12, 0.16, Color("#fffaf0"), Vector3.ZERO, 20)
			kit.box(Vector3(0, 1.06, 0.06), Vector3(0.2, 0.18, 0.42), Color("#e2574c"))
			kit.tube(Vector3(0, 1.08, 0.31), 0.06, 0.05, 0.1, Color("#fffaf0"), Vector3(PI / 2.0, 0, 0), 14)
			kit.box(Vector3(0, 0.92, 0.22), Vector3(0.08, 0.2, 0.05), Color("#c4402c"), Vector3(-0.35, 0, 0))
			for i in 9:
				kit.ball(Vector3(sin(i * 2.4) * 0.05 * (1 + i / 3), 1.1 + cos(i * 2.4) * 0.045 * (1 + i / 3), 0.44 + i / 3 * 0.1), Vector3.ONE * 0.05, Color("#bfe6f5"), 8)
			kit.ball(Vector3(0, 0.4, 0.27), Vector3(0.42, 0.42, 0.1), Color("#fffaf0"), 22)
			for side: float in [-1.0, 1.0]:
				kit.leaf(Vector3(0, 0.32, 0.335), Vector3(side * 0.15, 0.16, 0.0), 0.12, Color("#3f8a34"))
			kit.pipe(Vector3(0, 0.24, 0.33), Vector3(0, 0.38, 0.335), 0.014, Color("#3f8a34"))
		"crate":
			# Full of vegetables, seen a little from the side.
			var goods := MeshKit.new()
			load("res://scripts/cargo.gd").empty_crate(goods)
			for spot: Array in [[-0.14, 0.09, "#e2382c"], [0.03, 0.12, "#f2a23a"], [0.16, 0.06, "#e2382c"], [-0.05, -0.05, "#8cc33e"], [0.12, -0.09, "#7a4aa8"], [-0.17, -0.09, "#f4cf3e"]]:
				goods.ball(Vector3(spot[0], 0.46, spot[1]), Vector3.ONE * 0.2, Color(spot[2] as String), 18)
				goods.leaf(Vector3(spot[0], 0.55, spot[1]), Vector3(0.05, 0.05, 0.02), 0.05, Color("#4f9a3c"))
			return goods.build()
		"basket":
			var cane := Color("#c98f4a", MeshKit.PLAID)
			kit.tube(Vector3(0, 0.26, 0), 0.4, 0.54, 0.5, cane, Vector3.ZERO, 32)
			for y: float in [0.03, 0.27, 0.51]:
				kit.ring(Vector3(0, y, 0), 0.4 + (y - 0.01) * 0.28, 0.035, Color("#a8703c"), Vector3.ZERO, 32)
			for i in 14:
				var from := PI * i / 14.0
				var to := PI * (i + 1) / 14.0
				kit.pipe(Vector3(cos(from) * 0.52, 0.5 + sin(from) * 0.55, 0), Vector3(cos(to) * 0.52, 0.5 + sin(to) * 0.55, 0), 0.036, Color("#a8703c"))
			for fruit: Array in [[-0.24, 0.14, "#e2382c"], [0.08, 0.24, "#e2382c"], [0.3, 0.0, "#f2a23a"], [-0.05, -0.12, "#f4cf3e"], [-0.32, -0.1, "#8cc33e"], [0.2, -0.2, "#7a4aa8"]]:
				kit.ball(Vector3(fruit[0], 0.58, fruit[1]), Vector3.ONE * 0.27, Color(fruit[2] as String), 16)
			for i in 3:
				kit.leaf(Vector3(0.08, 0.7, 0.24), Vector3(cos(i * 2.1) * 0.1, 0.06, sin(i * 2.1) * 0.1), 0.06, Color("#4f9a3c"))
				kit.leaf(Vector3(-0.24, 0.7, 0.14), Vector3(cos(i * 2.1) * 0.1, 0.06, sin(i * 2.1) * 0.1), 0.06, Color("#4f9a3c"))
		"watering_can":
			return load("res://scripts/watering.gd").can()
		"star":
			for i in 5:
				var turn := TAU * i / 5.0
				var out := Vector3(-sin(turn), cos(turn), 0)
				kit.prism(Vector3(0, 0.6, 0) + out * 0.36, Vector3(0.46, 0.44, 0.24), Color("#ffc531"), Vector3(0, 0, turn))
				kit.prism(Vector3(0, 0.6, 0.06) + out * 0.33, Vector3(0.3, 0.34, 0.2), Color("#ffdc6a"), Vector3(0, 0, turn))
			kit.ball(Vector3(0, 0.6, 0), Vector3(0.62, 0.62, 0.4), Color("#ffd04a"), 22)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.09, 0.64, 0.19), Vector3(0.055, 0.085, 0.04), Color("#3a2412"), 10)
			kit.ball(Vector3(0, 0.54, 0.2), Vector3(0.11, 0.04, 0.03), Color("#b5651d"), 9)
		"wood", "mushroom", "wildflower", "berries":
			return load("res://scripts/forest_models.gd").mesh(part)
		"mushroom_soup":
			_bowl(kit, Color("#8a5a3c"), Color("#f0dcb4"))
			for i in 7:
				var turn := i * 2.4
				var at := Vector3(cos(turn) * 0.13 * sqrt(i), 0.53, sin(turn) * 0.13 * sqrt(i))
				kit.ball(at + Vector3(0, 0.02, 0), Vector3(0.23, 0.09, 0.16), Color("#c98a50"), 14, Vector3(0, turn, 0))
				kit.ball(at + Vector3(0, 0.045, 0), Vector3(0.17, 0.06, 0.1), Color("#f6ead2"), 12, Vector3(0, turn, 0))
			for i in 14:
				kit.ball(Vector3(cos(i * 2.4) * 0.12 * sqrt(i), 0.525, sin(i * 2.4 + 1.0) * 0.12 * sqrt(i)), Vector3(0.045, 0.02, 0.03), LEAF.lightened(0.1 * (i % 2)), 6)
			kit.ring(Vector3(0.12, 0.51, 0.2), 0.12, 0.012, Color("#fffaf0"), Vector3.ZERO, 18)
		"berry_pie":
			kit.tube(Vector3(0, 0.05, 0), 0.66, 0.76, 0.08, PLATE, Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.2, 0), 0.5, 0.6, 0.24, Color("#c98432"), Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.315, 0), 0.55, 0.55, 0.04, Color("#4a2f7a"), Vector3.ZERO, 32)
			for i in 40:
				var turn := i * 2.4
				kit.ball(Vector3(cos(turn) * 0.08 * sqrt(i), 0.34, sin(turn) * 0.08 * sqrt(i)), Vector3.ONE * 0.12, Color("#3f4fb0") if i % 3 else Color("#7a4bc0"), 10)
			for i in 4:
				var off := -0.33 + i * 0.22
				var long := 2.0 * sqrt(0.3 - off * off)
				kit.box(Vector3(off, 0.4, 0), Vector3(0.09, 0.035, long), Color("#eebf6c"))
				kit.box(Vector3(0, 0.42, off), Vector3(long, 0.035, 0.09), Color("#f2c878"))
			for i in 22:
				var turn := TAU * i / 22.0
				kit.ball(Vector3(cos(turn) * 0.57, 0.36, sin(turn) * 0.57), Vector3(0.18, 0.13, 0.16), Color("#e0a552").lightened(0.08 * (i % 2)), 10, Vector3(0, -turn, 0))
		"flower_crown":
			for i in 40:
				var turn := TAU * i / 40.0
				var at := Vector3(cos(turn) * 0.52, 0.3 + 0.03 * sin(turn * 4.0), sin(turn) * 0.52)
				for k in 2:
					kit.leaf(at, Vector3(cos(turn + k * 2.0) * 0.15, 0.09 - 0.1 * k, sin(turn + k * 2.0) * 0.15), 0.1, LEAF.lightened(0.09 * ((i + k) % 3)))
			kit.ring(Vector3(0, 0.3, 0), 0.52, 0.03, Color("#6f8f3c"), Vector3.ZERO, 36)
			for i in 13:
				var turn := TAU * i / 13.0
				var at := Vector3(cos(turn) * 0.54, 0.38, sin(turn) * 0.54)
				var tint: Color = [Color("#8f6be0"), Color("#ffd23c"), Color("#f07fb4"), Color("#fff3f7")][i % 4]
				for petal in 6:
					var angle := TAU * petal / 6.0
					kit.ball(at + Vector3(cos(angle) * 0.08, 0, sin(angle) * 0.08), Vector3(0.11, 0.045, 0.075), tint, 9, Vector3(0, -angle, 0))
				kit.ball(at + Vector3(0, 0.02, 0), Vector3.ONE * 0.08, Color("#b5651d") if i % 4 == 1 else Color("#ffc83c"), 10)
		"wooden_llama":
			var pale := Color("#e2b172", MeshKit.WOODEN)
			kit.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.08, 0.42), Color("#c4483a"))
			for x: float in [-0.36, 0.36]:
				for z: float in [-0.2, 0.2]:
					kit.tube(Vector3(x, 0.06, z), 0.13, 0.13, 0.07, Color("#f0c14b"), Vector3(PI / 2.0, 0, 0), 22)
					kit.tube(Vector3(x, 0.06, z * 1.14), 0.045, 0.045, 0.07, Color("#c4483a"), Vector3(PI / 2.0, 0, 0), 14)
			for x: float in [-0.24, 0.24]:
				for z: float in [-0.09, 0.09]:
					kit.tube(Vector3(x, 0.25, z), 0.06, 0.07, 0.36, pale.darkened(0.08), Vector3.ZERO, 14)
			kit.capsule(Vector3(0, 0.53, 0), 0.2, 0.86, pale, Vector3(0, 0, PI / 2.0), 22)
			kit.box(Vector3(-0.02, 0.62, 0), Vector3(0.34, 0.26, 0.42), Color("#3f8fd2"))
			kit.box(Vector3(-0.02, 0.62, 0), Vector3(0.08, 0.27, 0.43), Color("#f0c14b"))
			kit.capsule(Vector3(0.33, 0.83, 0), 0.105, 0.62, pale, Vector3(0, 0, -0.12), 18)
			kit.ball(Vector3(0.43, 1.12, 0), Vector3(0.34, 0.24, 0.22), pale.lightened(0.08), 18)
			kit.ball(Vector3(-0.45, 0.68, 0), Vector3(0.17, 0.2, 0.15), pale.lightened(0.05), 12)
			for z: float in [-0.065, 0.065]:
				kit.capsule(Vector3(0.33, 1.28, z), 0.035, 0.2, pale.darkened(0.05), Vector3.ZERO, 10)
			kit.ball(Vector3(0.45, 1.16, 0.1), Vector3(0.045, 0.055, 0.03), Color("#241712"), 8)
			kit.ring(Vector3(0.35, 0.9, 0), 0.11, 0.022, Color("#c4483a"), Vector3(0, 0, -0.12), 18)
		"forest":
			for tree: Array in [[-0.36, 0.0, 1.0, "#2f7a3c"], [0.38, -0.05, 0.88, "#3f8f42"], [0.03, 0.3, 0.72, "#6aa83c"]]:
				var at := Vector3(tree[0], 0, tree[1])
				var big: float = tree[2]
				kit.tube(at + Vector3(0, 0.12, 0) * big, 0.08 * big, 0.07 * big, 0.26 * big, Color("#7a4d2c"), Vector3.ZERO, 12)
				for i in 4:
					var wide := (0.4 - i * 0.085) * big
					kit.tube(at + Vector3(0, 0.36 + i * 0.23, 0) * big, wide, wide * 0.22, 0.32 * big, Color(tree[3]).lightened(0.07 * i), Vector3.ZERO, 20)
			for spot: Vector3 in [Vector3(-0.2, 0, 0.42), Vector3(0.4, 0, 0.4)]:
				kit.tube(spot + Vector3(0, 0.06, 0), 0.035, 0.03, 0.12, Color("#fbf1dc"), Vector3.ZERO, 8)
				kit.ball(spot + Vector3(0, 0.13, 0), Vector3(0.18, 0.12, 0.18), Color("#d9402f"), 12)
		"barangay":
			FestivalModels.add(kit, "kubo")
			kit.box(Vector3(0, -0.02, 0.22), Vector3(1.26, 0.06, 1.5), Color("#6fae3a"))
			for i in 3:
				kit.box(Vector3(0, 0.03, 0.54 + i * 0.16), Vector3(1.12, 0.06, 0.13), Color("#7b4b2a"))
				for k in 6:
					var at := Vector3(-0.46 + k * 0.184, 0.1, 0.54 + i * 0.16)
					for side: float in [-1.0, 1.0]:
						kit.leaf(at, Vector3(side * 0.08, 0.09, 0.02), 0.08, LEAF.lightened(0.1))
					kit.ball(at + Vector3(0, 0.07, 0.03), Vector3.ONE * 0.11, [Color("#e2402f"), Color("#f2c53a"), Color("#f28322")][i], 12)
		"work":
			# A spade and a hoe, crossed, with a sprout between them.
			for side: float in [-1.0, 1.0]:
				kit.pipe(Vector3(side * 0.46, 0.0, 0.04 * side), Vector3(side * -0.3, 0.86, 0.04 * side), 0.062, Color("#c08a50", MeshKit.WOODEN))
				kit.capsule(Vector3(side * 0.48, -0.02, 0.04 * side), 0.05, 0.28, Color("#c4402c"), Vector3(0, 0, side * -0.85), 12)
			kit.ball(Vector3(-0.42, 0.98, 0.04), Vector3(0.4, 0.56, 0.1), Color("#8fa0ac"), 22, Vector3(0, 0, 0.72))
			kit.ball(Vector3(-0.41, 0.98, 0.08), Vector3(0.26, 0.42, 0.08), Color("#d3dde4"), 18, Vector3(0, 0, 0.72))
			kit.box(Vector3(0.42, 0.9, -0.03), Vector3(0.52, 0.24, 0.07), Color("#8fa0ac"), Vector3(0, 0, -0.75))
			kit.box(Vector3(0.36, 0.83, 0.0), Vector3(0.5, 0.06, 0.07), Color("#e6eef3"), Vector3(0, 0, -0.75))
			kit.ball(Vector3(0, 0.02, 0.2), Vector3(0.5, 0.22, 0.34), Color("#7b4b2a"), 18)
			kit.pipe(Vector3(0, 0.08, 0.22), Vector3(0, 0.3, 0.24), 0.03, LEAF)
			for side: float in [-1.0, 1.0]:
				kit.leaf(Vector3(0, 0.27, 0.24), Vector3(side * 0.27, 0.16, 0.04), 0.2, LEAF.lightened(0.16))
		"camera":
			kit.box(Vector3(0, 0.42, 0), Vector3(1.0, 0.62, 0.36), Color("#e2574c", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.67, 0), Vector3(1.02, 0.16, 0.38), Color("#fff3da"))
			kit.box(Vector3(0, 0.12, 0), Vector3(1.02, 0.07, 0.38), Color("#fff3da"))
			kit.box(Vector3(0.0, 0.81, 0), Vector3(0.34, 0.16, 0.3), Color("#e2574c"))
			kit.box(Vector3(0, 0.82, 0.155), Vector3(0.2, 0.09, 0.03), Color("#bfe6f5"))
			kit.tube(Vector3(-0.35, 0.79, 0), 0.085, 0.085, 0.09, Color("#ffc531"), Vector3.ZERO, 20)
			kit.box(Vector3(0.36, 0.67, 0.19), Vector3(0.14, 0.08, 0.03), Color("#fff8d8"))
			for ring: Array in [[0.27, 0.12, "#33241a", 0.22], [0.23, 0.12, "#e9e2d2", 0.29], [0.195, 0.1, "#33241a", 0.34], [0.15, 0.08, "#2f6f9c", 0.37]]:
				kit.tube(Vector3(0, 0.38, ring[3]), ring[0], ring[0], ring[1], Color(ring[2]), Vector3(PI / 2.0, 0, 0), 32)
			kit.ball(Vector3(0, 0.38, 0.41), Vector3(0.28, 0.28, 0.08), Color("#4d9fd0"), 20)
			kit.ball(Vector3(-0.06, 0.44, 0.445), Vector3(0.09, 0.07, 0.03), Color("#e9f8ff"), 12)
		"cooking_pot":
			kit.tube(Vector3(0, 0.3, 0), 0.42, 0.5, 0.52, Color("#d9574a"), Vector3.ZERO, 32)
			kit.ring(Vector3(0, 0.56, 0), 0.5, 0.035, Color("#f4e6d0"), Vector3.ZERO, 32)
			kit.ball(Vector3(0, 0.58, 0), Vector3(0.98, 0.26, 0.98), Color("#e8796a"), 28)
			kit.ball(Vector3(0, 0.76, 0), Vector3(0.18, 0.15, 0.18), Color("#33241a"), 14)
			for side: float in [-1.0, 1.0]:
				kit.ring(Vector3(side * 0.53, 0.42, 0), 0.1, 0.035, Color("#33241a"), Vector3(PI / 2.0, 0, 0), 16)
			for i in 5:
				var turn := 0.5 + i * 0.53
				kit.ball(Vector3(cos(turn) * 0.46, 0.27, sin(turn) * 0.46), Vector3(0.1, 0.1, 0.08), Color("#ffe9b8"), 10)
			_shine(kit, Vector3(-0.27, 0.42, 0.4), Vector3(0.05, 0.16, 0.05), 0.1)
		"lumpia":
			kit.tube(Vector3(0, 0.05, 0), 0.66, 0.76, 0.08, PLATE, Vector3.ZERO, 32)
			for roll: Array in [[-0.3, 0.19, 0.0], [-0.02, 0.19, 0.06], [0.26, 0.19, -0.05], [-0.16, 0.4, 0.05], [0.12, 0.4, -0.04]]:
				var at := Vector3(roll[0], roll[1], -0.08)
				kit.capsule(at, 0.125, 0.92, Color("#d9943a"), Vector3(PI / 2.0, roll[2], 0), 16)
				for i in 6:
					kit.ball(at + Vector3(0.06 * sin(i * 2.6), 0.1, -0.34 + i * 0.13), Vector3(0.1, 0.05, 0.08), Color("#f0b95c") if i % 2 else Color("#b8701f"), 9)
				kit.ball(at + Vector3(0, 0, 0.44), Vector3(0.17, 0.17, 0.08), Color("#f4d9a0"), 12)
				kit.ball(at + Vector3(0.03, 0.03, 0.475), Vector3(0.07, 0.07, 0.03), Color("#f08a2c"), 8)
				kit.ball(at + Vector3(-0.035, -0.02, 0.475), Vector3(0.07, 0.06, 0.03), Color("#7cc456"), 8)
			kit.tube(Vector3(0.52, 0.15, 0.3), 0.13, 0.19, 0.16, Color("#fffaf0"), Vector3.ZERO, 22)
			kit.tube(Vector3(0.52, 0.225, 0.3), 0.165, 0.165, 0.02, Color("#d8401f"), Vector3.ZERO, 22)
		"bibingka":
			for i in 9:
				var turn := TAU * i / 9.0
				kit.leaf(Vector3(cos(turn) * 0.1, 0.05, sin(turn) * 0.1), Vector3(cos(turn) * 0.72, 0.09, sin(turn) * 0.72), 0.5, Color("#4f9a3c").lightened(0.1 * (i % 2)))
			kit.tube(Vector3(0, 0.17, 0), 0.52, 0.56, 0.2, Color("#d99a3c"), Vector3.ZERO, 32)
			kit.ball(Vector3(0, 0.26, 0), Vector3(1.1, 0.2, 1.1), Color("#f6cf6a"), 28)
			for i in 12:
				var turn := i * 2.4
				kit.ball(Vector3(cos(turn) * 0.13 * sqrt(i), 0.335 - 0.005 * i, sin(turn) * 0.13 * sqrt(i)), Vector3(0.15, 0.03, 0.12), Color("#b8651c"), 10)
			for i in 4:
				var turn := 0.6 + i * TAU / 4.0
				kit.tube(Vector3(cos(turn) * 0.26, 0.36, sin(turn) * 0.26), 0.1, 0.1, 0.04, Color("#fff7e0"), Vector3(0.1, 0, 0.1), 16)
				kit.ball(Vector3(cos(turn) * 0.26, 0.385, sin(turn) * 0.26), Vector3(0.11, 0.05, 0.11), Color("#ff9f2e"), 12)
			for i in 26:
				var turn := i * 2.4 + 1.0
				kit.box(Vector3(cos(turn) * 0.08 * sqrt(i), 0.37, sin(turn) * 0.08 * sqrt(i)), Vector3(0.075, 0.016, 0.016), Color("#fffdf6"), Vector3(0, turn * 1.7, 0.15))
		"paella":
			kit.tube(Vector3(0, 0.12, 0), 0.6, 0.72, 0.18, Color("#33363c"), Vector3.ZERO, 32)
			kit.ring(Vector3(0, 0.21, 0), 0.72, 0.03, Color("#6b7078"), Vector3.ZERO, 32)
			for side: float in [-1.0, 1.0]:
				kit.ring(Vector3(side * 0.8, 0.2, 0), 0.12, 0.03, Color("#d9a441"), Vector3.ZERO, 16)
			kit.ball(Vector3(0, 0.2, 0), Vector3(1.36, 0.16, 1.36), Color("#f2b83a"), 28)
			for i in 70:
				var turn := i * 2.4
				var out := sqrt(i / 70.0) * 0.6
				kit.ball(Vector3(cos(turn) * out, 0.285 - out * out * 0.1, sin(turn) * out), Vector3(0.09, 0.035, 0.045), [Color("#ffd15c"), Color("#f0a92e"), Color("#ffe08a")][i % 3], 7, Vector3(0, turn, 0))
			for i in 5:
				var turn := 0.3 + TAU * i / 5.0
				var middle := Vector3(cos(turn) * 0.36, 0.34, sin(turn) * 0.36)
				for bend in 6:
					var arc := turn + 0.6 + bend * 0.5
					kit.ball(middle + Vector3(cos(arc) * 0.12, 0.02, sin(arc) * 0.12), Vector3.ONE * (0.135 - bend * 0.012), Color("#ff7f50") if bend % 2 else Color("#ffa27a"), 10)
			for i in 9:
				var turn := i * 2.1
				kit.ball(Vector3(cos(turn) * (0.1 + 0.05 * i), 0.31, sin(turn) * (0.1 + 0.05 * i)), Vector3.ONE * 0.075, Color("#6fb544"), 9)
			for i in 3:
				kit.capsule(Vector3([0.05, -0.1, 0.1][i], 0.34, [0.0, 0.08, 0.12][i]), 0.028, 0.24, Color("#d8301f"), Vector3(PI / 2.0, i * 1.1, 0), 9)
		"fruit_cake":
			kit.tube(Vector3(0, 0.05, 0), 0.68, 0.78, 0.08, PLATE, Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.22, 0), 0.56, 0.56, 0.24, Color("#f6d48a"), Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.36, 0), 0.575, 0.575, 0.08, Color("#e8455a"), Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.5, 0), 0.56, 0.56, 0.22, Color("#f6d48a"), Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.65, 0), 0.59, 0.58, 0.12, Color("#fff7f0"), Vector3.ZERO, 32)
			for i in 14:
				var turn := TAU * i / 14.0
				kit.ball(Vector3(cos(turn) * 0.56, 0.58 - 0.05 * (i % 3), sin(turn) * 0.56), Vector3(0.17, 0.26, 0.12), Color("#fff7f0"), 12, Vector3(0, -turn + PI / 2.0, 0))
			for i in 9:
				var turn := TAU * i / 8.0
				var at := Vector3(cos(turn) * 0.4, 0.8, sin(turn) * 0.4) if i < 8 else Vector3(0, 0.82, 0)
				kit.ball(at - Vector3(0, 0.07, 0), Vector3(0.25, 0.1, 0.25), Color("#fffdfa"), 14)
				kit.tube(at + Vector3(0, 0.03, 0), 0.1, 0.03, 0.2, Color("#e6222c"), Vector3.ZERO, 14)
				kit.ball(at - Vector3(0, 0.05, 0), Vector3(0.2, 0.13, 0.2), Color("#e6222c"), 14)
				for seed in 6:
					kit.ball(at + Vector3(cos(seed * 1.05) * 0.082, 0.01 + 0.035 * (seed % 2), sin(seed * 1.05) * 0.082), Vector3.ONE * 0.022, Color("#ffd98a"), 5)
		"truffle_pasta":
			_bowl(kit, Color("#f4efe4"), Color("#f0d48a"))
			for loop in 26:
				var turn := loop * 2.4
				var out := sqrt(loop / 26.0) * 0.36
				kit.ring(Vector3(cos(turn) * out, 0.56 + 0.14 * (1.0 - out / 0.36), sin(turn) * out), 0.13, 0.024, Color("#f7dc8c").darkened(0.07 * (loop % 3)), Vector3(0.35 * sin(loop), 0, 0.35 * cos(loop * 1.7)), 16)
			for i in 6:
				var turn := i * 1.05 + 0.3
				var at := Vector3(cos(turn) * 0.23, 0.735, sin(turn) * 0.23)
				kit.tube(at, 0.105, 0.105, 0.028, Color("#4a3224"), Vector3(0.25 * sin(turn), 0, 0.3), 16)
				kit.tube(at + Vector3(0, 0.01, 0), 0.085, 0.085, 0.026, Color("#a8825c"), Vector3(0.25 * sin(turn), 0, 0.3), 16)
			for i in 4:
				kit.ball(Vector3(cos(i * 1.6 + 0.8) * 0.37, 0.62, sin(i * 1.6 + 0.8) * 0.37), Vector3.ONE * 0.17, Color("#e2412c"), 14)
			for i in 4:
				kit.leaf(Vector3(0, 0.78, 0), Vector3(cos(i * 1.6) * 0.17, 0.07, sin(i * 1.6) * 0.17), 0.12, LEAF)
		"blanket":
			# Folded in soft layers, plaid on top, with a fringe hanging in front.
			for fold in 4:
				var y := 0.11 + fold * 0.17
				var dye := Color("#c4483a", MeshKit.CLOTH) if fold % 2 else Color("#e9dcc0", MeshKit.CLOTH)
				kit.box(Vector3(0, y, -0.04), Vector3(1.26 - fold * 0.02, 0.15, 0.84), dye)
				kit.capsule(Vector3(0, y, 0.38), 0.085, 1.3 - fold * 0.02, dye, Vector3(0, 0, PI / 2.0), 16)
			kit.box(Vector3(0, 0.71, -0.02), Vector3(1.24, 0.08, 0.88), Color("#c4483a", MeshKit.PLAID))
			for x: float in [-0.42, 0.0, 0.42]:
				kit.box(Vector3(x, 0.753, -0.02), Vector3(0.1, 0.012, 0.88), Color("#fff0d8", MeshKit.CLOTH))
			for z: float in [-0.28, 0.2]:
				kit.box(Vector3(0, 0.757, z), Vector3(1.24, 0.012, 0.08), Color("#f0b63a", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.6, 0.47), Vector3(1.24, 0.26, 0.05), Color("#c4483a", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.55, 0.5), Vector3(1.24, 0.05, 0.02), Color("#f0b63a", MeshKit.CLOTH))
			for i in 21:
				kit.capsule(Vector3(-0.6 + i * 0.06, 0.42, 0.48), 0.018, 0.15, Color("#fff0d8"), Vector3.ZERO, 7)
		"onion":
			var clay := _clay()
			for one: Array in [[Vector3(-0.17, 0.36, 0.0), 1.0, Color("#a02f5b"), 0.12], [Vector3(0.34, 0.25, 0.26), 0.68, Color("#b23f6b"), -0.3]]:
				var size: float = one[1]
				var lean := Basis(Vector3.BACK, one[3])
				clay.ball(one[0], Vector3(0.78, 0.68, 0.78) * size, one[2], 0.02)
				for i in 10:  # the skin runs from top to root in stripes
					var turn := TAU * i / 10.0
					clay.paint(one[0] + lean * Vector3(cos(turn) * 0.36, 0, sin(turn) * 0.36) * size, Vector3(0.07, 0.9, 0.07) * size, (one[2] as Color).lightened(0.18), 0.6)
				clay.limb(one[0] + lean * Vector3(0, 0.26, 0) * size, one[0] + lean * Vector3(0, 0.46, 0) * size, 0.14 * size, 0.06 * size, Color("#d8b98e"), 0.08)
				for i in 5:
					var turn := i * 1.257
					clay.limb(one[0] + lean * Vector3(0, 0.44, 0) * size, one[0] + lean * Vector3(cos(turn) * 0.12, 0.68 + 0.06 * (i % 2), sin(turn) * 0.12) * size, 0.045 * size, 0.014 * size, Color("#e6cda2").darkened(0.08 * (i % 2)), 0.02)
			kit = clay.skin()
			for i in 14:
				var turn := i * 2.4
				kit.pipe(Vector3(-0.17, 0.04, 0.02), Vector3(-0.17 + cos(turn) * 0.13, -0.03, 0.02 + sin(turn) * 0.13), 0.008, Color("#e9dcc0"))
			_shine(kit, Vector3(-0.36, 0.48, 0.32), Vector3(0.08, 0.2, 0.03), -0.45)
			_shine(kit, Vector3(0.23, 0.34, 0.49), Vector3(0.05, 0.13, 0.03), -0.45)
		"potato":
			var clay := _clay()
			for one: Array in [[Vector3(-0.2, 0.3, -0.12), Vector3(0.82, 0.58, 0.6), 0.25, Color("#d2a263")], [Vector3(0.36, 0.24, 0.02), Vector3(0.62, 0.46, 0.5), -0.3, Color("#c4914f")], [Vector3(0.0, 0.2, 0.38), Vector3(0.56, 0.4, 0.42), 0.1, Color("#dcb175")]]:
				clay.ball(one[0], one[1], one[3], 0.01, Vector3(0, 0, one[2]))
				clay.ball(one[0] + Vector3(0.13, 0.04, 0.02) * one[1], one[1] * 0.86, one[3], 0.06, Vector3(0, 0, one[2]))
				for i in 6:  # eyes
					var turn := i * 2.4
					clay.paint(one[0] + Vector3(cos(turn) * 0.36, 0.3 * sin(i * 1.7), 0.38) * one[1], Vector3(0.075, 0.04, 0.2), (one[3] as Color).darkened(0.34), 0.35, 0.0, Vector3(0, 0, turn * 0.2))
			kit = clay.skin()
			_shine(kit, Vector3(-0.32, 0.49, 0.13), Vector3(0.2, 0.05, 0.03), 0.25)
			for i in 5:
				kit.leaf(Vector3(0.02, 0.56, -0.2), Vector3(cos(i * 1.257) * 0.24, 0.17, sin(i * 1.257) * 0.2), 0.19, LEAF.lightened(0.12 * (i % 2)))
		"wheat":
			# A sheaf with a blue ribbon. The ears stand up and carry long hairs.
			for i in 24:
				var turn := i * 2.4
				var out := Vector3(cos(turn), 0, sin(turn)) * sqrt(i / 24.0)
				kit.leaf(out * 0.05 + Vector3(0, 0.34, 0), out * 0.2 + Vector3(0, -0.36, 0), 0.05, Color("#d2a53f").darkened(0.1 * (i % 3)))
			for i in 13:
				var turn := i * 2.4
				var out := Vector3(cos(turn), 0, sin(turn) * 0.7) * sqrt(i / 12.0)
				var root := out * 0.05 + Vector3(0, 0.34, 0)
				var top := out * 0.3 + Vector3(0, 0.74 - 0.12 * out.length() + 0.04 * (i % 2), 0)
				var way := (top - root).normalized()
				kit.pipe(root, top, 0.013, Color("#dcb24c"))
				for k in 5:
					for side: float in [-1.0, 1.0]:
						var grain := top + way * (k * 0.066) + Vector3(side * 0.034, 0, 0.012)
						kit.ball(grain, Vector3(0.062, 0.1, 0.06) * (1.0 - 0.07 * k), Color("#f3cb62") if (k + i) % 2 else Color("#dda53a"), 8, Vector3(0, 0, -side * 0.4 - out.x * 0.5))
						kit.pipe(grain, grain + way * 0.17 + Vector3(side * 0.045, 0, 0.0), 0.004, Color("#ffe39a"))
			kit.tube(Vector3(0, 0.34, 0), 0.095, 0.095, 0.1, Color("#2f6f9f"), Vector3.ZERO, 14)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.12, 0.35, 0.1), Vector3(0.2, 0.12, 0.05), Color("#3f86b8"), 10, Vector3(0, 0, side * 0.35))
				kit.leaf(Vector3(side * 0.02, 0.33, 0.12), Vector3(side * 0.13, -0.22, 0.03), 0.09, Color("#3f86b8"))
			kit.ball(Vector3(0, 0.345, 0.12), Vector3(0.08, 0.08, 0.06), Color("#2f6f9f"), 8)
		"sunflower":
			var middle := Vector3(0, 0.62, 0.05)
			var face := Basis(Vector3.RIGHT, 1.05)
			kit.pipe(Vector3(0.05, -0.12, -0.05), middle, 0.045, Color("#5f9a3a"))
			for side: float in [-1.0, 1.0]:
				var root := Vector3(0.03, 0.05, -0.03)
				kit.leaf(root, Vector3(side * 0.38, 0.16, 0.08), 0.3, Color("#4f9a3a") if side < 0.0 else Color("#6cb44a"))
				kit.leaf(root + Vector3(0, 0.006, 0.01), Vector3(side * 0.34, 0.145, 0.075), 0.03, Color("#a5d272"))
			for ring in 3:
				for i in 18:
					var turn := TAU * (i + ring / 3.0) / 18.0
					var out := face * Vector3(cos(turn), 0.08 + 0.12 * ring, sin(turn))
					kit.leaf(middle + out * 0.17, out * (0.34 - 0.05 * ring), 0.13, [Color("#f09a12"), Color("#ffb51c"), Color("#ffd042")][ring])
			kit.tube(middle + face * Vector3(0, 0.03, 0), 0.22, 0.24, 0.07, Color("#7a451f"), Vector3(1.05, 0, 0), 28)
			for i in 90:
				var out := 0.0225 * sqrt(i)
				kit.ball(middle + face * Vector3(cos(i * 2.4) * out, 0.075 - out * 0.05, sin(i * 2.4) * out), Vector3.ONE * 0.036, Color("#3a2112") if i < 36 else Color("#8f5524") if i % 2 else Color("#c98a34"), 6)
		"kalabasa":
			for i in 11:
				var turn := TAU * i / 11.0
				var out := Vector3(cos(turn), 0, sin(turn))
				var tone := Color("#e58628") if i % 2 else Color("#ef9c3a")
				kit.ball(Vector3(0, 0.36, 0) + out * 0.27, Vector3(0.58, 0.68, 0.36), tone, 18, Vector3(0, -turn, 0))
				for k in 3:  # pale green flecks
					kit.ball(Vector3(0, 0.36, 0) + out * (0.27 + 0.262 * cos(k * 0.55 + 0.25)) + Vector3(0, 0.32 * sin(k * 0.55 + 0.25), 0), Vector3(0.035, 0.1, 0.07), Color("#b9b24a"), 7, Vector3(0, -turn, 0))
			kit.tube(Vector3(0, 0.72, 0), 0.12, 0.06, 0.14, Color("#6f8436"), Vector3(0.1, 0, 0.1), 10)
			kit.tube(Vector3(-0.05, 0.84, 0.01), 0.06, 0.075, 0.16, Color("#87994a"), Vector3(0, 0, 0.45), 10)
			for i in 5:
				kit.leaf(Vector3(0.09, 0.71, 0.06), Vector3(cos(i * 0.7 - 1.0) * 0.36, 0.1 - 0.03 * (i % 2), sin(i * 0.7 - 1.0) * 0.36), 0.2, LEAF.lightened(0.1 * (i % 2)))
			_shine(kit, Vector3(-0.27, 0.56, 0.4), Vector3(0.07, 0.15, 0.03), -0.4)
		"angora":
			# A soft gray and white ball with a loose end, and two needles.
			var clay := _clay()
			clay.lump_size = 0.12
			clay.lump_depth = 0.03
			clay.ball(Vector3(0, 0.42, 0), Vector3(0.92, 0.84, 0.86), Color("#f7efe6", MeshKit.FUR), 0.03, Vector3.ZERO, true)
			clay.paint(Vector3(0.26, 0.66, 0.1), Vector3(0.6, 0.4, 0.8), Color("#c9b8ad", MeshKit.FUR), 0.4)
			kit = clay.skin()
			for i in 5:
				kit.ring(Vector3(0, 0.42, 0), 0.43 - 0.012 * (i % 2), 0.018, Color("#fffaf2") if i % 2 else Color("#d9cbc0"), Vector3(0.5 + i * 0.32, i * 0.5, 0.4), 28)
			for side: float in [-1.0, 1.0]:
				var tip := Vector3(side * 0.5, 0.98, 0.12)
				kit.pipe(Vector3(-side * 0.32, 0.06, 0.3), tip, 0.022, Color("#d79a4e"))
				kit.ball(tip, Vector3.ONE * 0.1, Color("#4fa36a"), 12)
			var last := Vector3(0.3, 0.1, 0.3)
			for i in 9:
				var next := last + Vector3(0.055, -0.03 + 0.03 * sin(i * 1.4), 0.03 * cos(i * 1.3))
				kit.pipe(last, next, 0.02, Color("#f7efe6"))
				last = next
		"horseshoe":
			var clay := _clay()
			var last := Vector3.ZERO
			for i in 15:
				var turn := PI * 1.5 + (i - 7) * 0.36
				var next := Vector3(cos(turn) * 0.42, 0.52 + sin(turn) * 0.47, 0)
				if i:
					clay.limb(last, next, 0.105, 0.105, Color("#e6b63c"), 0.01)
				last = next
			for side: float in [-1.0, 1.0]:
				clay.ball(Vector3(side * 0.25, 0.92, 0.02), Vector3(0.27, 0.16, 0.24), Color("#f2ca58"), 0.03)
			kit = clay.skin()
			for i in 7:
				var turn := PI * 1.5 + (i - 3) * 0.62
				kit.ball(Vector3(cos(turn) * 0.42, 0.52 + sin(turn) * 0.47, 0.1), Vector3(0.075, 0.075, 0.03), Color("#7a5418"), 9)
			_shine(kit, Vector3(-0.36, 0.42, 0.11), Vector3(0.035, 0.2, 0.02), 0.1)
			# A clover for even more luck.
			for i in 4:
				var turn := i * PI / 2.0 + 0.4
				for side: float in [-0.35, 0.35]:
					kit.ball(Vector3(cos(turn + side) * 0.11, 0.1 + sin(turn + side) * 0.11, 0.18), Vector3(0.15, 0.15, 0.05), Color("#4fa844").lightened(0.08 if side > 0.0 else 0.0), 12)
			kit.pipe(Vector3(0, 0.1, 0.17), Vector3(0.12, -0.1, 0.19), 0.016, Color("#3f8a38"))
		"french_fries":
			for i in 22:
				var x := -0.3 + (i % 8) * 0.086
				var tall := 0.58 + 0.24 * fposmod(i * 0.618, 1.0)
				kit.box(Vector3(x * 1.15, 0.3 + tall / 2.0, -0.12 + (i / 8) * 0.12), Vector3(0.078, tall, 0.078), Color("#ffd257").darkened(0.08 * (i % 3)), Vector3(0.12 - (i / 8) * 0.1, 0, -x * 0.6 + 0.12 * sin(i * 2.4)))
			var red := Color("#d8382c")
			for i in 9:  # a cup that is wider at the top
				var y := 0.05 + i * 0.065
				kit.box(Vector3(0, y, 0), Vector3(0.6 + i * 0.024, 0.068, 0.36 + i * 0.01), red)
			for x: float in [-0.24, 0.0, 0.24]:
				kit.box(Vector3(x * 1.1, 0.32, 0.215), Vector3(0.085, 0.58, 0.02), Color("#fff3df"), Vector3(-0.07, 0, -x * 0.35))
			kit.ball(Vector3(0, 0.33, 0.23), Vector3(0.3, 0.3, 0.04), Color("#ffd257"), 20)
		"onion_rings":
			kit.tube(Vector3(0, 0.05, 0), 0.66, 0.76, 0.08, PLATE, Vector3.ZERO, 32)
			for one: Array in [[-0.28, 0.17, 0.12, 0.27, 0.1], [0.3, 0.17, 0.14, 0.25, -0.1], [0.0, 0.18, -0.26, 0.27, 0.05], [-0.1, 0.34, 0.0, 0.26, 0.25], [0.2, 0.36, -0.08, 0.22, -0.3], [0.03, 0.52, 0.03, 0.2, 0.15]]:
				var at := Vector3(one[0], one[1], one[2])
				var tilt := Vector3(one[4], 0, one[4])
				kit.ring(at, one[3], 0.078, Color("#dc9a3c"), tilt, 26)
				for i in 16:  # crumbs
					var turn := TAU * i / 16.0
					kit.ball(at + Basis.from_euler(tilt) * Vector3(cos(turn) * one[3], 0.045 + 0.02 * (i % 2), sin(turn) * one[3]), Vector3(0.095, 0.075, 0.085), Color("#f2bd5e") if i % 3 else Color("#c67c28"), 8)
				kit.ring(at + Basis.from_euler(tilt) * Vector3(0, 0.0, 0), one[3] - 0.07, 0.02, Color("#fff1cf"), tilt, 22)
			kit.tube(Vector3(0.52, 0.15, 0.36), 0.12, 0.17, 0.14, Color("#fffaf0"), Vector3.ZERO, 22)
			kit.tube(Vector3(0.52, 0.215, 0.36), 0.145, 0.145, 0.02, Color("#d8401f"), Vector3.ZERO, 22)
		"bread":
			var clay := _clay()
			clay.ball(Vector3(-0.08, 0.32, -0.06), Vector3(1.2, 0.62, 0.66), Color("#c9803a"), 0.05)
			for i in 4:
				var x := -0.45 + i * 0.25
				clay.ball(Vector3(x, 0.5, -0.06), Vector3(0.32, 0.36, 0.6), Color("#d8933f"), 0.05)
				clay.paint(Vector3(x + 0.12, 0.62, -0.04), Vector3(0.08, 0.3, 0.5), Color("#f8dfa8"), 0.35, 0.0, Vector3(0, 0.35, 0))
			clay.paint(Vector3(-0.08, 0.04, -0.06), Vector3(1.3, 0.24, 0.8), Color("#a5632a"), 0.4)
			kit = clay.skin()
			for i in 2:  # slices in front
				var at := Vector3(0.3 + i * 0.13, 0.27 - i * 0.04, 0.36 + i * 0.09)
				var turn := Vector3(-0.22, 0.3, 0)
				kit.box(at, Vector3(0.46, 0.4, 0.07), Color("#c9803a"), turn)
				kit.ball(at + Vector3(0, 0.2, -0.02), Vector3(0.5, 0.22, 0.08), Color("#c9803a"), 18, turn)
				kit.box(at + Vector3(0.012, 0, 0.036), Vector3(0.39, 0.36, 0.03), Color("#fbe8bf"), turn)
				kit.ball(at + Vector3(0.012, 0.185, 0.008), Vector3(0.42, 0.17, 0.05), Color("#fbe8bf"), 18, turn)
			for i in 12:
				kit.ball(Vector3(-0.5 + fposmod(i * 0.618, 1.0) * 0.8, 0.665, -0.15 + fposmod(i * 0.37, 1.0) * 0.2), Vector3(0.035, 0.016, 0.022), Color("#fff3d2"), 6, Vector3(0, i, 0))
		"sunflower_snack":
			_bowl(kit, Color("#c98a4a"), Color("#6b4a2a"))
			for i in 58:
				var out := 0.066 * sqrt(i)
				var at := Vector3(cos(i * 2.4) * out, 0.6 - out * 0.22 + 0.02 * (i % 3), sin(i * 2.4) * out)
				var turn := Vector3(0.3 * sin(i), i * 1.7, 0.3 * cos(i * 1.3))
				kit.ball(at, Vector3(0.1, 0.05, 0.2), Color("#3a302b") if i % 3 else Color("#f0e2c4"), 9, turn)
				if i % 3:
					for side: float in [-1.0, 1.0]:
						kit.ball(at + Basis.from_euler(turn) * Vector3(side * 0.02, 0.016, 0), Vector3(0.014, 0.024, 0.17), Color("#efe6d6"), 6, turn)
			for i in 10:
				var turn := i * 0.628
				kit.leaf(Vector3(0.5, 0.5, 0.36) + Vector3(cos(turn), sin(turn), 0) * 0.06, Vector3(cos(turn) * 0.15, sin(turn) * 0.15, 0.03), 0.09, Color("#ffc42a"))
			kit.ball(Vector3(0.5, 0.5, 0.39), Vector3(0.17, 0.17, 0.06), Color("#6b3d1d"), 14)
		"ginataan":
			_bowl(kit, Color("#3f7f9f"), Color("#fbe9c0"))
			for i in 8:
				var turn := i * 2.4
				var at := Vector3(cos(turn) * 0.15 * sqrt(i), 0.55 + 0.02 * (i % 2), sin(turn) * 0.15 * sqrt(i))
				kit.box(at, Vector3(0.2, 0.13, 0.17), Color("#ef942c") if i % 2 else Color("#f7ab42"), Vector3(0.15 * sin(i), turn, 0.1))
				kit.box(at + Vector3(0, -0.005, 0), Vector3(0.205, 0.03, 0.175), Color("#4f8a3f"), Vector3(0.15 * sin(i), turn, 0.1))
			for i in 3:  # shrimp
				var at := Vector3([-0.18, 0.24, 0.02][i], 0.64, [0.14, 0.05, -0.2][i])
				for k in 7:
					var turn := k * 0.55 + i * 2.0
					kit.ball(at + Vector3(cos(turn) * 0.095, 0.01, sin(turn) * 0.095), Vector3.ONE * (0.105 - 0.009 * k), Color("#f2835a") if k % 2 else Color("#ffb08a"), 9)
			for i in 5:  # green beans
				kit.capsule(Vector3(cos(i * 1.9 + 0.7) * 0.26, 0.62, sin(i * 1.9 + 0.7) * 0.24), 0.026, 0.24, Color("#4f9a3a"), Vector3(PI / 2.0, i * 1.1, 0), 8)
		"kalabasa_pie":
			kit.tube(Vector3(0, 0.05, 0), 0.66, 0.76, 0.08, PLATE, Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.2, 0), 0.5, 0.6, 0.24, Color("#c98432"), Vector3.ZERO, 32)
			kit.tube(Vector3(0, 0.32, 0), 0.55, 0.55, 0.05, Color("#dc7f26"), Vector3.ZERO, 32)
			for i in 24:
				var turn := TAU * i / 24.0
				kit.ball(Vector3(cos(turn) * 0.57, 0.36, sin(turn) * 0.57), Vector3(0.17, 0.13, 0.16), Color("#e0a552").lightened(0.08 * (i % 2)), 10, Vector3(0, -turn, 0))
			for i in 8:  # leaves of pastry
				var turn := TAU * i / 8.0
				kit.leaf(Vector3(cos(turn) * 0.27, 0.36, sin(turn) * 0.27), Vector3(cos(turn) * 0.19, 0.03, sin(turn) * 0.19), 0.13, Color("#f3cd86"))
			for k in 4:
				kit.ball(Vector3(0, 0.38 + k * 0.075, 0), Vector3(0.42 - k * 0.1, 0.13, 0.42 - k * 0.1), Color("#fffaf0"), 16)
			kit.ball(Vector3(0.02, 0.68, 0), Vector3(0.05, 0.09, 0.05), Color("#fffaf0"), 8)
			for i in 9:
				kit.ball(Vector3(cos(i * 2.4) * 0.14, 0.5 + 0.02 * (i % 3), sin(i * 2.4) * 0.14), Vector3(0.03, 0.02, 0.03), Color("#a8622a"), 5)
		"sweater":
			var wool := Color("#e9ddd3", MeshKit.CLOTH)
			var clay := _clay()
			clay.limb(Vector3(0, 0.2, 0), Vector3(0, 0.72, 0), 0.31, 0.28, wool, 0.04)
			clay.ball(Vector3(0, 0.42, 0), Vector3(0.8, 0.84, 0.4), wool, 0.08)
			for side: float in [-1.0, 1.0]:
				clay.limb(Vector3(side * 0.26, 0.8, 0), Vector3(side * 0.5, 0.5, 0.03), 0.15, 0.13, wool, 0.05)
				clay.limb(Vector3(side * 0.5, 0.5, 0.03), Vector3(side * 0.56, 0.2, 0.08), 0.13, 0.115, wool, 0.04)
				clay.ball(Vector3(side * 0.565, 0.13, 0.09), Vector3(0.26, 0.13, 0.26), Color("#b0705f", MeshKit.CLOTH), 0.01)
			kit = clay.skin()
			var rose := Color("#b0705f", MeshKit.CLOTH)
			kit.tube(Vector3(0, -0.06, 0), 0.34, 0.33, 0.13, rose, Vector3.ZERO, 26)
			for i in 3:
				kit.ring(Vector3(0, 0.99 + i * 0.045, 0), 0.165 - 0.004 * i, 0.034, rose.lightened(0.05 * (i % 2)), Vector3.ZERO, 24)
			kit.tube(Vector3(0, 1.06, 0), 0.13, 0.13, 0.04, Color("#6d4338"), Vector3.ZERO, 20)
			# A row of hearts across the chest, and stitches above and below.
			for i in 5:
				var x := -0.26 + i * 0.13
				var at := Vector3(x, 0.52, 0.325 - absf(x) * absf(x) * 1.2)
				for side: float in [-1.0, 1.0]:
					kit.ball(at + Vector3(side * 0.02, 0.018, 0), Vector3(0.055, 0.055, 0.03), Color("#cf4f5a"), 8)
				kit.prism(at + Vector3(0, -0.022, 0), Vector3(0.086, 0.06, 0.022), Color("#cf4f5a"), Vector3(0, 0, PI))
			for y: float in [0.4, 0.64]:
				for i in 11:
					var x := -0.3 + i * 0.06
					kit.ball(Vector3(x, y + 0.018 * (i % 2), 0.322 - x * x * 1.2), Vector3(0.042, 0.03, 0.03), rose, 6)
		"vitamins":
			# An orange jar with a white lid, and a few round vitamins in front.
			kit.tube(Vector3(0, 0.36, 0), 0.34, 0.34, 0.66, Color("#ff9a2e"), Vector3.ZERO, 30)
			kit.tube(Vector3(0, 0.72, 0), 0.34, 0.24, 0.08, Color("#ffab4a"), Vector3.ZERO, 30)
			kit.tube(Vector3(0, 0.84, 0), 0.31, 0.31, 0.18, Color("#fffaf0"), Vector3.ZERO, 30)
			for i in 26:
				var turn := TAU * i / 26.0
				kit.box(Vector3(cos(turn) * 0.31, 0.84, sin(turn) * 0.31), Vector3(0.02, 0.15, 0.022), Color("#dfe3e0"), Vector3(0, -turn, 0))
			kit.tube(Vector3(0, 0.36, 0), 0.347, 0.347, 0.42, Color("#fffaf0"), Vector3.ZERO, 30)
			kit.ball(Vector3(0, 0.36, 0.34), Vector3(0.28, 0.28, 0.06), Color("#ff8a1e"), 20)
			for i in 6:
				kit.ball(Vector3(cos(i * TAU / 6.0) * 0.07, 0.36 + sin(i * TAU / 6.0) * 0.07, 0.37), Vector3(0.055, 0.055, 0.02), Color("#ffd98a"), 10)
			kit.leaf(Vector3(0.02, 0.49, 0.36), Vector3(0.13, 0.08, 0.02), 0.08, Color("#4f9a3c"))
			for ball: Array in [[-0.36, 0.34, "#ff9a2e"], [-0.18, 0.5, "#f4cf3e"], [0.12, 0.52, "#e8577a"], [0.36, 0.36, "#7ac36a"]]:
				kit.ball(Vector3(ball[0], 0.09, ball[1]), Vector3.ONE * 0.18, Color(ball[2] as String), 16)
		"stethoscope":
			var hose := Color("#2f9e93")
			var points: Array[Vector3] = []
			for i in 17:
				var turn := PI + PI * i / 16.0
				points.append(Vector3(cos(turn) * 0.32, 0.62 + sin(turn) * 0.34, 0))
			points.push_front(Vector3(-0.27, 1.1, 0))
			points.append(Vector3(0.27, 1.1, 0))
			for i in points.size() - 1:
				kit.pipe(points[i], points[i + 1], 0.045, hose)
			var low: Array[Vector3] = [Vector3(0, 0.28, 0), Vector3(0.02, 0.1, 0.02), Vector3(0.16, -0.02, 0.04), Vector3(0.36, -0.02, 0.05), Vector3(0.5, 0.1, 0.05), Vector3(0.54, 0.26, 0.05)]
			for i in low.size() - 1:
				kit.pipe(low[i], low[i + 1], 0.045, hose)
			for side: float in [-1.0, 1.0]:
				kit.pipe(Vector3(side * 0.27, 1.1, 0), Vector3(side * 0.15, 1.3, 0), 0.032, Color("#c9d1d6"))
				kit.ball(Vector3(side * 0.13, 1.33, 0), Vector3.ONE * 0.12, Color("#3a3a3e"), 12)
			kit.tube(Vector3(0.54, 0.42, 0.07), 0.19, 0.19, 0.09, Color("#c9d1d6"), Vector3(PI / 2.0, 0, 0), 26)
			kit.tube(Vector3(0.54, 0.42, 0.13), 0.145, 0.145, 0.04, Color("#fffaf0"), Vector3(PI / 2.0, 0, 0), 26)
			kit.ball(Vector3(0.515, 0.435, 0.155), Vector3(0.08, 0.08, 0.02), Color("#e2382c"), 12)
			kit.ball(Vector3(0.565, 0.435, 0.155), Vector3(0.08, 0.08, 0.02), Color("#e2382c"), 12)
			kit.ball(Vector3(0.54, 0.4, 0.155), Vector3(0.09, 0.09, 0.02), Color("#e2382c"), 12, Vector3(0, 0, PI / 4.0))
		"piggy":
			TownScenery.piggy(kit, Vector3.ZERO, 1.0)
		"heart":
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.17, 0.5, 0), Vector3(0.56, 0.98, 0.42), Color("#ea3b34"), 36, Vector3(0, 0, side * -0.68))
			_shine(kit, Vector3(-0.32, 0.72, 0.19), Vector3(0.13, 0.08, 0.05), 0.7)
		"trophy_farming_1", "trophy_farming_2", "trophy_farming_3", "trophy_pretty_1", "trophy_pretty_2", "trophy_pretty_3", "trophy_show_1", "trophy_show_2", "trophy_show_3":
			TrophyModels.cup(kit, Vector3.ZERO, 1.0, int(part.right(1)), part.get_slice("_", 1))
		"gift":
			# A present in warm paper, with a big red bow and a small letter.
			var bow := Color("#e2382c")
			kit.box(Vector3(0, 0.27, 0), Vector3(0.84, 0.54, 0.7), Color("#ffe2a0"), Vector3(0, 0.4, 0))
			kit.box(Vector3(0, 0.59, 0), Vector3(0.92, 0.16, 0.78), Color("#ffd070"), Vector3(0, 0.4, 0))
			for turn: float in [0.4, 0.4 + PI / 2.0]:
				kit.box(Vector3(0, 0.34, 0), Vector3(0.17, 0.67, 0.79 if turn < 1.0 else 0.93), bow, Vector3(0, turn, 0))
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.21, 0.83, 0.02), Vector3(0.4, 0.27, 0.2), bow, 18, Vector3(0, 0, side * 0.5))
				kit.ball(Vector3(side * 0.22, 0.84, 0.1), Vector3(0.2, 0.12, 0.08), bow.darkened(0.3), 12, Vector3(0, 0, side * 0.5))
				kit.box(Vector3(side * 0.17, 0.71, 0.22), Vector3(0.12, 0.03, 0.3), bow.darkened(0.08), Vector3(0.35, side * 0.5, 0))
			kit.ball(Vector3(0, 0.77, 0.06), Vector3(0.18, 0.17, 0.17), bow.lightened(0.1), 14)
			kit.box(Vector3(0.3, 0.2, 0.52), Vector3(0.42, 0.28, 0.03), Color("#fffaf0"), Vector3(-0.35, 0.15, -0.12))
			kit.ball(Vector3(0.31, 0.21, 0.545), Vector3(0.1, 0.1, 0.04), bow, 10)
			_shine(kit, Vector3(-0.27, 0.88, 0.12), Vector3(0.07, 0.04, 0.04), 0.5)
		"sick":
			# A sad, pale face with a thermometer and an ice bag.
			kit.ball(Vector3(0, 0.5, 0), Vector3(1.0, 0.98, 0.7), Color("#c9d86a"), 30)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.2, 0.55, 0.32), Vector3(0.13, 0.16, 0.06), Color("#3a2c22"), 14)
				kit.ball(Vector3(side * 0.2 - 0.02, 0.59, 0.35), Vector3(0.045, 0.05, 0.03), Color.WHITE, 8)
				kit.ball(Vector3(side * 0.2, 0.625, 0.325), Vector3(0.2, 0.09, 0.1), Color("#b4c457"), 12, Vector3(0, 0, side * -0.35))
				kit.ball(Vector3(side * 0.33, 0.4, 0.26), Vector3(0.16, 0.1, 0.06), Color("#eb8a70"), 12)
			for i in 7:
				var x := (i - 3) * 0.045
				kit.ball(Vector3(x, 0.33 - x * x * 3.2, 0.335), Vector3(0.055, 0.04, 0.04), Color("#6b4a2c"), 8)
			kit.capsule(Vector3(0.24, 0.22, 0.42), 0.042, 0.46, Color("#f7fbfc"), Vector3(0.2, 0, 0.95), 14)
			kit.capsule(Vector3(0.21, 0.24, 0.45), 0.018, 0.3, Color("#e2362c"), Vector3(0.2, 0, 0.95), 10)
			kit.ball(Vector3(0.44, 0.09, 0.44), Vector3.ONE * 0.13, Color("#e2362c"), 12)
			kit.ball(Vector3(-0.02, 0.99, 0.08), Vector3(0.62, 0.26, 0.5), Color("#5aa9dc"), 20)
			kit.ball(Vector3(-0.02, 1.08, 0.08), Vector3(0.36, 0.2, 0.32), Color("#7cc0ea"), 16)
			kit.tube(Vector3(-0.02, 1.19, 0.08), 0.1, 0.09, 0.08, Color("#fbf8f0"), Vector3.ZERO, 16)
			_shine(kit, Vector3(-0.17, 1.05, 0.28), Vector3(0.1, 0.06, 0.04), 0.4)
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
		"grape_juice":
			_glass(kit, Color("#6b2f8c"), Color("#a56cc4"))
			_grapes(kit, Vector3(0.24, 0.96, 0.12), 0.55)
		"grapes":
			_grapes(kit, Vector3(0, 0.95, 0), 1.0)
		"lavender":
			for i in 11:
				var lean := (i - 5) * 0.075
				var foot := Vector3(lean * -0.35, 0.05, 0.03 * (i % 3))
				var tip := Vector3(lean * 1.5, 0.98 - absf(lean) * 0.35, 0.05 * (i % 3))
				kit.pipe(foot, tip, 0.014, Color("#6f9a55"))
				for k in 8:
					kit.ball(tip + (tip - foot).normalized() * (k - 3.0) * 0.052, Vector3(0.12 - 0.008 * k, 0.075, 0.11 - 0.008 * k), Color("#8a5fd0").lightened(0.08 * ((i + k) % 4)), 9)
			kit.ring(Vector3(0, 0.34, 0.03), 0.1, 0.035, Color("#f6e3b0", MeshKit.CLOTH), Vector3.ZERO, 18)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.1, 0.35, 0.14), Vector3(0.17, 0.1, 0.05), Color("#f6e3b0", MeshKit.CLOTH), 10, Vector3(0, 0, side * 0.4))
		"rose":
			kit.pipe(Vector3(0.1, 0, 0), Vector3(0, 0.62, 0), 0.03, Color("#3f7f36"))
			for i in 4:
				kit.leaf(Vector3(0.05, 0.16 + i * 0.1, 0.02), Vector3(0.3 if i % 2 else -0.3, 0.12, 0.08), 0.18, Color("#4a9a40").lightened(0.06 * (i % 2)))
			_rose(kit, Vector3(0, 0.78, 0), 0.62, Color("#d6304a"))
		"orchid":
			var last := Vector3(-0.3, 0, 0)
			for i in 8:
				var p := (i + 1) / 8.0
				var next := Vector3(-0.3 + 0.62 * p * p, 1.02 * sin(p * 1.75), 0)
				kit.pipe(last, next, 0.022, Color("#6d8f4a"))
				last = next
				if i in [2, 4, 5, 7]:
					load("res://scripts/crop_models.gd")._orchid(kit, next + Vector3(0.02, 0, 0.1), 0.21, Color("#e79be0") if i % 2 else Color("#f6c6f0"))
			for i in 4:
				kit.leaf(Vector3(-0.3, 0.02, 0), Vector3(0.34 if i % 2 else -0.3, 0.14 + 0.08 * (i / 2), 0.12), 0.2, Color("#3f8a48").lightened(0.07 * (i % 2)))
		"bouquet":
			kit.tube(Vector3(0, 0.3, 0), 0.06, 0.34, 0.6, Color("#f6e6d0", MeshKit.CLOTH), Vector3.ZERO, 24)
			kit.ring(Vector3(0, 0.24, 0), 0.16, 0.045, Color("#d6304a"), Vector3.ZERO, 22)
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.11, 0.25, 0.19), Vector3(0.2, 0.13, 0.06), Color("#d6304a"), 12, Vector3(0, 0, side * 0.4))
			for i in 9:
				var turn := i * 2.4
				kit.leaf(Vector3(cos(turn) * 0.2, 0.6, sin(turn) * 0.2), Vector3(cos(turn) * 0.26, 0.12, sin(turn) * 0.26), 0.2, LEAF.lightened(0.07 * (i % 3)))
				kit.ball(Vector3(cos(turn) * 0.36, 0.84 + 0.05 * (i % 2), sin(turn) * 0.32 - 0.05), Vector3(0.09, 0.26, 0.09), Color("#8a5fd0").lightened(0.1 * (i % 3)), 9)
			for spot: Array in [[Vector3(-0.21, 0.74, 0.16), Color("#d6304a")], [Vector3(0.2, 0.74, 0.18), Color("#f08fb0")], [Vector3(0, 0.9, 0.0), Color("#fff0dc")], [Vector3(0.0, 0.66, 0.33), Color("#e24a60")]]:
				_rose(kit, spot[0], 0.34, spot[1])
		"perfume":
			kit.ball(Vector3(0, 0.36, 0), Vector3(0.84, 0.7, 0.46), Color("#c9a3ee"), 30)
			kit.ball(Vector3(0, 0.3, 0.03), Vector3(0.72, 0.52, 0.44), Color("#a56fdc"), 28)
			kit.box(Vector3(0, 0.03, 0), Vector3(0.5, 0.06, 0.34), Color("#e8d6f8"))
			kit.tube(Vector3(0, 0.74, 0), 0.12, 0.1, 0.14, Color("#f0c14b"), Vector3.ZERO, 20)
			kit.ball(Vector3(0, 0.94, 0), Vector3(0.28, 0.3, 0.28), Color("#ffe3a0"), 20)
			kit.ball(Vector3(0, 0.36, 0.23), Vector3(0.36, 0.26, 0.05), Color("#fff6fb"), 18)
			for i in 5:
				kit.ball(Vector3(cos(i * 1.257) * 0.06, 0.37 + sin(i * 1.257) * 0.06, 0.262), Vector3(0.075, 0.075, 0.02), Color("#d6304a"), 9)
			_shine(kit, Vector3(-0.27, 0.52, 0.17), Vector3(0.1, 0.16, 0.04), 0.5)
		"lavender_soap":
			kit.box(Vector3(0, 0.05, 0), Vector3(1.05, 0.1, 0.7), Color("#c98a50", MeshKit.WOODEN), Vector3(0, 0.3, 0))
			kit.ball(Vector3(0, 0.25, 0), Vector3(0.92, 0.36, 0.6), Color("#c7a8ec"), 28, Vector3(0, 0.3, 0))
			kit.ball(Vector3(0, 0.35, 0), Vector3(0.66, 0.2, 0.4), Color("#d9c2f4"), 24, Vector3(0, 0.3, 0))
			for i in 7:
				kit.ball(Vector3(-0.16 + i * 0.05, 0.455, 0.05 - i * 0.015), Vector3(0.09, 0.05, 0.08), Color("#8a5fd0").lightened(0.1 * (i % 2)), 9)
			for spot: Vector4 in [Vector4(0.42, 0.42, 0.12, 0.2), Vector4(0.3, 0.62, 0.0, 0.14), Vector4(-0.4, 0.46, 0.1, 0.16), Vector4(-0.26, 0.68, 0.0, 0.11), Vector4(0.52, 0.66, 0.0, 0.1)]:
				kit.ball(Vector3(spot.x, spot.y, spot.z), Vector3.ONE * spot.w, Color("#e6f4ff"), 16)
				kit.ball(Vector3(spot.x - spot.w * 0.2, spot.y + spot.w * 0.2, spot.z + spot.w * 0.38), Vector3.ONE * spot.w * 0.28, Color.WHITE, 8)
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
static func _clay() -> Sculpt:
	var clay := Sculpt.new()
	clay.cell = 0.024
	return clay


static func _add(kit: MeshKit, more: MeshKit) -> void:
	var first := kit._verts.size()
	kit._verts.append_array(more._verts)
	kit._normals.append_array(more._normals)
	kit._colors.append_array(more._colors)
	for i in more._indices:
		kit._indices.append(first + i)



static func _shine(kit: MeshKit, at: Vector3, size: Vector3, lean: float) -> void:
	kit.ball(at, size, Color(1, 1, 1), 10, Vector3(0, 0, lean))


static func _rose(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for ring in 4:
		for i in 4 + ring:
			var turn := TAU * (i + 0.5 * ring) / (4 + ring)
			var out := Vector3(cos(turn), 0, sin(turn)) * (0.06 + 0.115 * ring) * size
			kit.ball(at + out + Vector3(0, (0.16 - 0.07 * ring) * size, 0), Vector3(0.5, 0.52 - 0.03 * ring, 0.17) * size, color.darkened(0.15 - 0.06 * ring), 14, Vector3(0.22 * ring, PI / 2.0 - turn, 0))


## Hangs down from its stem.
static func _grapes(kit: MeshKit, at: Vector3, size: float) -> void:
	kit.pipe(at - Vector3(0, 0.1, 0) * size, at + Vector3(0.06, 0.16, 0) * size, 0.03 * size, Color("#7a5a3c"))
	for i in 3:
		kit.leaf(at, Vector3([-0.36, 0.38, 0.08][i], [0.02, 0.06, 0.12][i], 0.12) * size, 0.34 * size, LEAF.lightened(0.07 * i))
	for layer in 5:
		var round := maxi(1, 7 - layer * 2 + layer / 3)
		for i in round:
			var turn := TAU * i / round + layer * 0.6
			var out := (0.23 - 0.055 * layer) * size if round > 1 else 0.0
			kit.ball(at + Vector3(cos(turn) * out, -(0.14 + 0.155 * layer) * size, sin(turn) * out), Vector3.ONE * 0.23 * size, Color("#6b3a9c").lightened(0.09 * ((i + layer) % 3)), 14)
			kit.ball(at + Vector3(cos(turn) * out - 0.04 * size, -(0.09 + 0.155 * layer) * size, sin(turn) * out + 0.09 * size), Vector3.ONE * 0.05 * size, Color("#d9bff0"), 7)


static func _bowl(kit: MeshKit, color: Color, soup: Color) -> void:
	kit.tube(Vector3(0, 0.05, 0), 0.24, 0.26, 0.08, color.darkened(0.2), Vector3.ZERO, 26)
	kit.tube(Vector3(0, 0.29, 0), 0.26, 0.6, 0.42, color, Vector3.ZERO, 30)
	kit.ring(Vector3(0, 0.5, 0), 0.59, 0.03, color.lightened(0.35), Vector3.ZERO, 30)
	kit.tube(Vector3(0, 0.49, 0), 0.55, 0.56, 0.02, soup, Vector3.ZERO, 30)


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
