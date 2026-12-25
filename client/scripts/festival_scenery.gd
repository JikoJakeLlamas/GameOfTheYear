class_name FestivalScenery
extends Landscape
## What a festival puts on the plaza of the town. Everything else there stays as it is.

## Something big to look at, north of the fountain.
const CENTER := Rect2i(26, 19, 2, 2)
const BANNERS := {"christmas": "Merry Christmas!", "hearts": "Happy Valentine's Day!", "fiesta": "Happy Festival!", "halloween": "Happy Halloween!"}
## The poles stand in flower beds, out of everyone's way.
const POLES: Array[Vector2] = [Vector2(19.45, 19.4), Vector2(34.55, 19.4), Vector2(19.45, 28.6), Vector2(34.55, 28.6)]


func build(id: String) -> void:
	_random.seed = 5
	var kit := MeshKit.new()
	var middle := _middle(CENTER)
	var top := middle + Vector3(0, 3.6, 0)
	match id:
		"christmas":
			_step(kit, middle, Color("#c4483a"))
			FestivalModels.tree(kit, middle + Vector3(0, 0.12, 0), 4.3, 1.15)
			for i in 9:
				var turn := PI * (i + 0.5) / 9.0
				var spot := middle + Vector3(cos(turn) * 1.12, 0.14, 0.1 + sin(turn) * 0.95)
				FestivalModels.present(kit, spot, 0.3 + 0.09 * (i % 3), FestivalModels.BRIGHT[(i * 5) % 6], Color("#fffaf0") if i % 2 else Color("#ffd65c"), turn)
		"hearts":
			_step(kit, middle, Color("#f2a0b5"))
			kit.tube(middle + Vector3(0, 0.42, 0), 0.75, 0.62, 0.6, Color("#3f8a3a", MeshKit.LEAFY), Vector3.ZERO, 22)
			for i in 26:
				var turn := i * 2.4
				kit.leaf(middle + Vector3(cos(turn) * 0.68, 0.25 + 0.4 * fposmod(i * 0.37, 1.0), sin(turn) * 0.68), Vector3(cos(turn) * 0.16, 0.12, sin(turn) * 0.16), 0.15, FestivalModels.LEAF.lightened(0.06 * (i % 3)))
				if i % 2 == 0:
					FestivalModels.rose(kit, middle + Vector3(cos(turn) * 0.7, 0.62, 0.05 + sin(turn) * 0.7), 0.2, [Color("#ffd0dc"), Color("#e8344a"), Color("#fff3f7")][i % 3])
			FestivalModels.flower_heart(kit, middle + Vector3(0, 1.95, 0), 2.35, 70)
			top = middle + Vector3(0, 3.1, 0)
		"fiesta":
			_step(kit, middle, Color("#f0b63a"))
			_ribbon_pole(kit, middle)
			top = middle + Vector3(0, 4.2, 0)
		"halloween":
			_step(kit, middle, Color("#6a4f96"))
			FestivalModels.pumpkin(kit, middle + Vector3(0, 0.12, -0.1), 2.0, true)
			for one: Array in [[-1.0, 0.75, 0.55, false], [0.95, 0.8, 0.6, true], [0.35, 1.02, 0.34, false], [-0.45, 1.05, 0.38, true]]:
				FestivalModels.pumpkin(kit, middle + Vector3(one[0], 0.1, one[1]), one[2], one[3])
			for side: float in [-1.0, 1.0]:
				FestivalModels.ghost(kit, middle + Vector3(side * 1.25, 1.2 if side < 0 else 1.55, -0.3), 0.8)
			top = middle + Vector3(0, 2.9, -0.4)
	var size: float = {"christmas": 0.34, "hearts": 0.28, "fiesta": 0.42, "halloween": 0.34}[id]
	for spot in POLES:
		var foot := Vector3(spot.x, 0, spot.y)
		_pole(kit, foot, 3.1)
		FestivalModels.string(kit, foot + Vector3(0, 3.05, 0), top, 0.55, id, 13, size)
	FestivalModels.string(kit, Vector3(POLES[2].x, 3.05, POLES[2].y), Vector3(POLES[3].x, 3.05, POLES[3].y), 0.5, id, 21, size, 2)
	# A welcome over the way from the farm.
	for x: float in [24.45, 29.55]:
		_pole(kit, Vector3(x, 0, 36.6), 3.0)
		FestivalModels.string(kit, Vector3(x, 2.95, 36.6), Vector3(x + (x - 27.0) * 1.35, 2.3, 34.7), 0.2, id, 5, size, 1)
		_pole(kit, Vector3(x + (x - 27.0) * 1.35, 0, 34.7), 2.35)
	FestivalModels.string(kit, Vector3(24.45, 2.95, 36.6), Vector3(29.55, 2.95, 36.6), 0.16, id, 11, size)
	_sign(kit, Vector3(27, 3.35, 36.6), BANNERS[id])
	add_child(kit.node())
	_lamps.append(middle + Vector3(0, 0, 1.2))
	_light_pools()
	_feet.append(Rect2(CENTER))
	_contact(0.05)


func _step(kit: MeshKit, middle: Vector3, cloth: Color) -> void:
	kit.tube(middle + Vector3(0, 0.07, 0), 1.5, 1.45, 0.12, STONE, Vector3.ZERO, 32)
	kit.tube(middle + Vector3(0, 0.125, 0), 1.34, 1.34, 0.03, cloth, Vector3.ZERO, 32)
	kit.ring(middle + Vector3(0, 0.13, 0), 1.34, 0.03, Color("#ffe3a0"), Vector3.ZERO, 32)


func _pole(kit: MeshKit, foot: Vector3, high: float) -> void:
	kit.tube(foot + Vector3(0, high / 2.0, 0), 0.055, 0.042, high, Color("#c9a45c"), Vector3.ZERO, 10)
	for i in int(high / 0.5):
		kit.ring(foot + Vector3(0, 0.45 + i * 0.5, 0), 0.05, 0.016, Color("#a8823e"), Vector3.ZERO, 10)
	kit.ball(foot + Vector3(0, high + 0.05, 0), Vector3.ONE * 0.15, Color("#ffc83c"), 12)


## Ribbons wind around a tall pole, with fruit at its foot.
func _ribbon_pole(kit: MeshKit, middle: Vector3) -> void:
	kit.tube(middle + Vector3(0, 2.1, 0), 0.13, 0.1, 4.1, Color("#fbf5e9"), Vector3.ZERO, 16)
	for band in 3:
		var last := Vector3.ZERO
		for i in 49:
			var turn := i * 0.42 + band * TAU / 3.0
			var next := middle + Vector3(cos(turn) * 0.135, 0.2 + i * 0.08, sin(turn) * 0.135)
			if i:
				kit.pipe(last, next, 0.03, FestivalModels.BRIGHT[band])
			last = next
	kit.ring(middle + Vector3(0, 3.7, 0), 0.62, 0.05, Color("#58b04a", MeshKit.LEAFY), Vector3.ZERO, 26)
	for i in 14:
		var turn := TAU * i / 14.0
		Landscape.blossom(kit, middle + Vector3(cos(turn) * 0.62, 3.76, sin(turn) * 0.62), 0.24, FestivalModels.BRIGHT[i % 6])
	for i in 10:  # long ribbons to the ground
		var turn := TAU * i / 10.0
		var last := middle + Vector3(cos(turn) * 0.62, 3.68, sin(turn) * 0.62)
		for k in range(1, 9):
			var p := k / 8.0
			var out := 0.62 + 0.72 * p * p
			var next := middle + Vector3(cos(turn + p * 0.35) * out, lerpf(3.68, 0.2, p) , sin(turn + p * 0.35) * out)
			kit.leaf(last, (next - last) * 1.15, 0.12, FestivalModels.BRIGHT[i % 6].lightened(0.05 * (k % 2)))
			last = next
	kit.ball(middle + Vector3(0, 4.25, 0), Vector3.ONE * 0.36, Color("#ffc83c"), 18)
	for i in 6:
		var turn := PI * (i + 0.5) / 6.0
		var at := middle + Vector3(cos(turn) * 0.98, 0.14, sin(turn) * 0.98)
		kit.tube(at + Vector3(0, 0.11, 0), 0.17, 0.24, 0.22, Color("#c99f55", MeshKit.WOODEN), Vector3.ZERO, 16)
		kit.ring(at + Vector3(0, 0.22, 0), 0.24, 0.025, Color("#a8823e"), Vector3.ZERO, 16)
		for k in 7:
			kit.ball(at + Vector3(cos(k * 2.4) * 0.05 * sqrt(k), 0.27 + 0.05 * (1 if k < 3 else 0), sin(k * 2.4) * 0.05 * sqrt(k)), Vector3.ONE * 0.15, [Color("#f2a63a"), Color("#e2483a"), Color("#7fae45")][i % 3], 10)
