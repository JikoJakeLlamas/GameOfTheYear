class_name CropModels
extends RefCounted
## One mesh per crop and growth stage: seed, sprout, growing, mature.

const LEAF := Color("#4c9a35")
const LIGHT := Color("#79c043")


static func stages(crop: String) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for stage in 4:
		var kit := MeshKit.new()
		_soil(kit)
		var spots: Array[Vector2] = [Vector2(-0.23, -0.24), Vector2(-0.23, 0.24), Vector2(0.23, -0.24), Vector2(0.23, 0.24)]
		if crop == "watermelon":
			spots = [Vector2.ZERO]  # it needs the whole tile
		for spot in spots:
			var first := kit.size_now()
			_plant(kit, crop, stage, Vector3(spot.x, 0.14, spot.y))
			if stage > 1:
				kit.swell(first, Vector3(spot.x, 0.14, spot.y), 1.45 if stage == 3 else 1.3)
		meshes.append(kit.build())
	return meshes


## A tile that is ready for planting.
static func soil() -> ArrayMesh:
	var kit := MeshKit.new()
	_soil(kit)
	return kit.build()


static func _soil(kit: MeshKit) -> void:
	kit.box(Vector3(0, 0.03, 0), Vector3(0.97, 0.12, 0.97), Color("#5f3a22", MeshKit.SCUFFED))
	for row: float in [-0.24, 0.24]:
		kit.capsule(Vector3(0, 0.075, row), 0.13, 0.92, Color("#8a5733", MeshKit.SCUFFED), Vector3(0, 0, PI / 2.0), 8)
	for i in 6:
		var angle := i * 2.4
		kit.ball(Vector3(cos(angle) * (0.2 + 0.04 * i), 0.1, 0.02 + sin(angle) * 0.42), Vector3(0.09, 0.07, 0.08), Color("#6d4428").lightened(0.07 * (i % 3)), 5)


static func _plant(kit: MeshKit, crop: String, stage: int, at: Vector3) -> void:
	var spin := at.x * 7.0 + at.z * 13.0  # so neighbours are not turned the same way
	if stage == 0:
		kit.ball(at + Vector3(0, 0.05, 0), Vector3(0.17, 0.06, 0.15), Color("#6d4428"), 6)
		for i in 3:
			kit.ball(at + Vector3(cos(i * 2.1) * 0.035, 0.08, sin(i * 2.1) * 0.035), Vector3(0.055, 0.045, 0.045), Color("#f0dfae"), 4)
		return
	at.y += 0.04
	if stage == 1:
		for i in 4:
			var angle := spin + TAU * i / 4.0
			kit.leaf(at, Vector3(cos(angle) * 0.11, 0.1 if i % 2 else 0.05, sin(angle) * 0.11), 0.085, LIGHT if i % 2 else LEAF)
		return
	var ripe := stage == 3
	var grown := 1.0 if ripe else 0.62
	match crop:
		"carrot":
			for i in 9:
				var angle := spin + i * 2.4
				var out := 0.17 if i % 3 else 0.07
				kit.leaf(at, Vector3(cos(angle) * out, (0.34 + 0.05 * (i % 3)) * grown, sin(angle) * out), 0.1 * grown, LIGHT if i % 2 else LEAF)
			if ripe:
				kit.tube(at + Vector3(0, 0.02, 0), 0.075, 0.095, 0.12, Color("#f28322"), Vector3.ZERO, 8)
				kit.ball(at + Vector3(0, 0.08, 0), Vector3(0.18, 0.06, 0.18), Color("#f59a3e"), 8)
		"corn":
			var tall := 0.98 * grown
			kit.tube(at + Vector3(0, tall / 2.0, 0), 0.032, 0.02, tall, LEAF.lightened(0.1), Vector3.ZERO, 5)
			for i in 6:
				var angle := spin + i * 2.4
				var root := at + Vector3(0, tall * (0.15 + 0.12 * i), 0)
				var bend := Vector3(cos(angle) * 0.17, 0.13, sin(angle) * 0.17) * (0.7 + 0.3 * grown)
				kit.leaf(root, bend, 0.09, LEAF)
				kit.leaf(root + bend * 0.9, Vector3(bend.x * 0.7, -0.09, bend.z * 0.7), 0.08, LIGHT)
			if ripe:
				for side: float in [-1.0, 1.0]:
					var cob := at + Vector3(side * 0.06, 0.5 + side * 0.08, 0.06)
					kit.ball(cob, Vector3(0.12, 0.27, 0.12), Color("#ffd23c", MeshKit.BARK), 8)
					kit.leaf(cob - Vector3(0, 0.12, 0), Vector3(side * 0.08, 0.2, 0.03), 0.12, LIGHT)
					kit.leaf(cob - Vector3(0, 0.12, 0), Vector3(-side * 0.04, 0.17, 0.08), 0.1, LIGHT.darkened(0.1))
					kit.leaf(cob + Vector3(0, 0.12, 0), Vector3(side * 0.03, 0.09, 0.03), 0.03, Color("#b5713c"))
				for i in 5:
					kit.leaf(at + Vector3(0, tall - 0.03, 0), Vector3(cos(i * 1.26) * 0.09, 0.16, sin(i * 1.26) * 0.09), 0.035, Color("#eccb74"))
		"cabbage":
			for i in 7:
				var angle := spin + TAU * i / 7.0
				kit.leaf(at + Vector3(0, 0.01, 0), Vector3(cos(angle) * 0.25, 0.1 + 0.03 * (i % 2), sin(angle) * 0.25) * grown, 0.24 * grown, Color("#5fae48").lightened(0.06 * (i % 2)))
				kit.leaf(at + Vector3(0, 0.018, 0), Vector3(cos(angle) * 0.23, 0.1 + 0.03 * (i % 2), sin(angle) * 0.23) * grown, 0.025, Color("#d3ecab"))  # its rib
			kit.ball(at + Vector3(0, 0.13, 0) * grown, Vector3(0.28, 0.25, 0.28) * grown, Color("#a5d96c"), 9)
			for i in 6:
				var angle := spin + TAU * i / 6.0 + 0.4
				kit.leaf(at + Vector3(cos(angle) * 0.12, 0.05, sin(angle) * 0.12) * grown, Vector3(-cos(angle) * 0.03, 0.2, -sin(angle) * 0.03) * grown, 0.2 * grown, Color("#bde58a").darkened(0.05 * (i % 2)))
		"eggplant":
			kit.tube(at + Vector3(0, 0.2, 0) * grown, 0.024, 0.016, 0.4 * grown, Color("#6d5a68"), Vector3.ZERO, 5)
			for i in 12:
				var angle := spin + i * 2.4
				var reach := Vector3(cos(angle) * 0.2, 0.05 - 0.004 * i, sin(angle) * 0.2) * grown
				var root := at + Vector3(cos(angle) * 0.03, 0.1 + 0.032 * i, sin(angle) * 0.03) * grown
				kit.leaf(root, reach, 0.17 * grown, Color("#5d9a4c") if i % 3 else Color("#80b562"))
				if i % 2:
					kit.leaf(root + Vector3(0, 0.006, 0), reach * 0.95, 0.016, Color("#a583b0"))  # its rib
			if ripe:
				for fruit: Vector3 in [Vector3(0.13, 0.2, 0.13), Vector3(-0.14, 0.24, 0.1), Vector3(0.01, 0.15, 0.18), Vector3(0.02, 0.24, -0.15)]:
					kit.ball(at + fruit - Vector3(0, 0.05, 0), Vector3(0.105, 0.17, 0.105), Color("#5b2a78"), 7)
					kit.ball(at + fruit + Vector3(0, 0.03, 0), Vector3(0.07, 0.15, 0.07), Color("#6c358c"), 5)
					kit.ball(at + fruit + Vector3(-0.022, -0.03, 0.04), Vector3(0.025, 0.09, 0.02), Color("#c9a3e0"), 4)  # shine
					kit.ball(at + fruit + Vector3(0, 0.1, 0), Vector3(0.08, 0.04, 0.08), Color("#6aa548"), 5)
			else:
				for i in 4:
					_flower(kit, at + Vector3(cos(i * 1.7) * 0.12, 0.2 + 0.05 * i, sin(i * 1.7) * 0.12 + 0.03), 0.05, Color("#b78ae0"))
		"rice":
			var green := Color("#79b63c")
			var straw := Color("#d9b548") if ripe else green
			for i in 19:
				var angle := spin + i * 2.4
				var lean := 0.04 + 0.13 * fposmod(i * 0.618, 1.0)
				var tall := (0.36 + 0.12 * fposmod(i * 0.37, 1.0)) * (1.0 if ripe else 0.75)
				var root := at + Vector3(cos(angle), 0, sin(angle)) * 0.07 * fposmod(i * 0.47, 1.0)
				kit.leaf(root, Vector3(cos(angle) * lean, tall, sin(angle) * lean), 0.04, straw.lerp(green, 0.35 * (i % 3)))
			if ripe:
				# Heavy ears that hang over.
				for i in 8:
					var angle := spin + i * 2.4
					var out := Vector3(cos(angle), 0, sin(angle))
					var bend := at + Vector3(0, 0.44 + 0.03 * (i % 3), 0) + out * 0.08
					kit.leaf(at, bend - at, 0.018, Color("#b9a043"))
					for k in 4:
						var along := k / 3.0
						kit.ball(bend + out * (0.01 + 0.085 * along) + Vector3(0, 0.02 - 0.12 * along * along, 0), Vector3(0.062, 0.056, 0.062) * (1.1 - 0.35 * along), Color("#f0c850") if k % 2 else Color("#dca838"), 4)
		"chili":
			kit.ball(at + Vector3(0, 0.2, 0) * grown, Vector3(0.2, 0.26, 0.2) * grown, LEAF.darkened(0.2), 6)
			for i in 18:
				var angle := spin + i * 2.4
				var root := at + Vector3(cos(angle) * 0.05, 0.05 + 0.021 * i, sin(angle) * 0.05) * grown
				kit.leaf(root, Vector3(cos(angle) * 0.15, 0.05, sin(angle) * 0.15) * grown, 0.08 * grown, Color("#3f8f3a") if i % 3 else Color("#69b548"))
			for i in 9 if ripe else 4:
				var angle := spin + i * 2.4 + 1.0
				var root := at + Vector3(cos(angle) * 0.11, 0.2 + 0.028 * i, sin(angle) * 0.11 + 0.02) * (1.0 if ripe else 0.7)
				if ripe:  # they point at the sky, like siling labuyo
					var lean := Vector3(sin(angle) * 0.3, 0, -cos(angle) * 0.3)
					var red := Color("#e8281e") if i % 4 else Color("#f59a2a")
					kit.tube(root + Vector3(0, 0.06, 0), 0.024, 0.004, 0.13, red, lean, 6)
					kit.ball(root, Vector3(0.052, 0.036, 0.052), Color("#5da23c"), 5)
				else:
					_flower(kit, root + Vector3(0, 0.05, 0), 0.04, Color("#fdfbf2"))
		"strawberry":
			for i in 8:
				var angle := spin + TAU * i / 8.0
				var out := Vector3(cos(angle), 0, sin(angle))
				var root := at + (out * 0.08 + Vector3(0, 0.1 + 0.05 * (i % 2), 0)) * grown
				kit.leaf(at, root - at, 0.02, Color("#8fbf5c"))
				for k in 3:  # three leaflets on each stalk
					var turn := angle + (k - 1) * 0.95
					kit.leaf(root, Vector3(cos(turn) * 0.11, 0.02, sin(turn) * 0.11) * grown, 0.1 * grown, Color("#3f9636") if (i + k) % 3 else Color("#6cbb46"))
			for i in 5 if ripe else 3:
				var angle := spin + TAU * i / 5.0 + 0.3
				var out := Vector3(cos(angle), 0, sin(angle))
				if ripe:
					var berry := at + out * 0.185 + Vector3(0, 0.1, 0)
					var first := kit.size_now()
					kit.leaf(at + Vector3(0, 0.12, 0), berry - at - Vector3(0, 0.07, 0), 0.014, Color("#8fbf5c"))
					kit.tube(berry - Vector3(0, 0.025, 0), 0.012, 0.055, 0.08, Color("#e3202b"), Vector3.ZERO, 6)
					kit.ball(berry + Vector3(0, 0.015, 0), Vector3(0.112, 0.06, 0.112), Color("#ee3038"), 6)
					for k in 4:
						kit.leaf(berry + Vector3(0, 0.044, 0), Vector3(cos(k * 1.57) * 0.05, 0.006, sin(k * 1.57) * 0.05), 0.034, Color("#69b548"))
					for k in 4:  # seeds
						var turn := k * 1.57 + angle
						kit.leaf(berry + Vector3(cos(turn) * 0.052, 0.004 - 0.026 * (k % 2), sin(turn) * 0.052), Vector3(0, 0.014, 0), 0.01, Color("#ffe27a"))
					kit.swell(first, berry, 1.2)
				else:
					_flower(kit, at + out * 0.12 + Vector3(0, 0.13, 0), 0.05, Color("#fffaf2"))
		"watermelon":
			for arm in 5:
				var angle := arm * TAU / 5.0 + 0.5
				var out := Vector3(cos(angle), 0, sin(angle))
				var side := out.cross(Vector3.UP)
				kit.leaf(at + Vector3(0, 0.02, 0), out * 0.32 * (0.7 + 0.3 * grown), 0.022, Color("#8cc04e"))
				for k in 4:
					var root := at + out * (0.1 + 0.075 * k) + Vector3(0, 0.04, 0)
					var way := (side * (1.0 if k % 2 else -1.0) + out * 0.5).normalized()
					var tone := Color("#4d9440") if (arm + k) % 2 else Color("#73b355")
					kit.leaf(root, way * 0.13 + Vector3(0, 0.07, 0), 0.075, tone)
					for turn: float in [-0.8, 0.8]:  # lobes
						kit.leaf(root, way.rotated(Vector3.UP, turn) * 0.1 + Vector3(0, 0.055, 0), 0.055, tone.lightened(0.05))
			if ripe:
				_melon(kit, at + Vector3(-0.09, 0.13, 0.03), 0.31, 0.3)
				_melon(kit, at + Vector3(0.18, 0.09, 0.14), 0.2, -0.5)
			else:
				_melon(kit, at + Vector3(0.06, 0.05, 0.1), 0.11, 0.4)
				for i in 3:
					_flower(kit, at + Vector3(cos(i * 2.2 + 2.0) * 0.2, 0.11, sin(i * 2.2 + 2.0) * 0.2), 0.05, Color("#ffd83c"))
		_:
			# A tomato plant tied to its stake.
			kit.tube(at + Vector3(0, 0.3 * grown + 0.05, -0.02), 0.018, 0.018, 0.62 * grown + 0.1, Color("#c79a5c"), Vector3.ZERO, 5)
			kit.ball(at + Vector3(0, 0.22, 0) * grown, Vector3(0.24, 0.34, 0.24) * grown, LEAF.darkened(0.15), 6)
			for i in 15:
				var angle := spin + i * 2.4
				var y := 0.06 + 0.032 * i
				var out := 0.18 - 0.005 * i
				kit.leaf(at + Vector3(cos(angle) * 0.05, y, sin(angle) * 0.05) * grown, Vector3(cos(angle) * out, 0.03, sin(angle) * out) * grown, 0.14 * grown, LIGHT if i % 3 == 0 else LEAF)
			if ripe:
				for fruit: Vector3 in [Vector3(-0.13, 0.17, 0.14), Vector3(0.14, 0.25, 0.12), Vector3(-0.02, 0.38, 0.15), Vector3(0.13, 0.44, -0.02), Vector3(-0.14, 0.36, 0.02)]:
					kit.ball(at + fruit, Vector3(0.135, 0.12, 0.135), Color("#ee3324"), 8)
					kit.ball(at + fruit + Vector3(-0.025, 0.035, 0.045), Vector3(0.035, 0.03, 0.025), Color("#ffc9ba"), 5)  # shine
					kit.leaf(at + fruit + Vector3(0, 0.055, 0), Vector3(0.05, 0.01, 0.03), 0.04, LEAF)
			else:
				for i in 3:
					kit.ball(at + Vector3(cos(i * 2.1 + 1.0) * 0.12, 0.2 + 0.04 * i, sin(i * 2.1 + 1.0) * 0.12), Vector3(0.05, 0.035, 0.05), Color("#ffe14f"), 5)


static func _flower(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for i in 5:
		kit.leaf(at, Vector3(cos(i * 1.257) * size, size * 0.3, sin(i * 1.257) * size), size * 0.8, color)
	kit.ball(at + Vector3(0, size * 0.2, 0), Vector3.ONE * size * 0.5, Color("#ffcf3a"), 4)


## Light green with dark stripes from stem to end, lying a little on its side.
static func _melon(kit: MeshKit, at: Vector3, size: float, yaw: float) -> void:
	kit.ball(at, Vector3(size * 1.18, size, size), Color("#8fcb5a"), 14)
	for i in 5:
		kit.ball(at, Vector3(size * 1.2, size * 1.025, size * 0.27), Color("#2f7436"), 14, Vector3(PI * i / 5.0, 0, 0))
	kit.ball(at + Vector3(-size * 0.2, size * 0.36, size * 0.24), Vector3(0.22, 0.06, 0.1) * size, Color("#e6f7c4"), 5)  # shine
	kit.tube(at + Vector3(size * 0.6, size * 0.06, 0), size * 0.05, size * 0.03, size * 0.22, Color("#7c8f3c"), Vector3(0, yaw, -1.1), 5)
