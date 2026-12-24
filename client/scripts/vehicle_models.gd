class_name VehicleModels
## What people ride. Each looks towards +z, like an avatar, and stands on the ground at the origin.

const KINDS: Array[String] = ["scooter", "bicycle", "tricycle", "jeepney"]
const CHROME := Color("#dfe5ea")
const BLACK := Color("#2b2b30")
const SEAT := Color("#4a2f22")
## Middle, radius and width of each wheel.
const WHEELS := {
	"scooter": [[Vector3(0, 0.11, 0.44), 0.11, 0.05], [Vector3(0, 0.11, -0.36), 0.11, 0.05]],
	"bicycle": [[Vector3(0, 0.3, 0.52), 0.3, 0.05], [Vector3(0, 0.3, -0.48), 0.3, 0.05]],
	"tricycle": [[Vector3(0, 0.27, 0.66), 0.27, 0.1], [Vector3(0, 0.27, -0.5), 0.27, 0.12], [Vector3(-0.92, 0.24, -0.1), 0.24, 0.09]],
	"jeepney": [[Vector3(0.46, 0.25, 0.78), 0.25, 0.18], [Vector3(-0.46, 0.25, 0.78), 0.25, 0.18], [Vector3(0.46, 0.25, -0.72), 0.25, 0.18], [Vector3(-0.46, 0.25, -0.72), 0.25, 0.18]],
}
## How a rider sits: the hips move by `hips`, then thighs, shins and arms bend forward. Pedals keep the legs going.
const POSES := {
	"scooter": {"hips": Vector3(0, 0.13, -0.1), "thigh": -0.12, "shin": 0.22, "arm": -1.0, "forearm": -0.35, "lean": 0.12},
	"bicycle": {"hips": Vector3(0, 0.02, -0.24), "thigh": -0.95, "shin": 0.95, "arm": -1.0, "forearm": -0.2, "lean": 0.3, "pedals": 0.42},
	"tricycle": {"hips": Vector3(0, -0.12, -0.2), "thigh": -1.2, "shin": 1.05, "arm": -1.0, "forearm": -0.25, "lean": 0.12, "wide": 0.2},
	"jeepney": {"hips": Vector3(0, -0.12, 0.0), "thigh": -1.45, "shin": 1.0, "arm": -1.05, "forearm": -0.3, "lean": 0.0},
	"horse": {"hips": Vector3(0, 0.8, -0.12), "thigh": -0.85, "shin": 0.8, "arm": -0.85, "forearm": -0.45, "lean": 0.06, "wide": 0.62},
}
static var _made := {}


## The vehicle with its wheels as children named Wheel0, Wheel1 and so on.
static func build(kind: String, color: Color) -> Node3D:
	var key := "%s %s" % [kind, color.to_html()]
	if not _made.has(key):
		var kit := MeshKit.new()
		_body(kit, kind, color)
		var round_parts := []
		for wheel: Array in WHEELS[kind]:
			var tire := MeshKit.new()
			_wheel(tire, wheel[1], wheel[2], kind, color)
			round_parts.append(tire.build())
		_made[key] = [kit.build(), round_parts]
	var vehicle := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _made[key][0]
	vehicle.add_child(body)
	for i in WHEELS[kind].size():
		var wheel := MeshInstance3D.new()
		wheel.name = "Wheel%d" % i
		wheel.mesh = _made[key][1][i]
		wheel.position = WHEELS[kind][i][0]
		vehicle.add_child(wheel)
	return vehicle


static func _wheel(kit: MeshKit, radius: float, width: float, kind: String, color: Color) -> void:
	var side := Vector3(0, 0, PI / 2.0)
	if kind == "bicycle":
		kit.ring(Vector3.ZERO, radius - 0.025, 0.028, BLACK, side, 30)
		kit.ring(Vector3.ZERO, radius - 0.055, 0.012, CHROME, side, 30)
		for i in 10:
			var turn := TAU * i / 10.0
			kit.pipe(Vector3.ZERO, Vector3(0, cos(turn), sin(turn)) * (radius - 0.05), 0.006, CHROME)
		kit.tube(Vector3.ZERO, 0.035, 0.035, 0.09, CHROME, side, 12)
		return
	kit.tube(Vector3.ZERO, radius, radius, width, BLACK, side, 26)
	kit.tube(Vector3.ZERO, radius * 0.66, radius * 0.66, width + 0.016, CHROME, side, 22)
	for i in 5:
		var turn := TAU * i / 5.0
		kit.tube(Vector3(0, cos(turn), sin(turn)) * radius * 0.42, radius * 0.13, radius * 0.13, width + 0.026, BLACK, side, 10)
	kit.tube(Vector3.ZERO, radius * 0.2, radius * 0.2, width + 0.036, color, side, 14)


static func _headlight(kit: MeshKit, at: Vector3, size: float) -> void:
	kit.ball(at, Vector3(size, size, size * 0.9), CHROME, 16)
	kit.ball(at + Vector3(0, 0, size * 0.22), Vector3(size * 0.82, size * 0.82, size * 0.62), MeshKit.glowing(Color("#fff2b8")), 14)


static func _handlebar(kit: MeshKit, middle: Vector3, half: float) -> void:
	kit.pipe(middle - Vector3(half, 0, 0), middle + Vector3(half, 0, 0), 0.02, CHROME)
	for side: float in [-1.0, 1.0]:
		kit.capsule(middle + Vector3(side * (half - 0.03), 0, 0), 0.032, 0.16, BLACK, Vector3(0, 0, PI / 2.0), 12)


static func _body(kit: MeshKit, kind: String, color: Color) -> void:
	var bright := color.lightened(0.14)
	var deep := color.darkened(0.18)
	match kind:
		"scooter":
			kit.box(Vector3(0, 0.14, 0.02), Vector3(0.2, 0.05, 0.74), color)
			kit.box(Vector3(0, 0.17, -0.02), Vector3(0.15, 0.02, 0.56), BLACK)
			for i in 6:
				kit.box(Vector3(0, 0.182, -0.24 + i * 0.09), Vector3(0.13, 0.008, 0.03), Color("#55565c"))
			kit.pipe(Vector3(0, 0.15, 0.36), Vector3(0, 0.34, 0.42), 0.035, color)
			kit.pipe(Vector3(0, 0.12, 0.44), Vector3(0, 1.08, 0.36), 0.026, CHROME)
			kit.pipe(Vector3(0, 0.3, 0.427), Vector3(0, 0.72, 0.39), 0.038, bright)
			_handlebar(kit, Vector3(0, 1.08, 0.36), 0.25)
			kit.ball(Vector3(0.12, 1.12, 0.38), Vector3(0.08, 0.07, 0.08), CHROME, 12)
			_headlight(kit, Vector3(0, 0.95, 0.42), 0.1)
			for x: float in [-0.045, 0.045]:
				kit.pipe(Vector3(x, 0.11, 0.44), Vector3(x, 0.25, 0.43), 0.014, CHROME)
			kit.ball(Vector3(0, 0.23, -0.38), Vector3(0.1, 0.05, 0.24), deep, 14)
			for side: float in [-1.0, 1.0]:  # streamers
				for i in 3:
					kit.leaf(Vector3(side * 0.27, 1.07, 0.36), Vector3(side * 0.1, -0.13 - i * 0.02, -0.08 + i * 0.07), 0.03, [color, Color("#ffd65c"), Color.WHITE][i])
		"bicycle":
			var crank := Vector3(0, 0.3, -0.04)
			var saddle := Vector3(0, 0.72, -0.2)
			var neck := Vector3(0, 0.74, 0.34)
			var rear := Vector3(0, 0.3, -0.48)
			kit.pipe(crank, saddle, 0.027, color)
			kit.pipe(crank, neck - Vector3(0, 0.08, 0), 0.03, color)
			kit.pipe(Vector3(0, 0.63, -0.165), neck, 0.027, bright)
			for x: float in [-0.045, 0.045]:
				kit.pipe(crank + Vector3(x, 0, 0), rear + Vector3(x, 0, 0), 0.016, color)
				kit.pipe(Vector3(x * 0.5, 0.63, -0.17), rear + Vector3(x, 0, 0), 0.016, color)
				kit.pipe(neck - Vector3(0, 0.1, 0), Vector3(x, 0.3, 0.52), 0.02, bright)
			kit.pipe(neck - Vector3(0, 0.12, -0.02), Vector3(0, 0.93, 0.29), 0.022, CHROME)
			_handlebar(kit, Vector3(0, 0.95, 0.27), 0.28)
			kit.ball(saddle + Vector3(0, 0.05, -0.05), Vector3(0.22, 0.09, 0.2), SEAT, 16)
			kit.ball(saddle + Vector3(0, 0.05, 0.05), Vector3(0.11, 0.08, 0.26), SEAT, 14)
			kit.tube(crank, 0.09, 0.09, 0.02, CHROME, Vector3(0, 0, PI / 2.0), 18)
			for side: float in [-1.0, 1.0]:
				kit.pipe(crank + Vector3(side * 0.05, 0, 0), crank + Vector3(side * 0.06, -side * 0.12, 0.04), 0.013, CHROME)
				kit.box(crank + Vector3(side * 0.11, -side * 0.12, 0.04), Vector3(0.1, 0.03, 0.07), BLACK)
			for fender: Array in [[0.52, 0.2, 1.5], [-0.48, 1.3, 2.9]]:
				for i in 6:
					var from := lerpf(fender[1], fender[2], i / 6.0)
					var to := lerpf(fender[1], fender[2], (i + 1) / 6.0)
					var hub := Vector3(0, 0.3, fender[0])
					kit.pipe(hub + Vector3(0, sin(from), cos(from)) * 0.345, hub + Vector3(0, sin(to), cos(to)) * 0.345, 0.024, bright)
			# A basket with flowers in front, and a bell.
			kit.box(Vector3(0, 0.78, 0.5), Vector3(0.32, 0.03, 0.22), Color("#c99a5c", MeshKit.PLAID))
			for at: Array in [[Vector3(0, 0.88, 0.61), Vector3(0.36, 0.2, 0.025)], [Vector3(0, 0.88, 0.4), Vector3(0.36, 0.2, 0.025)], [Vector3(0.17, 0.88, 0.505), Vector3(0.025, 0.2, 0.22)], [Vector3(-0.17, 0.88, 0.505), Vector3(0.025, 0.2, 0.22)]]:
				kit.box(at[0], at[1], Color("#c99a5c", MeshKit.PLAID))
			for i in 7:
				var spot := Vector3(-0.12 + 0.04 * i, 0.98 + 0.03 * (i % 2), 0.46 + 0.045 * (i % 3))
				kit.leaf(spot - Vector3(0, 0.06, 0), Vector3(0.06 * (i % 3 - 1), 0.08, 0.05), 0.05, Color("#4f9a3c"))
				kit.ball(spot, Vector3(0.09, 0.06, 0.09), [Color("#fff7f0"), Color("#f4cf3e"), Color("#e88ab0")][i % 3], 10)
			kit.ball(Vector3(0.13, 0.985, 0.27), Vector3(0.07, 0.06, 0.07), CHROME, 12)
			kit.ball(Vector3(0, 0.62, -0.8), Vector3(0.07, 0.07, 0.03), MeshKit.glowing(Color("#d2352a")), 10)
		"tricycle":
			# The motorcycle.
			kit.ball(Vector3(0, 0.62, 0.2), Vector3(0.3, 0.26, 0.5), color, 20)
			kit.ball(Vector3(0, 0.75, 0.2), Vector3(0.09, 0.03, 0.09), CHROME, 10)
			kit.box(Vector3(0, 0.36, 0.08), Vector3(0.22, 0.26, 0.34), Color("#83888f"))
			for i in 4:
				kit.box(Vector3(0, 0.28 + i * 0.055, 0.1), Vector3(0.27, 0.018, 0.3), CHROME)
			kit.ball(Vector3(0, 0.64, -0.3), Vector3(0.3, 0.15, 0.72), SEAT, 20)
			kit.box(Vector3(0, 0.53, -0.42), Vector3(0.2, 0.12, 0.42), deep)
			for x: float in [-0.08, 0.08]:
				kit.pipe(Vector3(x, 0.27, 0.66), Vector3(x, 0.86, 0.42), 0.026, CHROME)
				kit.pipe(Vector3(x, 0.27, -0.5), Vector3(x, 0.55, -0.42), 0.024, CHROME)
			kit.pipe(Vector3(0.13, 0.24, 0.05), Vector3(0.15, 0.26, -0.66), 0.04, CHROME)
			_handlebar(kit, Vector3(0, 0.95, 0.34), 0.34)
			_headlight(kit, Vector3(0, 0.82, 0.52), 0.2)
			for fender: Array in [[0.66, 0.31], [-0.5, 0.32]]:
				for i in 5:
					var from := 0.5 + i * 0.44
					var hub := Vector3(0, 0.27, fender[0])
					kit.pipe(hub + Vector3(0, sin(from), cos(from)) * fender[1], hub + Vector3(0, sin(from + 0.44), cos(from + 0.44)) * fender[1], 0.045, bright)
			# The sidecar, with a roof over the bench.
			var car := Vector3(-0.56, 0, -0.08)
			kit.box(car + Vector3(0, 0.3, 0), Vector3(0.56, 0.08, 1.14), BLACK)
			kit.box(car + Vector3(-0.27, 0.52, -0.08), Vector3(0.05, 0.4, 0.96), color)
			kit.box(car + Vector3(0, 0.56, -0.56), Vector3(0.56, 0.5, 0.05), color)
			kit.ball(car + Vector3(0, 0.46, 0.5), Vector3(0.6, 0.42, 0.42), color, 20)
			kit.box(car + Vector3(-0.3, 0.58, -0.08), Vector3(0.012, 0.09, 0.94), Color("#ffd65c"))
			kit.box(car + Vector3(-0.3, 0.46, -0.08), Vector3(0.012, 0.05, 0.94), Color.WHITE)
			_headlight(kit, car + Vector3(0, 0.5, 0.7), 0.13)
			kit.box(car + Vector3(0, 0.46, -0.3), Vector3(0.48, 0.14, 0.44), Color("#c4402c", MeshKit.CLOTH))
			kit.box(car + Vector3(0, 0.7, -0.5), Vector3(0.46, 0.34, 0.08), Color("#c4402c", MeshKit.CLOTH))
			for x: float in [-0.26, 0.26]:
				for z: float in [-0.55, 0.4]:
					kit.pipe(car + Vector3(x, 0.34, z), car + Vector3(x, 1.32, z), 0.017, CHROME)
			kit.box(car + Vector3(0, 1.34, -0.07), Vector3(0.66, 0.06, 1.12), bright)
			kit.ball(car + Vector3(0, 1.36, -0.07), Vector3(0.62, 0.14, 1.06), color, 20)
			for i in 9:  # a fringe
				kit.prism(car + Vector3(-0.34, 1.27, -0.55 + i * 0.12), Vector3(0.11, 0.09, 0.015), [Color("#ffd65c"), Color.WHITE][i % 2], Vector3(PI, PI / 2.0, 0))
			for i in 5:
				kit.prism(car + Vector3(-0.24 + i * 0.12, 1.27, 0.5), Vector3(0.11, 0.09, 0.015), [Color("#ffd65c"), Color.WHITE][i % 2], Vector3(PI, 0, 0))
			for z: float in [-0.3, 0.2]:
				kit.pipe(Vector3(0, 0.3, z), car + Vector3(0.2, 0.3, z), 0.022, CHROME)
		"jeepney":
			var gold := Color("#ffd65c")
			kit.box(Vector3(0, 0.34, 0.0), Vector3(0.92, 0.16, 2.24), CHROME.darkened(0.12))
			# A long nose with a chrome grille.
			kit.box(Vector3(0, 0.6, 0.86), Vector3(0.62, 0.4, 0.6), CHROME)
			kit.ball(Vector3(0, 0.78, 0.86), Vector3(0.62, 0.2, 0.66), color, 20)
			for i in 6:
				kit.box(Vector3(-0.2 + i * 0.08, 0.58, 1.17), Vector3(0.03, 0.3, 0.02), BLACK)
			kit.box(Vector3(0, 0.33, 1.2), Vector3(1.02, 0.12, 0.09), CHROME)
			for side: float in [-1.0, 1.0]:
				_headlight(kit, Vector3(side * 0.37, 0.62, 1.1), 0.2)
				kit.ball(Vector3(side * 0.45, 0.47, 0.78), Vector3(0.24, 0.26, 0.74), color, 18)
				kit.ball(Vector3(side * 0.45, 0.47, -0.72), Vector3(0.22, 0.24, 0.66), deep, 18)
				# Painted sides with stripes and stars.
				kit.box(Vector3(side * 0.46, 0.62, -0.3), Vector3(0.05, 0.42, 1.52), color)
				kit.box(Vector3(side * 0.49, 0.72, -0.3), Vector3(0.012, 0.06, 1.5), gold)
				kit.box(Vector3(side * 0.49, 0.64, -0.3), Vector3(0.012, 0.04, 1.5), Color.WHITE)
				for i in 4:
					for turn in 2:
						kit.box(Vector3(side * 0.49, 0.53, -0.85 + i * 0.34), Vector3(0.012, 0.09, 0.09), gold, Vector3(turn * PI / 4.0, 0, 0))
				kit.pipe(Vector3(side * 0.43, 0.8, 0.5), Vector3(side * 0.4, 1.1, 0.42), 0.018, CHROME)
				kit.ball(Vector3(side * 0.53, 0.95, 0.5), Vector3(0.05, 0.13, 0.1), CHROME, 12)
				for z: float in [-0.36, -1.0]:
					kit.pipe(Vector3(side * 0.44, 0.8, z), Vector3(side * 0.44, 1.46, z), 0.02, CHROME)
				kit.box(Vector3(side * 0.28, 0.6, -0.68), Vector3(0.26, 0.12, 0.72), Color("#c4402c", MeshKit.CLOTH))
				kit.box(Vector3(side * 0.36, 0.5, -1.13), Vector3(0.1, 0.16, 0.03), MeshKit.glowing(Color("#d2352a")))
				# Little horses on the hood.
				var horse := Vector3(side * 0.17, 0.9, 0.98)
				kit.ball(horse + Vector3(0, 0.05, 0), Vector3(0.05, 0.07, 0.14), CHROME, 10)
				kit.ball(horse + Vector3(0, 0.12, 0.07), Vector3(0.035, 0.12, 0.05), CHROME, 8)
				kit.ball(horse + Vector3(0, 0.17, 0.1), Vector3(0.035, 0.045, 0.09), CHROME, 8)
			kit.pipe(Vector3(-0.4, 1.1, 0.42), Vector3(0.4, 1.1, 0.42), 0.018, CHROME)
			kit.box(Vector3(0, 0.78, 0.5), Vector3(0.88, 0.08, 0.16), deep)
			kit.ring(Vector3(0, 0.92, 0.36), 0.13, 0.018, BLACK, Vector3(-0.6, 0, 0), 20)
			kit.box(Vector3(0, 0.52, -0.02), Vector3(0.78, 0.18, 0.38), Color("#c4402c", MeshKit.CLOTH))
			kit.box(Vector3(0, 0.8, -0.24), Vector3(0.78, 0.42, 0.1), Color("#c4402c", MeshKit.CLOTH))
			# The roof covers the passengers; the driver sits in the open.
			kit.box(Vector3(0, 1.48, -0.7), Vector3(1.04, 0.07, 0.92), CHROME)
			kit.ball(Vector3(0, 1.51, -0.7), Vector3(0.98, 0.18, 0.88), color, 20)
			kit.box(Vector3(0, 1.52, -0.23), Vector3(0.8, 0.15, 0.04), gold)
			for i in 5:
				kit.ball(Vector3(-0.28 + i * 0.14, 1.52, -0.2), Vector3(0.07, 0.07, 0.03), [Color("#d63f31"), Color("#2f6fc0"), Color("#3c9a52")][i % 3], 10)
			for i in 8:
				kit.prism(Vector3(-0.42 + i * 0.12, 1.4, -0.24), Vector3(0.11, 0.08, 0.015), [gold, Color.WHITE, bright][i % 3], Vector3(PI, 0, 0))
			for x: float in [-0.3, 0.3]:
				kit.pipe(Vector3(x, 1.6, -1.05), Vector3(x, 1.6, -0.35), 0.014, CHROME)
