class_name CropModels
extends RefCounted
## One mesh per crop and growth stage: seed, sprout, growing, mature.

const LEAF := Color("#4c9a35")
const LIGHT := Color("#79c043")


const BLENDER: Array[String] = ["cabbage", "tomato", "corn"]  # these come from art_src/crops.blend

static var _leaves: Foliage  # the painted leaves of the crop being made
static var _big := 1.0  # how much its plants swell afterwards


static var _pulled := {}  # crop -> the ripe plant without earth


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
	if crop in BLENDER:
		return _from_blender(crop, stage, earth)
	var kit := MeshKit.new()
	_leaves = Foliage.new(stage + 1)
	_big = 1.45 if stage == 3 else 1.3 if stage == 2 else 1.0
	if earth:
		_soil(kit)
	var spots: Array[Vector2] = [Vector2(-0.23, -0.24), Vector2(-0.23, 0.24), Vector2(0.23, -0.24), Vector2(0.23, 0.24)]
	if crop in ["watermelon", "kalabasa", "grapes"]:
		spots = [Vector2.ZERO]  # it needs the whole tile
	elif crop in ["sunflower", "orchid"]:
		spots = [Vector2(-0.22, -0.16), Vector2(0.22, 0.16)]
	for spot in spots:
		var first := kit.size_now()
		_plant(kit, crop, stage, Vector3(spot.x, 0.14, spot.y))
		if stage > 1:
			kit.swell(first, Vector3(spot.x, 0.14, spot.y), _big)
	return kit.build() if _leaves._verts.is_empty() else _leaves.build(kit, 0.1, 0.17)


static func _from_blender(crop: String, stage: int, earth: bool) -> ArrayMesh:
	var mesh := Models.copy("crops", "%s_%d" % [crop, stage], Models.plants())
	if earth:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Models.mesh("crops", "soil").surface_get_arrays(0))
		mesh.surface_set_material(1, Models.look())
	if crop == "tomato" and stage > 1:
		var leaves := Foliage.new(stage)
		var tall := 0.92 if stage == 3 else 0.55
		for spot: Vector2 in [Vector2(-0.24, -0.12), Vector2(0.24, 0.1)]:
			for i in 9 if stage == 3 else 7:
				var up := (i + 0.6) / (9.0 if stage == 3 else 7.0)
				var turn := i * 2.4 + spot.x * 9.0
				var out := Vector3(cos(turn), 0.35, sin(turn))
				var wide := 0.17 * (1.0 - 0.45 * up)
				leaves.bunch(Vector3(spot.x + out.x * wide, 0.12 + tall * up, spot.y + out.z * wide - 0.03), out, (0.36 if stage == 3 else 0.29) * (1.0 - 0.2 * up), Foliage.SMALL, Color("#6fb441").lightened(0.14 * up), 0.7 * sin(i * 3.1))
		leaves.onto(mesh, 0.1, 0.17)
	return mesh


## Painted leaves around `at`: how wide and tall together they are, and where their middle is.
static func _leafy(at: Vector3, up: float, size: Vector3, count: int, card: float, kind: int, color: Color, lowest := -0.3) -> void:
	_leaves.crown(at + Vector3(0, up * _big - 0.04 * (_big - 1.0), 0), size * _big, count, card * _big, kind, color, lowest)


## Blades that stand up from `at`.
static func _blades(at: Vector3, tall: float, color: Color) -> void:
	for i in 3:
		var lean := Vector3(cos(i * 2.1 + at.x * 9.0) * 0.07, 0, sin(i * 2.1 + at.x * 9.0) * 0.07)
		_leaves.bunch(at + (lean + Vector3(0, tall * 0.46, 0)) * _big, Vector3(lean.x, 0.6, lean.z), tall * _big * (1.0 - 0.08 * i), Foliage.GRASS, color.lightened(0.05 * i))


## A tile that is ready for planting.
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
				kit.leaf(at + Vector3(0, 0.01, 0), Vector3(cos(angle) * 0.25, 0.1 + 0.03 * (i % 2), sin(angle) * 0.25) * grown, 0.24 * grown, Color("#4c9440").lightened(0.1 * (i % 2)))
				kit.leaf(at + Vector3(0, 0.018, 0), Vector3(cos(angle) * 0.23, 0.1 + 0.03 * (i % 2), sin(angle) * 0.23) * grown, 0.025, Color("#d3ecab"))  # its rib
			kit.ball(at + Vector3(0, 0.13, 0) * grown, Vector3(0.28, 0.25, 0.28) * grown, Color("#86bf4f"), 9)
			for i in 6:
				var angle := spin + TAU * i / 6.0 + 0.4
				kit.leaf(at + Vector3(cos(angle) * 0.12, 0.05, sin(angle) * 0.12) * grown, Vector3(-cos(angle) * 0.03, 0.2, -sin(angle) * 0.03) * grown, 0.2 * grown, Color("#a3d066").darkened(0.1 * (i % 2)))
		"eggplant":
			kit.tube(at + Vector3(0, 0.2, 0) * grown, 0.024, 0.016, 0.4 * grown, Color("#6d5a68"), Vector3.ZERO, 5)
			_leafy(at, 0.27 * grown, Vector3(0.36, 0.34, 0.3) * grown, 8, 0.27 * grown, Foliage.BROAD, Color("#5f9a4a"))
			if ripe:
				for fruit: Vector3 in [Vector3(0.14, 0.24, 0.17), Vector3(-0.14, 0.27, 0.15), Vector3(0.0, 0.2, 0.22), Vector3(0.05, 0.42, 0.14)]:
					kit.ball(at + fruit - Vector3(0, 0.05, 0), Vector3(0.105, 0.17, 0.105), Color("#5b2a78"), 7)
					kit.ball(at + fruit + Vector3(0, 0.03, 0), Vector3(0.07, 0.15, 0.07), Color("#6c358c"), 5)
					kit.ball(at + fruit + Vector3(-0.022, -0.03, 0.04), Vector3(0.025, 0.09, 0.02), Color("#c9a3e0"), 4)  # shine
					kit.ball(at + fruit + Vector3(0, 0.1, 0), Vector3(0.08, 0.04, 0.08), Color("#6aa548"), 5)
			else:
				for i in 4:
					_flower(kit, at + Vector3(cos(i * 1.7) * 0.12, 0.2 + 0.05 * i, sin(i * 1.7) * 0.12 + 0.03), 0.05, Color("#b78ae0"))
		"rice":
			var green := Color("#79b63c")
			var straw := Color("#d9b548") if ripe else green
			_blades(at, 0.5 if ripe else 0.42, straw.lerp(green, 0.35 if ripe else 0.0))
			if ripe:
				# Heavy ears that hang over.
				for i in 8:
					var angle := spin + i * 2.4
					var out := Vector3(cos(angle), 0, sin(angle))
					var bend := at + Vector3(0, 0.44 + 0.03 * (i % 3), 0) + out * 0.08
					kit.leaf(at, bend - at, 0.018, Color("#b9a043"))
					for k in 4:
						var along := k / 3.0
						kit.ball(bend + out * (0.01 + 0.085 * along) + Vector3(0, 0.02 - 0.12 * along * along, 0), Vector3(0.062, 0.056, 0.062) * (1.1 - 0.35 * along), Color("#f0c850") if k % 2 else Color("#dca838"), 4)
		"chili":
			_leafy(at, 0.2 * grown, Vector3(0.27, 0.32, 0.25) * grown, 8, 0.2 * grown, Foliage.SMALL, Color("#4c9a3c"))
			for i in 9 if ripe else 4:
				var angle := spin + i * 2.4 + 1.0
				var root := at + Vector3(cos(angle) * 0.11, 0.2 + 0.028 * i, sin(angle) * 0.11 + 0.02) * (1.0 if ripe else 0.7)
				if ripe:  # they point at the sky, like siling labuyo
					var lean := Vector3(sin(angle) * 0.3, 0, -cos(angle) * 0.3)
					var red := Color("#e8281e") if i % 4 else Color("#f59a2a")
					kit.tube(root + Vector3(0, 0.06, 0), 0.024, 0.004, 0.13, red, lean, 6)
					kit.ball(root, Vector3(0.052, 0.036, 0.052), Color("#5da23c"), 5)
				else:
					_flower(kit, root + Vector3(0, 0.05, 0), 0.04, Color("#fdfbf2"))
		"strawberry":
			for i in 8:
				var angle := spin + TAU * i / 8.0
				var out := Vector3(cos(angle), 0, sin(angle))
				var root := at + (out * 0.08 + Vector3(0, 0.1 + 0.05 * (i % 2), 0)) * grown
				if i % 2:
					kit.leaf(at, root - at, 0.02, Color("#8fbf5c"))
			_leafy(at, 0.1 * grown, Vector3(0.34, 0.16, 0.3) * grown, 7, 0.21 * grown, Foliage.BROAD, Color("#4a9c3c"), 0.0)
			for i in 5 if ripe else 3:
				var angle := spin + TAU * i / 5.0 + 0.3
				var out := Vector3(cos(angle), 0, sin(angle))
				if ripe:
					var berry := at + out * 0.185 + Vector3(0, 0.1, 0)
					var first := kit.size_now()
					kit.leaf(at + Vector3(0, 0.12, 0), berry - at - Vector3(0, 0.07, 0), 0.014, Color("#8fbf5c"))
					kit.tube(berry - Vector3(0, 0.025, 0), 0.012, 0.055, 0.08, Color("#e3202b"), Vector3.ZERO, 6)
					kit.ball(berry + Vector3(0, 0.015, 0), Vector3(0.112, 0.06, 0.112), Color("#ee3038"), 6)
					for k in 4:
						kit.leaf(berry + Vector3(0, 0.044, 0), Vector3(cos(k * 1.57) * 0.05, 0.006, sin(k * 1.57) * 0.05), 0.034, Color("#69b548"))
					for k in 4:  # seeds
						var turn := k * 1.57 + angle
						kit.leaf(berry + Vector3(cos(turn) * 0.052, 0.004 - 0.026 * (k % 2), sin(turn) * 0.052), Vector3(0, 0.014, 0), 0.01, Color("#ffe27a"))
					kit.swell(first, berry, 1.2)
				else:
					_flower(kit, at + out * 0.12 + Vector3(0, 0.13, 0), 0.05, Color("#fffaf2"))
		"watermelon":
			for arm in 5:
				var angle := arm * TAU / 5.0 + 0.5
				var out := Vector3(cos(angle), 0, sin(angle))
				var side := out.cross(Vector3.UP)
				kit.leaf(at + Vector3(0, 0.02, 0), out * 0.32 * (0.7 + 0.3 * grown), 0.022, Color("#8cc04e"))
				for k in 2:
					_leafy(at + (out * (0.13 + 0.13 * k) + side * 0.06 * (1.0 if k else -1.0)) * _big, 0.06, Vector3(0.1, 0.05, 0.1), 1, 0.2, Foliage.SMALL, Color("#579a44"), 0.6)
			if ripe:
				_melon(kit, at + Vector3(-0.09, 0.13, 0.03), 0.31, 0.3)
				_melon(kit, at + Vector3(0.18, 0.09, 0.14), 0.2, -0.5)
			else:
				_melon(kit, at + Vector3(0.06, 0.05, 0.1), 0.11, 0.4)
				for i in 3:
					_flower(kit, at + Vector3(cos(i * 2.2 + 2.0) * 0.2, 0.11, sin(i * 2.2 + 2.0) * 0.2), 0.05, Color("#ffd83c"))
		"onion":
			for i in 9:
				var angle := spin + i * 2.4
				var lean := (0.05 + 0.02 * (i % 4)) * grown
				var tall := (0.3 + 0.05 * (i % 3)) * grown
				var tone := Color("#4f9a4a") if i % 3 else Color("#7dbb58")
				var bend := at + Vector3(cos(angle) * lean, tall, sin(angle) * lean)
				kit.leaf(at + Vector3(0, 0.04, 0), bend - at, 0.042, tone)
				if ripe:  # the tips hang over and turn yellow
					kit.leaf(bend, Vector3(cos(angle) * 0.13, -0.05, sin(angle) * 0.13), 0.036, tone.lerp(Color("#d8c04e"), 0.55))
			if ripe:
				kit.ball(at + Vector3(0, 0.055, 0.02), Vector3(0.2, 0.165, 0.2), Color("#a3355f"), 11)
				for i in 6:  # papery skin
					var angle := TAU * i / 6.0
					kit.ball(at + Vector3(cos(angle) * 0.045, 0.057, 0.02 + sin(angle) * 0.045), Vector3(0.105, 0.155, 0.105), Color("#b84a74") if i % 2 else Color("#93294f"), 7)
				kit.tube(at + Vector3(0, 0.15, 0.02), 0.05, 0.024, 0.07, Color("#dcc7a0"), Vector3.ZERO, 8)
				kit.ball(at + Vector3(-0.04, 0.1, 0.095), Vector3(0.035, 0.05, 0.018), Color("#f0b9cd"), 4)  # shine
			else:
				kit.ball(at + Vector3(0, 0.025, 0), Vector3(0.09, 0.08, 0.09), Color("#e6d9b8"), 7)
		"potato":
			_leafy(at, 0.16 * grown, Vector3(0.3, 0.26, 0.28) * grown, 8, 0.21 * grown, Foliage.SMALL, Color("#4b9440"))
			if ripe:
				for i in 4:
					var angle := spin + i * 1.57 + 0.6
					var spud := at + Vector3(cos(angle) * 0.15, 0.012 + 0.012 * (i % 2), sin(angle) * 0.14)
					kit.ball(spud, Vector3(0.15, 0.095, 0.11), Color("#d6a765") if i % 2 else Color("#c79352"), 9, Vector3(0, angle, 0.1))
					for k in 3:  # eyes
						kit.ball(spud + Vector3(-0.035 + k * 0.034, 0.042 - 0.006 * k, 0.012 * (k - 1)), Vector3(0.016, 0.009, 0.012), Color("#8f6433"), 4)
			else:
				for i in 3:
					_flower(kit, at + Vector3(cos(i * 2.1 + spin) * 0.08, 0.24 + 0.015 * i, sin(i * 2.1 + spin) * 0.08), 0.045, Color("#e9dcf6"))
		"wheat":
			var green := Color("#8dba48")
			var straw := Color("#dcae4a") if ripe else green
			_blades(at, 0.5 if ripe else 0.4, straw.lerp(green, 0.15))
			for i in 11:
				var angle := spin + i * 2.4
				var out := Vector3(cos(angle), 0, sin(angle))
				var root := at + out * 0.085 * sqrt(i / 11.0)
				var tall := (0.42 + 0.09 * fposmod(i * 0.618, 1.0)) * (1.0 if ripe else 0.78)
				var top := root + out * 0.055 + Vector3(0, tall, 0)
				kit.leaf(root, top - root, 0.022, straw.darkened(0.08 * (i % 3)))
				if i % 2 == 0 or ripe:
					# An ear stands up straight, with grains on both sides and long hairs.
					var gold := Color("#efc65e") if ripe else Color("#a8cc62")
					kit.tube(top + Vector3(0, 0.07, 0), 0.026, 0.011, 0.15, gold.darkened(0.1), Vector3.ZERO, 5)
					for k in 4:  # grains
						kit.leaf(top + Vector3(0, 0.01 + k * 0.032, 0), Vector3(0.04 if k % 2 else -0.04, 0.05, 0.018), 0.04, gold.lightened(0.12 * (k % 2)))
					for side: float in [-1.0, 1.0]:
						kit.leaf(top + Vector3(0, 0.08, 0), Vector3(side * 0.045, 0.12, 0.01), 0.011, gold.lightened(0.15))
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
		"sunflower":
			var tall := 0.8 * grown
			kit.tube(at + Vector3(0, tall / 2.0, 0), 0.026, 0.019, tall, Color("#6ea23f"), Vector3.ZERO, 6)
			for i in 7:
				var angle := spin + i * 2.4
				var root := at + Vector3(0, tall * (0.14 + 0.1 * i), 0)
				var bend := Vector3(cos(angle) * 0.14, 0.05, sin(angle) * 0.14) * (0.65 + 0.35 * grown)
				var tone := Color("#4a9438") if i % 2 else Color("#69b048")
				kit.leaf(root, bend, 0.05, tone)
				kit.leaf(root + bend * 0.55, Vector3(bend.x * 0.9, -0.045, bend.z * 0.9), 0.15 * (0.65 + 0.35 * grown), tone)
			# Its face looks up at the sun, and at the player.
			var face := Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, spin)
			var head := at + Vector3(0, tall + 0.02, 0.03)
			if ripe:
				for ring in 2:
					for i in 14:
						var angle := TAU * (i + 0.5 * ring) / 14.0
						var out := face * Vector3(cos(angle), 0.12 + 0.12 * ring, sin(angle))
						kit.leaf(head + out * 0.075, out * (0.135 - 0.02 * ring), 0.062, Color("#ffc21f") if ring else Color("#f5a516"))
				kit.tube(head + face * Vector3(0, 0.012, 0), 0.085, 0.095, 0.03, Color("#6b3d1d"), Vector3(0.95, 0, 0), 14)
				for i in 16:
					kit.ball(head + face * Vector3(cos(i * 2.4) * 0.021 * sqrt(i), 0.03, sin(i * 2.4) * 0.021 * sqrt(i)), Vector3.ONE * 0.024, Color("#3f2413") if i % 3 else Color("#a86a2a"), 4)
			else:  # a bud
				kit.ball(head, Vector3(0.12, 0.13, 0.12), Color("#7cb84a"), 8)
				for i in 8:
					var out := face * Vector3(cos(i * 0.785), 0.9, sin(i * 0.785))
					kit.leaf(head + out * 0.03, out * 0.09, 0.045, Color("#8fc957") if i % 2 else Color("#f2c53a"))
		"kalabasa":
			for arm in 5:
				var angle := arm * TAU / 5.0 + 0.2
				var out := Vector3(cos(angle), 0, sin(angle))
				var side := out.cross(Vector3.UP)
				kit.leaf(at + Vector3(0, 0.02, 0), out * 0.32 * (0.7 + 0.3 * grown), 0.026, Color("#8cc04e"))
				for k in 2:
					_leafy(at + (out * (0.14 + 0.13 * k) + side * 0.06 * (1.0 if k else -1.0)) * _big, 0.09, Vector3(0.1, 0.05, 0.1), 1, 0.23, Foliage.BROAD, Color("#569a3e"), 0.6)
			if ripe:
				_kalabasa(kit, at + Vector3(-0.08, 0.1, 0.02), 0.36, 0.3)
				_kalabasa(kit, at + Vector3(0.2, 0.06, 0.15), 0.22, -0.6)
			else:
				_kalabasa(kit, at + Vector3(0.05, 0.04, 0.1), 0.12, 0.4)
				for i in 3:
					var spot := at + Vector3(cos(i * 2.2 + 2.0) * 0.2, 0.15, sin(i * 2.2 + 2.0) * 0.2)
					_flower(kit, spot, 0.075, Color("#ffae1f"))
		_:
			# A tomato plant tied to its stake.
			kit.tube(at + Vector3(0, 0.3 * grown + 0.05, -0.02), 0.018, 0.018, 0.62 * grown + 0.1, Color("#c79a5c"), Vector3.ZERO, 5)
			_leafy(at, 0.27 * grown, Vector3(0.28, 0.46, 0.24) * grown, 10, 0.22 * grown, Foliage.SMALL, Color("#569c3a"), -0.7)
			if ripe:
				for fruit: Vector3 in [Vector3(-0.13, 0.17, 0.14), Vector3(0.14, 0.25, 0.12), Vector3(-0.02, 0.38, 0.15), Vector3(0.13, 0.44, -0.02), Vector3(-0.14, 0.36, 0.02)]:
					kit.ball(at + fruit, Vector3(0.135, 0.12, 0.135), Color("#ee3324"), 8)
					kit.ball(at + fruit + Vector3(-0.025, 0.035, 0.045), Vector3(0.035, 0.03, 0.025), Color("#ffc9ba"), 5)  # shine
					kit.leaf(at + fruit + Vector3(0, 0.055, 0), Vector3(0.05, 0.01, 0.03), 0.04, LEAF)
			else:
				for i in 3:
					kit.ball(at + Vector3(cos(i * 2.1 + 1.0) * 0.12, 0.2 + 0.04 * i, sin(i * 2.1 + 1.0) * 0.12), Vector3(0.05, 0.035, 0.05), Color("#ffe14f"), 5)


## Five wide petals that look at the player, with a dark lip.
static func _orchid(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for i in 5:
		var turn := i * TAU / 5.0 + PI / 2.0
		var wide := 1.0 if i in [1, 4] else 0.72
		kit.ball(at + Vector3(cos(turn), sin(turn) * 0.8, sin(turn) * -0.5) * size * 0.72, Vector3(size * 1.3, size * wide, size * 0.3), color.darkened(0.04 * (i % 2)), 9, Vector3(-0.6, 0, turn))
	kit.ball(at + Vector3(0, -0.1, 0.3) * size, Vector3(0.55, 0.6, 0.45) * size, Color("#b02f86"), 8)
	kit.ball(at + Vector3(0, 0.1, 0.5) * size, Vector3.ONE * size * 0.28, Color("#ffd65c"), 6)


static func _flower(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	for i in 5:
		kit.leaf(at, Vector3(cos(i * 1.257) * size, size * 0.3, sin(i * 1.257) * size), size * 0.8, color)
	kit.ball(at + Vector3(0, size * 0.2, 0), Vector3.ONE * size * 0.5, Color("#ffcf3a"), 4)


## Flat and round with deep ribs, still a little green around the stem.
static func _kalabasa(kit: MeshKit, at: Vector3, size: float, yaw: float) -> void:
	kit.ball(at, Vector3(size * 0.9, size * 0.6, size * 0.9), Color("#c9691c"), 12)
	for i in 9:
		var angle := TAU * i / 9.0 + yaw
		var out := Vector3(cos(angle), 0, sin(angle))
		kit.ball(at + out * size * 0.25, Vector3(size * 0.52, size * 0.64, size * 0.37), Color("#e88a2a") if i % 2 else Color("#f0a03c"), 10, Vector3(0, -angle, 0))
		kit.ball(at + out * size * 0.17 + Vector3(0, size * 0.27, 0), Vector3(size * 0.24, size * 0.06, size * 0.13), Color("#8f9c3a"), 5, Vector3(0, -angle, 0))
	kit.tube(at + Vector3(0, size * 0.35, 0), size * 0.09, size * 0.06, size * 0.2, Color("#77883a"), Vector3(0.25, yaw, 0.2), 7)
	kit.ball(at + Vector3(-size * 0.2, size * 0.24, size * 0.28), Vector3(0.12, 0.05, 0.08) * size, Color("#ffd9a0"), 5)  # shine


## Light green with dark stripes from stem to end, lying a little on its side.
static func _melon(kit: MeshKit, at: Vector3, size: float, yaw: float) -> void:
	kit.ball(at, Vector3(size * 1.18, size, size), Color("#8fcb5a"), 14)
	for i in 5:
		kit.ball(at, Vector3(size * 1.2, size * 1.025, size * 0.27), Color("#2f7436"), 14, Vector3(PI * i / 5.0, 0, 0))
	kit.ball(at + Vector3(-size * 0.2, size * 0.36, size * 0.24), Vector3(0.22, 0.06, 0.1) * size, Color("#e6f7c4"), 5)  # shine
	kit.tube(at + Vector3(size * 0.6, size * 0.06, 0), size * 0.05, size * 0.03, size * 0.22, Color("#7c8f3c"), Vector3(0, yaw, -1.1), 5)
