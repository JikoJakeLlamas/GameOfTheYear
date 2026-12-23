class_name TreeModels
extends RefCounted
## Fruit trees that players plant. One mesh per stage: sapling, young, grown, and grown with fruit.

const BARK := Color("#7a5230")


static func stages(kind: String) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for stage in 4:
		var kit := MeshKit.new()
		for i in 7:
			var angle := TAU * i / 7.0
			kit.ball(Vector3(cos(angle) * 0.36, 0.03, sin(angle) * 0.36), Vector3(0.24, 0.12, 0.2), Color("#9b8f80").darkened(0.08 * (i % 2)), 6)
		kit.tube(Vector3(0, 0.03, 0), 0.34, 0.3, 0.07, Color("#6b4226"))
		if stage == 0:
			_sapling(kit)
		else:
			_tree(kit, kind, 0.6 if stage == 1 else 1.0, stage == 3)
		meshes.append(kit.build())
	return meshes


static func _sapling(kit: MeshKit) -> void:
	kit.tube(Vector3(0, 0.24, 0), 0.035, 0.025, 0.4, BARK)
	for i in 5:
		var angle := i * 2.4
		kit.ball(Vector3(cos(angle) * 0.11, 0.3 + i * 0.05, sin(angle) * 0.11), Vector3(0.2, 0.07, 0.13), Color("#79c043") if i % 2 else Color("#4c9a35"), 6)


static func _tree(kit: MeshKit, kind: String, big: float, fruit: bool) -> void:
	match kind:
		"mango":
			kit.tube(Vector3(0, 0.55 * big, 0), 0.17 * big, 0.12 * big, 1.1 * big, BARK)
			_crown(kit, Vector3(0, 1.55, 0) * big, 1.5 * big, 0.95 * big, Color("#3f7f34"))
			if fruit:
				_hang(kit, Vector3(0, 1.55, 0), 1.5, 0.95, 13, Vector3(0.24, 0.32, 0.22), Color("#ffb52e"), Color("#f2803a"))
		"calamansi":
			kit.tube(Vector3(0, 0.35 * big, 0), 0.09 * big, 0.07 * big, 0.7 * big, BARK)
			_crown(kit, Vector3(0, 0.98, 0) * big, 1.05 * big, 0.85 * big, Color("#4f9a3a"))
			if fruit:
				_hang(kit, Vector3(0, 0.98, 0), 1.05, 0.85, 13, Vector3.ONE * 0.17, Color("#a6d32f"), Color("#f4c22c"))
		"banana":
			kit.tube(Vector3(0, 0.6 * big, 0), 0.15 * big, 0.09 * big, 1.2 * big, Color("#9db35a"))
			for i in 8:
				var turn := TAU * i / 8.0 + 0.2
				_leaf(kit, Vector3(0, 1.2, 0) * big, turn, 1.0 * big, 0.3 * big, 0.5 if i % 2 else 0.85, Color("#6fb53c") if i % 2 else Color("#559c31"))
			if fruit:
				for row in 3:
					for i in 5:
						var angle := PI * (i - 2) / 6.0
						kit.ball(Vector3(sin(angle) * 0.2, 1.1 - row * 0.14, 0.2 + cos(angle) * 0.16), Vector3(0.09, 0.22, 0.1), Color("#ffd93c") if i % 2 else Color("#f5c52a"), 6)
				kit.ball(Vector3(0, 0.68, 0.3), Vector3(0.14, 0.22, 0.14), Color("#7d2f52"), 8)
		"coconut":
			for i in 6:
				var up := i / 5.0
				kit.tube(Vector3(0.22 * up * up, 0.2 + up * 1.75, 0) * big, (0.14 - 0.05 * up) * big, (0.12 - 0.05 * up) * big, 0.4 * big, Color("#a58560").darkened(0.1 * (i % 2)))
			var top := Vector3(0.22, 2.15, 0) * big
			for i in 9:
				_leaf(kit, top, TAU * i / 9.0, 1.15 * big, 0.2 * big, 0.35 if i % 2 else 0.8, Color("#5da63a") if i % 2 else Color("#458a30"))
			if fruit:
				for i in 5:
					var angle := TAU * i / 5.0
					kit.ball(top + Vector3(cos(angle) * 0.19, -0.16, sin(angle) * 0.19), Vector3.ONE * 0.25, Color("#7a4d28") if i % 2 else Color("#8fae3c"), 9)


static func _crown(kit: MeshKit, middle: Vector3, wide: float, tall: float, leaf: Color) -> void:
	kit.ball(middle, Vector3(wide, tall, wide), leaf.darkened(0.15), 10)
	for i in 6:
		var angle := TAU * i / 6.0
		kit.ball(middle + Vector3(cos(angle) * wide * 0.34, tall * (0.02 + 0.12 * (i % 2)), sin(angle) * wide * 0.34), Vector3(wide * 0.55, tall * 0.62, wide * 0.55), leaf.lightened(0.05 * (i % 3)), 8)
	kit.ball(middle + Vector3(0, tall * 0.36, 0), Vector3(wide * 0.6, tall * 0.5, wide * 0.6), leaf.lightened(0.14), 8)


## Fruit on the outside of the crown, on the side of the camera: in front and above.
static func _hang(kit: MeshKit, middle: Vector3, wide: float, tall: float, count: int, size: Vector3, one: Color, other: Color) -> void:
	for i in count:
		var angle := lerpf(-0.4, PI + 0.4, i / (count - 1.0))
		var up: float = [0.05, 0.75, 0.4][i % 3]
		var out := wide * 0.6 * cos(up)
		kit.ball(middle + Vector3(cos(angle) * out, tall * 0.62 * sin(up), sin(angle) * out), size, one if i % 3 else other, 8)


## A long leaf that bends down: two flat pieces.
static func _leaf(kit: MeshKit, root: Vector3, turn: float, length: float, width: float, droop: float, color: Color) -> void:
	var out := Vector3(cos(turn), 0, -sin(turn))
	var first := length * 0.55
	var bend := root + out * first * 0.92 + Vector3(0, first * 0.35, 0)
	kit.box((root + bend) / 2.0, Vector3(first * 1.04, 0.035, width), color, Vector3(0, turn, 0.36))
	var tip := bend + out * length * 0.45 * cos(droop) - Vector3(0, length * 0.45 * sin(droop), 0)
	kit.box((bend + tip) / 2.0, Vector3(length * 0.48, 0.03, width * 0.72), color.lightened(0.06), Vector3(0, turn, -droop))
