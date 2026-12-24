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
	for animal: String in args[0].split(",") if args.size() else ["llama", "cow", "carabao", "chicken", "chick", "duck", "duckling", "goat", "pig", "pond_duck", "mallard", "dogs", "cats", "deer", "rabbit", "sheep", "bunny", "horse"]:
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


# ---------------------------------------------------------------- carabao

const HIDE := Color("#6b6468")
const PALE := Color("#a89c96")


func carabao() -> void:
	var clay := Sculpt.new()
	clay.cell = 0.04
	clay.ball(Vector3(0, 0.92, -0.1), Vector3(0.96, 0.82, 1.4), fur(HIDE), 0.1)
	clay.ball(Vector3(0, 0.99, 0.38), Vector3(0.78, 0.8, 0.66), fur(HIDE), 0.16)
	clay.ball(Vector3(0, 1.0, -0.6), Vector3(0.82, 0.68, 0.58), fur(HIDE), 0.16)
	clay.ball(Vector3(0, 1.28, 0.3), Vector3(0.34, 0.2, 0.6), fur(HIDE.darkened(0.06)), 0.14)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.27, 0.7, 0.42), Vector3(0.34, 0.52, 0.4), fur(HIDE), 0.12)
		clay.ball(Vector3(side * 0.28, 0.74, -0.58), Vector3(0.38, 0.56, 0.5), fur(HIDE), 0.12)
	clay.paint(Vector3(0, 0.52, -0.1), Vector3(0.7, 0.26, 1.2), fur(HIDE.lightened(0.14)), 0.2)
	clay.paint(Vector3(0, 0.84, 0.72), Vector3(0.6, 0.12, 0.4), fur(PALE), 0.12)  # the light band on its chest
	save(clay.skin(), "carabao")

	clay = Sculpt.new()
	clay.cell = 0.033
	clay.limb(Vector3(0, 1.02, 0.5), Vector3(0, 1.22, 0.8), 0.3, 0.21, fur(HIDE), 0.05)
	clay.ball(Vector3(0, 1.32, 0.92), Vector3(0.46, 0.44, 0.48), fur(HIDE), 0.08)
	clay.ball(Vector3(0, 1.19, 1.12), Vector3(0.35, 0.33, 0.42), fur(HIDE), 0.1)
	clay.ball(Vector3(0, 1.09, 1.26), Vector3(0.38, 0.27, 0.25), fur(HIDE.darkened(0.32)), 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.36, 1.27, 0.8), Vector3(0.36, 0.17, 0.11), fur(HIDE), 0.05, Vector3(0.2, side * 0.35, side * -0.35))
		clay.paint(Vector3(side * 0.39, 1.26, 0.88), Vector3(0.24, 0.1, 0.12), fur(Color("#d8a89c")), 0.2)
		clay.paint(Vector3(side * 0.08, 1.12, 1.38), Vector3(0.065, 0.065, 0.1), fur(Color("#1f1a1b")), 0.2)
		# Wide horns that sweep out and back.
		var last := Vector3(side * 0.17, 1.5, 0.84)
		for i in 7:
			var p := (i + 1) / 7.0
			var next := Vector3(side * (0.17 + sin(p * 2.1) * 0.56), 1.5 + p * p * 0.3, 0.84 - p * 0.5)
			clay.limb(last, next, 0.075 * (1.0 - i * 0.115), 0.075 * (1.0 - (i + 1) * 0.115), fur(Color("#4b4341").lightened(0.07 * i)), 0.015)
			last = next
	clay.paint(Vector3(0, 0.98, 1.37), Vector3(0.26, 0.02, 0.2), fur(Color("#2c2425")), 0.4)
	for i in 5:
		clay.ball(Vector3((i - 2) * 0.05, 1.54 - 0.012 * absf(i - 2), 0.93 + 0.03 * (i % 2)), Vector3(0.09, 0.09, 0.15), fur(Color("#3a3234")), 0.02, Vector3(0.5, 0, (i - 2) * -0.25))
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.172, 1.355, 1.095), Vector3(0.108, 0.118, 0.06), Color("#d9cdc4"), 9)
		eye(kit, Vector3(side * 0.17, 1.35, 1.11), 0.115, side)
	kit.ring(Vector3(0, 1.055, 1.375), 0.055, 0.013, Color("#d9b36c"), Vector3(PI / 2.0 - 0.2, 0, 0), 16)
	# A garland, because it works for the fiesta.
	for i in 18:
		var turn := TAU * i / 18.0
		var at := Vector3(sin(turn) * 0.33, 1.05 + cos(turn) * 0.23, 0.72 - cos(turn) * 0.2)
		kit.ball(at, Vector3.ONE * 0.12, [Color("#ffc83c"), Color("#fff4dd"), Color("#f0772c")][i % 3], 8)
		kit.leaf(at, Vector3(sin(turn) * 0.09, cos(turn) * 0.05, 0.06), 0.07, Color("#5fa344"))
	save(kit, "carabao_head")

	clay = Sculpt.new()
	clay.cell = 0.026
	clay.limb(Vector3(0, 1.14, -0.84), Vector3(0, 0.96, -0.97), 0.055, 0.038, fur(HIDE), 0.03)
	clay.limb(Vector3(0, 0.96, -0.97), Vector3(0, 0.6, -0.99), 0.038, 0.026, fur(HIDE), 0.03)
	clay.ball(Vector3(0, 0.49, -0.99), Vector3(0.13, 0.26, 0.13), fur(Color("#3a3234")), 0.03)
	save(clay.skin(), "carabao_tail")

	leg("carabao_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.limb(Vector3(0, 0.62, 0), Vector3(0, 0.34, 0.01), 0.17, 0.115, fur(HIDE), 0.05)
		foot.ball(Vector3(0, 0.34, 0.015), Vector3(0.23, 0.2, 0.23), fur(HIDE), 0.05)
		foot.limb(Vector3(0, 0.34, 0.01), Vector3(0, 0.13, 0), 0.1, 0.095, fur(PALE), 0.06)
		foot.ball(Vector3(0, 0.05, 0.03), Vector3(0.26, 0.15, 0.3), fur(Color("#2f282a")), 0.01)
		foot.paint(Vector3(0, 0.04, 0.18), Vector3(0.024, 0.2, 0.13), fur(Color("#141011")), 0.3))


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


# ---------------------------------------------------------------- duck

const BILL := Color("#f39a2b")


func duck() -> void:
	var white := Color("#f7f1e6")
	var clay := Sculpt.new()
	clay.cell = 0.021
	clay.ball(Vector3(0, 0.35, -0.02), Vector3(0.44, 0.36, 0.62), fur(white), 0.08)
	clay.ball(Vector3(0, 0.38, 0.17), Vector3(0.36, 0.36, 0.32), fur(white), 0.1)
	clay.ball(Vector3(0, 0.27, -0.1), Vector3(0.36, 0.26, 0.4), fur(white), 0.08)
	for i in 5:  # a broad tail that points up
		var fan := (i - 2) * 0.3
		clay.limb(Vector3(sin(fan) * 0.08, 0.4, -0.26), Vector3(sin(fan) * 0.17, 0.5 - absf(fan) * 0.05, -0.44), 0.05, 0.028, fur(white.darkened(0.04 if i % 2 else 0.0)), 0.03)
	clay.limb(Vector3(0, 0.48, -0.36), Vector3(0, 0.56, -0.33), 0.024, 0.014, fur(white), 0.02)  # its curl
	for row in 3:
		for i in 5:
			var turn := (i - 2 + 0.5 * (row % 2)) * 0.42
			clay.ball(Vector3(sin(turn) * 0.18, 0.46 - row * 0.08, 0.16 + cos(turn) * (0.13 + 0.025 * row)), Vector3(0.1, 0.12, 0.06), fur(white), 0.012, Vector3(0.25, turn, 0))
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.1, 0.2, 0.0), Vector3(0.15, 0.14, 0.18), fur(white), 0.05)
	save(clay.skin(), "duck")

	clay = Sculpt.new()
	clay.cell = 0.019
	clay.limb(Vector3(0, 0.44, 0.2), Vector3(0, 0.7, 0.25), 0.12, 0.078, fur(white), 0.05)
	clay.ball(Vector3(0, 0.77, 0.27), Vector3(0.23, 0.22, 0.25), fur(white), 0.05)
	clay.ball(Vector3(0, 0.755, 0.4), Vector3(0.12, 0.075, 0.13), BILL, 0.02)
	clay.ball(Vector3(0, 0.742, 0.47), Vector3(0.155, 0.036, 0.16), BILL, 0.02, Vector3(-0.08, 0, 0))
	clay.ball(Vector3(0, 0.715, 0.44), Vector3(0.12, 0.028, 0.16), BILL.darkened(0.12), 0.006, Vector3(0.12, 0, 0))
	for side: float in [-1.0, 1.0]:
		clay.paint(Vector3(side * 0.028, 0.775, 0.45), Vector3(0.018, 0.03, 0.03), Color("#9a5a16"), 0.3)
		clay.paint(Vector3(side * 0.1, 0.735, 0.33), Vector3(0.07, 0.06, 0.09), fur(Color("#f7b6a0")), 0.4)
	for i in 3:
		clay.limb(Vector3(0, 0.87, 0.24), Vector3((i - 1) * 0.03, 0.925, 0.2 - 0.02 * (i % 2)), 0.02, 0.01, fur(white), 0.015)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.088, 0.8, 0.335), 0.062, side)
	# A blue ribbon with a bow.
	var blue := Color("#3f8fd2", MeshKit.CLOTH)
	kit.tube(Vector3(0, 0.6, 0.232), 0.106, 0.096, 0.045, blue, Vector3(0.2, 0, 0), 14)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.055, 0.6, 0.345), Vector3(0.1, 0.075, 0.045), blue, 8)
		kit.leaf(Vector3(0, 0.59, 0.35), Vector3(side * 0.045, -0.1, 0.02), 0.045, blue.darkened(0.08))
	kit.ball(Vector3(0, 0.6, 0.355), Vector3.ONE * 0.045, blue.lightened(0.15), 7)
	save(kit, "duck_head")

	clay = Sculpt.new()  # the wing on the +x side
	clay.cell = 0.019
	clay.ball(Vector3(0.21, 0.39, 0.03), Vector3(0.1, 0.22, 0.34), fur(white), 0.03)
	for i in 4:
		clay.limb(Vector3(0.225, 0.43 - i * 0.035, -0.04), Vector3(0.21, 0.44 - i * 0.055, -0.31 + i * 0.035), 0.034, 0.024, fur(white.darkened(0.06 + 0.03 * (i % 2))), 0.006)
	for i in 3:
		clay.limb(Vector3(0.235, 0.44 - i * 0.05, 0.08), Vector3(0.245, 0.42 - i * 0.055, -0.07), 0.034, 0.03, fur(white), 0.006)
	save(clay.skin(), "duck_wing")

	clay = Sculpt.new()
	clay.cell = 0.015
	clay.limb(Vector3(0, 0.22, 0), Vector3(0, 0.04, 0), 0.032, 0.026, BILL, 0.02)
	for toe: float in [-0.5, 0.0, 0.5]:
		clay.limb(Vector3(0, 0.028, -0.01), Vector3(sin(toe) * 0.14, 0.018, cos(toe) * 0.14), 0.024, 0.016, BILL, 0.02)
	clay.ball(Vector3(0, 0.018, 0.065), Vector3(0.13, 0.024, 0.14), BILL.darkened(0.06), 0.015)  # webbed
	save(clay.skin(), "duck_leg")


func duckling() -> void:
	var yellow := Color("#ffe062")
	var brown := Color("#b98a3e")
	var clay := Sculpt.new()
	clay.cell = 0.016
	clay.lump_size = 0.06
	clay.lump_depth = 0.007
	clay.ball(Vector3(0, 0.18, -0.02), Vector3(0.26, 0.23, 0.34), fur(yellow), 0.04, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.36, 0.1), Vector3(0.22, 0.21, 0.22), fur(yellow), 0.06, Vector3.ZERO, true)
	clay.limb(Vector3(0, 0.2, 0.08), Vector3(0, 0.32, 0.09), 0.09, 0.07, fur(yellow), 0.05, true)
	clay.ball(Vector3(0, 0.23, -0.2), Vector3(0.09, 0.08, 0.13), fur(yellow), 0.04, Vector3(0.6, 0, 0), true)
	clay.paint(Vector3(0, 0.45, 0.04), Vector3(0.14, 0.14, 0.2), fur(brown), 0.35)
	clay.paint(Vector3(0, 0.3, -0.12), Vector3(0.18, 0.12, 0.26), fur(brown), 0.35)
	clay.ball(Vector3(0, 0.335, 0.23), Vector3(0.095, 0.032, 0.13), BILL, 0.012)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.125, 0.19, -0.03), Vector3(0.05, 0.11, 0.17), fur(yellow.darkened(0.08)), 0.012, Vector3(-0.3, 0, side * 0.2))
		clay.paint(Vector3(side * 0.085, 0.33, 0.18), Vector3(0.06, 0.05, 0.06), fur(Color("#ffa477")), 0.4)
		clay.limb(Vector3(side * 0.06, 0.08, 0.01), Vector3(side * 0.06, 0.02, 0.01), 0.016, 0.014, BILL, 0.01)
		clay.ball(Vector3(side * 0.06, 0.013, 0.045), Vector3(0.075, 0.02, 0.1), BILL, 0.01)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.075, 0.385, 0.175), 0.05, side)
	save(kit, "duckling")


# ---------------------------------------------------------------- goat

const TAN := Color("#c08a55")
const MILKY := Color("#f5ecdd")


func goat() -> void:
	var clay := Sculpt.new()
	clay.cell = 0.034
	clay.lump_size = 0.1
	clay.lump_depth = 0.01
	clay.ball(Vector3(0, 0.72, -0.06), Vector3(0.56, 0.54, 1.0), fur(MILKY), 0.09, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.75, 0.26), Vector3(0.48, 0.52, 0.42), fur(MILKY), 0.12, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.76, -0.36), Vector3(0.52, 0.5, 0.42), fur(MILKY), 0.12, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.47, -0.28), Vector3(0.24, 0.18, 0.26), fur(PINK), 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.16, 0.56, 0.28), Vector3(0.2, 0.36, 0.26), fur(MILKY), 0.09, Vector3.ZERO, true)
		clay.ball(Vector3(side * 0.17, 0.58, -0.34), Vector3(0.24, 0.4, 0.32), fur(MILKY), 0.09, Vector3.ZERO, true)
	# A brown saddle and a brown patch in front.
	clay.paint(Vector3(0, 0.98, -0.14), Vector3(0.66, 0.5, 0.66), fur(TAN), 0.08, 0.14)
	clay.paint(Vector3(0.2, 0.66, 0.36), Vector3(0.3, 0.36, 0.26), fur(TAN), 0.08, 0.14)
	clay.paint(Vector3(-0.24, 0.62, -0.44), Vector3(0.24, 0.32, 0.26), fur(TAN), 0.08, 0.14)
	save(clay.skin(), "goat")
	_goat_head(false)
	_goat_head(true)

	clay = Sculpt.new()
	clay.cell = 0.024
	clay.limb(Vector3(0, 0.86, -0.52), Vector3(0, 0.98, -0.66), 0.06, 0.05, fur(TAN), 0.03)
	clay.limb(Vector3(0, 0.98, -0.66), Vector3(0, 1.06, -0.65), 0.05, 0.018, fur(MILKY), 0.03)
	save(clay.skin(), "goat_tail")

	leg("goat_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.024
		foot.limb(Vector3(0, 0.5, 0), Vector3(0, 0.28, 0.01), 0.105, 0.07, fur(MILKY), 0.04)
		foot.ball(Vector3(0, 0.27, 0.012), Vector3(0.135, 0.13, 0.135), fur(MILKY), 0.03)
		foot.limb(Vector3(0, 0.27, 0.01), Vector3(0, 0.1, 0), 0.056, 0.054, fur(TAN.darkened(0.12)), 0.03)
		foot.ball(Vector3(0, 0.045, 0.02), Vector3(0.14, 0.11, 0.17), fur(HOOF), 0.01)
		foot.paint(Vector3(0, 0.04, 0.11), Vector3(0.018, 0.2, 0.1), fur(Color("#15100e")), 0.3))


## Kids have no beard, and only buds for horns.
func _goat_head(young: bool) -> void:
	var clay := Sculpt.new()
	clay.cell = 0.024
	clay.limb(Vector3(0, 0.82, 0.3), Vector3(0, 1.12, 0.5), 0.185, 0.125, fur(MILKY), 0.05)
	clay.ball(Vector3(0, 1.22, 0.55), Vector3(0.32, 0.32, 0.36), fur(TAN), 0.06)
	clay.ball(Vector3(0, 1.16, 0.7), Vector3(0.23, 0.22, 0.3), fur(MILKY), 0.08)
	clay.ball(Vector3(0, 1.12, 0.8), Vector3(0.21, 0.17, 0.17), fur(MILKY), 0.05)
	clay.paint(Vector3(0, 1.3, 0.72), Vector3(0.12, 0.34, 0.4), fur(MILKY), 0.12)  # blaze
	for side: float in [-1.0, 1.0]:
		clay.limb(Vector3(side * 0.14, 1.25, 0.49), Vector3(side * 0.27, 1.21, 0.49), 0.042, 0.06, fur(TAN), 0.03)
		clay.limb(Vector3(side * 0.27, 1.21, 0.49), Vector3(side * 0.36, 1.11, 0.53), 0.058, 0.026, fur(TAN), 0.03)
		clay.paint(Vector3(side * 0.29, 1.19, 0.56), Vector3(0.2, 0.12, 0.08), fur(Color("#f0b2a2")), 0.25)
		clay.paint(Vector3(side * 0.042, 1.155, 0.885), Vector3(0.05, 0.035, 0.08), fur(Color("#7a4a42")), 0.2)
		clay.paint(Vector3(side * 0.115, 1.11, 0.74), Vector3(0.1, 0.08, 0.12), fur(Color("#f6bfae")), 0.4)
		clay.paint(Vector3(side * 0.05, 1.085, 0.87), Vector3(0.09, 0.018, 0.16), fur(Color("#8a5a4e")), 0.4, 0.0, Vector3(0, 0, side * 0.35))
		if young:
			clay.ball(Vector3(side * 0.075, 1.38, 0.5), Vector3(0.06, 0.08, 0.06), Color("#a9967c"), 0.015)
		else:
			# Horns that sweep back, with ridges.
			var last := Vector3(side * 0.07, 1.35, 0.52)
			for i in 6:
				var next := last + Vector3(side * 0.016, 0.062 - i * 0.014, -0.03 - i * 0.01)
				clay.limb(last, next, 0.05 - i * 0.005, 0.042 - i * 0.005, Color("#b7a488").darkened(0.12 * (i % 2)), 0.004)
				last = next
	clay.paint(Vector3(0, 1.15, 0.89), Vector3(0.1, 0.06, 0.08), fur(Color("#e8a598")), 0.3)
	if not young:
		clay.limb(Vector3(0, 1.05, 0.79), Vector3(0, 0.93, 0.78), 0.05, 0.03, fur(MILKY), 0.02)
		clay.limb(Vector3(0, 0.93, 0.78), Vector3(0, 0.86, 0.75), 0.03, 0.01, fur(MILKY), 0.02)
	for i in 3:  # a tuft
		clay.ball(Vector3((i - 1) * 0.04, 1.385, 0.57), Vector3(0.06, 0.08, 0.12), fur(TAN.lightened(0.06)), 0.02, Vector3(0.5, 0, (i - 1) * -0.3))
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.128, 1.25, 0.665), 0.092, side)
	var green := Color("#3f9a5c", MeshKit.CLOTH)
	kit.tube(Vector3(0, 0.98, 0.4), 0.182, 0.17, 0.065, green, Vector3(0.6, 0, 0), 16)
	kit.ring(Vector3(0, 0.985, 0.404), 0.18, 0.009, Color("#f0c14b"), Vector3(0.6, 0, 0), 16)
	kit.tube(Vector3(0, 0.82, 0.56), 0.058, 0.03, 0.085, Color("#eab93c"), Vector3.ZERO, 10)
	kit.ball(Vector3(0, 0.775, 0.56), Vector3.ONE * 0.038, Color("#8f6417"), 6)
	save(kit, "kid_head" if young else "goat_head")


# ---------------------------------------------------------------- dogs and cats

## main: most of the fur. under: belly, muzzle and paws. ear, and the collar.
const DOGS := {
	"tan": {"main": Color("#cf9152"), "under": Color("#f7e6c8"), "ear": Color("#99602f"), "collar": Color("#d8432f")},
	"patch": {"main": Color("#f6f1e6"), "under": Color("#fffaf0"), "ear": Color("#3a312d"), "collar": Color("#3f8fd2")},
	"choco": {"main": Color("#6f452c"), "under": Color("#d9a56c"), "ear": Color("#4d2d1c"), "collar": Color("#f0b63a")},
}
const CATS := {
	"orange": {"main": Color("#e9994a"), "under": Color("#fff1dc"), "stripe": Color("#c4661f"), "eyes": Color("#8fc046"), "collar": Color("#3f8fd2")},
	"gray": {"main": Color("#9aa0a8"), "under": Color("#f3f3f1"), "stripe": Color("#5f656f"), "eyes": Color("#e8b93a"), "collar": Color("#d8432f")},
	"calico": {"main": Color("#fbf5ea"), "under": Color("#fffaf2"), "stripe": Color("#fbf5ea"), "eyes": Color("#5fa9c9"), "collar": Color("#d97fa6")},
}


## A collar around a neck that leans forward, with a round tag.
func collar(kit: MeshKit, at: Vector3, wide: float, lean: float, color: Color) -> void:
	kit.tube(at, wide, wide * 0.96, wide * 0.36, Color(color, MeshKit.CLOTH), Vector3(lean, 0, 0), 22)
	kit.ring(at + Basis(Vector3.RIGHT, lean) * Vector3(0, wide * 0.17, 0), wide * 0.97, 0.007, color.lightened(0.4), Vector3(lean, 0, 0), 22)
	var front := at + Basis(Vector3.RIGHT, lean) * Vector3(0, -wide * 0.16, wide * 1.06)
	kit.tube(front, wide * 0.24, wide * 0.24, 0.016, Color("#f0c14b"), Vector3(PI / 2.0 - 0.15, 0, 0), 14)
	kit.ball(front + Vector3(0, 0, 0.008), Vector3(wide * 0.2, wide * 0.2, 0.012), Color("#fff0b0"), 8)


func dogs() -> void:
	for coat: String in DOGS:
		_dog(coat, DOGS[coat])


func _dog(coat: String, look: Dictionary) -> void:
	var main := fur(look["main"])
	var under := fur(look["under"])
	var ear := fur(look["ear"])
	var clay := Sculpt.new()
	clay.cell = 0.026
	clay.ball(Vector3(0, 0.5, 0.17), Vector3(0.38, 0.42, 0.4), main, 0.08)  # chest
	clay.ball(Vector3(0, 0.5, -0.06), Vector3(0.33, 0.34, 0.56), main, 0.1)
	clay.ball(Vector3(0, 0.5, -0.27), Vector3(0.35, 0.36, 0.32), main, 0.09)
	clay.limb(Vector3(0, 0.56, 0.24), Vector3(0, 0.74, 0.32), 0.155, 0.125, main, 0.06)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.125, 0.41, 0.2), Vector3(0.16, 0.3, 0.2), main, 0.06)
		clay.ball(Vector3(side * 0.13, 0.42, -0.28), Vector3(0.17, 0.32, 0.26), main, 0.06)
	clay.paint(Vector3(0, 0.42, 0.36), Vector3(0.26, 0.5, 0.24), under, 0.16, 0.12)  # bib
	clay.paint(Vector3(0, 0.3, -0.02), Vector3(0.24, 0.16, 0.7), under, 0.2)
	if coat == "patch":
		clay.paint(Vector3(0.1, 0.62, -0.16), Vector3(0.4, 0.34, 0.36), ear, 0.06, 0.16)
		clay.paint(Vector3(-0.2, 0.55, 0.14), Vector3(0.2, 0.26, 0.22), ear, 0.06, 0.16)
	elif coat == "tan":
		clay.paint(Vector3(0, 0.7, -0.1), Vector3(0.24, 0.16, 0.72), fur(look["ear"].lerp(look["main"], 0.45)), 0.35, 0.1)  # a darker back
	save(clay.skin(), "dog_%s" % coat)

	clay = Sculpt.new()
	clay.cell = 0.019
	clay.ball(Vector3(0, 0.87, 0.36), Vector3(0.37, 0.34, 0.36), main, 0.05)
	clay.ball(Vector3(0, 0.81, 0.42), Vector3(0.33, 0.24, 0.28), main, 0.06)  # cheeks
	clay.limb(Vector3(0, 0.81, 0.46), Vector3(0, 0.79, 0.61), 0.095, 0.076, under, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.038, 0.775, 0.615), Vector3(0.1, 0.09, 0.11), under, 0.025)
		# Ears that stand up and fold over at the tip.
		clay.limb(Vector3(side * 0.12, 0.99, 0.32), Vector3(side * 0.165, 1.09, 0.33), 0.07, 0.05, ear, 0.03)
		clay.limb(Vector3(side * 0.165, 1.09, 0.33), Vector3(side * 0.2, 1.03, 0.43), 0.052, 0.02, ear, 0.02)
		clay.paint(Vector3(side * 0.165, 0.77, 0.45), Vector3(0.14, 0.16, 0.2), under, 0.25)
		clay.paint(Vector3(side * 0.075, 1.0, 0.5), Vector3(0.075, 0.045, 0.1), under, 0.35)  # brows
	clay.limb(Vector3(0, 0.735, 0.55), Vector3(0, 0.735, 0.62), 0.042, 0.032, under, 0.02)  # chin
	if coat == "patch":
		clay.paint(Vector3(0.12, 0.9, 0.46), Vector3(0.24, 0.27, 0.3), ear, 0.08, 0.08)
	else:
		clay.paint(Vector3(0, 0.98, 0.5), Vector3(0.05, 0.26, 0.2), under, 0.35)
	clay.paint(Vector3(0, 0.748, 0.66), Vector3(0.012, 0.07, 0.08), fur(Color("#5a3a30")), 0.3)
	for side: float in [-1.0, 1.0]:
		clay.paint(Vector3(side * 0.035, 0.735, 0.645), Vector3(0.075, 0.012, 0.1), fur(Color("#5a3a30")), 0.35, 0.0, Vector3(0, 0, side * 0.35))
	var kit := clay.skin()
	kit.ball(Vector3(0, 0.832, 0.672), Vector3(0.078, 0.056, 0.05), Color("#231a18"), 14)
	kit.ball(Vector3(-0.012, 0.848, 0.69), Vector3(0.03, 0.013, 0.014), Color("#8d8686"), 6)
	kit.ball(Vector3(0, 0.705, 0.64), Vector3(0.05, 0.016, 0.07), Color("#ee8089"), 10, Vector3(0.45, 0, 0))  # tongue
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.09, 0.9, 0.508), 0.078, side)
	collar(kit, Vector3(0, 0.705, 0.315), 0.147, 0.42, look["collar"])
	save(kit, "dog_%s_head" % coat)

	clay = Sculpt.new()
	clay.cell = 0.018
	var bend := [Vector3(0, 0.6, -0.4), Vector3(0, 0.7, -0.52), Vector3(0, 0.83, -0.53), Vector3(0, 0.89, -0.44), Vector3(0, 0.85, -0.37)]
	for i in 4:
		clay.limb(bend[i], bend[i + 1], 0.05 - i * 0.002, 0.048 - i * 0.007, under if i == 3 else main, 0.03)
	save(clay.skin(), "dog_%s_tail" % coat)

	leg("dog_%s_leg" % coat, Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.018
		foot.limb(Vector3(0, 0.38, 0), Vector3(0, 0.2, 0), 0.075, 0.052, main, 0.03)
		foot.limb(Vector3(0, 0.2, 0), Vector3(0, 0.06, 0.005), 0.05, 0.045, under, 0.03)
		foot.ball(Vector3(0, 0.04, 0.03), Vector3(0.115, 0.08, 0.15), under, 0.02)
		for side: float in [-1.0, 1.0]:
			foot.paint(Vector3(side * 0.02, 0.045, 0.1), Vector3(0.008, 0.06, 0.06), fur(look["ear"]), 0.3))


func cats() -> void:
	for coat: String in CATS:
		_cat(coat, CATS[coat])


## Tabby stripes over the back and the sides. The belly and the paws stay plain.
func _tabby(look: Dictionary, along: Callable) -> Callable:
	return func(p: Vector3, color: Color) -> Color:
		var wave := sin(along.call(p) + sin(p.y * 23.0 + p.x * 9.0) * 0.7)
		var there: float = smoothstep(0.35, 0.75, wave) * clampf(1.0 - absf(color.r - (look["main"] as Color).r) * 9.0, 0.0, 1.0)
		var striped := color.lerp(look["stripe"], there * 0.85)
		return Color(striped.r, striped.g, striped.b, MeshKit.FUR)


func _cat(coat: String, look: Dictionary) -> void:
	var main := fur(look["main"])
	var under := fur(look["under"])
	var rust := fur(Color("#de8b3e"))
	var coal := fur(Color("#3b3533"))
	var clay := Sculpt.new()
	clay.cell = 0.022
	clay.ball(Vector3(0, 0.38, 0.13), Vector3(0.27, 0.3, 0.3), main, 0.07)
	clay.ball(Vector3(0, 0.375, -0.05), Vector3(0.27, 0.28, 0.44), main, 0.09)
	clay.ball(Vector3(0, 0.385, -0.21), Vector3(0.29, 0.3, 0.28), main, 0.08)
	clay.limb(Vector3(0, 0.42, 0.18), Vector3(0, 0.54, 0.26), 0.11, 0.09, main, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.09, 0.31, 0.14), Vector3(0.115, 0.22, 0.15), main, 0.05)
		clay.ball(Vector3(side * 0.1, 0.32, -0.21), Vector3(0.14, 0.25, 0.23), main, 0.05)
	clay.paint(Vector3(0, 0.33, 0.27), Vector3(0.2, 0.4, 0.18), under, 0.18, 0.1)
	clay.paint(Vector3(0, 0.23, -0.02), Vector3(0.2, 0.12, 0.6), under, 0.2)
	if coat == "calico":
		clay.paint(Vector3(0.1, 0.48, -0.02), Vector3(0.28, 0.28, 0.26), rust, 0.06, 0.16)
		clay.paint(Vector3(-0.1, 0.48, -0.24), Vector3(0.28, 0.3, 0.24), coal, 0.06, 0.16)
		clay.paint(Vector3(-0.13, 0.42, 0.14), Vector3(0.13, 0.18, 0.16), rust, 0.06, 0.16)
	else:
		clay.tint = _tabby(look, func(p: Vector3) -> float: return p.z * 46.0)
	save(clay.skin(), "cat_%s" % coat)

	clay = Sculpt.new()
	clay.cell = 0.0165
	clay.ball(Vector3(0, 0.66, 0.29), Vector3(0.34, 0.29, 0.29), main, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.075, 0.62, 0.34), Vector3(0.17, 0.16, 0.17), main, 0.05)  # cheeks
		clay.ball(Vector3(side * 0.026, 0.612, 0.425), Vector3(0.075, 0.06, 0.065), under, 0.025)
		clay.limb(Vector3(side * 0.105, 0.755, 0.28), Vector3(side * 0.14, 0.875, 0.28), 0.062, 0.012, main, 0.025)
		clay.paint(Vector3(side * 0.123, 0.82, 0.325), Vector3(0.062, 0.12, 0.07), fur(Color("#f3b1a6")), 0.25, 0.0, Vector3(0, 0, -side * 0.28))
	clay.ball(Vector3(0, 0.585, 0.4), Vector3(0.08, 0.05, 0.07), under, 0.02)
	clay.paint(Vector3(0, 0.6, 0.44), Vector3(0.21, 0.13, 0.17), under, 0.18)
	if coat == "calico":
		clay.paint(Vector3(0.13, 0.76, 0.3), Vector3(0.22, 0.25, 0.3), rust, 0.07, 0.08)
		clay.paint(Vector3(-0.14, 0.77, 0.28), Vector3(0.21, 0.24, 0.3), coal, 0.07, 0.08)
	else:
		for x: float in [-0.045, 0.0, 0.045]:  # the M on a tabby's forehead
			clay.paint(Vector3(x, 0.775, 0.37), Vector3(0.02, 0.1, 0.2), fur(look["stripe"]), 0.35)
		for side: float in [-1.0, 1.0]:
			for i in 2:
				clay.paint(Vector3(side * 0.15, 0.655 - i * 0.042, 0.34), Vector3(0.1, 0.017, 0.13), fur(look["stripe"]), 0.4, 0.0, Vector3(0, 0, side * 0.25))
	clay.paint(Vector3(0, 0.597, 0.46), Vector3(0.007, 0.028, 0.05), fur(Color("#7a4a42")), 0.3)
	for side: float in [-1.0, 1.0]:
		clay.paint(Vector3(side * 0.02, 0.585, 0.45), Vector3(0.042, 0.009, 0.07), fur(Color("#7a4a42")), 0.35, 0.0, Vector3(0, 0, side * 0.4))
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.63, 0.458), Vector3(0.036, 0.025, 0.02), Color("#e58d8c"), Vector3(0.1, 0, PI))
	for side: float in [-1.0, 1.0]:
		# Bright eyes with a dark rim and a tall pupil.
		var at := Vector3(side * 0.072, 0.682, 0.4)
		kit.ball(at, Vector3(0.078, 0.082, 0.05), Color("#2a1d18"), 14, Vector3(0, side * 0.32, 0))
		kit.ball(at + Vector3(side * 0.001, 0, 0.006), Vector3(0.066, 0.07, 0.05), look["eyes"], 14, Vector3(0, side * 0.32, 0))
		kit.ball(at + Vector3(side * 0.003, 0, 0.013), Vector3(0.03, 0.058, 0.044), Color("#120d0c"), 12, Vector3(0, side * 0.32, 0))
		kit.ball(at + Vector3(0.012, 0.018, 0.031), Vector3.ONE * 0.017, Color.WHITE, 6)
		for i in 3:  # whiskers
			kit.pipe(Vector3(side * 0.05, 0.615 - i * 0.008, 0.44), Vector3(side * 0.2, 0.635 - i * 0.026, 0.43), 0.0022, Color("#fffdf8"))
	collar(kit, Vector3(0, 0.525, 0.248), 0.105, 0.5, look["collar"])
	save(kit, "cat_%s_head" % coat)

	clay = Sculpt.new()
	clay.cell = 0.016
	var bend := [Vector3(0, 0.44, -0.32), Vector3(0, 0.5, -0.43), Vector3(0, 0.63, -0.48), Vector3(0, 0.76, -0.47), Vector3(0, 0.85, -0.41)]
	for i in 4:
		clay.limb(bend[i], bend[i + 1], 0.034, 0.032 - i * 0.002, (coal if coat == "calico" else main) if i < 3 else (rust if coat == "calico" else under), 0.02)
	if coat != "calico":
		clay.tint = _tabby(look, func(p: Vector3) -> float: return p.y * 62.0)
	save(clay.skin(), "cat_%s_tail" % coat)

	leg("cat_%s_leg" % coat, Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.015
		foot.limb(Vector3(0, 0.28, 0), Vector3(0, 0.14, 0), 0.056, 0.039, main, 0.025)
		foot.limb(Vector3(0, 0.14, 0), Vector3(0, 0.04, 0.004), 0.037, 0.035, under, 0.025)
		foot.ball(Vector3(0, 0.03, 0.022), Vector3(0.088, 0.06, 0.11), under, 0.015)
		for side: float in [-1.0, 1.0]:
			foot.paint(Vector3(side * 0.015, 0.034, 0.075), Vector3(0.006, 0.045, 0.045), fur(Color("#a58a78")), 0.3))


# ---------------------------------------------------------------- forest animals

func deer() -> void:
	var coat := fur(Color("#b9763f"))
	var cream := fur(Color("#f5e4c6"))
	var dark := fur(Color("#6b4226"))
	var clay := Sculpt.new()
	clay.cell = 0.032
	clay.ball(Vector3(0, 0.92, 0.2), Vector3(0.4, 0.48, 0.44), coat, 0.09)
	clay.ball(Vector3(0, 0.93, -0.05), Vector3(0.37, 0.42, 0.7), coat, 0.1)
	clay.ball(Vector3(0, 0.95, -0.32), Vector3(0.41, 0.46, 0.4), coat, 0.1)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.13, 0.8, 0.27), Vector3(0.17, 0.34, 0.22), coat, 0.07)
		clay.ball(Vector3(side * 0.14, 0.82, -0.34), Vector3(0.2, 0.4, 0.3), coat, 0.07)
	clay.paint(Vector3(0, 0.72, -0.02), Vector3(0.34, 0.2, 0.9), cream, 0.2)
	clay.paint(Vector3(0, 0.98, -0.55), Vector3(0.26, 0.34, 0.16), cream, 0.2)
	clay.paint(Vector3(0, 1.17, -0.08), Vector3(0.08, 0.14, 0.9), dark, 0.5)
	for i in 14:  # white spots
		var side := 1.0 if i % 2 else -1.0
		clay.paint(Vector3(side * (0.13 + 0.03 * (i % 3)), 1.12 - 0.055 * (i % 3), -0.42 + (i / 2) * 0.095), Vector3(0.06, 0.055, 0.055), cream, 0.25)
	save(clay.skin(), "deer")

	clay = Sculpt.new()
	clay.cell = 0.022
	clay.limb(Vector3(0, 0.98, 0.3), Vector3(0, 1.32, 0.5), 0.165, 0.1, coat, 0.05)
	clay.ball(Vector3(0, 1.41, 0.55), Vector3(0.27, 0.27, 0.32), coat, 0.05)
	clay.limb(Vector3(0, 1.38, 0.62), Vector3(0, 1.33, 0.81), 0.088, 0.06, coat, 0.05)
	clay.paint(Vector3(0, 1.29, 0.76), Vector3(0.16, 0.12, 0.26), cream, 0.25)
	clay.paint(Vector3(0, 1.12, 0.5), Vector3(0.2, 0.34, 0.14), cream, 0.25)
	for side: float in [-1.0, 1.0]:
		clay.limb(Vector3(side * 0.1, 1.5, 0.49), Vector3(side * 0.22, 1.54, 0.47), 0.045, 0.05, coat, 0.03)
		clay.limb(Vector3(side * 0.22, 1.54, 0.47), Vector3(side * 0.32, 1.58, 0.47), 0.05, 0.012, coat, 0.03)
		clay.paint(Vector3(side * 0.22, 1.545, 0.52), Vector3(0.17, 0.06, 0.06), cream, 0.3)
		clay.paint(Vector3(side * 0.09, 1.46, 0.67), Vector3(0.09, 0.05, 0.1), cream, 0.35)
	var kit := clay.skin()
	kit.ball(Vector3(0, 1.355, 0.865), Vector3(0.078, 0.055, 0.045), Color("#231a18"), 14)
	kit.ball(Vector3(-0.012, 1.37, 0.883), Vector3(0.026, 0.012, 0.012), Color("#8d8686"), 6)
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.105, 1.43, 0.65), 0.076, side)
		# Antlers with three points.
		var horn := Color("#d9bd8c")
		var way := [Vector3(side * 0.06, 1.53, 0.5), Vector3(side * 0.12, 1.66, 0.46), Vector3(side * 0.2, 1.77, 0.45), Vector3(side * 0.2, 1.89, 0.5)]
		for i in 3:
			kit.pipe(way[i], way[i + 1], 0.021 - i * 0.004, horn)
			kit.ball(way[i + 1], Vector3.ONE * (0.036 - i * 0.007), horn, 8)
		kit.pipe(way[1], way[1] + Vector3(side * 0.01, 0.08, 0.1), 0.013, horn)
		kit.pipe(way[2], way[2] + Vector3(side * 0.09, 0.08, -0.02), 0.012, horn)
	save(kit, "deer_head")

	clay = Sculpt.new()
	clay.cell = 0.02
	clay.limb(Vector3(0, 1.04, -0.5), Vector3(0, 1.0, -0.62), 0.05, 0.045, cream, 0.03)
	clay.limb(Vector3(0, 1.0, -0.62), Vector3(0, 0.92, -0.65), 0.045, 0.014, cream, 0.03)
	clay.paint(Vector3(0, 1.07, -0.57), Vector3(0.08, 0.08, 0.2), coat, 0.3)
	save(clay.skin(), "deer_tail")

	leg("deer_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.02
		foot.limb(Vector3(0, 0.72, 0), Vector3(0, 0.42, 0.01), 0.09, 0.052, coat, 0.04)
		foot.ball(Vector3(0, 0.4, 0.012), Vector3(0.105, 0.11, 0.105), coat, 0.03)
		foot.limb(Vector3(0, 0.4, 0.01), Vector3(0, 0.1, 0), 0.043, 0.038, coat, 0.03)
		foot.ball(Vector3(0, 0.045, 0.015), Vector3(0.1, 0.1, 0.13), dark, 0.01)
		foot.paint(Vector3(0, 0.04, 0.08), Vector3(0.012, 0.2, 0.07), fur(Color("#15100e")), 0.3))


func rabbit() -> void:
	var coat := fur(Color("#c9a77c"))
	var white := fur(Color("#fdf6ea"))
	var clay := Sculpt.new()
	clay.cell = 0.0165
	clay.ball(Vector3(0, 0.19, -0.06), Vector3(0.27, 0.29, 0.36), coat, 0.06)
	clay.ball(Vector3(0, 0.2, 0.08), Vector3(0.21, 0.23, 0.2), coat, 0.06)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.105, 0.13, -0.1), Vector3(0.11, 0.2, 0.22), coat, 0.03)
		clay.limb(Vector3(side * 0.1, 0.035, -0.1), Vector3(side * 0.1, 0.03, 0.05), 0.036, 0.034, white, 0.02)
		clay.limb(Vector3(side * 0.055, 0.14, 0.12), Vector3(side * 0.055, 0.03, 0.15), 0.036, 0.03, white, 0.02)
	clay.ball(Vector3(0, 0.2, -0.25), Vector3(0.13, 0.13, 0.11), white, 0.015)
	clay.paint(Vector3(0, 0.17, 0.17), Vector3(0.15, 0.2, 0.1), white, 0.25)
	save(clay.skin(), "rabbit")

	clay = Sculpt.new()
	clay.cell = 0.0145
	clay.ball(Vector3(0, 0.37, 0.15), Vector3(0.22, 0.21, 0.23), coat, 0.04)
	clay.limb(Vector3(0, 0.25, 0.1), Vector3(0, 0.33, 0.14), 0.075, 0.07, coat, 0.03)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.028, 0.335, 0.245), Vector3(0.07, 0.062, 0.06), white, 0.02)
		clay.ball(Vector3(side * 0.058, 0.335, 0.19), Vector3(0.1, 0.1, 0.12), coat, 0.03)
		clay.limb(Vector3(side * 0.05, 0.45, 0.11), Vector3(side * 0.075, 0.6, 0.075), 0.03, 0.038, coat, 0.02)
		clay.limb(Vector3(side * 0.075, 0.6, 0.075), Vector3(side * 0.088, 0.69, 0.05), 0.038, 0.012, coat, 0.02)
		clay.paint(Vector3(side * 0.075, 0.57, 0.115), Vector3(0.04, 0.2, 0.06), fur(Color("#f3b1a6")), 0.25, 0.0, Vector3(0, 0, -side * 0.12))
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.36, 0.277), Vector3(0.028, 0.02, 0.016), Color("#e58d8c"), Vector3(0, 0, PI))
	kit.box(Vector3(0, 0.305, 0.262), Vector3(0.024, 0.026, 0.01), Color("#fffdf6"))
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.082, 0.4, 0.21), 0.052, side)
		for i in 2:
			kit.pipe(Vector3(side * 0.04, 0.335 - i * 0.008, 0.262), Vector3(side * 0.14, 0.345 - i * 0.025, 0.25), 0.0018, Color("#fffdf8"))
	save(kit, "rabbit_head")


# ---------------------------------------------------------------- sheep

const FLEECE := Color("#f8f1e2")
const FACE := Color("#54423b")


func sheep() -> void:
	var clay := Sculpt.new()
	clay.cell = 0.036
	clay.lump_size = 0.135
	clay.lump_depth = 0.05
	clay.ball(Vector3(0, 0.76, -0.06), Vector3(0.82, 0.74, 1.12), fur(FLEECE), 0.1, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.82, 0.28), Vector3(0.68, 0.68, 0.52), fur(FLEECE), 0.12, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.8, -0.4), Vector3(0.74, 0.68, 0.52), fur(FLEECE), 0.12, Vector3.ZERO, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.19, 0.54, 0.28), Vector3(0.28, 0.34, 0.32), fur(FLEECE), 0.09, Vector3.ZERO, true)
		clay.ball(Vector3(side * 0.2, 0.54, -0.36), Vector3(0.3, 0.36, 0.36), fur(FLEECE), 0.09, Vector3.ZERO, true)
	clay.paint(Vector3(0, 0.42, -0.04), Vector3(0.7, 0.24, 1.0), fur(FLEECE.darkened(0.12)), 0.4)
	save(clay.skin(), "sheep")

	clay = Sculpt.new()
	clay.cell = 0.024
	clay.lump_size = 0.09
	clay.lump_depth = 0.032
	clay.limb(Vector3(0, 0.88, 0.36), Vector3(0, 1.06, 0.54), 0.23, 0.17, fur(FLEECE), 0.05, true)
	clay.ball(Vector3(0, 1.1, 0.6), Vector3(0.3, 0.32, 0.32), fur(FACE), 0.05)
	clay.limb(Vector3(0, 1.07, 0.68), Vector3(0, 0.98, 0.83), 0.115, 0.085, fur(FACE), 0.05)
	clay.ball(Vector3(0, 1.255, 0.55), Vector3(0.34, 0.2, 0.3), fur(FLEECE), 0.03, Vector3(0.25, 0, 0), true)  # a woolly cap
	clay.ball(Vector3(0, 1.225, 0.67), Vector3(0.2, 0.13, 0.14), fur(FLEECE), 0.03, Vector3(0.4, 0, 0), true)
	for side: float in [-1.0, 1.0]:
		clay.limb(Vector3(side * 0.13, 1.16, 0.55), Vector3(side * 0.26, 1.13, 0.55), 0.036, 0.056, fur(FACE), 0.03)
		clay.limb(Vector3(side * 0.26, 1.13, 0.55), Vector3(side * 0.36, 1.05, 0.57), 0.054, 0.02, fur(FACE), 0.03)
		clay.paint(Vector3(side * 0.28, 1.105, 0.605), Vector3(0.17, 0.09, 0.07), fur(Color("#c98f82")), 0.25)
		clay.paint(Vector3(side * 0.036, 0.995, 0.91), Vector3(0.036, 0.028, 0.07), fur(Color("#231815")), 0.2)
	clay.paint(Vector3(0, 0.945, 0.9), Vector3(0.12, 0.014, 0.1), fur(Color("#231815")), 0.4)
	clay.paint(Vector3(0, 0.96, 0.86), Vector3(0.17, 0.09, 0.14), fur(FACE.lightened(0.16)), 0.4)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.118, 1.105, 0.7), Vector3(0.07, 0.1, 0.072), Color("#efe2cf"), 9)
		eye(kit, Vector3(side * 0.124, 1.105, 0.712), 0.082, side)
	var blue := Color("#3f7fae", MeshKit.CLOTH)
	kit.tube(Vector3(0, 0.93, 0.46), 0.238, 0.222, 0.06, blue, Vector3(0.75, 0, 0), 18)
	kit.ring(Vector3(0, 0.936, 0.466), 0.236, 0.009, Color("#f0c14b"), Vector3(0.75, 0, 0), 18)
	kit.tube(Vector3(0, 0.75, 0.66), 0.062, 0.034, 0.09, Color("#eab93c"), Vector3.ZERO, 12)
	kit.ball(Vector3(0, 0.7, 0.66), Vector3.ONE * 0.04, Color("#8f6417"), 6)
	save(kit, "sheep_head")

	clay = Sculpt.new()
	clay.cell = 0.026
	clay.lump_size = 0.08
	clay.lump_depth = 0.025
	clay.limb(Vector3(0, 0.88, -0.6), Vector3(0, 0.72, -0.7), 0.075, 0.06, fur(FLEECE), 0.03, true)
	save(clay.skin(), "sheep_tail")

	leg("sheep_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.cell = 0.024
		foot.limb(Vector3(0, 0.46, 0), Vector3(0, 0.26, 0.01), 0.085, 0.06, fur(FACE), 0.04)
		foot.ball(Vector3(0, 0.25, 0.012), Vector3(0.125, 0.12, 0.125), fur(FACE), 0.03)
		foot.limb(Vector3(0, 0.25, 0.01), Vector3(0, 0.09, 0), 0.052, 0.05, fur(FACE), 0.03)
		foot.ball(Vector3(0, 0.042, 0.018), Vector3(0.13, 0.1, 0.16), fur(Color("#2a1f1c")), 0.01)
		foot.paint(Vector3(0, 0.04, 0.1), Vector3(0.016, 0.2, 0.1), fur(Color("#0f0b0a")), 0.3))


# ---------------------------------------------------------------- angora rabbit

## The rabbit of the farm is a ball of long wool, unlike the brown one in the forest.
func bunny() -> void:
	var white := fur(Color("#fbf5ec"))
	var gray := fur(Color("#b9a79c"))
	var clay := Sculpt.new()
	clay.cell = 0.022
	clay.lump_size = 0.075
	clay.lump_depth = 0.03
	clay.ball(Vector3(0, 0.29, -0.08), Vector3(0.52, 0.5, 0.6), white, 0.08, Vector3.ZERO, true)
	clay.ball(Vector3(0, 0.27, 0.14), Vector3(0.42, 0.42, 0.36), white, 0.08, Vector3.ZERO, true)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.18, 0.17, -0.16), Vector3(0.22, 0.3, 0.34), white, 0.05, Vector3.ZERO, true)
		clay.limb(Vector3(side * 0.16, 0.045, -0.12), Vector3(side * 0.165, 0.04, 0.12), 0.05, 0.048, gray, 0.02)
		clay.limb(Vector3(side * 0.085, 0.16, 0.2), Vector3(side * 0.085, 0.04, 0.27), 0.055, 0.046, gray, 0.02)
	clay.ball(Vector3(0, 0.32, -0.4), Vector3(0.21, 0.21, 0.18), white, 0.02, Vector3.ZERO, true)
	# Its wool is darker along the back.
	clay.paint(Vector3(0, 0.56, -0.14), Vector3(0.42, 0.26, 0.6), gray, 0.35, 0.1)
	save(clay.skin(), "bunny")

	clay = Sculpt.new()
	clay.cell = 0.019
	clay.lump_size = 0.06
	clay.lump_depth = 0.018
	clay.ball(Vector3(0, 0.4, 0.2), Vector3(0.36, 0.3, 0.26), white, 0.05, Vector3.ZERO, true)  # ruff
	clay.ball(Vector3(0, 0.53, 0.27), Vector3(0.31, 0.29, 0.31), gray, 0.05)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.085, 0.485, 0.32), Vector3(0.15, 0.14, 0.17), gray, 0.03)
		clay.ball(Vector3(side * 0.036, 0.485, 0.4), Vector3(0.092, 0.08, 0.08), white, 0.02)
		clay.limb(Vector3(side * 0.075, 0.64, 0.23), Vector3(side * 0.12, 0.82, 0.18), 0.042, 0.054, gray, 0.02)
		clay.limb(Vector3(side * 0.12, 0.82, 0.18), Vector3(side * 0.145, 0.95, 0.14), 0.054, 0.018, gray, 0.02)
		clay.paint(Vector3(side * 0.115, 0.79, 0.235), Vector3(0.056, 0.3, 0.08), fur(Color("#f3b1a6")), 0.25, 0.0, Vector3(0, 0, -side * 0.18))
		clay.ball(Vector3(side * 0.14, 0.93, 0.13), Vector3(0.1, 0.11, 0.08), white, 0.02, Vector3.ZERO, true)  # tassels
	clay.ball(Vector3(0, 0.67, 0.27), Vector3(0.19, 0.11, 0.17), white, 0.03, Vector3.ZERO, true)
	clay.paint(Vector3(0, 0.55, 0.42), Vector3(0.09, 0.22, 0.12), white, 0.3)
	var kit := clay.skin()
	kit.prism(Vector3(0, 0.52, 0.442), Vector3(0.042, 0.03, 0.022), Color("#e58d8c"), Vector3(0, 0, PI))
	kit.box(Vector3(0, 0.443, 0.42), Vector3(0.034, 0.034, 0.012), Color("#fffdf6"))
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.122, 0.565, 0.355), 0.076, side)
		for i in 3:
			kit.pipe(Vector3(side * 0.06, 0.49 - i * 0.012, 0.425), Vector3(side * 0.2, 0.51 - i * 0.03, 0.4), 0.0022, Color("#fffdf8"))
	# A green bow, tied under its chin.
	var bow := Color("#4fa36a", MeshKit.CLOTH)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.062, 0.365, 0.37), Vector3(0.11, 0.075, 0.035), bow, 10, Vector3(0, 0, side * 0.3))
		kit.leaf(Vector3(side * 0.01, 0.36, 0.375), Vector3(side * 0.05, -0.1, 0.01), 0.045, bow)
	kit.ball(Vector3(0, 0.365, 0.382), Vector3(0.045, 0.045, 0.035), bow.lightened(0.15), 8)
	save(kit, "bunny_head")


# ---------------------------------------------------------------- horse

const SOCK := Color("#f5ecdd")
## coat, mane, and what else is special about it. The ids are those of the catalog.
const HORSES := {
	"chestnut": [Color("#a4602f"), Color("#4a2a1c"), ""],
	"black": [Color("#3d3735"), Color("#1d1a1c"), ""],
	"gray": [Color("#c9cbd0"), Color("#5f636c"), "dapples"],
	"golden": [Color("#dfa651"), Color("#f7ead0"), ""],
	"pinto": [Color("#8a5632"), Color("#3a241a"), "patches"],
}


func horse() -> void:
	for id: String in HORSES:
		_horse(id, HORSES[id][0], HORSES[id][1], HORSES[id][2])
	_tack()


func _horse_body(clay: Sculpt, coat: Color) -> void:
	clay.ball(Vector3(0, 1.17, -0.08), Vector3(0.62, 0.66, 1.24), coat, 0.1)
	clay.ball(Vector3(0, 1.2, 0.36), Vector3(0.58, 0.72, 0.58), coat, 0.14)
	clay.ball(Vector3(0, 1.24, -0.5), Vector3(0.64, 0.66, 0.62), coat, 0.14)
	clay.ball(Vector3(0, 1.45, 0.24), Vector3(0.26, 0.2, 0.42), coat, 0.12)  # withers


## Saddle cloths in the colors of the Vehicle Shop, and a saddle for whoever rides.
func _tack() -> void:
	var dyes := [Color("#c8402f"), Color("#2f6f9f"), Color("#eab03c"), Color("#3f8f52"), Color("#d9739f")]
	for i in dyes.size():
		var cloth := Sculpt.new()
		cloth.cell = 0.03
		cloth.puff = 0.03
		cloth.clip = AABB(Vector3(-0.6, 1.08, -0.36), Vector3(1.2, 0.8, 0.56))
		_horse_body(cloth, SOCK)
		var dye: Color = dyes[i]
		var stripe := Color("#c8402f") if i in [1, 2] else Color("#f0c14b")
		cloth.tint = func(p: Vector3, _color: Color) -> Color:
			var edge := absf(p.z + 0.08)
			var tone := dye
			if edge > 0.24:
				tone = Color("#f3e6cc")
			elif edge > 0.19:
				tone = stripe
			elif edge < 0.03:
				tone = Color("#f3e6cc") if i == 2 else Color("#f0c14b")
			return Color(tone, MeshKit.CLOTH)
		save(cloth.skin(), "horse_cloth_%d" % i)

	var leather := Color("#7a4526")
	var dark := Color("#54301c")
	var clay := Sculpt.new()
	clay.cell = 0.022
	clay.ball(Vector3(0, 1.545, -0.1), Vector3(0.42, 0.13, 0.52), leather, 0.03)
	clay.ball(Vector3(0, 1.61, -0.33), Vector3(0.38, 0.2, 0.11), leather, 0.04, Vector3(-0.35, 0, 0))
	clay.ball(Vector3(0, 1.62, 0.13), Vector3(0.2, 0.19, 0.1), leather, 0.04, Vector3(0.35, 0, 0))
	for side: float in [-1.0, 1.0]:
		clay.limb(Vector3(side * 0.2, 1.52, -0.08), Vector3(side * 0.345, 1.34, -0.05), 0.07, 0.05, leather, 0.05)
		clay.ball(Vector3(side * 0.355, 1.27, -0.04), Vector3(0.07, 0.36, 0.32), leather, 0.03, Vector3(0, 0, side * 0.12))
	clay.paint(Vector3(0, 1.61, -0.11), Vector3(0.28, 0.12, 0.36), leather.lightened(0.16), 0.4)
	var kit := clay.skin()
	kit.ball(Vector3(0, 1.725, 0.15), Vector3(0.1, 0.06, 0.09), dark, 12)
	for side: float in [-1.0, 1.0]:
		for k in 9:  # stitches
			var turn := TAU * k / 9.0
			kit.ball(Vector3(side * 0.393, 1.27 + sin(turn) * 0.14, -0.04 + cos(turn) * 0.12), Vector3(0.012, 0.016, 0.022), Color("#e8c894"), 5)
		kit.pipe(Vector3(side * 0.385, 1.3, 0.0), Vector3(side * 0.43, 1.02, 0.08), 0.016, dark)
		kit.ring(Vector3(side * 0.43, 0.95, 0.09), 0.068, 0.012, Color("#dfe5ea"), Vector3(PI / 2.0, 0, 0), 16)
		kit.box(Vector3(side * 0.43, 0.885, 0.09), Vector3(0.1, 0.02, 0.09), Color("#dfe5ea"))
	for i in 12:  # girth
		var turn := PI * (i + 0.5) / 12.0
		kit.box(Vector3(cos(turn) * 0.325, 1.16 - sin(turn) * 0.335, -0.02), Vector3(0.1, 0.022, 0.09), dark, Vector3(0, 0, PI / 2.0 - turn))
	save(kit, "horse_saddle")

	# The reins hang from the mouth to the rider's hands, and turn with the head.
	kit = MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var last := Vector3(side * 0.13, 1.76, 1.13)
		for i in 7:
			var along := (i + 1) / 7.0
			var next := Vector3(side * lerpf(0.13, 0.15, along) + side * 0.12 * sin(along * PI), lerpf(1.76, 1.79, along) - 0.13 * sin(along * PI), lerpf(1.13, 0.3, along))
			kit.pipe(last, next, 0.011, dark)
			last = next
	save(kit, "horse_reins")


func _horse(id: String, base: Color, mane: Color, mark: String) -> void:
	var coat := fur(base)
	var clay := Sculpt.new()
	clay.cell = 0.04
	_horse_body(clay, coat)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.17, 1.0, 0.4), Vector3(0.25, 0.52, 0.34), coat, 0.1)
		clay.ball(Vector3(side * 0.19, 1.03, -0.52), Vector3(0.28, 0.58, 0.46), coat, 0.1)
	clay.paint(Vector3(0, 0.88, -0.05), Vector3(0.5, 0.2, 1.0), fur(base.lightened(0.14)), 0.4)
	clay.paint(Vector3(0, 1.58, -0.2), Vector3(0.36, 0.2, 1.1), fur(base.darkened(0.14)), 0.5)
	if mark == "dapples":
		for i in 46:
			var side := 1.0 if i % 2 else -1.0
			clay.paint(Vector3(side * 0.31, 0.98 + 0.46 * fposmod(i * 0.618, 1.0), -0.72 + 1.2 * fposmod(i * 0.37, 1.0)), Vector3(0.16, 0.085, 0.085), fur(Color("#eef0f3")), 0.35)
	elif mark == "patches":
		for patch: Array in [[Vector3(0.3, 1.16, 0.42), Vector3(0.4, 0.6, 0.5)], [Vector3(-0.3, 1.2, -0.02), Vector3(0.5, 0.62, 0.6)], [Vector3(0.28, 1.3, -0.62), Vector3(0.5, 0.6, 0.5)], [Vector3(-0.28, 1.0, -0.72), Vector3(0.4, 0.4, 0.36)], [Vector3(0, 0.86, 0.1), Vector3(0.5, 0.24, 0.7)]]:
			clay.paint(patch[0], patch[1], fur(SOCK), 0.07, 0.14)
	var kit := clay.skin()
	save(kit, "horse_" + id)

	clay = Sculpt.new()
	clay.cell = 0.03
	clay.limb(Vector3(0, 1.28, 0.46), Vector3(0, 1.62, 0.7), 0.25, 0.18, coat, 0.06)
	clay.limb(Vector3(0, 1.62, 0.7), Vector3(0, 1.88, 0.86), 0.18, 0.135, coat, 0.06)
	clay.ball(Vector3(0, 1.92, 0.93), Vector3(0.31, 0.34, 0.38), coat, 0.06)
	clay.limb(Vector3(0, 1.9, 0.98), Vector3(0, 1.68, 1.24), 0.135, 0.092, coat, 0.06)
	clay.ball(Vector3(0, 1.65, 1.27), Vector3(0.21, 0.2, 0.19), fur(base.darkened(0.3)), 0.05)
	clay.paint(Vector3(0, 1.88, 1.16), Vector3(0.095, 0.44, 0.3), fur(SOCK), 0.14)  # blaze
	for side: float in [-1.0, 1.0]:
		clay.limb(Vector3(side * 0.08, 2.05, 0.86), Vector3(side * 0.105, 2.15, 0.85), 0.045, 0.044, coat, 0.02)
		clay.limb(Vector3(side * 0.105, 2.15, 0.85), Vector3(side * 0.1, 2.25, 0.87), 0.044, 0.01, coat, 0.02)
		clay.paint(Vector3(side * 0.105, 2.14, 0.9), Vector3(0.05, 0.16, 0.05), fur(Color("#e0b195")), 0.3)
		clay.ball(Vector3(side * 0.095, 1.84, 0.95), Vector3(0.14, 0.24, 0.24), coat, 0.04)  # cheeks
		clay.paint(Vector3(side * 0.062, 1.68, 1.345), Vector3(0.046, 0.056, 0.09), fur(Color("#1b1110")), 0.2)
	clay.paint(Vector3(0, 1.595, 1.33), Vector3(0.19, 0.016, 0.16), fur(Color("#1b1110")), 0.4)
	# Its mane falls to both sides, lock by lock.
	for i in 18:
		var along := i / 17.0
		var way := 1.0 if i % 2 else -1.0
		var root := Vector3(0, 1.5, 0.46).lerp(Vector3(0, 2.07, 0.8), along)
		var tone := fur(mane.lightened(0.04 * (i % 4)))
		clay.ball(root, Vector3(0.12, 0.17, 0.13), tone, 0.03)
		clay.limb(root + Vector3(way * 0.03, 0.04, 0), root + Vector3(way * (0.185 - 0.04 * along), -0.1, 0.05), 0.058, 0.054, tone, 0.02)
		clay.limb(root + Vector3(way * (0.185 - 0.04 * along), -0.1, 0.05), root + Vector3(way * (0.225 - 0.04 * along), -0.29 - 0.03 * (i % 3), 0.08), 0.054, 0.014, tone, 0.02)
	for i in 4:  # forelock
		clay.limb(Vector3((i - 1.5) * 0.03, 2.1, 0.92), Vector3((i - 1.5) * 0.05, 1.99 - 0.02 * (i % 2), 1.075), 0.034, 0.014, fur(mane.lightened(0.07 * (i % 2))), 0.02)
	kit = clay.skin()
	for side: float in [-1.0, 1.0]:
		eye(kit, Vector3(side * 0.142, 1.925, 1.02), 0.09, side)
	# A red halter with brass rings.
	var strap := Color("#b8372f", MeshKit.CLOTH)
	kit.tube(Vector3(0, 1.755, 1.155), 0.122, 0.13, 0.035, strap, Vector3(-0.85, 0, 0), 18)
	for side: float in [-1.0, 1.0]:
		var mouth := Vector3(side * 0.122, 1.76, 1.13)
		kit.pipe(mouth, Vector3(side * 0.158, 1.88, 0.93), 0.013, strap)
		kit.pipe(Vector3(side * 0.158, 1.88, 0.93), Vector3(side * 0.12, 2.05, 0.83), 0.013, strap)
		kit.ring(mouth, 0.026, 0.009, Color("#eab93c"), Vector3(0, 0, PI / 2.0), 12)
	save(kit, "horse_%s_head" % id)

	clay = Sculpt.new()
	clay.cell = 0.03
	clay.limb(Vector3(0, 1.42, -0.76), Vector3(0, 1.36, -0.92), 0.075, 0.085, fur(mane), 0.04)
	clay.limb(Vector3(0, 1.36, -0.92), Vector3(0, 0.95, -1.0), 0.085, 0.1, fur(mane), 0.04)
	clay.limb(Vector3(0, 0.95, -1.0), Vector3(0, 0.52, -0.97), 0.1, 0.025, fur(mane), 0.04)
	for i in 5:
		clay.limb(Vector3((i - 2) * 0.03, 1.3, -0.95), Vector3((i - 2) * 0.05, 0.62 + 0.05 * (i % 2), -1.03 + 0.03 * (i % 3)), 0.04, 0.012, fur(mane.lightened(0.08 * (i % 2))), 0.015)
	save(clay.skin(), "horse_%s_tail" % id)

	leg("horse_%s_leg" % id, Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.limb(Vector3(0, 0.96, 0), Vector3(0, 0.55, 0.012), 0.15, 0.08, coat, 0.05)
		foot.ball(Vector3(0, 0.53, 0.018), Vector3(0.165, 0.18, 0.17), coat, 0.04)
		foot.limb(Vector3(0, 0.52, 0.01), Vector3(0, 0.19, 0), 0.066, 0.06, coat, 0.04)
		foot.ball(Vector3(0, 0.17, 0.008), Vector3(0.15, 0.13, 0.16), coat, 0.03)
		foot.limb(Vector3(0, 0.15, 0.01), Vector3(0, 0.03, 0.035), 0.066, 0.094, fur(mane.darkened(0.2)), 0.01)
		foot.paint(Vector3(0, 0.24, 0), Vector3(0.3, 0.24, 0.3), fur(SOCK), 0.12, 0.06))


# ---------------------------------------------------------------- pig

func pig() -> void:
	var pink := Color("#f4b6a9")
	var rose := Color("#e98f86")
	var spot := Color("#7d5a52")
	var clay := Sculpt.new()
	clay.cell = 0.036
	clay.ball(Vector3(0, 0.56, -0.08), Vector3(0.78, 0.74, 1.14), fur(pink), 0.1)
	clay.ball(Vector3(0, 0.6, 0.26), Vector3(0.66, 0.68, 0.5), fur(pink), 0.14)
	clay.ball(Vector3(0, 0.6, -0.42), Vector3(0.68, 0.64, 0.5), fur(pink), 0.14)
	clay.ball(Vector3(0, 0.36, -0.05), Vector3(0.56, 0.34, 0.8), fur(pink.lightened(0.12)), 0.08)
	for side: float in [-1.0, 1.0]:
		clay.ball(Vector3(side * 0.22, 0.4, 0.3), Vector3(0.26, 0.36, 0.3), fur(pink), 0.09)
		clay.ball(Vector3(side * 0.23, 0.42, -0.4), Vector3(0.3, 0.42, 0.38), fur(pink), 0.09)
	for patch: Array in [[Vector3(0.3, 0.78, -0.3), Vector3(0.4, 0.4, 0.42)], [Vector3(-0.34, 0.7, 0.08), Vector3(0.24, 0.32, 0.32)], [Vector3(-0.16, 0.86, -0.5), Vector3(0.22, 0.2, 0.2)]]:
		clay.paint(patch[0], patch[1], fur(spot), 0.07, 0.14)
	save(clay.skin(), "pig")

	clay = Sculpt.new()
	clay.cell = 0.026
	clay.ball(Vector3(0, 0.68, 0.5), Vector3(0.56, 0.56, 0.5), fur(pink), 0.08)
	clay.ball(Vector3(0, 0.6, 0.62), Vector3(0.48, 0.38, 0.38), fur(pink), 0.08)  # cheeks
	clay.limb(Vector3(0, 0.63, 0.7), Vector3(0, 0.625, 0.86), 0.135, 0.128, fur(rose), 0.03, false, true)
	for side: float in [-1.0, 1.0]:
		clay.limb(Vector3(side * 0.17, 0.89, 0.46), Vector3(side * 0.25, 0.98, 0.54), 0.085, 0.07, fur(pink), 0.03)
		clay.limb(Vector3(side * 0.25, 0.98, 0.54), Vector3(side * 0.27, 0.87, 0.67), 0.068, 0.022, fur(pink), 0.02)  # folded over
		clay.paint(Vector3(side * 0.25, 0.95, 0.63), Vector3(0.13, 0.18, 0.12), fur(rose), 0.3)
		clay.paint(Vector3(side * 0.045, 0.635, 0.87), Vector3(0.045, 0.075, 0.1), fur(Color("#8c4742")), 0.2)
		clay.paint(Vector3(side * 0.2, 0.6, 0.72), Vector3(0.14, 0.11, 0.18), fur(rose), 0.45)
		clay.paint(Vector3(side * 0.085, 0.49, 0.78), Vector3(0.13, 0.022, 0.22), fur(Color("#a85a54")), 0.35, 0.0, Vector3(0, 0, side * 0.4))
	clay.paint(Vector3(0.2, 0.8, 0.62), Vector3(0.2, 0.2, 0.24), fur(spot), 0.1, 0.08)
	for i in 3:
		clay.limb(Vector3(0, 0.93, 0.5), Vector3((i - 1) * 0.045, 1.02, 0.54 + 0.02 * (i % 2)), 0.024, 0.01, fur(spot), 0.02)
	var kit := clay.skin()
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.138, 0.755, 0.708), Vector3(0.095, 0.108, 0.05), Color("#f6ece2"), 9)
		eye(kit, Vector3(side * 0.136, 0.75, 0.72), 0.095, side)
	# A checkered neckerchief.
	var red := Color("#c8362f", MeshKit.PLAID)
	kit.leaf(Vector3(0, 0.42, 0.55), Vector3(0, -0.13, 0.03), 0.3, red)
	save(kit, "pig_head")

	clay = Sculpt.new()
	clay.cell = 0.017
	var last := Vector3(0, 0.7, -0.62)
	for i in 14:  # a curl
		var turn := i * 0.62
		var next := Vector3(sin(turn) * 0.055, 0.72 + (1.0 - cos(turn)) * 0.05, -0.66 - i * 0.011)
		clay.limb(last, next, 0.032 - i * 0.0012, 0.031 - i * 0.0012, fur(rose), 0.01)
		last = next
	save(clay.skin(), "pig_tail")

	leg("pig_leg", Vector3.ZERO, func(foot: Sculpt, _at: Vector3) -> void:
		foot.limb(Vector3(0, 0.36, 0), Vector3(0, 0.12, 0.01), 0.125, 0.09, fur(pink), 0.04)
		foot.ball(Vector3(0, 0.05, 0.025), Vector3(0.19, 0.13, 0.22), fur(spot), 0.02)
		foot.paint(Vector3(0, 0.04, 0.13), Vector3(0.024, 0.2, 0.12), fur(Color("#3a2622")), 0.3))


# ---------------------------------------------------------------- ducks on the pond; y = 0 is the water

func pond_duck() -> void:
	_swimmer("pond_duck", Color("#f6f0e6"), Color("#f6f0e6"), Color("#e6ddcf"), Color("#f6f0e6"))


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
