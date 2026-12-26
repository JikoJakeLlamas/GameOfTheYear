class_name WallModels
## Walls and doors between the rooms of a house. They run from the origin along x, one tile for each kind.

const WHITE := Color("#fbf3e2", MeshKit.WOODEN)
const OAK := Color("#a8703c", MeshKit.WOODEN)


static func full(kinds: Array[String], paint: Color, tall: float) -> MeshInstance3D:
	var kit := MeshKit.new()
	var paper := Color(paint, MeshKit.PLASTERED).darkened(0.03)
	var thick := HouseRoom.THICK
	for part: Vector2 in _walls(kinds):
		var long := part.y - part.x
		var middle := (part.x + part.y) / 2.0
		kit.box(Vector3(middle, tall / 2.0, 0), Vector3(long, tall, thick), paper)
		for side: float in [-1.0, 1.0]:
			# Boards on the lower part, like on the outer walls.
			var face := side * thick / 2.0
			for i in roundi(long * 2.0):
				var wide := long / roundi(long * 2.0)
				kit.box(Vector3(part.x + (i + 0.5) * wide, 0.45, face), Vector3(wide - 0.03, 0.8, 0.05), WHITE.darkened(0.03 * (i % 2)))
			kit.box(Vector3(middle, 0.88, face), Vector3(long, 0.08, 0.08), WHITE)
			kit.box(Vector3(middle, 0.07, face), Vector3(long, 0.14, 0.07), WHITE.darkened(0.06))
	for i in kinds.size():
		if kinds[i] != HouseRoom.DOOR:
			continue
		kit.box(Vector3(i + 0.5, (tall + 2.1) / 2.0, 0), Vector3(1.0, tall - 2.1, thick), paper)
		for x: float in [0.05, 0.95]:
			kit.box(Vector3(i + x, 1.06, 0), Vector3(0.11, 2.12, thick + 0.09), WHITE)
		kit.box(Vector3(i + 0.5, 2.15, 0), Vector3(1.08, 0.13, thick + 0.12), WHITE)
		kit.box(Vector3(i + 0.5, 0.012, 0), Vector3(0.84, 0.03, thick + 0.1), OAK.darkened(0.25))
	kit.box(Vector3(kinds.size() / 2.0, tall + 0.05, 0), Vector3(kinds.size() + thick, 0.12, thick + 0.12), Landscape.DARK_WOOD)
	return kit.node()


## What is left when the wall is lowered, so that one can see behind it.
static func low(kinds: Array[String], paint: Color, tall: float) -> MeshInstance3D:
	var kit := MeshKit.new()
	var thick := HouseRoom.THICK
	for part: Vector2 in _walls(kinds):
		kit.box(Vector3((part.x + part.y) / 2.0, tall / 2.0, 0), Vector3(part.y - part.x, tall, thick + 0.04), Color(paint, MeshKit.PLASTERED).darkened(0.03))
		kit.box(Vector3((part.x + part.y) / 2.0, tall, 0), Vector3(part.y - part.x + 0.04, 0.07, thick + 0.1), Landscape.DARK_WOOD)
	for i in kinds.size():
		if kinds[i] != HouseRoom.DOOR:
			continue
		for x: float in [0.05, 0.95]:
			kit.box(Vector3(i + x, tall / 2.0 + 0.05, 0), Vector3(0.13, tall + 0.1, thick + 0.11), WHITE)
		kit.box(Vector3(i + 0.5, 0.012, 0), Vector3(0.84, 0.03, thick + 0.1), OAK)
	return kit.node()


## Turns around the origin, its hinge.
static func door() -> MeshInstance3D:
	var kit := MeshKit.new()
	kit.box(Vector3(0.4, 1.05, 0), Vector3(0.79, 2.06, 0.06), OAK)
	for side: float in [-1.0, 1.0]:
		for panel: Array in [[0.5, 0.62], [1.45, 0.86]]:
			for x: float in [0.23, 0.57]:
				kit.box(Vector3(x, panel[0], side * 0.03), Vector3(0.26, panel[1], 0.025), OAK.lightened(0.12))
				kit.box(Vector3(x, panel[0], side * 0.042), Vector3(0.17, panel[1] - 0.12, 0.02), OAK.lightened(0.04))
		kit.tube(Vector3(0.71, 1.0, side * 0.035), 0.045, 0.045, 0.02, Color("#e8b83c"), Vector3(PI / 2.0, 0, 0), 14)
		kit.ball(Vector3(0.71, 1.0, side * 0.085), Vector3.ONE * 0.085, Color("#f0c552"), 12)
	return kit.node()


## Where walls without a door begin and end. The ends of the line reach into the corners.
static func _walls(kinds: Array[String]) -> Array[Vector2]:
	var parts: Array[Vector2] = []
	var from := -1
	for i in kinds.size() + 1:
		var solid := i < kinds.size() and kinds[i] != HouseRoom.DOOR
		if solid and from < 0:
			from = i
		elif not solid and from >= 0:
			var half := HouseRoom.THICK / 2.0
			parts.append(Vector2(from - (half if from == 0 else 0.0), i + (half if i == kinds.size() else 0.0)))
			from = -1
	return parts
