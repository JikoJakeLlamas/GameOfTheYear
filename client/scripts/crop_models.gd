class_name CropModels
extends RefCounted
## One mesh per crop and growth stage: seed, sprout, growing, mature.

const LEAF := Color("#4c9a35")
const LIGHT := Color("#79c043")


static func stages(crop: String) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for stage in 4:
		var kit := MeshKit.new()
		kit.box(Vector3(0, 0.04, 0), Vector3(0.96, 0.12, 0.96), Color("#6b4226"))
		for row: float in [-0.24, 0.24]:
			kit.box(Vector3(0, 0.11, row), Vector3(0.88, 0.07, 0.26), Color("#82522f"))
		for x: float in [-0.23, 0.23]:
			for z: float in [-0.24, 0.24]:
				_plant(kit, crop, stage, Vector3(x, 0.14, z))
		meshes.append(kit.build())
	return meshes


static func _plant(kit: MeshKit, crop: String, stage: int, at: Vector3) -> void:
	if stage == 0:
		kit.ball(at, Vector3(0.09, 0.07, 0.09), Color("#f0dfae"), 5)
		return
	if stage == 1:
		for side: float in [-1.0, 1.0]:
			kit.ball(at + Vector3(side * 0.06, 0.08, 0), Vector3(0.14, 0.06, 0.09), LIGHT, 5)
		return
	var ripe := stage == 3
	var grown := 1.0 if ripe else 0.62
	match crop:
		"carrot":
			for i in 5:
				var angle := TAU * i / 5.0
				_blade(kit, at, Vector3(cos(angle) * 0.14, 0.34 * grown, sin(angle) * 0.14), 0.05, LIGHT if i % 2 else LEAF)
			if ripe:
				kit.tube(at + Vector3(0, 0.03, 0), 0.06, 0.1, 0.14, Color("#f28322"))
		"corn":
			var tall := 0.95 * grown
			kit.box(at + Vector3(0, tall / 2.0, 0), Vector3(0.05, tall, 0.05), LEAF)
			for i in 4:
				var angle := TAU * i / 4.0 + 0.6
				_blade(kit, at + Vector3(0, tall * (0.25 + 0.13 * i), 0), Vector3(cos(angle) * 0.24, 0.16, sin(angle) * 0.24), 0.07, LIGHT if i % 2 else LEAF)
			if ripe:
				kit.ball(at + Vector3(0.07, 0.55, 0.07), Vector3(0.12, 0.28, 0.12), Color("#ffd23c"), 6)
				kit.ball(at + Vector3(0, 0.98, 0), Vector3(0.1, 0.2, 0.1), Color("#e5c46a"), 5)
		"cabbage":
			for i in 5:
				var angle := TAU * i / 5.0
				kit.ball(at + Vector3(cos(angle) * 0.11, 0.05, sin(angle) * 0.11) * grown, Vector3(0.22, 0.12, 0.22) * grown, Color("#5fae48"), 6)
			kit.ball(at + Vector3(0, 0.13, 0) * grown, Vector3(0.3, 0.26, 0.3) * grown, Color("#a5d96c"), 8)
		_:
			kit.ball(at + Vector3(0, 0.2, 0) * grown, Vector3(0.36, 0.34, 0.36) * grown, LEAF, 6)
			kit.ball(at + Vector3(0, 0.42, 0) * grown, Vector3(0.27, 0.28, 0.27) * grown, LIGHT.darkened(0.1), 6)
			if ripe:
				for fruit: Vector3 in [Vector3(-0.13, 0.2, 0.14), Vector3(0.13, 0.27, 0.12), Vector3(0, 0.42, 0.13), Vector3(0.12, 0.45, -0.02)]:
					kit.ball(at + fruit, Vector3.ONE * 0.13, Color("#ea2f22"), 6)


static func _blade(kit: MeshKit, from: Vector3, reach: Vector3, width: float, color: Color) -> void:
	var tilt := atan2(Vector2(reach.x, reach.z).length(), reach.y)
	kit.box(from + reach / 2.0, Vector3(width, reach.length(), 0.03), color, Vector3(tilt, atan2(reach.x, reach.z), 0))
