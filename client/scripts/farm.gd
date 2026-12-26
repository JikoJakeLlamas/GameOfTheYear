class_name Farm
extends Place
## The player's plot: crops, walkable tiles and paths. Never decides game outcomes.

const TREE_SIZE := 1.35
const PLAN_GOOD := Color(0.55, 1.0, 0.45, 0.5)
const PLAN_BAD := Color(1.0, 0.25, 0.2, 0.55)
const MAP_COLORS := {"house": Scenery.ROOF, "market": Color("#f1b13c"), "pond": Color("#48acc6"), "greenhouse": Color("#d5eef5"), "barn": Color("#a02a24"), "sunflowers": Color("#ffc928"), "lavender": Color("#8a63d8"), "tulips": Color("#f48fb1")}
const FAR_GATE := 45  # tiles from the house
const YOUNG_FROM := 0.3  # a sapling is a young tree after this part of its growing

var places := {}  # what stands here -> its tiles. The field is not in it.
var waiting: Array[String] = []  # bought, but without a place yet
var ground := Rect2i()  # where things can be put
var gate_way := Rect2i()  # stays free
var turns := {}  # what is turned -> quarter turns to the left. Also while the player tries it out.
var field := Rect2i()  # where the first field would go, until the player chose a place for it
var soil := {}  # the plowed tiles
var paths := {}  # tile -> what the path there is made of
var settled := true  # false until the player chose where the house and the field go
var land := 0
var mail := false:  # a gift waits in the mailbox
	set(value):
		mail = value
		_scenery.show_mail(value)
var trophies := []:
	set(value):
		if value != trophies:
			trophies = value
			_scenery.show_trophies(value)
var for_sale := false  # a sign offers more land
var _land_tiers: Array
var house: Rect2i:
	get:
		return places["house"]
var house_tall := 3.4  # for taps
var plantings: Array = []
var crops := CropField.new()
var decor := {}  # tile -> kind
var trees := {}  # tile -> what the server says about the tree
var _tree_layers := {}  # kind -> one MultiMesh per stage
var _trees_drawn := ""
var _solid_kinds := {}
var _scenery: Scenery
var _paint := ""
var _ranch := ""
var fence_step := 1  # wood, pickets or stone
var _decor_layers := {}  # mesh name -> MultiMesh
var _overlay: MeshInstance3D
var _grid_everywhere := false
var _plan: MeshInstance3D  # under what the player is finding a place for
var _layout := ""
var _buildings: Dictionary  # what the server says about each kind
var _yard: Rect2i  # the ground of a farm without more land
var _gate: Rect2i
var _turned := {}  # as the server says
var _ground_kinds := {}
var _ways := Ways.new()
var _meadow: Array[Vector2i] = []  # where trees grow that nobody planted
var _in_bloom := {}  # those of them that blossom
var felled := {}  # where such a tree is gone
var _ghost: MeshInstance3D  # what the player moves
const DECOR_TREES := {"shade_tree": 1.15, "blossom_tree": 1.15, "pine_tree": 1.0, "palm_tree": 1.35}  # how big they grow
var _tile_plane := PlaneMesh.new()
var _picked: MeshInstance3D


func build(catalog: Dictionary, first_land: int, layout: Dictionary) -> void:
	_buildings = catalog["buildings"]
	_yard = _rect(catalog["farm"]["yard"])
	_gate = _rect(catalog["farm"]["gate"])
	title = "My Farm"
	_land_tiers = catalog["land"]
	for kind: String in catalog["decor"]:
		_solid_kinds[kind] = catalog["decor"][kind]["solid"]
	for part: String in DecorModels.PARTS + ["lamplight"] + DECOR_TREES.keys():
		var holder := MultiMeshInstance3D.new()
		holder.multimesh = MultiMesh.new()
		holder.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		holder.multimesh.mesh = MeshKit.light_pool() if part == "lamplight" else _tree_mesh(part) if DECOR_TREES.has(part) else DecorModels.mesh(part)
		if part in ["flowers", "bush"]:
			holder.material_override = MeshKit.windy(0.2, 0.05)
		add_child(holder)
		_decor_layers[part] = holder.multimesh
	add_child(_ways)
	add_child(crops)
	crops.build(catalog["crops"].keys(), true)
	_plan = _sheet(Vector2.ONE, PLAN_GOOD)
	set_land(first_land, layout)
	_solid_kinds["tree"] = true
	for kind: String in catalog["trees"]:
		_tree_layers[kind] = []
		for mesh in TreeModels.stages(kind):
			var layer := MultiMeshInstance3D.new()
			layer.multimesh = MultiMesh.new()
			layer.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			layer.multimesh.mesh = mesh
			if not mesh.has_meta("own_wind"):
				layer.material_override = MeshKit.windy(0.05, 0.6)
			add_child(layer)
			_tree_layers[kind].append(layer.multimesh)
	var line := Image.create(48, 48, true, Image.FORMAT_RGBA8)
	line.fill(Color(1, 1, 1, 0.12))
	line.fill_rect(Rect2i(0, 0, 48, 2), Color.WHITE)
	line.fill_rect(Rect2i(0, 0, 2, 48), Color.WHITE)
	line.generate_mipmaps()
	(_overlay.material_override as StandardMaterial3D).albedo_texture = ImageTexture.create_from_image(line)


## Lays out the farm for this much land. Call set_ground, set_decor, set_trees, paint_house and show_ranch afterwards.
func set_land(tier: int, layout: Dictionary) -> void:
	if tier == land and str(layout) == _layout:
		return
	land = tier
	_layout = str(layout)
	places = {}
	waiting.clear()
	field = Rect2i()
	turns = {}
	for kind: String in layout["places"]:
		var at: Variant = layout["places"][kind]
		if at != null and int(at.get("turn", 0)) > 0:
			turns[kind] = int(at["turn"])
		if at == null:
			waiting.append(kind)
		elif kind == "field":
			field = _area(kind, Vector2i(int(at["x"]), int(at["y"])))
		else:
			places[kind] = _area(kind, Vector2i(int(at["x"]), int(at["y"])))
	settled = layout["settled"]
	_turned = turns.duplicate()
	ground = Rect2i(_yard.position, Vector2i(int(_land_tiers[tier - 1]["w"]), int(_land_tiers[tier - 1]["h"])))
	gate_way = Rect2i(_gate.position + Vector2i(0, ground.size.y - _yard.size.y), _gate.size)
	exit = Rect2i(8, ground.end.y, 4, 1)
	arrival = Vector2i(10, ground.end.y - 4)
	var selling := for_sale and tier < _land_tiers.size()
	decor = {}
	trees = {}
	_paint = ""
	_ranch = ""
	if _scenery:
		_scenery.free()
	_scenery = Scenery.new()
	_scenery.build(places.duplicate(), turns.duplicate(), ground.grow(1), selling, settled)
	add_child(_scenery)
	var plants := _scenery.trees()
	_meadow.assign(plants[0] + plants[1])
	_in_bloom = {}
	for tile: Vector2i in plants[1]:
		_in_bloom[tile] = true
	_lay_out(ground.grow(1), _solid(), plants[0] + plants[1] + ([_sale_tile()] if selling else []))
	waters = []
	if places.has("pond"):
		waters.append(center(places["pond"].position + places["pond"].size / 2))
	if places.has("duck"):
		waters.append(pool())
	# On long land people come home to the house, not to the gate far south of it.
	if settled and arrival.y - doorstep().y > FAR_GATE and is_open(doorstep() + out("house")):
		arrival = doorstep() + out("house")
	_scenery.show_mail(mail)
	_scenery.show_trophies(trophies)
	if _overlay == null:
		_overlay = _sheet(Vector2(1, 1), Color(1, 1, 1, 0.35))
		_overlay.material_override = (_overlay.mesh as PlaneMesh).material
		_picked = _sheet(Vector2(1, 1), Color.WHITE)
		_picked.material_override = (_picked.mesh as PlaneMesh).material
		_picked.position.y = 0.2
	_show_ground()


## A tree that is only for looks.
static func _tree_mesh(kind: String) -> ArrayMesh:
	if kind == "palm_tree":
		return TreeModels.stages("coconut")[2]
	var land := Scenery.new()
	land.painted = true
	var mesh: ArrayMesh = land._pine() if kind == "pine_tree" else land._tree(Color("#f27fb8") if kind == "blossom_tree" else Color("#4f9a34"), true)
	land.free()
	return mesh


## Everything the player plowed or paved, as the server lists it: for each kind, x and y of its tiles in turn.
## gone: the same for trees of the meadow that were cut down or moved.
func set_ground(kinds: Dictionary, gone := []) -> void:
	var cut := {}
	for i in range(0, gone.size(), 2):
		cut[Vector2i(int(gone[i]), int(gone[i + 1]))] = true
	if kinds == _ground_kinds and cut == felled:
		return
	felled = cut
	_ground_kinds = kinds
	soil = {}
	paths = {}
	for kind: String in kinds:
		var list: Array = kinds[kind]
		for i in range(0, list.size(), 2):
			var tile := Vector2i(int(list[i]), int(list[i + 1]))
			if kind == "soil":
				soil[tile] = true
			else:
				paths[tile] = kind
	_show_ground()


func _show_ground() -> void:
	crops.show_ground(_soil_tiles())
	_ways.show_paths(paths, _scenery)
	var made := soil.merged(paths).merged(felled)
	_scenery.clear(made)
	# A tree of the meadow makes way too.
	for tile in _meadow:
		_grid.set_point_solid(tile, not made.has(tile))
	refresh_grid()


func _soil_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	tiles.assign(soil.keys())
	return tiles


## The tiles of a rectangle.
static func tiles_in(area: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			tiles.append(Vector2i(x, y))
	return tiles


## What cannot be walked through.
func _solid() -> Array:
	var list := []
	for kind: String in places:
		if kind == "barn":
			for part: Rect2i in [Scenery.SILO, Scenery.BARN, Scenery.HAY]:
				var stands := Scenery.turned(kind, places[kind], turn_of(kind), part)
				list.append(Rect2i(stands.position.round(), stands.size.round()))
		else:
			list.append(places[kind])
	return list


func _area(kind: String, at: Vector2i) -> Rect2i:
	var wide := Vector2i(int(_buildings[kind]["w"]), int(_buildings[kind]["h"]))
	return Rect2i(at, Vector2i(wide.y, wide.x) if turn_of(kind) % 2 else wide)


func turn_of(kind: String) -> int:
	return turns.get(kind, 0)


## The side where people come in.
func out(kind: String) -> Vector2i:
	return Scenery.out(kind, turn_of(kind))


## Lays the grid over the whole farm, or only over the plowed earth.
func refresh_grid() -> void:
	if _overlay == null:
		return
	var look := (_overlay.material_override as StandardMaterial3D)
	if _grid_everywhere:
		_overlay.mesh = _tile_plane
		_cover(_overlay, ground, 0.04)
		look.uv1_scale = Vector3(ground.size.x, ground.size.y, 1)
	else:
		_overlay.mesh = _tile_mesh(_soil_tiles())
		_overlay.position = Vector3(0, 0.14, 0)
		look.uv1_scale = Vector3.ONE


## A flat square for every tile, with a whole picture on each.
static func _tile_mesh(tiles: Array[Vector2i]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if tiles.is_empty():
		return mesh
	var verts := PackedVector3Array()
	var spots := PackedVector2Array()
	for tile in tiles:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			verts.append(Vector3(tile.x + corner.x, 0, tile.y + corner.y))
			spots.append(corner)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = spots
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Lights up the tiles under a dragging finger.
func show_picked(tiles: Array[Vector2i], color := Color.WHITE) -> void:
	_picked.visible = not tiles.is_empty()
	if _picked.visible:
		_picked.mesh = _tile_mesh(tiles)
		(_picked.material_override as StandardMaterial3D).albedo_color = Color(color, 0.55)


func _cover(sheet: MeshInstance3D, area: Rect2i, height: float) -> void:
	(sheet.mesh as PlaneMesh).size = area.size
	sheet.position = Vector3(area.position.x + area.size.x / 2.0, height, area.position.y + area.size.y / 2.0)


# --- Finding a place ---

## Where this building or the field stands, or would be tried first.
func spot_of(kind: String) -> Vector2i:
	return field.position if kind == "field" else places[kind].position if places.has(kind) else Vector2i.ZERO


## Shows a building or the first field somewhere else. good: whether it fits.
func show_plan(kind: String, at: Vector2i, good: bool) -> void:
	var area := _area(kind, at)
	if kind == "field":
		crops.show_ground(tiles_in(area))
		_scenery.clear(soil.merged(felled))
		_cover(_plan, area.grow(1), 0.2)
	else:
		_scenery.move(kind, area, turn_of(kind))
		_cover(_plan, _with_front(kind, area), 0.05)
	((_plan.mesh as PlaneMesh).material as StandardMaterial3D).albedo_color = PLAN_GOOD if good else PLAN_BAD
	if kind == "field":
		((_plan.mesh as PlaneMesh).material as StandardMaterial3D).albedo_color.a = 0.3  # the brown earth shows through
	_plan.visible = true


## Everything back to how it is.
func hide_plan(kind: String) -> void:
	_plan.visible = false
	turns = _turned.duplicate()
	if places.has(kind):
		_scenery.move(kind, places[kind], turn_of(kind))
	elif kind != "field":
		_scenery.drop(kind)
	_show_ground()


## With the side in front of it, which stays free.
func _with_front(kind: String, area: Rect2i) -> Rect2i:
	return area.merge(Rect2i(area.position + out(kind), area.size)) if _buildings[kind].has("front") else area


## Why this cannot stand here, as an error name, or empty when it can. The same rules as on the server.
## instead: other places for some buildings, such as a house that is not settled yet.
func why_not_place(kind: String, at: Vector2i, instead := {}) -> String:
	var body := _area(kind, at)
	var whole := _with_front(kind, body)
	if not ground.encloses(whole):
		return "bad_tile"
	if body.intersects(gate_way):
		return "gate_in_way"
	var others := places.duplicate()
	if field.has_area():
		others["field"] = field
	for other: String in instead:
		if instead[other] == null:
			others.erase(other)
		else:
			others[other] = _area(other, instead[other])
	for other: String in others:
		if other != kind and (whole.intersects(others[other]) or body.intersects(_with_front(other, others[other]))):
			return "too_close"
	if kind != "field":
		for tile: Vector2i in decor.keys() + trees.keys():
			if whole.has_point(tile):
				return "things_in_way"
	for p: Dictionary in plantings:
		var tile := Vector2i(int(p["x"]), int(p["y"]))
		if whole.has_point(tile):
			return "things_in_way"
	return ""


## The place closest to this one where it fits, or this one when there is none.
func free_spot(kind: String, wish: Vector2i, instead := {}) -> Vector2i:
	if why_not_place(kind, wish, instead).is_empty():
		return wish
	var best := wish
	var best_distance := INF
	for x in range(ground.position.x, ground.end.x):
		for y in range(ground.position.y, ground.end.y):
			var gap := Vector2(x, y).distance_squared_to(wish)
			if gap < best_distance and why_not_place(kind, Vector2i(x, y), instead).is_empty():
				best = Vector2i(x, y)
				best_distance = gap
	return best


## Keeps a building inside the fence.
func inside(kind: String, at: Vector2i) -> Vector2i:
	var whole := _with_front(kind, _area(kind, at))
	var moved := whole.position.clamp(ground.position, ground.end - whole.size)
	return at + moved - whole.position


func size_of(kind: String) -> Vector2i:
	return _area(kind, Vector2i.ZERO).size


## Where a player stands to use a building.
func front(kind: String) -> Vector2i:
	return Scenery.front(kind, places[kind], turn_of(kind))


## In front of the door of the house.
func doorstep() -> Vector2i:
	return front("house")


## Where the llama and the pets are when they do not follow anybody: in front of the house.
func yard() -> Rect2:
	var drawn: Rect2i = Scenery.DRAWN["house"]
	return Scenery.turned("house", house, turn_of("house"), Rect2(drawn.position.x - 0.5, drawn.end.y + 0.4, 6.0, 0.9))


## Where the animals of a kind walk around.
func roam(kind: String) -> Rect2:
	return Scenery.roam(kind, places[kind], turn_of(kind)) if places.has(kind) else yard()


## The ducks' own water: middle in x and z, radius in y.
func pool() -> Vector3:
	var at := Scenery.standing("duck", places["duck"], turn_of("duck")) * Vector3(Scenery.POOL.x, 0, Scenery.POOL.z)
	return Vector3(at.x, Scenery.POOL.y, at.z)


func _sale_tile() -> Vector2i:
	return Scenery.SALE + Vector2i(0, ground.end.y - Scenery.FIRST_END)


func hits_sale_sign(from: Vector3, direction: Vector3) -> bool:
	return for_sale and land < _land_tiers.size() and hits_building(Rect2i(_sale_tile() - Vector2i(1, 0), Vector2i(3, 1)), from, direction)


## Whether a tap is on this building. It may not be there at all.
func hits(kind: String, from: Vector3, direction: Vector3, tall := 2.4) -> bool:
	return places.has(kind) and hits_building(places[kind], from, direction, tall)


## What the minimap draws, bottom first: [area, color] pairs.
func map_patches() -> Array:
	var sand := Color("#d3ab70")
	var patches := []
	patches.append([Rect2(9.4, ground.end.y, 1.2, 9), sand])
	for kind: String in _ground_kinds:
		var color: Color = {"soil": Color("#8a5733"), "stones": Color("#b9b2a4"), "bricks": Color("#b0694a")}.get(kind, sand)
		# The server lists them row by row, so those side by side are drawn as one.
		var list: Array = _ground_kinds[kind]
		for i in range(0, list.size(), 2):
			if i > 0 and list[i + 1] == list[i - 1] and list[i] == list[i - 2] + 1:
				patches[-1][0] = Rect2(patches[-1][0].position, patches[-1][0].size + Vector2(1, 0))
			else:
				patches.append([Rect2(list[i], list[i + 1], 1, 1), color])
	for kind: String in places:
		patches.append([Rect2(places[kind]), MAP_COLORS.get(kind, Color("#b98d57"))])
	if places.has("duck"):
		patches.append([Rect2(pool().x - 1.4, pool().z - 1.4, 2.8, 2.8), Color("#48acc6")])
	for p: Dictionary in plantings:
		patches.append([Rect2(p["x"], p["y"], 1, 1), Color("#7b4b2a")])
	for tile: Vector2i in trees:
		patches.append([Rect2(tile, Vector2.ONE), Color("#2f6b28")])
	return patches


## Whether crops can grow here: it is plowed.
func is_field(tile: Vector2i) -> bool:
	return soil.has(tile) and is_land(tile)


## Whether something can be built here.
func is_land(tile: Vector2i) -> bool:
	return ground.has_point(tile) and not gate_way.has_point(tile) and is_open(tile) and not decor.has(tile)


## The kind of animal whose home covers this tile, or empty.
func pen_at(tile: Vector2i) -> String:
	for kind in Scenery.PENS:
		if places.has(kind) and places[kind].has_point(tile):
			return kind
	return ""


## Shows where crops can go while a seed is selected, or where anything can be built.
func show_grid(shown: bool, everywhere := false) -> void:
	_overlay.visible = shown
	_grid_everywhere = everywhere
	refresh_grid()


func planting_at(tile: Vector2i) -> Dictionary:
	for p: Dictionary in plantings:
		if int(p["x"]) == tile.x and int(p["y"]) == tile.y:
			return p
	return {}


func show_ranch(ranch: Dictionary) -> void:
	if str(ranch) != _ranch:
		_ranch = str(ranch)
		fence_step = clampi(int(ranch["fence"]), 1, 3)
		_scenery.show_ranch(ranch)


func paint_house(look: Dictionary) -> void:
	if str(look) != _paint:
		_paint = str(look)
		house_tall = 3.4 + 1.2 * Scenery.STOREYS[int(look["tier"]) - 1]
		_scenery.paint_house(look)


func set_decor(list: Array) -> void:
	var fresh := {}
	for d: Dictionary in list:
		fresh[Vector2i(int(d["x"]), int(d["y"]))] = d["kind"]
	if fresh == decor:
		return
	for tile: Vector2i in decor:
		_grid.set_point_solid(tile, wild_at(tile) != "")
	decor = fresh
	var spots := {}
	for part: String in _decor_layers:
		spots[part] = []
	for tile: Vector2i in decor:
		var kind: String = decor[tile]
		_grid.set_point_solid(tile, _solid_kinds.get(kind, false))
		if spots.has(kind):
			spots[kind].append(center(tile))
		if kind in ["lamp", "campfire", "parol", "christmas_tree", "pumpkin", "cauldron"]:
			spots["lamplight"].append(center(tile) + Vector3(0, 0.06, 0))
		if kind == "fence":
			# Rails reach halfway to each neighboring fence. One that stands alone gets a short piece.
			var alone := true
			for turn in 4:
				if decor.get(tile + [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN][turn]) == "fence":
					spots["rail"].append([center(tile), turn])
					alone = false
			if alone:
				spots["rail"].append([center(tile), 0])
				spots["rail"].append([center(tile), 2])
	for part: String in _decor_layers:
		var multi: MultiMesh = _decor_layers[part]
		multi.instance_count = spots[part].size()
		for i in spots[part].size():
			var spot: Variant = spots[part][i]
			multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, spot[1] * PI / 2.0), spot[0]) if spot is Array else Transform3D(Basis.from_scale(Vector3.ONE * DECOR_TREES.get(part, 1.0)), spot))


func set_trees(list: Array) -> void:
	var fresh := {}
	for t: Dictionary in list:
		fresh[Vector2i(int(t["x"]), int(t["y"]))] = t
	for tile: Vector2i in trees:
		if not fresh.has(tile):
			_grid.set_point_solid(tile, false)
	for tile: Vector2i in fresh:
		_grid.set_point_solid(tile, true)
	trees = fresh


## The tree under a tap, or NONE.
func tree_under(from: Vector3, direction: Vector3) -> Vector2i:
	var best := NONE
	var best_distance := INF
	for tile: Vector2i in trees:
		var bounds := AABB(center(tile) + Vector3(-0.5, 0, -0.5), Vector3(1.0, 2.3, 1.0))
		var hit: Variant = bounds.intersects_ray(from, direction)
		if hit != null and from.distance_to(hit) < best_distance:
			best = tile
			best_distance = from.distance_to(hit)
	return best


# --- Moving and cutting ---

## The kind of tree that grows here since before the player came, or empty.
func wild_at(tile: Vector2i) -> String:
	if not tile in _meadow or soil.has(tile) or paths.has(tile) or felled.has(tile):
		return ""
	return "blossom_tree" if _in_bloom.has(tile) else "shade_tree"


## What a finger points at: {"what": building, tree, decor, wild or ground, "kind", "at"}. Empty when there is nothing.
func thing_under(from: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	var look := func(what: String, kind: String, at: Vector2i, bounds: AABB) -> float:
		var hit: Variant = bounds.intersects_ray(from, direction)
		if hit == null or from.distance_to(hit) >= nearest:
			return nearest
		best.merge({"what": what, "kind": kind, "at": at}, true)
		return from.distance_to(hit)
	var over := func(tile: Vector2i, tall: float) -> AABB: return AABB(center(tile) - Vector3(0.5, 0, 0.5), Vector3(1, tall, 1))
	for kind: String in places:
		var tall: float = house_tall if kind == "house" else 3.0 if kind in ["barn", "greenhouse", "windmill"] else 0.4 if kind in Scenery.PENS else 1.6
		nearest = look.call("building", kind, places[kind].position, AABB(Vector3(places[kind].position.x, 0, places[kind].position.y), Vector3(places[kind].size.x, tall, places[kind].size.y)))
	for tile: Vector2i in trees:
		nearest = look.call("tree", trees[tile]["kind"], tile, over.call(tile, 2.3))
	for tile: Vector2i in decor:
		nearest = look.call("decor", decor[tile], tile, over.call(tile, 2.8 if DECOR_TREES.has(decor[tile]) else 2.2 if decor[tile] in ["lamp", "flower_arch", "christmas_tree", "kubo"] else 0.1 if decor[tile] == "path" else 0.9))
	for tile: Vector2i in _meadow:
		if wild_at(tile):
			nearest = look.call("wild", wild_at(tile), tile, over.call(tile, 2.8))
	if best.is_empty():
		var floor_at: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, direction)
		var tile := NONE if floor_at == null else tile_at(floor_at)
		if soil.has(tile) or paths.has(tile):
			return {"what": "ground", "kind": "soil" if soil.has(tile) else paths[tile], "at": tile}
	return best


## The tiles that move together: a plot of soil is one piece.
func plot_of(thing: Dictionary) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = [thing["at"]]
	if thing["kind"] == "soil":
		var seen := {thing["at"]: true}
		var i := 0
		while i < tiles.size():
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				if soil.has(tiles[i] + step) and not seen.has(tiles[i] + step):
					seen[tiles[i] + step] = true
					tiles.append(tiles[i] + step)
			i += 1
	return tiles


## Why a thing cannot go there, as an error name, or empty when it can. The server has the same rules.
func why_not_move(thing: Dictionary, tiles: Array[Vector2i], away: Vector2i, player_tile: Vector2i) -> String:
	if thing["what"] != "ground":
		return why_not_build("tree" if thing["what"] in ["tree", "wild"] else thing["kind"], thing["at"] + away, player_tile)
	var own := {}
	for tile in tiles:
		own[tile] = true
	var growing := {}
	for p: Dictionary in plantings:
		growing[Vector2i(int(p["x"]), int(p["y"]))] = true
	for tile in tiles:
		var to := tile + away
		if not ground.has_point(to) or places.values().any(func(rect: Rect2i) -> bool: return rect.has_point(to)) or thing["kind"] == "soil" and gate_way.has_point(to):
			return "outside_field"
		if not own.has(to) and (soil.has(to) or paths.has(to) or growing.has(to)) or trees.has(to) or thing["kind"] == "soil" and decor.has(to):
			return "tile_occupied"
	return ""


## A copy of the thing over the tile where it would go. An empty thing takes it away.
func show_ghost(thing: Dictionary, tile := Vector2i.ZERO, now_ms := 0.0) -> void:
	if thing.is_empty() or thing["what"] == "ground":
		if _ghost:
			_ghost.queue_free()
			_ghost = null
		return
	if _ghost == null:
		_ghost = MeshInstance3D.new()
		var tree: bool = thing["what"] == "tree"
		_ghost.mesh = _tree_layers[thing["kind"]][tree_stage(trees[thing["at"]], now_ms)].mesh if tree else _decor_layers[thing["kind"]].mesh
		_ghost.scale = Vector3.ONE * (TREE_SIZE if tree else float(DECOR_TREES.get(thing["kind"], 1.0)))
		add_child(_ghost)
	_ghost.position = center(tile) + Vector3(0, 0.25, 0)


## The shortest way to stand next to a tile. Empty when there is none, or when already there.
func path_beside(from: Vector3, tile: Vector2i) -> PackedVector3Array:
	var best := PackedVector3Array()
	for step: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		if tile_at(from) == tile + step:
			return PackedVector3Array()
		if is_open(tile + step):
			var way := path(from, tile + step)
			if not way.is_empty() and (best.is_empty() or way.size() < best.size()):
				best = way
	return best


## 0 sapling, 1 young, 2 grown, 3 with fruit.
func tree_stage(tree: Dictionary, now_ms: float) -> int:
	if now_ms >= tree["readyAt"]:
		return 3
	if now_ms >= tree["grownAt"]:
		return 2
	return 1 if (now_ms - tree["plantedAt"]) / (tree["grownAt"] - tree["plantedAt"]) >= YOUNG_FROM else 0


func _draw_trees(now_ms: float) -> void:
	var places := {}
	for kind: String in _tree_layers:
		places[kind] = [[], [], [], []]
	for tile: Vector2i in trees:
		if places.has(trees[tile]["kind"]):
			places[trees[tile]["kind"]][tree_stage(trees[tile], now_ms)].append(tile)
	if str(places) == _trees_drawn:
		return
	_trees_drawn = str(places)
	for kind: String in _tree_layers:
		for stage in 4:
			var multi: MultiMesh = _tree_layers[kind][stage]
			multi.instance_count = places[kind][stage].size()
			for i in multi.instance_count:
				multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * TREE_SIZE), center(places[kind][stage][i])))


## Those of these tiles that can become soil or a path ("grass" for neither). Nothing is said about how many may.
func layable(tiles: Array[Vector2i], kind: String) -> Array[Vector2i]:
	var planted := {}
	for p: Dictionary in plantings:
		planted[Vector2i(int(p["x"]), int(p["y"]))] = true
	return tiles.filter(func(tile: Vector2i) -> bool:
		var now: String = "soil" if soil.has(tile) else paths.get(tile, "grass")
		return now != kind and ground.has_point(tile) and not planted.has(tile) and not (kind != "grass" and trees.has(tile)) \
				and not (kind == "soil" and gate_way.has_point(tile)) and not places.values().any(func(rect: Rect2i) -> bool: return rect.has_point(tile)))


## Why nothing can be built here, as an error name, or empty when it can.
func why_not_build(kind: String, tile: Vector2i, player_tile: Vector2i) -> String:
	if not ground.has_point(tile) or gate_way.has_point(tile) or places.values().any(func(rect: Rect2i) -> bool: return rect.has_point(tile)):
		return "outside_field"
	if decor.has(tile) or trees.has(tile) or not planting_at(tile).is_empty():
		return "tile_occupied"
	if not is_open(tile):
		return "tile_occupied"  # a tree of the meadow
	if not _solid_kinds[kind]:
		return ""
	if tile == player_tile:
		return "you_are_here"
	var before := _reachable()
	_grid.set_point_solid(tile, true)
	var after := _reachable()
	_grid.set_point_solid(tile, false)
	return "" if after >= before - 1 else "closes_off"


## How many tiles can be walked to from the gate.
func _reachable() -> int:
	var seen := {exit.position: true}
	var queue: Array[Vector2i] = [exit.position]
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]:
			if not seen.has(tile + step) and is_open(tile + step):
				seen[tile + step] = true
				queue.append(tile + step)
	return seen.size()


## Nearest ripe crop or fruit, or NONE.
func nearest_ripe(from: Vector3, now_ms: float) -> Vector2i:
	var tiles: Array[Vector2i] = []
	for p: Dictionary in plantings:
		if now_ms >= p["readyAt"]:
			tiles.append(Vector2i(int(p["x"]), int(p["y"])))
	for tile: Vector2i in trees:
		if now_ms >= trees[tile]["readyAt"]:
			tiles.append(tile)
	return _nearest(from, tiles)


## Nearest crop that still grows and was not watered, or NONE.
func nearest_dry(from: Vector3, now_ms: float) -> Vector2i:
	var tiles: Array[Vector2i] = []
	for p: Dictionary in plantings:
		if now_ms < p["readyAt"] and not p["watered"]:
			tiles.append(Vector2i(int(p["x"]), int(p["y"])))
	return _nearest(from, tiles)


## Crops with a bug on them.
func bitten(now_ms: float) -> Array:
	return plantings.filter(func(p: Dictionary) -> bool: return not CropField.pest_on(p, now_ms).is_empty())


## Nearest empty field tile, or NONE.
func nearest_empty(from: Vector3) -> Vector2i:
	var used := {}
	for p: Dictionary in plantings:
		used[Vector2i(int(p["x"]), int(p["y"]))] = true
	var tiles: Array[Vector2i] = []
	for tile: Vector2i in soil:
		if is_field(tile) and not used.has(tile):
			tiles.append(tile)
	return _nearest(from, tiles)


func refresh(now_ms: float) -> void:
	_draw_trees(now_ms)
	crops.show_crops(plantings, now_ms)


func _rect(r: Dictionary) -> Rect2i:
	return Rect2i(int(r["x"]), int(r["y"]), int(r["w"]), int(r["h"]))
