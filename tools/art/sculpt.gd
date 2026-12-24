extends RefCounted
## Clay for models that need smooth, rounded bodies. Shapes melt into each other, and the result is one skin.
## Too slow for the game itself: the tools use it once and save the mesh.

const BOX := 0.04
const FAR := 0.06  # with many shapes, distances above this are not exact

var cell := 0.04
var _shapes: Array[Dictionary] = []
var _paints: Array[Dictionary] = []
var lump_size := 0.0  # wool: how wide and how deep the curls are
var lump_depth := 0.0
var puff := 0.0  # makes everything this much thicker
var _near := {}  # small box of space -> the shapes that matter there, for clay with many shapes
var clip := AABB()  # keeps only what is inside
var floor_y := -INF  # a shirt ends here, though its sleeves may hang lower
var _clipping := true
var tint := Callable()  # (place, color) -> color
var tag := 0  # given to every shape added from here on, for people: what it is a part of
var bone := 0  # and which bone moves it


## An egg. `melt` is how far it blends into what is already there.
func ball(center: Vector3, size: Vector3, color: Color, melt := 0.08, rotation := Vector3.ZERO, woolly := false) -> void:
	_shapes.append({"egg": true, "inv": Transform3D(Basis.from_euler(rotation), center).affine_inverse(), "r": size / 2.0,
			"color": color, "melt": melt, "woolly": woolly, "tag": tag, "bone": bone, "center": center, "reach": size.length() / 2.0})


## A limb from a to b, thick ra at one end and rb at the other. With `cut` it ends flat at b, like a sleeve.
func limb(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, melt := 0.06, woolly := false, cut := false) -> void:
	_shapes.append({"egg": false, "cut": cut, "a": a, "ab": b - a, "ra": ra, "rb": rb,
			"color": color, "melt": melt, "woolly": woolly, "tag": tag, "bone": bone, "center": (a + b) / 2.0, "reach": (b - a).length() / 2.0 + maxf(ra, rb)})


## Colors the skin inside an egg. `ragged` makes the edge uneven.
func paint(center: Vector3, size: Vector3, color: Color, soft := 0.15, ragged := 0.0, rotation := Vector3.ZERO) -> void:
	_paints.append({"inv": Transform3D(Basis.from_euler(rotation), center).affine_inverse(), "r": size / 2.0, "color": color, "soft": soft, "ragged": ragged, "tag": tag})


func _lump(p: Vector3) -> float:
	if lump_depth <= 0.0:
		return 0.0
	var q := p / lump_size
	var base := q.floor()
	var near := 9.0
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var c := base + Vector3(x, y, z)
				var h := sin(c.dot(Vector3(12.99, 78.23, 37.72))) * 43758.5
				var at := c + Vector3(0.5, 0.5, 0.5) + (Vector3(fposmod(h, 1.0), fposmod(h * 7.3, 1.0), fposmod(h * 13.7, 1.0)) - Vector3(0.5, 0.5, 0.5)) * 0.75
				near = minf(near, q.distance_squared_to(at))
	return lump_depth * (1.0 - minf(near * 1.5, 1.4))


func _one(s: Dictionary, p: Vector3) -> float:
	if s["egg"]:
		var q: Vector3 = s["inv"] * p
		var r: Vector3 = s["r"]
		var k0 := (q / r).length()
		var k1 := (q / (r * r)).length()
		return k0 * (k0 - 1.0) / k1 if k1 > 0.0001 else -minf(r.x, minf(r.y, r.z))
	var ab: Vector3 = s["ab"]
	var along: float = (p - s["a"]).dot(ab) / ab.length_squared()
	var t := clampf(along, 0.0, 1.0)
	var d: float = (p - s["a"] - ab * t).length() - lerpf(s["ra"], s["rb"], t)
	return maxf(d, (along - 1.0) * ab.length()) if s["cut"] else d


## How far from the skin, below zero inside.
func field(p: Vector3) -> float:
	var d := 9.0
	var lump := INF
	var shapes := _shapes
	if cell < 0.02:
		var box := Vector3i((p / BOX).floor())
		if not _near.has(box) or _near[box][1] != _shapes.size():
			var middle := (Vector3(box) + Vector3(0.5, 0.5, 0.5)) * BOX
			var close: Array[Dictionary] = []
			for s in _shapes:
				if middle.distance_to(s["center"]) - s["reach"] < BOX * 0.87 + FAR + lump_depth:
					close.append(s)
			_near[box] = [close, _shapes.size()]
		shapes = _near[box][0]
		d = FAR
	for s in shapes:
		var far: float = p.distance_to(s["center"]) - s["reach"]
		if far > d + s["melt"] or far > 0.6:
			d = minf(d, maxf(far, 0.1))
			continue
		var one := _one(s, p)
		if s["woolly"] and one < 0.2:
			if lump == INF:
				lump = _lump(p)
			one -= lump
		var h := maxf(s["melt"] - absf(d - one), 0.0) / maxf(s["melt"], 0.0001)
		d = minf(d, one) - h * h * s["melt"] * 0.25
	d -= puff
	if absf(p.x) < 0.17:
		d = maxf(d, floor_y - p.y)
	if _clipping and clip.size != Vector3.ZERO:
		var out := (p - clip.get_center()).abs() - clip.size / 2.0
		d = maxf(d, maxf(out.x, maxf(out.y, out.z)))
	return d


func _slope(p: Vector3, e: float) -> Vector3:
	return Vector3(field(p + Vector3(e, 0, 0)) - field(p - Vector3(e, 0, 0)), field(p + Vector3(0, e, 0)) - field(p - Vector3(0, e, 0)), field(p + Vector3(0, 0, e)) - field(p - Vector3(0, 0, e))).normalized()


## The tag of whatever is on the skin here.
func tag_at(p: Vector3) -> int:
	var best := INF
	var found := 0
	for s in _shapes:
		var d := _one(s, p)
		if d < best:
			best = d
			found = s["tag"]
	for s in _paints:
		if ((s["inv"] * p) / s["r"]).length() < 1.0:
			found = s["tag"]
	return found


## Bone -> how much it moves the skin here. Joints bend softly because close shapes share.
func bones_at(p: Vector3, soft: float) -> Dictionary:
	var found := {}
	var sum := 0.0
	for s in _shapes:
		var w := exp(-maxf(_one(s, p), -0.01) / soft)
		found[s["bone"]] = maxf(found.get(s["bone"], 0.0), w)
	for b: int in found:
		sum += found[b]
	for b: int in found:
		found[b] /= sum
	return found


## How far the skin sticks out toward +z at this place, for putting eyes and buttons on it.
func front(x: float, y: float) -> float:
	var z := 0.6
	while z > -0.6 and field(Vector3(x, y, z)) > 0.0005:
		z -= maxf(field(Vector3(x, y, z)) * 0.6, 0.0005)
	return z


## How much light gets here, from 0.5 to 1.
func light_at(p: Vector3, n: Vector3) -> float:
	var open := 0.0
	for h: float in [0.02, 0.05, 0.11]:
		open += clampf(field(p + n * h) / h, 0.0, 1.0) / 3.0
	return lerpf(0.66, 1.0, open) * lerpf(0.9, 1.0, n.y * 0.5 + 0.5)


func _color(p: Vector3, n: Vector3) -> Color:
	var total := Color(0, 0, 0, 0)
	var sum := 0.0
	for s in _shapes:
		var w := exp(-maxf(_one(s, p), -0.02) / 0.008)
		total += s["color"] * w
		sum += w
	var color := total / sum if sum > 0.0 else _shapes[0]["color"] as Color
	for s in _paints:
		var wobble: float = s["ragged"] * (sin(p.x * 17.0 + p.y * 9.0) + sin(p.z * 15.0 - p.y * 13.0 + 1.0) + sin(p.x * 11.0 - p.z * 19.0)) / 3.0
		var inside: float = ((s["inv"] * p) / s["r"]).length() + wobble
		color = color.lerp(s["color"], 1.0 - smoothstep(1.0 - s["soft"], 1.0 + s["soft"], inside))
	if tint.is_valid():
		color = tint.call(p, color)
	# Dark where the light can hardly get in, and below.
	var open := 0.0
	for h: float in [0.04, 0.1, 0.22]:
		open += clampf(field(p + n * h) / h, 0.0, 1.0) / 3.0
	var light := lerpf(0.62, 1.03, open) * lerpf(0.86, 1.02, n.y * 0.5 + 0.5)
	return Color(color.r * light, color.g * light, color.b * light, color.a if tint.is_valid() else MeshKit.FUR)


## Pulls a point beside a cut exactly onto it, so cut edges are straight.
func _trim(p: Vector3) -> Vector3:
	var free := Vector3.ONE
	for axis in 3:
		for edge: float in [clip.position[axis], clip.end[axis]]:
			if absf(p[axis] - edge) < cell * 0.55:
				p[axis] = edge
				free[axis] = 0.0
	if free != Vector3.ONE:
		_clipping = false
		for i in 3:
			var d := field(p)
			if absf(d) < cell * 0.8:
				p -= _slope(p, cell * 0.3) * free * d
		_clipping = true
	return p


## Puts the skin into a new MeshKit, ready for eyes, horns and so on.
func skin() -> MeshKit:
	var box := AABB(_shapes[0]["center"], Vector3.ZERO)
	for s in _shapes:
		box = box.merge(AABB(s["center"], Vector3.ZERO).grow(s["reach"] + lump_depth + puff + 0.03))
	if clip.size != Vector3.ZERO:
		box = box.intersection(clip.grow(cell * 2.0))
	box = box.grow(cell)
	var n := Vector3i((box.size / cell).ceil()) + Vector3i.ONE
	var values := PackedFloat32Array()
	values.resize(n.x * n.y * n.z)
	var i := 0
	for z in n.z:
		for y in n.y:
			for x in n.x:
				values[i] = field(box.position + Vector3(x, y, z) * cell)
				i += 1
	var steps: Array[int] = [1, n.x, n.x * n.y]
	var corner := func(c: int) -> int: return (c & 1) * steps[0] + ((c >> 1) & 1) * steps[1] + ((c >> 2) & 1) * steps[2]
	var corners: Array = range(8).map(corner)
	var spots := {}
	var verts := PackedVector3Array()
	for z in n.z - 1:
		for y in n.y - 1:
			for x in n.x - 1:
				var at: int = x + y * steps[1] + z * steps[2]
				var inside := 0
				for c in 8:
					inside += 1 if values[at + corners[c]] < 0.0 else 0
				if inside == 0 or inside == 8:
					continue
				var middle := Vector3.ZERO
				var count := 0
				for c in 8:
					for axis in 3:
						if c >> axis & 1:
							continue
						var a := values[at + corners[c]]
						var b := values[at + corners[c | (1 << axis)]]
						if (a < 0.0) != (b < 0.0):
							var spot := Vector3(c & 1, (c >> 1) & 1, (c >> 2) & 1)
							spot[axis] += a / (a - b)
							middle += spot
							count += 1
				spots[at] = verts.size()
				verts.append(box.position + (Vector3(x, y, z) + middle / count) * cell)
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for v in verts.size():
		var normal := _slope(verts[v], cell * 0.3)
		verts[v] -= normal * clampf(field(verts[v]), -cell * 0.5, cell * 0.5)
		if clip.size != Vector3.ZERO:
			verts[v] = _trim(verts[v])
		normal = _slope(verts[v], cell * 0.4)
		normals.append(normal)
		colors.append(_color(verts[v], normal))
	var indices := PackedInt32Array()
	for at: int in spots:
		for axis in 3:
			var u: int = steps[(axis + 1) % 3]
			var w: int = steps[(axis + 2) % 3]
			if (values[at] < 0.0) == (values[mini(at + steps[axis], values.size() - 1)] < 0.0):
				continue
			if not (spots.has(at - u) and spots.has(at - w) and spots.has(at - u - w)):
				continue
			var quad := [spots[at], spots[at - u], spots[at - u - w], spots[at - w]]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: int = quad[t[0]]
				var b: int = quad[t[1]]
				var c: int = quad[t[2]]
				if (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(normals[a] + normals[b] + normals[c]) > 0.0:
					indices.append_array([a, c, b])
				else:
					indices.append_array([a, b, c])
	var kit := MeshKit.new()
	kit.append_raw(verts, normals, colors, indices)
	return kit
