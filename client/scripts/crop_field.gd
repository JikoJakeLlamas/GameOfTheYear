class_name CropField
extends Node3D
## Draws growing crops, for the farms and for the barangay farm.

const BAND := 8  # rows of crops that are drawn together
const POP_WAIT := 0.42  # until the seeds have landed
const STAGE_STARTS: Array[float] = [0.0, 0.1, 0.45, 1.0]  # seed, sprout, growing, mature

var drops: MultiMesh  # around crops that somebody watered
var _edging: MultiMesh  # stones around the beds
var _pellets: MultiMesh  # around crops that got fertilizer
var _layers := {}  # [crop, stage, band of rows] -> MultiMesh, made when first needed
var _meshes := {}  # crop -> one mesh per stage
var _drawn := ""
var _pests := {}  # tile -> the bug on it
var _ground: MultiMesh  # the plowed earth
var _plowed: Array[Vector2i] = []  # the field
var _planted := []  # tiles with a crop
var _growing := {}  # tile -> how long ago its crop came out of the ground, in seconds
var _spots := {}  # tile -> [MultiMesh, index] of what is drawn there


## `edged` beds have stones around them.
func build(crops: Array, edged := false) -> void:
	if edged:
		_edging = _layer(Models.copy("crops", "edge", Models.look()), false)
		_ground = _layer(CropModels.soil(), false)
	for crop: String in crops:
		_meshes[crop] = CropModels.stages(crop, not edged)
	var pellets := MeshKit.new()
	for i in 16:
		var turn := i * 2.4
		var at := Vector3(cos(turn), 0, sin(turn)) * (0.2 + 0.013 * i)
		pellets.ball(at + Vector3(0, 0.2, 0), Vector3.ONE * (0.045 + 0.012 * (i % 3)), [Color("#f4f1e4"), Color("#8fd0ea"), Color("#f0c14b")][i % 3], 7)
	_pellets = _layer(pellets.build(), false)
	drops = _layer(Watering.drops(), false)


## The plowed field, with stones around it. Crops then need no stones of their own.
func show_ground(tiles: Array[Vector2i]) -> void:
	_plowed = tiles
	_lay_ground()


## Earth under the field, and under crops that grow outside of it on older farms.
func _lay_ground() -> void:
	var beds := {}
	for tile in _plowed:
		beds[tile] = true
	for tile: Vector2i in _planted:
		beds[tile] = true
	var tiles := beds.keys()
	_ground.instance_count = tiles.size()
	for i in tiles.size():
		# Turned around now and then, so the earth does not repeat.
		_ground.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * ((tiles[i].x * 7 + tiles[i].y * 5) % 2)), Vector3(tiles[i].x + 0.5, -0.02, tiles[i].y + 0.5)))
	_lay_stones(tiles)


func _lay_stones(tiles: Array) -> void:
	var beds := {}
	for tile: Vector2i in tiles:
		beds[tile] = true
	var sides: Array[Transform3D] = []
	for tile: Vector2i in beds:
		for turn in 4:
			if not beds.has(tile + [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][turn]):
				sides.append(Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3(tile.x + 0.5, 0, tile.y + 0.5)))
	_edging.instance_count = sides.size()
	for i in sides.size():
		_edging.set_instance_transform(i, sides[i])


## The crop on this tile comes out of the ground with a bounce.
func pop(tile: Vector2i) -> void:
	_growing[tile] = 0.0
	_bounce()


func _process(delta: float) -> void:
	if _growing.is_empty():
		return
	for tile: Vector2i in _growing.keys():
		_growing[tile] += delta
	_bounce()
	for tile: Vector2i in _growing.keys():
		if _growing[tile] > POP_WAIT + 0.8:
			_growing.erase(tile)


func _bounce() -> void:
	for tile: Vector2i in _growing:
		if not _spots.has(tile):
			continue
		var t: float = clampf((_growing[tile] - POP_WAIT) / 0.75, 0.0, 1.0)
		var tall := 1.0 if t >= 1.0 else 0.001 if t <= 0.0 else 1.0 - exp(-6.0 * t) * cos(t * 15.0)
		var wide := 1.0 if t >= 1.0 else maxf(0.001, minf(1.0, t * 5.0) * (1.0 + (1.0 - tall) * 0.35))
		var multi: MultiMesh = _spots[tile][0]
		multi.set_instance_transform(_spots[tile][1], Transform3D(Basis.from_scale(Vector3(wide, tall, wide)), Vector3(tile.x + 0.5, 0, tile.y + 0.5)))


## The ripe plant without its earth, for when it is pulled out.
func ripe_mesh(crop: String) -> Mesh:
	return CropModels.pulled(crop)


## 0 seed, 1 sprout, 2 growing, 3 ripe.
static func stage_of(planting: Dictionary, now_ms: float) -> int:
	var progress: float = (now_ms - planting["plantedAt"]) / (planting["readyAt"] - planting["plantedAt"])
	var stage := 0
	for i in STAGE_STARTS.size():
		if progress >= STAGE_STARTS[i]:
			stage = i
	return stage


## The kind of bug on a crop right now, or empty. One that would come after the crop is ripe never does.
static func pest_on(planting: Dictionary, now_ms: float) -> String:
	var kind: Variant = planting.get("pest")
	return kind if kind != null and now_ms >= planting["pestAt"] and planting["pestAt"] < planting["readyAt"] else ""


func _show_pests(plantings: Array, now_ms: float) -> void:
	var here := {}
	for p: Dictionary in plantings:
		var kind := pest_on(p, now_ms)
		if not kind.is_empty():
			var tile := Vector2i(int(p["x"]), int(p["y"]))
			here[tile] = true
			if not _pests.has(tile):
				_pests[tile] = Pest.on(kind, _spot(p), 0.45 if stage_of(p, now_ms) >= 2 else 0.18)
				add_child(_pests[tile])
	for tile: Vector2i in _pests.keys():
		if not here.has(tile):
			(_pests[tile] as Pest).leave()
			_pests.erase(tile)


## Cheap to call often: it only draws again when something looks different.
func show_crops(plantings: Array, now_ms: float) -> void:
	_show_pests(plantings, now_ms)
	var places := {}
	for p: Dictionary in plantings:
		if _meshes.has(p["crop"]):
			var key := [p["crop"], stage_of(p, now_ms), int(p["y"]) / BAND]
			if not places.has(key):
				places[key] = []
			places[key].append(_spot(p))
	var fed := plantings.filter(func(p: Dictionary) -> bool: return p.get("fertilized", false))
	var wet := plantings.filter(func(p: Dictionary) -> bool: return p["watered"] and now_ms < p["readyAt"])
	var signature := str(places, fed.size(), wet.size())
	if signature == _drawn:
		return
	_drawn = signature
	if _edging:
		_planted = plantings.map(func(p: Dictionary) -> Vector2i: return Vector2i(int(p["x"]), int(p["y"])))
		_lay_ground()
	_spots.clear()
	_pellets.instance_count = fed.size()
	for i in fed.size():
		_pellets.set_instance_transform(i, Transform3D(Basis.IDENTITY, _spot(fed[i])))
	drops.instance_count = wet.size()
	for i in wet.size():
		drops.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3), _spot(wet[i])))
	for key: Array in places:
		if not _layers.has(key):
			_layers[key] = _layer(_meshes[key[0]][key[1]], key[1] >= 2 and not Graphics.saves_work(), MeshKit.windy(0.1, 0.17))
	for key: Array in _layers:
		var multi: MultiMesh = _layers[key]
		var spots: Array = places.get(key, [])
		multi.instance_count = spots.size()
		for i in spots.size():
			multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
			_spots[Vector2i(floori(spots[i].x), floori(spots[i].z))] = [multi, i]
	_bounce()


func _spot(p: Dictionary) -> Vector3:
	return Vector3(int(p["x"]) + 0.5, 0, int(p["y"]) + 0.5)


func _layer(mesh: Mesh, shadows: bool, look: Material = null) -> MultiMesh:
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = MultiMesh.new()
	layer.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	layer.multimesh.mesh = mesh
	if look:
		if not mesh.has_meta("own_wind"):
			layer.material_override = look
	if not shadows:
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	return layer.multimesh
