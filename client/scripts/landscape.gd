class_name Landscape
extends Node3D
## Building blocks shared by the farm and the town. Decoration only.

const WOOD := Color("#9a6637", MeshKit.WOODEN)
const DARK_WOOD := Color("#6d4526", MeshKit.WOODEN)
const ROOF := Color("#c4402c")
const SLATE := Color("#66707e")
const WALL := Color("#f6e7c6", MeshKit.PLASTERED)
const TRIM := Color("#f7efe2", MeshKit.WOODEN)
const STONE := Color("#c2b9a8", MeshKit.STONY)
const IRON := Color("#3c3a3d")
const GOLD := Color("#e8b83c")
const PETALS: Array[Color] = [Color("#f48fb1"), Color("#fff3f7"), Color("#b98ae0"), Color("#ffc84a")]
const PATCH := 14.0

var _into: Node3D = self  # what is being built belongs to this
var painted := false  # painted ground and leaves. First on the farm only.
var _random := RandomNumberGenerator.new()
var _lamps: Array[Vector3] = []
var _banks: Array[Vector3] = []  # both sides of the river, left and right in turn
var _feet: Array[Rect2] = []  # where things touch the ground
var _wild_in := Rect2i()  # plants in here can be cleared away
var _wild_at := {}  # tile -> what grows there: [MultiMesh, index, Transform3D]
var _cleared := {}  # tiles without plants
var _noise := FastNoiseLite.new()
var _ground_step := {}  # piece of the ground -> how far apart its points are
var ground_look: ShaderMaterial


static func _middle(rect: Rect2i) -> Vector3:
	return Vector3(rect.position.x + rect.size.x / 2.0, 0, rect.position.y + rect.size.y / 2.0)


## Grass with sandy paths. ground.gdshader paints it.
## `paved` ways lie under flat stones.
func _ground(area: Rect2, step: float, paths: Array[PackedVector2Array], paved: Array[PackedVector2Array] = []) -> void:
	_noise.frequency = 0.09
	var look := MeshKit.shaded(preload("res://scripts/ground_painted.gdshader") if painted else preload("res://scripts/ground.gdshader"))
	if painted:
		for paint: String in ["grass", "sand", "stone"]:
			look.set_shader_parameter(paint + "_paint", load("res://art/paint_%s.png" % {"stone": "stones"}.get(paint, paint)))
	ground_look = look
	# In pieces, so that the land out of sight costs nothing. Only those near a path need fine points.
	var from := Vector2i((area.position / PATCH).floor())
	var to := Vector2i((area.end / PATCH).ceil())
	for x in range(from.x, to.x):
		for y in range(from.y, to.y):
			var piece := Rect2(x * PATCH, y * PATCH, PATCH, PATCH)
			var close := func(way: PackedVector2Array) -> bool: return piece.grow(2.5).intersects(Rect2(way[0], Vector2.ZERO).expand(way[1]).grow(0.01))
			_ground_piece(piece, step, paths.filter(close), paved.filter(close), look)
	# Fine pieces beside coarse ones may leave gaps as thin as a hair. This lies under them.
	var under := MeshKit.new()
	var a := Vector2(from) * PATCH
	var b := Vector2(to) * PATCH
	under.append_raw(PackedVector3Array([Vector3(a.x, -0.04, a.y), Vector3(b.x, -0.04, a.y), Vector3(b.x, -0.04, b.y), Vector3(a.x, -0.04, b.y)]), PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]), PackedColorArray([Color(0.5, 1, 0), Color(0.5, 1, 0), Color(0.5, 1, 0), Color(0.5, 1, 0)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
	var bottom := under.node()
	bottom.material_override = look
	bottom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bottom)


func _ground_piece(piece: Rect2, step: float, paths: Array[PackedVector2Array], paved: Array[PackedVector2Array], look: ShaderMaterial) -> void:
	var count := roundi(PATCH / step) if paths or paved else 7
	_ground_step[Vector2i((piece.position / PATCH).round())] = PATCH / count
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for row in count + 1:
		for column in count + 1:
			var at := piece.position + Vector2(column, row) * PATCH / count
			var wobble := _noise.get_noise_2d(at.x * 5.0, at.y * 5.0)
			var nearest := 99.0
			for path in paths:
				nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[0], path[1])))
			var stones := 99.0
			for path in paved:
				stones = minf(stones, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[0], path[1])))
			nearest = minf(nearest, stones)
			verts.append(Vector3(at.x, 0, at.y))
			normals.append(Vector3.UP)
			colors.append(Color(_patch(at), smoothstep(0.65, 1.3, nearest + wobble * 0.35), smoothstep(1.7, 0.9, stones + wobble * 0.4)))
			if row > 0 and column > 0:
				var i := row * (count + 1) + column
				var above := i - count - 1
				indices.append_array([above - 1, above, i, above - 1, i, i - 1])
	var kit := MeshKit.new()
	kit.append_raw(verts, normals, colors, indices)
	var ground := kit.node()
	ground.material_override = look
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


## Which kind of grass grows at a point of the ground: 0 to 1.
func _patch(at: Vector2) -> float:
	return clampf(0.5 + _noise.get_noise_2dv(at) * 1.1 + _noise.get_noise_2d(at.x * 5.0, at.y * 5.0) * 0.35, 0, 1)


## The same between the points, exactly as the ground shows it.
func patch_at(at: Vector2) -> float:
	var step: float = _ground_step.get(Vector2i((at / PATCH).floor()), 2.0)
	var corner := (at / step).floor()
	var inside := at / step - corner
	corner *= step
	var first := _patch(corner)
	var last := _patch(corner + Vector2(step, step))
	if inside.x > inside.y:
		var right := _patch(corner + Vector2(step, 0))
		return first + (right - first) * inside.x + (last - right) * inside.y
	var below := _patch(corner + Vector2(0, step))
	return first + (below - first) * inside.y + (last - below) * inside.x


## Something wild that has to go when the player plows or paves its tile.
func _remember(multi: MultiMesh, index: int, at: Transform3D) -> void:
	var tile := Vector2i(floori(at.origin.x), floori(at.origin.z))
	if _wild_in.has_point(tile):
		if not _wild_at.has(tile):
			_wild_at[tile] = []
		_wild_at[tile].append([multi, index, at])


## No wild plants on these tiles. On all others they grow again.
func clear(tiles: Dictionary) -> void:
	for tile: Vector2i in _cleared:
		if not tiles.has(tile):
			for one: Array in _wild_at.get(tile, []):
				(one[0] as MultiMesh).set_instance_transform(one[1], one[2])
	for tile: Vector2i in tiles:
		if not _cleared.has(tile):
			for one: Array in _wild_at.get(tile, []):
				(one[0] as MultiMesh).set_instance_transform(one[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(tile.x, -1, tile.y)))
	_cleared = tiles.duplicate()


## A round pool. The shader draws ripples, and foam along the edge.
func _pool(at: Vector3, size: Vector2) -> void:
	var verts := PackedVector3Array([at])
	var colors := PackedColorArray([Color.BLACK])
	var indices := PackedInt32Array()
	for ring: Array in [[0.6, Color(0.15, 0, 0)], [1.0, Color.RED]]:
		for i in 24:
			var angle := TAU * i / 24.0
			verts.append(at + Vector3(cos(angle) * size.x, 0, sin(angle) * size.y) * ring[0] / 2.0)
			colors.append(ring[1])
	for i in 24:
		var next := (i + 1) % 24
		indices.append_array([0, 1 + i, 1 + next, 1 + i, 25 + i, 25 + next, 1 + i, 25 + next, 1 + next])
	_water(verts, colors, indices)


func _water(verts: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var kit := MeshKit.new()
	kit.append_raw(verts, normals, colors, indices)
	var water := kit.node()
	water.material_override = MeshKit.shaded(preload("res://scripts/water.gdshader"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_into.add_child(water)


## Butterflies by day, fireflies by night.
func _flutter(spots: Array[Vector3]) -> void:
	var wing := MeshKit.new()
	wing.append_raw([Vector3.ZERO, Vector3(-0.17, 0, -0.12), Vector3(-0.13, 0, 0.13), Vector3(0.17, 0, -0.12), Vector3(0.13, 0, 0.13)],
			[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP],
			[Color("#40302a"), Color.WHITE, Color("#ffe9c8"), Color.WHITE, Color("#ffe9c8")], [0, 1, 2, 0, 4, 3])
	var swarm := MultiMeshInstance3D.new()
	swarm.multimesh = MultiMesh.new()
	swarm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	swarm.multimesh.use_custom_data = true
	swarm.multimesh.use_colors = true  # without instance colors, the wings come out black
	swarm.multimesh.mesh = wing.build()
	swarm.multimesh.instance_count = spots.size()
	for i in spots.size():
		swarm.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
		swarm.multimesh.set_instance_color(i, Color.WHITE)
		swarm.multimesh.set_instance_custom_data(i, Color(_random.randf(), _random.randf(), i % 2, 0))
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/flutter.gdshader")
	swarm.material_override = material
	swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(swarm)


func _smoke(at: Vector3) -> CPUParticles3D:
	var puff := SphereMesh.new()
	puff.radius = 0.2
	puff.height = 0.4
	puff.radial_segments = 8
	puff.rings = 4
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1, 1, 1, 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	puff.material = material
	var smoke := CPUParticles3D.new()
	smoke.mesh = puff
	smoke.amount = 9
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.direction = Vector3(0.35, 1, 0)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.12, 0.05, 0)
	smoke.initial_velocity_min = 0.45
	smoke.initial_velocity_max = 0.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = grow
	smoke.scale_amount_min = 1.2
	smoke.scale_amount_max = 1.9
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0))
	smoke.color_ramp = fade
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = at
	return smoke


## With a color, shutters hang on both sides. `flowers` puts a box of them under the sill.
static func _window(kit: MeshKit, at: Vector3, size := Vector2(0.7, 0.75), shutters := Color.TRANSPARENT, flowers := false) -> void:
	var frame := TRIM if shutters.a > 0.0 else DARK_WOOD
	kit.box(at, Vector3(size.x + 0.18, size.y + 0.18, 0.1), frame)
	kit.box(at + Vector3(0, 0, 0.03), Vector3(size.x, size.y, 0.08), MeshKit.glowing(Color("#ffd98a")))
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(side * size.x * 0.4, 0.02, 0.045), Vector3(size.x * 0.2, size.y * 0.94, 0.07), MeshKit.glowing(Color("#fff6e2")))
		if shutters.a > 0.0:
			var leaf := at + Vector3(side * (size.x * 0.5 + 0.23), 0, 0.02)
			kit.box(leaf, Vector3(0.26, size.y + 0.12, 0.08), shutters)
			for i in 4:
				kit.box(leaf + Vector3(0, (i - 1.5) * size.y * 0.23, 0.05), Vector3(0.18, size.y * 0.13, 0.03), shutters.lightened(0.14))
	kit.box(at + Vector3(0, 0, 0.06), Vector3(0.05, size.y, 0.08), frame)
	kit.box(at + Vector3(0, 0, 0.06), Vector3(size.x, 0.05, 0.08), frame)
	kit.box(at + Vector3(0, -size.y / 2.0 - 0.1, 0.09), Vector3(size.x + 0.3, 0.07, 0.2), frame)
	if flowers:
		_flower_box(kit, at + Vector3(0, -size.y / 2.0 - 0.2, 0.2), size.x + 0.1)


static func _flower_box(kit: MeshKit, at: Vector3, width: float) -> void:
	kit.box(at, Vector3(width, 0.18, 0.22), WOOD)
	var count := maxi(3, roundi(width / 0.17))
	for i in count:
		var spot := at + Vector3(lerpf(-0.42, 0.42, i / (count - 1.0)) * width, 0.13, 0.03 * (i % 2))
		kit.leaf(spot, Vector3(0.1 if i % 2 else -0.1, 0.06, 0.12), 0.1, Color("#4d8f35"))
		kit.leaf(spot, Vector3(0.02, 0.1, -0.08), 0.1, Color("#5fa344"))
		kit.ball(spot + Vector3(0, 0.08, 0.03), Vector3(0.14, 0.12, 0.14), PETALS[i % 4], 6)


## A clay pot with a round shrub and flowers.
static func _planter(kit: MeshKit, at: Vector3, size := 1.0) -> void:
	kit.tube(at + Vector3(0, 0.17, 0) * size, 0.15 * size, 0.23 * size, 0.34 * size, Color("#b8603a"))
	kit.tube(at + Vector3(0, 0.33, 0) * size, 0.26 * size, 0.26 * size, 0.07 * size, Color("#cf7448"))
	kit.ball(at + Vector3(0, 0.52, 0) * size, Vector3(0.46, 0.42, 0.46) * size, Color("#4d8f35", MeshKit.LEAFY), 8)
	kit.leaves(at + Vector3(0, 0.52, 0) * size, Vector3(0.46, 0.42, 0.46) * size, 14, 0.16 * size, Color("#66ab45"), -0.2)
	for i in 5:
		var angle := i * 1.35 - 0.6
		kit.ball(at + Vector3(cos(angle) * 0.2, 0.6 + 0.06 * (i % 2), sin(angle) * 0.2) * size, Vector3.ONE * 0.1 * size, PETALS[i % 4], 6)


static func _barrel(kit: MeshKit, at: Vector3, color := WOOD) -> void:
	kit.tube(at + Vector3(0, 0.16, 0), 0.21, 0.26, 0.32, color)
	kit.tube(at + Vector3(0, 0.46, 0), 0.26, 0.21, 0.3, color.lightened(0.05))
	kit.tube(at + Vector3(0, 0.615, 0), 0.18, 0.18, 0.02, color.darkened(0.35))
	for y: float in [0.12, 0.32, 0.52]:
		kit.ring(at + Vector3(0, y, 0), 0.245 if y == 0.32 else 0.225, 0.02, IRON, Vector3.ZERO, 12)


static func _lantern(kit: MeshKit, at: Vector3) -> void:
	kit.box(at, Vector3(0.15, 0.2, 0.15), MeshKit.glowing(Color("#ffe09a")))
	kit.prism(at + Vector3(0, 0.15, 0), Vector3(0.24, 0.1, 0.24), IRON)
	kit.box(at - Vector3(0, 0.12, 0), Vector3(0.2, 0.04, 0.2), IRON)
	for x: float in [-0.08, 0.08]:
		kit.box(at + Vector3(x, 0, 0.08), Vector3(0.02, 0.2, 0.02), IRON)


## Board that faces the fixed camera.
func _sign(kit: MeshKit, at: Vector3, text: String) -> void:
	var tilt := Vector3(-CameraRig.PITCH, 0, 0)
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.0085 + 0.5
	var face := Basis.from_euler(tilt)
	var toward := face.z
	kit.box(at, Vector3(width + 0.16, 0.88, 0.1), Color("#d9b36c"), tilt)
	kit.box(at + toward * 0.04, Vector3(width, 0.72, 0.08), Color("#33241a"), tilt)
	for side: float in [-1.0, 1.0]:
		for up: float in [-1.0, 1.0]:
			kit.ball(at + toward * 0.06 + face * Vector3(side * (width / 2.0 + 0.02), up * 0.38, 0), Vector3.ONE * 0.09, Color("#fff0b8"), 6)
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = 0.0085
	label.modulate = Color("#fff4dc")
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.position = at + toward * 0.1
	label.rotation = tilt
	_into.add_child(label)


## Gateway with a sign, over the way to another place.
func _arch(kit: MeshKit, arch: Vector3, text: String) -> void:
	for side: float in [-1.6, 1.6]:
		for y in 3:
			kit.box(arch + Vector3(side, 0.16 + y * 0.3, 0), Vector3(0.76 - 0.04 * y, 0.29, 0.76 - 0.04 * y), STONE.darkened(0.07 * (y % 2)))
		kit.box(arch + Vector3(side, 0.98, 0), Vector3(0.82, 0.1, 0.82), STONE.lightened(0.15))
		kit.box(arch + Vector3(side, 1.8, 0), Vector3(0.3, 2.4, 0.3), DARK_WOOD)
		_lantern(kit, arch + Vector3(side * 0.74, 2.1, 0.12))
		_planter(kit, arch + Vector3(side * 1.45, 0, 0.1), 1.2)
		# A vine with flowers climbs each post.
		for i in 9:
			var turn := i * 1.5
			var at := arch + Vector3(side + cos(turn) * 0.2, 1.05 + i * 0.2, 0.17 + sin(turn) * 0.06)
			kit.leaf(at, Vector3(cos(turn) * 0.2, -0.05, 0.14), 0.15, Color("#5fa344"))
			if i % 2:
				kit.ball(at + Vector3(0, 0.05, 0.08), Vector3.ONE * 0.11, PETALS[0], 6)
	var last := Vector2(-2.1, 2.75)
	for i in range(1, 9):
		var x := lerpf(-2.1, 2.1, i / 8.0)
		var next := Vector2(x, 2.75 + 0.75 * (1.0 - pow(x / 2.1, 2)))
		kit.slab(arch, last, next, 0.45, WOOD, 0.0, 0.3)
		last = next
	_sign(kit, arch + Vector3(0, 3.0, 0.35), text)


func _lamp(kit: MeshKit, at: Vector3) -> void:
	if not painted:
		lamp_post(kit, at)
	_lamps.append(at)


static func lamp_post(kit: MeshKit, at: Vector3) -> void:
	kit.tube(at + Vector3(0, 0.06, 0), 0.19, 0.16, 0.12, IRON)
	kit.tube(at + Vector3(0, 0.2, 0), 0.13, 0.07, 0.2, IRON)
	kit.tube(at + Vector3(0, 1.05, 0), 0.055, 0.045, 1.75, IRON)
	kit.ball(at + Vector3(0, 1.1, 0), Vector3(0.17, 0.1, 0.17), IRON.lightened(0.1), 8)
	kit.tube(at + Vector3(0, 1.93, 0), 0.06, 0.16, 0.1, IRON)
	kit.tube(at + Vector3(0, 2.13, 0), 0.12, 0.17, 0.32, MeshKit.glowing(Color("#ffe09a")), Vector3.ZERO, 6)
	for i in 6:
		var angle := TAU * i / 6.0
		kit.box(at + Vector3(cos(angle) * 0.15, 2.13, sin(angle) * 0.15), Vector3(0.025, 0.32, 0.025), IRON)
	kit.tube(at + Vector3(0, 2.37, 0), 0.26, 0.05, 0.18, IRON, Vector3.ZERO, 6)
	kit.ball(at + Vector3(0, 2.49, 0), Vector3.ONE * 0.09, Color("#d9b36c"), 6)


## Call once every lamp stands.
func _light_pools() -> void:
	if painted:
		var stands: Array[Transform3D] = []
		for at in _lamps:
			stands.append(Transform3D(Basis.IDENTITY, at))
		add_child(Models.many("farm", "lamp", stands))
	var pools := MultiMeshInstance3D.new()
	pools.multimesh = MultiMesh.new()
	pools.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pools.multimesh.mesh = MeshKit.light_pool()
	pools.multimesh.instance_count = _lamps.size()
	for i in _lamps.size():
		pools.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _lamps[i] + Vector3(0, 0.06, 0)))
	pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pools)


static func _rail(kit: MeshKit, from: Vector2, to: Vector2, height: float) -> void:
	var length := from.distance_to(to)
	var direction := (to - from) / length
	var posts := maxi(1, roundi(length / 1.6))
	for i in posts + 1:
		var at := from + direction * length * i / posts
		kit.box(Vector3(at.x, height / 2.0, at.y), Vector3(0.17, height + 0.1, 0.17), WOOD.darkened(0.06 * (i % 3)))
		kit.prism(Vector3(at.x, height + 0.1, at.y), Vector3(0.21, 0.1, 0.21), WOOD.lightened(0.16))
	var middle := (from + to) / 2.0
	for y: float in [height * 0.45, height * 0.85]:
		kit.box(Vector3(middle.x, y, middle.y), Vector3(maxf(absf(direction.x) * length, 0.07), 0.1, maxf(absf(direction.y) * length, 0.07)), WOOD.lightened(0.1))


## `rich` trees have branches and many small leaves. For the few that stand close to the player.
func _tree(leaf: Color, rich := false) -> ArrayMesh:
	var kit := MeshKit.new()
	if painted:
		return _painted_tree(kit, leaf, rich)
	var bark := DARK_WOOD.lightened(0.08)
	bark.a = MeshKit.BARK
	kit.tube(Vector3(0, 0.6, 0), 0.22, 0.14, 1.3, bark, Vector3.ZERO, 14 if rich else 7)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.5
		kit.tube(Vector3(cos(angle) * 0.2, 0.08, sin(angle) * 0.2), 0.1, 0.03, 0.34, bark.darkened(0.08), Vector3(sin(angle) * 0.9, 0, -cos(angle) * 0.9) * -1.0, 5)
		if rich:
			# Branches that reach into the crown.
			var reach := Vector3(cos(angle + 0.6), 1.5, sin(angle + 0.6)).normalized()
			var lean := Basis(Quaternion(Vector3.UP, reach)).get_euler()
			kit.tube(Vector3(0, 0.95, 0) + reach * 0.3, 0.075, 0.045, 0.7, bark, lean, 7)
	kit.crown(Vector3(0, 1.95, 0), Vector3(2.3, 1.9, 2.3), leaf, 7, 8, rich)
	return kit.build()


## A grown tree of about three meters, to be scaled up. Its crown is lumpy: a few round parts around the middle.
func _painted_tree(kit: MeshKit, leaf: Color, rich: bool) -> ArrayMesh:
	var blooms := leaf.h < 0.15 or leaf.h > 0.45
	var kind := Foliage.BLOSSOM if blooms else Foliage.BROAD
	kit.ball(Vector3(0, 1.85, 0), Vector3(1.6, 1.15, 1.6), leaf.darkened(0.5), 7)
	var plant := Foliage.new(3)
	plant.crown(Vector3(0, 1.85, 0), Vector3(2.35, 1.75, 2.35), 58 if rich else 28, 0.56 if rich else 0.85, kind, leaf)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.3
		plant.crown(Vector3(cos(angle) * 0.72, 1.72 + 0.22 * (i % 2), sin(angle) * 0.72), Vector3(1.2, 1.0, 1.2), 20 if rich else 7, 0.46 if rich else 0.72, kind, leaf.lightened(0.05 * (i % 3)), -0.3)
	plant.crown(Vector3(0, 2.28, 0), Vector3(0.9, 0.7, 0.9), 9 if rich else 4, 0.56 if rich else 0.8, kind, leaf, -0.2)
	plant.crown(Vector3(0.1, 2.4, 0), Vector3(1.45, 0.95, 1.45), 22 if rich else 8, 0.46 if rich else 0.72, kind, leaf.lightened(0.07), -0.1)
	var tree := plant.build(kit, 0.26, 0.5)
	tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Models.mesh("farm", "trunk_1" if blooms else "trunk_2").surface_get_arrays(0))
	tree.surface_set_material(2, Models.look())
	return tree


func _pine() -> ArrayMesh:
	var pine := MeshKit.new()
	if painted:
		var boughs := Foliage.new(4)
		pine.tube(Vector3(0, 0.45, 0), 0.17, 0.1, 0.95, Color("#5a3d28", MeshKit.BARK), Vector3.ZERO, 7)
		pine.tube(Vector3(0, 1.95, 0), 0.62, 0.05, 2.5, Color("#16341f"), Vector3.ZERO, 8)
		for i in 7:
			var wide := 0.98 - i * 0.135
			for k in 11 - i:
				var angle := TAU * k / (11.0 - i) + i * 0.7
				var out := Vector3(cos(angle), 0.25, sin(angle))
				boughs.bunch(Vector3(out.x * wide * 0.72, 0.86 + i * 0.4, out.z * wide * 0.72), out, (1.0 - i * 0.075) * 0.92, Foliage.NEEDLES, Color("#2f7a42").lerp(Color("#5fa04a"), i * 0.1 + 0.12 * (k % 2)), -out.x * 0.35)
		boughs.bunch(Vector3(0, 3.42, 0), Vector3.UP, 0.42, Foliage.NEEDLES, Color("#6fb052"))
		return boughs.build(pine, 0.13, 0.5)
	pine.tube(Vector3(0, 0.4, 0), 0.2, 0.14, 0.8, DARK_WOOD, Vector3.ZERO, 6)
	for i in 6:
		var wide := 1.0 - i * 0.155
		var green := Color(Color("#2c7040").lerp(Color("#6fae4a"), i * 0.09), MeshKit.LEAFY)
		pine.tube(Vector3(0, 0.95 + i * 0.44, 0), wide, wide * 0.25, 0.72, green, Vector3.ZERO, 10)
		for k in 12 - i:
			var angle := TAU * k / (12.0 - i) + i
			var out := Vector3(cos(angle), 0, sin(angle))
			pine.leaf(out * wide * 0.8 + Vector3(0, 0.72 + i * 0.44, 0), out * 0.3 + Vector3(0, -0.2, 0), 0.26, green)
	return pine.build()


## Slim, like the ones along a garden path.
func _cypress() -> ArrayMesh:
	var kit := MeshKit.new()
	kit.tube(Vector3(0, 0.15, 0), 0.1, 0.1, 0.3, DARK_WOOD, Vector3.ZERO, 6)
	if painted:
		kit.ball(Vector3(0, 1.15, 0), Vector3(0.6, 1.9, 0.6), Color("#17391f"), 7)
		var plant := Foliage.new(9)
		for i in 44:
			var up := i / 43.0
			var wide := 0.4 * pow(sin(PI * clampf(0.16 + up * 0.82, 0.0, 1.0)), 0.7)
			var out := Vector3(cos(i * 2.4), 0.3, sin(i * 2.4))
			plant.bunch(Vector3(out.x * wide, 0.22 + up * 2.15, out.z * wide), out, 0.42 - 0.12 * up, Foliage.SMALL, Color("#2f7038").lerp(Color("#5b9c46"), up * 0.6 + 0.15 * (i % 2)), 0.4 * sin(i * 3.0))
		return plant.build(kit, 0.1, 0.4)
	var green := Color("#2f7a3c", MeshKit.LEAFY)
	kit.ball(Vector3(0, 0.95, 0), Vector3(0.85, 1.6, 0.85), green, 10)
	kit.ball(Vector3(0, 1.55, 0), Vector3(0.6, 1.3, 0.6), Color("#469447", MeshKit.LEAFY), 9)
	kit.leaves(Vector3(0, 1.1, 0), Vector3(0.8, 1.7, 0.8), 30, 0.16, Color("#4c9a45"), -0.8)
	return kit.build()


## A bush covered in blossoms, like a hydrangea.
func _flower_bush(color: Color) -> ArrayMesh:
	var kit := MeshKit.new()
	if painted:
		kit.ball(Vector3(0, 0.24, 0), Vector3(0.75, 0.46, 0.7), Color("#1f4a1d"), 6)
		var plant := Foliage.new(6)
		plant.crown(Vector3(0, 0.3, 0), Vector3(1.0, 0.66, 0.9), 13, 0.46, Foliage.SMALL, Color("#4f9438"), -0.4)
		plant.crown(Vector3(0, 0.4, 0), Vector3(1.0, 0.68, 0.92), 13, 0.31, Foliage.BLOSSOM, color, 0.0)
		return plant.build(kit, 0.2, 0.05)
	kit.ball(Vector3(0, 0.26, 0), Vector3(0.95, 0.6, 0.85), Color("#3f8a35", MeshKit.LEAFY), 9)
	kit.leaves(Vector3(0, 0.26, 0), Vector3(0.95, 0.6, 0.85), 16, 0.18, Color("#5aa844"), -0.5)
	for i in 11:
		var turn := i * 2.39996
		var out := sqrt(i / 11.0) * 0.4
		var at := Vector3(cos(turn) * out, 0.58 - out * 0.62, sin(turn) * out * 0.9)
		var tint := color.lightened(0.22 * (i % 3) / 2.0)
		kit.ball(at, Vector3(0.27, 0.22, 0.27), Color(tint, MeshKit.LEAFY), 6)
		for k in 4:
			var angle := TAU * k / 4.0 + i
			kit.leaf(at + Vector3(cos(angle) * 0.06, 0.09, sin(angle) * 0.06), Vector3(cos(angle) * 0.08, 0.02, sin(angle) * 0.08), 0.08, tint.lightened(0.25))
	return kit.build()


func _bush() -> ArrayMesh:
	var bush := MeshKit.new()
	if painted:
		bush.ball(Vector3(0, 0.32, 0), Vector3(0.85, 0.6, 0.8), Color("#1f4a1d"), 6)
		return Foliage.new(8).crown(Vector3(0, 0.38, 0), Vector3(1.15, 0.85, 1.05), 24, 0.52, Foliage.SMALL, Color("#5c9c34"), -0.45).build(bush, 0.24, 0.05)
	bush.crown(Vector3(0, 0.36, 0), Vector3(1.15, 0.85, 1.0), Color("#5a9f38"), 5, 7)
	return bush.build()


## Shade under everything in _feet. Call once, when all of it stands.
func _contact(height: float) -> void:
	_pads(_feet, height)


## A soft dark spot under each of these.
func _pads(feet: Array[Rect2], height: float) -> Node3D:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var pads := MultiMeshInstance3D.new()
	pads.multimesh = MultiMesh.new()
	pads.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pads.multimesh.mesh = sheet
	pads.multimesh.instance_count = feet.size()
	for i in feet.size():
		var foot := feet[i]
		var at := Transform3D(Basis.from_scale(Vector3(foot.size.x * 1.45, 1, foot.size.y * 1.45)), Vector3(foot.get_center().x, height, foot.get_center().y))
		pads.multimesh.set_instance_transform(i, at)
		_remember(pads.multimesh, i, at)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/contact.gdshader")
	pads.material_override = material
	pads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pads)
	return pads


func _stands_at(spots: Array[Vector3], size: float) -> void:
	for spot in spots:
		_feet.append(Rect2(spot.x - size / 2.0, spot.z - size / 2.0, size, size))


## Water that follows these points in a smooth line. Where it drops it becomes a waterfall.
func _river(points: Array[Vector3], width: float) -> void:
	var line: Array[Vector3] = []
	for i in points.size() - 1:
		var steps := maxi(1, roundi(points[i].distance_to(points[i + 1]) / 1.1))
		for k in steps:
			var before := points[maxi(i - 1, 0)]
			var after := points[mini(i + 2, points.size() - 1)]
			line.append(points[i].cubic_interpolate(points[i + 1], before, after, k / float(steps)) if minf(points[i].y, before.y) < 1.0 and before.y < 1.0 else points[i].lerp(points[i + 1], k / float(steps)))
	line.append(points[-1])
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
		var across := along.normalized().cross(Vector3.UP) * width * (0.5 + 0.05 * sin(i * 1.7))
		var falls := line[i].y > 0.1 or line[maxi(i - 1, 0)].y > 0.1
		if not falls:
			var west := -across if across.x > 0.0 else across
			_banks.append(line[i] + west)
			_banks.append(line[i] - west)
		for k in 5:
			verts.append(line[i] + across * [-1.0, -0.82, 0.0, 0.82, 1.0][k])
			colors.append(Color([0.9, 0.2, 0.0, 0.2, 0.9][k] if not falls else [1.0, 0.75, 0.9, 0.7, 1.0][k], 0, 0))
			if i and k:
				var n := i * 5 + k
				indices.append_array([n - 6, n, n - 5, n - 6, n - 1, n])
	_water(verts, colors, indices)


func _flower_patch() -> ArrayMesh:
	var patch := MeshKit.new()
	for i in 7:
		var angle := TAU * i / 7.0
		var at := Vector3(cos(angle) * 0.3, 0.16, sin(angle) * 0.24)
		for k in 3:
			patch.leaf(at - Vector3(0, 0.12, 0), Vector3(cos(angle + k * 2.1) * 0.13, 0.12, sin(angle + k * 2.1) * 0.13), 0.1, Color("#4d8f35").lightened(0.06 * k))
		blossom(patch, at + Vector3(0, 0.1 + 0.05 * (i % 3), 0.03), 0.105, PETALS[i % 4])
	return patch.build()


## A flower with five petals.
static func blossom(kit: MeshKit, at: Vector3, size: float, color: Color) -> void:
	kit.leaf(at - Vector3(0, 0.12, 0), Vector3(0.01, 0.12, 0), 0.03, Color("#4d8f35"))
	for i in 5:
		var angle := TAU * i / 5.0
		kit.leaf(at, Vector3(cos(angle), 0.35, sin(angle)) * size, size * 0.85, color)
	kit.ball(at + Vector3(0, size * 0.25, 0), Vector3(0.6, 0.45, 0.6) * size, Color("#ffd23c") if color != Color("#ffc84a") else Color("#b5651d"), 5)


## Three blades of grass, short enough for soil and crops to cover.
## Tall grass, with flowers in some.
func _wild(color := Color.TRANSPARENT) -> ArrayMesh:
	var kit := MeshKit.new()
	kit.ball(Vector3(0, 0.02, 0), Vector3(0.3, 0.05, 0.24), Color("#3d6420"), 5)
	var plant := Foliage.new(12)
	for i in 3:
		var at := Vector3(cos(i * 2.1) * 0.17, 0.0, sin(i * 2.1) * 0.13)
		var tall := 0.46 - 0.07 * i
		plant.bunch(at + Vector3(0, tall * 0.42, 0), Vector3.UP, tall, Foliage.GRASS, Color("#6d9a33").lightened(0.05 * i))
		if color.a > 0.0:
			plant.crown(at + Vector3(0, tall * 0.5, 0.03), Vector3(0.36, 0.26, 0.3), 4, 0.15, Foliage.BLOSSOM, color, 0.2)
	return plant.build(kit, 0.4, 0.05)


func _tuft() -> ArrayMesh:
	var tuft := MeshKit.new()
	for i in 5:
		var angle := i * 2.4
		tuft.leaf(Vector3(cos(angle) * 0.04, 0, sin(angle) * 0.04), Vector3(cos(angle) * 0.07, 0.13 - 0.012 * i, sin(angle) * 0.07), 0.045, Color("#6fae3a").lightened(0.07 * (i % 3)))
	return tuft.build()


## Short things in the grass: [daisies, pebbles, mushrooms, blades of grass], each a list of places.
func _low_plants(places: Array) -> void:
	var meshes: Array[ArrayMesh] = [_daisies(), _pebbles(), _mushrooms(), _tuft()]
	for i in 4:
		var spots: Array[Vector3] = []
		spots.assign(places[i])
		_scatter(meshes[i], spots, 0.75, 1.2, MeshKit.windy([0.3, 0.0, 0.0, 0.6][i], 0.0), false)


## Small white flowers in the grass, just as short.
func _daisies() -> ArrayMesh:
	var kit := MeshKit.new()
	for i in 3:
		var at := Vector3(cos(i * 2.2) * 0.16, 0.09, sin(i * 2.2) * 0.14)
		for k in 5:
			var angle := TAU * k / 5.0
			kit.leaf(at, Vector3(cos(angle) * 0.05, 0.012, sin(angle) * 0.05), 0.045, Color.WHITE)
		kit.ball(at + Vector3(0, 0.01, 0), Vector3(0.04, 0.03, 0.04), Color("#ffd23c"), 4)
	return kit.build()


func _pebbles() -> ArrayMesh:
	var kit := MeshKit.new()
	for spot: Array in [[0.0, 0.0, 0.24], [0.17, 0.08, 0.15], [-0.12, 0.13, 0.12]]:
		kit.ball(Vector3(spot[0], 0.02, spot[1]), Vector3(1.0, 0.55, 0.8) * spot[2], STONE.darkened(spot[0]), 6)
	return kit.build()


func _mushrooms() -> ArrayMesh:
	var kit := MeshKit.new()
	for spot: Array in [[0.0, 0.0, 1.0], [0.17, 0.09, 0.7], [-0.14, 0.12, 0.55]]:
		var at := Vector3(spot[0], 0, spot[1])
		var big: float = spot[2]
		kit.tube(at + Vector3(0, 0.08, 0) * big, 0.05 * big, 0.04 * big, 0.16 * big, Color("#fbf1dc"), Vector3.ZERO, 6)
		kit.ball(at + Vector3(0, 0.17, 0) * big, Vector3(0.24, 0.16, 0.24) * big, Color("#d9402f"), 8)
		for i in 4:
			kit.ball(at + Vector3(cos(i * 1.7) * 0.07, 0.225, sin(i * 1.7) * 0.07) * big, Vector3(0.045, 0.025, 0.045) * big, Color.WHITE, 4)
	return kit.build()


## One group per part of the land, so the ones out of sight cost nothing.
func _scatter(mesh: ArrayMesh, spots: Array[Vector3], smallest: float, biggest: float, wind: ShaderMaterial, shadows := true, special: ArrayMesh = null, how_many := 0) -> void:
	var groups := {}
	for i in spots.size():
		var spot := spots[i]
		# The first few may have a mesh of their own.
		var cell := Vector3i(floori(spot.x / PATCH), floori(spot.z / PATCH), 1 if i < how_many else 0)
		if not groups.has(cell):
			groups[cell] = []
		groups[cell].append(spot)
	for cell: Vector3i in groups:
		var group: Array = groups[cell]
		var instance := MultiMeshInstance3D.new()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = special if cell.z else mesh
		multi.instance_count = group.size()
		for i in group.size():
			# Its place decides, so a plant always looks the same.
			var own := RandomNumberGenerator.new()
			own.seed = hash(group[i])
			var basis := Basis(Vector3.UP, own.randf() * TAU).scaled(Vector3.ONE * own.randf_range(smallest, biggest))
			multi.set_instance_transform(i, Transform3D(basis, group[i]))
			_remember(multi, i, Transform3D(basis, group[i]))
		instance.multimesh = multi
		if not multi.mesh.has_meta("own_wind"):
			instance.material_override = wind
		if not shadows:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
