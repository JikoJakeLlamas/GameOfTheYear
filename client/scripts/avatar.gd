class_name Avatar
extends Node3D
## A person: one skin over a small skeleton. The parts are sculpted by tools/art/make_people.gd.

const WALK := 4.5
## Parts of a person, each with its own color in the palette.
enum {SKIN, FACE, HAIR, BROW, SHIRT, TRIM, PANTS, SEAM, THREAD, METAL, SHOE, SOLE, WHITE, DARK, STRAW, ACCENT, LEAF, PARTS}
enum {HIPS, SPINE, HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R, THIGH_L, SHIN_L, THIGH_R, SHIN_R}
## Where each bone turns, and the bone it hangs from. Left is +x.
const JOINTS: Array = [
	[Vector3(0, 0.84, 0), -1], [Vector3(0, 0.95, 0), HIPS], [Vector3(0, 1.36, -0.005), SPINE],
	[Vector3(0.152, 1.222, -0.005), SPINE], [Vector3(0.235, 1.0, -0.012), ARM_L], [Vector3(-0.152, 1.222, -0.005), SPINE], [Vector3(-0.235, 1.0, -0.012), ARM_R],
	[Vector3(0.078, 0.8, 0), HIPS], [Vector3(0.087, 0.44, 0.008), THIGH_L], [Vector3(-0.078, 0.8, 0), HIPS], [Vector3(-0.087, 0.44, 0.008), THIGH_R],
]
const ARM_REST := 0.35  # how far from hanging straight down the arms were sculpted
const FACE_AREA := Rect2(-0.17, 1.36, 0.34, 0.34)  # what the pictures in face_*.res cover
## What a part looks like up close, for person.gdshader. The prints are for shirts.
enum Stuff {PLAIN, SKIN, FACE, HAIR, CLOTH, STRIPES, CHECKS, DOTS, FLOWERS, DENIM, LEATHER, STRAW, METAL}
## Used for whatever a look leaves out, as in farms made before there was a choice.
const USUAL := {
	"body": "man", "eyes": "#5b3a22", "style": "short", "outfit": "overalls", "print": "plain", "pants": "#3c5488", "shoes": "boots", "shoe_color": "#8a5630",
	"lips": "none", "shadow": "none", "blush": "none", "lashes": "natural", "freckles": "no", "hat": "none", "extra": "none", "accent": "#c4402c",
}

var speed := WALK
var chin_up := 0.34  # the camera looks down on everyone, so they look up a little
var raise_l := 0.0  # emotes lift the arms: 0 hangs down, PI points up
var raise_r := 0.0
var _arms_out := 0.1  # how far the arms hang from the body
var _bones: Skeleton3D
var _face: ShaderMaterial
var _blink := randf_range(1.0, 4.0)  # seconds until the eyes close
var _path: PackedVector3Array = []
var _phase := 0.0
var _stride := 0.0  # 0 standing, 1 walking
var _clock := randf() * 60.0
var _steering := false
var _speech: Label3D
var _emote: Tween
var _riding := ""  # what this person is on: a kind and a color
var _vehicle: Node3D
var _seat := {}  # one of VehicleModels.POSES
var _was_at := Vector3.ZERO

signal arrived


func dress(look: Dictionary) -> void:
	if _emote:
		_emote.kill()
		raise_l = 0.0
		raise_r = 0.0
	if _bones:
		_bones.free()
	look = look.merged(USUAL)
	_arms_out = 0.26 if look["outfit"] in ["dress", "skirt"] else 0.15
	_bones = Skeleton3D.new()
	for i in JOINTS.size():
		var joint: Array = JOINTS[i]
		_bones.add_bone(str(i))
		_bones.set_bone_parent(i, joint[1])
		_bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, joint[0] - (JOINTS[joint[1]][0] if joint[1] >= 0 else Vector3.ZERO)))
	_bones.reset_bone_poses()
	add_child(_bones)
	var material := _material(look)
	_face = material
	var skin := _bones.create_skin_from_rest_transforms()
	for part in _parts(look):
		var model := MeshInstance3D.new()
		model.mesh = load("res://art/people/%s.res" % part)
		model.material_override = material
		model.skin = skin
		if part in ["wear_straw", "wear_cap"]:
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # or the face is always dark
		_bones.add_child(model)
		model.skeleton = NodePath("..")
	_pose()


## The files this look is made of.
static func _parts(look: Dictionary) -> PackedStringArray:
	var parts := PackedStringArray(["%s_%s" % [look["body"], look["outfit"]], "head_" + look["body"], "shoes_" + look["shoes"]])
	if look["style"] != "none":
		parts.append("hair_%s%s" % [look["style"], "_hat" if look["hat"] in ["straw", "cap", "bandana"] else ""])
	for item: String in [look["hat"], look["extra"]]:
		if item != "none":
			parts.append("wear_" + item)
	return parts


static var _faces := {}

static func _masks(body: String) -> Texture2DArray:
	if not _faces.has(body):
		var all: Image = load("res://art/people/face_%s.res" % body)
		var layers: Array[Image] = []
		for i in 3:
			layers.append(all.get_region(Rect2i(0, all.get_width() * i, all.get_width(), all.get_width())))
			layers[i].generate_mipmaps()
		_faces[body] = Texture2DArray.new()
		_faces[body].create_from_images(layers)
	return _faces[body]


static func _material(look: Dictionary) -> ShaderMaterial:
	var skin := Color(look["skin"])
	var hair := Color(look["hair"])
	var shirt := Color(look["shirt"])
	var pants := Color(look["pants"])
	var shoe := Color(look["shoe_color"])
	var bare_pants: bool = look["outfit"] in ["overalls", "jeans", "hoodie"]
	var print: int = {"plain": Stuff.CLOTH, "stripes": Stuff.STRIPES, "checks": Stuff.CHECKS, "dots": Stuff.DOTS, "flowers": Stuff.FLOWERS}[look["print"]]
	var colors := {
		SKIN: [skin, Stuff.SKIN], FACE: [skin, Stuff.FACE], HAIR: [hair, Stuff.HAIR], BROW: [hair.darkened(0.2), Stuff.HAIR],
		SHIRT: [shirt, print], TRIM: [shirt.lerp(Color.WHITE, 0.35) if shirt.get_luminance() < 0.6 else shirt.darkened(0.14), Stuff.CLOTH],
		PANTS: [pants, Stuff.DENIM if bare_pants else Stuff.CLOTH], SEAM: [pants.lightened(0.13), Stuff.DENIM if bare_pants else Stuff.CLOTH],
		THREAD: [Color("#e9bf78"), Stuff.PLAIN], METAL: [Color("#f3c64f"), Stuff.METAL],
		SHOE: [shoe, Stuff.LEATHER], SOLE: [shoe.darkened(0.45), Stuff.LEATHER], WHITE: [Color("#fbf6ec"), Stuff.PLAIN], DARK: [Color("#2a2322"), Stuff.LEATHER],
		STRAW: [Color("#f0d080"), Stuff.STRAW], ACCENT: [Color(look["accent"]), Stuff.CLOTH], LEAF: [Color("#4f9a4a"), Stuff.PLAIN],
	}
	var palette := PackedVector4Array()
	for part in PARTS:
		var color: Color = colors[part][0]
		palette.append(Vector4(color.r, color.g, color.b, colors[part][1]))
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/person.gdshader")
	material.set_shader_parameter("detail", preload("res://art/detail.png"))
	material.set_shader_parameter("face", _masks(look["body"]))
	material.set_shader_parameter("palette", palette)
	material.set_shader_parameter("print_color", shirt.lerp(Color.WHITE, 0.72) if shirt.get_luminance() < 0.62 else shirt.lerp(Color(look["accent"]), 0.75))
	material.set_shader_parameter("gown", look["outfit"] == "dress")
	material.set_shader_parameter("iris", Color(look["eyes"]))
	# Without make-up lips and cheeks only have a little more color than the skin.
	var natural := skin.lerp(Color("#c2474a"), 0.34 if look["body"] == "woman" else 0.2)
	material.set_shader_parameter("lips", natural if look["lips"] == "none" else Color(look["lips"]))
	material.set_shader_parameter("blush", Color(skin.lerp(Color("#f0604f"), 0.5), 0.32) if look["blush"] == "none" else Color(Color(look["blush"]), 0.62))
	material.set_shader_parameter("shadow", Color(skin, 0.0) if look["shadow"] == "none" else Color(Color(look["shadow"]), 0.8))
	material.set_shader_parameter("glam", 1.0 if look["lashes"] == "long" else 0.0)
	material.set_shader_parameter("freckles", 0.6 if look["freckles"] == "yes" else 0.0)
	return material


## Gets on a vehicle, or off with an empty kind.
func ride(kind: String, color := "") -> void:
	if _riding == (kind + color):
		return
	_riding = kind + color
	if _vehicle:
		_vehicle.free()
		_vehicle = null
	_seat = {}
	if not kind.is_empty():
		_vehicle = VehicleModels.build(kind, Color(color))
		_seat = VehicleModels.POSES[kind]
		add_child(_vehicle)
	if _bones:
		_pose()


func is_riding() -> bool:
	return _vehicle != null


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
	_clock += delta
	var before := position
	_walk(delta)
	_stride = move_toward(_stride, 1.0 if _steering or position != before else 0.0, delta * 7.0)
	_steering = false
	if _vehicle:
		_roll()
	_was_at = position
	if _stride > 0.0:
		_phase += delta * 2.3 * clampf(speed, 1.2, 5.0)
	if _bones:
		_pose()
		_blink -= delta
		if _blink < 0.14:
			_face.set_shader_parameter("open", clampf(absf(_blink - 0.07) / 0.07, 0.0, 1.0))
			if _blink <= 0.0:
				_blink = randf_range(2.0, 5.5)


## Turns the wheels as far as the road went by.
func _roll() -> void:
	var gone := position.distance_to(_was_at)
	if gone > 2.0:
		return  # moved to another place
	for wheel: Node3D in _vehicle.get_children():
		if wheel.name.begins_with("Wheel"):
			wheel.rotation.x = fmod(wheel.rotation.x + gone / wheel.position.y, TAU)
	_vehicle.get_node("Body").position.y = absf(sin(_phase * 1.5)) * 0.018 * _stride


func _walk(delta: float) -> void:
	if _path.is_empty():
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
	if _path.is_empty():
		arrived.emit()


func _pose() -> void:
	if _vehicle:
		_pose_seated()
		return
	var swing := sin(_phase) * _stride
	var breath := sin(_clock * 1.9) * (1.0 - _stride)
	var brisk := clampf(speed / WALK, 0.5, 1.0)
	_bones.set_bone_pose_position(HIPS, JOINTS[HIPS][0] + Vector3(0, absf(cos(_phase)) * 0.035 * _stride * brisk - 0.022 * _stride, 0))
	_turn(HIPS, Vector3(0, -swing * 0.12, sin(_clock * 0.6) * 0.012 * (1.0 - _stride)))
	_turn(SPINE, Vector3(0.05 * _stride + breath * 0.012, swing * 0.22, 0))
	_turn(HEAD, Vector3(-chin_up - 0.03 * _stride - breath * 0.012, -swing * 0.1 + sin(_clock * 0.45) * 0.16 * (1.0 - _stride), 0))
	for left: bool in [true, false]:
		var side := 1.0 if left else -1.0
		var ahead := swing * side * brisk  # this leg back, this arm forward
		_turn(THIGH_L if left else THIGH_R, Vector3(ahead * 0.62 - 0.06 * _stride, 0, 0))
		_turn(SHIN_L if left else SHIN_R, Vector3((0.12 + 0.95 * maxf(0.0, -cos(_phase) * side)) * _stride * brisk, 0, 0))
		var raised := raise_l if left else raise_r
		var down := 1.0 - minf(raised, 1.0)
		_turn(ARM_L if left else ARM_R, Vector3(-ahead * 0.6 * down, 0, side * (raised + (_arms_out + breath * 0.012) * down - ARM_REST)))
		_turn(FOREARM_L if left else FOREARM_R, Vector3(-(0.16 + 0.42 * _stride) * down, 0, side * 0.3 * (1.0 - down) * (1.0 + sin(_clock * 9.0) * 0.8)))


func _pose_seated() -> void:
	var breath := sin(_clock * 1.9)
	_bones.set_bone_pose_position(HIPS, JOINTS[HIPS][0] + _seat["hips"])
	_turn(HIPS, Vector3.ZERO)
	_turn(SPINE, Vector3(_seat["lean"] + breath * 0.01, 0, 0))
	_turn(HEAD, Vector3(-chin_up - _seat["lean"] * 0.6, sin(_clock * 0.45) * 0.1, 0))
	for left: bool in [true, false]:
		var side := 1.0 if left else -1.0
		var push: float = sin(_phase * 0.8) * side * _seat.get("pedals", 0.0)
		_turn(THIGH_L if left else THIGH_R, Vector3(_seat["thigh"] + push, 0, side * _seat.get("wide", 0.05)))
		_turn(SHIN_L if left else SHIN_R, Vector3(_seat["shin"] - push * 0.7, 0, 0))
		var raised := raise_l if left else raise_r
		var down := 1.0 - minf(raised, 1.0)
		_turn(ARM_L if left else ARM_R, Vector3((_seat["arm"] - _seat["lean"]) * down, 0, side * (raised - ARM_REST * (1.0 - down) - (ARM_REST - 0.1) * down)))
		_turn(FOREARM_L if left else FOREARM_R, Vector3(_seat["forearm"] * down, 0, side * 0.3 * (1.0 - down)))


func _turn(bone: int, angles: Vector3) -> void:
	_bones.set_bone_pose_rotation(bone, Quaternion.from_euler(angles))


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
	raise_l = 0.0
	raise_r = 0.0
	_bones.position.y = 0.0
	_bones.rotation.y = 0.0
	_emote = create_tween()
	match move:
		"wave":
			_emote.tween_property(self, "raise_l", 2.5, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			_emote.tween_interval(1.3)
		"jump":
			for i in 3:
				_emote.tween_property(_bones, "position:y", 0.5, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				_emote.parallel().tween_property(self, "raise_l", 2.5, 0.16)
				_emote.parallel().tween_property(self, "raise_r", 2.5, 0.16)
				_emote.tween_property(_bones, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		"dance":
			for i in 4:
				var high := 2.4 if i % 2 == 0 else 1.0
				_emote.tween_property(_bones, "rotation:y", (i + 1) * PI, 0.4)
				_emote.parallel().tween_property(self, "raise_l", high, 0.4)
				_emote.parallel().tween_property(self, "raise_r", 3.4 - high, 0.4)
	_emote.tween_property(self, "raise_l", 0.0, 0.25)
	_emote.parallel().tween_property(self, "raise_r", 0.0, 0.25)
	_emote.tween_callback(func() -> void: _bones.rotation.y = 0.0)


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
