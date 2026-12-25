extends SceneTree
## Brings the adventurers made in Blender (tools/blender/heroes.py) into client/art/heroes:
##   godot --headless --path client -s ../tools/art/take_heroes.gd

const FAR := {"man": 1700, "woman": 1700}  # triangles of the light copy
const FAR_HAIR := 750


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
	# Where the eyes are (red) and the scarf or the bow (green), for the shader.
	for p in part.points:
		part.colors.append(Color(1.0 if p.y > 1.38 and p.y < 1.56 and p.z > 0.02 else 0.0, 1.0 if p.y > 1.05 and p.y < 1.36 and absf(p.x) < 0.2 else 0.0, 0.0))
	for key: String in head:
		if key.begins_with("at:"):
			part.shapes[key.trim_prefix("at:")] = [bytes.call(key).to_int32_array(), three.call("by:" + key.trim_prefix("at:"))]
	# The light copy
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.points
	arrays[Mesh.ARRAY_NORMAL] = part.normals
	arrays[Mesh.ARRAY_TEX_UV] = part.uv
	arrays[Mesh.ARRAY_INDEX] = part.index
	var mesh := ImporterMesh.new()
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.generate_lods(40.0, 60.0, [])
	var goal: int = FAR.get(name, FAR_HAIR) * 3
	var best: PackedInt32Array = part.index
	var sizes := []
	for i in mesh.get_surface_lod_count(0):
		var lod := mesh.get_surface_lod_indices(0, i)
		sizes.append(lod.size() / 3)
		if absi(lod.size() - goal) < absi(best.size() - goal):
			best = lod
	var place := {}
	for i in best.size():
		if not place.has(best[i]):
			place[best[i]] = part.far_points.size()
			part.far_points.append(best[i])
		part.far_index.append(place[best[i]])
	ResourceSaver.save(part, "res://art/heroes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d points, %d triangles; far %d points, %d triangles (could be %s)" % [name, part.points.size(), part.index.size() / 3, part.far_points.size(), best.size() / 3, sizes])
