class_name CropModels
extends RefCounted
## One mesh per crop and growth stage: seed, sprout, growing, mature.

const LEAF := Color("#4c9a35")
const LIGHT := Color("#79c043")


static func stages(crop: String) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for stage in 4:
		var kit := MeshKit.new()
		kit.box(Vector3(0, 0.03, 0), Vector3(0.97, 0.12, 0.97), Color("#5f3a22", MeshKit.SCUFFED))
		for row: float in [-0.24, 0.24]:
			kit.capsule(Vector3(0, 0.075, row), 0.13, 0.92, Color("#8a5733", MeshKit.SCUFFED), Vector3(0, 0, PI / 2.0), 8)
		for i in 6:
			var angle := i * 2.4
			kit.ball(Vector3(cos(angle) * (0.2 + 0.04 * i), 0.1, 0.02 + sin(angle) * 0.42), Vector3(0.09, 0.07, 0.08), Color("#6d4428").lightened(0.07 * (i % 3)), 5)
		for x: float in [-0.23, 0.23]:
			for z: float in [-0.24, 0.24]:
				var first := kit.size_now()
				_plant(kit, crop, stage, Vector3(x, 0.14, z))
				if stage > 1:
					kit.swell(first, Vector3(x, 0.14, z), 1.45 if stage == 3 else 1.3)
		meshes.append(kit.build())
	return meshes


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
