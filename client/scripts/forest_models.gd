class_name ForestModels
## What can be gathered in the forest, and how the place looks after that.

const LEAF := Color("#4c9a35")
const BARK := Color("#8a5c38", MeshKit.BARK)
const CUT := Color("#ecca92")


static func mesh(part: String) -> ArrayMesh:
	var kit := MeshKit.new()
	match part:
		"wood":
			for log: Array in [[Vector3(-0.02, 0.1, 0.12), 0.1, 0.95, 0.1], [Vector3(0.03, 0.09, -0.12), 0.09, 0.85, -0.12], [Vector3(0.0, 0.255, 0.0), 0.088, 0.9, 0.03]]:
				var turn := Vector3(0, log[3], PI / 2.0)
				var along := Basis(Vector3.UP, log[3]) * Vector3.RIGHT
				kit.tube(log[0], log[1], log[1] * 0.94, log[2], BARK.darkened(0.12 * absf(log[3] * 4.0)), turn, 14)
				for side: float in [-1.0, 1.0]:
					var face: Vector3 = log[0] + along * side * log[2] * 0.5
					kit.tube(face, log[1] * 0.86, log[1] * 0.86, 0.02, CUT, turn, 14)
					kit.tube(face, log[1] * 0.5, log[1] * 0.5, 0.026, CUT.darkened(0.16), turn, 12)
					kit.tube(face, log[1] * 0.3, log[1] * 0.3, 0.03, CUT, turn, 10)
			kit.pipe(Vector3(0.2, 0.3, 0.02), Vector3(0.36, 0.46, 0.06), 0.022, BARK)
			for i in 3:
				kit.leaf(Vector3(0.35, 0.45, 0.06), Vector3(0.12 * cos(i * 2.0), 0.07, 0.12 * sin(i * 2.0)), 0.09, LEAF.lightened(0.08 * i))
			for i in 5:
				kit.ball(Vector3(-0.3 + i * 0.13, 0.335, 0.03 * (i % 2)), Vector3(0.12, 0.035, 0.09), Color("#6f9a3c", MeshKit.LEAFY), 8)  # moss
		"mushroom":
			_mushroom(kit, Vector3(0, 0, 0), 1.0, 0.05)
			_mushroom(kit, Vector3(0.22, 0, 0.1), 0.68, -0.18)
			_mushroom(kit, Vector3(-0.2, 0, 0.12), 0.55, 0.2)
			for i in 7:
				kit.leaf(Vector3(cos(i * 0.9) * 0.22, 0, sin(i * 0.9) * 0.18), Vector3(cos(i * 0.9) * 0.1, 0.13, sin(i * 0.9) * 0.1), 0.05, LEAF.lightened(0.07 * (i % 3)))
		"mushroom_picked":
			for i in 7:
				kit.leaf(Vector3(cos(i * 0.9) * 0.2, 0, sin(i * 0.9) * 0.16), Vector3(cos(i * 0.9) * 0.1, 0.12, sin(i * 0.9) * 0.1), 0.05, LEAF.lightened(0.07 * (i % 3)))
			kit.ball(Vector3(0.05, 0.02, 0.02), Vector3(0.09, 0.06, 0.09), Color("#f4e6cc"), 10)
		"wildflower":
			for i in 9:
				var turn := i * 2.4
				var foot := Vector3(cos(turn) * 0.05 * sqrt(i), 0, sin(turn) * 0.05 * sqrt(i))
				var top := foot * 2.2 + Vector3(0, 0.5 - 0.02 * i, 0)
				kit.pipe(foot, top, 0.011, LEAF.darkened(0.1))
				kit.leaf(foot.lerp(top, 0.35), Vector3(cos(turn + 1.0) * 0.14, 0.06, sin(turn + 1.0) * 0.14), 0.05, LEAF.lightened(0.08 * (i % 3)))
				_flower(kit, top, 0.1, [Color("#8f6be0"), Color("#ffd23c"), Color("#f07fb4")][i % 3])
		"wildflower_picked", "wood_picked":
			for i in 8:
				var turn := i * 2.4
				kit.leaf(Vector3(cos(turn) * 0.09, 0, sin(turn) * 0.09), Vector3(cos(turn) * 0.13, 0.11, sin(turn) * 0.13), 0.05, LEAF.lightened(0.08 * (i % 3)))
		"berries", "berries_picked":
			kit.crown(Vector3(0, 0.33, 0), Vector3(0.95, 0.68, 0.85), Color("#4b8f3a"), 5, 9)
			if part == "berries":
				for i in 26:
					var turn := i * 2.4
					var up := 0.12 + 0.86 * fposmod(i * 0.37 + 0.1 * (i % 3), 1.0)
					var out := sqrt(1.0 - up * up)
					var at := Vector3(cos(turn) * out * 0.42, 0.31 + up * 0.33, sin(turn) * out * 0.38)
					kit.ball(at, Vector3.ONE * 0.1, Color("#3f4fb0") if i % 3 else Color("#6a4bc0"), 10)
					kit.ball(at + at.normalized() * 0.03 + Vector3(-0.012, 0.022, 0.015), Vector3.ONE * 0.026, Color("#cdd6ff"), 5)
		"tent":
			_tent(kit)
	return kit.build()


## A plump brown one with a pale foot.
static func _mushroom(kit: MeshKit, at: Vector3, big: float, lean: float) -> void:
	kit.tube(at + Vector3(0, 0.12, 0) * big, 0.085 * big, 0.06 * big, 0.24 * big, Color("#f6ead2"), Vector3(0, 0, lean), 14)
	kit.ball(at + Vector3(-lean * 0.25, 0.25, 0) * big, Vector3(0.36, 0.09, 0.36) * big, Color("#ecd3a4"), 18)
	kit.ball(at + Vector3(-lean * 0.25, 0.29, 0) * big, Vector3(0.42, 0.24, 0.42) * big, Color("#b86a32"), 20)
	kit.ball(at + Vector3(-lean * 0.25 - 0.05, 0.36, 0.05) * big, Vector3(0.18, 0.08, 0.16) * big, Color("#d99254"), 12)


static func _flower(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for i in 6:
		var angle := TAU * i / 6.0
		kit.leaf(at, Vector3(cos(angle), 0.35, sin(angle)) * size, size * 0.8, color.lightened(0.1 * (i % 2)))
	kit.ball(at + Vector3(0, size * 0.25, 0), Vector3(0.6, 0.45, 0.6) * size, Color("#ffd23c") if color != Color("#ffd23c") else Color("#b5651d"), 8)


## An orange tent with its door open, about three tiles wide and two deep.
static func _tent(kit: MeshKit) -> void:
	var cloth := Color("#e58a3c", MeshKit.CLOTH)
	var half := 1.25
	var high := 1.6
	for side: float in [-1.0, 1.0]:
		var slope := atan2(high, half)
		var middle := Vector3(side * half / 2.0, high / 2.0, 0)
		var long := Vector2(half, high).length()
		for i in 5:
			kit.box(middle + Vector3(0, 0, -0.72 + i * 0.36), Vector3(long, 0.04, 0.355), cloth if i % 2 else cloth.lightened(0.28), Vector3(0, 0, -side * slope))
		# The front flaps are tied back.
		kit.prism(Vector3(side * 0.82, 0.5, 0.88), Vector3(0.62, 1.0, 0.04), cloth.darkened(0.1), Vector3(0, -side * 0.4, 0))
		kit.pipe(Vector3(side * half, 0.02, 0.86), Vector3(side * 1.5, 0.02, 1.15), 0.014, Color("#efe4d2"))
		kit.tube(Vector3(side * 1.5, 0.07, 1.15), 0.03, 0.03, 0.16, Color("#9a6637"), Vector3.ZERO, 7)
	kit.prism(Vector3(0, high / 2.0, -0.86), Vector3(half * 2.0, high, 0.04), cloth.darkened(0.2))
	kit.prism(Vector3(0, high * 0.44, 0.5), Vector3(half * 1.7, high * 0.86, 0.03), Color("#3a2a20"))
	kit.capsule(Vector3(0, high + 0.02, 0), 0.04, 2.0, Color("#9a6637", MeshKit.WOODEN), Vector3(PI / 2.0, 0, 0), 10)
	# A bedroll by the door.
	kit.capsule(Vector3(0.05, 0.13, 0.78), 0.13, 0.7, Color("#3f8fd2", MeshKit.CLOTH), Vector3(0, 0, PI / 2.0), 16)
	for x: float in [-0.15, 0.25]:
		kit.ring(Vector3(x, 0.13, 0.78), 0.13, 0.018, Color("#33241a"), Vector3(0, 0, PI / 2.0), 16)
