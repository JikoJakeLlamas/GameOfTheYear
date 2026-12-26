class_name FurnitureModels
## What stands inside a house. Each faces south, towards the camera, with the middle of its tiles at the origin.

const KINDS: Array[String] = ["bed", "table", "round_table", "chair", "armchair", "sofa", "rug", "round_rug", "bookshelf", "wardrobe", "house_plant",
		"floor_lamp", "stove", "sink", "fridge", "trophy_case", "aquarium", "television", "fireplace", "piano", "toilet", "shower", "bathtub", "washbasin", "bath_tiles"]
const WOOD := Color("#a8703c", MeshKit.WOODEN)
const DARK := Color("#6d4526", MeshKit.WOODEN)
const PALE := Color("#dcb27a", MeshKit.WOODEN)
const CREAM := Color("#fbf3e2")
const STEEL := Color("#c9d1d6")
const PORCELAIN := Color("#f6f5f0")
const OAK := Color("#c08a52", MeshKit.WOODEN)
const GOLD := Color("#e8b83c")
const CASE_SHELVES: Array[float] = [0.36, 0.86, 1.36]  # where cups stand in the trophy case
static var _made := {}


static func mesh(kind: String) -> ArrayMesh:
	if not _made.has(kind):
		var kit := MeshKit.new()
		_build(kit, kind)
		_made[kind] = kit.build()
	return _made[kind]


static func _legs(kit: MeshKit, reach: Vector2, height: float, thick: float, color: Color) -> void:
	for x: float in [-reach.x, reach.x]:
		for z: float in [-reach.y, reach.y]:
			kit.box(Vector3(x, height / 2.0, z), Vector3(thick, height, thick), color)


static func _cushion(kit: MeshKit, at: Vector3, size: Vector3, color: Color, lean := 0.0) -> void:
	kit.box(at, size * Vector3(0.94, 0.7, 0.94), Color(color, MeshKit.CLOTH), Vector3(lean, 0, 0))
	kit.ball(at, size * Vector3(1.0, 1.12, 1.0), Color(color, MeshKit.CLOTH), 16, Vector3(lean, 0, 0))


static func _books(kit: MeshKit, from: Vector3, width: float, seed_at: int) -> void:
	var colors: Array[Color] = [Color("#c4402c"), Color("#2f62ad"), Color("#2f8f5b"), Color("#e8b83c"), Color("#7a4aa8"), Color("#f3ead8"), Color("#d9577f")]
	var x := 0.0
	var i := seed_at
	while x < width - 0.07:
		var thick := 0.055 + 0.025 * (i * 7 % 3)
		var tall := 0.26 + 0.05 * (i * 5 % 3)
		kit.box(from + Vector3(x + thick / 2.0, tall / 2.0, 0), Vector3(thick * 0.92, tall, 0.22), colors[i * 3 % 7], Vector3(0, 0, 0.12 if i % 6 == 5 else 0.0))
		kit.box(from + Vector3(x + thick / 2.0, tall * 0.75, 0.112), Vector3(thick * 0.8, 0.025, 0.006), GOLD)
		x += thick + (0.03 if i % 6 == 5 else 0.004)
		i += 1


static func _sofa(kit: MeshKit, width: float, cloth: Color, seats: int) -> void:
	var soft := Color(cloth, MeshKit.CLOTH)
	_legs(kit, Vector2(width / 2.0 - 0.1, 0.32), 0.14, 0.08, DARK)
	kit.box(Vector3(0, 0.27, 0), Vector3(width, 0.28, 0.82), soft.darkened(0.1))
	kit.box(Vector3(0, 0.62, -0.33), Vector3(width - 0.1, 0.72, 0.2), soft, Vector3(-0.1, 0, 0))
	kit.capsule(Vector3(0, 0.97, -0.37), 0.12, width - 0.06, soft.lightened(0.05), Vector3(0, 0, PI / 2.0), 14)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (width / 2.0 - 0.1), 0.42, 0.02), Vector3(0.2, 0.42, 0.8), soft)
		kit.capsule(Vector3(side * (width / 2.0 - 0.1), 0.64, 0.02), 0.13, 0.84, soft.lightened(0.05), Vector3(PI / 2.0, 0, 0), 14)
	var each := (width - 0.4) / seats
	for i in seats:
		var x := (i - (seats - 1) / 2.0) * each
		_cushion(kit, Vector3(x, 0.47, 0.06), Vector3(each * 0.98, 0.2, 0.68), cloth.lightened(0.12))
		_cushion(kit, Vector3(x, 0.72, -0.2), Vector3(each * 0.92, 0.46, 0.18), cloth.lightened(0.08), -0.15)


static func _build(kit: MeshKit, kind: String) -> void:
	match kind:
		"bed":
			for z: float in [-0.92, 0.9]:
				var tall := 1.15 if z < 0 else 0.62
				kit.box(Vector3(0, tall / 2.0, z), Vector3(1.7, tall - 0.12, 0.1), WOOD)
				kit.box(Vector3(0, tall - 0.04, z), Vector3(1.8, 0.1, 0.15), WOOD.lightened(0.12))
				for side: float in [-1.0, 1.0]:
					kit.box(Vector3(side * 0.86, tall / 2.0, z), Vector3(0.13, tall, 0.14), DARK)
					kit.ball(Vector3(side * 0.86, tall + 0.07, z), Vector3.ONE * 0.17, WOOD.lightened(0.15), 12)
			for i in 5:
				kit.box(Vector3(-0.6 + i * 0.3, 0.75, -0.855), Vector3(0.2, 0.5, 0.03), WOOD.lightened(0.08))
			kit.box(Vector3(0, 0.27, 0), Vector3(1.62, 0.2, 1.74), DARK.lightened(0.06))
			kit.box(Vector3(0, 0.46, 0), Vector3(1.58, 0.24, 1.7), CREAM)
			for side: float in [-1.0, 1.0]:
				_cushion(kit, Vector3(side * 0.38, 0.64, -0.6), Vector3(0.66, 0.2, 0.42), Color("#ffffff"), 0.18)
			# A quilt of soft squares, folded back at the top.
			kit.box(Vector3(0, 0.5, 0.25), Vector3(1.68, 0.26, 1.24), Color("#3f78b8", MeshKit.CLOTH))
			var dyes: Array[Color] = [Color("#5b9bd8"), Color("#f4e2b0"), Color("#e8806a"), Color("#8cc37a")]
			for column in 5:
				for row in 3:
					kit.ball(Vector3(-0.64 + column * 0.32, 0.625, 0.06 + row * 0.33), Vector3(0.33, 0.09, 0.34), Color(dyes[(column + row * 2) % 4], MeshKit.CLOTH), 10)
			kit.capsule(Vector3(0, 0.63, -0.33), 0.075, 1.68, Color("#fff7e6", MeshKit.CLOTH), Vector3(0, 0, PI / 2.0), 12)
		"table":
			_legs(kit, Vector2(0.78, 0.33), 0.7, 0.1, DARK)
			kit.box(Vector3(0, 0.66, 0), Vector3(1.6, 0.1, 0.7), WOOD.darkened(0.08))
			for i in 4:
				kit.box(Vector3(0, 0.74, -0.315 + i * 0.21), Vector3(1.8, 0.07, 0.2), WOOD.lightened(0.05 * (i % 2)))
			kit.box(Vector3(0, 0.782, 0), Vector3(0.5, 0.012, 0.86), Color("#d9574a", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.788, 0), Vector3(0.36, 0.012, 0.862), Color("#fff3da", MeshKit.CLOTH))
			kit.tube(Vector3(0, 0.83, 0), 0.13, 0.21, 0.09, Color("#5aa0c8"), Vector3.ZERO, 20)
			for fruit: Array in [[-0.08, 0.02, "#e2382c"], [0.08, 0.03, "#f2a23a"], [0.0, -0.08, "#8cc33e"], [0.01, 0.09, "#f4cf3e"]]:
				kit.ball(Vector3(fruit[0], 0.9, fruit[1]), Vector3.ONE * 0.14, Color(fruit[2] as String), 12)
		"round_table":
			for i in 3:
				kit.box(Vector3(sin(i * TAU / 3.0) * 0.16, 0.06, cos(i * TAU / 3.0) * 0.16), Vector3(0.08, 0.08, 0.36), DARK, Vector3(0, i * TAU / 3.0, 0))
			kit.tube(Vector3(0, 0.36, 0), 0.08, 0.06, 0.6, DARK, Vector3.ZERO, 14)
			kit.tube(Vector3(0, 0.68, 0), 0.45, 0.45, 0.06, PALE, Vector3.ZERO, 30)
			kit.tube(Vector3(0, 0.713, 0), 0.38, 0.38, 0.012, Color("#fffaf0", MeshKit.CLOTH), Vector3.ZERO, 30)
			for i in 14:
				kit.ball(Vector3(cos(i * TAU / 14.0) * 0.38, 0.712, sin(i * TAU / 14.0) * 0.38), Vector3(0.1, 0.02, 0.1), Color("#fffaf0"), 8)
			kit.tube(Vector3(0, 0.8, 0), 0.05, 0.075, 0.17, Color("#4a8fc0"), Vector3.ZERO, 16)
			for i in 6:
				var turn := i * TAU / 6.0
				var top := Vector3(cos(turn) * 0.1, 1.0 + 0.05 * (i % 2), sin(turn) * 0.1)
				kit.leaf(Vector3(0, 0.86, 0), top - Vector3(0, 0.88, 0), 0.05, Color("#4f9a3c"))
				kit.ball(top, Vector3(0.12, 0.09, 0.12), [Color("#e88ab0"), Color("#f4cf3e"), Color("#fff7f0")][i % 3], 10)
				kit.ball(top + Vector3(0, 0.04, 0), Vector3.ONE * 0.045, Color("#c9782c"), 7)
		"chair":
			_legs(kit, Vector2(0.22, 0.2), 0.44, 0.06, DARK)
			kit.box(Vector3(0, 0.45, 0), Vector3(0.54, 0.06, 0.5), WOOD)
			_cushion(kit, Vector3(0, 0.5, 0.01), Vector3(0.48, 0.09, 0.44), Color("#d9574a"))
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.23, 0.78, -0.23), Vector3(0.06, 0.66, 0.06), DARK, Vector3(-0.08, 0, 0))
			for y: float in [0.72, 0.88]:
				kit.box(Vector3(0, y, -0.235), Vector3(0.42, 0.07, 0.04), WOOD.lightened(0.05), Vector3(-0.08, 0, 0))
			kit.box(Vector3(0, 1.05, -0.255), Vector3(0.56, 0.13, 0.06), WOOD.lightened(0.1), Vector3(-0.08, 0, 0))
		"armchair":
			_sofa(kit, 0.94, Color("#c98436"), 1)
		"sofa":
			_sofa(kit, 1.9, Color("#3f8f86"), 2)
			_cushion(kit, Vector3(-0.58, 0.72, 0.04), Vector3(0.4, 0.38, 0.16), Color("#f0b63a"), -0.4)
			_cushion(kit, Vector3(0.6, 0.72, 0.04), Vector3(0.4, 0.38, 0.16), Color("#e8806a"), -0.4)
		"rug":
			kit.box(Vector3(0, 0.02, 0), Vector3(2.8, 0.035, 1.8), Color("#b8322a", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.026, 0), Vector3(2.6, 0.035, 1.6), Color("#f0d9a8", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.032, 0), Vector3(2.46, 0.035, 1.46), Color("#c4483a", MeshKit.CLOTH))
			for i in 5:
				var x := -0.96 + i * 0.48
				for part: Array in [[0.3, "#f0d9a8"], [0.2, "#2f62ad"], [0.09, "#f0b63a"]]:
					kit.box(Vector3(x, 0.044 + 0.006 * (0.3 - part[0]) * 10.0, 0), Vector3(part[0], 0.018, part[0]), Color(Color(part[1] as String), MeshKit.CLOTH), Vector3(0, PI / 4.0, 0))
				for side: float in [-1.0, 1.0]:
					kit.box(Vector3(x, 0.046, side * 0.52), Vector3(0.14, 0.018, 0.14), Color("#f0b63a", MeshKit.CLOTH), Vector3(0, PI / 4.0, 0))
			for i in 18:
				for side: float in [-1.0, 1.0]:
					kit.box(Vector3(side * 1.45, 0.014, -0.85 + i * 0.1), Vector3(0.12, 0.02, 0.035), Color("#f0d9a8"))
		"round_rug":
			for ring: Array in [[0.95, "#3d7fb0"], [0.82, "#fff3da"], [0.7, "#6fb3d9"], [0.48, "#fff3da"], [0.36, "#f0b63a"]]:
				kit.tube(Vector3(0, 0.02 + (0.95 - ring[0]) * 0.02, 0), ring[0], ring[0], 0.03, Color(Color(ring[1] as String), MeshKit.CLOTH), Vector3.ZERO, 40)
			for i in 12:
				kit.ball(Vector3(cos(i * TAU / 12.0) * 0.59, 0.04, sin(i * TAU / 12.0) * 0.59), Vector3(0.13, 0.02, 0.13), Color("#fff3da", MeshKit.CLOTH), 10)
		"bookshelf":
			_cabinet(kit, 1.86, 1.7, WOOD)
			for i in 3:
				var y := 0.14 + i * 0.52
				kit.box(Vector3(0, y, 0.02), Vector3(1.72, 0.06, 0.42), WOOD.lightened(0.1))
				_books(kit, Vector3(-0.82, y + 0.03, 0.08), [1.0, 1.6, 0.75][i], i * 4)
			kit.ball(Vector3(0.52, 0.3, 0.1), Vector3.ONE * 0.26, Color("#4a8fc0"), 16)
			kit.ball(Vector3(0.5, 0.33, 0.14), Vector3(0.2, 0.14, 0.2), Color("#5faa4c"), 10)
			kit.tube(Vector3(0.3, 1.28, 0.1), 0.07, 0.09, 0.15, Color("#cf7448"), Vector3.ZERO, 14)
			kit.crown(Vector3(0.3, 1.42, 0.1), Vector3(0.26, 0.2, 0.24), Color("#4f9a3c"), 4, 7, true)
			kit.box(Vector3(0.62, 1.34, 0.06), Vector3(0.26, 0.28, 0.03), GOLD, Vector3(-0.12, 0, 0))
			kit.box(Vector3(0.62, 1.34, 0.078), Vector3(0.2, 0.22, 0.02), Color("#8fd0ea"), Vector3(-0.12, 0, 0))
		"wardrobe":
			_cabinet(kit, 1.8, 1.85, PALE)
			kit.box(Vector3(0, 1.92, 0), Vector3(1.94, 0.12, 0.62), PALE.lightened(0.15))
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.43, 1.1, 0.24), Vector3(0.8, 1.3, 0.06), PALE.lightened(0.06))
				for y: float in [0.82, 1.42]:
					kit.box(Vector3(side * 0.43, y, 0.275), Vector3(0.58, 0.48, 0.03), PALE.darkened(0.08))
				kit.ball(Vector3(side * 0.09, 1.08, 0.31), Vector3(0.07, 0.13, 0.07), GOLD, 10)
				kit.box(Vector3(side * 0.43, 0.28, 0.24), Vector3(0.8, 0.26, 0.06), PALE.lightened(0.06))
				kit.ball(Vector3(side * 0.43, 0.28, 0.3), Vector3(0.16, 0.06, 0.07), GOLD, 10)
		"house_plant":
			kit.tube(Vector3(0, 0.22, 0), 0.2, 0.28, 0.42, Color("#f3ead8"), Vector3.ZERO, 22)
			kit.ring(Vector3(0, 0.42, 0), 0.275, 0.035, Color("#fffaf0"), Vector3.ZERO, 22)
			kit.tube(Vector3(0, 0.24, 0), 0.246, 0.256, 0.1, Color("#3f8f86"), Vector3.ZERO, 22)
			kit.tube(Vector3(0, 0.41, 0), 0.25, 0.25, 0.03, Color("#5a3a24", MeshKit.SCUFFED), Vector3.ZERO, 18)
			for i in 16:
				var turn := i * 2.4
				var far := 0.2 + 0.022 * i
				var up := 1.0 - 0.036 * i
				var tip := Vector3(cos(turn) * far, up * 0.72, sin(turn) * far)
				kit.tube(Vector3(0, 0.42, 0) + tip * 0.4, 0.014, 0.01, tip.length() * 0.8, Color("#4a8a35"), Basis(Quaternion(Vector3.UP, tip.normalized())).get_euler(), 5)
				kit.leaf(Vector3(0, 0.42, 0) + tip * 0.62, Vector3(cos(turn) * 0.36, 0.12, sin(turn) * 0.36), 0.26, Color("#3f8a35").lightened(0.05 * (i % 4)))
		"floor_lamp":
			kit.tube(Vector3(0, 0.04, 0), 0.24, 0.2, 0.07, DARK, Vector3.ZERO, 22)
			kit.tube(Vector3(0, 0.75, 0), 0.028, 0.024, 1.4, GOLD, Vector3.ZERO, 10)
			kit.ball(Vector3(0, 0.62, 0), Vector3.ONE * 0.1, GOLD.lightened(0.1), 12)
			kit.tube(Vector3(0, 1.5, 0), 0.32, 0.19, 0.4, Color("#ffe7b0"), Vector3.ZERO, 26)
			for ring: Array in [[1.31, 0.32], [1.69, 0.19]]:
				kit.ring(Vector3(0, ring[0], 0), ring[1], 0.018, Color("#c4483a"), Vector3.ZERO, 26)
			kit.ball(Vector3(0, 1.72, 0), Vector3(0.24, 0.05, 0.24), Color("#fff9df"), 14)
			for i in 14:
				kit.ball(Vector3(cos(i * TAU / 14.0) * 0.32, 1.27, sin(i * TAU / 14.0) * 0.32), Vector3(0.035, 0.07, 0.035), Color("#c4483a"), 6)
		"stove":
			kit.box(Vector3(0, 0.46, 0), Vector3(0.9, 0.86, 0.8), CREAM)
			kit.box(Vector3(0, 0.05, 0), Vector3(0.84, 0.1, 0.74), Color("#3a3a3e"))
			kit.box(Vector3(0, 0.91, 0), Vector3(0.96, 0.07, 0.86), Color("#4a4c52"))
			kit.box(Vector3(0, 1.1, -0.38), Vector3(0.94, 0.36, 0.08), CREAM.darkened(0.05))
			kit.box(Vector3(0, 0.42, 0.41), Vector3(0.7, 0.42, 0.04), Color("#3a3a3e"))
			kit.box(Vector3(0, 0.4, 0.435), Vector3(0.5, 0.24, 0.02), Color("#ff9a3c"))
			kit.capsule(Vector3(0, 0.67, 0.46), 0.022, 0.6, STEEL, Vector3(0, 0, PI / 2.0), 10)
			for i in 4:
				kit.tube(Vector3(-0.3 + i * 0.2, 0.8, 0.41), 0.045, 0.045, 0.05, Color("#c4483a"), Vector3(PI / 2.0, 0, 0), 14)
			for x: float in [-0.23, 0.23]:
				for z: float in [-0.18, 0.2]:
					kit.ring(Vector3(x, 0.955, z), 0.13, 0.02, Color("#26262a"), Vector3.ZERO, 18)
			kit.tube(Vector3(0.23, 1.05, 0.2), 0.17, 0.18, 0.17, Color("#d9574a"), Vector3.ZERO, 22)
			kit.ball(Vector3(0.23, 1.14, 0.2), Vector3(0.36, 0.08, 0.36), Color("#e87a6a"), 18)
			kit.ball(Vector3(0.23, 1.2, 0.2), Vector3.ONE * 0.07, Color("#33241a"), 10)
			kit.tube(Vector3(-0.23, 0.99, -0.16), 0.15, 0.18, 0.07, Color("#33363c"), Vector3.ZERO, 20)
			kit.capsule(Vector3(-0.23, 1.0, 0.1), 0.02, 0.3, DARK, Vector3(PI / 2.0, 0, 0), 8)
		"sink":
			kit.box(Vector3(0, 0.43, 0), Vector3(1.86, 0.8, 0.74), Color("#8fb8a8", MeshKit.WOODEN))
			kit.box(Vector3(0, 0.05, -0.02), Vector3(1.8, 0.1, 0.68), DARK)
			kit.box(Vector3(0, 0.88, 0), Vector3(1.94, 0.08, 0.84), Color("#f3ead8", MeshKit.STONY))
			for i in 3:
				kit.box(Vector3(-0.6 + i * 0.6, 0.45, 0.38), Vector3(0.54, 0.62, 0.04), Color("#a3cbbb", MeshKit.WOODEN))
				kit.ball(Vector3(-0.6 + i * 0.6 + 0.18, 0.62, 0.42), Vector3.ONE * 0.065, GOLD, 10)
			kit.box(Vector3(-0.35, 0.925, 0.03), Vector3(0.76, 0.03, 0.54), STEEL)
			kit.box(Vector3(-0.35, 0.935, 0.03), Vector3(0.64, 0.025, 0.42), Color("#6fb9d6"))
			kit.tube(Vector3(-0.35, 1.08, -0.28), 0.03, 0.025, 0.32, STEEL, Vector3.ZERO, 10)
			kit.capsule(Vector3(-0.35, 1.23, -0.17), 0.025, 0.26, STEEL, Vector3(PI / 2.0, 0, 0), 10)
			for x: float in [-0.5, -0.2]:
				kit.ball(Vector3(x, 0.98, -0.28), Vector3(0.09, 0.08, 0.09), [Color("#d9574a"), Color("#3f8fd2")][int(x > -0.3)], 10)
			for i in 4:
				kit.tube(Vector3(0.32 + i * 0.09, 1.04, 0.0), 0.15, 0.15, 0.02, Color("#fffaf0") if i % 2 else Color("#8fc3e0"), Vector3(0, 0, 1.35), 20)
			kit.box(Vector3(0.46, 0.94, 0), Vector3(0.5, 0.04, 0.34), WOOD)
			kit.tube(Vector3(0.8, 1.0, -0.16), 0.055, 0.05, 0.18, Color("#7ac36a"), Vector3.ZERO, 12)
			kit.tube(Vector3(0.8, 1.12, -0.16), 0.02, 0.02, 0.08, Color.WHITE, Vector3.ZERO, 8)
		"fridge":
			kit.box(Vector3(0, 0.95, 0), Vector3(0.86, 1.8, 0.76), Color("#8ecbd4"))
			kit.box(Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 0.7), Color("#3a3a3e"))
			kit.box(Vector3(0, 0.7, 0.4), Vector3(0.82, 1.14, 0.07), Color("#a4dbe2"))
			kit.box(Vector3(0, 1.57, 0.4), Vector3(0.82, 0.5, 0.07), Color("#a4dbe2"))
			for spot: Array in [[1.0, 0.36], [1.5, 0.24]]:
				kit.capsule(Vector3(-0.31, spot[0], 0.47), 0.025, spot[1], STEEL, Vector3.ZERO, 10)
			# Magnets, and a drawing by a small artist.
			kit.box(Vector3(0.12, 0.95, 0.44), Vector3(0.3, 0.24, 0.012), Color("#fffaf0"), Vector3(0, 0, 0.06))
			kit.ball(Vector3(0.06, 0.95, 0.45), Vector3(0.1, 0.1, 0.015), Color("#f0b63a"), 10)
			kit.box(Vector3(0.18, 0.9, 0.45), Vector3(0.12, 0.05, 0.012), Color("#5faa4c"))
			kit.ball(Vector3(0.12, 1.07, 0.45), Vector3(0.06, 0.06, 0.03), Color("#e2382c"), 8)
			kit.ball(Vector3(0.24, 1.55, 0.45), Vector3(0.09, 0.09, 0.03), Color("#f4cf3e"), 10)
			kit.box(Vector3(0.05, 1.93, 0.02), Vector3(0.44, 0.16, 0.34), PALE)
			kit.ball(Vector3(0.0, 2.02, 0.04), Vector3(0.22, 0.14, 0.18), Color("#e8a95c"), 12)
			kit.ball(Vector3(0.16, 2.02, 0.0), Vector3(0.2, 0.13, 0.18), Color("#d9934a"), 12)
		"trophy_case":
			_cabinet(kit, 1.86, 1.8, DARK)
			kit.box(Vector3(0, 1.86, 0), Vector3(1.98, 0.1, 0.6), DARK.lightened(0.12))
			kit.prism(Vector3(0, 2.0, 0.1), Vector3(0.9, 0.22, 0.1), DARK.lightened(0.16))
			kit.ball(Vector3(0, 1.98, 0.17), Vector3(0.14, 0.14, 0.05), GOLD, 14)
			kit.box(Vector3(0, 0.95, -0.17), Vector3(1.7, 1.6, 0.03), Color("#8c2f3a", MeshKit.CLOTH))
			for y in CASE_SHELVES:
				kit.box(Vector3(0, y - 0.03, 0.02), Vector3(1.72, 0.05, 0.42), WOOD.lightened(0.05))
				kit.box(Vector3(0, y - 0.03, 0.235), Vector3(1.72, 0.05, 0.02), GOLD)
		"aquarium":
			_legs(kit, Vector2(0.82, 0.24), 0.55, 0.12, DARK)
			kit.box(Vector3(0, 0.3, 0), Vector3(1.7, 0.42, 0.52), WOOD)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.42, 0.3, 0.265), Vector3(0.76, 0.32, 0.03), WOOD.lightened(0.1))
				kit.ball(Vector3(side * 0.12, 0.3, 0.3), Vector3.ONE * 0.06, GOLD, 8)
			kit.box(Vector3(0, 0.56, 0), Vector3(1.86, 0.08, 0.66), DARK)
			kit.box(Vector3(0, 0.93, -0.22), Vector3(1.7, 0.68, 0.04), Color("#3a9cc8"))
			kit.box(Vector3(0, 0.64, 0), Vector3(1.7, 0.1, 0.5), Color("#ecd49a", MeshKit.STONY))
			for i in 9:
				kit.ball(Vector3(-0.76 + i * 0.19, 0.71, 0.1 * sin(i * 2.0)), Vector3(0.13, 0.1, 0.12), [Color("#e88ab0"), Color("#8fc3e0"), Color("#f4cf3e")][i % 3], 8)
			for i in 7:
				var at := Vector3([-0.72, -0.6, -0.5, 0.42, 0.55, 0.66, 0.76][i], 0.68, -0.1)
				kit.leaf(at, Vector3(0.05 * sin(i * 2.0), 0.36 + 0.08 * (i % 3), 0), 0.09, Color("#3f9a4c").lightened(0.08 * (i % 3)))
			for fish: Array in [[-0.28, 0.98, "#ff8a2c", 1.0], [0.2, 1.1, "#f4cf3e", -1.0], [0.1, 0.84, "#e2574c", 1.0]]:
				var at := Vector3(fish[0], fish[1], 0.04)
				kit.ball(at, Vector3(0.22, 0.13, 0.08), Color(fish[2] as String), 14)
				kit.prism(at - Vector3(fish[3] * 0.13, 0, 0), Vector3(0.13, 0.1, 0.03), Color(fish[2] as String).darkened(0.1), Vector3(0, 0, fish[3] * -PI / 2.0))
				kit.ball(at + Vector3(fish[3] * 0.065, 0.015, 0.035), Vector3.ONE * 0.03, Color("#1c1c20"), 7)
				kit.box(at + Vector3(fish[3] * 0.02, 0, 0.035), Vector3(0.022, 0.1, 0.012), Color.WHITE)
			for x: float in [-0.86, 0.86]:
				for z: float in [-0.24, 0.24]:
					kit.box(Vector3(x, 0.94, z), Vector3(0.05, 0.76, 0.05), Color("#3a3a3e"))
			for z: float in [-0.24, 0.24]:
				kit.box(Vector3(0, 1.31, z), Vector3(1.77, 0.06, 0.06), Color("#3a3a3e"))
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.86, 1.31, 0), Vector3(0.06, 0.06, 0.5), Color("#3a3a3e"))
		"television":
			_legs(kit, Vector2(0.8, 0.22), 0.16, 0.08, DARK)
			kit.box(Vector3(0, 0.35, 0), Vector3(1.86, 0.4, 0.56), PALE)
			for i in 3:
				kit.box(Vector3(-0.58 + i * 0.58, 0.35, 0.285), Vector3(0.52, 0.3, 0.03), PALE.lightened(0.1))
				kit.ball(Vector3(-0.58 + i * 0.58, 0.35, 0.315), Vector3.ONE * 0.06, GOLD, 8)
			kit.box(Vector3(0, 0.6, -0.02), Vector3(0.5, 0.06, 0.24), Color("#2b2b30"))
			kit.box(Vector3(0, 1.08, -0.04), Vector3(1.46, 0.88, 0.09), Color("#2b2b30"))
			# A farm show is on.
			kit.box(Vector3(0, 1.17, 0.012), Vector3(1.34, 0.58, 0.012), Color("#8fd4f2"))
			kit.box(Vector3(0, 0.8, 0.014), Vector3(1.34, 0.2, 0.014), Color("#6fb84a"))
			kit.ball(Vector3(0.44, 1.3, 0.02), Vector3(0.2, 0.2, 0.014), Color("#ffd23c"), 16)
			for cloud: Array in [[-0.4, 1.32], [-0.28, 1.35], [-0.18, 1.31]]:
				kit.ball(Vector3(cloud[0], cloud[1], 0.02), Vector3(0.18, 0.1, 0.014), Color.WHITE, 12)
			kit.box(Vector3(-0.3, 0.95, 0.026), Vector3(0.26, 0.2, 0.014), Color("#fff3da"))
			kit.prism(Vector3(-0.3, 1.11, 0.026), Vector3(0.36, 0.14, 0.014), Color("#d9574a"))
			kit.ball(Vector3(0.22, 0.95, 0.028), Vector3(0.22, 0.24, 0.014), Color("#3f8a35"), 14)
			kit.box(Vector3(0.22, 0.82, 0.026), Vector3(0.04, 0.12, 0.014), Color("#7a4d32"))
		"fireplace":
			var brick := Color("#b8604a")
			kit.box(Vector3(0, 0.05, 0.08), Vector3(1.92, 0.1, 0.8), Color("#9b958a", MeshKit.STONY))
			for side: float in [-1.0, 1.0]:
				for row in 6:
					kit.box(Vector3(side * 0.68, 0.18 + row * 0.16, -0.08), Vector3(0.44 - 0.03 * (row % 2), 0.145, 0.6), brick.darkened(0.12 * fposmod(row * 0.37 + side, 1.0)))
			for i in 5:
				kit.box(Vector3(-0.72 + i * 0.36, 1.13, -0.08), Vector3(0.34, 0.15, 0.6), brick.lightened(0.05 * (i % 3)))
			kit.box(Vector3(0, 0.55, -0.32), Vector3(1.0, 1.0, 0.08), Color("#33241f"))
			kit.box(Vector3(0, 1.25, -0.04), Vector3(1.96, 0.1, 0.72), DARK.lightened(0.05))
			for row in 5:
				kit.box(Vector3(0, 1.38 + row * 0.16, -0.2), Vector3(1.2 - 0.04 * (row % 2), 0.145, 0.36), brick.darkened(0.06 * (row % 3)))
			for i in 3:
				kit.tube(Vector3(-0.1 + i * 0.1, 0.17 + 0.08 * (i % 2), 0.02), 0.07, 0.07, 0.62, DARK, Vector3(0, 0.3 * (i - 1), PI / 2.0), 12)
			for flame: Array in [[0.0, 0.62, 0.3, "#ff8a2c"], [-0.17, 0.46, 0.22, "#ff9f3c"], [0.18, 0.48, 0.22, "#ff9f3c"], [0.0, 0.42, 0.18, "#ffe06a"], [-0.12, 0.34, 0.12, "#fff0a0"], [0.13, 0.35, 0.12, "#fff0a0"]]:
				var tall: float = flame[1]
				kit.tube(Vector3(flame[0], 0.24 + tall / 2.0, 0.08 + 0.3 * (0.62 - tall)), flame[2] * 0.5, 0.0, tall, Color(flame[3] as String), Vector3.ZERO, 12)
				kit.ball(Vector3(flame[0], 0.26, 0.08 + 0.3 * (0.62 - tall)), Vector3(flame[2], 0.18, flame[2]), Color(flame[3] as String), 12)
			for side: float in [-1.0, 1.0]:
				kit.tube(Vector3(side * 0.74, 1.4, 0.1), 0.045, 0.045, 0.2, CREAM, Vector3.ZERO, 12)
				kit.ball(Vector3(side * 0.74, 1.55, 0.1), Vector3(0.05, 0.1, 0.05), Color("#ffb13c"), 8)
			kit.tube(Vector3(0, 1.55, 0.04), 0.17, 0.17, 0.06, GOLD, Vector3(PI / 2.0, 0, 0), 24)
			kit.tube(Vector3(0, 1.55, 0.075), 0.14, 0.14, 0.02, CREAM, Vector3(PI / 2.0, 0, 0), 24)
			kit.box(Vector3(0, 1.59, 0.095), Vector3(0.018, 0.09, 0.01), Color("#222222"))
			kit.box(Vector3(0.03, 1.55, 0.095), Vector3(0.07, 0.018, 0.01), Color("#222222"))
		"piano":
			var black := Color("#5a2c22")
			kit.box(Vector3(0, 0.65, -0.24), Vector3(1.8, 1.24, 0.38), black)
			kit.box(Vector3(0, 1.3, -0.22), Vector3(1.9, 0.07, 0.48), black.lightened(0.12))
			kit.box(Vector3(0, 0.62, 0.1), Vector3(1.8, 0.14, 0.4), black.lightened(0.05))
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.86, 0.36, 0.2), Vector3(0.1, 0.7, 0.12), black.lightened(0.08))
				kit.box(Vector3(side * 0.86, 0.74, 0.1), Vector3(0.1, 0.12, 0.42), black.lightened(0.1))
				kit.box(Vector3(side * 0.48, 1.0, -0.04), Vector3(0.52, 0.34, 0.02), black.lightened(0.1))
			for i in 21:
				kit.box(Vector3(-0.77 + i * 0.077, 0.71, 0.14), Vector3(0.07, 0.04, 0.28), Color("#fffaf0"))
				if i % 7 in [0, 1, 3, 4, 5] and i < 20:
					kit.box(Vector3(-0.73 + i * 0.077, 0.745, 0.08), Vector3(0.042, 0.05, 0.16), Color("#1c1c20"))
			kit.box(Vector3(0, 0.98, -0.02), Vector3(0.44, 0.3, 0.02), Color("#fffaf0"), Vector3(-0.2, 0, 0))
			for i in 4:
				kit.box(Vector3(0, 0.89 + i * 0.06, 0.005 - 0.012 * i), Vector3(0.36, 0.01, 0.01), Color("#33363c"), Vector3(-0.2, 0, 0))
			for x: float in [-0.12, 0.12]:
				kit.ball(Vector3(x, 0.08, 0.02), Vector3(0.09, 0.03, 0.16), GOLD, 10)
			kit.tube(Vector3(0.66, 1.42, -0.2), 0.05, 0.07, 0.17, Color("#8fc3e0"), Vector3.ZERO, 14)
			for i in 5:
				kit.ball(Vector3(0.66 + cos(i * 1.26) * 0.07, 1.58, -0.2 + sin(i * 1.26) * 0.07), Vector3.ONE * 0.11, Color("#e8577a").lightened(0.1 * (i % 3)), 9)

		"toilet":
			kit.box(Vector3(0, 0.02, 0.06), Vector3(0.78, 0.04, 0.72), Color("#8cc8d8", MeshKit.CLOTH))
			kit.tube(Vector3(0, 0.17, 0.02), 0.19, 0.15, 0.28, PORCELAIN.darkened(0.04), Vector3.ZERO, 20)
			kit.ball(Vector3(0, 0.33, 0.06), Vector3(0.5, 0.34, 0.62), PORCELAIN, 22)
			kit.ball(Vector3(0, 0.44, 0.08), Vector3(0.5, 0.09, 0.62), PORCELAIN.lightened(0.3), 24)
			kit.ball(Vector3(0, 0.468, 0.1), Vector3(0.33, 0.06, 0.42), Color("#7cc4dc"), 20)
			kit.ball(Vector3(0, 0.72, -0.17), Vector3(0.48, 0.58, 0.08), OAK, 22, Vector3(-0.14, 0, 0))
			kit.box(Vector3(0, 0.66, -0.33), Vector3(0.56, 0.5, 0.22), PORCELAIN)
			kit.box(Vector3(0, 0.935, -0.33), Vector3(0.62, 0.07, 0.27), PORCELAIN.lightened(0.3))
			kit.tube(Vector3(0, 0.98, -0.33), 0.045, 0.045, 0.03, GOLD, Vector3.ZERO, 14)
			kit.capsule(Vector3(0.41, 0.62, -0.18), 0.018, 0.22, GOLD, Vector3(PI / 2.0, 0, 0), 8)
			kit.tube(Vector3(0.41, 0.56, -0.1), 0.085, 0.085, 0.13, Color("#fffdf6", MeshKit.CLOTH), Vector3(PI / 2.0, 0, 0), 18)
		"shower":
			kit.box(Vector3(0, 0.06, 0), Vector3(0.94, 0.12, 0.92), PORCELAIN)
			kit.box(Vector3(0, 0.125, 0.02), Vector3(0.78, 0.02, 0.74), Color("#a9dcea"))
			kit.tube(Vector3(0, 0.14, 0.05), 0.06, 0.06, 0.015, STEEL, Vector3.ZERO, 14)
			_wall_tiles(kit, Vector3(0, 0.12, -0.44), Vector2(0.94, 2.0), 4, 8)
			kit.capsule(Vector3(0, 1.45, -0.37), 0.02, 1.3, STEEL, Vector3.ZERO, 10)
			kit.capsule(Vector3(0, 2.06, -0.22), 0.02, 0.32, STEEL, Vector3(PI / 2.0, 0, 0), 10)
			kit.tube(Vector3(0, 2.0, -0.06), 0.15, 0.05, 0.07, STEEL.lightened(0.2), Vector3.ZERO, 20)
			for i in 7:
				kit.capsule(Vector3(sin(i * 0.9) * 0.1, 1.72 - 0.09 * (i % 3), -0.06 + cos(i * 0.9) * 0.1), 0.01, 0.24, Color("#c8effa"), Vector3.ZERO, 6)
			for side: float in [-0.1, 0.1]:
				kit.ball(Vector3(side, 1.02, -0.36), Vector3.ONE * 0.09, Color("#d9574a") if side < 0 else Color("#3f8fd2"), 12)
			for x: float in [-0.45, 0.45]:
				kit.tube(Vector3(x, 1.1, 0.42), 0.02, 0.02, 2.0, STEEL, Vector3.ZERO, 10)
			kit.capsule(Vector3(0, 2.1, 0.42), 0.022, 0.96, STEEL, Vector3(0, 0, PI / 2.0), 10)
			for i in 6:  # the curtain is drawn to one side
				kit.capsule(Vector3(-0.41 + i * 0.075, 1.15, 0.42), 0.055, 1.84, Color("#f2a0b8" if i % 2 else "#ffe3ea", MeshKit.CLOTH), Vector3.ZERO, 10)
		"bathtub":
			kit.box(Vector3(0, 0.1, 0), Vector3(1.6, 0.12, 0.6), PORCELAIN.darkened(0.12))
			for x: float in [-0.66, 0.66]:
				for z: float in [-0.25, 0.25]:
					kit.ball(Vector3(x, 0.07, z), Vector3(0.16, 0.16, 0.16), GOLD, 12)
			kit.capsule(Vector3(0, 0.36, 0), 0.38, 1.84, PORCELAIN, Vector3(0, 0, PI / 2.0), 24)
			kit.box(Vector3(0, 0.6, 0), Vector3(1.86, 0.1, 0.86), PORCELAIN.lightened(0.3))
			kit.box(Vector3(0, 0.64, 0), Vector3(1.62, 0.05, 0.64), Color("#7cc9e2"))
			for i in 13:
				var way := i * 2.4
				kit.ball(Vector3(-0.3 + cos(way) * 0.045 * i, 0.68, sin(way) * 0.02 * i), Vector3.ONE * (0.13 + 0.05 * (i % 3)), Color("#ffffff").darkened(0.03 * (i % 2)), 10)
			kit.tube(Vector3(0.82, 0.78, 0), 0.03, 0.025, 0.28, GOLD, Vector3.ZERO, 10)
			kit.capsule(Vector3(0.74, 0.92, 0), 0.026, 0.22, GOLD, Vector3(0, 0, PI / 2.0), 10)
			for z: float in [-0.14, 0.14]:
				kit.ball(Vector3(0.84, 0.7, z), Vector3.ONE * 0.1, GOLD, 10)
			kit.ball(Vector3(0.28, 0.73, 0.12), Vector3(0.2, 0.14, 0.15), Color("#ffd23c"), 14)  # a duck
			kit.ball(Vector3(0.35, 0.83, 0.12), Vector3.ONE * 0.12, Color("#ffd23c"), 12)
			kit.ball(Vector3(0.42, 0.82, 0.12), Vector3(0.07, 0.03, 0.06), Color("#f0803a"), 8)
			kit.box(Vector3(-0.5, 0.62, 0.44), Vector3(0.4, 0.34, 0.04), Color("#8cc37a", MeshKit.CLOTH))
		"washbasin":
			kit.box(Vector3(0, 0.36, -0.05), Vector3(0.78, 0.66, 0.62), Color("#7fb0c4", MeshKit.WOODEN))
			kit.box(Vector3(0, 0.04, -0.07), Vector3(0.7, 0.08, 0.54), DARK)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(side * 0.19, 0.37, 0.27), Vector3(0.34, 0.54, 0.03), Color("#96c6d8", MeshKit.WOODEN))
				kit.ball(Vector3(side * 0.06, 0.42, 0.3), Vector3.ONE * 0.05, GOLD, 10)
			kit.box(Vector3(0, 0.73, -0.04), Vector3(0.88, 0.07, 0.72), PORCELAIN.lightened(0.2))
			kit.ball(Vector3(0, 0.78, 0.02), Vector3(0.6, 0.14, 0.48), PORCELAIN, 22)
			kit.ball(Vector3(0, 0.825, 0.02), Vector3(0.48, 0.07, 0.36), Color("#8fd0e4"), 20)
			kit.tube(Vector3(0, 0.92, -0.26), 0.025, 0.02, 0.26, STEEL, Vector3.ZERO, 10)
			kit.capsule(Vector3(0, 1.04, -0.18), 0.022, 0.2, STEEL, Vector3(PI / 2.0, 0, 0), 10)
			kit.tube(Vector3(0.32, 0.85, -0.12), 0.05, 0.045, 0.16, Color("#e88ab0"), Vector3.ZERO, 12)
			kit.tube(Vector3(-0.32, 0.83, -0.12), 0.05, 0.05, 0.12, Color("#fffaf0"), Vector3.ZERO, 12)
			for i in 2:
				kit.capsule(Vector3(-0.34 + i * 0.04, 0.93, -0.12), 0.012, 0.2, [Color("#d9574a"), Color("#4a9ad0")][i], Vector3(0, 0, 0.25 - i * 0.5), 8)
			kit.tube(Vector3(0, 1.42, -0.4), 0.34, 0.34, 0.05, GOLD, Vector3(PI / 2.0, 0, 0), 30)
			kit.tube(Vector3(0, 1.42, -0.38), 0.3, 0.3, 0.04, Color("#c4e9f4"), Vector3(PI / 2.0, 0, 0), 30)
			kit.box(Vector3(-0.08, 1.46, -0.357), Vector3(0.05, 0.3, 0.004), Color("#ffffff"), Vector3(0, 0, -0.6))
		"bath_tiles":
			for x in 6:
				for z in 6:
					kit.box(Vector3(-0.825 + x * 0.33, 0.012, -0.825 + z * 0.33), Vector3(0.318, 0.026, 0.318), Color("#f7fbfb") if (x + z) % 2 else Color("#8fcbdc"))


## White and blue tiles on a wall, that looks south.
static func _wall_tiles(kit: MeshKit, low: Vector3, size: Vector2, across: int, up: int) -> void:
	kit.box(low + Vector3(0, size.y / 2.0, 0), Vector3(size.x, size.y, 0.05), Color("#d5e4e6"))
	var each := Vector2(size.x / across, size.y / up)
	for x in across:
		for y in up:
			kit.box(low + Vector3((x + 0.5) * each.x - size.x / 2.0, (y + 0.5) * each.y, 0.03), Vector3(each.x - 0.015, each.y - 0.015, 0.02), Color("#6fb6cc") if y == up - 2 else Color("#f7fbfb"))


## Sides, back, top and bottom of a cabinet with an open front, 0.5 deep.
static func _cabinet(kit: MeshKit, width: float, height: float, color: Color) -> void:
	kit.box(Vector3(0, height / 2.0, -0.21), Vector3(width, height, 0.06), color.darkened(0.18))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (width / 2.0 - 0.04), height / 2.0, 0), Vector3(0.08, height, 0.5), color)
	kit.box(Vector3(0, height, 0), Vector3(width + 0.08, 0.08, 0.54), color.lightened(0.08))
	kit.box(Vector3(0, 0.05, 0), Vector3(width, 0.1, 0.48), color.darkened(0.1))
