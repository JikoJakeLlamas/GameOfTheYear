class_name TownScenery
extends Landscape
## The town's roads, buildings, plaza, lake and plants. Decoration only.

const REGION := Rect2i(0, 0, 54, 45)
## Every building's door is in the middle of its south side.
const BUILDINGS := {
	"hospital": {"name": "Hospital", "rect": Rect2i(2, 2, 8, 4)},
	"vet": {"name": "Vet Clinic", "rect": Rect2i(12, 2, 6, 4)},
	"hall": {"name": "Town Hall", "rect": Rect2i(22, 1, 10, 5)},
	"bank": {"name": "Bank", "rect": Rect2i(35, 2, 6, 4)},
	"post": {"name": "Post Office", "rect": Rect2i(44, 2, 6, 4)},
	"cafe": {"name": "Cafe", "rect": Rect2i(1, 13, 5, 4)},
	"restaurant": {"name": "Restaurant", "rect": Rect2i(7, 13, 6, 4)},
	"market": {"name": "Market", "rect": Rect2i(18, 13, 8, 4)},
	"store": {"name": "General Store", "rect": Rect2i(29, 13, 7, 4)},
	"craft": {"name": "Craft Shop", "rect": Rect2i(41, 13, 6, 4)},
	"home": {"name": "Home Improvement", "rect": Rect2i(48, 13, 6, 4)},
	"vehicle": {"name": "Vehicle Shop", "rect": Rect2i(2, 23, 9, 4)},
	"fishing": {"name": "Fishing Shop", "rect": Rect2i(41, 21, 6, 4)},
}
const ROADS: Array[Rect2i] = [
	Rect2i(-28, 8, 110, 3), Rect2i(-28, 31, 110, 3), Rect2i(14, 11, 3, 20), Rect2i(37, 11, 3, 20),
]
const PAVED: Array[Rect2i] = [
	Rect2i(0, 6, 54, 2), Rect2i(0, 11, 54, 2), Rect2i(0, 17, 14, 3), Rect2i(17, 13, 20, 18),
	Rect2i(13, 11, 1, 20), Rect2i(0, 27, 14, 4), Rect2i(40, 11, 1, 20), Rect2i(41, 17, 13, 2), Rect2i(41, 25, 6, 6),
	Rect2i(47, 30, 7, 1), Rect2i(0, 34, 54, 1),
]
const FOUNTAIN := Rect2i(25, 22, 4, 4)
const LAKE := Rect2i(48, 20, 6, 10)
const DOCK := Rect2i(47, 26, 5, 2)
const BEDS: Array[Rect2i] = [Rect2i(19, 19, 4, 2), Rect2i(31, 19, 4, 2), Rect2i(19, 27, 4, 2), Rect2i(31, 27, 4, 2)]
const BENCHES: Array[Rect2i] = [Rect2i(20, 23, 1, 2), Rect2i(33, 23, 1, 2)]
const STALLS: Array[Rect2i] = [Rect2i(18, 17, 3, 1), Rect2i(23, 17, 3, 1)]
const TABLES: Array[Vector2i] = [Vector2i(1, 18), Vector2i(5, 18), Vector2i(8, 18), Vector2i(12, 18)]
const CARS := {Rect2i(1, 28, 3, 2): Color("#3f7fc4"), Rect2i(9, 28, 3, 2): Color("#d2552d")}
const TREES: Array[Vector2i] = [
	Vector2i(10, 3), Vector2i(42, 3), Vector2i(52, 3), Vector2i(0, 21), Vector2i(12, 21), Vector2i(17, 22), Vector2i(36, 22),
	Vector2i(17, 28), Vector2i(36, 28), Vector2i(41, 29), Vector2i(3, 38), Vector2i(8, 41), Vector2i(13, 37), Vector2i(18, 41),
	Vector2i(22, 37), Vector2i(33, 38), Vector2i(38, 41), Vector2i(43, 37), Vector2i(48, 41), Vector2i(52, 37),
]
const BLOSSOMS: Array[Vector2i] = [Vector2i(20, 3), Vector2i(33, 3), Vector2i(0, 4), Vector2i(20, 38), Vector2i(35, 41)]
const PLASTER := Color("#f4eee2")
const BLUE_ROOF := Color("#4a6d9c")


## Everything that blocks walking, besides trees.
static func solid() -> Array:
	var rects: Array = [FOUNTAIN] + BEDS + BENCHES + STALLS + CARS.keys()
	for id: String in BUILDINGS:
		rects.append(BUILDINGS[id]["rect"])
	for tile in TABLES:
		rects.append(Rect2i(tile, Vector2i.ONE))
	# The dock leads over the water, so the lake is cut around it.
	rects.append(Rect2i(LAKE.position, Vector2i(LAKE.size.x, DOCK.position.y - LAKE.position.y)))
	rects.append(Rect2i(LAKE.position.x, DOCK.end.y, LAKE.size.x, LAKE.end.y - DOCK.end.y))
	rects.append(Rect2i(DOCK.end.x, DOCK.position.y, LAKE.end.x - DOCK.end.x, DOCK.size.y))
	return rects


func build() -> void:
	_random.seed = 23
	_streets()
	_public_buildings()
	_shops()
	_plaza()
	_lake()
	_details()
	_plants()
	_light_pools()


func _streets() -> void:
	var path: Array[PackedVector2Array] = [[Vector2(27, 34.5), Vector2(27, 60)]]
	var kit := _ground(Rect2(-28, -26, 110, 84), 0.75, path)
	var road := {}
	for rect in ROADS:
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				road[Vector2i(x, y)] = true
	var paved := {}
	for rect in PAVED:
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				if not road.has(Vector2i(x, y)):
					paved[Vector2i(x, y)] = true
	var tile := PlaneMesh.new()
	for at: Vector2i in road:
		kit.add(tile, Vector3(at.x + 0.5, 0.02, at.y + 0.5), Color("#6b6e76"), Vector3.ZERO, Vector3(0.5, 1, 0.5))
	for at: Vector2i in paved:
		var shade := 0.05 if (at.x + at.y) % 2 else 0.0
		kit.add(tile, Vector3(at.x + 0.5, 0.03, at.y + 0.5), Color("#cfc3b0").darkened(shade), Vector3.ZERO, Vector3(0.5, 1, 0.5))
	var line := Color("#f2d16b")
	for z: float in [9.5, 32.5]:
		for i in 55:
			var x := -27.0 + i * 2.0
			if absf(x - 15.5) > 2.0 and absf(x - 38.5) > 2.0:
				kit.add(tile, Vector3(x, 0.035, z), line, Vector3.ZERO, Vector3(0.5, 1, 0.06))
	for x: float in [15.5, 38.5]:
		for i in 8:
			kit.add(tile, Vector3(x, 0.035, 13.5 + i * 2.0), line, Vector3.ZERO, Vector3(0.06, 1, 0.5))
	# Crosswalks: up to the plaza from the gate, and across the side roads.
	for i in 6:
		kit.add(tile, Vector3(25.1 + i * 0.76, 0.036, 32.5), Color.WHITE, Vector3.ZERO, Vector3(0.2, 1, 1.4))
		kit.add(tile, Vector3(25.1 + i * 0.76, 0.036, 9.5), Color.WHITE, Vector3.ZERO, Vector3(0.2, 1, 1.4))
	for x: float in [15.5, 38.5]:
		for i in 4:
			kit.add(tile, Vector3(x, 0.036, 17.4 + i * 0.62), Color.WHITE, Vector3.ZERO, Vector3(1.4, 1, 0.17))
	add_child(kit.node())


func _awning(kit: MeshKit, at: Vector3, width: float, color: Color) -> void:
	var stripes := maxi(3, roundi(width / 0.45))
	var each := width / stripes
	for i in stripes:
		kit.box(at + Vector3((i + 0.5) * each - width / 2.0, 0, 0), Vector3(each, 0.08, 1.0), color if i % 2 == 0 else Color("#fff7ea"), Vector3(0.4, 0, 0))


func _door(kit: MeshKit, at: Vector3, width := 0.9) -> void:
	kit.box(at + Vector3(0, 0.8, 0), Vector3(width + 0.16, 1.7, 0.08), Color("#f7efe2"))
	kit.box(at + Vector3(0, 0.76, 0.04), Vector3(width, 1.55, 0.08), DARK_WOOD)
	kit.ball(at + Vector3(width * 0.32, 0.75, 0.1), Vector3.ONE * 0.09, Color("#f0c14b"), 6)


## A gabled shop with a striped awning and a sign.
func _shop(id: String, roof: Color, walls: Color, awning: Color) -> MeshKit:
	var rect: Rect2i = BUILDINGS[id]["rect"]
	var c := _middle(rect)
	var width := rect.size.x - 0.5
	var depth := rect.size.y - 0.7
	var front := depth / 2.0 - 0.15
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 0.1, -0.15), Vector3(width + 0.3, 0.24, depth + 0.3), STONE)
	kit.box(c + Vector3(0, 1.3, -0.15), Vector3(width, 2.5, depth), walls)
	for i in 5:
		kit.box(c + Vector3(-width / 2.0 + width * i / 4.0, 1.3, front), Vector3(0.14, 2.5, 0.1), WOOD)
	kit.roof(c + Vector3(0, 2.5, -0.15), depth, 1.5, width + 0.6, roof, walls, PI / 2.0)
	_door(kit, c + Vector3(0, 0, front + 0.05))
	for side: float in [-1.0, 1.0]:
		_window(kit, c + Vector3(side * width * 0.3, 1.15, front + 0.05), Vector2(width * 0.2, 0.85))
	_awning(kit, c + Vector3(0, 2.0, front + 0.5), width * 0.92, awning)
	_sign(kit, c + Vector3(0, 2.95, front + 0.6), BUILDINGS[id]["name"])
	return kit


func _shops() -> void:
	var red := Color("#d63f31")
	var green := Color("#2f8f5b")
	var blue := Color("#3b7fc0")
	var market := _shop("market", ROOF, WALL, red)
	var c := _middle(BUILDINGS["market"]["rect"])
	market.roof(c + Vector3(0, 2.6, 0.1), 3.4, 1.9, 3.2, ROOF, WALL)
	var goods: Array[Color] = [Color("#ea2f22"), Color("#f28322"), Color("#ffd23c"), Color("#8fcf5a"), Color("#a05cc0"), Color("#ea4a2c")]
	var crate := 0
	for stall in STALLS:
		for i in 3:
			var at := Vector3(stall.position.x + i + 0.5, 0, stall.position.y + 0.45)
			market.box(at + Vector3(0, 0.3, 0), Vector3(0.88, 0.6, 0.75), WOOD)
			for k in 6:
				market.ball(at + Vector3(-0.26 + (k % 3) * 0.26, 0.66, -0.15 + (k / 3) * 0.3), Vector3.ONE * 0.27, goods[crate], 7)
			crate += 1
	add_child(market.node())
	add_child(_shop("store", SLATE, Color("#efe0c0"), green).node())
	add_child(_shop("cafe", BLUE_ROOF, Color("#e7c99a"), Color("#b5713c")).node())
	add_child(_shop("restaurant", ROOF, Color("#e9cfa2"), red).node())
	add_child(_shop("craft", SLATE, Color("#c99a63"), Color("#c9822e")).node())
	add_child(_shop("home", ROOF, Color("#ddb67c"), green).node())
	add_child(_shop("vehicle", BLUE_ROOF, Color("#eadfc9"), red).node())
	add_child(_shop("fishing", BLUE_ROOF, Color("#b98a5a"), blue).node())
	add_child(_shop("vet", SLATE, PLASTER, Color("#3d9c8c")).node())
	var tables := MeshKit.new()
	for tile in TABLES:
		var at := Vector3(tile.x + 0.5, 0, tile.y + 0.5)
		tables.tube(at + Vector3(0, 0.5, 0), 0.42, 0.42, 0.08, WOOD.lightened(0.1))
		tables.tube(at + Vector3(0, 0.95, 0), 0.04, 0.04, 1.9, DARK_WOOD)
		tables.tube(at + Vector3(0, 1.85, 0), 0.95, 0.05, 0.4, Color("#fff3da") if tile.x < 7 else Color("#d63f31"))
	add_child(tables.node())


func _public_buildings() -> void:
	var kit := MeshKit.new()
	# Hospital: flat roofs and a teal cross.
	var c := _middle(BUILDINGS["hospital"]["rect"])
	var teal := Color("#2f9e93")
	kit.box(c + Vector3(0, 1.4, -0.15), Vector3(7.5, 2.8, 3.3), PLASTER)
	kit.box(c + Vector3(0, 2.85, -0.15), Vector3(7.8, 0.2, 3.6), Color("#c8d0d4"))
	kit.box(c + Vector3(0, 3.6, -0.5), Vector3(3.6, 1.4, 2.4), PLASTER)
	kit.box(c + Vector3(0, 4.35, -0.5), Vector3(3.9, 0.18, 2.7), Color("#c8d0d4"))
	kit.box(c + Vector3(0, 3.75, 0.74), Vector3(0.9, 0.3, 0.08), teal)
	kit.box(c + Vector3(0, 3.75, 0.74), Vector3(0.3, 0.9, 0.08), teal)
	for x: float in [-3.0, -1.8, 1.8, 3.0]:
		_window(kit, c + Vector3(x, 1.3, 1.52), Vector2(0.75, 0.9))
	_door(kit, c + Vector3(0, 0, 1.53), 1.4)
	_sign(kit, c + Vector3(0, 2.75, 2.0), "Hospital")
	# Bank and post office: columns under a front gable.
	for id: String in ["bank", "post"]:
		c = _middle(BUILDINGS[id]["rect"])
		var roof := SLATE if id == "bank" else ROOF
		kit.box(c + Vector3(0, 0.12, 0), Vector3(5.6, 0.26, 3.8), STONE)
		kit.box(c + Vector3(0, 1.4, -0.4), Vector3(5.0, 2.6, 2.8), PLASTER)
		kit.roof(c + Vector3(0, 2.7, -0.1), 5.2, 1.5, 3.7, roof, PLASTER)
		for x: float in [-2.3, -1.2, 1.2, 2.3]:
			kit.tube(c + Vector3(x, 1.45, 1.5), 0.19, 0.16, 2.5, Color.WHITE)
		for x: float in [-1.75, 1.75]:
			_window(kit, c + Vector3(x, 1.3, 1.02))
		_door(kit, c + Vector3(0, 0, 1.04))
		_sign(kit, c + Vector3(0, 2.9, 2.0), BUILDINGS[id]["name"])
	# Town hall: long wing, columns, clock tower and flag.
	c = _middle(BUILDINGS["hall"]["rect"])
	kit.box(c + Vector3(0, 0.12, 0), Vector3(9.8, 0.26, 4.8), STONE)
	kit.box(c + Vector3(0, 1.5, -0.5), Vector3(9.2, 2.8, 3.4), PLASTER)
	kit.roof(c + Vector3(0, 2.9, -0.5), 3.6, 1.3, 9.8, SLATE, PLASTER, PI / 2.0)
	kit.roof(c + Vector3(0, 2.9, 0.4), 4.0, 1.4, 3.6, SLATE, PLASTER)
	for x: float in [-1.7, -0.9, 0.9, 1.7]:
		kit.tube(c + Vector3(x, 1.55, 1.9), 0.18, 0.15, 2.7, Color.WHITE)
	for x: float in [-3.9, -2.8, 2.8, 3.9]:
		_window(kit, c + Vector3(x, 1.5, 1.22), Vector2(0.65, 1.1))
	_door(kit, c + Vector3(0, 0, 1.25), 1.1)
	kit.box(c + Vector3(0, 4.7, -0.6), Vector3(1.7, 2.2, 1.7), PLASTER)
	kit.box(c + Vector3(0, 5.85, -0.6), Vector3(1.95, 0.16, 1.95), Color.WHITE)
	kit.tube(c + Vector3(0, 6.45, -0.6), 1.3, 0.02, 1.1, ROOF)
	kit.ball(c + Vector3(0, 5.0, 0.27), Vector3(1.0, 1.0, 0.1), DARK_WOOD, 16)
	kit.ball(c + Vector3(0, 5.0, 0.3), Vector3(0.84, 0.84, 0.1), Color.WHITE, 16)
	kit.box(c + Vector3(0, 5.13, 0.36), Vector3(0.05, 0.28, 0.03), Color("#222222"))
	kit.box(c + Vector3(0.1, 5.0, 0.36), Vector3(0.22, 0.05, 0.03), Color("#222222"))
	_sign(kit, c + Vector3(0, 3.0, 2.4), "Town Hall")
	add_child(kit.node())


func _plaza() -> void:
	var kit := MeshKit.new()
	var c := _middle(FOUNTAIN)
	var water := Color("#5cc3dd")
	for ring: Array in [[4.4, Color("#b9a88e")], [3.9, Color("#dccfb8")], [3.0, Color("#b9a88e")]]:
		kit.ball(c + Vector3(0, 0.03, 0), Vector3(ring[0] * 2.0, 0.02 + 0.012 * (5.0 - ring[0]), ring[0] * 2.0), ring[1], 32)
	kit.tube(c + Vector3(0, 0.25, 0), 1.95, 1.85, 0.5, STONE)
	kit.tube(c + Vector3(0, 0.5, 0), 1.65, 1.65, 0.04, water)
	kit.tube(c + Vector3(0, 0.9, 0), 0.32, 0.22, 1.0, STONE.lightened(0.1))
	kit.tube(c + Vector3(0, 1.35, 0), 0.4, 1.0, 0.25, STONE)
	kit.tube(c + Vector3(0, 1.47, 0), 0.88, 0.88, 0.04, water)
	kit.tube(c + Vector3(0, 1.8, 0), 0.18, 0.12, 0.7, STONE.lightened(0.1))
	kit.tube(c + Vector3(0, 2.15, 0), 0.2, 0.5, 0.16, STONE)
	kit.tube(c + Vector3(0, 2.23, 0), 0.42, 0.42, 0.03, water)
	for bed in BEDS:
		var middle := _middle(bed)
		kit.box(middle + Vector3(0, 0.14, 0), Vector3(bed.size.x - 0.1, 0.28, bed.size.y - 0.1), STONE)
		kit.box(middle + Vector3(0, 0.25, 0), Vector3(bed.size.x - 0.4, 0.14, bed.size.y - 0.4), Color("#5a3d28"))
	for bench in BENCHES:
		var middle := _middle(bench)
		var back := 0.3 if bench.position.x > 27 else -0.3
		kit.box(middle + Vector3(0, 0.42, 0), Vector3(0.6, 0.09, 1.8), WOOD.lightened(0.1))
		kit.box(middle + Vector3(back, 0.75, 0), Vector3(0.08, 0.45, 1.8), WOOD)
		for z: float in [-0.7, 0.7]:
			kit.box(middle + Vector3(0, 0.2, z), Vector3(0.5, 0.4, 0.1), Color("#3c3a3d"))
	add_child(kit.node())
	add_child(_spray(c + Vector3(0, 2.3, 0)))


func _spray(at: Vector3) -> CPUParticles3D:
	var drop := SphereMesh.new()
	drop.radius = 0.06
	drop.height = 0.12
	drop.radial_segments = 5
	drop.rings = 2
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#c9f1fb")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = material
	var spray := CPUParticles3D.new()
	spray.mesh = drop
	spray.amount = 70
	spray.lifetime = 1.0
	spray.preprocess = 1.0
	spray.direction = Vector3.UP
	spray.spread = 24.0
	spray.initial_velocity_min = 2.6
	spray.initial_velocity_max = 3.4
	spray.gravity = Vector3(0, -8.5, 0)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.position = at
	return spray


func _lake() -> void:
	var kit := MeshKit.new()
	var shore := Rect2(LAKE.position.x, LAKE.position.y, 22, LAKE.size.y)
	var c := Vector3(shore.get_center().x, 0, shore.get_center().y)
	kit.box(c + Vector3(0, 0.015, 0), Vector3(shore.size.x, 0.03, shore.size.y), Color("#2f86a8"))
	kit.box(c + Vector3(0.4, 0.025, 0), Vector3(shore.size.x - 1.6, 0.035, shore.size.y - 1.6), Color("#48acc6"))
	for i in 46:
		var along := i / 45.0
		var at := Vector3(lerpf(shore.position.x, shore.end.x, along * 2.0), 0, shore.position.y) if along < 0.5 else Vector3(lerpf(shore.position.x, shore.end.x, along * 2.0 - 1.0), 0, shore.end.y)
		var size := _random.randf_range(0.5, 1.0)
		kit.ball(at + Vector3(0, 0.1, 0), Vector3(size, size * 0.7, size), STONE.darkened(_random.randf_range(0, 0.22)), 7)
	for i in 10:
		var z := shore.position.y + 0.5 + i
		if not Rect2(DOCK).grow(0.4).has_point(Vector2(DOCK.position.x, z)):
			kit.ball(Vector3(shore.position.x + 0.1, 0.1, z), Vector3(0.8, 0.55, 0.9), STONE.darkened(0.1 * (i % 2)), 7)
	for i in 8:
		kit.ball(Vector3(_random.randf_range(50, 60), 0.05, _random.randf_range(21.5, 25)), Vector3(0.55, 0.05, 0.45), Color("#5cae45"), 8)
	var dock := Rect2(DOCK)
	for i in 12:
		kit.box(Vector3(dock.position.x + 0.21 + i * dock.size.x / 12.0, 0.03, dock.get_center().y), Vector3(0.38, 0.07, dock.size.y), WOOD.darkened(0.08 * (i % 2)))
	for z: float in [dock.position.y, dock.end.y]:
		_rail(kit, Vector2(dock.position.x + 1.0, z), Vector2(dock.end.x, z), 0.6)
	var boat := Vector3(54, 0, 27.2)
	kit.ball(boat + Vector3(0, 0.15, 0), Vector3(2.8, 0.75, 1.2), Color("#f4f1ea"), 14)
	kit.ball(boat + Vector3(0, 0.38, 0), Vector3(2.4, 0.4, 0.9), WOOD, 14)
	kit.box(boat + Vector3(0.2, 0.55, 0), Vector3(0.3, 0.08, 0.95), Color("#f4f1ea"))
	add_child(kit.node())


func _car(kit: MeshKit, rect: Rect2i, color: Color) -> void:
	var c := _middle(rect)
	kit.box(c + Vector3(0, 0.55, 0), Vector3(2.7, 0.5, 1.35), color)
	kit.box(c + Vector3(-0.1, 1.0, 0), Vector3(1.4, 0.5, 1.2), color.lightened(0.1))
	kit.box(c + Vector3(-0.1, 1.0, 0), Vector3(1.2, 0.36, 1.24), Color("#bfe3f0"))
	kit.box(c + Vector3(-0.1, 1.0, 0), Vector3(1.44, 0.34, 1.0), Color("#bfe3f0"))
	for z: float in [-0.45, 0.45]:
		kit.box(c + Vector3(1.36, 0.6, z), Vector3(0.05, 0.16, 0.26), Color("#fff2b8"))
		kit.box(c + Vector3(-1.36, 0.6, z), Vector3(0.05, 0.16, 0.26), Color("#c0291f"))
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.62, 0.62]:
			kit.ball(c + Vector3(x, 0.3, z), Vector3(0.58, 0.58, 0.22), Color("#26262a"), 12)
			kit.ball(c + Vector3(x, 0.3, z * 1.12), Vector3(0.28, 0.28, 0.14), Color("#c9ccd1"), 8)


func _details() -> void:
	var kit := MeshKit.new()
	for rect: Rect2i in CARS:
		_car(kit, rect, CARS[rect])
	for x: float in [6.5, 13.5, 20.5, 33.5, 40.5, 50.5]:
		for z: float in [7.7, 11.3, 30.7, 34.5]:
			_lamp(kit, Vector3(x, 0, z))
	for at: Vector3 in [Vector3(23.6, 0, 20.8), Vector3(30.4, 0, 20.8), Vector3(23.6, 0, 27.2), Vector3(30.4, 0, 27.2)]:
		_lamp(kit, at)
		kit.box(at + Vector3(0.36, 1.55, 0), Vector3(0.5, 0.8, 0.04), Color("#2f62ad"))
		kit.ball(at + Vector3(0.36, 1.6, 0.03), Vector3(0.24, 0.34, 0.03), Color("#f2d16b"), 6)
	var edge := Rect2(REGION)
	_rail(kit, edge.position, Vector2(edge.end.x, 0), 0.8)
	_rail(kit, Vector2(0, edge.end.y), Vector2(25.4, edge.end.y), 0.8)
	_rail(kit, Vector2(28.6, edge.end.y), edge.end, 0.8)
	for x: float in [0.0, edge.end.x]:
		_rail(kit, Vector2(x, 0), Vector2(x, 7.8), 0.8)
		_rail(kit, Vector2(x, 34.2), Vector2(x, edge.end.y), 0.8)
		if x == 0.0:
			_rail(kit, Vector2(x, 11.2), Vector2(x, 30.8), 0.8)
	_rail(kit, Vector2(edge.end.x, 11.2), Vector2(edge.end.x, 19.5), 0.8)
	_arch(kit, Vector3(27, 0, edge.end.y), "My Farm")
	add_child(kit.node())


func _plants() -> void:
	var greens: Array[Vector3] = []
	var pines: Array[Vector3] = []
	var blossoms: Array[Vector3] = []
	var bushes: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	for tile in TREES:
		greens.append(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	for tile in BLOSSOMS:
		blossoms.append(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	var edge := Rect2(REGION)
	for i in 1100:
		var at := Vector2(_random.randf_range(-20, 74), _random.randf_range(-20, 55))
		var on_way := absf(at.y - 9.5) < 3.2 or absf(at.y - 32.5) < 3.2 or (absf(at.x - 27.0) < 3.0 and at.y > 34.0)
		if edge.grow(1.4).has_point(at) or on_way or (at.x > 46.0 and at.y > 18.0 and at.y < 32.0):
			continue
		var spot := Vector3(at.x, 0, at.y)
		var free := true
		for other: Vector3 in greens + pines:
			if other.distance_squared_to(spot) < 5.0:
				free = false
				break
		if free:
			(pines if _random.randf() < 0.25 else greens).append(spot)
	for i in 36:
		bushes.append(Vector3(0.8 + i * 1.5, 0, 0.6))
	for x: float in [1.0, 6.5, 11.0, 18.5, 20.0, 33.8, 42.0, 51.5]:
		bushes.append(Vector3(x, 0, 5.2))
	for bed in BEDS:
		for x in bed.size.x:
			for y in bed.size.y:
				flowers.append(Vector3(bed.position.x + x + 0.5, 0.25, bed.position.y + y + 0.5))
	for i in 44:
		var at := Vector3(_random.randf_range(1, 53), 0, _random.randf_range(35.8, 43.8))
		if absf(at.x - 27.0) > 2.2:
			flowers.append(at)
	_scatter(_tree(Color("#69ab35")), greens, 0.9, 1.3, MeshKit.windy(0.26, 0.5))
	_scatter(_tree(Color("#f3a0c4")), blossoms, 1.1, 1.3, MeshKit.windy(0.3, 0.5))
	_scatter(_pine(), pines, 0.9, 1.4, MeshKit.windy(0.13, 0.5))
	_scatter(_bush(), bushes, 0.85, 1.2, MeshKit.windy(0.24, 0.05))
	_scatter(_flower_patch(), flowers, 1.0, 1.4, MeshKit.windy(0.3, 0.05))
