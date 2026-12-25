extends SceneTree
## Makes a light copy of every part of a person, for when the camera is far. Run it after make_people.gd:
## godot --headless --path client -s ../tools/art/make_far_people.gd
## The game already draws the simpler shape at that distance, but the graphics chip still bends every point of the full one.
## The copy holds only the points of that simpler shape, so it looks the same and costs much less. Its bones are in the two
## custom channels, because person.gdshader bends it while drawing: the engine's own way is very slow in browsers on Windows.

const FOLDER := "res://art/people/"
const EDGE := 0.015  # how far the shape may be off, in tiles: under a pixel at the usual distance


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER + "far")
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".res") and not file.begins_with("face_"):
			_make(file)
	quit()


func _make(file: String) -> void:
	var full: ArrayMesh = load(FOLDER + file)
	var arrays := full.surface_get_arrays(0)
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var had := index.size()
	for lod: Dictionary in RenderingServer.mesh_get_surface(full.get_rid(), 0).get("lods", []):
		if lod["edge_length"] <= EDGE:
			var bytes: PackedByteArray = lod["index_data"]
			index = PackedInt32Array()
			if count <= 65536:
				for at in range(0, bytes.size(), 2):
					index.append(bytes.decode_u16(at))
			else:
				index = bytes.to_int32_array()
	var new_place := {}
	var kept := PackedInt32Array()
	for i in index.size():
		if not new_place.has(index[i]):
			new_place[index[i]] = kept.size()
			kept.append(index[i])
		index[i] = new_place[index[i]]
	for kind in Mesh.ARRAY_INDEX:
		if arrays[kind] == null:
			continue
		var each: int = arrays[kind].size() / count
		assert(each == 4 or kind not in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS])
		var less: Variant = arrays[kind].duplicate()
		less.resize(kept.size() * each)
		for i in kept.size():
			for part in each:
				less[i * each + part] = arrays[kind][kept[i] * each + part]
		arrays[kind] = less
	arrays[Mesh.ARRAY_INDEX] = index
	var which := PackedByteArray()
	var weight := PackedByteArray()
	for i in kept.size() * 4:
		which.append(arrays[Mesh.ARRAY_BONES][i])
		weight.append(roundi(arrays[Mesh.ARRAY_WEIGHTS][i] * 255.0))
	arrays[Mesh.ARRAY_CUSTOM0] = which
	arrays[Mesh.ARRAY_CUSTOM1] = weight
	arrays[Mesh.ARRAY_BONES] = null
	arrays[Mesh.ARRAY_WEIGHTS] = null
	var light := ArrayMesh.new()
	light.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	ResourceSaver.save(light, FOLDER + "far/" + file, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d -> %d points, %d -> %d triangles" % [file, count, kept.size(), had / 3, index.size() / 3])
