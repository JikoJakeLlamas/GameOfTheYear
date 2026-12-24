class_name Pest
extends Node3D
## A bug that nibbles on a crop, with a mark over it so nobody misses it. It hops away when somebody shoos it.

const KINDS: Array[String] = ["caterpillar", "snail", "grasshopper"]
const INK := Color("#2b1d17")
static var _made := {}
var _clock := randf() * 10.0
var _bug: MeshInstance3D
var _mark: MeshInstance3D


static func on(kind: String, at: Vector3, height: float) -> Pest:
	var pest := Pest.new()
	pest.position = at
	pest._bug = MeshInstance3D.new()
	pest._bug.mesh = mesh(kind)
	pest._bug.position = Vector3(0, height, 0.12)
	pest._bug.rotation.y = randf_range(-0.7, 0.7)
	pest.add_child(pest._bug)
	pest._mark = MeshInstance3D.new()
	pest._mark.mesh = _sign_mesh()
	pest._mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pest._mark.position = Vector3(0, height + 0.85, 0)
	pest._mark.rotation.x = -CameraRig.PITCH
	pest.add_child(pest._mark)
	return pest


func _process(delta: float) -> void:
	_clock += delta
	# It takes small bites: down, a wiggle, and up again.
	_bug.rotation.x = maxf(0.0, sin(_clock * 3.2)) * 0.22
	_bug.rotation.z = sin(_clock * 6.4) * 0.05
	_mark.position.y = _bug.position.y + 0.85 + absf(sin(_clock * 2.6)) * 0.12


func leave() -> void:
	set_process(false)
	_mark.hide()
	var away := create_tween()
	away.tween_property(_bug, "position", _bug.position + Vector3(0.7, 0.9, 0.3), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	away.tween_property(_bug, "position", _bug.position + Vector3(1.5, -0.1, 0.6), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	away.parallel().tween_property(_bug, "scale", Vector3.ONE * 0.05, 0.3)
	away.tween_callback(queue_free)


static func _sign_mesh() -> ArrayMesh:
	if not _made.has("mark"):
		var kit := MeshKit.new()
		kit.ball(Vector3.ZERO, Vector3(0.42, 0.42, 0.1), Color("#fff8ea"), 22)
		kit.ring(Vector3.ZERO, 0.2, 0.03, Color("#d8402f"), Vector3(PI / 2.0, 0, 0), 24)
		kit.capsule(Vector3(0, 0.05, 0.05), 0.034, 0.19, Color("#d8402f"), Vector3.ZERO, 12)
		kit.ball(Vector3(0, -0.11, 0.05), Vector3(0.07, 0.07, 0.05), Color("#d8402f"), 12)
		_made["mark"] = kit.build()
	return _made["mark"]


## Looks towards +z and sits on the ground at the origin.
static func mesh(kind: String) -> ArrayMesh:
	if not _made.has(kind):
		var kit := MeshKit.new()
		match kind:
			"caterpillar": _caterpillar(kit)
			"snail": _snail(kit)
			_: _grasshopper(kit)
		_made[kind] = kit.build()
	return _made[kind]


static func _eyes(kit: MeshKit, at: Vector3, apart: float, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector3(side * apart, 0, 0)
		kit.ball(eye, Vector3(size, size * 1.15, size * 0.8), Color.WHITE, 14)
		kit.ball(eye + Vector3(0, 0, size * 0.28), Vector3(size * 0.6, size * 0.72, size * 0.4), INK, 12)
		kit.ball(eye + Vector3(size * 0.12, size * 0.2, size * 0.44), Vector3.ONE * size * 0.2, Color.WHITE, 8)


static func _caterpillar(kit: MeshKit) -> void:
	var skin := Color("#8fcb3f")
	for i in 5:
		var z := -0.3 + i * 0.13
		var up: float = [0.1, 0.14, 0.2, 0.17, 0.13][i]
		var tint := skin.lightened(0.1) if i % 2 else Color("#f2b632")
		kit.ball(Vector3(0, up, z), Vector3.ONE * (0.2 + 0.012 * i), tint, 18)
		for side: float in [-1.0, 1.0]:
			kit.ball(Vector3(side * 0.085, up + 0.02, z), Vector3(0.05, 0.06, 0.06), Color("#d8402f"), 10)
			kit.capsule(Vector3(side * 0.06, maxf(up - 0.09, 0.03), z), 0.022, 0.08, Color("#e08a3a"), Vector3.ZERO, 8)
		kit.pipe(Vector3(0, up + 0.09, z), Vector3(0, up + 0.15, z - 0.02), 0.008, skin.darkened(0.35))
	kit.ball(Vector3(0, 0.23, 0.36), Vector3(0.29, 0.28, 0.27), skin.lightened(0.08), 24)
	_eyes(kit, Vector3(0, 0.27, 0.47), 0.065, 0.085)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(side * 0.11, 0.19, 0.455), Vector3(0.05, 0.035, 0.03), Color("#f08f7a"), 10)
		kit.pipe(Vector3(side * 0.05, 0.34, 0.36), Vector3(side * 0.1, 0.46, 0.38), 0.011, skin.darkened(0.45))
		kit.ball(Vector3(side * 0.1, 0.47, 0.38), Vector3.ONE * 0.045, Color("#d8402f"), 10)
	kit.capsule(Vector3(0, 0.175, 0.488), 0.009, 0.06, INK, Vector3(0, 0, PI / 2.0), 8)


static func _snail(kit: MeshKit) -> void:
	var skin := Color("#e5bd84")
	var shell := Color("#b5652f")
	for i in 7:
		kit.ball(Vector3(0, 0.05 + 0.005 * i, -0.33 + i * 0.1), Vector3(0.12 + 0.016 * i, 0.09 + 0.006 * i, 0.17), skin.darkened(0.06), 16)
	kit.ball(Vector3(0, 0.15, 0.3), Vector3(0.18, 0.24, 0.19), skin, 18)
	kit.ball(Vector3(0, 0.24, 0.35), Vector3(0.2, 0.18, 0.18), skin.lightened(0.08), 20)
	# The shell winds inwards on both sides.
	kit.ball(Vector3(0, 0.27, -0.08), Vector3(0.27, 0.42, 0.42), shell, 26)
	for side: float in [-1.0, 1.0]:
		for i in 26:
			var turn := i * 0.42
			var out := 0.17 * (1.0 - i / 28.0)
			kit.ball(Vector3(side * (0.1 + 0.035 * i / 26.0), 0.27 + sin(turn) * out, -0.08 + cos(turn) * out), Vector3.ONE * (0.062 - 0.001 * i), Color("#f0c886") if i % 6 < 4 else Color("#d98f4a"), 9)
		kit.pipe(Vector3(side * 0.05, 0.3, 0.36), Vector3(side * 0.085, 0.42, 0.4), 0.016, skin)
		kit.ball(Vector3(side * 0.06, 0.21, 0.435), Vector3(0.04, 0.028, 0.03), Color("#f08f7a"), 10)
	_eyes(kit, Vector3(0, 0.44, 0.405), 0.088, 0.085)
	kit.capsule(Vector3(0, 0.2, 0.445), 0.008, 0.06, INK, Vector3(0, 0, PI / 2.0), 8)


static func _grasshopper(kit: MeshKit) -> void:
	var skin := Color("#cf9a35")
	var pale := Color("#f2dc8c")
	for i in 5:
		kit.ball(Vector3(0, 0.2 - 0.008 * i, 0.02 - i * 0.085), Vector3(0.17 - 0.018 * i, 0.16 - 0.016 * i, 0.15), pale if i % 2 else skin, 16)
	kit.ball(Vector3(0, 0.23, 0.13), Vector3(0.2, 0.21, 0.22), skin, 20)
	kit.ball(Vector3(0, 0.27, 0.29), Vector3(0.19, 0.22, 0.18), skin.lightened(0.1), 20)
	_eyes(kit, Vector3(0, 0.32, 0.34), 0.075, 0.09)
	kit.capsule(Vector3(0, 0.21, 0.375), 0.008, 0.06, INK, Vector3(0, 0, PI / 2.0), 8)
	for side: float in [-1.0, 1.0]:
		kit.leaf(Vector3(side * 0.05, 0.31, 0.1), Vector3(side * 0.05, -0.03, -0.5), 0.12, Color("#7cc255"))
		# Long jumping legs, folded, and small ones in front.
		kit.pipe(Vector3(side * 0.09, 0.2, -0.02), Vector3(side * 0.15, 0.4, -0.2), 0.03, skin.darkened(0.12))
		kit.pipe(Vector3(side * 0.15, 0.4, -0.2), Vector3(side * 0.16, 0.02, -0.3), 0.014, skin.darkened(0.25))
		kit.capsule(Vector3(side * 0.16, 0.015, -0.26), 0.015, 0.1, skin.darkened(0.25), Vector3(PI / 2.0, 0, 0), 8)
		for z: float in [0.08, 0.2]:
			kit.pipe(Vector3(side * 0.07, 0.17, z), Vector3(side * 0.16, 0.13, z + 0.03), 0.013, skin.darkened(0.2))
			kit.pipe(Vector3(side * 0.16, 0.13, z + 0.03), Vector3(side * 0.18, 0.01, z + 0.05), 0.011, skin.darkened(0.2))
		kit.pipe(Vector3(side * 0.04, 0.37, 0.32), Vector3(side * 0.1, 0.53, 0.42), 0.007, skin.darkened(0.4))
		kit.pipe(Vector3(side * 0.1, 0.53, 0.42), Vector3(side * 0.13, 0.58, 0.56), 0.006, skin.darkened(0.4))
