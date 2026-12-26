extends SceneTree
## Makes the crops, the earth and the stones around the field, and saves them for the game: client/art/crops_fine.res and client/art/crops_light.res.
## The shapes are in plant_kit.gd. A copy for Blender goes to art_src/field.glb.
## Run from the project root: godot --headless --path client -s ../tools/art/make_crops.gd -- <project root>

const CROPS: Array[String] = ["tomato", "carrot", "corn", "cabbage", "eggplant", "strawberry", "chili", "rice", "watermelon", "onion", "potato", "wheat", "sunflower", "kalabasa"]
const STONES: Array[Color] = [Color("#b9ab96", 0.0), Color("#a39d94", 0.0), Color("#c0ae90", 0.0), Color("#9a9b9b", 0.0), Color("#c9beaa", 0.0)]

var _kit: Script
var _noise := FastNoiseLite.new()


func _initialize() -> void:
	var root_folder: String = OS.get_cmdline_user_args()[0]
	_kit = load(root_folder + "/tools/art/plant_kit.gd")
	_noise.frequency = 0.35
	var scene := Node3D.new()
	for fine: bool in [true, false]:
		var library := MeshLibrary.new()
		var all := {}
		for crop in CROPS:
			for stage in 4:
				var kit: RefCounted = _kit.new(hash([crop, stage]))
				kit.fine = fine
				kit.crop(crop, stage)
				all["%s_%d" % [crop, stage]] = kit
		for i in 4:
			all["edge_%d" % i] = _edge(i, fine)
		all["corner"] = _corner(fine)
		all["earth"] = _earth(fine)
		var about := ""
		for called: String in all:
			var id: int = library.get_item_list().size()
			library.create_item(id)
			library.set_item_name(id, called)
			library.set_item_mesh(id, all[called].mesh())
			if not called.ends_with("_0") and not called.ends_with("_1"):
				about += "%s %d, " % [called, all[called].ix.size() / 3]
			if fine:
				var one := MeshInstance3D.new()
				one.mesh = all[called].mesh()
				one.name = called
				one.position = Vector3(id / 4 * 1.5, 0, id % 4 * 1.5)
				scene.add_child(one)
				one.owner = scene
		var file := root_folder + "/client/art/crops_%s.res" % ("fine" if fine else "light")
		ResourceSaver.save(library, file, ResourceSaver.FLAG_COMPRESS)
		print(file.get_file(), " ", FileAccess.get_file_as_bytes(file).size() / 1024, " KB: ", about)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_scene(scene, state)
	document.write_to_filesystem(state, root_folder + "/art_src/field.glb")
	scene.free()
	quit()


## Three stones in a row along the south side of a tile whose middle is 0.
func _edge(luck: int, fine: bool) -> RefCounted:
	var kit: RefCounted = _kit.new(luck + 50)
	kit.fine = fine
	var dice := RandomNumberGenerator.new()
	dice.seed = luck + 3
	var a := dice.randf_range(0.29, 0.37)
	var b := dice.randf_range(0.29, 0.37)
	var at := -0.5
	for wide: float in [a, b, 1.0 - a - b]:
		kit.stone(Vector3(at + wide / 2.0, 0.07, 0.585 + dice.randf_range(-0.008, 0.008)), Vector3(wide - 0.012, dice.randf_range(0.24, 0.29), 0.19), dice.randf_range(-0.04, 0.04), STONES[dice.randi() % 5], _noise)
		at += wide
	return kit


## Where two sides meet, south-east of a tile.
func _corner(fine: bool) -> RefCounted:
	var kit: RefCounted = _kit.new(9)
	kit.fine = fine
	kit.stone(Vector3(0.59, 0.085, 0.59), Vector3(0.22, 0.32, 0.22), 0.0, STONES[2], _noise)
	return kit


## Two ridges to a tile. soil.gdshader bends them a little and paints them.
func _earth(fine: bool) -> RefCounted:
	var kit: RefCounted = _kit.new(1)
	var along := 4 if fine else 2
	var across := 16 if fine else 8
	for j in across + 1:
		for i in along + 1:
			var z := -0.5 + float(j) / across
			var turn := (z + 0.5 - 0.25) * TAU / 0.5
			kit.v.append(Vector3(-0.5 + float(i) / along, 0.05 + 0.06 * (0.5 + 0.5 * cos(turn)), z))
			kit.n.append(Vector3(0, 1, 0.03 * sin(turn) * TAU / 0.5).normalized())
			kit.c.append(Color.WHITE)
	kit.grid(0, across + 1, along + 1)
	kit.ix.reverse()  # it faces up
	return kit
