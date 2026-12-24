class_name GlassRoom
extends HouseRoom
## The inside of the greenhouse: rows of pots between walls of glass. A piece is a pot here: {"pot": number}.

const IN_ROW := 6
const RIM := 0.34  # how high the planters are

var pots := {}  # number -> what grows in it
var _count := 0
var _plants: Node3D
var _shown := ""
static var _meshes := {}


## step: how far the owner built it, from 1.
func build(catalog: Dictionary, step := 1) -> void:
	_rules = catalog["greenhouse"]
	_tier = step
	_count = int(_rules["steps"][step - 1]["pots"])
	var rows := _count / IN_ROW
	_size = Vector2i(IN_ROW + 2, rows * 2 + 3)
	_door = Rect2i(3, _size.y - 1, 2, 1)
	exit = Rect2i(3, _size.y, 2, 1)
	arrival = Vector2i(3, _size.y - 2)
	var solid := [Rect2i(0, 0, _size.x, 1), Rect2i(0, _size.y, 3, 1), Rect2i(5, _size.y, _size.x - 5, 1)]
	for row in rows:
		solid.append(Rect2i(1, 2 + row * 2, IN_ROW, 1))
	_lay_out(Rect2i(0, 0, _size.x, _size.y + 1), solid, [])
	_house()


func fitting_zoom() -> float:
	return minf(1.7, 10.9 / _size.y)


func furnish(_room: Dictionary, _trophies: Array) -> void:
	pass


func area(piece: Dictionary) -> Rect2i:
	var pot := int(piece["pot"])
	return Rect2i(1 + pot % IN_ROW, 2 + pot / IN_ROW * 2, 1, 1)


func piece_at(from: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	for pot in _count:
		var tile := area({"pot": pot}).position
		var hit: Variant = AABB(Vector3(tile.x, 0, tile.y), Vector3(1, 0.8, 1)).intersects_ray(from, direction)
		if hit != null and from.distance_to(hit) < nearest:
			nearest = from.distance_to(hit)
			best = {"pot": pot}
	return best


func empty_pots() -> Array:
	return range(_count).filter(func(pot: int) -> bool: return not pots.has(pot))


## Cheap to call often: it only draws again when something looks different.
func show_pots(list: Array, now_ms: float) -> void:
	pots = {}
	var looks := {}
	for plant: Dictionary in list:
		pots[int(plant["pot"])] = plant
		looks[int(plant["pot"])] = [plant["plant"], CropField.stage_of(plant, now_ms)]
	if _plants and str(looks) == _shown:
		return
	_shown = str(looks)
	if _plants:
		_plants.free()
	_plants = Node3D.new()
	add_child(_plants)
	for pot in _count:
		var model := MeshInstance3D.new()
		model.mesh = _mesh(looks.get(pot, ["", 0]))
		var tile := area({"pot": pot}).position
		model.position = Vector3(tile.x + 0.5, RIM - 0.1, tile.y + 0.5)
		model.scale = Vector3(0.9, 1.0, 0.86)
		_plants.add_child(model)


static func _mesh(look: Array) -> Mesh:
	if not _meshes.has(look[0]):
		_meshes[look[0]] = [CropModels.soil()] if look[0] == "" else CropModels.stages(look[0])
	return _meshes[look[0]][look[1]]


func map_patches() -> Array:
	var patches := [[Rect2(-30, -30, 70, 70), Color("#7cb84a")], [Rect2(Vector2.ZERO, _size), Color("#d9cfba")], [Rect2(exit), Color("#d3ab70")], [Rect2(0, 0, _size.x, 1), Color("#7b4b2a")]]
	for pot in range(0, _count, IN_ROW):
		patches.append([Rect2(1, 2 + pot / IN_ROW * 2, IN_ROW, 1), Color("#5fa03c")])
	return patches


func _house() -> void:
	var kit := MeshKit.new()
	var w := float(_size.x)
	var h := float(_size.y)
	var white := Color("#f4f8f6", MeshKit.WOODEN)
	var wood := Color("#a8703f", MeshKit.WOODEN)
	kit.box(Vector3(w / 2.0, -0.62, h / 2.0), Vector3(90, 0.2, 90), Color("#6fae43"))
	kit.box(Vector3(w / 2.0, -0.3, h / 2.0), Vector3(w + 0.7, 0.5, h + 0.7), Landscape.STONE)
	for x in _size.x:
		for y in _size.y:
			var tint := Color("#dccfb8", MeshKit.SCUFFED) if (x + y) % 2 else Color("#cdbda2", MeshKit.SCUFFED)
			kit.box(Vector3(x + 0.5, -0.05, y + 0.5), Vector3(0.97, 0.1, 0.97), tint)
	# The bushes and flowers outside.
	for i in 34:
		var side := i % 2
		var out := 1.6 + 2.3 * fposmod(i * 0.618, 1.0)
		var at := Vector3(-out if side == 0 else w + out, -0.4, -1.4 + i * (h + 2.0) / 34.0)
		kit.crown(at, Vector3(1.2, 0.9, 1.1) * (0.8 + 0.45 * fposmod(i * 0.37, 1.0)), Color("#5aa03c").lightened(0.06 * (i % 3)), 4, 7, true)
		for k in 3:
			kit.ball(at + Vector3(cos(k * 2.1 + i) * 0.4, 0.42, sin(k * 2.1 + i) * 0.4), Vector3.ONE * 0.16, [Color("#f07fb4"), Color("#fff6fa"), Color("#ffd65c"), Color("#a987e0")][i % 4], 8)
	for i in 9:
		kit.crown(Vector3(-0.6 + i * (w + 1.2) / 8.0, -0.3, -1.5), Vector3(1.3, 1.0, 1.1), Color("#4f9638").lightened(0.07 * (i % 2)), 4, 7, true)
	# A low wall, white posts and rails, and a gable at the back.
	kit.box(Vector3(w / 2.0, 0.2, -0.1), Vector3(w + 0.4, 0.4, 0.2), Landscape.STONE)
	for side: float in [-0.1, w + 0.1]:
		kit.box(Vector3(side, 0.2, h / 2.0), Vector3(0.2, 0.4, h), Landscape.STONE)
		for i in _size.y + 1:
			kit.box(Vector3(side, TALL / 2.0, i), Vector3(0.1, TALL, 0.08), white)
		for y: float in [0.43, 1.5, TALL]:
			kit.box(Vector3(side, y, h / 2.0), Vector3(0.14, 0.08, h + 0.1), white)
	var peak := TALL + 1.25
	for i in _size.x + 1:
		var top := lerpf(TALL, peak, 1.0 - absf(i - w / 2.0) / (w / 2.0))
		kit.box(Vector3(i, top / 2.0, -0.1), Vector3(0.08, top, 0.1), white)
	for y: float in [0.43, 1.5, TALL]:
		kit.box(Vector3(w / 2.0, y, -0.1), Vector3(w + 0.2, 0.08, 0.14), white)
	for side: float in [-1.0, 1.0]:
		var slope := atan2(peak - TALL, w / 2.0)
		kit.box(Vector3(w / 2.0 + side * w / 4.0, (TALL + peak) / 2.0, -0.1), Vector3(w / 2.0 / cos(slope) + 0.2, 0.12, 0.2), white, Vector3(0, 0, -side * slope))
	kit.ball(Vector3(w / 2.0, peak + 0.16, -0.1), Vector3(0.22, 0.3, 0.22), Color("#f0c14b"), 14)
	# The front: low stone with a gap for the door.
	for part: Array in [[0.0, 3.0], [5.0, w]]:
		kit.box(Vector3((part[0] + part[1]) / 2.0, 0.1, h + 0.1), Vector3(part[1] - part[0] + 0.2, 0.3, 0.2), Landscape.STONE)
		kit.box(Vector3((part[0] + part[1]) / 2.0, 0.28, h + 0.1), Vector3(part[1] - part[0] + 0.3, 0.07, 0.28), white)
	for x: float in [3.0, 5.0]:
		kit.box(Vector3(x, 0.38, h + 0.1), Vector3(0.22, 0.8, 0.28), white)
		kit.ball(Vector3(x, 0.86, h + 0.1), Vector3.ONE * 0.22, Color("#f0c14b"), 14)
	kit.box(Vector3(4.0, -0.04, h + 0.5), Vector3(2.3, 0.12, 1.0), Landscape.STONE)
	_bench(kit, wood)
	for pot in _count:
		var tile := area({"pot": pot}).position
		var at := Vector3(tile.x + 0.5, 0, tile.y + 0.5)
		kit.box(at + Vector3(0, RIM / 2.0, 0), Vector3(0.94, RIM - 0.04, 0.9), wood.darkened(0.08 * (pot % 2)))
		for z: float in [-0.44, 0.44]:
			kit.box(at + Vector3(0, RIM - 0.02, z), Vector3(0.98, 0.09, 0.08), wood.lightened(0.18))
			kit.box(at + Vector3(0, RIM * 0.45, z * 1.03), Vector3(0.96, 0.03, 0.03), Landscape.DARK_WOOD)
		for x: float in [-0.455, 0.455]:
			kit.box(at + Vector3(x, RIM - 0.02, 0), Vector3(0.07, 0.09, 0.9), wood.lightened(0.18))
	add_child(kit.node())
	var glass := MeshKit.new()
	glass.box(Vector3(w / 2.0, 1.56, -0.1), Vector3(w, 2.24, 0.03), Color.WHITE)
	for side: float in [-0.1, w + 0.1]:
		glass.box(Vector3(side, 1.56, h / 2.0), Vector3(0.03, 2.24, h), Color.WHITE)
	var gable := PackedVector2Array([Vector2(-w / 2.0, 0), Vector2(w / 2.0, 0), Vector2(0, peak - TALL)])
	glass.wall(Vector3(w / 2.0, TALL, -0.1), gable, Color.WHITE)
	var panes := glass.node()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.9, 0.98, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.1
	panes.material_override = material
	panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panes)


## Along the back wall: a potting table with pots, a can and tools, and baskets that hang from the rail.
func _bench(kit: MeshKit, wood: Color) -> void:
	var w := float(_size.x)
	kit.box(Vector3(w / 2.0, 0.72, 0.42), Vector3(w - 0.5, 0.08, 0.68), wood.lightened(0.12))
	kit.box(Vector3(w / 2.0, 0.24, 0.42), Vector3(w - 0.7, 0.06, 0.58), wood)
	for i in 5:
		for z: float in [0.16, 0.68]:
			kit.box(Vector3(0.4 + i * (w - 0.8) / 4.0, 0.36, z), Vector3(0.09, 0.72, 0.09), wood.darkened(0.12))
	var clay := Color("#cf7448")
	for i in 7:
		var at := Vector3(0.75 + i * 1.08, 0.76, 0.36)
		if i == 3:
			continue
		kit.tube(at + Vector3(0, 0.12, 0), 0.11, 0.16, 0.24, clay.darkened(0.06 * (i % 2)), Vector3.ZERO, 18)
		kit.ring(at + Vector3(0, 0.23, 0), 0.155, 0.03, clay.lightened(0.1), Vector3.ZERO, 18)
		kit.crown(at + Vector3(0, 0.4, 0), Vector3(0.42, 0.34, 0.38), Color("#5aa03c").lightened(0.05 * (i % 3)), 4, 7, true)
		for k in 5:
			var turn := k * 2.4 + i
			kit.ball(at + Vector3(cos(turn) * 0.13, 0.5 + 0.03 * (k % 2), sin(turn) * 0.11 + 0.05), Vector3.ONE * 0.085, [Color("#e2574c"), Color("#fff3f7"), Color("#f0b63a"), Color("#f07fb4")][i % 4], 9)
	for i in 6:  # empty pots and sacks below
		var at := Vector3(0.9 + i * 1.22, 0.27, 0.44)
		if i % 2:
			kit.ball(at + Vector3(0, 0.17, 0), Vector3(0.52, 0.4, 0.4), Color("#d9bd8b", MeshKit.CLOTH), 14)
		else:
			for k in 3:
				kit.tube(at + Vector3(0, 0.1 + k * 0.06, 0), 0.1, 0.14, 0.17, clay.darkened(0.05 * k), Vector3.ZERO, 16)
	var can := Vector3(w / 2.0, 0.76, 0.42)
	kit.tube(can + Vector3(0, 0.15, 0), 0.17, 0.15, 0.3, Color("#4f93a8"), Vector3.ZERO, 20)
	kit.pipe(can + Vector3(0.13, 0.08, 0), can + Vector3(0.42, 0.34, 0), 0.03, Color("#4f93a8"))
	kit.tube(can + Vector3(0.44, 0.36, 0), 0.04, 0.075, 0.06, Color("#6fb4c8"), Vector3(0, 0, -0.85), 14)
	kit.ring(can + Vector3(-0.16, 0.2, 0), 0.12, 0.02, Color("#3f7a8c"), Vector3(PI / 2.0, 0, 0), 16)
	for x: float in ([1.5, w - 1.5] if _tier < 3 else [1.5, w / 2.0, w - 1.5]):
		var basket := Vector3(x, 1.72, 0.22)
		for lean: float in [-0.16, 0.16]:
			kit.pipe(basket + Vector3(lean, 0.05, 0), basket + Vector3(0, 0.7, -0.2), 0.01, Landscape.DARK_WOOD)
		kit.ball(basket, Vector3(0.46, 0.34, 0.4), Color("#8a5630", MeshKit.WOODEN), 14)
		kit.crown(basket + Vector3(0, 0.16, 0), Vector3(0.6, 0.34, 0.48), Color("#5aa03c"), 5, 7, true)
		for k in 9:
			var turn := k * 2.4
			kit.ball(basket + Vector3(cos(turn) * 0.24, 0.16 + 0.05 * (k % 3), sin(turn) * 0.17 + 0.08), Vector3.ONE * 0.09, Color("#a987e0") if k % 2 else Color("#f6d1ea"), 9)
