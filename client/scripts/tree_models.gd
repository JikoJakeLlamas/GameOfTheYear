class_name TreeModels
extends RefCounted
## Fruit trees that players plant. One mesh per stage: sapling, young, grown, and grown with fruit.

const BARK := Color("#7a5230", MeshKit.BARK)


static func stages(kind: String) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for stage in 4:
		var kit := MeshKit.new()
		for i in 7:
			var angle := TAU * i / 7.0
			kit.ball(Vector3(cos(angle) * 0.36, 0.03, sin(angle) * 0.36), Vector3(0.24, 0.12, 0.2), Color("#9b8f80").darkened(0.08 * (i % 2)), 6)
		kit.tube(Vector3(0, 0.03, 0), 0.34, 0.3, 0.07, Color("#6b4226", MeshKit.SCUFFED))
		for i in 6:
			var angle := i * 2.4 + 0.5
			kit.leaf(Vector3(cos(angle) * 0.25, 0.05, sin(angle) * 0.25), Vector3(cos(angle) * 0.07, 0.13, sin(angle) * 0.07), 0.05, Color("#6fae3a").lightened(0.06 * (i % 3)))
		if stage == 0:
			_sapling(kit)
			meshes.append(kit.build())
		else:
			meshes.append(Canopy.of_kind(kind, 0.6 if stage == 1 else 1.0, stage == 3, kit))
	return meshes


static func _sapling(kit: MeshKit) -> void:
	kit.tube(Vector3(0.09, 0.3, 0), 0.02, 0.02, 0.6, Color("#c79a5c"), Vector3.ZERO, 5)
	kit.ring(Vector3(0.045, 0.36, 0), 0.06, 0.012, Color("#e2574c"), Vector3.ZERO, 8)
	kit.tube(Vector3(0, 0.27, 0), 0.03, 0.02, 0.46, BARK, Vector3.ZERO, 6)
	for i in 11:
		var angle := i * 2.4
		kit.leaf(Vector3(0, 0.22 + i * 0.03, 0), Vector3(cos(angle) * 0.2, 0.07, sin(angle) * 0.2), 0.12, Color("#79c043") if i % 2 else Color("#4c9a35"))
