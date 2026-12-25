class_name Models
## What was made in Blender: tools/blender builds client/art/world/*.glb, and art_src holds the files to open there.

static var _scenes := {}  # file -> name -> mesh
static var _looks := {}  # the colors a player chose -> material


## One model of a file, such as mesh("farm", "house_1").
static func mesh(file: String, called: String) -> Mesh:
	if not _scenes.has(file):
		var found := {}
		var scene: Node = (load("res://art/world/%s.glb" % file) as PackedScene).instantiate()
		for child in scene.find_children("*", "MeshInstance3D", true, false):
			found[str(child.name)] = (child as MeshInstance3D).mesh
		scene.free()
		_scenes[file] = found
	return _scenes[file][called]


static func node(file: String, called: String, at := Vector3.ZERO, roof := Color("#4a6d9c"), walls := Color("#f6e7c6")) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh(file, called)
	instance.material_override = look(roof, walls)
	instance.position = at
	return instance


## Everything with the same colors shares one material.
static func look(roof := Color("#4a6d9c"), walls := Color("#f6e7c6")) -> ShaderMaterial:
	var key := roof.to_html(false) + walls.to_html(false)
	if not _looks.has(key):
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/world.gdshader")
		material.set_shader_parameter("atlas", preload("res://art/world/atlas.png"))
		material.set_shader_parameter("roof", roof)
		material.set_shader_parameter("walls", walls)
		_looks[key] = material
	return _looks[key]


## For the leaves and fruit of crops.
static func plants() -> ShaderMaterial:
	if not _looks.has("plants"):
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/plants.gdshader")
		material.set_shader_parameter("plants", preload("res://art/world/plants.png"))
		_looks["plants"] = material
	return _looks["plants"]


## A mesh of its own, that more can be added to.
static func copy(file: String, called: String, material: Material) -> ArrayMesh:
	var whole := ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh(file, called).surface_get_arrays(0))
	whole.surface_set_material(0, material)
	whole.set_meta("own_wind", true)
	return whole


## Many of the same thing, drawn at once.
static func many(file: String, called: String, places: Array[Transform3D], shadows := true) -> MultiMeshInstance3D:
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = MultiMesh.new()
	holder.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	holder.multimesh.mesh = mesh(file, called)
	holder.multimesh.instance_count = places.size()
	for i in places.size():
		holder.multimesh.set_instance_transform(i, places[i])
	holder.material_override = look()
	if not shadows:
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder
