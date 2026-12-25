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
	"fashion": {"name": "Clothing Shop", "rect": Rect2i(6, 36, 7, 4)},
	"builder": {"name": "Construction", "rect": Rect2i(13, 36, 6, 4)},
	"bazaar": {"name": "Players' Market", "rect": Rect2i(41, 36, 8, 4)},
}
const ROADS: Array[Rect2i] = [
	Rect2i(-28, 8, 110, 3), Rect2i(-28, 31, 110, 3), Rect2i(14, 11, 3, 20), Rect2i(37, 11, 3, 20),
]
const PAVED: Array[Rect2i] = [
	Rect2i(0, 6, 54, 2), Rect2i(0, 11, 54, 2), Rect2i(0, 17, 14, 3), Rect2i(17, 13, 20, 18),
	Rect2i(13, 11, 1, 20), Rect2i(0, 27, 14, 4), Rect2i(40, 11, 1, 20), Rect2i(41, 17, 13, 2), Rect2i(41, 25, 6, 6),
	Rect2i(47, 30, 7, 1), Rect2i(0, 34, 54, 1), Rect2i(3, 35, 2, 7), Rect2i(5, 40, 15, 2),
	Rect2i(38, 35, 2, 7), Rect2i(40, 40, 11, 2),
]
## Where the models of the Clothing Shop stand.
const MODELS: Array[Vector2i] = [Vector2i(7, 40), Vector2i(11, 40)]
## The vet waits by the door of the clinic, next to a table with two small patients.
const VET := Vector2i(14, 6)
const VET_TABLE := Vector2i(16, 6)
## The postman stands by the door of the Post Office, next to his cart with parcels.
const POSTMAN := Vector2i(45, 6)
const CART := Vector2i(44, 6)
## The mayor waits in front of the Town Hall, next to the cups of this week.
const MAYOR := Vector2i(25, 6)
const PODIUM := Vector2i(29, 6)
## The teller waits by the door of the Bank, across from a big piggy bank.
const TELLER := Vector2i(39, 6)
const PIGGY := Vector2i(36, 6)
## The doctor waits by the door of the Hospital, and a scale stands on the other side.
const DOCTOR := Vector2i(8, 6)
const SCALE := Vector2i(3, 6)
## The mechanic stands by the door of the Vehicle Shop, next to a bicycle for sale.
const MECHANIC := Vector2i(8, 27)
const FOR_SALE := Vector2i(4, 27)
## The keeper of the General Store, by its door.
const KEEPER := Vector2i(33, 17)
## The craftsman, by the door of the Craft Shop.
const CRAFTSMAN := Vector2i(43, 17)
## The builder, by the door of the Construction Company, next to a barrow.
const BUILDER := Vector2i(18, 40)
const BARROW := Vector2i(13, 40)
## Who keeps an eye on the stalls of the Players' Market.
const BAZAAR_KEEPER := Vector2i(49, 40)
## Puppies and kittens wait here for a home, next to who looks after them.
const PET_PEN := Rect2i(30, 39, 4, 3)
const PET_KEEPER := Vector2i(29, 39)
const PET_PERCHES: Array[Vector3] = [Vector3(31.55, 1.03, 39.34), Vector3(32.2, 1.03, 39.34), Vector3(33.05, 1.05, 39.75)]
## Where last week's best animals of the Animal Show stand, next to its host.
const STAGE := Rect2i(20, 36, 5, 2)
const HOST := Vector2i(25, 37)
## The middle of the steps for the first, second and third place.
const STEPS: Array[Vector3] = [Vector3(22.5, 0.62, 36.95), Vector3(20.95, 0.44, 37.0), Vector3(24.05, 0.3, 37.0)]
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
	Vector2i(17, 28), Vector2i(36, 28), Vector2i(41, 29), Vector2i(1, 38), Vector2i(1, 43),
	Vector2i(33, 38), Vector2i(36, 38), Vector2i(51, 39), Vector2i(52, 42), Vector2i(52, 36),
]
const BLOSSOMS: Array[Vector2i] = [Vector2i(20, 3), Vector2i(33, 3), Vector2i(0, 4), Vector2i(35, 41)]
const PLASTER := Color("#f4eee2", MeshKit.PLASTERED)
const BLUE_ROOF := Color("#4a6d9c")


## Everything that blocks walking, besides trees.
static func solid() -> Array:
	var rects: Array = [FOUNTAIN, PET_PEN, STAGE] + BEDS + BENCHES + STALLS + CARS.keys()
	for id: String in BUILDINGS:
		rects.append(BUILDINGS[id]["rect"])
	for tile in TABLES + MODELS + [VET, VET_TABLE, POSTMAN, CART, MAYOR, PODIUM, TELLER, PIGGY, DOCTOR, SCALE, MECHANIC, FOR_SALE, KEEPER, CRAFTSMAN, PET_KEEPER, BAZAAR_KEEPER, BUILDER, BARROW, HOST]:
		rects.append(Rect2i(tile, Vector2i.ONE))
	# The dock leads over the water, so the lake is cut around it.
	rects.append(Rect2i(LAKE.position, Vector2i(LAKE.size.x, DOCK.position.y - LAKE.position.y)))
	rects.append(Rect2i(LAKE.position.x, DOCK.end.y, LAKE.size.x, LAKE.end.y - DOCK.end.y))
	rects.append(Rect2i(DOCK.end.x, DOCK.position.y, LAKE.end.x - DOCK.end.x, DOCK.size.y))
	return rects


## A pink piggy bank that looks to the right, about as wide as `size`.
static func piggy(kit: MeshKit, at: Vector3, size: float) -> void:
	var pink := Color("#f29bb0")
	var s := size
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.13, 0.13]:
			kit.tube(at + Vector3(x, 0.08, z) * s, 0.065 * s, 0.085 * s, 0.17 * s, pink.darkened(0.08), Vector3.ZERO, 14)
	kit.ball(at + Vector3(0, 0.37, 0) * s, Vector3(0.8, 0.58, 0.56) * s, pink, 26)
	kit.ball(at + Vector3(0.3, 0.45, 0.04) * s, Vector3(0.42, 0.42, 0.42) * s, pink.lightened(0.06), 22)
	kit.tube(at + Vector3(0.49, 0.41, 0.1) * s, 0.11 * s, 0.1 * s, 0.12 * s, pink.darkened(0.08), Vector3(PI / 2.0, 0.9, 0), 18)
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(0.535 - side * 0.025, 0.42, 0.14 + side * 0.035) * s, Vector3(0.03, 0.05, 0.03) * s, Color("#9c4a60"), 8)
		kit.prism(at + Vector3(0.27, 0.66, side * 0.13) * s, Vector3(0.14, 0.17, 0.05) * s, pink.darkened(0.12), Vector3(0.0, 0.5, -0.2))
	for eye: Array in [[0.33, 0.235], [0.47, 0.1]]:
		kit.ball(at + Vector3(eye[0], 0.52, eye[1]) * s, Vector3(0.055, 0.075, 0.045) * s, Color("#2b1d17"), 12)
		kit.ball(at + Vector3(eye[0] + 0.012, 0.54, eye[1] + 0.02) * s, Vector3(0.018, 0.024, 0.014) * s, Color.WHITE, 8)
	kit.ball(at + Vector3(0.25, 0.42, 0.25) * s, Vector3(0.09, 0.06, 0.04) * s, Color("#ee6f8f"), 12)
	# A flower painted on the side, a curly tail, and a coin on its way in.
	for i in 5:
		kit.ball(at + Vector3(-0.13 + cos(i * TAU / 5.0) * 0.07, 0.38 + sin(i * TAU / 5.0) * 0.07, 0.268) * s, Vector3(0.085, 0.085, 0.03) * s, Color("#fff3f5"), 12)
	kit.ball(at + Vector3(-0.13, 0.38, 0.28) * s, Vector3(0.06, 0.06, 0.03) * s, Color("#ffd65c"), 12)
	kit.ring(at + Vector3(-0.43, 0.43, 0) * s, 0.05 * s, 0.018 * s, pink.darkened(0.1), Vector3(PI / 2.0, 0, 0), 14)
	kit.box(at + Vector3(-0.06, 0.655, 0) * s, Vector3(0.24, 0.02, 0.06) * s, Color("#7a3a4c"))
	kit.tube(at + Vector3(-0.06, 0.74, 0) * s, 0.14 * s, 0.14 * s, 0.035 * s, Color("#d9a92e"), Vector3(PI / 2.0, 0, 0), 22)
	kit.tube(at + Vector3(-0.06, 0.74, 0) * s, 0.11 * s, 0.11 * s, 0.046 * s, Color("#ffd65c"), Vector3(PI / 2.0, 0, 0), 22)


func build() -> void:
	_random.seed = 23
	_streets()
	_public_buildings()
	_shops()
	_plaza()
	_lake()
	_details()
	_pet_corner()
	_show_stage()
	_old_town()
	_plants()
	_light_pools()
	for id: String in BUILDINGS:
		_feet.append(Rect2(BUILDINGS[id]["rect"]).grow(-0.2))
	for rect: Rect2i in CARS.keys() + BEDS + BENCHES + STALLS:
		_feet.append(Rect2(rect).grow(-0.1))
	_feet.append(Rect2(FOUNTAIN))
	_feet.append(Rect2(STAGE))
	_contact(0.045)


func _streets() -> void:
	var path: Array[PackedVector2Array] = [[Vector2(27, 34.5), Vector2(27, 60)]]
	_ground(Rect2(-28, -26, 110, 84), 0.75, path)
	var kit := MeshKit.new()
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
	for at: Vector2i in road:
		kit.tile(Vector3(at.x + 0.5, 0.02, at.y + 0.5), Vector2(0.5, 0.5), Color("#a3988a", MeshKit.STONY))
	# Paving stones with darker joints, and a curb wherever they meet the road.
	for at: Vector2i in paved:
		var middle := Vector3(at.x + 0.5, 0.026, at.y + 0.5)
		kit.tile(middle, Vector2(0.5, 0.5), Color("#a99b86"))
		var tint := Color("#d6cab6", MeshKit.SCUFFED) if (at.x + at.y) % 2 else Color("#cabda7", MeshKit.SCUFFED)
		if (at.x * 7 + at.y * 3) % 4 == 0:
			for x: float in [-0.25, 0.25]:
				kit.tile(middle + Vector3(x, 0.006, 0), Vector2(0.23, 0.48), tint.darkened(0.03))
		else:
			kit.tile(middle + Vector3(0, 0.006, 0), Vector2(0.48, 0.48), tint)
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if road.has(at + step):
				kit.box(middle + Vector3(step.x * 0.46, 0.02, step.y * 0.46), Vector3(0.14 if step.x else 0.98, 0.1, 0.14 if step.y else 0.98), Color("#e6ddcc"))
	for spot: Vector2 in [Vector2(20.5, 8.9), Vector2(30.5, 32.0), Vector2(15.2, 24.5), Vector2(38.8, 27.5), Vector2(8.5, 9.9), Vector2(45.5, 32.8)]:
		kit.tube(Vector3(spot.x, 0.024, spot.y), 0.42, 0.42, 0.02, Color("#4c4f56"), Vector3.ZERO, 18)
		kit.ring(Vector3(spot.x, 0.03, spot.y), 0.3, 0.03, Color("#7d818a"), Vector3.ZERO, 16)
	# Crosswalks: up to the plaza from the gate, and across the side roads.
	for i in 6:
		kit.tile(Vector3(25.1 + i * 0.76, 0.036, 32.5), Vector2(0.2, 1.4), Color.WHITE)
		kit.tile(Vector3(25.1 + i * 0.76, 0.036, 9.5), Vector2(0.2, 1.4), Color.WHITE)
	for x: float in [15.5, 38.5]:
		for i in 4:
			kit.tile(Vector3(x, 0.036, 17.4 + i * 0.62), Vector2(1.4, 0.17), Color.WHITE)
	add_child(kit.node())


## In front of the Construction Company: a barrow with sand, and a small crane that lifts beams over the roof.
func _building_site() -> void:
	var kit := MeshKit.new()
	var yellow := Color("#f2b632")
	var at := Vector3(BARROW.x + 0.5, 0, BARROW.y + 0.5)
	kit.ring(at + Vector3(-0.34, 0.17, 0), 0.14, 0.05, Color("#2b2b30"), Vector3(PI / 2.0, 0, 0), 16)
	kit.prism(at + Vector3(0.05, 0.36, 0), Vector3(0.78, 0.36, 0.54), Color("#c4402c"), Vector3(0, 0, PI))
	kit.ball(at + Vector3(0.05, 0.53, 0), Vector3(0.62, 0.3, 0.44), Color("#e2c07c"), 12)
	for side: float in [-1.0, 1.0]:
		kit.pipe(at + Vector3(-0.34, 0.17, side * 0.1), at + Vector3(0.68, 0.44, side * 0.24), 0.025, WOOD.lightened(0.2))
		kit.pipe(at + Vector3(0.28, 0.32, side * 0.2), at + Vector3(0.34, 0.0, side * 0.22), 0.025, IRON)
	# The crane behind the shop.
	var foot := Vector3(BUILDINGS["builder"]["rect"].end.x - 0.9, 0, BUILDINGS["builder"]["rect"].position.y + 0.5)
	kit.box(foot + Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9), STONE)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			kit.box(foot + Vector3(x, 2.9, z), Vector3(0.07, 5.4, 0.07), yellow)
	for i in 9:
		for side: float in [-1.0, 1.0]:
			kit.box(foot + Vector3(0, 0.6 + i * 0.6, 0.2 * side), Vector3(0.62, 0.045, 0.045), yellow.darkened(0.1), Vector3(0, 0, 0.9 if i % 2 else -0.9))
	kit.box(foot + Vector3(-0.1, 5.45, 0.32), Vector3(0.6, 0.6, 0.5), Color("#c4402c"))
	kit.box(foot + Vector3(-0.1, 5.5, 0.58), Vector3(0.44, 0.34, 0.03), Color("#9fd3e6"))
	for y: float in [5.75, 6.1]:
		kit.box(foot + Vector3(-1.1, y, 0), Vector3(4.4, 0.07, 0.07), yellow)
	for i in 11:
		kit.box(foot + Vector3(-3.1 + i * 0.4, 5.92, 0), Vector3(0.5, 0.04, 0.05), yellow.darkened(0.1), Vector3(0, 0, 0.75 if i % 2 else -0.75))
	kit.box(foot + Vector3(0.95, 5.8, 0), Vector3(0.5, 0.55, 0.5), STONE.darkened(0.15))
	kit.pipe(foot + Vector3(-2.6, 5.75, 0), foot + Vector3(-2.6, 5.05, 0), 0.02, IRON)
	for i in 3:
		kit.box(foot + Vector3(-2.6, 4.95 - i * 0.02, -0.14 + i * 0.14), Vector3(1.3, 0.11, 0.12), WOOD.lightened(0.12 * i))
	add_child(kit.node())


func _awning(kit: MeshKit, at: Vector3, width: float, color: Color) -> void:
	var stripes := maxi(3, roundi(width / 0.45))
	var each := width / stripes
	for i in stripes:
		var cloth := Color(color if i % 2 == 0 else Color("#fff7ea"), MeshKit.FUR)
		var x := (i + 0.5) * each - width / 2.0
		kit.box(at + Vector3(x, 0, 0), Vector3(each, 0.08, 1.0), cloth, Vector3(0.4, 0, 0))
		kit.ball(at + Vector3(x, -0.21, 0.46), Vector3(each * 0.98, 0.32, 0.07), cloth, 10)


func _door(kit: MeshKit, at: Vector3, width := 0.9, color := DARK_WOOD) -> void:
	color.a = MeshKit.WOODEN
	kit.box(at + Vector3(0, 0.82, 0), Vector3(width + 0.2, 1.76, 0.1), TRIM)
	kit.box(at + Vector3(0, 0.76, 0.04), Vector3(width, 1.55, 0.08), color)
	kit.box(at + Vector3(0, 1.12, 0.07), Vector3(width * 0.68, 0.6, 0.06), MeshKit.glowing(Color("#ffd98a")))
	kit.box(at + Vector3(0, 1.12, 0.09), Vector3(0.04, 0.6, 0.06), color)
	kit.box(at + Vector3(0, 0.38, 0.08), Vector3(width * 0.68, 0.5, 0.04), color.lightened(0.12))
	kit.ball(at + Vector3(width * 0.4, 0.72, 0.1), Vector3.ONE * 0.09, Color("#f0c14b"), 8)
	kit.box(at + Vector3(0, 0.03, 0.3), Vector3(width + 0.3, 0.12, 0.5), STONE.lightened(0.12))
	kit.box(at + Vector3(0, 0.1, 0.32), Vector3(width * 0.8, 0.02, 0.3), Color("#a5613a"))


## A gabled shop with a striped awning, a sign, and things by the door that show what it does.
func _shop(id: String, roof: Color, walls: Color, awning: Color) -> MeshKit:
	walls.a = MeshKit.PLASTERED
	var rect: Rect2i = BUILDINGS[id]["rect"]
	var c := _middle(rect)
	var width := rect.size.x - 0.5
	var depth := rect.size.y - 0.7
	var front := depth / 2.0 - 0.15
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 0.1, -0.15), Vector3(width + 0.3, 0.24, depth + 0.3), STONE)
	kit.box(c + Vector3(0, 1.3, -0.15), Vector3(width, 2.5, depth), walls)
	# Boards along the foot of the wall, and a timber frame.
	var boards := roundi(width / 0.3)
	for i in boards:
		kit.box(c + Vector3(-width / 2.0 + (i + 0.5) * width / boards, 0.42, front), Vector3(width / boards - 0.03, 0.5, 0.06), Color(walls.darkened(0.2 + 0.05 * (i % 2)), MeshKit.WOODEN))
	for i in 5:
		kit.box(c + Vector3(-width / 2.0 + width * i / 4.0, 1.3, front), Vector3(0.15, 2.5, 0.12), WOOD)
	for y: float in [0.7, 2.45]:
		kit.box(c + Vector3(0, y, front), Vector3(width + 0.1, 0.1, 0.12), WOOD)
	for side: float in [-1.0, 1.0]:
		for z: float in [-depth / 2.0, 0.0, depth / 2.0 - 0.3]:
			kit.box(c + Vector3(side * width / 2.0, 1.3, z), Vector3(0.1, 2.5, 0.14), WOOD)
	kit.roof(c + Vector3(0, 2.5, -0.15), depth, 1.5, width + 0.6, roof, walls, PI / 2.0)
	var stack := c + Vector3(width * 0.32, 3.75, -0.95)
	for i in 5:
		kit.box(stack + Vector3(0, i * 0.18 - 0.2, 0), Vector3(0.5, 0.17, 0.5), Color("#a8604a").darkened(0.1 * (i % 2)))
	kit.box(stack + Vector3(0, 0.74, 0), Vector3(0.64, 0.12, 0.64), STONE.lightened(0.1))
	_door(kit, c + Vector3(0, 0, front + 0.05), 0.9, awning.darkened(0.35))
	for side: float in [-1.0, 1.0]:
		_window(kit, c + Vector3(side * width * 0.3, 1.25, front + 0.05), Vector2(width * 0.2, 0.75), Color.TRANSPARENT, true)
		_lantern(kit, c + Vector3(side * 0.72, 1.5, front + 0.16))
	_awning(kit, c + Vector3(0, 2.05, front + 0.5), width * 0.92, awning)
	_sign(kit, c + Vector3(0, 2.95, front + 0.6), BUILDINGS[id]["name"])
	_goods(kit, id, c + Vector3(-width / 2.0 + 0.32, 0, front + 0.42), c + Vector3(width / 2.0 - 0.32, 0, front + 0.42))
	return kit


## What stands at the two front corners of a shop.
func _goods(kit: MeshKit, id: String, left: Vector3, right: Vector3) -> void:
	match id:
		"fishing":
			_barrel(kit, left, Color("#4a7a9c"))
			for i in 3:
				var tail := left + Vector3(-0.1 + i * 0.1, 0.72, 0.02 * i)
				kit.ball(tail, Vector3(0.1, 0.32, 0.14), Color("#9fc3d6").darkened(0.08 * i), 7)
				kit.prism(tail + Vector3(0, 0.2, 0), Vector3(0.16, 0.12, 0.04), Color("#7ea9c0"), Vector3(0, 0, PI))
			for i in 3:
				kit.box(right + Vector3(-0.1 + i * 0.1, 0.8, 0), Vector3(0.03, 1.6, 0.03), Color("#c79a5c"), Vector3(-0.15, 0, 0.06 * (i - 1)))
			kit.ring(right + Vector3(-0.35, 0.3, 0.1), 0.2, 0.06, Color("#e2574c"), Vector3(1.2, 0, 0), 16)
		"vehicle":
			for i in 3:
				kit.ring(left + Vector3(0, 0.1 + i * 0.18, 0), 0.22, 0.09, Color("#2b2b30"), Vector3.ZERO, 16)
			kit.box(right + Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.36), Color("#d63f31"))
			for i in 3:
				kit.box(right + Vector3(0, 0.14 + i * 0.17, 0.19), Vector3(0.42, 0.13, 0.03), Color("#f07a6a"))
				kit.box(right + Vector3(0, 0.14 + i * 0.17, 0.21), Vector3(0.16, 0.03, 0.03), Color("#d5d9dd"))
		"fashion":
			# A rail with clothes on hangers, and shoes on a little stand.
			for side: float in [-0.3, 0.3]:
				kit.box(left + Vector3(side, 0.62, 0), Vector3(0.04, 1.24, 0.04), Color("#d9b36c"))
				kit.box(left + Vector3(side, 0.03, 0), Vector3(0.05, 0.05, 0.36), Color("#d9b36c"))
			kit.box(left + Vector3(0, 1.24, 0), Vector3(0.68, 0.04, 0.04), Color("#d9b36c"))
			for i in 5:
				var hung := left + Vector3(-0.22 + i * 0.11, 0.86, 0)
				var dye: Color = [Color("#e2574c"), Color("#f0b63a"), Color("#3f8fd2"), Color("#e88ab0"), Color("#8a63c8")][i]
				kit.box(hung + Vector3(0, 0.12, 0), Vector3(0.06, 0.38, 0.34), dye)
				kit.box(hung + Vector3(0, -0.16, 0), Vector3(0.07, 0.24, 0.42), dye.darkened(0.08))
				kit.box(hung + Vector3(0, 0.35, 0), Vector3(0.015, 0.1, 0.015), IRON)
			for step in 2:
				kit.box(right + Vector3(0, 0.14 + step * 0.26, 0.1 - step * 0.2), Vector3(0.66, 0.28 + step * 0.0, 0.24), WOOD.lightened(0.1))
				for i in 2:
					for foot: float in [-0.05, 0.05]:
						var shoe := right + Vector3(-0.16 + i * 0.32 + foot, 0.32 + step * 0.26, 0.1 - step * 0.2)
						kit.ball(shoe + Vector3(0, 0, 0.03), Vector3(0.085, 0.07, 0.17), [Color("#c4402c"), Color("#3f8fd2"), Color("#f3ead8"), Color("#2e2a2a")][step * 2 + i], 8)
						kit.ball(shoe + Vector3(0, 0.035, -0.03), Vector3(0.075, 0.08, 0.08), [Color("#c4402c"), Color("#3f8fd2"), Color("#f3ead8"), Color("#2e2a2a")][step * 2 + i], 7)
		"vet":
			# A round sign with a paw, a big teal cross on the roof, and a carrier for small animals.
			var teal := Color("#2f9e93")
			var post := left + Vector3(0.1, 0, 0.75)
			kit.tube(post + Vector3(0, 0.05, 0), 0.24, 0.2, 0.1, STONE, Vector3.ZERO, 14)
			kit.tube(post + Vector3(0, 0.75, 0), 0.045, 0.045, 1.4, teal.darkened(0.25))
			_paw(kit, post + Vector3(0, 1.5, 0.02), 0.42, teal)
			var roof := (left + right) / 2.0 + Vector3(-1.55, 3.55, -0.95)
			kit.tube(roof, 0.62, 0.62, 0.1, Color.WHITE, Vector3(1.0, 0, 0), 28)
			kit.ring(roof, 0.62, 0.05, teal, Vector3(1.0, 0, 0), 28)
			for size: Vector3 in [Vector3(0.84, 0.13, 0.28), Vector3(0.28, 0.13, 0.84)]:
				kit.box(roof + Vector3(0, 0.03, 0.02), size, teal, Vector3(1.0, 0, 0))
			kit.box(right + Vector3(0.05, 0.26, 0), Vector3(0.62, 0.44, 0.46), Color("#e9e4da"))
			kit.box(right + Vector3(0.05, 0.27, 0.235), Vector3(0.48, 0.32, 0.02), Color("#3a3532"))
			for i in 5:
				kit.box(right + Vector3(-0.13 + i * 0.09, 0.27, 0.25), Vector3(0.022, 0.32, 0.02), Color("#aab3b8"))
			kit.box(right + Vector3(0.05, 0.5, 0), Vector3(0.66, 0.07, 0.5), teal)
			kit.box(right + Vector3(0.05, 0.6, 0), Vector3(0.26, 0.04, 0.06), teal.darkened(0.2))
			for x: float in [-0.08, 0.18]:
				kit.box(right + Vector3(x, 0.56, 0), Vector3(0.04, 0.08, 0.06), teal.darkened(0.2))
		"craft":
			kit.tube(left + Vector3(0, 0.2, 0), 0.24, 0.22, 0.4, DARK_WOOD)
			kit.box(left + Vector3(0, 0.5, 0), Vector3(0.5, 0.14, 0.2), IRON.lightened(0.1))
			kit.box(left + Vector3(0, 0.42, 0), Vector3(0.2, 0.1, 0.16), IRON)
			kit.box(left + Vector3(0.05, 0.64, 0.02), Vector3(0.3, 0.04, 0.04), WOOD, Vector3(0, 0.5, 0.2))
			for i in 3:
				var pot := right + Vector3(-0.2 + 0.2 * i, 0.16, 0.12 * (i % 2))
				kit.ball(pot, Vector3(0.28, 0.3, 0.28), [Color("#b8603a"), Color("#3b8fb5"), Color("#e0b647")][i], 9)
				kit.ring(pot + Vector3(0, 0.15, 0), 0.08, 0.025, Color("#8a4a38"), Vector3.ZERO, 10)
		"home":
			for i in 6:
				kit.box(left + Vector3(0, 0.07 + (i / 2) * 0.12, -0.1 + 0.2 * (i % 2)), Vector3(0.62, 0.1, 0.18), Color("#d9ab6b", MeshKit.WOODEN).darkened(0.06 * (i % 3)))
			for i in 3:
				var can := right + Vector3(-0.24 + i * 0.24, 0.12, 0.1 * (i % 2))
				kit.tube(can, 0.1, 0.1, 0.22, Color("#c9ccd1"))
				kit.tube(can + Vector3(0, 0.115, 0), 0.085, 0.085, 0.02, [Color("#e2574c"), Color("#3f8fd2"), Color("#ffc84a")][i])
		"builder":
			# Bricks in a neat pile, and planks with a cone.
			for row in 4:
				for i in 3:
					kit.box(left + Vector3(-0.2 + i * 0.21 + 0.05 * (row % 2), 0.07 + row * 0.13, 0), Vector3(0.19, 0.115, 0.36), Color("#b5573c", MeshKit.STONY).darkened(0.07 * ((i + row) % 3)))
			for i in 4:
				kit.box(right + Vector3(0, 0.05 + (i / 2) * 0.1, -0.12 + 0.2 * (i % 2)), Vector3(0.7, 0.08, 0.17), Color("#d9ab6b", MeshKit.WOODEN).darkened(0.06 * i))
			var cone := right + Vector3(0.05, 0.2, 0.02)
			kit.box(cone + Vector3(0, 0.02, 0), Vector3(0.3, 0.04, 0.3), Color("#e8642c"))
			kit.tube(cone + Vector3(0, 0.22, 0), 0.12, 0.02, 0.38, Color("#e8642c"), Vector3.ZERO, 14)
			kit.tube(cone + Vector3(0, 0.2, 0), 0.1, 0.07, 0.09, Color.WHITE, Vector3.ZERO, 14)
		"store":
			_barrel(kit, left)
			for i in 6:
				kit.ball(left + Vector3(cos(i * 1.05) * 0.11, 0.66, sin(i * 1.05) * 0.11), Vector3.ONE * 0.15, Color("#8fcf5a"), 7)
			for i in 3:
				kit.ball(right + Vector3(-0.2 + 0.36 * (i % 2), 0.2 + 0.28 * (i / 2), 0), Vector3(0.42, 0.42, 0.34), Color("#d9bd8b").darkened(0.06 * i), 9)
		"cafe":
			kit.box(left + Vector3(0, 0.4, 0.1), Vector3(0.44, 0.7, 0.06), WOOD, Vector3(-0.2, 0, 0))
			kit.box(left + Vector3(0, 0.42, 0.14), Vector3(0.34, 0.54, 0.05), Color("#33241a"), Vector3(-0.2, 0, 0))
			kit.box(left + Vector3(-0.02, 0.4, 0.18), Vector3(0.15, 0.12, 0.03), Color("#fff7ea"), Vector3(-0.2, 0, 0))
			kit.ring(left + Vector3(0.08, 0.4, 0.18), 0.04, 0.012, Color("#fff7ea"), Vector3(PI / 2.0 - 0.2, 0, 0), 8)
			_planter(kit, right, 0.95)
		_:
			_planter(kit, left, 0.95)
			_planter(kit, right, 0.95)


## A box in brown paper, tied with a ribbon.
func _parcel(kit: MeshKit, at: Vector3, size: Vector3, paper: Color, ribbon: Color, turn := 0.0) -> void:
	kit.box(at + Vector3(0, size.y / 2.0, 0), size, paper, Vector3(0, turn, 0))
	kit.box(at + Vector3(0, size.y / 2.0, 0), Vector3(size.x * 0.16, size.y + 0.015, size.z + 0.015), ribbon, Vector3(0, turn, 0))
	kit.box(at + Vector3(0, size.y / 2.0, 0), Vector3(size.x + 0.015, size.y + 0.015, size.z * 0.16), ribbon, Vector3(0, turn, 0))
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(side * 0.06, size.y + 0.04, 0), Vector3(0.13, 0.08, 0.07), ribbon.lightened(0.1), 8, Vector3(0, 0, side * 0.5))


func _parcels(kit: MeshKit, at: Vector3) -> void:
	_parcel(kit, at + Vector3(-0.18, 0, 0), Vector3(0.5, 0.36, 0.42), Color("#c89a62"), Color("#e2574c"))
	_parcel(kit, at + Vector3(0.32, 0, 0.06), Vector3(0.36, 0.28, 0.34), Color("#e9dcc0"), Color("#3f8fd2"), 0.3)
	_parcel(kit, at + Vector3(-0.14, 0.36, 0), Vector3(0.34, 0.24, 0.3), Color("#8fc3d6"), Color("#fffaf0"), -0.25)


## A red hand cart on two wheels, full of parcels and letters.
func _mail_cart(kit: MeshKit, at: Vector3) -> void:
	var red := Color("#c4402c")
	kit.box(at + Vector3(0, 0.34, 0), Vector3(0.8, 0.06, 0.56), red.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(0, 0.46, side * 0.27), Vector3(0.8, 0.22, 0.04), red)
		kit.box(at + Vector3(side * 0.39, 0.46, 0), Vector3(0.04, 0.22, 0.56), red)
		var hub := at + Vector3(0.05, 0.2, side * 0.33)
		kit.ring(hub, 0.18, 0.035, Color("#2b2b30"), Vector3(PI / 2.0, 0, 0), 20)
		kit.tube(hub, 0.045, 0.045, 0.06, Color("#d9b36c"), Vector3(PI / 2.0, 0, 0), 10)
		for i in 4:
			kit.box(hub, Vector3(0.025, 0.34, 0.02), Color("#d9b36c"), Vector3(0, 0, PI * i / 4.0))
		kit.box(at + Vector3(-0.5, 0.5, side * 0.2), Vector3(0.36, 0.04, 0.04), WOOD, Vector3(0, 0, -0.5))
	kit.box(at + Vector3(-0.64, 0.58, 0), Vector3(0.05, 0.05, 0.46), WOOD.lightened(0.1))
	# An envelope on the side that faces the camera.
	kit.box(at + Vector3(0.05, 0.46, 0.295), Vector3(0.24, 0.15, 0.012), Color("#fffaf0"))
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(0.05 + side * 0.055, 0.49, 0.304), Vector3(0.13, 0.015, 0.01), red, Vector3(0, 0, side * 0.6))
	_parcel(kit, at + Vector3(-0.2, 0.38, -0.02), Vector3(0.32, 0.36, 0.36), Color("#c89a62"), Color("#2f8f5b"), 0.15)
	_parcel(kit, at + Vector3(0.2, 0.38, -0.08), Vector3(0.3, 0.28, 0.28), Color("#f0c86a"), Color("#8a63c8"), -0.2)
	for i in 4:
		kit.box(at + Vector3(0.1 + i * 0.07, 0.6, 0.17), Vector3(0.04, 0.24, 0.2), Color("#fffaf0").darkened(0.06 * (i % 2)), Vector3(0.1, 0, 0.12 * (i - 1)))


## A white board with a paw print, facing the camera.
func _paw(kit: MeshKit, at: Vector3, size: float, rim: Color) -> void:
	var flat := Vector3(PI / 2.0 - 0.35, 0, 0)
	var lean := Basis(Vector3.RIGHT, -0.35)
	kit.tube(at, size, size, 0.07, Color("#fffaf0"), flat, 28)
	kit.ring(at, size, 0.045, rim, flat, 28)
	var brown := Color("#7a4d32")
	kit.ball(at + lean * Vector3(0, -0.24, 0.1) * size, Vector3(0.78, 0.62, 0.2) * size, brown, 14)
	for toe: Array in [[-0.5, 0.08, 0.35], [-0.19, 0.38, 0.12], [0.19, 0.38, -0.12], [0.5, 0.08, -0.35]]:
		kit.ball(at + lean * Vector3(toe[0], toe[1], 0.1) * size, Vector3(0.27, 0.36, 0.18) * size, brown, 10, Vector3(-0.35, 0, toe[2]))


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
			market.box(at + Vector3(0, 0.28, 0), Vector3(0.86, 0.52, 0.72), WOOD.darkened(0.15))
			for y: float in [0.12, 0.3, 0.48]:
				market.box(at + Vector3(0, y, 0.37), Vector3(0.9, 0.14, 0.05), WOOD.lightened(0.16))
			for k in 9:
				var spot := at + Vector3(-0.27 + (k % 3) * 0.27, 0.6 + 0.05 * (k % 2), -0.22 + (k / 3) * 0.22)
				market.ball(spot, Vector3.ONE * 0.25, goods[crate], 8)
				market.leaf(spot + Vector3(0, 0.1, 0), Vector3(0.09, 0.03, 0.04), 0.07, Color("#3f8a2f"))
			market.box(at + Vector3(0, 0.46, 0.41), Vector3(0.3, 0.18, 0.03), Color("#fff7ea"))
			crate += 1
	add_child(market.node())
	add_child(_shop("store", SLATE, Color("#efe0c0"), green).node())
	add_child(_shop("cafe", BLUE_ROOF, Color("#e7c99a"), Color("#b5713c")).node())
	add_child(_shop("restaurant", ROOF, Color("#e9cfa2"), red).node())
	add_child(_shop("craft", SLATE, Color("#c99a63"), Color("#c9822e")).node())
	add_child(_shop("home", ROOF, Color("#ddb67c"), green).node())
	add_child(_shop("builder", ROOF, Color("#e8d3a8"), Color("#f0a92e")).node())
	_building_site()
	add_child(_shop("vehicle", BLUE_ROOF, Color("#eadfc9"), red).node())
	var bicycle := VehicleModels.build("bicycle", Color("#2f6fc0"))
	bicycle.position = Vector3(FOR_SALE.x + 0.5, 0, FOR_SALE.y + 0.5)
	bicycle.rotation.y = 1.15
	add_child(bicycle)
	add_child(_shop("fishing", BLUE_ROOF, Color("#b98a5a"), blue).node())
	var fashion := _shop("fashion", SLATE, Color("#f2d8d0"), Color("#d9577f"))
	for tile in MODELS:
		fashion.tube(Vector3(tile.x + 0.5, 0.07, tile.y + 0.5), 0.5, 0.44, 0.14, Color("#fff3da"), Vector3.ZERO, 20)
		fashion.ring(Vector3(tile.x + 0.5, 0.13, tile.y + 0.5), 0.44, 0.025, Color("#d9b36c"), Vector3.ZERO, 20)
	add_child(fashion.node())
	add_child(_bazaar().node())
	var vet := _shop("vet", SLATE, PLASTER, Color("#3d9c8c"))
	var table := Vector3(VET_TABLE.x + 0.5, 0, VET_TABLE.y + 0.42)
	vet.box(table + Vector3(0, 0.62, 0), Vector3(0.96, 0.08, 0.6), Color("#e8eef0"))
	vet.box(table + Vector3(0, 0.665, 0), Vector3(0.86, 0.03, 0.5), Color("#9fd8d0", MeshKit.CLOTH))
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.22, 0.22]:
			vet.tube(table + Vector3(x, 0.3, z), 0.03, 0.03, 0.6, Color("#aab3b8"))
	vet.box(table + Vector3(0, 0.2, 0), Vector3(0.84, 0.04, 0.46), Color("#dfe6e8"))
	for i in 4:  # bottles and a roll of bandage on the shelf
		vet.tube(table + Vector3(-0.3 + i * 0.16, 0.3, 0.08), 0.05, 0.05, 0.16, [Color("#e2574c"), Color("#3f8fd2"), Color("#f0b63a"), Color("#2f9e93")][i], Vector3.ZERO, 10)
		vet.tube(table + Vector3(-0.3 + i * 0.16, 0.4, 0.08), 0.03, 0.03, 0.05, Color.WHITE, Vector3.ZERO, 8)
	vet.tube(table + Vector3(0.34, 0.28, 0.08), 0.07, 0.07, 0.1, Color("#fffaf0"), Vector3(PI / 2.0, 0, 0), 14)
	add_child(vet.node())
	for small: Array in [["chick", Vector3(-0.22, 0.68, 0.02), 0.5], ["duckling", Vector3(0.2, 0.68, 0.0), -0.4]]:
		var patient := MeshKit.sculpted(small[0])
		patient.position = table + small[1]
		patient.rotation.y = small[2]
		add_child(patient)
	var tables := MeshKit.new()
	for tile in TABLES:
		var at := Vector3(tile.x + 0.5, 0, tile.y + 0.5)
		tables.tube(at + Vector3(0, 0.5, 0), 0.42, 0.42, 0.07, WOOD.lightened(0.15), Vector3.ZERO, 16)
		tables.tube(at + Vector3(0, 0.05, 0), 0.24, 0.2, 0.08, IRON)
		tables.tube(at + Vector3(0, 0.95, 0), 0.04, 0.04, 1.9, DARK_WOOD)
		var cloth := Color("#e0905a") if tile.x < 7 else Color("#d63f31")
		for i in 8:
			# Each panel of the parasol is a wide leaf.
			var angle := TAU * i / 8.0
			tables.leaf(at + Vector3(0, 2.05, 0), Vector3(cos(angle) * 1.12, -0.46, sin(angle) * 1.12), 1.0, cloth if i % 2 else Color("#fff3da"))
		tables.tube(at + Vector3(0, 1.86, 0), 0.85, 0.06, 0.32, cloth.darkened(0.12), Vector3.ZERO, 8)
		tables.ball(at + Vector3(0, 2.08, 0), Vector3.ONE * 0.12, Color("#f0c14b"), 6)
		for side: float in [-1.0, 1.0]:
			var seat := at + Vector3(side * 0.62, 0, 0.12)
			tables.tube(seat + Vector3(0, 0.3, 0), 0.18, 0.18, 0.06, WOOD)
			tables.tube(seat + Vector3(0, 0.14, 0), 0.04, 0.04, 0.28, IRON)
			tables.box(seat + Vector3(side * 0.17, 0.5, 0), Vector3(0.05, 0.34, 0.3), WOOD.lightened(0.1))
			tables.tube(at + Vector3(side * 0.2, 0.555, 0.14), 0.12, 0.12, 0.02, Color.WHITE)
			tables.tube(at + Vector3(side * 0.2, 0.6, 0.14), 0.045, 0.06, 0.09, Color("#fff7ea"))
	add_child(tables.node())


## Three open stalls side by side under striped cloth: from the field, from the kitchen, and made by hand.
func _bazaar() -> MeshKit:
	var kit := MeshKit.new()
	var c := _middle(BUILDINGS["bazaar"]["rect"])
	for i in 13:
		kit.box(c + Vector3(-3.6 + i * 0.6, 0.07, -0.05), Vector3(0.57, 0.14, 3.7), Color(WOOD.lightened(0.1 + 0.05 * (i % 3)), MeshKit.WOODEN))
	for x: float in [-3.75, -1.25, 1.25, 3.75]:
		for post: Array in [[-1.6, 3.0], [1.0, 2.25]]:
			kit.box(c + Vector3(x, post[1] / 2.0, post[0]), Vector3(0.15, post[1], 0.15), Color(DARK_WOOD, MeshKit.WOODEN))
			kit.box(c + Vector3(x, 0.2, post[0]), Vector3(0.24, 0.2, 0.24), STONE)
		_lantern(kit, c + Vector3(x, 1.75, 1.18))
	for y: float in [0.45, 0.85, 1.25, 1.65]:
		kit.box(c + Vector3(0, y, -1.62), Vector3(7.5, 0.36, 0.07), Color(WOOD.darkened(0.05 + 0.12 * (roundi(y * 5.0) % 2)), MeshKit.WOODEN))
	for stall in 3:
		var at := c + Vector3((stall - 1) * 2.5, 0, 0)
		var dye: Color = [Color("#d63f31"), Color("#f0a52e"), Color("#3b7fc0")][stall]
		# The cloth falls from the high posts at the back to the low ones in front.
		for i in 6:
			var cloth := Color(dye if i % 2 == 0 else Color("#fff7ea"), MeshKit.FUR)
			var x := -1.04 + i * 0.415
			kit.box(at + Vector3(x, 2.68, -0.22), Vector3(0.415, 0.07, 3.0), cloth, Vector3(0.28, 0, 0))
			kit.ball(at + Vector3(x, 2.16, 1.23), Vector3(0.41, 0.36, 0.07), cloth, 12)
		kit.box(at + Vector3(0, 2.24, 1.02), Vector3(2.5, 0.08, 0.08), Color(DARK_WOOD, MeshKit.WOODEN))
		# The counter, with a cloth over the front in the color of the stall.
		kit.box(at + Vector3(0, 0.48, 0.75), Vector3(2.16, 0.72, 0.7), Color(WOOD.darkened(0.12), MeshKit.WOODEN))
		kit.box(at + Vector3(0, 0.87, 0.77), Vector3(2.28, 0.07, 0.84), Color(WOOD.lightened(0.2), MeshKit.WOODEN))
		kit.box(at + Vector3(0, 0.915, 0.77), Vector3(1.5, 0.02, 0.86), Color("#fff7ea", MeshKit.CLOTH))
		for i in 5:
			kit.prism(at + Vector3(-0.6 + i * 0.3, 0.74, 1.215), Vector3(0.3, 0.3, 0.02), Color(dye if i % 2 == 0 else Color("#fff7ea"), MeshKit.CLOTH), Vector3(0, 0, PI))
		for side in 2:
			_crate(kit, at + Vector3(-0.55 + side * 1.1, 0.14, 1.62), stall * 2 + side)
	_field_goods(kit, c + Vector3(-2.5, 0.93, 0.77))
	_kitchen_goods(kit, c + Vector3(0, 0.93, 0.77))
	_made_goods(kit, c + Vector3(2.5, 0.93, 0.77))
	_sign(kit, c + Vector3(0, 3.35, 0.35), BUILDINGS["bazaar"]["name"])
	return kit


## A tilted crate in front of a stall, so everyone sees what is in it.
func _crate(kit: MeshKit, at: Vector3, kind: int) -> void:
	var tilt := Vector3(0.38, 0, 0)
	var face := Basis.from_euler(tilt)
	var middle := at + Vector3(0, 0.24, 0)
	kit.box(middle, Vector3(0.92, 0.2, 0.62), Color(WOOD.darkened(0.2), MeshKit.WOODEN), tilt)
	for z: float in [-0.31, 0.31]:
		kit.box(middle + face * Vector3(0, 0.04, z), Vector3(0.96, 0.28, 0.04), Color(WOOD.lightened(0.18), MeshKit.WOODEN), tilt)
	for x: float in [-0.46, 0.46]:
		kit.box(middle + face * Vector3(x, 0.04, 0), Vector3(0.04, 0.28, 0.62), Color(WOOD.lightened(0.12), MeshKit.WOODEN), tilt)
	kit.box(at + Vector3(0, 0.08, -0.18), Vector3(0.8, 0.3, 0.1), Color(DARK_WOOD, MeshKit.WOODEN))
	for i in 12:
		var spot := middle + face * Vector3(-0.33 + (i % 4) * 0.22, 0.16 + 0.02 * (i % 2), -0.18 + (i / 4) * 0.18)
		match kind:
			0:  # tomatoes
				kit.ball(spot, Vector3(0.21, 0.19, 0.21), Color("#e2352a").lightened(0.05 * (i % 3)), 14)
				kit.leaf(spot + Vector3(0, 0.1, 0), Vector3(0.07, 0.02, 0.03), 0.06, Color("#3f8a2f"))
			1:  # mangoes
				kit.ball(spot, Vector3(0.24, 0.17, 0.17), Color("#ffb52e") if i % 3 else Color("#f28a3a"), 14, Vector3(0, i * 0.7, 0))
				kit.leaf(spot + Vector3(0, 0.08, 0), Vector3(0.08, 0.03, 0.02), 0.05, Color("#3f8a2f"))
			2:  # small loaves
				kit.ball(spot, Vector3(0.25, 0.16, 0.18), Color("#d9964a", MeshKit.SCUFFED).darkened(0.06 * (i % 3)), 14)
				kit.box(spot + Vector3(0, 0.07, 0), Vector3(0.12, 0.02, 0.025), Color("#f6dfae"), Vector3(0, 0.5, 0))
			3:  # eggs in straw
				kit.leaf(spot - Vector3(0.05, 0.02, 0), Vector3(0.16, 0.03, 0.05 - 0.02 * (i % 4)), 0.05, Color("#e6c66a"))
				kit.ball(spot, Vector3(0.14, 0.19, 0.14), Color("#fbeedd") if i % 3 else Color("#d9a27a"), 14)
			4:  # balls of wool
				var wool: Color = [Color("#e88ab0"), Color("#fff3e0"), Color("#7fb8e0"), Color("#f0c14b")][(i + i / 4) % 4]
				kit.ball(spot, Vector3.ONE * 0.22, Color(wool, MeshKit.CLOTH), 14)
				kit.ring(spot, 0.108, 0.01, wool.darkened(0.12), Vector3(0.6 + i, 0, i * 0.8), 14)
			_:  # flowers in bunches
				kit.ball(spot - Vector3(0, 0.03, 0), Vector3(0.22, 0.14, 0.2), Color("#5ba63f", MeshKit.LEAFY), 10)
				for k in 4:
					kit.ball(spot + Vector3(cos(k * 1.57 + i) * 0.06, 0.07, sin(k * 1.57 + i) * 0.06), Vector3.ONE * 0.08, [Color("#f07fb4"), Color("#fff6f0"), Color("#ffd23c"), Color("#a987e0")][(i + k) % 4], 8)


func _field_goods(kit: MeshKit, at: Vector3) -> void:
	# A watermelon and its slices, corn, carrots, and a scale.
	kit.ball(at + Vector3(-0.78, 0.17, -0.05), Vector3(0.44, 0.36, 0.36), Color("#2f7d3a"), 20)
	for i in 6:
		kit.ring(at + Vector3(-0.78, 0.17, -0.05), 0.178, 0.012, Color("#7cc05a"), Vector3(i * PI / 6.0, 0, PI / 2.0), 18)
	for i in 2:
		kit.tube(at + Vector3(-0.42 + i * 0.12, 0.11, 0.2 - i * 0.05), 0.15, 0.15, 0.04, Color("#3a8f45"), Vector3(PI / 2.0 - 0.5, 0, 0), 18)
		kit.tube(at + Vector3(-0.42 + i * 0.12, 0.115, 0.21 - i * 0.05), 0.13, 0.13, 0.045, Color("#ee4a4a"), Vector3(PI / 2.0 - 0.5, 0, 0), 18)
	for i in 4:
		var ear := at + Vector3(0.02 + i * 0.13, 0.07, 0.02)
		kit.capsule(ear, 0.06, 0.34, Color("#ffd23c", MeshKit.SCUFFED), Vector3(PI / 2.0, 0, 0))
		for side: float in [-1.0, 1.0]:
			kit.leaf(ear + Vector3(side * 0.03, 0.0, -0.2), Vector3(side * 0.04, 0.04, 0.24), 0.09, Color("#7cbf4f"))
	var scale := at + Vector3(0.8, 0, -0.02)
	kit.box(scale + Vector3(0, 0.09, 0), Vector3(0.32, 0.18, 0.26), Color("#d63f31"))
	kit.tube(scale + Vector3(0, 0.1, 0.135), 0.075, 0.075, 0.02, Color("#fffaf0"), Vector3(PI / 2.0, 0, 0), 18)
	kit.box(scale + Vector3(0.015, 0.125, 0.15), Vector3(0.012, 0.06, 0.01), Color("#2b2b30"), Vector3(0, 0, -0.5))
	kit.tube(scale + Vector3(0, 0.23, 0), 0.03, 0.03, 0.1, IRON)
	kit.tube(scale + Vector3(0, 0.29, 0), 0.2, 0.15, 0.05, Color("#dfe6e8"), Vector3.ZERO, 20)
	for i in 3:
		kit.tube(scale + Vector3(-0.07 + i * 0.07, 0.34, 0), 0.03, 0.01, 0.24, Color("#f28322"), Vector3(PI / 2.0, 0.3 * (i - 1), 0), 10)


func _kitchen_goods(kit: MeshKit, at: Vector3) -> void:
	# A wheel of cheese, a pie, and jars with cloth lids.
	var cheese := at + Vector3(-0.78, 0.09, 0)
	kit.tube(cheese, 0.24, 0.24, 0.18, Color("#ffcf5a"), Vector3.ZERO, 24)
	kit.ring(cheese + Vector3(0, 0.09, 0), 0.225, 0.02, Color("#e8a93a"), Vector3.ZERO, 24)
	for i in 5:
		kit.ball(cheese + Vector3(cos(i * 1.3) * 0.13, 0.09, sin(i * 1.3) * 0.13), Vector3(0.06, 0.02, 0.06), Color("#e8a93a"), 8)
	var pie := at + Vector3(-0.2, 0.05, 0.08)
	kit.tube(pie, 0.25, 0.2, 0.1, Color("#c9ccd1"), Vector3.ZERO, 24)
	kit.ball(pie + Vector3(0, 0.05, 0), Vector3(0.44, 0.14, 0.44), Color("#a03a5a"), 18)
	for i in 3:
		for turn: float in [0.0, PI / 2.0]:
			var across := Vector3(cos(turn), 0, -sin(turn)) * (i - 1) * 0.12
			kit.capsule(pie + across + Vector3(0, 0.12 - 0.02 * absf(i - 1), 0), 0.018, 0.42 - 0.08 * absf(i - 1), Color("#e0a558"), Vector3(PI / 2.0, turn, 0))
	kit.ring(pie + Vector3(0, 0.06, 0), 0.23, 0.035, Color("#e0a558"), Vector3.ZERO, 22)
	for i in 6:
		var jar := at + Vector3(0.24 + (i % 3) * 0.26, 0.11 + 0.0 * i, -0.16 + (i / 3) * 0.28)
		var jam: Color = [Color("#d8324a"), Color("#ffb52e"), Color("#7a3a9c"), Color("#f28322"), Color("#c22a3a"), Color("#8fbf4a")][i]
		kit.tube(jar, 0.09, 0.09, 0.2, jam, Vector3.ZERO, 16)
		kit.box(jar + Vector3(0, 0, 0.088), Vector3(0.1, 0.08, 0.012), Color("#fff7ea"))
		kit.ball(jar + Vector3(0, 0.115, 0), Vector3(0.23, 0.08, 0.23), Color(Color("#fff7ea") if i % 2 else Color("#e2574c"), MeshKit.PLAID), 14)


func _made_goods(kit: MeshKit, at: Vector3) -> void:
	# A birdhouse, painted pots, a folded scarf and a fish on ice.
	var house := at + Vector3(-0.8, 0, -0.05)
	kit.box(house + Vector3(0, 0.16, 0), Vector3(0.28, 0.32, 0.26), Color("#7fb8e0", MeshKit.WOODEN))
	kit.prism(house + Vector3(0, 0.39, 0), Vector3(0.28, 0.14, 0.25), Color("#7fb8e0", MeshKit.WOODEN))
	for side: float in [-1.0, 1.0]:
		kit.box(house + Vector3(side * 0.09, 0.41, 0), Vector3(0.26, 0.03, 0.34), Color("#c4483a", MeshKit.WOODEN), Vector3(0, 0, -side * 0.75))
	kit.tube(house + Vector3(0, 0.2, 0.13), 0.055, 0.055, 0.03, Color("#33231a"), Vector3(PI / 2.0, 0, 0), 16)
	kit.tube(house + Vector3(0, 0.1, 0.17), 0.012, 0.012, 0.1, WOOD, Vector3(PI / 2.0, 0, 0), 8)
	for i in 3:
		var pot := at + Vector3(-0.4 + i * 0.24, 0.1, 0.1 * (i % 2) - 0.08)
		var clay: Color = [Color("#b8603a"), Color("#3b8fb5"), Color("#e0b647")][i]
		kit.ball(pot, Vector3(0.22, 0.22, 0.22), clay, 18)
		kit.ring(pot + Vector3(0, 0.02, 0), 0.108, 0.012, Color("#fff7ea"), Vector3.ZERO, 20)
		kit.tube(pot + Vector3(0, 0.12, 0), 0.075, 0.055, 0.06, clay.lightened(0.1), Vector3.ZERO, 16)
	for i in 4:
		kit.box(at + Vector3(0.32, 0.03 + i * 0.05, 0.02), Vector3(0.3, 0.05, 0.34), Color([Color("#d9577f"), Color("#fff3e0"), Color("#d9577f"), Color("#fff3e0")][i], MeshKit.CLOTH))
	var tray := at + Vector3(0.82, 0, 0.02)
	kit.box(tray + Vector3(0, 0.04, 0), Vector3(0.42, 0.08, 0.5), Color("#aab3b8"))
	for i in 10:
		kit.box(tray + Vector3(-0.15 + (i % 4) * 0.1, 0.09, -0.18 + (i / 4) * 0.17), Vector3(0.08, 0.05, 0.08), Color("#dff1f8"), Vector3(0.3 * i, i, 0))
	for i in 2:
		var fish := tray + Vector3(-0.09 + i * 0.18, 0.13, 0.02)
		kit.ball(fish, Vector3(0.12, 0.08, 0.34), Color("#8fb6cc") if i else Color("#e08a7a"), 16)
		kit.prism(fish + Vector3(0, 0, -0.2), Vector3(0.14, 0.12, 0.03), Color("#7ea9c0") if i else Color("#c96f62"), Vector3(PI / 2.0, 0, 0))
		kit.ball(fish + Vector3(0.035, 0.03, 0.12), Vector3.ONE * 0.022, Color("#1d1a1a"), 6)


func _public_buildings() -> void:
	var kit := MeshKit.new()
	# Hospital: flat roofs and a teal cross.
	var c := _middle(BUILDINGS["hospital"]["rect"])
	var teal := Color("#2f9e93")
	kit.box(c + Vector3(0, 1.4, -0.15), Vector3(7.5, 2.8, 3.3), PLASTER)
	kit.box(c + Vector3(0, 0.22, -0.12), Vector3(7.62, 0.36, 3.42), teal)
	kit.box(c + Vector3(0, 2.35, 1.51), Vector3(7.5, 0.12, 0.06), teal)
	for side: float in [-1.0, 1.0]:
		_planter(kit, c + Vector3(side * 1.2, 0, 1.78), 1.0)
		kit.box(c + Vector3(side * 2.9, 3.1, 0.2), Vector3(0.9, 0.4, 0.7), Color("#aeb8be"))
		for i in 3:
			kit.box(c + Vector3(side * 2.9, 3.0 + i * 0.1, 0.56), Vector3(0.7, 0.04, 0.03), Color("#7f8a91"))
	kit.box(c + Vector3(0, 2.0, 1.95), Vector3(2.2, 0.1, 0.8), teal)
	kit.box(c + Vector3(0, 3.75, 0.715), Vector3(1.2, 1.2, 0.06), Color.WHITE)
	kit.box(c + Vector3(0, 2.85, -0.15), Vector3(7.8, 0.2, 3.6), Color("#c8d0d4"))
	kit.box(c + Vector3(0, 3.6, -0.5), Vector3(3.6, 1.4, 2.4), PLASTER)
	kit.box(c + Vector3(0, 4.35, -0.5), Vector3(3.9, 0.18, 2.7), Color("#c8d0d4"))
	kit.box(c + Vector3(0, 3.75, 0.74), Vector3(0.9, 0.3, 0.08), teal)
	kit.box(c + Vector3(0, 3.75, 0.74), Vector3(0.3, 0.9, 0.08), teal)
	for x: float in [-3.0, -1.8, 1.8, 3.0]:
		_window(kit, c + Vector3(x, 1.35, 1.52), Vector2(0.7, 0.8), Color.TRANSPARENT, true)
	_door(kit, c + Vector3(0, 0, 1.53), 1.4, teal.darkened(0.2))
	_sign(kit, c + Vector3(0, 2.75, 2.0), "Hospital")
	# A scale with a round dial, and a board that shows how tall you are.
	var weigh := Vector3(SCALE.x + 0.5, 0, SCALE.y + 0.4)
	kit.box(weigh + Vector3(0.12, 0.07, 0.05), Vector3(0.56, 0.12, 0.6), teal)
	kit.box(weigh + Vector3(0.12, 0.14, 0.07), Vector3(0.44, 0.03, 0.46), Color("#3a3a3e"))
	kit.tube(weigh + Vector3(0.12, 0.65, -0.18), 0.045, 0.045, 1.05, Color.WHITE, Vector3.ZERO, 12)
	kit.tube(weigh + Vector3(0.12, 1.25, -0.14), 0.24, 0.24, 0.1, teal, Vector3(PI / 2.0, 0, 0), 26)
	kit.tube(weigh + Vector3(0.12, 1.25, -0.08), 0.195, 0.195, 0.03, Color("#fffdf6"), Vector3(PI / 2.0, 0, 0), 26)
	for i in 9:
		var angle := -0.6 + i * 0.54
		kit.box(weigh + Vector3(0.12 + cos(angle) * 0.155, 1.25 + sin(angle) * 0.155, -0.06), Vector3(0.04, 0.014, 0.01), Color("#33363c"), Vector3(0, 0, angle))
	kit.box(weigh + Vector3(0.155, 1.29, -0.055), Vector3(0.14, 0.02, 0.012), Color("#e2382c"), Vector3(0, 0, 0.85))
	kit.box(weigh + Vector3(-0.32, 0.85, -0.15), Vector3(0.24, 1.6, 0.06), Color("#ffe08a"))
	kit.box(weigh + Vector3(-0.32, 0.04, -0.12), Vector3(0.36, 0.08, 0.3), WOOD)
	for i in 9:
		var wide := 0.14 if i % 2 == 0 else 0.08
		kit.box(weigh + Vector3(-0.44 + wide / 2.0, 0.25 + i * 0.15, -0.115), Vector3(wide, 0.018, 0.012), Color("#7a4d32"))
	kit.ball(weigh + Vector3(-0.32, 1.68, -0.13), Vector3(0.2, 0.17, 0.08), Color("#fffaf0"), 14)
	for side: float in [-1.0, 1.0]:
		kit.ball(weigh + Vector3(-0.32 + side * 0.06, 1.78, -0.13), Vector3(0.05, 0.13, 0.04), Color("#f0e2cc"), 8)
		kit.ball(weigh + Vector3(-0.32 + side * 0.045, 1.7, -0.09), Vector3.ONE * 0.025, Color("#222222"), 6)
	# Bank and post office: columns under a front gable.
	for id: String in ["bank", "post"]:
		c = _middle(BUILDINGS[id]["rect"])
		var roof := SLATE if id == "bank" else ROOF
		kit.box(c + Vector3(0, 0.12, 0), Vector3(5.6, 0.26, 3.8), STONE)
		kit.box(c + Vector3(0, 1.4, -0.4), Vector3(5.0, 2.6, 2.8), PLASTER)
		kit.roof(c + Vector3(0, 2.7, -0.1), 5.2, 1.5, 3.7, roof, PLASTER)
		for x: float in [-2.3, -1.2, 1.2, 2.3]:
			_column(kit, c + Vector3(x, 0.24, 1.5), 2.46, 0.17)
		for i in 9:
			kit.box(c + Vector3(-2.4 + i * 0.6, 0.62, 1.01), Vector3(0.56, 0.26, 0.05), STONE.lightened(0.06 * (i % 3)))
		for x: float in [-1.75, 1.75]:
			_window(kit, c + Vector3(x, 1.45, 1.02), Vector2(0.62, 0.8), roof.darkened(0.1), true)
		if id == "bank":
			kit.tube(c + Vector3(0, 3.55, 1.52), 0.34, 0.34, 0.08, Color("#d9a92e"), Vector3(PI / 2.0, 0, 0), 18)
			kit.tube(c + Vector3(0, 3.55, 1.57), 0.26, 0.26, 0.05, Color("#ffd65c"), Vector3(PI / 2.0, 0, 0), 18)
			var stand := Vector3(PIGGY.x + 0.5, 0, PIGGY.y + 0.45)
			kit.box(stand + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 0.8), STONE)
			kit.box(stand + Vector3(0, 0.42, 0), Vector3(1.1, 0.08, 0.9), STONE.lightened(0.15))
			piggy(kit, stand + Vector3(0, 0.46, 0), 0.95)
		else:
			kit.box(c + Vector3(0, 3.5, 1.52), Vector3(0.7, 0.46, 0.06), Color.WHITE)
			for side: float in [-1.0, 1.0]:
				kit.box(c + Vector3(side * 0.16, 3.57, 1.56), Vector3(0.4, 0.04, 0.03), Color("#c4402c"), Vector3(0, 0, side * 0.55))
			kit.box(c + Vector3(1.75, 0.55, 1.75), Vector3(0.42, 0.7, 0.36), Color("#c4402c"))
			kit.capsule(c + Vector3(1.75, 0.92, 1.75), 0.2, 0.42, Color("#d65443"), Vector3(0, 0, PI / 2.0))
			kit.box(c + Vector3(1.75, 0.86, 1.95), Vector3(0.26, 0.05, 0.03), Color("#33241a"))
			_parcels(kit, c + Vector3(-1.75, 0.25, 1.3))
			_mail_cart(kit, Vector3(CART.x + 0.5, 0, CART.y + 0.45))
		_door(kit, c + Vector3(0, 0.12, 1.04))
		_sign(kit, c + Vector3(0, 2.9, 2.0), BUILDINGS[id]["name"])
	# Town hall: long wing, columns, clock tower and flag.
	c = _middle(BUILDINGS["hall"]["rect"])
	kit.box(c + Vector3(0, 0.12, 0), Vector3(9.8, 0.26, 4.8), STONE)
	kit.box(c + Vector3(0, 1.5, -0.5), Vector3(9.2, 2.8, 3.4), PLASTER)
	kit.roof(c + Vector3(0, 2.9, -0.5), 3.6, 1.3, 9.8, SLATE, PLASTER, PI / 2.0)
	kit.roof(c + Vector3(0, 2.9, 0.4), 4.0, 1.4, 3.6, SLATE, PLASTER)
	for x: float in [-1.7, -0.9, 0.9, 1.7]:
		_column(kit, c + Vector3(x, 0.24, 1.9), 2.66, 0.17)
	for i in 18:
		kit.box(c + Vector3(-4.4 + i * 0.52, 0.5, 1.21), Vector3(0.48, 0.42, 0.06), STONE.lightened(0.06 * (i % 3)))
	kit.box(c + Vector3(0, 2.72, 1.22), Vector3(9.3, 0.16, 0.12), Color.WHITE)
	for x: float in [-3.9, -2.8, 2.8, 3.9]:
		_window(kit, c + Vector3(x, 1.6, 1.22), Vector2(0.55, 1.0), Color.TRANSPARENT, true)
	for side: float in [-1.0, 1.0]:
		_planter(kit, c + Vector3(side * 2.2, 0.2, 2.0), 1.1)
		kit.tube(c + Vector3(side * 4.4, 1.9, 2.0), 0.04, 0.03, 3.8, Color("#d5d9dd"))
		kit.ball(c + Vector3(side * 4.4, 3.84, 2.0), Vector3.ONE * 0.12, Color("#f0c14b"), 7)
		for i in 4:
			kit.box(c + Vector3(side * 4.4 + 0.12 + i * 0.2, 3.45 + 0.03 * sin(i * 1.6), 2.0 + 0.05 * sin(i * 1.8)), Vector3(0.21, 0.52, 0.03), Color("#2f62ad") if i % 2 else Color("#3f78c8"))
		kit.ball(c + Vector3(side * 4.4 + 0.42, 3.46, 2.04), Vector3(0.2, 0.26, 0.05), Color("#f2d16b"), 7)
	_door(kit, c + Vector3(0, 0.12, 1.25), 1.1)
	kit.box(c + Vector3(0, 4.7, -0.6), Vector3(1.7, 2.2, 1.7), PLASTER)
	kit.box(c + Vector3(0, 5.85, -0.6), Vector3(1.95, 0.16, 1.95), Color.WHITE)
	kit.tube(c + Vector3(0, 6.45, -0.6), 1.3, 0.02, 1.1, ROOF, Vector3(0, PI / 4.0, 0), 4)
	kit.tube(c + Vector3(0, 7.15, -0.6), 0.025, 0.02, 0.5, Color("#f0c14b"))
	kit.ball(c + Vector3(0, 7.4, -0.6), Vector3.ONE * 0.16, Color("#f0c14b"), 8)
	for side: float in [-1.0, 1.0]:
		kit.box(c + Vector3(side * 0.8, 4.7, 0.2), Vector3(0.18, 2.2, 0.14), Color.WHITE)
		kit.box(c + Vector3(side * 0.3, 4.1, 0.27), Vector3(0.24, 0.5, 0.06), MeshKit.glowing(Color("#ffd98a")))
	for i in 12:
		kit.box(c + Vector3(sin(i * TAU / 12.0) * 0.36, 5.0 + cos(i * TAU / 12.0) * 0.36, 0.36), Vector3(0.035, 0.07, 0.02), Color("#222222"), Vector3(0, 0, -i * TAU / 12.0))
	kit.ball(c + Vector3(0, 5.0, 0.27), Vector3(1.0, 1.0, 0.1), DARK_WOOD, 16)
	kit.ball(c + Vector3(0, 5.0, 0.3), Vector3(0.84, 0.84, 0.1), Color.WHITE, 16)
	kit.box(c + Vector3(0, 5.13, 0.36), Vector3(0.05, 0.28, 0.03), Color("#222222"))
	kit.box(c + Vector3(0.1, 5.0, 0.36), Vector3(0.22, 0.05, 0.03), Color("#222222"))
	_sign(kit, c + Vector3(0, 3.0, 2.4), "Town Hall")
	# A podium with the three cups.
	var stage := Vector3(PODIUM.x + 0.5, 0, PODIUM.y + 0.4)
	for step: Array in [[1, 0.0, 0.52], [2, -0.62, 0.36], [3, 0.62, 0.24]]:
		var tall: float = step[2]
		kit.box(stage + Vector3(step[1], tall / 2.0, 0), Vector3(0.6, tall, 0.62), Color("#f3ead8", MeshKit.PLASTERED))
		kit.box(stage + Vector3(step[1], tall + 0.015, 0), Vector3(0.62, 0.04, 0.64), Color("#b8322a", MeshKit.CLOTH))
		kit.box(stage + Vector3(step[1], tall - 0.13, 0.315), Vector3(0.24, 0.16, 0.02), TrophyModels.METALS[step[0] - 1])
		TrophyModels.cup(kit, stage + Vector3(step[1], tall + 0.03, 0), 0.66, step[0], "pretty" if step[0] == 2 else "farming")
	add_child(kit.node())


## Two towers with banners and a low wall, where the road to the farms begins.
func _castle_gate(kit: MeshKit, at: Vector3, text: String) -> void:
	for side: float in [-1.0, 1.0]:
		var tower := at + Vector3(side * 2.35, 0, 0)
		kit.box(tower + Vector3(0, 1.5, 0), Vector3(1.3, 3.0, 1.3), STONE)
		kit.box(tower + Vector3(0, 0.15, 0), Vector3(1.5, 0.3, 1.5), STONE.darkened(0.1))
		kit.box(tower + Vector3(0, 3.05, 0), Vector3(1.56, 0.24, 1.56), STONE.lightened(0.12))
		for i in 8:
			if i != 4:
				var spot := Vector3([-1, 0, 1, -1, 0, 1, -1, 1][i] * 0.6, 3.34, [-1, -1, -1, 1, 0, 1, 0, 0][i] * 0.6)
				kit.box(tower + spot, Vector3(0.34, 0.38, 0.34), STONE.lightened(0.05))
		kit.box(tower + Vector3(0, 1.72, 0.68), Vector3(0.62, 1.4, 0.05), Color("#2f56b0"))
		kit.prism(tower + Vector3(0, 0.92, 0.68), Vector3(0.62, 0.22, 0.05), Color("#2f56b0"), Vector3(0, 0, PI))
		kit.box(tower + Vector3(0, 2.44, 0.7), Vector3(0.76, 0.07, 0.1), Color("#e0b647"))
		kit.ball(tower + Vector3(0, 1.8, 0.71), Vector3(0.28, 0.4, 0.04), Color("#f2d16b"), 8)
		_lantern(kit, at + Vector3(side * 1.5, 1.9, 0.5))
		_planter(kit, at + Vector3(side * 1.5, 0, 0.9), 1.1)
		for i in 5:
			kit.box(at + Vector3(side * (3.35 + i * 0.68), 0.55, 0), Vector3(0.68, 1.1, 0.6), STONE.darkened(0.05 * (i % 2)))
			kit.box(at + Vector3(side * (3.35 + i * 0.68), 1.17, 0), Vector3(0.44, 0.24, 0.64), STONE.lightened(0.1))
		_feet.append(Rect2(tower.x - 0.75, tower.z - 0.75, 1.5, 1.5))
	var last := Vector2(-1.75, 2.35)
	for i in range(1, 9):
		var x := lerpf(-1.75, 1.75, i / 8.0)
		var next := Vector2(x, 2.35 + 0.65 * (1.0 - pow(x / 1.75, 2)))
		kit.slab(at, last, next, 0.9, STONE.lightened(0.06 * (i % 2)), 0.0, 0.42)
		last = next
	_sign(kit, at + Vector3(0, 2.85, 0.62), text)


## Tall houses behind the shops, so the town seems to go on.
func _old_town() -> void:
	var roofs: Array[Color] = [Color("#4668b4"), Color("#5a7fc8"), Color("#c4553c"), SLATE]
	var walls: Array[Color] = [Color("#efe0c2", MeshKit.PLASTERED), Color("#e6cda4", MeshKit.PLASTERED), Color("#f3ead8", MeshKit.PLASTERED), Color("#e2c3a0", MeshKit.PLASTERED)]
	for i in 11:
		var kit := MeshKit.new()
		var tall := 3.6 + 0.7 * (i % 3)
		var c := Vector3(-1.5 + i * 5.6, 0, -5.0 - 0.8 * (i % 2))
		var wide := 4.2 + 0.5 * (i % 2)
		kit.box(c + Vector3(0, 0.6, 0), Vector3(wide + 0.1, 1.2, 3.7), STONE)
		kit.box(c + Vector3(0, tall / 2.0, 0), Vector3(wide, tall, 3.6), walls[i % 4])
		for x: float in [-0.5, 0.5]:
			kit.box(c + Vector3(x * wide, tall / 2.0, 1.8), Vector3(0.24, tall, 0.16), STONE)
		for y: float in [1.25, tall - 0.1]:
			kit.box(c + Vector3(0, y, 1.82), Vector3(wide + 0.1, 0.14, 0.12), WOOD)
		for x: float in [-1.3, 0.0, 1.3]:
			_window(kit, c + Vector3(x, tall - 1.0, 1.82), Vector2(0.55, 0.8), roofs[i % 4].darkened(0.2), x != 0.0)
		kit.roof(c + Vector3(0, tall, 0), wide + 0.2 if i % 2 else 3.8, 2.0, 4.1 if i % 2 else wide + 0.5, roofs[i % 4], walls[i % 4], 0.0 if i % 2 else PI / 2.0)
		if i % 2 == 0:
			kit.roof(c + Vector3(0, tall, 0.9), 1.8, 1.2, 2.2, roofs[i % 4], walls[i % 4])
			_window(kit, c + Vector3(0, tall + 0.42, 1.82), Vector2(0.4, 0.45))
		kit.box(c + Vector3(wide * 0.32, tall + 1.5, -0.7), Vector3(0.6, 1.8, 0.6), STONE)
		_feet.append(Rect2(c.x - wide / 2.0, c.z - 1.8, wide, 3.6))
		add_child(kit.node())


static func _column(kit: MeshKit, foot: Vector3, height: float, radius: float) -> void:
	kit.box(foot + Vector3(0, 0.08, 0), Vector3(radius * 2.7, 0.16, radius * 2.7), Color("#efe8da"))
	kit.tube(foot + Vector3(0, height / 2.0, 0), radius, radius * 0.86, height, Color.WHITE, Vector3.ZERO, 12)
	kit.ring(foot + Vector3(0, 0.2, 0), radius, 0.04, Color.WHITE, Vector3.ZERO, 12)
	kit.ring(foot + Vector3(0, height - 0.2, 0), radius * 0.86, 0.04, Color.WHITE, Vector3.ZERO, 12)
	kit.box(foot + Vector3(0, height - 0.06, 0), Vector3(radius * 2.6, 0.13, radius * 2.6), Color("#efe8da"))


func _plaza() -> void:
	var kit := MeshKit.new()
	var c := _middle(FOUNTAIN)
	var water := Color("#5cc3dd")
	for ring: Array in [[4.4, Color("#b9a88e")], [3.9, Color("#dccfb8")], [3.0, Color("#b9a88e")]]:
		kit.ball(c + Vector3(0, 0.03, 0), Vector3(ring[0] * 2.0, 0.02 + 0.012 * (5.0 - ring[0]), ring[0] * 2.0), ring[1], 32)
	for i in 24:
		# Rays of small stones around the fountain.
		var angle := TAU * i / 24.0
		kit.box(c + Vector3(cos(angle) * 3.4, 0.075, sin(angle) * 3.4), Vector3(0.72, 0.03, 0.12), Color("#b5713c") if i % 2 else Color("#4a7a9c"), Vector3(0, -angle, 0))
	kit.tube(c + Vector3(0, 0.22, 0), 1.92, 1.85, 0.42, STONE.darkened(0.08), Vector3.ZERO, 24)
	for i in 20:
		var angle := TAU * i / 20.0
		kit.box(c + Vector3(cos(angle) * 1.86, 0.5, sin(angle) * 1.86), Vector3(0.34, 0.16, 0.57), STONE.lightened(0.08 + 0.07 * (i % 2)), Vector3(0, -angle, 0))
	_pool(c + Vector3(0, 0.5, 0), Vector2(3.42, 3.42))
	kit.tube(c + Vector3(0, 0.9, 0), 0.34, 0.2, 1.0, STONE.lightened(0.1))
	kit.ring(c + Vector3(0, 0.98, 0), 0.27, 0.06, STONE.lightened(0.2))
	kit.tube(c + Vector3(0, 1.35, 0), 0.4, 1.0, 0.25, STONE, Vector3.ZERO, 20)
	kit.ring(c + Vector3(0, 1.48, 0), 0.97, 0.06, STONE.lightened(0.18), Vector3.ZERO, 24)
	_pool(c + Vector3(0, 1.49, 0), Vector2(1.84, 1.84))
	kit.tube(c + Vector3(0, 1.8, 0), 0.18, 0.12, 0.7, STONE.lightened(0.1))
	kit.tube(c + Vector3(0, 2.15, 0), 0.2, 0.5, 0.16, STONE)
	kit.ring(c + Vector3(0, 2.24, 0), 0.48, 0.045, STONE.lightened(0.18), Vector3.ZERO, 18)
	kit.tube(c + Vector3(0, 2.23, 0), 0.44, 0.44, 0.03, water)
	for bed in BEDS:
		var middle := _middle(bed)
		kit.box(middle + Vector3(0, 0.12, 0), Vector3(bed.size.x - 0.16, 0.24, bed.size.y - 0.16), STONE.darkened(0.15))
		for i in bed.size.x * 2:
			for z: float in [-0.93, 0.93]:
				kit.box(middle + Vector3(-bed.size.x / 2.0 + 0.27 + i * 0.494, 0.17, z), Vector3(0.46, 0.34, 0.16), STONE.lightened(0.08 * (i % 3)))
		for i in 4:
			for side: float in [-1.0, 1.0]:
				kit.box(middle + Vector3(side * (bed.size.x / 2.0 - 0.07), 0.17, -0.72 + i * 0.48), Vector3(0.16, 0.34, 0.44), STONE.lightened(0.08 * (i % 3)))
		kit.box(middle + Vector3(0, 0.25, 0), Vector3(bed.size.x - 0.4, 0.14, bed.size.y - 0.4), Color("#5a3d28", MeshKit.SCUFFED))
	for bench in BENCHES:
		var middle := _middle(bench)
		var back := 0.3 if bench.position.x > 27 else -0.3
		for i in 5:
			kit.box(middle + Vector3(-0.24 + i * 0.12, 0.42, 0), Vector3(0.1, 0.07, 1.8), WOOD.lightened(0.1 + 0.05 * (i % 2)))
		for i in 3:
			kit.box(middle + Vector3(back * (1.0 + 0.1 * i), 0.6 + i * 0.15, 0), Vector3(0.05, 0.12, 1.8), WOOD.lightened(0.05))
		for z: float in [-0.75, 0.75]:
			kit.box(middle + Vector3(0, 0.2, z), Vector3(0.5, 0.4, 0.09), IRON)
			kit.box(middle + Vector3(back, 0.65, z), Vector3(0.05, 0.6, 0.07), IRON)
			kit.box(middle + Vector3(0, 0.64, z), Vector3(0.56, 0.05, 0.08), IRON)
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
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for x in 23:
		for z in 11:
			verts.append(Vector3(shore.position.x + x, 0.036, shore.position.y + z))
			colors.append(Color(1.0 - clampf(minf(minf(x, 22 - x), minf(z, 10 - z)) / 1.7, 0.0, 1.0), 0, 0))
			if x and z:
				var i := x * 11 + z
				indices.append_array([i - 12, i - 1, i, i - 12, i, i - 11])
	_water(verts, colors, indices)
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
		var pad := Vector3(_random.randf_range(50, 60), 0.05, _random.randf_range(21.5, 25))
		kit.ball(pad, Vector3(0.55, 0.05, 0.45), Color("#5cae45"), 9)
		if i % 2:
			for k in 7:
				kit.leaf(pad + Vector3(0, 0.03, 0), Vector3(cos(TAU * k / 7.0) * 0.16, 0.11, sin(TAU * k / 7.0) * 0.16), 0.11, Color("#f7a8c8"))
			kit.ball(pad + Vector3(0, 0.08, 0), Vector3.ONE * 0.08, Color("#ffd23c"), 6)
	for i in 22:
		var root := Vector3(_random.randf_range(48.7, 60), 0, 20.45 + _random.randf() * 0.4)
		var tall := _random.randf_range(0.7, 1.2)
		kit.leaf(root, Vector3(0.12, tall * 0.9, 0.05), 0.09, Color("#5c9a3c"))
		kit.leaf(root, Vector3(-0.15, tall * 0.7, 0.03), 0.09, Color("#74b04a"))
		if i % 2:
			kit.tube(root + Vector3(0, tall / 2.0, 0), 0.015, 0.015, tall, Color("#6b8f3c"), Vector3.ZERO, 5)
			kit.capsule(root + Vector3(0, tall, 0), 0.05, 0.26, Color("#7a4a26"), Vector3.ZERO, 6)
	var dock := Rect2(DOCK)
	for i in 12:
		kit.box(Vector3(dock.position.x + 0.21 + i * dock.size.x / 12.0, 0.03, dock.get_center().y), Vector3(0.38, 0.07, dock.size.y), WOOD.darkened(0.08 * (i % 2)))
	for z: float in [dock.position.y, dock.end.y]:
		_rail(kit, Vector2(dock.position.x + 1.0, z), Vector2(dock.end.x, z), 0.6)
		for x in 3:
			kit.tube(Vector3(dock.end.x - x * 2.0, 0.1, z), 0.11, 0.11, 0.5, DARK_WOOD)
	_lantern(kit, Vector3(dock.end.x, 0.85, dock.position.y))
	kit.ring(Vector3(dock.end.x - 1.4, 0.38, dock.end.y - 0.02), 0.22, 0.065, Color("#e2574c"), Vector3(PI / 2.0, 0, 0), 16)
	var boat := Vector3(54, 0, 27.2)
	kit.ball(boat + Vector3(0, 0.15, 0), Vector3(2.8, 0.75, 1.2), Color("#f4f1ea"), 14)
	kit.ball(boat + Vector3(0, 0.38, 0), Vector3(2.4, 0.4, 0.9), WOOD, 14)
	kit.ball(boat + Vector3(0, 0.27, 0), Vector3(2.84, 0.16, 1.24), Color("#3f7fc4"), 14)
	for x: float in [-0.6, 0.25]:
		kit.box(boat + Vector3(x, 0.56, 0), Vector3(0.26, 0.07, 0.95), Color("#d9ab6b", MeshKit.WOODEN))
	for side: float in [-1.0, 1.0]:
		kit.box(boat + Vector3(-0.1, 0.62, side * 0.62), Vector3(0.05, 0.05, 1.2), Color("#c79a5c"), Vector3(side * 0.35, 0.5, 0))
		kit.box(boat + Vector3(0.24, 0.42, side * 1.12), Vector3(0.18, 0.04, 0.4), Color("#c79a5c"), Vector3(side * 0.35, 0.5, 0))
	add_child(kit.node())


func _car(kit: MeshKit, rect: Rect2i, color: Color) -> void:
	var c := _middle(rect)
	var glass := Color("#bfe3f0")
	var chrome := Color("#dfe3e7")
	kit.box(c + Vector3(0, 0.5, 0), Vector3(2.7, 0.36, 1.36), color)
	kit.ball(c + Vector3(0.85, 0.66, 0), Vector3(1.15, 0.36, 1.26), color.lightened(0.06), 12)
	kit.ball(c + Vector3(-0.95, 0.66, 0), Vector3(0.95, 0.34, 1.26), color.lightened(0.06), 12)
	kit.box(c + Vector3(-0.1, 0.95, 0), Vector3(1.25, 0.46, 1.08), glass)
	kit.box(c + Vector3(-0.1, 1.2, 0), Vector3(1.28, 0.1, 1.16), Color("#fff7ea"))
	for x: float in [-0.7, -0.1, 0.5]:
		for z: float in [-0.55, 0.55]:
			kit.box(c + Vector3(x, 0.95, z), Vector3(0.07, 0.48, 0.05), Color("#fff7ea"))
	for z: float in [-0.7, 0.7]:
		kit.box(c + Vector3(0, 0.5, z), Vector3(2.3, 0.05, 0.03), chrome)
		kit.box(c + Vector3(0.05, 0.62, z), Vector3(0.16, 0.04, 0.05), chrome)
	for side: float in [-1.0, 1.0]:
		kit.box(c + Vector3(side * 1.38, 0.38, 0), Vector3(0.12, 0.13, 1.4), chrome)
	for i in 4:
		kit.box(c + Vector3(1.37, 0.52 + i * 0.05, 0), Vector3(0.03, 0.025, 0.5), chrome)
	for z: float in [-0.45, 0.45]:
		kit.ball(c + Vector3(1.33, 0.6, z), Vector3(0.14, 0.24, 0.24), MeshKit.glowing(Color("#fff2b8")), 9)
		kit.box(c + Vector3(-1.36, 0.6, z), Vector3(0.05, 0.14, 0.24), MeshKit.glowing(Color("#d2352a")))
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.62, 0.62]:
			var hub := c + Vector3(x, 0.3, z)
			kit.tube(hub, 0.3, 0.3, 0.2, Color("#26262a"), Vector3(PI / 2.0, 0, 0), 16)
			kit.tube(hub + Vector3(0, 0, signf(z) * 0.03), 0.17, 0.17, 0.2, chrome, Vector3(PI / 2.0, 0, 0), 12)
			kit.ball(hub + Vector3(0, 0, signf(z) * 0.13), Vector3(0.12, 0.12, 0.06), color, 7)


func _details() -> void:
	var kit := MeshKit.new()
	for rect: Rect2i in CARS:
		_car(kit, rect, CARS[rect])
	for x: float in [6.5, 13.5, 20.5, 33.5, 40.5, 48.6]:
		for z: float in [7.7, 11.3, 30.7, 34.5]:
			_lamp(kit, Vector3(x, 0, z))
	for at: Vector3 in [Vector3(23.6, 0, 20.8), Vector3(30.4, 0, 20.8), Vector3(23.6, 0, 27.2), Vector3(30.4, 0, 27.2)]:
		_lamp(kit, at)
		kit.box(at + Vector3(0.3, 1.98, 0), Vector3(0.62, 0.05, 0.05), IRON)
		kit.box(at + Vector3(0.36, 1.58, 0), Vector3(0.5, 0.74, 0.04), Color("#2f62ad"))
		for i in 3:
			kit.prism(at + Vector3(0.19 + i * 0.167, 1.14, 0), Vector3(0.16, 0.16, 0.04), Color("#2f62ad"), Vector3(0, 0, PI))
		kit.ball(at + Vector3(0.36, 1.6, 0.03), Vector3(0.26, 0.36, 0.03), Color("#f2d16b"), 8)
	# Strings of flags across the plaza, from lamp to lamp.
	for row: Array in [[Vector3(23.6, 2.35, 20.8), Vector3(30.4, 2.35, 20.8)], [Vector3(20.5, 2.35, 30.7), Vector3(33.5, 2.35, 30.7)]]:
		var last: Vector3 = row[0]
		var flags := roundi(last.distance_to(row[1]) / 0.5)
		for i in range(1, flags + 1):
			var p := i / float(flags)
			var next: Vector3 = row[0].lerp(row[1], p) - Vector3(0, sin(p * PI) * 0.55, 0)
			kit.box((last + next) / 2.0, Vector3(last.distance_to(next), 0.025, 0.025), Color("#efe4d2"), Vector3(0, 0, atan2(next.y - last.y, next.x - last.x)))
			if i < flags:
				kit.prism(next - Vector3(0, 0.15, 0), Vector3(0.26, 0.28, 0.03), [Color("#e2574c"), Color("#ffc84a"), Color("#3f8fd2"), Color("#4aa564")][i % 4], Vector3(0, 0, PI))
			last = next
	# Bins, hydrants and pots along the pavements.
	for at: Vector3 in [Vector3(19.4, 0, 12.6), Vector3(34.6, 0, 30.2), Vector3(12.4, 0, 30.2), Vector3(41.5, 0, 12.3)]:
		kit.tube(at + Vector3(0, 0.28, 0), 0.17, 0.2, 0.56, Color("#3d7a5a"))
		kit.tube(at + Vector3(0, 0.6, 0), 0.23, 0.12, 0.1, Color("#2f5f46"))
		kit.ring(at + Vector3(0, 0.36, 0), 0.2, 0.02, Color("#d9b36c"), Vector3.ZERO, 12)
	for at: Vector3 in [Vector3(13.3, 0, 7.6), Vector3(40.3, 0, 30.4), Vector3(17.4, 0, 30.4)]:
		kit.tube(at + Vector3(0, 0.2, 0), 0.11, 0.1, 0.4, Color("#d2352a"))
		kit.ball(at + Vector3(0, 0.42, 0), Vector3(0.24, 0.18, 0.24), Color("#e2574c"), 8)
		kit.tube(at + Vector3(0, 0.28, 0), 0.05, 0.05, 0.34, Color("#f0c14b"), Vector3(0, 0, PI / 2.0))
	for x: float in [18.4, 26.7, 29.4, 36.0]:
		_planter(kit, Vector3(x, 0, 12.7), 0.9)
	var edge := Rect2(REGION)
	_rail(kit, edge.position, Vector2(edge.end.x, 0), 0.8)
	_rail(kit, Vector2(0, edge.end.y), Vector2(20.6, edge.end.y), 0.8)
	_rail(kit, Vector2(33.4, edge.end.y), edge.end, 0.8)
	for x: float in [0.0, edge.end.x]:
		_rail(kit, Vector2(x, 0), Vector2(x, 7.8), 0.8)
		_rail(kit, Vector2(x, 34.2), Vector2(x, edge.end.y), 0.8)
		if x == 0.0:
			_rail(kit, Vector2(x, 11.2), Vector2(x, 30.8), 0.8)
	_rail(kit, Vector2(edge.end.x, 11.2), Vector2(edge.end.x, 19.5), 0.8)
	_castle_gate(kit, Vector3(27, 0, edge.end.y), "My Farm")
	# Where the road leaves town for the forest and for the barangay farm.
	for x: float in [0.75, 2.45]:
		kit.box(Vector3(x, 0.85, 7.25), Vector3(0.14, 1.7, 0.14), DARK_WOOD)
	_sign(kit, Vector3(1.6, 1.75, 7.35), "Forest")
	for x: float in [50.2, 53.0]:
		kit.box(Vector3(x, 0.85, 7.25), Vector3(0.14, 1.7, 0.14), DARK_WOOD)
	_sign(kit, Vector3(51.6, 1.75, 7.35), "Community farm")
	add_child(kit.node())


## A low white fence with a kennel, a cushion, bowls and toys. The animals in it are added by Town.
func _pet_corner() -> void:
	var kit := MeshKit.new()
	var room := Rect2(PET_PEN).grow(-0.12)
	var white := Color("#fbf6ea", MeshKit.WOODEN)
	var corners: Array[Vector2] = [room.position, Vector2(room.end.x, room.position.y), room.end, Vector2(room.position.x, room.end.y)]
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		var turn := Vector3(0, 0.0 if side % 2 == 0 else PI / 2.0, 0)
		for y: float in [0.16, 0.36]:
			kit.box(Vector3((a.x + b.x) / 2.0, y, (a.y + b.y) / 2.0), Vector3(a.distance_to(b), 0.05, 0.035), white.darkened(0.06), turn)
		var pales := roundi(a.distance_to(b) / 0.2)
		for i in pales:
			var at := a.lerp(b, float(i) / pales)
			var post := i == 0
			kit.box(Vector3(at.x, 0.31 if post else 0.25, at.y), Vector3(0.1 if post else 0.075, 0.62 if post else 0.48, 0.1 if post else 0.045), white, turn)
			if post:
				kit.ball(Vector3(at.x, 0.67, at.y), Vector3.ONE * 0.13, Color("#f0c14b"), 10)
			else:
				kit.prism(Vector3(at.x, 0.525, at.y), Vector3(0.075, 0.07, 0.045), white, turn)
	# The kennel.
	var home := Vector3(33.05, 0, 39.75)
	var plank := Color("#c98a4e", MeshKit.WOODEN)
	for i in 5:
		kit.box(home + Vector3(0, 0.09 + i * 0.13, 0), Vector3(0.92, 0.125, 0.8), plank.darkened(0.05 * (i % 2)))
	kit.roof(home + Vector3(0, 0.68, 0), 0.84, 0.36, 1.1, Color("#c4483a"), plank, PI / 2.0)
	kit.box(home + Vector3(0, 0.22, 0.39), Vector3(0.36, 0.38, 0.05), Color("#33231a"))
	kit.tube(home + Vector3(0, 0.4, 0.39), 0.18, 0.18, 0.05, Color("#33231a"), Vector3(PI / 2.0, 0, 0), 20)
	kit.ball(home + Vector3(0, 0.62, 0.42), Vector3(0.24, 0.1, 0.04), Color("#fff6e4"), 10)  # a bone over the door
	for side: float in [-1.0, 1.0]:
		for up: float in [-0.035, 0.035]:
			kit.ball(home + Vector3(side * 0.12, 0.62 + up, 0.42), Vector3(0.09, 0.09, 0.045), Color("#fff6e4"), 10)
	# A perch for the birds.
	var perch := Vector3(31.87, 0, 39.34)
	kit.tube(perch + Vector3(0, 0.03, 0), 0.24, 0.2, 0.06, plank.darkened(0.12), Vector3.ZERO, 18)
	kit.tube(perch + Vector3(0, 0.5, 0), 0.05, 0.04, 0.96, plank, Vector3.ZERO, 10)
	kit.tube(perch + Vector3(0, 1.0, 0), 0.032, 0.032, 1.2, plank.lightened(0.08), Vector3(0, 0, PI / 2.0), 10)
	for side: float in [-1.0, 1.0]:
		kit.ball(perch + Vector3(side * 0.6, 1.0, 0), Vector3.ONE * 0.1, Color("#f0c14b"), 10)
	# A cushion in a basket for the kittens.
	var nest := Vector3(30.85, 0, 39.70)
	kit.tube(nest + Vector3(0, 0.07, 0), 0.46, 0.4, 0.14, Color("#b98148", MeshKit.WOODEN), Vector3.ZERO, 26)
	kit.ring(nest + Vector3(0, 0.15, 0), 0.43, 0.06, Color("#d9a764", MeshKit.WOODEN), Vector3.ZERO, 26)
	kit.ball(nest + Vector3(0, 0.13, 0), Vector3(0.78, 0.14, 0.78), Color("#8f7bd0", MeshKit.CLOTH), 22)
	# Water, food, a ball and some yarn.
	for bowl: Array in [[Vector3(31.65, 0, 39.50), Color("#3f8fd2"), Color("#a9dcec")], [Vector3(32.05, 0, 39.50), Color("#d8432f"), Color("#8a5a34")]]:
		kit.tube(bowl[0] + Vector3(0, 0.05, 0), 0.17, 0.13, 0.1, bowl[1], Vector3.ZERO, 20)
		kit.tube(bowl[0] + Vector3(0, 0.098, 0), 0.14, 0.14, 0.012, bowl[2], Vector3.ZERO, 20)
	kit.ball(Vector3(33.4, 0.11, 41.40), Vector3.ONE * 0.22, Color("#e2574c"), 16)
	kit.ring(Vector3(33.4, 0.11, 41.40), 0.108, 0.012, Color("#fff6e4"), Vector3(0.4, 0, 0.5), 18)
	kit.ball(Vector3(30.5, 0.09, 41.40), Vector3.ONE * 0.18, Color("#d97fa6"), 14)
	for i in 4:
		kit.ring(Vector3(30.5, 0.09, 41.40), 0.09, 0.009, Color("#f0a6c4"), Vector3(i * 0.7, 0, i * 0.9), 16)
	_paw(kit, Vector3(31.9, 1.32, 39.10), 0.34, Color("#e58a3c"))
	kit.tube(Vector3(31.9, 0.55, 39.08), 0.04, 0.04, 1.1, WOOD, Vector3.ZERO, 10)
	add_child(kit.node())


## Three steps on a wooden floor, under a sign with bunting. The animals on it are added by Town.
func _show_stage() -> void:
	var kit := MeshKit.new()
	var floor_wood := Color("#c08a52", MeshKit.WOODEN)
	var middle := Vector3(STAGE.position.x + 2.5, 0, STAGE.position.y + 1.0)
	for i in 10:
		kit.box(middle + Vector3(-2.25 + i * 0.5, 0.08, 0), Vector3(0.485, 0.16, 1.96), floor_wood.darkened(0.06 * (i % 3)))
	kit.box(middle + Vector3(0, 0.07, 0.99), Vector3(5.0, 0.14, 0.05), DARK_WOOD)
	for place in 3:
		var at := STEPS[place]
		var metal := TrophyModels.METALS[place]
		var high := at.y - 0.16
		kit.box(Vector3(at.x, 0.16 + high / 2.0, at.z), Vector3(1.46, high, 1.5), Color("#b5352c", MeshKit.CLOTH))
		kit.box(Vector3(at.x, at.y - 0.02, at.z), Vector3(1.52, 0.05, 1.56), Color("#fff2da", MeshKit.CLOTH))
		kit.box(Vector3(at.x, 0.19, at.z + 0.755), Vector3(1.48, 0.05, 0.03), metal)
		kit.tube(Vector3(at.x, at.y - 0.02, at.z + 0.79), 0.13, 0.13, 0.04, metal, Vector3(PI / 2.0, 0, 0), 22)
		kit.ring(Vector3(at.x, at.y - 0.02, at.z + 0.81), 0.12, 0.018, metal.lightened(0.3), Vector3(PI / 2.0, 0, 0), 22)
		for i in place + 1:
			kit.box(Vector3(at.x + (i - place / 2.0) * 0.05, at.y - 0.02, at.z + 0.82), Vector3(0.024, 0.13, 0.02), Color("#4a2c18"))
	# Two posts with a sign between them, and bunting.
	for side: float in [-1.0, 1.0]:
		var foot := middle + Vector3(side * 2.38, 0, -0.86)
		kit.tube(foot + Vector3(0, 1.4, 0), 0.06, 0.075, 2.8, Color("#fbf6ea", MeshKit.WOODEN), Vector3.ZERO, 14)
		for i in 5:
			kit.ring(foot + Vector3(0, 0.45 + i * 0.5, 0), 0.075, 0.025, Color("#c4402c"), Vector3(0.35, 0, 0), 16)
		kit.ball(foot + Vector3(0, 2.86, 0), Vector3.ONE * 0.2, Color("#f0c14b"), 14)
		# A tub of flowers in front.
		var tub := middle + Vector3(side * 2.3, 0.16, 0.78)
		kit.tube(tub + Vector3(0, 0.1, 0), 0.17, 0.13, 0.2, Color("#8a5630", MeshKit.WOODEN), Vector3.ZERO, 16)
		for i in 7:
			var turn := i * TAU / 7.0
			kit.ball(tub + Vector3(cos(turn) * 0.1, 0.24 + 0.03 * (i % 2), sin(turn) * 0.1), Vector3.ONE * 0.11, [Color("#f07fb4"), Color("#ffd65c"), Color("#fff6fa")][i % 3], 10)
			kit.ball(tub + Vector3(cos(turn) * 0.15, 0.19, sin(turn) * 0.15), Vector3(0.12, 0.07, 0.12), Color("#4f9a34", MeshKit.LEAFY), 8)
	var last := middle + Vector3(-2.38, 2.7, -0.82)
	for i in range(1, 13):
		var p := i / 12.0
		var next := middle + Vector3(lerpf(-2.38, 2.38, p), 2.7 - sin(p * PI) * 0.35, -0.82)
		kit.box((last + next) / 2.0, Vector3(last.distance_to(next), 0.022, 0.022), Color("#efe4d2"), Vector3(0, 0, atan2(next.y - last.y, next.x - last.x)))
		if i < 12:
			kit.prism(next - Vector3(0, 0.13, 0), Vector3(0.24, 0.25, 0.03), [Color("#e2574c"), Color("#ffc84a"), Color("#3f8fd2"), Color("#4aa564")][i % 4], Vector3(0, 0, PI))
		last = next
	_sign(kit, middle + Vector3(0, 3.0, -0.8), "Animal Show")
	add_child(kit.node())


## Too close to a pavement or a building for flowers.
func _taken(at: Vector3) -> bool:
	for rect: Rect2i in PAVED + [STAGE, BUILDINGS["fashion"]["rect"], BUILDINGS["bazaar"]["rect"]]:
		if Rect2(rect).grow(0.45).has_point(Vector2(at.x, at.z)):
			return true
	return false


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
		if edge.grow(1.4).has_point(at) or (at.y > -9.0 and at.y < 0.0 and at.x > -4.0 and at.x < 58.0) or on_way or (at.x > 46.0 and at.y > 18.0 and at.y < 32.0):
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
	var in_beds: Array[Vector3] = []
	for bed in BEDS:
		for x in bed.size.x:
			for y in bed.size.y:
				in_beds.append(Vector3(bed.position.x + x + 0.5, 0.25, bed.position.y + y + 0.5))
	for i in 60:
		var at := Vector3(_random.randf_range(1, 53), 0, _random.randf_range(35.8, 43.8))
		if absf(at.x - 27.0) > 2.2 and not _taken(at):
			flowers.append(at)
	_scatter(_tree(Color("#4f9a34")), greens, 0.9, 1.3, MeshKit.windy(0.26, 0.5), true, _tree(Color("#4f9a34"), true), TREES.size())
	_scatter(_tree(Color("#f27fb8"), true), blossoms, 1.1, 1.3, MeshKit.windy(0.3, 0.5))
	_scatter(_pine(), pines, 0.9, 1.4, MeshKit.windy(0.13, 0.5))
	_scatter(_bush(), bushes, 0.85, 1.2, MeshKit.windy(0.24, 0.05))
	var bloom: Array = [[], [], []]
	for i in in_beds.size():
		bloom[(i / 2 + i / 8) % 3].append(in_beds[i])
	for i in 26:
		var at := Vector3(1.5 + i * 2.05, 0, 35.5 if i % 2 else 43.9)
		if absf(at.x - 27.0) > (7.0 if i % 2 == 0 else 2.0) and not (at.x > 2.4 and at.x < 5.6 and at.z < 40.0) and not (at.x > 37.4 and at.x < 40.6 and at.z < 40.0):
			bloom[i % 3].append(at)
	for i in 12:
		bloom[i % 3].append(Vector3([1.0, 6.4, 11.1, 18.7, 20.6, 33.4, 34.2, 41.6, 43.2, 51.0, 52.2, 19.3][i], 0, 5.35))
	var colors: Array[Color] = [Color("#f07fb4"), Color("#a987e0"), Color("#f6f0f4")]
	for i in 3:
		var spots: Array[Vector3] = []
		spots.assign(bloom[i])
		_scatter(_flower_bush(colors[i]), spots, 0.85, 1.2, MeshKit.windy(0.2, 0.05))
		_stands_at(spots, 0.8)
	_stands_at(greens, 1.1)
	_stands_at(blossoms, 1.1)
	_stands_at(pines, 1.3)
	_stands_at(bushes, 1.0)
	_scatter(_flower_patch(), flowers, 1.0, 1.4, MeshKit.windy(0.3, 0.05))
	var low: Array = [[], [], [], []]
	for i in 700:
		var at := Vector3(_random.randf_range(0.5, 53.5), 0, _random.randf_range(35.4, 44.5))
		if absf(at.x - 27.0) > 1.6 and not _taken(at):
			low[mini(3, i % 12)].append(at)
	_low_plants(low)
	_flutter([Vector3(21, 0, 20), Vector3(33, 0, 20), Vector3(21, 0, 28), Vector3(33, 0, 28), Vector3(23, 0, 39), Vector3(31, 0, 39), Vector3(50, 0, 25), Vector3(10, 0, 39), Vector3(44, 0, 39), Vector3(50, 0, 21)])
