class_name Avatar
extends Node3D
## A person: one skin over a small skeleton. The parts are sculpted by tools/art/make_people.gd.

const WALK := 4.5
## Parts of a person, each with its own color in the palette.
enum {SKIN, FACE, HAIR, BROW, SHIRT, TRIM, PANTS, SEAM, THREAD, METAL, SHOE, SOLE, WHITE, DARK, STRAW, ACCENT, LEAF, PARTS}
enum {HIPS, SPINE, HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R, THIGH_L, SHIN_L, THIGH_R, SHIN_R, FOOT_L, FOOT_R}
## Where each bone turns, and the bone it hangs from. Left is +x. The adventurers of hero.gd have their own, and feet too.
const JOINTS: Array = [
	[Vector3(0, 0.84, 0), -1], [Vector3(0, 0.95, 0), HIPS], [Vector3(0, 1.36, -0.005), SPINE],
	[Vector3(0.152, 1.222, -0.005), SPINE], [Vector3(0.235, 1.0, -0.012), ARM_L], [Vector3(-0.152, 1.222, -0.005), SPINE], [Vector3(-0.235, 1.0, -0.012), ARM_R],
	[Vector3(0.078, 0.8, 0), HIPS], [Vector3(0.087, 0.44, 0.008), THIGH_L], [Vector3(-0.078, 0.8, 0), HIPS], [Vector3(-0.087, 0.44, 0.008), THIGH_R],
]
const FEET := [SHIN_L, SHIN_R]  # the bones they hang from
## How much further out than in JOINTS the shoulders are, and how tall someone is.
const BROAD := {"man": 0.03, "woman": -0.017}
const HEAD_SIZE := 0.92  # a person is about five heads tall
const TALL := {"man": 1.035, "woman": 0.965}
## How long each of these moves takes. The endless ones last until the person walks.
const ACTS := {"clap": 2.6, "bow": 1.7, "heart": 3.0, "cheer": 2.4, "dance": 4.4, "sit": INF, "pose": INF, "sow": 1.1, "pull": 1.05}
const ARM_REST := 0.35  # how far from hanging straight down the arms were sculpted
const FACE_AREA := Rect2(-0.17, 1.36, 0.34, 0.34)  # what the pictures in face_*.res cover
## What a part looks like up close, for person.gdshader. The prints are for shirts.
enum Stuff {PLAIN, SKIN, FACE, HAIR, CLOTH, STRIPES, CHECKS, DOTS, FLOWERS, DENIM, LEATHER, STRAW, METAL}
## Used for whatever a look leaves out, as in farms made before there was a choice.
const USUAL := {
	"body": "man", "eyes": "#5b3a22", "style": "short", "outfit": "overalls", "print": "plain", "pants": "#3c5488", "shoes": "boots", "shoe_color": "#8a5630",
	"nose": "1", "eye_shape": "1", "brows": "1", "chin": "1", "face": "1", "ears": "1", "build": "1", "hairdo": "1",
	"lips": "none", "shadow": "none", "blush": "none", "lashes": "natural", "freckles": "no", "hat": "none", "extra": "none", "accent": "#c4402c",
}

var speed := WALK
var chin_up := 0.12  # looks straight ahead, only a little up to the camera
var raise_l := 0.0  # emotes lift the arms: 0 hangs down, PI points up
var raise_r := 0.0
var _arms_out := 0.1  # how far the arms hang from the body
var _body := "man"
var _bones: Skeleton3D
var _since_pose := randf_range(0.0, 0.12)  # so that not everyone moves in the same frame
var _far := false
var _skin: Skin
var _unbend: Array[Transform3D] = []  # takes each bone back to where it was sculpted
var _face: ShaderMaterial
var _materials: Array[ShaderMaterial] = []  # all that bend the light copies, with the one of the face
var _look := {}
var _hero := false  # one of the adventurers of hero.gd
var whole := false:  # with every detail, for choosing a look. The world has the light ones.
	set(on):
		if on != whole:
			whole = on
			Hero.want_whole(on)
var _size := Hero.LIGHT
var _hips := Vector3.ZERO  # where they are in someone who stands
var _blink := randf_range(1.0, 4.0)  # seconds until the eyes close
var _act := ""  # one of ACTS, or empty
var _act_for := 0.0  # seconds since it began
var _last_act := ""  # still eases out after the move ended
var _act_weight := 0.0  # eases it in and out
var _path: PackedVector3Array = []
var _phase := 0.0
var _stride := 0.0  # 0 standing, 1 walking
var _clock := randf() * 60.0
var _steering := false
var _speech: Label3D
var _name_tag: Label3D
var _emote: Tween
var _riding := ""  # what this person is on: a kind and a color
var _vehicle: Node3D
var _seat := {}  # one of VehicleModels.POSES
var _was_at := Vector3.ZERO
var _load := ""  # what is in the crates of a delivery
var _crates: Node3D
var heard := false  # the hoofs of the player's own horse make a sound

signal arrived


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		whole = false


func dress(look: Dictionary) -> void:
	if _emote:
		_emote.kill()
		raise_l = 0.0
		raise_r = 0.0
	_act = ""
	_act_weight = 0.0
	if _bones:
		_bones.free()
	look = look.merged(USUAL)
	_body = look["body"]
	_look = look
	_hero = Hero.is_one(look)
	_arms_out = 0.24 if _hero else (0.26 if look["outfit"] in ["dress", "skirt"] else 0.15) + (0.06 if _body == "man" else 0.0)
	_bones = Skeleton3D.new()
	_stand_tall()
	var own := Hero.skeleton(_body) if _hero else []
	for i in JOINTS.size() + (FEET.size() if _hero else 0):
		var joint: Array = JOINTS[i].duplicate() if i < JOINTS.size() else [Vector3.ZERO, FEET[i - JOINTS.size()]]
		if _hero:
			joint[0] = own[i][0]
		elif i >= ARM_L and i <= FOREARM_R:
			joint[0].x += BROAD[_body] * signf(joint[0].x)
		_bones.add_bone(str(i))
		_bones.set_bone_parent(i, joint[1])
		_bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, joint[0] - (_bones.get_bone_global_rest(joint[1]).origin if joint[1] >= 0 else Vector3.ZERO)))
	_hips = _bones.get_bone_rest(HIPS).origin
	_bones.reset_bone_poses()
	add_child(_bones)
	_skin = Skin.new() if _hero else _bones.create_skin_from_rest_transforms()
	_unbend.clear()
	for bone in _bones.get_bone_count():
		_unbend.append(_bones.get_bone_global_rest(bone).affine_inverse())
		if _hero:  # these were made with their arms out
			_unbend[bone] *= own[bone][1]
			_skin.add_bind(bone, _unbend[bone])
	_materials.clear()
	var material := _material(look)
	_size = Hero.LIGHT
	if _hero:
		if whole and Hero.whole_ready(look):
			_size = Hero.WHOLE
		for part in Hero.parts_of(look):
			_materials.append(Hero.material(part, look, _size))
		_face = _materials[0]
	else:
		_face = material
	for part in _parts(look):
		if part.begins_with("wear_") and not material in _materials:
			_materials.append(material)
	if not _hero:
		_materials.assign([material])
	for each in _materials:
		each.set_shader_parameter("bends", _far)
	for part in _parts(look):
		var model := MeshInstance3D.new()
		model.set_meta("part", part)
		model.material_override = material if not _hero or part.begins_with("wear_") else _materials[Hero.parts_of(look).find(part)]
		if part in ["wear_straw", "wear_cap"]:
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # or the face is always dark
		_bones.add_child(model)
		_give_shape(model)
	if not _hero:
		_bones.set_bone_pose_scale(HEAD, Vector3.ONE * HEAD_SIZE)
	_pose()
	if _far:
		_send_bones()


## On a vehicle everyone is the same size, so that hands and feet reach what they should.
func _stand_tall() -> void:
	_bones.scale = Vector3.ONE * (1.0 if _vehicle else TALL[_body])


## The files this look is made of.
static func _parts(look: Dictionary) -> PackedStringArray:
	if Hero.is_one(look):
		var own := Hero.parts_of(look)
		for item: String in [look["hat"], look["extra"]]:
			if item != "none" and item != "scarf":  # they wear a scarf or a bow already, which gets the color
				own.append("wear_" + item)
		return own
	var parts := PackedStringArray(["%s_%s" % [look["body"], look["outfit"]], "head_" + look["body"], "shoes_" + look["shoes"]])
	if look["style"] != "none":
		parts.append("hair_%s%s" % [look["style"], "_hat" if look["hat"] in ["straw", "cap", "bandana"] else ""])
	for item: String in [look["hat"], look["extra"]]:
		if item != "none":
			parts.append("wear_" + item)
	return parts


const CLOSE := 25.0  # nearer than this, as in photos, every small movement can be seen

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
	material.set_shader_parameter("broad", BROAD[look["body"]])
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
	if _crates:
		_crates.free()
		_crates = null
	if _vehicle:
		_vehicle.free()
		_vehicle = null
	_seat = {}
	if not kind.is_empty():
		_vehicle = HorseMount.build(color) if kind == "horse" else VehicleModels.build(kind, Color(color))
		_seat = VehicleModels.POSES[kind]
		add_child(_vehicle)
	_stack(kind)
	if _bones:
		_stand_tall()
	if _name_tag:
		_name_tag.position.y = 2.2 + _raised()
	if _bones:
		_pose()


## Crates full of an item, or nothing with an empty name.
func carry(item: String) -> void:
	if item == _load:
		return
	_load = item
	if _crates:
		_crates.free()
		_crates = null
	_stack(_riding.get_slice("#", 0) if not _vehicle is HorseMount else "horse")


func _stack(kind: String) -> void:
	if _load.is_empty():
		return
	_crates = Cargo.on(kind, _load)
	# On a horse the crates go up and down with its back.
	((_vehicle as HorseMount).back() if _vehicle is HorseMount else self as Node3D).add_child(_crates)


## How much higher someone sits than they stand.
func _raised() -> float:
	return 0.8 if _vehicle is HorseMount else 0.0


func is_riding() -> bool:
	return _vehicle != null


## Replaces any current walk. `arrived` is emitted only when a walk reaches its end.
func walk(path: PackedVector3Array) -> void:
	_path = path


func is_walking() -> bool:
	return not _path.is_empty()


## Moves directly, towards the finger or by the keys. `can_stand` says whether a point is walkable.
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
	if _act and (_steering or position != before or _act_for > ACTS[_act] - 0.3):
		_end_act()
	_act_for += delta
	_act_weight = move_toward(_act_weight, 0.0 if _act.is_empty() else 1.0, delta / (0.12 if _act in ["sow", "pull"] else 0.3))
	_steering = false
	if _vehicle:
		_roll(delta)
	_was_at = position
	if _stride > 0.0:
		_phase += delta * (TAU * speed / lerpf(1.45, 2.75, _running()) if _hero else 2.3 * clampf(speed, 1.2, 5.0))
	if _bones:
		_fit_distance()
		_since_pose += delta
		if _since_pose >= _pose_every():
			_since_pose = 0.0
			_pose()
			if _far:
				_send_bones()
		_blink -= delta
		if _blink < 0.14:
			_face.set_shader_parameter("open", clampf(absf(_blink - 0.07) / 0.07, 0.0, 1.0))
			if _blink <= 0.0:
				_blink = randf_range(2.0, 5.5)


## Someone who only stands and breathes, seen from the usual distance, looks the same with fewer new poses.
func _pose_every() -> float:
	if _act_weight > 0.0 or not _far:
		return 0.0
	return 0.0 if _stride > 0.0 else 0.1


## Takes the light copies of all parts when the camera is far, and the full ones when it is near.
func _fit_distance() -> void:
	var camera := get_viewport().get_camera_3d()
	var far := not whole and camera != null and camera.global_position.distance_to(global_position) > CLOSE
	if whole and _hero and _size != Hero.WHOLE and Hero.whole_ready(_look):
		_size = Hero.WHOLE
		var parts := Hero.parts_of(_look)
		for i in parts.size():
			Hero.give_pictures(_materials[i], parts[i], _size)
	elif far == _far:
		return
	_far = far
	_since_pose = INF
	for material in _materials:
		material.set_shader_parameter("bends", far)
	for model in _bones.get_children():
		if model is MeshInstance3D:
			_give_shape(model)


func _give_shape(model: MeshInstance3D) -> void:
	var part: String = model.get_meta("part")
	if not _hero:
		model.mesh = load("res://art/people/%s%s.res" % ["far/" if _far else "", part])
	elif part.begins_with("wear_"):
		model.mesh = Hero.worn(part.trim_prefix("wear_"), _look, _far)
	else:
		model.mesh = Hero.mesh(part, Hero.shapes_of(_look, "_hair_" in part), Hero.FAR if _far else _size)
	model.skin = null if _far else _skin
	model.skeleton = NodePath() if _far else NodePath("..")
	model.extra_cull_margin = 1.0 if _far else 0.0  # the engine does not know how far the arms reach


## Tells person.gdshader where the bones are now.
func _send_bones() -> void:
	var rows := PackedVector4Array()
	for bone in _bones.get_bone_count():
		var move := _bones.get_bone_global_pose(bone) * _unbend[bone]
		var b := move.basis
		rows.append(Vector4(b.x.x, b.y.x, b.z.x, move.origin.x))
		rows.append(Vector4(b.x.y, b.y.y, b.z.y, move.origin.y))
		rows.append(Vector4(b.x.z, b.y.z, b.z.z, move.origin.z))
	for material in _materials:
		material.set_shader_parameter("bones", rows)


## Turns the wheels as far as the road went by.
func _roll(delta: float) -> void:
	var gone := position.distance_to(_was_at)
	if gone > 2.0:
		gone = 0.0  # moved to another place
	if _vehicle is HorseMount:
		(_vehicle as HorseMount).move(delta, gone, _stride, heard)
		return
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
	else:
		_pose_standing()
		if _hero:
			_pose_step()
	if _act_weight > 0.0:
		_pose_act()


## 0 for someone who walks, 1 for someone who runs.
func _running() -> float:
	return smoothstep(2.2, 3.6, speed)


## An adventurer walks and runs with the steps of the pack.
func _pose_step() -> void:
	if _stride <= 0.0:
		return
	var weight := smoothstep(0.0, 1.0, _stride)
	var run := _running()
	var walking := Hero.step(_body, "walking", _phase / TAU) if run < 1.0 else []
	var running := Hero.step(_body, "running", _phase / TAU) if run > 0.0 else []
	var hips: Vector3 = running[1] if walking.is_empty() else (walking[1] if running.is_empty() else (walking[1] as Vector3).lerp(running[1], run))
	_bones.set_bone_pose_position(HIPS, _hips + hips * weight)
	for bone in _bones.get_bone_count():
		var turn: Quaternion = running[0][bone] if walking.is_empty() else (walking[0][bone] if running.is_empty() else (walking[0][bone] as Quaternion).slerp(running[0][bone], run))
		var much := weight
		if bone in [ARM_L, FOREARM_L]:
			much *= 1.0 - minf(raise_l, 1.0)
		elif bone in [ARM_R, FOREARM_R]:
			much *= 1.0 - minf(raise_r, 1.0)
		elif bone == HEAD:
			turn *= Quaternion.from_euler(Vector3(-chin_up, 0, 0))
		_bones.set_bone_pose_rotation(bone, _bones.get_bone_pose_rotation(bone).slerp(turn, much))


func _end_act() -> void:
	_act = ""


## What the arms, legs and back do in a move, blended over how the person stands. On a vehicle only the arms and the head join in.
func _pose_act() -> void:
	if not _act.is_empty():
		_last_act = _act
	var t := _act_for
	var hips := Vector3.ZERO
	var turns := {}
	match _last_act:
		"sit":
			hips = Vector3(0, -0.7, -0.05)
			turns[SPINE] = Vector3(0.06 + sin(_clock * 1.9) * 0.012, 0, sin(_clock * 0.8) * 0.02)
			turns[HEAD] = Vector3(-chin_up, sin(_clock * 0.5) * 0.3, sin(_clock * 0.8) * 0.05)
			for side: float in [1.0, -1.0]:
				turns[THIGH_L if side > 0.0 else THIGH_R] = Vector3(-1.5, side * 0.62, 0)
				turns[SHIN_L if side > 0.0 else SHIN_R] = Vector3(0.12, 0, -side * 1.75)
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.5, 0, side * (0.3 - ARM_REST))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(-0.6, 0, 0)
		"pose":
			hips = Vector3(-0.02, -0.004, 0)
			turns[HIPS] = Vector3(0, 0.12, 0.06)
			turns[SPINE] = Vector3(0, -0.05, -0.1)
			turns[HEAD] = Vector3(-chin_up, 0.0, 0.12 + sin(_clock * 1.4) * 0.02)
			turns[ARM_L] = Vector3(-0.35, 0, 2.05 - ARM_REST)
			turns[FOREARM_L] = Vector3(-0.35, 0, 1.0)
			turns[ARM_R] = Vector3(0.25, 0, -(0.85 - ARM_REST))
			turns[FOREARM_R] = Vector3(-0.5, 0, 1.55)
			turns[THIGH_L] = Vector3(0, 0.2, 0.16)
			turns[SHIN_L] = Vector3(0.06, 0, -0.1)
		"clap":
			var beat := absf(sin(t * 9.0))
			hips = Vector3(0, absf(sin(t * 4.5)) * 0.02, 0)
			turns[SPINE] = Vector3(-0.04, 0, sin(t * 4.5) * 0.05)
			turns[HEAD] = Vector3(-chin_up, 0, -sin(t * 4.5) * 0.07)
			for side: float in [1.0, -1.0]:
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.95, -side * 0.2, side * (0.12 - ARM_REST + beat * 0.08))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(-0.8, -side * (0.52 - beat * 0.36), 0)
		"bow":
			hips = Vector3(0, -0.01, -0.09)
			turns[SPINE] = Vector3(0.85, 0, 0)
			turns[HEAD] = Vector3(0.12, 0, 0)
			turns[HIPS] = Vector3(0.16, 0, 0)
			for side: float in [1.0, -1.0]:
				turns[THIGH_L if side > 0.0 else THIGH_R] = Vector3(-0.1, 0, 0)
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.45, 0, side * (0.1 - ARM_REST))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(-0.3, 0, 0)
		"heart":
			turns[SPINE] = Vector3(0, 0, sin(t * 3.0) * 0.07)
			turns[HEAD] = Vector3(-chin_up, 0, -sin(t * 3.0) * 0.1)
			for side: float in [1.0, -1.0]:
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.1, 0, side * (2.35 - ARM_REST))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(0, 0, side * 1.45)
		"cheer":
			hips = Vector3(0, absf(sin(t * 7.0)) * 0.14, 0)
			turns[SPINE] = Vector3(-0.08, sin(t * 7.0) * 0.12, 0)
			turns[HEAD] = Vector3(-chin_up - 0.1, 0, 0)
			for side: float in [1.0, -1.0]:
				var pump := sin(t * 14.0 + side) * 0.16
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.15, 0, side * (2.55 + pump - ARM_REST))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(0, 0, side * (0.5 - pump))
				turns[THIGH_L if side > 0.0 else THIGH_R] = Vector3(-0.12, 0, side * 0.08)
				turns[SHIN_L if side > 0.0 else SHIN_R] = Vector3(0.3 * absf(sin(t * 7.0)), 0, 0)
		"dance":
			var beat := t * TAU * 0.9
			hips = Vector3(sin(beat) * 0.06, -0.03 + absf(sin(beat)) * 0.05, 0)
			turns[HIPS] = Vector3(0, sin(beat) * 0.3 + smoothstep(2.6, 3.9, t) * TAU, sin(beat) * 0.12)
			turns[SPINE] = Vector3(0.03, -sin(beat) * 0.35, -sin(beat) * 0.2)
			turns[HEAD] = Vector3(-chin_up, sin(beat) * 0.15, sin(beat) * 0.12)
			for side: float in [1.0, -1.0]:
				var up := 0.5 + 0.5 * sin(beat) * side
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.5 + 0.3 * up, 0, side * (lerpf(0.7, 2.5, up) - ARM_REST))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(-0.9 * (1.0 - up), 0, side * 0.5 * up)
				var step := maxf(0.0, -sin(beat) * side)
				turns[THIGH_L if side > 0.0 else THIGH_R] = Vector3(-0.55 * step, 0, side * 0.08)
				turns[SHIN_L if side > 0.0 else SHIN_R] = Vector3(0.85 * step + 0.08, 0, 0)
		"sow":  # bends down and scatters seeds with one hand
			var down := smoothstep(0.0, 0.22, t)
			var throw := sin(minf(t, 0.8) * 17.0) * 0.28
			hips = Vector3(0, -0.24 * down, -0.1 * down)
			turns[HIPS] = Vector3(0.1 * down, 0, 0)
			turns[SPINE] = Vector3(0.62 * down, 0.16 * throw, 0)
			turns[HEAD] = Vector3(0.1 * down, 0, 0)
			turns[ARM_R] = Vector3(-0.75 * down, throw * 0.6, -(0.2 - ARM_REST + throw * 0.5))
			turns[FOREARM_R] = Vector3(-0.35, throw, 0)
			turns[ARM_L] = Vector3(-0.3 * down, 0, 0.35 - ARM_REST)
			turns[FOREARM_L] = Vector3(-1.1 * down, -0.4, 0)
			for side: float in [1.0, -1.0]:
				turns[THIGH_L if side > 0.0 else THIGH_R] = Vector3(-0.85 * down, side * 0.12, 0)
				turns[SHIN_L if side > 0.0 else SHIN_R] = Vector3(1.15 * down, 0, 0)
		"pull":  # both hands down, a hard pull, and up in the air with it
			var down := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.24, 0.42, t))
			var up := smoothstep(0.26, 0.46, t)
			hips = Vector3(0, -0.26 * down + sin(clampf((t - 0.28) / 0.3, 0.0, 1.0) * PI) * 0.16, -0.12 * down)
			turns[SPINE] = Vector3(0.75 * down - 0.12 * up, 0, 0)
			turns[HEAD] = Vector3(0.1 * down - chin_up - 0.08 * up, 0, 0)
			for side: float in [1.0, -1.0]:
				turns[ARM_L if side > 0.0 else ARM_R] = Vector3(-0.8 * down - 0.2 * up, 0, side * (0.12 + 2.3 * up - ARM_REST))
				turns[FOREARM_L if side > 0.0 else FOREARM_R] = Vector3(-0.2 * down, 0, side * 0.35 * up)
				turns[THIGH_L if side > 0.0 else THIGH_R] = Vector3(-0.9 * down, side * 0.14, 0)
				turns[SHIN_L if side > 0.0 else SHIN_R] = Vector3(1.2 * down, 0, 0)
	var weight := smoothstep(0.0, 1.0, _act_weight)
	if not _vehicle:
		_bones.set_bone_pose_position(HIPS, _bones.get_bone_pose_position(HIPS).lerp(_hips + hips, weight))
	for bone: int in turns:
		if _vehicle and bone not in [HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R]:
			continue
		var full: bool = bone == HIPS and _last_act == "dance"  # more than half a turn cannot be blended
		var goal := Quaternion.from_euler(turns[bone])
		_bones.set_bone_pose_rotation(bone, goal if full else _bones.get_bone_pose_rotation(bone).slerp(goal, weight))


func _pose_standing() -> void:
	if _hero:
		_turn(FOOT_L, Vector3.ZERO)
		_turn(FOOT_R, Vector3.ZERO)
	var swing := sin(_phase) * _stride
	var breath := sin(_clock * 1.9) * (1.0 - _stride)
	var brisk := clampf(speed / WALK, 0.5, 1.0)
	_bones.set_bone_pose_position(HIPS, _hips + Vector3(0, absf(cos(_phase)) * 0.035 * _stride * brisk - 0.022 * _stride, 0))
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
	if _hero:
		_turn(FOOT_L, Vector3.ZERO)
		_turn(FOOT_R, Vector3.ZERO)
	var breath := sin(_clock * 1.9)
	var horse := _vehicle as HorseMount
	_bones.set_bone_pose_position(HIPS, _hips + _seat["hips"] + Vector3(0, horse.lift * 1.25 if horse else 0.0, 0))
	_turn(HIPS, Vector3(horse.lean * 0.5 if horse else 0.0, 0, 0))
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
func tag(text: String, title := "") -> void:
	_name_tag = _floating(text, 2.2 + _raised(), 40, Color("#fff4dc"))
	if not title.is_empty():
		var under := _floating(title, 0.0, 27, Color("#ffd873"))
		under.name = "Title"
		under.reparent(_name_tag, false)
		_name_tag.position.y += 0.26
		under.outline_size = 10
		under.position.y = -0.36


func show_tag(on: bool) -> void:
	if _name_tag:
		_name_tag.visible = on


## How high a bubble with words is.
func over_head() -> float:
	return (2.85 if _name_tag == null or not _name_tag.visible else _name_tag.position.y + 0.35) + (0.0 if _name_tag else _raised())


## Shows a line over the head for a few seconds.
func say(text: String) -> void:
	if is_instance_valid(_speech):
		_speech.free()
	_speech = _floating(text, 2.75 + _raised(), 54, Color("#ffd873"))
	var tween := _speech.create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(_speech, "transparency", 1.0, 0.4)
	tween.tween_callback(_speech.queue_free)


## move is wave, jump or one of ACTS.
func emote(move: String) -> void:
	if ACTS.has(move):
		if _emote:
			_emote.kill()
			raise_l = 0.0
			raise_r = 0.0
			_bones.position.y = 0.0
		_act = move
		_act_for = 0.0
		if move == "heart":
			_send_heart()
		return
	_end_act()
	if _emote:
		_emote.kill()
	raise_l = 0.0
	raise_r = 0.0
	_bones.position.y = 0.0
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
	_emote.tween_property(self, "raise_l", 0.0, 0.25)
	_emote.parallel().tween_property(self, "raise_r", 0.0, 0.25)


static var _heart_mesh: ArrayMesh

## Small hearts rise from the hands.
func _send_heart() -> void:
	if _heart_mesh == null:
		var kit := MeshKit.new()
		for side: float in [-1.0, 1.0]:
			kit.ball(Vector3(side * 0.05, 0, 0), Vector3(0.15, 0.25, 0.11), Color("#f0435c"), 18, Vector3(0, 0, -side * 0.62))
			kit.ball(Vector3(side * 0.085, 0.06, 0.045), Vector3(0.035, 0.05, 0.02), Color("#ffb3bf"), 10, Vector3(0, 0, -side * 0.5))
		_heart_mesh = kit.build()
	for i in 3:
		var heart := MeshInstance3D.new()
		heart.mesh = _heart_mesh
		heart.material_override = MeshKit.material()
		heart.position = Vector3(0, 1.95 + _raised(), 0.05)
		heart.scale = Vector3.ONE * 0.01
		add_child(heart)
		var rise := heart.create_tween()
		rise.tween_interval(0.35 + i * 0.6)
		rise.tween_property(heart, "scale", Vector3.ONE * (1.0 + 0.25 * i), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		rise.tween_property(heart, "position", Vector3([-0.25, 0.28, 0.0][i], 2.75 + 0.1 * i + _raised(), 0.05), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		rise.tween_property(heart, "scale", Vector3.ONE * 0.01, 0.25)
		rise.tween_callback(heart.queue_free)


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
