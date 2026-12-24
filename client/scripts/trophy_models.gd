class_name TrophyModels
## The cups for the best three of a week: a heart for the prettiest farm, an ear of grain for farming, a rosette for the Animal Show.

const METALS: Array[Color] = [Color("#f2b92c"), Color("#c3ccd6"), Color("#c97f45")]
const SLOTS := 8  # on the stand at the farm


## A cup standing at `at`, about `size` tall.
static func cup(kit: MeshKit, at: Vector3, size: float, place: int, board: String) -> void:
	var metal := METALS[place - 1]
	var dark := metal.darkened(0.22)
	var up := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x, y, z) * size
	kit.box(up.call(0, 0.07, 0), Vector3(0.46, 0.14, 0.46) * size, Color("#5a3620", MeshKit.WOODEN))
	kit.box(up.call(0, 0.075, 0.235), Vector3(0.26, 0.08, 0.01) * size, metal.lightened(0.15))
	kit.tube(up.call(0, 0.17, 0), 0.19 * size, 0.15 * size, 0.07 * size, dark, Vector3.ZERO, 16)
	kit.tube(up.call(0, 0.28, 0), 0.07 * size, 0.05 * size, 0.18 * size, metal, Vector3.ZERO, 12)
	kit.ball(up.call(0, 0.33, 0), Vector3(0.17, 0.08, 0.17) * size, dark, 12)
	kit.tube(up.call(0, 0.47, 0), 0.09 * size, 0.24 * size, 0.2 * size, metal, Vector3.ZERO, 18)
	kit.tube(up.call(0, 0.72, 0), 0.24 * size, 0.29 * size, 0.32 * size, metal, Vector3.ZERO, 18)
	kit.ring(up.call(0, 0.88, 0), 0.285 * size, 0.03 * size, metal.lightened(0.25), Vector3.ZERO, 20)
	kit.tube(up.call(0, 0.875, 0), 0.25 * size, 0.25 * size, 0.01 * size, dark.darkened(0.25), Vector3.ZERO, 18)
	for side: float in [-1.0, 1.0]:
		kit.ring(up.call(side * 0.33, 0.68, 0), 0.13 * size, 0.035 * size, dark, Vector3(PI / 2.0, 0, 0), 14)
	if board == "pretty":
		for side: float in [-1.0, 1.0]:
			kit.ball(up.call(side * 0.058, 0.74, 0.27), Vector3(0.15, 0.15, 0.07) * size, Color("#e2382c"), 10)
		kit.prism(up.call(0, 0.65, 0.262), Vector3(0.21, 0.14, 0.06) * size, Color("#e2382c"), Vector3(0, 0, PI))
	elif board == "show":
		# A rosette with a paw.
		var blue := Color("#2f6fc4", MeshKit.CLOTH)
		for side: float in [-1.0, 1.0]:
			kit.box(up.call(side * 0.05, 0.55, 0.27), Vector3(0.075, 0.2, 0.02) * size, blue.darkened(0.2), Vector3(0, 0, side * 0.28))
		for i in 12:
			var turn := i * TAU / 12.0
			kit.ball(up.call(cos(turn) * 0.105, 0.72 + sin(turn) * 0.105, 0.275), Vector3(0.075, 0.075, 0.05) * size, blue if i % 2 else blue.lightened(0.18), 8)
		kit.tube(up.call(0, 0.72, 0.295), 0.095 * size, 0.095 * size, 0.04 * size, Color("#fff6e4"), Vector3(PI / 2.0, 0, 0), 20)
		kit.ball(up.call(0, 0.7, 0.318), Vector3(0.075, 0.06, 0.02) * size, Color("#7a4a2a"), 10)
		for i in 3:
			kit.ball(up.call((i - 1) * 0.042, 0.755 - absf(i - 1.0) * 0.014, 0.318), Vector3(0.032, 0.038, 0.02) * size, Color("#7a4a2a"), 8)
	else:
		kit.box(up.call(0, 0.66, 0.27), Vector3(0.025, 0.24, 0.03) * size, Color("#3f7a2c"))
		for i in 3:
			for side: float in [-1.0, 1.0]:
				kit.ball(up.call(side * 0.05, 0.66 + i * 0.065, 0.275), Vector3(0.07, 0.095, 0.05) * size, Color("#3f8a35"), 8, Vector3(0, 0, side * -0.6))
		kit.ball(up.call(0, 0.85, 0.28), Vector3(0.06, 0.09, 0.05) * size, Color("#3f8a35"), 8)


## The best cups of a farm, on the two steps of its stand.
static func on_stand(list: Array) -> MeshInstance3D:
	var kit := MeshKit.new()
	for i in mini(list.size(), SLOTS):
		var back := i < SLOTS / 2
		cup(kit, Vector3(-0.72 + 0.48 * (i % (SLOTS / 2)), 0.86 if back else 0.46, -0.2 if back else 0.22), 0.56, int(list[i]["place"]), list[i]["board"])
	return kit.node()
