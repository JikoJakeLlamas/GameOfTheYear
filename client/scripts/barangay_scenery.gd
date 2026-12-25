class_name BarangayScenery
extends Landscape
## The hall with its thatched roof, the board that shows the goal, crates that fill up, rice fields and a river.

const REGION := Rect2i(0, 0, 40, 26)
const RIVER_Z := 28.0
const SOLID := {
	"hall": Rect2i(15, 2, 8, 5), "board": Rect2i(26, 4, 5, 1), "crates": Rect2i(8, 6, 6, 2),
	"pen": Rect2i(33, 2, 6, 6), "pump": Rect2i(5, 7, 1, 1), "cart": Rect2i(3, 4, 2, 2), "hay": Rect2i(35, 12, 2, 2), "table": Rect2i(35, 19, 3, 2),
}
static var PATHS: Array[PackedVector2Array] = [
	[Vector2(-40, 16.5), Vector2(33, 16.5)], [Vector2(5.5, 9.4), Vector2(33.5, 9.4)], [Vector2(5.5, 23.4), Vector2(33.5, 23.4)],
	[Vector2(5.5, 9.4), Vector2(5.5, 23.4)], [Vector2(33.5, 9.4), Vector2(33.5, 23.4)],
	[Vector2(15, 9.4), Vector2(15, 23.4)], [Vector2(24, 9.4), Vector2(24, 23.4)], [Vector2(19, 7), Vector2(19, 9.4)],
]
## Kind of tree and its tile.
const FRUIT_TREES: Array[Array] = [
	["coconut", Vector2i(1, 1)], ["banana", Vector2i(6, 1)], ["mango", Vector2i(10, 1)], ["banana", Vector2i(13, 2)], ["coconut", Vector2i(24, 1)],
	["banana", Vector2i(31, 1)], ["mango", Vector2i(1, 9)], ["banana", Vector2i(2, 20)], ["coconut", Vector2i(1, 23)], ["calamansi", Vector2i(38, 11)],
	["coconut", Vector2i(38, 16)], ["mango", Vector2i(38, 23)], ["calamansi", Vector2i(3, 12)],
]
const LAMPS: Array[Vector2i] = [Vector2i(4, 14), Vector2i(4, 18), Vector2i(15, 13), Vector2i(23, 13), Vector2i(15, 20), Vector2i(23, 20), Vector2i(34, 17)]
const SCARECROWS: Array[Vector2i] = [Vector2i(14, 20), Vector2i(24, 12)]
const PADDIES: Array[Rect2] = [Rect2(1.5, -7.0, 10, 4), Rect2(13.5, -7.0, 10, 4), Rect2(25.5, -7.0, 11, 4)]
const BAMBOO := Color("#d9b56a", MeshKit.WOODEN)
const STRAW := Color("#c99f55")
const VEGETABLES: Array[Color] = [Color("#e2402f"), Color("#f2c53a"), Color("#7fbf52"), Color("#f28322"), Color("#6a2f96"), Color("#d42a22")]

var _crates: Array[Node3D] = []
var _signs: Array[Sprite3D] = []
var _fill: MeshInstance3D
var _count: Label3D
const BAR := 3.9


static func solid_tiles() -> Array:
	return FRUIT_TREES.map(func(tree: Array) -> Vector2i: return tree[1]) + LAMPS + SCARECROWS


func build(beds: Array[Rect2i]) -> void:
	_random.seed = 53
	_ground(Rect2(-24, -24, 88, 72), 0.75, PATHS)
	_river([Vector3(-28, 0.04, 29), Vector3(-6, 0.04, 28.3), Vector3(10, 0.04, 27.8), Vector3(24, 0.04, 28.4), Vector3(40, 0.04, 27.7), Vector3(68, 0.04, 29)] as Array[Vector3], 2.6)
	_riverside()
	_paddies()
	_frames(beds)
	_hall()
	_board()
	_crate_row()
	_pen()
	_yard()
	_plants()
	_light_pools()
	for id: String in SOLID:
		if id != "pen":
			_feet.append(Rect2(SOLID[id]).grow(-0.1))
	_contact(0.045)


## The icon on the small sign of each bed.
func show_crops(crops: Array) -> void:
	for i in _signs.size():
		_signs[i].texture = load("res://art/%s.png" % crops[i])


func show_total(total: int, goals: Array) -> void:
	var most := float(goals[-1]["vegetables"])
	var next: Dictionary = goals[-1]
	for goal: Dictionary in goals:
		if total < int(goal["vegetables"]):
			next = goal
			break
	var part := clampf(total / float(next["vegetables"]), 0.0, 1.0)
	_fill.scale.x = maxf(part, 0.001)
	_count.text = "%d / %d" % [total, int(next["vegetables"])]
	for i in _crates.size():
		_crates[i].visible = total > 0 and total >= most * i / _crates.size()


func _riverside() -> void:
	var kit := MeshKit.new()
	var reeds: Array[Vector3] = []
	for i in _banks.size():
		var bank := _banks[i]
		var size := _random.randf_range(0.35, 0.85)
		kit.ball(bank + Vector3(0, size * 0.13, _random.randf_range(-0.2, 0.2)), Vector3(size, size * 0.7, size), STONE.darkened(_random.randf_range(0.04, 0.22)), 10)
		if i % 3 == 0:
			kit.ball(bank + Vector3(0, size * 0.4, 0), Vector3(size * 0.7, size * 0.18, size * 0.7), Color("#6f9a3c", MeshKit.LEAFY), 9)
		if i % 4 == 1:
			reeds.append(bank + Vector3(0.5, 0, 0.35))
	add_child(kit.node())
	_scatter(_reed(), reeds, 0.8, 1.25, MeshKit.windy(0.2, 0.05))


func _reed() -> ArrayMesh:
	var kit := MeshKit.new()
	for i in 14:
		var turn := i * 2.4
		var root := Vector3(cos(turn) * 0.05 * sqrt(i), 0, sin(turn) * 0.05 * sqrt(i))
		kit.leaf(root, Vector3(cos(turn) * 0.16, 0.55 + 0.05 * (i % 5), sin(turn) * 0.16), 0.055, Color("#6a9a3e").lightened(0.06 * (i % 4)))
	for i in 3:
		var at := Vector3(0.09 * (i - 1), 0, 0.05 * (i % 2))
		kit.pipe(at, at + Vector3(0, 0.72 + 0.09 * i, 0), 0.01, Color("#7d9a4a"))
		kit.capsule(at + Vector3(0, 0.75 + 0.09 * i, 0), 0.032, 0.2, Color("#7a4d2c"), Vector3.ZERO, 9)
	return kit.build()


## Flooded rice fields behind the hall, with banks of earth between them.
func _paddies() -> void:
	var kit := MeshKit.new()
	var spots: Array[Vector3] = []
	for paddy in PADDIES:
		var middle := Vector3(paddy.get_center().x, 0, paddy.get_center().y)
		for side: float in [-1.0, 1.0]:
			kit.capsule(middle + Vector3(0, 0.03, side * paddy.size.y / 2.0), 0.24, paddy.size.x + 0.6, Color("#8a6a3e", MeshKit.SCUFFED), Vector3(0, 0, PI / 2.0), 12)
			kit.capsule(middle + Vector3(side * paddy.size.x / 2.0, 0.03, 0), 0.24, paddy.size.y + 0.6, Color("#8a6a3e", MeshKit.SCUFFED), Vector3(PI / 2.0, 0, 0), 12)
		var corners := PackedVector3Array()
		var colors := PackedColorArray()
		for corner: Vector2 in [paddy.position, Vector2(paddy.end.x, paddy.position.y), paddy.end, Vector2(paddy.position.x, paddy.end.y)]:
			corners.append(Vector3(corner.x, 0.05, corner.y))
			colors.append(Color(0.15, 0, 0))
		_water(corners, colors, PackedInt32Array([0, 1, 2, 0, 2, 3]))
		var columns := int(paddy.size.x / 0.62)
		for x in columns:
			for z in 6:
				spots.append(Vector3(paddy.position.x + (x + 0.5) * paddy.size.x / columns, 0.03, paddy.position.y + 0.35 + z * 0.66))
	add_child(kit.node())
	var rice := MeshKit.new()
	for i in 13:
		var turn := i * 2.4
		rice.leaf(Vector3(cos(turn), 0, sin(turn)) * 0.04, Vector3(cos(turn) * 0.2, 0.42 + 0.04 * (i % 4), sin(turn) * 0.2), 0.05, Color("#7fbf45").lightened(0.07 * (i % 3)))
	for i in 5:
		var turn := i * 1.257
		rice.leaf(Vector3(cos(turn) * 0.09, 0.4, sin(turn) * 0.09), Vector3(cos(turn) * 0.15, -0.02, sin(turn) * 0.15), 0.05, Color("#e8cc62"))
	_scatter(rice.build(), spots, 0.85, 1.15, MeshKit.windy(0.18, 0.1), false)


## Planks around each bed, and a sign with what grows there.
func _frames(beds: Array[Rect2i]) -> void:
	var kit := MeshKit.new()
	for bed in beds:
		var rect := Rect2(bed).grow(0.07)
		var middle := rect.get_center()
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(middle.x, 0.07, middle.y + side * rect.size.y / 2.0), Vector3(rect.size.x + 0.12, 0.17, 0.09), WOOD.lightened(0.1))
			kit.box(Vector3(middle.x + side * rect.size.x / 2.0, 0.07, middle.y), Vector3(0.09, 0.17, rect.size.y), WOOD.lightened(0.05))
			for end: float in [-1.0, 1.0]:
				kit.box(Vector3(middle.x + side * rect.size.x / 2.0, 0.11, middle.y + end * rect.size.y / 2.0), Vector3(0.16, 0.26, 0.16), DARK_WOOD)
		var at := Vector3(rect.position.x + 0.35, 0, rect.position.y - 0.12)
		kit.box(at + Vector3(0, 0.45, 0), Vector3(0.08, 0.9, 0.08), DARK_WOOD)
		kit.box(at + Vector3(0, 0.98, 0.04), Vector3(0.68, 0.62, 0.06), WOOD.lightened(0.2), Vector3(-0.45, 0, 0))
		kit.box(at + Vector3(0, 1.0, 0.075), Vector3(0.56, 0.5, 0.05), Color("#fff4dc"), Vector3(-0.45, 0, 0))
		var icon := Sprite3D.new()
		icon.pixel_size = 0.0034
		icon.position = at + Vector3(0, 1.03, 0.13)
		icon.rotation.x = -0.45
		icon.shaded = false
		add_child(icon)
		_signs.append(icon)
	add_child(kit.node())
	for tile in SCARECROWS:
		var straw_man := MeshInstance3D.new()
		straw_man.mesh = DecorModels.mesh("scarecrow")
		straw_man.material_override = MeshKit.material()
		straw_man.position = Vector3(tile.x + 0.5, 0, tile.y + 0.5)
		add_child(straw_man)


## Rows of straw that hang over each other, from the eaves up to the ridge.
func _thatch(kit: MeshKit, eaves: Vector3, size: Vector2, height: float, rows: int) -> void:
	for row in rows + 1:
		var p := row / float(rows)
		var half := Vector2(lerpf(size.x / 2.0, size.x * 0.27, p), lerpf(size.y / 2.0, 0.16, p))
		var y := eaves.y + height * p
		if row < rows:
			var step := height / rows
			kit.box(Vector3(eaves.x, y + step * 0.42, eaves.z), Vector3(half.x * 2.0 - 0.36, step * 1.08, half.y * 2.0 - 0.36), STRAW.darkened(0.2))
		var around := (half.x + half.y) * 4.0
		var count := int(around / 0.17)
		for i in count:
			var along := around * i / count
			var spot := Vector2.ZERO
			var out := Vector2.ZERO
			if along < half.x * 2.0:
				spot = Vector2(along - half.x, half.y)
				out = Vector2(0, 1)
			elif along < half.x * 2.0 + half.y * 2.0:
				spot = Vector2(half.x, half.y - (along - half.x * 2.0))
				out = Vector2(1, 0)
			elif along < half.x * 4.0 + half.y * 2.0:
				spot = Vector2(half.x - (along - half.x * 2.0 - half.y * 2.0), -half.y)
				out = Vector2(0, -1)
			else:
				spot = Vector2(-half.x, along - half.x * 4.0 - half.y * 2.0 - half.y)
				out = Vector2(-1, 0)
			var root := spot - out * 0.3
			kit.leaf(Vector3(eaves.x + root.x, y + 0.24, eaves.z + root.y), Vector3(out.x * 0.42, -0.44 - 0.06 * (i % 3), out.y * 0.42), 0.27, STRAW.lightened(0.06 * ((i * 7 + row) % 4) + 0.02 * row))


func _hall() -> void:
	var kit := MeshKit.new()
	var c := _middle(SOLID["hall"]) - Vector3(0, 0, 0.3)
	var wide := 6.6
	var deep := 3.4
	var front := c.z + deep / 2.0
	# A floor of split bamboo on short posts.
	for x in 5:
		for z: float in [-1.0, 1.0]:
			kit.tube(c + Vector3(-wide / 2.0 + 0.2 + x * (wide - 0.4) / 4.0, 0.16, z * (deep / 2.0 - 0.15)), 0.13, 0.12, 0.34, STONE.darkened(0.1), Vector3.ZERO, 14)
	kit.box(c + Vector3(0, 0.36, 0.25), Vector3(wide + 0.3, 0.1, deep + 0.8), BAMBOO.darkened(0.2))
	for i in 34:
		kit.box(Vector3(c.x - wide / 2.0 - 0.05 + i * (wide + 0.1) / 33.0, 0.43, c.z + 0.25), Vector3(0.17, 0.05, deep + 0.84), BAMBOO.lightened(0.05 * (i % 3)))
	# Woven walls between round posts.
	for i in 44:
		for k in 9:
			var x := c.x - wide / 2.0 + 0.1 + i * (wide - 0.2) / 43.0
			if absf(x - c.x) > 0.62 or k > 7:
				kit.box(Vector3(x, 0.58 + k * 0.2, front - (0.0 if (i + k) % 2 else 0.018)), Vector3(0.155, 0.205, 0.05), BAMBOO.darkened(0.03 if (i + k) % 2 else 0.14))
	kit.box(c + Vector3(0, 1.4, 0), Vector3(wide - 0.1, 1.9, deep - 0.1), Color("#6a4a2e"))
	for side: float in [-1.0, 1.0]:
		for i in 14:
			kit.tube(c + Vector3(side * wide / 2.0, 1.4, -deep / 2.0 + 0.12 + i * (deep - 0.24) / 13.0), 0.13, 0.13, 1.9, BAMBOO.darkened(0.04 + 0.06 * (i % 2)), Vector3.ZERO, 9)
	for x: float in [-1.0, -0.36, 0.36, 1.0]:
		var foot := Vector3(c.x + x * (wide / 2.0 if absf(x) == 1.0 else wide * 0.29), 0, front + (0.05 if absf(x) == 1.0 else 0.02))
		kit.tube(foot + Vector3(0, 1.42, 0), 0.11, 0.1, 1.96, BAMBOO.darkened(0.1), Vector3.ZERO, 14)
		for y: float in [0.7, 1.15, 1.6, 2.05]:
			kit.ring(foot + Vector3(0, y, 0), 0.108, 0.018, BAMBOO.darkened(0.3), Vector3.ZERO, 14)
	# An open door with a curtain of shells, and steps.
	kit.box(Vector3(c.x, 1.3, front - 0.03), Vector3(1.24, 1.7, 0.04), Color("#33231a"))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(c.x + side * 0.66, 1.3, front + 0.05), Vector3(0.12, 1.74, 0.1), DARK_WOOD)
	kit.box(Vector3(c.x, 2.16, front + 0.05), Vector3(1.5, 0.12, 0.12), DARK_WOOD)
	for i in 9:
		for k in 5 + absi(i - 4):
			kit.ball(Vector3(c.x - 0.52 + i * 0.13, 2.02 - k * 0.13, front + 0.03), Vector3(0.075, 0.095, 0.03), [Color("#fff3e0"), Color("#ffd2c0"), Color("#cfeef0")][(i + k) % 3], 8)
	for i in 3:
		kit.box(Vector3(c.x, 0.08 + i * 0.13, front + 1.12 - i * 0.24), Vector3(1.5, 0.1, 0.27), BAMBOO.darkened(0.05 * i))
	for side: float in [-1.0, 1.0]:
		var pane := Vector3(c.x + side * 2.05, 1.42, front + 0.04)
		_window(kit, pane, Vector2(1.0, 0.72))
		kit.box(pane + Vector3(0, 0.58, 0.32), Vector3(1.3, 0.05, 0.72), BAMBOO.lightened(0.06), Vector3(0.5, 0, 0))  # held open with a stick
		for i in 6:
			kit.box(pane + Vector3(-0.55 + i * 0.22, 0.61, 0.33), Vector3(0.05, 0.05, 0.74), BAMBOO.darkened(0.14), Vector3(0.5, 0, 0))
		kit.pipe(pane + Vector3(0.45, -0.35, 0.1), pane + Vector3(0.45, 0.42, 0.6), 0.02, BAMBOO.darkened(0.2))
		_flower_box(kit, pane + Vector3(0, -0.56, 0.2), 1.2)
		_planter(kit, Vector3(c.x + side * 1.15, 0, front + 1.0), 0.95)
		_lantern(kit, Vector3(c.x + side * 0.98, 1.75, front + 0.24))
		_barrel(kit, Vector3(c.x + side * 3.55, 0, front + 0.62))
	_thatch(kit, Vector3(c.x, 2.32, c.z + 0.1), Vector2(wide + 1.3, deep + 1.5), 1.9, 8)
	kit.capsule(Vector3(c.x, 4.4, c.z + 0.1), 0.17, 4.5, STRAW.darkened(0.14), Vector3(0, 0, PI / 2.0), 14)
	for i in 9:
		kit.ring(Vector3(c.x - 2.0 + i * 0.5, 4.4, c.z + 0.1), 0.175, 0.025, Color("#7a5a30"), Vector3(0, 0, PI / 2.0), 14)
	FestivalModels.string(kit, Vector3(c.x - 3.9, 2.3, front + 1.0), Vector3(c.x + 3.9, 2.3, front + 1.0), 0.3, "fiesta", 20, 0.2)
	_sign(kit, Vector3(c.x, 2.95, front + 1.0), "Community Hall")
	_lamps.append(Vector3(c.x, 0, front + 1.5))
	# The flag, on a pole with a round foot.
	var pole := Vector3(23.95, 0, 5.6)
	kit.tube(pole + Vector3(0, 0.12, 0), 0.4, 0.34, 0.24, STONE, Vector3.ZERO, 20)
	kit.tube(pole + Vector3(0, 0.3, 0), 0.24, 0.2, 0.14, STONE.lightened(0.1), Vector3.ZERO, 20)
	kit.tube(pole + Vector3(0, 2.3, 0), 0.05, 0.035, 4.2, Color("#f4f1ea"), Vector3.ZERO, 12)
	kit.ball(pole + Vector3(0, 4.44, 0), Vector3.ONE * 0.16, Color("#f0c14b"), 14)
	add_child(kit.node())
	var flag := MeshKit.new()
	for i in 12:
		var x := 0.1 + i * 0.14
		var wave := sin(i * 0.75) * 0.07
		for half: Array in [[3.98, Color("#2456a8")], [3.52, Color("#cf2f35")]]:
			flag.box(pole + Vector3(x, half[0], wave), Vector3(0.15, 0.46, 0.03), Color(half[1], MeshKit.CLOTH))
		if i < 6:
			flag.box(pole + Vector3(x, 3.75, wave + 0.012), Vector3(0.15, 0.92 * (1.0 - (i + 0.5) / 6.0), 0.03), Color("#fdfbf4"))
	flag.ball(pole + Vector3(0.32, 3.75, 0.09), Vector3(0.18, 0.18, 0.03), Color("#f7c52f"), 14)
	add_child(flag.node())


## Everyone sees how far the barangay is this week.
func _board() -> void:
	var kit := MeshKit.new()
	var at := _middle(SOLID["board"]) + Vector3(0, 1.75, 0.2)
	var tilt := Vector3(-CameraRig.PITCH, 0, 0)
	var face := Basis.from_euler(tilt)
	for side: float in [-2.05, 2.05]:
		kit.box(at + Vector3(side, -0.75, -0.3), Vector3(0.18, 2.4, 0.18), DARK_WOOD)
		kit.box(at + Vector3(side, -1.66, -0.3), Vector3(0.34, 0.2, 0.34), STONE)
	kit.box(at, Vector3(4.9, 1.9, 0.12), WOOD, tilt)
	kit.box(at + face * Vector3(0, 0, 0.05), Vector3(4.6, 1.62, 0.08), Color("#2f4a38"), tilt)
	for i in 12:
		kit.ball(at + face * Vector3(-2.36 + i * 0.43, 0.9, 0.08), Vector3.ONE * 0.15, PETALS[i % 4], 9)
		kit.leaf(at + face * Vector3(-2.3 + i * 0.43, 0.88, 0.09), face * Vector3(0.14, -0.1, 0.02), 0.1, Color("#5fa344"))
	kit.box(at + face * Vector3(0, -0.3, 0.09), Vector3(BAR + 0.2, 0.62, 0.05), Color("#fff4dc"), tilt)
	kit.box(at + face * Vector3(0, -0.3, 0.12), Vector3(BAR, 0.48, 0.03), Color("#4a3626"), tilt)
	add_child(kit.node())
	var pivot := Node3D.new()
	pivot.position = at + face * Vector3(-BAR / 2.0, -0.3, 0.15)
	pivot.rotation = tilt
	add_child(pivot)
	var bar := MeshKit.new()
	bar.box(Vector3(BAR / 2.0, 0, 0), Vector3(BAR, 0.48, 0.03), Color("#7cc242"))
	bar.box(Vector3(BAR / 2.0, 0.14, 0.012), Vector3(BAR, 0.08, 0.02), Color("#b2e070"))
	_fill = bar.node()
	pivot.add_child(_fill)
	_chalk("For the festival!", at + face * Vector3(0, 0.42, 0.12), tilt, 64, 0.0075)
	_count = _chalk("", at + face * Vector3(0, -0.3, 0.2), tilt, 64, 0.0068)
	_count.outline_size = 16
	_count.outline_modulate = Color("#33241a")


func _chalk(text: String, at: Vector3, turn: Vector3, size: int, pixel: float) -> Label3D:
	var words := Label3D.new()
	words.text = text
	words.font_size = size
	words.pixel_size = pixel
	words.outline_size = 0
	words.modulate = Color("#fffbe9")
	words.position = at
	words.rotation = turn
	add_child(words)
	return words


## Twelve crates on pallets. They appear one after the other during the week.
func _crate_row() -> void:
	var kit := MeshKit.new()
	var from := Rect2(SOLID["crates"])
	for i in 13:
		kit.box(Vector3(from.position.x + 0.24 + i * 0.46, 0.12, from.get_center().y), Vector3(0.36, 0.07, 1.9), WOOD.lightened(0.05 * (i % 3)))
	for z: float in [-0.75, 0.0, 0.75]:
		kit.box(Vector3(from.get_center().x, 0.045, from.get_center().y + z), Vector3(5.8, 0.09, 0.14), DARK_WOOD)
	add_child(kit.node())
	for i in 12:
		var crate := MeshKit.new()
		for side: float in [-1.0, 1.0]:
			for y: float in [0.1, 0.27, 0.44]:
				crate.box(Vector3(0, y, side * 0.36), Vector3(0.84, 0.14, 0.05), WOOD.lightened(0.16 + 0.05 * (i % 3)))
				crate.box(Vector3(side * 0.4, y, 0), Vector3(0.05, 0.14, 0.7), WOOD.lightened(0.1))
			for end: float in [-1.0, 1.0]:
				crate.box(Vector3(side * 0.39, 0.27, end * 0.37), Vector3(0.09, 0.54, 0.09), DARK_WOOD)
		crate.box(Vector3(0, 0.3, 0), Vector3(0.76, 0.3, 0.68), Color("#5a3f28"))
		vegetables(crate, Vector3(0, 0.45, 0), i % 6, 1.0, 14)
		var node := crate.node()
		node.position = Vector3(from.position.x + 0.55 + (i % 6) * 0.98, 0.15, from.position.y + (1.45 if i < 6 else 0.52))
		node.rotation.y = 0.05 * (i % 3 - 1)
		node.visible = false
		add_child(node)
		_crates.append(node)


## A small pile. which is a place in VEGETABLES.
static func vegetables(kit: MeshKit, at: Vector3, which: int, size: float, count: int) -> void:
	var green := Color("#5fa344")
	for i in count:
		var turn := i * 2.4
		var out := 0.085 * sqrt(i)
		var spot := at + Vector3(cos(turn) * out, 0.17 - out * 0.4, sin(turn) * out * 0.9) * size
		var color := VEGETABLES[which].lightened(0.05 * (i % 3))
		var aim := Basis(Vector3.UP, turn)
		match which:
			1:  # corn
				kit.capsule(spot, 0.062 * size, 0.3 * size, color, Vector3(0.3, turn, PI / 2.0), 10)
				kit.leaf(spot, Vector3(cos(turn) * 0.2, 0.06, sin(turn) * 0.2) * size, 0.1 * size, green)
			2:  # cabbage
				if i < 8:
					kit.ball(spot, Vector3(0.27, 0.23, 0.27) * size, color, 12)
					kit.leaves(spot, Vector3(0.27, 0.23, 0.27) * size, 7, 0.15 * size, color.lightened(0.12), 0.1)
			3:  # carrot
				kit.tube(spot, 0.012 * size, 0.062 * size, 0.27 * size, color, Vector3(PI / 2.0 + 0.15, turn, 0), 10)
				kit.leaf(spot + aim * Vector3(0, 0, 0.12) * size, aim * Vector3(0, 0.1, 0.14) * size, 0.07 * size, green)
			4:  # eggplant
				kit.capsule(spot, 0.075 * size, 0.29 * size, color, Vector3(0.2, turn, PI / 2.0), 11)
				kit.ball(spot + aim * Vector3(0.14, 0.03, 0) * size, Vector3(0.1, 0.1, 0.12) * size, green, 8)
			5:  # chili
				kit.tube(spot, 0.006 * size, 0.036 * size, 0.24 * size, color, Vector3(PI / 2.0 + 0.2, turn, 0), 8)
				kit.tube(spot + Vector3(0.09, 0.02, 0.05) * size, 0.006 * size, 0.034 * size, 0.22 * size, color.darkened(0.08), Vector3(PI / 2.0, turn + 1.0, 0), 8)
			_:  # tomato
				kit.ball(spot, Vector3(0.19, 0.165, 0.19) * size, color, 13)
				for side: float in [-1.0, 1.0]:
					kit.leaf(spot + Vector3(0, 0.08, 0) * size, Vector3(side * 0.05, 0.015, 0.03) * size, 0.06 * size, green)


## A bamboo fence with mud, a trough and a roof for the carabao.
func _pen() -> void:
	var kit := MeshKit.new()
	var pen := Rect2(SOLID["pen"]).grow(-0.12)
	var corners: Array[Vector2] = [pen.position, Vector2(pen.end.x, pen.position.y), pen.end, Vector2(pen.position.x, pen.end.y)]
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		for i in 6:
			var at := a.lerp(b, i / 6.0)
			kit.tube(Vector3(at.x, 0.52, at.y), 0.085, 0.08, 1.04, BAMBOO.darkened(0.12), Vector3.ZERO, 12)
			kit.ball(Vector3(at.x, 1.04, at.y), Vector3(0.16, 0.05, 0.16), BAMBOO.lightened(0.2), 10)
			for y: float in [0.42, 0.82]:
				kit.ring(Vector3(at.x, y, at.y), 0.095, 0.022, Color("#7a5a30"), Vector3.ZERO, 12)
		for y: float in [0.42, 0.82]:
			kit.pipe(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), 0.052, BAMBOO.lightened(0.04))
	var mud := Vector3(36.9, 0.012, 6.0)
	for lump: Array in [[Vector3.ZERO, 3.0, 1.9], [Vector3(-0.8, 0, -0.5), 1.8, 1.4], [Vector3(0.7, 0, 0.4), 1.7, 1.3]]:
		kit.ball(mud + lump[0], Vector3(lump[1], 0.05, lump[2]), Color("#6b4a30"), 22)
	kit.ball(mud + Vector3(0.1, 0.018, 0), Vector3(1.9, 0.04, 1.1), Color("#8a6f56"), 20)
	var trough := Vector3(34.3, 0, 3.0)
	kit.box(trough + Vector3(0, 0.3, 0), Vector3(1.4, 0.36, 0.6), WOOD)
	kit.box(trough + Vector3(0, 0.46, 0), Vector3(1.22, 0.08, 0.44), Color("#7fae45"))
	for i in 26:
		var turn := i * 2.4
		kit.leaf(trough + Vector3(-0.5 + 0.04 * i, 0.48, 0.12 * sin(turn)), Vector3(cos(turn) * 0.18, 0.13, sin(turn) * 0.16), 0.05, Color("#86bb48").lightened(0.06 * (i % 3)))
	for x: float in [-0.5, 0.5]:
		kit.box(trough + Vector3(x, 0.08, 0), Vector3(0.12, 0.16, 0.7), DARK_WOOD)
	add_child(kit.node())


## The pump, the cart, hay, and a table for a rest.
func _yard() -> void:
	var kit := MeshKit.new()
	var pump := _middle(SOLID["pump"])
	kit.tube(pump + Vector3(0, 0.07, 0), 0.52, 0.5, 0.14, STONE, Vector3.ZERO, 22)
	kit.tube(pump + Vector3(0, 0.6, 0), 0.12, 0.11, 1.0, Color("#3f7d63"), Vector3.ZERO, 16)
	kit.tube(pump + Vector3(0, 1.14, 0), 0.17, 0.15, 0.14, Color("#4f957a"), Vector3.ZERO, 16)
	kit.ball(pump + Vector3(0, 1.22, 0), Vector3(0.27, 0.16, 0.27), Color("#3f7d63"), 14)
	kit.pipe(pump + Vector3(0.05, 0.9, 0.05), pump + Vector3(0.05, 0.84, 0.36), 0.05, Color("#4f957a"))
	kit.pipe(pump + Vector3(0.05, 0.84, 0.36), pump + Vector3(0.05, 0.7, 0.4), 0.05, Color("#4f957a"))
	kit.pipe(pump + Vector3(0, 1.26, 0), pump + Vector3(-0.55, 1.42, 0), 0.035, IRON)
	kit.pipe(pump + Vector3(-0.55, 1.42, 0), pump + Vector3(-0.78, 1.1, 0), 0.04, Color("#c4402c"))
	var pail := pump + Vector3(0.05, 0.14, 0.42)
	kit.tube(pail + Vector3(0, 0.15, 0), 0.15, 0.2, 0.3, Color("#4f9fd0"), Vector3.ZERO, 20)
	kit.ring(pail + Vector3(0, 0.3, 0), 0.2, 0.018, Color("#8cc6e8"), Vector3.ZERO, 20)
	kit.tube(pail + Vector3(0, 0.27, 0), 0.18, 0.18, 0.02, Color("#a9dcec"), Vector3.ZERO, 18)
	# Hay, round and dry.
	var hay := _middle(SOLID["hay"])
	kit.tube(hay + Vector3(0, 0.55, 0), 0.92, 0.8, 1.1, Color("#d9b04e"), Vector3.ZERO, 22)
	kit.tube(hay + Vector3(0, 1.5, 0), 0.84, 0.08, 0.95, Color("#e4bf62"), Vector3.ZERO, 22)
	kit.pipe(hay + Vector3(0, 1.8, 0), hay + Vector3(0, 2.3, 0), 0.04, DARK_WOOD)
	for i in 150:
		var turn := i * 2.4
		var y := 0.1 + 1.75 * (i / 150.0)
		var out := 0.9 - y * 0.09 if y < 1.1 else lerpf(0.82, 0.1, (y - 1.1) / 0.85)
		kit.leaf(hay + Vector3(cos(turn) * out, y + 0.1, sin(turn) * out), Vector3(cos(turn) * 0.1, -0.26, sin(turn) * 0.1), 0.09, Color("#e8c763").darkened(0.07 * (i % 4)))
	# A long table with banana leaves, rice, fish and fruit.
	var table := _middle(SOLID["table"])
	kit.box(table + Vector3(0, 0.62, 0), Vector3(2.8, 0.08, 1.0), WOOD.lightened(0.12))
	for x: float in [-1.2, 1.2]:
		for z: float in [-0.36, 0.36]:
			kit.box(table + Vector3(x, 0.3, z), Vector3(0.1, 0.6, 0.1), DARK_WOOD)
	for z: float in [-0.78, 0.78]:
		kit.box(table + Vector3(0, 0.34, z), Vector3(2.7, 0.07, 0.3), WOOD.lightened(0.05))
		for x: float in [-1.1, 1.1]:
			kit.box(table + Vector3(x, 0.16, z), Vector3(0.1, 0.32, 0.24), DARK_WOOD)
	for i in 6:
		kit.leaf(table + Vector3(-1.3 if i % 2 else 1.3, 0.675, -0.3 + 0.3 * (i / 2)), Vector3(1.35 if i % 2 else -1.35, 0.01, 0.03), 0.42, Color("#4f9a3a").lightened(0.07 * (i % 3)))
	for x: float in [-0.95, -0.1, 0.75]:
		for i in 22:
			var turn := i * 2.4
			var out := 0.05 * sqrt(i)
			kit.ball(table + Vector3(x + cos(turn) * out, 0.76 - out * 0.25, sin(turn) * out), Vector3(0.09, 0.08, 0.09), Color("#fffaf0"), 7)
	for x: float in [-0.52, 0.33, 1.15]:
		kit.ball(table + Vector3(x, 0.72, 0.05), Vector3(0.16, 0.09, 0.42), Color("#b9783a"), 14)
		kit.prism(table + Vector3(x, 0.73, -0.2), Vector3(0.17, 0.12, 0.04), Color("#a0642e"), Vector3(PI / 2.0, 0, 0))
		kit.ball(table + Vector3(x + 0.05, 0.75, 0.2), Vector3.ONE * 0.03, Color("#2a1c14"), 6)
		for i in 3:
			kit.ball(table + Vector3(x + 0.2, 0.72, -0.18 + 0.12 * i), Vector3.ONE * 0.1, [Color("#e2402f"), Color("#f2c53a"), Color("#7fbf52")][i], 9)
	add_child(kit.node())
	var cart := MeshInstance3D.new()
	cart.mesh = DecorModels.mesh("harvest_cart")
	cart.material_override = MeshKit.material()
	cart.position = _middle(SOLID["cart"])
	cart.scale = Vector3.ONE * 1.9
	add_child(cart)
	kit = MeshKit.new()
	for tile in LAMPS:
		_lamp(kit, Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	# Fiesta flags over the lane between the beds.
	for z: float in [13.5, 20.5]:
		FestivalModels.string(kit, Vector3(15.5, 2.4, z), Vector3(23.5, 2.4, z), 0.4, "fiesta", 18, 0.2, 3)
	var edge := Rect2(REGION)
	_rail(kit, edge.position, Vector2(edge.end.x, 0), 0.8)
	_rail(kit, Vector2(0, edge.end.y), edge.end, 0.8)
	_rail(kit, Vector2(edge.end.x, 0), edge.end, 0.8)
	_rail(kit, edge.position, Vector2(0, 14.6), 0.8)
	_rail(kit, Vector2(0, 18.4), Vector2(0, edge.end.y), 0.8)
	for x: float in [0.75, 2.05]:
		kit.box(Vector3(x, 0.85, 14.1), Vector3(0.14, 1.7, 0.14), DARK_WOOD)
	_sign(kit, Vector3(1.4, 1.75, 14.2), "Town")
	add_child(kit.node())


func _plants() -> void:
	var groups := {}
	for tree: Array in FRUIT_TREES:
		if not groups.has(tree[0]):
			groups[tree[0]] = [] as Array[Vector3]
		groups[tree[0]].append(Vector3(tree[1].x + 0.5, 0, tree[1].y + 0.5))
	for kind: String in groups:
		_stands_at(groups[kind], 1.0)
		_scatter(TreeModels.stages(kind)[3], groups[kind], 1.0, 1.2, MeshKit.windy(0.05, 0.6))
	var greens: Array[Vector3] = []
	var palms: Array[Vector3] = []
	var bananas: Array[Vector3] = []
	for i in 1300:
		var at := Vector2(_random.randf_range(-22, 62), _random.randf_range(-22, 46))
		var free := not Rect2(REGION).grow(1.3).has_point(at) and absf(at.y - 28.3) > 2.6 and not (at.x < 1.0 and absf(at.y - 16.5) < 3.4) \
				and not (at.y < 0.0 and at.y > -8.6 and at.x > -1.0 and at.x < 38.5)
		var spot := Vector3(at.x, 0, at.y)
		if free and not (greens + palms + bananas).any(func(other: Vector3) -> bool: return other.distance_squared_to(spot) < 5.5):
			[greens, greens, greens, palms, bananas][_random.randi_range(0, 4)].append(spot)
	_scatter(_tree(Color("#4f9a34")), greens, 0.95, 1.4, MeshKit.windy(0.24, 0.5))
	_scatter(TreeModels.stages("coconut")[2], palms, 1.2, 1.6, MeshKit.windy(0.08, 0.6))
	_scatter(TreeModels.stages("banana")[2], bananas, 1.1, 1.4, MeshKit.windy(0.08, 0.6))
	var bushes: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	for x: float in [8.0, 15.5, 18.0, 20.5, 27.5, 29.5]:
		bushes.append(Vector3(x, 0, 0.7))
	for z: float in [3.5, 6.5, 11.5, 21.5]:
		bushes.append(Vector3(0.7, 0, z))
	for z: float in [9.6, 14.5, 18.2, 21.5]:
		bushes.append(Vector3(39.2, 0, z))
	for x: float in [11.4, 14.4, 24.0, 32.0]:
		flowers.append(Vector3(x, 0, 5.0))
	var low: Array = [[], [], [], []]
	for i in 900:
		var at := Vector2(_random.randf_range(-7, 46), _random.randf_range(-3, 26))
		var way := 9.0
		for path in PATHS:
			way = minf(way, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[0], path[1])))
		var bed := Rect2(6.6, 10.6, 25.8, 11.8).has_point(at)
		if way < 1.1 or bed or SOLID.values().any(func(rect: Rect2i) -> bool: return Rect2(rect).grow(0.3).has_point(at)):
			continue
		var spot := Vector3(at.x, 0, at.y)
		if i % 29 == 2:
			flowers.append(spot)
		else:
			low[2 if i % 23 == 5 else [0, 0, 1, 3, 3, 3, 3, 3][i % 8]].append(spot)
	_scatter(_bush(), bushes, 0.8, 1.15, MeshKit.windy(0.2, 0.05))
	_scatter(_flower_patch(), flowers, 0.8, 1.1, MeshKit.windy(0.3, 0.05), false)
	_low_plants(low)
	_flutter([Vector3(10, 0, 12), Vector3(19, 0, 12), Vector3(28, 0, 12), Vector3(10, 0, 20), Vector3(19, 0, 20), Vector3(28, 0, 20), Vector3(35, 0, 14), Vector3(4, 0, 10), Vector3(21, 0, 8), Vector3(36, 0, 22)])
