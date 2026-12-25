extends "make_animals.gd"
## Sculpts the premium pets: dogs and cats of famous breeds, two fine llamas, and birds that fly.
##   godot --headless --path client -s ../tools/art/make_premium_pets.gd [-- shihtzu,parrot]
## Like the other animals, every part is placed in the whole animal's coordinates, facing +z.
## The places where the parts turn are in critter.gd, under JOINTS.

const BREEDS := ["shihtzu", "golden", "husky", "corgi", "dalmatian", "persian", "siamese", "mainecoon", "bengal", "brown", "white", "parrot", "owl", "cockatoo"]
const BLACKISH := Color("#2b2422")
const GOLD := Color("#f0c14b")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for breed: String in args[0].split(",") if args.size() else BREEDS:
		call("_" + breed)
	quit()


# ---------------------------------------------------------------- shared

## A round eye with a colored iris, for the breeds that are known for their eyes.
func gem_eye(kit: MeshKit, at: Vector3, size: float, side: float, iris: Color, turn := 0.3, tall_pupil := false) -> void:
	var way := Vector3(0, side * turn, 0)
	var out := Basis.from_euler(way) * Vector3(0, 0, 1)
	kit.ball(at, Vector3(size, size * 1.03, size * 0.62), Color("#1f1512"), 14, way)
	kit.ball(at + out * size * 0.09, Vector3(size * 0.84, size * 0.88, size * 0.6), iris, 14, way)
	kit.ball(at + out * size * 0.09 + Vector3(0, -size * 0.17, size * 0.035), Vector3(size * 0.6, size * 0.44, size * 0.56), iris.lightened(0.35), 10, way)
	kit.ball(at + out * size * 0.17, Vector3(size * (0.32 if tall_pupil else 0.46), size * (0.7 if tall_pupil else 0.5), size * 0.54), Color("#0d0908"), 12, way)
	kit.ball(at + out * size * 0.4 + Vector3(size * 0.13, size * 0.2, 0), Vector3.ONE * size * 0.22, Color.WHITE, 7)


func nose(kit: MeshKit, at: Vector3, wide: float, color := Color("#231a18")) -> void:
	kit.ball(at, Vector3(wide, wide * 0.72, wide * 0.64), color, 14)
	kit.ball(at + Vector3(-wide * 0.15, wide * 0.2, wide * 0.23), Vector3(wide * 0.38, wide * 0.17, wide * 0.18), color.lightened(0.42), 6)


## A smile under a dog's nose.
func smile(clay: Sculpt, at: Vector3, wide: float) -> void:
	var line := fur(Color("#4b302a"))
	clay.paint(at + Vector3(0, wide * 0.45, 0.01), Vector3(0.011, wide * 0.9, 0.08), line, 0.3)
	for side: float in [-1.0, 1.0]:
		clay.paint(at + Vector3(side * wide * 0.5, 0, 0), Vector3(wide, 0.013, 0.1), line, 0.35, 0.0, Vector3(0, 0, side * 0.42))


## A collar edged in gold with a gem, only for these breeds.
func jewel(kit: MeshKit, at: Vector3, wide: float, lean: float, band: Color, gem: Color) -> void:
	kit.tube(at, wide, wide * 0.97, wide * 0.32, Color(band, MeshKit.CLOTH), Vector3(lean, 0, 0), 22)
	var turn := Basis(Vector3.RIGHT, lean)
	for up: float in [-0.17, 0.17]:
		kit.ring(at + turn * Vector3(0, wide * up, 0), wide * 0.99, 0.0085, GOLD, Vector3(lean, 0, 0), 22)
	var front := at + turn * Vector3(0, -wide * 0.1, wide * 1.05)
	kit.ball(front, Vector3(wide * 0.44, wide * 0.5, wide * 0.2), GOLD, 12)
	kit.ball(front + Vector3(0, 0, wide * 0.08), Vector3(wide * 0.28, wide * 0.34, wide * 0.16), gem, 10)
	kit.ball(front + Vector3(-wide * 0.05, wide * 0.07, wide * 0.15), Vector3.ONE * wide * 0.07, Color.WHITE, 5)


## Spots as if thrown at random: 0 on the plain coat, up to 1 in the middle of a spot.
func spots(p: Vector3, size: float, wide: float) -> float:
	var q := p / size
	var base := q.floor()
	var best := 0.0
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var c := base + Vector3(x, y, z)
				var h := fposmod(sin(c.dot(Vector3(12.99, 78.23, 37.72))) * 43758.5, 1.0)
				var at := c + Vector3(0.5, 0.5, 0.5) + (Vector3(h, fposmod(h * 7.3, 1.0), fposmod(h * 13.7, 1.0)) - Vector3(0.5, 0.5, 0.5)) * 0.8
				best = maxf(best, 1.0 - q.distance_to(at) / (wide * (0.7 + 0.6 * fposmod(h * 31.0, 1.0))))
	return best


## Long hair: fine strands that run down.
func strands(strength := 0.1) -> Callable:
	return func(p: Vector3, color: Color) -> Color:
		var turn := atan2(p.x, p.z)
		var wave := sin(turn * 34.0 + sin(p.y * 16.0) * 0.8) * 0.5 + sin(p.z * 95.0 + p.y * 12.0) * 0.5
		var shade := 1.0 + strength * wave
		return Color(minf(color.r * shade, 1.0), minf(color.g * shade, 1.0), minf(color.b * shade, 1.0), color.a)


func path_limb(clay: Sculpt, points: Array, radii: Array, color: Color, melt := 0.03, woolly := false) -> void:
	for i in points.size() - 1:
		clay.limb(points[i], points[i + 1], radii[i], radii[i + 1], color, melt, woolly)


func paw(called: String, hip: float, thick: float, upper: Color, lower: Color, cell := 0.018, hairy := 0.0) -> void:
	leg(called, Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = cell
		foot.limb(Vector3(0, hip, 0), Vector3(0, hip * 0.5, 0), thick, thick * 0.72, upper, 0.03)
		foot.limb(Vector3(0, hip * 0.5, 0), Vector3(0, thick * 0.75, 0.005), thick * 0.7, thick * 0.62, lower, 0.03)
		foot.ball(Vector3(0, thick * 0.55, thick * 0.4), Vector3(thick * 1.55, thick * 1.08, thick * 2.0), lower, 0.02)
		if hairy > 0.0:
			foot.limb(Vector3(0, hip * 0.8, -thick * 0.5), Vector3(0, hip * 0.3, -thick * 0.9), hairy, hairy * 0.35, upper, 0.03)
		for side: float in [-1.0, 1.0]:
			foot.paint(Vector3(side * thick * 0.27, thick * 0.6, thick * 1.35), Vector3(0.008, thick * 0.8, thick * 0.8), fur(Color("#6f574b")), 0.3))


# ---------------------------------------------------------------- dogs

## Low, with a coat like a curtain, and a ribbon in its topknot.
func _shihtzu() -> void:
	var white := fur(Color("#fcf6ea"))
	var caramel := fur(Color("#b8763a"))
	var clay := Sculpt.new()
	clay.cell = 0.021
	clay.ball(Vector3(0, 0.4, 0.0), Vector3(0.4, 0.36, 0.72), white, 0.08)
	clay.ball(Vector3(0, 0.44, 0.22), Vector3(0.36, 0.38, 0.34), white, 0.08)
	for side: float in [-1.0, 1.0]:
		for i in 8:  # locks that nearly touch the ground
			var z := 0.29 - i * 0.087
			clay.limb(Vector3(side * 0.15, 0.43, z), Vector3(side * (0.21 - 0.006 * absf(i - 3.5)), 0.12 + 0.018 * (i % 2), z - 0.012), 0.085, 0.048, white, 0.05)
	for x: float in [-0.12, -0.04, 0.04, 0.12]:
		clay.limb(Vector3(x, 0.45, 0.3), Vector3(x * 1.2, 0.15, 0.35), 0.085, 0.045, white, 0.05)
		clay.limb(Vector3(x, 0.45, -0.28), Vector3(x * 1.2, 0.14, -0.37), 0.085, 0.045, white, 0.05)
	clay.paint(Vector3(0, 0.6, -0.1), Vector3(0.62, 0.42, 0.44), caramel, 0.1, 0.14)
	clay.tint = strands(0.09)
	save(clay.skin(), "dog_shihtzu")

	clay = Sculpt.new()
	clay.cell = 0.0175
	clay.ball(Vector3(0, 0.72, 0.36), Vector3(0.38, 0.34, 0.34), white, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.07, 0.65, 0.5), Vector3(0.17, 0.13, 0.13), white, 0.03)  # a puffy moustache
		path_limb(clay, [Vector3(side * 0.05, 0.66, 0.53), Vector3(side * 0.12, 0.57, 0.52), Vector3(side * 0.14, 0.49, 0.47)], [0.05, 0.045, 0.014], white, 0.025)
		path_limb(clay, [Vector3(side * 0.15, 0.82, 0.32), Vector3(side * 0.225, 0.74, 0.34), Vector3(side * 0.245, 0.58, 0.35), Vector3(side * 0.23, 0.46, 0.36)], [0.05, 0.068, 0.062, 0.016], caramel, 0.025)
		clay.paint(Vector3(side * 0.12, 0.79, 0.4), Vector3(0.17, 0.22, 0.3), caramel, 0.14)
	clay.limb(Vector3(0, 0.6, 0.48), Vector3(0, 0.5, 0.48), 0.06, 0.016, white, 0.03)
	clay.limb(Vector3(0, 0.86, 0.38), Vector3(0, 0.93, 0.36), 0.075, 0.04, white, 0.03)
	for i in 5:  # the topknot falls open like a little fountain
		var turn := (i - 2) * 0.8
		path_limb(clay, [Vector3(0, 0.94, 0.36), Vector3(sin(turn) * 0.05, 1.03, 0.35 + cos(turn) * 0.02), Vector3(sin(turn) * 0.13, 1.0 - absf(turn) * 0.02, 0.34 + cos(turn) * 0.07)], [0.034, 0.036, 0.012], white, 0.016)
	clay.tint = strands(0.07)
	var kit := clay.skin()
	nose(kit, Vector3(0, 0.707, 0.575), 0.07)
	kit.ball(Vector3(0, 0.625, 0.56), Vector3(0.045, 0.02, 0.05), Color("#ee8089"), 10, Vector3(0.5, 0, 0))
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.095, 0.755, 0.503), 0.085, side)
		kit.ball(Vector3(side * 0.05, 0.93, 0.41), Vector3(0.09, 0.075, 0.04), Color("#ef5f8f"), 10, Vector3(0, 0, side * 0.35))
		kit.ball(Vector3(side * 0.05, 0.93, 0.425), Vector3(0.05, 0.034, 0.03), Color("#c93c6e"), 8, Vector3(0, 0, side * 0.35))
	kit.ball(Vector3(0, 0.93, 0.42), Vector3.ONE * 0.038, GOLD, 8)
	save(kit, "dog_shihtzu_head")

	clay = Sculpt.new()
	clay.cell = 0.018
	path_limb(clay, [Vector3(0, 0.5, -0.32), Vector3(0, 0.64, -0.42), Vector3(0, 0.76, -0.36), Vector3(0, 0.76, -0.24)], [0.05, 0.07, 0.085, 0.05], white, 0.03)
	for i in 5:
		var side := (i - 2) * 0.05
		clay.limb(Vector3(side * 0.5, 0.78, -0.33 + 0.02 * (i % 2)), Vector3(side * 2.0, 0.62, -0.25 - 0.03 * (i % 2)), 0.062, 0.03, white if i % 2 else caramel, 0.035)
	clay.tint = strands(0.08)
	save(clay.skin(), "dog_shihtzu_tail")
	paw("dog_shihtzu_leg", 0.24, 0.07, white, white)


## Big and gentle, with feathers on its chest, its legs and its tail.
func _golden() -> void:
	var main := fur(Color("#d9953f"))
	var pale := fur(Color("#f6d79c"))
	var deep := fur(Color("#b8702a"))
	var clay := Sculpt.new()
	clay.cell = 0.025
	clay.ball(Vector3(0, 0.6, 0.2), Vector3(0.42, 0.48, 0.44), main, 0.08)
	clay.ball(Vector3(0, 0.6, -0.07), Vector3(0.38, 0.38, 0.66), main, 0.1)
	clay.ball(Vector3(0, 0.6, -0.33), Vector3(0.4, 0.4, 0.36), main, 0.09)
	clay.limb(Vector3(0, 0.66, 0.27), Vector3(0, 0.87, 0.37), 0.17, 0.135, main, 0.06)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.14, 0.49, 0.22), Vector3(0.18, 0.34, 0.22), main, 0.06)
		clay.ball(Vector3(side * 0.145, 0.5, -0.33), Vector3(0.2, 0.38, 0.3), main, 0.06)
	for i in 5:  # long hair on the chest
		var x := (i - 2) * 0.062
		clay.limb(Vector3(x, 0.72 - absf(x) * 0.4, 0.38), Vector3(x * 0.8, 0.44 + absf(x), 0.42), 0.08, 0.026, pale, 0.035)
	for i in 6:  # and below its belly
		var z := 0.16 - i * 0.075
		for side: float in [-1.0, 1.0]:
			clay.limb(Vector3(side * 0.09, 0.47, z), Vector3(side * 0.07, 0.34 + 0.015 * (i % 2), z - 0.05), 0.065, 0.03, pale, 0.035)
	clay.paint(Vector3(0, 0.4, -0.05), Vector3(0.34, 0.24, 0.8), pale, 0.25)
	clay.paint(Vector3(0, 0.82, -0.1), Vector3(0.3, 0.16, 0.9), deep, 0.5, 0.1)
	clay.tint = strands(0.05)
	save(clay.skin(), "dog_golden")

	clay = Sculpt.new()
	clay.cell = 0.0185
	clay.ball(Vector3(0, 1.02, 0.42), Vector3(0.36, 0.33, 0.37), main, 0.05)
	clay.ball(Vector3(0, 0.95, 0.47), Vector3(0.32, 0.24, 0.28), main, 0.06)
	clay.limb(Vector3(0, 0.955, 0.52), Vector3(0, 0.93, 0.7), 0.1, 0.082, pale, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.045, 0.915, 0.7), Vector3(0.11, 0.1, 0.12), pale, 0.025)
		path_limb(clay, [Vector3(side * 0.13, 1.12, 0.37), Vector3(side * 0.205, 1.06, 0.39), Vector3(side * 0.215, 0.93, 0.42), Vector3(side * 0.19, 0.86, 0.44)], [0.045, 0.062, 0.062, 0.026], deep, 0.02)
		clay.paint(Vector3(side * 0.075, 1.12, 0.56), Vector3(0.08, 0.05, 0.1), pale, 0.4)
	clay.limb(Vector3(0, 0.875, 0.6), Vector3(0, 0.865, 0.69), 0.05, 0.038, pale, 0.02)
	clay.paint(Vector3(0, 1.1, 0.58), Vector3(0.07, 0.3, 0.2), pale, 0.6)
	smile(clay, Vector3(0, 0.875, 0.735), 0.085)
	var kit := clay.skin()
	nose(kit, Vector3(0, 0.975, 0.778), 0.088)
	kit.ball(Vector3(0, 0.835, 0.72), Vector3(0.066, 0.02, 0.1), Color("#ee8089"), 10, Vector3(0.6, 0, 0))
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.092, 1.045, 0.578), 0.08, side)
	jewel(kit, Vector3(0, 0.82, 0.352), 0.165, 0.42, Color("#2f6fb8"), Color("#58b8f0"))
	save(kit, "dog_golden_head")

	clay = Sculpt.new()
	clay.cell = 0.018
	var bones: Array[Vector3] = [Vector3(0, 0.68, -0.48), Vector3(0, 0.72, -0.64), Vector3(0, 0.8, -0.79), Vector3(0, 0.92, -0.9)]
	path_limb(clay, bones, [0.05, 0.05, 0.045, 0.03], main, 0.03)
	for i in 8:  # a curtain of hair under the tail
		var t := i / 7.0 * 2.9
		var at := bones[int(t)].lerp(bones[int(t) + 1], fposmod(t, 1.0))
		clay.limb(at, at + Vector3(0.012 * (i % 3 - 1), -0.2 + absf(i - 3.5) * 0.02, -0.1), 0.056, 0.026, pale if i % 2 else main, 0.035)
	save(clay.skin(), "dog_golden_tail")
	paw("dog_golden_leg", 0.46, 0.08, main, pale, 0.018, 0.05)


## A thick coat, a white mask, pricked ears, and a tail like a plume over its back.
func _husky() -> void:
	var main := fur(Color("#59636f"))
	var dark := fur(Color("#363d47"))
	var white := fur(Color("#fbfaf6"))
	var clay := Sculpt.new()
	clay.cell = 0.025
	clay.lump_size = 0.1
	clay.lump_depth = 0.012
	clay.ball(Vector3(0, 0.56, 0.18), Vector3(0.46, 0.48, 0.44), main, 0.08, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.56, -0.07), Vector3(0.4, 0.39, 0.6), main, 0.1, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.56, -0.3), Vector3(0.42, 0.41, 0.34), main, 0.09, Vector3.ZERO, true)
	clay.limb(Vector3(0, 0.63, 0.25), Vector3(0, 0.82, 0.33), 0.19, 0.16, main, 0.06, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.14, 0.46, 0.21), Vector3(0.19, 0.32, 0.23), white, 0.06)
		clay.ball(Vector3(side * 0.145, 0.47, -0.3), Vector3(0.21, 0.36, 0.3), main, 0.06)
	clay.paint(Vector3(0, 0.53, 0.4), Vector3(0.44, 0.62, 0.32), white, 0.12, 0.08)
	clay.paint(Vector3(0, 0.36, -0.05), Vector3(0.5, 0.3, 0.95), white, 0.14, 0.08)
	clay.paint(Vector3(0, 0.8, -0.1), Vector3(0.34, 0.22, 0.86), dark, 0.25, 0.12)
	save(clay.skin(), "dog_husky")

	clay = Sculpt.new()
	clay.cell = 0.0185
	clay.ball(Vector3(0, 0.96, 0.37), Vector3(0.4, 0.34, 0.36), main, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.12, 0.89, 0.39), Vector3(0.2, 0.22, 0.24), white, 0.05)
		clay.limb(Vector3(side * 0.115, 1.09, 0.33), Vector3(side * 0.145, 1.27, 0.33), 0.075, 0.012, dark, 0.025)
		clay.paint(Vector3(side * 0.134, 1.17, 0.385), Vector3(0.07, 0.17, 0.07), white, 0.25, 0.0, Vector3(0, 0, -side * 0.16))
	clay.limb(Vector3(0, 0.9, 0.46), Vector3(0, 0.875, 0.65), 0.095, 0.066, white, 0.045)
	clay.limb(Vector3(0, 0.83, 0.55), Vector3(0, 0.825, 0.64), 0.045, 0.034, white, 0.02)
	# The mask: a dark cap that comes down in a point, white brows and a white face.
	clay.paint(Vector3(0, 0.88, 0.52), Vector3(0.46, 0.25, 0.34), white, 0.1)
	clay.paint(Vector3(0, 1.1, 0.4), Vector3(0.44, 0.24, 0.42), dark, 0.14)
	clay.paint(Vector3(0, 1.0, 0.56), Vector3(0.07, 0.26, 0.2), dark, 0.3)
	for side: float in [-1.0, 1.0]:
		clay.paint(Vector3(side * 0.085, 1.045, 0.53), Vector3(0.115, 0.075, 0.12), white, 0.25, 0.0, Vector3(0, 0, side * 0.3))
	smile(clay, Vector3(0, 0.835, 0.685), 0.07)
	var kit := clay.skin()
	nose(kit, Vector3(0, 0.915, 0.712), 0.08)
	kit.ball(Vector3(0, 0.8, 0.67), Vector3(0.05, 0.018, 0.08), Color("#ee8089"), 10, Vector3(0.6, 0, 0))
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.095, 0.978, 0.518), 0.082, side, Color("#4fb4ee"))
	jewel(kit, Vector3(0, 0.77, 0.312), 0.188, 0.42, Color("#c8342f"), Color("#bfe9ff"))
	save(kit, "dog_husky_head")

	clay = Sculpt.new()
	clay.cell = 0.019
	clay.lump_size = 0.07
	clay.lump_depth = 0.006
	path_limb(clay, [Vector3(0, 0.66, -0.44), Vector3(0, 0.82, -0.56), Vector3(0, 0.99, -0.5), Vector3(0, 1.03, -0.34), Vector3(0, 0.94, -0.24)], [0.07, 0.11, 0.13, 0.115, 0.04], main, 0.04, true)
	clay.paint(Vector3(0, 0.93, -0.3), Vector3(0.3, 0.26, 0.26), white, 0.2, 0.1)
	clay.paint(Vector3(0, 0.95, -0.62), Vector3(0.2, 0.4, 0.16), dark, 0.3)
	save(clay.skin(), "dog_husky_tail")
	paw("dog_husky_leg", 0.42, 0.082, main, white)


## Long, on very short legs, with ears as big as its face.
func _corgi() -> void:
	var main := fur(Color("#dc8330"))
	var white := fur(Color("#fdf7ea"))
	var clay := Sculpt.new()
	clay.cell = 0.0235
	clay.ball(Vector3(0, 0.37, 0.26), Vector3(0.4, 0.4, 0.38), main, 0.08)
	clay.ball(Vector3(0, 0.36, -0.03), Vector3(0.36, 0.34, 0.8), main, 0.1)
	clay.ball(Vector3(0, 0.37, -0.36), Vector3(0.41, 0.38, 0.34), main, 0.09)
	clay.limb(Vector3(0, 0.42, 0.33), Vector3(0, 0.6, 0.43), 0.17, 0.14, white, 0.06)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.13, 0.27, 0.28), Vector3(0.17, 0.24, 0.2), white, 0.05)
		clay.ball(Vector3(side * 0.115, 0.32, -0.42), Vector3(0.25, 0.32, 0.28), main, 0.04)  # the famous bottom
	clay.paint(Vector3(0, 0.38, 0.47), Vector3(0.4, 0.6, 0.3), white, 0.12, 0.06)
	clay.paint(Vector3(0, 0.55, 0.3), Vector3(0.6, 0.16, 0.14), white, 0.25)
	clay.paint(Vector3(0, 0.19, -0.05), Vector3(0.44, 0.2, 1.1), white, 0.15, 0.06)
	clay.paint(Vector3(0, 0.29, -0.6), Vector3(0.3, 0.36, 0.24), white, 0.2, 0.08)
	save(clay.skin(), "dog_corgi")

	clay = Sculpt.new()
	clay.cell = 0.0185
	clay.ball(Vector3(0, 0.76, 0.48), Vector3(0.38, 0.32, 0.35), main, 0.05)
	clay.ball(Vector3(0, 0.7, 0.53), Vector3(0.34, 0.22, 0.26), white, 0.06)
	clay.limb(Vector3(0, 0.71, 0.57), Vector3(0, 0.69, 0.74), 0.088, 0.058, white, 0.05)
	for side: float in [-1.0, 1.0]:
		path_limb(clay, [Vector3(side * 0.12, 0.87, 0.42), Vector3(side * 0.175, 0.99, 0.41), Vector3(side * 0.198, 1.075, 0.41)], [0.08, 0.066, 0.022], main, 0.025)
		clay.paint(Vector3(side * 0.175, 0.975, 0.475), Vector3(0.09, 0.2, 0.075), fur(Color("#f7c2ab")), 0.2, 0.0, Vector3(0, 0, -side * 0.28))
	clay.limb(Vector3(0, 0.645, 0.64), Vector3(0, 0.64, 0.725), 0.038, 0.03, white, 0.02)
	clay.paint(Vector3(0, 0.68, 0.68), Vector3(0.36, 0.2, 0.3), white, 0.14)
	clay.paint(Vector3(0, 0.84, 0.64), Vector3(0.075, 0.36, 0.24), white, 0.22)
	smile(clay, Vector3(0, 0.65, 0.765), 0.07)
	var kit := clay.skin()
	nose(kit, Vector3(0, 0.73, 0.795), 0.076)
	kit.ball(Vector3(0, 0.615, 0.755), Vector3(0.054, 0.018, 0.08), Color("#ee8089"), 10, Vector3(0.55, 0, 0))
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.095, 0.785, 0.628), 0.08, side)
	jewel(kit, Vector3(0, 0.555, 0.405), 0.165, 0.45, Color("#2e8f6d"), Color("#7af0c0"))
	save(kit, "dog_corgi_head")

	clay = Sculpt.new()
	clay.cell = 0.018
	clay.ball(Vector3(0, 0.45, -0.54), Vector3(0.13, 0.13, 0.13), main, 0.03)
	clay.ball(Vector3(0, 0.48, -0.59), Vector3(0.09, 0.1, 0.1), white, 0.03)
	save(clay.skin(), "dog_corgi_tail")
	paw("dog_corgi_leg", 0.2, 0.066, white, white)


## Slim and tall, white with black spots all over.
func _dalmatian() -> void:
	var white := fur(Color("#fbf8f1"))
	var black := fur(BLACKISH)
	var dotted := func(p: Vector3, color: Color) -> Color:
		var there := smoothstep(0.0, 0.16, spots(p, 0.125, 0.36))
		return Color(color.lerp(Color(BLACKISH, color.a), there), color.a)
	var clay := Sculpt.new()
	clay.cell = 0.0195
	clay.ball(Vector3(0, 0.66, 0.2), Vector3(0.32, 0.42, 0.38), white, 0.07)
	clay.ball(Vector3(0, 0.68, -0.08), Vector3(0.27, 0.28, 0.58), white, 0.1)  # a slim waist
	clay.ball(Vector3(0, 0.68, -0.3), Vector3(0.3, 0.32, 0.32), white, 0.08)
	clay.limb(Vector3(0, 0.74, 0.27), Vector3(0, 0.98, 0.37), 0.125, 0.095, white, 0.06)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.105, 0.56, 0.22), Vector3(0.14, 0.34, 0.19), white, 0.05)
		clay.ball(Vector3(side * 0.11, 0.57, -0.31), Vector3(0.16, 0.36, 0.26), white, 0.05)
	clay.tint = dotted
	save(clay.skin(), "dog_dalmatian")

	clay = Sculpt.new()
	clay.cell = 0.0165
	clay.ball(Vector3(0, 1.11, 0.42), Vector3(0.31, 0.29, 0.34), white, 0.05)
	clay.ball(Vector3(0, 1.05, 0.47), Vector3(0.27, 0.21, 0.26), white, 0.05)
	clay.limb(Vector3(0, 1.055, 0.52), Vector3(0, 1.03, 0.71), 0.083, 0.063, white, 0.045)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.032, 1.015, 0.71), Vector3(0.085, 0.08, 0.1), white, 0.025)
		path_limb(clay, [Vector3(side * 0.115, 1.2, 0.38), Vector3(side * 0.18, 1.15, 0.4), Vector3(side * 0.19, 1.03, 0.43), Vector3(side * 0.175, 0.98, 0.45)], [0.036, 0.05, 0.046, 0.018], black, 0.018)
	clay.limb(Vector3(0, 0.975, 0.62), Vector3(0, 0.97, 0.7), 0.036, 0.028, white, 0.02)
	smile(clay, Vector3(0, 0.98, 0.735), 0.066)
	clay.tint = func(p: Vector3, color: Color) -> Color:
		var there := smoothstep(0.0, 0.2, spots(p + Vector3(0.31, 0.0, 0.0), 0.085, 0.34)) * smoothstep(0.7, 0.6, p.z)
		return Color(color.lerp(Color(BLACKISH, color.a), there), color.a)
	var kit := clay.skin()
	nose(kit, Vector3(0, 1.066, 0.772), 0.074)
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.08, 1.135, 0.562), 0.076, side)
	jewel(kit, Vector3(0, 0.915, 0.345), 0.117, 0.42, Color("#c8252f"), Color("#ff6a72"))
	save(kit, "dog_dalmatian_head")

	clay = Sculpt.new()
	clay.cell = 0.0155
	path_limb(clay, [Vector3(0, 0.76, -0.44), Vector3(0, 0.77, -0.6), Vector3(0, 0.83, -0.74), Vector3(0, 0.94, -0.83)], [0.04, 0.032, 0.026, 0.015], white, 0.02)
	clay.tint = dotted
	save(clay.skin(), "dog_dalmatian_tail")
	leg("dog_dalmatian_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.0165
		foot.limb(Vector3(0, 0.52, 0), Vector3(0, 0.28, -0.012), 0.066, 0.042, white, 0.03)
		foot.limb(Vector3(0, 0.28, -0.012), Vector3(0, 0.05, 0.004), 0.041, 0.036, white, 0.03)
		foot.ball(Vector3(0, 0.036, 0.028), Vector3(0.1, 0.072, 0.14), white, 0.02)
		foot.tint = func(p: Vector3, color: Color) -> Color:
			return Color(color.lerp(Color(BLACKISH, color.a), smoothstep(0.0, 0.16, spots(p + Vector3(0.5, 0.04, 0), 0.1, 0.34))), color.a))


# ---------------------------------------------------------------- cats

func whiskers(kit: MeshKit, at: Vector3, long: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.pipe(at + Vector3(side * 0.045, -i * 0.008, 0), at + Vector3(side * long, 0.02 - i * 0.026, -0.015), 0.0022, Color("#fffdf8"))


func cat_mouth(clay: Sculpt, at: Vector3) -> void:
	var line := fur(Color("#6a4038"))
	clay.paint(at + Vector3(0, 0.012, 0.01), Vector3(0.008, 0.03, 0.05), line, 0.3)
	for side: float in [-1.0, 1.0]:
		clay.paint(at + Vector3(side * 0.021, 0, 0), Vector3(0.044, 0.01, 0.07), line, 0.35, 0.0, Vector3(0, 0, side * 0.4))


## A cloud of cream with a flat face and copper eyes.
func _persian() -> void:
	var cream := fur(Color("#fff3e0"))
	var peach := fur(Color("#eec59a"))
	var clay := Sculpt.new()
	clay.cell = 0.0205
	clay.lump_size = 0.085
	clay.lump_depth = 0.017
	clay.ball(Vector3(0, 0.36, 0.1), Vector3(0.42, 0.42, 0.4), cream, 0.08, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.35, -0.12), Vector3(0.43, 0.4, 0.44), cream, 0.08, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.44, 0.24), Vector3(0.38, 0.34, 0.24), cream, 0.05, Vector3.ZERO, true)
	for i in 7:  # a ruff
		var turn := (i - 3) * 0.42
		clay.limb(Vector3(sin(turn) * 0.13, 0.5, 0.2 + cos(turn) * 0.1), Vector3(sin(turn) * 0.19, 0.29 + absf(turn) * 0.05, 0.22 + cos(turn) * 0.12), 0.068, 0.028, cream, 0.03)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var z := 0.14 - i * 0.1
			clay.limb(Vector3(side * 0.16, 0.34, z), Vector3(side * 0.19, 0.13, z - 0.02), 0.08, 0.042, cream, 0.05)
	clay.paint(Vector3(0, 0.56, -0.12), Vector3(0.36, 0.22, 0.6), peach, 0.6, 0.1)
	clay.tint = strands(0.045)
	save(clay.skin(), "cat_persian")

	clay = Sculpt.new()
	clay.cell = 0.0165
	clay.ball(Vector3(0, 0.67, 0.28), Vector3(0.42, 0.33, 0.3), cream, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.125, 0.61, 0.3), Vector3(0.22, 0.21, 0.23), cream, 0.05)
		path_limb(clay, [Vector3(side * 0.17, 0.62, 0.3), Vector3(side * 0.235, 0.55, 0.3), Vector3(side * 0.25, 0.49, 0.29)], [0.07, 0.045, 0.012], cream, 0.025)
		clay.ball(Vector3(side * 0.03, 0.605, 0.42), Vector3(0.085, 0.066, 0.06), cream, 0.022)
		clay.limb(Vector3(side * 0.145, 0.79, 0.27), Vector3(side * 0.185, 0.865, 0.28), 0.052, 0.018, peach, 0.025)  # tiny ears, wide apart
		clay.paint(Vector3(side * 0.166, 0.83, 0.315), Vector3(0.05, 0.07, 0.05), fur(Color("#f3b1a6")), 0.25)
	clay.ball(Vector3(0, 0.575, 0.4), Vector3(0.085, 0.05, 0.07), cream, 0.02)
	clay.paint(Vector3(0, 0.655, 0.44), Vector3(0.16, 0.13, 0.12), peach, 0.6)
	clay.paint(Vector3(0, 0.8, 0.34), Vector3(0.2, 0.16, 0.24), peach, 0.6)
	cat_mouth(clay, Vector3(0, 0.588, 0.445))
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.648, 0.442), Vector3(0.042, 0.026, 0.022), Color("#e07f80"), Vector3(-0.1, 0, PI))
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.088, 0.688, 0.385), 0.094, side, Color("#d9731c"), 0.3)
		kit.ball(Vector3(side * 0.0905, 0.688, 0.404), Vector3(0.056, 0.062, 0.05), Color("#0d0908"), 12, Vector3(0, side * 0.3, 0))
		kit.ball(Vector3(side * 0.09 + 0.013, 0.708, 0.43), Vector3.ONE * 0.022, Color.WHITE, 7)
	whiskers(kit, Vector3(0, 0.615, 0.445), 0.23)
	jewel(kit, Vector3(0, 0.5, 0.262), 0.15, 0.45, Color("#7d5cc4"), Color("#d3a6ff"))
	save(kit, "cat_persian_head")

	clay = Sculpt.new()
	clay.cell = 0.018
	clay.lump_size = 0.06
	clay.lump_depth = 0.006
	path_limb(clay, [Vector3(0, 0.42, -0.3), Vector3(0, 0.5, -0.44), Vector3(0, 0.66, -0.52), Vector3(0, 0.83, -0.48), Vector3(0, 0.93, -0.4)], [0.05, 0.085, 0.11, 0.1, 0.03], cream, 0.03, true)
	clay.paint(Vector3(0, 0.92, -0.42), Vector3(0.26, 0.24, 0.24), peach, 0.5)
	clay.tint = strands(0.05)
	save(clay.skin(), "cat_persian_tail")
	paw("cat_persian_leg", 0.22, 0.064, cream, cream, 0.0165)


## Slender, with a wedge face, very big ears, dark points and sapphire eyes.
func _siamese() -> void:
	var cream := fur(Color("#f3e4cd"))
	var seal := fur(Color("#43302a"))
	var clay := Sculpt.new()
	clay.cell = 0.0195
	clay.ball(Vector3(0, 0.45, 0.13), Vector3(0.21, 0.27, 0.28), cream, 0.06)
	clay.ball(Vector3(0, 0.45, -0.07), Vector3(0.19, 0.21, 0.46), cream, 0.08)
	clay.ball(Vector3(0, 0.46, -0.24), Vector3(0.21, 0.24, 0.26), cream, 0.06)
	clay.limb(Vector3(0, 0.5, 0.18), Vector3(0, 0.71, 0.27), 0.085, 0.066, cream, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.07, 0.38, 0.14), Vector3(0.09, 0.22, 0.13), cream, 0.04)
		clay.ball(Vector3(side * 0.078, 0.39, -0.24), Vector3(0.11, 0.25, 0.2), cream, 0.04)
	clay.paint(Vector3(0, 0.6, -0.12), Vector3(0.2, 0.16, 0.7), fur(Color("#d6b891")), 0.6)
	save(clay.skin(), "cat_siamese")

	clay = Sculpt.new()
	clay.cell = 0.015
	clay.ball(Vector3(0, 0.83, 0.3), Vector3(0.28, 0.25, 0.27), cream, 0.05)
	clay.limb(Vector3(0, 0.79, 0.36), Vector3(0, 0.765, 0.455), 0.075, 0.042, seal, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.022, 0.755, 0.45), Vector3(0.062, 0.05, 0.055), seal, 0.02)
		path_limb(clay, [Vector3(side * 0.095, 0.9, 0.28), Vector3(side * 0.165, 1.0, 0.28), Vector3(side * 0.2, 1.08, 0.28)], [0.066, 0.05, 0.01], seal, 0.022)
		clay.paint(Vector3(side * 0.165, 0.985, 0.326), Vector3(0.06, 0.15, 0.06), fur(Color("#c98f86")), 0.25, 0.0, Vector3(0, 0, -side * 0.42))
	clay.ball(Vector3(0, 0.73, 0.425), Vector3(0.06, 0.038, 0.06), seal, 0.02)
	clay.paint(Vector3(0, 0.79, 0.43), Vector3(0.26, 0.26, 0.24), seal, 0.32)
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.78, 0.487), Vector3(0.034, 0.022, 0.02), Color("#8d5a58"), Vector3(0.1, 0, PI))
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.066, 0.848, 0.403), 0.076, side, Color("#3e9bf0"), 0.35, true)
	whiskers(kit, Vector3(0, 0.765, 0.475), 0.19)
	jewel(kit, Vector3(0, 0.67, 0.25), 0.081, 0.45, Color("#1f5fae"), Color("#7fd0ff"))
	save(kit, "cat_siamese_head")

	clay = Sculpt.new()
	clay.cell = 0.0145
	path_limb(clay, [Vector3(0, 0.52, -0.35), Vector3(0, 0.55, -0.49), Vector3(0, 0.68, -0.58), Vector3(0, 0.86, -0.58), Vector3(0, 0.99, -0.5), Vector3(0, 1.0, -0.42)], [0.03, 0.026, 0.025, 0.024, 0.022, 0.015], seal, 0.018)
	save(clay.skin(), "cat_siamese_tail")
	leg("cat_siamese_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.0145
		foot.limb(Vector3(0, 0.36, 0), Vector3(0, 0.19, 0), 0.047, 0.03, cream, 0.025)
		foot.limb(Vector3(0, 0.19, 0), Vector3(0, 0.035, 0.004), 0.029, 0.027, seal, 0.025)
		foot.ball(Vector3(0, 0.027, 0.02), Vector3(0.075, 0.054, 0.1), seal, 0.015)
		foot.paint(Vector3(0, 0.08, 0), Vector3(0.2, 0.3, 0.3), seal, 0.4))


## As big as a dog, with a lion's ruff, a lynx's ears and an enormous tail.
func _mainecoon() -> void:
	var look := {"main": Color("#a4784c"), "stripe": Color("#4d3322")}
	var main := fur(look["main"])
	var cream := fur(Color("#fbeed8"))
	var dark := fur(look["stripe"])
	var clay := Sculpt.new()
	clay.cell = 0.0235
	clay.lump_size = 0.09
	clay.lump_depth = 0.012
	clay.ball(Vector3(0, 0.49, 0.17), Vector3(0.37, 0.4, 0.4), main, 0.08, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.48, -0.08), Vector3(0.36, 0.36, 0.6), main, 0.09, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.49, -0.31), Vector3(0.38, 0.38, 0.34), main, 0.08, Vector3.ZERO, true)
	clay.limb(Vector3(0, 0.55, 0.23), Vector3(0, 0.7, 0.32), 0.15, 0.13, main, 0.05)
	for i in 9:  # the ruff
		var turn := (i - 4) * 0.36
		clay.limb(Vector3(sin(turn) * 0.13, 0.67, 0.25 + cos(turn) * 0.1), Vector3(sin(turn) * 0.23, 0.4 + absf(turn) * 0.07, 0.28 + cos(turn) * 0.14), 0.08, 0.026, cream, 0.03)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.12, 0.4, 0.19), Vector3(0.15, 0.3, 0.2), main, 0.05)
		clay.ball(Vector3(side * 0.13, 0.41, -0.31), Vector3(0.19, 0.34, 0.3), main, 0.05)
		for i in 4:
			var z := 0.05 - i * 0.09
			clay.limb(Vector3(side * 0.1, 0.38, z), Vector3(side * 0.09, 0.24, z - 0.04), 0.055, 0.014, cream, 0.02)
	clay.paint(Vector3(0, 0.28, -0.05), Vector3(0.3, 0.16, 0.8), cream, 0.25)
	clay.paint(Vector3(0, 0.69, -0.15), Vector3(0.16, 0.12, 0.8), dark, 0.5)
	clay.tint = _tabby(look, func(p: Vector3) -> float: return p.z * 34.0)
	save(clay.skin(), "cat_mainecoon")

	clay = Sculpt.new()
	clay.cell = 0.0175
	clay.ball(Vector3(0, 0.84, 0.36), Vector3(0.36, 0.31, 0.32), main, 0.05)
	clay.limb(Vector3(0, 0.79, 0.42), Vector3(0, 0.775, 0.51), 0.095, 0.07, cream, 0.045)  # a square muzzle
	for side: float in [-1.0, 1.0]:
		path_limb(clay, [Vector3(side * 0.12, 0.8, 0.36), Vector3(side * 0.2, 0.73, 0.35), Vector3(side * 0.225, 0.66, 0.34)], [0.085, 0.062, 0.02], main, 0.04)
		clay.paint(Vector3(side * 0.2, 0.69, 0.38), Vector3(0.15, 0.16, 0.2), cream, 0.35)
		clay.ball(Vector3(side * 0.034, 0.765, 0.515), Vector3(0.09, 0.075, 0.08), cream, 0.025)
		path_limb(clay, [Vector3(side * 0.115, 0.94, 0.33), Vector3(side * 0.145, 1.08, 0.33), Vector3(side * 0.158, 1.13, 0.33)], [0.068, 0.034, 0.018], main, 0.025)
		clay.limb(Vector3(side * 0.158, 1.12, 0.33), Vector3(side * 0.18, 1.225, 0.325), 0.02, 0.006, dark, 0.01)  # tufts
		clay.paint(Vector3(side * 0.134, 1.03, 0.385), Vector3(0.065, 0.14, 0.07), cream, 0.3, 0.0, Vector3(0, 0, -side * 0.2))
		for i in 2:
			clay.paint(Vector3(side * 0.165, 0.84 - i * 0.05, 0.42), Vector3(0.12, 0.02, 0.16), dark, 0.4, 0.0, Vector3(0, 0, side * 0.3))
		clay.paint(Vector3(side * 0.085, 0.93, 0.48), Vector3(0.09, 0.05, 0.1), cream, 0.4)
	for x: float in [-0.055, 0.0, 0.055]:
		clay.paint(Vector3(x, 0.965, 0.44), Vector3(0.024, 0.13, 0.22), dark, 0.35)
	clay.ball(Vector3(0, 0.73, 0.49), Vector3(0.1, 0.065, 0.08), cream, 0.02)
	cat_mouth(clay, Vector3(0, 0.745, 0.553))
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.805, 0.568), Vector3(0.048, 0.032, 0.026), Color("#c56f66"), Vector3(0.1, 0, PI))
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.09, 0.876, 0.487), 0.086, side, Color("#b7c83a"), 0.3, true)
	whiskers(kit, Vector3(0, 0.775, 0.55), 0.27)
	jewel(kit, Vector3(0, 0.675, 0.305), 0.146, 0.5, Color("#9c2f2a"), Color("#ffb03a"))
	save(kit, "cat_mainecoon_head")

	clay = Sculpt.new()
	clay.cell = 0.0195
	clay.lump_size = 0.07
	clay.lump_depth = 0.007
	path_limb(clay, [Vector3(0, 0.55, -0.44), Vector3(0, 0.6, -0.61), Vector3(0, 0.76, -0.74), Vector3(0, 0.97, -0.75), Vector3(0, 1.14, -0.66), Vector3(0, 1.2, -0.58)], [0.055, 0.09, 0.115, 0.115, 0.08, 0.02], main, 0.03, true)
	clay.tint = _tabby(look, func(p: Vector3) -> float: return p.y * 34.0 - p.z * 14.0)
	clay.paint(Vector3(0, 1.17, -0.62), Vector3(0.24, 0.16, 0.26), dark, 0.3)
	save(clay.skin(), "cat_mainecoon_tail")
	paw("cat_mainecoon_leg", 0.36, 0.075, main, cream, 0.0175, 0.04)


## A small leopard: golden, with dark rings around rusty middles.
func _bengal() -> void:
	var gold := fur(Color("#e8a94e"))
	var pale := fur(Color("#fff0d4"))
	var dark := Color("#3a2115")
	var ringed := func(p: Vector3, color: Color) -> Color:
		var plain := smoothstep(0.5, 0.75, color.b)  # the belly has no rings
		var s := spots(Vector3(p.x, p.y, p.z * 0.8), 0.098, 0.52)
		var ring := smoothstep(0.02, 0.14, s) * (1.0 - smoothstep(0.42, 0.55, s)) * (1.0 - plain)
		var middle := smoothstep(0.42, 0.6, s) * (1.0 - plain)
		return Color(color.lerp(Color("#b8662a"), middle * 0.85).lerp(dark, ring), color.a)
	var clay := Sculpt.new()
	clay.cell = 0.0165
	clay.ball(Vector3(0, 0.43, 0.15), Vector3(0.27, 0.31, 0.32), gold, 0.07)
	clay.ball(Vector3(0, 0.43, -0.07), Vector3(0.23, 0.25, 0.54), gold, 0.09)
	clay.ball(Vector3(0, 0.45, -0.27), Vector3(0.26, 0.29, 0.3), gold, 0.07)
	clay.limb(Vector3(0, 0.48, 0.2), Vector3(0, 0.63, 0.3), 0.105, 0.085, gold, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.088, 0.35, 0.16), Vector3(0.12, 0.24, 0.16), gold, 0.05)
		clay.ball(Vector3(side * 0.095, 0.37, -0.27), Vector3(0.14, 0.28, 0.24), gold, 0.05)
	clay.paint(Vector3(0, 0.37, 0.32), Vector3(0.17, 0.42, 0.16), pale, 0.18, 0.08)
	clay.paint(Vector3(0, 0.27, -0.04), Vector3(0.2, 0.12, 0.62), pale, 0.2)
	clay.tint = ringed
	save(clay.skin(), "cat_bengal")

	clay = Sculpt.new()
	clay.cell = 0.0155
	clay.ball(Vector3(0, 0.75, 0.33), Vector3(0.31, 0.27, 0.29), gold, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.068, 0.71, 0.38), Vector3(0.15, 0.14, 0.16), gold, 0.05)
		clay.ball(Vector3(side * 0.028, 0.7, 0.465), Vector3(0.078, 0.062, 0.07), pale, 0.025)
		path_limb(clay, [Vector3(side * 0.1, 0.84, 0.31), Vector3(side * 0.135, 0.93, 0.31), Vector3(side * 0.142, 0.955, 0.31)], [0.056, 0.03, 0.018], gold, 0.025)
		clay.paint(Vector3(side * 0.12, 0.9, 0.355), Vector3(0.058, 0.1, 0.06), fur(Color("#f3b8a0")), 0.25, 0.0, Vector3(0, 0, -side * 0.28))
		for i in 2:
			clay.paint(Vector3(side * 0.135, 0.76 - i * 0.05, 0.39), Vector3(0.12, 0.017, 0.16), fur(dark), 0.4, 0.0, Vector3(0, 0, side * 0.3))
	for i in 4:
		clay.paint(Vector3((i - 1.5) * 0.045, 0.865, 0.4), Vector3(0.019, 0.12, 0.24), fur(dark), 0.35, 0.0, Vector3(0, 0, -(i - 1.5) * 0.12))
	clay.ball(Vector3(0, 0.672, 0.44), Vector3(0.08, 0.05, 0.07), pale, 0.02)
	clay.paint(Vector3(0, 0.69, 0.48), Vector3(0.2, 0.12, 0.16), pale, 0.18)
	cat_mouth(clay, Vector3(0, 0.682, 0.492))
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.728, 0.502), Vector3(0.04, 0.027, 0.022), Color("#c96a52"), Vector3(0.1, 0, PI))
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.077, 0.78, 0.438), 0.082, side, Color("#4fc06a"), 0.32, true)
	whiskers(kit, Vector3(0, 0.705, 0.485), 0.2)
	jewel(kit, Vector3(0, 0.595, 0.277), 0.1, 0.5, Color("#1d1a20"), Color("#58e08a"))
	save(kit, "cat_bengal_head")

	clay = Sculpt.new()
	clay.cell = 0.0145
	path_limb(clay, [Vector3(0, 0.51, -0.4), Vector3(0, 0.55, -0.53), Vector3(0, 0.68, -0.61), Vector3(0, 0.84, -0.6), Vector3(0, 0.95, -0.52)], [0.036, 0.034, 0.033, 0.033, 0.026], gold, 0.02)
	clay.tint = func(p: Vector3, color: Color) -> Color:
		var band := smoothstep(0.1, 0.5, sin(p.y * 52.0 - p.z * 26.0))
		return Color(color.lerp(dark, 1.0 if p.y > 0.93 else band), color.a)
	save(clay.skin(), "cat_bengal_tail")
	leg("cat_bengal_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.0145
		foot.limb(Vector3(0, 0.34, 0), Vector3(0, 0.17, 0), 0.06, 0.04, gold, 0.025)
		foot.limb(Vector3(0, 0.17, 0), Vector3(0, 0.04, 0.004), 0.038, 0.036, gold, 0.025)
		foot.ball(Vector3(0, 0.032, 0.024), Vector3(0.092, 0.062, 0.12), gold, 0.015)
		foot.tint = func(p: Vector3, color: Color) -> Color:
			return Color(color.lerp(dark, smoothstep(0.2, 0.6, sin(p.y * 48.0 + p.z * 14.0)) * smoothstep(0.05, 0.08, p.y)), color.a))


# ---------------------------------------------------------------- llamas

## Deep chestnut wool, a cream face and socks, and a finely woven blanket from the Andes.
func _brown() -> void:
	_fine_llama("brown", {"wool": Color("#6d3a22"), "curl": Color("#824829"), "face": Color("#f6e3c4"), "sock": Color("#f6e3c4"), "nose": Color("#5b3a2e"),
			"cloth": _andes, "tassels": [Color("#e0452f"), Color("#f2b632"), Color("#23978f")], "band": Color("#c22f3a"), "trim": GOLD, "gem": Color("#3fd0c0")})


## Snow white, with royal blue and gold.
func _white() -> void:
	_fine_llama("white", {"wool": Color("#fdfcfa"), "curl": Color("#ffffff"), "face": Color("#fffdf8"), "sock": Color("#fffdf8"), "nose": Color("#c98f86"),
			"cloth": _royal, "tassels": [GOLD, Color("#2a57b8")], "band": Color("#2450b0"), "trim": GOLD, "gem": Color("#58b4ff")})


func _fine_llama(coat: String, look: Dictionary) -> void:
	var wool := fur(look["wool"])
	var curl := fur(look["curl"])
	var face := fur(look["face"])
	var clay := Sculpt.new()
	clay.cell = 0.038
	clay.lump_size = 0.15
	clay.lump_depth = 0.05
	var trunk := func(to: Sculpt, woolly: bool) -> void:
		to.ball(Vector3(0, 0.92, -0.08), Vector3(0.76, 0.72, 1.12), wool, 0.1, Vector3.ZERO, woolly)
		to.ball(Vector3(0, 0.97, 0.3), Vector3(0.66, 0.68, 0.54), curl, 0.14, Vector3.ZERO, woolly)
		to.ball(Vector3(0, 0.97, -0.4), Vector3(0.72, 0.68, 0.54), curl, 0.14, Vector3.ZERO, woolly)
	trunk.call(clay, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.2, 0.66, 0.34), Vector3(0.34, 0.46, 0.38), wool, 0.1, Vector3.ZERO, true)
		clay.ball(Vector3(side * 0.2, 0.68, -0.38), Vector3(0.38, 0.52, 0.46), wool, 0.1, Vector3.ZERO, true)
	clay.ball(Vector3(0, 1.1, -0.7), Vector3(0.28, 0.32, 0.28), curl, 0.05, Vector3(-0.5, 0, 0), true)
	var kit := clay.skin()
	var cloth := Sculpt.new()
	cloth.cell = 0.025
	cloth.puff = 0.066
	cloth.clip = AABB(Vector3(-0.64, 0.66, -0.4), Vector3(1.28, 0.9, 0.62))
	trunk.call(cloth, false)
	cloth.tint = look["cloth"]
	add(kit, cloth.skin())
	for side: float in [-1.0, 1.0]:
		for i in 9:  # tassels along the hem
			var at := Vector3(side * 0.425, 0.65, -0.375 + i * 0.0715)
			kit.tube(at - Vector3(0, 0.065, 0), 0.03, 0.013, 0.13, look["tassels"][i % look["tassels"].size()], Vector3.ZERO, 7)
			kit.ball(at, Vector3.ONE * 0.044, look["trim"], 6)
	save(kit, "llama_" + coat)

	clay = Sculpt.new()
	clay.cell = 0.0275
	clay.lump_size = 0.13
	clay.lump_depth = 0.04
	clay.limb(Vector3(0, 0.98, 0.34), Vector3(0, 1.7, 0.56), 0.25, 0.165, curl, 0.05, true)
	clay.ball(Vector3(0, 1.84, 0.62), Vector3(0.35, 0.34, 0.4), face, 0.06)
	clay.ball(Vector3(0, 1.79, 0.82), Vector3(0.23, 0.2, 0.32), face, 0.09)
	clay.ball(Vector3(0, 2.03, 0.55), Vector3(0.4, 0.3, 0.38), curl, 0.04, Vector3.ZERO, true)  # a big tuft
	clay.ball(Vector3(0, 2.02, 0.7), Vector3(0.22, 0.2, 0.18), curl, 0.05, Vector3.ZERO, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.16, 1.77, 0.57), Vector3(0.2, 0.28, 0.26), curl, 0.06, Vector3.ZERO, true)
		clay.limb(Vector3(side * 0.15, 2.02, 0.53), Vector3(side * 0.21, 2.22, 0.51), 0.05, 0.06, wool, 0.03)
		clay.limb(Vector3(side * 0.21, 2.22, 0.51), Vector3(side * 0.165, 2.38, 0.55), 0.057, 0.016, wool, 0.03)
		clay.paint(Vector3(side * 0.19, 2.2, 0.59), Vector3(0.066, 0.26, 0.09), fur(Color("#efb0a4")), 0.2)
		clay.paint(Vector3(side * 0.045, 1.815, 0.97), Vector3(0.05, 0.045, 0.1), fur(Color("#54362c")), 0.2)
		clay.paint(Vector3(side * 0.13, 1.76, 0.8), Vector3(0.12, 0.09, 0.14), fur(Color("#f6b7a8")), 0.4)
	clay.paint(Vector3(0, 1.835, 0.97), Vector3(0.14, 0.08, 0.12), fur(look["nose"]), 0.25)
	for side: float in [-1.0, 1.0]:
		clay.paint(Vector3(side * 0.065, 1.765, 0.95), Vector3(0.12, 0.02, 0.2), fur(Color("#7a5143")), 0.4, 0.0, Vector3(0, 0, side * 0.35))
	clay.paint(Vector3(0, 1.79, 0.985), Vector3(0.018, 0.07, 0.1), fur(Color("#7a5143")), 0.4)
	kit = clay.skin()
	var band: Color = look["band"]
	var trim: Color = look["trim"]
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.15, 1.868, 0.765), 0.125, side)
		for i in 3:  # long lashes
			kit.pipe(Vector3(side * (0.165 + i * 0.014), 1.92 - i * 0.012, 0.8 - i * 0.016), Vector3(side * (0.19 + i * 0.026), 1.958 - i * 0.02, 0.825 - i * 0.016), 0.004, Color("#2a1a16"))
		# A halter around the nose, with a tassel beside each ear.
		kit.pipe(Vector3(side * 0.128, 1.79, 0.84), Vector3(side * 0.2, 1.9, 0.62), 0.013, band)
		kit.ball(Vector3(side * 0.13, 1.79, 0.835), Vector3.ONE * 0.05, trim, 9)
		var knot := Vector3(side * 0.225, 1.95, 0.61)
		kit.ball(knot, Vector3.ONE * 0.065, trim, 9)
		for i in 2:
			var low := knot + Vector3(side * 0.018 * i, -0.1 - 0.05 * i, 0.012 - 0.05 * i)
			kit.pipe(knot, low, 0.009, trim)
			kit.tube(low - Vector3(0, 0.05, 0), 0.036, 0.014, 0.12, look["tassels"][i % look["tassels"].size()], Vector3.ZERO, 8)
	kit.ring(Vector3(0, 1.79, 0.845), 0.122, 0.014, band, Vector3(PI / 2.0 + 0.1, 0, 0), 18)
	# On its forehead a gem in gold.
	kit.ball(Vector3(0, 1.955, 0.79), Vector3(0.085, 0.1, 0.045), trim, 12, Vector3(-0.35, 0, 0))
	kit.ball(Vector3(0, 1.96, 0.808), Vector3(0.05, 0.064, 0.04), look["gem"], 10, Vector3(-0.35, 0, 0))
	# A broad collar with fringes and a bell.
	kit.tube(Vector3(0, 1.2, 0.41), 0.272, 0.25, 0.13, Color(band, MeshKit.CLOTH), Vector3(0.3, 0, 0), 22)
	for i in 14:
		var around := TAU * i / 14.0
		kit.ball(Vector3(0, 1.2, 0.41) + Basis(Vector3.RIGHT, 0.3) * Vector3(sin(around) * 0.264, 0, cos(around) * 0.264), Vector3(0.05, 0.05, 0.035), trim if i % 2 else look["gem"], 8, Vector3(0, around, 0))
	kit.ring(Vector3(0, 1.265, 0.43), 0.25, 0.017, trim, Vector3(0.3, 0, 0), 22)
	kit.ring(Vector3(0, 1.137, 0.391), 0.276, 0.017, trim, Vector3(0.3, 0, 0), 22)
	for i in 11:
		var turn := lerpf(-1.9, 1.9, i / 10.0)
		kit.tube(Vector3(sin(turn) * 0.285, 1.08 - cos(turn) * 0.07, 0.38 + cos(turn) * 0.275), 0.03, 0.014, 0.1, look["tassels"][i % look["tassels"].size()], Vector3.ZERO, 7)
	kit.tube(Vector3(0, 0.93, 0.68), 0.072, 0.034, 0.11, trim, Vector3.ZERO, 12)
	kit.ball(Vector3(0, 0.875, 0.68), Vector3.ONE * 0.05, Color("#8f6417"), 7)
	save(kit, "llama_%s_head" % coat)

	leg("llama_%s_leg" % coat, Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.lump_size = 0.1
		foot.lump_depth = 0.03
		foot.limb(Vector3(0, 0.6, 0), Vector3(0, 0.33, 0.01), 0.15, 0.115, wool, 0.05, true)
		foot.limb(Vector3(0, 0.36, 0.01), Vector3(0, 0.1, 0), 0.082, 0.07, fur(look["sock"]), 0.05)
		foot.ball(Vector3(0, 0.13, 0.01), Vector3(0.18, 0.14, 0.19), fur(look["sock"]), 0.04)
		foot.ball(Vector3(0, 0.045, 0.035), Vector3(0.17, 0.12, 0.23), fur(Color("#4a332a")), 0.01)
		foot.paint(Vector3(0, 0.05, 0.15), Vector3(0.022, 0.2, 0.12), fur(Color("#2f211b")), 0.3))


## Where on the blanket: x across from 0 on the back, y from -1 behind to 1 in front.
func _on_cloth(p: Vector3) -> Vector2:
	return Vector2(atan2(p.x, p.y - 0.62), (p.z + 0.09) / 0.31)


## Red with fine bands of color, and a row of stepped diamonds.
func _andes(p: Vector3, _color: Color) -> Color:
	var at := _on_cloth(p)
	var edge := absf(at.y)
	if edge > 0.9:
		return GOLD
	if edge > 0.8:
		return Color("#23786f")
	if edge > 0.72:
		return Color("#f4e2bd")
	if edge > 0.6:
		return Color("#e07a28") if fposmod(at.x * 9.0, 1.0) > 0.5 else Color("#5b2140")
	if edge > 0.54:
		return Color("#f4e2bd")
	var step := absf(fposmod(at.x / 0.36 + 0.5, 1.0) - 0.5) * 2.0 + edge / 0.54
	return Color("#f4e2bd") if step < 0.26 else Color("#5b2140") if step < 0.5 else GOLD if step < 0.72 else Color("#23978f") if step < 0.92 else Color("#c22f3a")


## Royal blue with golden stars and borders.
func _royal(p: Vector3, _color: Color) -> Color:
	var at := _on_cloth(p)
	var edge := absf(at.y)
	if edge > 0.86:
		return GOLD
	if edge > 0.77:
		return Color("#fffaf0")
	if edge > 0.7:
		return GOLD
	var x := absf(fposmod(at.x / 0.4 + 0.5, 1.0) - 0.5) * 2.0
	var y := edge / 0.7
	var star := sqrt(x) + sqrt(y)
	return Color("#fffaf0") if star < 0.62 else GOLD if star < 1.02 else Color("#1f47a4") if star < 1.24 else Color("#2f63cc")


# ---------------------------------------------------------------- birds

## One feather: long, thin and a little arched, from its root to its tip. `flat` is the way its flat side faces.
func feather(kit: MeshKit, root: Vector3, tip: Vector3, wide: float, color: Color, flat: Vector3, thick := 0.02) -> void:
	var along := tip - root
	kit.ball((root + tip) / 2.0, Vector3(wide, thick, along.length()), color, 9, Basis.looking_at(-along.normalized(), flat).get_euler())


## An open wing on the +x side. When the bird flies it lies on its belly, so y is forward and z is down.
func open_wing(called: String, shoulder: Vector3, span: float, deep: float, cover: Color, middle: Color, inner: Color, outer: Color, below: Color) -> void:
	var kit := MeshKit.new()
	var flat := Vector3(0, 0, -1)
	var wrist := shoulder + Vector3(span * 0.46, deep * 0.22, 0)
	var at := func(t: float) -> Vector3:  # along the front edge, from the shoulder to the last feather
		return shoulder.lerp(wrist, t / 0.55) if t < 0.55 else wrist.lerp(shoulder + Vector3(span * 0.66, deep * 0.1, 0), (t - 0.55) / 0.45)
	for i in 11:  # the big ones: inner feathers point back, outer ones spread like fingers
		var t := i / 10.0
		var turn := lerpf(0.05, 1.25, pow(t, 1.5))
		var long := deep * lerpf(0.95, 1.25, t) if t < 0.55 else span * 0.46
		var root: Vector3 = at.call(t)
		feather(kit, root, root + Vector3(sin(turn), -cos(turn), 0) * long + Vector3(0, 0, 0.004 * i), deep * 0.27, inner.lerp(outer, smoothstep(0.25, 0.6, t)).darkened(0.05 * (i % 2)), flat, 0.016)
	for i in 8:  # shorter ones over them
		var t := i / 7.0 * 0.92
		var turn := lerpf(0.05, 0.95, t * t)
		var root: Vector3 = at.call(t) + Vector3(0, 0, -0.012)
		feather(kit, root, root + Vector3(sin(turn), -cos(turn), 0) * deep * 0.62, deep * 0.27, middle.darkened(0.05 * (i % 2)), flat, 0.02)
	for i in 7:
		var root: Vector3 = at.call(i / 6.0 * 0.85) + Vector3(0, 0.01, -0.022)
		feather(kit, root + Vector3(0, 0.02, 0), root + Vector3(0.02, -deep * 0.34, 0), deep * 0.3, cover.lightened(0.04 * (i % 2)), flat, 0.034)
	for i in 6:  # seen from below
		var root: Vector3 = at.call(i / 5.0 * 0.8) + Vector3(0, 0, 0.012)
		feather(kit, root, root + Vector3(0.02, -deep * 0.6, 0), deep * 0.3, below, flat, 0.016)
	kit.pipe(shoulder + Vector3(-0.03, 0, 0), wrist, 0.034, cover)
	kit.ball(wrist, Vector3(0.075, 0.07, 0.06), cover, 9)
	kit.pipe(wrist, at.call(1.0), 0.024, cover)
	save(kit, called)


## Both wings closed, along the sides of a bird that sits.
func closed_wings(called: String, shoulder: Vector3, tip: Vector3, wide: float, cover: Color, middle: Color, outer: Color) -> void:
	var kit := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var top := shoulder * Vector3(side, 1, 1)
		var low := tip * Vector3(side, 1, 1)
		var flat := Vector3(side, 0.15, 0.25).normalized()
		var across := (low - top).normalized().cross(flat).normalized() * side
		for i in 5:
			var by := (i - 2) / 2.0
			feather(kit, top.lerp(low, 0.22) + across * by * wide * 0.22, low.lerp(top, 0.1 * absf(by) + 0.07 * i) + across * by * wide * 0.12 + flat * 0.004 * i, wide * 0.36, outer.darkened(0.06 * (i % 2)), flat, 0.026)
		for i in 5:
			var by := (i - 2) / 2.0
			feather(kit, top.lerp(low, 0.08) + across * by * wide * 0.3 + flat * 0.012, top.lerp(low, 0.62 - 0.05 * absf(by)) + across * by * wide * 0.3 + flat * 0.012, wide * 0.36, middle.darkened(0.05 * (i % 2)), flat, 0.034)
		var long := top.distance_to(low)
		kit.ball(top.lerp(low, 0.14) + flat * 0.008, Vector3(wide, 0.07, long * 0.42), cover, 14, Basis.looking_at((low - top).normalized(), flat).get_euler())
	save(kit, called)


func bird_leg(called: String, hip: float, color: Color, trousers: Color) -> void:
	var kit := MeshKit.new()
	kit.ball(Vector3(0, hip, 0), Vector3(0.085, 0.1, 0.1), trousers, 9)
	kit.pipe(Vector3(0, hip, 0), Vector3(0, 0.02, 0), 0.016, color)
	for toe: float in [-0.45, 0.35, PI - 0.4, PI + 0.4]:  # two forward, two back
		var end := Vector3(sin(toe) * 0.075, 0.014, cos(toe) * 0.075)
		kit.pipe(Vector3(0, 0.02, 0), end, 0.013, color)
		kit.ball(end, Vector3(0.018, 0.018, 0.026), BLACKISH, 5)
	save(kit, called)


## A scarlet macaw: red, yellow and blue, with a tail as long as itself.
func _parrot() -> void:
	var red := fur(Color("#e2261f"))
	var blue := Color("#1f62c9")
	var yellow := Color("#ffc928")
	var clay := Sculpt.new()
	clay.cell = 0.0175
	clay.ball(Vector3(0, 0.34, 0.02), Vector3(0.25, 0.36, 0.25), red, 0.05, Vector3(0.28, 0, 0))
	clay.ball(Vector3(0, 0.43, 0.06), Vector3(0.23, 0.24, 0.22), red, 0.06)
	clay.ball(Vector3(0, 0.23, -0.05), Vector3(0.17, 0.18, 0.2), red, 0.06, Vector3(0.6, 0, 0))
	for row in 3:
		for i in 5:
			var turn := (i - 2 + 0.5 * (row % 2)) * 0.45
			clay.ball(Vector3(sin(turn) * 0.105, 0.46 - row * 0.075, 0.07 + cos(turn) * 0.095 - row * 0.012), Vector3(0.075, 0.09, 0.04), red, 0.01, Vector3(0.2, turn, 0))
	clay.paint(Vector3(0, 0.3, -0.13), Vector3(0.2, 0.28, 0.14), fur(blue.lightened(0.15)), 0.25)
	save(clay.skin(), "bird_parrot")

	clay = Sculpt.new()
	clay.cell = 0.0155
	clay.ball(Vector3(0, 0.62, 0.1), Vector3(0.235, 0.24, 0.25), red, 0.05)
	clay.limb(Vector3(0, 0.48, 0.06), Vector3(0, 0.58, 0.09), 0.1, 0.1, red, 0.05)
	for side: float in [-1.0, 1.0]:  # bare white cheeks with fine red lines
		clay.paint(Vector3(side * 0.095, 0.605, 0.165), Vector3(0.1, 0.13, 0.15), fur(Color("#fdf5ea")), 0.12)
		for i in 3:
			clay.paint(Vector3(side * 0.11, 0.575 - i * 0.017, 0.17), Vector3(0.05, 0.006, 0.09), red, 0.4)
	var kit := clay.skin()
	kit.ball(Vector3(0, 0.635, 0.235), Vector3(0.1, 0.11, 0.13), Color("#fbeed2"), 14, Vector3(0.35, 0, 0))
	kit.ball(Vector3(0, 0.585, 0.285), Vector3(0.07, 0.11, 0.068), Color("#f3ddb2"), 12, Vector3(-0.1, 0, 0))
	kit.tube(Vector3(0, 0.525, 0.283), 0.002, 0.026, 0.06, Color("#4a3a34"), Vector3(0.15, 0, 0), 9)
	kit.ball(Vector3(0, 0.562, 0.215), Vector3(0.085, 0.07, 0.09), BLACKISH, 10)
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.094, 0.655, 0.168), 0.062, side, Color("#f7e27a"), 0.85)
	save(kit, "bird_parrot_head")

	kit = MeshKit.new()
	for i in 7:
		var by := (i - 3) / 3.0
		feather(kit, Vector3(by * 0.03, 0.24, -0.1), Vector3(by * 0.085, 0.09 + 0.02 * absf(by), -0.62 + absf(by) * 0.2), 0.07, Color("#e2261f") if i % 2 else blue, Vector3(0, 1, -0.3), 0.02)
	feather(kit, Vector3(0, 0.27, -0.09), Vector3(0, 0.17, -0.34), 0.12, Color("#5aa9e6"), Vector3(0, 1, -0.3), 0.026)
	save(kit, "bird_parrot_tail")
	open_wing("bird_parrot_wing", Vector3(0.1, 0.45, 0.0), 0.68, 0.33, Color("#e2261f"), yellow, Color("#2f9fd8"), blue, Color("#e8622c"))
	closed_wings("bird_parrot_fold", Vector3(0.122, 0.5, 0.03), Vector3(0.062, 0.12, -0.24), 0.22, Color("#e2261f"), yellow, blue)
	bird_leg("bird_parrot_leg", 0.17, Color("#5d5552"), Color("#c81f1a"))


## Round, with a face like a heart, long ear feathers and eyes like lamps.
func _owl() -> void:
	var brown := fur(Color("#8c6238"))
	var cream := fur(Color("#f8e8c8"))
	var dark := fur(Color("#4a3120"))
	var clay := Sculpt.new()
	clay.cell = 0.0185
	clay.ball(Vector3(0, 0.33, 0.0), Vector3(0.35, 0.42, 0.32), brown, 0.05, Vector3(0.12, 0, 0))
	clay.ball(Vector3(0, 0.25, -0.04), Vector3(0.28, 0.26, 0.28), brown, 0.06)
	for row in 5:  # rows of soft feathers on a pale belly
		for i in 5:
			var turn := (i - 2 + 0.5 * (row % 2)) * 0.36
			clay.ball(Vector3(sin(turn) * 0.15, 0.46 - row * 0.062, 0.01 + cos(turn) * (0.14 + 0.007 * row)), Vector3(0.085, 0.09, 0.05), cream, 0.01, Vector3(0.15, turn, 0))
			clay.paint(Vector3(sin(turn) * 0.165, 0.43 - row * 0.062, 0.03 + cos(turn) * 0.155), Vector3(0.026, 0.034, 0.1), dark, 0.35)
	save(clay.skin(), "bird_owl")

	clay = Sculpt.new()
	clay.cell = 0.0165
	clay.ball(Vector3(0, 0.6, 0.02), Vector3(0.38, 0.3, 0.32), brown, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.082, 0.605, 0.125), Vector3(0.19, 0.21, 0.09), cream, 0.018, Vector3(0, side * 0.32, 0))  # the face
		path_limb(clay, [Vector3(side * 0.1, 0.71, 0.06), Vector3(side * 0.165, 0.79, 0.04), Vector3(side * 0.205, 0.86, 0.02)], [0.045, 0.032, 0.008], dark, 0.02)
		clay.paint(Vector3(side * 0.16, 0.6, 0.1), Vector3(0.05, 0.27, 0.2), dark, 0.3, 0.0, Vector3(0, 0, side * 0.12))
		clay.paint(Vector3(side * 0.06, 0.7, 0.15), Vector3(0.12, 0.045, 0.14), cream, 0.3, 0.0, Vector3(0, 0, side * 0.5))
	clay.paint(Vector3(0, 0.69, 0.13), Vector3(0.05, 0.12, 0.14), dark, 0.3)
	clay.tint = func(p: Vector3, color: Color) -> Color:
		var there := smoothstep(0.1, 0.4, spots(p, 0.055, 0.4)) * (1.0 - smoothstep(0.3, 0.55, color.b))
		return Color(color.lerp(Color("#c99a5e"), there * 0.7), color.a)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		gem_eye(kit, Vector3(side * 0.08, 0.612, 0.162), 0.108, side, Color("#ffb01f"), 0.26)
	kit.ball(Vector3(0, 0.565, 0.185), Vector3(0.042, 0.075, 0.052), Color("#3a2c26"), 10, Vector3(-0.2, 0, 0))
	save(kit, "bird_owl_head")

	kit = MeshKit.new()  # closed eyelids, shown while it dozes
	for side: float in [-1.0, 1.0]:
		var way := Vector3(0, side * 0.26, 0)
		kit.ball(Vector3(side * 0.08, 0.612, 0.166), Vector3(0.116, 0.118, 0.084), Color("#d9b98a"), 14, way)
		kit.ball(Vector3(side * 0.083, 0.592, 0.2), Vector3(0.088, 0.012, 0.028), Color("#4a3120"), 10, way)
	save(kit, "bird_owl_lids")

	kit = MeshKit.new()
	for i in 5:
		var by := (i - 2) / 2.0
		feather(kit, Vector3(by * 0.05, 0.22, -0.11), Vector3(by * 0.13, 0.07 + 0.012 * absf(by), -0.27 + absf(by) * 0.03), 0.095, Color("#7a5330").darkened(0.12 * (i % 2)), Vector3(0, 1, -0.6), 0.024)
	save(kit, "bird_owl_tail")
	open_wing("bird_owl_wing", Vector3(0.13, 0.43, -0.02), 0.74, 0.4, Color("#7a5330"), Color("#b58a55"), Color("#8c6238"), Color("#5c3f27"), Color("#f1deb9"))
	closed_wings("bird_owl_fold", Vector3(0.17, 0.47, -0.01), Vector3(0.115, 0.12, -0.16), 0.29, Color("#7a5330"), Color("#a67b48"), Color("#5c3f27"))
	bird_leg("bird_owl_leg", 0.15, Color("#e3c489"), Color("#f0dcb4"))


## Pure white, with a golden crest that it opens when something is exciting.
func _cockatoo() -> void:
	var white := fur(Color("#fffcf4"))
	var shade := Color("#efe8d8")
	var clay := Sculpt.new()
	clay.cell = 0.0175
	clay.ball(Vector3(0, 0.34, 0.01), Vector3(0.28, 0.38, 0.27), white, 0.05, Vector3(0.22, 0, 0))
	clay.ball(Vector3(0, 0.43, 0.05), Vector3(0.25, 0.25, 0.23), white, 0.06)
	clay.ball(Vector3(0, 0.23, -0.06), Vector3(0.18, 0.18, 0.2), white, 0.06, Vector3(0.6, 0, 0))
	for row in 3:
		for i in 5:
			var turn := (i - 2 + 0.5 * (row % 2)) * 0.45
			clay.ball(Vector3(sin(turn) * 0.118, 0.46 - row * 0.078, 0.06 + cos(turn) * 0.1 - row * 0.01), Vector3(0.085, 0.1, 0.045), white, 0.01, Vector3(0.2, turn, 0))
	save(clay.skin(), "bird_cockatoo")

	clay = Sculpt.new()
	clay.cell = 0.0155
	clay.ball(Vector3(0, 0.63, 0.08), Vector3(0.25, 0.25, 0.26), white, 0.05)
	clay.limb(Vector3(0, 0.48, 0.05), Vector3(0, 0.59, 0.07), 0.115, 0.11, white, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.075, 0.585, 0.13), Vector3(0.12, 0.13, 0.13), white, 0.02)
		clay.paint(Vector3(side * 0.12, 0.6, 0.12), Vector3(0.05, 0.09, 0.1), fur(Color("#ffe08a")), 0.5)
	var kit := clay.skin()
	kit.ball(Vector3(0, 0.635, 0.212), Vector3(0.09, 0.105, 0.11), Color("#4b474c"), 14, Vector3(0.35, 0, 0))
	kit.ball(Vector3(0, 0.592, 0.252), Vector3(0.062, 0.1, 0.06), Color("#3b383d"), 12, Vector3(-0.1, 0, 0))
	kit.tube(Vector3(0, 0.54, 0.25), 0.002, 0.022, 0.05, Color("#2b282c"), Vector3(0.15, 0, 0), 9)
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.09, 0.665, 0.163), 0.062, side)
	save(kit, "bird_cockatoo_head")

	kit = MeshKit.new()  # the crest: feathers behind each other that curl forward at the tip
	for i in 6:
		var lean := lerpf(0.3, -0.75, i / 5.0)
		var root := Vector3(0, 0.71 - 0.003 * i * i, 0.13 - i * 0.022)
		var out := Vector3(0, cos(lean), sin(lean))
		var bend := root + out * (0.17 - 0.012 * absf(i - 2))
		var gold := Color("#ffc91f") if i % 2 else Color("#ffd94a")
		for side: float in [-1.0, 1.0]:
			feather(kit, root, bend + Vector3(side * 0.02, 0, 0), 0.062, gold, Vector3(side, 0, 0.35).normalized(), 0.03)
		feather(kit, bend - out * 0.045, bend + out * 0.035 + Vector3(0, 0, 0.05), 0.055, gold, Vector3.RIGHT, 0.034)
	save(kit, "bird_cockatoo_crest")

	kit = MeshKit.new()
	for i in 6:
		var by := (i - 2.5) / 2.5
		feather(kit, Vector3(by * 0.04, 0.24, -0.1), Vector3(by * 0.12, 0.1 + 0.012 * absf(by), -0.38 + absf(by) * 0.04), 0.085, Color("#fffcf4") if i % 2 else shade, Vector3(0, 1, -0.4), 0.022)
	save(kit, "bird_cockatoo_tail")
	open_wing("bird_cockatoo_wing", Vector3(0.11, 0.45, -0.01), 0.68, 0.35, Color("#fffcf4"), Color("#fbf6ea"), Color("#f7f0e0"), Color("#fffcf4"), Color("#ffe382"))
	closed_wings("bird_cockatoo_fold", Vector3(0.135, 0.5, 0.02), Vector3(0.07, 0.13, -0.2), 0.23, Color("#fffcf4"), Color("#f6f0e2"), shade)
	bird_leg("bird_cockatoo_leg", 0.17, Color("#4f4b50"), Color("#f7f1e4"))
