class_name Ways
extends Node3D
## The paths a player made, tile by tile. They lie on the ground of the farm and are painted like it, so their edges melt into the grass.

const HEIGHT := 0.015
const PIECE := 14  # tiles that are drawn together
const SOFT := 0.42  # how far a path fades into the grass
const LOOKS := {"dirt": Color(0, 0, 0, 1), "stones": Color(0, 0, 1, 1), "bricks": Color(0, 0, 0, 0)}

var _tiles := {}  # tile -> kind


func show_paths(tiles: Dictionary, on: Landscape) -> void:
	for piece in get_children():
		piece.free()
	_tiles = tiles
	# Squares of half a tile: those of the paths, and one more around them for the edge.
	var pieces := {}
	for tile: Vector2i in tiles:
		for x in range(-1, 3):
			for y in range(-1, 3):
				var square := tile * 2 + Vector2i(x, y)
				var piece := Vector2i((Vector2(square) / (PIECE * 2)).floor())
				if not pieces.has(piece):
					pieces[piece] = {}
				pieces[piece][square] = true
	var colors := {}  # of the corners, which up to four squares share
	for piece: Vector2i in pieces:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var shades := PackedColorArray()
		for square: Vector2i in pieces[piece]:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var point := square + corner
				if not colors.has(point):
					colors[point] = _color(Vector2(point) / 2.0, on)
				verts.append(Vector3(point.x / 2.0, HEIGHT, point.y / 2.0))
				normals.append(Vector3.UP)
				shades.append(colors[point])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = shades
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = on.ground_look
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)


## What the ground shader needs at this point: the grass around it, how close the path is, and what that is made of.
func _color(at: Vector2, on: Landscape) -> Color:
	var nearest := 9.0
	var kind := "dirt"
	var here := Vector2i(at.floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			var tile := here + Vector2i(x, y)
			if _tiles.has(tile):
				var away := at.distance_to(at.clamp(Vector2(tile), Vector2(tile + Vector2i.ONE)))
				if away < nearest:
					nearest = away
					kind = _tiles[tile]
	var look: Color = LOOKS.get(kind, LOOKS["dirt"])
	return Color(on.patch_at(at), clampf(nearest / SOFT, 0.0, 1.0), look.b, look.a)
