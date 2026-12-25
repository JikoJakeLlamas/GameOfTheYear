class_name Foliage
extends RefCounted
## Plants made of painted bunches of leaves (client/art/paint_foliage.png), around a few solid shapes.

enum {BROAD, BLOSSOM, NEEDLES, SMALL, GRASS, STEMS}
const PAINTED: Array[Rect2] = [Rect2(0.01, 0.005, 0.48, 0.32), Rect2(0.505, 0.003, 0.49, 0.327), Rect2(0.0, 0.37, 0.49, 0.28), Rect2(0.505, 0.338, 0.49, 0.325), Rect2(0.005, 0.67, 0.49, 0.325), Rect2(0.505, 0.67, 0.49, 0.325)]

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _corners := PackedVector2Array()
var _indices := PackedInt32Array()
var _dice := RandomNumberGenerator.new()


func _init(luck := 1) -> void:
	_dice.seed = luck


## One bunch. `out` is where that part of the plant faces.
func bunch(at: Vector3, out: Vector3, size: float, kind: int, color: Color, roll := 0.0) -> Foliage:
	var first := _verts.size()
	var part := PAINTED[kind]
	for corner: Vector2 in [Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
		_verts.append(at)
		_normals.append(out.normalized())
		_colors.append(color)
		_uvs.append(part.position + part.size * Vector2(corner.x + 0.5, 0.5 - corner.y))
		_corners.append(corner.rotated(roll) * size)
	_indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	return self


## Bunches all over a round shape: dark below, sunny on top.
func crown(middle: Vector3, size: Vector3, count: int, card: float, kind: int, color: Color, lowest := -0.55, rough := 0.12) -> Foliage:
	for i in count:
		var y := lerpf(0.96, lowest, (i + 0.5) / count)
		var turn := i * 2.39996 + _dice.randf_range(-0.25, 0.25)
		var out := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
		var light := lerpf(0.62, 1.12, smoothstep(-0.5, 0.9, y)) * _dice.randf_range(0.88, 1.1)
		var tint := Color(color.r * light, color.g * light, color.b * light)
		tint.h = fposmod(tint.h + _dice.randf_range(-0.012, 0.012) - 0.018 * maxf(y, 0.0) * float(kind != BLOSSOM), 1.0)
		bunch(middle + out * size * 0.5 * _dice.randf_range(0.86 - rough, 0.88 + rough), out + Vector3(0, 0.35, 0), card * _dice.randf_range(0.82, 1.18), kind, tint, _dice.randf_range(-0.6, 0.6))
	return self


## `solid` holds the trunk and whatever else is not leaves.
func build(solid: MeshKit, strength: float, stiff_height: float) -> ArrayMesh:
	if solid._verts.is_empty():
		return onto(ArrayMesh.new(), strength, stiff_height)
	var mesh := solid.build()
	mesh.surface_set_material(0, MeshKit.windy(strength, stiff_height))
	return onto(mesh, strength, stiff_height)


## Adds the leaves to a mesh.
func onto(mesh: ArrayMesh, strength: float, stiff_height: float) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _corners
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/foliage.gdshader")
	material.set_shader_parameter("paint", preload("res://art/paint_foliage.png"))
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("stiff_height", stiff_height)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	mesh.custom_aabb = mesh.get_aabb().grow(0.5)  # the cards reach further than their middles
	mesh.set_meta("own_wind", true)
	return mesh
