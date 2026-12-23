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
		for i in 6:
			var angle := i * 2.4 + 0.5
			kit.leaf(Vector3(cos(angle) * 0.25, 0.05, sin(angle) * 0.25), Vector3(cos(angle) * 0.07, 0.13, sin(angle) * 0.07), 0.05, Color("#6fae3a").lightened(0.06 * (i % 3)))
		if stage == 0:
			_sapling(kit)
		else:
			_tree(kit, kind, 0.6 if stage == 1 else 1.0, stage == 3)
		meshes.append(kit.build())
	return meshes


static func _sapling(kit: MeshKit) -> void:
	kit.tube(Vector3(0.09, 0.3, 0), 0.02, 0.02, 0.6, Color("#c79a5c"), Vector3.ZERO, 5)
	kit.ring(Vector3(0.045, 0.36, 0), 0.06, 0.012, Color("#e2574c"), Vector3.ZERO, 8)
	kit.tube(Vector3(0, 0.27, 0), 0.03, 0.02, 0.46, BARK, Vector3.ZERO, 6)
	for i in 11:
		var angle := i * 2.4
		kit.leaf(Vector3(0, 0.22 + i * 0.03, 0), Vector3(cos(angle) * 0.2, 0.07, sin(angle) * 0.2), 0.12, Color("#79c043") if i % 2 else Color("#4c9a35"))


static func _tree(kit: MeshKit, kind: String, big: float, fruit: bool) -> void:
	match kind:
		"mango":
			kit.tube(Vector3(0, 0.55 * big, 0), 0.17 * big, 0.12 * big, 1.1 * big, BARK)
			_crown(kit, Vector3(0, 1.55, 0) * big, 1.5 * big, 0.95 * big, Color("#46892c"))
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
	kit.ball(middle, Vector3(wide, tall, wide), leaf.darkened(0.2), 9)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.3
		var at := middle + Vector3(cos(angle) * wide * 0.3, tall * (0.02 + 0.1 * (i % 2)), sin(angle) * wide * 0.3)
		kit.ball(at, Vector3(wide * 0.56, tall * 0.62, wide * 0.56), MeshKit.brighter(leaf, 0.08 * (i % 3)), 7)
		kit.leaves(at, Vector3(wide * 0.56, tall * 0.62, wide * 0.56), 16, wide * 0.15, MeshKit.brighter(leaf, 0.2), -0.5)
	var top := middle + Vector3(0, tall * 0.32, 0)
	kit.ball(top, Vector3(wide * 0.62, tall * 0.52, wide * 0.62), MeshKit.brighter(leaf, 0.22), 8)
	kit.leaves(top, Vector3(wide * 0.62, tall * 0.52, wide * 0.62), 30, wide * 0.15, MeshKit.brighter(leaf, 0.35), 0.0)


## Fruit on the outside of the crown, on the side of the camera: in front and above.
static func _hang(kit: MeshKit, middle: Vector3, wide: float, tall: float, count: int, size: Vector3, one: Color, other: Color) -> void:
	for i in count:
		var angle := lerpf(-0.4, PI + 0.4, i / (count - 1.0))
		var up: float = [0.05, 0.75, 0.4][i % 3]
		var out := wide * 0.6 * cos(up)
		kit.ball(middle + Vector3(cos(angle) * out, tall * 0.62 * sin(up), sin(angle) * out), size, one if i % 3 else other, 8)


## A long palm leaf: a bending rib with narrow leaflets on both sides.
static func _leaf(kit: MeshKit, root: Vector3, turn: float, length: float, width: float, droop: float, color: Color) -> void:
	var out := Vector3(cos(turn), 0, -sin(turn))
	var across := Vector3(-out.z, 0, out.x)
	var whole := width > length * 0.25  # banana leaves are one piece
	var last := root
	var parts := 7
	for i in range(1, parts + 1):
		var p := i / float(parts)
		var at := root + out * length * p * (1.0 - 0.18 * p * droop) + Vector3(0, length * (0.55 * p - (0.55 + 0.6 * droop) * p * p), 0)
		var along := at - last
		if whole:
			var broad := width * 1.5 * sin(PI * minf(0.98, 0.18 + 0.8 * p))
			for side: float in [-1.0, 1.0]:
				kit.leaf(last - along * 0.2, along * 1.35 + across * side * broad * 0.42, broad * 0.62, color.lightened(0.05 * (i % 2)))
		else:
			kit.leaf(last, along * 1.1, 0.045, color.darkened(0.15))
			for side: float in [-1.0, 1.0]:
				var reach := width * 1.35 * sin(PI * minf(0.95, 0.22 + 0.72 * p))
				kit.leaf(last + along * 0.5, across * side * reach + along * 0.9 + Vector3(0, -0.07, 0), 0.085, color.lightened(0.06 * (i % 2)))
				kit.leaf(at, across * side * reach * 0.92 + along * 0.9 + Vector3(0, -0.08, 0), 0.085, color)
		last = at
