extends SceneTree
## Brings the adventurers made in Blender (tools/blender/heroes.py) into client/art/heroes, whole and light:
##   godot --headless --path client --import
##   godot --headless --path client -s ../tools/art/take_heroes.gd

## Triangles of the light copy for the world, and of the lighter one for far away.
const LIGHT := {"man": 8000, "woman": 8000, "_hair_": 2000, "_cut_head": 1400, "_head": 2800, "_body": 5000, "_hands": 1200, "_wear_": 4500}
const FAR := {"man": 3200, "woman": 3200, "_hair_": 900, "_cut_head": 700, "_head": 1400, "_body": 2400, "_hands": 500, "_wear_": 1700}
const TO := "res://art/heroes/"


func _initialize() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../build/heroes/")
	for file in DirAccess.get_files_at(from):
		if file.ends_with(".json"):
			_take(from + file.get_basename(), file.get_basename())
	quit()


func _take(path: String, name: String) -> void:
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var data := FileAccess.get_file_as_bytes(path + ".bin")
	var part: Resource = load("res://scripts/hero_part.gd").new()
	var bytes := func(key: String) -> PackedByteArray: return data.slice(int(head[key][0]), int(head[key][0]) + int(head[key][1]))
	var three := func(key: String) -> PackedVector3Array:
		var numbers: PackedFloat32Array = bytes.call(key).to_float32_array()
		var out := PackedVector3Array()
		for i in range(0, numbers.size(), 3):
			out.append(Vector3(numbers[i], numbers[i + 1], numbers[i + 2]))
		return out
	part.points = three.call("points")
	part.normals = three.call("normals")
	var uv: PackedFloat32Array = bytes.call("uv").to_float32_array()
	for i in range(0, uv.size(), 2):
		part.uv.append(Vector2(uv[i], uv[i + 1]))
	for bone in bytes.call("bones").to_int32_array():
		part.bones.append(bone)
	for weight in bytes.call("weights").to_float32_array():
		part.weights.append(roundi(weight * 255.0))
	for i in range(0, part.weights.size(), 4):  # together exactly one
		part.weights[i] += 255 - part.weights[i] - part.weights[i + 1] - part.weights[i + 2] - part.weights[i + 3]
	part.index = bytes.call("index").to_int32_array()
	part.info = head["extra"]
	# Where the eyes are (red) and the scarf or the bow (green), for the shader. And how much hair (blue) and skin (alpha) is around.
	var around := _around(part, head["extra"].get("picture", name))
	for i in part.points.size():
		var p: Vector3 = part.points[i]
		part.colors.append(Color(1.0 if p.y > 1.38 and p.y < 1.56 and p.z > 0.02 else 0.0, 1.0 if p.y > 1.05 and p.y < 1.36 and absf(p.x) < 0.2 else 0.0, around[i].y, around[i].x))
	for key: String in head:
		if key.begins_with("at:"):
			part.shapes[key.trim_prefix("at:")] = [bytes.call(key).to_int32_array(), three.call("by:" + key.trim_prefix("at:"))]
	ResourceSaver.save(part, TO + "full/%s.res" % name, ResourceSaver.FLAG_COMPRESS)

	var kind := name
	if not LIGHT.has(name):
		for word: String in ["_hair_", "_wear_", "_cut_head", "_head", "_body", "_hands"]:
			if word in name:
				kind = word
				break
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.points
	arrays[Mesh.ARRAY_NORMAL] = part.normals
	arrays[Mesh.ARRAY_TEX_UV] = part.uv
	arrays[Mesh.ARRAY_INDEX] = part.index
	var mesh := ImporterMesh.new()
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.generate_lods(40.0, 60.0, [])
	var sizes: Array[PackedInt32Array] = [part.index]
	for i in mesh.get_surface_lod_count(0):
		sizes.append(mesh.get_surface_lod_indices(0, i))
	var near := _nearest(sizes, LIGHT[kind])
	var far := _nearest(sizes, FAR[kind])
	var light := _only(part, near)
	var place := {}
	for i in light[1].size():
		place[light[1][i]] = i
	var small: Resource = light[0]
	var taken := {}
	for i in far:
		if not place.has(i):  # the lighter copy may use a point the light one left out
			push_error("%s: a point is missing" % name)
			return
		var at: int = place[i]
		if not taken.has(at):
			taken[at] = small.far_points.size()
			small.far_points.append(at)
		small.far_index.append(taken[at])
	_round(small)
	ResourceSaver.save(small, TO + "%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("%s: whole %d points, %d triangles; light %d, %d; far %d, %d; could be %s" % [name, part.points.size(), part.index.size() / 3, small.points.size(), small.index.size() / 3, small.far_points.size(), small.far_index.size() / 3, sizes.map(func(s: PackedInt32Array) -> int: return s.size() / 3)])


## For each point how much skin (x) and hair (y) the triangles around it show: 0 none, 1 nothing else, 0.5 some.
## Seen from afar the picture mixes with what lies beside it, so the shader needs to know this.
func _around(part: Resource, name: String) -> PackedVector2Array:
	var mask := Image.load_from_file(ProjectSettings.globalize_path(TO + "full/%s_mask.png" % name))
	var size := mask.get_size()
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	low.resize(part.points.size())
	low.fill(Vector2.ONE)
	high.resize(part.points.size())
	for t in range(0, part.index.size(), 3):
		var a: Vector2 = part.uv[part.index[t]]
		var b: Vector2 = part.uv[part.index[t + 1]]
		var c: Vector2 = part.uv[part.index[t + 2]]
		var sum := Vector2.ZERO
		for at: Vector3 in [Vector3(4, 4, 4), Vector3(8, 2, 2), Vector3(2, 8, 2), Vector3(2, 2, 8), Vector3(5, 5, 2), Vector3(5, 2, 5), Vector3(2, 5, 5)]:
			var uv := (a * at.x + b * at.y + c * at.z) / 12.0
			var color := mask.get_pixelv(Vector2i(uv * Vector2(size)).clamp(Vector2i.ZERO, size - Vector2i.ONE))
			sum += Vector2(color.r, color.g) / 7.0
		for i in 3:
			low[part.index[t + i]] = low[part.index[t + i]].min(sum)
			high[part.index[t + i]] = high[part.index[t + i]].max(sum)
	var out := PackedVector2Array()
	for i in low.size():
		out.append(Vector2(1.0 if low[i].x > 0.9 else (0.0 if high[i].x < 0.1 else 0.5), 1.0 if low[i].y > 0.9 else (0.0 if high[i].y < 0.1 else 0.5)))
	return out


## Numbers without needless digits make a smaller download: places to an eighth of a millimeter.
func _round(part: Resource) -> void:
	var points := func(all: PackedVector3Array, step: float) -> PackedVector3Array:
		for i in all.size():
			all[i] = all[i].snappedf(step)
		return all
	part.points = points.call(part.points, 1.0 / 8192)
	part.normals = points.call(part.normals, 1.0 / 128)
	for i in part.uv.size():
		part.uv[i] = part.uv[i].snappedf(1.0 / 16384)
	for shape: String in part.shapes:
		part.shapes[shape][1] = points.call(part.shapes[shape][1], 1.0 / 8192)


func _nearest(sizes: Array[PackedInt32Array], triangles: int) -> PackedInt32Array:
	var best := sizes[0]
	for size in sizes:
		if absi(size.size() - triangles * 3) < absi(best.size() - triangles * 3):
			best = size
	return best


## The part with these triangles only, and which of its points are left.
func _only(part: Resource, index: PackedInt32Array) -> Array:
	var out: Resource = load("res://scripts/hero_part.gd").new()
	var place := {}
	var left := PackedInt32Array()
	for i in index:
		if not place.has(i):
			place[i] = left.size()
			left.append(i)
		out.index.append(place[i])
	for i in left:
		out.points.append(part.points[i])
		out.normals.append(part.normals[i])
		out.uv.append(part.uv[i])
		out.colors.append(part.colors[i])
		out.bones.append_array(part.bones.slice(i * 4, i * 4 + 4))
		out.weights.append_array(part.weights.slice(i * 4, i * 4 + 4))
	for shape: String in part.shapes:
		var which := PackedInt32Array()
		var by := PackedVector3Array()
		for k in part.shapes[shape][0].size():
			var i: int = part.shapes[shape][0][k]
			if place.has(i):
				which.append(place[i])
				by.append(part.shapes[shape][1][k])
		out.shapes[shape] = [which, by]
	out.info = part.info
	return [out, left]
