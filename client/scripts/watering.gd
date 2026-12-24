class_name Watering
extends Node3D
## A watering can that tips over a crop for a moment, and the drops that stay on what was watered.

const SECONDS := 1.3


static func can() -> ArrayMesh:
	var kit := MeshKit.new()
	var tin := Color("#4f9fd0")
	kit.tube(Vector3(0, 0.2, 0), 0.23, 0.2, 0.4, tin, Vector3.ZERO, 26)
	for y: float in [0.03, 0.2, 0.39]:
		kit.ring(Vector3(0, y, 0), 0.232 - y * 0.07, 0.017, tin.lightened(0.25), Vector3.ZERO, 26)
	kit.tube(Vector3(0, 0.385, 0), 0.18, 0.18, 0.02, Color("#2f6f98"), Vector3.ZERO, 22)
	# The spout with its rose, and two handles.
	kit.pipe(Vector3(0.17, 0.12, 0), Vector3(0.47, 0.42, 0), 0.042, tin.darkened(0.06))
	kit.tube(Vector3(0.5, 0.455, 0), 0.045, 0.1, 0.09, tin.lightened(0.12), Vector3(0, 0, -PI / 4.0), 18)
	kit.tube(Vector3(0.535, 0.49, 0), 0.098, 0.098, 0.015, Color("#ffd65c"), Vector3(0, 0, -PI / 4.0), 18)
	kit.pipe(Vector3(0.18, 0.3, 0), Vector3(0.33, 0.29, 0), 0.016, tin.lightened(0.2))
	for arc: Array in [[Vector3(-0.2, 0.22, 0), 0.17, PI * 0.5, PI * 1.5], [Vector3(0, 0.38, 0), 0.19, 0.0, PI]]:
		var last := Vector3.ZERO
		for i in 11:
			var turn := lerpf(arc[2], arc[3], i / 10.0)
			var next: Vector3 = arc[0] + Vector3(cos(turn), sin(turn), 0) * arc[1]
			if i:
				kit.pipe(last, next, 0.026, Color("#d9573f"))
			last = next
	for i in 5:  # a flower painted on the side
		kit.ball(Vector3(cos(i * TAU / 5.0) * 0.055, 0.21 + sin(i * TAU / 5.0) * 0.055, 0.21), Vector3(0.065, 0.065, 0.03), Color("#fffaf0"), 9)
	kit.ball(Vector3(0, 0.21, 0.222), Vector3(0.05, 0.05, 0.03), Color("#ffc83c"), 9)
	return kit.build()


## Wet earth and drops around a crop.
static func drops() -> ArrayMesh:
	var kit := MeshKit.new()
	var water := Color("#6cc4ee")
	for i in 9:
		var turn := i * 2.4
		var at := Vector3(cos(turn), 0, sin(turn)) * (0.23 + 0.017 * i)
		kit.ball(at + Vector3(0, 0.19, 0), Vector3(0.1, 0.05, 0.09) * (0.8 + 0.25 * (i % 3)), water, 9)
		kit.ball(at + Vector3(-0.015, 0.21, 0.015), Vector3(0.03, 0.015, 0.02), Color("#ffffff"), 5)
	return kit.build()


func _ready() -> void:
	var holder := MeshInstance3D.new()
	holder.mesh = can()
	holder.material_override = MeshKit.material()
	holder.position = Vector3(-0.62, 0.95, 0.1)
	add_child(holder)
	var rain := CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.022
	drop.height = 0.07
	drop.radial_segments = 6
	drop.rings = 3
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color("#8fd6f7")
	drop.material = look
	rain.mesh = drop
	rain.amount = 26
	rain.lifetime = 0.5
	rain.direction = Vector3(0.45, -0.6, 0)
	rain.spread = 13.0
	rain.initial_velocity_min = 0.8
	rain.initial_velocity_max = 1.2
	rain.gravity = Vector3(0, -5.0, 0)
	rain.position = Vector3(-0.18, 1.0, 0.1)
	rain.emitting = false
	add_child(rain)
	var tween := create_tween()
	tween.tween_property(holder, "rotation:z", -0.75, 0.25).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: rain.emitting = true)
	tween.tween_interval(0.65)
	tween.tween_callback(func() -> void: rain.emitting = false)
	tween.tween_property(holder, "rotation:z", 0.0, 0.2)
	tween.tween_interval(SECONDS - 1.1)
	tween.tween_callback(queue_free)
