extends SceneTree
## Brings the people made in Blender (tools/blender/people.py) into client/art/people, in the form person.gdshader needs:
##   godot --headless --path client -s ../tools/art/take_people.gd
## Then run make_far_people.gd for the light copies.

func _initialize() -> void:
	var file := GLTFDocument.new()
	var state := GLTFState.new()
	assert(file.append_from_file(ProjectSettings.globalize_path("res://").path_join("../build/people.glb"), state) == OK)
	var scene := file.generate_scene(state)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		_take(node)
	quit()


func _take(node: MeshInstance3D) -> void:
	var arrays: Array = node.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var spots := PackedVector2Array()
	var sides := PackedVector2Array()
	var colors := PackedColorArray()
	for i in verts.size():
		var color: Color = arrays[Mesh.ARRAY_COLOR][i]
		colors.append(Color8(roundi(color.r * 255.0), int(color.g * 255.0), 0))
		spots.append(Vector2(verts[i].x, verts[i].y))
		sides.append(Vector2(verts[i].z, normals[i].z))
	# The skin has its own order of bones. The game's is in their names.
	var which: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var skeleton := node.get_node(node.skeleton) as Skeleton3D
	for i in which.size():
		var name := String(node.skin.get_bind_name(which[i]))
		if name.is_empty():
			name = skeleton.get_bone_name(node.skin.get_bind_bone(which[i]))
		which[i] = name.trim_prefix("bone_").to_int()
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = verts
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_COLOR] = colors
	made[Mesh.ARRAY_TEX_UV] = spots
	made[Mesh.ARRAY_TEX_UV2] = sides
	made[Mesh.ARRAY_BONES] = which
	made[Mesh.ARRAY_WEIGHTS] = arrays[Mesh.ARRAY_WEIGHTS]
	made[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var mesh := ImporterMesh.new()
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, made)
	mesh.generate_lods(25.0, 60.0, [])
	ResourceSaver.save(mesh.get_mesh(), "res://art/people/%s.res" % node.name, ResourceSaver.FLAG_COMPRESS)
	print(node.name, ": ", made[Mesh.ARRAY_INDEX].size() / 3, " triangles, ", verts.size(), " points")
