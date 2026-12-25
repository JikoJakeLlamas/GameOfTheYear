class_name StairModels
## Stairs for the house. Each starts in the south and goes up to the north, with the middle of its tiles at the origin.

const RISE := 2.7  # as high as the walls of a room
const STEPS := 12
const DESIGNS: Array[String] = ["wood", "carpet", "stone", "modern", "spiral"]
const WHITE := Color("#fbf3e2", MeshKit.WOODEN)
const IRON := Color("#3a3f47")
const GOLD := Color("#e8b83c")
static var _made := {}


static func mesh(design: String) -> ArrayMesh:
	if not _made.has(design):
		var kit := MeshKit.new()
		if design == "spiral":
			_spiral(kit)
		else:
			_straight(kit, design)
		_made[design] = kit.build()
	return _made[design]


static func rail_color(design: String) -> Color:
	return {"carpet": WHITE, "stone": IRON, "modern": Color("#c9d1d6"), "spiral": IRON}.get(design, FurnitureModels.WOOD)


static func _straight(kit: MeshKit, design: String) -> void:
	var deep := 3.0 / STEPS
	var high := RISE / STEPS
	var slope := atan2(RISE, 3.0)
	for i in STEPS:
		var z := 1.5 - (i + 0.5) * deep
		var top := (i + 1) * high
		match design:
			"wood":
				kit.box(Vector3(0, (top - 0.04) / 2.0, z), Vector3(0.84, top - 0.04, deep), FurnitureModels.DARK.lightened(0.12 + 0.02 * (i % 2)))
				kit.box(Vector3(0, top - 0.025, z + 0.02), Vector3(0.92, 0.05, deep + 0.04), FurnitureModels.PALE.darkened(0.05 * (i % 2)))
			"carpet":
				kit.box(Vector3(0, top / 2.0, z), Vector3(0.88, top, deep), WHITE.darkened(0.03 * (i % 2)))
				kit.box(Vector3(0, top + 0.008, z), Vector3(0.56, 0.02, deep + 0.012), Color("#b52f35", MeshKit.CLOTH))
				kit.box(Vector3(0, top - high / 2.0, z + deep / 2.0 + 0.006), Vector3(0.56, high, 0.014), Color("#9c262d", MeshKit.CLOTH))
				kit.capsule(Vector3(0, top - high + 0.022, z + deep / 2.0 + 0.016), 0.012, 0.64, GOLD, Vector3(0, 0, PI / 2.0), 6)
			"stone":
				var rock := Color(Color("#b3aa9b").darkened(0.07 * (i * 5 % 3)), MeshKit.STONY)
				kit.box(Vector3(0, top / 2.0, z), Vector3(0.9, top, deep), rock)
				kit.box(Vector3(0, top - 0.03, z + 0.015), Vector3(0.98, 0.07, deep + 0.03), rock.lightened(0.14))
			"modern":
				kit.box(Vector3(0, top - 0.04, z), Vector3(0.94, 0.08, deep * 0.98), FurnitureModels.PALE.lightened(0.12))
	var middle := Vector3(0, RISE / 2.0, 0)
	var along := sqrt(9.0 + RISE * RISE)
	if design == "modern":
		for side: float in [-0.2, 0.2]:
			kit.box(middle + Vector3(side, -0.17, 0), Vector3(0.07, 0.14, along - 0.1), IRON, Vector3(slope, 0, 0))
	# Rails follow the steps on both sides.
	var post := {"wood": FurnitureModels.WOOD, "carpet": WHITE, "stone": IRON, "modern": Color("#c9d1d6")}
	var hand := {"wood": FurnitureModels.DARK, "carpet": FurnitureModels.DARK, "stone": IRON, "modern": IRON}
	var thick := 0.026 if design in ["stone", "modern"] else 0.045
	for side: float in [-0.43, 0.43]:
		kit.box(middle + Vector3(side, 0.92, 0), Vector3(0.07, 0.06, along), hand[design], Vector3(slope, 0, 0))
		if design == "modern":
			for k in 3:
				kit.box(middle + Vector3(side, 0.28 + k * 0.2, 0), Vector3(0.014, 0.014, along - 0.1), post[design], Vector3(slope, 0, 0))
		for i in STEPS:
			if design == "modern" and i % 4 != 0 and i != STEPS - 1:
				continue
			var at := Vector3(side, (i + 1) * high, 1.5 - (i + 0.5) * deep)
			kit.box(at + Vector3(0, 0.4, 0), Vector3(thick, 0.82, thick), post[design])
		# The post at the foot.
		var end := Vector3(side, 0, 1.44)
		kit.box(end + Vector3(0, 0.56, 0), Vector3(0.12, 1.12, 0.12), post[design].darkened(0.06))
		if design == "stone":
			kit.ball(end + Vector3(0, 1.17, 0), Vector3.ONE * 0.15, IRON, 12)
		elif design != "modern":
			kit.box(end + Vector3(0, 1.14, 0), Vector3(0.17, 0.05, 0.17), hand[design])
			kit.ball(end + Vector3(0, 1.22, 0), Vector3.ONE * 0.14, GOLD if design == "carpet" else hand[design], 14)


## Around a pole: from the south, past the east, to the north.
static func _spiral(kit: MeshKit) -> void:
	var count := 13
	var turn := PI + 0.46
	var high := RISE / count
	kit.tube(Vector3(0, RISE / 2.0 + 0.45, 0), 0.07, 0.07, RISE + 0.9, IRON, Vector3.ZERO, 14)
	kit.ball(Vector3(0, RISE + 0.95, 0), Vector3.ONE * 0.2, GOLD, 14)
	kit.tube(Vector3(0, 0.03, 0), 0.2, 0.16, 0.06, IRON, Vector3.ZERO, 18)
	var last := Vector3.ZERO
	for i in count:
		var a := turn * (i + 0.5) / count
		var out := Vector3(sin(a), 0, cos(a))
		var top := (i + 1) * high
		var wood := FurnitureModels.WOOD.lightened(0.1 + 0.03 * (i % 2))
		# A step gets wider towards the outside.
		for part: Array in [[0.27, 0.42, 0.2], [0.58, 0.3, 0.29], [0.81, 0.24, 0.37]]:
			kit.box(out * part[0] + Vector3(0, top - 0.03, 0), Vector3(part[2], 0.06, part[1]), wood, Vector3(0, a, 0))
		kit.box(out * 0.5 + Vector3(0, top - 0.085, 0), Vector3(0.05, 0.06, 0.86), IRON, Vector3(0, a, 0))
		var hand := out * 0.9 + Vector3(0, top + 0.86, 0)
		kit.pipe(out * 0.9 + Vector3(0, top - 0.02, 0), hand, 0.018, IRON)
		if i:
			kit.pipe(last, hand, 0.035, FurnitureModels.DARK)
		last = hand
