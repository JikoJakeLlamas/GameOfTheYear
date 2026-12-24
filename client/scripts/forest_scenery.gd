class_name ForestScenery
extends Landscape
## Tall trees, a stream with a bridge, a very old tree and a small camp.

const REGION := Rect2i(0, 0, 36, 28)
const SOLID := {
	"old_tree": Rect2i(18, 1, 4, 3), "tent": Rect2i(2, 10, 3, 2), "campfire": Rect2i(5, 13, 1, 1),
	"log": Rect2i(15, 18, 3, 1), "stones": Rect2i(24, 22, 3, 1),
}
static var PATHS: Array[PackedVector2Array] = [
	[Vector2(50, 14.5), Vector2(28, 14.5)], [Vector2(28, 14.5), Vector2(21, 15)], [Vector2(21, 15), Vector2(3.5, 15)],
	[Vector2(21, 15), Vector2(23, 8.5)], [Vector2(23, 8.5), Vector2(20, 5.2)], [Vector2(20, 5.2), Vector2(14.5, 8)], [Vector2(14.5, 8), Vector2(14, 15)],
	[Vector2(21, 15), Vector2(25, 20)], [Vector2(25, 20), Vector2(18.5, 22)], [Vector2(18.5, 22), Vector2(13, 15.5)],
]
const STREAM: Array[Vector3] = [Vector3(9.5, 0.04, -20), Vector3(9.0, 0.04, -8), Vector3(9.6, 0.04, 0), Vector3(8.5, 0.04, 6), Vector3(9.2, 0.04, 11), Vector3(9.0, 0.04, 15), Vector3(8.2, 0.04, 20), Vector3(9.6, 0.04, 26), Vector3(8.8, 0.04, 34), Vector3(10, 0.04, 48)]
const BRIDGE := Rect2i(7, 14, 4, 2)
## Where the catalog has things to gather. Trees leave these free.
const KEEP_FREE: Array[Vector2] = [Vector2(30, 12), Vector2(26, 16), Vector2(17, 12), Vector2(12, 17), Vector2(24, 11), Vector2(28, 21), Vector2(4, 18), Vector2(16, 5),
	Vector2(27, 19), Vector2(23, 22), Vector2(19, 20), Vector2(16, 9), Vector2(24, 4), Vector2(6, 11), Vector2(31, 17), Vector2(24, 13), Vector2(18, 16), Vector2(12, 12),
	Vector2(21, 7), Vector2(3, 13), Vector2(28, 11), Vector2(20, 24), Vector2(12, 6), Vector2(6, 17),
	Vector2(29, 18), Vector2(16, 13), Vector2(4.4, 19.8), Vector2(34, 11.6), Vector2(32, 11.6)]  # the last ones: stumps and the sign
const FIRE := Vector3(5.5, 0, 13.5)

static var _trees: Array[Vector2i] = []


## Where the middle of the stream is, going down the map.
static func stream_at(z: float) -> float:
	for i in STREAM.size() - 1:
		if z <= STREAM[i + 1].z:
			return lerpf(STREAM[i].x, STREAM[i + 1].x, smoothstep(0.0, 1.0, (z - STREAM[i].z) / (STREAM[i + 1].z - STREAM[i].z)))
	return STREAM[-1].x


static func water_tiles() -> Array:
	var tiles := []
	for y in REGION.size.y:
		for x in range(5, 14):
			if absf(x + 0.5 - stream_at(y + 0.5)) < 1.75 and not BRIDGE.has_point(Vector2i(x, y)):
				tiles.append(Vector2i(x, y))
	return tiles


## Trees leave room for paths and for things to find, and none stands right in front of them.
static func trees(inside: bool) -> Array[Vector2i]:
	if _trees.is_empty():
		var random := RandomNumberGenerator.new()
		random.seed = 77
		for i in 5200:
			var at := Vector2i(random.randi_range(-22, 57), random.randi_range(-22, 46))
			if _is_free(Vector2(at) + Vector2(0.5, 0.5)) and not _trees.any(func(other: Vector2i) -> bool: return other.distance_squared_to(at) < (7 if REGION.grow(2).has_point(at) else 5)):
				_trees.append(at)
	return _trees.filter(func(at: Vector2i) -> bool: return REGION.has_point(at) == inside)


static func _is_free(at: Vector2) -> bool:
	if absf(at.x - stream_at(at.y)) < 2.6:
		return false
	for way in PATHS:
		for up: float in [0.0, 1.3, 2.4]:  # the camera looks from the south
			var from := at - Vector2(0, up)
			if from.distance_to(Geometry2D.get_closest_point_to_segment(from, way[0], way[1])) < 1.7 - up * 0.2:
				return false
	for spot in KEEP_FREE:
		var gap := at - spot - Vector2(0.5, 0.5)
		if absf(gap.x) < 1.6 and gap.y > -1.4 and gap.y < 2.9:
			return false
	for rect: Rect2i in SOLID.values():
		if Rect2(rect).grow(1.1).grow_side(SIDE_BOTTOM, 1.6).has_point(at):
			return false
	return true


func build() -> void:
	_random.seed = 31
	_ground(Rect2(-24, -24, 84, 72), 0.75, PATHS)
	_river(STREAM, 2.7)
	_banks_of_stream()
	_bridge()
	_old_tree()
	_camp()
	_details()
	_plants()
	_light_pools()
	for id: String in SOLID:
		_feet.append(Rect2(SOLID[id]).grow(-0.1))
	_contact(0.045)


func _banks_of_stream() -> void:
	var kit := MeshKit.new()
	var reeds: Array[Vector3] = []
	for i in _banks.size():
		var bank := _banks[i]
		if absf(bank.z - 15.0) < 1.7:
			continue
		var size := _random.randf_range(0.35, 0.95)
		kit.ball(bank + Vector3(_random.randf_range(-0.15, 0.15), size * 0.13, _random.randf_range(-0.3, 0.3)), Vector3(size, size * 0.7, size), STONE.darkened(_random.randf_range(0.04, 0.24)), 10)
		if i % 3 == 0:
			kit.ball(bank + Vector3(0, size * 0.4, 0), Vector3(size * 0.7, size * 0.18, size * 0.7), Color("#6f9a3c", MeshKit.LEAFY), 9)  # moss
		if i % 5 == 0:
			reeds.append(bank + Vector3(0.6 if i % 2 else -0.6, 0, 0.3))
	for z: float in [3.0, 9.5, 19.0, 24.0]:  # stones in the water
		kit.ball(Vector3(stream_at(z) + 0.3, 0.05, z), Vector3(0.5, 0.3, 0.42), STONE.darkened(0.12), 10)
	add_child(kit.node())
	_scatter(_fern(), reeds, 0.8, 1.2, MeshKit.windy(0.2, 0.05))


func _bridge() -> void:
	var kit := MeshKit.new()
	var from := BRIDGE.position.x - 0.15
	var long := BRIDGE.size.x + 0.3
	var planks := 15
	for i in planks:
		var p := (i + 0.5) / planks
		kit.box(Vector3(from + p * long, 0.1 + sin(p * PI) * 0.07, 15.0), Vector3(long / planks - 0.03, 0.08, 1.9), WOOD.lightened(0.05 * (i % 3)))
	for z: float in [14.06, 15.94]:
		var last := Vector3.ZERO
		for i in 5:
			var p := i / 4.0
			var at := Vector3(from + p * long, 0.1 + sin(p * PI) * 0.07, z)
			kit.box(at + Vector3(0, 0.3, 0), Vector3(0.12, 0.72, 0.12), DARK_WOOD)
			kit.ball(at + Vector3(0, 0.69, 0), Vector3.ONE * 0.15, WOOD.lightened(0.15), 10)
			if i:
				kit.pipe(last + Vector3(0, 0.55, 0), at + Vector3(0, 0.55, 0), 0.04, WOOD.lightened(0.1))
			last = at
	add_child(kit.node())


## So old that its roots are taller than a rabbit.
func _old_tree() -> void:
	var kit := MeshKit.new()
	var foot := Vector3(20, 0, 2.4)
	var bark := Color("#7a5334", MeshKit.BARK)
	kit.tube(foot + Vector3(0, 1.3, 0), 0.95, 0.62, 2.7, bark, Vector3.ZERO, 22)
	for i in 9:
		var turn := TAU * i / 9.0 + 0.2
		var out := Vector3(cos(turn), 0, sin(turn) * 0.75)
		kit.pipe(foot + out * 0.6 + Vector3(0, 0.75, 0), foot + out * 1.35 + Vector3(0, 0.18, 0), 0.2, bark.darkened(0.05 * (i % 3)))
		kit.pipe(foot + out * 1.3 + Vector3(0, 0.2, 0), foot + out * (1.85 + 0.2 * (i % 2)) + Vector3(0, 0.0, 0), 0.12, bark.darkened(0.05 * (i % 3)))
		kit.ball(foot + out * 1.25 + Vector3(0, 0.34, 0), Vector3(0.34, 0.12, 0.3), Color("#7fae45", MeshKit.LEAFY), 9)
	for i in 7:  # branches
		var turn := TAU * i / 7.0
		kit.pipe(foot + Vector3(0, 2.3, 0), foot + Vector3(cos(turn) * 1.7, 3.5 + 0.3 * (i % 2), sin(turn) * 1.3), 0.17, bark)
	# A small round door, a window and a step, as if someone lives there.
	kit.tube(foot + Vector3(0, 0.55, 0.9), 0.36, 0.36, 0.14, Color("#5a3a22", MeshKit.WOODEN), Vector3(PI / 2.0 - 0.1, 0, 0), 24)
	kit.tube(foot + Vector3(0, 0.55, 0.96), 0.29, 0.29, 0.1, Color("#c4483a", MeshKit.WOODEN), Vector3(PI / 2.0 - 0.1, 0, 0), 24)
	kit.ball(foot + Vector3(0.17, 0.54, 1.03), Vector3.ONE * 0.06, Color("#f0c14b"), 10)
	kit.box(foot + Vector3(0, 0.08, 1.2), Vector3(0.8, 0.16, 0.34), STONE)
	kit.tube(foot + Vector3(0.1, 1.55, 0.79), 0.2, 0.2, 0.08, Color("#5a3a22", MeshKit.WOODEN), Vector3(PI / 2.0 - 0.1, 0, 0), 20)
	kit.tube(foot + Vector3(0.1, 1.55, 0.83), 0.15, 0.15, 0.06, MeshKit.glowing(Color("#ffd98a")), Vector3(PI / 2.0 - 0.1, 0, 0), 20)
	for side: float in [-1.0, 1.0]:
		var hook := foot + Vector3(side * 1.45, 2.55, 0.95)
		kit.pipe(hook + Vector3(0, 0.9, 0), hook, 0.012, Color("#c9b48a"))
		_lantern(kit, hook)
		_lamps.append(Vector3(hook.x, 0, hook.z + 0.6))
	add_child(kit.node())
	var crown := MeshKit.new()
	for lump: Array in [[Vector3(0, 4.3, -0.4), Vector3(4.2, 2.6, 3.4)], [Vector3(-1.9, 3.8, 0.1), Vector3(2.6, 1.9, 2.4)], [Vector3(1.9, 3.8, 0.1), Vector3(2.6, 1.9, 2.4)], [Vector3(0.2, 3.7, 1.1), Vector3(2.6, 1.6, 1.8)]]:
		crown.crown(foot + lump[0], lump[1], Color("#3f8a3a").lightened(0.04 * lump[0].x), 7, 10, true)
	for i in 16:  # vines
		var turn := TAU * i / 16.0
		var top := foot + Vector3(cos(turn) * 2.2, 3.2, sin(turn) * 1.4)
		for k in 5:
			crown.leaf(top - Vector3(0, k * 0.2, 0), Vector3(0.06 * (1 if k % 2 else -1), -0.2, 0.05), 0.12, Color("#6fae4a").darkened(0.05 * (k % 2)))
	var leaves := crown.node()
	leaves.material_override = MeshKit.windy(0.1, 1.5)
	add_child(leaves)


func _camp() -> void:
	var tent := MeshInstance3D.new()
	tent.mesh = ForestModels.mesh("tent")
	tent.material_override = MeshKit.material()
	tent.position = Vector3(3.5, 0, 10.9)
	add_child(tent)
	var fire := MeshInstance3D.new()
	fire.mesh = DecorModels.mesh("campfire")
	fire.material_override = MeshKit.material()
	fire.position = FIRE
	add_child(fire)
	var smoke := _smoke(FIRE + Vector3(0, 0.6, 0))
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 0.8
	add_child(smoke)
	_lamps.append(FIRE)
	var kit := MeshKit.new()
	for seat: Array in [[Vector3(4.2, 0.17, 14.05), 0.7], [Vector3(6.75, 0.17, 13.3), -1.35]]:
		kit.capsule(seat[0], 0.17, 0.95, Color("#8a5c38", MeshKit.BARK), Vector3(0, seat[1], PI / 2.0), 16)
	# A backpack and a lantern.
	kit.ball(Vector3(1.55, 0.3, 12.35), Vector3(0.44, 0.58, 0.34), Color("#c4483a", MeshKit.CLOTH), 18)
	kit.ball(Vector3(1.55, 0.2, 12.54), Vector3(0.3, 0.28, 0.14), Color("#a83a2e", MeshKit.CLOTH), 14)
	kit.capsule(Vector3(1.55, 0.63, 12.35), 0.09, 0.5, Color("#4f8a5a", MeshKit.CLOTH), Vector3(0, 0, PI / 2.0), 14)
	_lantern(kit, Vector3(5.3, 0.25, 11.6))
	add_child(kit.node())


func _details() -> void:
	var kit := MeshKit.new()
	# A fallen tree with moss and mushrooms on its back.
	var log := Rect2(SOLID["log"])
	var middle := Vector3(log.get_center().x, 0.3, log.get_center().y)
	kit.tube(middle, 0.34, 0.28, 2.7, Color("#7a5334", MeshKit.BARK), Vector3(0, 0.06, PI / 2.0), 20)
	kit.tube(middle + Vector3(-1.36, 0, 0.08), 0.29, 0.29, 0.03, Color("#ecca92"), Vector3(0, 0.06, PI / 2.0), 20)
	for r: float in [0.2, 0.1]:
		kit.ring(middle + Vector3(-1.38, 0, 0.08), r, 0.01, Color("#b98a50"), Vector3(0, 0, PI / 2.0), 18)
	kit.pipe(middle + Vector3(0.6, 0.2, 0), middle + Vector3(0.85, 0.75, 0.05), 0.07, Color("#7a5334", MeshKit.BARK))
	for i in 9:
		kit.ball(middle + Vector3(-1.0 + i * 0.24, 0.28, 0.05 * (i % 3 - 1)), Vector3(0.36, 0.1, 0.3), Color("#7fae45", MeshKit.LEAFY).darkened(0.06 * (i % 2)), 10)
	for i in 4:
		kit.tube(middle + Vector3(-0.5 + i * 0.33, 0.05 + 0.07 * (i % 2), 0.33), 0.14, 0.11, 0.04, Color("#e8a45a"), Vector3(0.15, 0, 0), 14)
	# Old stones with moss.
	for stone: Array in [[24.5, 0.55, 1.0], [25.5, 0.75, 1.4], [26.5, 0.45, 0.8]]:
		kit.ball(Vector3(stone[0], stone[2] * 0.42, 22.5), Vector3(stone[1] * 1.2, stone[2], stone[1]), STONE.darkened(0.14), 16)
		kit.ball(Vector3(stone[0], stone[2] * 0.86, 22.5), Vector3(stone[1] * 0.75, stone[2] * 0.16, stone[1] * 0.7), Color("#7fae45", MeshKit.LEAFY), 11)
	# Rings of mushrooms, stumps, and a signpost where the ways part.
	for spot: Vector2 in [Vector2(29.4, 18.6), Vector2(16.4, 13.6), Vector2(4.9, 20.3)]:
		kit.tube(Vector3(spot.x, 0.18, spot.y), 0.36, 0.28, 0.36, Color("#7a5334", MeshKit.BARK), Vector3.ZERO, 18)
		kit.tube(Vector3(spot.x, 0.365, spot.y), 0.26, 0.26, 0.02, Color("#ecca92"), Vector3.ZERO, 18)
		kit.ring(Vector3(spot.x, 0.375, spot.y), 0.15, 0.012, Color("#b98a50"), Vector3.ZERO, 16)
	var post := Vector3(21.9, 0, 13.7)
	kit.box(post + Vector3(0, 0.8, 0), Vector3(0.13, 1.6, 0.13), DARK_WOOD)
	for arm: Array in [[1.35, 1.0, -0.15], [1.02, -1.0, 0.2]]:
		var at := post + Vector3(arm[1] * 0.3, arm[0], 0.08)
		kit.box(at, Vector3(0.85, 0.26, 0.06), WOOD.lightened(0.18), Vector3(-0.3, 0, 0))
		kit.prism(at + Vector3(arm[1] * 0.5, 0, 0), Vector3(0.26, 0.17, 0.06), WOOD.lightened(0.18), Vector3(-0.3, 0, -arm[1] * PI / 2.0))
	add_child(kit.node())
	# The way back to town, between two lanterns.
	kit = MeshKit.new()
	for x: float in [33.75, 35.45]:
		kit.box(Vector3(x, 0.85, 12.55), Vector3(0.14, 1.7, 0.14), DARK_WOOD)
	_sign(kit, Vector3(34.6, 1.75, 12.65), "Town")
	for z: float in [12.7, 16.6]:
		_lamp(kit, Vector3(32.6, 0, z))
	add_child(kit.node())


func _fern() -> ArrayMesh:
	var kit := MeshKit.new()
	for i in 9:
		var turn := i * 2.4
		var out := Vector3(cos(turn), 0, sin(turn))
		var green := Color("#4f9440").lightened(0.07 * (i % 3))
		var last := Vector3.ZERO
		for k in 4:
			var next := out * (0.13 * (k + 1)) + Vector3(0, [0.17, 0.28, 0.31, 0.24][k] * (1.0 - 0.04 * i), 0)
			kit.leaf(last, next - last, 0.05, green)
			var across := out.cross(Vector3.UP)
			for side: float in [-1.0, 1.0]:
				kit.leaf(next, across * side * (0.15 - k * 0.025) + out * 0.05 - Vector3(0, 0.02, 0), 0.055, green)
			last = next
	return kit.build()


func _plants() -> void:
	var near: Array[Vector3] = []
	var groups: Array = [[], [], []]
	for inside: bool in [true, false]:
		for tile in trees(inside):
			var at := Vector3(tile.x + 0.5, 0, tile.y + 0.5)
			groups[_random.randi_range(0, 2) if inside else [0, 0, 1, 2, 2][_random.randi_range(0, 4)]].append(at)
			if inside:
				near.append(at)
	var spots: Array[Array] = []
	for group: Array in groups:
		var list: Array[Vector3] = []
		list.assign(group)
		spots.append(list)
		_stands_at(list, 1.1)
	var dark := Color("#3a7f35")
	var light := Color("#6aa83c")
	var first := func(list: Array) -> int: return list.filter(func(at: Vector3) -> bool: return at in near).size()
	_scatter(_tree(dark), spots[0], 1.05, 1.5, MeshKit.windy(0.2, 0.5), true, _tree(dark, true), first.call(spots[0]))
	_scatter(_tree(light), spots[1], 0.95, 1.35, MeshKit.windy(0.24, 0.5), true, _tree(light, true), first.call(spots[1]))
	_scatter(_pine(), spots[2], 1.0, 1.55, MeshKit.windy(0.12, 0.5))
	var ferns: Array[Vector3] = []
	var bushes: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	var low: Array = [[], [], [], []]
	for i in 1500:
		var at := Vector2(_random.randf_range(-6, 42), _random.randf_range(-7, 34))
		if absf(at.x - stream_at(at.y)) < 1.9:
			continue
		var way := 9.0
		for path in PATHS:
			way = minf(way, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[0], path[1])))
		var spot := Vector3(at.x, 0, at.y)
		var taken := KEEP_FREE.any(func(free: Vector2) -> bool: return (free + Vector2(0.5, 0.5)).distance_to(at) < 0.9) \
				or SOLID.values().any(func(rect: Rect2i) -> bool: return Rect2(rect).grow(0.3).has_point(at))
		if way < 1.1 or taken:
			continue
		if i % 5 == 0:
			ferns.append(spot)
		elif i % 31 == 1 and way > 1.8 and not REGION.has_point(Vector2i(at.floor())):
			bushes.append(spot)
		elif i % 23 == 2:
			flowers.append(spot)
		else:
			low[[0, 1, 2, 2, 3, 3, 3, 3][i % 8]].append(spot)
	_scatter(_fern(), ferns, 0.7, 1.3, MeshKit.windy(0.2, 0.05), false)
	_scatter(_bush(), bushes, 0.8, 1.2, MeshKit.windy(0.2, 0.05))
	_scatter(_flower_patch(), flowers, 0.8, 1.1, MeshKit.windy(0.3, 0.05), false)
	_low_plants(low)
	_flutter([Vector3(23, 0, 12), Vector3(18, 0, 7), Vector3(26, 0, 19), Vector3(16, 0, 20), Vector3(5, 0, 16), Vector3(30, 0, 14), Vector3(13, 0, 10), Vector3(21, 0, 5), Vector3(21, 0, 18), Vector3(12, 0, 14)])
