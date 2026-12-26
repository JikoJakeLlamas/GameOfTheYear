class_name Canopy
extends RefCounted
## Trees with modelled leaves (client/art/leaves.png), branches one can see, and bark.
## The leaves come from tools/blender/leaves.py, which knows the same places as PLACES.

const C := 1.0 / 3.0
const EDGE := 4.0 / 2048.0
enum {MEADOW, MANGO, LIME, BLOSSOM, PINE, TWIGS, BANANA, COCONUT}
const PLACES: Array[Rect2] = [Rect2(0, 0, C, C), Rect2(C, 0, C, C), Rect2(2 * C, 0, C, C), Rect2(0, C, C, C), Rect2(C, C, C, C), Rect2(2 * C, C, C, C), Rect2(0, 2 * C, 1, C / 2), Rect2(0, 2.5 * C, 1, C / 2)]

static var _made := {}  # what was made before

var kit := MeshKit.new()
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()  # the corner of a card, in meters
var ix := PackedInt32Array()
var dice := RandomNumberGenerator.new()
var blooms := false
var mood := 0.0  # how yellow this part of the crown is
var tone := Color.WHITE  # of all leaves


func _init(luck := 1) -> void: dice.seed = luck


func card(at: Vector3, out: Vector3, size: float, kind: int, tint: Color, roll := 0.0) -> void:
	var first := v.size()
	var part := PLACES[kind].grow(-EDGE)
	var flip := -1.0 if kind != PINE and kind != TWIGS and dice.randf() < 0.5 else 1.0
	for corner: Vector2 in [Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
		v.append(at); n.append(out.normalized()); c.append(tint)
		uv.append(part.position + part.size * Vector2(corner.x * flip + 0.5, 0.5 - corner.y))
		uv2.append(corner.rotated(roll) * size)
	ix.append_array([first, first + 1, first + 2, first, first + 2, first + 3])


func light(y: float, warm := 0.0) -> Color:
	var l := lerpf(0.27, 0.62, smoothstep(-0.55, 0.85, y)) * dice.randf_range(0.92, 1.07)
	# Shade is blue, sunny leaves are yellow.
	var turn := warm + mood + lerpf(-0.07, 0.05, smoothstep(-0.5, 0.9, y))
	if blooms:
		l = lerpf(0.38, 0.6, smoothstep(-0.55, 0.85, y)) * dice.randf_range(0.93, 1.06)
		return Color(l * 1.05, l * 0.86, l * 0.98)
	return Color(l * (0.88 + turn), l, l * (0.8 - turn)) * tone


## One round part of the crown: dark leaves inside and below, sunny ones on top.
func clump(middle: Vector3, size: Vector3, count: int, bunch: float, kind: int, lowest := -0.6) -> void:
	blooms = kind == BLOSSOM
	mood = dice.randf_range(-0.07, 0.07) if kind != BLOSSOM else 0.0
	for i in count:
		var y := lerpf(0.98, lowest, (i + 0.5) / count)
		var turn := i * 2.39996 + dice.randf_range(-0.3, 0.3)
		var out := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
		card(middle + out * size * 0.5 * dice.randf_range(0.72, 0.98), out + Vector3(0, 0.45, 0), bunch * dice.randf_range(0.85, 1.15), kind, light(y, 0.05 * y), dice.randf_range(-0.45, 0.45))


## A long leaf in one piece, that bends over. spin: how far it hangs to one side.
func frond(root: Vector3, turn: float, long: float, wide: float, rise: float, droop: float, kind: int, tint: Color, fold := 0.25) -> void:
	var part := PLACES[kind].grow(-EDGE)
	var first := v.size()
	var out := Vector3(cos(turn), 0, sin(turn))
	var across := Vector3(-sin(turn), 0, cos(turn))
	var p := root
	var steep := rise
	var parts := 8
	for j in parts + 1:
		var s := float(j) / parts
		var dir := out * cos(steep) + Vector3.UP * sin(steep)
		var up := -out * sin(steep) + Vector3.UP * cos(steep)
		for x: float in [-1.0, 0.0, 1.0]:
			v.append(p + across * x * wide * 0.5 - up * absf(x) * wide * fold)
			n.append((up + across * x * 0.5 + Vector3(0, 0.5, 0)).normalized())
			c.append(tint * (0.86 + 0.2 * s))
			uv.append(part.position + part.size * Vector2(s, 0.5 + x * 0.49)); uv2.append(Vector2.ZERO)
		p += dir * long / parts
		steep -= droop / parts
	for j in parts:
		for i in 2:
			var a := first + j * 3 + i
			ix.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])


## Trunk and branches: a bent, tapering tube. flare: how far the roots spread. rings: scars, like on palms.
func limb(points: Array, radii: Array, color: Color, sides := 8, flare := 0.0, rings := 0.0) -> void:
	var first := kit._verts.size()
	for j in points.size():
		var a: Vector3 = points[maxi(0, j - 1)]
		var b: Vector3 = points[mini(points.size() - 1, j + 1)]
		var d := (b - a).normalized()
		var x := d.cross(Vector3(0.05, 0.1, 1)).normalized()
		var y := d.cross(x)
		for i in sides + 1:
			var t := TAU * i / sides
			var o := x * cos(t) + y * sin(t)
			var r: float = radii[j] * (1.0 + (flare * maxf(0.0, cos(t * 4.0 + 0.6)) if j == 0 else 0.0) + 0.07 * sin(t * 3.0 + j * 1.7))
			kit._verts.append(points[j] + o * r); kit._normals.append(o)
			var l := (0.8 + 0.25 * (j / float(points.size() - 1))) * (1.0 + rings * (1 if j % 2 else -1)) * (0.92 + 0.12 * sin(t * 4.0 + j))
			kit._colors.append(Color(color.r * l, color.g * l, color.b * l, color.a))
	for j in points.size() - 1:
		for i in sides:
			var a := first + j * (sides + 1) + i
			kit._indices.append_array([a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1])


## A fruit with a lit and a ripe side, on a stem.
func fruit(at: Vector3, size: Vector3, below: Color, above: Color, stem := 0.16) -> void:
	var first := kit._verts.size()
	kit.ball(at, size, below, 10)
	for i in range(first, kit._verts.size()):
		var up := (kit._verts[i] - at) / size + Vector3(0.5, 0.5, 0.5)
		var col := below.lerp(above, smoothstep(0.25, 0.85, up.y * 0.7 + up.x * 0.3))
		var shine := smoothstep(0.86, 0.95, ((kit._verts[i] - at) / size * 2.0).normalized().dot(Vector3(-0.4, 0.75, 0.52)))
		kit._colors[i] = col.lerp(Color(1, 1, 0.92), shine * 0.55)
	kit.tube(at + Vector3(0, size.y * 0.5 + stem * 0.4, 0), 0.012, 0.012, stem, Color("#6c7d35"), Vector3.ZERO, 5)


## big: how far it has grown. ground: what lies around its foot, which does not grow.
func build(strength: float, stiff: float, big := 1.0, ground: MeshKit = null) -> ArrayMesh:
	if big != 1.0:
		for i in v.size():
			v[i] *= big
			uv2[i] *= big
		for i in kit._verts.size():
			kit._verts[i] *= big
	if ground:
		var first := kit._verts.size()
		kit._verts.append_array(ground._verts)
		kit._normals.append_array(ground._normals)
		kit._colors.append_array(ground._colors)
		for i in ground._indices:
			kit._indices.append(first + i)
	var mesh := kit.build()
	mesh.surface_set_material(0, MeshKit.windy(strength, stiff))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = ix
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var look := ShaderMaterial.new()
	look.shader = preload("res://scripts/canopy.gdshader")
	look.set_shader_parameter("leaves", preload("res://art/leaves.png"))
	look.set_shader_parameter("strength", strength)
	look.set_shader_parameter("stiff_height", stiff)
	mesh.surface_set_material(1, look)
	mesh.custom_aabb = mesh.get_aabb().grow(0.6)
	mesh.set_meta("own_wind", true)
	return mesh


const BROWN := Color(0.54, 0.38, 0.25, MeshKit.BARK)


## Trunk that forks into branches, each with its own round part of the crown.
func _boughs(fork: float, top: float, thick: float, spots: Array, bark: Color) -> void:
	limb([Vector3(0, -0.05, 0), Vector3(0.015, 0.16, 0), Vector3(-0.03, fork * 0.55, 0.01), Vector3(0.02, fork, 0), Vector3(0, top, 0)], [thick * 1.6, thick * 1.05, thick * 0.84, thick * 0.78, thick * 0.4], bark, 12, 0.32)
	for spot: Vector3 in spots:
		var start := Vector3(0.0, fork * dice.randf_range(0.82, 1.0), 0)
		var bend := start.lerp(spot, 0.5) + Vector3(0, -0.12, 0)
		limb([start, bend, spot], [thick * 0.5, thick * 0.36, thick * 0.2], bark, 6)


## A grown tree of about three meters, to be scaled up. leaf: its green, or pink for one in bloom.
static func tree(leaf: Color) -> ArrayMesh:
	if not _made.has(leaf):
		if leaf.h < 0.15 or leaf.h > 0.45:
			_made[leaf] = _meadow(BLOSSOM, Color(0.5, 0.34, 0.27, MeshKit.BARK), Color.WHITE)
		else:
			var usual := Color("#4f9a34")
			_made[leaf] = _meadow(MEADOW, BROWN, Color(leaf.r / usual.r, leaf.g / usual.g, leaf.b / usual.b).lerp(Color.WHITE, 0.45))
	return _made[leaf]


static func pine() -> ArrayMesh:
	if not _made.has("pine"):
		_made["pine"] = _pine()
	return _made["pine"]


static func cypress() -> ArrayMesh:
	if not _made.has("cypress"):
		_made["cypress"] = _cypress()
	return _made["cypress"]


## A tree that gives fruit, as in the catalog.
static func of_kind(kind: String, big: float, ripe: bool, ground: MeshKit) -> ArrayMesh:
	var t: Canopy
	match kind:
		"mango": t = _mango(ripe)
		"calamansi": t = _lime(ripe)
		"banana": t = _banana(ripe)
		_: t = _coconut(ripe)
	return t.build(0.05, 0.6 * big, big, ground)


static func _meadow(kind: int, bark: Color, other: Color) -> ArrayMesh:
	var t := new(5)
	t.tone = other
	var spots := []
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		spots.append(Vector3(cos(a) * 0.78, 2.0 + 0.3 * (i % 2), sin(a) * 0.68))
	t._boughs(1.15, 2.2, 0.18, spots, bark)
	var inside := Color("#23401c") if kind != BLOSSOM else Color("#8a3f63")
	t.kit.ball(Vector3(0, 2.32, 0), Vector3(1.7, 1.05, 1.5), inside, 9)
	t.clump(Vector3(0, 2.28, 0), Vector3(2.05, 1.3, 1.9), 13, 1.25, kind, -0.4)
	for i in 6:
		t.clump(spots[i] + Vector3(0, 0.12, 0), Vector3(1.05, 0.85, 1.05), 6, 1.05, kind, -0.3)
	t.clump(Vector3(-0.1, 2.85, 0.05), Vector3(1.15, 0.8, 1.1), 8, 1.05, kind, -0.2)
	return t.build(0.2, 0.6)


static func _pine() -> ArrayMesh:
	var t := new(4)
	t.limb([Vector3(0, -0.05, 0), Vector3(0, 0.2, 0), Vector3(0, 1.0, 0), Vector3(0, 3.1, 0)], [0.24, 0.16, 0.13, 0.04], Color(0.36, 0.25, 0.17, MeshKit.BARK), 9, 0.6)
	t.kit.tube(Vector3(0, 1.95, 0), 0.6, 0.05, 2.3, Color("#1c3a24"), Vector3.ZERO, 9)
	for i in 8:
		var wide := 1.02 - i * 0.125
		var many := 11 - i
		for k in many:
			var a := TAU * k / many + i * 0.7
			var out := Vector3(cos(a), 0.25, sin(a))
			var l := 0.36 + 0.022 * i + 0.05 * (k % 2)
			t.card(Vector3(out.x * wide * 0.72, 0.8 + i * 0.36 + 0.05 * t.dice.randf(), out.z * wide * 0.72), out + Vector3(0, 0.3, 0), (1.05 - i * 0.085) * t.dice.randf_range(0.92, 1.08), PINE, Color(l * 0.7, l * 0.92, l * 0.68), out.x * 0.5)
	t.card(Vector3(0, 3.42, 0), Vector3.UP, 0.5, PINE, Color(0.56, 0.56, 0.5))
	return t.build(0.11, 0.5)


static func _mango(ripe: bool) -> Canopy:
	var t := new(7)
	var spots := []
	for i in 5:
		var a := TAU * i / 5.0 + 0.55
		spots.append(Vector3(cos(a) * 0.5, 1.62 + 0.16 * (i % 2), sin(a) * 0.45))
	t._boughs(0.9, 1.7, 0.15, spots, BROWN)
	t.kit.ball(Vector3(0, 1.8, 0), Vector3(1.1, 0.66, 1.0), Color("#1f3d1a"), 9)
	t.clump(Vector3(0, 1.76, 0), Vector3(1.45, 0.88, 1.35), 13, 0.86, MANGO, -0.45)
	for i in 5:
		t.clump(spots[i] + Vector3(0, 0.12, 0), Vector3(0.72, 0.58, 0.72), 5, 0.74, MANGO, -0.3)
	t.clump(Vector3(0.05, 2.18, 0), Vector3(0.75, 0.48, 0.75), 6, 0.74, MANGO, -0.1)
	if ripe:
		for i in 13:
			var a := lerpf(-0.1, PI + 0.1, fmod(i * 5, 13) / 12.0)
			var up: float = [-0.08, 0.62, 0.2, 0.95][i % 4]
			t.fruit(Vector3(0, 1.72, 0.14) + Vector3(cos(a) * cos(up) * 0.84, sin(up) * 0.68, sin(a) * cos(up) * 0.9), Vector3(0.2, 0.27, 0.19), Color("#ffb31f"), Color("#e8622c") if i % 3 else Color("#9fbf3a"))
	return t


static func _lime(ripe: bool) -> Canopy:
	var t := new(9)
	var spots := []
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		spots.append(Vector3(cos(a) * 0.3, 1.02 + 0.1 * (i % 2), sin(a) * 0.3))
	t._boughs(0.58, 1.08, 0.085, spots, Color(0.5, 0.4, 0.29, MeshKit.BARK))
	t.kit.ball(Vector3(0, 1.14, 0), Vector3(0.82, 0.66, 0.8), Color("#1f401c"), 9)
	t.clump(Vector3(0, 1.12, 0), Vector3(1.05, 0.88, 1.0), 13, 0.64, LIME, -0.45)
	for i in 4:
		t.clump(spots[i] + Vector3(0, 0.1, 0), Vector3(0.55, 0.5, 0.55), 5, 0.56, LIME, -0.3)
	t.clump(Vector3(0, 1.44, 0), Vector3(0.6, 0.42, 0.6), 6, 0.54, LIME, -0.1)
	if ripe:
		for i in 16:
			var a := lerpf(-0.1, PI + 0.1, fmod(i * 5, 16) / 15.0)
			var up: float = [-0.1, 0.55, 0.2, 0.95][i % 4]
			t.fruit(Vector3(0, 1.12, 0.1) + Vector3(cos(a) * cos(up), sin(up) * 0.95, sin(a) * cos(up)) * 0.6, Vector3.ONE * 0.15, Color("#8fbf2a") if i % 3 else Color("#f0a41f"), Color("#b4d83a") if i % 3 else Color("#ffd24a"), 0.05)
	return t


static func _banana(ripe: bool) -> Canopy:
	var t := new(3)
	t.limb([Vector3(0, -0.04, 0), Vector3(0, 0.15, 0), Vector3(0.02, 0.5, 0), Vector3(0, 0.9, 0), Vector3(0, 1.28, 0)], [0.21, 0.165, 0.14, 0.12, 0.075], Color(0.62, 0.66, 0.34, MeshKit.BARK), 10, 0.15, 0.03)
	for i in 3:  # old dry leaves hang along the stem
		var a := i * 2.2 + 2.4
		t.frond(Vector3(0, 1.05, 0), a, 0.75, 0.2, 0.1, 3.2, BANANA, Color(0.62, 0.36, 0.2))
	for i in 9:
		var a := TAU * i / 9.0 + 0.35 + 0.1 * (i % 2)
		var l := 0.5 + 0.05 * (i % 3)
		t.frond(Vector3(0, 1.22, 0), a, 1.18 + 0.12 * (i % 2), 0.36, 1.12 if i % 2 else 0.75, 1.95 if i % 2 else 1.6, BANANA, Color(l, l, l * 0.95), 0.12)
	t.frond(Vector3(0, 1.2, 0), 1.2, 0.8, 0.2, 1.5, 0.35, BANANA, Color(0.62, 0.62, 0.5), -0.3)
	if ripe:
		t.limb([Vector3(0, 1.2, 0.05), Vector3(0.02, 1.22, 0.25), Vector3(0.02, 1.0, 0.36), Vector3(0.02, 0.55, 0.38)], [0.035, 0.035, 0.03, 0.022], Color("#7c9440"), 6)
		for row in 4:
			for i in 7:
				var a := PI * (i - 3) / 5.0
				var out := Vector3(sin(a), 0, cos(a))
				var at := Vector3(0.02, 1.04 - row * 0.105, 0.36)
				var r := 0.105 - 0.012 * row
				var col := Color("#ffd735") if (i + row) % 3 else Color("#f2c21e")
				t.limb([at + out * 0.03, at + out * r + Vector3(0, 0.015, 0), at + out * (r + 0.045) + Vector3(0, 0.085, 0), at + out * (r + 0.035) + Vector3(0, 0.14, 0)], [0.018, 0.032, 0.03, 0.01], col, 6)
		t.kit.ball(Vector3(0.02, 0.5, 0.38), Vector3(0.13, 0.22, 0.13), Color("#7d2f52"), 10)
	return t


static func _coconut(ripe: bool) -> Canopy:
	var t := new(2)
	var points := []
	var radii := []
	for i in 15:
		var s := i / 14.0
		points.append(Vector3(0.3 * s * s, -0.05 + 2.2 * s, 0.03 * sin(s * 3.0)))
		radii.append((0.17 * pow(1.0 - s, 3.0) + 0.085) * (1.06 if i % 2 else 0.95))
	t.limb(points, radii, Color(0.72, 0.6, 0.46, MeshKit.BARK), 9, 0.25, 0.07)
	var top := Vector3(0.3, 2.14, 0)
	for i in 17:
		var a := i * 2.39996 + 0.2
		var young := i / 16.0
		var l := lerpf(0.48, 0.64, young)
		t.frond(top, a, 1.45 - 0.2 * young, 0.5, lerpf(0.2, 1.2, young), lerpf(1.75, 2.1, young), COCONUT, Color(l, l, l * 0.95), 0.22)
	if ripe:
		for i in 6:
			var a := TAU * i / 6.0 + 0.3
			t.fruit(top + Vector3(cos(a) * 0.17, -0.12 - 0.05 * (i % 2), sin(a) * 0.17), Vector3(0.2, 0.235, 0.2), Color("#6f9a2e") if i % 2 else Color("#8a5a2c"), Color("#b7d052") if i % 2 else Color("#c08a4c"), 0.03)
	return t


## Slim, like the ones along a garden path.
static func _cypress() -> ArrayMesh:
	var t := new(9)
	t.limb([Vector3(0, -0.05, 0), Vector3(0, 0.3, 0), Vector3(0, 0.7, 0)], [0.11, 0.075, 0.06], Color(0.36, 0.25, 0.17, MeshKit.BARK), 7, 0.4)
	t.kit.ball(Vector3(0, 1.2, 0), Vector3(0.5, 1.9, 0.5), Color("#1c3a24"), 8)
	for i in 40:
		var up := i / 39.0
		var wide := 0.36 * pow(sin(PI * clampf(0.16 + up * 0.82, 0.0, 1.0)), 0.7)
		var out := Vector3(cos(i * 2.4), 0.35, sin(i * 2.4))
		var l := lerpf(0.36, 0.52, up) + 0.04 * (i % 2)
		t.card(Vector3(out.x * wide, 0.3 + up * 1.95, out.z * wide), out, 0.5 - 0.14 * up, PINE, Color(l * 0.78, l * 0.95, l * 0.62), out.x * 0.35)
	return t.build(0.1, 0.4)


## The wide crown of a very old tree, over branches that stand there already. lumps: [middle, size] of its round parts.
static func old_crown(lumps: Array, vines: MeshKit, strength: float, stiff: float) -> ArrayMesh:
	var t := new(12)
	for lump: Array in lumps:
		t.kit.ball(lump[0], lump[1] * 0.74, Color("#1f3d1c"), 9)
		t.clump(lump[0], lump[1] * 0.94, int(lump[1].x * 9.0), 1.35, MEADOW, -0.55)
	return t.build(strength, stiff, 1.0, vines)
