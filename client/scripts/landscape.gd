class_name Landscape
extends Node3D
## Building blocks shared by the farm and the town. Decoration only.

const WOOD := Color("#9a6637")
const DARK_WOOD := Color("#6d4526")
const ROOF := Color("#c4402c")
const SLATE := Color("#66707e")
const WALL := Color("#f6e7c6")
const STONE := Color("#b3aca0")

var _random := RandomNumberGenerator.new()
var _lamps: Array[Vector3] = []


static func _middle(rect: Rect2i) -> Vector3:
	return Vector3(rect.position.x + rect.size.x / 2.0, 0, rect.position.y + rect.size.y / 2.0)


## Grass with sandy paths. More shapes may be added to the result.
func _ground(area: Rect2, step: float, paths: Array[PackedVector2Array]) -> MeshKit:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	var columns := int(area.size.x / step) + 1
	var rows := int(area.size.y / step) + 1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for row in rows:
		for column in columns:
			var at := area.position + Vector2(column, row) * step
			var wobble := noise.get_noise_2d(at.x * 5.0, at.y * 5.0)
			var grass := Color("#5f9c34").lerp(Color("#86bb45"), clampf(0.5 + noise.get_noise_2dv(at) * 1.1 + wobble * 0.35, 0, 1))
			var nearest := 99.0
			for path in paths:
				nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[0], path[1])))
			var sand := Color("#d3ab70").lerp(Color("#bd935b"), 0.5 + wobble)
			verts.append(Vector3(at.x, 0, at.y))
			normals.append(Vector3.UP)
			colors.append(sand.lerp(grass, smoothstep(0.75, 1.15, nearest + wobble * 0.35)))
			if row > 0 and column > 0:
				var i := row * columns + column
				indices.append_array([i - columns - 1, i - columns, i, i - columns - 1, i, i - 1])
	var kit := MeshKit.new()
	kit.append_raw(verts, normals, colors, indices)
	return kit


static func _window(kit: MeshKit, at: Vector3, size := Vector2(0.7, 0.75)) -> void:
	kit.box(at, Vector3(size.x + 0.16, size.y + 0.16, 0.08), DARK_WOOD)
	kit.box(at + Vector3(0, 0, 0.03), Vector3(size.x, size.y, 0.08), MeshKit.glowing(Color("#ffd98a")))
	kit.box(at + Vector3(0, 0, 0.05), Vector3(0.06, size.y, 0.08), DARK_WOOD)
	kit.box(at + Vector3(0, 0, 0.05), Vector3(size.x, 0.06, 0.08), DARK_WOOD)


## Board that faces the fixed camera.
func _sign(kit: MeshKit, at: Vector3, text: String) -> void:
	var tilt := Vector3(-CameraRig.PITCH, 0, 0)
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.0085 + 0.5
	var toward := Basis.from_euler(tilt).z
	kit.box(at, Vector3(width + 0.12, 0.84, 0.08), Color("#d9b36c"), tilt)
	kit.box(at + toward * 0.03, Vector3(width, 0.72, 0.08), Color("#33241a"), tilt)
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = 0.0085
	label.modulate = Color("#fff4dc")
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.position = at + toward * 0.09
	label.rotation = tilt
	add_child(label)


## Gateway with a sign, over the way to another place.
func _arch(kit: MeshKit, arch: Vector3, text: String) -> void:
	for side: float in [-1.6, 1.6]:
		kit.box(arch + Vector3(side, 0.45, 0), Vector3(0.7, 0.9, 0.7), STONE)
		kit.box(arch + Vector3(side, 1.5, 0), Vector3(0.3, 3.0, 0.3), DARK_WOOD)
		kit.box(arch + Vector3(side * 0.72, 2.1, 0.1), Vector3(0.22, 0.32, 0.22), MeshKit.glowing(Color("#ffd98a")))
	var last := Vector2(-2.1, 2.75)
	for i in range(1, 9):
		var x := lerpf(-2.1, 2.1, i / 8.0)
		var next := Vector2(x, 2.75 + 0.75 * (1.0 - pow(x / 2.1, 2)))
		kit.slab(arch, last, next, 0.45, WOOD, 0.0, 0.3)
		last = next
	_sign(kit, arch + Vector3(0, 3.0, 0.35), text)


func _lamp(kit: MeshKit, at: Vector3) -> void:
	kit.tube(at + Vector3(0, 1.0, 0), 0.07, 0.05, 2.0, Color("#3c3a3d"))
	kit.box(at + Vector3(0, 2.1, 0), Vector3(0.26, 0.34, 0.26), MeshKit.glowing(Color("#ffe09a")))
	_lamps.append(at)
	kit.prism(at + Vector3(0, 2.36, 0), Vector3(0.4, 0.2, 0.4), Color("#3c3a3d"))


## Call once every lamp stands.
func _light_pools() -> void:
	var pools := MultiMeshInstance3D.new()
	pools.multimesh = MultiMesh.new()
	pools.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pools.multimesh.mesh = MeshKit.light_pool()
	pools.multimesh.instance_count = _lamps.size()
	for i in _lamps.size():
		pools.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _lamps[i] + Vector3(0, 0.06, 0)))
	pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pools)


func _rail(kit: MeshKit, from: Vector2, to: Vector2, height: float) -> void:
	var length := from.distance_to(to)
	var direction := (to - from) / length
	var posts := maxi(1, roundi(length / 1.6))
	for i in posts + 1:
		var at := from + direction * length * i / posts
		kit.box(Vector3(at.x, height / 2.0, at.y), Vector3(0.15, height + 0.1, 0.15), WOOD)
	var middle := (from + to) / 2.0
	for y: float in [height * 0.45, height * 0.85]:
		kit.box(Vector3(middle.x, y, middle.y), Vector3(maxf(absf(direction.x) * length, 0.07), 0.1, maxf(absf(direction.y) * length, 0.07)), WOOD.lightened(0.1))


func _tree(leaf: Color) -> ArrayMesh:
	var kit := MeshKit.new()
	kit.tube(Vector3(0, 0.6, 0), 0.24, 0.15, 1.3, DARK_WOOD.lightened(0.05))
	kit.ball(Vector3(0, 1.75, 0), Vector3(1.7, 1.4, 1.7), leaf.darkened(0.22), 9)
	for i in 6:
		var angle := TAU * i / 6.0
		kit.ball(Vector3(cos(angle) * 0.68, 1.65 + 0.2 * (i % 2), sin(angle) * 0.68), Vector3(1.05, 0.9, 1.05), leaf.darkened(0.12 * ((i + 1) % 2)), 8)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.4
		kit.ball(Vector3(cos(angle) * 0.36, 2.3, sin(angle) * 0.36), Vector3(0.9, 0.75, 0.9), leaf.lightened(0.06 * i), 8)
	return kit.build()


func _pine() -> ArrayMesh:
	var pine := MeshKit.new()
	pine.tube(Vector3(0, 0.4, 0), 0.18, 0.14, 0.8, DARK_WOOD)
	for i in 4:
		pine.tube(Vector3(0, 1.0 + i * 0.62, 0), 1.0 - i * 0.22, 0.12, 0.95, Color("#2f7143").lightened(0.05 * i))
	return pine.build()


func _bush() -> ArrayMesh:
	var bush := MeshKit.new()
	for i in 4:
		bush.ball(Vector3(-0.35 + i * 0.24, 0.26, 0.12 * (i % 2)), Vector3(0.6, 0.62, 0.6), Color("#558f33").lightened(0.06 * (i % 3)), 7)
	return bush.build()


func _flower_patch() -> ArrayMesh:
	var patch := MeshKit.new()
	for i in 7:
		var angle := TAU * i / 7.0
		var at := Vector3(cos(angle) * 0.3, 0.16, sin(angle) * 0.24)
		patch.ball(at, Vector3(0.28, 0.26, 0.28), Color("#4d8f35"), 5)
		patch.ball(at + Vector3(0, 0.15, 0.03), Vector3.ONE * 0.16, [Color("#f48fb1"), Color("#fff3f7"), Color("#b98ae0"), Color("#ffc84a")][i % 4], 5)
	return patch.build()


func _scatter(mesh: ArrayMesh, spots: Array[Vector3], smallest: float, biggest: float, wind: ShaderMaterial) -> void:
	var instance := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for i in spots.size():
		var basis := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(smallest, biggest))
		multi.set_instance_transform(i, Transform3D(basis, spots[i]))
	instance.multimesh = multi
	instance.material_override = wind
	add_child(instance)
