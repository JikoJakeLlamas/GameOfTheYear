class_name Scenery
extends Landscape
## Everything around the plantable field: ground, buildings, fence and plants. Decoration only.

const YARD := Rect2i(-9, -7, 47, 33)
## Solid scenery, all outside the plantable 20x20 field.
const SOLID := {
	"silo": Rect2i(21, -1, 2, 2), "barn": Rect2i(23, -1, 6, 5), "greenhouse": Rect2i(32, 0, 5, 6),
	"shed": Rect2i(-8, 0, 5, 4), "windmill": Rect2i(-7, -6, 3, 3), "well": Rect2i(-5, 7, 2, 2),
	"pond": Rect2i(-8, 13, 6, 6), "hay": Rect2i(23, 5, 3, 1),
}
## Homes of penned animals. Players tend them from the gate on the west side.
const PENS := {"chicken": Rect2i(23, 7, 8, 5), "cow": Rect2i(23, 13, 10, 7)}
const TREES: Array[Vector2i] = [Vector2i(0, -5), Vector2i(12, -5), Vector2i(18, -5), Vector2i(2, 23), Vector2i(-6, 22), Vector2i(34, 9), Vector2i(35, 16), Vector2i(27, 22)]
const BLOSSOMS: Array[Vector2i] = [Vector2i(9, -4), Vector2i(-3, 21), Vector2i(17, 23)]

var _rotor: Node3D
var _house_node: MeshInstance3D
var _house_at: Rect2i


func build(house: Rect2i, market: Rect2i) -> void:
	_random.seed = 11
	_farm_ground(house)
	_house_at = house
	paint_house(ROOF, WALL)
	_market(market)
	_barn()
	_greenhouse()
	_small_buildings()
	_pond()
	_fence()
	_pens()
	_plants(house)
	_light_pools()


## Where a player stands to look after a pen.
static func gate(kind: String) -> Vector2i:
	var pen: Rect2i = PENS[kind]
	return Vector2i(pen.position.x - 1, pen.position.y + pen.size.y / 2)


func _process(delta: float) -> void:
	_rotor.rotate_z(delta * 0.7)


func _farm_ground(house: Rect2i) -> void:
	var door := Vector2(house.position.x + house.size.x / 2.0, house.end.y)
	var paths: Array[PackedVector2Array] = [
		[Vector2(10, 34), Vector2(10, 21.6)], [Vector2(-1.6, 21.4), Vector2(21.6, 21.4)],
		[Vector2(-1.4, 21.4), Vector2(-1.4, 5.8)], [Vector2(21.6, 21.4), Vector2(21.6, 5.0)],
		[Vector2(-1.4, 5.8), Vector2(21.6, 5.4)], [door, door + Vector2(0, 1)],
		[Vector2(21.6, 5.0), Vector2(26, 4.8)], [Vector2(-40, 30), Vector2(60, 30)],
	]
	var kit := _ground(Rect2(-26, -26, 80, 66), 0.5, paths)
	# Stepping stones from the door.
	for i in 6:
		kit.ball(Vector3(door.x + (0.22 if i % 2 else -0.22), 0.0, door.y + 0.15 + i * 0.3), Vector3(0.5, 0.08, 0.36), STONE, 8)
	add_child(kit.node())


func paint_house(roof: Color, walls: Color) -> void:
	if _house_node:
		_house_node.queue_free()
	_house_node = house_model(roof, walls)
	_house_node.position = _middle(_house_at)
	add_child(_house_node)


static func house_model(roof: Color, walls: Color) -> MeshInstance3D:
	var c := Vector3.ZERO
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 0.12, -0.1), Vector3(4.8, 0.3, 3.5), STONE)
	kit.box(c + Vector3(0, 1.15, -0.2), Vector3(4.4, 2.0, 3.0), walls)
	for x: float in [-2.18, -0.72, 0.72, 2.18]:
		kit.box(c + Vector3(x, 1.15, 1.31), Vector3(0.14, 2.0, 0.08), WOOD)
	kit.box(c + Vector3(0, 2.1, 1.31), Vector3(4.4, 0.14, 0.08), WOOD)
	# Main roof runs sideways, with a front gable over the porch.
	kit.roof(c + Vector3(0, 2.1, -0.2), 3.4, 1.6, 5.0, roof, walls, PI / 2.0)
	kit.roof(c + Vector3(0, 2.1, 0.45), 2.2, 1.35, 2.4, roof, walls)
	kit.box(c + Vector3(0, 2.55, 1.44), Vector3(0.1, 0.9, 0.06), WOOD)
	_window(kit, c + Vector3(0, 2.62, 1.45), Vector2(0.4, 0.45))
	_window(kit, c + Vector3(-1.45, 1.2, 1.32))
	_window(kit, c + Vector3(1.45, 1.2, 1.32))
	kit.box(c + Vector3(0, 0.9, 1.33), Vector3(0.8, 1.35, 0.1), DARK_WOOD)
	kit.ball(c + Vector3(0.25, 0.9, 1.42), Vector3.ONE * 0.09, Color("#f0c14b"), 6)
	for side: float in [-0.95, 0.95]:
		kit.box(c + Vector3(side, 1.0, 1.75), Vector3(0.12, 1.75, 0.12), WOOD)
	kit.slab(c + Vector3(0, 1.95, 1.65).rotated(Vector3.UP, 0), Vector2(-1.15, 0), Vector2(1.15, 0), 0.75, roof.darkened(0.12))
	kit.box(c + Vector3(-1.75, 2.2, -0.2), Vector3(0.62, 3.8, 0.62), STONE.darkened(0.08))
	kit.box(c + Vector3(-1.75, 4.1, -0.2), Vector3(0.78, 0.18, 0.78), STONE.lightened(0.1))
	for side: float in [-1.5, 1.5]:
		for i in 7:
			var at := c + Vector3(side + (i - 3) * 0.2, 0.28, 1.72 + 0.1 * (i % 2))
			kit.ball(at, Vector3(0.34, 0.32, 0.3), Color("#4d8f35"), 6)
			kit.ball(at + Vector3(0, 0.17, 0.05), Vector3.ONE * 0.17, [Color("#f48fb1"), Color("#ffffff"), Color("#c58be0"), Color("#ffc84a")][i % 4], 5)
	return kit.node()


func _market(rect: Rect2i) -> void:
	var c := _middle(rect)
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 0.45, 0.55), Vector3(3.6, 0.9, 0.7), WOOD)
	for i in 8:
		kit.box(c + Vector3(-1.58 + i * 0.45, 0.45, 0.91), Vector3(0.05, 0.86, 0.02), DARK_WOOD)
	for side: float in [-1.7, 1.7]:
		kit.box(c + Vector3(side, 1.1, 0.12), Vector3(0.12, 2.2, 0.12), DARK_WOOD)
		kit.box(c + Vector3(side, 1.2, -0.8), Vector3(0.12, 2.4, 0.12), DARK_WOOD)
	for i in 8:
		kit.box(c + Vector3(-1.68 + i * 0.48, 2.3, -0.42), Vector3(0.48, 0.08, 1.35), Color("#d63f31") if i % 2 == 0 else Color("#fff7ea"), Vector3(0.22, 0, 0))
	var goods: Array[Color] = [Color("#ea2f22"), Color("#f28322"), Color("#ffd23c"), Color("#8fcf5a")]
	for crate in 4:
		var x := -1.28 + crate * 0.85
		kit.box(c + Vector3(x, 0.94, 0.56), Vector3(0.76, 0.12, 0.6), DARK_WOOD)
		for i in 6:
			kit.ball(c + Vector3(x - 0.22 + (i % 3) * 0.22, 1.04, 0.44 + (i / 3) * 0.24), Vector3.ONE * 0.23, goods[crate], 7)
	kit.box(c + Vector3(0, 1.0, -0.05), Vector3(0.44, 0.7, 0.28), Color("#3e8e7e"))
	kit.ball(c + Vector3(0, 1.56, -0.05), Vector3(0.34, 0.38, 0.34), Color("#c98d63"))
	kit.ball(c + Vector3(0, 1.64, -0.1), Vector3(0.38, 0.32, 0.36), Color("#3a2a22"))
	add_child(kit.node())


func _barn() -> void:
	var c := _middle(SOLID["barn"])
	var red := Color("#b3302a")
	var trim := Color("#f7efe2")
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 1.3, -0.2), Vector3(5.0, 2.6, 4.0), red)
	var front := c + Vector3(0, 0, 1.82)
	var outline := PackedVector2Array([Vector2(-2.5, 2.6), Vector2(2.5, 2.6), Vector2(1.6, 4.0), Vector2(0, 4.7), Vector2(-1.6, 4.0)])
	kit.wall(front, outline, red)
	for i in 9:
		kit.box(front + Vector3(-2.2 + i * 0.55, 1.3, 0), Vector3(0.04, 2.6, 0.02), red.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		kit.slab(c + Vector3(0, 0, -0.1), Vector2(side * 2.75, 2.35), Vector2(side * 1.6, 4.1), 4.4, SLATE)
		kit.slab(c + Vector3(0, 0, -0.1), Vector2(side * 1.65, 4.08), Vector2(0, 4.82), 4.4, SLATE.lightened(0.1))
		kit.slab(front + Vector3(0, 0, 0.28), Vector2(side * 2.72, 2.35), Vector2(side * 1.6, 4.0), 0.1, trim)
		kit.slab(front + Vector3(0, 0, 0.28), Vector2(side * 1.6, 4.0), Vector2(0, 4.7), 0.1, trim)
		kit.box(front + Vector3(side * 0.62, 1.05, 0.03), Vector3(1.2, 2.0, 0.08), red.lightened(0.06))
		for y: float in [0.1, 2.0]:
			kit.box(front + Vector3(side * 0.62, y, 0.08), Vector3(1.24, 0.12, 0.06), trim)
		for x: float in [0.04, 1.2]:
			kit.box(front + Vector3(side * x, 1.05, 0.08), Vector3(0.12, 2.0, 0.06), trim)
		for tilt: float in [-1.0, 1.0]:
			kit.box(front + Vector3(side * 0.62, 1.05, 0.08), Vector3(0.1, 2.15, 0.05), trim, Vector3(0, 0, tilt * 0.53))
	kit.box(front + Vector3(0, 3.35, 0.03), Vector3(0.9, 0.9, 0.06), trim)
	kit.box(front + Vector3(0, 3.35, 0.05), Vector3(0.68, 0.68, 0.06), DARK_WOOD)
	var silo := _middle(SOLID["silo"])
	kit.tube(silo + Vector3(0, 2.4, 0), 0.95, 0.95, 4.8, red.lightened(0.05))
	for i in 5:
		kit.tube(silo + Vector3(0, 0.5 + i * 0.95, 0), 0.98, 0.98, 0.1, trim.darkened(0.12))
	kit.ball(silo + Vector3(0, 4.8, 0), Vector3(1.95, 1.5, 1.95), Color("#c3ccd4"))
	for i in 3:
		kit.box(_middle(SOLID["hay"]) + Vector3(-0.9 + i * 0.9, 0.3, 0), Vector3(0.82, 0.6, 0.7), Color("#e0b647").darkened(0.06 * (i % 2)))
	kit.box(_middle(SOLID["hay"]) + Vector3(-0.4, 0.88, 0), Vector3(0.82, 0.56, 0.7), Color("#ebc55a"))
	add_child(kit.node())


func _greenhouse() -> void:
	var c := _middle(SOLID["greenhouse"])
	var frame := MeshKit.new()
	var white := Color("#eef4f4")
	frame.box(c + Vector3(0, 0.15, 0), Vector3(4.3, 0.3, 5.0), STONE)
	for x: float in [-1.2, 0.0, 1.2]:
		frame.box(c + Vector3(x, 0.55, 0), Vector3(0.75, 0.5, 4.2), DARK_WOOD)
		for i in 7:
			frame.ball(c + Vector3(x, 0.95, -1.8 + i * 0.6), Vector3(0.6, 0.55, 0.55), Color("#4f9d3c"), 6)
			frame.ball(c + Vector3(x + 0.1, 1.2, -1.65 + i * 0.6), Vector3.ONE * 0.17, Color("#ea4a2c") if i % 2 else Color("#ffc83c"), 5)
	for z: float in [-2.4, -1.2, 0.0, 1.2, 2.4]:
		for side: float in [-1.0, 1.0]:
			frame.box(c + Vector3(side * 2.05, 1.1, z), Vector3(0.09, 2.0, 0.09), white)
			frame.slab(c + Vector3(0, 0, z), Vector2(side * 2.1, 2.05), Vector2(0, 3.2), 0.09, white, 0.0, 0.09)
	for x: float in [-0.55, 0.55]:
		frame.box(c + Vector3(x, 1.2, 2.4), Vector3(0.09, 2.2, 0.09), white)
	for y: float in [1.15, 2.05]:
		for side: float in [-1.0, 1.0]:
			frame.box(c + Vector3(side * 2.05, y, 0), Vector3(0.09, 0.09, 4.9), white)
		frame.box(c + Vector3(0, y, 2.4), Vector3(4.1, 0.09, 0.09), white)
	frame.box(c + Vector3(0, 3.2, 0), Vector3(0.12, 0.12, 4.9), white)
	add_child(frame.node())
	var glass := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		glass.slab(c, Vector2(side * 2.1, 2.05), Vector2(0, 3.2), 4.8, Color.WHITE, 0.0, 0.03)
		glass.box(c + Vector3(side * 2.05, 1.1, 0), Vector3(0.03, 1.9, 4.8), Color.WHITE)
	var panes := glass.node()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.9, 0.98, 0.32)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.1
	panes.material_override = material
	panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panes)


func _small_buildings() -> void:
	var kit := MeshKit.new()
	var shed := _middle(SOLID["shed"])
	for x: float in [-2.0, 0.0, 2.0]:
		for z: float in [-1.4, 1.4]:
			kit.box(shed + Vector3(x, 1.05, z), Vector3(0.18, 2.1, 0.18), WOOD)
	kit.box(shed + Vector3(0, 1.0, -1.45), Vector3(4.1, 1.9, 0.1), DARK_WOOD)
	kit.roof(shed + Vector3(0, 2.1, 0), 3.2, 1.0, 4.6, Color("#8a5c3a"), WOOD, PI / 2.0)
	for i in 3:
		kit.box(shed + Vector3(-1.2 + i * 1.1, 0.35, -0.6), Vector3(0.8, 0.7, 0.7), WOOD.lightened(0.1 * i))
	var well := _middle(SOLID["well"])
	kit.tube(well + Vector3(0, 0.35, 0), 0.72, 0.68, 0.7, STONE)
	kit.tube(well + Vector3(0, 0.71, 0), 0.52, 0.52, 0.02, Color("#3b8fb5"))
	for side: float in [-0.62, 0.62]:
		kit.box(well + Vector3(side, 1.0, 0), Vector3(0.12, 1.9, 0.12), WOOD)
	kit.roof(well + Vector3(0, 1.85, 0), 1.5, 0.7, 1.7, ROOF, WOOD, PI / 2.0)
	var mill := _middle(SOLID["windmill"])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(mill + Vector3(x * 0.55, 2.1, z * 0.55), Vector3(0.14, 4.3, 0.14), WOOD, Vector3(-z * 0.13, 0, x * 0.13))
	for y: float in [1.0, 2.2, 3.3]:
		kit.box(mill + Vector3(0, y, 0), Vector3(1.7 - y * 0.27, 0.1, 1.7 - y * 0.27), DARK_WOOD)
	kit.box(mill + Vector3(0, 4.3, 0), Vector3(0.5, 0.4, 0.9), DARK_WOOD)
	add_child(kit.node())
	var blades := MeshKit.new()
	for i in 8:
		var turn := TAU * i / 8.0
		blades.box(Vector3(0, 0.85, 0).rotated(Vector3.BACK, turn), Vector3(0.42, 1.2, 0.05), Color("#d63f31") if i % 2 else Color("#fff7ea"), Vector3(0, 0, turn))
	blades.ball(Vector3.ZERO, Vector3.ONE * 0.35, DARK_WOOD, 8)
	_rotor = blades.node()
	_rotor.position = mill + Vector3(0, 4.3, 0.55)
	add_child(_rotor)


func _pond() -> void:
	var c := _middle(SOLID["pond"])
	var kit := MeshKit.new()
	kit.ball(c, Vector3(5.6, 0.06, 5.4), Color("#2f86a8"), 24)
	kit.ball(c + Vector3(0.2, 0.01, 0.2), Vector3(4.4, 0.08, 4.2), Color("#48acc6"), 24)
	for i in 22:
		var angle := TAU * i / 22.0
		var size := _random.randf_range(0.45, 0.85)
		kit.ball(c + Vector3(cos(angle) * 2.75, 0.1, sin(angle) * 2.65), Vector3(size, size * 0.7, size), STONE.darkened(_random.randf_range(0, 0.22)), 7)
	for i in 6:
		var at := c + Vector3(_random.randf_range(-1.6, 1.0), 0.05, _random.randf_range(-1.5, 1.5))
		kit.ball(at, Vector3(0.5, 0.05, 0.42), Color("#5cae45"), 8)
		if i % 2:
			kit.ball(at + Vector3(0, 0.08, 0), Vector3(0.18, 0.14, 0.18), Color("#f7a8c8"), 6)
	for i in 5:
		kit.box(c + Vector3(1.3 + i * 0.36, 0.24, 0), Vector3(0.32, 0.08, 1.1), WOOD.darkened(0.08 * (i % 2)))
	add_child(kit.node())


func _fence() -> void:
	var kit := MeshKit.new()
	var a := Vector2(YARD.position)
	var b := Vector2(YARD.end)
	var runs: Array[PackedVector2Array] = [
		[a, Vector2(b.x, a.y)], [a, Vector2(a.x, b.y)], [Vector2(b.x, a.y), b],
		[Vector2(a.x, b.y), Vector2(8.4, b.y)], [Vector2(11.6, b.y), b],
	]
	for run in runs:
		_rail(kit, run[0], run[1], 0.8)
	_arch(kit, Vector3(10, 0, b.y), "Town")
	for at: Vector3 in [Vector3(-2.4, 0, 6.8), Vector3(20.6, 0, 6.8), Vector3(-2.4, 0, 20), Vector3(22.6, 0, 20)]:
		_lamp(kit, at)
	add_child(kit.node())


func _pens() -> void:
	var kit := MeshKit.new()
	for kind: String in PENS:
		var pen := Rect2(PENS[kind])
		var entry := gate(kind).y + 0.5
		kit.box(Vector3(pen.get_center().x, 0.012, pen.get_center().y), Vector3(pen.size.x, 0.03, pen.size.y), Color("#a87e4e") if kind == "chicken" else Color("#7fae48"))
		var runs: Array[PackedVector2Array] = [
			[pen.position, Vector2(pen.end.x, pen.position.y)], [Vector2(pen.end.x, pen.position.y), pen.end],
			[Vector2(pen.position.x, pen.end.y), pen.end], [pen.position, Vector2(pen.position.x, entry - 0.8)],
			[Vector2(pen.position.x, entry + 0.8), Vector2(pen.position.x, pen.end.y)],
		]
		for run in runs:
			_rail(kit, run[0], run[1], 0.7)
		# Low white gate, so the opening reads as the way in.
		for y: float in [0.25, 0.5]:
			kit.box(Vector3(pen.position.x, y, entry), Vector3(0.08, 0.1, 1.6), Color("#f7efe2"))
		kit.box(Vector3(pen.end.x - 1.6, 0.2, pen.end.y - 0.7), Vector3(1.4, 0.3, 0.5), WOOD)
		kit.box(Vector3(pen.end.x - 1.6, 0.34, pen.end.y - 0.7), Vector3(1.25, 0.06, 0.36), Color("#e0b647"))
	# Coop, at the back of the chicken pen.
	var coop := Vector3(PENS["chicken"].end.x - 1.5, 0, PENS["chicken"].position.y + 1.1)
	kit.box(coop + Vector3(0, 0.85, 0), Vector3(1.9, 1.1, 1.3), WOOD.lightened(0.08))
	for x: float in [-0.8, 0.8]:
		kit.box(coop + Vector3(x, 0.2, 0.5), Vector3(0.14, 0.4, 0.14), DARK_WOOD)
	kit.box(coop + Vector3(0, 0.75, 0.66), Vector3(0.5, 0.65, 0.04), DARK_WOOD)
	kit.box(coop + Vector3(0, 0.22, 1.0), Vector3(0.42, 0.05, 0.85), WOOD, Vector3(0.5, 0, 0))
	kit.roof(coop + Vector3(0, 1.4, 0), 2.1, 0.8, 1.7, ROOF, WOOD)
	add_child(kit.node())


func _plants(house: Rect2i) -> void:
	var greens: Array[Vector3] = []
	var pines: Array[Vector3] = []
	var bushes: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	var yard := Rect2(YARD)
	for tile in TREES:
		greens.append(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	# Woods outside the fence, leaving the road clear.
	for i in 1050:
		var at := Vector2(_random.randf_range(-22, 51), _random.randf_range(-20, 38))
		if yard.grow(1.6).has_point(at) or absf(at.y - 30.0) < 2.4 or (absf(at.x - 10.0) < 3.0 and at.y > 20.0):
			continue
		var spot := Vector3(at.x, 0, at.y)
		var free := true
		for other: Vector3 in greens + pines:
			if other.distance_squared_to(spot) < 5.0:
				free = false
				break
		if free:
			(pines if _random.randf() < 0.25 else greens).append(spot)
	for i in 32:
		bushes.append(Vector3(yard.position.x + 0.8 + i * 1.45, 0, yard.position.y + 0.7))
	for i in 60:
		var side := i % 3
		var along := _random.randf()
		var at := [Vector2(lerpf(-8, 37, along), 24.8), Vector2(-8.3, lerpf(5, 24, along)), Vector2(37.2, lerpf(5, 24, along))][side] as Vector2
		if absf(at.x - 10.0) > 2.4:
			flowers.append(Vector3(at.x + _random.randf_range(-0.4, 0.4), 0, at.y + _random.randf_range(-0.6, 0.6)))
	var blossoms: Array[Vector3] = []
	for tile in BLOSSOMS:
		blossoms.append(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	_scatter(_tree(Color("#69ab35")), greens, 0.9, 1.35, MeshKit.windy(0.26, 0.5))
	_scatter(_tree(Color("#f3a0c4")), blossoms, 1.0, 1.2, MeshKit.windy(0.3, 0.5))
	_scatter(_pine(), pines, 0.9, 1.4, MeshKit.windy(0.13, 0.5))
	_scatter(_bush(), bushes, 0.85, 1.2, MeshKit.windy(0.24, 0.05))
	_scatter(_flower_patch(), flowers, 0.8, 1.3, MeshKit.windy(0.3, 0.05))
	# Short enough for soil and crops to cover.
	var tuft := MeshKit.new()
	for i in 3:
		tuft.prism(Vector3(-0.07 + i * 0.07, 0.06, 0.03 * (i % 2)), Vector3(0.06, 0.12, 0.03), Color("#6fae3a").lightened(0.08 * i), Vector3(0, 0, 0.35 - 0.35 * i))
	var tufts: Array[Vector3] = []
	for i in 900:
		var spot := Vector3(_random.randf_range(-8.5, 37.5), 0, _random.randf_range(-6.5, 25.5))
		var on_path := absf(spot.z - 5.6) < 1.2 or absf(spot.z - 21.4) < 1.2 or absf(spot.x + 1.4) < 1.2 or absf(spot.x - 21.6) < 1.2
		if not on_path:
			tufts.append(spot)
	_scatter(tuft.build(), tufts, 0.7, 1.2, MeshKit.windy(0.6, 0.0))
