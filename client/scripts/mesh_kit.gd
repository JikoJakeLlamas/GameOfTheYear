class_name MeshKit
extends RefCounted
## Merges coloured primitives into one mesh, so each placeholder model costs one draw call.

## What a color is made of, in its alpha. See surface.gdshaderinc.
const LEAFY := 0.75
const STONY := 0.5
# With details for looking up close.
const SMALL_LEAVES := 0.82
const TILED := 0.92
const PLASTERED := 0.2
const BARK := 0.15
const FUR := 0.62  # also cloth and hair
const SCUFFED := 0.44
const PLAID := 0.48
const CLOTH := 0.54
const WOODEN := 0.3  # box() turns the grain along the longest side

static var _material: ShaderMaterial
static var _pool: PlaneMesh
static var _box_sides := PackedInt32Array()  # the triangles of every box with soft edges
static var _box_signs: Array[Vector3] = []
static var _shapes := {}  # what a shape is made of -> its arrays, so each one is worked out once

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


## A box with soft edges: 24 corners like a plain one, but the light rolls around them.
func box(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshKit:
	if _box_signs.is_empty():
		_plan_box()
	if is_equal_approx(color.a, WOODEN):
		color.a = [0.35, 0.3, 0.25][size.max_axis_index()]
	var half := size / 2.0
	var soft := minf(0.045, minf(size.x, minf(size.y, size.z)) * 0.28)
	var inner := half - Vector3.ONE * soft
	var turn := Basis.from_euler(rotation)
	var first := _verts.size()
	var shades := _shades(center, color, absf(turn.x.y) * size.x + absf(turn.y.y) * size.y + absf(turn.z.y) * size.z)
	for sign in _box_signs:
		for axis in 3:
			var at := sign * inner
			at[axis] = sign[axis] * half[axis]
			var out := Vector3.ZERO
			out[axis] = sign[axis]
			at = turn * at
			_verts.append(at + center)
			_normals.append(turn * out)
			_colors.append(shades[0].lerp(shades[1], clampf(0.5 + at.y / shades[2], 0.0, 1.0)))
	for i in _box_sides:
		_indices.append(first + i)
	return self


## Corner number c, seen along axis a, is point c * 3 + a.
static func _plan_box() -> void:
	for i in 8:
		_box_signs.append(Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1))
	var pieces: Array[PackedInt32Array] = []
	for axis in 3:
		var u := 1 << ((axis + 1) % 3)
		var v := 1 << ((axis + 2) % 3)
		for base: int in [0, 1 << axis]:
			pieces.append([base, base + u, base + u + v, base + v].map(func(c: int) -> int: return c * 3 + axis) as Array)
		# The four edges that run along this axis.
		var one := (axis + 1) % 3
		var other := (axis + 2) % 3
		for base: int in [0, u, v, u + v]:
			var end := base + (1 << axis)
			pieces.append([base * 3 + one, end * 3 + one, end * 3 + other, base * 3 + other])
	for i in 8:
		pieces.append([i * 3, i * 3 + 1, i * 3 + 2])
	for piece in pieces:
		for i in range(1, piece.size() - 1):
			var a := piece[0]
			var b := piece[i]
			var d := piece[i + 1]
			var pa := _plan_point(a)
			var out := (_plan_point(b) - pa).cross(_plan_point(d) - pa)
			_box_sides.append_array([a, b, d] if out.dot(pa + _plan_point(b) + _plan_point(d)) < 0.0 else [a, d, b])


static func _plan_point(i: int) -> Vector3:
	var at := _box_signs[i / 3] * 0.8
	at[i % 3] = _box_signs[i / 3][i % 3]
	return at


## [color at the bottom, color at the top, height]. Darker below, as if light came from the sky,
## and each piece a little different, as if painted by hand.
static func _shades(center: Vector3, color: Color, height: float) -> Array:
	var own := fposmod(sin(center.dot(Vector3(12.99, 78.23, 37.72))) * 43758.5, 1.0) * 0.06 - 0.03
	var depth := clampf(height * 1.6, 0.25, 1.0)
	return [color.darkened(clampf(0.2 * depth - own, 0.0, 1.0)), color.lightened(clampf(0.07 * depth + own, 0.0, 1.0)), maxf(height, 0.001)]


## `detail` is the number of sides. Keep it low for things drawn many times.
func ball(center: Vector3, size: Vector3, color: Color, detail := 12, rotation := Vector3.ZERO) -> MeshKit:
	return _put(_shape(["ball", detail], func() -> PrimitiveMesh:
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = detail
		mesh.rings = maxi(2, detail / 2)
		return mesh), center, color, rotation, size)


func tube(center: Vector3, bottom: float, top: float, height: float, color: Color, rotation := Vector3.ZERO, sides := 0) -> MeshKit:
	return _put(_shape(["tube", bottom, top, height, sides], func() -> PrimitiveMesh:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = bottom
		mesh.top_radius = top
		mesh.height = height
		mesh.radial_segments = sides if sides else 8 if maxf(bottom, top) < 0.12 else 12 if maxf(bottom, top) < 0.7 else 20
		mesh.rings = 0
		return mesh), center, color, rotation)


## A rounded limb.
func capsule(center: Vector3, radius: float, height: float, color: Color, rotation := Vector3.ZERO, sides := 8) -> MeshKit:
	return _put(_shape(["capsule", radius, height, sides], func() -> PrimitiveMesh:
		var mesh := CapsuleMesh.new()
		mesh.radius = radius
		mesh.height = maxf(height, radius * 2.0)
		mesh.radial_segments = sides
		mesh.rings = 2
		return mesh), center, color, rotation)


## Lies flat unless turned.
## A round bar between two points, with a rounded end.
func pipe(from: Vector3, to: Vector3, radius: float, color: Color) -> MeshKit:
	tube((from + to) / 2.0, radius, radius, from.distance_to(to), color, Basis(Quaternion(Vector3.UP, (to - from).normalized())).get_euler(), 12 if radius > 0.01 else 5)
	return ball(to, Vector3.ONE * radius * 2.0, color, 10) if radius > 0.01 else self


func ring(center: Vector3, radius: float, thick: float, color: Color, rotation := Vector3.ZERO, sides := 14) -> MeshKit:
	return _put(_shape(["ring", radius, thick, sides], func() -> PrimitiveMesh:
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius - thick
		mesh.outer_radius = radius + thick
		mesh.rings = sides
		mesh.ring_segments = 5
		return mesh), center, color, rotation)


## A folded leaf, seen from both sides: only 5 points. `reach` goes from its stem to its tip.
func leaf(from: Vector3, reach: Vector3, width: float, color: Color) -> MeshKit:
	var across := reach.cross(Vector3.UP)
	across = (Vector3.RIGHT if across.length() < 0.001 else across.normalized()) * width / 2.0
	var up := across.cross(reach).normalized()
	if up.y < 0.0:
		up = -up
	var first := _verts.size()
	var belly := from + reach * 0.45
	for p: Vector3 in [from, belly + across + up * width * 0.16, from + reach, belly - across + up * width * 0.16, belly - up * width * 0.05]:
		_verts.append(p)
	for lean: float in [0.0, 0.5, 0.0, -0.5, 0.0]:
		_normals.append((up + across.normalized() * lean + reach.normalized() * 0.2).normalized())
	_colors.append_array([color.darkened(0.22), color, color.lightened(0.12), color, color.darkened(0.08)])
	for t: Array in [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]:
		_indices.append_array([first + t[0], first + t[1], first + t[2], first + t[0], first + t[2], first + t[1]])
	return self


## Leaves all over a round crown, pointing outward and hanging a little.
func leaves(middle: Vector3, size: Vector3, count: int, length: float, color: Color, lowest := -0.4) -> MeshKit:
	for i in count:
		var y := lerpf(0.97, lowest, (i + 0.5) / count)
		var turn := i * 2.39996
		var out := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
		var shade := 0.16 * y + 0.05 * sin(i * 7.7)
		leaf(middle + out * size * 0.47, (out + Vector3(0, -0.25, 0)).normalized() * length * (0.85 + 0.3 * absf(sin(i * 3.3))), length * 0.62,
				brighter(color, shade * 1.5))
	return self


## A crown of leaves: round clumps, dark and cool below, bright and warm on top.
func crown(middle: Vector3, size: Vector3, leaf: Color, clumps := 6, detail := 8, small := false) -> MeshKit:
	var made_of := SMALL_LEAVES if small else LEAFY
	var more := 3 if small else 1
	var length := size.x * (0.052 if small else 0.075)
	var is_green := leaf.h > 0.15 and leaf.h < 0.45
	var shade := Color(leaf.lerp(Color("#173f36") if is_green else Color("#a8326f"), 0.45), made_of)
	var sun := Color(brighter(leaf, 0.3), made_of)
	sun.h = lerpf(sun.h, 0.2, 0.18) if is_green else sun.h
	ball(middle - Vector3(0, size.y * 0.08, 0), size * Vector3(0.84, 0.8, 0.84), shade, detail)
	for i in clumps:
		var angle := TAU * i / clumps + 0.4
		var at := middle + Vector3(cos(angle) * size.x * 0.27, size.y * (-0.1 + 0.1 * (i % 2)), sin(angle) * size.z * 0.27)
		ball(at, size * Vector3(0.52, 0.56, 0.52), Color(leaf.lerp(shade, 0.25 * (i % 2)), made_of), detail)
		leaves(at, size * Vector3(0.52, 0.56, 0.52), 9 * more, length, leaf, -0.2)
		if small:
			# Light and dark leaves in between.
			leaves(at, size * Vector3(0.53, 0.57, 0.53), 17, length * 1.1, brighter(leaf, 0.28), -0.1)
			leaves(at, size * Vector3(0.52, 0.56, 0.52), 22, length, brighter(leaf, -0.25), -0.5)
	for i in 3:
		var angle := TAU * i / 3.0
		ball(middle + Vector3(cos(angle) * size.x * 0.15, size.y * 0.25, sin(angle) * size.z * 0.15), size * Vector3(0.46, 0.44, 0.46), sun, detail)
	if small:
		leaves(middle + Vector3(0, size.y * 0.24, 0), size * Vector3(0.69, 0.51, 0.69), 47, length, leaf, 0.0)
	return leaves(middle + Vector3(0, size.y * 0.24, 0), size * Vector3(0.68, 0.5, 0.68), 26 * more, length, brighter(leaf, 0.25), 0.0)


## Makes everything added since `first` bigger, as seen from `from`.
func swell(first: int, from: Vector3, by: float) -> void:
	for i in range(first, _verts.size()):
		_verts[i] = from + (_verts[i] - from) * by


func size_now() -> int:
	return _verts.size()


## Lighter without turning gray, or darker below zero.
static func brighter(color: Color, amount: float) -> Color:
	return Color.from_hsv(color.h, color.s, clampf(color.v * (1.0 + amount), 0.0, 1.0), color.a)

func prism(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshKit:
	return _put(_shape(["prism", size], func() -> PrimitiveMesh:
		var mesh := PrismMesh.new()
		mesh.size = size
		return mesh), center, color, rotation)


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


## Gable roof with rounded shingles. `origin` is the middle of the eaves.
func roof(origin: Vector3, width: float, height: float, depth: float, color: Color, gable: Color, yaw := 0.0) -> MeshKit:
	var half := width / 2.0
	var trim := gable.lightened(0.25)
	color.a = TILED
	wall(origin + Vector3(0, 0, depth / 2.0 - 0.25).rotated(Vector3.UP, yaw),
			[Vector2(-half, 0), Vector2(half, 0), Vector2(0, height)], gable, yaw)
	for side: float in [-1.0, 1.0]:
		var top := Vector2(0, height + 0.08)
		var low := Vector2(side * (half + 0.25), -0.25 * height / half + 0.08)
		slab(origin, top, low, depth, color.darkened(0.3), yaw)
		_shingles(origin, top, low, depth, color, yaw)
		for z: float in [-depth / 2.0, depth / 2.0]:
			slab(origin + Vector3(0, 0, z).rotated(Vector3.UP, yaw), top + Vector2(0, 0.02), low + Vector2(0, 0.02), 0.1, trim, yaw, 0.24)
	return box(origin + Vector3(0, height + 0.17, 0), Vector3(0.24, 0.14, depth + 0.1), color.darkened(0.12), Vector3(0, yaw, 0))


## Rows of rounded tiles on a slope, each lying on the one below.
func _shingles(origin: Vector3, top: Vector2, low: Vector2, depth: float, color: Color, yaw: float) -> void:
	var slope := low - top
	var rows := maxi(3, roundi(slope.length() / 0.36))
	var columns := maxi(3, roundi(depth / 0.42))
	var wide := (depth - 0.1) / columns
	var long := slope.length() / rows
	var down := slope.normalized()
	var out := Vector2(-down.y, down.x) if down.x < 0.0 else Vector2(down.y, -down.x)
	if out.y < 0.0:
		out = -out
	var normal := (Vector3(out.x, out.y, 0) + Vector3(down.x, down.y, 0) * 0.25).normalized().rotated(Vector3.UP, yaw)
	for row in rows:
		for column in columns + (row % 2):
			var z := -depth / 2.0 + 0.05 + (column + (0.0 if row % 2 else 0.5)) * wide
			var own := fposmod(sin(row * 12.9 + column * 78.2) * 437.5, 1.0)
			var tint := color.darkened(0.16 * own)
			if is_equal_approx(color.a, TILED):
				# No two old tiles have the same color.
				tint = brighter(color, 0.08 - 0.32 * own)
				tint.h = fposmod(tint.h + 0.02 * (fposmod(own * 7.3, 1.0) - 0.5), 1.0)
			var first := _verts.size()
			for p: Vector2 in [Vector2(-0.49, -0.1), Vector2(0.49, -0.1), Vector2(0.49, 0.8), Vector2(0.25, 1.12), Vector2(-0.25, 1.12), Vector2(-0.49, 0.8)]:
				var at := top + down * long * (row + p.y) + out * (0.08 + 0.07 * p.y)
				_verts.append(origin + Vector3(at.x, at.y, clampf(z + p.x * wide, -depth / 2.0, depth / 2.0)).rotated(Vector3.UP, yaw))
				_normals.append(normal)
				_colors.append(tint.darkened(0.2) if p.y < 0.0 else tint if p.y < 1.0 else tint.lightened(0.1))
			for i in range(1, 5):
				_indices.append_array([first, first + i, first + i + 1] if down.x < 0.0 else [first, first + i + 1, first + i])


## A flat square on the ground, from the middle to `half` on each side.
func tile(center: Vector3, half: Vector2, color: Color) -> MeshKit:
	var first := _verts.size()
	_verts.append_array([center + Vector3(-half.x, 0, -half.y), center + Vector3(half.x, 0, -half.y), center + Vector3(half.x, 0, half.y), center + Vector3(-half.x, 0, half.y)])
	_normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var shade: Color = _shades(center, color, 0.0)[1]
	_colors.append_array([shade, shade, shade, shade])
	_indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	return self


static func _shape(key: Array, make: Callable) -> Array:
	if not _shapes.has(key):
		_shapes[key] = (make.call() as PrimitiveMesh).get_mesh_arrays()
	return _shapes[key]


func _put(arrays: Array, center: Vector3, color: Color, rotation := Vector3.ZERO, size := Vector3.ONE) -> MeshKit:
	var basis := Basis.from_euler(rotation) * Basis.from_scale(size)
	var normal_basis := basis.inverse().transposed()
	var first := _verts.size()
	var points: PackedVector3Array = Transform3D(basis, center) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var low := INF
	var high := -INF
	for at in points:
		low = minf(low, at.y)
		high = maxf(high, at.y)
	var shades := _shades(center, color, high - low)
	for at in points:
		_colors.append(shades[0].lerp(shades[1], (at.y - low) / shades[2]))
	_verts.append_array(points)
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
	mesh.surface_set_material(0, material())
	return mesh


## An animal, or a part of one, made by tools/art/make_animals.gd.
static func sculpted(called: String) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = load("res://art/animals/%s.res" % called)
	model.material_override = material()
	return model


## What everything is drawn with.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = shaded(preload("res://scripts/kit.gdshader"))
	return _material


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


static func shaded(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("surface", preload("res://art/surface.png"))
	material.set_shader_parameter("detail", preload("res://art/detail.png"))
	return material


## Material that moves in the wind.
static func windy(strength: float, stiff_height: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/sway.gdshader")
	material.set_shader_parameter("surface", preload("res://art/surface.png"))
	material.set_shader_parameter("detail", preload("res://art/detail.png"))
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
