class_name MeshKit
extends RefCounted
## Merges coloured primitives into one mesh, so each placeholder model costs one draw call.

static var _material: ShaderMaterial
static var _pool: PlaneMesh

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func box(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshKit:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh, center, color, rotation)


## `detail` is the number of sides. Keep it low for things drawn many times.
func ball(center: Vector3, size: Vector3, color: Color, detail := 12) -> MeshKit:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = detail
	mesh.rings = maxi(2, detail / 2)
	return add(mesh, center, color, Vector3.ZERO, size)


func tube(center: Vector3, bottom: float, top: float, height: float, color: Color) -> MeshKit:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 0
	return add(mesh, center, color)


func prism(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshKit:
	var mesh := PrismMesh.new()
	mesh.size = size
	return add(mesh, center, color, rotation)


## A board seen edge-on from the front, running from a to b, `depth` long.
func slab(origin: Vector3, a: Vector2, b: Vector2, depth: float, color: Color, yaw := 0.0, thick := 0.14) -> MeshKit:
	var middle := (a + b) / 2.0
	return box(origin + Vector3(middle.x, middle.y, 0).rotated(Vector3.UP, yaw), Vector3(a.distance_to(b), thick, depth),
			color, Vector3(0, yaw, (b - a).angle()))


## Flat convex wall facing the front. Points run counter-clockwise.
func wall(origin: Vector3, points: PackedVector2Array, color: Color, yaw := 0.0) -> MeshKit:
	var first := _verts.size()
	for p in points:
		_verts.append(origin + Vector3(p.x, p.y, 0).rotated(Vector3.UP, yaw))
		_normals.append(Vector3.BACK.rotated(Vector3.UP, yaw))
		_colors.append(color)
	for i in range(1, points.size() - 1):
		_indices.append_array([first, first + i + 1, first + i])
	return self


## Gable roof with shingle rows. `origin` is the middle of the eaves.
func roof(origin: Vector3, width: float, height: float, depth: float, color: Color, gable: Color, yaw := 0.0) -> MeshKit:
	var half := width / 2.0
	wall(origin + Vector3(0, 0, depth / 2.0 - 0.25).rotated(Vector3.UP, yaw),
			[Vector2(-half, 0), Vector2(half, 0), Vector2(0, height)], gable, yaw)
	for side: float in [-1.0, 1.0]:
		var top := Vector2(0, height + 0.08)
		var low := Vector2(side * (half + 0.25), -0.25 * height / half + 0.08)
		slab(origin, top, low, depth, color, yaw)
		for row in 5:
			var from := top.lerp(low, row / 5.0 + 0.13) + Vector2(side * 0.03, 0.05)
			var to := top.lerp(low, (row + 1) / 5.0) + Vector2(side * 0.05, 0.07)
			slab(origin, from, to, depth + 0.02, color.darkened(0.08 + 0.05 * (row % 2)), yaw, 0.08)
	return self


func add(mesh: PrimitiveMesh, center: Vector3, color: Color, rotation := Vector3.ZERO, size := Vector3.ONE) -> MeshKit:
	var arrays := mesh.get_mesh_arrays()
	var basis := Basis.from_euler(rotation) * Basis.from_scale(size)
	var normal_basis := basis.inverse().transposed()
	var first := _verts.size()
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_verts.append(basis * v + center)
		_colors.append(color)
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((normal_basis * normal).normalized())
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + i)
	return self


func build() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://scripts/kit.gdshader")
	mesh.surface_set_material(0, _material)
	return mesh


## A part that turns around `pivot`. Shapes are still placed in the whole model's coordinates.
func part(pivot: Vector3) -> MeshInstance3D:
	for i in _verts.size():
		_verts[i] -= pivot
	var instance := node()
	instance.position = pivot
	return instance


## A color that shines at night, for lamps and windows.
static func glowing(color: Color) -> Color:
	return Color(color, 0.0)


## Lamplight on the ground, seen only at night.
static func light_pool() -> PlaneMesh:
	if _pool == null:
		_pool = PlaneMesh.new()
		_pool.size = Vector2(5.5, 5.5)
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/light_pool.gdshader")
		_pool.material = material
	return _pool


## Material that moves in the wind.
static func windy(strength: float, stiff_height: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/sway.gdshader")
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("stiff_height", stiff_height)
	return material


func node() -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = build()
	return instance


## For ready-made geometry. Must be the first thing added.
func append_raw(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	assert(_verts.is_empty())
	_verts = verts
	_normals = normals
	_colors = colors
	_indices = indices
