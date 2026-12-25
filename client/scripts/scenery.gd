class_name Scenery
extends Landscape
## The farm: ground, fence, plants, and every building the player owns. Only what is seen.

const FIRST_END := 25  # where the land ended in the south when all of this was drawn. What stands by the gate moves with it.
const GATE_TREES := 20  # trees south of this move with the gate
const SALE := Vector2i(14, 23)
## Where each building is drawn. It then moves as a whole to where the player put it.
const DRAWN := {
	"house": Rect2i(2, 1, 5, 4), "market": Rect2i(13, 1, 4, 2), "mailbox": Rect2i(-1, 4, 1, 1), "orders": Rect2i(20, 2, 2, 1),
	"barn": Rect2i(21, -1, 8, 7), "greenhouse": Rect2i(32, 0, 5, 6),
	"shed": Rect2i(-8, 0, 5, 4), "windmill": Rect2i(-7, -6, 3, 3), "well": Rect2i(-5, 5, 2, 2), "pond": Rect2i(-8, 13, 6, 6),
	"gazebo": Rect2i(-8, 8, 3, 3), "hives": Rect2i(-8, 20, 4, 1), "pergola": Rect2i(33, 8, 4, 3), "trophies": Rect2i(-2, 1, 2, 1),
	"sunflowers": Rect2i(34, 12, 3, 2), "lavender": Rect2i(34, 15, 3, 2), "tulips": Rect2i(34, 18, 3, 2),
	"chicken": Rect2i(23, 7, 8, 5), "cow": Rect2i(23, 13, 10, 7),
	"duck": Rect2i(41, -3, 8, 7), "goat": Rect2i(41, 5, 8, 7), "pig": Rect2i(41, 13, 8, 7),
	"sheep": Rect2i(52, -3, 9, 7), "bunny": Rect2i(52, 5, 9, 7), "horse": Rect2i(52, 13, 9, 7),
}
## Homes of animals. Players tend them from the gate on the west side.
const PENS: Array[String] = ["chicken", "cow", "duck", "goat", "pig", "sheep", "bunny", "horse"]
## What stands on the ground of the barn.
const SILO := Rect2i(21, -1, 2, 2)
const BARN := Rect2i(23, -1, 6, 5)
const HAY := Rect2i(23, 5, 3, 1)
## A lamp stands at the door of each of these.
const VISITED: Array[String] = ["house", "market", "barn", "greenhouse", "shed", "gazebo", "pergola", "chicken", "cow", "duck", "goat", "pig", "sheep", "bunny", "horse"]
const POOL := Vector3(45.3, 1.55, 1.3)  # the ducks' own water where it is drawn: middle in x and z, radius in y
const TREES: Array[Vector2i] = [Vector2i(40, 23), Vector2i(48, 24), Vector2i(40, -6), Vector2i(0, -5), Vector2i(12, -5), Vector2i(18, -5), Vector2i(2, 23), Vector2i(-6, 22), Vector2i(37, 8), Vector2i(37, 21), Vector2i(27, 22), Vector2i(51, -6), Vector2i(60, -6), Vector2i(53, 23), Vector2i(60, 24)]
const BLOSSOMS: Array[Vector2i] = [Vector2i(44, 23), Vector2i(9, -4), Vector2i(-3, 21), Vector2i(17, 23), Vector2i(56, 23), Vector2i(56, -5)]
## Little groves in the open meadow. They make way for what is built there.
const GROVES: Array[Vector2i] = [Vector2i(25, 3), Vector2i(27, 2), Vector2i(26, 5), Vector2i(33, 14), Vector2i(35, 15), Vector2i(45, 4), Vector2i(47, 5), Vector2i(46, 7), Vector2i(55, 12), Vector2i(57, 11), Vector2i(43, 16), Vector2i(29, 19), Vector2i(-6, 1), Vector2i(-7, 3), Vector2i(-6, 13), Vector2i(57, 2)]

var _rotor: Node3D
var _wheel: Node3D
var _trophies: Node3D
var _flag: Node3D  # on the mailbox, up when a gift waits
var _letter: Node3D
var _house_node: MeshInstance3D
var _border: Node3D  # the fence around the farm
static var wind_speed := 0.3  # how fast the windmill turns
var _yard := Rect2i(-9, -7, 32, 32)  # all the ground, up to the fence
var _more := 0  # how much further south the gate is
var _settled := true
var _places := {}  # what stands on the farm -> its tiles
var _built := {}  # the same -> what is drawn there
var _turns := {}  # -> quarter turns to the left
var _ranch_look := {"barn": 1, "fence": 1, "greenhouse": 1}
var _won := []


## places: what stands on the farm -> its tiles. turns: how far each of them is turned.
## yard: all the ground, up to the fence.
## settled: false while the player still looks for a place for the house.
func build(places: Dictionary, turns := {}, land := Rect2i(-9, -7, 32, 32), for_sale := false, settled := true) -> void:
	_settled = settled
	_turns = turns
	_places = places
	painted = true
	_random.seed = 11
	_yard = land
	_wild_in = land
	_more = land.end.y - 1 - FIRST_END
	_farm_ground()
	for kind: String in places:
		if kind != "house":
			_raise(kind)
	paint_house({"roof": ROOF.to_html(false), "walls": WALL.to_html(false), "tier": 1, "doneAt": null})
	_countryside()
	_fence()
	show_ranch(_ranch_look)
	_plants()
	_light_pools()
	for kind: String in places:
		if kind == "barn":
			for part: Rect2i in [SILO, BARN, HAY]:
				_feet.append(turned(kind, places[kind], turn_of(kind), part).grow(-0.1))
		elif kind == "house":
			if settled:
				_feet.append(turned(kind, places[kind], turn_of(kind), Rect2(DRAWN[kind]).grow_side(SIDE_BOTTOM, -0.3)))
		elif kind != "pond" and not kind in PENS:
			_feet.append(Rect2(places[kind]).grow(-0.1))
	_contact(0.02)
	if for_sale:
		_sale_sign()


func turn_of(kind: String) -> int:
	return _turns.get(kind, 0)


## Brings what is drawn for a building to where it stands.
static func standing(kind: String, at: Rect2i, turn: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn * PI / 2.0), _middle(at)) * Transform3D(Basis.IDENTITY, -_middle(DRAWN[kind]))


## The same for a piece of the drawn ground.
static func turned(kind: String, at: Rect2i, turn: int, drawn: Rect2) -> Rect2:
	var to := standing(kind, at, turn)
	var a := to * Vector3(drawn.position.x, 0, drawn.position.y)
	var b := to * Vector3(drawn.end.x, 0, drawn.end.y)
	return Rect2(a.x, a.z, b.x - a.x, b.z - a.z).abs()


## The side where people come in.
static func out(kind: String, turn := 0) -> Vector2i:
	return [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][((3 if kind in PENS else 0) + turn) % 4]


## Draws a building and puts it in its place. Anything it was before goes away.
func _raise(kind: String) -> void:
	if _built.has(kind):
		_built[kind].free()
	var holder := Node3D.new()
	_built[kind] = holder
	_into = holder
	match kind:
		"market":
			_market(DRAWN[kind])
		"mailbox":
			_mailbox()
		"orders":
			_order_board()
		"barn":
			var barn := barn_model(int(_ranch_look["barn"]))
			barn.position = _middle(BARN)
			holder.add_child(barn)
			holder.add_child(Models.node("farm", "silo", _middle(SILO)))
			holder.add_child(Models.node("farm", "bales", _middle(HAY)))
			holder.add_child(Models.node("farm", "barrels", _middle(BARN) + Vector3(-3.55, 0, 2.75)))
		"greenhouse":
			_greenhouse()
			holder.add_child(_greenhouse_front(int(_ranch_look["greenhouse"])))
		"shed":
			_shed()
		"well":
			_well()
		"windmill":
			_windmill()
		"trophies":
			_trophy_stand()
			show_trophies(_won)
		"pond":
			_pond()
		"gazebo":
			_gazebo()
		"hives":
			_hives()
		"pergola":
			_pergola()
		"sunflowers", "lavender", "tulips":
			var flowers := MeshKit.new()
			_flower_bed(flowers, DRAWN[kind], kind)
			var bed := flowers.node()
			bed.material_override = MeshKit.windy(0.08, 0.35)
			holder.add_child(bed)
		_:
			_pen(kind, int(_ranch_look["fence"]))
	_into = self
	add_child(holder)
	holder.transform = standing(kind, _places[kind], turn_of(kind))


## Shows a building somewhere else while the player looks for a place. It may be a new one.
func move(kind: String, to: Rect2i, turn := 0) -> void:
	_places[kind] = to
	_turns[kind] = turn
	if kind == "house":
		_house_node.transform = standing(kind, to, turn) * Transform3D(Basis.IDENTITY, _middle(DRAWN[kind]))
		return
	if not _built.has(kind):
		_raise(kind)
	_built[kind].transform = standing(kind, to, turn)


## Takes away a building that was only tried out.
func drop(kind: String) -> void:
	_places.erase(kind)
	if _built.has(kind):
		_built[kind].free()
		_built.erase(kind)
		if kind == "windmill":
			_rotor = null


## A picture of one building, for the shop. The house has its own.
static func model(kind: String) -> Node3D:
	var alone := Scenery.new()
	alone.process_mode = Node.PROCESS_MODE_DISABLED
	alone._random.seed = 11
	alone._places = {kind: DRAWN[kind]}
	alone._raise(kind)
	var middle := _middle(DRAWN[kind])
	alone.position = -middle
	var holder := Node3D.new()
	holder.add_child(alone)
	return holder


## In front of the door or the gate, where a player stands. Pens open to the west, everything else to the south.
static func front(kind: String, at: Rect2i, turn := 0) -> Vector2i:
	var drawn: Rect2i = DRAWN[kind]
	var tile := Vector2i(drawn.position.x + drawn.size.x / 2 + (1 if kind == "barn" else 0), drawn.end.y)
	if kind in PENS:
		tile = Vector2i(drawn.position.x - 1, drawn.position.y + drawn.size.y / 2)
	return Vector2i(turned(kind, at, turn, Rect2(tile, Vector2.ONE)).get_center().floor())


## Everything that has a place, with the side people come from. Trees keep clear of it.
func taken() -> Array[Rect2i]:
	var list: Array[Rect2i] = []
	for kind: String in _places:
		list.append((_places[kind] as Rect2i).merge(Rect2i(_places[kind].position + out(kind, turn_of(kind)), _places[kind].size)))
	return list


## [green trees, blossom trees]. None stand where something is, or where the first land had none.
func trees() -> Array:
	var used := taken()
	var lists: Array = [[], []]
	for i in 2:
		for tile: Vector2i in [TREES, BLOSSOMS][i]:
			lists[i].append(tile + Vector2i(0, _more) if tile.y > GATE_TREES else tile)
	for i in GROVES.size():
		if not used.any(func(rect: Rect2i) -> bool: return rect.grow(1).has_point(GROVES[i])):
			lists[1 if i % 4 == 3 else 0].append(GROVES[i])
	# On wide land a tree here and there, always the same ones however much is bought later.
	const ROOM := 9
	for x in range(-1, ceili(_yard.end.x / float(ROOM))):
		for y in range(-1, ceili((_yard.end.y - 6) / float(ROOM))):
			var own := hash(Vector2i(x, y))
			var tile := Vector2i(x * ROOM + 1 + own % 7, y * ROOM + 1 + own / 7 % 7)
			if own % 10 < 4 or (tile.y < FIRST_END + 2 and tile.x < 62) or (tile.x < 21 and tile.y < 46) or absi(tile.x - 10) < 4:
				continue
			if not used.any(func(rect: Rect2i) -> bool: return rect.grow(1).has_point(tile)):
				lists[1 if own % 9 == 0 else 0].append(tile)
	var inside := _yard.grow(-1)
	return lists.map(func(list: Array) -> Array: return list.filter(func(tile: Vector2i) -> bool: return inside.has_point(tile) and not used.any(func(rect: Rect2i) -> bool: return rect.has_point(tile))))


func _sale_sign() -> void:
	var kit := MeshKit.new()
	var at := Vector3(SALE.x + 0.5, 0, SALE.y + _more + 0.5)
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(side * 0.9, 0.55, -0.1), Vector3(0.14, 1.1, 0.14), WOOD)
		_planter(kit, at + Vector3(side * 1.3, 0, 0), 0.8)
	_sign(kit, at + Vector3(0, 1.05, 0.05), "More land")
	add_child(kit.node())


## Where animals wander in their home, away from the fence and what stands at the back.
static func roam(kind: String, at: Rect2i, turn := 0) -> Rect2:
	var room := Rect2(DRAWN[kind]).grow(-1.0)
	return turned(kind, at, turn, room if kind in ["chicken", "cow"] else room.grow_side(SIDE_TOP, -1.4))


func _process(delta: float) -> void:
	if _rotor:
		_rotor.rotate_z(delta * wind_speed)
	_wheel.rotate_x(delta * 0.6)


func _farm_ground() -> void:
	# The road ends at the gate. Inside, the player makes the paths.
	var paths: Array[PackedVector2Array] = [[Vector2(10, 34 + _more), Vector2(10, _yard.end.y + 0.4)], [Vector2(-40, 30 + _more), Vector2(_yard.end.x + 30, 30 + _more)]]
	var paved: Array[PackedVector2Array] = [[Vector2(10, _yard.end.y + 0.2), Vector2(10, 27 + _more)]]
	_ground(Rect2(-40, -32, _yard.end.x + 70, 72 + _more), 0.5, paths, paved)


## How much higher the roof sits on each barn.
const LOFTS: Array[float] = [0.0, 0.9, 1.5]
## How much higher the roof sits on each size of house.
const STOREYS: Array[float] = [0.0, 1.1, 1.95, 1.95]


## look: what the server says about the house.
func paint_house(look: Dictionary) -> void:
	if _house_node:
		_house_node.queue_free()
	var tier := int(look["tier"])
	_house_node = house_model(Color(look["roof"]), Color(look["walls"]), tier, look["doneAt"] != null)
	_house_node.transform = standing("house", _places["house"], turn_of("house")) * Transform3D(Basis.IDENTITY, _middle(DRAWN["house"]))
	add_child(_house_node)
	_house_node.add_child(_smoke(grown(Vector3(-1.6, 4.5 + STOREYS[tier - 1], -0.75))))


## The house was drawn small. This is where each point of it goes, so that a door is taller than a person.
static func grown(at: Vector3) -> Vector3:
	return Vector3(at.x * 1.08, minf(at.y, 2.1) * 1.42 + maxf(at.y - 2.1, 0.0) * 1.2, at.z)


## tier: 1 is the starter house, 4 the grand one. building: with the scaffold of the builders.
static func house_model(roof: Color, walls: Color, tier := 1, building := false) -> MeshInstance3D:
	if tier == 1 and not building:
		var house := Models.node("farm", "house_1", Vector3.ZERO, roof, walls)
		house.add_child(_house_greens())
		return house
	var kit := MeshKit.new()
	var trim := TRIM
	roof.a = MeshKit.TILED
	walls.a = MeshKit.PLASTERED
	var shutter := Color(roof.darkened(0.25), MeshKit.WOODEN)
	var wood := WOOD
	var up := Vector3(0, STOREYS[tier - 1], 0)
	var tower := tier == 4  # stands where the windows on the right would be
	kit.box(Vector3(0, 0.1, -0.1), Vector3(4.86, 0.26, 3.56), STONE.darkened(0.12))
	for i in 11:
		kit.box(Vector3(-2.2 + i * 0.44, 0.13, 1.66), Vector3(0.41, 0.24, 0.12), STONE.lightened(0.08 * (i % 3)))
	kit.box(Vector3(0, 1.15, -0.2), Vector3(4.4, 2.0, 3.0), walls)
	# Timber frame with slanted braces.
	for x: float in [-2.16, -0.76, 0.76, 2.16]:
		kit.box(Vector3(x, 1.15, 1.31), Vector3(0.15, 2.0, 0.1), wood)
	for y: float in [0.32, 2.08]:
		kit.box(Vector3(0, y, 1.31), Vector3(4.44, 0.13, 0.1), wood)
	for x: float in [-2.21, 2.21]:
		for z: float in [-1.6, -0.2, 1.2]:
			kit.box(Vector3(x, 1.15, z), Vector3(0.08, 2.0, 0.14), wood)
	# Main roof runs sideways, with a front gable over the porch.
	kit.roof(up + Vector3(0, 2.1, -0.2), 3.4, 1.6, 5.0, roof, walls, PI / 2.0)
	kit.roof(up + Vector3(0, 2.1, 0.45), 2.2, 1.35, 2.4, roof, walls)
	kit.box(up + Vector3(0, 3.05, 1.45), Vector3(0.09, 0.4, 0.06), wood)
	_window(kit, up + Vector3(0, 2.55, 1.45), Vector2(0.42, 0.42))
	for x: float in [-1.45] if tower else [-1.45, 1.45]:
		_window(kit, Vector3(x, 1.25, 1.34), Vector2(0.52, 0.72), shutter, true)
	# Curtains, tied to the sides.
	var curtained := [[Vector3(-1.45, 1.25, 1.34), 0.52, 0.72], [up + Vector3(0, 2.55, 1.45), 0.42, 0.42]]
	if not tower:
		curtained.append([Vector3(1.45, 1.25, 1.34), 0.52, 0.72])
	for spot: Array in curtained:
		for side: float in [-1.0, 1.0]:
			for i in 3:
				var fold: Vector3 = spot[0] + Vector3(side * spot[1] * (0.44 - i * 0.085), spot[2] * (0.06 + i * 0.07), 0.088)
				kit.box(fold, Vector3(spot[1] * 0.075, spot[2] * (0.84 - i * 0.17), 0.012), Color("#fbf3e4").darkened(0.09 * (i % 2)))
		kit.box(spot[0] + Vector3(0, spot[2] * 0.45, 0.09), Vector3(spot[1], spot[2] * 0.09, 0.012), Color("#efd9b4"))
	# Round-topped door with a step, a mat and a lantern.
	kit.box(Vector3(0, 0.98, 1.33), Vector3(0.98, 1.5, 0.08), trim)
	kit.box(Vector3(0, 0.95, 1.37), Vector3(0.78, 1.38, 0.08), shutter)
	for x: float in [-0.18, 0.18]:
		for y: float in [0.65, 1.2]:
			kit.box(Vector3(x, y, 1.42), Vector3(0.26, 0.42, 0.03), shutter.lightened(0.14))
	for y: float in [0.45, 1.46]:
		kit.box(Vector3(-0.2, y, 1.425), Vector3(0.36, 0.05, 0.02), IRON)
	kit.ball(Vector3(0.31, 0.93, 1.45), Vector3.ONE * 0.09, Color("#f0c14b"), 8)
	kit.box(Vector3(0, 0.14, 1.95), Vector3(1.9, 0.2, 0.75), STONE.lightened(0.1))
	kit.box(Vector3(0, 0.25, 1.95), Vector3(0.8, 0.03, 0.42), Color("#b5713c"))
	for side: float in [-0.95, 0.95]:
		kit.box(Vector3(side, 1.05, 2.05), Vector3(0.13, 1.7, 0.13), trim)
		kit.box(Vector3(side * 0.86, 1.72, 2.05), Vector3(0.34, 0.08, 0.08), trim, Vector3(0, 0, 0.75 if side > 0 else -0.75))
		_lantern(kit, Vector3(side * 0.68, 1.35, 1.46))
	kit.slab(Vector3(0, 1.95, 1.8), Vector2(-1.2, 0), Vector2(1.2, 0), 0.95, roof.darkened(0.12))
	for i in 7:
		kit.box(Vector3(-1.02 + i * 0.34, 1.93, 2.27), Vector3(0.3, 0.16, 0.05), roof.lightened(0.08 * (i % 2)))
	# Brick chimney.
	for i in 9:
		kit.box(up + Vector3(-1.6, 2.35 + i * 0.2, -0.75), Vector3(0.62, 0.19, 0.62), Color("#a8604a").darkened(0.1 * (i % 2)))
	kit.box(up + Vector3(-1.6, 4.2, -0.75), Vector3(0.8, 0.14, 0.8), STONE.lightened(0.1))
	kit.tube(up + Vector3(-1.6, 4.36, -0.75), 0.17, 0.15, 0.24, Color("#8a4a38"))
	if tier > 1:
		_upstairs(kit, tier, roof, walls, shutter)
	if tower:
		_tower(kit, Vector3(1.72, 0, 1.12), roof, walls, shutter)
	if building:
		_scaffold(kit, 2.1 + up.y)
	for i in kit._verts.size():
		kit._verts[i] = grown(kit._verts[i])
	# Moss where the wall meets the ground.
	for i in 26:
		var x := fposmod(i * 0.618, 1.0) * 4.7 - 2.35
		if absf(x) > 1.0:
			kit.ball(Vector3(x, 0.02 + 0.05 * (i % 3), 1.73), Vector3(0.16 + 0.05 * (i % 4), 0.07, 0.06), Color("#6f8f3c", MeshKit.LEAFY), 6)
	for side: float in [-1.55, 1.55]:
		for i in 6:
			var at := Vector3(side + (i - 2.5) * 0.24, 0.24, 1.88 + 0.08 * (i % 2))
			kit.ball(at, Vector3(0.34, 0.32, 0.32), Color("#4d8f35", MeshKit.LEAFY), 7)
			kit.leaves(at, Vector3(0.32, 0.3, 0.3), 7, 0.14, Color("#62a843"), 0.1)
			kit.ball(at + Vector3(0, 0.18, 0.06), Vector3.ONE * 0.13, PETALS[i % 4], 6)
	return kit.node()


## What grows on the first house: flowers under the windows and along the walls, and ivy up a post.
static func _house_greens() -> MeshInstance3D:
	var plant := Foliage.new(21)
	var green := Color("#4f9a35")
	for side: float in [-1.0, 1.0]:
		var box := Vector3(side * 1.8, 1.16, 1.16)
		for i in 5:
			var at := box + Vector3((i - 2) * 0.16, 0, 0.02 * (i % 2))
			plant.bunch(at, Vector3(0, 0.8, 0.6), 0.27, Foliage.SMALL, green.lightened(0.05 * (i % 2)), i * 1.1)
			plant.bunch(at + Vector3(0.03, 0.08, 0.05), Vector3(0, 0.9, 0.5), 0.17, Foliage.BLOSSOM, PETALS[i % 4], i * 1.7)
		for i in 4:  # along the wall
			var at := Vector3(side * (1.42 + i * 0.27), 0.16, 1.26 + 0.05 * (i % 2))
			if absf(at.x) > 1.75 and at.x > 0.0:
				continue  # the barrel stands here
			plant.bunch(at, Vector3(0, 0.8, 0.6), 0.46, Foliage.SMALL, green.darkened(0.06 * (i % 2)), i * 0.9)
			plant.bunch(at + Vector3(0.02, 0.15, 0.08), Vector3(0, 0.9, 0.5), 0.24, Foliage.BLOSSOM, PETALS[(i + 1) % 4], i * 1.3)
	for i in 11:  # ivy
		var up := i / 10.0
		plant.bunch(Vector3(1.2 + 0.09 * sin(i * 2.3), 0.2 + 2.35 * up, 1.56), Vector3(0.2, 0.5, 0.8), 0.4 - 0.12 * up, Foliage.SMALL, green.lightened(0.08 * up), i * 1.9)
		if i > 7:
			plant.bunch(Vector3(1.2 - 0.17 * (i - 7), 2.56, 1.6), Vector3(0, 0.5, 0.8), 0.26, Foliage.SMALL, green.lightened(0.1), i * 1.2)
	var greens := MeshInstance3D.new()
	greens.mesh = plant.onto(ArrayMesh.new(), 0.03, 0.3)
	return greens


## What a bigger house has above the first floor.
static func _upstairs(kit: MeshKit, tier: int, roof: Color, walls: Color, shutter: Color) -> void:
	var tall := STOREYS[tier - 1]
	var sides: Array = [-1.45] if tier == 4 else [-1.45, 1.45]
	kit.box(Vector3(0, 2.1 + tall / 2.0, -0.2), Vector3(4.4, tall + 0.1, 3.0), walls)
	for x: float in [-2.16, -0.76, 0.76, 2.16]:
		kit.box(Vector3(x, 2.12 + tall / 2.0, 1.31), Vector3(0.15, tall, 0.1), WOOD)
	kit.box(Vector3(0, 2.08 + tall, 1.31), Vector3(4.44, 0.13, 0.1), WOOD)
	for x: float in [-2.21, 2.21]:
		kit.box(Vector3(x, 2.12, -0.2), Vector3(0.08, 0.13, 3.0), WOOD)
		for z: float in [-1.6, -0.2, 1.2]:
			kit.box(Vector3(x, 2.12 + tall / 2.0, z), Vector3(0.08, tall, 0.14), WOOD)
	if tier == 2:
		for x: float in sides:
			_window(kit, Vector3(x, 2.46, 1.34), Vector2(0.56, 0.44), shutter)
	else:
		for x: float in sides:
			_window(kit, Vector3(x, 3.16, 1.34), Vector2(0.52, 0.78), shutter, true)
		_balcony(kit, tier == 4)
		# A second chimney.
		for i in 7:
			kit.box(Vector3(1.6, 2.75 + tall + i * 0.2, -0.75), Vector3(0.5, 0.19, 0.5), Color("#a8604a").darkened(0.1 * (i % 2)))
		kit.box(Vector3(1.6, 4.2 + tall, -0.75), Vector3(0.66, 0.12, 0.66), STONE.lightened(0.1))
		# Cut stones up the corners.
		for i in 10:
			for x: float in [-2.2, 2.2]:
				kit.box(Vector3(x, 0.42 + i * 0.37, 1.32), Vector3(0.36 if i % 2 else 0.24, 0.33, 0.16), STONE.lightened(0.06 * (i % 3)))
	# Roses climb up beside the window.
	for i in 16:
		var t := i / 15.0
		var at := Vector3(-2.28 + 0.13 * sin(i * 1.9) + 0.35 * t * t, 0.3 + t * (1.9 + tall * 0.7), 1.42)
		kit.ball(at, Vector3(0.3, 0.3, 0.16), Color("#4d8f35", MeshKit.LEAFY), 6)
		kit.leaves(at, Vector3(0.3, 0.3, 0.18), 6, 0.13, Color("#62a843"), -0.2)
		if i % 2 == 0:
			blossom(kit, at + Vector3(0.05, 0.05, 0.12), 0.09, PETALS[0] if i % 4 else PETALS[1])
	for side: float in [-1.0, 1.0]:
		_planter(kit, Vector3(side * 1.12, 0.05, 2.12), 0.8)
	# A golden rooster turns with the wind.
	var top := Vector3(0, 3.86 + tall, -0.2)
	kit.tube(top + Vector3(0, 0.22, 0), 0.03, 0.02, 0.5, IRON)
	kit.box(top + Vector3(0, 0.3, 0), Vector3(0.5, 0.025, 0.025), IRON)
	kit.ball(top + Vector3(0, 0.55, 0), Vector3(0.3, 0.2, 0.08), GOLD, 10)
	kit.ball(top + Vector3(0.13, 0.67, 0), Vector3(0.13, 0.15, 0.07), GOLD, 8)
	kit.prism(top + Vector3(0.23, 0.66, 0), Vector3(0.06, 0.09, 0.04), Color("#e0862c"), Vector3(0, 0, -PI / 2.0))
	kit.ball(top + Vector3(0.13, 0.77, 0), Vector3(0.1, 0.07, 0.04), Color("#d63f31"), 7)
	for i in 3:
		kit.leaf(top + Vector3(-0.1, 0.56, 0), Vector3(-0.16, 0.06 + 0.07 * i, 0), 0.08, GOLD.darkened(0.1 * i))


## Over the porch, with a glass door. The grand one has round pillars below and gold on the rail.
static func _balcony(kit: MeshKit, grand: bool) -> void:
	var glass := MeshKit.glowing(Color("#ffd98a"))
	kit.box(Vector3(0, 2.98, 1.33), Vector3(1.12, 1.56, 0.08), TRIM)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.25, 2.96, 1.37), Vector3(0.42, 1.4, 0.06), glass)
		for y: float in [2.62, 3.08, 3.42]:
			kit.box(Vector3(side * 0.25, y, 1.41), Vector3(0.44, 0.05, 0.04), TRIM)
		for i in 3:
			kit.box(Vector3(side * (0.43 - i * 0.06), 3.0 + i * 0.05, 1.405), Vector3(0.05, 1.28 - i * 0.12, 0.012), Color("#fbf3e4").darkened(0.09 * (i % 2)))
		kit.ball(Vector3(side * 0.06, 2.92, 1.43), Vector3.ONE * 0.06, GOLD, 8)
	kit.box(Vector3(0, 2.1, 1.86), Vector3(2.5, 0.14, 1.12), STONE.lightened(0.12) if grand else WOOD.lightened(0.1))
	var rail := Color("#fffaf0", MeshKit.WOODEN)
	for i in 13:
		var x := lerpf(-1.16, 1.16, i / 12.0)
		kit.tube(Vector3(x, 2.38, 2.34), 0.035, 0.025, 0.42, rail, Vector3.ZERO, 8)
		kit.ball(Vector3(x, 2.3, 2.34), Vector3(0.09, 0.14, 0.09), rail, 8)
	for side: float in [-1.18, 1.18]:
		for i in 4:
			kit.tube(Vector3(side, 2.38, 1.5 + i * 0.22), 0.035, 0.025, 0.42, rail, Vector3.ZERO, 8)
		kit.box(Vector3(side, 2.62, 1.86), Vector3(0.1, 0.07, 1.06), rail)
		kit.box(Vector3(side, 2.42, 2.34), Vector3(0.14, 0.56, 0.14), rail)
		kit.ball(Vector3(side, 2.78, 2.34), Vector3.ONE * 0.18, GOLD if grand else rail, 12)
	kit.box(Vector3(0, 2.62, 2.34), Vector3(2.4, 0.07, 0.1), rail)
	_flower_box(kit, Vector3(0, 2.5, 2.47), 1.5)
	if grand:
		for side: float in [-0.95, 0.95]:
			kit.tube(Vector3(side, 1.1, 2.12), 0.15, 0.12, 1.72, Color("#fffaf0"), Vector3.ZERO, 18)
			kit.tube(Vector3(side, 0.3, 2.12), 0.2, 0.17, 0.14, STONE.lightened(0.15), Vector3.ZERO, 18)
			kit.tube(Vector3(side, 1.94, 2.12), 0.14, 0.21, 0.16, Color("#fffaf0"), Vector3.ZERO, 18)
			kit.ring(Vector3(side, 1.84, 2.12), 0.135, 0.022, GOLD, Vector3.ZERO, 18)


## A round tower with a pointed roof and a flag.
static func _tower(kit: MeshKit, at: Vector3, roof: Color, walls: Color, shutter: Color) -> void:
	var eaves := 4.75
	kit.tube(at + Vector3(0, 0.2, 0), 0.86, 0.82, 0.42, STONE, Vector3.ZERO, 24)
	kit.tube(at + Vector3(0, eaves / 2.0, 0), 0.75, 0.75, eaves, walls, Vector3.ZERO, 28)
	for y: float in [2.1, 3.7, eaves - 0.06]:
		kit.ring(at + Vector3(0, y, 0), 0.76, 0.05, WOOD, Vector3.ZERO, 28)
	for i in 14:
		var angle := i * TAU / 14.0
		kit.box(at + Vector3(sin(angle) * 0.82, eaves - 0.2, cos(angle) * 0.82), Vector3(0.09, 0.2, 0.16), WOOD, Vector3(0, angle, 0))
	_window(kit, at + Vector3(0, 1.25, 0.74), Vector2(0.5, 0.78), shutter, true)
	_window(kit, at + Vector3(0, 2.92, 0.74), Vector2(0.5, 0.78), shutter, true)
	_window(kit, at + Vector3(0, 4.2, 0.74), Vector2(0.4, 0.42))
	# Rows of tiles, each lying on the one below.
	var rows := 9
	for row in rows:
		var low := 1.02 * (1.0 - row / float(rows))
		var next := 1.02 * (1.0 - (row + 1.0) / rows)
		var y := eaves + row * 0.19
		kit.tube(at + Vector3(0, y + 0.1, 0), low, next + 0.02, 0.2, roof.darkened(0.28), Vector3.ZERO, 24)
		var count := maxi(5, roundi(low * 20.0))
		for i in count:
			var angle := (i + 0.5 * (row % 2)) * TAU / count
			var out := Vector3(sin(angle), 0, cos(angle))
			var tint := roof.darkened(0.16 * fposmod(sin(row * 12.9 + i * 78.2) * 437.5, 1.0))
			kit.ball(at + Vector3(0, y + 0.05, 0) + out * (low - 0.03), Vector3(TAU * low / count * 1.05, 0.28, 0.08), tint, 8, Vector3(-0.45, angle, 0))
	var tip := at + Vector3(0, eaves + rows * 0.19, 0)
	kit.ball(tip, Vector3.ONE * 0.2, GOLD, 12)
	kit.tube(tip + Vector3(0, 0.38, 0), 0.025, 0.018, 0.7, GOLD.darkened(0.1))
	kit.box(tip + Vector3(0.25, 0.58, 0), Vector3(0.48, 0.26, 0.025), Color(roof.lightened(0.12), MeshKit.CLOTH), Vector3(0, 0.2, 0.05))
	kit.ball(tip + Vector3(0.25, 0.58, 0.02), Vector3(0.14, 0.14, 0.03), Color("#fff6df"), 10, Vector3(0, 0.2, 0))


## Poles, planks and a ladder. The door stays free.
static func _scaffold(kit: MeshKit, eaves: float) -> void:
	var pole := Color("#c79a5f", MeshKit.WOODEN)
	var tall := eaves + 1.5
	for x: float in [-2.5, -1.25, 1.25, 2.5]:
		kit.tube(Vector3(x, tall / 2.0, 2.45), 0.055, 0.045, tall, pole.darkened(0.1), Vector3.ZERO, 8)
	for level: float in [eaves + 0.05, eaves + 1.05]:
		kit.capsule(Vector3(0, level, 2.45), 0.04, 5.3, pole, Vector3(0, 0, PI / 2.0), 8)
	for i in 3:
		kit.box(Vector3(0, eaves + 0.12, 1.95 + i * 0.2), Vector3(5.2, 0.05, 0.18), pole.lightened(0.05 * i))
	for side: float in [-1.0, 1.0]:
		kit.capsule(Vector3(side * 1.88, eaves / 2.0 + 0.1, 2.5), 0.035, eaves * 1.12, pole.darkened(0.15), Vector3(0, 0, side * 0.52), 8)
	# The ladder leans on the planks.
	for x: float in [-2.3, -1.9]:
		kit.box(Vector3(x, eaves / 2.0 + 0.15, 2.72), Vector3(0.06, eaves + 0.5, 0.06), pole.darkened(0.2), Vector3(-0.12, 0, 0))
	for i in int(eaves / 0.3):
		kit.box(Vector3(-2.1, 0.3 + i * 0.3, 2.72 + (eaves / 2.0 - 0.15 - i * 0.3) * 0.12), Vector3(0.4, 0.045, 0.05), pole)
	# New planks, a pot of paint and a cloth over the unfinished part.
	for i in 6:
		kit.box(Vector3(1.9, 0.08 + (i / 2) * 0.09, 2.62 + (i % 2) * 0.22), Vector3(1.3, 0.08, 0.2), pole.lightened(0.06 * (i % 3)))
	kit.tube(Vector3(0.6, eaves + 0.27, 2.15), 0.1, 0.11, 0.22, Color("#dfe4e8"))
	kit.tube(Vector3(0.6, eaves + 0.385, 2.15), 0.095, 0.095, 0.01, Color("#4a8fd0"))
	for i in 9:
		kit.capsule(Vector3(1.5 + i * 0.12, eaves + 0.62, 2.42), 0.07, 0.95, Color("#5b93c4", MeshKit.CLOTH).darkened(0.09 * (i % 2)), Vector3.ZERO, 8)


func _market(rect: Rect2i) -> void:
	var c := _middle(rect)
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 0.03, 0), Vector3(3.9, 0.08, 1.95), WOOD.darkened(0.2))
	for i in 9:
		kit.box(c + Vector3(-1.6 + i * 0.4, 0.45, 0.88), Vector3(0.37, 0.82, 0.07), WOOD.lightened(0.07 * (i % 3)))
	kit.box(c + Vector3(0, 0.45, 0.52), Vector3(3.56, 0.84, 0.66), DARK_WOOD)
	kit.box(c + Vector3(0, 0.88, 0.58), Vector3(3.8, 0.08, 0.84), WOOD.lightened(0.2))
	for side: float in [-1.75, 1.75]:
		kit.box(c + Vector3(side, 1.1, 0.12), Vector3(0.13, 2.2, 0.13), DARK_WOOD)
		kit.box(c + Vector3(side, 1.25, -0.8), Vector3(0.13, 2.5, 0.13), DARK_WOOD)
	_lantern(kit, c + Vector3(1.55, 1.78, 0.25))
	# Striped cloth with a scalloped edge.
	for i in 9:
		var cloth := Color("#d63f31", MeshKit.FUR) if i % 2 == 0 else Color("#fff7ea", MeshKit.FUR)
		var x := -1.76 + i * 0.44
		kit.box(c + Vector3(x, 2.3, -0.42), Vector3(0.44, 0.08, 1.4), cloth, Vector3(0.22, 0, 0))
		kit.ball(c + Vector3(x, 2.1, 0.27), Vector3(0.43, 0.34, 0.07), cloth, 10)
	var goods: Array[Color] = [Color("#ea2f22"), Color("#f28322"), Color("#ffd23c"), Color("#8fcf5a")]
	for crate in 4:
		var x := -1.32 + crate * 0.86
		kit.box(c + Vector3(x, 0.96, 0.56), Vector3(0.76, 0.1, 0.6), DARK_WOOD, Vector3(0.12, 0, 0))
		for z: float in [0.27, 0.86]:
			kit.box(c + Vector3(x, 1.0, z), Vector3(0.78, 0.14, 0.05), WOOD.lightened(0.15))
		for i in 8:
			var at := c + Vector3(x - 0.27 + (i % 4) * 0.18, 1.07 + 0.04 * (i % 2), 0.44 + (i / 4) * 0.23)
			match crate:
				1:
					kit.tube(at, 0.08, 0.02, 0.3, goods[1], Vector3(PI / 2.0 + 0.2, 0, 0), 7)
					kit.leaf(at + Vector3(0, 0, -0.12), Vector3(0.03, 0.12, -0.12), 0.1, Color("#4c9a35"))
				2:
					kit.ball(at, Vector3(0.14, 0.14, 0.32), goods[2], 7)
					kit.leaf(at + Vector3(0, -0.02, 0.05), Vector3(0.07, 0.06, 0.16), 0.1, Color("#79c043"))
				_:
					kit.ball(at, Vector3.ONE * 0.2, goods[crate], 8)
					kit.leaf(at + Vector3(0, 0.08, 0), Vector3(0.08, 0.03, 0.05), 0.06, Color("#3f8a2f"))
	kit.box(c + Vector3(-1.45, 0.62, 0.95), Vector3(0.5, 0.34, 0.04), Color("#33241a"))
	kit.ball(c + Vector3(-1.45, 0.62, 0.98), Vector3(0.2, 0.2, 0.05), Color("#f0c14b"), 10)
	_barrel(kit, c + Vector3(1.72, 0, 1.0))
	for i in 5:
		kit.ball(c + Vector3(1.72 + cos(i * 1.3) * 0.1, 0.66, 1.0 + sin(i * 1.3) * 0.1), Vector3.ONE * 0.17, Color("#e2472f"), 7)
	# The seller.
	var who := c + Vector3(0, 0, -0.05)
	kit.box(who + Vector3(0, 1.05, 0), Vector3(0.46, 0.7, 0.28), Color("#3e8e7e", MeshKit.FUR))
	kit.box(who + Vector3(0, 1.0, 0.13), Vector3(0.32, 0.6, 0.05), Color("#fff3da"))
	for side: float in [-1.0, 1.0]:
		kit.capsule(who + Vector3(side * 0.28, 1.08, 0.12), 0.07, 0.42, Color("#3e8e7e", MeshKit.FUR), Vector3(-0.6, 0, side * 0.12))
		kit.ball(who + Vector3(side * 0.3, 0.95, 0.27), Vector3.ONE * 0.13, Color("#c98d63"), 7)
		kit.ball(who + Vector3(side * 0.07, 1.62, 0.17), Vector3(0.05, 0.065, 0.03), Color("#222222"), 6)
		kit.ball(who + Vector3(side * 0.12, 1.55, 0.155), Vector3(0.07, 0.045, 0.03), Color("#e58a72"), 6)
	kit.ball(who + Vector3(0, 1.6, 0), Vector3(0.36, 0.39, 0.36), Color("#c98d63"), 12)
	kit.ball(who + Vector3(0, 1.68, -0.05), Vector3(0.4, 0.33, 0.38), Color("#3a2a22", MeshKit.FUR), 10)
	kit.tube(who + Vector3(0, 1.79, 0), 0.32, 0.3, 0.04, Color("#e8c46b"))
	kit.tube(who + Vector3(0, 1.88, 0), 0.18, 0.15, 0.15, Color("#e8c46b"))
	_into.add_child(kit.node())


static func barn_model(step := 1) -> MeshInstance3D:
	if step == 1:
		return Models.node("farm", "barn_1")
	var c := Vector3.ZERO
	var tall_by := LOFTS[step - 1]
	var up := Vector3(0, tall_by, 0)
	var red := Color("#b3302a", MeshKit.WOODEN)
	var trim := TRIM
	var kit := MeshKit.new()
	kit.box(c + Vector3(0, 1.3 + tall_by / 2.0, -0.2), Vector3(5.0, 2.6 + tall_by, 4.0), red)
	var front := c + Vector3(0, 0, 1.82)
	var outline := PackedVector2Array([Vector2(-2.5, 2.6), Vector2(2.5, 2.6), Vector2(1.6, 4.0), Vector2(0, 4.7), Vector2(-1.6, 4.0)])
	kit.wall(front + up, outline, red)
	kit.box(c + Vector3(0, 0.12, -0.2), Vector3(5.2, 0.26, 4.2), STONE)
	for i in 15:
		var x := -2.33 + i * 0.333
		var tall := 2.55 + (minf(1.0, (2.5 - absf(x)) / 0.9) * 1.4 + maxf(0.0, (1.6 - absf(x)) / 1.6) * 0.65) + tall_by
		kit.box(front + Vector3(x, tall / 2.0 + 0.08, -0.01), Vector3(0.3, tall, 0.05), red.darkened(0.07 * (i % 3)))
	for side: float in [-1.0, 1.0]:
		kit.box(front + Vector3(side * 2.45, 1.35 + tall_by / 2.0, 0.03), Vector3(0.16, 2.6 + tall_by, 0.1), trim)
		_window(kit, front + Vector3(side * 1.85, 1.5, 0.05), Vector2(0.4, 0.5), trim)
		_lantern(kit, front + Vector3(side * 1.42, 2.25, 0.12))
		for i in 4:
			kit.box(c + Vector3(side * 2.52, 1.45 + tall_by / 2.0, -1.7 + i), Vector3(0.05, 2.2 + tall_by, 0.1), red.darkened(0.2))
	for y: float in [2.68] if step == 1 else [2.68, 2.68 + tall_by]:
		kit.box(front + Vector3(0, y, 0.04), Vector3(5.0, 0.13, 0.1), trim)
	for side: float in [-1.0, 1.0]:
		for piece: Array in [[Vector2(side * 1.6, 4.1), Vector2(side * 2.75, 2.35)], [Vector2(0, 4.82), Vector2(side * 1.68, 4.08)]]:
			kit.slab(up + Vector3(0, 0, -0.1), piece[0], piece[1], 4.4, SLATE.darkened(0.25))
			kit._shingles(up + Vector3(0, 0, -0.1), piece[0], piece[1], 4.4, Color(SLATE.lightened(0.08), MeshKit.TILED), 0.0)
		kit.slab(front + up + Vector3(0, 0, 0.28), Vector2(side * 2.72, 2.35), Vector2(side * 1.6, 4.0), 0.1, trim)
		kit.slab(front + up + Vector3(0, 0, 0.28), Vector2(side * 1.6, 4.0), Vector2(0, 4.7), 0.1, trim)
		kit.box(front + Vector3(side * 0.62, 1.05, 0.03), Vector3(1.2, 2.0, 0.08), red.lightened(0.06))
		for y: float in [0.1, 2.0]:
			kit.box(front + Vector3(side * 0.62, y, 0.08), Vector3(1.24, 0.12, 0.06), trim)
		for x: float in [0.04, 1.2]:
			kit.box(front + Vector3(side * x, 1.05, 0.08), Vector3(0.12, 2.0, 0.06), trim)
		for tilt: float in [-1.0, 1.0]:
			kit.box(front + Vector3(side * 0.62, 1.05, 0.08), Vector3(0.1, 2.15, 0.05), trim, Vector3(0, 0, tilt * 0.53))
	kit.box(front + up + Vector3(0, 3.45, 0.03), Vector3(1.0, 0.95, 0.06), trim)
	kit.box(front + up + Vector3(0, 3.45, 0.05), Vector3(0.78, 0.73, 0.06), DARK_WOOD)
	for i in 9:
		kit.leaf(front + up + Vector3(-0.32 + i * 0.08, 3.14, 0.09), Vector3(0.05 * (i % 3 - 1), 0.26 + 0.08 * (i % 2), 0.1), 0.08, Color("#ebc55a"))
	kit.box(front + up + Vector3(0, 4.35, 0.35), Vector3(0.14, 0.14, 0.9), DARK_WOOD)
	kit.box(front + up + Vector3(0, 4.0, 0.7), Vector3(0.03, 0.6, 0.03), Color("#c9b28a"))
	kit.ring(front + up + Vector3(0, 3.68, 0.7), 0.08, 0.025, IRON, Vector3(PI / 2.0, 0, 0), 10)
	# Weathervane with a rooster.
	var vane := up + Vector3(0, 4.9, -0.6)
	var metal := GOLD if step == 3 else IRON
	kit.box(vane + Vector3(0, 0.12, 0), Vector3(0.7, 0.5, 0.7), trim)
	kit.prism(vane + Vector3(0, 0.55, 0), Vector3(0.95, 0.4, 0.95), SLATE)
	kit.tube(vane + Vector3(0, 0.95, 0), 0.025, 0.025, 0.6, metal)
	kit.box(vane + Vector3(0, 1.05, 0), Vector3(0.6, 0.04, 0.04), metal)
	kit.ball(vane + Vector3(0, 1.35, 0), Vector3(0.36, 0.24, 0.07), metal, 8)
	kit.ball(vane + Vector3(0.17, 1.5, 0), Vector3(0.15, 0.2, 0.06), metal, 8)
	kit.ball(vane + Vector3(-0.2, 1.48, 0), Vector3(0.2, 0.3, 0.05), metal, 8)
	if step > 1:
		_barn_finery(kit, front, tall_by, step, red)
	return kit.node()


## What a better barn has: windows for the hay loft and flowers, and the grand one stone corners and a llama on its sign.
static func _barn_finery(kit: MeshKit, front: Vector3, tall_by: float, step: int, red: Color) -> void:
	var loft := 2.72 + tall_by / 2.0
	for x: float in [-1.85, 1.85]:
		_window(kit, front + Vector3(x, loft, 0.05), Vector2(0.5, 0.42 + tall_by * 0.15), TRIM)
		_flower_box(kit, front + Vector3(x, 1.02, 0.2), 0.8)
	for i in 5:
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * 2.54, loft, -1.7 + i * 0.8), Vector3(0.05, 0.4, 0.44), TRIM)
			kit.box(Vector3(side * 2.56, loft, -1.7 + i * 0.8), Vector3(0.05, 0.3, 0.34), MeshKit.glowing(Color("#ffd98a")))
	for side: float in [-1.0, 1.0]:
		_planter(kit, front + Vector3(side * 1.5, 0.05, 0.42), 0.95)
	if step == 2:
		for i in 7:  # a hatch for the hay
			kit.box(front + Vector3(-0.54 + i * 0.18, loft, 0.05), Vector3(0.17, 0.62, 0.06), red.lightened(0.05 * (i % 2)))
		for y: float in [-0.33, 0.33]:
			kit.box(front + Vector3(0, loft + y, 0.08), Vector3(1.36, 0.09, 0.06), TRIM)
		return
	# Cut stones up the corners and along the ground.
	for i in 11:
		for x: float in [-2.45, 2.45]:
			kit.box(front + Vector3(x, 0.36 + i * 0.36, 0.05), Vector3(0.46 if i % 2 else 0.32, 0.33, 0.2), STONE.lightened(0.06 * (i % 3)))
	for i in 12:
		var x := -2.2 + i * 0.4
		if absf(x) > 1.35:
			for row in 2:
				kit.box(front + Vector3(x + 0.1 * row, 0.32 + row * 0.24, 0.06), Vector3(0.38, 0.22, 0.12), STONE.darkened(0.05 * ((i + row) % 3)))
	var sign := front + Vector3(0, loft, 0.1)
	kit.tube(sign, 0.62, 0.62, 0.1, GOLD, Vector3(PI / 2.0, 0, 0), 28)
	kit.tube(sign + Vector3(0, 0, 0.03), 0.54, 0.54, 0.1, Color("#3f7f4a"), Vector3(PI / 2.0, 0, 0), 28)
	var white := Color("#fffaf0")
	kit.ball(sign + Vector3(0, -0.3, 0.1), Vector3(0.44, 0.34, 0.1), white, 14)
	kit.ball(sign + Vector3(0, -0.06, 0.11), Vector3(0.2, 0.5, 0.1), white, 14)
	kit.ball(sign + Vector3(0, 0.18, 0.13), Vector3(0.3, 0.26, 0.12), white, 14)
	kit.ball(sign + Vector3(0, 0.12, 0.19), Vector3(0.17, 0.13, 0.06), Color("#e9d3bb"), 12)
	kit.ball(sign + Vector3(0, 0.15, 0.22), Vector3(0.05, 0.035, 0.03), Color("#6b4a3a"), 8)
	for side: float in [-1.0, 1.0]:
		kit.ball(sign + Vector3(side * 0.09, 0.37, 0.12), Vector3(0.08, 0.2, 0.06), white, 8)
		kit.ball(sign + Vector3(side * 0.08, 0.21, 0.19), Vector3.ONE * 0.04, Color("#2a201c"), 8)
	# Little flags from corner to corner.
	for i in 17:
		var t := i / 16.0
		var at := front + Vector3(lerpf(-2.4, 2.4, t), 2.62 - 0.28 * sin(t * PI), 0.24)
		kit.box(at, Vector3(0.31, 0.02, 0.02), TRIM, Vector3(0, 0, -0.17 * cos(t * PI)))
		kit.prism(at - Vector3(0, 0.12, 0), Vector3(0.2, 0.22, 0.02), [Color("#ffd23c"), Color("#5fa8d8"), Color("#fff7ea"), Color("#8fcf5a")][i % 4], Vector3(0, 0, PI))


## What stands beside the barn, once there is one.
func _silo() -> MeshInstance3D:
	var red := Color("#b3302a", MeshKit.WOODEN)
	var trim := TRIM
	var kit := MeshKit.new()
	var silo := _middle(SILO)
	kit.tube(silo + Vector3(0, 0.12, 0), 1.0, 0.98, 0.26, STONE)
	kit.tube(silo + Vector3(0, 2.4, 0), 0.92, 0.92, 4.8, red.lightened(0.05))
	for i in 5:
		kit.tube(silo + Vector3(0, 0.6 + i * 0.95, 0), 0.96, 0.96, 0.1, trim.darkened(0.12))
	kit.ball(silo + Vector3(0, 4.8, 0), Vector3(1.96, 1.5, 1.96), Color("#c3ccd4"), 18)
	kit.ball(silo + Vector3(0, 5.55, 0), Vector3(0.3, 0.2, 0.3), Color("#8d979f"), 8)
	for i in 8:
		var angle := TAU * i / 8.0
		kit.box(silo + Vector3(cos(angle) * 0.62, 5.28, sin(angle) * 0.62), Vector3(0.05, 0.05, 0.8), Color("#9aa5ad"), Vector3(0.72, PI / 2.0 - angle, 0))
	for x: float in [-0.16, 0.16]:
		kit.box(silo + Vector3(x, 2.5, 0.98), Vector3(0.05, 4.4, 0.05), Color("#dfe4e8"))
	for i in 12:
		kit.box(silo + Vector3(0, 0.6 + i * 0.35, 0.98), Vector3(0.32, 0.05, 0.05), Color("#dfe4e8"))
	for spot: Array in [[-0.95, 0.31, 0.0], [0.0, 0.31, 0.06], [0.95, 0.31, 0.0], [-0.45, 0.88, 0.05]]:
		_hay(kit, _middle(HAY) + Vector3(spot[0], spot[1], 0), spot[2])
	# A fork leans on the pile.
	var fork := _middle(HAY) + Vector3(0.65, 0.62, 0.3)
	kit.box(fork, Vector3(0.05, 1.3, 0.05), WOOD.lightened(0.2), Vector3(-0.2, 0, 0.35))
	for x: float in [-0.09, 0.0, 0.09]:
		kit.box(fork + Vector3(-0.26 + x, 0.76, -0.16), Vector3(0.025, 0.3, 0.025), IRON, Vector3(-0.2, 0, 0.35))
	return kit.node()


func _hay(kit: MeshKit, at: Vector3, turn: float) -> void:
	var straw := Color("#e6bd4e")
	kit.box(at, Vector3(0.86, 0.58, 0.68), straw, Vector3(0, turn * 3.0, 0))
	for x: float in [-0.22, 0.22]:
		kit.box(at + Vector3(x, 0, 0), Vector3(0.045, 0.6, 0.71), Color("#a5703a"), Vector3(0, turn * 3.0, 0))
	for i in 12:
		kit.leaf(at + Vector3(-0.36 + (i % 6) * 0.145, 0.27 if i < 6 else -0.2, 0.33), Vector3(0.05 * (i % 3 - 1), 0.07, 0.11), 0.05, straw.lightened(0.15))


func _greenhouse() -> void:
	var c := _middle(DRAWN["greenhouse"])
	var frame := MeshKit.new()
	var white := Color("#eef4f4")
	frame.box(c + Vector3(0, 0.15, 0), Vector3(4.3, 0.3, 5.0), STONE)
	for x: float in [-1.2, 0.0, 1.2]:
		frame.box(c + Vector3(x, 0.55, 0), Vector3(0.75, 0.5, 4.2), DARK_WOOD)
		for i in 7:
			var plant := c + Vector3(x, 0.95, -1.8 + i * 0.6)
			frame.ball(plant, Vector3(0.52, 0.5, 0.5), Color("#4f9d3c"), 6)
			frame.leaves(plant, Vector3(0.52, 0.5, 0.5), 10, 0.22, Color("#6cbb4c"), 0.0)
			for k in 3:
				frame.ball(plant + Vector3(cos(k * 2.1) * 0.2, 0.18 + 0.05 * k, sin(k * 2.1) * 0.2), Vector3.ONE * 0.13, Color("#ea4a2c") if i % 2 else Color("#ffc83c"), 6)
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
	for i in 5:
		frame.ball(c + Vector3(0, 3.32, -2.4 + i * 1.2), Vector3(0.12, 0.2, 0.12), white, 6)
	for side: float in [-1.0, 1.0]:
		_planter(frame, c + Vector3(side * 1.05, 0, 2.75), 0.95)
		for z: float in [-1.8, -0.6, 0.6, 1.8]:
			frame.slab(c + Vector3(0, 0, z), Vector2(side * 2.1, 2.05), Vector2(0, 3.2), 0.04, white, 0.0, 0.05)
	_into.add_child(frame.node())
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
	_into.add_child(panes)


func _shed() -> void:
	var kit := MeshKit.new()
	var shed := _middle(DRAWN["shed"])
	for x: float in [-2.0, 0.0, 2.0]:
		for z: float in [-1.4, 1.4]:
			kit.box(shed + Vector3(x, 1.05, z), Vector3(0.18, 2.1, 0.18), WOOD)
	for i in 10:
		kit.box(shed + Vector3(-1.85 + i * 0.41, 1.0, -1.45), Vector3(0.38, 1.9, 0.1), DARK_WOOD.lightened(0.06 * (i % 3)))
	kit.box(shed + Vector3(0, 0.04, 0), Vector3(4.3, 0.1, 3.1), Color("#a58a63", MeshKit.SCUFFED))
	kit.roof(shed + Vector3(0, 2.1, 0), 3.2, 1.0, 4.6, Color("#8a5c3a"), WOOD, PI / 2.0)
	for spot: Array in [[-1.35, 0.0], [-0.5, 0.0], [-0.95, 0.68]]:
		var crate := shed + Vector3(spot[0], 0.42 + spot[1], 0.55)
		kit.box(crate, Vector3(0.74, 0.62, 0.62), WOOD.lightened(0.08))
		for y: float in [-0.24, 0.24]:
			kit.box(crate + Vector3(0, y, 0.33), Vector3(0.78, 0.12, 0.05), WOOD.lightened(0.24))
		kit.box(crate + Vector3(0, 0, 0.32), Vector3(0.1, 0.72, 0.04), WOOD.lightened(0.18), Vector3(0, 0, 0.85))
	_barrel(kit, shed + Vector3(0.45, 0.05, 0.95))
	for i in 3:
		kit.ball(shed + Vector3(1.15 + 0.42 * (i % 2), 0.28 + 0.3 * (i / 2), 0.9), Vector3(0.52, 0.5, 0.42), Color("#d9bd8b").darkened(0.06 * i), 9)
	# Stacked firewood.
	for row in 3:
		for i in 5 - row:
			var log := shed + Vector3(2.38, 0.14 + row * 0.22, -0.75 + i * 0.25 + row * 0.12)
			kit.tube(log, 0.12, 0.12, 0.7, DARK_WOOD.lightened(0.1), Vector3(0, 0, PI / 2.0), 8)
			kit.tube(log + Vector3(0.01, 0, 0), 0.09, 0.09, 0.71, Color("#e3bd86"), Vector3(0, 0, PI / 2.0), 8)
	_into.add_child(kit.node())


func _well() -> void:
	var kit := MeshKit.new()
	var well := _middle(DRAWN["well"])
	kit.tube(well + Vector3(0, 0.32, 0), 0.66, 0.62, 0.62, STONE.darkened(0.2))
	for row in 3:
		for i in 11:
			var angle := TAU * (i + 0.5 * (row % 2)) / 11.0
			kit.box(well + Vector3(cos(angle) * 0.66, 0.12 + row * 0.21, sin(angle) * 0.66), Vector3(0.14, 0.19, 0.36), STONE.lightened(0.1 * ((i + row) % 3)), Vector3(0, -angle, 0))
	kit.tube(well + Vector3(0, 0.69, 0), 0.5, 0.5, 0.02, Color("#3b8fb5"))
	kit.tube(well + Vector3(0, 1.45, 0), 0.07, 0.07, 1.2, WOOD.lightened(0.1), Vector3(0, 0, PI / 2.0))
	kit.ring(well + Vector3(0.74, 1.45, 0), 0.13, 0.025, IRON, Vector3(0, 0, PI / 2.0), 10)
	kit.box(well + Vector3(0, 1.22, 0), Vector3(0.03, 0.4, 0.03), Color("#c9b28a"))
	kit.tube(well + Vector3(0, 0.95, 0), 0.12, 0.16, 0.24, WOOD.lightened(0.15))
	kit.ring(well + Vector3(0, 1.0, 0), 0.155, 0.02, IRON, Vector3.ZERO, 10)
	for side: float in [-0.62, 0.62]:
		kit.box(well + Vector3(side, 1.0, 0), Vector3(0.12, 1.9, 0.12), WOOD)
	kit.roof(well + Vector3(0, 1.85, 0), 1.5, 0.7, 1.7, ROOF, WOOD, PI / 2.0)
	_into.add_child(kit.node())


func _windmill() -> void:
	var kit := MeshKit.new()
	var mill := _middle(DRAWN["windmill"])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(mill + Vector3(x * 0.55, 2.1, z * 0.55), Vector3(0.14, 4.3, 0.14), WOOD, Vector3(-z * 0.13, 0, x * 0.13))
	for y: float in [1.0, 2.2, 3.3]:
		kit.box(mill + Vector3(0, y, 0), Vector3(1.7 - y * 0.27, 0.1, 1.7 - y * 0.27), DARK_WOOD)
		for lean: float in [-1.0, 1.0]:
			kit.box(mill + Vector3(0, y - 0.5, 0.78 - y * 0.12), Vector3(0.06, 1.5 - y * 0.1, 0.05), WOOD.lightened(0.12), Vector3(-0.13, 0, lean * (0.86 - y * 0.05)))
	kit.box(mill + Vector3(0, 4.3, 0), Vector3(0.5, 0.4, 0.9), DARK_WOOD)
	_into.add_child(kit.node())
	var blades := MeshKit.new()
	for i in 8:
		var turn := TAU * i / 8.0
		blades.box(Vector3(0, 0.75, 0).rotated(Vector3.BACK, turn), Vector3(0.07, 1.5, 0.07), DARK_WOOD, Vector3(0, 0, turn))
		blades.box(Vector3(0.12, 0.95, 0).rotated(Vector3.BACK, turn), Vector3(0.4, 1.0, 0.04), Color("#d63f31") if i % 2 else Color("#fff7ea"), Vector3(0, 0.25, turn))
	blades.ball(Vector3.ZERO, Vector3.ONE * 0.35, DARK_WOOD, 8)
	_rotor = blades.node()
	_rotor.position = mill + Vector3(0, 4.3, 0.55)
	_into.add_child(_rotor)


## Two steps with a red runner, for the cups this farm has won.
func _trophy_stand() -> void:
	var kit := MeshKit.new()
	var at := _middle(DRAWN["trophies"])
	for step: Array in [[0.4, 0.24, 0.46], [0.8, -0.2, 0.42]]:
		var top: float = step[0]
		kit.box(at + Vector3(0, top / 2.0, step[1]), Vector3(1.92, top, step[2]), WOOD)
		kit.box(at + Vector3(0, top + 0.02, step[1]), Vector3(2.0, 0.06, step[2] + 0.05), WOOD.lightened(0.18))
		kit.box(at + Vector3(0, top + 0.052, step[1]), Vector3(1.8, 0.015, step[2] - 0.08), Color("#b8322a", MeshKit.CLOTH))
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(side * 0.97, 0.52, -0.38), Vector3(0.1, 1.04, 0.1), DARK_WOOD)
		kit.ball(at + Vector3(side * 0.97, 1.1, -0.38), Vector3.ONE * 0.15, Color("#f0c14b"), 10)
		_planter(kit, at + Vector3(side * 1.2, 0, 0.3), 0.7)
	# A plaque with a star on the front.
	kit.box(at + Vector3(0, 0.2, 0.48), Vector3(0.7, 0.22, 0.03), Color("#f0c14b"))
	kit.box(at + Vector3(0, 0.2, 0.495), Vector3(0.62, 0.15, 0.02), DARK_WOOD.lightened(0.05))
	for i in 3:
		kit.ball(at + Vector3(-0.18 + i * 0.18, 0.2, 0.51), Vector3(0.09, 0.09, 0.03), Color("#ffd873"), 8)
	_into.add_child(kit.node())


## The cups this farm has won, once there is a stand for them.
func show_trophies(list: Array) -> void:
	_won = list
	if not _built.has("trophies"):
		return
	if is_instance_valid(_trophies):
		_trophies.free()
	_trophies = null
	if not list.is_empty():
		_trophies = TrophyModels.on_stand(list)
		_trophies.position = _middle(DRAWN["trophies"])
		_built["trophies"].add_child(_trophies)


## A round-topped box on a post, with a small flower bed at its foot.
func _order_board() -> void:
	var kit := MeshKit.new()
	Cargo.board(kit, _middle(DRAWN["orders"]))
	_into.add_child(kit.node())


func _mailbox() -> void:
	var kit := MeshKit.new()
	var at := _middle(DRAWN["mailbox"])
	var blue := Color("#3f78c8")
	for i in 7:
		var turn := TAU * i / 7.0
		kit.ball(at + Vector3(cos(turn) * 0.3, 0.05, sin(turn) * 0.3), Vector3(0.24, 0.16, 0.22), STONE.lightened(0.08 * (i % 3)), 8)
	for i in 6:
		var turn := TAU * (i + 0.5) / 6.0
		var bloom := at + Vector3(cos(turn) * 0.22, 0.22, sin(turn) * 0.22)
		kit.ball(bloom - Vector3(0, 0.06, 0), Vector3(0.18, 0.14, 0.18), Color("#4f9a3c", MeshKit.SMALL_LEAVES), 7)
		kit.ball(bloom + Vector3(0, 0.04, 0), Vector3(0.11, 0.08, 0.11), Color("#f2d16b") if i % 2 else Color("#e88ab0"), 7)
	kit.box(at + Vector3(0, 0.5, 0), Vector3(0.14, 1.0, 0.14), WOOD)
	kit.box(at + Vector3(0, 0.82, 0.16), Vector3(0.09, 0.4, 0.09), WOOD, Vector3(0.75, 0, 0))
	kit.box(at + Vector3(0, 1.0, 0.02), Vector3(0.46, 0.06, 0.76), WOOD.lightened(0.1))
	# The box: straight sides under half a tube.
	kit.box(at + Vector3(0, 1.13, 0), Vector3(0.44, 0.2, 0.72), blue)
	kit.tube(at + Vector3(0, 1.23, 0), 0.22, 0.22, 0.72, blue, Vector3(PI / 2.0, 0, 0), 22)
	for z: float in [-0.3, 0.3]:
		kit.tube(at + Vector3(0, 1.23, z), 0.232, 0.232, 0.05, blue.darkened(0.2), Vector3(PI / 2.0, 0, 0), 22)
		kit.box(at + Vector3(0, 1.13, z), Vector3(0.464, 0.2, 0.05), blue.darkened(0.2))
	# The door at the front, a slot, a handle, and a heart.
	kit.box(at + Vector3(0, 1.14, 0.37), Vector3(0.36, 0.18, 0.03), blue.lightened(0.18))
	kit.tube(at + Vector3(0, 1.23, 0.37), 0.18, 0.18, 0.03, blue.lightened(0.18), Vector3(PI / 2.0, 0, 0), 20)
	kit.box(at + Vector3(0, 1.29, 0.39), Vector3(0.2, 0.03, 0.02), Color("#22324c"))
	kit.ball(at + Vector3(0, 1.1, 0.4), Vector3(0.06, 0.06, 0.05), Color("#f0c14b"), 8)
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(side * 0.032, 1.215, 0.39), Vector3(0.085, 0.08, 0.025), Color("#e2574c"), 9)
	kit.prism(at + Vector3(0, 1.17, 0.39), Vector3(0.12, 0.07, 0.022), Color("#e2574c"), Vector3(0, 0, PI))
	kit.tube(at + Vector3(0.24, 1.2, 0.05), 0.035, 0.035, 0.04, Color("#f0c14b"), Vector3(0, 0, PI / 2.0), 10)
	_into.add_child(kit.node())
	var flag := MeshKit.new()
	flag.box(Vector3(0, 0.17, 0), Vector3(0.025, 0.38, 0.04), Color("#c4402c"))
	flag.box(Vector3(0.1, 0.32, 0), Vector3(0.22, 0.15, 0.03), Color("#e2382c"))
	_flag = flag.node()
	_flag.position = at + Vector3(0.27, 1.2, 0.05)
	_into.add_child(_flag)
	# A gift on top, tied with a ribbon.
	var letter := MeshKit.new()
	letter.box(Vector3(0, 0.13, 0), Vector3(0.34, 0.26, 0.34), Color("#fff3da"))
	letter.box(Vector3(0, 0.27, 0), Vector3(0.38, 0.06, 0.38), Color("#fffaf0"))
	for turn: float in [0.0, PI / 2.0]:
		letter.box(Vector3(0, 0.15, 0), Vector3(0.07, 0.31, 0.385), Color("#e2574c"), Vector3(0, turn, 0))
	for side: float in [-1.0, 1.0]:
		letter.ball(Vector3(side * 0.08, 0.35, 0), Vector3(0.16, 0.1, 0.09), Color("#e2574c"), 9, Vector3(0, 0, side * 0.5))
	letter.ball(Vector3(0, 0.33, 0), Vector3.ONE * 0.07, Color("#c4402c"), 8)
	_letter = letter.node()
	_letter.position = at + Vector3(0, 1.44, 0)
	_letter.rotation.y = 0.35
	_into.add_child(_letter)
	show_mail(false)


func show_mail(waiting: bool) -> void:
	_flag.rotation.x = 0.0 if waiting else PI / 2.0
	_letter.visible = waiting


func _pond() -> void:
	var c := _middle(DRAWN["pond"])
	var kit := MeshKit.new()
	_pool(c + Vector3(0, 0.035, 0), Vector2(5.6, 5.4))
	for i in 22:
		var angle := TAU * i / 22.0
		var size := _random.randf_range(0.45, 0.85)
		kit.ball(c + Vector3(cos(angle) * 2.75, 0.1, sin(angle) * 2.65), Vector3(size, size * 0.7, size), STONE.darkened(_random.randf_range(0, 0.22)), 7)
	for i in 6:
		var at := c + Vector3(_random.randf_range(-1.6, 1.0), 0.05, _random.randf_range(-1.5, 1.5))
		kit.ball(at, Vector3(0.5, 0.05, 0.42), Color("#5cae45"), 8)
		kit.leaf(at + Vector3(0, 0.04, 0), Vector3(0.2, 0.005, 0.08), 0.03, Color("#8fd16b"))
		if i % 2:
			for k in 7:
				var turn := TAU * k / 7.0
				kit.leaf(at + Vector3(0, 0.05, 0), Vector3(cos(turn) * 0.15, 0.1, sin(turn) * 0.15), 0.1, Color("#f7a8c8"))
			kit.ball(at + Vector3(0, 0.09, 0), Vector3.ONE * 0.08, Color("#ffd23c"), 6)
	for i in 5:
		kit.box(c + Vector3(1.3 + i * 0.36, 0.24, 0), Vector3(0.32, 0.08, 1.1), WOOD.darkened(0.08 * (i % 2)))
	for x: float in [1.2, 2.7]:
		for z: float in [-0.52, 0.52]:
			kit.tube(c + Vector3(x, 0.25, z), 0.08, 0.08, 0.6, DARK_WOOD)
	# Cattails on the far bank.
	for i in 14:
		var turn := PI + 0.35 + i * 0.1 + 0.5 * (i / 7)
		var root := c + Vector3(cos(turn) * 2.45, 0, sin(turn) * 2.35)
		var tall := 0.8 + 0.25 * (i % 3)
		kit.leaf(root, Vector3(0.1, tall * 0.9, 0.06), 0.09, Color("#5c9a3c"))
		kit.leaf(root, Vector3(-0.16, tall * 0.7, 0.02), 0.09, Color("#74b04a"))
		if i % 2:
			kit.tube(root + Vector3(0, tall / 2.0, 0), 0.015, 0.015, tall, Color("#6b8f3c"), Vector3.ZERO, 5)
			kit.capsule(root + Vector3(0, tall, 0), 0.05, 0.26, Color("#7a4a26"), Vector3.ZERO, 6)
	# A pair of ducks.
	for duck: Array in [["mallard", Vector3(-0.7, 0.05, 0.7)], ["pond_duck", Vector3(-1.4, 0.05, 0.2)]]:
		var model := MeshKit.sculpted(duck[0])
		model.position = c + duck[1]
		model.rotation.y = PI / 2.0
		model.scale = Vector3.ONE * 1.1
		_into.add_child(model)
	_into.add_child(kit.node())


func _gazebo() -> void:
	var kit := MeshKit.new()
	var white := Color("#f7f3ea", MeshKit.WOODEN)
	var c := _middle(DRAWN["gazebo"])
	kit.tube(c + Vector3(0, 0.12, 0), 1.45, 1.4, 0.24, STONE, Vector3.ZERO, 8)
	kit.tube(c + Vector3(0, 0.27, 0), 1.25, 1.25, 0.06, Color("#d9c7a5", MeshKit.WOODEN), Vector3.ZERO, 8)
	for i in 8:
		var angle := TAU * i / 8.0
		var post := c + Vector3(cos(angle) * 1.2, 0, sin(angle) * 1.2)
		kit.tube(post + Vector3(0, 1.1, 0), 0.075, 0.065, 1.7, white)
		kit.box(post + Vector3(0, 1.88, 0), Vector3(0.2, 0.1, 0.2), white)
		if i != 2:
			var next := c + Vector3(cos(angle + TAU / 8.0) * 1.2, 0, sin(angle + TAU / 8.0) * 1.2)
			var middle := (post + next) / 2.0
			for y: float in [0.45, 0.8]:
				kit.box(middle + Vector3(0, y, 0), Vector3(0.05, 0.06, 0.9), white, Vector3(0, -angle - TAU / 16.0, 0))
	kit.tube(c + Vector3(0, 1.97, 0), 1.5, 1.42, 0.12, white, Vector3.ZERO, 16)
	kit.ball(c + Vector3(0, 2.0, 0), Vector3(2.8, 1.75, 2.8), Color("#6d84a8"), 16)
	for i in 8:
		var angle := TAU * i / 8.0
		for k in 4:
			var up := 0.15 + k * 0.36
			kit.box(c + Vector3(cos(angle) * cos(up) * 1.4, 2.0 + sin(up) * 0.88, sin(angle) * cos(up) * 1.4), Vector3(0.54, 0.05, 0.06), white, Vector3(0, -angle, atan2(cos(up) * 0.88, -sin(up) * 1.4)))
	kit.ball(c + Vector3(0, 2.95, 0), Vector3(0.18, 0.3, 0.18), Color("#f0c14b"), 8)
	kit.ring(c + Vector3(0, 0.62, 0), 0.62, 0.05, WOOD.lightened(0.2), Vector3.ZERO, 12)
	_planter(kit, c + Vector3(0, 0.25, 0), 0.9)
	_into.add_child(kit.node())


## On stands.
func _hives() -> void:
	var kit := MeshKit.new()
	for i in 3:
		var hive := _middle(DRAWN["hives"]) + Vector3(-1.2 + i * 1.2, 0, 0)
		for x: float in [-0.25, 0.25]:
			kit.box(hive + Vector3(x, 0.1, 0), Vector3(0.09, 0.2, 0.5), DARK_WOOD)
		for k in 3:
			kit.box(hive + Vector3(0, 0.33 + k * 0.27, 0), Vector3(0.64, 0.25, 0.56), Color("#e9b44f", MeshKit.WOODEN).lightened(0.08 * (k % 2)))
			kit.box(hive + Vector3(0, 0.35 + k * 0.27, 0.29), Vector3(0.2, 0.05, 0.03), DARK_WOOD)
		kit.box(hive + Vector3(0, 1.04, 0), Vector3(0.76, 0.1, 0.68), Color("#c98d3e", MeshKit.WOODEN))
		kit.box(hive + Vector3(0, 0.24, 0.32), Vector3(0.36, 0.04, 0.12), WOOD)
	_into.add_child(kit.node())


## With wisteria and a bench.
func _pergola() -> void:
	var kit := MeshKit.new()
	var c := _middle(DRAWN["pergola"])
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.0, 1.0]:
			kit.box(c + Vector3(x, 1.1, z), Vector3(0.18, 2.2, 0.18), WOOD)
			kit.box(c + Vector3(x, 0.08, z), Vector3(0.34, 0.16, 0.34), STONE)
	for z: float in [-1.0, 1.0]:
		kit.box(c + Vector3(0, 2.2, z), Vector3(3.9, 0.16, 0.16), WOOD.lightened(0.1))
	for i in 9:
		kit.box(c + Vector3(-1.68 + i * 0.42, 2.34, 0), Vector3(0.1, 0.12, 2.7), WOOD.lightened(0.2))
	for i in 4:
		kit.box(c + Vector3(0, 0.45, -0.62 + i * 0.12), Vector3(1.5, 0.06, 0.1), WOOD.lightened(0.15))
	kit.box(c + Vector3(0, 0.76, -0.72), Vector3(1.5, 0.3, 0.06), WOOD.lightened(0.1))
	for x: float in [-0.6, 0.6]:
		kit.box(c + Vector3(x, 0.22, -0.45), Vector3(0.1, 0.44, 0.44), DARK_WOOD)
	for i in 15:
		var x := -1.8 + (i % 8) * 0.51
		var at := c + Vector3(x, 2.42 + 0.06 * (i % 3), 1.05 if i < 8 else -0.5 + 0.5 * (i % 3))
		kit.ball(at, Vector3(0.7, 0.2, 0.62), Color("#4f9a34", MeshKit.LEAFY), 7)
		kit.ball(at + Vector3(0.1, 0.1, 0), Vector3(0.52, 0.26, 0.5), Color("#a585ea", MeshKit.LEAFY), 7)
		var tint := Color("#9b7ae0").lightened(0.14 * (i % 3))
		for k in 3:
			kit.ball(at + Vector3(0.12 * (i % 2), -0.14 - k * 0.17, 0.14), Vector3(0.34 - k * 0.08, 0.27, 0.32 - k * 0.08), Color(tint, MeshKit.LEAFY), 6)
	_into.add_child(kit.node())


func _flower_bed(kit: MeshKit, bed: Rect2i, kind: String) -> void:
	var c := _middle(bed)
	kit.box(c + Vector3(0, 0.07, 0), Vector3(bed.size.x - 0.1, 0.16, bed.size.y - 0.1), Color("#6b4226", MeshKit.SCUFFED))
	for z: float in [-1.0, 1.0]:
		kit.box(c + Vector3(0, 0.12, z * (bed.size.y / 2.0 - 0.06)), Vector3(bed.size.x, 0.24, 0.12), WOOD.lightened(0.1))
		kit.box(c + Vector3(z * (bed.size.x / 2.0 - 0.06), 0.12, 0), Vector3(0.12, 0.24, bed.size.y), WOOD.lightened(0.1))
	for x in 8:
		for z in 4:
			var at := c + Vector3(-1.2 + x * 0.343, 0.12, -0.68 + z * 0.43 + 0.06 * (x % 2))
			var tall := 0.5 + 0.08 * ((x * 3 + z) % 3)
			match kind:
				"sunflowers":
					kit.leaf(at, Vector3(0.02, tall + 0.15, 0.02), 0.05, Color("#4c9a35"))
					for side: float in [-1.0, 1.0]:
						kit.leaf(at + Vector3(0, tall * 0.5, 0), Vector3(side * 0.17, 0.03, 0.06), 0.13, Color("#5aa83c"))
					var head := at + Vector3(0, tall + 0.15, 0.03)
					for k in 9:
						var angle := TAU * k / 9.0
						kit.leaf(head, Vector3(cos(angle) * 0.17, sin(angle) * 0.13 + 0.02, 0.05 - sin(angle) * 0.1), 0.1, Color("#ffc928"))
					kit.ball(head + Vector3(0, 0.01, 0.03), Vector3(0.15, 0.13, 0.1), Color("#6b3f1c"), 7)
				"lavender":
					for k in 5:
						var lean := Vector3(sin(k * 2.4) * 0.12, tall * 0.62, cos(k * 2.4) * 0.12)
						kit.leaf(at, lean, 0.04, Color("#6f9a58"))
						kit.ball(at + lean + Vector3(0, 0.08, 0), Vector3(0.09, 0.27, 0.09), Color("#8a63d8").lightened(0.1 * (k % 3)), 5)
				"tulips":
					for k in 2:
						var stem := at + Vector3(k * 0.15 - 0.07, 0, k * 0.12)
						kit.leaf(stem, Vector3(0.0, tall * 0.8, 0.0), 0.04, Color("#4c9a35"))
						kit.leaf(stem, Vector3(0.1, tall * 0.5, 0.06), 0.09, Color("#5aa83c"))
						kit.ball(stem + Vector3(0, tall * 0.84, 0), Vector3(0.14, 0.19, 0.14), [Color("#e8352e"), Color("#fff6f0"), Color("#f48fb1"), Color("#ffc84a")][(x / 2) % 4], 7)


## Beyond the fence in the west: a waterfall, its stream and a watermill.
func _countryside() -> void:
	_river([Vector3(-15, 3.3, -17.5), Vector3(-15, 3.2, -15.2), Vector3(-15, 0.04, -14.4), Vector3(-14.8, 0.04, -12), Vector3(-14.2, 0.04, -7), Vector3(-15.4, 0.04, -2), Vector3(-13.3, 0.04, 4), Vector3(-15.2, 0.04, 10), Vector3(-13.6, 0.04, 15), Vector3(-15.5, 0.04, 19.5), Vector3(-19, 0.04, 23), Vector3(-26, 0.04, 24.5)], 3.6)
	var kit := MeshKit.new()
	var rock := STONE.darkened(0.08)
	for spot: Array in [[-18.4, -15.6, 3.6], [-11.7, -15.8, 3.5], [-19.8, -17.5, 4.6], [-10.2, -18.0, 4.4], [-15.0, -19.6, 5.2], [-17.0, -13.6, 1.6], [-12.9, -13.5, 1.8], [-20.6, -13.6, 2.2], [-9.6, -14.6, 2.0]]:
		kit.ball(Vector3(spot[0], spot[2] * 0.28, spot[1]), Vector3(spot[2], spot[2] * 1.15, spot[2] * 0.9), rock.lightened(0.06 * fposmod(spot[0], 3.0)), 9)
	var reeds: Array[Vector3] = []
	for i in range(12, _banks.size()):
		var bank := _banks[i]
		if bank.z < 23.0 and absf(bank.z + 8.6) > 1.6:
			var size := _random.randf_range(0.45, 1.2)
			kit.ball(bank + Vector3(_random.randf_range(-0.25, 0.25), size * 0.15, _random.randf_range(-0.3, 0.3)), Vector3(size, size * 0.75, size), rock.darkened(_random.randf_range(0, 0.15)), 7)
			if i % 4 < 2:
				reeds.append(bank + Vector3(0.9 if i % 2 else -0.9, 0, 0.3))
	_scatter(_bush(), reeds, 0.6, 1.0, MeshKit.windy(0.12, 0.05))
	# The watermill, with its wheel in the stream.
	var mill := Vector3(-11.3, 0, -8.6)
	kit.box(mill + Vector3(0, 0.45, 0), Vector3(2.5, 0.9, 2.5), STONE)
	kit.box(mill + Vector3(0, 1.45, 0), Vector3(2.3, 1.3, 2.3), Color("#b58350", MeshKit.WOODEN))
	for i in 7:
		kit.box(mill + Vector3(-1.0 + i * 0.333, 1.45, 1.16), Vector3(0.3, 1.26, 0.05), Color("#b58350", MeshKit.WOODEN).darkened(0.06 * (i % 3)))
	_window(kit, mill + Vector3(0, 1.5, 1.2), Vector2(0.5, 0.5))
	kit.roof(mill + Vector3(0, 2.1, 0), 2.6, 1.3, 2.9, SLATE, Color("#b58350", MeshKit.WOODEN))
	add_child(kit.node())
	var wheel := MeshKit.new()
	for x: float in [-0.2, 0.2]:
		wheel.ring(Vector3(x, 0, 0), 1.05, 0.06, DARK_WOOD, Vector3(0, 0, PI / 2.0), 18)
	for i in 10:
		var turn := TAU * i / 10.0
		wheel.box(Vector3(0, cos(turn) * 1.0, sin(turn) * 1.0), Vector3(0.5, 0.3, 0.06), WOOD, Vector3(turn, 0, 0))
		wheel.box(Vector3(0, cos(turn) * 0.5, sin(turn) * 0.5), Vector3(0.07, 1.0, 0.07), WOOD.darkened(0.15), Vector3(turn, 0, 0))
	_wheel = wheel.node()
	_wheel.position = mill + Vector3(-1.5, 0.95, 0)
	add_child(_wheel)


func _fence() -> void:
	var b := Vector2(_yard.end)
	var kit := MeshKit.new()
	_arch(kit, Vector3(10, 0, b.y), "Town")
	var lamps: Array[Vector2] = [Vector2(7.2, 23.6 + _more), Vector2(12.8, 23.6 + _more)]
	for kind: String in VISITED:
		if _places.has(kind) and (kind != "house" or _settled):
			var door := Vector2(front(kind, DRAWN[kind]))
			for at: Vector2 in [door + Vector2(0.5, -1.3), door + Vector2(0.5, 2.3)] if kind in PENS else [door + Vector2(-1.4, 0.35), door + Vector2(2.4, 0.35)]:
				var there := standing(kind, _places[kind], turn_of(kind)) * Vector3(at.x, 0, at.y)
				lamps.append(Vector2(there.x, there.z))
	for at in lamps:
		if not _is_used(at.x, at.y):
			_lamp(kit, Vector3(at.x, 0, at.y))
	add_child(kit.node())


## Rocks with a bush in bloom beside them, at the corners of buildings and pens. bloom: where bushes stand, by color.
func _rocks(bloom: Array) -> void:
	var stones: Array = [[], [], []]
	for kind: String in _places if _settled else {}:
		if not (kind in PENS or kind in ["barn", "market", "house"]):
			continue
		var area := Rect2(_places[kind]).grow(0.45)
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), Vector2(area.position.x, area.end.y), area.end]
		for i in 4:
			var out := Vector2(-1.0 if i % 2 == 0 else 1.0, -1.0 if i < 2 else 1.0)
			var turn := float(hash(kind) % 7) + i * 2.1
			var spots: Array[Vector2] = [corners[i], corners[i] - Vector2(out.x * 0.75, out.y * -0.05), corners[i] - Vector2(out.x * -0.1, out.y * 0.8)]
			if spots.any(func(at: Vector2) -> bool: return _is_used(at.x, at.y)):
				continue
			for k in 2:
				var size := [0.95, 0.6][k] as float
				stones[(i + k) % 3].append(Transform3D(Basis(Vector3.UP, turn + k * 1.9).scaled(Vector3.ONE * size), Vector3(spots[k].x, 0, spots[k].y)))
			_feet.append(Rect2(corners[i], Vector2.ZERO).grow(0.45))
			bloom[(i + kind.length()) % 3].append(Vector3(spots[2].x, 0, spots[2].y))
	for i in 3:
		var places: Array[Transform3D] = []
		places.assign(stones[i])
		if not places.is_empty():
			var rocks := Models.many("farm", "rock_%d" % (i + 1), places)
			add_child(rocks)
			for k in places.size():
				_remember(rocks.multimesh, k, places[k])


## Tall grass and wild flowers where nobody walks: along the field, the fence and the walls.
func _wild_edges() -> void:
	var spots: Array = [[], [], [], []]
	var b := Rect2(_yard).grow(-0.6)
	var lines := [
		[Vector2(b.position.x, b.end.y - 0.8), Vector2(7.6, b.end.y - 0.8)], [Vector2(12.4, b.end.y - 0.8), Vector2(b.end.x, b.end.y - 0.8)],
		[Vector2(b.position.x, -5.4), Vector2(b.end.x, -5.4)], [Vector2(-30, 27.6 + _more), Vector2(6, 27.8 + _more)], [Vector2(14, 27.8 + _more), Vector2(_yard.end.x - 12.0, 27.6 + _more)],
	]
	var around: Array[Rect2] = []
	if _settled:
		for kind: String in _places:
			around.append(Rect2(_places[kind]).grow(0.3))
	for area in around:
		lines.append_array([[area.position, Vector2(area.end.x, area.position.y)], [Vector2(area.position.x, area.end.y), area.end], [area.position, Vector2(area.position.x, area.end.y)], [Vector2(area.end.x, area.position.y), area.end]])
	for line: Array in lines:
		var long: float = line[0].distance_to(line[1])
		for i in int(long * 1.5):
			var at: Vector2 = line[0].lerp(line[1], _random.randf()) + Vector2(_random.randf_range(-0.3, 0.3), _random.randf_range(-0.35, 0.35))
			if _is_used(at.x, at.y):
				continue
			spots[0 if i % 5 < 3 else 1 + _random.randi() % 3].append(Vector3(at.x, 0, at.y))
	for i in 4:
		var places: Array[Vector3] = []
		places.assign(spots[i])
		_scatter(_wild([Color.TRANSPARENT, Color("#f7f1f4"), Color("#f3c84a"), Color("#b58ae0")][i]), places, 0.75, 1.3, null, false)


## The barn, the homes of the animals and all fences, as good as the owner made them.
func show_ranch(ranch: Dictionary) -> void:
	var before := _ranch_look
	_ranch_look = {"barn": maxi(1, int(ranch["barn"])), "fence": int(ranch["fence"]), "greenhouse": maxi(1, int(ranch.get("greenhouse", 1)))}
	if _border == null or before["fence"] != _ranch_look["fence"]:
		if _border:
			_border.free()
		_border = _outer_fence(int(_ranch_look["fence"]))
		add_child(_border)
	for kind: String in _built.keys():
		if (kind in PENS and before["fence"] != _ranch_look["fence"]) or (kind in ["barn", "greenhouse"] and before[kind] != _ranch_look[kind]):
			_raise(kind)


## What grows around the door of the greenhouse: more and more flowers.
func _greenhouse_front(step: int) -> MeshInstance3D:
	var kit := MeshKit.new()
	var door := _middle(DRAWN["greenhouse"]) + Vector3(0, 0, 2.46)
	# A round arch over the door with roses on it.
	for side: float in [-1.0, 1.0]:
		kit.box(door + Vector3(side * 0.72, 0.95, 0.12), Vector3(0.09, 1.9, 0.09), Color("#f4f8f6", MeshKit.WOODEN))
	var colors: Array[Color] = [Color("#d6304a"), Color("#f08fb0"), Color("#fff0dc")]
	for i in 9 if step == 1 else 15:
		var turn := PI * i / (8.0 if step == 1 else 14.0)
		var at := door + Vector3(cos(turn) * 0.76, 1.9 + sin(turn) * 0.5, 0.14)
		kit.ball(at, Vector3(0.34, 0.26, 0.24), Color("#4f9a34", MeshKit.LEAFY), 9)
		kit.ball(at + Vector3(0, 0.02, 0.12), Vector3.ONE * 0.16, colors[i % 3], 10)
		kit.ball(at + Vector3(0, 0.03, 0.18), Vector3.ONE * 0.08, colors[i % 3].darkened(0.12), 8)
	if step > 1:  # climbing up the posts too
		for side: float in [-1.0, 1.0]:
			for i in 6:
				var at := door + Vector3(side * (0.74 + 0.05 * (i % 2)), 0.3 + i * 0.29, 0.16)
				kit.ball(at, Vector3(0.24, 0.26, 0.2), Color("#4f9a34", MeshKit.LEAFY).lightened(0.05 * (i % 2)), 8)
				kit.ball(at + Vector3(0, 0, 0.1), Vector3.ONE * 0.12, colors[(i + 1) % 3], 9)
	if step > 2:  # a golden crown on the roof
		var top := door + Vector3(0, 3.42, -0.06)
		kit.ball(top, Vector3.ONE * 0.34, Color("#f0c14b"), 16)
		kit.tube(top + Vector3(0, 0.34, 0), 0.07, 0.01, 0.42, Color("#f0c14b"), Vector3.ZERO, 12)
		for side: float in [-1.0, 1.0]:
			kit.ball(door + Vector3(side * 2.05, 2.24, 0), Vector3.ONE * 0.24, Color("#f0c14b"), 14)
	return kit.node()


func _outer_fence(step: int) -> Node3D:
	var kit := MeshKit.new()
	var a := Vector2(_yard.position)
	var b := Vector2(_yard.end)
	var runs: Array[PackedVector2Array] = [
		[a, Vector2(b.x, a.y)], [a, Vector2(a.x, b.y)], [Vector2(b.x, a.y), b],
		[Vector2(a.x, b.y), Vector2(8.4, b.y)], [Vector2(11.6, b.y), b],
	]
	if step == 1:
		return _rails(runs)
	for run in runs:
		fence(kit, run[0], run[1], 0.8, step)
	return kit.node()


## Wooden rails along these lines, in pieces that are drawn together.
static func _rails(runs: Array[PackedVector2Array]) -> Node3D:
	const SPAN := 1.6  # how long the model is
	var rails: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	for run in runs:
		var way := run[1] - run[0]
		var count := maxi(1, roundi(way.length() / SPAN))
		var turn := Basis(Vector3.UP, -way.angle())
		for i in count + 1:
			var at := run[0] + way * i / count
			posts.append(Transform3D(turn.scaled(Vector3(1, 1.0 + 0.06 * (i * 7 % 3 - 1), 1)), Vector3(at.x, 0, at.y)))
			if i < count:
				rails.append(Transform3D(turn * Basis.from_scale(Vector3(way.length() / count / SPAN, 1, 1)), Vector3(at.x, 0, at.y)))
	var both := Node3D.new()
	both.add_child(Models.many("farm", "fence", rails))
	both.add_child(Models.many("farm", "post", posts))
	return both


## step: 1 for wooden rails, 2 for white pickets, 3 for stone walls with flowers.
static func fence(kit: MeshKit, from: Vector2, to: Vector2, height: float, step: int) -> void:
	if step == 1:
		_rail(kit, from, to, height)
		return
	var length := from.distance_to(to)
	var direction := (to - from) / length
	var along := direction.abs()
	var middle := Vector3((from.x + to.x) / 2.0, 0, (from.y + to.y) / 2.0)
	var sideways := Vector3(direction.y, 0, -direction.x)
	var yaw := atan2(sideways.x, sideways.z)
	var posts := maxi(1, roundi(length / (2.0 if step == 2 else 2.4)))
	if step == 2:
		var white := Color("#fffaf0", MeshKit.WOODEN)
		for i in posts + 1:
			var at := from + direction * length * i / posts
			kit.box(Vector3(at.x, height / 2.0 + 0.05, at.y), Vector3(0.17, height + 0.14, 0.17), white)
			kit.ball(Vector3(at.x, height + 0.17, at.y), Vector3.ONE * 0.18, white, 8)
		for y: float in [height * 0.3, height * 0.72]:
			kit.box(middle + Vector3(0, y, 0), Vector3(maxf(along.x * length, 0.05), 0.08, maxf(along.y * length, 0.05)), white.darkened(0.07))
		# Pickets are flat, one side each way: there are many of them, and they are seen from far above.
		var count := maxi(2, roundi(length / 0.27))
		for i in count:
			var at := from + direction * length * (i + 0.5) / count
			for side: float in [-1.0, 1.0]:
				kit.wall(Vector3(at.x, 0.07, at.y) + sideways * 0.045 * side, [Vector2(-0.075, 0), Vector2(0.075, 0), Vector2(0.075, height - 0.1), Vector2(0, height + 0.02), Vector2(-0.075, height - 0.1)], white.darkened(0.05 * (i % 2)), yaw if side > 0.0 else yaw + PI)
		return
	for i in posts + 1:
		var at := from + direction * length * i / posts
		kit.box(Vector3(at.x, height / 2.0 + 0.04, at.y), Vector3(0.36, height + 0.14, 0.36), STONE.darkened(0.04 * (i % 3)))
		kit.box(Vector3(at.x, height + 0.14, at.y), Vector3(0.46, 0.1, 0.46), STONE.lightened(0.16))
		if i % 2 == 0:
			kit.ball(Vector3(at.x, height + 0.27, at.y), Vector3.ONE * 0.24, STONE.lightened(0.1), 10)
		else:
			for k in 3:
				kit.ball(Vector3(at.x + 0.1 * cos(k * 2.1), height + 0.24, at.y + 0.1 * sin(k * 2.1)), Vector3.ONE * 0.2, Color("#5a9c3f", MeshKit.LEAFY), 6)
				kit.ball(Vector3(at.x + 0.12 * cos(k * 2.1 + 0.6), height + 0.34, at.y + 0.12 * sin(k * 2.1 + 0.6)), Vector3.ONE * 0.11, PETALS[(i + k) % 4], 6)
	kit.box(middle + Vector3(0, height * 0.24, 0), Vector3(maxf(along.x * length, 0.24), height * 0.5, maxf(along.y * length, 0.24)), STONE.darkened(0.08))
	kit.box(middle + Vector3(0, height * 0.52, 0), Vector3(maxf(along.x * length, 0.32), 0.08, maxf(along.y * length, 0.32)), STONE.lightened(0.14))
	kit.box(middle + Vector3(0, height * 0.88, 0), Vector3(maxf(along.x * length, 0.09), 0.1, maxf(along.y * length, 0.09)), DARK_WOOD)


## The home of one kind of animal: gate, trough and shelter, inside its fence.
func _pen(kind: String, step: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11 + PENS.find(kind)
	var kit := MeshKit.new()
	var pen := Rect2(DRAWN[kind])
	var entry := front(kind, DRAWN[kind]).y + 0.5
	if kind in ["chicken", "pig"]:
		kit.box(Vector3(pen.get_center().x, 0.012, pen.get_center().y), Vector3(pen.size.x, 0.03, pen.size.y), Color("#a87e4e" if kind == "chicken" else "#9a7048", MeshKit.SCUFFED))
	# Low white gate, so the opening reads as the way in.
	for y: float in [0.25, 0.5]:
		kit.box(Vector3(pen.position.x, y, entry), Vector3(0.08, 0.1, 1.6), TRIM)
	kit.box(Vector3(pen.position.x, 0.4, entry), Vector3(0.07, 0.09, 1.55), TRIM, Vector3(0.3, 0, 0))
	var posts: Array[Transform3D] = []
	for z: float in [-0.82, 0.82]:
		posts.append(Transform3D(Basis.IDENTITY, Vector3(pen.position.x, 0, entry + z)))
	_into.add_child(Models.many("farm", "gatepost", posts))
	var trough := Vector3(pen.end.x - 1.6, 0, pen.end.y - 0.7)
	kit.box(trough + Vector3(0, 0.24, 0), Vector3(1.4, 0.26, 0.5), WOOD)
	for x: float in [-0.6, 0.6]:
		kit.box(trough + Vector3(x, 0.16, 0), Vector3(0.12, 0.32, 0.6), DARK_WOOD)
	kit.box(trough + Vector3(0, 0.35, 0), Vector3(1.25, 0.06, 0.36), Color("#e0b647"))
	for i in 16:
		kit.leaf(trough + Vector3(-0.55 + i * 0.073, 0.36, 0.1 * (i % 3 - 1)), Vector3(0.06 * (i % 3 - 1), 0.13, 0.07), 0.06, Color("#f0cd66"))
	var tub := Vector3(pen.position.x + 1.2, 0, pen.end.y - 0.8)
	_into.add_child(Models.node("farm", "tub", tub))
	for i in 26:
		var at := Vector3(random.randf_range(pen.position.x + 0.5, pen.end.x - 0.5), 0.03, random.randf_range(pen.position.y + 0.5, pen.end.y - 0.5))
		var turn := random.randf() * TAU
		kit.leaf(at, Vector3(cos(turn) * 0.24, 0.03, sin(turn) * 0.24), 0.06, Color("#e6c566") if kind in ["chicken", "pig"] else Color("#a5d05c"))
	var runs: Array[PackedVector2Array] = [
		[pen.position, Vector2(pen.end.x, pen.position.y)], [Vector2(pen.end.x, pen.position.y), pen.end],
		[Vector2(pen.position.x, pen.end.y), pen.end], [pen.position, Vector2(pen.position.x, entry - 0.8)],
		[Vector2(pen.position.x, entry + 0.8), Vector2(pen.position.x, pen.end.y)],
	]
	if step == 1:
		_into.add_child(_rails(runs))
	else:
		for run in runs:
			fence(kit, run[0], run[1], 0.7, step)
	match kind:
		"chicken":
			_coop(kit)
		"duck":
			_duck_home(kit)
		"goat":
			_goat_home(kit)
		"pig":
			_pig_home(kit)
		"sheep":
			_sheep_home(kit)
		"bunny":
			_bunny_home(kit)
		"horse":
			_stable(kit)
	_into.add_child(kit.node())


## At the back of the chicken pen.
func _coop(kit: MeshKit) -> void:
	var coop := Vector3(DRAWN["chicken"].end.x - 1.5, 0, DRAWN["chicken"].position.y + 1.1)
	kit.box(coop + Vector3(0, 0.85, 0), Vector3(1.9, 1.1, 1.3), WOOD.lightened(0.08))
	for i in 5:
		kit.box(coop + Vector3(0, 0.42 + i * 0.22, 0.65), Vector3(1.92, 0.2, 0.05), Color("#e9c27f", MeshKit.WOODEN).darkened(0.05 * (i % 2)))
	for x: float in [-0.92, 0.92]:
		kit.box(coop + Vector3(x, 0.86, 0.66), Vector3(0.12, 1.14, 0.1), TRIM)
	for x: float in [-0.6, 0.6]:
		_window(kit, coop + Vector3(x, 0.95, 0.68), Vector2(0.26, 0.28), Color("#3d9c8c"))
	kit.ball(coop + Vector3(0, 1.72, 0.68), Vector3(0.24, 0.24, 0.06), Color("#e2574c"), 10)
	for i in 4:
		kit.box(coop + Vector3(0, 0.12 + i * 0.12, 1.3 - i * 0.2), Vector3(0.42, 0.04, 0.05), WOOD.lightened(0.3), Vector3(0.5, 0, 0))
	for x: float in [-0.8, 0.8]:
		kit.box(coop + Vector3(x, 0.2, 0.5), Vector3(0.14, 0.4, 0.14), DARK_WOOD)
	kit.box(coop + Vector3(0, 0.75, 0.66), Vector3(0.5, 0.65, 0.04), DARK_WOOD)
	kit.box(coop + Vector3(0, 0.22, 1.0), Vector3(0.42, 0.05, 0.85), WOOD, Vector3(0.5, 0, 0))
	kit.roof(coop + Vector3(0, 1.4, 0), 2.1, 0.8, 1.7, ROOF, WOOD)


## Whether something stands here or crops grow here, so that nothing wild does.
func _is_used(x: float, y: float) -> bool:
	var at := Vector2(x, y)
	return _places.keys().any(func(kind: String) -> bool: return (kind != "house" or _settled) and Rect2(_places[kind]).has_point(at))


## A little blue-roofed house by the ducks' own pool.
func _duck_home(kit: MeshKit) -> void:
	_pool(Vector3(POOL.x, 0.05, POOL.z), Vector2(POOL.y + 0.25, POOL.y + 0.25) * 2.0)
	for i in 22:
		var turn := TAU * i / 22.0
		var at := Vector3(POOL.x + cos(turn) * (POOL.y + 0.32), 0.05, POOL.z + sin(turn) * (POOL.y + 0.32))
		kit.ball(at, Vector3(0.46, 0.24, 0.36) * (0.85 + 0.3 * fposmod(i * 0.618, 1.0)), STONE.darkened(0.07 * (i % 3)), 8, Vector3(0, -turn, 0))
		if i % 5 == 0:
			for k in 4:
				kit.leaf(at + Vector3(0.1 * k - 0.15, 0, 0.1), Vector3(0.06 * (k - 1.5), 0.42 + 0.08 * (k % 2), 0.05), 0.07, Color("#5c9a3c") if k % 2 else Color("#74b04a"))
	for i in 3:
		var pad := Vector3(POOL.x + [0.95, -1.0, 0.75][i], 0.08, POOL.z + [-0.7, 0.55, 0.9][i])
		kit.tube(pad, 0.2, 0.2, 0.015, Color("#4f9a42"), Vector3.ZERO, 10)
		if i < 2:
			for k in 7:
				kit.leaf(pad + Vector3(0, 0.01, 0), Vector3(cos(k * 0.9) * 0.12, 0.09, sin(k * 0.9) * 0.12), 0.08, Color("#f7a8c8") if i else Color("#fff4f7"))
			kit.ball(pad + Vector3(0, 0.05, 0), Vector3.ONE * 0.07, Color("#ffd23c"), 6)
	var home := Vector3(DRAWN["duck"].end.x - 1.4, 0, DRAWN["duck"].position.y + 0.95)
	kit.box(home + Vector3(0, 0.62, 0), Vector3(1.6, 0.9, 1.15), Color("#f3ead8", MeshKit.WOODEN))
	for i in 4:
		kit.box(home + Vector3(0, 0.3 + i * 0.21, 0.58), Vector3(1.62, 0.18, 0.04), Color("#f3ead8", MeshKit.WOODEN).darkened(0.06 * (i % 2)))
	for x: float in [-0.76, 0.76]:
		kit.box(home + Vector3(x, 0.6, 0.6), Vector3(0.1, 0.94, 0.08), Color("#3f7fae", MeshKit.WOODEN))
		kit.box(home + Vector3(x, 0.1, 0.4), Vector3(0.14, 0.24, 0.14), DARK_WOOD)
	kit.tube(home + Vector3(0, 0.6, 0.6), 0.27, 0.27, 0.05, Color("#4a2f1c"), Vector3(PI / 2.0, 0, 0), 18)
	kit.box(home + Vector3(0, 0.38, 0.6), Vector3(0.54, 0.44, 0.05), Color("#4a2f1c"))
	kit.box(home + Vector3(0, 0.12, 0.95), Vector3(0.5, 0.05, 0.75), WOOD, Vector3(0.3, 0, 0))
	for i in 4:
		kit.box(home + Vector3(0, 0.07 + i * 0.055, 1.2 - i * 0.17), Vector3(0.5, 0.04, 0.05), WOOD.lightened(0.25), Vector3(0.3, 0, 0))
	kit.roof(home + Vector3(0, 1.05, 0), 1.8, 0.72, 1.5, Color("#3f7fae"), Color("#f3ead8", MeshKit.WOODEN))
	_flower_box(kit, home + Vector3(-0.52, 0.42, 0.72), 0.42)
	_flower_box(kit, home + Vector3(0.52, 0.42, 0.72), 0.42)


## An open shelter with a hay rack, and logs to climb.
func _goat_home(kit: MeshKit) -> void:
	var at := Vector3(DRAWN["goat"].end.x - 1.9, 0, DRAWN["goat"].position.y + 1.05)
	for x: float in [-1.35, 1.35]:
		for z: float in [-0.7, 0.75]:
			kit.box(at + Vector3(x, 0.8, z), Vector3(0.16, 1.6 if z < 0.0 else 1.75, 0.16), DARK_WOOD)
	for i in 7:
		kit.box(at + Vector3(0, 0.18 + i * 0.2, -0.72), Vector3(2.7, 0.18, 0.07), WOOD.darkened(0.06 * (i % 3)))
	for side: float in [-1.35, 1.35]:
		for i in 3:
			kit.box(at + Vector3(side, 0.25 + i * 0.24, 0), Vector3(0.07, 0.18, 1.45), WOOD.lightened(0.05 * (i % 2)))
	kit.box(at + Vector3(0, 0.03, 0), Vector3(2.7, 0.06, 1.5), Color("#d8b45c", MeshKit.BARK))
	kit.roof(at + Vector3(0, 1.62, 0), 1.75, 0.62, 3.1, Color("#4f8a4a"), WOOD, PI / 2.0)
	for x in 7:  # hay rack
		kit.box(at + Vector3(-0.75 + x * 0.25, 0.62, -0.42), Vector3(0.05, 0.6, 0.05), DARK_WOOD, Vector3(0.35, 0, 0))
	kit.box(at + Vector3(0, 0.72, -0.52), Vector3(1.5, 0.4, 0.22), Color("#e0b647", MeshKit.BARK))
	for i in 24:
		kit.leaf(at + Vector3(-0.72 + i * 0.063, 0.86, -0.5 + 0.06 * (i % 3)), Vector3(0.08 * (i % 3 - 1), 0.15, 0.08 * (i % 2)), 0.05, Color("#f0cd66").darkened(0.08 * (i % 2)))
	var logs := Vector3(DRAWN["goat"].position.x + 1.7, 0, DRAWN["goat"].position.y + 1.1)
	for log: Array in [[-0.5, 0.42, 0.34], [0.12, 0.72, 0.36], [0.72, 0.28, 0.32]]:
		var spot := logs + Vector3(log[0], 0, 0.12 * sin(log[0] * 9.0))
		kit.tube(spot + Vector3(0, log[1] / 2.0, 0), log[2] + 0.03, log[2], log[1], Color(DARK_WOOD.lightened(0.08), MeshKit.BARK), Vector3.ZERO, 14)
		kit.tube(spot + Vector3(0, log[1] + 0.005, 0), log[2] - 0.03, log[2] - 0.03, 0.02, Color("#dcb582"), Vector3.ZERO, 14)
		for ring: float in [0.35, 0.65]:
			kit.ring(spot + Vector3(0, log[1] + 0.012, 0), log[2] * ring, 0.008, Color("#b48650"), Vector3.ZERO, 12)


## A stone sty with a round door, and a puddle of mud.
func _pig_home(kit: MeshKit) -> void:
	var at := Vector3(DRAWN["pig"].end.x - 1.6, 0, DRAWN["pig"].position.y + 1.0)
	kit.box(at + Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.3), STONE.darkened(0.1))
	for row in 4:
		for i in 6:
			var x := -0.92 + i * 0.37 + (0.09 if row % 2 else -0.05)
			if absf(x) > 0.42 or row == 3:
				kit.box(at + Vector3(x, 0.13 + row * 0.25, 0.66), Vector3(0.34, 0.22, 0.1), STONE.darkened(0.13 * fposmod(row * 0.37 + i * 0.618, 1.0)))
	kit.box(at + Vector3(0, 0.35, 0.67), Vector3(0.72, 0.7, 0.05), Color("#3d2a1e"))
	for i in 7:
		var turn := PI * i / 6.0
		kit.box(at + Vector3(cos(turn) * 0.45, 0.62 + sin(turn) * 0.25, 0.7), Vector3(0.2, 0.17, 0.12), STONE.lightened(0.12), Vector3(0, 0, turn + PI / 2.0))
	kit.roof(at + Vector3(0, 1.0, 0), 1.6, 0.6, 2.5, Color("#a5623c"), WOOD, PI / 2.0)
	var mud := Vector3(DRAWN["pig"].position.x + 3.7, 0, DRAWN["pig"].end.y - 2.7)
	for blob: Array in [[0.0, 0.0, 2.9, 1.9], [0.9, 0.35, 1.7, 1.3], [-0.95, -0.3, 1.6, 1.2]]:
		kit.ball(mud + Vector3(blob[0], 0.02, blob[1]), Vector3(blob[2], 0.07, blob[3]), Color("#6b4529"), 20)
	for blob: Array in [[0.1, 0.05, 1.7, 1.0], [0.95, 0.4, 0.8, 0.5]]:
		kit.ball(mud + Vector3(blob[0], 0.05, blob[1]), Vector3(blob[2], 0.035, blob[3]), Color("#855a38"), 18)
	for i in 9:
		var turn := i * 0.7
		kit.ball(mud + Vector3(cos(turn) * 1.55, 0.03, sin(turn) * 1.02), Vector3(0.3, 0.12, 0.22), Color("#5c3a22"), 7)
	# A crate of apples and a rubbing post.
	var crate := Vector3(DRAWN["pig"].position.x + 1.3, 0, DRAWN["pig"].position.y + 0.9)
	kit.box(crate + Vector3(0, 0.22, 0), Vector3(0.9, 0.42, 0.62), DARK_WOOD)
	for y: float in [0.12, 0.33]:
		kit.box(crate + Vector3(0, y, 0.32), Vector3(0.94, 0.15, 0.05), WOOD.lightened(0.12))
	for i in 10:
		var apple := crate + Vector3(-0.33 + (i % 5) * 0.165, 0.45 + 0.05 * (i % 2), -0.13 + (i / 5) * 0.26)
		kit.ball(apple, Vector3.ONE * 0.18, Color("#d8322a") if i % 3 else Color("#9cc63e"), 8)
		kit.leaf(apple + Vector3(0, 0.08, 0), Vector3(0.05, 0.05, 0.02), 0.04, Color("#4d8f35"))


## A red shelter with straw, and baskets full of fleece beside it.
func _sheep_home(kit: MeshKit) -> void:
	var at := Vector3(DRAWN["sheep"].end.x - 2.0, 0, DRAWN["sheep"].position.y + 1.05)
	var red := Color("#a83a2e", MeshKit.WOODEN)
	for i in 8:
		kit.box(at + Vector3(0, 0.16 + i * 0.18, -0.7), Vector3(2.9, 0.17, 0.08), red.darkened(0.06 * (i % 3)))
	for side: float in [-1.42, 1.42]:
		for i in 6:
			kit.box(at + Vector3(side, 0.16 + i * 0.18, 0), Vector3(0.08, 0.17, 1.4), red.darkened(0.06 * (i % 2)))
		kit.box(at + Vector3(side, 0.82, 0.72), Vector3(0.18, 1.64, 0.18), TRIM)
		kit.box(at + Vector3(side * 0.86, 1.45, 0.72), Vector3(0.08, 0.5, 0.1), TRIM, Vector3(0, 0, 0.75 * signf(side)))
	kit.box(at + Vector3(0, 0.03, 0), Vector3(2.8, 0.06, 1.5), Color("#d8b45c", MeshKit.BARK))
	for i in 34:
		kit.leaf(at + Vector3(-1.3 + fposmod(i * 0.618, 1.0) * 2.6, 0.06, -0.5 + fposmod(i * 0.37, 1.0) * 1.2), Vector3(cos(i * 2.4) * 0.2, 0.05, sin(i * 2.4) * 0.14), 0.045, Color("#f0cd66").darkened(0.08 * (i % 3)))
	kit.roof(at + Vector3(0, 1.62, 0), 1.8, 0.66, 3.3, Color("#6d7480"), TRIM, PI / 2.0)
	# Its sign: a woolly sheep of balls.
	var plate := at + Vector3(0, 1.52, 0.86)
	kit.ball(plate, Vector3(0.62, 0.5, 0.08), Color("#6fae5a"), 18)
	for i in 6:
		kit.ball(plate + Vector3(cos(i * 1.05) * 0.1, sin(i * 1.05) * 0.065, 0.05), Vector3(0.14, 0.13, 0.06), Color("#fff8ea"), 8)
	kit.ball(plate + Vector3(0.18, 0.03, 0.075), Vector3(0.11, 0.13, 0.05), Color("#54423b"), 8)
	for basket: Array in [[-2.35, 0.15, 0.36], [-3.15, -0.1, 0.42], [-2.75, 0.75, 0.32]]:
		var spot := at + Vector3(basket[0], 0, basket[1])
		var size: float = basket[2]
		kit.tube(spot + Vector3(0, size * 0.55, 0), size * 0.82, size, size * 1.1, Color("#b98548", MeshKit.BARK), Vector3.ZERO, 16)
		for y: float in [0.25, 0.65, 1.08]:
			kit.ring(spot + Vector3(0, size * y, 0), size * (0.84 + 0.15 * y), 0.025, Color("#d9ab6a"), Vector3.ZERO, 16)
		for i in 7:
			var turn := i * 2.4
			kit.ball(spot + Vector3(cos(turn) * size * 0.5, size * 1.15 + size * 0.28 * (1.0 if i == 6 else 0.0), sin(turn) * size * 0.5) * Vector3(1, 1, 1), Vector3.ONE * size * 0.72, Color("#fbf5e8", MeshKit.FUR), 10)


## A hutch on legs, a carrot patch, and a log to hop through.
func _bunny_home(kit: MeshKit) -> void:
	var at := Vector3(DRAWN["bunny"].end.x - 2.1, 0, DRAWN["bunny"].position.y + 1.0)
	var blue := Color("#5f9fb0", MeshKit.WOODEN)
	for x: float in [-1.3, 1.3]:
		for z: float in [-0.45, 0.45]:
			kit.box(at + Vector3(x, 0.55, z), Vector3(0.13, 1.1, 0.13), TRIM)
	kit.box(at + Vector3(0, 0.45, 0), Vector3(2.7, 0.1, 1.05), WOOD)
	kit.box(at + Vector3(0, 0.85, -0.12), Vector3(2.55, 0.75, 0.7), Color("#5a3d28"))
	# Left a room with a round door, right a run behind wire.
	for i in 4:
		kit.box(at + Vector3(-0.72, 0.57 + i * 0.185, 0.42), Vector3(1.06, 0.18, 0.07), blue.darkened(0.06 * (i % 2)))
	kit.tube(at + Vector3(-0.72, 0.79, 0.45), 0.25, 0.25, 0.06, Color("#3a261a"), Vector3(PI / 2.0, 0, 0), 20)
	kit.ring(at + Vector3(-0.72, 0.79, 0.48), 0.26, 0.03, TRIM, Vector3(PI / 2.0, 0, 0), 20)
	kit.box(at + Vector3(0.55, 0.53, 0.3), Vector3(1.4, 0.07, 0.3), Color("#e0b647", MeshKit.BARK))
	for i in 9:
		kit.box(at + Vector3(-0.12 + i * 0.168, 0.85, 0.44), Vector3(0.014, 0.72, 0.014), Color("#c9ced2"))
	for i in 4:
		kit.box(at + Vector3(0.55, 0.6 + i * 0.17, 0.44), Vector3(1.4, 0.014, 0.014), Color("#c9ced2"))
	for y: float in [0.5, 1.22]:
		kit.box(at + Vector3(0, y, 0.45), Vector3(2.7, 0.08, 0.09), TRIM)
	kit.box(at + Vector3(-0.17, 0.85, 0.45), Vector3(0.09, 0.75, 0.09), TRIM)
	kit.box(at + Vector3(-0.72, 0.25, 0.9), Vector3(0.44, 0.05, 1.0), WOOD, Vector3(0.48, 0, 0))
	for i in 5:
		kit.box(at + Vector3(-0.72, 0.1 + i * 0.09, 1.25 - i * 0.17), Vector3(0.44, 0.04, 0.05), WOOD.lightened(0.25), Vector3(0.48, 0, 0))
	kit.roof(at + Vector3(0, 1.24, 0), 1.5, 0.5, 3.0, Color("#d9744a"), TRIM, PI / 2.0)
	_flower_box(kit, at + Vector3(0.55, 0.42, 0.58), 1.1)
	# Carrots of their own, a few already pulled out.
	var bed := Vector3(DRAWN["bunny"].position.x + 2.0, 0, DRAWN["bunny"].position.y + 1.0)
	kit.box(bed + Vector3(0, 0.1, 0), Vector3(2.3, 0.2, 1.1), WOOD.darkened(0.1))
	kit.box(bed + Vector3(0, 0.16, 0), Vector3(2.14, 0.14, 0.94), Color("#6d4428", MeshKit.SCUFFED))
	for i in 12:
		var spot := bed + Vector3(-0.88 + (i % 6) * 0.35, 0.23, -0.22 + (i / 6) * 0.44)
		kit.ball(spot, Vector3(0.12, 0.07, 0.12), Color("#f28a2c"), 9)
		for k in 5:
			var turn := k * 1.257 + i
			kit.leaf(spot, Vector3(cos(turn) * 0.1, 0.24 + 0.05 * (k % 2), sin(turn) * 0.1), 0.06, Color("#5da43c").lightened(0.1 * (k % 2)))
	for i in 3:
		var spot := bed + Vector3(-0.3 + i * 0.42, 0.06, 0.78 + 0.06 * (i % 2))
		kit.tube(spot, 0.008, 0.055, 0.26, Color("#f28a2c"), Vector3(PI / 2.0, 0.6 + i * 0.7, 0), 10)
	var log := Vector3(DRAWN["bunny"].position.x + 4.5, 0.24, DRAWN["bunny"].position.y + 3.6)
	kit.tube(log, 0.32, 0.3, 1.5, Color(DARK_WOOD.lightened(0.1), MeshKit.BARK), Vector3(0, 0.35, PI / 2.0), 18)
	var along := Basis(Vector3.UP, 0.35).x
	for side: float in [-1.0, 1.0]:
		kit.tube(log + along * side * 0.752, 0.25, 0.25, 0.012, Color("#33221a"), Vector3(0, 0.35, PI / 2.0), 18)
		kit.ring(log + along * side * 0.752, 0.275, 0.03, Color("#dcb582"), Vector3(0, 0.35, PI / 2.0), 18)
	for i in 7:  # moss
		kit.ball(log + along * (-0.55 + i * 0.18) + Vector3(0, 0.28, 0.05 * (i % 3 - 1)), Vector3(0.24, 0.09, 0.2), Color("#6da048").lightened(0.06 * (i % 2)), 7)


## A stable with two half doors, hay, and a pole to jump over.
func _stable(kit: MeshKit) -> void:
	var at := Vector3(DRAWN["horse"].end.x - 2.3, 0, DRAWN["horse"].position.y + 0.95)
	kit.box(at + Vector3(0, 0.95, -0.1), Vector3(3.5, 1.9, 1.1), Color("#3d2a1e"))
	for i in 15:
		var x := -1.72 + i * 0.246
		var high := absf(absf(x) - 0.82) < 0.46
		kit.box(at + Vector3(x, 1.76 if high else 0.95, 0.5), Vector3(0.235, 0.3 if high else 1.9, 0.09), Color("#c08a4e", MeshKit.WOODEN).darkened(0.07 * (i % 3)))
	for side: float in [-1.0, 1.0]:
		for i in 8:
			kit.box(at + Vector3(side * 1.77, 0.13 + i * 0.235, -0.08), Vector3(0.09, 0.22, 1.2), Color("#c08a4e", MeshKit.WOODEN).darkened(0.07 * (i % 2)))
		var door := at + Vector3(side * 0.82, 0, 0.56)
		kit.box(door + Vector3(0, 0.45, 0), Vector3(0.94, 0.86, 0.08), Color("#3f7f6a", MeshKit.WOODEN))
		for y: float in [0.07, 0.84]:
			kit.box(door + Vector3(0, y, 0.05), Vector3(0.96, 0.1, 0.05), TRIM)
		for x: float in [-0.44, 0.44]:
			kit.box(door + Vector3(x, 0.45, 0.05), Vector3(0.09, 0.86, 0.05), TRIM)
		kit.box(door + Vector3(0, 0.45, 0.05), Vector3(1.08, 0.08, 0.045), TRIM, Vector3(0, 0, side * 0.72))
		for i in 10:  # hay looks out over the door
			kit.leaf(door + Vector3(-0.36 + i * 0.08, 0.86, -0.02), Vector3(0.05 * (i % 3 - 1), 0.13, 0.08), 0.05, Color("#f0cd66").darkened(0.08 * (i % 2)))
		# A horseshoe above each door.
		for i in 9:
			var turn := PI * 1.5 + (i - 4) * 0.56
			kit.ball(door + Vector3(cos(turn) * 0.12, 1.76 + sin(turn) * 0.13, 0.02), Vector3(0.06, 0.06, 0.04), Color("#e2b53e"), 7)
	kit.roof(at + Vector3(0, 1.92, -0.05), 1.9, 0.72, 3.9, Color("#8a4b32"), TRIM, PI / 2.0)
	for bale: Array in [[-2.6, 0.27, 0.1, 0.1], [-2.55, 0.8, 0.05, -0.15], [-3.6, 0.27, 0.3, -0.2]]:
		var spot := at + Vector3(bale[0], bale[1], bale[2])
		var turn := Vector3(0, bale[3], 0)
		kit.box(spot, Vector3(0.95, 0.52, 0.6), Color("#e0b647", MeshKit.BARK), turn)
		for x: float in [-0.24, 0.24]:
			kit.box(spot + Basis(Vector3.UP, bale[3]) * Vector3(x, 0, 0), Vector3(0.045, 0.54, 0.62), Color("#a8532e"), turn)
		for i in 12:
			kit.leaf(spot + Vector3(-0.4 + i * 0.07, 0.25, 0.22 - 0.1 * (i % 3)), Vector3(0.09 * (i % 3 - 1), 0.08, 0.1), 0.045, Color("#f0cd66"))
	# The jump, in red and white.
	var jump := Vector3(DRAWN["horse"].position.x + 3.9, 0, DRAWN["horse"].position.y + 4.1)
	for side: float in [-1.0, 1.0]:
		kit.box(jump + Vector3(side * 0.95, 0.42, 0), Vector3(0.14, 0.84, 0.14), TRIM)
		kit.box(jump + Vector3(side * 0.95, 0.05, 0), Vector3(0.18, 0.1, 0.7), TRIM)
		kit.ball(jump + Vector3(side * 0.95, 0.89, 0), Vector3.ONE * 0.17, Color("#e2574c"), 9)
	for y: float in [0.28, 0.55]:
		for i in 7:
			kit.tube(jump + Vector3(-0.8 + i * 0.266, y, 0.09), 0.045, 0.045, 0.266, Color("#d9402f") if i % 2 else Color("#fff8ec"), Vector3(0, 0, PI / 2.0), 10)


func _plants() -> void:
	var greens: Array[Vector3] = []
	var pines: Array[Vector3] = []
	var bushes: Array[Vector3] = []
	var flowers: Array[Vector3] = []
	var yard := Rect2(_yard)
	var planted := trees()
	for tile: Vector2i in planted[0]:
		greens.append(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	# Woods outside the fence, leaving the road clear.
	var stands := {}  # the trees so far, by squares of three meters
	for spot: Vector3 in greens:
		stands[Vector2i(floori(spot.x / 3.0), floori(spot.z / 3.0))] = [spot]
	var woods := Rect2(-22, -20, _yard.end.x + 35, 58 + _more)
	for i in int(woods.get_area() * 0.195):
		var at := Vector2(_random.randf_range(woods.position.x, woods.end.x), _random.randf_range(woods.position.y, woods.end.y))
		if yard.grow(1.6).has_point(at) or (at.x > -19.0 and at.x < -10.5 and at.y < 22.0) or absf(at.y - 30.0 - _more) < 2.4 or (absf(at.x - 10.0) < 3.0 and at.y > 20.0):
			continue
		var spot := Vector3(at.x, 0, at.y)
		var free := true
		var square := Vector2i(floori(at.x / 3.0), floori(at.y / 3.0))
		for x in range(-1, 2):
			for y in range(-1, 2):
				for other: Vector3 in stands.get(square + Vector2i(x, y), []):
					free = free and other.distance_squared_to(spot) >= 8.5
		if free:
			if not stands.has(square):
				stands[square] = []
			stands[square].append(spot)
			(pines if _random.randf() < 0.25 else greens).append(spot)
	for i in int(yard.size.x / 1.45) - 1:
		bushes.append(Vector3(yard.position.x + 0.8 + i * 1.45, 0, yard.position.y + 0.7))
	for i in int((yard.size.x + yard.size.y) * 0.75):
		var side := i % 3
		var along := _random.randf()
		var at := [Vector2(lerpf(-8, yard.end.x - 2.0, along), 24.8 + _more), Vector2(-8.3, lerpf(5, 24 + _more, along)), Vector2(yard.end.x - 0.8, lerpf(-5, 24 + _more, along))][side] as Vector2
		if absf(at.x - 10.0) > 2.4:
			flowers.append(Vector3(at.x + _random.randf_range(-0.4, 0.4), 0, at.y + _random.randf_range(-0.6, 0.6)))
	var blossoms: Array[Vector3] = []
	for tile: Vector2i in planted[1]:
		blossoms.append(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
	# Trees in front of something the player needs to see are younger.
	var inside: int = planted[0].size()
	var far := greens.slice(inside)
	var is_young := func(at: Vector3) -> bool: return at.z > 7.0
	var close := greens.slice(0, inside)
	_scatter(_tree(Color("#4f9a34")), far, 1.45, 2.0, null)
	for young: bool in [false, true]:
		_scatter(_tree(Color("#4f9a34"), true), close.filter(func(at: Vector3) -> bool: return is_young.call(at) == young), 0.95 if young else 1.5, 1.15 if young else 1.8, null)
		_scatter(_tree(Color("#f27fb8"), true), blossoms.filter(func(at: Vector3) -> bool: return is_young.call(at) == young), 1.0 if young else 1.45, 1.15 if young else 1.7, null)
	_scatter(_pine(), pines, 1.35, 1.9, MeshKit.windy(0.13, 0.5))
	_scatter(_bush(), bushes, 0.85, 1.2, MeshKit.windy(0.24, 0.05))
	# Every other spot gets a whole bush in bloom, and so do the corners of the paths.
	var bloom: Array = [[], [], []]
	for i in range(flowers.size() - 1, -1, -2):
		bloom[i / 2 % 3].append(flowers[i])
		flowers.remove_at(i)
	var south := 22.9 + _more
	var corners := [[7.5, south, 0], [6.5, south + 0.3, 1], [12.5, south, 1], [12.4, south + 0.9, 2], [13.5, south + 0.3, 0], [7.6, south + 0.9, 2]]
	if _settled:  # beside the house too
		var walls := Rect2(DRAWN["house"])
		for spot: Array in [[walls.position.x - 0.6, walls.end.y - 0.4, 0], [walls.position.x - 0.7, walls.end.y - 1.5, 1], [walls.end.x + 0.6, walls.end.y - 0.4, 2], [walls.end.x + 0.7, walls.end.y - 1.5, 0]]:
			var there := standing("house", _places["house"], turn_of("house")) * Vector3(spot[0], 0, spot[1])
			corners.append([there.x, there.z, spot[2]])
	for spot: Array in corners:
		if not _is_used(spot[0], spot[1]):
			bloom[spot[2]].append(Vector3(spot[0], 0, spot[1]))
	_rocks(bloom)
	var colors: Array[Color] = [Color("#f07fb4"), Color("#a987e0"), Color("#f6f0f4")]
	for i in 3:
		var spots: Array[Vector3] = []
		spots.assign(bloom[i])
		_scatter(_flower_bush(colors[i]), spots, 0.85, 1.25, MeshKit.windy(0.2, 0.05))
		_stands_at(spots, 0.8)
	_scatter(_flower_patch(), flowers, 0.8, 1.3, MeshKit.windy(0.3, 0.05))
	var slim: Array[Vector3] = []
	for x: float in range(-4, _yard.end.x - 1, 10):
		if not _is_used(x, -5.6):
			slim.append(Vector3(x, 0, -5.6))
	_scatter(_cypress(), slim, 0.95, 1.2, MeshKit.windy(0.1, 0.4))
	_stands_at(slim, 0.8)
	_stands_at(greens, 1.1)
	_stands_at(blossoms, 1.1)
	_stands_at(pines, 1.3)
	_stands_at(bushes, 1.0)
	var low: Array = [[], [], [], []]
	# Grass grows in most homes of animals, but not under their roofs.
	var covered: Array[Rect2i] = []
	for kind: String in _places:
		var area: Rect2i = _places[kind]
		if kind == "duck":
			covered.append(Rect2i(turned(kind, area, turn_of(kind), Rect2(DRAWN[kind].position + Vector2i(2, 2), Vector2i(5, 5)))))
		covered.append(Rect2i(turned(kind, area, turn_of(kind), Rect2(DRAWN[kind].position, Vector2i(DRAWN[kind].size.x, 2)))) if kind in PENS and not kind in ["chicken", "pig"] else area)
	for i in mini(int(yard.get_area() * 0.75), 5000):
		var spot := Vector3(_random.randf_range(yard.position.x + 0.5, yard.end.x - 0.5), 0, _random.randf_range(yard.position.y + 0.5, yard.end.y - 0.5))
		var tile := Vector2i(floori(spot.x), floori(spot.z))
		if covered.any(func(rect: Rect2i) -> bool: return rect.has_point(tile)):
			continue
		var in_field := Rect2(0, 0, 20, 20).has_point(Vector2(spot.x, spot.z))
		if i % 18 == 2 and i % 4:
			continue  # few mushrooms
		low[3 if in_field and i % 18 in [1, 2] else mini(3, i % 18)].append(spot)
	_low_plants(low)
	_wild_edges()
	var places: Array[Vector3] = [Vector3(1, 0, 6), Vector3(7, 0, 6), Vector3(-5, 0, 11), Vector3(-5, 0, 14), Vector3(-7, 0, 19), Vector3(11, 0, 0), Vector3(20, 0, 2), Vector3(28, 0, 16), Vector3(35, 0, 9), Vector3(42, 0, 10), Vector3(44, 0, 21), Vector3(50, 0, 9), Vector3(54, 0, 7)]
	for z in range(23, 25 + _more, 5):
		places.append_array([Vector3(5, 0, z), Vector3(18, 0, z), Vector3(-5, 0, z), Vector3(28, 0, z)])
	places = places.filter(func(at: Vector3) -> bool: return yard.has_point(Vector2(at.x, at.z)))
	_flutter(places)
