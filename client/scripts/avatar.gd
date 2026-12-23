class_name Avatar
extends Node3D
## Placeholder adult character built from primitives.

const WALK := 4.5

var speed := WALK
var _limbs: Array[Node3D] = []
var _path: PackedVector3Array = []
var _phase := 0.0
var _steering := false
var _lift: Node3D  # holds the model, so emotes never move the character itself
var _speech: Label3D
var _emote: Tween

signal arrived


func dress(look: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	_limbs.clear()
	_lift = Node3D.new()
	add_child(_lift)
	var skin := Color(look["skin"])
	var hair := Color(look["hair"])
	var shirt := Color(look["shirt"])
	var jeans := Color("#3c5488")
	var boots := Color("#6b4226")
	var body := MeshKit.new()
	# Shirt with a collar, under dungarees with straps, a pocket and brass buttons.
	body.ball(Vector3(0, 1.1, 0), Vector3(0.46, 0.5, 0.31), shirt, 12)
	body.tube(Vector3(0, 0.97, 0), 0.2, 0.2, 0.26, shirt)
	body.tube(Vector3(0, 0.82, 0), 0.19, 0.215, 0.26, jeans)
	body.box(Vector3(0, 1.03, 0.115), Vector3(0.27, 0.26, 0.1), jeans)
	body.box(Vector3(0, 1.04, 0.17), Vector3(0.14, 0.11, 0.02), jeans.lightened(0.14))
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * 0.12, 1.24, 0.09), Vector3(0.055, 0.2, 0.05), jeans, Vector3(-0.5, 0, 0))
		body.box(Vector3(side * 0.1, 1.14, -0.135), Vector3(0.055, 0.38, 0.05), jeans, Vector3(0.2, 0, side * 0.15))
		body.ball(Vector3(side * 0.11, 1.14, 0.17), Vector3.ONE * 0.045, Color("#f0c14b"), 6)
		body.box(Vector3(side * 0.06, 1.31, 0.09), Vector3(0.12, 0.05, 0.08), shirt.lightened(0.25), Vector3(0.3, 0, side * -0.5))
	body.tube(Vector3(0, 1.35, 0), 0.075, 0.07, 0.12, skin.darkened(0.08))
	# Head: ears, eyes that shine, brows, a nose, rosy cheeks and a smile.
	body.ball(Vector3(0, 1.55, 0), Vector3(0.38, 0.39, 0.36), skin, 14)
	for side: float in [-1.0, 1.0]:
		body.ball(Vector3(side * 0.19, 1.53, 0), Vector3(0.07, 0.1, 0.07), skin.darkened(0.05), 7)
		body.ball(Vector3(side * 0.075, 1.555, 0.162), Vector3(0.062, 0.085, 0.04), Color("#2a211d"), 8)
		body.ball(Vector3(side * 0.075 + 0.012, 1.578, 0.18), Vector3.ONE * 0.022, Color.WHITE, 5)
		body.box(Vector3(side * 0.08, 1.632, 0.165), Vector3(0.07, 0.016, 0.02), hair.darkened(0.2), Vector3(0, 0, side * 0.08))
		body.ball(Vector3(side * 0.12, 1.49, 0.145), Vector3(0.075, 0.05, 0.03), skin.lerp(Color("#f0665a"), 0.4), 7)
		body.box(Vector3(side * 0.022, 1.452, 0.165), Vector3(0.05, 0.016, 0.02), Color("#8f3b33"), Vector3(0, 0, side * 0.35))
	body.ball(Vector3(0, 1.515, 0.185), Vector3(0.05, 0.045, 0.05), skin.darkened(0.07), 7)
	body.ball(Vector3(0, 1.62, -0.045), Vector3(0.42, 0.34, 0.37), hair, 12)
	body.ball(Vector3(0, 1.5, -0.11), Vector3(0.36, 0.3, 0.24), hair.darkened(0.08), 9)
	for i in 5:
		body.ball(Vector3(-0.13 + i * 0.065, 1.715 - 0.012 * absf(i - 2.0), 0.125 - 0.012 * absf(i - 2.0)), Vector3(0.11, 0.09, 0.09), hair.lightened(0.05 * (i % 2)), 6)
	if look.get("hat", true):
		var straw := Color("#ecc970")
		body.tube(Vector3(0, 1.72, 0), 0.37, 0.34, 0.035, straw, Vector3.ZERO, 18)
		body.ring(Vector3(0, 1.722, 0), 0.36, 0.022, straw.darkened(0.14), Vector3.ZERO, 18)
		body.ring(Vector3(0, 1.74, 0), 0.27, 0.008, straw.darkened(0.12), Vector3.ZERO, 16)
		body.tube(Vector3(0, 1.81, 0), 0.205, 0.17, 0.17, straw, Vector3.ZERO, 14)
		body.ball(Vector3(0, 1.89, 0), Vector3(0.34, 0.09, 0.34), straw.lightened(0.06), 12)
		body.tube(Vector3(0, 1.765, 0), 0.212, 0.207, 0.055, Color("#c4402c"), Vector3.ZERO, 14)
		body.ball(Vector3(0.19, 1.785, 0.1), Vector3.ONE * 0.09, Color("#fff3f7"), 6)
		body.ball(Vector3(0.215, 1.79, 0.115), Vector3.ONE * 0.045, Color("#ffc84a"), 5)
	else:
		body.ball(Vector3(0.05, 1.77, 0.01), Vector3(0.3, 0.12, 0.28), hair.lightened(0.07), 9)
	_lift.add_child(body.node())
	for side: float in [-1.0, 1.0]:
		_add_limb(Vector3(side * 0.105, 0.74, 0), MeshKit.new()
			.capsule(Vector3(0, -0.26, 0), 0.093, 0.56, jeans)
			.tube(Vector3(0, -0.47, 0), 0.105, 0.105, 0.07, jeans.lightened(0.2))
			.tube(Vector3(0, -0.57, 0), 0.085, 0.09, 0.18, boots)
			.ball(Vector3(0, -0.655, 0.045), Vector3(0.18, 0.13, 0.29), boots, 9)
			.box(Vector3(0, -0.715, 0.045), Vector3(0.175, 0.035, 0.285), boots.darkened(0.4)))
	for side: float in [1.0, -1.0]:
		_add_limb(Vector3(side * 0.25, 1.24, 0), MeshKit.new()
			.ball(Vector3(0, -0.02, 0), Vector3(0.17, 0.17, 0.17), shirt, 8)
			.capsule(Vector3(side * 0.015, -0.12, 0), 0.074, 0.28, shirt)
			.tube(Vector3(side * 0.02, -0.235, 0), 0.082, 0.082, 0.045, shirt.lightened(0.2))
			.capsule(Vector3(side * 0.02, -0.34, 0), 0.053, 0.24, skin)
			.ball(Vector3(side * 0.02, -0.47, 0.01), Vector3(0.115, 0.13, 0.125), skin, 8)
			.ball(Vector3(side * -0.035, -0.45, 0.045), Vector3(0.045, 0.08, 0.05), skin, 5))


func _add_limb(at: Vector3, kit: MeshKit) -> void:
	var limb := kit.node()
	limb.position = at
	_lift.add_child(limb)
	_limbs.append(limb)


## Replaces any current walk. `arrived` is emitted only when a walk reaches its end.
func walk(path: PackedVector3Array) -> void:
	_path = path


func is_walking() -> bool:
	return not _path.is_empty()


## Moves directly, for the joystick. `can_stand` says whether a point is walkable.
func steer(direction: Vector2, delta: float, can_stand: Callable) -> void:
	_path.clear()
	_steering = true
	var step := direction * speed * delta
	for move: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.y)]:
		if can_stand.call(position + move):
			position += move
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.y), minf(1.0, 14.0 * delta))


func _process(delta: float) -> void:
	if _steering:
		_steering = false
		_swing(delta)
		return
	if _path.is_empty():
		for limb in _limbs:
			limb.rotation.x = lerpf(limb.rotation.x, 0.0, minf(1.0, 12.0 * delta))
		return
	var step := speed * delta
	while step > 0.0 and not _path.is_empty():
		var to := _path[0] - position
		if to.length() <= step:
			step -= to.length()
			position = _path[0]
			_path.remove_at(0)
		else:
			position += to.normalized() * step
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, 14.0 * delta))
			step = 0.0
	_swing(delta)
	if _path.is_empty():
		arrived.emit()


func _swing(delta: float) -> void:
	_phase += delta * 11.0
	for i in _limbs.size():
		_limbs[i].rotation.x = sin(_phase) * 0.6 * (1.0 if i % 2 == 0 else -1.0)


## Player's name over the head.
func tag(text: String) -> void:
	_floating(text, 2.2, 40, Color("#fff4dc"))


## Shows a line over the head for a few seconds.
func say(text: String) -> void:
	if is_instance_valid(_speech):
		_speech.free()
	_speech = _floating(text, 2.75, 54, Color("#ffd873"))
	var tween := _speech.create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(_speech, "transparency", 1.0, 0.4)
	tween.tween_callback(_speech.queue_free)


## move is wave, jump or dance.
func emote(move: String) -> void:
	if _emote:
		_emote.kill()
	var arms: Array[Node3D] = [_limbs[2], _limbs[3]]
	for arm in arms:
		arm.rotation.z = 0.0
	_lift.position.y = 0.0
	_lift.rotation.y = 0.0
	_emote = create_tween()
	match move:
		"wave":
			for i in 3:
				_emote.tween_property(arms[0], "rotation:z", 2.9, 0.18)
				_emote.tween_property(arms[0], "rotation:z", 2.2, 0.18)
		"jump":
			for i in 3:
				_emote.tween_property(_lift, "position:y", 0.55, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				_emote.parallel().tween_property(arms[0], "rotation:z", 2.6, 0.16)
				_emote.parallel().tween_property(arms[1], "rotation:z", -2.6, 0.16)
				_emote.tween_property(_lift, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		"dance":
			for i in 4:
				var side := 1.0 if i % 2 == 0 else -1.0
				_emote.tween_property(_lift, "rotation:y", (i + 1) * PI, 0.4)
				_emote.parallel().tween_property(arms[0], "rotation:z", 1.6 + side * 0.9, 0.4)
				_emote.parallel().tween_property(arms[1], "rotation:z", -1.6 + side * 0.9, 0.4)
	_emote.tween_property(arms[0], "rotation:z", 0.0, 0.2)
	_emote.parallel().tween_property(arms[1], "rotation:z", 0.0, 0.2)
	_emote.tween_callback(func() -> void: _lift.rotation.y = 0.0)


## Fewer shadows, for characters that can be there by the dozen.
func lighten() -> void:
	for limb: MeshInstance3D in _limbs:
		limb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _floating(text: String, height: float, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.outline_size = 14
	label.outline_modulate = Color("#2a2018")
	label.modulate = color
	label.pixel_size = 0.0085
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.position.y = height
	add_child(label)
	return label
