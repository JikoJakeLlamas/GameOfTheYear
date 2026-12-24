class_name Cargo
## Crates for deliveries, where they stand on each ride, and the board on the farm that lists what the town asks for.

const WOOD := Color("#c08a4e", MeshKit.WOODEN)
## Position, size and turn of each crate. An empty kind is a player on foot, who has one on their back.
const SPOTS := {
	"": [[Vector3(0, 0.88, -0.36), 0.62, 0.0]],
	"scooter": [[Vector3(0, 0.27, -0.42), 0.62, 0.0]],
	"bicycle": [[Vector3(0, 0.68, -0.66), 0.72, 0.0]],
	"tricycle": [[Vector3(-0.56, 0.52, -0.22), 0.86, 0.0], [Vector3(-0.56, 0.98, -0.3), 0.6, 0.3]],
	"jeepney": [[Vector3(-0.22, 0.66, -0.5), 0.78, 0.0], [Vector3(0.22, 0.66, -0.52), 0.78, 0.1], [Vector3(-0.2, 0.66, -0.98), 0.78, 0.05], [Vector3(0.23, 0.66, -0.98), 0.78, 0.0]],
	"horse": [[Vector3(0.44, 1.0, -0.52), 0.62, PI / 2.0], [Vector3(-0.44, 1.0, -0.52), 0.62, PI / 2.0]],
}
static var _made: ArrayMesh


static func on(kind: String, item: String) -> Node3D:
	var all := Node3D.new()
	all.name = "Cargo"
	for spot: Array in SPOTS[kind]:
		var one := crate(item)
		one.position = spot[0]
		one.scale = Vector3.ONE * float(spot[1])
		one.rotation.y = spot[2]
		all.add_child(one)
	return all


## An open crate, half a meter wide, full of straw and the goods.
static func crate(item: String) -> Node3D:
	if _made == null:
		var kit := MeshKit.new()
		empty_crate(kit)
		_made = kit.build()
	var box := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _made
	body.material_override = MeshKit.material()
	box.add_child(body)
	for i in 5:
		var goods := Sprite3D.new()
		goods.texture = load("res://art/%s.png" % item)
		goods.pixel_size = 0.27 / goods.texture.get_width()
		goods.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		goods.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		goods.position = Vector3([-0.13, 0.13, 0.0, -0.12, 0.12][i], 0.5, [-0.1, -0.1, 0.0, 0.1, 0.1][i])
		box.add_child(goods)
	return box


static func empty_crate(kit: MeshKit) -> void:
	kit.box(Vector3(0, 0.03, 0), Vector3(0.52, 0.05, 0.44), WOOD.darkened(0.15))
	for y: float in [0.1, 0.23, 0.36]:
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0, y, side * 0.21), Vector3(0.54, 0.1, 0.03), WOOD.lightened(0.05 * roundf(y * 10.0 - 1.0) * 0.5))
			kit.box(Vector3(side * 0.255, y, 0), Vector3(0.03, 0.1, 0.4), WOOD)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(x * 0.25, 0.21, z * 0.215), Vector3(0.06, 0.42, 0.045), WOOD.darkened(0.22))
			kit.ball(Vector3(x * 0.25, 0.33, z * 0.24), Vector3.ONE * 0.02, Color("#e6e0d0"), 6)
	kit.ball(Vector3(0, 0.33, 0), Vector3(0.48, 0.16, 0.4), Color("#ecd083"), 16)
	for i in 22:
		var turn := i * 2.4
		var from := Vector3(cos(turn) * 0.2, 0.37, sin(turn) * 0.16)
		kit.leaf(from, Vector3(cos(turn * 1.7) * 0.12, 0.05, sin(turn * 1.7) * 0.1), 0.02, Color("#f4dd98") if i % 2 else Color("#d9b75e"))


## Two tiles wide, with its middle on the ground at `at`.
static func board(kit: MeshKit, at: Vector3) -> void:
	var post := Color("#8a5a34", MeshKit.WOODEN)
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(side * 0.82, 0.85, 0), Vector3(0.13, 1.7, 0.13), post)
		kit.ball(at + Vector3(side * 0.82, 0.06, 0), Vector3(0.34, 0.18, 0.34), Color("#b9b2a4", MeshKit.STONY), 10)
	kit.box(at + Vector3(0, 1.12, 0), Vector3(1.6, 0.92, 0.07), Color("#c99a62", MeshKit.WOODEN))
	for y: float in [0.66, 1.58]:
		kit.box(at + Vector3(0, y, 0.02), Vector3(1.72, 0.09, 0.12), post)
	# A little roof keeps the papers dry.
	for side: float in [-1.0, 1.0]:
		kit.box(at + Vector3(0, 1.8, side * 0.17), Vector3(2.0, 0.06, 0.46), Color("#b8452f", MeshKit.WOODEN), Vector3(side * 0.5, 0, 0))
	kit.tube(at + Vector3(0, 1.91, 0), 0.05, 0.05, 2.04, Color("#8f3222"), Vector3(0, 0, PI / 2.0), 12)
	for paper: Array in [[-0.52, 1.17, 0.06, "#fff6df", "#e2382c"], [0.02, 1.08, -0.05, "#eaf4fb", "#f2a23a"], [0.53, 1.18, 0.04, "#fdeff2", "#4f9a3c"]]:
		var middle := at + Vector3(paper[0], paper[1], 0.05)
		var turn := Vector3(0, 0, paper[2])
		kit.box(middle, Vector3(0.4, 0.52, 0.015), Color(paper[3] as String), turn)
		kit.ball(middle + Vector3(0, 0.1, 0.015), Vector3(0.17, 0.17, 0.03), Color(paper[4] as String), 14)
		for line in 3:
			kit.box(middle + Vector3(0, -0.06 - line * 0.065, 0.01), Vector3(0.28 - 0.05 * line, 0.02, 0.008), Color("#8a7a68"), turn)
		kit.ball(middle + Vector3(0, 0.23, 0.02), Vector3.ONE * 0.05, Color("#d8402f"), 10)
	# Crates wait beside it.
	for crate_at: Array in [[Vector3(-0.5, 0, 0.28), 0.42, 0.2], [Vector3(0.02, 0, 0.3), 0.36, -0.25]]:
		var c: Vector3 = at + crate_at[0]
		var s: float = crate_at[1]
		var facing := Vector3(0, crate_at[2], 0)
		kit.box(c + Vector3(0, s * 0.4, 0), Vector3(s, s * 0.8, s * 0.8), WOOD.darkened(0.1), facing)
		for y: float in [0.14, 0.4, 0.66]:
			kit.box(c + Vector3(0, s * y, 0), Vector3(s * 1.06, s * 0.2, s * 0.86), WOOD.lightened(0.08), facing)
		for i in 5:
			kit.ball(c + Vector3((i % 3 - 1) * s * 0.26, s * 0.84, (i / 3 - 0.5) * s * 0.36), Vector3.ONE * s * 0.36, [Color("#e2382c"), Color("#f2a23a")][int(s < 0.4)], 12)
