class_name CropModels
extends RefCounted
## One mesh per crop and growth stage: seed, sprout, growing, mature.

const LEAF := Color("#4c9a35")
const LIGHT := Color("#79c043")

const GLASS: Array[String] = ["lavender", "rose", "grapes", "orchid"]  # these grow in the greenhouse, and are built here
## Everything else comes from tools/art/make_crops.gd. What each thing is painted with:
enum {PLANT, EARTH, STONES}

static var _leaves: Foliage  # the painted leaves of the crop being made
static var _big := 1.0  # how much its plants swell afterwards


static var _pulled := {}  # crop -> the ripe plant without earth
static var _made := {}  # name -> mesh, from make_crops.gd
static var _paints: Array[Material] = []


## A mesh from make_crops.gd, such as "corn_3". Phones that save work get the light ones.
static func made(called: String, paint := PLANT) -> ArrayMesh:
	if _made.is_empty():
		var library: MeshLibrary = load("res://art/crops_%s.res" % ("light" if Graphics.saves_work() else "fine"))
		for id in library.get_item_list():
			_made[library.get_item_name(id)] = library.get_item_mesh(id)
		for shader: Shader in [preload("res://scripts/crops.gdshader"), preload("res://scripts/soil.gdshader"), preload("res://scripts/stones.gdshader")]:
			var look := ShaderMaterial.new()
			look.shader = shader
			look.set_shader_parameter("atlas", preload("res://art/world/atlas.png"))
			_paints.append(look)
	var mesh: ArrayMesh = _made[called]
	mesh.surface_set_material(0, _paints[paint])
	mesh.set_meta("own_wind", true)
	return mesh


static func pulled(crop: String) -> ArrayMesh:
	if not _pulled.has(crop):
		_pulled[crop] = _stage(crop, 3, false)
	return _pulled[crop]


static func stages(crop: String, earth := true) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for stage in 4:
		meshes.append(_stage(crop, stage, earth))
	return meshes


static func _stage(crop: String, stage: int, earth := true) -> ArrayMesh:
	if not crop in GLASS:
		return made("%s_%d" % [crop, stage])
	var kit := MeshKit.new()
	_leaves = Foliage.new(stage + 1)
	_big = 1.45 if stage == 3 else 1.3 if stage == 2 else 1.0
	if earth:
		_soil(kit)
	var spots: Array[Vector2] = [Vector2(-0.23, -0.24), Vector2(-0.23, 0.24), Vector2(0.23, -0.24), Vector2(0.23, 0.24)]
	if crop == "grapes":
		spots = [Vector2.ZERO]  # it needs the whole tile
	elif crop == "orchid":
		spots = [Vector2(-0.22, -0.16), Vector2(0.22, 0.16)]
	for spot in spots:
		var first := kit.size_now()
		_plant(kit, crop, stage, Vector3(spot.x, 0.14, spot.y))
		if stage > 1:
			kit.swell(first, Vector3(spot.x, 0.14, spot.y), _big)
	return kit.build() if _leaves._verts.is_empty() else _leaves.build(kit, 0.1, 0.17)


## Painted leaves around `at`: how wide and tall together they are, and where their middle is.
static func _leafy(at: Vector3, up: float, size: Vector3, count: int, card: float, kind: int, color: Color, lowest := -0.3) -> void:
	_leaves.crown(at + Vector3(0, up * _big - 0.04 * (_big - 1.0), 0), size * _big, count, card * _big, kind, color, lowest)


## Blades that stand up from `at`.
static func _blades(at: Vector3, tall: float, color: Color) -> void:
	for i in 3:
		var lean := Vector3(cos(i * 2.1 + at.x * 9.0) * 0.07, 0, sin(i * 2.1 + at.x * 9.0) * 0.07)
		_leaves.bunch(at + (lean + Vector3(0, tall * 0.46, 0)) * _big, Vector3(lean.x, 0.6, lean.z), tall * _big * (1.0 - 0.08 * i), Foliage.GRASS, color.lightened(0.05 * i))


## A pot that is ready for planting.
static func soil() -> ArrayMesh:
	return Models.copy("crops", "soil", Models.look())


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
		"lavender":
			for i in 8:
				var angle := spin + i * 2.4
				kit.leaf(at, Vector3(cos(angle) * 0.13, 0.13 + 0.03 * (i % 2), sin(angle) * 0.13) * grown, 0.03, Color("#8fae7a") if i % 2 else Color("#6f9a62"))
			for i in 7:
				var angle := spin + i * 2.4
				var root := at + Vector3(cos(angle), 0, sin(angle)) * 0.02
				var tip := at + Vector3(cos(angle) * 0.045 * sqrt(i), (0.36 - 0.012 * i) * grown, sin(angle) * 0.045 * sqrt(i))
				kit.pipe(root, tip, 0.006, Color("#7fa565"))
				var tone := Color("#8a5fd0") if ripe else Color("#9db78a")
				for k in 5:
					kit.ball(tip + Vector3(0, (k - 2) * 0.026, 0), Vector3(0.05 - 0.005 * k, 0.034, 0.05 - 0.005 * k), tone.lightened(0.09 * (k % 3)), 6)
		"rose":
			var tall := 0.36 * grown
			kit.tube(at + Vector3(0, tall / 2.0, 0), 0.016, 0.012, tall, Color("#4d7f36"), Vector3.ZERO, 6)
			for i in 9:
				var angle := spin + i * 2.4
				kit.leaf(at + Vector3(0, tall * (0.12 + 0.08 * i), 0), Vector3(cos(angle) * 0.13, 0.03, sin(angle) * 0.13) * (0.7 + 0.3 * grown), 0.085, Color("#3f8a3a") if i % 2 else Color("#5aa548"))
			var head := at + Vector3(0, tall + 0.03, 0)
			if ripe:
				var red: Color = [Color("#d6304a"), Color("#f08fb0"), Color("#fff0dc"), Color("#d6304a")][(1 if at.x > 0.0 else 0) + (2 if at.z > 0.0 else 0)]
				for ring in 3:
					for i in 5 + ring:
						var angle := TAU * (i + 0.5 * ring) / (5 + ring)
						var out := Vector3(cos(angle), 0, sin(angle)) * (0.022 + 0.024 * ring)
						kit.ball(head + out + Vector3(0, 0.03 - 0.012 * ring, 0), Vector3(0.075, 0.085 - 0.008 * ring, 0.034), red.darkened(0.1 - 0.05 * ring), 8, Vector3(0.35 * ring, PI / 2.0 - angle, 0))
				kit.ball(head + Vector3(0, 0.045, 0), Vector3(0.05, 0.06, 0.05), red.darkened(0.16), 8)
			else:
				kit.ball(head, Vector3(0.06, 0.085, 0.06), Color("#7cb84a"), 8)
				kit.ball(head + Vector3(0, 0.03, 0), Vector3(0.036, 0.05, 0.036), Color("#e2687c"), 6)
		"grapes":
			# Vines on a small rack.
			var rack := Color("#a8703f", MeshKit.WOODEN)
			for x: float in [-0.27, 0.27]:
				kit.box(at + Vector3(x, 0.24, 0), Vector3(0.035, 0.5, 0.035), rack)
			for y: float in [0.26, 0.45]:
				kit.box(at + Vector3(0, y, 0), Vector3(0.62, 0.026, 0.026), rack.lightened(0.12))
			for side: float in [-1.0, 1.0]:
				var last := at + Vector3(side * 0.05, 0, 0)
				for i in 5:
					var next := at + Vector3(side * (0.08 + 0.05 * i) + sin(i * 2.0) * 0.03, (0.1 + 0.09 * i) * (0.65 + 0.35 * grown), 0.02)
					kit.pipe(last, next, 0.013, Color("#7a5a3c"))
					for k in 3:
						var angle := spin + i * 2.4 + k * 2.1
						kit.leaf(next, Vector3(cos(angle) * 0.1, 0.02, absf(sin(angle)) * 0.1 + 0.02) * (0.7 + 0.3 * grown), 0.12, Color("#5fa23c").lightened(0.07 * ((i + k) % 3)))
					last = next
			for bunch: Vector3 in [Vector3(-0.17, 0.27, 0.07), Vector3(0.16, 0.29, 0.07), Vector3(0.0, 0.41, 0.06)]:
				for layer in 4:
					for i in maxi(1, 5 - layer - (0 if ripe else 1)):
						var angle := i * 2.4 + layer
						var out := 0.0 if layer == 3 else 0.034 - 0.008 * layer
						kit.ball(at + bunch + Vector3(cos(angle) * out, -layer * 0.036, sin(angle) * out), Vector3.ONE * (0.05 if ripe else 0.032), (Color("#6b3a9c").lightened(0.1 * ((i + layer) % 3)) if ripe else Color("#a5cc5a")), 7)
		"orchid":
			for i in 6:
				var angle := spin + i * TAU / 6.0
				var out := Vector3(cos(angle) * 0.15, 0.06, sin(angle) * 0.13) * (0.7 + 0.3 * grown)
				kit.leaf(at, out, 0.09, Color("#3f8a48").lightened(0.06 * (i % 2)))
				kit.leaf(at + out, Vector3(out.x * 0.45, -0.05, out.z * 0.45), 0.08, Color("#4d9a52"))
			var lean := 1.0 if at.x > 0.0 else -1.0
			var last := at
			for i in 7:
				var p := (i + 1) / 7.0
				var next := at + Vector3(lean * 0.16 * p * p, 0.46 * sin(p * 1.75) * grown, 0.03 * p)
				kit.pipe(last, next, 0.009, Color("#6d8f4a"))
				last = next
				if i < 2:
					continue
				if not ripe:
					kit.ball(next + Vector3(0, 0.02, 0.02), Vector3(0.035, 0.045, 0.035), Color("#b9cf8a"), 6)
				else:
					_orchid(kit, next + Vector3(0, 0.0, 0.035), 0.05, Color("#e08fd8") if at.x > 0.0 else Color("#fdf3fb"))


## Five wide petals that look at the player, with a dark lip.
static func _orchid(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for i in 5:
		var turn := i * TAU / 5.0 + PI / 2.0
		var wide := 1.0 if i in [1, 4] else 0.72
		kit.ball(at + Vector3(cos(turn), sin(turn) * 0.8, sin(turn) * -0.5) * size * 0.72, Vector3(size * 1.3, size * wide, size * 0.3), color.darkened(0.04 * (i % 2)), 9, Vector3(-0.6, 0, turn))
	kit.ball(at + Vector3(0, -0.1, 0.3) * size, Vector3(0.55, 0.6, 0.45) * size, Color("#b02f86"), 8)
	kit.ball(at + Vector3(0, 0.1, 0.5) * size, Vector3.ONE * size * 0.28, Color("#ffd65c"), 6)
