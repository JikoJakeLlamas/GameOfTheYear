class_name HouseRoom
extends Place
## The inside of a house, open at the top and the front like a doll's house. The owner can arrange the furniture.

const TALL := 2.7  # the walls
const HEIGHTS := {"bookshelf": 1.8, "wardrobe": 2.0, "fridge": 2.0, "trophy_case": 2.0, "fireplace": 2.1, "piano": 1.4, "floor_lamp": 1.7, "television": 1.5, "aquarium": 1.4, "bed": 1.0, "house_plant": 1.2, "stove": 1.2, "shower": 2.2, "washbasin": 1.8}
const DOOR := "room_door"
const WALL := "room_wall"
const THICK := 0.14  # walls between rooms
const LOW := 0.36  # what is left of a wall that would hide the player
const NO_EDGE := Vector3i(-1, -1, -1)

var held := {}  # the piece being placed: kind, x, y, turn. Stairs also have a design
var storey := 1  # 2 is upstairs. Both floors have the same tiles
var stairs := {}  # a piece of the kind "stairs", or empty
var _rules: Dictionary
var _size: Vector2i
var _tier := 1
var _door: Rect2i  # free tiles in front of the way out
var _furniture: Array = []
var _other_floor: Array = []
var _steps: MeshInstance3D
var _drawn := ""
var _look := ""
var _walls: Node3D
var _pieces: Node3D
var _ghost: MeshInstance3D
var _ghost_area: MeshInstance3D
var dividers := {}  # walls and doors on the edges of tiles: (x, y, 0 for the north edge or 1 for the west edge) -> kind
var _runs: Array[Dictionary] = []  # walls in one line are lowered together
var _plan: Node3D  # walls the player is about to build


## tier: the size of the house. Each one has a wider and deeper room, with the door still in the middle.
func build(catalog: Dictionary, tier := 1) -> void:  # set storey first
	_rules = catalog["room"]
	_tier = tier
	var more: Dictionary = _rules["perTier"]
	_size = Vector2i(int(_rules["w"]) + int(more["w"]) * (tier - 1), int(_rules["h"]) + int(more["h"]) * (tier - 1))
	_door = Rect2i(int(_rules["door"]["x"]) + int(more["w"]) / 2 * (tier - 1), _size.y - 1, int(_rules["door"]["w"]), 1)
	exit = Rect2i(_door.position.x, _size.y, _door.size.x, 1)
	arrival = Vector2i(_door.position.x, _size.y - 2)
	if storey == 2:
		_door = Rect2i()
		exit = Rect2i()
	_lay_out(Rect2i(0, 0, _size.x, _size.y + 1), [], [])
	_ghost_area = _sheet(Vector2.ONE, Color.WHITE)


## Where the camera looks to see the whole room, and how close it can be.
func middle() -> Vector3:
	return Vector3(_size.x / 2.0, 0.0, _size.y * 0.414)


func fitting_zoom() -> float:
	return 17.5 / _size.x


## room: what the server says about it. trophies: for the trophy case.
func furnish(room: Dictionary, trophies: Array) -> void:
	var found: Variant = room.get("stairs")
	stairs = {} if found == null or _tier < int(_rules["stairs"]["tier"]) else {"kind": "stairs", "x": int(found["x"]), "y": int(found["y"]), "turn": int(found["turn"]), "design": found["design"]}
	var look := "%s %s" % [room["walls"], room["floor"]]
	var walled := {}
	for each: Dictionary in room.get("dividers" if storey == 1 else "dividersUp", []):
		walled[Vector3i(int(each["x"]), int(each["y"]), int(each["side"]))] = each["kind"]
	if walled != dividers or look != _look.substr(0, look.length()):
		dividers = walled
		_put_up(Color(room["walls"]))
	if storey == 2:
		look += " %s" % area(stairs)
		arrival = landing(stairs)
	if look != _look:
		_look = look
		if _walls:
			_walls.free()
		_walls = _shell(Color(room["walls"]), Color(room["floor"]))
		add_child(_walls)
	var upstairs: Array = room.get("upstairs", [])
	_furniture = room["furniture"] if storey == 1 else upstairs
	_other_floor = upstairs if storey == 1 else room["furniture"]
	if str(_furniture, trophies, stairs) == _drawn:
		return
	_drawn = str(_furniture, trophies, stairs)
	if _pieces:
		_pieces.free()
	_pieces = Node3D.new()
	add_child(_pieces)
	_grid.fill_solid_region(Rect2i(Vector2i.ZERO, _size), false)
	_grid.fill_solid_region(Rect2i(0, _size.y, _size.x, 1), true)
	if storey == 1:
		_grid.fill_solid_region(exit, false)
	if not stairs.is_empty():
		_steps = MeshInstance3D.new()
		_steps.mesh = StairModels.mesh(stairs["design"])
		_stand(_steps, stairs)
		_pieces.add_child(_steps)
		_grid.fill_solid_region(area(stairs))
		if storey == 2:
			_steps.position.y = -StairModels.RISE
			_pieces.add_child(_railing())
	for piece: Dictionary in _furniture:
		var model := MeshInstance3D.new()
		model.mesh = FurnitureModels.mesh(piece["kind"])
		_stand(model, piece)
		_pieces.add_child(model)
		if not _is_flat(piece["kind"]):
			_grid.fill_solid_region(area(piece))
		if piece["kind"] == "trophy_case" and not trophies.is_empty():
			var cups := MeshKit.new()
			for i in mini(trophies.size(), 12):
				TrophyModels.cup(cups, Vector3(-0.63 + 0.42 * (i % 4), FurnitureModels.CASE_SHELVES[2 - i / 4], 0.04), 0.42, int(trophies[i]["place"]), trophies[i]["board"])
			model.add_child(cups.node())


func _is_flat(kind: String) -> bool:
	return kind != "stairs" and _rules["furniture"][kind].get("flat", false)


func _design(id: String) -> Dictionary:
	for design: Dictionary in _rules["stairs"]["designs"]:
		if design["id"] == id:
			return design
	return _rules["stairs"]["designs"][0]


## The tiles in front of the first step.
func foot(piece: Dictionary) -> Rect2i:
	var a := area(piece)
	match int(piece["turn"]):
		0: return Rect2i(a.position.x, a.end.y, a.size.x, 1)
		1: return Rect2i(a.position.x - 1, a.position.y, 1, a.size.y)
		2: return Rect2i(a.position.x, a.position.y - 1, a.size.x, 1)
		_: return Rect2i(a.end.x, a.position.y, 1, a.size.y)


## Where people come out upstairs: straight on, or to a side when a wall is there. The server has the same rule.
func landing(piece: Dictionary) -> Vector2i:
	var a := area(piece)
	var low := a.position
	var high := a.end - Vector2i.ONE
	var tries: Array = [
		[Vector2i(low.x, low.y - 1), Vector2i(high.x + 1, low.y), Vector2i(low.x - 1, low.y)],
		[Vector2i(high.x + 1, low.y), Vector2i(high.x, high.y + 1), Vector2i(high.x, low.y - 1)],
		[Vector2i(high.x, high.y + 1), Vector2i(high.x + 1, high.y), Vector2i(low.x - 1, high.y)],
		[Vector2i(low.x - 1, high.y), Vector2i(low.x, high.y + 1), Vector2i(low.x, low.y - 1)],
	][int(piece["turn"])]
	for tile: Vector2i in tries:
		if Rect2i(Vector2i.ZERO, _size).has_point(tile):
			return tile
	return low


## Where someone stands who just used the stairs, or wants to.
func at_stairs() -> Vector2i:
	return foot(stairs).position if storey == 1 else landing(stairs)


## A fence around the opening in the upper floor, open where people come out.
func _railing() -> MeshInstance3D:
	var kit := MeshKit.new()
	var hole := area(stairs)
	var gap := landing(stairs)
	var color := StairModels.rail_color(stairs["design"])
	for x in range(hole.position.x, hole.end.x):
		for y in range(hole.position.y, hole.end.y):
			for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := Vector2i(x, y) + way
				if hole.has_point(next) or next == gap or not Rect2i(Vector2i.ZERO, _size).has_point(next):
					continue
				var middle := center(Vector2i(x, y)) + Vector3(way.x, 0, way.y) * 0.5
				var along := Vector3(absi(way.y), 0, absi(way.x)) * 0.5
				kit.box(middle + Vector3(0, 0.86, 0), Vector3(0.08, 0.07, 0.08) + along * 2.0, color)
				kit.box(middle + Vector3(0, 0.12, 0), Vector3(0.05, 0.05, 0.05) + along * 2.0, color)
				for i in 4:
					kit.box(middle + along * (-0.75 + i * 0.5) + Vector3(0, 0.45, 0), Vector3(0.045, 0.8, 0.045), color.lightened(0.06))
				for end: float in [-1.0, 1.0]:
					kit.box(middle + along * end + Vector3(0, 0.47, 0), Vector3(0.1, 0.96, 0.1), color.darkened(0.08))
	return kit.node()


## The tiles a piece covers.
func area(piece: Dictionary) -> Rect2i:
	var tiles: Dictionary = _design(piece["design"]) if piece["kind"] == "stairs" else _rules["furniture"][piece["kind"]]
	var covers := Vector2i(int(tiles["w"]), int(tiles["h"]))
	return Rect2i(Vector2i(int(piece["x"]), int(piece["y"])), covers if int(piece["turn"]) % 2 == 0 else Vector2i(covers.y, covers.x))


func _stand(model: Node3D, piece: Dictionary) -> void:
	var tiles := Rect2(area(piece))
	model.position = Vector3(tiles.get_center().x, 0.0, tiles.get_center().y)
	model.rotation.y = -PI / 2.0 * int(piece["turn"])


## The piece under a tap, or an empty dictionary. Rugs come last.
func piece_at(from: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	for piece: Dictionary in _furniture + ([] if stairs.is_empty() else [stairs]):
		var tiles := area(piece)
		var flat := _is_flat(piece["kind"])
		var bounds := AABB(Vector3(tiles.position.x, 0, tiles.position.y), Vector3(tiles.size.x, 0.05 if flat else 1.6 if piece["kind"] == "stairs" and storey == 1 else HEIGHTS.get(piece["kind"], 0.9), tiles.size.y))
		var hit: Variant = bounds.intersects_ray(from, direction)
		if hit != null and from.distance_to(hit) + (50.0 if flat else 0.0) < nearest:
			nearest = from.distance_to(hit) + (50.0 if flat else 0.0)
			best = piece
	return best


## A free tile next to a piece that the player can walk to, or (-1, -1).
func beside(piece: Dictionary, from: Vector3) -> Vector2i:
	var best := NONE
	var shortest := 999
	var tiles := area(piece)
	for x in range(tiles.position.x - 1, tiles.end.x + 1):
		for y in range(tiles.position.y - 1, tiles.end.y + 1):
			var tile := Vector2i(x, y)
			var steps := path(from, tile).size() if is_open(tile) and not _walled(tile, tile.clamp(tiles.position, tiles.end - Vector2i.ONE)) else 0
			if steps > 0 and steps < shortest:
				shortest = steps
				best = tile
	return best


## Why the piece cannot stand here, as an error name, or empty when it can.
func why_not(piece: Dictionary, player: Vector2i) -> String:
	var tiles := area(piece)
	var flat := _is_flat(piece["kind"])
	if not Rect2i(Vector2i.ZERO, _size).encloses(tiles):
		return "tile_occupied"
	if not flat and storey == 1 and tiles.intersects(_door):
		return "blocks_door"
	var goals: Array[Vector2i] = []
	if storey == 1:
		goals.append(exit.position)
	if piece["kind"] == "stairs":
		var first := foot(piece)
		if not Rect2i(Vector2i.ZERO, _size).encloses(first):
			return "stairs_space"
		for other: Dictionary in _furniture:
			if area(other).intersects(tiles) or not _is_flat(other["kind"]) and area(other).intersects(first):
				return "tile_occupied"
		for other: Dictionary in _other_floor:
			if area(other).intersects(tiles) or not _is_flat(other["kind"]) and area(other).has_point(landing(piece)):
				return "upstairs_taken"
		if _cut(tiles.merge(first)) if storey == 1 else _cut(tiles):
			return "wall_here"
		goals.append(first.position)
	else:
		for other: Dictionary in _furniture:
			if _is_flat(other["kind"]) == flat and area(other).intersects(tiles):
				return "tile_occupied"
		if not flat and _cut(tiles):
			return "wall_here"
		if not stairs.is_empty():
			if tiles.intersects(area(stairs)):
				return "tile_occupied"
			if not flat and (tiles.intersects(foot(stairs)) if storey == 1 else tiles.has_point(landing(stairs))):
				return "blocks_stairs"
			if not _route(player, at_stairs()).is_empty():
				goals.append(at_stairs())
	if flat:
		return ""
	if tiles.has_point(player):
		return "you_are_here"
	# Stairs that move leave their old place free.
	var moves: bool = piece["kind"] == "stairs" and not stairs.is_empty()
	if moves:
		_grid.fill_solid_region(area(stairs), false)
	_grid.fill_solid_region(tiles, true)
	var open := goals.all(func(goal: Vector2i) -> bool: return not _route(player, goal).is_empty())
	_grid.fill_solid_region(tiles, false)
	if moves:
		_grid.fill_solid_region(area(stairs), true)
	return "" if open else "closes_off"


## Shows a see-through copy that can still be moved. An empty kind ends it.
func hold(piece: Dictionary, player: Vector2i) -> void:
	if _ghost:
		_ghost.free()
		_ghost = null
	held = piece
	_ghost_area.visible = not held.is_empty()
	if is_instance_valid(_steps):
		_steps.visible = held.get("kind", "") != "stairs"
	if held.is_empty():
		return
	var tiles := area(held)
	held["x"] = clampi(int(held["x"]), 0, _size.x - tiles.size.x)
	held["y"] = clampi(int(held["y"]), 0, _size.y - tiles.size.y)
	tiles = area(held)
	_ghost = MeshInstance3D.new()
	_ghost.mesh = StairModels.mesh(held["design"]) if held["kind"] == "stairs" else FurnitureModels.mesh(held["kind"])
	_stand(_ghost, held)
	_ghost.position.y = 0.12
	add_child(_ghost)
	(_ghost_area.mesh as PlaneMesh).size = Vector2(tiles.size) + Vector2(0.5, 0.5)  # shows around the piece
	((_ghost_area.mesh as PlaneMesh).material as StandardMaterial3D).albedo_color = Color(0.3, 1.0, 0.35, 0.55) if why_not(held, player).is_empty() else Color(1.0, 0.25, 0.2, 0.6)
	_ghost_area.position = Vector3(tiles.position.x + tiles.size.x / 2.0, 0.09, tiles.position.y + tiles.size.y / 2.0)


## Puts the middle of the held piece on this tile.
func move_held(tile: Vector2i, player: Vector2i) -> void:
	var piece := held.duplicate()
	var covers := area(piece).size
	piece["x"] = tile.x - (covers.x - 1) / 2
	piece["y"] = tile.y - (covers.y - 1) / 2
	hold(piece, player)


## The first spot where a new piece fits, starting near the middle.
func spot_for(kind: String, player: Vector2i, design := "") -> Dictionary:
	var spots := []
	for x in _size.x:
		for y in _size.y:
			spots.append(Vector2i(x, y))
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(_size / 2) < b.distance_squared_to(_size / 2))
	for turn in 2 if design.is_empty() else 4:
		for spot: Vector2i in spots:
			var piece := {"kind": kind, "x": spot.x, "y": spot.y, "turn": turn}
			if not design.is_empty():
				piece["design"] = design
			if why_not(piece, player).is_empty():
				return piece
	return {"kind": kind, "x": _size.x / 2, "y": _size.y / 2, "turn": 0, "design": design}


func map_patches() -> Array:
	var patches := [[Rect2(-30, -30, 70, 70), Color("#33261c")], [Rect2(Vector2.ZERO, _size), Color(_look.get_slice(" ", 1))], [Rect2(exit), Color("#d3ab70")]]
	if not stairs.is_empty():
		patches.append([Rect2(area(stairs)), Color("#e3c08a")])
	for piece: Dictionary in _furniture:
		patches.append([Rect2(area(piece)), Color("#b8483c") if _is_flat(piece["kind"]) else Color("#7b4b2a")])
	for edge: Vector3i in dividers:
		if dividers[edge] == WALL:
			patches.append([Rect2(edge.x - 0.1, edge.y - 0.1, 0.2 if edge.z else 1.2, 1.2 if edge.z else 0.2), Color("#fbf3e2")])
	return patches


# --- Walls and doors between rooms ---

## Whether a wall stands between two tiles next to each other. Doors open by themselves.
func _walled(a: Vector2i, b: Vector2i) -> bool:
	if a.x != b.x and a.y != b.y:
		return false
	return a != b and dividers.get(Vector3i(maxi(a.x, b.x), maxi(a.y, b.y), int(a.x != b.x)), "") == WALL


## Whether a wall or door runs through these tiles.
func _cut(tiles: Rect2i) -> bool:
	return dividers.keys().any(func(edge: Vector3i) -> bool: return _runs_through(edge, tiles))


func _runs_through(edge: Vector3i, tiles: Rect2i) -> bool:
	return tiles.has_point(Vector2i(edge.x, edge.y)) and (edge.x > tiles.position.x if edge.z else edge.y > tiles.position.y)


## Nobody gets so close to a wall that a part of them would be inside it.
func can_stand(point: Vector3) -> bool:
	if not super(point):
		return false
	var tile := tile_at(point)
	var at := Vector2(point.x - tile.x, point.z - tile.y)
	return dividers.is_empty() or not ((at.x < 0.2 and _walled(tile, tile + Vector2i.LEFT)) or (at.x > 0.8 and _walled(tile, tile + Vector2i.RIGHT))
			or (at.y < 0.2 and _walled(tile, tile + Vector2i.UP)) or (at.y > 0.8 and _walled(tile, tile + Vector2i.DOWN)))


func path(from: Vector3, to: Vector2i) -> PackedVector3Array:
	if dividers.is_empty():
		return super(from, to)
	var points := PackedVector3Array()
	var tiles := _route(tile_at(from), to)
	for i in tiles.size():
		if i > 0 or tiles.size() == 1:
			points.append(center(tiles[i]))
	return points


## The shortest way around walls and through doors. Empty when there is none.
func _route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if dividers.is_empty():
		return _grid.get_id_path(from, to)
	var way: Array[Vector2i] = []
	if not is_open(to) or not _grid.region.has_point(from):
		return way
	var before := {from: from}
	var cost := {from: 0.0}
	var next: Array[Vector2i] = [from]
	while not next.is_empty():
		var nearest := 0
		for i in range(1, next.size()):
			if cost[next[i]] < cost[next[nearest]]:
				nearest = i
		var tile := next[nearest]
		next.remove_at(nearest)
		if tile == to:
			while tile != from:
				way.push_front(tile)
				tile = before[tile]
			way.push_front(from)
			return way
		for x in range(-1, 2):
			for y in range(-1, 2):
				var step := Vector2i(x, y)
				var there := tile + step
				if step == Vector2i.ZERO or not is_open(there):
					continue
				if x != 0 and y != 0:  # around a corner only where all is free
					var one := tile + Vector2i(x, 0)
					var other := tile + Vector2i(0, y)
					if not is_open(one) or not is_open(other) or _touches_edge(tile, one) or _touches_edge(tile, other) or _touches_edge(one, there) or _touches_edge(other, there):
						continue
				elif _walled(tile, there):
					continue
				var steps: float = cost[tile] + step.length()
				if steps < cost.get(there, INF):
					if not cost.has(there):
						next.append(there)
					cost[there] = steps
					before[there] = tile
	return way


func _touches_edge(a: Vector2i, b: Vector2i) -> bool:
	return dividers.has(Vector3i(maxi(a.x, b.x), maxi(a.y, b.y), int(a.x != b.x)))


## The edge a finger points at. from and direction: the ray through the screen.
func edge_at(point: Vector3) -> Vector3i:
	var tile := tile_at(point)
	var at := Vector2(point.x - tile.x, point.z - tile.y)
	var best := NO_EDGE
	var nearest := 1.0
	for choice: Array in [[at.x, Vector3i(tile.x, tile.y, 1)], [1.0 - at.x, Vector3i(tile.x + 1, tile.y, 1)], [at.y, Vector3i(tile.x, tile.y, 0)], [1.0 - at.y, Vector3i(tile.x, tile.y + 1, 0)]]:
		if choice[0] < nearest and _has_edge(choice[1]):
			nearest = choice[0]
			best = choice[1]
	return best


func _has_edge(edge: Vector3i) -> bool:
	return edge.x >= edge.z and edge.y >= 1 - edge.z and edge.x < _size.x and edge.y < _size.y


## A straight line of edges between two points on the floor, from corner to corner.
func edges_between(from: Vector3, to: Vector3) -> Array[Vector3i]:
	var a := Vector2i(clampi(roundi(from.x), 0, _size.x), clampi(roundi(from.z), 0, _size.y))
	var b := Vector2i(clampi(roundi(to.x), 0, _size.x), clampi(roundi(to.z), 0, _size.y))
	var edges: Array[Vector3i] = []
	if absf(to.x - from.x) >= absf(to.z - from.z):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x)):
			edges.append(Vector3i(x, a.y, 0))
	else:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y)):
			edges.append(Vector3i(a.x, y, 1))
	return edges.filter(_has_edge)


## Whether something is in the way of a wall or door. The server has the same rule.
func edge_blocked(edge: Vector3i) -> bool:
	if storey == 1 and _runs_through(edge, _door):
		return true
	if not stairs.is_empty():
		var steps := area(stairs)
		if _runs_through(edge, steps) or storey == 1 and _runs_through(edge, steps.merge(foot(stairs))):
			return true
		var here := Vector2i(edge.x, edge.y)
		var there := here - (Vector2i.RIGHT if edge.z else Vector2i.DOWN)
		var out := landing(stairs)
		if storey == 2 and (here == out and steps.has_point(there) or there == out and steps.has_point(here)):
			return true
	return _furniture.any(func(piece: Dictionary) -> bool: return not _is_flat(piece["kind"]) and _runs_through(edge, area(piece)))


## Shows the walls the player is about to build. good: those that fit, bad: those that do not.
func show_edges(good: Array[Vector3i], bad: Array[Vector3i] = [], color := Color(0.3, 1.0, 0.35, 0.75)) -> void:
	if _plan:
		_plan.free()
		_plan = null
	if good.is_empty() and bad.is_empty():
		return
	_plan = Node3D.new()
	add_child(_plan)
	for edge in good + bad:
		var sheet := _sheet(Vector2(0.94, 0.2) if edge.z == 0 else Vector2(0.2, 0.94), color if edge in good else Color(1.0, 0.25, 0.2, 0.75))
		sheet.reparent(_plan)
		sheet.position = Vector3(edge.x + (0.0 if edge.z else 0.5), LOW + 0.1, edge.y + (0.5 if edge.z else 0.0))
		sheet.visible = true


## Whether the player can get out of the house, or back to the stairs.
func has_way_out(player: Vector2i) -> bool:
	return not _route(player, exit.position if storey == 1 else at_stairs()).is_empty()


## Builds all walls and doors again.
func _put_up(paint: Color) -> void:
	for run in _runs:
		(run["node"] as Node3D).free()
	_runs.clear()
	for edge: Vector3i in dividers:
		var along := Vector3i(0, 1, 0) if edge.z else Vector3i(1, 0, 0)
		if dividers.has(edge - along):
			continue  # not the first of its line
		var kinds: Array[String] = []
		var next := edge
		while dividers.has(next):
			kinds.append(dividers[next])
			next += along
		var node := Node3D.new()
		node.position = Vector3(edge.x, 0, edge.y)
		node.rotation.y = -PI / 2.0 if edge.z else 0.0
		add_child(node)
		var full := WallModels.full(kinds, paint, TALL)
		var low := WallModels.low(kinds, paint, LOW)
		low.visible = false
		node.add_child(full)
		node.add_child(low)
		var doors: Array[Node3D] = []
		for i in kinds.size():
			if kinds[i] == DOOR:
				var leaf := WallModels.door()
				leaf.position = Vector3(i + 0.1, 0, 0)
				full.add_child(leaf)
				doors.append(leaf)
		_runs.append({"node": node, "full": full, "low": low, "doors": doors, "edge": edge, "long": kinds.size(), "down": 0.0})


## A wall that faces the camera is only up while the player stands before it, so that it never hides what is behind.
## The others go down when the player is behind them, and all of them for arranging. Doors open for whoever stands there.
func look_around(delta: float, who: Vector3, all_low: bool) -> void:
	for run in _runs:
		var edge: Vector3i = run["edge"]
		var long: int = run["long"]
		var hides := false
		if edge.z == 0:
			hides = not (who.z > edge.y - 0.05 and who.z < edge.y + 4.0 and who.x > edge.x - 0.4 and who.x < edge.x + long + 0.4)
		else:
			var behind := (edge.x - who.x) * signf(_size.x / 2.0 - edge.x)
			hides = behind > 0.0 and behind < 1.0 and who.z > edge.y - 0.6 and who.z < edge.y + long + 1.6
		var down := move_toward(float(run["down"]), 1.0 if hides or all_low else 0.0, delta * 4.0)
		if down != run["down"]:
			run["down"] = down
			(run["full"] as Node3D).position.y = -smoothstep(0.0, 1.0, down) * (TALL - LOW)
			(run["full"] as Node3D).visible = down < 1.0
			(run["low"] as Node3D).visible = down > 0.9
		for leaf: Node3D in run["doors"]:
			var away: Vector3 = who - (run["node"] as Node3D).transform * (leaf.position + Vector3(0.4, 0, 0))
			# It swings away from whoever comes.
			var side := signf(((run["node"] as Node3D).basis.inverse() * away).z)
			var wide: float = leaf.get_meta("open", 0.0)
			var wish := 0.0 if Vector2(away.x, away.z).length() > 1.15 else (signf(wide) if absf(wide) > 0.2 else side) * 1.75
			wide = move_toward(wide, wish, delta * 6.0)
			leaf.set_meta("open", wide)
			leaf.rotation.y = wide


func _shell(walls: Color, planks: Color) -> Node3D:
	var kit := MeshKit.new()
	var w := float(_size.x)
	var h := float(_size.y)
	var paper := Color(walls, MeshKit.PLASTERED)
	var trim := Color("#fbf3e2", MeshKit.WOODEN)
	var wood := Color(planks, MeshKit.WOODEN)
	var hole := Rect2(area(stairs)) if storey == 2 else Rect2()
	# Dark all around, so only the room is seen.
	kit.box(Vector3(w / 2.0, -0.7 if storey == 1 else -StairModels.RISE - 0.1, h / 2.0), Vector3(90, 0.2, 90), Color("#33261c"))
	var under := Color("#6d4526", MeshKit.WOODEN)
	if storey == 1:
		kit.box(Vector3(w / 2.0, -0.32, h / 2.0), Vector3(w + 0.5, 0.5, h + 0.5), under)
	else:
		# Four parts around the opening.
		for part: Rect2 in [Rect2(-0.25, -0.25, w + 0.5, hole.position.y + 0.25), Rect2(-0.25, hole.end.y, w + 0.5, h + 0.25 - hole.end.y),
				Rect2(-0.25, hole.position.y, hole.position.x + 0.25, hole.size.y), Rect2(hole.end.x, hole.position.y, w + 0.25 - hole.end.x, hole.size.y)]:
			kit.box(Vector3(part.get_center().x, -0.32, part.get_center().y), Vector3(part.size.x, 0.5, part.size.y), under)
	# Floor boards of different lengths.
	for row in _size.y * 2:
		var x := 0.0
		var i := 0
		while x < w - 0.01:
			var length := minf([2.6, 1.8, 3.1, 2.2][(row * 3 + i) % 4] + (0.45 * (row * 3 % 4) if i == 3 and _tier > 1 else 0.0), w - x)
			var pieces := [Vector2(x, x + length)]
			if row * 0.5 + 0.25 > hole.position.y and row * 0.5 + 0.25 < hole.end.y:
				pieces = [Vector2(x, minf(x + length, hole.position.x)), Vector2(maxf(x, hole.end.x), x + length)]
			for piece: Vector2 in pieces:
				if piece.y - piece.x > 0.03:
					kit.box(Vector3((piece.x + piece.y) / 2.0, -0.05, row * 0.5 + 0.25), Vector3(piece.y - piece.x - 0.015, 0.1, 0.485), wood.darkened(0.035 * ((row * 5 + i * 3) % 4)))
			x += length
			i += 1
	kit.box(Vector3(w / 2.0, TALL / 2.0, -0.1), Vector3(w + 0.4, TALL, 0.2), paper)
	for side: float in [-0.1, w + 0.1]:
		kit.box(Vector3(side, TALL / 2.0, h / 2.0), Vector3(0.2, TALL, h), paper.darkened(0.04))
	# Boards on the lower part of the back wall, with a rail.
	for i in _size.x * 2:
		kit.box(Vector3(i * 0.5 + 0.25, 0.45, 0.02), Vector3(0.47, 0.8, 0.05), trim.darkened(0.03 * (i % 2)))
	kit.box(Vector3(w / 2.0, 0.88, 0.04), Vector3(w, 0.08, 0.09), trim)
	kit.box(Vector3(w / 2.0, 0.07, 0.05), Vector3(w, 0.14, 0.07), trim.darkened(0.06))
	for side: float in [0.03, w - 0.03]:
		kit.box(Vector3(side, 0.07, h / 2.0), Vector3(0.07, 0.14, h), trim.darkened(0.06))
		kit.box(Vector3(side, 0.88, h / 2.0), Vector3(0.06, 0.08, h), trim)
	# Beams on top of the walls.
	kit.box(Vector3(w / 2.0, TALL + 0.05, -0.1), Vector3(w + 0.6, 0.12, 0.34), Landscape.DARK_WOOD)
	for side: float in [-0.1, w + 0.1]:
		kit.box(Vector3(side, TALL + 0.05, h / 2.0), Vector3(0.34, 0.12, h + 0.3), Landscape.DARK_WOOD)
	# The front is a low wall with a gap for the door.
	var gap := Vector2(_door.position.x, _door.end.x)
	for part: Array in [[0.0, gap.x], [gap.y, w]] if storey == 1 else [[0.0, w]]:
		var length: float = part[1] - part[0]
		kit.box(Vector3((part[0] + part[1]) / 2.0, 0.14, h + 0.1), Vector3(length + 0.2, 0.36, 0.2), paper.darkened(0.06))
		kit.box(Vector3((part[0] + part[1]) / 2.0, 0.35, h + 0.1), Vector3(length + 0.3, 0.08, 0.3), Landscape.DARK_WOOD)
	if storey == 1:
		for x: float in [gap.x, gap.y]:
			kit.box(Vector3(x, 0.38, h + 0.1), Vector3(0.24, 0.8, 0.3), Landscape.WOOD)
			kit.ball(Vector3(x, 0.86, h + 0.1), Vector3.ONE * 0.22, Color("#e8b83c"), 14)
		kit.box(Vector3((gap.x + gap.y) / 2.0, -0.04, h + 0.5), Vector3(gap.y - gap.x + 0.3, 0.12, 1.0), Landscape.STONE)
		kit.box(Vector3((gap.x + gap.y) / 2.0, 0.015, h - 0.42), Vector3(1.5, 0.03, 0.62), Color("#a5713f", MeshKit.CLOTH))
		kit.box(Vector3((gap.x + gap.y) / 2.0, 0.022, h - 0.42), Vector3(1.3, 0.03, 0.44), Color("#c9975c", MeshKit.CLOTH))
	for from_side: float in [[2.4], [2.6], [1.7, 4.4], [1.9, 5.0]][_tier - 1]:
		for x: float in [from_side, w - from_side]:
			_window(kit, Vector3(x, 1.72, 0.03))
	if _tier > 1:
		_finery(kit, w, h, trim)
	var middle := w / 2.0
	if storey == 2:
		_window(kit, Vector3(middle, 1.72, 0.03))
		return kit.node()
	# A picture of the farm, and one of the family llama.
	kit.box(Vector3(middle - 0.45, 1.75, 0.03), Vector3(0.94, 0.72, 0.06), Color("#e8b83c"))
	kit.box(Vector3(middle - 0.45, 1.82, 0.065), Vector3(0.8, 0.44, 0.02), Color("#a9dcf0"))
	kit.box(Vector3(middle - 0.45, 1.53, 0.067), Vector3(0.8, 0.16, 0.022), Color("#6fb84a"))
	kit.box(Vector3(middle - 0.6, 1.68, 0.08), Vector3(0.22, 0.18, 0.02), Color("#fff3da"))
	kit.prism(Vector3(middle - 0.6, 1.83, 0.08), Vector3(0.32, 0.14, 0.02), Color("#c4402c"))
	kit.ball(Vector3(middle - 0.2, 1.74, 0.08), Vector3(0.22, 0.26, 0.02), Color("#3f8a35"), 14)
	kit.box(Vector3(middle + 0.45, 1.75, 0.03), Vector3(0.6, 0.72, 0.06), Landscape.DARK_WOOD)
	kit.box(Vector3(middle + 0.45, 1.75, 0.065), Vector3(0.48, 0.6, 0.02), Color("#f4c98a"))
	kit.ball(Vector3(middle + 0.45, 1.56, 0.08), Vector3(0.3, 0.26, 0.025), Color("#fffaf0"), 16)
	kit.ball(Vector3(middle + 0.45, 1.75, 0.082), Vector3(0.14, 0.34, 0.025), Color("#fffaf0"), 14)
	kit.ball(Vector3(middle + 0.45, 1.9, 0.086), Vector3(0.2, 0.17, 0.025), Color("#fffaf0"), 14)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(middle + 0.45 + side * 0.07, 2.0, 0.085), Vector3(0.05, 0.12, 0.02), Color("#f0e2cc"), 8)
		kit.ball(Vector3(middle + 0.45 + side * 0.045, 1.92, 0.1), Vector3.ONE * 0.026, Color("#222222"), 6)
	return kit.node()


## Bigger houses have lamps on the walls. The largest two also have pillars, and the grand one has gold on them.
func _finery(kit: MeshKit, w: float, h: float, trim: Color) -> void:
	var gold := Color("#e8b83c")
	for x: float in [[4.3], [3.05, 5.75], [3.45, 6.5]][_tier - 2]:
		for at: Vector3 in [Vector3(x, 1.75, 0.0), Vector3(w - x, 1.75, 0.0)]:
			kit.ball(at + Vector3(0, -0.12, 0.03), Vector3(0.18, 0.26, 0.08), gold, 12)
			kit.capsule(at + Vector3(0, -0.1, 0.12), 0.025, 0.2, gold, Vector3(PI / 2.0, 0, 0), 8)
			kit.tube(at + Vector3(0, -0.03, 0.2), 0.05, 0.04, 0.1, trim, Vector3.ZERO, 12)
			kit.tube(at + Vector3(0, 0.12, 0.2), 0.15, 0.09, 0.22, MeshKit.glowing(Color("#ffe3a0")), Vector3.ZERO, 16)
	if _tier < 3:
		return
	# A deep molding under the beams.
	for i in 2:
		kit.box(Vector3(w / 2.0, TALL - 0.06 - i * 0.09, 0.05 - i * 0.02), Vector3(w, 0.09, 0.14 - i * 0.05), trim.darkened(0.05 * i))
		for side: float in [0.05, w - 0.05]:
			kit.box(Vector3(side, TALL - 0.06 - i * 0.09, h / 2.0), Vector3(0.14 - i * 0.05, 0.09, h), trim.darkened(0.05 * i))
	for x: float in [0.18, w / 2.0 - 1.15, w / 2.0 + 1.15, w - 0.18]:
		kit.tube(Vector3(x, TALL / 2.0, 0.02), 0.13, 0.11, TALL - 0.2, Color("#fbf3e2"), Vector3.ZERO, 16)
		kit.box(Vector3(x, 0.1, 0.05), Vector3(0.34, 0.2, 0.26), trim.darkened(0.05))
		kit.box(Vector3(x, TALL - 0.18, 0.05), Vector3(0.32, 0.14, 0.26), trim)
		if _tier == 4:
			for y: float in [0.24, TALL - 0.3]:
				kit.ring(Vector3(x, y, 0.02), 0.125, 0.025, gold, Vector3.ZERO, 18)
	if _tier == 4:
		kit.box(Vector3(w / 2.0, 0.93, 0.07), Vector3(w, 0.025, 0.05), gold)
		kit.box(Vector3(w / 2.0, TALL - 0.21, 0.05), Vector3(w, 0.03, 0.08), gold)


func _window(kit: MeshKit, at: Vector3) -> void:
	var white := Color("#fffaf0", MeshKit.WOODEN)
	kit.box(at, Vector3(1.5, 1.14, 0.08), white)
	kit.box(at + Vector3(0, 0.02, 0.03), Vector3(1.32, 0.96, 0.05), Color("#9fdcf4"))
	kit.box(at + Vector3(0, -0.34, 0.036), Vector3(1.32, 0.24, 0.05), Color("#7cc456"))
	for hill: float in [-0.4, 0.3]:
		kit.ball(at + Vector3(hill, -0.24, 0.05), Vector3(0.62, 0.3, 0.03), Color("#8fd164"), 16)
	kit.box(at + Vector3(0, 0, 0.07), Vector3(0.06, 1.0, 0.05), white)
	kit.box(at + Vector3(0, 0.02, 0.07), Vector3(1.34, 0.06, 0.05), white)
	kit.box(at + Vector3(0, -0.6, 0.11), Vector3(1.7, 0.08, 0.24), white)
	kit.capsule(at + Vector3(0, 0.68, 0.14), 0.03, 1.9, Color("#e8b83c"), Vector3(0, 0, PI / 2.0), 10)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			kit.capsule(at + Vector3(side * (0.58 + i * 0.09), 0.08, 0.13), 0.06, 1.2, Color("#d9574a", MeshKit.CLOTH).darkened(0.08 * (i % 2)), Vector3.ZERO, 10)
		kit.box(at + Vector3(side * 0.72, -0.16, 0.18), Vector3(0.4, 0.06, 0.06), Color("#e8b83c"))
	kit.tube(at + Vector3(0.1, -0.47, 0.13), 0.06, 0.08, 0.14, Color("#cf7448"), Vector3.ZERO, 12)
	kit.crown(at + Vector3(0.1, -0.33, 0.13), Vector3(0.24, 0.18, 0.2), Color("#4f9a3c"), 4, 7, true)
