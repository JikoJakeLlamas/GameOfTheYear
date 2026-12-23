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
	var jeans := Color("#3c4f76")
	var body := MeshKit.new()
	body.box(Vector3(0, 1.02, 0), Vector3(0.42, 0.55, 0.25), shirt)
	body.box(Vector3(0, 0.74, 0), Vector3(0.4, 0.14, 0.24), jeans)
	body.tube(Vector3(0, 1.34, 0), 0.07, 0.07, 0.12, skin)
	body.ball(Vector3(0, 1.52, 0), Vector3(0.32, 0.36, 0.32), skin)
	body.ball(Vector3(0, 1.59, -0.04), Vector3(0.36, 0.32, 0.34), hair)
	body.ball(Vector3(-0.07, 1.52, 0.15), Vector3(0.045, 0.06, 0.03), Color("#222222"))
	body.ball(Vector3(0.07, 1.52, 0.15), Vector3(0.045, 0.06, 0.03), Color("#222222"))
	if look.get("hat", true):
		body.tube(Vector3(0, 1.68, 0), 0.34, 0.34, 0.03, Color("#e8c46b"))
		body.tube(Vector3(0, 1.77, 0), 0.19, 0.15, 0.16, Color("#e8c46b"))
	_lift.add_child(body.node())
	for side: float in [-1.0, 1.0]:
		_add_limb(Vector3(side * 0.11, 0.72, 0), MeshKit.new()
			.box(Vector3(0, -0.3, 0), Vector3(0.16, 0.6, 0.18), jeans)
			.box(Vector3(0, -0.65, 0.04), Vector3(0.17, 0.12, 0.28), Color("#6b4226")))
	for side: float in [1.0, -1.0]:
		_add_limb(Vector3(side * 0.27, 1.26, 0), MeshKit.new()
			.box(Vector3(0, -0.13, 0), Vector3(0.13, 0.28, 0.16), shirt)
			.box(Vector3(0, -0.4, 0), Vector3(0.1, 0.28, 0.12), skin))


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
