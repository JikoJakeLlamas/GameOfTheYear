class_name CropField
extends Node3D
## Draws growing crops, for the farms and for the barangay farm.

const BAND := 8  # rows of crops that are drawn together
const STAGE_STARTS: Array[float] = [0.0, 0.1, 0.45, 1.0]  # seed, sprout, growing, mature

var drops: MultiMesh  # around crops that somebody watered
var _edging: MultiMesh  # stones around the beds
var _pellets: MultiMesh  # around crops that got fertilizer
var _layers := {}  # [crop, stage, band of rows] -> MultiMesh, made when first needed
var _meshes := {}  # crop -> one mesh per stage
var _drawn := ""
var _pests := {}  # tile -> the bug on it


## `edged` beds have stones around them.
func build(crops: Array, edged := false) -> void:
	if edged:
		var stones := MeshKit.new()
		for i in 4:
			var tint := Color(Color("#b8ab95").darkened(0.13 * fposmod(i * 0.618, 1.0)), MeshKit.STONY)
			stones.box(Vector3(-0.375 + i * 0.25, 0.09, 0.53), Vector3(0.235, 0.17 + 0.03 * (i % 2), 0.13), tint, Vector3(0, 0.08 * (i % 3 - 1), 0))
		_edging = _layer(stones.build(), false)
	for crop: String in crops:
		_meshes[crop] = CropModels.stages(crop)
	var pellets := MeshKit.new()
	for i in 16:
		var turn := i * 2.4
		var at := Vector3(cos(turn), 0, sin(turn)) * (0.2 + 0.013 * i)
		pellets.ball(at + Vector3(0, 0.2, 0), Vector3.ONE * (0.045 + 0.012 * (i % 3)), [Color("#f4f1e4"), Color("#8fd0ea"), Color("#f0c14b")][i % 3], 7)
	_pellets = _layer(pellets.build(), false)
	drops = _layer(Watering.drops(), false)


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
		var beds := {}
		for p: Dictionary in plantings:
			beds[Vector2i(int(p["x"]), int(p["y"]))] = true
		var sides: Array[Transform3D] = []
		for tile: Vector2i in beds:
			for turn in 4:
				if not beds.has(tile + [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][turn]):
					sides.append(Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3(tile.x + 0.5, 0, tile.y + 0.5)))
		_edging.instance_count = sides.size()
		for i in sides.size():
			_edging.set_instance_transform(i, sides[i])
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
