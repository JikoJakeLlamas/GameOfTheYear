class_name Farm
extends Place
## The player's plot: crops, walkable tiles and paths. Never decides game outcomes.

const YOUNG_FROM := 0.3  # a sapling is a young tree after this part of its growing
const BAND := 8  # rows of crops that are drawn together
const STAGE_STARTS: Array[float] = [0.0, 0.1, 0.45, 1.0]  # seed, sprout, growing, mature

var size := 20  # tiles from west to east
var rows := 0  # and from north to south. More land adds rows.
var land := 0
var mail := false:  # a gift waits in the mailbox
	set(value):
		mail = value
		_scenery.show_mail(value)
var trophies := []:
	set(value):
		if value != trophies:
			trophies = value
			_scenery.show_trophies(value)
var for_sale := false  # a sign offers more land
var _land_tiers: Array
var house: Rect2i
var market: Rect2i
var plantings: Array = []
var _drops: MultiMesh  # around crops that a friend watered
var _pellets: MultiMesh  # around crops that got fertilizer
var decor := {}  # tile -> kind
var trees := {}  # tile -> what the server says about the tree
var _tree_layers := {}  # kind -> one MultiMesh per stage
var _trees_drawn := ""
var _solid_kinds := {}
var _scenery: Scenery
var _paint := ""
var _decor_layers := {}  # mesh name -> MultiMesh
var _layers := {}  # [crop, stage, band of rows] -> MultiMesh, made when first needed
var _crop_meshes := {}  # crop -> one mesh per stage
var _drawn := ""
var _overlay: MeshInstance3D


func build(catalog: Dictionary, first_land := 1) -> void:
	size = int(catalog["farm"]["size"])
	house = _rect(catalog["farm"]["house"])
	market = _rect(catalog["farm"]["market"])
	title = "My Farm"
	waters = [Vector3(-5, 0, 16), Vector3(Scenery.POOL.x, 0, Scenery.POOL.z)]
	_land_tiers = catalog["land"]
	set_land(first_land)
	for kind: String in catalog["decor"]:
		_solid_kinds[kind] = catalog["decor"][kind]["solid"]
	for part: String in DecorModels.PARTS + ["lamplight"]:
		var holder := MultiMeshInstance3D.new()
		holder.multimesh = MultiMesh.new()
		holder.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		holder.multimesh.mesh = MeshKit.light_pool() if part == "lamplight" else DecorModels.mesh(part)
		if part in ["flowers", "bush"]:
			holder.material_override = MeshKit.windy(0.2, 0.05)
		add_child(holder)
		_decor_layers[part] = holder.multimesh
	for crop: String in catalog["crops"]:
		_crop_meshes[crop] = CropModels.stages(crop)
	var pellets := MeshKit.new()
	for i in 16:
		var turn := i * 2.4
		var at := Vector3(cos(turn), 0, sin(turn)) * (0.2 + 0.013 * i)
		pellets.ball(at + Vector3(0, 0.2, 0), Vector3.ONE * (0.045 + 0.012 * (i % 3)), [Color("#f4f1e4"), Color("#8fd0ea"), Color("#f0c14b")][i % 3], 7)
	var ground := MultiMeshInstance3D.new()
	ground.multimesh = MultiMesh.new()
	ground.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	ground.multimesh.mesh = pellets.build()
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	_pellets = ground.multimesh
	var wet := MultiMeshInstance3D.new()
	wet.multimesh = MultiMesh.new()
	wet.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	wet.multimesh.mesh = Watering.drops()
	wet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wet)
	_drops = wet.multimesh
	_solid_kinds["tree"] = true
	for kind: String in catalog["trees"]:
		_tree_layers[kind] = []
		for mesh in TreeModels.stages(kind):
			var layer := MultiMeshInstance3D.new()
			layer.multimesh = MultiMesh.new()
			layer.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			layer.multimesh.mesh = mesh
			layer.material_override = MeshKit.windy(0.05, 0.6)
			add_child(layer)
			_tree_layers[kind].append(layer.multimesh)
	var line := Image.create(48, 48, true, Image.FORMAT_RGBA8)
	line.fill(Color(1, 1, 1, 0.12))
	line.fill_rect(Rect2i(0, 0, 48, 2), Color.WHITE)
	line.fill_rect(Rect2i(0, 0, 2, 48), Color.WHITE)
	line.generate_mipmaps()
	((_overlay.mesh as PlaneMesh).material as StandardMaterial3D).albedo_texture = ImageTexture.create_from_image(line)


## Lays out the farm for this much land. Call set_decor, set_trees and paint_house afterwards.
func set_land(tier: int) -> void:
	if tier == land:
		return
	land = tier
	rows = int(_land_tiers[tier - 1]["rows"])
	exit = Rect2i(8, rows + 5, 4, 1)
	arrival = Vector2i(10, rows + 1)
	var selling := for_sale and tier < _land_tiers.size()
	var plants := Scenery.trees(rows)
	_lay_out(Scenery.yard(rows), [house, market] + Scenery.SOLID.values() + Scenery.PENS.values(), plants[0] + plants[1] + [Scenery.MAILBOX] + ([_sale_tile()] if selling else []))
	decor = {}
	trees = {}
	_paint = ""
	if _scenery:
		_scenery.free()
	_scenery = Scenery.new()
	_scenery.build(house, market, rows, selling)
	add_child(_scenery)
	_scenery.show_mail(mail)
	_scenery.show_trophies(trophies)
	if _overlay == null:
		_overlay = _sheet(Vector2(size, rows), Color(1, 1, 1, 0.35))
	var sheet: PlaneMesh = _overlay.mesh
	sheet.size = Vector2(size, rows)
	(sheet.material as StandardMaterial3D).uv1_scale = Vector3(size, rows, 1)
	_overlay.position = Vector3(size / 2.0, 0.04, rows / 2.0)


func _sale_tile() -> Vector2i:
	return Scenery.SALE + Vector2i(0, rows - Scenery.FIRST_ROWS)


func hits_sale_sign(from: Vector3, direction: Vector3) -> bool:
	return for_sale and land < _land_tiers.size() and hits_building(Rect2i(_sale_tile() - Vector2i(1, 0), Vector2i(3, 1)), from, direction)


func hits_mailbox(from: Vector3, direction: Vector3) -> bool:
	return hits_building(Rect2i(Scenery.MAILBOX, Vector2i.ONE), from, direction)


## What the minimap draws, bottom first: [area, color] pairs.
func map_patches() -> Array:
	var sand := Color("#d3ab70")
	var patches := [
		[Rect2(-1.8, 5, 23.8, 1.2), sand], [Rect2(-1.8, rows + 0.8, 23.8, 1.2), sand], [Rect2(-2, 5, 1.2, rows - 3), sand],
		[Rect2(21, 5, 1.2, rows - 3), sand], [Rect2(9.4, rows + 2, 1.2, 12), sand],
		[Rect2(22, 5.6, 18.2, 1.2), sand], [Rect2(39, 0, 1.2, 17), sand],
		[Rect2(house), Scenery.ROOF], [Rect2(market), Color("#f1b13c")],
	]
	for name_of: String in Scenery.SOLID:
		var color: Color = {"pond": Color("#48acc6"), "greenhouse": Color("#d5eef5"), "barn": Color("#a02a24")}.get(name_of, Color(Scenery.DARK_WOOD, 1.0))
		patches.append([Rect2(Scenery.SOLID[name_of]), color])
	for kind: String in Scenery.PENS:
		patches.append([Rect2(Scenery.PENS[kind]), Color("#b98d57")])
	patches.append([Rect2(Scenery.POOL.x - 1.4, Scenery.POOL.z - 1.4, 2.8, 2.8), Color("#48acc6")])
	for p: Dictionary in plantings:
		patches.append([Rect2(p["x"], p["y"], 1, 1), Color("#7b4b2a")])
	for tile: Vector2i in trees:
		patches.append([Rect2(tile, Vector2.ONE), Color("#2f6b28")])
	return patches


func is_field(tile: Vector2i) -> bool:
	return Rect2i(0, 0, size, rows).has_point(tile) and is_open(tile) and not decor.has(tile)


## The kind of animal whose pen covers this tile, or empty.
func pen_at(tile: Vector2i) -> String:
	for kind: String in Scenery.PENS:
		if Scenery.PENS[kind].has_point(tile):
			return kind
	return ""


## Shows where crops can go while a seed is selected.
func show_grid(shown: bool) -> void:
	_overlay.visible = shown


func planting_at(tile: Vector2i) -> Dictionary:
	for p: Dictionary in plantings:
		if int(p["x"]) == tile.x and int(p["y"]) == tile.y:
			return p
	return {}


func paint_house(look: Dictionary) -> void:
	if str(look) != _paint:
		_paint = str(look)
		_scenery.paint_house(Color(look["roof"]), Color(look["walls"]))


func set_decor(list: Array) -> void:
	var fresh := {}
	for d: Dictionary in list:
		fresh[Vector2i(int(d["x"]), int(d["y"]))] = d["kind"]
	if fresh == decor:
		return
	for tile: Vector2i in decor:
		_grid.set_point_solid(tile, false)
	decor = fresh
	var spots := {}
	for part: String in _decor_layers:
		spots[part] = []
	for tile: Vector2i in decor:
		var kind: String = decor[tile]
		_grid.set_point_solid(tile, _solid_kinds.get(kind, false))
		if spots.has(kind):
			spots[kind].append(center(tile))
		if kind in ["lamp", "campfire", "parol", "christmas_tree", "pumpkin", "cauldron"]:
			spots["lamplight"].append(center(tile) + Vector3(0, 0.06, 0))
		if kind == "fence":
			# Rails reach halfway to each neighboring fence. One that stands alone gets a short piece.
			var alone := true
			for turn in 4:
				if decor.get(tile + [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN][turn]) == "fence":
					spots["rail"].append([center(tile), turn])
					alone = false
			if alone:
				spots["rail"].append([center(tile), 0])
				spots["rail"].append([center(tile), 2])
	for part: String in _decor_layers:
		var multi: MultiMesh = _decor_layers[part]
		multi.instance_count = spots[part].size()
		for i in spots[part].size():
			var spot: Variant = spots[part][i]
			multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, spot[1] * PI / 2.0), spot[0]) if spot is Array else Transform3D(Basis.IDENTITY, spot))


func set_trees(list: Array) -> void:
	var fresh := {}
	for t: Dictionary in list:
		fresh[Vector2i(int(t["x"]), int(t["y"]))] = t
	for tile: Vector2i in trees:
		if not fresh.has(tile):
			_grid.set_point_solid(tile, false)
	for tile: Vector2i in fresh:
		_grid.set_point_solid(tile, true)
	trees = fresh


## The tree under a tap, or (-1, -1).
func tree_under(from: Vector3, direction: Vector3) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := INF
	for tile: Vector2i in trees:
		var bounds := AABB(center(tile) + Vector3(-0.5, 0, -0.5), Vector3(1.0, 1.7, 1.0))
		var hit: Variant = bounds.intersects_ray(from, direction)
		if hit != null and from.distance_to(hit) < best_distance:
			best = tile
			best_distance = from.distance_to(hit)
	return best


## The shortest way to stand next to a tile. Empty when there is none, or when already there.
func path_beside(from: Vector3, tile: Vector2i) -> PackedVector3Array:
	var best := PackedVector3Array()
	for step: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		if tile_at(from) == tile + step:
			return PackedVector3Array()
		if is_open(tile + step):
			var way := path(from, tile + step)
			if not way.is_empty() and (best.is_empty() or way.size() < best.size()):
				best = way
	return best


## 0 sapling, 1 young, 2 grown, 3 with fruit.
func tree_stage(tree: Dictionary, now_ms: float) -> int:
	if now_ms >= tree["readyAt"]:
		return 3
	if now_ms >= tree["grownAt"]:
		return 2
	return 1 if (now_ms - tree["plantedAt"]) / (tree["grownAt"] - tree["plantedAt"]) >= YOUNG_FROM else 0


func _draw_trees(now_ms: float) -> void:
	var places := {}
	for kind: String in _tree_layers:
		places[kind] = [[], [], [], []]
	for tile: Vector2i in trees:
		if places.has(trees[tile]["kind"]):
			places[trees[tile]["kind"]][tree_stage(trees[tile], now_ms)].append(tile)
	if str(places) == _trees_drawn:
		return
	_trees_drawn = str(places)
	for kind: String in _tree_layers:
		for stage in 4:
			var multi: MultiMesh = _tree_layers[kind][stage]
			multi.instance_count = places[kind][stage].size()
			for i in multi.instance_count:
				multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, center(places[kind][stage][i])))


## Why nothing can be built here, as an error name, or empty when it can.
func why_not_build(kind: String, tile: Vector2i, player_tile: Vector2i) -> String:
	if not Rect2i(0, 0, size, rows).has_point(tile) or house.has_point(tile) or market.has_point(tile):
		return "outside_field"
	if decor.has(tile) or trees.has(tile) or not planting_at(tile).is_empty():
		return "tile_occupied"
	if not _solid_kinds[kind]:
		return ""
	if tile == player_tile:
		return "you_are_here"
	var before := _reachable()
	_grid.set_point_solid(tile, true)
	var after := _reachable()
	_grid.set_point_solid(tile, false)
	return "" if after >= before - 1 else "closes_off"


## How many tiles can be walked to from the gate.
func _reachable() -> int:
	var seen := {exit.position: true}
	var queue: Array[Vector2i] = [exit.position]
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]:
			if not seen.has(tile + step) and is_open(tile + step):
				seen[tile + step] = true
				queue.append(tile + step)
	return seen.size()


## Nearest ripe crop or fruit, or (-1, -1).
func nearest_ripe(from: Vector3, now_ms: float) -> Vector2i:
	var tiles: Array[Vector2i] = []
	for p: Dictionary in plantings:
		if now_ms >= p["readyAt"]:
			tiles.append(Vector2i(int(p["x"]), int(p["y"])))
	for tile: Vector2i in trees:
		if now_ms >= trees[tile]["readyAt"]:
			tiles.append(tile)
	return _nearest(from, tiles)


## Nearest crop that still grows and was not watered, or (-1, -1).
func nearest_dry(from: Vector3, now_ms: float) -> Vector2i:
	var tiles: Array[Vector2i] = []
	for p: Dictionary in plantings:
		if now_ms < p["readyAt"] and not p["watered"]:
			tiles.append(Vector2i(int(p["x"]), int(p["y"])))
	return _nearest(from, tiles)


## Nearest empty field tile, or (-1, -1).
func nearest_empty(from: Vector3) -> Vector2i:
	var used := {}
	for p: Dictionary in plantings:
		used[Vector2i(int(p["x"]), int(p["y"]))] = true
	var tiles: Array[Vector2i] = []
	for x in size:
		for y in rows:
			var tile := Vector2i(x, y)
			if is_field(tile) and not used.has(tile):
				tiles.append(tile)
	return _nearest(from, tiles)


func _nearest(from: Vector3, tiles: Array[Vector2i]) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := INF
	for tile in tiles:
		var distance := from.distance_squared_to(center(tile))
		if distance < best_distance:
			best = tile
			best_distance = distance
	return best


func stage_of(planting: Dictionary, now_ms: float) -> int:
	var progress: float = (now_ms - planting["plantedAt"]) / (planting["readyAt"] - planting["plantedAt"])
	var stage := 0
	for i in STAGE_STARTS.size():
		if progress >= STAGE_STARTS[i]:
			stage = i
	return stage


## Redraws only when a crop appears, disappears or changes stage.
func refresh(now_ms: float) -> void:
	_draw_trees(now_ms)
	var places := {}
	for p: Dictionary in plantings:
		if _crop_meshes.has(p["crop"]):
			var key := [p["crop"], stage_of(p, now_ms), int(p["y"]) / BAND]
			if not places.has(key):
				places[key] = []
			places[key].append(center(Vector2i(int(p["x"]), int(p["y"]))))
	var fed := plantings.filter(func(p: Dictionary) -> bool: return p["fertilized"])
	var wet := plantings.filter(func(p: Dictionary) -> bool: return p["watered"] and now_ms < p["readyAt"])
	var signature := str(places, fed.size(), wet.size())
	if signature == _drawn:
		return
	_drawn = signature
	_pellets.instance_count = fed.size()
	for i in fed.size():
		_pellets.set_instance_transform(i, Transform3D(Basis.IDENTITY, center(Vector2i(int(fed[i]["x"]), int(fed[i]["y"])))))
	_drops.instance_count = wet.size()
	for i in wet.size():
		_drops.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3), center(Vector2i(int(wet[i]["x"]), int(wet[i]["y"])))))
	for key: Array in places:
		if not _layers.has(key):
			var layer := MultiMeshInstance3D.new()
			layer.multimesh = MultiMesh.new()
			layer.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			layer.multimesh.mesh = _crop_meshes[key[0]][key[1]]
			layer.material_override = MeshKit.windy(0.1, 0.17)
			if key[1] < 2:
				layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(layer)
			_layers[key] = layer.multimesh
	for key: Array in _layers:
		var multi: MultiMesh = _layers[key]
		var spots: Array = places.get(key, [])
		multi.instance_count = spots.size()
		for i in spots.size():
			multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))


func _rect(r: Dictionary) -> Rect2i:
	return Rect2i(int(r["x"]), int(r["y"]), int(r["w"]), int(r["h"]))
