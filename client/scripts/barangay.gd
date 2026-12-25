class_name Barangay
extends Place
## The barangay farm: one field for all players. It shows what the server says and never decides anything.

const CAPTAIN := Vector2i(24, 8)
const CAPTAIN_LOOK := {"body": "man", "skin": "#b57a50", "hair": "#8d8d96", "style": "short", "outfit": "jeans", "shirt": "#f3ead8", "print": "checks", "pants": "#7a5a3c", "shoes": "sandals", "shoe_color": "#8a5630", "hat": "straw", "extra": "mustache", "accent": "#c4402c"}

var beds: Array[Rect2i] = []
var plots := {}  # tile -> what grows there
var _goods := {}  # crop -> what it gives
var bed_crops: Array = []  # what each bed grows this week
var total := 0
var _goals: Array
var _crops := CropField.new()
var _soil: MultiMesh
var _scenery := BarangayScenery.new()


func build(catalog: Dictionary) -> void:
	title = "Community farm"
	exit = Rect2i(0, 15, 1, 3)
	arrival = Vector2i(2, 16)
	_goals = catalog["barangay"]["goals"]
	for bed: Dictionary in catalog["barangay"]["beds"]:
		beds.append(Rect2i(int(bed["x"]), int(bed["y"]), int(bed["w"]), int(bed["h"])))
	for x: float in [4.0, 14.0, 24.0, 34.0]:
		waters.append(Vector3(x, 0, BarangayScenery.RIVER_Z))
	_lay_out(BarangayScenery.REGION, BarangayScenery.SOLID.values(), BarangayScenery.solid_tiles())
	_scenery.build(beds)
	add_child(_scenery)
	_crops.build(catalog["barangay"]["crops"])
	for crop: String in catalog["crops"]:
		_goods[crop] = catalog["crops"][crop]["produce"]
	add_child(_crops)
	var soil := MultiMeshInstance3D.new()
	soil.multimesh = MultiMesh.new()
	soil.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	soil.multimesh.mesh = CropModels.soil()
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(soil)
	_soil = soil.multimesh
	var captain := Avatar.new()
	captain.name = "KapAndoy"
	captain.position = center(CAPTAIN)
	captain.rotation.y = -0.2
	add_child(captain)
	captain.dress(CAPTAIN_LOOK)
	_grid.set_point_solid(CAPTAIN)


## The carabao, and hens that look for worms.
func fill(visitor: Node3D) -> void:
	var pen := Rect2(BarangayScenery.SOLID["pen"]).grow_individual(-1.0, -1.1, -1.0, -1.0)
	var yard := Rect2(26, 6.2, 5.5, 3.5)
	for look: Array in [["carabao", pen], ["chicken", yard], ["chicken", yard]]:
		var one := Critter.new()
		one.kind = look[0]
		one.player = visitor
		one.quiet = true
		one.info = {"bornAt": 0.0, "grownAt": 1.0}
		one.pen = look[1]
		if look[0] == "chicken":
			one.can_stand = can_stand
		one.position = Vector3(randf_range(one.pen.position.x, one.pen.end.x), 0, randf_range(one.pen.position.y, one.pen.end.y))
		add_child(one)
		one.refresh(2.0, "")


## Everything at once, as the server has it.
func show_field(field: Dictionary, now_ms: float) -> void:
	plots.clear()
	for plot: Dictionary in field["plots"]:
		plots[Vector2i(int(plot["x"]), int(plot["y"]))] = plot
	if field["crops"] != bed_crops:
		bed_crops = field["crops"]
		_scenery.show_crops(bed_crops)
	_set_total(int(field["total"]))
	refresh(now_ms)


## One tile changed, because somebody worked there. Whoever is here sees the water.
## farmer: who did it, when that is the player.
func change(news: Dictionary, now_ms: float, farmer: Node3D = null) -> void:
	var tile := Vector2i(int(news["x"]), int(news["y"]))
	var plot: Variant = news["plot"]
	var before: Dictionary = plots.get(tile, {})
	if plot == null:
		if not before.is_empty():
			FieldFx.harvest(self, center(tile), _crops.ripe_mesh(before["crop"]), _goods[before["crop"]], 3, farmer)
		plots.erase(tile)
	else:
		if plot["watered"] and plots.has(tile) and not plots[tile]["watered"]:
			var can := Watering.new()
			can.position = center(tile)
			add_child(can)
		plots[tile] = plot
	_set_total(int(news["total"]))
	refresh(now_ms)
	if plot != null and before.is_empty():
		FieldFx.plant(self, center(tile), farmer.position if farmer else center(tile))
		_crops.pop(tile)


func _set_total(vegetables: int) -> void:
	total = vegetables
	_scenery.show_total(total, _goals)


func refresh(now_ms: float) -> void:
	_crops.show_crops(plots.values(), now_ms)
	var empty: Array[Vector2i] = []
	for bed in beds:
		for i in bed.get_area():
			var tile := bed.position + Vector2i(i % bed.size.x, i / bed.size.x)
			if not plots.has(tile):
				empty.append(tile)
	if empty.size() != _soil.instance_count or not empty.is_empty():
		_soil.instance_count = empty.size()
		for i in empty.size():
			_soil.set_instance_transform(i, Transform3D(Basis.IDENTITY, center(empty[i])))


func is_bed(tile: Vector2i) -> bool:
	return beds.any(func(bed: Rect2i) -> bool: return bed.has_point(tile))


## What this tile needs: harvest, plant or water. Empty when it only needs time.
func job_at(tile: Vector2i, now_ms: float) -> String:
	if not plots.has(tile):
		return "plant"
	if now_ms >= plots[tile]["readyAt"]:
		return "harvest"
	return "" if plots[tile]["watered"] else "water"


## The nearest ripe tile, else an empty one, else a dry one. (-1, -1) when all is done.
func next_job(from: Vector3, now_ms: float) -> Vector2i:
	var found := {"harvest": [] as Array[Vector2i], "plant": [] as Array[Vector2i], "water": [] as Array[Vector2i], "": [] as Array[Vector2i]}
	for bed in beds:
		for i in bed.get_area():
			var tile := bed.position + Vector2i(i % bed.size.x, i / bed.size.x)
			found[job_at(tile, now_ms)].append(tile)
	for job: String in ["harvest", "plant", "water"]:
		if not found[job].is_empty():
			return _nearest(from, found[job])
	return Place.NONE


## True for a tap on the hall, the board, the crates or the captain.
func at_hall(from: Vector3, direction: Vector3) -> bool:
	return hits_building(Rect2i(CAPTAIN, Vector2i.ONE), from, direction) \
			or ["hall", "board", "crates"].any(func(id: String) -> bool: return hits_building(BarangayScenery.SOLID[id], from, direction))


func map_patches() -> Array:
	var patches := [[Rect2(-20, BarangayScenery.RIVER_Z - 1.2, 80, 2.4), Color("#48acc6")]]
	for way: PackedVector2Array in BarangayScenery.PATHS:
		patches.append([Rect2(way[0], Vector2.ZERO).expand(way[1]).grow(0.7), Color("#d3ab70")])
	for bed in beds:
		patches.append([Rect2(bed), Color("#7b4b2a")])
	patches.append([Rect2(BarangayScenery.SOLID["hall"]), Color("#c99f55")])
	patches.append([Rect2(BarangayScenery.SOLID["pen"]), Color("#b98d57")])
	return patches
