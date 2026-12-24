extends SceneTree
## Sculpts the animals and saves them to client/art/animals. Run again after changing something here:
##   godot --headless --path client -s ../tools/art/make_animals.gd [-- llama,cow]
## Every part is placed in the whole animal's coordinates, facing +z. Critter turns it around the pivots in critter.gd.

const Sculpt := preload("sculpt.gd")
const CREAM := Color("#ecdcbc")
const FLUFF := Color("#f6ead0")
const PINK := Color("#f2a9a2")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for animal: String in args[0].split(",") if args.size() else ["llama", "cow", "chicken", "chick", "duck", "mallard"]:
		call(animal)
	quit()


func fur(color: Color) -> Color:
	return Color(color, MeshKit.FUR)


func save(kit: MeshKit, called: String) -> void:
	var arrays := kit.build().surface_get_arrays(0)
	var mesh := ImporterMesh.new()
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.generate_lods(25.0, 60.0, [])  # simpler from far away
	ResourceSaver.save(mesh.get_mesh(), "res://art/animals/%s.res" % called, ResourceSaver.FLAG_COMPRESS)
	print(called, " triangles ", arrays[Mesh.ARRAY_INDEX].size() / 3)


## Big and dark, warm at the bottom, with a spark of light.
func eye(kit: MeshKit, at: Vector3, size: float, side: float) -> void:
	kit.ball(at, Vector3(size * 0.8, size, size * 0.8), Color("#241712"), 10)
	kit.ball(at + Vector3(side * size * 0.1, -size * 0.16, size * 0.14), Vector3(size * 0.56, size * 0.5, size * 0.6), Color("#6e4126"), 8)
	kit.ball(at + Vector3(side * size * 0.12, -size * 0.04, size * 0.2), Vector3(size * 0.42, size * 0.46, size * 0.52), Color("#140c0a"), 8)
	kit.ball(at + Vector3(side * size * 0.04 + size * 0.1, size * 0.25, size * 0.32), Vector3.ONE * size * 0.3, Color.WHITE, 6)


func leg(called: String, at: Vector3, shape: Callable) -> void:
	var clay := Sculpt.new()
	clay.cell = 0.03
	shape.call(clay, at)
	save(clay.skin(), called)


# ---------------------------------------------------------------- llama

func llama_body(clay: Sculpt, woolly: bool) -> void:
	clay.ball(Vector3(0, 0.9, -0.08), Vector3(0.7, 0.66, 1.08), fur(CREAM), 0.1, Vector3.ZERO, woolly)
	clay.ball(Vector3(0, 0.95, 0.3), Vector3(0.6, 0.62, 0.5), fur(FLUFF), 0.14, Vector3.ZERO, woolly)
	clay.ball(Vector3(0, 0.95, -0.4), Vector3(0.66, 0.62, 0.5), fur(FLUFF), 0.14, Vector3.ZERO, woolly)


func llama() -> void:
	var clay := Sculpt.new()
	clay.cell = 0.04
	clay.lump_size = 0.15
	clay.lump_depth = 0.04
	llama_body(clay, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.2, 0.66, 0.34), Vector3(0.3, 0.42, 0.34), fur(CREAM), 0.1, Vector3.ZERO, true)
		clay.ball(Vector3(side * 0.2, 0.68, -0.38), Vector3(0.34, 0.48, 0.42), fur(CREAM), 0.1, Vector3.ZERO, true)
	clay.ball(Vector3(0, 1.06, -0.68), Vector3(0.24, 0.28, 0.24), fur(FLUFF), 0.05, Vector3(-0.5, 0, 0), true)
	var kit := clay.skin()
	var cloth := Sculpt.new()
	cloth.cell = 0.027
	cloth.puff = 0.06
	cloth.clip = AABB(Vector3(-0.6, 0.72, -0.34), Vector3(1.2, 0.8, 0.54))
	llama_body(cloth, false)
	cloth.tint = woven
	add(kit, cloth.skin())
	for side: float in [-1.0, 1.0]:
		for i in 8:  # tassels along the hem
			var at := Vector3(side * 0.405, 0.71, -0.32 + i * 0.0715)
			kit.tube(at - Vector3(0, 0.05, 0), 0.026, 0.012, 0.1, [Color("#ffc84a"), Color("#cf3b32"), Color("#2f8f9b")][i % 3], Vector3.ZERO, 6)
			kit.ball(at, Vector3.ONE * 0.04, Color("#fff4dd"), 5)
	save(kit, "llama")

	clay = Sculpt.new()
	clay.cell = 0.03
	clay.lump_size = 0.12
	clay.lump_depth = 0.034
	clay.limb(Vector3(0, 0.98, 0.34), Vector3(0, 1.72, 0.56), 0.22, 0.145, fur(FLUFF), 0.05, true)
	clay.ball(Vector3(0, 1.84, 0.62), Vector3(0.35, 0.34, 0.4), fur(CREAM), 0.06)
	clay.ball(Vector3(0, 1.79, 0.82), Vector3(0.23, 0.2, 0.32), fur(FLUFF), 0.09)
	clay.ball(Vector3(0, 1.99, 0.57), Vector3(0.32, 0.2, 0.32), fur(FLUFF), 0.04, Vector3.ZERO, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.14, 1.77, 0.6), Vector3(0.17, 0.22, 0.24), fur(FLUFF), 0.06, Vector3.ZERO, true)
		clay.limb(Vector3(side * 0.13, 1.98, 0.53), Vector3(side * 0.18, 2.16, 0.51), 0.05, 0.058, fur(CREAM), 0.03)
		clay.limb(Vector3(side * 0.18, 2.16, 0.51), Vector3(side * 0.145, 2.31, 0.55), 0.055, 0.016, fur(CREAM), 0.03)
		clay.paint(Vector3(side * 0.165, 2.14, 0.59), Vector3(0.06, 0.24, 0.09), fur(Color("#eba79b")), 0.2)
		clay.paint(Vector3(side * 0.045, 1.815, 0.97), Vector3(0.05, 0.045, 0.1), fur(Color("#54362c")), 0.2)
		clay.paint(Vector3(side * 0.13, 1.76, 0.8), Vector3(0.12, 0.09, 0.14), fur(Color("#f6bfae")), 0.4)
	clay.paint(Vector3(0, 1.835, 0.97), Vector3(0.13, 0.075, 0.12), fur(Color("#a87562")), 0.25)
	clay.paint(Vector3(0, 1.758, 0.98), Vector3(0.1, 0.018, 0.2), fur(Color("#7a5143")), 0.4)
	for side: float in [-1.0, 1.0]:  # a smile
		clay.paint(Vector3(side * 0.075, 1.768, 0.93), Vector3(0.08, 0.02, 0.2), fur(Color("#7a5143")), 0.4, 0.0, Vector3(0, 0, side * 0.45))
	clay.paint(Vector3(0, 1.79, 0.985), Vector3(0.018, 0.08, 0.1), fur(Color("#7a5143")), 0.4)
	kit = clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.147, 1.865, 0.765), 0.115, side)
	# A bright collar with pompoms and a little bell.
	kit.tube(Vector3(0, 1.2, 0.41), 0.232, 0.222, 0.09, Color("#cf3b32"), Vector3(0.3, 0, 0), 16)
	kit.ring(Vector3(0, 1.245, 0.424), 0.225, 0.014, Color("#ffc84a"), Vector3(0.3, 0, 0), 16)
	kit.ring(Vector3(0, 1.155, 0.396), 0.235, 0.014, Color("#ffc84a"), Vector3(0.3, 0, 0), 16)
	for i in 9:
		var turn := lerpf(-1.9, 1.9, i / 8.0)
		kit.ball(Vector3(sin(turn) * 0.24, 1.13 - cos(turn) * 0.06, 0.39 + cos(turn) * 0.23), Vector3.ONE * 0.08, [Color("#cf3b32"), Color("#2f8f9b"), Color("#ffc84a")][i % 3], 7)
	kit.tube(Vector3(0, 1.0, 0.63), 0.06, 0.03, 0.09, Color("#eab93c"), Vector3.ZERO, 10)
	kit.ball(Vector3(0, 0.955, 0.63), Vector3.ONE * 0.04, Color("#8f6417"), 6)
	save(kit, "llama_head")

	leg("llama_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.lump_size = 0.11
		foot.lump_depth = 0.025
		foot.limb(Vector3(0, 0.6, 0), Vector3(0, 0.33, 0.01), 0.13, 0.1, fur(CREAM), 0.05, true)
		foot.limb(Vector3(0, 0.36, 0.01), Vector3(0, 0.1, 0), 0.078, 0.066, fur(CREAM), 0.05)
		foot.ball(Vector3(0, 0.13, 0.01), Vector3(0.17, 0.13, 0.18), fur(FLUFF), 0.04)
		foot.ball(Vector3(0, 0.045, 0.035), Vector3(0.17, 0.12, 0.23), fur(Color("#5d4336")), 0.01)
		foot.paint(Vector3(0, 0.05, 0.15), Vector3(0.022, 0.2, 0.12), fur(Color("#2f211b")), 0.3))


## Stripes, diamonds and small stitches.
func woven(p: Vector3, _color: Color) -> Color:
	var z := (p.z + 0.07) / 0.27  # -1 at the back, 1 in front
	var across := atan2(p.x, p.y - 0.62) / 0.23
	var edge := absf(z)
	if edge > 0.9:
		return Color("#ffc84a")
	if edge > 0.74:
		return Color("#2f8f9b")
	if edge > 0.62:
		return Color("#fff4dd")
	var diamond := absf(fposmod(across + 0.5, 1.0) - 0.5) * 2.0 + edge / 0.62
	return Color("#fff4dd") if diamond < 0.35 else Color("#2f8f9b") if diamond < 0.62 else Color("#ffc84a") if diamond < 0.85 else Color("#cf3b32")


func add(kit: MeshKit, more: MeshKit) -> void:
	var first := kit._verts.size()
	kit._verts.append_array(more._verts)
	kit._normals.append_array(more._normals)
	kit._colors.append_array(more._colors)
	for i in more._indices:
		kit._indices.append(first + i)


# ---------------------------------------------------------------- cow

const WHITE := Color("#f1e9dd")
const BLACK := Color("#37312f")
const HOOF := Color("#3b2f2b")


func cow() -> void:
	var clay := Sculpt.new()
	clay.cell = 0.04
	clay.ball(Vector3(0, 0.93, -0.1), Vector3(0.82, 0.76, 1.3), fur(WHITE), 0.1)
	clay.ball(Vector3(0, 0.98, 0.36), Vector3(0.66, 0.74, 0.62), fur(WHITE), 0.16)
	clay.ball(Vector3(0, 1.02, -0.56), Vector3(0.74, 0.66, 0.56), fur(WHITE), 0.16)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.24, 0.72, 0.42), Vector3(0.3, 0.5, 0.36), fur(WHITE), 0.12)
		clay.ball(Vector3(side * 0.25, 0.76, -0.56), Vector3(0.34, 0.56, 0.46), fur(WHITE), 0.12)
		for z: float in [-0.4, -0.26]:
			clay.limb(Vector3(side * 0.08, 0.48, z), Vector3(side * 0.09, 0.4, z), 0.034, 0.024, fur(PINK.darkened(0.06)), 0.03)
	clay.ball(Vector3(0, 0.56, -0.33), Vector3(0.38, 0.26, 0.38), fur(PINK), 0.05)
	for patch: Array in [[Vector3(0.38, 1.05, 0.2), Vector3(0.42, 0.62, 0.5)], [Vector3(-0.36, 1.12, -0.18), Vector3(0.56, 0.5, 0.52)], [Vector3(0.24, 1.2, -0.52), Vector3(0.52, 0.5, 0.42)],
			[Vector3(-0.32, 0.86, 0.44), Vector3(0.4, 0.42, 0.34)], [Vector3(-0.3, 0.8, -0.74), Vector3(0.4, 0.42, 0.34)], [Vector3(0.4, 0.74, -0.28), Vector3(0.2, 0.26, 0.26)], [Vector3(0.0, 1.32, 0.12), Vector3(0.3, 0.2, 0.26)]]:
		clay.paint(patch[0], patch[1], fur(BLACK), 0.06, 0.16)
	save(clay.skin(), "cow")

	clay = Sculpt.new()
	clay.cell = 0.033
	clay.limb(Vector3(0, 1.04, 0.46), Vector3(0, 1.32, 0.72), 0.26, 0.19, fur(WHITE), 0.05)
	clay.ball(Vector3(0, 1.42, 0.83), Vector3(0.45, 0.44, 0.46), fur(WHITE), 0.08)
	clay.ball(Vector3(0, 1.31, 1.0), Vector3(0.32, 0.32, 0.36), fur(WHITE), 0.1)
	clay.ball(Vector3(0, 1.22, 1.12), Vector3(0.36, 0.25, 0.25), fur(Color("#f7b3ab")), 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.34, 1.46, 0.74), Vector3(0.3, 0.17, 0.1), fur(BLACK), 0.05, Vector3(0.3, side * 0.25, side * -0.15))
		clay.paint(Vector3(side * 0.37, 1.45, 0.82), Vector3(0.2, 0.1, 0.12), fur(PINK), 0.2)
		clay.paint(Vector3(side * 0.2, 1.47, 0.92), Vector3(0.26, 0.36, 0.42), fur(BLACK), 0.07, 0.08)
		clay.paint(Vector3(side * 0.075, 1.255, 1.235), Vector3(0.06, 0.065, 0.1), fur(Color("#8d4a47")), 0.2)
		clay.limb(Vector3(side * 0.15, 1.6, 0.77), Vector3(side * 0.27, 1.66, 0.77), 0.05, 0.042, fur(Color("#dcc49a")), 0.02)
		clay.limb(Vector3(side * 0.27, 1.66, 0.77), Vector3(side * 0.32, 1.8, 0.8), 0.042, 0.014, fur(Color("#f0e2c4")), 0.02)
	clay.paint(Vector3(0, 1.17, 1.23), Vector3(0.24, 0.02, 0.2), fur(Color("#b0615c")), 0.4)
	clay.paint(Vector3(0, 1.28, 0.5), Vector3(0.36, 0.3, 0.3), fur(BLACK), 0.08, 0.14)
	for i in 5:
		clay.ball(Vector3((i - 2) * 0.045, 1.645 - 0.012 * absf(i - 2), 0.83 + 0.03 * (i % 2)), Vector3(0.09, 0.11, 0.14), fur(BLACK), 0.02, Vector3(0.5, 0, (i - 2) * -0.25))
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.158, 1.455, 1.015), Vector3(0.108, 0.124, 0.06), Color("#efe4d6"), 9)
		eye(kit, Vector3(side * 0.155, 1.45, 1.03), 0.115, side)
	kit.tube(Vector3(0, 1.12, 0.58), 0.262, 0.245, 0.075, Color("#7c4327"), Vector3(0.75, 0, 0), 16)
	kit.ring(Vector3(0, 1.145, 0.603), 0.25, 0.012, Color("#a8653d"), Vector3(0.75, 0, 0), 16)
	kit.box(Vector3(0, 0.955, 0.79), Vector3(0.09, 0.075, 0.03), Color("#eab93c"), Vector3(-0.5, 0, 0))
	kit.tube(Vector3(0, 0.86, 0.83), 0.095, 0.05, 0.13, Color("#eab93c"), Vector3.ZERO, 12)
	kit.ring(Vector3(0, 0.8, 0.83), 0.09, 0.014, Color("#c9952a"), Vector3.ZERO, 12)
	kit.ball(Vector3(0, 0.785, 0.83), Vector3.ONE * 0.06, Color("#8f6417"), 6)
	save(kit, "cow_head")

	clay = Sculpt.new()
	clay.cell = 0.026
	clay.limb(Vector3(0, 1.17, -0.8), Vector3(0, 1.0, -0.92), 0.05, 0.036, fur(WHITE), 0.03)
	clay.limb(Vector3(0, 1.0, -0.92), Vector3(0, 0.62, -0.94), 0.036, 0.026, fur(WHITE), 0.03)
	clay.ball(Vector3(0, 0.5, -0.94), Vector3(0.13, 0.28, 0.13), fur(BLACK), 0.03)
	clay.ball(Vector3(0.01, 0.38, -0.93), Vector3(0.06, 0.14, 0.06), fur(BLACK), 0.04)
	save(clay.skin(), "cow_tail")

	leg("cow_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.limb(Vector3(0, 0.66, 0), Vector3(0, 0.36, 0.01), 0.15, 0.1, fur(WHITE), 0.05)
		foot.ball(Vector3(0, 0.36, 0.015), Vector3(0.2, 0.19, 0.2), fur(WHITE), 0.05)
		foot.limb(Vector3(0, 0.36, 0.01), Vector3(0, 0.14, 0), 0.088, 0.085, fur(WHITE), 0.05)
		foot.ball(Vector3(0, 0.14, 0.01), Vector3(0.21, 0.11, 0.21), fur(WHITE.darkened(0.06)), 0.03)
		foot.ball(Vector3(0, 0.05, 0.03), Vector3(0.22, 0.14, 0.27), fur(HOOF), 0.01)
		foot.paint(Vector3(0, 0.04, 0.17), Vector3(0.024, 0.2, 0.13), fur(Color("#15100e")), 0.3))


# ---------------------------------------------------------------- hen

func chicken() -> void:
	var white := Color("#f4ecdf")
	var clay := Sculpt.new()
	clay.cell = 0.021
	clay.ball(Vector3(0, 0.4, 0.02), Vector3(0.44, 0.42, 0.5), fur(white), 0.08)
	clay.ball(Vector3(0, 0.45, 0.13), Vector3(0.36, 0.38, 0.32), fur(white), 0.1)
	clay.ball(Vector3(0, 0.48, -0.2), Vector3(0.28, 0.26, 0.3), fur(white), 0.12, Vector3(0.5, 0, 0))
	for i in 5:  # tail feathers, spread like a fan
		var fan := (i - 2) * 0.36
		clay.limb(Vector3(sin(fan) * 0.05, 0.52, -0.24), Vector3(sin(fan) * 0.2, 0.7 + cos(fan) * 0.06 - absf(fan) * 0.08, -0.37), 0.042, 0.05, fur(white.darkened(0.03 if i % 2 else 0.0)), 0.025)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.1, 0.24, 0.0), Vector3(0.17, 0.2, 0.2), fur(white), 0.05)
	for row in 3:  # rows of breast feathers
		for i in 5:
			var turn := (i - 2 + 0.5 * (row % 2)) * 0.42
			clay.ball(Vector3(sin(turn) * 0.19, 0.52 - row * 0.085, 0.11 + cos(turn) * (0.155 + 0.02 * row)), Vector3(0.1, 0.12, 0.06), fur(white), 0.012, Vector3(0.25, turn, 0))
	save(clay.skin(), "chicken")

	clay = Sculpt.new()
	clay.cell = 0.019
	clay.limb(Vector3(0, 0.5, 0.13), Vector3(0, 0.72, 0.2), 0.155, 0.105, fur(white), 0.05)
	clay.ball(Vector3(0, 0.76, 0.21), Vector3(0.23, 0.22, 0.23), fur(white), 0.05)
	for i in 8:
		var turn := TAU * i / 8.0
		clay.ball(Vector3(sin(turn) * 0.125, 0.56, 0.155 + cos(turn) * 0.125), Vector3(0.09, 0.13, 0.05), fur(white), 0.012, Vector3(-0.25, turn, 0))
	for i in 4:
		clay.ball(Vector3(0, [0.88, 0.915, 0.9, 0.85][i], 0.28 - i * 0.055), Vector3(0.045, [0.1, 0.13, 0.12, 0.09][i], 0.07), Color("#de3029"), 0.02, Vector3(0.3 - i * 0.25, 0, 0))
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.035, 0.64, 0.32), Vector3(0.06, 0.12, 0.05), Color("#de3029"), 0.01)
		clay.paint(Vector3(side * 0.1, 0.735, 0.27), Vector3(0.07, 0.06, 0.09), fur(Color("#f7a596")), 0.4)
	clay.limb(Vector3(0, 0.745, 0.31), Vector3(0, 0.72, 0.4), 0.046, 0.012, Color("#f4a32c"), 0.008)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.082, 0.79, 0.285), 0.062, side)
	save(kit, "chicken_head")

	clay = Sculpt.new()  # the wing on the +x side
	clay.cell = 0.019
	clay.ball(Vector3(0.21, 0.45, 0.02), Vector3(0.1, 0.23, 0.28), fur(white), 0.03)
	for i in 4:
		clay.limb(Vector3(0.225, 0.47 - i * 0.035, -0.04), Vector3(0.245, 0.47 - i * 0.06, -0.25 + i * 0.035), 0.034, 0.03, fur(white.darkened(0.05 + 0.03 * (i % 2))), 0.006)
	for i in 3:
		clay.limb(Vector3(0.235, 0.49 - i * 0.05, 0.06), Vector3(0.255, 0.475 - i * 0.055, -0.06), 0.034, 0.03, fur(white), 0.006)
	save(clay.skin(), "chicken_wing")

	clay = Sculpt.new()
	clay.cell = 0.015
	var orange := Color("#f0982c")
	clay.limb(Vector3(0, 0.24, 0), Vector3(0, 0.035, 0), 0.026, 0.02, orange, 0.02)
	for toe: float in [-0.55, 0.0, 0.55]:
		clay.limb(Vector3(0, 0.025, 0), Vector3(sin(toe) * 0.12, 0.018, cos(toe) * 0.12), 0.022, 0.013, orange, 0.015)
	clay.limb(Vector3(0, 0.025, 0), Vector3(0, 0.018, -0.07), 0.02, 0.012, orange, 0.015)
	save(clay.skin(), "chicken_leg")


func chick() -> void:
	var yellow := Color("#ffdc50")
	var clay := Sculpt.new()
	clay.cell = 0.016
	clay.lump_size = 0.06
	clay.lump_depth = 0.008
	clay.ball(Vector3(0, 0.19, 0), Vector3(0.27, 0.25, 0.28), fur(yellow), 0.04, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.35, 0.05), Vector3(0.23, 0.22, 0.22), fur(yellow), 0.05, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.23, -0.13), Vector3(0.1, 0.09, 0.12), fur(yellow.darkened(0.04)), 0.04, Vector3(0.6, 0, 0), true)
	for i in 3:
		clay.limb(Vector3(0, 0.44, 0.04), Vector3((i - 1) * 0.035, 0.49, 0.03 - 0.02 * (i % 2)), 0.016, 0.008, fur(yellow.lightened(0.2)), 0.015)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.13, 0.2, -0.02), Vector3(0.05, 0.12, 0.16), fur(yellow.darkened(0.07)), 0.012, Vector3(-0.35, 0, side * 0.2))
		clay.paint(Vector3(side * 0.09, 0.32, 0.135), Vector3(0.06, 0.05, 0.06), fur(Color("#ff9d6b")), 0.4)
		clay.limb(Vector3(side * 0.055, 0.08, 0.01), Vector3(side * 0.055, 0.02, 0.01), 0.014, 0.012, Color("#f08a24"), 0.01)
		for toe: float in [-0.5, 0.0, 0.5]:
			clay.limb(Vector3(side * 0.055, 0.015, 0.01), Vector3(side * 0.055 + sin(toe) * 0.055, 0.012, 0.01 + cos(toe) * 0.055), 0.013, 0.009, Color("#f08a24"), 0.01)
	clay.limb(Vector3(0, 0.34, 0.145), Vector3(0, 0.328, 0.2), 0.028, 0.009, Color("#f08a24"), 0.006)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.073, 0.375, 0.135), 0.05, side)
	save(kit, "chick")


# ---------------------------------------------------------------- ducks on the pond; y = 0 is the water

func duck() -> void:
	_swimmer("duck", Color("#f6f0e6"), Color("#f6f0e6"), Color("#e6ddcf"), Color("#f6f0e6"))


func mallard() -> void:
	_swimmer("mallard", Color("#7a4b35"), Color("#cfc5b6"), Color("#9c8d7d"), Color("#1f7a50"))


func _swimmer(called: String, breast: Color, back: Color, wing: Color, head: Color) -> void:
	var clay := Sculpt.new()
	clay.cell = 0.021
	clay.ball(Vector3(0, 0.03, -0.02), Vector3(0.32, 0.26, 0.5), fur(back), 0.05)
	clay.ball(Vector3(0, 0.06, 0.12), Vector3(0.27, 0.25, 0.25), fur(breast), 0.07)
	clay.limb(Vector3(0, 0.08, -0.2), Vector3(0, 0.17, -0.33), 0.08, 0.018, fur(back), 0.06)
	clay.limb(Vector3(0, 0.1, 0.15), Vector3(0, 0.27, 0.19), 0.085, 0.058, fur(head), 0.05)
	clay.ball(Vector3(0, 0.33, 0.21), Vector3(0.17, 0.17, 0.19), fur(head), 0.03)
	clay.ball(Vector3(0, 0.305, 0.33), Vector3(0.095, 0.035, 0.15), Color("#f2a02e"), 0.012)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.14, 0.09, -0.04), Vector3(0.09, 0.17, 0.32), fur(wing), 0.012, Vector3(0.12, 0, 0))
		for i in 3:
			clay.limb(Vector3(side * 0.165, 0.13 - i * 0.04, -0.06), Vector3(side * 0.12, 0.14 - i * 0.035, -0.25 + i * 0.03), 0.026, 0.016, fur(wing.darkened(0.06 * (i % 2))), 0.006)
		if called == "mallard":
			clay.paint(Vector3(side * 0.18, 0.07, -0.13), Vector3(0.1, 0.06, 0.12), fur(Color("#2f5fb8")), 0.2)
	if called == "mallard":
		clay.paint(Vector3(0, 0.2, 0.17), Vector3(0.24, 0.035, 0.24), fur(Color("#f6f0e6")), 0.2)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.066, 0.355, 0.26), 0.045, side)
	save(kit, called)
