class_name CropField
extends Node3D
## Draws growing crops, for the farms and for the barangay farm.

const BAND := 8  # rows of crops that are drawn together
const STAGE_STARTS: Array[float] = [0.0, 0.1, 0.45, 1.0]  # seed, sprout, growing, mature

var drops: MultiMesh  # around crops that somebody watered
var _pellets: MultiMesh  # around crops that got fertilizer
var _layers := {}  # [crop, stage, band of rows] -> MultiMesh, made when first needed
var _meshes := {}  # crop -> one mesh per stage
var _drawn := ""


func build(crops: Array) -> void:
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


## Cheap to call often: it only draws again when something looks different.
func show_crops(plantings: Array, now_ms: float) -> void:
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
	_pellets.instance_count = fed.size()
	for i in fed.size():
		_pellets.set_instance_transform(i, Transform3D(Basis.IDENTITY, _spot(fed[i])))
	drops.instance_count = wet.size()
	for i in wet.size():
		drops.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3), _spot(wet[i])))
	for key: Array in places:
		if not _layers.has(key):
			_layers[key] = _layer(_meshes[key[0]][key[1]], key[1] >= 2, MeshKit.windy(0.1, 0.17))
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
		layer.material_override = look
	if not shadows:
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	return layer.multimesh
