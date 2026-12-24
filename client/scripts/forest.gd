class_name Forest
extends Place
## The forest west of town. Everyone walks here alone and finds their own things.

var _spots: Array = []  # {x, y, kind} from the catalog
var _ready_at: Array = []  # server time when each has something again
var _full: Array[Node3D] = []
var _bare: Array[Node3D] = []


func build(catalog: Dictionary) -> void:
	title = "Forest"
	exit = Rect2i(35, 13, 1, 3)
	arrival = Vector2i(33, 14)
	_spots = catalog["forest"]["spots"]
	_lay_out(ForestScenery.REGION, ForestScenery.SOLID.values(), ForestScenery.water_tiles())
	for tile in ForestScenery.trees(true):
		_grid.set_point_solid(tile)
	for z in [2.0, 8.0, 14.0, 20.0, 26.0]:
		waters.append(Vector3(ForestScenery.stream_at(z), 0, z))
	var scenery := ForestScenery.new()
	scenery.build()
	add_child(scenery)
	for spot: Dictionary in _spots:
		for full: bool in [true, false]:
			var model := MeshInstance3D.new()
			model.mesh = ForestModels.mesh(spot["kind"] if full else spot["kind"] + "_picked")
			model.material_override = MeshKit.windy(0.12, 0.05) if spot["kind"] in ["wildflower", "berries"] else MeshKit.material()
			model.position = center(Vector2i(int(spot["x"]), int(spot["y"])))
			model.rotation.y = fposmod(int(spot["x"]) * 1.7, 1.6) - 0.8
			model.visible = full
			add_child(model)
			(_full if full else _bare).append(model)


## Deer and rabbits that keep their distance.
func fill(visitor: Node3D) -> void:
	for look: Array in [["deer", Rect2(22, 3.6, 6, 3)], ["deer", Rect2(24, 17, 5, 5)], ["rabbit", Rect2(15, 8, 7, 4)], ["rabbit", Rect2(27, 11, 5, 5)], ["rabbit", Rect2(13, 18, 8, 5)], ["rabbit", Rect2(2, 15, 5, 5)]]:
		var one := Critter.new()
		one.kind = look[0]
		one.player = visitor
		one.quiet = true
		one.shy = true
		one.can_stand = can_stand
		one.info = {"bornAt": 0.0, "grownAt": 1.0}
		one.pen = look[1]
		var spot := one.pen.get_center()
		for i in 20:
			if can_stand(Vector3(spot.x, 0, spot.y)):
				break
			spot = one.pen.position + Vector2(randf(), randf()) * one.pen.size
		one.position = Vector3(spot.x, 0, spot.y)
		add_child(one)
		one.refresh(2.0, "")


func show_spots(ready_at: Array, now_ms: float) -> void:
	_ready_at = ready_at
	for i in _spots.size():
		_full[i].visible = now_ms >= float(ready_at[i])
		_bare[i].visible = not _full[i].visible


func tile_of(spot: int) -> Vector2i:
	return Vector2i(int(_spots[spot]["x"]), int(_spots[spot]["y"]))


func kind_of(spot: int) -> String:
	return _spots[spot]["kind"]


## The spot under a tap, or -1.
func spot_at(from: Vector3, direction: Vector3) -> int:
	var best := -1
	var nearest := 0.62
	for i in _spots.size():
		var middle := center(tile_of(i)) + Vector3(0, 0.25, 0)
		var gap := Geometry3D.get_closest_point_to_segment(middle, from, from + direction * 80.0).distance_to(middle)
		if gap < nearest:
			nearest = gap
			best = i
	return best


## The closest spot with something to gather, or -1.
func nearest_ready(from: Vector3, now_ms: float) -> int:
	var best := -1
	for i in _spots.size():
		if now_ms >= float(_ready_at[i]) and (best < 0 or center(tile_of(i)).distance_to(from) < center(tile_of(best)).distance_to(from)):
			best = i
	return best


func map_patches() -> Array:
	var patches := []
	for z in range(-6, 34):
		patches.append([Rect2(ForestScenery.stream_at(z + 0.5) - 1.3, z, 2.6, 1.0), Color("#48acc6")])
	for way: PackedVector2Array in ForestScenery.PATHS:
		var steps := ceili(way[0].distance_to(way[1]) / 0.8)
		for i in steps + 1:
			patches.append([Rect2(way[0].lerp(way[1], i / float(steps)) - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), Color("#d3ab70")])
	patches.append([Rect2(ForestScenery.SOLID["tent"]), Color("#e58a3c")])
	patches.append([Rect2(ForestScenery.SOLID["old_tree"]), Color("#2f6b34")])
	return patches
