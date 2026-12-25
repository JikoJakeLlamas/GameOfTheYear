extends SceneTree
## Sculpts the parts people are made of and saves them to client/art/people. Run again after changing something here:
##   godot --headless --path client -s ../tools/art/make_people.gd [-- man,woman,hair,wear,shoes,faces]
## Everything stands in the pose of Avatar.JOINTS: facing +z, arms a little away from the body.
## Every color is a piece of its own, so the edges between them are clean.

const Sculpt := preload("sculpt.gd")
const ANY := Color.WHITE  # the palette decides
const OUTFITS := ["overalls", "jeans", "hoodie", "shorts", "skirt", "dress"]
const STYLES := ["short", "crew", "parted", "swept", "curly", "spiky", "undercut", "topknot", "locks",
	"ponytail", "bob", "pixie", "long", "bun", "braids", "wavy", "curls", "halfup", "twinbuns", "sidebraid"]
const WEAR := ["straw", "cap", "bandana", "bow", "flower", "glasses", "earrings", "mustache", "beard", "scarf"]
const SHOES := ["boots", "sneakers", "flats", "sandals"]

var _verts: PackedVector3Array
var _normals: PackedVector3Array
var _colors: PackedColorArray
var _spots: PackedVector2Array
var _sides: PackedVector2Array
var _bones: PackedInt32Array
var _weights: PackedFloat32Array
var _indices: PackedInt32Array
var _small: PackedInt32Array  # triangles of small things such as buttons, which are never simplified


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for what: String in args[0].split(",") if args.size() else ["man", "woman", "hair", "wear", "shoes", "faces"]:
		match what:
			"man", "woman":  # their heads come from Blender: tools/blender/people.py
				for outfit: String in OUTFITS:
					body(what, outfit)
			"hair":
				STYLES.filter(func(style: String) -> bool: return style != "short").map(hair)  # that one too
			"wear":
				WEAR.map(wear)
			"shoes":
				SHOES.map(shoes)
			"faces":
				face("man")
				face("woman")
			_:  # a single thing, such as hair_bob
				var part := what.split("_")
				match part[0]:
					"hair": hair(part[1])
					"wear": wear(part[1])
					"shoes": shoes(part[1])
					_: head(what.trim_prefix("head_")) if part[0] == "head" else body(part[0], part[1])
	quit()


func clay(cell: float, tag := 0, bone := 0) -> Sculpt:
	var made := Sculpt.new()
	made.cell = cell
	made.tag = tag
	made.bone = bone
	return made


## Adds a sculpted piece to the part being made. With a tag, all of it is that.
func add(piece: Sculpt, tag := -1, soft := 0.03, skirt := false) -> void:
	var kit := piece.skin()
	var first := _verts.size()
	_verts.append_array(kit._verts)
	_normals.append_array(kit._normals)
	for i in kit._verts.size():
		var p := kit._verts[i]
		var n := kit._normals[i]
		var is_a := tag if tag >= 0 else piece.tag_at(p)
		_colors.append(_code(is_a, piece.light_at(p, n)))
		_place(p, n)
		_hold(_skirt(p) if skirt else _apart(piece.bones_at(p, soft), p.y))
	for i in kit._indices:
		_indices.append(first + i)


## Adds simple shapes, such as buttons, that follow one bone.
func add_kit(kit: MeshKit, tag: int, bone: int, skirt := false) -> void:
	var first := _verts.size()
	_verts.append_array(kit._verts)
	_normals.append_array(kit._normals)
	for i in kit._verts.size():
		_colors.append(_code(tag, 1.0))
		_place(kit._verts[i], kit._normals[i])
		_hold(_skirt(kit._verts[i]) if skirt else {bone: 1.0})
	for i in kit._indices:
		_small.append(first + i)


func _code(tag: int, light: float) -> Color:
	return Color8(tag, int(light * 255.0), 0)


func _place(p: Vector3, n: Vector3) -> void:
	_spots.append(Vector2(p.x, p.y))
	_sides.append(Vector2(p.z, n.z))


## A skirt hangs from the hips and follows both legs a little.
func _skirt(p: Vector3) -> Dictionary:
	var low := clampf((0.86 - p.y) / 0.36, 0.0, 1.0) * 0.62
	var left := smoothstep(-0.12, 0.12, p.x)
	return {Avatar.HIPS: 1.0 - low, Avatar.THIGH_L: low * left, Avatar.THIGH_R: low * (1.0 - left)}


## Below the armpits an arm only hangs next to the body, so neither pulls the cloth of the other.
func _apart(found: Dictionary, y: float) -> Dictionary:
	var arms := [Avatar.ARM_L, Avatar.ARM_R, Avatar.FOREARM_L, Avatar.FOREARM_R]
	var most: int = found.keys().reduce(func(a: int, b: int) -> int: return a if found[a] >= found[b] else b)
	for bone: int in found:
		if (bone in arms) != (most in arms):
			found[bone] *= smoothstep(1.04, 1.15, y)
	return found


func _hold(found: Dictionary) -> void:
	var order := found.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return found[a] > found[b])
	var sum := 0.0
	for i in mini(4, order.size()):
		sum += found[order[i]]
	for i in 4:
		_bones.append(order[i] if i < order.size() else 0)
		_weights.append(found[order[i]] / sum if i < order.size() else 0.0)


## `most` is about how many triangles of the clay may stay.
func save(called: String, most: int) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _spots
	arrays[Mesh.ARRAY_TEX_UV2] = _sides
	arrays[Mesh.ARRAY_BONES] = _bones
	arrays[Mesh.ARRAY_WEIGHTS] = _weights
	arrays[Mesh.ARRAY_INDEX] = _indices
	var good := _indices
	if not _indices.is_empty():
		var simpler := _with_lods(arrays)  # flat parts do not need all of it
		for i in simpler.get_surface_lod_count(0):
			good = simpler.get_surface_lod_indices(0, i)
			if good.size() / 3 <= most:
				break
	good.append_array(_small)
	# Leave out the points nobody uses any more.
	var kept := {}
	for i in good:
		if not kept.has(i):
			kept[i] = kept.size()
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		var each := 4 if kind in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS] else 1
		var list: Variant = arrays[kind].duplicate()
		list.resize(kept.size() * each)
		for i: int in kept:
			for k in each:
				list[kept[i] * each + k] = arrays[kind][i * each + k]
		arrays[kind] = list
	for i in good.size():
		good[i] = kept[good[i]]
	arrays[Mesh.ARRAY_INDEX] = good
	ResourceSaver.save(_with_lods(arrays).get_mesh(), "res://art/people/%s.res" % called, ResourceSaver.FLAG_COMPRESS)
	print(called, " triangles ", good.size() / 3)


func _with_lods(arrays: Array) -> ImporterMesh:
	var mesh := ImporterMesh.new()
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.generate_lods(25.0, 60.0, [])
	return mesh


func start_over() -> void:
	_verts = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_spots = PackedVector2Array()
	_sides = PackedVector2Array()
	_bones = PackedInt32Array()
	_weights = PackedFloat32Array()
	_indices = PackedInt32Array()
	_small = PackedInt32Array()


## A sheet of cloth: place.call(u, v) gives its points, with u once around and v from 0 to 1. Seen from both sides.
func sheet(around: int, along: int, place: Callable) -> MeshKit:
	var kit := MeshKit.new()
	var all := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	for inner: bool in [false, true]:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for j in along + 1:
			for i in around + 1:
				var u := float(i) / around
				var v := float(j) / along
				var p: Vector3 = place.call(u, v)
				var du: Vector3 = place.call(u + 0.004, v) - place.call(u - 0.004, v)
				var dv: Vector3 = place.call(u, minf(v + 0.01, 1.0)) - place.call(u, maxf(v - 0.01, 0.0))
				var n := dv.cross(du).normalized()
				normals.append(-n if inner else n)
				verts.append(p - n * (0.004 if inner else 0.0))
				colors.append(ANY)
				if i < around and j < along:
					var a := j * (around + 1) + i
					var b := a + around + 1
					for t: Array in [[a, a + 1, b], [a + 1, b + 1, b]]:
						if inner:
							t.reverse()
						indices.append_array(t)
		# The way round is found out from the first triangle that is not flat.
		for t in range(0, indices.size(), 3):
			var turn := (verts[indices[t + 1]] - verts[indices[t]]).cross(verts[indices[t + 2]] - verts[indices[t]])
			if turn.length() > 0.0000001:
				if turn.dot(normals[indices[t]]) > 0.0:
					indices.reverse()
				break
		for i in indices:
			all[3].append(all[0].size() + i)
		all[0].append_array(verts)
		all[1].append_array(normals)
		all[2].append_array(colors)
	kit.append_raw(all[0], all[1], all[2], all[3])
	return kit


## A rounded band around an axis: cuffs, belts, collars and soles of hats.
func band(center: Vector3, axis: Vector3, radius: Vector2, thick: float, high: float, sides := 28) -> MeshKit:
	var up := axis.normalized()
	var right := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.UP).normalized()
	var ahead := right.cross(up).normalized()
	return _tube_kit(sides, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := v * TAU
		var out := signf(cos(b)) * pow(absf(cos(b)), 0.6) * thick
		return center + right * sin(a) * (radius.x + out) + ahead * cos(a) * (radius.y + out) + up * signf(sin(b)) * pow(absf(sin(b)), 0.6) * high / 2.0)


## Like sheet, for closed shapes: only the outside.
func _tube_kit(around: int, along: int, place: Callable) -> MeshKit:
	var kit := MeshKit.new()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var middle := Vector3.ZERO
	for j in along + 1:
		for i in around + 1:
			var u := float(i) / around
			var v := float(j) / along
			verts.append(place.call(u, v))
			var du: Vector3 = place.call(u + 0.004, v) - place.call(u - 0.004, v)
			var dv: Vector3 = place.call(u, v + 0.004) - place.call(u, v - 0.004)
			normals.append(dv.cross(du).normalized())
			colors.append(ANY)
			if i < around and j < along:
				var a := j * (around + 1) + i
				indices.append_array([a, a + 1, a + around + 1, a + 1, a + around + 2, a + around + 1])
	for v in verts:
		middle += v / verts.size()
	# At v = 0 the outside points away from the middle.
	if normals[0].dot(verts[0] - middle) < 0.0:
		for i in normals.size():
			normals[i] = -normals[i]
	var turn := (verts[indices[1]] - verts[indices[0]]).cross(verts[indices[2]] - verts[indices[0]])
	if turn.dot(normals[0]) > 0.0:
		indices.reverse()
	kit.append_raw(verts, normals, colors, indices)
	return kit


## A soft line through points, thick in the middle and thinner toward its ends.
func _lock(c: Sculpt, points: Array, thick: float, start := 0.6, end := 0.15, melt := 0.007, steps := 9) -> void:
	var last := Vector3.ZERO
	var last_r := 0.0
	for i in steps + 1:
		var t := float(i) / steps
		var at := _curve(points, t)
		var r := thick * (lerpf(start, 1.0, smoothstep(0.0, 0.4, t)) if t < 0.4 else lerpf(1.0, end, pow((t - 0.4) / 0.6, 1.7)))
		if i:
			c.limb(last, at, last_r, r, ANY, melt)
		last = at
		last_r = r


func _curve(points: Array, t: float) -> Vector3:
	var x := t * (points.size() - 1)
	var i := mini(int(x), points.size() - 2)
	return (points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], x - i)


# ---------------------------------------------------------------- bodies

const LEG := [Vector3(0.078, 0.8, -0.002), Vector3(0.087, 0.44, 0.008), Vector3(0.092, 0.07, -0.008)]
## A man has broad shoulders, strong arms and a straight waist; a woman has narrow shoulders, a waist and wider hips.
const ARMS_THICK := {"man": [0.054, 0.05, 0.0425, 0.043, 0.03], "woman": [0.037, 0.0335, 0.0305, 0.03, 0.0225]}
const LEGS_THICK := {"man": [0.082, 0.07, 0.053, 0.053, 0.034], "woman": [0.089, 0.071, 0.047, 0.047, 0.031]}
var _arm: Array  # shoulder, elbow and wrist of the body being made
var _arm_thick: Array
var _leg_thick: Array


func _build(who: String) -> void:
	var out: float = Avatar.BROAD[who]
	_arm = [Vector3(0.152 + out, 1.222, -0.005), Vector3(0.235 + out, 1.0, -0.012), Vector3(0.288 + out, 0.81, 0.02)]
	_arm_thick = ARMS_THICK[who]
	_leg_thick = LEGS_THICK[who]


func _on(joints: Array, t: float, side: float) -> Vector3:
	var p: Vector3 = joints[0].lerp(joints[1], t) if t <= 1.0 else joints[1].lerp(joints[2], t - 1.0)
	return Vector3(p.x * side, p.y, p.z)


func _thick(list: Array, t: float) -> float:
	var x := t * 2.0
	var i := mini(int(x), 3)
	return lerpf(list[i], list[i + 1], x - i)


## Part of an arm or a leg, from 0 at the top over 1 at the elbow or knee to 2 at the end. grow is for the cloth around it.
func _limb(c: Sculpt, joints: Array, side: float, from: float, to: float, grow := 0.0, flare := 0.0, scale := 1.0, melt := 0.03) -> void:
	var is_arm := joints == _arm
	var list := _arm_thick if is_arm else _leg_thick
	var stops := [from]
	for t: float in [0.5, 1.0, 1.5]:
		if t > from and t < to:
			stops.append(t)
	stops.append(to)
	for i in stops.size() - 1:
		var a: float = stops[i]
		var b: float = stops[i + 1]
		var upper := (a + b) / 2.0 < 1.0
		if is_arm:
			c.bone = (Avatar.ARM_L if side > 0.0 else Avatar.ARM_R) if upper else (Avatar.FOREARM_L if side > 0.0 else Avatar.FOREARM_R)
		else:
			c.bone = (Avatar.THIGH_L if side > 0.0 else Avatar.THIGH_R) if upper else (Avatar.SHIN_L if side > 0.0 else Avatar.SHIN_R)
		c.limb(_on(joints, a, side), _on(joints, b, side), _thick(list, a) * scale + grow + flare * (a - from) / (to - from), _thick(list, b) * scale + grow + flare * (b - from) / (to - from),
				ANY, melt if i == 0 else 0.004, false, i == stops.size() - 2 and to < 2.0 or grow > 0.0 and i == stops.size() - 2)
	if not is_arm and to > 1.4 and from < 1.2 and grow < 0.01:
		c.ball(_on(joints, 1.3, side) + Vector3(0, 0, -0.014), Vector3(0.09, 0.19, 0.09) * scale, ANY, 0.04)


func _end_bone(joints: Array, side: float, t: float) -> int:
	if joints == _arm:
		return (Avatar.ARM_L if side > 0.0 else Avatar.ARM_R) if t < 1.0 else (Avatar.FOREARM_L if side > 0.0 else Avatar.FOREARM_R)
	return (Avatar.THIGH_L if side > 0.0 else Avatar.THIGH_R) if t < 1.0 else (Avatar.SHIN_L if side > 0.0 else Avatar.SHIN_R)


## A cuff around an arm or a leg.
func _cuff(joints: Array, side: float, t: float, radius: float, high: float, tag: int, thick := 0.006) -> void:
	var way := _on(joints, minf(t + 0.1, 2.0), side) - _on(joints, minf(t + 0.1, 2.0) - 0.2, side)
	add_kit(band(_on(joints, t, side), way, Vector2.ONE * radius, thick, high, 20), tag, _end_bone(joints, side, t))


func _torso(c: Sculpt, woman: bool, low := false) -> void:
	c.bone = Avatar.SPINE
	if woman:
		c.ball(Vector3(0, 1.16, -0.004), Vector3(0.24, 0.24, 0.168), ANY, 0.05)
		for side: float in [-1.0, 1.0]:
			c.limb(Vector3(0, 1.24, -0.012), Vector3(side * 0.11, 1.226, -0.006), 0.04, 0.036, ANY, 0.05)
			c.ball(Vector3(side * 0.05, 1.138, 0.046), Vector3(0.118, 0.115, 0.098), ANY, 0.05)
		c.ball(Vector3(0, 1.01, 0), Vector3(0.178, 0.27, 0.138), ANY, 0.06)
	else:
		c.ball(Vector3(0, 1.16, 0), Vector3(0.352, 0.25, 0.205), ANY, 0.05)
		for side: float in [-1.0, 1.0]:
			c.limb(Vector3(0, 1.25, -0.012), Vector3(side * 0.17, 1.23, -0.006), 0.056, 0.054, ANY, 0.05)
			c.ball(Vector3(side * 0.07, 1.165, 0.05), Vector3(0.17, 0.13, 0.108), ANY, 0.04)
		c.ball(Vector3(0, 1.01, 0), Vector3(0.272, 0.3, 0.172), ANY, 0.07)
	c.bone = Avatar.HIPS
	if low:
		_hips(c, woman)


func _hips(c: Sculpt, woman: bool, grow := 0.0) -> void:
	c.bone = Avatar.HIPS
	c.ball(Vector3(0, 0.865, -0.006), Vector3(0.312 if woman else 0.262, 0.2, 0.204 if woman else 0.192) + Vector3.ONE * grow, ANY, 0.05)
	c.ball(Vector3(0, 0.93, -0.002), Vector3(0.216 if woman else 0.252, 0.12, 0.162) + Vector3.ONE * grow, ANY, 0.05)


## Neck, arms and legs, as far as the clothes leave them bare.
func _skin(woman: bool, arm_from: float, leg_from: float) -> void:
	var c := clay(0.0125, Avatar.SKIN, Avatar.HEAD)
	c.limb(Vector3(0, 1.22, -0.014), Vector3(0, 1.4, 0.0), 0.056 if not woman else 0.038, 0.054 if not woman else 0.036, ANY, 0.02)
	c.bone = Avatar.SPINE
	c.ball(Vector3(0, 1.225, -0.004), Vector3(0.17, 0.07, 0.13), ANY, 0.03)
	add(c)
	for side: float in [-1.0, 1.0]:
		c = clay(0.0125, Avatar.SKIN)
		_limb(c, _arm, side, arm_from, 2.0)
		add(c)
		_hand(side, 0.83 if woman else 1.14)
		if leg_from < 2.0:
			c = clay(0.0135, Avatar.SKIN)
			_limb(c, LEG, side, leg_from, 2.0)
			add(c)


func _hand(side: float, slim: float) -> void:
	var c := clay(0.0072, Avatar.SKIN, Avatar.FOREARM_L if side > 0.0 else Avatar.FOREARM_R)
	var wrist := _on(_arm, 2.0, side)
	var down := (wrist - _on(_arm, 1.0, side)).normalized()
	var ahead := Vector3(0, 0, 1) - down * down.z
	var out := Vector3(side, 0, 0)
	c.limb(wrist - down * 0.03, wrist + down * 0.02, 0.027 * slim, 0.024 * slim, ANY, 0.01)
	c.limb(wrist + down * 0.028 - ahead * 0.012, wrist + down * 0.055 - ahead * 0.015, 0.021 * slim, 0.0185 * slim, ANY, 0.02)
	c.limb(wrist + down * 0.028 + ahead * 0.012, wrist + down * 0.055 + ahead * 0.015, 0.021 * slim, 0.0185 * slim, ANY, 0.02)
	for i in 4:
		var root := wrist + down * 0.06 + ahead * (0.024 - i * 0.0158)
		var long: float = [0.04, 0.047, 0.043, 0.033][i]
		var knuckle := root + down * long * 0.55 - out * 0.003
		c.limb(root, knuckle, 0.0102 * slim, 0.0096 * slim, ANY, 0.004)
		c.limb(knuckle, knuckle + (down - out * 0.35).normalized() * long * 0.5, 0.0096 * slim, 0.008 * slim, ANY, 0.004)
	var thumb := wrist + down * 0.028 + ahead * 0.026
	c.limb(thumb, thumb + down * 0.026 + ahead * 0.018, 0.0125 * slim, 0.0108 * slim, ANY, 0.012)
	c.limb(thumb + down * 0.026 + ahead * 0.018, thumb + down * 0.05 + ahead * 0.02, 0.0108 * slim, 0.0088 * slim, ANY, 0.004)
	add(c)


## Trousers with a waistband, seams and pockets.
func _trousers(woman: bool, to: float, grow: float, tag := Avatar.PANTS) -> void:
	var c := clay(0.0135, tag)
	_hips(c, woman, 0.012)
	for side: float in [-1.0, 1.0]:
		_limb(c, LEG, side, 0.0, to, grow, 0.005 if woman else 0.012, 1.0, 0.022)
	if to < 1.0:
		for side: float in [-1.0, 1.0]:
			c.bone = Avatar.HIPS
	add(c)
	for side: float in [-1.0, 1.0]:
		var end := _thick(_leg_thick, to) + grow + (0.005 if woman else 0.012)
		_cuff(LEG, side, to - 0.02, end - 0.002, 0.036, Avatar.SEAM)
	# Pockets: a curved line of thread in front, a patch behind.
	var thread := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var last := Vector3.ZERO
		for i in 6:
			var x := side * lerpf(0.062, 0.112, i / 5.0)
			var y := 0.912 - 0.052 * pow(i / 5.0, 2.0)
			var next := Vector3(x, y, c.front(x, y) + 0.001)
			if i:
				thread.capsule((last + next) / 2.0, 0.0016, last.distance_to(next) + 0.003, ANY, _toward(next - last), 5)
			last = next
	add_kit(thread, Avatar.THREAD, Avatar.HIPS)


func _toward(way: Vector3) -> Vector3:
	return Quaternion(Vector3.UP, way.normalized()).get_euler()


func _belt(woman: bool, tag: int, y := 0.945, buckle := true) -> void:
	var size := Vector2(0.111, 0.083) if woman else Vector2(0.127, 0.088)
	add_kit(band(Vector3(0, y, -0.001), Vector3.UP, size, 0.0085, 0.03, 36), tag, Avatar.HIPS)
	if buckle:
		var kit := MeshKit.new()
		kit.box(Vector3(0, y, size.y + 0.0085), Vector3(0.036, 0.029, 0.006), ANY)
		add_kit(kit, Avatar.METAL, Avatar.HIPS)


func _buttons(c: Sculpt, ys: Array, tag: int, size := 0.0135, x := 0.0) -> void:
	var kit := MeshKit.new()
	for y: float in ys:
		kit.ball(Vector3(x, y, c.front(x, y) + 0.001), Vector3(size, size, size * 0.55), ANY, 10)
	add_kit(kit, tag, Avatar.SPINE)


## A collar that lies on the shoulders, open in front.
func _collar(c: Sculpt, tag: int, round := false, neck := 1.0) -> void:
	add_kit(band(Vector3(0, 1.274, -0.01), Vector3(0, 1, 0.22), Vector2(0.053, 0.052) * neck, 0.007, 0.03), tag, Avatar.SPINE)
	for side: float in [-1.0, 1.0]:
		var lie := func(u: float, v: float) -> Vector3:
			var turn := lerpf(0.1, PI, u)
			var wide := lerpf(0.056, 0.036, smoothstep(0.0, 0.5, u)) if not round else (0.05 if neck > 1.0 else 0.042) * pow(sin(minf(u * 5.0 + 0.35, 1.0) * PI / 2.0), 0.7)
			var out := 0.056 * neck + wide * v
			var lean := (0.4 * v * (1.0 - smoothstep(0.0, 0.3, u))) if not round else 0.12 * v
			var p := Vector3.ZERO
			while true:
				p = Vector3(side * sin(turn + lean) * out, 1.33, cos(turn + lean * 0.6) * out * 0.92 - 0.01)
				while p.y > 1.19 and c.field(p) > 0.0007:
					p.y -= maxf(c.field(p) * 0.7, 0.0007)
				if p.y > 1.215 or out < 0.05 * neck or u < 0.3:
					break
				out -= 0.002  # do not hang down the back
			return p + Vector3(side * sin(turn) * 0.35, 0.8, maxf(cos(turn), 0.0) * 0.8).normalized() * (0.007 + 0.005 * sin(v * PI))
		add_kit(sheet(26, 5, lie), tag, Avatar.SPINE)


func _skirt_kit(woman: bool, top: float, hem: float, wide: float, folds: int, deep: float) -> Array:
	var waist := Vector2(0.104, 0.08) if woman else Vector2(0.126, 0.088)
	var place := func(u: float, v: float, extra := 0.0) -> Vector3:
		var a := u * TAU
		var open := smoothstep(0.0, 0.34, v) * 0.42 + v * 0.58
		var fold := cos(a * folds) * deep * v
		var r := Vector2(lerpf(waist.x, wide, open), lerpf(waist.y, wide * 0.92, open)) + Vector2.ONE * (fold + extra)
		return Vector3(sin(a) * r.x, lerpf(top, hem, v) + 0.004 * cos(a * folds) * v, cos(a) * r.y - 0.004)
	var cloth := sheet(folds * 6, 8, func(u: float, v: float) -> Vector3: return place.call(u, v))
	var trim := sheet(folds * 6, 1, func(u: float, v: float) -> Vector3: return place.call(u, lerpf(0.9, 1.012, v), 0.0025))
	return [cloth, trim]


func body(who: String, outfit: String) -> void:
	start_over()
	_build(who)
	var woman := who == "woman"
	var neck := 1.0 if woman else 1.16  # collars are wider around a man's neck
	var c := clay(0.0125, Avatar.SHIRT)
	match outfit:
		"overalls":
			_skin(woman, 0.5, 2.0)
			_top(c, woman, 0.62, 0.011, false)
			add_kit(band(Vector3(0, 1.272, -0.01), Vector3(0, 1, 0.22), Vector2(0.054, 0.053) * neck, 0.007, 0.016), Avatar.TRIM, Avatar.SPINE)
			_trousers(woman, 1.86, 0.012)
			_bib(woman)
		"jeans":
			_skin(woman, 1.6, 2.0)
			_top(c, woman, 1.88, 0.009, true)
			_collar(c, Avatar.TRIM, false, neck)
			var strip := clay(0.008, Avatar.TRIM, Avatar.SPINE)
			for i in 12:
				var y := 0.88 + i * 0.0335
				var next := y + 0.0335
				strip.limb(Vector3(0, y, c.front(0, y) - 0.007), Vector3(0, next, c.front(0, next) - 0.007), 0.0115, 0.0115, ANY, 0.004)
			add(strip)
			_buttons(c, [0.9, 0.965, 1.03, 1.095, 1.16, 1.22], Avatar.WHITE)
			_pocket(c, Vector2(0.07, 1.135), Vector2(0.056, 0.06), Avatar.TRIM)
			_trousers(woman, 1.86, 0.012)
		"hoodie":
			_skin(woman, 1.6, 2.0)
			c.puff = 0.006
			_top(c, woman, 1.84, 0.014, true)
			# The hood lies on the back; the pouch is in front.
			var hood := clay(0.0115, Avatar.SHIRT, Avatar.SPINE)
			for i in 11:
				var a := lerpf(-2.95, 2.95, i / 10.0)
				var b := lerpf(-2.95, 2.95, (i + 1) / 10.0)
				if i < 10:
					var p := Vector3(sin(a) * 0.078, 1.266 + 0.014 * cos(a), -cos(a) * 0.07 - 0.008)
					var q := Vector3(sin(b) * 0.078, 1.266 + 0.014 * cos(b), -cos(b) * 0.07 - 0.008)
					hood.limb(p, q, 0.016 + 0.007 * (1.0 + cos(a)), 0.016 + 0.007 * (1.0 + cos(b)), ANY, 0.01)
			hood.ball(Vector3(0, 1.215, -0.104), Vector3(0.17, 0.13, 0.06), ANY, 0.03)
			add(hood)
			var pouch := clay(0.0085, Avatar.TRIM, Avatar.SPINE)
			for x in 9:
				for y in 4:
					var at := Vector2((x - 4) * (0.019 - 0.003 * y / 3.0), 0.93 + y * 0.022)
					pouch.ball(Vector3(at.x, at.y, c.front(at.x, at.y) - 0.001), Vector3(0.034, 0.034, 0.016), ANY, 0.012)
			add(pouch)
			var cords := MeshKit.new()
			for side: float in [-1.0, 1.0]:
				var from := Vector3(side * 0.026, 1.236, c.front(side * 0.026, 1.236) + 0.006)
				var to := Vector3(side * 0.03, 1.145, c.front(side * 0.03, 1.145) + 0.004)
				cords.capsule((from + to) / 2.0, 0.0034, from.distance_to(to), ANY, _toward(to - from), 7)
				cords.ball(to, Vector3(0.0105, 0.016, 0.0105), ANY, 8)
			add_kit(cords, Avatar.WHITE, Avatar.SPINE)
			_trousers(woman, 1.86, 0.012)
		"shorts":
			_skin(woman, 0.3, 0.4)
			_top(c, woman, 0.6, 0.012, true)
			add_kit(band(Vector3(0, 1.268, -0.01), Vector3(0, 1, 0.26), Vector2(0.058, 0.056) * neck, 0.007, 0.018), Avatar.TRIM, Avatar.SPINE)
			_trousers(woman, 0.8, 0.014)
		"skirt", "dress":
			var gown := outfit == "dress"
			_skin(woman, 0.2, 0.3)
			_torso(c, woman)
			c.floor_y = 0.95
			for side: float in [-1.0, 1.0]:
				c.bone = Avatar.ARM_L if side > 0.0 else Avatar.ARM_R
				c.ball(_on(_arm, 0.2, side) + Vector3(side * 0.006, 0.0, 0), Vector3(0.115, 0.135, 0.12) * (0.82 if woman else 1.18), ANY, 0.022, Vector3(0, 0, side * 0.35))
			add(c)
			for side: float in [-1.0, 1.0]:
				_cuff(_arm, side, 0.44, 0.0375 if woman else 0.053, 0.02, Avatar.TRIM)
			_collar(c, Avatar.WHITE if gown else Avatar.TRIM, true, neck)
			_buttons(c, [1.075, 1.12, 1.165, 1.205], Avatar.WHITE if not gown else Avatar.METAL, 0.012)
			var made: Array = _skirt_kit(woman, 0.965, 0.47 if gown else 0.56, 0.232 if gown else 0.205, 9 if gown else 14, 0.013 if gown else 0.0085)
			add_kit(made[0], Avatar.SHIRT if gown else Avatar.PANTS, 0, true)
			add_kit(made[1], Avatar.WHITE if gown else Avatar.SEAM, 0, true)
			if gown:
				add_kit(band(Vector3(0, 0.966, -0.001), Vector3.UP, Vector2(0.103, 0.079) if woman else Vector2(0.127, 0.088), 0.008, 0.034, 36), Avatar.ACCENT, Avatar.HIPS)
				_bow(Vector3(0, 0.966, -0.1), 1.0, Avatar.ACCENT, Avatar.HIPS, PI)
			else:
				_belt(woman, Avatar.ACCENT, 0.962)
	save("%s_%s" % [who, outfit], 8000)


## A shirt: the torso with sleeves down to `to`. Worn over the trousers it has a hem of its own.
func _top(c: Sculpt, woman: bool, to: float, grow: float, over: bool, cuff := Avatar.TRIM) -> void:
	_torso(c, woman)
	if over:
		c.bone = Avatar.HIPS
		c.ball(Vector3(0, 0.9, -0.004), Vector3(0.336, 0.24, 0.232) if woman else Vector3(0.288, 0.24, 0.202), ANY, 0.06)
	for side: float in [-1.0, 1.0]:
		_limb(c, _arm, side, 0.0, to, grow, 0.004)
	if over:
		c.clip = AABB(Vector3(-0.5, 0.868, -0.5), Vector3(1, 1, 1)) if to < 1.0 else AABB()
	add(_open_below(c, 0.868) if over else c)
	for side: float in [-1.0, 1.0]:
		_cuff(_arm, side, to - 0.03, _thick(_arm_thick, to) + grow + 0.0055 + c.puff, 0.026 if to < 1.0 else 0.034, cuff)
	if over:
		add_kit(_hem_band(c, 0.873), cuff, Avatar.HIPS)


## Cuts the body off at a height, but not the sleeves, which may hang lower.
func _open_below(c: Sculpt, y: float) -> Sculpt:
	c.floor_y = y
	return c


## A band that follows the shape at this height.
func _hem_band(c: Sculpt, y: float) -> MeshKit:
	var reach := func(a: float) -> float:
		var way := Vector3(sin(a), 0, cos(a))
		var r := 0.05  # from the inside, or it would find the sleeves
		while r < 0.22 and c.field(Vector3(0, y + 0.006, 0) + way * r) < 0.0:
			r += 0.0015
		return r
	var list: Array = range(48).map(func(i: int) -> float: return reach.call(TAU * i / 48.0))
	return _tube_kit(48, 6, func(u: float, v: float) -> Vector3:
		var i := fposmod(u, 1.0) * 48.0
		var r := lerpf(list[int(i) % 48], list[(int(i) + 1) % 48], i - int(i)) + cos(v * TAU) * 0.0055
		return Vector3(sin(u * TAU) * r, y + sin(v * TAU) * 0.011, cos(u * TAU) * r))


func _pocket(c: Sculpt, middle: Vector2, size: Vector2, tag: int) -> void:
	var kit := clay(0.0075, tag, Avatar.SPINE)
	for x in 5:
		for y in 5:
			var at := middle + Vector2((x / 4.0 - 0.5) * size.x, (y / 4.0 - 0.5) * size.y) * 0.72
			if y == 0 and x in [0, 4]:
				continue
			kit.ball(Vector3(at.x, at.y, c.front(at.x, at.y)), Vector3(size.x * 0.32, size.y * 0.32, 0.011), ANY, 0.006)
	add(kit)


func _bow(at: Vector3, big: float, tag: int, bone: int, turn := 0.0, tails := true) -> void:
	var c := clay(0.0075 * big, tag, bone)
	var way := Basis(Vector3.UP, turn)
	c.ball(at, Vector3(0.024, 0.03, 0.024) * big, ANY, 0.0)
	for side: float in [-1.0, 1.0]:
		c.ball(at + way * Vector3(side * 0.034, 0.006, 0) * big, Vector3(0.056, 0.046, 0.022) * big, ANY, 0.004 * big, Vector3(0, turn, side * 0.35))
		c.ball(at + way * Vector3(side * 0.05, 0.012, 0) * big, Vector3(0.026, 0.056, 0.024) * big, ANY, 0.01 * big, Vector3(0, turn, side * 0.2))
		if tails:
			c.limb(at + way * Vector3(side * 0.006, -0.01, 0) * big, at + way * Vector3(side * 0.03, -0.075, 0.004) * big, 0.007 * big, 0.013 * big, ANY, 0.003)
	add(c)


## The front of overalls, with straps over the shoulders.
func _bib(woman: bool) -> void:
	var wide := 0.08 if woman else 0.104
	for cut: Array in [
			[AABB(Vector3(-wide, 0.93, 0.0), Vector3(wide * 2.0, 0.215, 0.3)), 0.012, Avatar.PANTS],
			[AABB(Vector3(-wide, 1.125, 0.0), Vector3(wide * 2.0, 0.022, 0.3)), 0.0155, Avatar.SEAM],
			[AABB(Vector3(-wide, 0.93, -0.3), Vector3(wide * 2.0, 0.09, 0.3)), 0.012, Avatar.PANTS],
			[AABB(Vector3(wide - 0.036, 1.13, 0.0), Vector3(0.03, 0.3, 0.3)), 0.0135, Avatar.PANTS], [AABB(Vector3(-wide + 0.006, 1.13, 0.0), Vector3(0.03, 0.3, 0.3)), 0.0135, Avatar.PANTS],
			[AABB(Vector3(wide - 0.036, 1.0, -0.3), Vector3(0.03, 0.4, 0.3)), 0.0135, Avatar.PANTS], [AABB(Vector3(-wide + 0.006, 1.0, -0.3), Vector3(0.03, 0.4, 0.3)), 0.0135, Avatar.PANTS]]:
		var c := clay(0.0115, cut[2])
		_torso(c, woman)
		c.puff = cut[1]
		c.clip = cut[0]
		add(c)
	var shape := clay(0.012)
	_torso(shape, woman)
	shape.puff = 0.0125
	_pocket(shape, Vector2(0, 1.05), Vector2(0.092, 0.07), Avatar.SEAM)
	var kit := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var x := side * (wide - 0.021)
		kit.ball(Vector3(x, 1.136, shape.front(x, 1.136) + 0.005), Vector3(0.021, 0.021, 0.011), ANY, 12)
	add_kit(kit, Avatar.METAL, Avatar.SPINE)
	var thread := MeshKit.new()
	for i in 9:
		var x := (i - 4) * 0.0095
		thread.box(Vector3(x, 1.078, shape.front(x, 1.078) + 0.0065), Vector3(0.0055, 0.0022, 0.002), ANY)
	add_kit(thread, Avatar.THREAD, Avatar.SPINE)
	_belt(woman, Avatar.SEAM, 0.938, false)


# ---------------------------------------------------------------- shoes

const FOOT_X := 0.0925

func shoes(kind: String) -> void:
	start_over()
	for side: float in [-1.0, 1.0]:
		var x := side * FOOT_X
		var bone := Avatar.SHIN_L if side > 0.0 else Avatar.SHIN_R
		var out := side * 0.006
		var upper := clay(0.0085, Avatar.SHOE, bone)
		var sole := func(wide: float, high: float, tag: int, heel := 0.0) -> void:
			var c := clay(0.0085, tag, bone)
			c.limb(Vector3(x, 0.02, -0.045), Vector3(x + out, 0.02, 0.02), 0.042 * wide, 0.044 * wide, ANY, 0.03)
			c.limb(Vector3(x + out, 0.02, 0.02), Vector3(x + out, 0.02, 0.105), 0.044 * wide, 0.049 * wide, ANY, 0.03)
			c.clip = AABB(Vector3(-0.4, 0.0, -0.3), Vector3(0.8, high, 0.6))
			add(c)
			if heel > 0.0:
				c = clay(0.0085, tag, bone)
				c.limb(Vector3(x, 0.02, -0.045), Vector3(x, 0.02, -0.03), 0.043 * wide, 0.043 * wide, ANY, 0.0)
				c.clip = AABB(Vector3(-0.4, 0.0, -0.3), Vector3(0.8, heel, 0.6))
				add(c)
		match kind:
			"boots":
				upper.limb(Vector3(x, 0.05, -0.04), Vector3(x + out, 0.046, 0.095), 0.045, 0.047, ANY, 0.03)
				upper.ball(Vector3(x + out, 0.05, 0.1), Vector3(0.108, 0.08, 0.12), ANY, 0.03)
				upper.limb(Vector3(x, 0.08, -0.022), Vector3(x, 0.215, -0.014), 0.05, 0.054, ANY, 0.04, false, true)
				upper.clip = AABB(Vector3(-0.4, 0.014, -0.3), Vector3(0.8, 0.6, 0.6))
				add(upper)
				sole.call(1.08, 0.02, Avatar.SOLE, 0.034)
				add_kit(band(Vector3(x, 0.21, -0.014), Vector3.UP, Vector2(0.053, 0.053), 0.007, 0.024, 22), Avatar.SOLE, bone)
				add_kit(band(Vector3(x, 0.105, -0.016), Vector3(0, 1, 0.35), Vector2(0.05, 0.056), 0.004, 0.016, 22), Avatar.SOLE, bone)
				var buckle := MeshKit.new()
				buckle.ring(Vector3(x + side * 0.054, 0.105, -0.01), 0.0115, 0.003, ANY, Vector3(0, 0, PI / 2.0), 12)
				add_kit(buckle, Avatar.METAL, bone)
			"sneakers":
				upper.limb(Vector3(x, 0.05, -0.044), Vector3(x + out, 0.044, 0.08), 0.043, 0.042, ANY, 0.03)
				upper.limb(Vector3(x, 0.05, -0.03), Vector3(x, 0.112, -0.02), 0.045, 0.044, ANY, 0.03, false, true)
				upper.clip = AABB(Vector3(-0.4, 0.02, -0.3), Vector3(0.8, 0.4, 0.6))
				add(upper)
				var toe := clay(0.0085, Avatar.WHITE, bone)
				toe.ball(Vector3(x + out, 0.034, 0.108), Vector3(0.099, 0.078, 0.092), ANY, 0.0)
				toe.clip = AABB(Vector3(-0.4, 0.02, 0.092), Vector3(0.8, 0.3, 0.3))
				add(toe)
				sole.call(1.12, 0.029, Avatar.WHITE)
				add_kit(band(Vector3(x, 0.11, -0.02), Vector3(0, 1, -0.15), Vector2(0.044, 0.045), 0.006, 0.013, 22), Avatar.WHITE, bone)
				# Socks, laces and a stripe along the side.
				var sock := clay(0.0095, Avatar.WHITE, bone)
				sock.limb(Vector3(x, 0.08, -0.014), Vector3(x, 0.16, -0.012), 0.043, 0.0465, ANY, 0.0, false, true)
				add(sock)
				add_kit(band(Vector3(x, 0.156, -0.012), Vector3.UP, Vector2(0.0445, 0.0445), 0.005, 0.02, 20), Avatar.WHITE, bone)
				var laces := MeshKit.new()
				for i in 4:
					var z := 0.032 + i * 0.0155
					var y := 0.13
					while upper.field(Vector3(x + out, y, z)) > 0.0:
						y -= 0.001
					for tilt: float in [-0.35, 0.35]:
						laces.capsule(Vector3(x + out, y + 0.0015, z), 0.0034, 0.05, ANY, Vector3(0, tilt, PI / 2.0), 6)
				add_kit(laces, Avatar.WHITE, bone)
				var stripe := MeshKit.new()
				for way: float in [-1.0, 1.0]:
					for i in 2:
						var z := -0.012 + i * 0.02
						var at := Vector3(x + way * 0.06, 0.058, z)
						while upper.field(at) > 0.0:
							at.x -= way * 0.001
						stripe.capsule(at, 0.0042, 0.05, ANY, Vector3(0.45, 0, way * 0.32), 6)
				add_kit(stripe, Avatar.ACCENT, bone)
			"flats", "sandals":
				var foot := clay(0.0085, Avatar.SKIN, bone)
				foot.limb(Vector3(x, 0.055, -0.04), Vector3(x + out, 0.043, 0.075), 0.036, 0.034, ANY, 0.03)
				foot.limb(Vector3(x, 0.06, -0.018), Vector3(x, 0.12, -0.012), 0.036, 0.034, ANY, 0.03)
				if kind == "sandals":
					for i in 5:
						var toe_x := x + out + side * (i - 2.0) * 0.0142
						foot.limb(Vector3(toe_x, 0.04, 0.085), Vector3(toe_x + side * 0.001 * (i - 2), 0.033, 0.134 - 0.0055 * i), 0.0095, 0.0115 if i == 0 else 0.0085, ANY, 0.003)
				add(foot)
				if kind == "flats":
					upper.limb(Vector3(x, 0.042, -0.046), Vector3(x + out, 0.036, 0.085), 0.041, 0.044, ANY, 0.03)
					upper.ball(Vector3(x + out, 0.036, 0.098), Vector3(0.096, 0.064, 0.09), ANY, 0.03)
					upper.clip = AABB(Vector3(-0.4, 0.012, -0.3), Vector3(0.8, 0.044, 0.6))
					add(upper)
					sole.call(1.03, 0.016, Avatar.SOLE, 0.024)
					add_kit(band(Vector3(x, 0.098, -0.012), Vector3(0, 1, 0.22), Vector2(0.034, 0.036), 0.004, 0.012, 22), Avatar.SHOE, bone)
					_bow(Vector3(x + out, 0.064, 0.108), 0.52, Avatar.SHOE, bone, 0.0, false)
				else:
					sole.call(1.06, 0.02, Avatar.SOLE)
					var straps := clay(0.0085, Avatar.SHOE, bone)
					straps.limb(Vector3(x, 0.055, -0.04), Vector3(x + out, 0.043, 0.075), 0.036, 0.034, ANY, 0.03)
					straps.puff = 0.0055
					straps.clip = AABB(Vector3(-0.4, 0.014, 0.044), Vector3(0.8, 0.2, 0.024))
					add(straps)
					add_kit(band(Vector3(x, 0.093, -0.014), Vector3(0, 1, 0.2), Vector2(0.036, 0.039), 0.004, 0.014, 22), Avatar.SHOE, bone)
	save("shoes_" + kind, 3600)


# ---------------------------------------------------------------- heads

func _skull(c: Sculpt, woman: bool) -> void:
	c.ball(Vector3(0, 1.55, -0.004), Vector3(0.296, 0.3, 0.3), ANY, 0.05)
	c.ball(Vector3(0, 1.468, 0.03), Vector3(0.2 if woman else 0.244, 0.2, 0.2), ANY, 0.06)
	c.ball(Vector3(0, 1.388, 0.066), Vector3(0.074 if woman else 0.142, 0.054 if woman else 0.062, 0.076), ANY, 0.06)
	if not woman:  # a square jaw
		for side: float in [-1.0, 1.0]:
			c.ball(Vector3(side * 0.078, 1.418, 0.024), Vector3(0.07, 0.07, 0.11), ANY, 0.05)
	for side: float in [-1.0, 1.0]:
		c.ball(Vector3(side * 0.062, 1.468, 0.072), Vector3(0.106, 0.092, 0.09), ANY, 0.06)


func head(who: String) -> void:
	start_over()
	var woman := who == "woman"
	var c := clay(0.0098, Avatar.FACE, Avatar.HEAD)
	_skull(c, woman)
	var nose := c.front(0, 1.468)
	c.limb(Vector3(0, 1.505, nose - 0.012), Vector3(0, 1.47, nose + 0.001), 0.006, 0.0098 if woman else 0.0125, ANY, 0.018)
	for side: float in [-1.0, 1.0]:
		c.ball(Vector3(side * 0.01, 1.466, nose - 0.001), Vector3(0.015, 0.012, 0.016) if woman else Vector3(0.018, 0.014, 0.018), ANY, 0.008)
	add(c)
	for side: float in [-1.0, 1.0]:
		var ear := clay(0.0085, Avatar.SKIN, Avatar.HEAD)
		ear.ball(Vector3(side * 0.146, 1.498, -0.012), Vector3(0.028, 0.075, 0.052), ANY, 0.0, Vector3(0, side * -0.4, side * -0.14))
		ear.ball(Vector3(side * 0.142, 1.466, -0.004), Vector3(0.022, 0.03, 0.026), ANY, 0.012)
		add(ear)
	save("head_" + who, 3000)


## Paints eyes, brows, lips and make-up as masks, so that each can have any color.
func face(who: String) -> void:
	const SIZE := 512
	var woman := who == "woman"
	var masks: Array[Image] = []
	for i in 3:
		masks.append(Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8))
	var soft := Avatar.FACE_AREA.size.x / SIZE * 0.9
	var fill := func(d: float) -> float: return smoothstep(soft, -soft, d)
	var egg := func(p: Vector2, r: Vector2) -> float:
		var k := (p / r).length()
		return (k - 1.0) * minf(r.x, r.y) if k > 0.001 else -minf(r.x, r.y)
	var freckles: Array[Vector3] = []
	seed(4)
	for i in 26:
		freckles.append(Vector3(randf_range(0.012, 0.088), 1.478 + randf_range(-0.016, 0.02), randf_range(0.0012, 0.0022)))
	for py in SIZE:
		for px in SIZE:
			var at := Avatar.FACE_AREA.position + Vector2(px + 0.5, SIZE - py - 0.5) / SIZE * Avatar.FACE_AREA.size
			var side := signf(at.x)
			var x := absf(at.x)
			var p := Vector2(x - 0.063, at.y - 1.512)  # from the middle of the eye, x going out
			# The opening of the eye: an egg, a little flat below, with the outer corner higher.
			var q := Vector2(p.x, p.y - p.x * 0.1)
			var r := Vector2(0.0345, 0.0425 if woman else 0.0385)
			if q.y < 0.0:
				r.y *= 0.88
			var open: float = egg.call(q, r)
			var eye: float = fill.call(open)
			var i_at := p - Vector2(-0.0025, 0.0)
			var iris_size := Vector2(0.0265, 0.036 if woman else 0.0335)  # large, as in an anime
			var iris: float = fill.call(egg.call(i_at, iris_size))
			var pupil: float = fill.call(egg.call(i_at, iris_size * 0.5))
			var rim := smoothstep(0.62, 1.0, (i_at / iris_size).length())
			var shade := clampf(maxf(rim * 0.8, smoothstep(-0.012, 0.024, i_at.y) * 0.62), 0.0, 1.0)
			# The same light in both eyes.
			var shine_at := Vector2(p.x * side, p.y)
			var shine: float = maxf(fill.call(egg.call(shine_at - Vector2(-0.0085, 0.0135), Vector2(0.0082, 0.0102))), 0.8 * fill.call(egg.call(shine_at - Vector2(0.0095, -0.0155), Vector2(0.0045, 0.0052))))
			# The lash line grows thicker toward the outer corner.
			var out := clampf((p.x + 0.032) / 0.064, 0.0, 1.0)
			var heavy := lerpf(0.0022, 0.0056 if woman else 0.0044, out)
			var above := smoothstep(-0.006, 0.006, q.y - 0.004)
			var lash: float = fill.call(absf(open - heavy * 0.5) - heavy) * above
			var tip := Vector2(0.034, 0.011)
			if woman:
				lash = maxf(lash, fill.call(_wedge(p, Vector2(0.026, 0.017), tip + Vector2(0.006, 0.008), 0.0036)))
			# Make-up: long lashes and a wing.
			var glam := 0.0
			for l: Array in [[0.98, 0.0165], [0.72, 0.0155], [0.44, 0.0135], [0.12, 0.011]]:
				var a: float = l[0] * 1.15
				var root := Vector2(sin(a) * r.x, cos(a) * r.y + sin(a) * r.x * 0.1) * 1.04
				var way := Vector2(sin(a + 0.32), cos(a + 0.32))
				glam = maxf(glam, fill.call(_wedge(p, root, root + way * l[1], 0.0026)))
			glam = maxf(glam, fill.call(_wedge(p, Vector2(0.022, 0.018), Vector2(0.047, 0.021), 0.0046)))
			glam = maxf(glam, fill.call(absf(open - heavy) - heavy * 1.25) * above)
			var under: float = fill.call(absf(open - 0.0006) - 0.0007) * smoothstep(0.004, -0.012, q.y) * 0.55
			# Eye shadow: from the lashes up to the crease, softly out toward the temple.
			var lid: float = egg.call(q - Vector2(0.003, 0.008), Vector2(0.044, 0.05))
			var shadow := smoothstep(0.004, -0.011, lid) * smoothstep(-0.004, 0.012, q.y) * (1.0 - eye)
			var crease: float = fill.call(absf(egg.call(q - Vector2(0.001, 0.006), Vector2(0.037, 0.0455 if woman else 0.042))) - 0.0009) * smoothstep(0.012, 0.022, q.y) * 0.5
			# Brow.
			var brow_y := 1.5795 + 0.0125 * (1.0 - pow((x - 0.07) / 0.036, 2.0)) if x > 0.07 else 1.5825 + 0.0095 * (1.0 - pow((x - 0.07) / 0.062, 2.0))
			var brow_thick := (0.0036 if woman else 0.0062) * smoothstep(0.112, 0.06, x) * lerpf(0.35, 1.0, smoothstep(0.024, 0.05, x))
			var brow: float = fill.call(absf(at.y - brow_y) - brow_thick) * smoothstep(0.022, 0.03, x) * smoothstep(0.108, 0.1, x)
			# Mouth: a gentle smile.
			var half := 0.034 if woman else 0.037
			var m := x / half
			var line_y := 1.4235 + 0.0085 * m * m
			var full := 1.0 if woman else 0.62
			var upper := (0.0072 - 0.0022 * exp(-pow(x / 0.0055, 2.0))) * sqrt(maxf(0.0, 1.0 - m * m)) * full
			var lower := 0.0098 * pow(maxf(0.0, 1.0 - m * m), 0.75) * full
			var lips: float = smoothstep(soft, -soft, at.y - line_y - upper) * smoothstep(soft, -soft, line_y - lower - at.y) * float(m < 1.0)
			var line: float = fill.call(absf(at.y - line_y) - 0.0011 * smoothstep(1.12, 0.7, m)) * float(m < 1.12)
			var glow: float = fill.call(egg.call(Vector2(at.x + 0.006, at.y - (1.4235 - 0.0052 * full)), Vector2(0.009, 0.0016))) * 0.4 * (1.0 if woman else 0.0)
			line = maxf(line, 0.35 * exp(-pow((at.y - 1.4585) / 0.0028, 2.0)) * smoothstep(0.013, 0.004, x))  # below the nose
			var blush := exp(-(Vector2(x - 0.09, at.y - 1.463) / Vector2(0.026, 0.019)).length_squared())
			var spots := 0.0
			for f in freckles:
				spots = maxf(spots, fill.call(Vector2(x + 0.004 * side * sin(f.y * 900.0), at.y).distance_to(Vector2(f.x, f.y)) - f.z))
			masks[0].set_pixel(px, py, Color(eye, iris * eye, maxf(pupil * eye, lash), maxf(shine * eye, 0.0)))
			masks[1].set_pixel(px, py, Color(lips, blush, shadow, brow))
			masks[2].set_pixel(px, py, Color(maxf(maxf(line, crease), under), maxf(glam, 0.0), maxf(spots, 0.0), maxf(shade * iris * eye, glow)))
	# One below the other; the game puts them in a texture with three layers.
	var all := Image.create_empty(SIZE, SIZE * 3, false, Image.FORMAT_RGBA8)
	for i in 3:
		all.blit_rect(masks[i], Rect2i(0, 0, SIZE, SIZE), Vector2i(0, SIZE * i))
	ResourceSaver.save(all, "res://art/people/face_%s.res" % who, ResourceSaver.FLAG_COMPRESS)
	print("face_", who)


## Distance to a thorn from a to b, wide at a.
func _wedge(p: Vector2, a: Vector2, b: Vector2, wide: float) -> float:
	var t := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
	return p.distance_to(a.lerp(b, t)) - wide * (1.0 - t)


# ---------------------------------------------------------------- hair

## Where the hair lies on the head: a = 0 is the forehead and goes around to the left ear, up is 0 at the ears and 1 on top.
func _scalp(a: float, up: float, off := 0.0) -> Vector3:
	var high := up * PI / 2.0
	return Vector3(0, 1.57, -0.018) + Vector3(sin(a) * cos(high) * (0.158 + off), sin(high) * (0.152 + off), cos(a) * cos(high) * (0.156 + off))


func hair(style: String) -> void:
	start_over()
	var c := clay(0.0105, Avatar.HAIR, Avatar.HEAD)
	if style in ["crew", "undercut", "topknot"]:  # cut close to the head
		c.ball(Vector3(0, 1.576, -0.02), Vector3(0.31, 0.298, 0.306), ANY, 0.02)
		c.ball(Vector3(0, 1.525, -0.056), Vector3(0.284, 0.19, 0.204), ANY, 0.05)
	else:
		c.ball(Vector3(0, 1.578, -0.026), Vector3(0.32, 0.306, 0.318), ANY, 0.02)
		c.ball(Vector3(0, 1.515, -0.062), Vector3(0.286, 0.22, 0.216), ANY, 0.05)
	var part := Vector3(0.045, 1.728, 0.035)  # where a side parting starts
	match style:
		"short":
			for i in 9:  # a fringe brushed to one side
				var t := i / 8.0
				var a := lerpf(-1.05, 0.95, t)
				_lock(c, [_scalp(0.6, 0.86, 0.004), _scalp(a * 0.7 + 0.2, 0.68, 0.022), _scalp(a - 0.05, 0.42, 0.024), _scalp(a - 0.26, 0.27 + 0.07 * (i % 2), 0.012)], 0.027, 0.6, 0.3, 0.004, 11)
			for i in 11:  # short layers around the back
				var a := lerpf(1.35, TAU - 1.35, i / 10.0)
				_lock(c, [_scalp(a, 0.75, 0.0), _scalp(a, 0.35, 0.002), _scalp(a, -0.12 - 0.05 * (i % 2), -0.006), _scalp(a, -0.42, -0.024)], 0.026, 0.7, 0.2, 0.004)
			for i in 7:
				var a := TAU * i / 7.0
				_lock(c, [_scalp(a, 0.98, 0.004), _scalp(a + 0.4, 0.8, 0.012), _scalp(a + 0.7, 0.5, 0.012)], 0.028, 0.6, 0.25, 0.004)
			_sideburns(c, 0.05)
		"crew":
			seed(3)
			for i in 90:  # short tufts, longer on top
				var up := 1.0 - (i + 0.5) / 90.0 * 0.72
				var a := i * 2.39996
				var at := _scalp(a, asin(up) / (PI / 2.0), -0.004)
				var out := (at - Vector3(0, 1.57, -0.018)).normalized()
				c.limb(at, at + (out + Vector3(0, 0.3, 0.35)) * (0.008 + 0.016 * smoothstep(0.45, 0.8, up)), 0.02, 0.009 + randf() * 0.004, ANY, 0.004)
			_sideburns(c, 0.035)
		"parted":
			for i in 9:  # combed over from a parting on the left
				var z := 0.104 - i * 0.026
				var y := 1.722 - 2.2 * z * z
				var lift := 0.022 * smoothstep(5.0, 0.0, i)
				_lock(c, [Vector3(0.072, y - 0.014, z), Vector3(0.018, y + 0.016 + lift, z + 0.022 * smoothstep(4.0, 0.0, i)), Vector3(-0.066, y - 0.004 + lift, z + 0.018 * smoothstep(4.0, 0.0, i)), Vector3(-0.136, y - 0.07, z * 0.8), Vector3(-0.158, y - 0.135, z * 0.7 - 0.012)], 0.03, 0.55, 0.35, 0.005, 12)
				_lock(c, [Vector3(0.074, y - 0.016, z), Vector3(0.116, y - 0.034, z * 0.92), Vector3(0.146, y - 0.085, z * 0.8 - 0.004), Vector3(0.15, y - 0.13, z * 0.7 - 0.012)], 0.031, 0.8, 0.4, 0.008, 9)
			_short_back(c)
			_sideburns(c, 0.05)
		"spiky":
			seed(11)
			for i in 58:
				var up := 1.0 - (i + 0.5) / 58.0 * 0.86
				var a := i * 2.39996
				var at := _scalp(a, asin(up) / (PI / 2.0), -0.006)
				var out := (at - Vector3(0, 1.55, -0.018)).normalized()
				var long := lerpf(0.034, 0.082, smoothstep(0.3, 0.9, up)) * randf_range(0.85, 1.15)
				_lock(c, [at, at + out * long * 0.55 + Vector3(0, 0.004, 0), at + (out + Vector3(0.12, 0.3, 0.22)) * long], 0.03, 0.95, 0.22, 0.005, 5)
			_short_back(c)
			_sideburns(c, 0.045)
		"undercut":
			for i in 10:  # long on top, thrown to one side; the rest is cropped
				var z := 0.1 - i * 0.022
				var y := 1.712 - 1.9 * z * z
				_lock(c, [Vector3(0.088, y - 0.02, z), Vector3(0.05, y + 0.034, z + 0.024), Vector3(-0.034, y + 0.05, z + 0.03 - i * 0.004), Vector3(-0.122, y + 0.004, z + 0.012), Vector3(-0.163, y - 0.055 - 0.012 * (i % 2), z * 0.86 + 0.004)], 0.034, 0.6, 0.35, 0.006, 12)
			_sideburns(c, 0.03)
		"topknot":
			var tie := Vector3(0, 1.728, -0.112)
			for i in 15:  # everything on top combed back
				var a := lerpf(-1.75, 1.75, i / 14.0)
				_lock(c, [_scalp(a, 0.38 if absf(a) < 1.0 else 0.32, -0.004), _scalp(a, 0.6, 0.006), _scalp(a * 1.1, 0.82, 0.008).lerp(tie, 0.2), tie], 0.027, 0.5, 0.6, 0.005)
			for i in 8:
				var a := TAU * i / 8.0
				var up := tie + Vector3(0, 0.03, -0.014)
				_lock(c, [up + Vector3(sin(a) * 0.03, -0.024, cos(a) * 0.03), up + Vector3(sin(a + 0.5) * 0.046, 0.004, cos(a + 0.5) * 0.046), up + Vector3(sin(a + 1.1) * 0.028, 0.029, cos(a + 1.1) * 0.028), up + Vector3(0, 0.032, 0)], 0.019, 0.8, 0.5, 0.004)
			_sideburns(c, 0.05)
		"locks":
			seed(5)
			for ring: Array in [[13, 1.3, 0.52, 1.39], [15, 1.15, 0.75, 1.4], [9, 0.85, 0.93, 1.45]]:
				for i: int in ring[0]:
					var a := lerpf(ring[1], TAU - ring[1], float(i) / (ring[0] - 1))
					var s := sin(a)
					var z := cos(a)
					var low: float = ring[3] + randf_range(-0.03, 0.03)
					var out: float = 0.012 + 0.016 * ring[2]
					var points := [_scalp(a, ring[2], 0.0), _scalp(a, ring[2] * 0.45, out), _scalp(a, -0.02, out)]
					for k in 3:
						points.append(Vector3(s * (0.166 + out * 0.6), lerpf(1.5, low, k / 2.0), z * 0.15 - 0.03))
					_rope(c, points, 0.0165)
			for i in 9:  # the ones in front fall to the sides
				var side := -1.0 if i % 2 else 1.0
				var x := 0.02 + 0.03 * (i / 2)
				_rope(c, [Vector3(side * x * 0.5, 1.728 - 0.004 * i, 0.03), Vector3(side * (x + 0.02), 1.72 - x * 0.35, 0.102 - x * 0.3), Vector3(side * (0.118 + x * 0.2), 1.645, 0.09 - x * 0.35), Vector3(side * 0.158, 1.56, 0.052 - x * 0.35), Vector3(side * 0.165, 1.47 - 0.01 * i, 0.03 - x * 0.35)], 0.0165)
		"pixie":
			for i in 10:  # a long fringe to one side
				var t := i / 9.0
				var a := lerpf(0.85, -1.2, t)
				_lock(c, [_scalp(0.9, 0.8, 0.004), _scalp(lerpf(0.75, -0.5, t), 0.72, 0.022), _scalp(a, 0.42, 0.022), _scalp(a - 0.22, 0.16 - 0.1 * t + 0.05 * (i % 2), 0.012)], 0.028, 0.6, 0.3, 0.005, 12)
			for i in 13:
				var a := lerpf(1.2, TAU - 1.2, i / 12.0)
				_lock(c, [_scalp(a, 0.92, 0.002), _scalp(a, 0.5, 0.012), _scalp(a, 0.02, 0.008), _scalp(a, -0.36, -0.016), _scalp(a, -0.56 - 0.05 * (i % 2), -0.03)], 0.03, 0.6, 0.3, 0.005, 11)
			for side: float in [-1.0, 1.0]:  # wisps in front of the ears
				_lock(c, [Vector3(side * 0.142, 1.61, 0.056), Vector3(side * 0.152, 1.54, 0.052), Vector3(side * 0.144, 1.475, 0.062), Vector3(side * 0.13, 1.44, 0.07)], 0.018, 0.8, 0.25)
		"swept":
			for i in 8:  # combed up and back
				var x := lerpf(-0.1, 0.1, i / 7.0)
				_lock(c, [Vector3(x * 0.95, 1.652 - absf(x) * 0.25, 0.112 - absf(x) * 0.35), Vector3(x * 1.0, 1.735 - absf(x) * 0.3, 0.115 - absf(x) * 0.3), Vector3(x * 1.1 + 0.012, 1.772 - absf(x) * 0.35, 0.035), Vector3(x * 1.15 + 0.01, 1.735 - absf(x) * 0.25, -0.075), Vector3(x, 1.66, -0.15)], 0.03, 0.55, 0.25, 0.007, 12)
			for i in 11:
				var a := lerpf(1.25, TAU - 1.25, i / 10.0)
				_lock(c, [_scalp(a, 0.6, -0.002), _scalp(a, 0.25, 0.001), _scalp(a, -0.15, -0.003), _scalp(a, -0.42, -0.02)], 0.026, 0.7, 0.4)
			_sideburns(c, 0.055)
		"curly":
			seed(7)
			for i in 74:  # round curls, evenly spread
				var up := 1.0 - (i + 0.5) / 74.0 * 1.42
				var a := i * 2.39996
				var ahead := cos(a) * sqrt(maxf(0.0, 1.0 - up * up))
				if up < 0.32 and ahead > 0.5:
					continue
				if up < 0.0 and ahead > 0.12:
					continue
				var at := Vector3(0, 1.585, -0.03) + Vector3(sin(a) * sqrt(1.0 - up * up) * 0.176, up * 0.17, ahead * 0.176)
				c.ball(at, Vector3.ONE * randf_range(0.062, 0.08), ANY, 0.007)
			for i in 6:
				c.ball(_scalp(lerpf(-0.85, 0.85, i / 5.0), 0.36 + 0.06 * (i % 2), 0.018), Vector3.ONE * 0.058, ANY, 0.006)
		"bob":
			for i in 17:
				var a := lerpf(0.98, TAU - 0.98, i / 16.0)
				var s := sin(a)
				var z := cos(a)
				_lock(c, [_scalp(a, 0.95, 0.002), _scalp(a, 0.5, 0.012), _scalp(a, 0.0, 0.014), Vector3(s * 0.178, 1.46, z * 0.165 - 0.02), Vector3(s * 0.15, 1.385, z * 0.13 - 0.004)], 0.036, 0.6, 0.45, 0.008, 11)
			_fringe(c)
		"curls":
			for ring in 2:
				var many := 15 - ring * 4
				for i in many:
					var a := lerpf(1.0, TAU - 1.0, float(i) / (many - 1))
					var s := sin(a)
					var z := cos(a)
					var low := 1.2 + 0.025 * (i % 2) + ring * 0.09
					var last := Vector3.ZERO
					for k in 34:  # each lock turns like a spring
						var t := k / 33.0
						var at := _curve([_scalp(a, 0.9, 0.0), _scalp(a, 0.45, 0.012), _scalp(a, 0.0, 0.016 + ring * 0.01), Vector3(s * 0.186, 1.4, z * 0.16 - 0.03), Vector3(s * 0.178, low, z * 0.125 - 0.05 + maxf(z, 0.0) * 0.1)], t)
						var wide := 0.019 * smoothstep(0.12, 0.45, t)
						at += Vector3(sin(t * 29.0 + i * 2.0) * wide, 0, cos(t * 29.0 + i * 2.0) * wide)
						if k:
							c.limb(last, at, 0.0235, 0.0235 * lerpf(1.0, 0.7, smoothstep(0.8, 1.0, t)), ANY, 0.006)
						last = at
			_side_part(c, part)
		"halfup":
			_falling(c)
			var clasp := Vector3(0, 1.665, -0.182)
			for i in 14:  # the top half is tied at the back
				var a := lerpf(-2.0, 2.0, i / 13.0)
				_lock(c, [_scalp(a, 0.42 if absf(a) < 1.0 else 0.2, 0.002), _scalp(a, 0.62, 0.016), _scalp(a * 1.15, 0.72, 0.018).lerp(clasp, 0.3), clasp], 0.028, 0.5, 0.6, 0.006)
			for i in 5:
				_lock(c, [clasp, clasp + Vector3((i - 2) * 0.018, -0.05, -0.022), clasp + Vector3((i - 2) * 0.03, -0.17, -0.012), clasp + Vector3((i - 2) * 0.026, -0.3 - 0.02 * (i % 2), 0.0)], 0.027, 0.6, 0.35, 0.007, 11)
			for side: float in [-1.0, 1.0]:  # thin locks beside the face
				_lock(c, [_scalp(side * 0.7, 0.5, 0.012), _scalp(side * 0.95, 0.25, 0.016), Vector3(side * 0.152, 1.52, 0.064), Vector3(side * 0.15, 1.43, 0.076), Vector3(side * 0.13, 1.36, 0.082)], 0.017, 0.7, 0.25, 0.006, 12)
		"long", "wavy":
			for i in 17:
				var a := lerpf(0.98, TAU - 0.98, i / 16.0)
				var s := sin(a)
				var z := cos(a)
				var wave := 0.016 if style == "wavy" else 0.0
				var low := 1.13 + 0.03 * (i % 2) + 0.05 * maxf(0.0, z)
				var points := [_scalp(a, 0.95, 0.002), _scalp(a, 0.5, 0.012), _scalp(a, 0.0, 0.014)]
				for k in 5:
					var y := lerpf(1.45, low, k / 4.0)
					var ripple := sin(k * 2.2 + i) * wave
					points.append(Vector3(s * (0.172 - 0.006 * k + ripple), y, z * (0.15 - 0.012 * k) - 0.022 - 0.012 * k + ripple + (0.05 * k / 4.0 if z > 0.2 else 0.0)))
				_lock(c, points, 0.038, 0.55, 0.5, 0.008, 16)
			if style == "long":
				_middle_part(c)
			else:
				_side_part(c, part)
		_:
			# Combed back and tied.
			if style in ["bun", "sidebraid"]:
				_side_part(c, part)
			elif style == "ponytail":
				_fringe(c)
			else:
				_middle_part(c)
			var knot: Vector3 = {"ponytail": Vector3(0, 1.655, -0.18), "bun": Vector3(0, 1.725, -0.1), "braids": Vector3(0, 1.44, -0.13), "twinbuns": Vector3.ZERO, "sidebraid": Vector3(0.122, 1.43, -0.03)}[style]
			for i in 13:
				var a := lerpf(1.2, TAU - 1.2, i / 12.0)
				if style == "twinbuns":
					var side := signf(sin(a) + 0.01)
					_lock(c, [_scalp(a, -0.36, -0.02), _scalp(a, 0.0, 0.004), _scalp(a, 0.4, 0.006), Vector3(side * 0.108, 1.7, -0.035)], 0.028, 0.5, 0.6)
				elif style == "sidebraid":
					_lock(c, [_scalp(a, 0.8, 0.0), _scalp(a, 0.35, 0.008), _scalp(a, -0.05, 0.006), _scalp(a, -0.4, -0.01).lerp(knot, 0.35), knot], 0.03, 0.6, 0.6)
				elif style == "braids":
					var side := signf(sin(a))
					_lock(c, [_scalp(a, 0.8, 0.0), _scalp(a, 0.35, 0.006), _scalp(a, -0.05, 0.004), Vector3(side * 0.135, 1.435, -0.035)], 0.03, 0.6, 0.5)
				else:
					_lock(c, [_scalp(a, -0.38, -0.022), _scalp(a, -0.02, 0.003), _scalp(a, 0.35, 0.004).lerp(knot, 0.25), knot], 0.027, 0.5, 0.6)
			match style:
				"ponytail":
					for i in 7:
						var a := TAU * i / 7.0
						var o := Vector3(sin(a), 0, cos(a)) * 0.026
						_lock(c, [knot, knot + Vector3(0, 0.02, -0.05) + o * 0.7, knot + Vector3(0, -0.075, -0.1) + o * 1.3, knot + Vector3(0, -0.2, -0.085) + o * 1.3, knot + Vector3(0.012, -0.32 - 0.02 * (i % 3), -0.05) + o * 0.6], 0.032, 0.5, 0.15, 0.008, 13)
				"bun":
					for i in 9:
						var a := TAU * i / 9.0
						var up := knot + Vector3(0, 0.045, -0.012)
						_lock(c, [up + Vector3(sin(a) * 0.045, -0.034, cos(a) * 0.045), up + Vector3(sin(a + 0.5) * 0.066, 0.004, cos(a + 0.5) * 0.066), up + Vector3(sin(a + 1.1) * 0.042, 0.04, cos(a + 1.1) * 0.042), up + Vector3(0, 0.046, 0)], 0.026, 0.8, 0.5, 0.005)
				"twinbuns":
					for side: float in [-1.0, 1.0]:
						var up := Vector3(side * 0.118, 1.742, -0.036)
						var way := Basis(Vector3.BACK, -side * 0.62)
						c.ball(up, Vector3.ONE * 0.08, ANY, 0.006)
						for i in 9:
							var a := TAU * i / 9.0
							_lock(c, [up + way * Vector3(sin(a) * 0.04, -0.03, cos(a) * 0.04), up + way * Vector3(sin(a + 0.5) * 0.057, 0.004, cos(a + 0.5) * 0.057), up + way * Vector3(sin(a + 1.1) * 0.036, 0.036, cos(a + 1.1) * 0.036), up + way * Vector3(0, 0.041, 0)], 0.022, 0.8, 0.5, 0.005)
				"sidebraid":
					for i in 17:
						var t := i / 16.0
						var at := _curve([knot, Vector3(0.14, 1.36, 0.03), Vector3(0.135, 1.26, 0.095), Vector3(0.122, 1.1, 0.125)], t)
						for way: float in [-1.0, 1.0]:
							c.ball(at + Vector3(way * 0.017, -0.012 if way > 0.0 else 0.0, 0), Vector3(0.05, 0.05, 0.056) * (1.0 - 0.25 * t), ANY, 0.003, Vector3(0, 0, way * 0.6))
					for i in 3:
						_lock(c, [Vector3(0.121, 1.09, 0.125), Vector3(0.121 + (i - 1) * 0.018, 1.05, 0.128), Vector3(0.12 + (i - 1) * 0.012, 1.0, 0.13)], 0.017, 0.7, 0.25, 0.004, 5)
				"braids":
					for side: float in [-1.0, 1.0]:
						for i in 9:
							var y := 1.41 - i * 0.034
							var z := -0.03 + 0.1 * smoothstep(0.0, 6.0, i)
							var big := 1.0 - i * 0.035
							for way: float in [-1.0, 1.0]:
								c.ball(Vector3(side * (0.142 - 0.0045 * i) + way * 0.012, y - (0.017 if way > 0.0 else 0.0), z), Vector3(0.034, 0.05, 0.044) * big, ANY, 0.003, Vector3(0, 0, way * 0.6))
						for i in 3:
							_lock(c, [Vector3(side * 0.103, 1.11, 0.068), Vector3(side * 0.103 + (i - 1) * 0.014, 1.08, 0.07), Vector3(side * 0.102 + (i - 1) * 0.01, 1.04, 0.072)], 0.014, 0.7, 0.2, 0.004, 5)
	add(c)
	match style:
		"topknot":
			add_kit(band(Vector3(0, 1.736, -0.115), Vector3(0, 1, -0.3), Vector2(0.031, 0.031), 0.007, 0.014), Avatar.ACCENT, Avatar.HEAD)
		"halfup":
			_bow(Vector3(0, 1.672, -0.232), 1.5, Avatar.ACCENT, Avatar.HEAD, PI)
		"twinbuns":
			for side: float in [-1.0, 1.0]:
				add_kit(band(Vector3(side * 0.103, 1.719, -0.036), Vector3(side * 0.72, 1, 0), Vector2(0.044, 0.044), 0.008, 0.016), Avatar.ACCENT, Avatar.HEAD)
		"sidebraid":
			add_kit(band(Vector3(0.121, 1.092, 0.125), Vector3.UP, Vector2(0.016, 0.016), 0.008, 0.02, 14), Avatar.ACCENT, Avatar.HEAD)
			_bow(Vector3(0.121, 1.092, 0.15), 0.7, Avatar.ACCENT, Avatar.HEAD, 0.0, false)
		"ponytail":
			add_kit(band(Vector3(0, 1.662, -0.196), Vector3(0, 0.25, -1), Vector2(0.032, 0.032), 0.01, 0.022), Avatar.ACCENT, Avatar.HEAD)
		"bun":
			add_kit(band(Vector3(0, 1.74, -0.106), Vector3(0, 1, -0.2), Vector2(0.048, 0.048), 0.008, 0.016), Avatar.ACCENT, Avatar.HEAD)
		"braids":
			for side: float in [-1.0, 1.0]:
				add_kit(band(Vector3(side * 0.104, 1.115, 0.067), Vector3.UP, Vector2(0.012, 0.012), 0.007, 0.018, 14), Avatar.ACCENT, Avatar.HEAD)
				_bow(Vector3(side * 0.104, 1.115, 0.088), 0.55, Avatar.ACCENT, Avatar.HEAD, 0.0, false)
	save("hair_" + style, 5500)
	for i in _verts.size():
		_verts[i] = _under_hat(_verts[i])
	save("hair_%s_hat" % style, 5500)


## Short layers around the back and the sides.
func _short_back(c: Sculpt) -> void:
	for i in 11:
		var a := lerpf(1.3, TAU - 1.3, i / 10.0)
		_lock(c, [_scalp(a, 0.6, -0.002), _scalp(a, 0.25, 0.001), _scalp(a, -0.15, -0.004), _scalp(a, -0.42, -0.022)], 0.026, 0.7, 0.4, 0.005)


## Straight hair down the back, below what is tied up.
func _falling(c: Sculpt) -> void:
	for i in 15:
		var a := lerpf(1.35, TAU - 1.35, i / 14.0)
		var s := sin(a)
		var z := cos(a)
		_lock(c, [_scalp(a, 0.6, 0.0), _scalp(a, 0.1, 0.01), Vector3(s * 0.172, 1.45, z * 0.15 - 0.024), Vector3(s * 0.165, 1.32, z * 0.13 - 0.04), Vector3(s * 0.15, 1.16 + 0.02 * (i % 2), z * 0.105 - 0.055)], 0.037, 0.55, 0.5, 0.008, 14)


## A rope of twisted hair.
func _rope(c: Sculpt, points: Array, thick: float) -> void:
	var last: Vector3 = points[0]
	for i in range(1, 21):
		var at := _curve(points, i / 20.0)
		c.limb(last, at, thick, thick * (0.8 if i % 2 else 1.05), ANY, 0.0025)
		last = at


func _sideburns(c: Sculpt, long: float) -> void:
	for side: float in [-1.0, 1.0]:
		_lock(c, [Vector3(side * 0.142, 1.6, 0.05), Vector3(side * 0.15, 1.555, 0.04), Vector3(side * 0.146, 1.555 - long, 0.034)], 0.02, 0.8, 0.2)


## A full fringe above the brows, with longer locks beside the face.
func _fringe(c: Sculpt) -> void:
	for i in 9:
		var a := lerpf(-0.9, 0.9, i / 8.0)
		_lock(c, [_scalp(a * 0.55, 0.92, 0.002), _scalp(a * 0.85, 0.62, 0.017), _scalp(a, 0.3 - 0.13 * absf(a) + 0.03 * (i % 2), 0.013)], 0.027, 0.7, 0.35)
	for side: float in [-1.0, 1.0]:
		_lock(c, [_scalp(side * 0.95, 0.6, 0.012), _scalp(side * 1.02, 0.15, 0.012), Vector3(side * 0.146, 1.49, 0.062), Vector3(side * 0.13, 1.42, 0.078)], 0.022, 0.7, 0.15)


func _middle_part(c: Sculpt) -> void:
	for side: float in [-1.0, 1.0]:
		_lock(c, [Vector3(side * 0.004, 1.708, 0.098), Vector3(side * 0.042, 1.688, 0.124), Vector3(side * 0.094, 1.638, 0.114), Vector3(side * 0.136, 1.57, 0.074), Vector3(side * 0.148, 1.49, 0.046)], 0.026, 0.6, 0.3, 0.007, 11)
		for i in 5:
			var back := i * 0.03
			_lock(c, [Vector3(side * 0.006, 1.728 - 0.05 * back, 0.068 - back), Vector3(side * 0.066, 1.708, 0.103 - back * 1.05), Vector3(side * 0.124, 1.63, 0.082 - back * 1.05), Vector3(side * 0.152, 1.545, 0.042 - back), Vector3(side * 0.152, 1.47, 0.02 - back)], 0.028, 0.6, 0.3, 0.007, 11)


func _side_part(c: Sculpt, part: Vector3) -> void:
	for i in 6:
		var back := i * 0.026
		var from := part + Vector3(0, -0.02 + 0.006 * i, 0.04 - back)
		_lock(c, [from, Vector3(-0.03, 1.722, 0.112 - back), Vector3(-0.112, 1.642, 0.092 - back), Vector3(-0.15, 1.555, 0.05 - back), Vector3(-0.152, 1.475, 0.026 - back)], 0.031, 0.6, 0.25, 0.007, 11)
		if i < 5:
			_lock(c, [from, Vector3(0.1, 1.682, 0.09 - back), Vector3(0.143, 1.6, 0.06 - back), Vector3(0.152, 1.5, 0.03 - back)], 0.027, 0.6, 0.25, 0.007, 9)


const HAT_LINE := 1.63

## Hair is pressed flat under a hat.
func _under_hat(p: Vector3) -> Vector3:
	if p.y <= HAT_LINE:
		return p
	var high := HAT_LINE + (p.y - HAT_LINE) * 0.7
	var t := clampf((high - HAT_LINE) / 0.115, 0.0, 0.97)
	var out := Vector2(p.x, p.z + 0.02).limit_length(0.155 * sqrt(1.0 - t * t))
	return Vector3(out.x, minf(high, HAT_LINE + 0.112), out.y - 0.02)


# ---------------------------------------------------------------- hats and other things to wear

func wear(item: String) -> void:
	start_over()
	var skull := clay(0.01)
	_skull(skull, false)
	var c := clay(0.0095, Avatar.ACCENT, Avatar.HEAD)
	match item:
		"straw":
			# A round crown and a soft brim that dips in front.
			var crown := [Vector2(0.0, 1.785), Vector2(0.06, 1.787), Vector2(0.115, 1.778), Vector2(0.145, 1.745), Vector2(0.157, 1.69), Vector2(0.166, 1.645)]
			var hat := func(u: float, v: float) -> Vector3:
				var a := u * TAU
				if v < 0.5:
					var x := v * 2.0 * (crown.size() - 1)
					var i := mini(int(x), crown.size() - 2)
					var r: Vector2 = crown[i].cubic_interpolate(crown[i + 1], crown[maxi(i - 1, 0)], crown[mini(i + 2, crown.size() - 1)], x - i)
					return Vector3(sin(a) * maxf(r.x, 0.0005), r.y, cos(a) * maxf(r.x, 0.0005) - 0.022)
				var t := (v - 0.5) * 2.0
				var r := 0.166 + t * 0.108
				return Vector3(sin(a) * r, 1.645 - 0.012 * sin(t * PI) + 0.03 * t * t * (0.5 - 0.5 * cos(a * 2.0)) - 0.014 * t * cos(a), cos(a) * r - 0.022)
			add_kit(sheet(48, 24, hat), Avatar.STRAW, Avatar.HEAD)
			add_kit(_tube_kit(48, 6, func(u: float, v: float) -> Vector3:
				return (hat.call(u, 1.0) as Vector3) + Vector3(sin(u * TAU) * cos(v * TAU), sin(v * TAU), cos(u * TAU) * cos(v * TAU)) * 0.0055), Avatar.STRAW, Avatar.HEAD)
			add_kit(band(Vector3(0, 1.668, -0.022), Vector3.UP, Vector2(0.162, 0.162), 0.005, 0.036, 48), Avatar.ACCENT, Avatar.HEAD)
			_bow(Vector3(0.13, 1.668, 0.082), 0.8, Avatar.ACCENT, Avatar.HEAD, 1.0)
		"cap":
			c.ball(Vector3(0, 1.625, -0.022), Vector3(0.342, 0.3, 0.352), ANY, 0.0)
			c.clip = AABB(Vector3(-0.3, HAT_LINE, -0.3), Vector3(0.6, 0.4, 0.6))
			add(c)
			add_kit(band(Vector3(0, HAT_LINE + 0.006, -0.022), Vector3.UP, Vector2(0.17, 0.175), 0.004, 0.018, 40), Avatar.WHITE, Avatar.HEAD)
			add_kit(sheet(24, 6, func(u: float, v: float) -> Vector3:
				var a := lerpf(-1.05, 1.05, u)
				var r := 0.168 + 0.125 * v * pow(cos(a * 0.92), 0.6)
				return Vector3(sin(a) * lerpf(0.17, r * 0.82, v), HAT_LINE + 0.008 - 0.03 * v - 0.028 * sin(a) * sin(a), cos(a) * r - 0.018)), Avatar.ACCENT, Avatar.HEAD)
			var kit := MeshKit.new()
			kit.ball(Vector3(0, 1.776, -0.022), Vector3(0.026, 0.014, 0.026), ANY, 10)
			kit.ball(Vector3(0, 1.69, c.front(0, 1.69) - 0.002), Vector3(0.062, 0.056, 0.012), ANY, 14)
			add_kit(kit, Avatar.WHITE, Avatar.HEAD)
		"bandana":
			c.ball(Vector3(0, 1.612, -0.026), Vector3(0.338, 0.29, 0.35), ANY, 0.0, Vector3(-0.2, 0, 0))
			c.clip = AABB(Vector3(-0.3, HAT_LINE, -0.3), Vector3(0.6, 0.4, 0.6))
			add(c)
			add_kit(band(Vector3(0, HAT_LINE + 0.004, -0.024), Vector3.UP, Vector2(0.167, 0.171), 0.006, 0.02, 40), Avatar.ACCENT, Avatar.HEAD)
			_bow(Vector3(0, 1.625, -0.205), 1.15, Avatar.ACCENT, Avatar.HEAD, PI)
			var dots := MeshKit.new()
			for i in 34:
				var up := 0.2 + 0.78 * (i + 0.5) / 34.0
				var a := i * 2.39996
				var way := Vector3(sin(a) * sqrt(1.0 - up * up), up, cos(a) * sqrt(1.0 - up * up))
				var at := Vector3(0, 1.612, -0.026) + way * 0.24
				while c.field(at) > 0.001 and at.y > HAT_LINE + 0.02:
					at -= way * 0.0015
				if at.y > HAT_LINE + 0.022:
					dots.ball(at, Vector3.ONE * 0.017, ANY, 7)
			add_kit(dots, Avatar.WHITE, Avatar.HEAD)
		"bow":
			_bow(Vector3(0.085, 1.722, 0.03), 1.7, Avatar.ACCENT, Avatar.HEAD, 0.5, false)
		"flower":
			var at := Vector3(0.138, 1.612, 0.075)
			var way := Basis(Vector3.UP, 0.95)
			var petals := clay(0.0065, Avatar.ACCENT, Avatar.HEAD)
			for i in 5:
				var a := TAU * i / 5.0
				petals.ball(at + way * Vector3(sin(a) * 0.024, cos(a) * 0.024, 0.004), Vector3(0.034, 0.04, 0.014), ANY, 0.002, Vector3(0, 0.95, -a))
			add(petals)
			var kit := MeshKit.new()
			kit.ball(at + way * Vector3(0, 0, 0.011), Vector3(0.021, 0.021, 0.014), ANY, 10)
			add_kit(kit, Avatar.METAL, Avatar.HEAD)
			var leaves := clay(0.0065, Avatar.LEAF, Avatar.HEAD)
			for side: float in [-1.0, 1.0]:
				leaves.ball(at + way * Vector3(side * 0.03, -0.03, -0.004), Vector3(0.022, 0.044, 0.009), ANY, 0.0, Vector3(0, 0.95, side * 0.9))
			add(leaves)
		"glasses":
			var kit := MeshKit.new()
			for side: float in [-1.0, 1.0]:
				var z := skull.front(side * 0.063, 1.51) + 0.024
				kit.ring(Vector3(side * 0.065, 1.508, z), 0.044, 0.0042, ANY, Vector3(PI / 2.0, 0, side * -0.22), 28)
				kit.capsule(Vector3(side * 0.136, 1.52, 0.062), 0.0036, 0.15, ANY, Vector3(PI / 2.0 + 0.03, side * 0.2, 0), 8)
			kit.capsule(Vector3(0, 1.516, skull.front(0.0, 1.51) + 0.026), 0.0036, 0.034, ANY, Vector3(0, 0, PI / 2.0), 8)
			add_kit(kit, Avatar.DARK, Avatar.HEAD)
		"earrings":
			var kit := MeshKit.new()
			for side: float in [-1.0, 1.0]:
				kit.ball(Vector3(side * 0.154, 1.456, 0.004), Vector3.ONE * 0.011, ANY, 8)
				kit.ring(Vector3(side * 0.156, 1.434, 0.004), 0.018, 0.0032, ANY, Vector3(PI / 2.0, 0, PI / 2.0 - side * 0.4), 18)
			add_kit(kit, Avatar.METAL, Avatar.HEAD)
		"mustache", "beard":
			c = clay(0.006, Avatar.BROW, Avatar.HEAD)
			for side: float in [-1.0, 1.0]:
				var points: Array = [Vector2(0.004, 1.446), Vector2(0.022, 1.445), Vector2(0.038, 1.437), Vector2(0.05, 1.439)].map(func(p: Vector2) -> Vector3: return Vector3(side * p.x, p.y, skull.front(side * p.x, p.y) + 0.002))
				_lock(c, points, 0.0092, 0.75, 0.2, 0.004, 9)
			add(c)
			if item == "beard":
				c = clay(0.0095, Avatar.BROW, Avatar.HEAD)
				for i in 15:
					var a := lerpf(-1.3, 1.3, i / 14.0)
					var top := Vector3(sin(a) * 0.132, 1.402 + 0.1 * pow(absf(a) / 1.42, 1.6), cos(a) * 0.1 + 0.022)
					var low := Vector3(sin(a) * 0.098, 1.362 + 0.11 * pow(absf(a) / 1.42, 2.0), cos(a) * 0.098 + 0.016)
					_lock(c, [top, top.lerp(low, 0.5) + Vector3(sin(a), 0, cos(a)) * 0.008, low], 0.02, 0.6, 0.5, 0.008, 4)
				add(c)
		"scarf":
			c = clay(0.0105, Avatar.ACCENT, Avatar.SPINE)
			for turn in 2:
				for i in 18:
					var a := TAU * i / 18.0
					var b := TAU * (i + 1) / 18.0
					var y := 1.278 + turn * 0.03
					var r := 0.079 - turn * 0.008
					c.limb(Vector3(sin(a) * r, y - cos(a + turn) * 0.01, cos(a) * r - 0.004), Vector3(sin(b) * r, y - cos(b + turn) * 0.01, cos(b) * r - 0.004), 0.021, 0.021, ANY, 0.008)
			c.limb(Vector3(0.04, 1.265, 0.08), Vector3(0.058, 1.07, 0.118), 0.019, 0.027, ANY, 0.01, false, true)
			c.limb(Vector3(0.03, 1.265, 0.08), Vector3(0.012, 1.12, 0.122), 0.018, 0.024, ANY, 0.006, false, true)
			add(c)
	save("wear_" + item, 2500)
