class_name Place
extends Node3D
## Somewhere the player can walk: tiles, paths and the way out.

const NONE := Vector2i(-999, -999)  # no tile

var title := ""
var exit: Rect2i  # stepping here leads to the other place
var arrival: Vector2i  # where players appear
var waters: Array[Vector3] = []  # where water can be heard
var _grid := AStarGrid2D.new()
var _marker: MeshInstance3D


func _lay_out(region: Rect2i, solid: Array, solid_tiles: Array) -> void:
	_grid.region = region
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_grid.fill_solid_region(region, false)  # what stood somewhere else before is not in the way any more
	for rect: Rect2i in solid:
		_grid.fill_solid_region(rect)
	for tile: Vector2i in solid_tiles:
		_grid.set_point_solid(tile)
	if _marker == null:
		_marker = _sheet(Vector2(0.94, 0.94), Color(1, 1, 0.7, 0.5))


## What the minimap draws, bottom first: [area, color] pairs.
func map_patches() -> Array:
	return []


func center(tile: Vector2i) -> Vector3:
	return Vector3(tile.x + 0.5, 0.0, tile.y + 0.5)


func tile_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x), floori(point.z))


func can_stand(point: Vector3) -> bool:
	return is_open(tile_at(point))


func is_open(tile: Vector2i) -> bool:
	return _grid.region.has_point(tile) and not _grid.is_point_solid(tile)


func hits_building(rect: Rect2i, from: Vector3, direction: Vector3, tall := 2.4) -> bool:
	var bounds := AABB(Vector3(rect.position.x, 0, rect.position.y), Vector3(rect.size.x, tall, rect.size.y))
	return bounds.intersects_ray(from, direction) != null


## The tile closest to a point, or NONE when there are none.
func _nearest(from: Vector3, tiles: Array[Vector2i]) -> Vector2i:
	var best := NONE
	var best_distance := INF
	for tile in tiles:
		var distance := from.distance_squared_to(center(tile))
		if distance < best_distance:
			best = tile
			best_distance = distance
	return best


## Where somebody can stand who is suddenly in the way.
func nearest_open(from: Vector3) -> Vector3:
	var here := tile_at(from)
	var tiles: Array[Vector2i] = []
	for x in range(here.x - 9, here.x + 10):
		for y in range(here.y - 9, here.y + 10):
			if is_open(Vector2i(x, y)):
				tiles.append(Vector2i(x, y))
	return from if tiles.is_empty() else center(_nearest(from, tiles))


func path(from: Vector3, to: Vector2i) -> PackedVector3Array:
	var points := PackedVector3Array()
	var ids := _grid.get_id_path(tile_at(from), to)
	for i in ids.size():
		if i > 0 or ids.size() == 1:
			points.append(center(ids[i]))
	return points


func mark(tile: Vector2i) -> void:
	_marker.position = center(tile) + Vector3(0, 0.17, 0)
	_marker.visible = true


func unmark() -> void:
	_marker.visible = false


func _sheet(sheet_size: Vector2, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = sheet_size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	plane.material = material
	node.mesh = plane
	node.visible = false
	add_child(node)
	return node
